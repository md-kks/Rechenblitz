import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/length_conversion_given.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_length_conversion.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.measures,prompt:'3 m sind wie viele cm?',answer:300,
 hint:'1 m = 100 cm.',key:'measure:convert:m-cm:3',answerSuffix:'cm',maxAnswerValue:300);
const next=StructuredExercise(mode:TrainingMode.measures,prompt:'Ein Weg ist 700 cm lang. Wie viele ganze Meter sind das?',answer:7,
 hint:'100 cm ergeben 1 m.',key:'measure:convert:cm-m:700',answerSuffix:'m',maxAnswerValue:7);
class _FixedLengths extends StructuredExerciseGenerator{
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,
 Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>const [
   AssessmentTask(mode:TrainingMode.advancedMeasures,taskKey:'length:km:2',prompt:'2 km sind wie viele m?',
     answer:2000,maxAnswerValue:2000,answerSuffix:'m'),
   AssessmentTask(mode:TrainingMode.measures,taskKey:'measure:convert:cm-m:700',prompt:'700 cm sind wie viele m?',
     answer:7,maxAnswerValue:7,answerSuffix:'m'),
 ];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Alle sieben bestehenden Schlüssel führen über exakte Stufen und öffentliche Grenzen',(){
   for(final (key,units,factors) in [
     ('measure:convert:dm-cm:4',['dm','cm'],[10]),
     ('measure:convert:m-cm:3',['m','dm','cm'],[10,10]),
     ('measure:convert:cm-mm:9',['cm','mm'],[10]),
     ('measure:convert:cm-m:700',['cm','dm','m'],[10,10]),
     ('length:m:50',['m','dm','cm'],[10,10]),
     ('length:km:20',['km','m'],[1000]),
     ('length:cm-mm:9',['cm','mm'],[10]),
   ]){
     final given=LengthConversionGiven.fromTaskKey(key)!;
     expect(given.units,units);expect(given.stepFactors,factors);
     expect(given.operation,key.contains('cm-m:')?'÷':'×');
   }
   for(final source in [1,3,9]){
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.measures,taskKey:'measure:convert:m-cm:$source',
        answer:source*100,maxValue:source*100,answerSuffix:'cm')!;
     expect(plan.maxValue,10000);
   }
 });
 for(final key in ['length:km:2','measure:convert:cm-m:700','measure:convert:m-cm:3']){
   testWidgets('Offene Einheitenstufen $key bei 320/200',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=LengthConversionGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:WorkbookLengthConversion(given:given,reference:true))));
     for(var i=0;i<given.units.length;i++){
       final station=find.byKey(ValueKey('workbook-length-station-$i'));
       expect(find.descendant(of:station,matching:find.text('${i==0?given.source:'?'} ${given.units[i]}')),findsOneWidget);
       expect(tester.getRect(station).right,lessThanOrEqualTo(320.001));
     }
     for(var i=0;i<given.stepFactors.length;i++){
       final reference=find.byKey(ValueKey('workbook-length-reference-$i'));
       expect(tester.widget<Text>(reference).data,'${given.operation} ${given.stepFactors[i]}');
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck Fallback behält offene km/m Beziehung und öffentliche Grenze',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookLengthConversion>(find.byType(WorkbookLengthConversion)).reference,isFalse);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookLengthConversion>(find.byKey(const ValueKey('workbook-given-length-conversion')));
   expect(visual.given.units,['km','m']);expect(visual.reference,isFalse);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,100000);
   expect(find.text('2000 m'),findsNothing);
   final grid=find.byKey(const ValueKey('number-pad-grid'));
   for(final digit in '2000'.split('')){
     final key=find.descendant(of:grid,matching:find.text(digit));
     await tester.ensureVisible(key);await tester.pumpAndSettle();expect(key.hitTestable(),findsOneWidget);
     await tester.tap(key);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 for(final (relation,number,message) in [(0,300,'Rechenrichtung passt noch nicht'),(1,30,'Rechenrichtung stimmt')]){
   testWidgets('Längenwahl $relation / $number: echte Fehlerhilfe, Korrektur und Folgeaufgabe',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;
     controller.numberRange=NumberRangeLevel.twenty;
     await tester.pumpWidget(MaterialApp(home:StructuredTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedLengths())));
     await tester.pumpAndSettle();
     Future<void> tap(Finder f)async{
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int choice,int number)async{
       await tap(find.byKey(ValueKey('touch-conversion-choice-$choice')));
       final grid=find.byKey(const ValueKey('number-pad-grid'));
       for(final digit in '$number'.split(''))await tap(find.descendant(of:grid,matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));
     }
     await answer(relation,number);expect(find.textContaining(message),findsOneWidget);
     await answer(relation,number);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-length-conversion'));expect(aid,findsOneWidget);
     final model=tester.widget<WorkbookLengthConversion>(find.descendant(of:aid,matching:find.byType(WorkbookLengthConversion)));
     expect(model.reference,isTrue);expect(model.given.stepFactors,[10,10]);
     expect(find.descendant(of:aid,matching:find.text('300 cm')),findsNothing);
     await answer(2,300);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(2,7);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
