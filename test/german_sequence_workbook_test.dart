import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_sequence_workbook.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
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
  test('all 24 written step sources retain original and vetted alternative sequences', () {
    final tasks = GermanTaskCatalog.tasks.where(GermanSequenceWorkbook.appliesTo).toList();
    expect(tasks, hasLength(24));
    for (final exercise in tasks) {
      final source = GermanSequenceWorkbook.sourceSteps(exercise);
      expect(source, unorderedEquals(exercise.choices));
      expect(exercise.accepts(source.join(' ')), isFalse, reason: exercise.id);
      for (final steps in GermanSequenceWorkbook.acceptedSteps(exercise)) {
        expect(steps, unorderedEquals(exercise.choices));
        expect(GermanSequenceWorkbook.classify(exercise, steps), isNull);
      }
    }
    final tea = task('g3-sequence-tea-order');
    expect(tea.accepts('Teebeutel in die Tasse legen. Wasser erhitzen. Heißes Wasser eingießen. Tee ziehen lassen.'), isTrue);
    expect(tea.accepts('Wasser erhitzen. Heißes Wasser eingießen. Teebeutel in die Tasse legen. Tee ziehen lassen.'), isTrue);
    expect(tea.accepts('Wasser erhitzen. Tee ziehen lassen. Teebeutel in die Tasse legen. Heißes Wasser eingießen.'), isFalse);
    final letter = task('g3-sequence-letter-order');
    expect(letter.acceptedAnswers, hasLength(12));
    expect(letter.accepts('Briefmarke aufkleben. Umschlag beschriften. Brief schreiben. Brief hineinlegen.'), isTrue);
    expect(letter.accepts('Brief hineinlegen. Brief schreiben. Umschlag beschriften. Briefmarke aufkleben.'), isFalse);
  });

  testWidgets('actual work-step sheet distinguishes beginning and dependency, resumes and transfers', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g3-sequence-tea-order');
    final next = task('g3-sequence-letter-order');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.third, tasks: [first, next], speak: (_) async {},
      draft: saved, onDraftChanged: (v) => draft = v, onComplete: (v) => completed = v,
    ));
    Future<void> clear() => tap(tester, find.widgetWithText(OutlinedButton, 'Neu ordnen'));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Tee zubereiten'), findsOneWidget);
    expect(find.byKey(const ValueKey('german-sequence-sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('german-sequence-row-0')), findsNothing);
    expect(find.text(first.acceptedAnswers.first), findsNothing);
    await order(tester, ['Tee ziehen lassen.', 'Wasser erhitzen.', 'Teebeutel in die Tasse legen.', 'Heißes Wasser eingießen.']);
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSequenceError, GermanSequenceError.beginning);
    expect(find.text(GermanSupportCatalog.firstHintForTask(first, sequenceError: GermanSequenceError.beginning)), findsOneWidget);
    await clear();
    await order(tester, ['Wasser erhitzen.', 'Tee ziehen lassen.', 'Teebeutel in die Tasse legen.', 'Heißes Wasser eingießen.']);
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSequenceError, GermanSequenceError.laterDependency);
    final hint = GermanSupportCatalog.secondHintForTask(first, sequenceError: GermanSequenceError.laterDependency);
    expect(find.text(hint), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    expect(GermanRoundDraft.fromJson(draft!.toJson()..remove('currentSequenceError')).currentSequenceError, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('german-sequence-row-1')),
      matching: find.text('Tee ziehen lassen.')), findsOneWidget);
    await clear();
    await order(tester, ['Teebeutel in die Tasse legen.', 'Wasser erhitzen.', 'Heißes Wasser eingießen.', 'Tee ziehen lassen.']);
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSequenceError, isNull);
    await order(tester, ['Briefmarke aufkleben.', 'Umschlag beschriften.', 'Brief schreiben.', 'Brief hineinlegen.']);
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.first.firstMistakeKind, GermanMistakeKind.textSequence);
    expect(completed?.taskResults.first.incorrectAttempts, 2);
    expect(completed?.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('320px 200 percent full work-step glyphs in neutral assessment', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g4-sequence-chart-order');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.fourth, tasks: [exercise], speak: (_) async {},
      supportEnabled: false, sessionKind: GermanSessionKind.assessment,
      onComplete: (v) => completed = v,
    )));
    await tester.pumpAndSettle();
    await order(tester, GermanSequenceWorkbook.acceptedSteps(exercise).first);
    final row = find.byKey(const ValueKey('german-sequence-row-3'));
    await reveal(tester, row, delta: -100);
    const text = 'Titel und Beschriftung ergänzen.';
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
    expect(find.text('Denkhinweis'), findsNothing);
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
}
