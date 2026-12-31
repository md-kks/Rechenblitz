import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_basic_word_workbook.dart';
import 'package:rechenblitz/subjects/german/german_compound_error.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_spelling_transform.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const fieldKey = ValueKey('german-basic-word-workbook');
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
  final visible = tester.getRect(target).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(visible.isEmpty, isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}
Future<void> choose(WidgetTester tester, String part) => tap(tester, find.widgetWithText(FilledButton, part));
String built(WidgetTester tester) => tester.widget<Text>(find.byKey(resultKey)).data!;

void main() {
  test('14 remaining basic builders have unique original spellings and four proof forms', () {
    final tasks = GermanTaskCatalog.tasks.where(GermanBasicWordWorkbook.appliesTo).toList();
    expect(tasks, hasLength(14));
    for (final exercise in tasks) {
      final parts = GermanCompoundAnalysis.uniqueParts(exercise)!;
      expect(parts.join(), exercise.acceptedAnswers.single);
      expect(GermanBasicWordWorkbook.classify(exercise, parts), isNull);
      expect(GermanBasicWordWorkbook.classify(exercise, parts.take(1).toList()), GermanCompoundError.incomplete);
      expect(GermanBasicWordWorkbook.classify(exercise, parts.reversed.toList()), GermanCompoundError.order);
      expect(GermanBasicWordWorkbook.classify(exercise, [exercise.choices.singleWhere((p) => !parts.contains(p))]), GermanCompoundError.otherParts);
    }
    for (final entry in <String, String>{
      'g4-spell-trip-build': 'Fahrten', 'g4-spell-forest-build': 'Wälder',
      'g4-spell-day-root-build': 'Tage', 'g4-spell-wheel-build': 'Räder',
    }.entries) {
      final exercise = task(entry.key);
      expect(GermanSpellingTransform.forTask(exercise)?.source, entry.value);
      expect(GermanSpellingTransform.forTask(exercise)?.targetParts.join(), exercise.acceptedAnswers.single);
    }
    final family = task('g2-family-driver-build');
    final sound = task('g1-build-touch-lampe');
    final proof = task('g1-build-touch-mond');
    final hints = [family, sound, proof].map((t) =>
      GermanSupportCatalog.secondHintForTask(t, compoundError: GermanCompoundError.otherParts)).toSet();
    expect(hints, hasLength(3));
    for (final exercise in [family,sound,proof]) {
      final hint = GermanSupportCatalog.secondHintForTask(exercise, compoundError: GermanCompoundError.otherParts);
      expect(hint, isNot(contains(exercise.acceptedAnswers.single)));
    }
  });

  testWidgets('word field shows chosen parts, distinguishes errors, restores and transfers', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g1-build-touch-haus');
    final next = task('g1-build-sun');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.first, tasks: [first, next], speak: (_) async {},
      draft: saved, onDraftChanged: (v) => draft = v, onComplete: (v) => completed = v,
    ));
    final undo = find.byKey(const ValueKey('german-word-builder-undo'));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.byKey(fieldKey), findsOneWidget);
    expect(built(tester), ' ');
    expect(find.text('Haus'), findsNothing);
    expect(find.byKey(const ValueKey('german-compound-part-0')), findsNothing);
    await choose(tester, 'Hau');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentCompoundError, GermanCompoundError.incomplete);
    expect(find.text(GermanSupportCatalog.firstHintForTask(first, compoundError: GermanCompoundError.incomplete)), findsOneWidget);
    await choose(tester, 'ß');
    expect(built(tester), 'Hauß');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentCompoundError, GermanCompoundError.otherParts);
    final hint = GermanSupportCatalog.secondHintForTask(first, compoundError: GermanCompoundError.otherParts);
    expect(find.text(hint), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(built(tester), 'Hauß');
    expect(find.text(hint), findsOneWidget);
    await tap(tester, undo);
    await choose(tester, 's');
    await tap(tester, find.byKey(submitKey));
    expect(draft?.currentCompoundError, isNull);
    expect(built(tester), ' ');
    await choose(tester, 'Son');
    await choose(tester, 'ne');
    expect(built(tester), 'Sonne');
    await tap(tester, find.byKey(submitKey));
    expect(completed?.taskResults.first.firstMistakeKind, GermanMistakeKind.wordBuilding);
    expect(completed?.taskResults.first.incorrectAttempts, 2);
    expect(completed?.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('word-family writable field is neutral and legible at 320px 200 percent', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise = task('g2-family-driver-build');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.second, tasks: [exercise], speak: (_) async {},
      supportEnabled: false, sessionKind: GermanSessionKind.assessment,
      onComplete: (v) => completed = v,
    )));
    await tester.pumpAndSettle();
    await choose(tester, 'Fall');
    await choose(tester, 'er');
    await tap(tester, find.byKey(submitKey));
    expect(find.text('Denkhinweis'), findsNothing);
    final undo = find.byKey(const ValueKey('german-word-builder-undo'));
    await tap(tester, undo);
    await tap(tester, undo);
    await choose(tester, 'Fahr');
    await choose(tester, 'er');
    final result = find.byKey(resultKey);
    await reveal(tester, result, delta: -100);
    expect(built(tester), 'Fahrer');
    final paragraph = tester.renderObject<RenderParagraph>(result);
    expect(paragraph.maxLines, isNull);
    expect(paragraph.overflow, TextOverflow.visible);
    for (final glyph in RegExp(r'\S').allMatches('Fahrer')) {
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
