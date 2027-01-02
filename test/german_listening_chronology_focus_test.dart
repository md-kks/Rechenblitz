import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_listening_chronology_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_answer_feedback.dart';
import 'package:rechenblitz/subjects/german/german_learning_insight.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_sequence_workbook.dart';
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
  return GermanSessionResult(gradeLevel:exercise.recommendedFromGrade,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong))]);
}
String wrongOrder(GermanTask exercise) {
  final canonical=GermanListeningOrderWorkbook.canonical(exercise)!;
  return [canonical[1],canonical[0],canonical[2]].join(' ');
}
String wrongChoice(GermanTask exercise)=>exercise.choices.firstWhere((v)=>!exercise.accepts(v));

void main(){
  test('only explicit chronology choices and complete event orders qualify',(){
    final all=GermanTaskCatalog.forCompetency(GermanCompetencyId.oralRetelling);
    expect(all,hasLength(32));
    expect(all.where(GermanListeningChronologyEvidence.isGuided),hasLength(3));
    expect(all.where(GermanListeningChronologyEvidence.isCompleteOrder),hasLength(24));
    expect(all.where(GermanListeningChronologyEvidence.appliesTo)
        .map(GermanListeningChronologyEvidence.key).toSet(),hasLength(22));
    for(final exercise in all.where(GermanListeningChronologyEvidence.appliesTo)){
      final answer=GermanListeningChronologyEvidence.isGuided(exercise)?wrongChoice(exercise):wrongOrder(exercise);
      final kind=GermanAnswerFeedback.kindForIncorrect(exercise,answer);
      expect(GermanListeningChronologyEvidence.observes(exercise,kind!),isTrue,reason:exercise.id);
      expect(GermanListeningOrderWorkbook.requiresPlayback(exercise),isTrue);
    }
    for(final id in ['g2-retell-important','g2-retell-ending','g2-retell-seed','g3-retell-missed-bus']){
      expect(GermanListeningChronologyEvidence.appliesTo(task(id)),isFalse);
      expect(GermanListeningChronologyEvidence.isRecordedSource(task(id)),isTrue);
    }
    final exercise=task('g2-retell-order-card');
    final canonical=GermanListeningOrderWorkbook.canonical(exercise)!;
    expect(GermanAnswerFeedback.forIncorrect(exercise,wrongOrder(exercise)),contains('erste Ereignis'));
    expect(GermanAnswerFeedback.forIncorrect(exercise,[canonical[0],canonical[2],canonical[1]].join(' ')),contains('Der Anfang passt'));
  });

  test('chronology focus counts distinct sources and only unseen delayed full orders',(){
    final at=DateTime(2027,1,1,9);final latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final choice=task('g2-retell-scarf'), order=task('g2-retell-order-card');
    final history=[
      evidence('g2-retell-seed',at.subtract(const Duration(days:40))),
      evidence(choice.id,at,wrong:wrongChoice(choice)),
      evidence('g2-retell-order-glove',at.add(const Duration(hours:1)),wrong:wrongOrder(task('g2-retell-order-glove'))),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue); // near paraphrase is not recurrent distinct evidence
    history.add(evidence(order.id,latest,wrong:wrongOrder(order),readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence(order.id,latest,wrong:wrongOrder(order)));
    expect(focus().patterns.single.listeningChronology,isTrue);
    expect(focus().patterns.single.listeningDetail,isFalse);
    expect(focus().priorityFor(task('g3-present-order-book')),0);
    expect(focus().priorityFor(task('g2-retell-important')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.third,competencyId:GermanCompetencyId.oralRetelling,history:history,taskCount:4,now:now);
    expect(GermanListeningChronologyEvidence.isGuided(round().first),isTrue);
    final guided=round().first;
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    history.add(evidence('g2-retell-order-boat',latest.add(const Duration(hours:11))));
    history.add(evidence('g2-retell-order-puddle',latest.add(const Duration(days:1,hours:1)),readAloud:true));
    history.add(evidence('g2-retell-important',latest.add(const Duration(days:2))));
    for(final id in ['g2-retell-order-seed','g2-retell-order-seedling','g2-retell-order-boat','g2-retell-order-puddle','g3-retell-order-key','g2-retell-order-glove',order.id]){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse,reason:id);
      history.add(evidence(id,latest.add(const Duration(days:2,hours:1))));
    }
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final first=round().first;
    expect(GermanListeningChronologyEvidence.isCompleteOrder(first),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,first),isTrue);
    history.add(evidence(first.id,latest.add(const Duration(days:3))));
    history.add(evidence(first.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final second=round().first;
    expect(GermanListeningChronologyEvidence.isCompleteOrder(second),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,second),isTrue);
    expect(GermanListeningChronologyEvidence.key(second),isNot(GermanListeningChronologyEvidence.key(first)));
    history.add(evidence(second.id,latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  test('exhausted complete order pool does not claim new transfer',(){
    final at=DateTime(2027,1,1,9);final latest=at.add(const Duration(days:1));
    final old=GermanTaskCatalog.tasks.where(GermanListeningChronologyEvidence.isCompleteOrder);
    final history=[
      for(final exercise in old)evidence(exercise.id,at.subtract(const Duration(days:40))),
      evidence('g2-retell-scarf',at,wrong:wrongChoice(task('g2-retell-scarf'))),
      evidence('g2-retell-trip',latest,wrong:wrongChoice(task('g2-retell-trip'))),
      evidence('g3-retell-project-sequence',latest.add(const Duration(days:1))),
      for(final exercise in old)evidence(exercise.id,latest.add(const Duration(days:2))),
    ];
    final now=latest.add(const Duration(days:4));
    final focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.single.guidedEvidenceCount,1);
    expect(focus.patterns.single.cleanEvidenceCount,0);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.oralRetelling,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    expect(insight.nextStep,contains('Wiederholtes Anhören bleibt erlaubt'));
  });

  testWidgets('actual narrow chronology mistakes, replay, raw draft and independent follow-up',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final choice=task('g2-retell-trip'), order=task('g2-retell-order-card'), next=task('g2-retell-order-boat');
    final canonical=GermanListeningOrderWorkbook.canonical(order)!;
    final pending=Completer<void>();final spoken=<String>[];
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[choice,order,next],
      speak:(text)async{spoken.add(text);if(spoken.length==1)await pending.future;},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final replay=find.byKey(replayKey), submit=find.byKey(const ValueKey('german-word-order-submit'));
    Future<void> put(List<String> values)async{
      for(final value in values){await tap(tester,find.widgetWithText(FilledButton,value));}
      await tap(tester,submit);
    }
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await reveal(tester,replay);await tester.tap(replay);await tester.pump();
    expect(find.widgetWithText(FilledButton,wrongChoice(choice)),findsNothing);
    expect(find.text(choice.spokenText!),findsNothing);
    pending.complete();await tester.pumpAndSettle();
    await tap(tester,find.widgetWithText(FilledButton,wrongChoice(choice)));
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.listening);
    await tap(tester,find.widgetWithText(FilledButton,choice.acceptedAnswers.single));
    await tap(tester,replay);
    await put([canonical[1],canonical[0],canonical[2]]);
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.textSequence);
    final first=find.text('Noch nicht. Das gewählte erste Ereignis passt nicht zum Anfang der Geschichte.');
    await reveal(tester,first);expect(first,findsOneWidget);
    await tap(tester,replay);
    await tap(tester,find.widgetWithText(OutlinedButton,'Neu ordnen'));
    await put([canonical[0],canonical[2],canonical[1]]);
    final second=find.text('Der Anfang passt. Prüfe, welches Ereignis danach und welches zuletzt geschieht.');
    await reveal(tester,second);expect(second,findsOneWidget);
    final hint=GermanSupportCatalog.sequenceWorkbookHint(order,GermanSequenceError.laterDependency,second:true)!;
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
    expect(saved.currentOrderedWords,[canonical[0],canonical[2],canonical[1]]);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(hint));expect(find.text(hint),findsOneWidget);
    expect(find.text(order.spokenText!),findsNothing);
    await tap(tester,find.widgetWithText(OutlinedButton,'Neu ordnen'));
    await put(canonical);
    await tap(tester,replay);
    await put(GermanListeningOrderWorkbook.canonical(next)!);
    expect(spoken,[choice.spokenText,order.spokenText,order.spokenText,next.spokenText]);
    expect(completed?.taskResults[0].firstMistakeKind,GermanMistakeKind.listening);
    expect(completed?.taskResults[1].firstMistakeKind,GermanMistakeKind.textSequence);
    expect(completed?.taskResults[1].incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final observed=GermanMistakeFocusAnalyzer.analyze(history:[GermanSessionResult.fromJson(completed!.toJson())]);
    expect(observed.patterns.single.listeningChronology,isTrue);
    expect(observed.patterns.single.cleanEvidenceCount,0);
    expect(tester.takeException(),isNull);
  });
}
