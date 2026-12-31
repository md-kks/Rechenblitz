import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/length_conversion_given.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_length_conversion.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.advancedMeasures,prompt:'3 kg sind wie viele g?',answer:3000,
 hint:'1 kg = 1000 g.',key:'mass:kg:3',answerSuffix:'g',maxAnswerValue:20000);
const next=CurriculumExercise(mode:TrainingMode.advancedMeasures,prompt:'2 l sind wie viele ml?',answer:2000,
 hint:'1 l = 1000 ml.',key:'volume:l:2',answerSuffix:'ml',maxAnswerValue:10000);
class _FixedUnits extends CurriculumExerciseGenerator{
 int count=0;
 @override
 CurriculumExercise generate({required TrainingMode mode,required GradeLevel gradeLevel,
 required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>const [
   AssessmentTask(mode:TrainingMode.advancedMeasures,taskKey:'mass:t-kg:2',prompt:'2 t sind wie viele kg?',
     answer:2000,maxAnswerValue:2000,answerSuffix:'kg'),
   AssessmentTask(mode:TrainingMode.advancedMeasures,taskKey:'volume:l:2',prompt:'2 l sind wie viele ml?',
     answer:2000,maxAnswerValue:10000,answerSuffix:'ml'),
 ];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Masse und Volumen verwenden exakt Faktor 1000, öffentliche Grenze und alte Längentypen',(){
   for(final (key,units) in [
     ('mass:kg:3',['kg','g']),('mass:t-kg:2',['t','kg']),('volume:l:2',['l','ml']),
   ]){
     final given=UnitConversionGiven.fromTaskKey(key)!;
     expect(given.units,units);expect(given.stepFactors,[1000]);expect(given.operation,'×');
     expect(given.publicMax,100000);
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.advancedMeasures,taskKey:key,
       answer:given.source*1000,maxValue:given.source*1000,answerSuffix:given.to)!;
     expect(plan.maxValue,100000);expect(plan.dataValues,[given.source,1000]);
     expect(plan.answerChoices[plan.correctSelectionIndexes.single],'× 1000');
   }
   expect(UnitConversionGiven.fromTaskKey('length:m:3'),isA<LengthConversionGiven>());
   expect(LengthConversionGiven.fromTaskKey('mass:kg:3'),isNull);
   expect(UnitConversionGiven.fromTaskKey('time:min:60')!.factor,60);
   expect(UnitConversionGiven.fromTaskKey('time:min:60')!.dividing,isTrue);
 });
 for(final key in ['mass:kg:3','mass:t-kg:2','volume:l:2']){
   testWidgets('Offene 1000er-Bündelreferenz $key bei 320/200',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=UnitConversionGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       WorkbookUnitConversion.forGiven(given:given,reference:true)))));
     expect(find.text('? ${given.to}'),findsOneWidget);
     expect(find.text('${given.source*1000} ${given.to}'),findsNothing);
     expect(find.text('× 1000'),findsOneWidget);
     expect(find.text('Jeder Abschnitt steht für 100 ${given.to}.'),findsOneWidget);
     final sizes=<Size>[];
     for(var i=0;i<10;i++){
       final rect=tester.getRect(find.byKey(ValueKey('workbook-thousand-piece-$i')));
       sizes.add(rect.size);expect(rect.right,lessThanOrEqualTo(320.001));
     }
     expect(sizes.toSet(),hasLength(1));expect(find.byKey(const ValueKey('workbook-thousand-piece-10')),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck klassische Wahl bewahrt offene Tonnenbeziehung und Antwortgrenze',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookUnitConversion>(find.byType(WorkbookUnitConversion)).reference,isFalse);
   expect(find.byType(WorkbookThousandReference),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookUnitConversion>(find.byKey(const ValueKey('workbook-given-unit-conversion')));
   expect(visual.given.units,['t','kg']);expect(visual.reference,isFalse);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,100000);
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
 testWidgets('Förderentwurf behält echte Liter-Givens auch im klassischen Pfad',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.unitConversion,mode:TrainingMode.advancedMeasures,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.transfer,mode:TrainingMode.advancedMeasures,
       taskKey:'remediation:unitConversion:volume:l:2',prompt:'2 l sind wie viele ml?',answer:2000,
       maxAnswerValue:2000,hint:'1 l = 1000 ml.',answerSuffix:'ml')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.unitConversion,preferredMode:TrainingMode.advancedMeasures)));
   await tester.pumpAndSettle();
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('remediation-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookUnitConversion>(find.byKey(const ValueKey('workbook-given-unit-conversion')));
   expect(visual.given.units,['l','ml']);expect(visual.given.source,2);expect(visual.reference,isFalse);
   expect(find.byType(LearningVisualAid),findsNothing);
 });
 for(final (relation,number,message) in [(2,3000,'Rechenrichtung passt noch nicht'),(0,300,'Rechenrichtung stimmt')]){
   testWidgets('Masse $relation / $number: echte Fehlerhilfe, eigene Korrektur und Volumen-Transfer',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedUnits())));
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
     final aid=find.byKey(const ValueKey('help-unit-conversion'));expect(aid,findsOneWidget);
     final model=tester.widget<WorkbookUnitConversion>(find.descendant(of:aid,matching:find.byType(WorkbookUnitConversion)));
     expect(model.reference,isTrue);expect(model.given.stepFactors,[1000]);
     expect(find.descendant(of:aid,matching:find.text('3000 g')),findsNothing);
     expect(find.descendant(of:aid,matching:find.byType(WorkbookThousandReference)),findsOneWidget);
     await answer(1,3000);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(1,2000);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
