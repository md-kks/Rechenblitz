import 'dart:ui' show SemanticsAction, SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

void main() {
  testWidgets('writing label is fully readable and editable at 320px 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics = tester.ensureSemantics();
    try {
      final task = GermanTaskCatalog.tasks.firstWhere(
        (task) => task.id == 'g2-write-sentence-school',
      );
      GermanSessionResult? completed;
      await tester.pumpWidget(MaterialApp(
        home: GermanTrainingScreen(
          gradeLevel: GradeLevel.second,
          tasks: [task],
          speak: (_) async {},
          supportEnabled: false,
          sessionKind: GermanSessionKind.assessment,
          onComplete: (result) => completed = result,
        ),
      ));
      await tester.pumpAndSettle();
      final label = find.byKey(const ValueKey('german-workbook-writing-label'));
      await tester.scrollUntilVisible(
        label, 100, scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(label);
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(label);
      expect(paragraph.maxLines, isNull);
      expect(paragraph.overflow, TextOverflow.visible);
      const text = 'Deine Antwort';
      for (final glyph in RegExp(r'\S').allMatches(text)) {
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: glyph.start, extentOffset: glyph.end),
        );
        expect(boxes, isNotEmpty);
        for (final box in boxes) {
          expect(box.left, greaterThanOrEqualTo(-1));
          expect(box.right, lessThanOrEqualTo(paragraph.size.width + 1));
          expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 1));
        }
      }
      final field = find.byKey(const ValueKey('german-workbook-writing-line'));
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      final labelSemantics = find.bySemanticsLabel('Deine Antwort');
      expect(labelSemantics, findsOneWidget);
      final data = tester.getSemantics(field).getSemanticsData();
      expect(data.hasFlag(SemanticsFlag.isTextField), isTrue);
      expect(data.label, contains('Deine Antwort'));
      // EditableText exposes editing actions when focused. Activate the
      // visible field through its normal touch target before checking them.
      await tester.tap(field);
      await tester.pumpAndSettle();
      final editable = tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      expect(editable.focusNode.hasFocus, isTrue);
      final focused = tester.getSemantics(field).getSemanticsData();
      expect(focused.hasFlag(SemanticsFlag.isTextField), isTrue);
      expect(focused.hasAction(SemanticsAction.setText), isTrue);
      expect(focused.label, contains('Deine Antwort'));

      final accepted = task.acceptedAnswers.first;
      final incorrect = accepted.substring(0, accepted.length - 1);
      expect(task.accepts(incorrect), isFalse);
      final submit = find.widgetWithText(FilledButton, 'Prüfen');
      await tester.enterText(field, incorrect);
      await tester.pumpAndSettle();
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(completed, isNull);
      expect(find.text('Denkhinweis'), findsNothing);

      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(field, accepted);
      await tester.pumpAndSettle();
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(completed, isNotNull);
      expect(completed!.taskResults.single.firstMistakeKind, GermanMistakeKind.endingPunctuation);
      expect(completed!.taskResults.single.independentCorrectFirstTry, isFalse);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });
}
