// Opt-in finite catalog layout sweep, not part of flutter test's default test/.
// FLUTTER_ROOT=/path/to/flutter flutter test tool/dot_german_catalog_layout_audit_test.dart --timeout 30m
// Pass --dart-define=DOT_GERMAN_WIDTH=412 --dart-define=DOT_GERMAN_TEXT_PERCENT=100
// Optional --dart-define=DOT_GERMAN_OFFSET=0 --dart-define=DOT_GERMAN_LIMIT=208.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/accessibility_preferences.dart';
import 'package:rechenblitz/core/learning_app_theme.dart';
import 'package:rechenblitz/core/learning_subject.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

Future<void> loadFont(String family, List<String> names) async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
      (throw StateError('Set FLUTTER_ROOT to the installed Flutter SDK.'));
  final directory = '$flutterRoot/bin/cache/artifacts/material_fonts';
  final loader = FontLoader(family);
  for (final name in names) {
    loader.addFont(Future.value(
      ByteData.sublistView(File('$directory/$name').readAsBytesSync()),
    ));
  }
  await loader.load();
}

ThemeData auditTheme() {
  final base = LearningAppTheme.build(
    subject: LearningSubject.german,
    accessibility: const AccessibilityPreferences(),
  );
  ButtonStyle? fontStyle(ButtonStyle? style) => style?.copyWith(
    textStyle: WidgetStatePropertyAll(
      (style.textStyle?.resolve({}) ?? const TextStyle()).copyWith(fontFamily: 'Roboto'),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
    filledButtonTheme: FilledButtonThemeData(style: fontStyle(base.filledButtonTheme.style)),
    elevatedButtonTheme: ElevatedButtonThemeData(style: fontStyle(base.elevatedButtonTheme.style)),
  );
}

void main() {
  setUpAll(() async {
    // Match the existing real preview harness: use the actual phone font,
    // including for labels whose test default otherwise resolves to Ahem.
    const roboto = ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'];
    await loadFont('Roboto', roboto);
    await loadFont('Ahem', roboto);
    await loadFont('MaterialIcons', ['MaterialIcons-Regular.otf']);
  });
  testWidgets('catalog layout and glyph sweep', (tester) async {
    const width = int.fromEnvironment('DOT_GERMAN_WIDTH', defaultValue: 320);
    const percent = int.fromEnvironment('DOT_GERMAN_TEXT_PERCENT', defaultValue: 200);
    const offset = int.fromEnvironment('DOT_GERMAN_OFFSET', defaultValue: 0);
    const limit = int.fromEnvironment('DOT_GERMAN_LIMIT', defaultValue: 832);
    final tasks = GermanTaskCatalog.tasks.skip(offset).take(limit).toList();
    expect(tasks, isNotEmpty);
    tester.view.physicalSize = Size(width.toDouble(), width == 320 ? 640 : 915);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = percent / 100;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final theme = auditTheme();
    final failures = <String, Set<String>>{};
    var frames = 0;
    var paragraphs = 0;

    for (final task in tasks) {
      final problems = <String>{};
      void inspect() {
        frames++;
        final exception = tester.takeException();
        if (exception != null) {
          problems.add('framework: ${exception.toString().split('\n').first}');
        }
        // Check the actual laid-out glyph boxes, excluding whitespace (a
        // line-breaking space can extend selection advance but paints no ink).
        for (final element in find.byType(RichText, skipOffstage: false).evaluate()) {
          final object = element.renderObject;
          if (object is! RenderParagraph || !object.attached || !object.hasSize) continue;
          final value = object.text.toPlainText();
          if (value.trim().isEmpty) continue;
          paragraphs++;
          for (final match in RegExp(r'\S+').allMatches(value)) {
            final boxes = object.getBoxesForSelection(
              TextSelection(baseOffset: match.start, extentOffset: match.end),
            );
            final clipped = boxes.isEmpty || boxes.any((box) =>
                box.left < -1 || box.right > object.size.width + 1 ||
                box.top < -1 || box.bottom > object.size.height + 1);
            if (clipped) {
              final sample = value.length <= 64 ? value : '${value.substring(0, 61)}…';
              problems.add('glyph "$sample" at ${match.start}: '
                  '${object.size.width.toStringAsFixed(0)}×'
                  '${object.size.height.toStringAsFixed(0)}');
              break;
            }
          }
        }
      }

      try {
        await tester.pumpWidget(MaterialApp(
          theme: theme,
          debugShowCheckedModeBanner: false,
          home: GermanTrainingScreen(
            key: ValueKey(task.id),
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
          ),
        ));
        await tester.pump();
        inspect();
        if (GermanListeningOrderWorkbook.requiresPlayback(task)) {
          final replay = find.byKey(const ValueKey('german-listening-replay'));
          await tester.scrollUntilVisible(replay, 100, scrollable: find.byType(Scrollable).first);
          await tester.ensureVisible(replay);
          await tester.pumpAndSettle();
          await tester.tap(replay);
          await tester.pumpAndSettle();
          tester.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
          await tester.pump();
          inspect();
          // Successful synthetic playback callback reveals summaries, not the script.
          if (find.text(task.spokenText!).evaluate().isNotEmpty) {
            problems.add('spoken script visible');
          }
        }
        final scroll = find.byType(Scrollable).first;
        final position = tester.state<ScrollableState>(scroll).position;
        // Visit the complete vertical extent, including lazily built inputs
        // and choices. Inspect all built paragraphs at each viewport.
        var steps = 0;
        while (position.pixels < position.maxScrollExtent - 0.5 && steps++ < 100) {
          position.jumpTo(math.min(position.maxScrollExtent,
              position.pixels + position.viewportDimension * 0.65));
          await tester.pump();
          inspect();
        }
        if (steps >= 100) problems.add('scroll extent did not finish in 100 steps');
      } catch (error) {
        problems.add('audit exception: ${error.toString().split('\n').first}');
      }
      if (problems.isNotEmpty) failures[task.id] = problems;
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }

    // One concise line per failing ID, not a dump of hundreds of screenshots.
    print('DOT_GERMAN_AUDIT width=$width text=$percent offset=$offset '
        'tasks=${tasks.length} frames=$frames paragraphs=$paragraphs '
        'failed=${failures.length}');
    for (final entry in failures.entries) {
      print('DOT_GERMAN_FAILURE ${entry.key}: ${entry.value.take(3).join(' | ')}'
          '${entry.value.length > 3 ? ' (+${entry.value.length - 3} more)' : ''}');
    }
    expect(failures, isEmpty, reason: '${failures.length} task IDs need layout review');
  });
}
