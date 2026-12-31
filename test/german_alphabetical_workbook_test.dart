import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_alphabetical_workbook.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) =>
    GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);

const submitKey = ValueKey('german-word-order-submit');
const sheetKey = ValueKey('german-alphabetical-sheet');

Future<void> reveal(WidgetTester tester, Finder target, {double delta = 100}) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, delta, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  final visible = tester.getRect(finder).intersect(
    tester.getRect(find.byType(Scrollable).first),
  );
  expect(visible.isEmpty, isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}

Future<void> order(WidgetTester tester, List<String> words) async {
  for (final word in words) {
    await tap(tester, find.widgetWithText(FilledButton, word));
  }
}

void expectGlyphs(WidgetTester tester, Finder target, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(target);
  expect(paragraph.maxLines, isNull);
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
  test('all 36 original alphabet and dictionary lists safely project, never pre-order answer', () {
    final tasks = GermanTaskCatalog.tasks.where(GermanAlphabeticalWorkbook.appliesTo).toList();
    expect(tasks, hasLength(36));
    expect(tasks.where((t) => t.competencyId == GermanCompetencyId.alphabeticalOrder), hasLength(12));
    expect(tasks.where((t) => t.competencyId == GermanCompetencyId.dictionarySkills), hasLength(24));
    for (final exercise in tasks) {
      expect(exercise.prompt, exercise.choices.join(' · '));
      final source = GermanAlphabeticalWorkbook.sourceWords(exercise);
      expect(source, unorderedEquals(exercise.choices));
      expect(exercise.accepts(source.join(' ')), isFalse, reason: exercise.id);
      final correct = exercise.acceptedAnswers.single.split(' ');
      expect(GermanAlphabeticalWorkbook.classify(exercise, correct), isNull);
      expect(GermanAlphabeticalWorkbook.classify(exercise, correct.reversed.toList()), isNotNull);
    }
    const ambiguous = GermanTask(
      id: 'ambiguous', competencyId: GermanCompetencyId.dictionarySkills,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Ordne alphabetisch.', prompt: 'Bar · Bär',
      interaction: GermanTaskInteraction.wordOrder,
      acceptedAnswers: ['Bar Bär'], choices: ['Bar', 'Bär'],
    );
    expect(GermanAlphabeticalWorkbook.appliesTo(ambiguous), isFalse);
  });

  test('first and subsequent differing letter hints differ and never name a pair', () {
    final alpha = task('g1-alpha-order-things-1');
    final dictionary = task('g3-dictionary-order-band');
    expect(GermanAlphabeticalWorkbook.classify(alpha, ['Dino', 'Apfel', 'Ball']),
        GermanAlphabeticalError.firstLetter);
    expect(GermanAlphabeticalWorkbook.classify(dictionary, ['Bart', 'Bank', 'Band']),
        GermanAlphabeticalError.nextLetter);
    final first = GermanSupportCatalog.secondHintForTask(alpha,
        alphabeticalError: GermanAlphabeticalError.firstLetter);
    final next = GermanSupportCatalog.secondHintForTask(dictionary,
        alphabeticalError: GermanAlphabeticalError.nextLetter);
    expect(first, isNot(next));
    for (final word in [...alpha.choices, ...dictionary.choices]) {
      expect(first, isNot(contains(word)));
      expect(next, isNot(contains(word)));
    }
  });

  testWidgets('own list follows distinct error hints, resumes and transfers', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final alpha = task('g1-alpha-order-things-1');
    final dictionary = task('g3-dictionary-order-band');
    final next = task('g3-dictionary-order-hase');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.third, tasks: [alpha, dictionary, next], speak: (_) async {},
      draft: saved, onDraftChanged: (value) => draft = value, onComplete: (value) => completed = value,
    ));
    Future<void> clear() => tap(tester, find.widgetWithText(OutlinedButton, 'Neu ordnen'));
    Future<void> submit() => tap(tester, find.byKey(submitKey));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.byKey(sheetKey), findsOneWidget);
    expect(find.byKey(const ValueKey('german-alphabetical-row-0')), findsNothing);
    expect(find.text(alpha.acceptedAnswers.single), findsNothing);
    await order(tester, ['Dino', 'Apfel', 'Ball']);
    expect(tester.widget<Text>(find.descendant(
      of: find.byKey(const ValueKey('german-alphabetical-row-0')),
      matching: find.text('Dino'),
    )).data, 'Dino');
    await submit();
    expect(draft?.currentAlphabeticalError, GermanAlphabeticalError.firstLetter);
    expect(find.text(GermanSupportCatalog.firstHintForTask(alpha,
        alphabeticalError: GermanAlphabeticalError.firstLetter)), findsOneWidget);
    await clear();
    await order(tester, ['Ball', 'Dino', 'Apfel']);
    await submit();
    expect(find.text(GermanSupportCatalog.secondHintForTask(alpha,
        alphabeticalError: GermanAlphabeticalError.firstLetter)), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    expect(GermanRoundDraft.fromJson(draft!.toJson()..remove('currentAlphabeticalError'))
        .currentAlphabeticalError, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const ValueKey('german-alphabetical-row-0')),
        matching: find.text('Ball')), findsOneWidget);
    expect(find.text(GermanSupportCatalog.secondHintForTask(alpha,
        alphabeticalError: GermanAlphabeticalError.firstLetter)), findsOneWidget);
    await clear();
    await order(tester, ['Apfel', 'Ball', 'Dino']);
    await submit();
    expect(draft?.currentAlphabeticalError, isNull);
    await order(tester, ['Bart', 'Bank', 'Band']);
    await submit();
    expect(draft?.currentAlphabeticalError, GermanAlphabeticalError.nextLetter);
    expect(find.text(GermanSupportCatalog.firstHintForTask(dictionary,
        alphabeticalError: GermanAlphabeticalError.nextLetter)), findsOneWidget);
    await clear();
    await order(tester, ['Bank', 'Bart', 'Band']);
    await submit();
    expect(find.text(GermanSupportCatalog.secondHintForTask(dictionary,
        alphabeticalError: GermanAlphabeticalError.nextLetter)), findsOneWidget);
    await clear();
    await order(tester, ['Band', 'Bank', 'Bart']);
    await submit();
    await order(tester, ['Hafen', 'Hand', 'Hase', 'Haus']);
    await submit();
    expect(completed?.taskResults.first.firstMistakeKind, GermanMistakeKind.alphabeticalOrder);
    expect(completed?.taskResults.first.incorrectAttempts, 2);
    expect(completed?.taskResults[1].incorrectAttempts, 2);
    expect(completed?.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dictionary worksheet supports long words at 320px 200% in assessment', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g4-dictionary-order-schl');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.fourth, tasks: [exercise], speak: (_) async {},
      supportEnabled: false, sessionKind: GermanSessionKind.assessment,
      onComplete: (result) => completed = result,
    )));
    await tester.pumpAndSettle();
    final long = find.widgetWithText(FilledButton, 'Schlange');
    await reveal(tester, long);
    expectGlyphs(tester, find.descendant(of: long, matching: find.text('Schlange')), 'Schlange');
    await order(tester, ['Schloss', 'Schlange', 'Schleife', 'schlimm']);
    await tap(tester, find.byKey(submitKey));
    expect(find.text('Denkhinweis'), findsNothing);
    await tap(tester, find.widgetWithText(OutlinedButton, 'Neu ordnen'));
    await order(tester, ['Schlange', 'Schleife', 'schlimm', 'Schloss']);
    final row = find.byKey(const ValueKey('german-alphabetical-row-0'));
    await reveal(tester, row, delta: -100);
    expectGlyphs(tester, find.descendant(of: row, matching: find.text('Schlange')), 'Schlange');
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.incorrectAttempts, 1);
    expect(completed?.taskResults.single.independentCorrectFirstTry, isFalse);
    expect(tester.takeException(), isNull);
  });
}
