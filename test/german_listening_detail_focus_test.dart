import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_listening_detail_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_answer_feedback.dart';
import 'package:rechenblitz/subjects/german/german_learning_insight.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const sheetKey = ValueKey('german-listening-marking-sheet');
const replayKey = ValueKey('german-listening-replay');
const submitKey = ValueKey('german-token-submit');

Future<void> reveal(WidgetTester tester, Finder target, {double delta = 100}) async {
  if (target.evaluate().isEmpty) {
    final position=tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.minScrollExtent);await tester.pumpAndSettle();
    if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,240,maxScrolls:120,scrollable:find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  final visible = tester.getRect(target).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(visible.isEmpty, isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}
Finder option(String text) => find.widgetWithText(OutlinedButton, text);
GermanSessionResult evidence(String id,DateTime time,{String? wrong,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong));
  return GermanSessionResult(gradeLevel:GradeLevel.first,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
void main(){
  test('18 known detail listening tasks have distinct spoken sources and actual valid response modes',(){
    final all=GermanTaskCatalog.tasks.where(GermanListeningDetailEvidence.appliesTo).toList();
    expect(all.where(GermanListeningDetailEvidence.isGuided),hasLength(6));
    expect(all.where(GermanListeningDetailEvidence.isFullMarking),hasLength(12));
    expect(all.map(GermanListeningDetailEvidence.key).toSet(),hasLength(18));
    for(final exercise in all){
      expect(exercise.recommendedFromGrade,GradeLevel.first);
      expect(GermanListeningOrderWorkbook.requiresPlayback(exercise),isTrue);
      final wrong=exercise.interaction==GermanTaskInteraction.listeningChoice
          ? exercise.choices.firstWhere((v)=>!exercise.accepts(v))
          : exercise.acceptedAnswers.first;
      final kind=GermanAnswerFeedback.kindForIncorrect(exercise,wrong);
      expect(kind,isNotNull);
      expect(GermanListeningDetailEvidence.observes(exercise,kind!),isTrue);
    }
  });

  test('unknown, wrong-competency and impossible response mode records do not establish detail focus',(){
    final at=DateTime(2027,1,1,9);
    final session=GermanSessionResult(gradeLevel:GradeLevel.first,startedAt:at,
      finishedAt:at,taskResults:[
        for(final id in ['unknown-listen','g2-retell-order-card','g1-listen-red-pencil'])
          GermanTaskResult(taskId:id,competencyId:GermanCompetencyId.listeningComprehension,
            correctFirstTry:false,incorrectAttempts:1,responseMs:1000,
            firstMistakeKind:GermanMistakeKind.selectionMissing),
      ]);
    expect(GermanMistakeFocusAnalyzer.analyze(history:[session]).isEmpty,isTrue);
  });

  test('choice and missing marking form one observed detail focus, not a diagnosis of hearing',(){
    final at=DateTime(2027,1,1,9);final latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final choice=task('g1-listen-red-pencil');final marking=task('g1-listen-mark-park');
    final history=[
      evidence('g1-listen-mark-desk',at.subtract(const Duration(days:40))),
      evidence(choice.id,at,wrong:'blau'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence(choice.id,at.add(const Duration(hours:1)),wrong:'grün'));
    expect(focus().isEmpty,isTrue);
    history.add(evidence(marking.id,latest,wrong:'roter Ball',readAloud:true));
    expect(focus().isEmpty,isTrue);
    final actual=evidence(marking.id,latest,wrong:'roter Ball');
    expect(actual.taskResults.single.firstMistakeKind,GermanMistakeKind.selectionMissing);
    history.add(actual);
    expect(focus().patterns.single.kind,GermanMistakeKind.listening);
    expect(focus().patterns.single.listeningDetail,isTrue);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final guided=task('g1-listen-cat');final fresh=task('g1-listen-mark-breakfast');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(fresh)));
    expect(focus().priorityFor(task('g2-retell-order-card')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.first,competencyId:GermanCompetencyId.listeningComprehension,history:history,taskCount:4,now:now);
    expect(GermanListeningDetailEvidence.isGuided(round().first),isTrue);
    history.add(evidence('g1-listen-mark-trip-bag',latest.add(const Duration(minutes:5))));
    history.add(evidence(guided.id,latest.add(const Duration(minutes:10))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    history.add(evidence('g1-listen-dog',latest.add(const Duration(days:1,hours:1))));
    expect(focus().patterns.single.guidedEvidenceCount,2);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(GermanListeningDetailEvidence.isFullMarking(round().first),isTrue);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.listeningComprehension,history)],now:now).single;
    expect(insight.nextStep,contains('Wiederholtes Anhören bleibt erlaubt'));
    history.add(evidence(marking.id,latest.add(const Duration(days:2))));
    history.add(evidence('g2-retell-order-card',latest.add(const Duration(days:2))));
    history.add(evidence(fresh.id,latest.add(const Duration(days:2)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    // Earlier completed, early, and assisted sources are practice when
    // repeated, never first-recorded independent confirmation.
    for(final id in ['g1-listen-mark-desk','g1-listen-mark-trip-bag',fresh.id]){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2,hours:1))));
    }
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final planned=round().first;
    expect(GermanListeningDetailEvidence.isFullMarking(planned),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,planned),isTrue);
    history.add(evidence(planned.id,latest.add(const Duration(days:3))));
    history.add(evidence(planned.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final later=round().first;
    expect(GermanListeningDetailEvidence.isFullMarking(later),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,later),isTrue);
    expect(GermanListeningDetailEvidence.key(later),isNot(GermanListeningDetailEvidence.key(planned)));
    history.add(evidence(later.id,latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  test('exhausted previously recorded full marking pool cannot falsely confirm new evidence',(){
    final at=DateTime(2027,1,1,9);final latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:4));
    final old=GermanTaskCatalog.tasks.where(GermanListeningDetailEvidence.isFullMarking);
    final history=[
      for(final exercise in old)evidence(exercise.id,at.subtract(const Duration(days:40))),
      evidence('g1-listen-cat',at,wrong:'Hund'),
      evidence('g1-listen-dog',latest,wrong:'im Bett'),
      evidence('g1-listen-red-pencil',latest.add(const Duration(days:1))),
      for(final exercise in old)evidence(exercise.id,latest.add(const Duration(days:2))),
    ];
    final focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.single.guidedEvidenceCount,1);
    expect(focus.patterns.single.cleanEvidenceCount,0);
    for(final exercise in old){
      expect(GermanMistakeFocus.isFreshFor(focus.patterns.single,exercise),isFalse);
    }
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.listeningComprehension,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    expect(insight.nextStep,contains('Wiederholtes Anhören bleibt erlaubt'));
  });

  testWidgets('320px 200 percent actual audio choice, different marking errors, resume and independent new detail task', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final choice=task('g1-listen-red-pencil');final first=task('g1-listen-mark-park');
    final next=task('g1-listen-mark-breakfast');
    final pending=Completer<void>();final spoken=<String>[];
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[choice,first,next],
      speak:(text)async{spoken.add(text);if(spoken.length==1)await pending.future;},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    final replay=find.byKey(replayKey);
    await reveal(tester,replay);await tester.tap(replay);await tester.pump();
    expect(find.widgetWithText(FilledButton,'blau'),findsNothing);
    expect(find.text(choice.spokenText!),findsNothing);
    pending.complete();await tester.pumpAndSettle();
    await tap(tester,find.widgetWithText(FilledButton,'blau'));
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.listening);
    await tap(tester,find.widgetWithText(FilledButton,'rot'));
    expect(find.byKey(sheetKey),findsNothing);
    await tap(tester,replay);
    await tap(tester,option('roter Ball'));await tap(tester,find.byKey(submitKey));
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionMissing);
    final firstHint=GermanSupportCatalog.firstHintForTask(first,mistakeKind:GermanMistakeKind.selectionMissing);
    await reveal(tester,find.text(firstHint));expect(find.text(firstHint),findsOneWidget);
    await tap(tester,replay); // ordinary audio replay, not read-aloud diagnosis
    await tap(tester,option('gelbe Decke'));await tap(tester,option('blauer Eimer'));
    await tap(tester,find.byKey(submitKey));
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionExtra);
    expect(draft?.incorrectAttempts,2);
    final hint=GermanSupportCatalog.secondHintForTask(first,mistakeKind:GermanMistakeKind.selectionExtra);
    await reveal(tester,find.text(hint));
    final paragraph=tester.renderObject<RenderParagraph>(find.text(hint));
    for(final glyph in RegExp(r'\S').allMatches(hint)){
      final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
      expect(boxes,isNotEmpty);
      for(final box in boxes){
        expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
        expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
      }
    }
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    expect(saved.currentFirstMistakeKind,GermanMistakeKind.selectionMissing);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(hint));expect(find.text(hint),findsOneWidget);
    expect(find.text(first.spokenText!),findsNothing);
    await tap(tester,option('blauer Eimer'));await tap(tester,find.byKey(submitKey));
    await tap(tester,replay);
    for(final value in next.acceptedAnswers){await tap(tester,option(value));}
    await tap(tester,find.byKey(submitKey));
    expect(spoken,[choice.spokenText,first.spokenText,first.spokenText,next.spokenText]);
    expect(completed?.taskResults[0].firstMistakeKind,GermanMistakeKind.listening);
    expect(completed?.taskResults[1].firstMistakeKind,GermanMistakeKind.selectionMissing);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final observed=GermanMistakeFocusAnalyzer.analyze(history:[GermanSessionResult.fromJson(completed!.toJson())]);
    expect(observed.patterns.single.listeningDetail,isTrue);
    expect(observed.patterns.single.needsGuidedPractice,isTrue);
    expect(tester.takeException(),isNull);
  });
}
