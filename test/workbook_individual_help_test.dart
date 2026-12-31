import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedNeighbor extends StructuredExerciseGenerator {
  @override
  StructuredExercise generate({
    required TrainingMode mode,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
    GradeLevel gradeLevel = GradeLevel.second,
    bool transferEmphasis = false,
  }) => const StructuredExercise(
    mode: TrainingMode.neighbors,
    prompt: 'Was ist der Nachfolger von 12?',
    answer: 13,
    hint: 'Gehe einen Schritt weiter.',
    key: 'neighbor:12:after',
  );
}

String? hint(TrainingMode mode, String key, int expected, int actual,
    {MathFact? fact}) =>
    ErrorClassifier.firstResponseHintForAttempt(
      mode: mode,
      taskKey: key,
      expected: expected,
      actual: actual,
      fact: fact,
      pattern: ErrorClassifier.classify(
        mode: mode,
        taskKey: key,
        expected: expected,
        actual: actual,
        fact: fact,
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Zahlenfreunde und Stellenwerte beantworten verschiedene Fehler gezielt',
      () {
    final fact = MathFact(a: 6, b: 4, operation: MathOperation.plus);
    expect(hint(TrainingMode.numberFriends, fact.key, 4, 3, fact: fact),
        contains('zu klein'));
    expect(hint(TrainingMode.numberFriends, fact.key, 4, 5, fact: fact),
        contains('zu viele'));
    expect(hint(TrainingMode.numberFriends, fact.key, 4, 10, fact: fact),
        contains('Das Ganze'));
    expect(hint(TrainingMode.numberFriends, fact.key, 4, 4, fact: fact), isNull);
    expect(hint(TrainingMode.placeValue, 'place:47', 47, 74),
        contains('Zehner stehen links'));
    expect(hint(TrainingMode.largeNumbers, 'large:decompose:3042', 3042, 342),
        contains('Nullstellen'));
  });

  test('Lücken unterscheiden Gesamtzahl und bereits bekannten Teil', () {
    const key = 'gap:+:7:5:b';
    expect(hint(TrainingMode.missingNumber, key, 5, 12), contains('Summe'));
    expect(hint(TrainingMode.missingNumber, key, 5, 7), contains('schon'));
    expect(hint(TrainingMode.missingNumber, key, 5, 6), contains('Abstand'));
  });

  test('Folgen unterscheiden falsche Richtung und falsche Schrittweite', () {
    const key = 'sequence:+:2:5';
    expect(hint(TrainingMode.sequences, key, 17, 7), contains('Richtung'));
    expect(hint(TrainingMode.sequences, key, 17, 13), contains('Schrittweite'));
    expect(hint(TrainingMode.sequences, key, 17, 17), isNull);
  });

  for (final (wrong, message) in [(11, 'Prüfe die Richtung'),
      (15, 'Die Richtung stimmt. Gehe nur einen Strich')]) {
    testWidgets('Nachbarzahl: $wrong führt zu passender Hilfe und assistierter Lösung',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = AppController();
      await controller.load();
      controller.gradeLevel = GradeLevel.second;
      controller.numberRange = NumberRangeLevel.twenty;
      await tester.pumpWidget(MaterialApp(
        home: StructuredTrainingScreen(
          controller: controller,
          mode: TrainingMode.neighbors,
          targetTasks: 1,
          exerciseGenerator: _FixedNeighbor(),
        ),
      ));
      await tester.pumpAndSettle();
      final slider = find.byKey(const ValueKey('touch-number-line-slider'));
      final submit = find.byKey(const ValueKey('touch-number-line-submit'));
      Future<void> answer(int value) async {
        tester.widget<Slider>(slider).onChanged!(value.toDouble());
        await tester.pump();
        await tester.ensureVisible(submit);
        await tester.pumpAndSettle();
        await tester.tap(submit);
        await tester.pumpAndSettle();
      }
      await answer(wrong);
      expect(find.textContaining(message), findsOneWidget);
      expect(find.textContaining('Hilfe ·'), findsNothing);
      await answer(wrong);
      expect(find.textContaining('Hilfe ·'), findsOneWidget);
      final visual = find.byKey(const ValueKey('help-show-visual'));
      await tester.ensureVisible(visual);
      await tester.pumpAndSettle();
      await tester.tap(visual);
      await tester.pumpAndSettle();
      expect(find.text('12 + 1 = ?'), findsOneWidget);
      expect(find.text('12 + 1 = 13'), findsNothing);
      await answer(13);
      // The success message is intentionally shown for 550 ms before the
      // round completes. Finish that real delay before checking its result.
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'), findsOneWidget);
      expect(find.text('0 von 1 direkt richtig'), findsOneWidget);
      final session = controller.history.singleWhere(
        (entry) => entry.mode == TrainingMode.neighbors,
      );
      expect(session.total, 1);
      expect(session.correctFirstTry, 0);
      expect(session.incorrectAttempts, 2);
      expect(controller.coreTrainingSessionProgress, isNull);
      final recorded = controller.diagnostics.where(
        (entry) => entry.taskKey == 'neighbor:12:after',
      );
      expect(recorded, hasLength(1));
      expect(recorded.single.actual, wrong);
      expect(recorded.single.correct, isFalse);
      final observations = controller.microObservations.where(
        (entry) => entry.taskKey == 'neighbor:12:after' && entry.correct,
      );
      expect(observations, isNotEmpty);
      expect(observations.every((entry) => entry.usedHelp), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Visuelle Stellenwertzerlegung bleibt eine leere Tafel',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.placeValue,
        taskKey: 'large:decompose:3042',
        expected: 3042,
        methodKey: 'largeNumbers:decompose',
      )),
    ));
    final table = find.byKey(const ValueKey('help-large-decompose-table'));
    expect(table, findsOneWidget);
    expect(find.descendant(of: table, matching: find.text('?')), findsNWidgets(7));
    expect(find.descendant(of: table, matching: find.text('3042')), findsNothing);
    expect(find.descendant(of: table, matching: find.text('3')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Fehlender Minuend bleibt in der Darstellung offen',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.inverseOperation,
        taskKey: 'gap:-:12:5:a',
        expected: 12,
        methodKey: 'missingNumber:minuend-inverse',
      )),
    ));
    expect(find.text('7 + 5 = ?'), findsOneWidget);
    expect(find.text('12'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
