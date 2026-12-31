import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/number_wall_relation.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/workbook_number_wall.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = StructuredExercise(
  mode: TrainingMode.numberWall,
  prompt: 'Welche Zahl fehlt in der Zahlenmauer?',
  answer: 2,
  hint: 'Rechne mit den Nachbarsteinen.',
  key: 'wall:2-3-4-5-7-12:0',
  wallValues: [2, 3, 4, 5, 7, 12],
  hiddenWallIndex: 0,
);
const next = StructuredExercise(
  mode: TrainingMode.numberWall,
  prompt: 'Welche Zahl fehlt in der Zahlenmauer?',
  answer: 6,
  hint: 'Rechne mit den Nachbarsteinen.',
  key: 'wall:6-2-3-8-5-13:0',
  wallValues: [6, 2, 3, 8, 5, 13],
  hiddenWallIndex: 0,
);

class _FixedWalls extends StructuredExerciseGenerator {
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

Finder brick(int index) =>
    find.byKey(ValueKey('workbook-wall-stone-$index'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Für jeden fehlenden Stein werden nur bekannte Nachbarsteine verwendet', () {
    const values = [2, 3, 4, 5, 7, 12];
    for (var i = 0; i < 6; i++) {
      final relation = NumberWallRelation.fromTaskKey('wall:2-3-4-5-7-12:$i')!;
      final (a, b) = relation.operands;
      expect([a, b], isNot(contains(i)));
      expect(relation.adds ? values[a] + values[b] : values[a] - values[b],
          values[i]);
      expect(relation.equation, endsWith('= ?'));
    }
    expect(NumberWallRelation.fromTaskKey('wall:2-3-4-5-7-12:6'), isNull);
    expect(NumberWallRelation.fromTaskKey('wall:fallback'), isNull);
    String? hint(int actual) => ErrorClassifier.firstResponseHintForAttempt(
      mode: TrainingMode.numberWall,
      taskKey: first.key,
      expected: first.answer,
      actual: actual,
      pattern: ErrorPattern.numberRelations,
    );
    expect(hint(8), contains('Rechenrichtung'));
    expect(hint(3), contains('bereits'));
    expect(hint(2), isNull);
  });

  testWidgets('Schmale Mauer mit doppelter Schrift zeigt alle sechs Steine',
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
        child: WorkbookNumberWall(
          values: [17, 13, 19, 30, 32, 62],
          hiddenIndex: 0,
        ),
      )),
    ));
    for (var i = 0; i < 6; i++) {
      final rect = tester.getRect(brick(i));
      expect(rect.left, greaterThanOrEqualTo(16));
      expect(rect.right, lessThanOrEqualTo(304.001));
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.height, greaterThanOrEqualTo(48));
      expect(find.descendant(of: brick(i),
          matching: find.text(i == 0 ? '?' : '${[17,13,19,30,32,62][i]}')),
          findsOneWidget);
    }
    expect(find.text('17'), findsNothing);
    expect(tester.state<ScrollableState>(find.byType(Scrollable))
        .position.maxScrollExtent, 0);
    final label = tester.widget<Text>(find.text('62'));
    expect(MediaQuery.textScalerOf(tester.element(find.text('62')))
        .scale(label.style!.fontSize!), 40);
    expect(tester.getCenter(brick(3)).dx,
        closeTo((tester.getCenter(brick(0)).dx + tester.getCenter(brick(1)).dx) / 2, 0.1));
    expect(tester.getCenter(brick(5)).dx,
        closeTo(tester.getCenter(brick(1)).dx, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Zahlenmauer: Ziehkarte bleibt bei 320/200 lesbar und bedienbar',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final answers = <int>[];
    final plan = TouchInteractionPlan.forTask(
      mode: first.mode,
      taskKey: first.key,
      answer: first.answer,
      maxValue: 20,
      wallValues: first.wallValues,
      hiddenWallIndex: first.hiddenWallIndex,
    )!;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: Padding(
        padding: const EdgeInsets.all(16),
        child: TouchAnswerInteraction(plan: plan, onAnswer: answers.add),
      ))),
    ));
    final slider = find.byKey(const ValueKey('touch-drag-number-slider'));
    for (final value in [0, 20, 2]) {
      tester.widget<Slider>(slider).onChanged!(value.toDouble());
      await tester.pump();
      final card = find.byKey(ValueKey('touch-number-card-$value'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      final label = find.descendant(of: card, matching: find.text('$value'));
      final paragraph = tester.renderObject<RenderParagraph>(label);
      final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: '$value'.length));
      expect(boxes, isNotEmpty);
      for (final box in boxes) {
        expect(box.left, greaterThanOrEqualTo(-.001));
        expect(box.right, lessThanOrEqualTo(paragraph.size.width + .001));
        expect(box.top, greaterThanOrEqualTo(-.001));
        expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + .001));
      }
      final style = tester.widget<Text>(label).style!;
      expect(MediaQuery.textScalerOf(tester.element(label)).scale(style.fontSize!), 44);
      expect(find.descendant(of: card, matching: find.byType(Draggable<int>)),
          findsOneWidget);
      expect(card.hitTestable(), findsOneWidget);
      expect(tester.getSize(card).width, greaterThanOrEqualTo(68));
      expect(tester.getSize(card).height, greaterThanOrEqualTo(56));
    }
    await tester.tap(find.byKey(const ValueKey('touch-number-card-2')));
    expect(answers, [2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Große Zahlen dürfen scrollen, aber bleiben voll skaliert',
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
        child: WorkbookNumberWall(
          values: [12345, 23456, 34567, 35801, 58023, 93824],
          hiddenIndex: 0,
        ),
      )),
    ));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    await tester.ensureVisible(brick(2));
    await tester.pumpAndSettle();
    final rect = tester.getRect(brick(2));
    expect(rect.left, greaterThanOrEqualTo(16));
    expect(rect.right, lessThanOrEqualTo(304.001));
    final label = tester.widget<Text>(find.text('34567'));
    expect(MediaQuery.textScalerOf(tester.element(find.text('34567')))
        .scale(label.style!.fontSize!), 40);
    expect(find.text('12345'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final (wrong, message) in [(8, 'Prüfe die Rechenrichtung'), (3, 'Diese Zahl steht bereits')]) {
    testWidgets('Zahlenmauer: $wrong, gezielte Hilfe, dann eigene Folgeaufgabe',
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
          mode: TrainingMode.numberWall,
          targetTasks: 2,
          exerciseGenerator: _FixedWalls(),
        ),
      ));
      await tester.pumpAndSettle();
      final slider = find.byKey(const ValueKey('touch-drag-number-slider'));
      Future<void> answer(int value) async {
        tester.widget<Slider>(slider).onChanged!(value.toDouble());
        await tester.pump();
        final card = find.byKey(ValueKey('touch-number-card-$value'));
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(card);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('touch-drop-target')), findsOneWidget);
      expect(find.descendant(of: brick(0), matching: find.text('?')), findsOneWidget);
      await answer(wrong);
      expect(find.textContaining(message), findsOneWidget);
      await answer(wrong);
      final visual = find.byKey(const ValueKey('help-show-visual'));
      await tester.ensureVisible(visual);
      await tester.pumpAndSettle();
      await tester.tap(visual);
      await tester.pumpAndSettle();
      expect(find.text('5 − 3 = ?'), findsOneWidget);
      expect(find.text('5 − 3 = 2'), findsNothing);
      final aidHidden = find.byKey(const ValueKey('help-wall-stone-0'));
      expect(find.descendant(of: aidHidden, matching: find.text('?')), findsOneWidget);
      await answer(2);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('5 − 3 = ?'), findsNothing);
      expect(find.descendant(of: brick(0), matching: find.text('?')), findsOneWidget);
      await answer(6);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'), findsOneWidget);
      final session = controller.history.singleWhere((entry) => entry.mode == TrainingMode.numberWall);
      expect(session.total, 2);
      expect(session.correctFirstTry, 1);
      expect(session.incorrectAttempts, 2);
      expect(controller.coreTrainingSessionProgress, isNull);
      final firstWrong = controller.diagnostics.where((entry) => entry.taskKey == first.key);
      expect(firstWrong.single.actual, wrong);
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
