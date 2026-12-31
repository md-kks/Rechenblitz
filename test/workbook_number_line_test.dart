import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/widgets/workbook_number_line.dart';

Finder label(int value) =>
    find.byKey(ValueKey('workbook-number-line-label-$value'));

void main() {
  test('Skalenbeschriftung bleibt geordnet und im gegebenen Zahlenraum', () {
    for (final (minimum, maximum) in [(0, 20), (0, 100), (999994, 1000000)]) {
      for (final width in [140.0, 240.0, 480.0]) {
        final labels = WorkbookNumberLine.axisLabels(
            minimum, maximum, width, 40);
        expect(labels.first, minimum);
        expect(labels.last, maximum);
        for (var index = 1; index < labels.length; index++) {
          expect(labels[index], greaterThan(labels[index - 1]));
        }
      }
    }
    expect(WorkbookNumberLine.axisLabels(8, 8, 100, 40), [8]);
  });

  testWidgets('Zahlenstrahl trifft die beschriftete Zahl und prüft erst nach Abgabe',
      (tester) async {
    final answers = <int>[];
    const plan = TouchInteractionPlan(
      taskKey: 'gap:+:7:5:b',
      kind: TouchInteractionKind.numberLine,
      instruction: 'Zieh den Punkt.',
      minValue: 0,
      maxValue: 20,
      startValue: 7,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: TouchAnswerInteraction(
        plan: plan,
        onAnswer: answers.add,
      )),
    ));
    final slider = find.byKey(const ValueKey('touch-number-line-slider'));
    final submit = find.byKey(const ValueKey('touch-number-line-submit'));
    expect(tester.widget<Slider>(slider).value, 7);
    expect(answers, isEmpty);
    expect(label(0), findsOneWidget);
    expect(label(20), findsOneWidget);
    expect(label(10), findsOneWidget);
    final labelsBefore = [
      for (var n = 0; n <= 20; n++)
        if (label(n).evaluate().isNotEmpty) n,
    ];
    // The number captions and slider share a coordinate system.
    await tester.tapAt(Offset(tester.getCenter(label(10)).dx,
        tester.getCenter(slider).dy));
    await tester.pump();
    expect(tester.widget<Slider>(slider).value, 10);
    expect(answers, isEmpty);
    expect([
      for (var n = 0; n <= 20; n++)
        if (label(n).evaluate().isNotEmpty) n,
    ], labelsBefore);
    await tester.tap(submit);
    expect(answers.single, 10);
    tester.widget<Slider>(slider).onChanged!(12);
    await tester.pump();
    await tester.tap(submit);
    expect(answers.last, 12);
  });

  testWidgets('Große Nachbarzahlen bleiben bei 320px und 200 Prozent lesbar',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final answers = <int>[];
    const plan = TouchInteractionPlan(
      taskKey: 'large:neighbor:999997:true',
      kind: TouchInteractionKind.numberLine,
      instruction: 'Zieh den Punkt genau einen Schritt weiter.',
      minValue: 999994,
      maxValue: 1000000,
      startValue: 999997,
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(
        child: TouchAnswerInteraction(
          plan: plan,
          onAnswer: answers.add,
        ),
      )),
    ));
    final minRect = tester.getRect(label(999994));
    final maxRect = tester.getRect(label(1000000));
    expect(minRect.left, greaterThanOrEqualTo(0));
    expect(maxRect.right, lessThanOrEqualTo(320));
    expect(minRect.right, lessThanOrEqualTo(320));
    expect(maxRect.left, greaterThanOrEqualTo(0));
    // Both endpoints must remain fully visible with no real overlap. When
    // their x extents cannot fit on one row, the full-size labels are staggered.
    expect(minRect.overlaps(maxRect), isFalse);
    if (minRect.right >= maxRect.left) {
      expect(minRect.bottom, lessThanOrEqualTo(maxRect.top));
      expect(maxRect.top, greaterThan(minRect.top));
    }
    final slider = find.byKey(const ValueKey('touch-number-line-slider'));
    expect(tester.widget<Slider>(slider).value, 999997);
    expect(answers, isEmpty);
    tester.widget<Slider>(slider).onChanged!(999998);
    await tester.pump();
    final submit = find.byKey(const ValueKey('touch-number-line-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    expect(answers.single, 999998);
    expect(tester.takeException(), isNull);
  });
}
