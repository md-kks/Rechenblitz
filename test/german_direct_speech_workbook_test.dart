import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_direct_speech_template.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) =>
    GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);

const previewKey = ValueKey('german-word-builder-result');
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

Future<void> choose(WidgetTester tester, String label) =>
    tap(tester, find.widgetWithText(OutlinedButton, label));

String preview(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(previewKey)).data!;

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
  test('12 exact templates preserve authored choices and accepted punctuation', () {
    final tasks = GermanTaskCatalog.tasks
        .where((task) => GermanDirectSpeechTemplate.forTask(task) != null)
        .toList();
    expect(tasks, hasLength(12));
    var before = 0;
    for (final exercise in tasks) {
      final template = GermanDirectSpeechTemplate.forTask(exercise)!;
      if (template.beforeSpeech) before++;
      final initial = template.preview(null, null);
      expect(initial, contains('___'));
      expect(exercise.accepts(initial), isFalse);
      final starts = <String?>[...template.openingChunks, if (!template.beforeSpeech) null];
      final valid = <String>[];
      for (final start in starts) {
        for (final end in template.closingChunks) {
          final parts = template.assemble(start, end);
          expect(parts.every(exercise.choices.contains), isTrue);
          expect(template.preview(start, end), parts.join());
          expect(template.selection(parts), (first: start, last: end));
          if (exercise.accepts(parts.join())) valid.add(parts.join());
        }
      }
      expect(valid, exercise.acceptedAnswers, reason: exercise.id);
    }
    expect(before, 6);
    final ref = task('g4-direct-build-ben-question');
    final template = GermanDirectSpeechTemplate.forTask(ref)!;
    expect(template.selection(<String>['Kommst du mit']), isNull);
    expect(template.selection(<String>['?“', 'Kommst du mit']), isNull);
  });

  test('question marks, missing commas and opening errors are different observations', () {
    final before = task('g4-direct-build-ben-question');
    final a = GermanDirectSpeechTemplate.forTask(before)!;
    expect(a.classify(before, a.assemble('Ben fragt: „', null)),
        GermanDirectSpeechError.incomplete);
    expect(a.classify(before, a.assemble('Ben fragt, „', '?“')),
        GermanDirectSpeechError.opening);
    expect(a.classify(before, a.assemble('Ben fragt: „', '“?')),
        GermanDirectSpeechError.closing);
    expect(a.classify(before, a.assemble('Ben fragt, „', '“?')),
        GermanDirectSpeechError.both);
    expect(a.classify(before, a.assemble('Ben fragt: „', '?“')), isNull);

    final after = task('g4-direct-build-tom-after-call');
    final b = GermanDirectSpeechTemplate.forTask(after)!;
    expect(b.classify(after, b.assemble(null, '!“ ruft Tom.')),
        GermanDirectSpeechError.transition);
    expect(b.classify(after, b.assemble(null, '“, ruft Tom!')),
        GermanDirectSpeechError.closing);
    expect(b.classify(after, b.assemble(null, '!“, ruft Tom.')), isNull);
    for (final exercise in <GermanTask>[before, after]) {
      for (final error in GermanDirectSpeechError.values) {
        final first = GermanSupportCatalog.firstHintForTask(exercise, directSpeechError: error);
        final second = GermanSupportCatalog.secondHintForTask(exercise, directSpeechError: error);
        expect(first, isNot(second));
        expect(first, isNot(contains(exercise.acceptedAnswers.single)));
        expect(second, isNot(contains(exercise.acceptedAnswers.single)));
      }
    }
  });

  test('direct-speech draft variant remains backward compatible', () {
    final date = DateTime(2026, 12, 31);
    final draft = GermanRoundDraft(
      gradeLevel: GradeLevel.fourth,
      taskIds: <String>['g4-direct-build-ben-question'],
      currentIndex: 0,
      startedAt: date,
      updatedAt: date,
      completedResults: const <GermanTaskResult>[],
      incorrectAttempts: 1,
      currentDirectSpeechError: GermanDirectSpeechError.opening,
      currentFirstMistakeKind: GermanMistakeKind.directSpeechPunctuation,
      currentOrderedWords: const <String>['Ben fragt, „', 'Kommst du mit', '?“'],
    );
    expect(GermanRoundDraft.fromJson(draft.toJson()).currentDirectSpeechError,
        GermanDirectSpeechError.opening);
    expect(GermanRoundDraft.fromJson(draft.toJson()..remove('currentDirectSpeechError'))
        .currentDirectSpeechError, isNull);
    expect(GermanRoundDraft.fromJson(draft.toJson()..['currentDirectSpeechError'] = 'future')
        .currentDirectSpeechError, isNull);
  });

  testWidgets('before and after speech correct errors, restore and transfer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g4-direct-build-ben-question');
    final after = task('g4-direct-build-mia-after-question');
    final next = task('g4-direct-build-tom-after-call');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.fourth,
        tasks: <GermanTask>[first, after, next],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
        onComplete: (value) => completed = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(preview(tester), 'Ben fragt ___ Kommst du mit ___');
    expect(find.text(first.acceptedAnswers.single), findsNothing);
    await choose(tester, ', „');
    await choose(tester, '?“');
    expect(preview(tester), 'Ben fragt, „Kommst du mit?“');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentDirectSpeechError, GermanDirectSpeechError.opening);
    expect(find.text(GermanSupportCatalog.firstHintForTask(
      first, directSpeechError: GermanDirectSpeechError.opening,
    )), findsOneWidget);
    await choose(tester, ': „');
    await choose(tester, '“?');
    expect(preview(tester), 'Ben fragt: „Kommst du mit“?');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentDirectSpeechError, GermanDirectSpeechError.closing);
    final hint = GermanSupportCatalog.secondHintForTask(
      first, directSpeechError: GermanDirectSpeechError.closing,
    );
    expect(find.text(hint), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(preview(tester), 'Ben fragt: „Kommst du mit“?');
    expect(find.text(hint), findsOneWidget);
    await choose(tester, '?“');
    expect(preview(tester), first.acceptedAnswers.single);
    await tap(tester, find.byKey(submitKey));
    expect(preview(tester), '„Kommst du morgen ___ fragt Mia ___');
    expect(draft?.currentDirectSpeechError, isNull);
    await choose(tester, '?“ fragt Mia.');
    expect(preview(tester), '„Kommst du morgen?“ fragt Mia.');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentDirectSpeechError, GermanDirectSpeechError.transition);
    expect(find.text(GermanSupportCatalog.firstHintForTask(
      after, directSpeechError: GermanDirectSpeechError.transition,
    )), findsOneWidget);
    await choose(tester, '?“, fragt Mia.');
    expect(preview(tester), after.acceptedAnswers.single);
    await tap(tester, find.byKey(submitKey));
    expect(preview(tester), '„Halt sofort an ___ ruft Tom ___');
    await choose(tester, '!“, ruft Tom.');
    expect(preview(tester), next.acceptedAnswers.single);
    await tap(tester, find.byKey(submitKey));
    expect(completed, isNotNull);
    final results = completed!.taskResults;
    expect(results.first.firstMistakeKind, GermanMistakeKind.directSpeechPunctuation);
    expect(results.first.incorrectAttempts, 2);
    expect(results.first.independentCorrectFirstTry, isFalse);
    expect(results[1].incorrectAttempts, 1);
    expect(results[1].independentCorrectFirstTry, isFalse);
    expect(results[2].independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('direct speech at 320px 200 percent displays all glyphs and completes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g4-direct-build-nora-after');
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
    final result = find.byKey(previewKey);
    await reveal(tester, result);
    expectGlyphs(tester, result, preview(tester));
    final template = GermanDirectSpeechTemplate.forTask(exercise)!;
    for (final label in template.closingChunks) {
      final button = find.widgetWithText(OutlinedButton, label);
      await reveal(tester, button);
      expectGlyphs(tester, find.descendant(of: button, matching: find.text(label)), label);
    }
    await choose(tester, '“, sagt Nora.');
    await reveal(tester, result);
    expect(preview(tester), exercise.acceptedAnswers.single);
    expectGlyphs(tester, result, exercise.acceptedAnswers.single);
    final paragraph = tester.renderObject<RenderParagraph>(result);
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: preview(tester).length),
    );
    expect(boxes.last.top, greaterThan(boxes.first.top));
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
}
