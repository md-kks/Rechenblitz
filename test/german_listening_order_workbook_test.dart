import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_sequence_workbook.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const sheetKey = ValueKey('german-listening-order-sheet');
const replayKey = ValueKey('german-listening-replay');
const submitKey = ValueKey('german-word-order-submit');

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
Future<void> order(WidgetTester tester, List<String> pieces) async {
  for (final piece in pieces) {
    await tap(tester, find.widgetWithText(FilledButton, piece));
  }
}
void main() {
  test('36 exact hearing sequences retain all source answers, provided summaries never pre-order answer', () {
    final tasks = GermanTaskCatalog.tasks.where(GermanListeningOrderWorkbook.appliesTo).toList();
    expect(tasks, hasLength(36));
    expect(tasks.where((t) => t.competencyId == GermanCompetencyId.oralRetelling), hasLength(24));
    expect(tasks.where((t) => t.competencyId == GermanCompetencyId.presentationStructure), hasLength(12));
    for (final exercise in tasks) {
      final original = GermanListeningOrderWorkbook.canonical(exercise)!;
      expect(original.join(' '), exercise.acceptedAnswers.single);
      expect(original, unorderedEquals(exercise.choices));
      final mixed = GermanListeningOrderWorkbook.mixed(exercise, original);
      expect(mixed, unorderedEquals(original));
      expect(exercise.accepts(mixed.join(' ')), isFalse);
      expect(GermanListeningOrderWorkbook.classify(exercise, original), isNull);
      expect(GermanListeningOrderWorkbook.classify(exercise, original.reversed.toList()), GermanSequenceError.beginning);
      expect(GermanListeningOrderWorkbook.classify(exercise,[original.first,original.last,original[1]]), GermanSequenceError.laterDependency);
    }
  });

  testWidgets('audio gate waits for callback, retries failure, never shows script', (tester) async {
    final exercise = task('g2-retell-order-card');
    final pending = Completer<void>();
    final spoken = <String>[];
    GermanRoundDraft? draft;
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(MaterialApp(home: GermanTrainingScreen(
        gradeLevel: GradeLevel.second, tasks: [exercise],
        speak: (text) async {
          spoken.add(text);
          if (spoken.length == 1) throw StateError('audio unavailable');
          await pending.future;
        },
        onDraftChanged: (v) => draft = v,
      )));
      await tester.pumpAndSettle();
      final replay = find.byKey(replayKey);
      expect(find.byKey(sheetKey), findsNothing);
      expect(find.text(exercise.choices.first), findsNothing);
      await tap(tester, replay);
      expect(find.byKey(const ValueKey('german-listening-order-playback-error')), findsOneWidget);
      expect(find.byKey(sheetKey), findsNothing);
      await reveal(tester, replay);
      await tester.tap(replay);
      await tester.pump();
      expect(find.byKey(sheetKey), findsNothing);
      expect(find.text(exercise.spokenText!), findsNothing);
      pending.complete();
      await tester.pumpAndSettle();
      expect(spoken, [exercise.spokenText, exercise.spokenText]);
      expect(find.byKey(sheetKey), findsOneWidget);
      expect(find.text(exercise.spokenText!), findsNothing);
      expect(find.bySemanticsLabel(exercise.spokenText!), findsNothing);
      expect(draft?.currentListeningOrderPlayed, isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('hearing sequence actual errors, restore and independent presentation transfer', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g2-retell-order-card');
    final next = task('g3-present-order-bees');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    final spoken = <String>[];
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.third, tasks: [first, next], speak: (text) async => spoken.add(text),
      draft: saved, onDraftChanged: (v) => draft = v, onComplete: (v) => completed = v,
    ));
    Future<void> clear() => tap(tester, find.widgetWithText(OutlinedButton, 'Neu ordnen'));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(replayKey));
    await order(tester, [first.choices.last, first.choices.first, first.choices[1]]);
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSequenceError, GermanSequenceError.beginning);
    expect(find.text(GermanSupportCatalog.firstHintForTask(first, sequenceError: GermanSequenceError.beginning)), findsOneWidget);
    await clear();
    await order(tester, [first.choices.first, first.choices.last, first.choices[1]]);
    await tap(tester, find.byKey(submitKey));
    final hint = GermanSupportCatalog.secondHintForTask(first, sequenceError: GermanSequenceError.laterDependency);
    expect(draft?.currentSequenceError, GermanSequenceError.laterDependency);
    expect(find.text(hint), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson()..remove('currentListeningOrderPlayed'));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('german-listening-order-row-1')),
      matching: find.text(first.choices.last)), findsOneWidget);
    expect(find.text(first.spokenText!), findsNothing);
    await clear();
    await order(tester, GermanListeningOrderWorkbook.canonical(first)!);
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentListeningOrderPlayed, isFalse);
    expect(find.byKey(sheetKey), findsNothing);
    await tap(tester, find.byKey(replayKey));
    await order(tester, GermanListeningOrderWorkbook.canonical(next)!);
    await tap(tester, find.byKey(submitKey));
    expect(spoken, [first.spokenText, next.spokenText]);
    expect(completed?.taskResults.first.firstMistakeKind, GermanMistakeKind.textSequence);
    expect(completed?.taskResults.first.incorrectAttempts, 2);
    expect(completed?.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('autoplay and 320px 200 percent complete summary glyphs, neutral assessment', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g3-retell-order-rainbow-test');
    final spoken = <String>[];
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.third, tasks: [exercise], speak: (_) async {},
      autoSpeak: (text) async => spoken.add(text),
      supportEnabled: false, sessionKind: GermanSessionKind.assessment,
      onComplete: (v) => completed = v,
    )));
    await tester.pumpAndSettle();
    expect(spoken, [exercise.spokenText]);
    await order(tester, GermanListeningOrderWorkbook.canonical(exercise)!);
    final row = find.byKey(const ValueKey('german-listening-order-row-0'));
    await reveal(tester, row, delta: -100);
    final text = exercise.choices.first;
    final paragraph = tester.renderObject<RenderParagraph>(find.descendant(of: row, matching: find.text(text)));
    expect(paragraph.maxLines, isNull);
    expect(paragraph.overflow, TextOverflow.visible);
    for (final glyph in RegExp(r'\S').allMatches(text)) {
      final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: glyph.start, extentOffset: glyph.end));
      expect(boxes, isNotEmpty);
      for (final box in boxes) {
        expect(box.left, greaterThanOrEqualTo(-1));
        expect(box.right, lessThanOrEqualTo(paragraph.size.width + 1));
        expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 1));
      }
    }
    expect(find.text(exercise.spokenText!), findsNothing);
    expect(find.text('Denkhinweis'), findsNothing);
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
}
