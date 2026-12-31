import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_bar_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = CurriculumExercise(
  mode: TrainingMode.dataCharts,
  prompt: 'Um wie viele Stimmen unterscheiden sich Rot und Blau?',
  answer: 4,
  hint: 'Vergleiche Rot und Blau.',
  key: 'data:diff:7-3-5-2',
  maxAnswerValue: 100,
  bars: [
    CurriculumBar('Rot', 7), CurriculumBar('Blau', 3),
    CurriculumBar('Grün', 5), CurriculumBar('Gelb', 2),
  ],
);
const next = CurriculumExercise(
  mode: TrainingMode.dataCharts,
  prompt: 'Um wie viele Stimmen unterscheiden sich Rot und Blau?',
  answer: 5,
  hint: 'Vergleiche Rot und Blau.',
  key: 'data:diff:9-4-6-2',
  maxAnswerValue: 100,
  bars: [
    CurriculumBar('Rot', 9), CurriculumBar('Blau', 4),
    CurriculumBar('Grün', 6), CurriculumBar('Gelb', 2),
  ],
);

class _FixedCharts extends CurriculumExerciseGenerator {
  _FixedCharts([this.initial = first, this.following = next]);
  final CurriculumExercise initial;
  final CurriculumExercise following;
  int count = 0;
  @override
  CurriculumExercise generate({
    required TrainingMode mode,
    required GradeLevel gradeLevel,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
  }) => count++ == 0 ? initial : following;
}

Finder bar(int index) => find.byKey(ValueKey('touch-data-bar-$index'));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Gemeinsame Skala endet nicht grundsätzlich am gesuchten Maximum', () {
    expect(WorkbookBarChart.scaleFor([7,3,5,2]), 12);
    expect(WorkbookBarChart.scaleFor([8,3,5,2]), 12);
    expect(WorkbookBarChart.scaleFor([13,15,17,19]), 20);
    expect(WorkbookBarChart.scaleFor([21,33,28,30]), 40);
    for (var a = 2; a <= 40; a++) {
      final scale = WorkbookBarChart.scaleFor([a,2,3,4]);
      expect(scale, greaterThanOrEqualTo(a));
      expect([12,20,40], contains(scale));
    }
  });

  test('Fehlerhinweise unterscheiden abgelesenen Wert und falsche Rechenart', () {
    String? hint(String key, int expected, int actual) =>
        ErrorClassifier.firstResponseHintForAttempt(
          mode: TrainingMode.dataCharts,
          taskKey: key,
          expected: expected,
          actual: actual,
          pattern: ErrorPattern.dataReading,
        );
    expect(hint(first.key, 4, 10), contains('Summe von Rot und Blau'));
    expect(hint(first.key, 4, 7), contains('einzelnen Balken'));
    expect(hint(first.key, 4, 4), isNull);
    expect(hint('data:sum:7-3-5-2', 17, 7), contains('alle vier Werte'));
  });

  testWidgets('320px/200 Prozent: lange Kategorien, exakte Balken und zugängliche Auswahl',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics = tester.ensureSemantics();
    const labels = [
      'Bücher aus der Schulbibliothek',
      'Bastelmaterial für die Arbeitsgemeinschaft',
      'Spiele auf dem Pausenhof',
      'Andere Vorschläge',
    ];
    const values = [17, 31, 26, 13];
    final selected = <int>{};
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: StatefulBuilder(
            builder: (context, setState) => WorkbookBarChart(
              labels: labels,
              values: values,
              selected: Set<int>.of(selected),
              barKeyPrefix: 'touch-data-bar',
              onSelect: (index) => setState(() {
                if (!selected.add(index)) selected.remove(index);
              }),
            ),
          ),
        ),
      )),
    ));
    final left = tester.getCenter(find.byKey(const ValueKey('touch-data-bar-axis-0'))).dx;
    final right = tester.getCenter(find.byKey(const ValueKey('touch-data-bar-axis-40'))).dx;
    final unit = (right - left) / 40;
    for (var i = 0; i < 4; i++) {
      final label = find.text(labels[i]);
      final paragraph = tester.renderObject<RenderParagraph>(label);
      for (var j = 0; j < labels[i].length; j++) {
        if (labels[i][j].trim().isEmpty) continue;
        final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: j, extentOffset: j + 1));
        expect(boxes, isNotEmpty);
        for (final box in boxes) {
          expect(box.left, greaterThanOrEqualTo(-0.001));
          expect(box.right, lessThanOrEqualTo(paragraph.size.width + 0.001));
        }
      }
      final rect = tester.getRect(find.byKey(ValueKey('touch-data-bar-fill-$i')));
      expect(rect.left, closeTo(left, 0.01));
      expect(rect.width, closeTo(values[i] * unit, 0.01));
      await tester.ensureVisible(bar(i));
      await tester.pumpAndSettle();
      expect(bar(i).hitTestable(), findsOneWidget);
      await tester.tap(bar(i));
      await tester.pumpAndSettle();
      expect(selected, contains(i));
      expect(find.bySemanticsLabel('${labels[i]}: ${values[i]} Stimmen'), findsOneWidget);
    }
    final ticks = [
      for (var i = 0; i <= 40; i++)
        if (find.byKey(ValueKey('touch-data-bar-axis-$i')).evaluate().isNotEmpty)
          find.byKey(ValueKey('touch-data-bar-axis-$i')),
    ];
    for (var i = 0; i < ticks.length; i++) {
      final rect = tester.getRect(ticks[i]);
      expect(rect.left, greaterThanOrEqualTo(15.999));
      expect(rect.right, lessThanOrEqualTo(304.001));
      if (i > 0) expect(rect.overlaps(tester.getRect(ticks[i-1])), isFalse);
    }
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Visuelle Hilfe zeigt Skala und keine vorweggenommene Auswahl oder Rechnung',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.dataReading,
        taskKey: 'data:diff:7-3-5-2',
        expected: 4,
        methodKey: 'data:read-chart-values',
      )),
    ));
    final aid = tester.widget<WorkbookBarChart>(find.byType(WorkbookBarChart));
    expect(aid.values, [7,3,5,2]);
    expect(aid.selected, isEmpty);
    expect(aid.onSelect, isNull);
    expect(find.byKey(const ValueKey('help-data-bar-axis-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('help-data-bar-axis-12')), findsOneWidget);
    expect(find.text('größerer Wert − kleinerer Wert = ?'), findsOneWidget);
    expect(find.text('7 − 3 = 4'), findsNothing);
    for (var i = 0; i < 4; i++) {
      expect(find.descendant(
        of: find.byKey(ValueKey('help-data-bar-$i')), matching: find.byType(Text),
      ), findsOneWidget); // Category only, no dedicated numeric answer label.
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Gezielte Balken-Leseprobe zeigt Diagramm vor der Antwortauswahl',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    await tester.pumpWidget(MaterialApp(
      home: CurriculumTrainingScreen(
        controller: controller,
        mode: TrainingMode.dataCharts,
        targetCompetency: MicroCompetencyId.dataReading,
        targetTasks: 2,
        exerciseGenerator: _FixedCharts(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workbook-data-bar-0')), findsOneWidget);
    expect(bar(0), findsNothing);
    final choice = find.widgetWithText(FilledButton, 'Rot 7 · Blau 3 · Grün 5 · Gelb 2');
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    expect(choice.hitTestable(), findsOneWidget);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workbook-data-bar-0')), findsNothing);
    expect(bar(0), findsOneWidget);
  });

  testWidgets('Größere Daten bleiben im echten Zahlenfeldpfad maßstäblich und ohne Endwertetiketten', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const large = CurriculumExercise(
      mode: TrainingMode.dataCharts,
      prompt: 'Welche Anzahl ist im Diagramm am größten?',
      answer: 18,
      hint: 'Vergleiche die Endpunkte.',
      key: 'data:max:15-18-14-17',
      maxAnswerValue: 100,
      bars: [
        CurriculumBar('Rot', 15), CurriculumBar('Blau', 18),
        CurriculumBar('Grün', 14), CurriculumBar('Gelb', 17),
      ],
    );
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    await tester.pumpWidget(MaterialApp(
      home: CurriculumTrainingScreen(
        controller: controller,
        mode: TrainingMode.dataCharts,
        targetTasks: 2,
        exerciseGenerator: _FixedCharts(large, next),
      ),
    ));
    await tester.pumpAndSettle();
    expect(bar(0), findsNothing);
    expect(find.byKey(const ValueKey('workbook-data-bar-axis-20')), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      expect(find.descendant(
        of: find.byKey(ValueKey('workbook-data-bar-$i')), matching: find.byType(Text),
      ), findsOneWidget);
    }
    final digit = find.widgetWithText(FilledButton, '1');
    await tester.ensureVisible(digit);
    await tester.pumpAndSettle();
    expect(digit.hitTestable(), findsOneWidget);
    await tester.tap(digit);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const ValueKey('number-pad-input')), matching: find.text('1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (wrong, message) in [(10, 'Summe von Rot und Blau'), (7, 'einzelnen Balken')]) {
    testWidgets('Diagramm $wrong: gezielte Hilfe, eigene Korrektur und unabhängige Folgeübung',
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
          mode: TrainingMode.dataCharts,
          targetTasks: 2,
          exerciseGenerator: _FixedCharts(),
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
      Future<void> answer(int value) async {
        final pad = find.byKey(const ValueKey('touch-data-number-pad'));
        for (final digit in value.toString().split('')) {
          await tap(find.descendant(of: pad,
              matching: find.widgetWithText(FilledButton, digit)));
        }
        await tap(find.byKey(const ValueKey('number-pad-submit')));
      }
      await tap(bar(0));
      await tap(bar(1));
      await answer(wrong);
      expect(find.textContaining(message), findsOneWidget);
      await answer(wrong);
      await tap(find.byKey(const ValueKey('help-show-visual')));
      expect(find.text('größerer Wert − kleinerer Wert = ?'), findsOneWidget);
      await answer(4);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('größerer Wert − kleinerer Wert = ?'), findsNothing);
      expect(find.text('0 Balken markiert'), findsOneWidget);
      await tap(bar(0));
      await tap(bar(1));
      await answer(5);
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'), findsOneWidget);
      final session = controller.history.singleWhere((entry) => entry.mode == TrainingMode.dataCharts);
      expect(session.total, 2);
      expect(session.correctFirstTry, 1);
      expect(session.incorrectAttempts, 2);
      expect(controller.coreTrainingSessionProgress, isNull);
      final diagnostic = controller.diagnostics.where((entry) => entry.taskKey == first.key);
      expect(diagnostic.single.actual, wrong);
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
