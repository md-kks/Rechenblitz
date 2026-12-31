import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/widgets/workbook_rectangle.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = CurriculumExercise(
  mode: TrainingMode.perimeterArea,
  prompt: 'Rechteck: 7 cm lang und 3 cm breit. Wie groß ist der Umfang?',
  answer: 20,
  answerSuffix: 'cm',
  key: 'rect:perimeter:rechteck:7:3',
  hint: 'Addiere die Randseiten.',
  maxAnswerValue: 2000,
);
const next = CurriculumExercise(
  mode: TrainingMode.perimeterArea,
  prompt: 'Rechteck: 4 cm lang und 2 cm breit. Wie groß ist der Umfang?',
  answer: 12,
  answerSuffix: 'cm',
  key: 'rect:perimeter:rechteck:4:2',
  hint: 'Addiere die Randseiten.',
  maxAnswerValue: 2000,
);

class _FixedRectangles extends CurriculumExerciseGenerator {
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

Finder edge(int i) => find.byKey(ValueKey('touch-perimeter-edge-$i'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Umfang unterscheidet mehrere plausible Fehlermuster', () {
    String? hint(int value) => ErrorClassifier.firstResponseHintForAttempt(
      mode: TrainingMode.perimeterArea,
      taskKey: first.key,
      expected: first.answer,
      actual: value,
      pattern: ErrorPattern.perimeterArea,
    );
    expect(hint(10), contains('einer Länge und einer Breite'));
    expect(hint(21), contains('Flächenrechnung'));
    expect(hint(14), contains('zwei gleich langen Seiten'));
    expect(hint(20), isNull);
  });

  for (final (width, height) in [(7, 3), (25, 25), (2, 25), (25, 2)]) {
    testWidgets('Maßstäbliche Figur $width × $height mit 320px und 200 Prozent',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const key = ValueKey('scaled-rectangle');
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Padding(
          padding: const EdgeInsets.all(16),
          child: WorkbookRectangle(widthCm: width, heightCm: height, previewKey: key),
        )),
      ));
      final preview = tester.getRect(find.byKey(key));
      // The painter includes 4px of stroke clearance per side.
      expect((preview.width - 8) / (preview.height - 8), closeTo(width / height, 0.001));
      final labels = find.descendant(
        of: find.byType(WorkbookRectangle), matching: find.byType(Text),
      );
      expect(labels, findsNWidgets(2));
      final firstRect = tester.getRect(labels.at(0));
      final secondRect = tester.getRect(labels.at(1));
      for (final rect in [preview, firstRect, secondRect]) {
        expect(rect.left, greaterThanOrEqualTo(15.999));
        expect(rect.right, lessThanOrEqualTo(304.001));
      }
      expect(firstRect.overlaps(secondRect), isFalse);
      expect(firstRect.overlaps(preview), isFalse);
      expect(secondRect.overlaps(preview), isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Kantenwahl bleibt 320px bei 200 Prozent vollständig bedienbar', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final answers = <int>[];
    final plan = TouchInteractionPlan.forTask(
      mode: TrainingMode.perimeterArea,
      taskKey: 'rect:perimeter:rechteck:25:25',
      answer: 100,
      maxValue: 2000,
    )!;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TouchAnswerInteraction(plan: plan, onAnswer: answers.add),
        ),
      )),
    ));
    for (var i = 0; i < 4; i++) {
      await tester.ensureVisible(edge(i));
      await tester.pumpAndSettle();
      final rect = tester.getRect(edge(i));
      expect(rect.left, greaterThanOrEqualTo(15.999));
      expect(rect.right, lessThanOrEqualTo(304.001));
      await tester.tap(edge(i));
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(edge(i)).selected, isTrue);
    }
    expect(answers, isEmpty);
    final submit = find.byKey(const ValueKey('touch-perimeter-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    expect(answers.single, 100);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Flächenhilfe zeigt Struktur statt fertigem Produkt', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.perimeterArea,
        taskKey: 'rect:area:rechteck:7:3',
        expected: 21,
        methodKey: 'geometry:area',
      )),
    ));
    expect(find.text('7 × 3 = ? cm²'), findsOneWidget);
    expect(find.text('7 × 3 = 21 cm²'), findsNothing);
    expect(tester.widget<WorkbookRectangle>(find.byType(WorkbookRectangle)).shadeInterior, isTrue);
  });

  for (final (wrong, selected, message) in [
    (10, [0, 1], 'einer Länge und einer Breite'),
    (14, [0, 2], 'zwei gleich langen Seiten'),
  ]) {
    testWidgets('Umfang $wrong: eigene Kantenwahl, Hilfe, dann eigene Folgeaufgabe',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = AppController();
      await controller.load();
      controller.gradeLevel = GradeLevel.third;
      controller.numberRange = NumberRangeLevel.hundred;
      await tester.pumpWidget(MaterialApp(
        home: CurriculumTrainingScreen(
          controller: controller,
          mode: TrainingMode.perimeterArea,
          targetTasks: 2,
          exerciseGenerator: _FixedRectangles(),
        ),
      ));
      await tester.pumpAndSettle();
      final submit = find.byKey(const ValueKey('touch-perimeter-submit'));
      final preview = find.byKey(const ValueKey('touch-perimeter-preview'));
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      // Select one edge by its actual position, not only the alternative chip.
      await tester.ensureVisible(preview);
      await tester.pumpAndSettle();
      final rect = tester.getRect(preview);
      await tester.tapAt(Offset(rect.center.dx, rect.top + 4));
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(edge(0)).selected, isTrue);
      await tap(edge(selected.last));
      expect(find.text('Markierte Kanten zusammen: $wrong cm'), findsOneWidget);
      await tap(submit);
      expect(find.textContaining(message), findsOneWidget);
      await tap(submit);
      await tap(find.byKey(const ValueKey('help-show-visual')));
      expect(find.text('2 × (7 + 3) = ? cm'), findsOneWidget);
      expect(find.text('2 × (7 + 3) = 20 cm'), findsNothing);
      for (var i = 0; i < 4; i++) {
        if (!selected.contains(i)) await tap(edge(i));
      }
      await tap(submit);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('2 × (7 + 3) = ? cm'), findsNothing);
      expect(find.text('Markierte Kanten zusammen: 0 cm'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tap(edge(i));
      }
      await tap(submit);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'), findsOneWidget);
      final session = controller.history.singleWhere((entry) => entry.mode == TrainingMode.perimeterArea);
      expect(session.total, 2);
      expect(session.correctFirstTry, 1);
      expect(session.incorrectAttempts, 2);
      expect(controller.coreTrainingSessionProgress, isNull);
      final diagnostics = controller.diagnostics.where((entry) => entry.taskKey == first.key);
      expect(diagnostics.single.actual, wrong);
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
