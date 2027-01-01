import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_learning_insight.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_precision_revision_evidence.dart';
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
  test('precision goal has two guided choices, five productive exercises and six distinct sources',(){
    final all=GermanTaskCatalog.tasks.where(GermanPrecisionRevisionEvidence.appliesTo).toList();
    expect(all.where(GermanPrecisionRevisionEvidence.isGuided),hasLength(2));
    expect(all.where(GermanPrecisionRevisionEvidence.isProductive),hasLength(5));
    expect(all.map(GermanPrecisionRevisionEvidence.key).toSet(),hasLength(6));
    expect(GermanPrecisionRevisionEvidence.key(task('g4-revision-precise')),
      GermanPrecisionRevisionEvidence.key(task('g4-revision-precise-write')));
    expect(GermanPrecisionRevisionEvidence.appliesTo(task('g4-revision-jacket-pronouns')),isFalse);
    expect(GermanPrecisionRevisionEvidence.appliesTo(task('g4-revision-sequence-write')),isFalse);
  });

  test('precise wording focus separates goals and requires delayed productive application',(){
    final first=DateTime(2027,1,1,9);final latest=first.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final fox=task('g4-revision-precise');final dog=task('g4-revision-dog-ran');
    final foxWrite=task('g4-revision-precise-write');
    expect(GermanAnswerFeedback.kindForIncorrect(foxWrite,foxWrite.prompt),kind);
    expect(GermanAnswerFeedback.kindForIncorrect(dog,dog.prompt),kind);
    final history=[
      evidence(fox.id,first,wrong:'Der Fuchs machte etwas auf der Wiese.'),
      evidence(foxWrite.id,first.add(const Duration(hours:1)),wrong:foxWrite.prompt),
      evidence('g4-revision-pronoun',first.add(const Duration(hours:2)),wrong:'Mia Rucksack los.'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue); // same precision source plus unrelated goal
    history.add(evidence(dog.id,latest,wrong:dog.prompt,readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence(dog.id,latest,wrong:dog.prompt));
    expect(focus().patterns.single.kind,kind);
    expect(focus().patterns.single.precisionRevision,isTrue);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    GermanLearningInsight insight()=>GermanLearningInsightAnalyzer.analyze(
      history:history,progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.textRevision,history)],now:now).single;
    expect(insight().title,contains('genauere Wortwahl'));
    expect(insight().adultSupport,contains('ungenau'));
    final guided=task('g4-revision-specific-verb');final productive=task('g4-revision-huge-tent');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().isGuidedPriority(fox),isFalse);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(productive)));
    expect(focus().priorityFor(task('g4-revision-pronoun-write')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.textRevision,history:history,taskCount:4,now:now);
    expect(round().first.id,guided.id);
    history.add(evidence(guided.id,latest.add(const Duration(minutes:5))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    history.add(evidence(fox.id,latest.add(const Duration(days:1,hours:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(insight().nextStep,contains('vorgegebenen genaueren Wort'));
    expect(round().first.interaction,GermanTaskInteraction.typedText);
    expect(GermanPrecisionRevisionEvidence.isProductive(round().first),isTrue);
    history.add(evidence(foxWrite.id,latest.add(const Duration(days:2))));
    history.add(evidence('g4-revision-pronoun-write',latest.add(const Duration(days:2))));
    history.add(evidence('g4-revision-sequence-write',latest.add(const Duration(days:2))));
    history.add(evidence(productive.id,latest.add(const Duration(days:2)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(productive.id,latest.add(const Duration(days:2,hours:1))));
    history.add(evidence(productive.id,latest.add(const Duration(days:3))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g4-revision-exhausted',latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  test('exhausted guided choices still permit fresh productive assessment without a false guided success',(){
    final at=DateTime(2027,1,1,9);
    final history=[
      evidence('g4-revision-precise',at,wrong:'Der Fuchs war auf der Wiese.'),
      evidence('g4-revision-specific-verb',at,wrong:'Der Vogel war da.'),
    ];
    final now=at.add(const Duration(days:3));
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final round=GermanPracticePlanner.buildCompetencyRound(gradeLevel:GradeLevel.fourth,
      competencyId:GermanCompetencyId.textRevision,history:history,taskCount:4,now:now);
    expect(round.first.interaction,GermanTaskInteraction.typedText);
    expect(GermanPrecisionRevisionEvidence.isProductive(round.first),isTrue);
    history.add(evidence(round.first.id,at.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,0);
    expect(focus().patterns.single.cleanEvidenceCount,1);
    expect(focus().patterns.single.needsIndependentConfirmation,isTrue);
  });

  testWidgets('actual narrow precision errors, resumed hint and independent written replacement', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final first=task('g4-revision-precise');final next=task('g4-revision-huge-tent');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option('Der Fuchs machte etwas auf der Wiese.'));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.revisionVagueAction)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option('Der Fuchs war auf der Wiese.'));
    expect(draft?.currentRuleChoiceAnswer,'Der Fuchs war auf der Wiese.');
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.revisionMissingAction)!.$3;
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
    await reveal(tester,field);
    expect(tester.widget<TextField>(field).controller!.text,isEmpty);
    await tester.enterText(field,next.acceptedAnswers.last);await tester.pumpAndSettle();
    await tap(tester,find.widgetWithText(FilledButton,'Prüfen'));
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.first.firstMistakeKind,kind);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
