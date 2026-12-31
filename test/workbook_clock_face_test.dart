import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/clock_reading.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/widgets/workbook_clock_face.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = StructuredExercise(
  mode: TrainingMode.clock,
  prompt: 'Welche Uhrzeit zeigt die Uhr?',
  answer: 0,
  hint: 'Lies beide Zeiger.',
  key: 'clock:7:30',
  choices: ['7:30 Uhr', '12:00 Uhr', '6:30 Uhr', '9:00 Uhr'],
  clockHour: 7,
  clockMinute: 30,
);
const next = StructuredExercise(
  mode: TrainingMode.clock,
  prompt: 'Welche Uhrzeit zeigt die Uhr?',
  answer: 2,
  hint: 'Lies beide Zeiger.',
  key: 'clock:3:0',
  choices: ['1:00 Uhr', '3:30 Uhr', '3:00 Uhr', '12:30 Uhr'],
  clockHour: 3,
  clockMinute: 0,
);

class _FixedClocks extends StructuredExerciseGenerator {
  int count = 0;
  @override
  StructuredExercise generate({
    required TrainingMode mode,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
    GradeLevel gradeLevel = GradeLevel.second,
    bool transferEmphasis = false,
  }) => count++ == 0 ? first : next;
}

Finder number(int n, {String prefix = 'workbook-clock-number'}) =>
    find.byKey(ValueKey('$prefix-$n'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Stundenzeiger bewegt sich kontinuierlich, Beschreibung enthält nur Zeigerposition', () {
    expect(WorkbookClockFace.minuteAngle(0), closeTo(-math.pi/2, 0.0001));
    expect(WorkbookClockFace.minuteAngle(15), closeTo(0, 0.0001));
    expect(WorkbookClockFace.hourAngle(7,30),
        closeTo((7.5*math.pi/6)-math.pi/2, 0.0001));
    expect(WorkbookClockFace.hourAngle(12,45),
        closeTo((.75*math.pi/6)-math.pi/2, 0.0001));
    final reading = ClockReading.fromTaskKey('clock:7:30')!;
    expect(reading.handDescription, contains('zwischen 7 und 8'));
    expect(reading.handDescription, contains('Langer Zeiger zeigt auf die 6'));
    expect(reading.handDescription, isNot(contains('7:30')));
  });

  test('Minutenbereich und selbstständige Leseprobe hängen nicht vom Sollwert ab', () {
    for (final (range, minutes) in [
      (20, [0,30]), (100, [0,15,30,45]),
    ]) {
      final generator = StructuredExerciseGenerator(random: math.Random(11));
      for (var i = 0; i < 50; i++) {
        final task = generator.generate(
          mode: TrainingMode.clock,
          maxValue: range,
          targetCompetency: MicroCompetencyId.clockReading,
        );
        final plan = TouchInteractionPlan.forTask(
          mode: task.mode,
          taskKey: task.key,
          answer: task.answer,
          maxValue: range,
          choices: task.choices,
          clockHour: task.clockHour,
          clockMinute: task.clockMinute,
        )!;
        expect(plan.dataValues, minutes);
        expect(task.checkpoints.single.choices,
            minutes.map((m) => '$m Minuten').toList());
      }
      for (final minute in minutes) {
        final plan = TouchInteractionPlan.forTask(
          mode: TrainingMode.clock, taskKey: 'clock:4:$minute',
          answer: 0, maxValue: range,
          choices: ['4:${minute.toString().padLeft(2, '0')} Uhr', '12:00 Uhr'],
          clockHour: 4, clockMinute: minute,
        )!;
        expect(plan.dataValues, minutes);
      }
    }
  });

  test('Beobachtete Zeiger unterscheiden Stunden- und Minutenfehler trotz gleichem Wrong-Sentinel', () {
    String? hint(int hour, int minute) =>
        ErrorClassifier.firstResponseHintForAttempt(
          mode: TrainingMode.clock, taskKey: first.key,
          expected: first.answer, actual: -1,
          pattern: ErrorPattern.clockReading,
          observedClockHour: hour, observedClockMinute: minute,
        );
    expect(hint(7,0), contains('kurze Zeiger stimmt'));
    expect(hint(8,30), contains('begonnene Stunde, nicht die nächste'));
    expect(hint(6,30), contains('Minuten stimmen'));
    expect(hint(6,0), contains('Zeiger getrennt'));
    final fallback = ErrorClassifier.firstResponseHintForAttempt(
      mode: TrainingMode.clock, taskKey: first.key, expected: 0, actual: 2,
      pattern: ErrorPattern.clockReading, clockChoices: first.choices,
    );
    expect(fallback, contains('Minuten stimmen'));
  });

  testWidgets('320px/200 Prozent: alle tatsächlichen Ziffernglyphen passen und überlappen nicht',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Padding(
        padding: EdgeInsets.all(16),
        child: WorkbookClockFace(hour: 7, minute: 30),
      )),
    ));
    final rects = <Rect>[];
    for (var n = 1; n <= 12; n++) {
      final finder = number(n);
      final rect = tester.getRect(finder);
      expect(rect.left, greaterThanOrEqualTo(15.999));
      expect(rect.right, lessThanOrEqualTo(304.001));
      for (final other in rects) {
        expect(rect.overlaps(other), isFalse, reason: 'Ziffer $n');
      }
      rects.add(rect);
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      final text = '$n';
      final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length));
      expect(boxes, isNotEmpty);
      for (final box in boxes) {
        expect(box.left, greaterThanOrEqualTo(-0.001));
        expect(box.right, lessThanOrEqualTo(paragraph.size.width + 0.001));
      }
      final style = tester.widget<Text>(finder).style!;
      expect(MediaQuery.textScalerOf(tester.element(finder)).scale(style.fontSize!), 24);
    }
    expect(tester.getCenter(number(12)).dy, lessThan(tester.getCenter(number(6)).dy));
    expect(tester.getCenter(number(3)).dx, greaterThan(tester.getCenter(number(9)).dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Normale visuelle Hilfe zeigt auch bei ehemaliger Beispielzeit kein Zifferblatt mit vorgestellter Lösung',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.clockReading,
        taskKey: 'clock:3:0',
        expected: 0,
        methodKey: 'clock:readHands',
      )),
    ));
    final face = tester.widget<WorkbookClockFace>(find.byType(WorkbookClockFace));
    expect(face.hour, isNull);
    expect(face.minute, isNull);
    expect(face.onPosition, isNull);
    for (var n = 1; n <= 12; n++) {
      expect(number(n,prefix:'help-clock-number'), findsOneWidget);
    }
    expect(find.text('Eine Zahl weiter = 5 Minuten'), findsOneWidget);
    expect(find.text('3:00 Uhr'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320px/200 Prozent: echte Schritt-Tasten und Zifferblatt beim Einstellen',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final answers = <int>[];
    final plan = TouchInteractionPlan.forTask(
      mode: TrainingMode.clock, taskKey: 'clock:12:0', answer: 0,
      maxValue: 20, choices: ['12:00 Uhr','1:00 Uhr','1:30 Uhr'],
      clockHour: 12, clockMinute: 0,
    )!;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: TouchAnswerInteraction(plan: plan, onAnswer: answers.add),
      )),
    ));
    final value = find.byKey(const ValueKey('touch-clock-value'));
    expect(tester.widget<Text>(value).data, '12:00 Uhr');
    expect(answers, isEmpty);
    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
      expect(f.hitTestable(), findsOneWidget);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }
    await tap(find.byKey(const ValueKey('touch-clock-forward')));
    expect(tester.widget<Text>(value).data, '1:00 Uhr');
    await tap(find.byKey(const ValueKey('touch-clock-minute-hand')));
    await tap(find.byKey(const ValueKey('touch-clock-forward')));
    expect(tester.widget<Text>(value).data, '1:30 Uhr');
    expect(answers, isEmpty);
    await tap(find.byKey(const ValueKey('touch-clock-submit')));
    expect(answers.single, 2);
    expect(tester.takeException(), isNull);
  });

  for (final (wrongHour, wrongMinute, message) in [
    (7,0,'kurze Zeiger stimmt'),
    (8,30,'begonnene Stunde, nicht die nächste'),
  ]) {
    testWidgets('Uhr $wrongHour:$wrongMinute: gezielte Hilfe, eigene Korrektur und unabhängige Folgeübung',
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
          controller: controller, mode: TrainingMode.clock, targetTasks: 2,
          exerciseGenerator: _FixedClocks(),
        ),
      ));
      await tester.pumpAndSettle();
      Future<void> visible(Finder target) async {
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(target, 240,
              scrollable: find.byType(Scrollable).first);
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
      }
      Future<void> tap(Finder target) async {
        await visible(target);
        expect(target.hitTestable(), findsOneWidget);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      final dial = find.byKey(const ValueKey('touch-clock-drag-surface'));
      Future<void> tapAngle(double angle) async {
        await visible(dial);
        final rect = tester.getRect(dial);
        final radius = rect.shortestSide * .30;
        await tester.tapAt(rect.center + Offset(math.cos(angle), math.sin(angle))*radius);
        await tester.pumpAndSettle();
      }
      Future<void> setTime(int hour, int minute) async {
        await tap(find.byKey(const ValueKey('touch-clock-minute-hand')));
        await tapAngle(WorkbookClockFace.minuteAngle(minute));
        await tap(find.byKey(const ValueKey('touch-clock-hour-hand')));
        await tapAngle(WorkbookClockFace.hourAngle(hour,minute));
        expect(tester.widget<Text>(find.byKey(const ValueKey('touch-clock-value'))).data,
            '$hour:${minute.toString().padLeft(2,'0')} Uhr');
      }
      final submit = find.byKey(const ValueKey('touch-clock-submit'));
      await setTime(wrongHour, wrongMinute);
      await tap(submit);
      expect(find.textContaining(message), findsOneWidget);
      await tap(submit);
      await tap(find.byKey(const ValueKey('help-show-visual')));
      final aid = tester.widget<WorkbookClockFace>(find.descendant(
        of: find.byKey(const ValueKey('help-clock-reference')),
        matching: find.byType(WorkbookClockFace),
      ));
      expect(aid.hour, isNull);
      expect(aid.minute, isNull);
      await setTime(7,30);
      await tap(submit);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-clock-reference')), findsNothing);
      await setTime(3,0);
      await tap(submit);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'), findsOneWidget);
      final session = controller.history.singleWhere((entry) => entry.mode == TrainingMode.clock);
      expect(session.total, 2);
      expect(session.correctFirstTry, 1);
      expect(session.incorrectAttempts, 2);
      expect(controller.coreTrainingSessionProgress, isNull);
      final diagnostic = controller.diagnostics.where((entry) => entry.taskKey == first.key);
      expect(diagnostic.single.actual, -1); // No scoring/index schema change.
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
