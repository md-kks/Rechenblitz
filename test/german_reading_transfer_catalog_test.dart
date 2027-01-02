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
import 'package:rechenblitz/subjects/german/german_reading_transfer_task_catalog.dart';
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
  test('18 new original passages are exact, distinct, grade appropriate and routed',(){
    final all=GermanReadingTransferTaskCatalog.tasks;
    expect(all,hasLength(18));
    final ids=all.map((t)=>t.id).toSet();
    final originals=GermanTaskCatalog.tasks.where((t)=>!ids.contains(t.id)).toList();
    expect(originals,hasLength(886));
    final beforeV40=originals.where((t)=>!t.id.startsWith('g4-strong-participle-write-')&&!t.id.startsWith('g2-verb-person-write-')&&!t.id.startsWith('g2-plural-write-')&&!t.id.startsWith('g3-final-consonant-')&&!t.id.startsWith('g4-revision-repeat-')&&!t.id.startsWith('g4-revision-time-') && !const ['g4-listen-mainidea-food-donation','g4-listen-main-mark-paper'].contains(t.id));
    expect(beforeV40,hasLength(832));
    expect(all.map((t)=>t.prompt).toSet(),hasLength(18));
    expect(all.map((t)=>t.prompt).toSet().intersection(originals.map((t)=>t.prompt).toSet()),isEmpty);
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue,reason:exercise.id);
      if(exercise.interaction==GermanTaskInteraction.tokenSelection){
        expect(exercise.usesInlinePassageMarking,isTrue,reason:exercise.id);
        expect(exercise.choices.join(' '),exercise.prompt);
        expect(exercise.acceptsSelection(exercise.acceptedAnswers),isTrue);
        expect(exercise.acceptsSelection(exercise.choices),isFalse);
      }else{
        expect(GermanRuleChoiceWorkbook.isReadingWorkbook(exercise),isTrue);
        for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
          final error=GermanRuleChoiceWorkbook.classify(exercise,wrong);
          expect(error,isNotNull,reason:'${exercise.id}: $wrong');
          expect(GermanRuleChoiceWorkbook.guidance(error),isNotNull);
          expect(GermanAnswerFeedback.kindForIncorrect(exercise,wrong),
            exercise.competencyId==GermanCompetencyId.textInformation
              ?kind:GermanMistakeKind.readingInferenceEvidence);
        }
      }
    }
  });

  test('exhausted six old detail choices can progress using new disjoint passages',(){
    final start=DateTime(2027,1,1,9);
    final old=GermanTaskCatalog.forCompetency(GermanCompetencyId.textInformation)
      .where((t)=>t.interaction==GermanTaskInteraction.singleChoice&&!t.id.contains('-transfer-')).toList();
    expect(old,hasLength(6));
    final history=[for(final exercise in old)evidence(exercise.id,start,wrong:true)];
    final later=start.add(const Duration(days:1));
    final now=start.add(const Duration(days:5));
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final guided=task('g2-transfer-mark-music');
    expect(focus().isGuidedPriority(guided),isTrue);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.textInformation,history:history,taskCount:6,now:now);
    expect(round().first.interaction,GermanTaskInteraction.tokenSelection);
    history.add(evidence(guided.id,later));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    expect(round().first.id,contains('-transfer-'));
    expect(round().first.interaction,GermanTaskInteraction.singleChoice);
    final first=round().first;
    history.add(evidence(first.id,later.add(const Duration(hours:12)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(first.id,later.add(const Duration(days:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final second=round().firstWhere((t)=>t.interaction==GermanTaskInteraction.singleChoice&&t.id!=first.id);
    expect(second.id,contains('-transfer-'));
    expect(second.prompt,isNot(first.prompt));
    history.add(evidence(second.id,later.add(const Duration(days:2))));
    expect(focus().isEmpty,isTrue);
  });

  testWidgets('new passage actual narrow-screen errors persist through resume and independent follow-up', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g2-transfer-parcel');
    final next=task('g2-transfer-puppet');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option(exercise.choices[1]));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.detailOtherEvent)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option(exercise.choices[2]));
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.detailAbsentTime)!.$3;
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
    await tap(tester,option(next.acceptedAnswers.single));
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.first.firstMistakeKind,kind);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final restored=GermanSessionResult.fromJson(completed!.toJson());
    expect(restored.taskResults.first.firstMistakeKind,kind);
    expect(GermanMistakeFocusAnalyzer.analyze(history:[restored]).isEmpty,isTrue);
    expect(tester.takeException(),isNull);
  });
}
