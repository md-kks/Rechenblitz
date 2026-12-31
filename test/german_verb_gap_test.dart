import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_verb_gap.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) =>
    GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);

const resultKey = ValueKey('german-word-builder-result');
const submitKey = ValueKey('german-word-builder-submit');

Future<void> reveal(WidgetTester tester, Finder target, {double delta = 100}) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, delta, scrollable: find.byType(Scrollable).first);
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

String sentence(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(resultKey)).textSpan!.toPlainText();

void expectGlyphs(WidgetTester tester, Finder finder, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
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
  test('all 36 literal verb gaps reconstruct their original source and accepted form', () {
    final tasks = GermanTaskCatalog.tasks.where((task) => GermanVerbGap.forTask(task) != null).toList();
    expect(tasks, hasLength(36));
    final kinds = <GermanVerbGapKind, int>{};
    for (final exercise in tasks) {
      final gap = GermanVerbGap.forTask(exercise)!;
      kinds.update(gap.kind, (n) => n + 1, ifAbsent: () => 1);
      expect(gap.targetParts.join(), exercise.acceptedAnswers.single);
      expect(gap.classify(exercise, gap.targetParts), isNull);
      expect(gap.classify(exercise, gap.targetParts.take(1).toList()), GermanVerbGapError.incomplete);
      expect(gap.classify(exercise, gap.targetParts.reversed.toList()), GermanVerbGapError.sequence);
      final distractor = exercise.choices.singleWhere((part) => !gap.targetParts.contains(part));
      expect(gap.classify(exercise, [distractor]), GermanVerbGapError.wrongPart);
    }
    expect(kinds, <GermanVerbGapKind, int>{
      GermanVerbGapKind.present: 12, GermanVerbGapKind.pastRegular: 4,
      GermanVerbGapKind.pastStrong: 8, GermanVerbGapKind.perfectRegular: 4,
      GermanVerbGapKind.perfectStrong: 8,
    });
    final unambiguous = task('g2-inflect-run-she-build');
    expect(unambiguous.prompt, 'Das Mädchen ___ schnell. · Grundform: rennen');
    expect(unambiguous.acceptedAnswers, ['rennt']);
  });

  test('verb guidance distinguishes incomplete, order and five actual form families', () {
    final cases = <String>[
      'g2-inflect-go-you-build', 'g3-tense-play-past-build',
      'g3-tense-go-past-build', 'g4-tense-play-perfect-build',
      'g4-tense-go-perfect-build',
    ];
    final distinct = <String>{};
    for (final id in cases) {
      final exercise = task(id);
      final firsts = <String>{};
      final seconds = <String>{};
      for (final error in GermanVerbGapError.values) {
        final a = GermanSupportCatalog.firstHintForTask(exercise, verbGapError: error);
        final b = GermanSupportCatalog.secondHintForTask(exercise, verbGapError: error);
        expect(a, isNot(b));
        expect(a, isNot(contains(exercise.acceptedAnswers.single)));
        expect(b, isNot(contains(exercise.acceptedAnswers.single)));
        firsts.add(a);
        seconds.add(b);
        if (error == GermanVerbGapError.wrongPart) distinct.add(b);
      }
      expect(firsts, hasLength(3));
      expect(seconds, hasLength(3));
    }
    expect(distinct, hasLength(5));
  });

  testWidgets('actual perfect gap retries, restores and yields independent new evidence', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g4-tense-go-perfect-build');
    final next = task('g4-tense-play-perfect-build');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.fourth,
        tasks: [first, next],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
        onComplete: (value) => completed = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Grundform: gehen'), findsOneWidget);
    expect(sentence(tester), 'Mia ist nach Hause ___.');
    expect(find.text('Denkhinweis'), findsNothing);
    await choose(tester, 'ge');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentVerbGapError, GermanVerbGapError.incomplete);
    expect(draft?.currentFirstMistakeKind, GermanMistakeKind.wordBuilding);
    expect(find.text(GermanSupportCatalog.firstHintForTask(
      first, verbGapError: GermanVerbGapError.incomplete,
    )), findsOneWidget);
    await choose(tester, 'gang');
    await choose(tester, 't');
    expect(sentence(tester), 'Mia ist nach Hause gegangt.');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentVerbGapError, GermanVerbGapError.wrongPart);
    final hint = GermanSupportCatalog.secondHintForTask(
      first, verbGapError: GermanVerbGapError.wrongPart,
    );
    expect(find.text(hint), findsOneWidget);
    expect(find.text('Mia ist nach Hause gegangen.'), findsNothing);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    expect(GermanRoundDraft.fromJson(draft!.toJson()..remove('currentVerbGapError'))
        .currentVerbGapError, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(sentence(tester), 'Mia ist nach Hause gegangt.');
    expect(find.text(hint), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'en');
    expect(sentence(tester), 'Mia ist nach Hause gegangen.');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentVerbGapError, isNull);
    expect(sentence(tester), 'Ben hat im Garten ___.');
    expect(find.text('Denkhinweis'), findsNothing);
    for (final piece in ['ge', 'spiel', 't']) {
      await choose(tester, piece);
    }
    expect(sentence(tester), 'Ben hat im Garten gespielt.');
    await tap(tester, find.byKey(submitKey));
    expect(completed, isNotNull);
    expect(completed!.taskResults.first.incorrectAttempts, 2);
    expect(completed!.taskResults.first.independentCorrectFirstTry, isFalse);
    expect(completed!.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('present gap shows no answer or guided hint in assessment', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final exercise = task('g2-inflect-go-you-build');
    await tester.pumpWidget(MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.second, tasks: [exercise], speak: (_) async {},
        supportEnabled: false, sessionKind: GermanSessionKind.assessment,
      ),
    ));
    await tester.pumpAndSettle();
    expect(sentence(tester), 'Du ___ nach Hause.');
    await choose(tester, 'geh');
    await choose(tester, 't');
    expect(sentence(tester), 'Du geht nach Hause.');
    await tap(tester, find.byKey(submitKey));
    expect(find.text('Denkhinweis'), findsNothing);
    expect(find.text('Du gehst nach Hause.'), findsNothing);
    await tap(tester, find.byKey(const ValueKey('german-word-builder-undo')));
    await choose(tester, 'st');
    await tap(tester, find.byKey(submitKey));
    expect(find.text('Lerncheck geschafft'), findsWidgets);
  });

  testWidgets('past gap displays every glyph with 320px 200 percent text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g3-tense-find-past-build');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.third, tasks: [exercise], speak: (_) async {},
        onComplete: (result) => completed = result,
      ),
    ));
    await tester.pumpAndSettle();
    final reference = find.byKey(const ValueKey('german-verb-gap-reference'));
    await reveal(tester, reference);
    expectGlyphs(tester, reference, 'Heute findet Tom den Schlüssel.');
    final result = find.byKey(resultKey);
    await reveal(tester, result);
    expectGlyphs(tester, result, 'Gestern ___ Tom den Schlüssel.');
    for (final piece in ['fan', 'd']) {
      await choose(tester, piece);
    }
    await reveal(tester, result, delta: -100);
    expect(sentence(tester), 'Gestern fand Tom den Schlüssel.');
    expectGlyphs(tester, result, sentence(tester));
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long generic sentence constituent uses complete multiline label and real selection', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g4-constituents-consideration-quiet');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.fourth, tasks: [exercise], speak: (_) async {},
        onComplete: (result) => completed = result,
      ),
    ));
    await tester.pumpAndSettle();
    const long = 'Aus Rücksicht auf die Nachbarn';
    final button = find.widgetWithText(OutlinedButton, long);
    await reveal(tester, button);
    expectGlyphs(tester, find.descendant(of: button, matching: find.text(long)), long);
    await tap(tester, button);
    final chip = find.widgetWithText(FilterChip, 'leise');
    final alternative = find.widgetWithText(OutlinedButton, 'leise');
    await tap(tester, chip.evaluate().isNotEmpty ? chip : alternative);
    await tap(tester, find.byKey(const ValueKey('german-token-submit')));
    expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
}
