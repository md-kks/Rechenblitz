import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/measure_fraction_given.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_measure_fraction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.fractions,prompt:'Wie lange sind 3/4 Stunde?',
 answer:2,hint:'Teile die Stunde.',key:'fraction:time',choices:['15 min','30 min','45 min','60 min']);
const next=CurriculumExercise(mode:TrainingMode.fractions,prompt:'Wie viel sind 1/4 Liter?',
 answer:0,hint:'Teile den Liter.',key:'fraction:volume',choices:['250 ml','500 ml','750 ml','1000 ml']);
class _FixedMeasures extends CurriculumExerciseGenerator{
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
 prompt:task.prompt,answer:task.answer,maxAnswerValue:1000,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Stundenkreis und gleichförmiges Gefäß besitzen vier gleiche geometrische Teile',(){
   const size=Size(160,160);
   final points=[const Offset(110,50),const Offset(110,110),const Offset(50,110),const Offset(50,50)];
   expect(points.map((p)=>MeasureFractionPainter.partAt(p,size,true)),[0,1,2,3]);
   final r=MeasureFractionPainter.vessel(size);
   for(var i=0;i<4;i++){
     expect(MeasureFractionPainter.partAt(Offset(r.center.dx,r.bottom-(i+.5)*r.height/4),size,false),i);
   }
   expect(MeasureFractionPainter.partAt(Offset.zero,size,false),isNull);
   expect(MeasureFractionPainter.partAt(Offset.zero,size,true),isNull);
 });
 for(final task in [first,next]){
   testWidgets('Größenbruch ${task.key} bei 320/200 zeigt nur eigene Markierungen',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=MeasureFractionGiven.fromTaskKey(task.key)!;
     final parts=<int>{};
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:StatefulBuilder(
       builder:(context,setState)=>WorkbookMeasureFraction(given:given,marked:Set.of(parts),
         onToggle:(i)=>setState(()=>parts.add(i))),
     ))));
     final figure=find.byKey(const ValueKey('workbook-measure-fraction-figure'));
     final rect=tester.getRect(figure);
     expect(rect.left,greaterThanOrEqualTo(0));expect(rect.right,lessThanOrEqualTo(320.001));
     await tester.tapAt(given.isTime?rect.center+const Offset(22,-22):rect.center+const Offset(0,40));
     await tester.pumpAndSettle();
     expect(tester.widget<WorkbookMeasureFraction>(find.byType(WorkbookMeasureFraction)).marked,{0});
     expect(find.text(task.choices![task.answer]),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck klassische Wahl zeigt neutralen Größenbruch und speichert richtige Antwort',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookMeasureFraction>(find.byType(WorkbookMeasureFraction)).marked,isEmpty);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookMeasureFraction>(find.byKey(const ValueKey('workbook-given-measure-fraction')));
   expect(visual.marked,isEmpty);expect(visual.given.whole,60);
   expect(find.byType(LearningVisualAid),findsNothing);
   final choice=find.byKey(const ValueKey('assessment-choice-2'));
   await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
   expect(choice.hitTestable(),findsOneWidget);await tester.tap(choice);await tester.pumpAndSettle();
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 for(final (marks,choice,message) in [([0],2,'zu wenige Viertel'),([0,1,2],0,'einzelnen Viertel')]){
   testWidgets('Größenbruch: eigene Markierung und Wahl, differenzierte Hilfe und Folgeaufgabe $choice',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedMeasures())));
     await tester.pumpAndSettle();
     Future<void> tap(Finder f)async{
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> mark(int i)=>tap(find.byKey(ValueKey('touch-fraction-measure-part-$i')));
     Future<void> choose(int i)=>tap(find.byKey(ValueKey('touch-fraction-measure-choice-$i')));
     final submit=find.byKey(const ValueKey('touch-fraction-measure-submit'));
     for(final i in marks)await mark(i);await choose(choice);await tap(submit);
     expect(find.textContaining(message),findsOneWidget);
     await tap(submit);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-measure-fraction'));
     expect(aid,findsOneWidget);
     expect(find.descendant(of:aid,matching:find.text('60 ÷ 4 = ? min')),findsOneWidget);
     expect(find.descendant(of:aid,matching:find.text('45 min')),findsNothing);
     expect(tester.widget<WorkbookMeasureFraction>(find.descendant(of:aid,matching:find.byType(WorkbookMeasureFraction))).marked,isEmpty);
     for(final i in [0,1,2])if(!marks.contains(i))await mark(i);
     await choose(2);await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await mark(0);await choose(0);await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
