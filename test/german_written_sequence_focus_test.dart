import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_written_sequence_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_sequence_workbook.dart';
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
const kind=GermanMistakeKind.textSequence;
GermanSessionResult evidence(String id,DateTime time,{String? wrong,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong));
  return GermanSessionResult(gradeLevel:GradeLevel.fourth,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
void main(){
  test('written chronology pool, explicit overlapping sources and distinct processes',(){
    final all=GermanTaskCatalog.tasks.where(GermanWrittenSequenceEvidence.appliesTo).toList();
    expect(all.where(GermanWrittenSequenceEvidence.isGuided),hasLength(8));
    expect(all.where(GermanWrittenSequenceEvidence.isCompleteOrder),hasLength(24));
    final groups=<List<String>>[
      ['g3-sequence-bike','g3-sequence-bike-order'],
      ['g3-sequence-cocoa','g3-sequence-cocoa-order'],
      ['g3-sequence-salad','g3-sequence-salad-order'],
      ['g3-sequence-plant','g4-sequence-plant','g3-sequence-plant-order'],
      ['g3-sequence-library','g4-sequence-library','g4-sequence-library-order'],
      ['g3-sequence-poster-order','g4-sequence-poster-order'],
    ];
    expect(GermanWrittenSequenceEvidence.pairedSources.keys.toSet(),groups.expand((g)=>g).toSet());
    expect(all.map(GermanWrittenSequenceEvidence.key).toSet(),hasLength(24));
    for(final group in groups){
      expect(group.map((id)=>GermanWrittenSequenceEvidence.key(task(id))).toSet(),hasLength(1));
    }
    expect(GermanWrittenSequenceEvidence.key(task('g3-sequence-bike-clean-order')),
      isNot(GermanWrittenSequenceEvidence.key(task('g3-sequence-bike-order'))));
    expect(GermanWrittenSequenceEvidence.key(task('g3-sequence-seed-order')),
      isNot(GermanWrittenSequenceEvidence.key(task('g3-sequence-plant-order'))));
  });

  test('written chronology mistakes guide fresh questions, then delayed independent full ordering',(){
    final first=DateTime(2027,1,1,9);final latest=first.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    const wrongOrder='Losfahren. Fahrrad holen. Reifen prüfen. Luft aufpumpen.';
    expect(GermanAnswerFeedback.kindForIncorrect(task('g3-sequence-bike-order'),wrongOrder),kind);
    final history=[
      evidence('g3-sequence-bike',first,wrong:'Leo fährt los.'),
      evidence('g3-sequence-bike-order',first.add(const Duration(hours:1)),wrong:wrongOrder),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g3-sequence-cocoa',latest,wrong:'Sie erwärmt die Milch.',readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g3-sequence-cocoa',latest,wrong:'Sie erwärmt die Milch.'));
    expect(focus().patterns.single.kind,kind);
    final guided=task('g3-sequence-homework');final fullOrder=task('g3-sequence-tea-order');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().isGuidedPriority(task('g3-sequence-bike')),isFalse);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(fullOrder)));
    expect(focus().priorityFor(task('g2-retell-order-card')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.textSequence,history:history,taskCount:4,now:now);
    expect(round().first.interaction,GermanTaskInteraction.singleChoice);
    history.add(evidence('g3-sequence-salad',latest.add(const Duration(minutes:5)),readAloud:true));
    history.add(evidence(guided.id,latest.add(const Duration(minutes:10))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    history.add(evidence('g3-sequence-library',latest.add(const Duration(days:1,hours:1))));
    expect(focus().patterns.single.guidedEvidenceCount,2);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(round().first.interaction,GermanTaskInteraction.wordOrder);
    final exposed=task('g3-sequence-salad-order');
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,exposed),isFalse);
    history.add(evidence(exposed.id,latest.add(const Duration(days:2))));
    history.add(evidence('g3-sequence-bike-order',latest.add(const Duration(days:2))));
    history.add(evidence('g4-sequence-library-order',latest.add(const Duration(days:2))));
    history.add(evidence('g2-retell-order-card',latest.add(const Duration(days:2))));
    history.add(evidence(fullOrder.id,latest.add(const Duration(days:2)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(fullOrder.id,latest.add(const Duration(days:2,hours:1))));
    history.add(evidence(fullOrder.id,latest.add(const Duration(days:3))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g3-sequence-letter-order',latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  testWidgets('actual narrow chronology errors, resumed hint and independent full ordering', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final first=task('g3-sequence-cocoa');final next=task('g3-sequence-letter-order');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option('Sie erwärmt die Milch.'));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.sequenceEarlier)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option('Sie trinkt Wasser.'));
    expect(draft?.currentRuleChoiceAnswer,'Sie trinkt Wasser.');
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.sequenceAbsent)!.$3;
    await reveal(tester,find.text(secondHint));
    final paragraph=tester.renderObject<RenderParagraph>(find.text(secondHint));
    for(final glyph in RegExp(r'\S').allMatches(secondHint)){
      final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
      expect(boxes,isNotEmpty);
      for(final box in boxes){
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
    await tap(tester,option(first.acceptedAnswers.single));
    final submit=find.byKey(const ValueKey('german-word-order-submit'));
    for(final piece in GermanSequenceWorkbook.acceptedSteps(next).last){
      await tap(tester,option(piece));
    }
    await tap(tester,submit);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.first.firstMistakeKind,kind);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
