import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_compound_error.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) =>
    GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);

const resultKey = ValueKey('german-word-builder-result');
const fieldKey = ValueKey('german-compound-workbook');
const submitKey = ValueKey('german-word-builder-submit');

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target, 100, scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  final visible = tester.getRect(target).intersect(
    tester.getRect(find.byType(Scrollable).first),
  );
  expect(visible.isEmpty, isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}

Future<void> choose(WidgetTester tester, String part) =>
    tap(tester, find.widgetWithText(FilledButton, part));

List<String> selectedParts(WidgetTester tester) {
  final wrap = find.byKey(const ValueKey('german-compound-parts'));
  if (wrap.evaluate().isEmpty) return <String>[];
  return tester.widgetList<Text>(
    find.descendant(of: wrap, matching: find.byType(Text)),
  ).map((text) => text.data!).toList();
}

void expectGlyphs(WidgetTester tester, Finder textFinder, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(textFinder);
  expect(paragraph.maxLines, isNull);
  expect(paragraph.overflow, TextOverflow.visible);
  for (final glyph in RegExp(r'\S').allMatches(text)) {
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: glyph.start, extentOffset: glyph.end),
    );
    expect(boxes, isNotEmpty);
    for (final box in boxes) {
      expect(box.left, greaterThanOrEqualTo(-1));
      expect(box.right, lessThanOrEqualTo(paragraph.size.width + 1));
      expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 1));
    }
  }
}

void main() {
  test('all 24 authored compounds keep their complete spelling and part structure', () {
    final tasks = GermanTaskCatalog.tasks.where(GermanCompoundAnalysis.appliesTo).toList();
    expect(tasks, hasLength(24));
    for (final exercise in tasks) {
      // These catalog entries all have one authored distractor at the end.
      final parts = exercise.choices.take(exercise.choices.length - 1).toList();
      expect(parts.join(), exercise.acceptedAnswers.single, reason: exercise.id);
      expect(exercise.accepts(parts.join()), isTrue);
      expect(GermanCompoundAnalysis.classify(exercise, parts), isNull);
      expect(
        GermanCompoundAnalysis.classify(exercise, parts.take(parts.length - 1).toList()),
        GermanCompoundError.incomplete,
        reason: exercise.id,
      );
      expect(
        GermanCompoundAnalysis.classify(exercise, parts.reversed.toList()),
        GermanCompoundError.order,
        reason: exercise.id,
      );
      expect(
        GermanCompoundAnalysis.classify(exercise, <String>[...parts, exercise.choices.last]),
        GermanCompoundError.otherParts,
        reason: exercise.id,
      );
    }
    expect(task('g4-compound-build-flashlight-battery').acceptedAnswers.single,
        'Taschenlampenbatterie');
    expect(task('g4-compound-build-library-card').acceptedAnswers.single,
        'Schulbibliotheksausweis');
    const ambiguous = GermanTask(
      id: 'ambiguous',
      competencyId: GermanCompetencyId.compoundWords,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Baue das Wort.',
      prompt: 'ein Test',
      interaction: GermanTaskInteraction.wordBuilder,
      acceptedAnswers: <String>['Abc'],
      choices: <String>['A', 'bc', 'Ab', 'c'],
    );
    expect(GermanCompoundAnalysis.classify(ambiguous, <String>['A']), isNull);
  });

  test('three observed compound errors have distinct two-stage non-answer hints', () {
    final exercise = task('g4-compound-build-garden-tap');
    final first = <String>{};
    final second = <String>{};
    for (final error in GermanCompoundError.values) {
      final a = GermanSupportCatalog.firstHintForTask(exercise, compoundError: error);
      final b = GermanSupportCatalog.secondHintForTask(exercise, compoundError: error);
      expect(a, isNot(b));
      expect(a, isNot(contains(exercise.acceptedAnswers.single)));
      expect(b, isNot(contains(exercise.acceptedAnswers.single)));
      first.add(a);
      second.add(b);
    }
    expect(first, hasLength(3));
    expect(second, hasLength(3));
  });

  test('compound hint subtype is optional in v1 draft JSON', () {
    final date = DateTime(2026, 12, 31);
    final draft = GermanRoundDraft(
      gradeLevel: GradeLevel.fourth,
      taskIds: <String>['g4-compound-build-garden-tap'],
      currentIndex: 0,
      startedAt: date,
      updatedAt: date,
      completedResults: const <GermanTaskResult>[],
      incorrectAttempts: 1,
      currentFirstMistakeKind: GermanMistakeKind.wordBuilding,
      currentLastMistakeKind: GermanMistakeKind.wordBuilding,
      currentCompoundError: GermanCompoundError.order,
      currentOrderedWords: const <String>['garten', 'Schul', 'wasser', 'hahn'],
    );
    final legacy = draft.toJson()..remove('currentCompoundError');
    expect(GermanRoundDraft.fromJson(legacy).currentCompoundError, isNull);
    expect(GermanRoundDraft.fromJson(draft.toJson()).currentCompoundError,
        GermanCompoundError.order);
    expect(GermanRoundDraft.fromJson(draft.toJson()..['currentCompoundError'] = 'future')
        .currentCompoundError, isNull);
  });

  test('compound variants still use the existing delayed word-building focus', () {
    final tasks = <GermanTask>[
      task('g4-compound-build-garden-tap'),
      task('g4-compound-build-library-card'),
      task('g4-compound-build-rain-tank'),
      task('g4-compound-build-flashlight-battery'),
      task('g4-compound-build-bike-pump'),
    ];
    GermanSessionResult attempt(GermanTask exercise, DateTime when, {bool correct = true}) =>
        GermanSessionResult(
          gradeLevel: GradeLevel.fourth,
          startedAt: when.subtract(const Duration(minutes: 2)),
          finishedAt: when,
          taskResults: <GermanTaskResult>[
            GermanTaskResult(
              taskId: exercise.id,
              competencyId: exercise.competencyId,
              correctFirstTry: correct,
              incorrectAttempts: correct ? 0 : 1,
              responseMs: 1200,
              firstMistakeKind: correct ? null : GermanMistakeKind.wordBuilding,
            ),
          ],
        );
    final history = <GermanSessionResult>[
      attempt(tasks[0], DateTime(2026, 12, 28, 10), correct: false),
      attempt(tasks[1], DateTime(2026, 12, 29, 10), correct: false),
    ];
    GermanMistakeFocus focus() => GermanMistakeFocusAnalyzer.analyze(
      history: history, now: DateTime(2026, 12, 31, 12),
    );
    expect(focus().isGuidedPriority(tasks[2]), isTrue);
    history.add(attempt(tasks[2], DateTime(2026, 12, 29, 21, 59)));
    expect(focus().patterns.single.cleanEvidenceCount, 0);
    history.add(attempt(tasks[3], DateTime(2026, 12, 30, 10)));
    expect(focus().patterns.single.needsIndependentConfirmation, isTrue);
    history.add(attempt(tasks[4], DateTime(2026, 12, 31, 10)));
    expect(focus().isEmpty, isTrue);
  });

  testWidgets('word field retries incomplete, order and wrong parts, resumes and transfers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g4-compound-build-garden-tap');
    final next = task('g4-compound-build-flashlight-battery');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.fourth,
        tasks: <GermanTask>[first, next],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
        onComplete: (value) => completed = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.byKey(fieldKey), findsOneWidget);
    expect(find.text(first.acceptedAnswers.single), findsNothing);
    expect(selectedParts(tester), isEmpty);
    expect(tester.widget<Text>(find.byKey(resultKey)).data, ' ');
    await choose(tester, 'Schul');
    await choose(tester, 'garten');
    expect(selectedParts(tester), <String>['Schul', 'garten']);
    expect(tester.widget<Text>(find.byKey(resultKey)).data, 'Schulgarten');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentCompoundError, GermanCompoundError.incomplete);
    expect(draft?.currentFirstMistakeKind, GermanMistakeKind.wordBuilding);
    expect(find.text(GermanSupportCatalog.firstHintForTask(
      first, compoundError: GermanCompoundError.incomplete,
    )), findsOneWidget);

    await choose(tester, 'hahn');
    await choose(tester, 'wasser');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentCompoundError, GermanCompoundError.order);
    expect(find.text(GermanSupportCatalog.secondHintForTask(
      first, compoundError: GermanCompoundError.order,
    )), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'haus');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentCompoundError, GermanCompoundError.otherParts);
    final hint = GermanSupportCatalog.secondHintForTask(
      first, compoundError: GermanCompoundError.otherParts,
    );
    expect(find.text(hint), findsOneWidget);

    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(selectedParts(tester), <String>['Schul', 'garten', 'haus']);
    expect(find.text(hint), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    expect(selectedParts(tester), <String>['Schul', 'garten']);
    await choose(tester, 'wasser');
    await choose(tester, 'hahn');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentCompoundError, isNull);
    expect(find.text('Denkhinweis'), findsNothing);
    for (final part in <String>['Taschen', 'lampen', 'batterie']) {
      await choose(tester, part);
    }
    expect(tester.widget<Text>(find.byKey(resultKey)).data, 'Taschenlampenbatterie');
    await tap(tester, find.byKey(submitKey));
    expect(completed, isNotNull);
    expect(completed!.taskResults.first.firstMistakeKind, GermanMistakeKind.wordBuilding);
    expect(completed!.taskResults.first.incorrectAttempts, 3);
    expect(completed!.taskResults.first.independentCorrectFirstTry, isFalse);
    expect(completed!.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long compound and all pieces remain visible at 320px 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g4-compound-build-library-card');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.fourth,
        tasks: <GermanTask>[exercise],
        speak: (_) async {},
        onComplete: (value) => completed = value,
      ),
    ));
    await tester.pumpAndSettle();
    for (final part in <String>['Schul', 'bibliotheks', 'ausweis']) {
      final button = find.widgetWithText(FilledButton, part);
      await reveal(tester, button);
      expectGlyphs(tester, find.descendant(of: button, matching: find.text(part)), part);
      await choose(tester, part);
    }
    final result = find.byKey(resultKey);
    await reveal(tester, result);
    expectGlyphs(tester, result, exercise.acceptedAnswers.single);
    final paragraph = tester.renderObject<RenderParagraph>(result);
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: exercise.acceptedAnswers.single.length),
    );
    expect(boxes.last.top, greaterThan(boxes.first.top));
    for (var index = 0; index < 3; index++) {
      final box = find.byKey(ValueKey('german-compound-part-$index'));
      await reveal(tester, box);
      expectGlyphs(tester, find.descendant(of: box, matching: find.byType(Text)),
          <String>['Schul', 'bibliotheks', 'ausweis'][index]);
    }
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
}
