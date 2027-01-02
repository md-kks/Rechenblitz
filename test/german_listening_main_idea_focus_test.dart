import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_listening_main_idea_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_answer_feedback.dart';
import 'package:rechenblitz/subjects/german/german_learning_insight.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_listening_choice_workbook.dart';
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
  return GermanSessionResult(gradeLevel:GradeLevel.fourth,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong))]);
}
void main(){
  test('twenty actual main-idea sources and distinctly mentioned peripheral information',(){
    final all=GermanTaskCatalog.tasks.where(GermanListeningMainIdeaEvidence.appliesTo).toList();
    expect(all.where(GermanListeningMainIdeaEvidence.isGuided),hasLength(7));
    expect(all.where(GermanListeningMainIdeaEvidence.isFullMarking),hasLength(13));
    expect(all.map(GermanListeningMainIdeaEvidence.key).toSet(),hasLength(20));
    for(final exercise in all){
      expect(exercise.recommendedFromGrade,GradeLevel.fourth);
      expect(GermanListeningOrderWorkbook.requiresPlayback(exercise),isTrue);
      final wrong=exercise.interaction==GermanTaskInteraction.listeningChoice
          ? exercise.choices.firstWhere((v)=>!exercise.accepts(v)) : exercise.acceptedAnswers.first;
      expect(GermanListeningMainIdeaEvidence.observes(exercise,GermanAnswerFeedback.kindForIncorrect(exercise,wrong)!),isTrue);
    }
    final choice=task('g4-listen-mainidea-food-donation');
    expect(choice.spokenText,contains('Der Karton ist braun.'));
    expect(GermanListeningChoiceWorkbook.classify(choice,'Der Karton ist braun.'),GermanListeningChoiceError.mentionedDetail);
    expect(GermanListeningChoiceWorkbook.classify(choice,'Die Klasse sammelt Spielzeug.'),GermanListeningChoiceError.wrongMessage);
    final marking=task('g4-listen-main-mark-paper');
    expect(marking.spokenText,contains('blaue Kiste'));
    final core=marking.acceptedAnswers.join(' · ');
    expect(GermanAnswerFeedback.forIncorrect(marking,'$core · Die Kiste ist blau.'),contains('wirklich gesagt'));
    expect(GermanAnswerFeedback.forIncorrect(marking,'$core · Jedes Kind hat einen eigenen Papierkorb.'),contains('kam im Hörtext nicht vor'));
    expect(marking.acceptsSelection(marking.acceptedAnswers),isTrue);
  });

  test('main-idea observed errors do not mix with detail hearing; only first-recorded full marking confirms',(){
    final at=DateTime(2027,1,1,9);final latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final choice=task('g4-listen-mainidea-food-donation');final marking=task('g4-listen-main-mark-paper');
    final history=[
      evidence('g4-listen-main-mark-plastic',at.subtract(const Duration(days:40))),
      evidence(choice.id,at,wrong:'Der Karton ist braun.'),
      evidence('g1-listen-red-pencil',at.add(const Duration(hours:1)),wrong:'blau'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence(marking.id,latest,wrong:marking.acceptedAnswers.first,readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence(marking.id,latest,wrong:marking.acceptedAnswers.first));
    expect(focus().patterns.single.listeningMainIdea,isTrue);
    expect(focus().patterns.single.listeningDetail,isFalse);
    final guided=task('g4-listen-mainidea-museum');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().priorityFor(task('g1-listen-mark-park')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.listeningMainIdeas,history:history,taskCount:4,now:now);
    expect(GermanListeningMainIdeaEvidence.isGuided(round().first),isTrue);
    history.add(evidence('g4-listen-main-mark-reading',latest.add(const Duration(minutes:5))));
    history.add(evidence(guided.id,latest.add(const Duration(minutes:10))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    history.add(evidence('g4-listen-mainidea-trip',latest.add(const Duration(days:1,hours:1))));
    expect(focus().patterns.single.guidedEvidenceCount,2);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence('g4-listen-main-mark-breakfast',latest.add(const Duration(days:2)),readAloud:true));
    for(final id in ['g4-listen-main-mark-plastic','g4-listen-main-mark-reading','g4-listen-main-mark-breakfast',marking.id]){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2,hours:1))));
    }
    history.add(evidence('g1-listen-mark-park',latest.add(const Duration(days:2,hours:2))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final first=round().first;
    expect(GermanListeningMainIdeaEvidence.isFullMarking(first),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,first),isTrue);
    history.add(evidence(first.id,latest.add(const Duration(days:3))));
    history.add(evidence(first.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final second=round().first;
    expect(GermanListeningMainIdeaEvidence.isFullMarking(second),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,second),isTrue);
    expect(second.spokenText,isNot(first.spokenText));
    history.add(evidence(second.id,latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  test('exhausted main-idea pool cannot clear by old recorded sources',(){
    final at=DateTime(2027,1,1,9);final latest=at.add(const Duration(days:1));
    final old=GermanTaskCatalog.tasks.where(GermanListeningMainIdeaEvidence.isFullMarking);
    final history=[
      for(final exercise in old)evidence(exercise.id,at.subtract(const Duration(days:40))),
      evidence('g4-listen-mainidea-food-donation',at,wrong:'Der Karton ist braun.'),
      evidence('g4-listen-mainidea-museum',latest,wrong:task('g4-listen-mainidea-museum').choices[1]),
      evidence('g4-listen-mainidea-trip',latest.add(const Duration(days:1))),
      for(final exercise in old)evidence(exercise.id,latest.add(const Duration(days:2))),
    ];
    final now=latest.add(const Duration(days:4));
    final focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.single.guidedEvidenceCount,1);
    expect(focus.patterns.single.cleanEvidenceCount,0);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.listeningMainIdeas,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    expect(insight.nextStep,contains('Wiederholtes Anhören bleibt erlaubt'));
  });

  testWidgets('actual narrow true detail versus absent detail, replay, raw draft and independent follow-up', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final choice=task('g4-listen-mainidea-food-donation');final marking=task('g4-listen-main-mark-paper');
    final next=task('g4-listen-main-mark-trees');
    final pending=Completer<void>();final spoken=<String>[];
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[choice,marking,next],
      speak:(text)async{spoken.add(text);if(spoken.length==1)await pending.future;},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    final replay=find.byKey(replayKey);
    await reveal(tester,replay);await tester.tap(replay);await tester.pump();
    expect(find.widgetWithText(FilledButton,choice.choices[1]),findsNothing);
    expect(find.text(choice.spokenText!),findsNothing);
    pending.complete();await tester.pumpAndSettle();
    await tap(tester,find.widgetWithText(FilledButton,choice.choices[1]));
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.listening);
    final firstHint=GermanListeningChoiceWorkbook.guidance(GermanListeningChoiceError.mentionedDetail)!.$2;
    await reveal(tester,find.text(firstHint));expect(find.text(firstHint),findsOneWidget);
    await tap(tester,find.widgetWithText(FilledButton,choice.choices[2]));
    final secondHint=GermanListeningChoiceWorkbook.guidance(GermanListeningChoiceError.wrongMessage)!.$3;
    await reveal(tester,find.text(secondHint));expect(find.text(secondHint),findsOneWidget);
    await tap(tester,find.widgetWithText(FilledButton,choice.acceptedAnswers.single));
    await tap(tester,replay);
    for(final value in marking.acceptedAnswers){await tap(tester,option(value));}
    await tap(tester,option('Die Kiste ist blau.'));await tap(tester,find.byKey(submitKey));
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionExtra);
    final trueDetail=find.text('Eine markierte Nebenangabe wurde wirklich gesagt, gehört aber nicht zu den Hauptaussagen.');
    await reveal(tester,trueDetail);expect(trueDetail,findsOneWidget);
    await tap(tester,replay);
    await tap(tester,option('Die Kiste ist blau.'));
    await tap(tester,option('Jedes Kind hat einen eigenen Papierkorb.'));
    await tap(tester,find.byKey(submitKey));
    final absent=find.text('Eine markierte Angabe kam im Hörtext nicht vor. Prüfe die Hauptaussagen.');
    await reveal(tester,absent);expect(absent,findsOneWidget);
    final hint=GermanSupportCatalog.secondHintForTask(marking,mistakeKind:GermanMistakeKind.selectionExtra);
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
    expect(saved.currentFirstMistakeKind,GermanMistakeKind.selectionExtra);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(hint));expect(find.text(hint),findsOneWidget);
    expect(find.text(marking.spokenText!),findsNothing);
    await tap(tester,option('Jedes Kind hat einen eigenen Papierkorb.'));await tap(tester,find.byKey(submitKey));
    await tap(tester,replay);
    for(final value in next.acceptedAnswers){await tap(tester,option(value));}
    await tap(tester,find.byKey(submitKey));
    expect(spoken,[choice.spokenText,marking.spokenText,marking.spokenText,next.spokenText]);
    expect(completed?.taskResults[0].firstMistakeKind,GermanMistakeKind.listening);
    expect(completed?.taskResults[1].firstMistakeKind,GermanMistakeKind.selectionExtra);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final observed=GermanMistakeFocusAnalyzer.analyze(history:[GermanSessionResult.fromJson(completed!.toJson())]);
    expect(observed.patterns.single.listeningMainIdea,isTrue);
    expect(tester.takeException(),isNull);
  });
}
