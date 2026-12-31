// Opt-in audit: FLUTTER_ROOT=/path/to/flutter flutter test --no-pub --concurrency=1 tool/dot_math_catalog_layout_audit_test.dart
// Synthetic tasks only. A representative render is not an exhaustive visual
// certification of every possible generated task.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/accessibility_preferences.dart';
import 'package:rechenblitz/core/learning_app_theme.dart';
import 'package:rechenblitz/core/learning_subject.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/guided_method.dart';
import 'package:rechenblitz/models/learning_methods.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/task_diversity.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/screens/step_recovery_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_task_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    subject: LearningSubject.mathematics,
    accessibility: const AccessibilityPreferences(),
  );
  ButtonStyle? fontStyle(ButtonStyle? style) => style?.copyWith(
    textStyle: WidgetStatePropertyAll(
      (style.textStyle?.resolve({}) ?? const TextStyle()).copyWith(fontFamily: 'Roboto'),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily:'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily:'Roboto'),
    filledButtonTheme: FilledButtonThemeData(style:fontStyle(base.filledButtonTheme.style)),
    elevatedButtonTheme: ElevatedButtonThemeData(style:fontStyle(base.elevatedButtonTheme.style)),
  );
}

const configurable = [
  TrainingMode.practice, TrainingMode.minus, TrainingMode.multiply,
  TrainingMode.divide, TrainingMode.mixed, TrainingMode.speed, TrainingMode.tempo,
];

List<TrainingMode> modesFor(GradeLevel grade) => [
  if (grade == GradeLevel.first) ...[
    TrainingMode.practice, TrainingMode.minus, TrainingMode.numberFriends,
    TrainingMode.missingNumber, TrainingMode.neighbors, TrainingMode.doublesHalves,
    TrainingMode.sequences, TrainingMode.money, TrainingMode.clock, TrainingMode.geometry,
  ] else if (grade == GradeLevel.second) ...[
    TrainingMode.practice, TrainingMode.minus, TrainingMode.multiply,
    TrainingMode.divide, TrainingMode.numberWall, TrainingMode.missingNumber,
    TrainingMode.placeValue, TrainingMode.doublesHalves, TrainingMode.sequences,
    TrainingMode.factFamilies, TrainingMode.wordProblems, TrainingMode.money,
    TrainingMode.clock, TrainingMode.measures, TrainingMode.geometry,
  ] else ...[
    TrainingMode.multiply, TrainingMode.divide, TrainingMode.wordProblems,
    ...TrainingMode.values.where((mode) => mode.isUpperPrimary),
  ],
  TrainingMode.mixed, TrainingMode.speed, TrainingMode.tempo, TrainingMode.blitz,
];

NumberRangeLevel rangeFor(GradeLevel grade) => switch(grade) {
  GradeLevel.first => NumberRangeLevel.twenty,
  GradeLevel.second => NumberRangeLevel.hundred,
  GradeLevel.third => NumberRangeLevel.tenThousand,
  GradeLevel.fourth => NumberRangeLevel.million,
};

Future<AppController> controllerFor(GradeLevel grade, NumberRangeLevel range) async {
  final controller = AppController();
  await controller.load();
  controller.gradeLevel = grade;
  controller.numberRange = range;
  return controller;
}

void main() {
  setUpAll(() async {
    const roboto=['Roboto-Regular.ttf','Roboto-Medium.ttf','Roboto-Bold.ttf'];
    await loadFont('Roboto',roboto);
    await loadFont('Ahem',roboto);
    await loadFont('MaterialIcons',['MaterialIcons-Regular.otf']);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('All 43 registered modes covered; seeded families, variants and help availability inventoried', () {
    final observedModes = <TrainingMode>{};
    final controller = AppController();
    for (final grade in GradeLevel.values) {
      expect(modesFor(grade).toSet().containsAll(controller.learningModesForGrade(grade)),isTrue);
      for (final mode in modesFor(grade)) {
        observedModes.add(mode);
        final range = rangeFor(grade);
        // Core-specific screen is sampled in the widget cases; the same
        // configurable arithmetic has a second generated route above 100.
        if (!mode.isStructured && !mode.isUpperPrimary && !configurable.contains(mode)) continue;
        final familyCounts = <String,int>{};
        final touches = <String>{};
        final noVisualHelp = <String>{};
        final targets = <MicroCompetencyId?>[
          null,
          ...MicroCompetencyCatalog.forContext(grade,range)
              .where((definition)=>definition.preferredMode==mode).map((definition)=>definition.id),
        ];
        final structured = StructuredExerciseGenerator(random:Random(101+grade.index*43+mode.index));
        final curriculum = CurriculumExerciseGenerator(random:Random(201+grade.index*43+mode.index));
        void record(String key, String prompt, int answer, List<String>? choices,
            TouchInteractionPlan? plan, MicroCompetencyId? target) {
          expect(key,isNotEmpty);
          expect(prompt.trim(),isNotEmpty);
          if(choices!=null&&choices.isNotEmpty)expect(answer,inInclusiveRange(0,choices.length-1));
          final family=TaskDiversity.familyForKey(key);
          familyCounts[family]=(familyCounts[family]??0)+1;
          touches.add(plan?.kind.name??'classic');
          final pattern=ErrorClassifier.classify(mode:mode,taskKey:key,expected:answer,actual:answer+1);
          final guide=GuidedMethodFactory.forTask(mode:mode,taskKey:key,expected:answer,
              preferences:const MethodPreferences(),targetCompetency:target);
          if(pattern==null||!LearningVisualAid.canRender(pattern:pattern,taskKey:key,methodKey:guide.methodKey)) {
            noVisualHelp.add(family);
          }
        }
        for(final target in targets){
          for(var i=0;i<(target==null?40:8);i++){
            if(mode.isStructured){
              final task=structured.generate(mode:mode,maxValue:range.maxValue,gradeLevel:grade,targetCompetency:target);
              record(task.key,task.prompt,task.answer,task.choices,TouchInteractionPlan.forTask(
                mode:mode,taskKey:task.key,answer:task.answer,maxValue:task.maxAnswerValue??range.maxValue,
                choices:task.choices,wallValues:task.wallValues,hiddenWallIndex:task.hiddenWallIndex,
                clockHour:task.clockHour,clockMinute:task.clockMinute,answerSuffix:task.answerSuffix,targetCompetency:target,
              ),target);
            }else{
              final task=curriculum.generate(mode:mode,gradeLevel:grade,maxValue:range.maxValue,targetCompetency:target);
              record(task.key,task.prompt,task.answer,task.choices,TouchInteractionPlan.forTask(
                mode:mode,taskKey:task.key,answer:task.answer,maxValue:task.maxAnswerValue??range.maxValue,
                choices:task.choices,answerSuffix:task.answerSuffix,targetCompetency:target,
              ),target);
            }
          }
        }
        // Audit output rather than a false guarantee that random samples
        // hit every branch; durable matrix documents the source families.
        print('AUDIT ${grade.name}/${mode.name}: families=$familyCounts touch=$touches visual-help-not-renderable=$noVisualHelp');
      }
    }
    expect(observedModes,TrainingMode.values.toSet());
  });

  Future<void> checkBoth(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize=const Size(412,915);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final problems=<String>{};
    var frames=0;
    var paragraphs=0;
    void inspect(String viewport) {
      frames++;
      final exception=tester.takeException();
      if(exception!=null) problems.add('$viewport framework: ${exception.toString().split('\n').first}');
      for(final element in find.byType(RichText,skipOffstage:false).evaluate()){
        final object=element.renderObject;
        if(object is! RenderParagraph||!object.attached||!object.hasSize) continue;
        final value=object.text.toPlainText();
        if(value.trim().isEmpty) continue;
        paragraphs++;
        // Line-breaking whitespace paints no visible glyph. Use a one-pixel
        // rounding margin, as in the actual catalog glyph audit.
        for(final word in RegExp(r'\S+').allMatches(value)){
          final boxes=object.getBoxesForSelection(TextSelection(baseOffset:word.start,extentOffset:word.end));
          if(boxes.isEmpty||boxes.any((box)=>box.left < -1 ||
              box.right > object.size.width+1 ||box.top < -1||box.bottom > object.size.height+1)){
            final sample=value.length<=64?value:'${value.substring(0,61)}…';
            problems.add('$viewport glyph "$sample" at ${word.start}: ${object.size.width.toStringAsFixed(0)}×${object.size.height.toStringAsFixed(0)}');
            break;
          }
        }
      }
    }
    Future<void> sweep(String viewport)async{
      inspect(viewport);
      final scrolls=find.byType(Scrollable);
      if(scrolls.evaluate().isEmpty)return;
      // Every initial vertical extent, including lazily-built response
      // controls. Horizontal manipulatives are inspected when built, not
      // independently traversed or visually certified at every position.
      final position=tester.state<ScrollableState>(scrolls.first).position;
      var steps=0;
      while(position.pixels<position.maxScrollExtent-.5 && steps++<100){
        position.jumpTo(min(position.maxScrollExtent,position.pixels+position.viewportDimension*.75));
        await tester.pumpAndSettle();
        inspect(viewport);
      }
      if(steps>=100)problems.add('$viewport vertical extent sweep exceeded safety bound');
      position.jumpTo(position.minScrollExtent);
      await tester.pumpAndSettle();
    }
    await tester.pumpWidget(MaterialApp(
      theme:auditTheme(),debugShowCheckedModeBanner:false,home:screen,
    ));
    await tester.pumpAndSettle();
    expect(find.byType(WorkbookTaskPanel),findsOneWidget);
    await sweep('412/100');
    tester.view.physicalSize=const Size(320,640);
    tester.platformDispatcher.textScaleFactorTestValue=2;
    await tester.pumpAndSettle();
    expect(find.byType(WorkbookTaskPanel),findsOneWidget);
    await sweep('320/200');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    print('AUDIT RENDER frames=$frames paragraphs=$paragraphs');
    expect(problems,isEmpty,reason:problems.join('\n'));
  }

  for(final grade in GradeLevel.values){
    for(final mode in modesFor(grade)){
      testWidgets('AUDIT render ${grade.name}/${mode.name} 412 + 320/200%',(tester)async{
        final range=mode.isUpperPrimary||mode.isStructured?rangeFor(grade):
            grade==GradeLevel.first?NumberRangeLevel.twenty:NumberRangeLevel.hundred;
        final controller=await controllerFor(grade,range);
        final screen=mode.isStructured?StructuredTrainingScreen(
          controller:controller,mode:mode,targetTasks:2,
          exerciseGenerator:StructuredExerciseGenerator(random:Random(41+mode.index+grade.index*43)),
        ):mode.isUpperPrimary?CurriculumTrainingScreen(
          controller:controller,mode:mode,targetTasks:2,
          exerciseGenerator:CurriculumExerciseGenerator(random:Random(41+mode.index+grade.index*43)),
        ):TrainingScreen(
          controller:controller,mode:mode,targetTasks:mode==TrainingMode.blitz?5:2,
          timeLimit:mode==TrainingMode.speed?const Duration(minutes:3):null,
          numberRangeOverride:range,
        );
        await checkBoth(tester,screen);
      });
    }
    if(grade.index>=GradeLevel.third.index){
      for(final mode in configurable){
        testWidgets('AUDIT generated arithmetic ${grade.name}/${mode.name} 412 + 320/200%',(tester)async{
          final range=rangeFor(grade);
          final controller=await controllerFor(grade,range);
          await checkBoth(tester,CurriculumTrainingScreen(
            controller:controller,mode:mode,targetTasks:2,arithmeticMode:mode,
            numberRangeOverride:range,
            timeLimit:mode==TrainingMode.speed?const Duration(minutes:3):null,
            exerciseGenerator:CurriculumExerciseGenerator(random:Random(mode.index+grade.index*43)),
          ));
        });
      }
    }
    testWidgets('AUDIT assessment ${grade.name} 412 + 320/200%',(tester)async{
      final controller=await controllerFor(grade,rangeFor(grade));
      await checkBoth(tester,AssessmentScreen(controller:controller,
          generator:AssessmentGenerator(random:Random(91+grade.index))));
    });
  }

  testWidgets('AUDIT remediation route 412 + 320/200%',(tester)async{
    final controller=await controllerFor(GradeLevel.second,NumberRangeLevel.twenty);
    await checkBoth(tester,RemediationScreen(controller:controller,
      pattern:ErrorPattern.numberRelations,preferredMode:TrainingMode.numberWall));
  });

  testWidgets('AUDIT step recovery route 412 + 320/200%',(tester)async{
    final controller=await controllerFor(GradeLevel.second,NumberRangeLevel.twenty);
    await checkBoth(tester,StepRecoveryScreen(controller:controller,focus:IndependentStepRecoveryFocus(
      competencyId:MicroCompetencyId.clockReading,stepKey:'minuteHandMinutes',
      label:'Minutenzeiger lesen',mode:TrainingMode.clock,lastSeen:DateTime.now(),
      sourceTaskKey:'clock:7:30',
    )));
  });
}
