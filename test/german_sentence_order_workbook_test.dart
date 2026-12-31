import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_sentence_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const resultKey = ValueKey('german-sentence-order-result');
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
String sentence(WidgetTester tester) => tester.widget<Text>(find.byKey(resultKey)).data!;
void main() {
  test('all 24 statement order lists preserve original accepted sentence and do not show it', () {
    final tasks = GermanTaskCatalog.tasks.where(GermanSentenceOrderWorkbook.appliesTo).toList();
    expect(tasks, hasLength(24));
    expect(tasks.where((t) => t.recommendedFromGrade == GradeLevel.first), hasLength(12));
    expect(tasks.where((t) => t.recommendedFromGrade == GradeLevel.third), hasLength(12));
    for (final exercise in tasks) {
      final canonical = GermanSentenceOrderWorkbook.canonicalParts(exercise)!;
      expect(canonical, unorderedEquals(exercise.choices));
      expect(canonical.join(' '), exercise.acceptedAnswers.first);
      final source = GermanSentenceOrderWorkbook.sourceWords(exercise);
      expect(source, unorderedEquals(exercise.choices));
      expect(exercise.accepts(source.join(' ')), isFalse);
      expect(GermanSentenceOrderWorkbook.display(canonical, exercise.choices.length),
          '${exercise.acceptedAnswers.first}.');
      expect(GermanSentenceOrderWorkbook.classify(exercise, canonical), isNull);
    }
    expect(task('g3-order-library-return').accepts('Am Freitag gibt Nora in der Bücherei das Buch zurück'), isTrue);
    expect(task('g3-order-reading-separable').accepts('Nach dem Essen liest Lea eine Geschichte ihrem Bruder vor'), isTrue);
    expect(task('g3-order-story-read').accepts('Nach der Arbeit liest Opa eine Geschichte den Kindern vor'), isTrue);
    expect(task('g3-order-light-switch').accepts('Nach dem Film schaltet Papa wieder das Licht ein'), isTrue);
    expect(GermanSentenceOrderWorkbook.display(['laut'], 3), 'Laut');
    final scrambled = task('g1-order-cat-sleeps-depth');
    expect(scrambled.choices, ['ruhig', 'Die Katze', 'schläft']);
    expect(GermanSentenceOrderWorkbook.canonicalParts(scrambled), ['Die Katze', 'schläft', 'ruhig']);
    expect(GermanSentenceOrderWorkbook.classify(scrambled, ['ruhig', 'schläft', 'Die Katze']), GermanSentenceOrderError.beginning);
    expect(GermanSentenceOrderWorkbook.classify(scrambled, ['Die Katze', 'ruhig', 'schläft']), GermanSentenceOrderError.verbPosition);
  });
  testWidgets('own sentence shows distinct verb position and separated part hints and restores', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g3-order-room-separable');
    final next = task('g3-order-library-return');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.third, tasks: [first, next], speak: (_) async {},
      draft: saved, onDraftChanged: (v) => draft = v, onComplete: (v) => completed = v,
    ));
    Future<void> clear() => tap(tester, find.widgetWithText(OutlinedButton, 'Neu ordnen'));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('german-sentence-order-sheet')), findsOneWidget);
    expect(find.byKey(resultKey), findsNothing);
    expect(find.text('Morgen räumt Ben sein Zimmer auf.'), findsNothing);
    await order(tester, ['Morgen', 'Ben', 'räumt', 'sein Zimmer', 'auf']);
    expect(sentence(tester), 'Morgen Ben räumt sein Zimmer auf.');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSentenceOrderError, GermanSentenceOrderError.verbPosition);
    expect(find.text(GermanSupportCatalog.firstHintForTask(first,
      sentenceOrderError: GermanSentenceOrderError.verbPosition)), findsOneWidget);
    await clear();
    await order(tester, ['Morgen', 'räumt', 'Ben', 'auf', 'sein Zimmer']);
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSentenceOrderError, GermanSentenceOrderError.separatedPart);
    final hint = GermanSupportCatalog.secondHintForTask(first,
        sentenceOrderError: GermanSentenceOrderError.separatedPart);
    expect(find.text(hint), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    expect(GermanRoundDraft.fromJson(draft!.toJson()..remove('currentSentenceOrderError')).currentSentenceOrderError, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(sentence(tester), 'Morgen räumt Ben auf sein Zimmer.');
    expect(find.text(hint), findsOneWidget);
    await clear();
    await order(tester, first.choices);
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentSentenceOrderError, isNull);
    await order(tester, ['Am Freitag', 'gibt', 'Nora', 'in der Bücherei', 'das Buch', 'zurück']);
    expect(sentence(tester), 'Am Freitag gibt Nora in der Bücherei das Buch zurück.');
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.first.firstMistakeKind, GermanMistakeKind.wordOrder);
    expect(completed?.taskResults.first.incorrectAttempts, 2);
    expect(completed?.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('320px 200 percent full sentence glyphs and neutral assessment', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g3-order-story-read');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.third, tasks: [exercise], speak: (_) async {},
      sessionKind: GermanSessionKind.assessment, supportEnabled: false,
      onComplete: (v) => completed = v,
    )));
    await tester.pumpAndSettle();
    await order(tester, ['Nach der Arbeit', 'Opa', 'liest', 'den Kindern', 'eine Geschichte', 'vor']);
    await tap(tester, find.byKey(submitKey));
    expect(find.text('Denkhinweis'), findsNothing);
    await tap(tester, find.widgetWithText(OutlinedButton, 'Neu ordnen'));
    await order(tester, exercise.choices);
    final result = find.byKey(resultKey);
    await reveal(tester, result, delta: -100);
    final text = sentence(tester);
    expect(text, '${exercise.acceptedAnswers.first}.');
    final paragraph = tester.renderObject<RenderParagraph>(result);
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
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.single.incorrectAttempts, 1);
    expect(tester.takeException(), isNull);
  });
}
