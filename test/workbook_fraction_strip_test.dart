import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/fraction_quantity.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/widgets/workbook_fraction_strip.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = CurriculumExercise(
  mode: TrainingMode.fractions,
  prompt: 'Wie viel sind 3/4 von 20?',
  key: 'fraction:parts:3:4:20',
  answer: 15,
  maxAnswerValue: 20,
  hint: 'Teile zuerst das Ganze.',
);
const next = CurriculumExercise(
  mode: TrainingMode.fractions,
  prompt: 'Wie viel ist 1/2 von 18?',
  key: 'fraction:half:18',
  answer: 9,
  maxAnswerValue: 18,
  hint: 'Teile zuerst das Ganze.',
);

class _FixedFractions extends CurriculumExerciseGenerator {
  int count = 0;
  @override
  CurriculumExercise generate({
    required TrainingMode mode,
    required GradeLevel gradeLevel,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
  }) => count++ == 0 ? first : next;
}

Finder piece(int index) => find.byKey(ValueKey('touch-fraction-piece-$index'));
Finder cell(int index) => find.byKey(ValueKey('touch-fraction-piece-cell-$index'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Mengenbrüche werden korrekt gelesen, Größenbrüche bleiben unberührt', () {
    for (final (key, n, d, w) in [
      ('fraction:half:20', 1, 2, 20),
      ('fraction:quarter:16', 1, 4, 16),
      ('fraction:parts:3:4:20', 3, 4, 20),
      ('remediation:fractionPart:fraction:parts:2:4:8', 2, 4, 8),
    ]) {
      final relation = FractionQuantity.fromTaskKey(key)!;
      expect((relation.numerator, relation.denominator, relation.whole), (n,d,w));
    }
    expect(FractionQuantity.fromTaskKey('fraction:time'), isNull);
    expect(FractionQuantity.fromTaskKey('fraction:volume'), isNull);
    expect(FractionQuantity.fromTaskKey('fraction:parts:3:4:21'), isNull);
  });

  test('Tatsächliche Einteilung und Markierung steuern unterschiedliche Hilfen', () {
    String? hint(int partSize, int marked, int actual) =>
        ErrorClassifier.firstResponseHintForAttempt(
          mode: TrainingMode.fractions,
          taskKey: first.key,
          expected: first.answer,
          actual: actual,
          pattern: ErrorPattern.fractionPart,
          fractionPartSize: partSize,
          fractionMarkedCount: marked,
        );
    expect(hint(4,3,12), contains('noch zu wenig'));
    expect(hint(6,3,18), contains('zu viel'));
    expect(hint(5,2,10), contains('zu wenige Teile'));
    expect(hint(5,4,20), contains('zu viele Teile'));
    expect(hint(5,3,15), isNull);
    // Numerically similar wrong input is not misdiagnosed as a mere
    // calculation slip: the two marked half-parts together were too small.
    expect(ErrorClassifier.firstResponseHintForAttempt(
      mode: TrainingMode.fractions,
      taskKey: 'fraction:half:20',
      expected: 10,
      actual: 9, // Existing wrong-answer sentinel, not the constructed total.
      pattern: ErrorPattern.fractionPart,
      fractionPartSize: 5,
      fractionMarkedCount: 2,
    ), contains('noch zu wenig'));
  });

  testWidgets('320px/200 Prozent: gleich breite Teile, voller Text, tatsächlicher markierter Anteil',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics = tester.ensureSemantics();
    final answers = <int>[];
    final plan = TouchInteractionPlan.forTask(
      mode: first.mode,
      taskKey: first.key,
      answer: first.answer,
      maxValue: 20,
    )!;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: TouchAnswerInteraction(plan: plan, onAnswer: answers.add),
      )),
    ));
    Future<void> tap(Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(piece(0));
    await tester.pumpAndSettle();
    final legend = find.text('Jeder Abschnitt: 1/4 des Balkens');
    expect(legend, findsOneWidget);
    final style = tester.widget<Text>(legend).style!;
    expect(MediaQuery.textScalerOf(tester.element(legend)).scale(style.fontSize!), style.fontSize! * 2);
    expect(tester.widget<Text>(legend).maxLines, isNull);
    final width = tester.getRect(cell(0)).width;
    for (var index = 0; index < 4; index++) {
      final rect = tester.getRect(cell(index));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320.001));
      expect(rect.width, closeTo(width, 0.01));
      expect(rect.width, greaterThanOrEqualTo(48));
      if (index > 0) expect(rect.left, closeTo(tester.getRect(cell(index-1)).right, 0.01));
      expect(find.bySemanticsLabel('Abschnitt ${index+1} von 4, Bruchteil 1/4'), findsOneWidget);
    }
    final plus = find.byKey(const ValueKey('touch-fraction-part-add'));
    for (var i = 0; i < 5; i++) await tap(plus);
    expect(find.text('Gebaut: 4 × 5 = 20\nGanzes: 20'), findsOneWidget);
    expect(find.text('Deine Auswahl: 0/4\n0 × 5 = 0'), findsOneWidget);
    expect(find.text('3/4 von 20 = 15'), findsNothing);
    final submit = find.byKey(const ValueKey('touch-fraction-submit'));
    await tap(submit);
    expect(answers.last, isNot(15));
    for (var i = 0; i < 4; i++) await tap(piece(i));
    expect(find.text('Deine Auswahl: 4/4\n4 × 5 = 20'), findsOneWidget);
    await tap(submit);
    expect(answers.last, isNot(15));
    await tap(piece(3));
    expect(find.text('Deine Auswahl: 3/4\n3 × 5 = 15'), findsOneWidget);
    expect(answers, hasLength(2)); // Own live work, not an automatic success.
    await tap(submit);
    expect(answers.last, 15);
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bruchhilfe bleibt eine leere Einteilung mit offener Rechnung',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.fractionPart,
        taskKey: 'fraction:parts:3:4:20',
        expected: 15,
        methodKey: 'fraction:equalParts',
      )),
    ));
    final strip = tester.widget<WorkbookFractionStrip>(find.byType(WorkbookFractionStrip));
    expect(strip.denominator, 4);
    expect(strip.selected, isEmpty);
    expect(strip.onSelect, isNull);
    expect(find.text('20 ÷ 4 = ?'), findsOneWidget);
    expect(find.text('3 × ? = ?'), findsOneWidget);
    expect(find.text('3 × 5 = 15'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gezielte Leseprobe zeigt leere Bruchstreifen vor der Einteilung', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    await tester.pumpWidget(MaterialApp(
      home: CurriculumTrainingScreen(
        controller: controller,
        mode: TrainingMode.fractions,
        targetCompetency: MicroCompetencyId.fractionEqualParts,
        targetTasks: 2,
        exerciseGenerator: _FixedFractions(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workbook-fraction-piece-0')), findsOneWidget);
    expect(piece(0), findsNothing);
    final choice = find.widgetWithText(FilledButton, '5');
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    expect(choice.hitTestable(), findsOneWidget);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workbook-fraction-piece-0')), findsNothing);
    expect(piece(0), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (size, count, candidate, message) in [
    (4,3,12,'noch zu wenig'), (5,2,10,'zu wenige Teile'),
  ]) {
    testWidgets('Bruch $size/$count: individuelle Hilfe, eigene Korrektur und unabhängige Folgeübung',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = AppController();
      await controller.load();
      controller.gradeLevel = GradeLevel.fourth;
      controller.numberRange = NumberRangeLevel.hundred;
      await tester.pumpWidget(MaterialApp(
        home: CurriculumTrainingScreen(
          controller: controller,
          mode: TrainingMode.fractions,
          targetTasks: 2,
          exerciseGenerator: _FixedFractions(),
        ),
      ));
      await tester.pumpAndSettle();
      Future<void> tap(Finder target) async {
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(target, 240,
              scrollable: find.byType(Scrollable).first);
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      final plus = find.byKey(const ValueKey('touch-fraction-part-add'));
      final submit = find.byKey(const ValueKey('touch-fraction-submit'));
      for (var i = 0; i < size; i++) await tap(plus);
      for (var i = 0; i < count; i++) await tap(piece(i));
      await tap(submit);
      expect(find.textContaining(message), findsOneWidget);
      await tap(submit);
      await tap(find.byKey(const ValueKey('help-show-visual')));
      expect(find.text('20 ÷ 4 = ?'), findsOneWidget);
      final aid = tester.widget<WorkbookFractionStrip>(find.descendant(
        of: find.byKey(const ValueKey('help-fraction-quantity')),
        matching: find.byType(WorkbookFractionStrip),
      ));
      expect(aid.selected, isEmpty);
      if (size < 5) await tap(plus);
      if (count < 3) await tap(piece(2));
      await tap(submit);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('20 ÷ 4 = ?'), findsNothing);
      expect(find.text('0 von 2 Teilen markiert'), findsOneWidget);
      final slider = find.byKey(const ValueKey('touch-fraction-part-slider'));
      tester.widget<Slider>(slider).onChanged!(9);
      await tester.pump();
      await tap(piece(0));
      await tap(submit);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'), findsOneWidget);
      final session = controller.history.singleWhere((entry) => entry.mode == TrainingMode.fractions);
      expect(session.total, 2);
      expect(session.correctFirstTry, 1);
      expect(session.incorrectAttempts, 2);
      expect(controller.coreTrainingSessionProgress, isNull);
      final diagnostic = controller.diagnostics.where((entry) => entry.taskKey == first.key);
      expect(diagnostic.single.actual, candidate);
      final assisted = controller.microObservations.where((entry) => entry.taskKey == first.key && entry.correct);
      final independent = controller.microObservations.where((entry) => entry.taskKey == next.key && entry.correct);
      expect(assisted, isNotEmpty);
      expect(assisted.every((entry) => entry.usedHelp), isTrue);
      expect(independent, isNotEmpty);
      expect(independent.every((entry) => !entry.usedHelp), isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
