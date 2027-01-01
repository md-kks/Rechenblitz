import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_learning_insight.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_sequence_revision_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_revision_evidence_goal.dart';
import 'package:rechenblitz/subjects/german/german_writing_workbook.dart';
import 'package:rechenblitz/subjects/german/german_revision_sequence_task_catalog.dart';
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
    if(finder.evaluate().isEmpty)await tester.scrollUntilVisible(finder,240,
        maxScrolls:120,scrollable:find.byType(Scrollable).first);
  }
  await tester.ensureVisible(finder);await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester,Finder finder)async {
  await reveal(tester,finder);
  final rect=tester.getRect(finder).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(rect.isEmpty,isFalse);await tester.tapAt(rect.center);await tester.pumpAndSettle();
}
const kind=GermanMistakeKind.textRevision;
GermanSessionResult evidence(String id,DateTime time,{String? wrong,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong));
  return GermanSessionResult(gradeLevel:GradeLevel.fourth,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
bool isSequenceChoice(GermanTask task)=>GermanRevisionEvidence.isGuided(GermanRevisionEvidenceGoal.sequence,task);
bool isSequenceWriting(GermanTask task)=>GermanRevisionEvidence.isProductive(GermanRevisionEvidenceGoal.sequence,task);
void main(){
  test('nine isolated revision time-marker tasks use eight sources including five new contexts',(){
    final all=GermanTaskCatalog.tasks.where(GermanSequenceRevisionEvidence.appliesTo).toList();
    expect(all.where(isSequenceChoice),hasLength(4));
    expect(all.where(isSequenceWriting),hasLength(5));
    expect(all.map(GermanSequenceRevisionEvidence.key).toSet(),hasLength(8));
    expect(GermanSequenceRevisionEvidence.key(task('g4-revision-order')),
      GermanSequenceRevisionEvidence.key(task('g4-revision-sequence-write')));
    expect(GermanSequenceRevisionEvidence.appliesTo(task('g4-revision-apple-sequence')),isFalse);
    final newTasks=GermanRevisionSequenceTaskCatalog.tasks;
    expect(newTasks,hasLength(5));
    expect(newTasks.map((t)=>t.prompt).toSet(),hasLength(5));
    expect(GermanTaskCatalog.tasks.take(855).map((t)=>t.id).toSet()
      .intersection(newTasks.map((t)=>t.id).toSet()),isEmpty);
    for(final exercise in newTasks){
      expect(exercise.isWellFormed,isTrue,reason:exercise.id);
      if(exercise.interaction==GermanTaskInteraction.singleChoice){
        for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
          expect(GermanRuleChoiceWorkbook.classify(exercise,wrong),isNotNull);
          expect(GermanAnswerFeedback.kindForIncorrect(exercise,wrong),kind);
        }
      }else{
        expect(GermanWritingWorkbook.classify(exercise,exercise.prompt),GermanWritingWorkbookError.missingSequenceMarkers);
      }
    }
  });

  test('same-goal errors guide choice then two unseen productive answers; old history blocks repeats',(){
    final first=DateTime(2027,1,1,9);final latest=first.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final shoes=task('g4-revision-order');final shoeWrite=task('g4-revision-sequence-write');
    final lamp=task('g4-revision-time-lamp');
    final history=[
      // Far older than the 21-day error window, but still a recorded source.
      evidence('g4-revision-bag-sequence',first.subtract(const Duration(days:40))),
      evidence(shoes.id,first,wrong:shoes.choices[1]),
      evidence(shoeWrite.id,first.add(const Duration(hours:1)),wrong:shoeWrite.prompt),
      evidence('g4-revision-pronoun',first.add(const Duration(hours:2)),wrong:'Mia Rucksack los.'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence(lamp.id,latest,wrong:lamp.choices[1],readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence(lamp.id,latest,wrong:lamp.choices[1]));
    expect(focus().patterns.single.kind,kind);
    expect(focus().patterns.single.sequenceRevision,isTrue);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final guided=task('g4-revision-time-photo');
    final productive=task('g4-revision-time-paint-write');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(productive)));
    expect(focus().priorityFor(task('g4-revision-pronoun-write')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.textRevision,history:history,taskCount:4,now:now);
    expect(isSequenceChoice(round().first),isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(minutes:10))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    // Scaffold may be reconfirmed after the delay; this is not unseen transfer.
    history.add(evidence(guided.id,latest.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(isSequenceWriting(round().first),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,round().first),isTrue);
    history.add(evidence('g4-revision-bag-sequence',latest.add(const Duration(days:2))));
    history.add(evidence(shoeWrite.id,latest.add(const Duration(days:2))));
    history.add(evidence('g4-revision-precise-write',latest.add(const Duration(days:2))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(productive.id,latest.add(const Duration(days:2,hours:1))));
    history.add(evidence(productive.id,latest.add(const Duration(days:3))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g4-revision-time-snack-write',latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  test('early, assisted, and previously failed productive sources cannot masquerade as unseen',(){
    final at=DateTime(2027,1,1,9);final latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final history=[
      evidence('g4-revision-bag-sequence',at.subtract(const Duration(days:40)),wrong:task('g4-revision-bag-sequence').prompt),
      evidence('g4-revision-order',at,wrong:task('g4-revision-order').choices[1]),
      evidence('g4-revision-time-lamp',latest,wrong:task('g4-revision-time-lamp').choices[1]),
      evidence('g4-revision-time-coins-write',latest.add(const Duration(minutes:5))),
      evidence('g4-revision-time-paint-write',latest.add(const Duration(hours:13)),readAloud:true),
      evidence('g4-revision-time-photo',latest.add(const Duration(days:1))),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    for(final id in ['g4-revision-bag-sequence','g4-revision-time-coins-write','g4-revision-time-paint-write']){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2))));
    }
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final fresh=task('g4-revision-time-snack-write');
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,fresh),isTrue);
    history.add(evidence(fresh.id,latest.add(const Duration(days:3))));
    history.add(evidence(fresh.id,latest.add(const Duration(days:4))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.textRevision,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    expect(focus().isEmpty,isFalse);
  });

  testWidgets('actual narrow revision order and fragment errors resume and independent time-marker writing', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final first=task('g4-revision-time-lamp');final next=task('g4-revision-time-paint-write');
    final last=task('g4-revision-time-snack-write');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[first,next,last],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option(first.choices[1]));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.revisionWrongOrder)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option(first.choices[2]));
    expect(draft?.currentRuleChoiceAnswer,first.choices[2]);
    expect(draft?.incorrectAttempts,2);
    expect(GermanRuleChoiceWorkbook.classify(first,first.choices[2]),GermanRuleChoiceError.revisionFragments);
    await reveal(tester,find.text('Noch nicht. Deine Wahl besteht nur aus Stichwörtern statt vollständigen Sätzen.'));
    expect(find.text('Noch nicht. Deine Wahl besteht nur aus Stichwörtern statt vollständigen Sätzen.'),findsOneWidget);
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.revisionFragments)!.$3;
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
    final field=find.byKey(const ValueKey('german-workbook-writing-line'));
    Future<void> write(String value)async{
      await reveal(tester,field);
      await tester.enterText(field,value);await tester.pumpAndSettle();
      await tap(tester,find.widgetWithText(FilledButton,'Prüfen'));
    }
    await write(next.prompt);
    expect(draft?.currentFirstMistakeKind,kind);
    final markerHint=GermanWritingWorkbook.guidance(GermanWritingWorkbookError.missingSequenceMarkers)!.$2;
    await reveal(tester,find.text(markerHint));
    expect(find.text(markerHint),findsOneWidget);
    await write(next.acceptedAnswers.last);
    await write(last.acceptedAnswers.last);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults[1].firstMistakeKind,kind);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
