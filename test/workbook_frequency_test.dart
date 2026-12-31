import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/relative_frequency_given.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_frequency.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.probability,prompt:'Bei 40 Versuchen trat Rot 11-mal auf. Welcher Prozentwert passt am besten?',
  answer:0,hint:'Übertrage auf 100.',key:'prob:experiment:relative:40:11',choices:['28 %','33 %','23 %','48 %']);
const next=CurriculumExercise(mode:TrainingMode.probability,prompt:'Bei 20 Versuchen trat Rot 7-mal auf. Welcher Prozentwert passt am besten?',
  answer:2,hint:'Übertrage auf 100.',key:'prob:experiment:relative:20:7',choices:['40 %','30 %','35 %','45 %']);
class _FixedFrequency extends CurriculumExerciseGenerator{
  int count=0;
  @override
  CurriculumExercise generate({required TrainingMode mode,required GradeLevel gradeLevel,
  required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency})
  =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
  @override
  List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
  =>[for(final task in [first,next]) AssessmentTask(mode:task.mode,taskKey:task.key,
    prompt:task.prompt,answer:task.answer,maxAnswerValue:100,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Givens und Rundung sind unabhängig von der Antwortreihenfolge',(){
   final given=RelativeFrequencyGiven.fromTaskKey(first.key)!;
   expect(given.trials,40);expect(given.hits,11);expect(given.relation,contains('≈'));
   expect(RelativeFrequencyGiven.fromTaskKey(next.key)!.relation,contains('='));
   expect(RelativeFrequencyGiven.fromTaskKey('prob:experiment:relative:20:30'),isNull);
   String? hint(int percent)=>ErrorClassifier.firstResponseHintForAttempt(
     mode:first.mode,taskKey:first.key,expected:0,actual:1,pattern:ErrorPattern.probabilityReasoning,
     observedRelativePercent:percent,relativeFrequencyChoices:first.choices,
   );
   expect(hint(11),contains('Trefferanzahl'));expect(hint(27),contains('gerundeten Wert'));
 });
 testWidgets('Echte zehn Spalten und zehn Reihen bei 320/200, eigene Eingabe',(tester)async{
   tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
   tester.platformDispatcher.textScaleFactorTestValue=2;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
   var count=0;
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:StatefulBuilder(
     builder:(context,setState)=>Column(children:[
       WorkbookObservedFrequency(given:RelativeFrequencyGiven.fromTaskKey(first.key)!),
       WorkbookFrequencyGrid(key:const ValueKey('test-grid'),cellCount:100,filledCount:count,
         cellKeyPrefix:'own',onSelect:(v)=>setState(()=>count=v)),
     ]),
   )))));
   final original=tester.widget<WorkbookFrequencyGrid>(find.byKey(const ValueKey('touch-relative-source-share')));
   expect(original.cellCount,40);expect(original.filledCount,11);
   final firstCell=tester.getRect(find.byKey(const ValueKey('own-0')));
   final tenth=tester.getRect(find.byKey(const ValueKey('own-9')));
   final eleventh=tester.getRect(find.byKey(const ValueKey('own-10')));
   final last=tester.getRect(find.byKey(const ValueKey('own-99')));
   expect(tenth.top,closeTo(firstCell.top,.001));expect(eleventh.left,closeTo(firstCell.left,.001));
   expect(last.top,closeTo(firstCell.top+9*firstCell.height,.001));
   expect(firstCell.width,closeTo(firstCell.height,.001));
   final tap=find.byKey(const ValueKey('own-26'));
   await tester.ensureVisible(tap);await tester.pumpAndSettle();await tester.tap(tap);await tester.pumpAndSettle();
   expect(count,27);
   expect(tester.widget<WorkbookFrequencyGrid>(find.byKey(const ValueKey('test-grid'))).filledCount,27);
   expect(tester.takeException(),isNull);
 });
 testWidgets('Lerncheck klassische Wahl bewahrt exakte Beobachtung',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final initial=tester.widget<WorkbookObservedFrequency>(find.byType(WorkbookObservedFrequency)).given;
   expect(initial.trials,40);expect(initial.hits,11);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final actual=tester.widget<WorkbookObservedFrequency>(find.byKey(const ValueKey('workbook-given-relative-frequency'))).given;
   expect(actual.trials,initial.trials);expect(actual.hits,initial.hits);
   expect(find.byType(LearningVisualAid),findsNothing);
   final choice=find.byKey(const ValueKey('assessment-choice-0'));
   await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
   expect(choice.hitTestable(),findsOneWidget);await tester.tap(choice);await tester.pumpAndSettle();
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 for(final (wrong,message) in [(11,'Trefferanzahl'),(27,'gerundeten Wert')]){
   testWidgets('Relatives Feld $wrong: Beobachtung, Fehlerhilfe und selbständige Folgeaufgabe',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedFrequency())));
     await tester.pumpAndSettle();
     Future<void> tap(Finder f)async{
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> mark(int value)=>tap(find.byKey(ValueKey('touch-relative-cell-${value-1}')));
     final submit=find.byKey(const ValueKey('touch-relative-submit'));
     await mark(wrong);expect(find.text('Auf 100 übertragen: $wrong von 100'),findsOneWidget);
     await tap(submit);expect(find.textContaining(message),findsOneWidget);
     await tap(submit);await tap(find.byKey(const ValueKey('help-show-visual')));
     final help=find.byKey(const ValueKey('help-relative-hundred-grid'));
     expect(help,findsOneWidget);final blank=tester.widget<WorkbookFrequencyGrid>(help);
     expect(blank.cellCount,100);expect(blank.filledCount,0);
     expect(find.text('11 / 40   ≈   ? / 100'),findsOneWidget);
     await mark(28);await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(help,findsNothing);
     await mark(35);await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==first.mode);
     expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
     expect(controller.coreTrainingSessionProgress,isNull);
     final assisted=controller.microObservations.where((e)=>e.taskKey==first.key&&e.correct);
     final independent=controller.microObservations.where((e)=>e.taskKey==next.key&&e.correct);
     expect(assisted,isNotEmpty);expect(assisted.every((e)=>e.usedHelp),isTrue);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
