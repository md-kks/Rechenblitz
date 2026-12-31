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
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_written_procedure.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = CurriculumExercise(mode: TrainingMode.writtenAddSub,
    prompt: 'Rechne schriftlich:\n347\n+ 185', answer: 532,
    key: 'written:+:347:185', hint: 'Rechne von rechts nach links.', maxAnswerValue: 1000);
const next = CurriculumExercise(mode: TrainingMode.writtenAddSub,
    prompt: 'Rechne schriftlich:\n213\n+ 124', answer: 337,
    key: 'written:+:213:124', hint: 'Rechne von rechts nach links.', maxAnswerValue: 1000);

class _FixedWritten extends CurriculumExerciseGenerator {
  int count = 0;
  @override
  CurriculumExercise generate({
    required TrainingMode mode,
    required GradeLevel gradeLevel,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
  }) => count++ == 0 ? first : next;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (key, expected, op) in [
    ('written:+:347:185', 532, '+'),
    ('written:-:503:278', 225, '-'),
    ('written:x:347:23', 7981, 'x'),
    ('written:divide:936:4', 234, 'divide'),
    ('written:divide-rest:937:4', 1, 'divide-rest'),
    ('process:error:add:place:10:462:337:809', 1, '+'),
  ]) {
    testWidgets('Offene schriftliche Hilfe $key bei 320/200', (tester) async {
      tester.view.physicalSize = const Size(320,640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(home:Scaffold(
        body: SingleChildScrollView(child: LearningVisualAid(
          pattern: ErrorPattern.writtenProcedure, taskKey: key, expected: expected,
        )),
      )));
      final aid = find.byType(WorkbookWrittenProcedure);
      expect(aid, findsOneWidget);
      final model = tester.widget<WorkbookWrittenProcedure>(aid);
      expect(model.operation, op);
      final row = find.byKey(const ValueKey('written-open-result'));
      if (key.startsWith('process:')) {
        expect(model.givenResult, 809);
        expect(find.descendant(of: row, matching: find.text('8')), findsOneWidget);
      } else {
        expect(model.givenResult, isNull);
        if (!op.startsWith('divide')) {
          expect(find.descendant(of: row, matching: find.byType(Text)), findsOneWidget);
          expect(find.byKey(const ValueKey('written-result-prompt')), findsOneWidget);
        } else {
          expect(find.text('?'), findsOneWidget);
          expect(find.text('234'), findsNothing);
        }
      }
      for (final el in find.descendant(of: aid, matching: find.byType(Text)).evaluate()) {
        final paragraph = el.renderObject as RenderParagraph;
        final label = (el.widget as Text).data!;
        for (final match in RegExp(r'\S+').allMatches(label)) {
          final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset:match.start,extentOffset:match.end));
          expect(boxes,isNotEmpty);
          for (final box in boxes) {
            expect(box.right, lessThanOrEqualTo(paragraph.size.width+1));
            expect(box.bottom, lessThanOrEqualTo(paragraph.size.height+1));
          }
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  test('Schriftliche Fehler werden als plausible Muster unterschieden', () {
    String? hint(TrainingMode mode, String key, int expected, int actual) =>
        ErrorClassifier.firstResponseHintForAttempt(mode:mode,taskKey:key,
          expected:expected,actual:actual,pattern:ErrorPattern.writtenProcedure);
    expect(hint(first.mode,first.key,532,522),contains('fehlenden Übertrag'));
    expect(hint(first.mode,first.key,532,162),contains('Abziehen'));
    expect(hint(first.mode,first.key,532,532),isNull);
    expect(hint(TrainingMode.writtenAddSub,'written:-:53:28',25,35),contains('Vertauschen'));
    expect(hint(TrainingMode.writtenMultiply,'written:x:347:23',7981,1041),contains('Teilprodukt der Einer'));
    expect(hint(TrainingMode.writtenMultiply,'written:x:347:23',7981,1735),contains('Stellenlage'));
    expect(hint(TrainingMode.writtenDivide,'written:divide:936:4',234,200),contains('zu wenig'));
    expect(hint(TrainingMode.writtenDivide,'written:divide-rest:937:4',0,1),contains('beide Angaben'));
  });

  for (final (wrong, message) in [(522,'fehlenden Übertrag'),(162,'Abziehen')]) {
    testWidgets('Schriftliche Addition $wrong: eigene Eingabe, Hilfe und Folgeaufgabe', (tester) async {
      tester.view.physicalSize=const Size(412,915);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller=AppController();
      await controller.load();
      controller.gradeLevel=GradeLevel.third;
      controller.numberRange=NumberRangeLevel.thousand;
      await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(
        controller:controller,mode:first.mode,targetTasks:2,exerciseGenerator:_FixedWritten(),
      )));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f); await tester.pumpAndSettle();
        expect(f.hitTestable(),findsOneWidget);
        await tester.tap(f); await tester.pumpAndSettle();
      }
      Future<void> answer(int value) async {
        if(find.byType(NumberAnswerPad).evaluate().isEmpty) {
          await tap(find.byKey(const ValueKey('touch-switch-keypad')));
        }
        final grid = find.byKey(const ValueKey('number-pad-grid'));
        final input = find.byKey(const ValueKey('number-pad-input'));
        var entered = '';
        for (final digit in '$value'.split('')) {
          // A repeated digit may also match the already entered answer above
          // the keypad. Only the native digit button inside the grid is input.
          final key = find.descendant(of: grid, matching: find.text(digit));
          expect(key, findsOneWidget);
          await tap(key);
          entered += digit;
          expect(find.descendant(of: input, matching: find.text(entered)), findsOneWidget);
        }
        await tap(find.byKey(const ValueKey('number-pad-submit')));
      }
      await answer(wrong);
      expect(find.textContaining(message),findsOneWidget);
      await answer(wrong);
      await tap(find.byKey(const ValueKey('help-show-visual')));
      expect(find.byType(WorkbookWrittenProcedure),findsOneWidget);
      expect(tester.widget<WorkbookWrittenProcedure>(find.byType(WorkbookWrittenProcedure)).givenResult,isNull);
      await answer(532);
      await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(find.byType(WorkbookWrittenProcedure),findsNothing);
      await answer(337);
      await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'),findsOneWidget);
      final session=controller.history.singleWhere((e)=>e.mode==first.mode);
      expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
      expect(controller.coreTrainingSessionProgress,isNull);
      expect(controller.diagnostics.singleWhere((e)=>e.taskKey==first.key).actual,wrong);
      final assisted=controller.microObservations.where((e)=>e.taskKey==first.key&&e.correct);
      final independent=controller.microObservations.where((e)=>e.taskKey==next.key&&e.correct);
      expect(assisted,isNotEmpty);expect(assisted.every((e)=>e.usedHelp),isTrue);
      expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
      expect(tester.takeException(),isNull);
    });
  }
}
