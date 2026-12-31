import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_spelling_transform.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) =>
    GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);

const sheetKey = ValueKey('german-spelling-transform-sheet');
const sourceKey = ValueKey('german-spelling-transform-source');
const resultKey = ValueKey('german-word-builder-result');
const submitKey = ValueKey('german-word-builder-submit');

Future<void> reveal(WidgetTester tester, Finder target, {double delta = 100}) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target, delta, scrollable: find.byType(Scrollable).first,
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

String builtWord(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(resultKey)).data!;

void expectGlyphs(WidgetTester tester, Finder target, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(target);
  expect(paragraph.maxLines, isNull);
  expect(paragraph.overflow, TextOverflow.visible);
  for (final glyph in RegExp(r'\S').allMatches(text)) {
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: glyph.start, extentOffset: glyph.end),
    );
    expect(boxes, isNotEmpty, reason: '${glyph.group(0)} at ${glyph.start}');
    for (final box in boxes) {
      expect(box.left, greaterThanOrEqualTo(-1));
      expect(box.right, lessThanOrEqualTo(paragraph.size.width + 1));
      expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 1));
    }
  }
}

void main() {
  test('seven exact transformations preserve existing source, chunks and spelling', () {
    final tasks = GermanTaskCatalog.tasks
        .where((task) => GermanSpellingTransform.forTask(task)?.isPlural == false)
        .toList();
    expect(tasks, hasLength(7));
    expect(
      tasks.map((task) => task.recommendedFromGrade).toSet(),
      <GradeLevel>{GradeLevel.third, GradeLevel.fourth},
    );
    for (final exercise in tasks) {
      final transform = GermanSpellingTransform.forTask(exercise)!;
      expect(exercise.prompt.contains(transform.source) ||
          exercise.instruction.contains(transform.source), isTrue);
      expect(transform.targetParts.join(), exercise.acceptedAnswers.single);
      expect(exercise.accepts(transform.targetParts.join()), isTrue);
      expect(transform.classify(exercise, transform.targetParts), isNull);
      expect(transform.classify(exercise, transform.targetParts.take(1).toList()),
          GermanSpellingTransformError.incomplete);
      expect(transform.classify(exercise, transform.targetParts.reversed.toList()),
          GermanSpellingTransformError.sequence);
      final distractor = exercise.choices.singleWhere(
        (choice) => !transform.targetParts.contains(choice),
      );
      expect(transform.classify(exercise, <String>[distractor]),
          GermanSpellingTransformError.wrongChoice);
    }
    for (final id in <String>[
      'g3-spell-hand-build',
      'g4-spell-trip-build',
      'g4-spell-forest-build',
    ]) {
      expect(GermanSpellingTransform.forTask(task(id)), isNull, reason: id);
    }
  });

  test('each orthographic strategy receives distinct staged non-answer guidance', () {
    final cases = <String>[
      'g3-spell-dog-build',
      'g3-spell-tree-build',
      'g3-spell-cold-build',
      'g4-spell-lob-build',
      'g4-spell-haus-build',
      'g4-spell-traum-build',
    ];
    final wrongHints = <String>{};
    for (final id in cases) {
      final exercise = task(id);
      final firsts = <String>{};
      final seconds = <String>{};
      for (final error in GermanSpellingTransformError.values) {
        final first = GermanSupportCatalog.firstHintForTask(
          exercise, spellingTransformError: error,
        );
        final second = GermanSupportCatalog.secondHintForTask(
          exercise, spellingTransformError: error,
        );
        expect(first, isNot(second));
        expect(first, isNot(contains(exercise.acceptedAnswers.single)));
        expect(second, isNot(contains(exercise.acceptedAnswers.single)));
        firsts.add(first);
        seconds.add(second);
        if (error == GermanSpellingTransformError.wrongChoice) wrongHints.add(second);
      }
      expect(firsts, hasLength(3));
      expect(seconds, hasLength(3));
    }
    expect(wrongHints, hasLength(6));
  });

  test('current strategy error remains optional in legacy draft JSON', () {
    final date = DateTime(2026, 12, 31);
    final draft = GermanRoundDraft(
      gradeLevel: GradeLevel.third,
      taskIds: <String>['g3-spell-tree-build'],
      currentIndex: 0,
      startedAt: date,
      updatedAt: date,
      completedResults: const <GermanTaskResult>[],
      incorrectAttempts: 1,
      currentFirstMistakeKind: GermanMistakeKind.wordBuilding,
      currentSpellingTransformError: GermanSpellingTransformError.wrongChoice,
      currentOrderedWords: const <String>['Beu', 'me'],
    );
    expect(GermanRoundDraft.fromJson(draft.toJson()).currentSpellingTransformError,
        GermanSpellingTransformError.wrongChoice);
    expect(GermanRoundDraft.fromJson(draft.toJson()..remove('currentSpellingTransformError'))
        .currentSpellingTransformError, isNull);
    expect(GermanRoundDraft.fromJson(draft.toJson()..['currentSpellingTransformError'] = 'future')
        .currentSpellingTransformError, isNull);
  });

  test('existing spaced word-building confirmation still needs distinct evidence', () {
    final tasks = <GermanTask>[
      task('g3-spell-dog-build'),
      task('g3-spell-tree-build'),
      task('g3-spell-day-build'),
      task('g3-spell-cold-build'),
      task('g4-spell-lob-build'),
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

  testWidgets('source-to-target field adapts to two errors, resumes and transfers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g3-spell-tree-build');
    final next = task('g3-spell-dog-build');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.third,
        tasks: <GermanTask>[first, next],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
        onComplete: (value) => completed = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.byKey(sheetKey), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(sourceKey)).data, 'Baum');
    expect(builtWord(tester), '___');
    expect(find.text('Bäume'), findsNothing);
    expect(find.text('Denkhinweis'), findsNothing);
    await choose(tester, 'Bäu');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSpellingTransformError, GermanSpellingTransformError.incomplete);
    expect(draft?.currentFirstMistakeKind, GermanMistakeKind.wordBuilding);
    expect(find.text(GermanSupportCatalog.firstHintForTask(
      first, spellingTransformError: GermanSpellingTransformError.incomplete,
    )), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'Beu');
    await choose(tester, 'me');
    expect(builtWord(tester), 'Beume');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSpellingTransformError, GermanSpellingTransformError.wrongChoice);
    final hint = GermanSupportCatalog.secondHintForTask(
      first, spellingTransformError: GermanSpellingTransformError.wrongChoice,
    );
    expect(find.text(hint), findsOneWidget);
    expect(find.text('Bäume'), findsNothing);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(builtWord(tester), 'Beume');
    expect(find.text(hint), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'Bäu');
    await choose(tester, 'me');
    expect(builtWord(tester), 'Bäume');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSpellingTransformError, isNull);
    expect(find.text('Denkhinweis'), findsNothing);
    expect(tester.widget<Text>(find.byKey(sourceKey)).data, 'Hund');
    expect(builtWord(tester), '___');
    await choose(tester, 'Hun');
    await choose(tester, 'de');
    expect(builtWord(tester), 'Hunde');
    await tap(tester, find.byKey(submitKey));
    expect(completed, isNotNull);
    expect(completed!.taskResults.first.firstMistakeKind, GermanMistakeKind.wordBuilding);
    expect(completed!.taskResults.first.incorrectAttempts, 2);
    expect(completed!.taskResults.first.independentCorrectFirstTry, isFalse);
    expect(completed!.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('assessment leaves the source worksheet neutral and suppresses strategy help', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = task('g4-spell-haus-build');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.fourth,
        tasks: <GermanTask>[exercise],
        speak: (_) async {},
        sessionKind: GermanSessionKind.assessment,
        supportEnabled: false,
        onComplete: (value) => completed = value,
      ),
    ));
    await tester.pumpAndSettle();
    expect(builtWord(tester), '___');
    expect(find.text('Haus'), findsNothing);
    await choose(tester, 'Hau');
    await choose(tester, 'ß');
    await tap(tester, find.byKey(submitKey));
    expect(find.text('Denkhinweis'), findsNothing);
    expect(find.text('Haus'), findsNothing);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 's');
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isFalse);
  });

  testWidgets('source and chosen word are legible at 320px 200 percent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g4-spell-traum-build');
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
    final source = find.byKey(sourceKey);
    await reveal(tester, source);
    expectGlyphs(tester, source, 'Träume');
    for (final part in exercise.choices) {
      final button = find.widgetWithText(FilledButton, part);
      await reveal(tester, button);
      expectGlyphs(tester, find.descendant(of: button, matching: find.text(part)), part);
    }
    await choose(tester, 'Trau');
    await choose(tester, 'm');
    final result = find.byKey(resultKey);
    await reveal(tester, result, delta: -100);
    expect(builtWord(tester), 'Traum');
    expectGlyphs(tester, result, 'Traum');
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
  test('all twelve singular-plural sources and unchanged accepted forms', () {
    final tasks = GermanTaskCatalog.tasks.where(
      (task) => GermanSpellingTransform.forTask(task)?.isPlural == true,
    ).toList();
    expect(tasks, hasLength(12));
    for (final exercise in tasks) {
      final transform = GermanSpellingTransform.forTask(exercise)!;
      expect(exercise.prompt, '${transform.source} – viele …');
      expect(transform.targetParts.join(), exercise.acceptedAnswers.single);
      expect(transform.classify(exercise, transform.targetParts), isNull);
      expect(transform.classify(exercise, transform.targetParts.take(1).toList()),
          GermanSpellingTransformError.incomplete);
      expect(transform.classify(exercise, transform.targetParts.reversed.toList()),
          GermanSpellingTransformError.sequence);
      final wrong = exercise.choices.singleWhere((p) => !transform.targetParts.contains(p));
      expect(transform.classify(exercise, [wrong]), GermanSpellingTransformError.wrongChoice);
    }
    final umlaut = task('g2-plural-balls-build');
    final ending = task('g2-plural-children-build');
    for (final exercise in [umlaut, ending]) {
      final first = GermanSupportCatalog.firstHintForTask(exercise,
          spellingTransformError: GermanSpellingTransformError.wrongChoice);
      final second = GermanSupportCatalog.secondHintForTask(exercise,
          spellingTransformError: GermanSpellingTransformError.wrongChoice);
      expect(first, isNot(second));
      expect(second, isNot(contains(exercise.acceptedAnswers.single)));
    }
    expect(GermanSupportCatalog.secondHintForTask(umlaut,
        spellingTransformError: GermanSpellingTransformError.wrongChoice),
        isNot(GermanSupportCatalog.secondHintForTask(ending,
        spellingTransformError: GermanSpellingTransformError.wrongChoice)));
  });

  testWidgets('plural worksheet distinguishes incomplete and wrong umlaut, resumes then transfers', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g2-plural-balls-build');
    final next = task('g2-plural-children-build');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.second, tasks: [first, next], speak: (_) async {},
      draft: saved, onDraftChanged: (value) => draft = value, onComplete: (value) => completed = value,
    ));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Einzahl'), findsOneWidget);
    expect(find.text('Ein Ball'), findsOneWidget);
    expect(builtWord(tester), '___');
    expect(find.text('Bälle'), findsNothing);
    expect(find.text('Denkhinweis'), findsNothing);
    await choose(tester, 'Bäl');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSpellingTransformError, GermanSpellingTransformError.incomplete);
    expect(find.text(GermanSupportCatalog.firstHintForTask(first,
      spellingTransformError: GermanSpellingTransformError.incomplete)), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'Bal');
    await choose(tester, 'le');
    await tap(tester, find.byKey(submitKey));
    final hint = GermanSupportCatalog.secondHintForTask(first,
      spellingTransformError: GermanSpellingTransformError.wrongChoice);
    expect(draft?.currentSpellingTransformError, GermanSpellingTransformError.wrongChoice);
    expect(builtWord(tester), 'Balle');
    expect(find.text(hint), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(builtWord(tester), 'Balle');
    expect(find.text(hint), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'Bäl');
    await choose(tester, 'le');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSpellingTransformError, isNull);
    expect(builtWord(tester), '___');
    await choose(tester, 'Kin');
    await choose(tester, 'der');
    expect(builtWord(tester), 'Kinder');
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.first.incorrectAttempts, 2);
    expect(completed?.taskResults.first.firstMistakeKind, GermanMistakeKind.wordBuilding);
    expect(completed?.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('plural worksheet remains neutral in assessment at 320px 200%', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g2-plural-chairs-build');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.second, tasks: [exercise], speak: (_) async {},
      supportEnabled: false, sessionKind: GermanSessionKind.assessment,
      onComplete: (value) => completed = value,
    )));
    await tester.pumpAndSettle();
    final source = find.byKey(sourceKey);
    await reveal(tester, source);
    expectGlyphs(tester, source, 'Ein Stuhl');
    expect(find.text('Stühle'), findsNothing);
    await choose(tester, 'Stu');
    await choose(tester, 'le');
    await tap(tester, find.byKey(submitKey));
    expect(find.text('Denkhinweis'), findsNothing);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'Stüh');
    await choose(tester, 'le');
    final result = find.byKey(resultKey);
    await reveal(tester, result, delta: -100);
    expect(builtWord(tester), 'Stühle');
    expectGlyphs(tester, result, 'Stühle');
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.incorrectAttempts, 1);
    expect(completed?.taskResults.single.independentCorrectFirstTry, isFalse);
    expect(tester.takeException(), isNull);
  });

}
