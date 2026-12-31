import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/widgets/number_bond_frame.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';

Finder cell(int index, String state) =>
    find.byKey(ValueKey('number-bond-cell-$index-$state'));

void main() {
  testWidgets('Zehnerfeld zeigt genau zwei Fünferreihen, keinen Lösungswert',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: NumberBondFrame(target: 10, known: 6, placed: 0)),
    ));
    expect(find.byKey(const ValueKey('number-bond-row-0-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('number-bond-row-0-1')), findsOneWidget);
    for (var i = 0; i < 10; i++) {
      expect(cell(i, i < 6 ? 'known' : 'empty'), findsOneWidget);
      expect(cell(i, 'placed'), findsNothing);
    }
    expect(find.byKey(const ValueKey('number-bond-frame-1')), findsNothing);
  });

  testWidgets('Zwanzigerfeld zeigt zwei Zehnerfelder, auch überzählige Punkte',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: NumberBondFrame(target: 20, known: 11, placed: 10)),
    ));
    for (var i = 0; i < 30; i++) {
      expect(cell(i, i < 11 ? 'known' : i < 21 ? 'placed' : 'empty'),
          findsOneWidget);
    }
    expect(find.byKey(const ValueKey('number-bond-frame-2')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Zahlenfreunde zählen eigene Punkte, prüfen erst bei Abgabe und setzen beim Aufgabenwechsel zurück',
      (tester) async {
    final answers = <int>[];
    TouchInteractionPlan plan(String key, int known, int expected) =>
        TouchInteractionPlan(
          taskKey: key,
          kind: TouchInteractionKind.numberBondComposer,
          instruction: 'Baue den fehlenden Teil.',
          dataValues: [10, known],
          expectedAnswer: expected,
          maxValue: 10,
        );
    Future<void> show(TouchInteractionPlan value, {bool locked = false}) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TouchAnswerInteraction(
              plan: value,
              locked: locked,
              onAnswer: answers.add,
            ),
          ),
        ),
      ));
      await tester.pump();
    }

    Future<void> tap(String key) async {
      final button = find.byKey(ValueKey(key));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
    }

    final first = plan('plus:6:4', 6, 4);
    await show(first);
    expect(tester.widget<Icon>(find.byKey(
      const ValueKey('number-bond-legend-known'),
    )).icon, Icons.circle);
    expect(tester.widget<Icon>(find.byKey(
      const ValueKey('number-bond-legend-placed'),
    )).icon, Icons.circle_outlined);
    expect(find.text('Vorgegeben: 6'), findsOneWidget);
    expect(find.text('Selbst gelegt'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tap('touch-number-bond-add');
    }
    expect(cell(10, 'placed'), findsOneWidget);
    expect(answers, isEmpty);
    await tap('touch-number-bond-submit');
    expect(answers.single, isNot(4));
    await tap('touch-number-bond-remove');
    expect(find.byKey(const ValueKey('number-bond-frame-1')), findsNothing);
    await tap('touch-number-bond-submit');
    expect(answers.last, 4);

    await show(plan('plus:8:2', 8, 2));
    expect(cell(8, 'empty'), findsOneWidget);
    expect(cell(8, 'placed'), findsNothing);
    expect(find.text('8 + 0 sollen zusammen 10 ergeben.'), findsOneWidget);
    await show(plan('plus:8:2', 8, 2), locked: true);
    expect(
      tester.widget<IconButton>(
        find.byKey(const ValueKey('touch-number-bond-add')),
      ).onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
}
