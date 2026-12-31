import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/widgets/workbook_length_ruler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const addition = StructuredExercise(
  mode: TrainingMode.measures,
  prompt: 'Ein Band ist 7 cm lang. Ein zweites Stück ist 5 cm lang. Wie lang sind beide zusammen?',
  answer: 12,
  hint: 'Beide Stücke kommen zusammen.',
  key: 'measure:add:ribbon:7:5',
  answerSuffix: 'cm',
);
const subtraction = StructuredExercise(
  mode: TrainingMode.measures,
  prompt: 'Ein Seil ist 18 cm lang. 7 cm werden abgeschnitten. Wie viele cm bleiben?',
  answer: 11,
  hint: 'Ein Stück wird abgeschnitten.',
  key: 'measure:subtract:rope:18:7',
  answerSuffix: 'cm',
);

class _FixedLengths extends StructuredExerciseGenerator {
  _FixedLengths(this.first, this.next);
  final StructuredExercise first;
  final StructuredExercise next;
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

class _RecordingSpeechController extends AppController {
  final spoken = <String>[];
  @override
  Future<void> speakOnDemand(String text) async {
    spoken.add(text);
  }
}

Finder rulerLabel(int n) =>
    find.byKey(ValueKey('workbook-length-ruler-label-$n'));
Finder bar(int n) => find.byKey(ValueKey('workbook-length-bar-$n'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (screen, scale, fontSize) in [
    (const Size(412, 915), 1.0, 24.0),
    (const Size(320, 640), 2.0, 22.0),
  ]) {
    testWidgets('Längengeschichte bei ${screen.width}px und ${scale * 100}% bleibt lesbar und vorlesbar',
        (tester) async {
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = _RecordingSpeechController();
      await controller.load();
      controller.gradeLevel = GradeLevel.second;
      controller.numberRange = NumberRangeLevel.twenty;
      await tester.pumpWidget(MaterialApp(
        home: StructuredTrainingScreen(
          controller: controller,
          mode: TrainingMode.measures,
          targetTasks: 2,
          exerciseGenerator: _FixedLengths(addition, subtraction),
        ),
      ));
      await tester.pumpAndSettle();
      final prompt = find.text(addition.prompt);
      final style = tester.widget<Text>(prompt);
      expect(style.textAlign, TextAlign.start);
      expect(style.style!.fontSize, fontSize);
      expect(style.style!.fontWeight, FontWeight.w500);
      expect(MediaQuery.textScalerOf(tester.element(prompt))
          .scale(style.style!.fontSize!), fontSize * scale);
      expect(style.maxLines, isNull);
      final speaker = find.byTooltip('Aufgabe vorlesen');
      await tester.ensureVisible(speaker);
      await tester.pumpAndSettle();
      expect(speaker.hitTestable(), findsOneWidget);
      await tester.tap(speaker);
      await tester.pumpAndSettle();
      expect(controller.spoken, [addition.prompt]);
      final submit = find.byKey(const ValueKey('touch-length-ruler-submit'));
      if (submit.evaluate().isEmpty) {
        await tester.scrollUntilVisible(submit, 240,
            scrollable: find.byType(Scrollable).first);
      }
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      expect(submit.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Kurze Umrechnungsaufgabe behält große Rechenheft-Schrift',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const conversion = StructuredExercise(
      mode: TrainingMode.measures,
      prompt: '4 dm sind wie viele cm?',
      answer: 40,
      hint: '1 dm = 10 cm.',
      key: 'measure:convert:dm-cm:4',
      maxAnswerValue: 40,
      answerSuffix: 'cm',
    );
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    await tester.pumpWidget(MaterialApp(
      home: StructuredTrainingScreen(
        controller: controller,
        mode: TrainingMode.measures,
        targetTasks: 2,
        exerciseGenerator: _FixedLengths(conversion, addition),
      ),
    ));
    await tester.pumpAndSettle();
    final prompt = tester.widget<Text>(find.text(conversion.prompt));
    expect(prompt.textAlign, TextAlign.center);
    expect(prompt.style!.fontSize, 34);
    expect(prompt.style!.fontWeight, FontWeight.w800);
    expect(tester.takeException(), isNull);
  });

  test('Linealbereich bleibt für alle geeigneten Aufgaben unabhängig von Sollantwort und Zahlenraum', () {
    for (final range in [10, 20, 100, 1000, 10000, 1000000]) {
      for (var a = 0; a <= 35; a++) {
        for (var b = 0; b <= 35; b++) {
          for (final subtract in [false, true]) {
            if (subtract && b > a) continue;
            final expected = subtract ? a - b : a + b;
            final plan = TouchInteractionPlan.forTask(
              mode: TrainingMode.measures,
              taskKey: 'measure:${subtract ? 'subtract:rope' : 'add:ribbon'}:$a:$b',
              answer: expected,
              maxValue: range,
              answerSuffix: 'cm',
            );
            final within = subtract ? a : a + b;
            if (within > 0 && within <= 30) {
              expect(plan?.kind, TouchInteractionKind.lengthRulerOperation);
              expect(plan?.minValue, 0);
              expect(plan?.maxValue, 30);
              expect(expected, inInclusiveRange(0, 30));
            } else {
              expect(plan, isNull);
            }
          }
        }
      }
    }
  });

  test('Längenhypothesen unterscheiden Rechenrichtung und bekannten Teil', () {
    String? hint(StructuredExercise task, int value) =>
        ErrorClassifier.firstResponseHintForAttempt(
          mode: task.mode,
          taskKey: task.key,
          expected: task.answer,
          actual: value,
          pattern: ErrorPattern.unitConversion,
        );
    expect(hint(addition, 2), contains('Rechenrichtung'));
    expect(hint(addition, 7), contains('erste Länge'));
    expect(hint(addition, 5), contains('zweite Länge'));
    expect(hint(subtraction, 25), contains('Rechenrichtung'));
    expect(hint(subtraction, 7), contains('abgeschnittenen Stück'));
    expect(hint(subtraction, 18), contains('ganze Seillänge'));
    expect(hint(addition, 12), isNull);
  });

  testWidgets('320px/200 Prozent: echte Zentimeter, proportionale Strecken und antippbare Skala',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final answers = <int>[];
    final plan = TouchInteractionPlan.forTask(
      mode: addition.mode,
      taskKey: addition.key,
      answer: addition.answer,
      maxValue: 20,
    )!;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TouchAnswerInteraction(plan: plan, onAnswer: answers.add),
        ),
      )),
    ));
    final slider = find.byKey(const ValueKey('touch-length-ruler-slider'));
    final zero = tester.getCenter(rulerLabel(0)).dx;
    final end = tester.getCenter(rulerLabel(30)).dx;
    final cm = (end - zero) / 30;
    expect(tester.getRect(bar(1)).width, closeTo(7 * cm, 0.01));
    expect(tester.getRect(bar(2)).width, closeTo(5 * cm, 0.01));
    expect(tester.getRect(bar(1)).left, closeTo(zero, 0.01));
    expect(tester.getRect(bar(2)).left, closeTo(zero, 0.01));
    expect(find.text('12 cm'), findsNothing);
    final labels = [
      for (var i = 0; i <= 30; i++)
        if (rulerLabel(i).evaluate().isNotEmpty) rulerLabel(i),
    ];
    expect(labels.length, greaterThanOrEqualTo(3));
    for (var i = 0; i < labels.length; i++) {
      final rect = tester.getRect(labels[i]);
      expect(rect.left, greaterThanOrEqualTo(15.999));
      expect(rect.right, lessThanOrEqualTo(304.001));
      if (i > 0) expect(rect.overlaps(tester.getRect(labels[i - 1])), isFalse);
    }
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    final ten = tester.getCenter(rulerLabel(10)).dx;
    await tester.tapAt(Offset(ten, tester.getCenter(slider).dy));
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 10);
    expect(answers, isEmpty);
    // Exact 12cm is available even though it is not a printed endpoint.
    await tester.tapAt(Offset(zero + 12 * cm, tester.getCenter(slider).dy));
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 12);
    final submit = find.byKey(const ValueKey('touch-length-ruler-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    expect(answers.single, 12);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Visuelle Hilfe zeigt bekannte Strecken und offene Rechnung ohne Wahlmarker',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.unitConversion,
        taskKey: 'measure:subtract:rope:18:7',
        expected: 11,
        methodKey: 'measure:calculationPlan',
      )),
    ));
    final widget = tester.widget<WorkbookLengthRuler>(find.byType(WorkbookLengthRuler));
    expect(widget.firstLength, 18);
    expect(widget.secondLength, 7);
    expect(widget.maxValue, 30);
    expect(widget.selectedValue, isNull);
    expect(find.byType(Slider), findsNothing);
    expect(find.text('18 − 7 = ? cm'), findsOneWidget);
    expect(find.text('18 − 7 = 11 cm'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (task, following, wrong, message, equation) in [
    (addition, subtraction, 2, 'Prüfe die Rechenrichtung', '7 + 5 = ? cm'),
    (subtraction, addition, 7, 'abgeschnittenen Stück', '18 − 7 = ? cm'),
  ]) {
    testWidgets('Individuelle Längenhilfe: $wrong, eigener Endpunkt und unabhängige Folgeübung',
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
          mode: TrainingMode.measures,
          targetTasks: 2,
          exerciseGenerator: _FixedLengths(task, following),
        ),
      ));
      await tester.pumpAndSettle();
      final slider = find.byKey(const ValueKey('touch-length-ruler-slider'));
      final submit = find.byKey(const ValueKey('touch-length-ruler-submit'));
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }
      Future<void> answer(int value) async {
        tester.widget<Slider>(slider).onChanged!(value.toDouble());
        await tester.pump();
        await tap(submit);
      }
      expect(tester.widget<Slider>(slider).max, 30);
      await answer(wrong);
      expect(find.textContaining(message), findsOneWidget);
      await answer(wrong);
      await tap(find.byKey(const ValueKey('help-show-visual')));
      expect(find.text(equation), findsOneWidget);
      final aid = find.byKey(ValueKey(task == addition ? 'help-measure-parts' : 'help-measure-whole'));
      expect(tester.widget<WorkbookLengthRuler>(aid).selectedValue, isNull);
      await answer(task.answer);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text(equation), findsNothing);
      await answer(following.answer);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'), findsOneWidget);
      final session = controller.history.singleWhere((entry) => entry.mode == TrainingMode.measures);
      expect(session.total, 2);
      expect(session.correctFirstTry, 1);
      expect(session.incorrectAttempts, 2);
      expect(controller.coreTrainingSessionProgress, isNull);
      final diagnostic = controller.diagnostics.where((entry) => entry.taskKey == task.key);
      expect(diagnostic.single.actual, wrong);
      final assisted = controller.microObservations.where((entry) => entry.taskKey == task.key && entry.correct);
      final independent = controller.microObservations.where((entry) => entry.taskKey == following.key && entry.correct);
      expect(assisted, isNotEmpty);
      expect(assisted.every((entry) => entry.usedHelp), isTrue);
      expect(independent, isNotEmpty);
      expect(independent.every((entry) => !entry.usedHelp), isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
