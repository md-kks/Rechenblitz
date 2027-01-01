import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_learning_insight.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_repetition_revision_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_writing_workbook.dart';
import 'package:rechenblitz/subjects/german/german_revision_practice_task_catalog.dart';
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
const kind=GermanMistakeKind.textRevision;
GermanSessionResult evidence(String id,DateTime time,{String? wrong,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong));
  return GermanSessionResult(gradeLevel:GradeLevel.fourth,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
void main(){
  test('ten specific repetition tasks have eight sources, and the five new sources are distinct',(){
    final all=GermanTaskCatalog.tasks.where(GermanRepetitionRevisionEvidence.appliesTo).toList();
    expect(all.where(GermanRepetitionRevisionEvidence.isGuided),hasLength(4));
    expect(all.where(GermanRepetitionRevisionEvidence.isProductive),hasLength(6));
    expect(all.map(GermanRepetitionRevisionEvidence.key).toSet(),hasLength(8));
    expect(GermanRepetitionRevisionEvidence.key(task('g4-revision-repetition')),
      GermanRepetitionRevisionEvidence.key(task('g4-revision-pronoun-write')));
    expect(GermanRepetitionRevisionEvidence.key(task('g4-revision-pronoun')),
      GermanRepetitionRevisionEvidence.key(task('g4-revision-jacket-pronouns')));
    expect(GermanRepetitionRevisionEvidence.appliesTo(task('g4-revision-apple-sequence')),isFalse);
    final newTasks=GermanRevisionPracticeTaskCatalog.tasks;
    expect(newTasks,hasLength(5));
    expect(newTasks.map((t)=>t.prompt).toSet(),hasLength(5));
    expect(GermanTaskCatalog.tasks.take(850).map((t)=>t.id).toSet()
      .intersection(newTasks.map((t)=>t.id).toSet()),isEmpty);
    for(final exercise in newTasks){
      expect(exercise.isWellFormed,isTrue,reason:exercise.id);
      if(exercise.interaction==GermanTaskInteraction.singleChoice){
        for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
          expect(GermanRuleChoiceWorkbook.classify(exercise,wrong),isNotNull);
          expect(GermanAnswerFeedback.kindForIncorrect(exercise,wrong),kind);
        }
      }else{
        expect(GermanWritingWorkbook.classify(exercise,exercise.prompt),GermanWritingWorkbookError.remainingRepetition);
      }
    }
  });

  test('repetition errors stay separate, choose guided recognition and delayed productive pronoun use',(){
    final first=DateTime(2027,1,1,9);final latest=first.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final dog=task('g4-revision-repetition');final dogWrite=task('g4-revision-pronoun-write');
    final bird=task('g4-revision-bird-pronoun');
    final history=[
      evidence(dog.id,first,wrong:dog.prompt),
      evidence(dogWrite.id,first.add(const Duration(hours:1)),wrong:dogWrite.prompt),
      evidence('g4-revision-precise',first.add(const Duration(hours:2)),wrong:'Der Fuchs war auf der Wiese.'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence(bird.id,latest,wrong:bird.prompt,readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence(bird.id,latest,wrong:bird.prompt));
    expect(focus().patterns.single.kind,kind);
    expect(focus().patterns.single.repetitionRevision,isTrue);
    expect(focus().patterns.single.precisionRevision,isFalse);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final guided=task('g4-revision-repeat-boat');final productive=task('g4-revision-repeat-bicycle-write');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().isGuidedPriority(dog),isFalse);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(productive)));
    expect(focus().priorityFor(task('g4-revision-precise-write')),0);
    expect(focus().priorityFor(task('g4-revision-sequence-write')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.textRevision,history:history,taskCount:4,now:now);
    expect(GermanRepetitionRevisionEvidence.isGuided(round().first),isTrue);
    history.add(evidence('g4-revision-pronoun',latest.add(const Duration(minutes:5)),readAloud:true));
    history.add(evidence(guided.id,latest.add(const Duration(minutes:10))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    history.add(evidence('g4-revision-repeat-gardener',latest.add(const Duration(days:1,hours:1))));
    expect(focus().patterns.single.guidedEvidenceCount,2);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(GermanRepetitionRevisionEvidence.isProductive(round().first),isTrue);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.textRevision,history)],now:now).single;
    expect(insight.nextStep,contains('vorgegebenen Fürwort'));
    final paired=task('g4-revision-jacket-pronouns');
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,paired),isFalse);
    history.add(evidence(paired.id,latest.add(const Duration(days:2))));
    history.add(evidence(dogWrite.id,latest.add(const Duration(days:2))));
    history.add(evidence('g4-revision-precise-write',latest.add(const Duration(days:2))));
    history.add(evidence('g4-revision-sequence-write',latest.add(const Duration(days:2))));
    history.add(evidence(productive.id,latest.add(const Duration(days:2)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(productive.id,latest.add(const Duration(days:2,hours:1))));
    history.add(evidence(productive.id,latest.add(const Duration(days:3))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g4-revision-repeat-siblings-write',latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  testWidgets('actual narrow repetition and fragment errors resume and independent pronoun writing', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final first=task('g4-revision-repeat-boat');final next=task('g4-revision-repeat-bicycle-write');
    final last=task('g4-revision-repeat-siblings-write');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[first,next,last],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option(first.choices[1]));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.revisionRepetition)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option(first.choices[2]));
    expect(draft?.currentRuleChoiceAnswer,first.choices[2]);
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
    final pronounHint=GermanWritingWorkbook.guidance(GermanWritingWorkbookError.remainingRepetition)!.$2;
    await reveal(tester,find.text(pronounHint));
    expect(find.text(pronounHint),findsOneWidget);
    await write(next.acceptedAnswers.single);
    await write(last.acceptedAnswers.last);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults[1].firstMistakeKind,kind);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
