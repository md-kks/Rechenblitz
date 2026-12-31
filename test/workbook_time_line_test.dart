import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/widgets/workbook_bar_chart.dart';
import 'package:rechenblitz/widgets/workbook_clock_face.dart';
import 'package:rechenblitz/widgets/workbook_task_panel.dart';
import 'package:rechenblitz/widgets/workbook_time_line.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first = CurriculumExercise(
  mode: TrainingMode.timeDurations,
  prompt: 'Beginn: 07:45 Uhr\nEnde: 09:15 Uhr\nWie viele Minuten dauert es?',
  answer: 90, hint: 'Teile die Zeit in Etappen.',
  key: 'duration:465:90', answerSuffix: 'min', maxAnswerValue: 240,
);
const next = CurriculumExercise(
  mode: TrainingMode.timeDurations,
  prompt: 'Beginn: 10:00 Uhr\nEnde: 10:25 Uhr\nWie viele Minuten dauert es?',
  answer: 25, hint: 'Teile die Zeit in Etappen.',
  key: 'duration:600:25', answerSuffix: 'min', maxAnswerValue: 240,
);

class _FixedDurations extends CurriculumExerciseGenerator {
  int count = 0;
  @override
  CurriculumExercise generate({
    required TrainingMode mode, required GradeLevel gradeLevel,
    required int maxValue, Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
  }) => count++ == 0 ? first : next;
}

class _FixedAssessment extends AssessmentGenerator {
  @override
  List<AssessmentTask> generate({
    required GradeLevel grade, required NumberRangeLevel range,
  }) => const [
    AssessmentTask(
      mode: TrainingMode.clock, taskKey: 'clock:7:30',
      prompt: 'Welche Uhrzeit zeigt die Uhr?', answer: 0,
      maxAnswerValue: 20, clockHour: 7, clockMinute: 30,
      choices: ['7:30 Uhr', '6:30 Uhr', '12:00 Uhr', '7:00 Uhr'],
    ),
    AssessmentTask(
      mode: TrainingMode.dataCharts, taskKey: 'data:max:15-18-14-17',
      prompt: 'Welche Anzahl ist im Diagramm am größten?', answer: 18,
      maxAnswerValue: 100,
    ),
  ];
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Lerncheck erhält echte Uhr und Diagrammdaten auch im Antwortwahlpfad', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    await tester.pumpWidget(MaterialApp(
      home: AssessmentScreen(controller: controller, generator: _FixedAssessment()),
    ));
    await tester.pumpAndSettle();
    final given = find.byKey(const ValueKey('workbook-given-clock'));
    final clock = tester.widget<WorkbookClockFace>(given);
    expect(clock.hour, 7);
    expect(clock.minute, 30);
    expect(clock.onPosition, isNull);
    expect(find.byType(WorkbookTaskPanel), findsOneWidget);
    expect(find.byType(LearningVisualAid), findsNothing);
    final fallback = find.byKey(const ValueKey('assessment-touch-switch-classic'));
    if (fallback.evaluate().isEmpty) {
      await tester.scrollUntilVisible(fallback, 240, scrollable: find.byType(Scrollable).first);
    }
    await tester.ensureVisible(fallback);
    await tester.pumpAndSettle();
    expect(fallback.hitTestable(), findsOneWidget);
    await tester.tap(fallback);
    await tester.pumpAndSettle();
    expect(given, findsOneWidget);
    expect(find.byType(TouchAnswerInteraction), findsNothing);
    final choice = find.byKey(const ValueKey('assessment-choice-0'));
    if (choice.evaluate().isEmpty) {
      await tester.scrollUntilVisible(choice, -240, scrollable: find.byType(Scrollable).first);
    }
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    expect(choice.hitTestable(), findsOneWidget);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    final chart = tester.widget<WorkbookBarChart>(find.byKey(const ValueKey('workbook-given-chart')));
    expect(chart.values, [15,18,14,17]);
    expect(chart.selected, isEmpty);
    expect(chart.onSelect, isNull);
    expect(find.byType(LearningVisualAid), findsNothing);
    final draft = controller.resumableAssessment()!;
    expect(draft.nextIndex, 1);
    expect(draft.taskResults.single.correct, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320px/200 Prozent: volle Zeitbeschriftungen ohne Überlappung', (tester) async {
    tester.view.physicalSize = const Size(320,640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Padding(
        padding: EdgeInsets.all(16),
        child: WorkbookTimeLine(start:465,end:555,current:585),
      )),
    ));
    final labels = [
      for (var minute = 420; minute <= 660; minute +=60)
        if(find.byKey(ValueKey('workbook-time-line-label-$minute')).evaluate().isNotEmpty)
          find.byKey(ValueKey('workbook-time-line-label-$minute')),
    ];
    expect(labels.length, greaterThanOrEqualTo(2));
    final rects = <Rect>[];
    for(final label in labels) {
      final rect=tester.getRect(label);
      expect(rect.left, greaterThanOrEqualTo(15.999));
      expect(rect.right, lessThanOrEqualTo(304.001));
      for(final other in rects) expect(rect.overlaps(other),isFalse);
      rects.add(rect);
      final paragraph=tester.renderObject<RenderParagraph>(label);
      final boxes=paragraph.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:5));
      expect(boxes,isNotEmpty);
      for(final box in boxes) {
        expect(box.left,greaterThanOrEqualTo(-0.001));
        expect(box.right,lessThanOrEqualTo(paragraph.size.width+0.001));
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Normale Zeithilfe enthält offene Etappen statt fertiger Dauern', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: LearningVisualAid(
        pattern: ErrorPattern.timeDuration, taskKey: 'duration:465:90',
        expected: 90, methodKey: 'time:durationBridge',
      )),
    ));
    final aid=tester.widget<WorkbookTimeLine>(find.byKey(const ValueKey('help-duration-time-line')));
    expect(aid.current,isNull);
    expect(find.text('07:45 → 08:00: ? min'),findsOneWidget);
    expect(find.text('08:00 → 09:15: ? min'),findsOneWidget);
    expect(find.text('+15 min'),findsNothing);
    expect(find.text('+75 min'),findsNothing);
  });

  for(final (steps, wrong, hint) in [
    ([15],15,'nächsten vollen Stunde'),
    ([60,60],120,'über die Endzeit hinaus'),
  ]){
    testWidgets('Zeitspanne $wrong: gezielte Hilfe, eigene Korrektur und unabhängige Folgeübung',(tester)async{
      tester.view.physicalSize=const Size(412,915);
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller=AppController();
      await controller.load();
      controller.gradeLevel=GradeLevel.fourth;
      controller.numberRange=NumberRangeLevel.hundred;
      await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(
        controller:controller,mode:TrainingMode.timeDurations,targetTasks:2,
        exerciseGenerator:_FixedDurations(),
      )));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        if(f.evaluate().isEmpty) await tester.scrollUntilVisible(f,240,scrollable:find.byType(Scrollable).first);
        await tester.ensureVisible(f);await tester.pumpAndSettle();
        expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
      }
      Finder step(int min)=>find.byKey(ValueKey('touch-duration-step-$min'));
      final submit=find.byKey(const ValueKey('touch-duration-submit'));
      final reset=find.byKey(const ValueKey('touch-duration-reset'));
      for(final s in steps) await tap(step(s));
      expect(find.text('Gezählte Dauer: $wrong min'),findsOneWidget);
      await tap(submit);expect(find.textContaining(hint),findsOneWidget);
      await tap(submit);await tap(find.byKey(const ValueKey('help-show-visual')));
      expect(find.text('07:45 → 08:00: ? min'),findsOneWidget);
      await tap(reset);await tap(step(60));await tap(step(30));await tap(submit);
      await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-duration-time-line')),findsNothing);
      expect(find.text('Gezählte Dauer: 0 min'),findsOneWidget);
      for(final s in [15,5,5]) await tap(step(s));
      await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'),findsOneWidget);
      final session=controller.history.singleWhere((entry)=>entry.mode==TrainingMode.timeDurations);
      expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
      expect(controller.coreTrainingSessionProgress,isNull);
      final diagnostic=controller.diagnostics.where((entry)=>entry.taskKey==first.key);
      expect(diagnostic.single.actual,wrong);
      final assisted=controller.microObservations.where((entry)=>entry.taskKey==first.key&&entry.correct);
      final independent=controller.microObservations.where((entry)=>entry.taskKey==next.key&&entry.correct);
      expect(assisted,isNotEmpty);expect(assisted.every((entry)=>entry.usedHelp),isTrue);
      expect(independent,isNotEmpty);expect(independent.every((entry)=>!entry.usedHelp),isTrue);
      expect(tester.takeException(),isNull);
    });
  }
}
