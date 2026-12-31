import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/widgets/place_value_workbook_table.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';

const places = [1000000, 100000, 10000, 1000, 100, 10, 1];

Widget _table() => const PlaceValueWorkbookTable(
  minColumnWidth: 44,
  columns: [
    PlaceValueWorkbookColumn(place: 1000000, content: Text('1')),
    PlaceValueWorkbookColumn(place: 100000, content: Text('0')),
    PlaceValueWorkbookColumn(place: 10000, content: Text('0')),
    PlaceValueWorkbookColumn(place: 1000, content: Text('4')),
    PlaceValueWorkbookColumn(place: 100, content: Text('0')),
    PlaceValueWorkbookColumn(place: 10, content: Text('2')),
    PlaceValueWorkbookColumn(place: 1, content: Text('0')),
  ],
);

Finder heading(int place) =>
    find.byKey(ValueKey('workbook-place-heading-$place'));

void main() {
  testWidgets('Sieben Stellen stehen in einer Reihe, Nullen bleiben erhalten',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Padding(
        padding: const EdgeInsets.all(20),
        child: _table(),
      )),
    ));
    final scroller = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroller.position.maxScrollExtent, lessThan(.5));
    final first = tester.getTopLeft(heading(1000000));
    var lastX = first.dx - 1;
    for (final place in places) {
      final point = tester.getTopLeft(heading(place));
      expect(point.dy, first.dy);
      expect(point.dx, greaterThan(lastX));
      lastX = point.dx;
    }
    expect(find.text('0'), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('320px mit 200 Prozent Schrift erlaubt Scrollen ohne Umbruch',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: _table())));
    final scroller = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroller.position.maxScrollExtent, greaterThan(0));
    final firstY = tester.getTopLeft(heading(1000000)).dy;
    for (final place in places) {
      expect(tester.getTopLeft(heading(place)).dy, firstY);
    }
    await tester.ensureVisible(heading(1));
    expect(tester.getCenter(heading(1)).dx, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Zerlegen beginnt mit neutralen Nullen und prüft selbst gebaute Zahl',
      (tester) async {
    final answers = <int>[];
    const plan = TouchInteractionPlan(
      taskKey: 'large:decompose:304:100',
      kind: TouchInteractionKind.largeNumberDecompose,
      instruction: 'Baue die Zahl.',
      dataValues: [304],
      expectedAnswer: 304,
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: SingleChildScrollView(
        child: TouchAnswerInteraction(plan: plan, onAnswer: answers.add),
      ),
    )));
    for (final place in [100, 10, 1]) {
      final digit = tester.widget<Text>(
        find.byKey(ValueKey('touch-large-decompose-digit-$place')),
      );
      expect(digit.data, '0');
    }
    expect(answers, isEmpty);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('touch-large-digit-plus-100')));
      await tester.pump();
    }
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(const ValueKey('touch-large-digit-plus-1')));
      await tester.pump();
    }
    expect(find.text('Gebaut: 304'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('touch-large-decompose-submit')));
    expect(answers.single, 304);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stellenwahl prüft auch gleiche Ziffern an falscher Stelle',
      (tester) async {
    final answers = <int>[];
    const plan = TouchInteractionPlan(
      taskKey: 'large:place:58381:1000',
      kind: TouchInteractionKind.largeNumberPlaceDigit,
      instruction: 'Finde die Stelle.',
      dataValues: [58381, 1000],
      expectedAnswer: 8,
    );
    await tester.pumpWidget(MaterialApp(home: Scaffold(
      body: SingleChildScrollView(
        child: TouchAnswerInteraction(plan: plan, onAnswer: answers.add),
      ),
    )));
    final submit = find.byKey(const ValueKey('touch-large-place-submit'));
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('touch-large-place-10')));
    await tester.pump();
    expect(answers, isEmpty);
    await tester.tap(submit);
    expect(answers.single, isNot(8));
    await tester.tap(find.byKey(const ValueKey('touch-large-place-1000')));
    await tester.pump();
    await tester.tap(submit);
    expect(answers.last, 8);
    expect(tester.takeException(), isNull);
  });
}
