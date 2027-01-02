import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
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
    await tester.scrollUntilVisible(target, delta, scrollable: find.byType(Scrollable).first);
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
void main() {
  test('49 audio marking sources retain original pairs and distinct family-specific hints', () {
    final tasks = GermanTaskCatalog.tasks.where((t) => t.usesListeningMarkingWorkbook).toList();
    expect(tasks, hasLength(49));
    for (final competency in [GermanCompetencyId.listeningComprehension, GermanCompetencyId.conversationRules, GermanCompetencyId.listeningMainIdeas, GermanCompetencyId.discussionReasoning]) {
      final family = tasks.where((t)=>t.competencyId==competency).toList();
      expect(family,hasLength(competency==GermanCompetencyId.listeningMainIdeas?13:12));
      for(final exercise in family){
        expect(exercise.acceptedAnswers.length,2);
        expect(exercise.acceptsSelection(exercise.acceptedAnswers),isTrue);
        expect(GermanListeningOrderWorkbook.requiresPlayback(exercise),isTrue);
        expect(exercise.prompt,isNot(exercise.spokenText));
      }
      final firsts=<String>{}; final seconds=<String>{};
      for(final kind in [GermanMistakeKind.selectionMissing,GermanMistakeKind.selectionExtra,GermanMistakeKind.selectionSwap]){
        final first=GermanSupportCatalog.firstHintForTask(family.first,mistakeKind:kind);
        final second=GermanSupportCatalog.secondHintForTask(family.first,mistakeKind:kind);
        expect(first,isNot(second));
        expect(first,isNot(contains(family.first.spokenText!)));
        expect(second,isNot(contains(family.first.spokenText!)));
        firsts.add(first); seconds.add(second);
      }
      expect(firsts,hasLength(3));expect(seconds,hasLength(3));
    }
  });

  testWidgets('audio gate waits, retries failed playback and never shows script', (tester) async {
    final exercise=task('g1-listen-mark-park');
    final pending=Completer<void>();
    final spoken=<String>[];
    GermanRoundDraft? draft;
    final semantics=tester.ensureSemantics();
    try {
      await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
        gradeLevel:GradeLevel.first,tasks:[exercise],
        speak:(text)async {spoken.add(text);if(spoken.length==1)throw StateError('audio unavailable');await pending.future;},
        onDraftChanged:(v)=>draft=v,
      )));
      await tester.pumpAndSettle();
      final replay=find.byKey(replayKey);
      expect(find.byKey(sheetKey),findsNothing);
      expect(option(exercise.choices.first),findsNothing);
      await tap(tester,replay);
      expect(find.byKey(const ValueKey('german-listening-order-playback-error')),findsOneWidget);
      await reveal(tester,replay);
      await tester.tap(replay);await tester.pump();
      expect(find.byKey(sheetKey),findsNothing);
      expect(find.text(exercise.spokenText!),findsNothing);
      pending.complete();await tester.pumpAndSettle();
      expect(spoken,[exercise.spokenText,exercise.spokenText]);
      expect(find.byKey(sheetKey),findsOneWidget);
      expect(find.text(exercise.spokenText!),findsNothing);
      expect(find.bySemanticsLabel(exercise.spokenText!),findsNothing);
      expect(draft?.currentListeningOrderPlayed,isTrue);
    } finally {semantics.dispose();}
  });

  testWidgets('actual missing and extra information, resume and independent new auditory task', (tester) async {
    tester.view.physicalSize=const Size(800,1400);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g1-listen-mark-park');
    final next=task('g1-listen-mark-breakfast');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    final spoken=<String>[];
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[first,next],speak:(text)async {spoken.add(text);},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,find.byKey(replayKey));
    await tap(tester,option('roter Ball'));
    await tap(tester,find.byKey(submitKey));
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionMissing);
    expect(find.text('Eine gesuchte Information fehlt noch.'),findsOneWidget);
    expect(find.text(GermanSupportCatalog.firstHintForTask(first,mistakeKind:GermanMistakeKind.selectionMissing)),findsOneWidget);
    await tap(tester,option('gelbe Decke'));await tap(tester,option('blauer Eimer'));
    await tap(tester,find.byKey(submitKey));
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionExtra);
    expect(find.text('Nicht jede Markierung passt zu dem, was gefragt und wirklich gesagt wurde.'),findsOneWidget);
    final hint=GermanSupportCatalog.secondHintForTask(first,mistakeKind:GermanMistakeKind.selectionExtra);
    expect(find.text(hint),findsOneWidget);
    final saved=GermanRoundDraft.fromJson(draft!.toJson()..remove('currentListeningOrderPlayed'));
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    expect(find.byKey(sheetKey),findsOneWidget);
    expect(find.text(hint),findsOneWidget);
    final label=tester.widget<Text>(find.descendant(of:option('blauer Eimer'),matching:find.text('blauer Eimer')));
    expect(label.style?.decoration,TextDecoration.underline);
    await tap(tester,option('blauer Eimer'));await tap(tester,find.byKey(submitKey));
    expect(find.byKey(sheetKey),findsNothing);
    await tap(tester,find.byKey(replayKey));
    for(final value in next.acceptedAnswers){await tap(tester,option(value));}
    await tap(tester,find.byKey(submitKey));
    expect(spoken,[first.spokenText,next.spokenText]);
    expect(completed?.taskResults.first.firstMistakeKind,GermanMistakeKind.selectionMissing);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });

  testWidgets('complete hearing marking glyphs at 320px 200 percent, no assessment hint', (tester) async {
    tester.view.physicalSize=const Size(320,640);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g4-listen-main-mark-sleep');
    final spoken=<String>[];
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},
      autoSpeak:(text)async {spoken.add(text);},supportEnabled:false,
      sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(spoken,[exercise.spokenText]);
    expect(find.text(exercise.spokenText!),findsNothing);
    for(final value in exercise.choices){
      await reveal(tester,option(value));
      final paragraph=tester.renderObject<RenderParagraph>(find.descendant(of:option(value),matching:find.text(value)));
      expect(paragraph.maxLines,isNull);
      for(final glyph in RegExp(r'\S').allMatches(value)){
        final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
        expect(boxes,isNotEmpty);
        for(final box in boxes){
          expect(box.left,greaterThanOrEqualTo(-1));
          expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
          expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
        }
      }
    }
    for(final value in exercise.acceptedAnswers){await tap(tester,option(value));}
    expect(find.text('Denkhinweis'),findsNothing);
    await tap(tester,find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
