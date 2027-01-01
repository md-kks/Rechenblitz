import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_reading_evidence_source.dart';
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
const kind=GermanMistakeKind.readingInferenceEvidence;
GermanSessionResult evidence(String id,DateTime time,{bool wrong=false,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:!wrong,incorrectAttempts:wrong?1:0,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong?GermanAnswerFeedback.kindForIncorrect(exercise,exercise.choices.firstWhere((v)=>!exercise.accepts(v))):null);
  return GermanSessionResult(gradeLevel:GradeLevel.third,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
void main(){
  test('recurring observed inference errors guide clue marking, then fresh delayed conclusion transfer',(){
    final start=DateTime(2027,1,1,9);
    final second=start.add(const Duration(days:1));
    final now=second.add(const Duration(days:5));
    final history=[evidence('g3-inference-raincoat',start,wrong:true)];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g3-inference-raincoat',second,wrong:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g3-inference-lunchbox',second,wrong:true,readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g3-inference-lunchbox',second,wrong:true));
    expect(focus().patterns.single.kind,kind);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final guided=task('g3-inference-evidence-hot-day');
    final transfer=task('g3-inference-birthday');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(transfer)));
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.third,competencyId:GermanCompetencyId.readingInference,history:history,taskCount:4,now:now);
    expect(round().first.interaction,GermanTaskInteraction.tokenSelection);

    history.add(evidence(guided.id,second.add(const Duration(minutes:5))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,second.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,second.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(focus().patterns.single.needsIndependentConfirmation,isTrue);
    expect(focus().priorityFor(transfer),greaterThan(focus().priorityFor(guided)));
    expect(round().first.interaction,GermanTaskInteraction.singleChoice);

    history.add(evidence('g3-inference-raincoat',second.add(const Duration(days:1,hours:1))));
    history.add(evidence(transfer.id,second.add(const Duration(days:2)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(transfer.id,second.add(const Duration(days:2,hours:1))));
    history.add(evidence(transfer.id,second.add(const Duration(days:3))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g3-inference-cold',second.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  test('six authored scenario pairs share exactly one evidence source',(){
    final pairs=<List<String>>[
      ['g3-inference-rain','g3-evidence-inference-rain'],
      ['g3-inference-birthday','g3-evidence-inference-birthday'],
      ['g3-inference-cold','g3-evidence-inference-cold'],
      ['g3-inference-sleep','g3-evidence-inference-sleep'],
      ['g4-inference-wet-dog','g4-evidence-inference-wet-dog'],
      ['g4-inference-early-alarm','g4-evidence-inference-early-sport'],
    ];
    final known=GermanReadingEvidenceSource.inferenceScenarios;
    expect(known.keys.toSet(),pairs.expand((p)=>p).toSet());
    final keys=<String>{};
    for(final pair in pairs){
      final choice=task(pair[0]);final marked=task(pair[1]);
      expect(choice.prompt,isNot(marked.prompt));
      expect(choice.interaction,GermanTaskInteraction.singleChoice);
      expect(marked.interaction,GermanTaskInteraction.tokenSelection);
      expect(GermanReadingEvidenceSource.key(choice),GermanReadingEvidenceSource.key(marked));
      keys.add(GermanReadingEvidenceSource.key(choice));
    }
    expect(keys,hasLength(6));
    final newer=GermanTaskCatalog.tasks.where((t)=>t.competencyId==GermanCompetencyId.readingInference && t.id.contains('-transfer-'));
    expect(newer,hasLength(6));
    expect(newer.map(GermanReadingEvidenceSource.key).toSet(),hasLength(6));
    expect(keys.intersection(newer.map(GermanReadingEvidenceSource.key).toSet()),isEmpty);
  });

  test('paraphrased scenario exposures cannot be delayed fresh confirmation',(){
    final first=DateTime(2027,1,1,9);final latest=first.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final history=[
      evidence('g3-inference-rain',first,wrong:true),
      evidence('g3-evidence-inference-birthday',first.add(const Duration(hours:1)),readAloud:true),
      evidence('g3-inference-lunchbox',latest,wrong:true),
      evidence('g3-evidence-inference-cold',latest.add(const Duration(minutes:10))),
      evidence('g3-evidence-inference-sleep',latest.add(const Duration(hours:13)),wrong:true),
      evidence('g3-inference-evidence-hot-day',latest.add(const Duration(days:1))),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().patterns.single.guidedEvidenceCount,1);
    expect(focus().isGuidedPriority(task('g3-evidence-inference-rain')),isFalse);
    for(final id in ['g3-inference-birthday','g3-inference-cold','g3-inference-sleep']){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2))));
    }
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final fresh=task('g3-transfer-inference-spill');
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,fresh),isTrue);
    history.add(evidence(fresh.id,latest.add(const Duration(days:3))));
    history.add(evidence(fresh.id,latest.add(const Duration(days:4))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g3-transfer-inference-bird-nest',latest.add(const Duration(days:4,hours:1))));
    expect(focus().isEmpty,isTrue);
  });

  test('old inference pool exhaustion leaves new scenario transfer in actual planner',(){
    final at=DateTime(2027,1,1,9);final now=at.add(const Duration(days:5));
    final old=GermanTaskCatalog.forCompetency(GermanCompetencyId.readingInference)
      .where((t)=>t.interaction==GermanTaskInteraction.singleChoice &&
        t.recommendedFromGrade.index<=GradeLevel.third.index && !t.id.contains('-transfer-')).toList();
    expect(old,hasLength(6));
    final history=[for(final exercise in old)evidence(exercise.id,at,wrong:true)];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.third,competencyId:GermanCompetencyId.readingInference,history:history,taskCount:4,now:now);
    expect(round().first.interaction,GermanTaskInteraction.tokenSelection);
    expect(focus().isGuidedPriority(round().first),isTrue);
    history.add(evidence('g3-transfer-mark-inference-mending',at.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    final first=round().first;
    expect(first.interaction,GermanTaskInteraction.singleChoice);
    expect(first.id,contains('-transfer-'));
    history.add(evidence(first.id,at.add(const Duration(days:2))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final next=round().firstWhere((t)=>t.interaction==GermanTaskInteraction.singleChoice && t.id!=first.id);
    expect(next.id,contains('-transfer-'));
    history.add(evidence(next.id,at.add(const Duration(days:3))));
    expect(focus().isEmpty,isTrue);
  });

  testWidgets('actual narrow-screen inference wrong choices persist first evidence across resume', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g3-inference-raincoat');
    final next=task('g3-inference-lunchbox');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[exercise,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option(exercise.choices[1]));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.inferenceConflict)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option(exercise.choices[2]));
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.inferenceUnsupported)!.$3;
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
    await tap(tester,option(next.choices[1]));
    await tap(tester,option(next.acceptedAnswers.single));
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.map((r)=>r.firstMistakeKind),[kind,kind]);
    final restored=GermanSessionResult.fromJson(completed!.toJson());
    expect(GermanMistakeFocusAnalyzer.analyze(history:[restored]).patterns.single.kind,kind);
    expect(tester.takeException(),isNull);
  });
}
