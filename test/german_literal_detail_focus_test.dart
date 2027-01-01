import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_answer_feedback.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_rule_choice_workbook.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id)=>GermanTaskCatalog.tasks.firstWhere((t)=>t.id==id);
const sheetKey=ValueKey('german-rule-choice-workbook');
Finder option(String text)=>find.widgetWithText(FilledButton,text);
Future<void> reveal(WidgetTester tester, Finder finder) async {
  if(finder.evaluate().isEmpty){
    // A previous hint may have scrolled below the lazy-built answer cards.
    final position=tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.minScrollExtent);
    await tester.pumpAndSettle();
    if(finder.evaluate().isEmpty)await tester.scrollUntilVisible(finder,100,scrollable:find.byType(Scrollable).first);
  }
  await tester.ensureVisible(finder);await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester,Finder finder)async {
  await reveal(tester,finder);
  final rect=tester.getRect(finder).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(rect.isEmpty,isFalse);await tester.tapAt(rect.center);await tester.pumpAndSettle();
}
const kind=GermanMistakeKind.readingDetailEvidence;
GermanSessionResult evidence(String id,DateTime time,{bool wrong=false,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:!wrong,incorrectAttempts:wrong?1:0,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong?GermanAnswerFeedback.kindForIncorrect(exercise,exercise.choices.firstWhere((v)=>!exercise.accepts(v))):null);
  return GermanSessionResult(gradeLevel:GradeLevel.second,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
void main(){
  test('recurring literal detail errors target evidence marking and two fresh delayed passages',(){
    final start=DateTime(2027,1,1,9);
    final second=start.add(const Duration(days:1));
    final now=second.add(const Duration(days:5));
    final history=[evidence('g2-text-info-zoo',start,wrong:true)];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g2-text-info-zoo',second,wrong:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g2-text-info-school',second,wrong:true,readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g2-text-info-school',second,wrong:true));
    expect(focus().patterns.single.kind,kind);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final guided=task('g2-evidence-library-book');
    final transfer=task('g2-text-info-bus');
    expect(focus().isGuidedPriority(guided),isTrue);
    final repeatedPassage=task('g2-evidence-zoo-order');
    expect(repeatedPassage.prompt,task('g2-text-info-zoo').prompt);
    expect(focus().isGuidedPriority(repeatedPassage),isFalse);
    expect(focus().priorityFor(task('g3-inference-raincoat')),0);
    expect(focus().priorityFor(task('g4-sequence-plant')),0);
    history.add(evidence(repeatedPassage.id,second.add(const Duration(hours:13))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(transfer)));
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.textInformation,history:history,taskCount:4,now:now);
    expect(round().first.interaction,GermanTaskInteraction.tokenSelection);

    history.add(evidence(guided.id,second.add(const Duration(minutes:5))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,second.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,second.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    final scaffoldChoice=task('g2-text-info-library');
    expect(scaffoldChoice.prompt,guided.prompt);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,scaffoldChoice),isFalse);
    history.add(evidence(scaffoldChoice.id,second.add(const Duration(days:1,hours:2))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(focus().patterns.single.needsIndependentConfirmation,isTrue);
    expect(focus().priorityFor(transfer),greaterThan(focus().priorityFor(guided)));
    expect(round().first.interaction,GermanTaskInteraction.singleChoice);

    history.add(evidence('g2-text-info-zoo',second.add(const Duration(days:1,hours:1))));
    history.add(evidence(transfer.id,second.add(const Duration(days:2)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(transfer.id,second.add(const Duration(days:2,hours:1))));
    history.add(evidence(transfer.id,second.add(const Duration(days:3))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g2-text-info-cake',second.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  test('early, assisted and failed scaffold exposure cannot masquerade as fresh transfer',(){
    final first=DateTime(2027,1,1,9);
    final latest=first.add(const Duration(days:1));
    final now=latest.add(const Duration(days:4));
    final history=[
      evidence('g2-text-info-zoo',first,wrong:true),
      // Exposed before the second observed mistake, not a clean confirmation.
      evidence('g2-evidence-cake-family',first.add(const Duration(hours:1)),readAloud:true),
      evidence('g2-text-info-school',latest,wrong:true),
      evidence('g2-evidence-bus-school',latest.add(const Duration(minutes:10))),
      evidence('g2-evidence-library-book',latest.add(const Duration(hours:13)),wrong:true),
      evidence('g2-read-info-museum',latest.add(const Duration(days:1))),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().patterns.single.guidedEvidenceCount,1);
    expect(focus().patterns.single.scaffoldExposureTaskIds,containsAll([
      'g2-evidence-cake-family','g2-evidence-bus-school','g2-evidence-library-book',
    ]));
    for(final id in ['g2-text-info-cake','g2-text-info-bus','g2-text-info-library']){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2))));
    }
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final fresh=task('g2-text-info-tuesday');
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,fresh),isTrue);
    history.add(evidence(fresh.id,latest.add(const Duration(days:3))));
    history.add(evidence(fresh.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    // Pool exhaustion is not permission to resolve with familiar passages.
    expect(focus().isEmpty,isFalse);
  });

  testWidgets('actual narrow-screen literal detail wrong choices persist evidence across resume', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g2-text-info-zoo');
    final next=task('g2-text-info-school');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option(exercise.choices[1]));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.detailLater)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option(exercise.choices[2]));
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.detailThing)!.$3;
    await reveal(tester,find.text(secondHint));
    final paragraph=tester.renderObject<RenderParagraph>(find.text(secondHint));
    for(final glyph in RegExp(r'\S').allMatches(secondHint)){
      final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
      expect(boxes,isNotEmpty);
      for(final box in boxes){
        expect(box.left,greaterThanOrEqualTo(-1));
        expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
        expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
      }
    }
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    expect(saved.currentFirstMistakeKind,kind);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(secondHint));
    expect(find.text(secondHint),findsOneWidget);
    await tap(tester,option(exercise.acceptedAnswers.single));
    final wrongTime=next.choices.firstWhere((value)=>!next.accepts(value));
    expect(wrongTime,'um sieben Uhr');
    await tap(tester,option(wrongTime));
    expect(draft?.currentFirstMistakeKind,kind);
    expect(draft?.currentRuleChoiceAnswer,wrongTime);
    final timeHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.detailOtherEvent)!.$2;
    await reveal(tester,find.text(timeHint));
    expect(find.text(timeHint),findsOneWidget);
    await tap(tester,option(next.acceptedAnswers.single));
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.map((r)=>r.firstMistakeKind),[kind,kind]);
    final restored=GermanSessionResult.fromJson(completed!.toJson());
    expect(GermanMistakeFocusAnalyzer.analyze(history:[restored]).patterns.single.kind,kind);
    expect(tester.takeException(),isNull);
  });
}
