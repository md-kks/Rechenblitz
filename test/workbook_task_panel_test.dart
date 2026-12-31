import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/theme/app_theme.dart';
import 'package:rechenblitz/widgets/workbook_task_panel.dart';

void main() {
  testWidgets('Aufgabenpapier ist auf engem Display lesbar und bedienbar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var presses = 0;
    for (final highContrast in [false, true]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(highContrast: highContrast),
          home: Scaffold(
            body: ListView(
              children: [
                WorkbookTaskPanel(
                  squared: true,
                  children: [
                    Row(
                      children: [
                        const Expanded(child: Text('47 + 38 = ?')),
                        IconButton(
                          tooltip: 'Aufgabe vorlesen',
                          onPressed: () => presses++,
                          icon: const Icon(Icons.volume_up_outlined),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.byKey(const ValueKey('workbook-task-paper')), findsOneWidget);
      expect(find.text('47 + 38 = ?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Aufgabe vorlesen'));
      await tester.pumpAndSettle();
    }
    expect(presses, 2);
  });

  testWidgets('Breite Schultablets begrenzen die Papierfläche', (tester) async {
    tester.view.physicalSize = const Size(1024, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WorkbookTaskPanel(children: [Text('Lies die Uhr ab.')]),
        ),
      ),
    );
    final paper = find.byKey(const ValueKey('workbook-task-paper'));
    expect(tester.getSize(paper).width, lessThanOrEqualTo(720));
    expect(find.text('Lies die Uhr ab.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
