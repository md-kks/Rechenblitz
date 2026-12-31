import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/length_conversion_given.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_length_conversion.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.advancedMeasures,prompt:'4 min sind wie viele Sekunden?',answer:240,
 hint:'1 Minute = 60 Sekunden.',key:'time:seconds:min-to-sec:4',answerSuffix:'s',maxAnswerValue:900);
const next=CurriculumExercise(mode:TrainingMode.advancedMeasures,prompt:'240 s sind wie viele Minuten?',answer:4,
 hint:'60 Sekunden = 1 Minute.',key:'time:seconds:sec-to-min:240',answerSuffix:'min',maxAnswerValue:20);
class _FixedTimes extends CurriculumExerciseGenerator{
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
   AssessmentTask(mode:TrainingMode.advancedMeasures,taskKey:'time:min:180',prompt:'180 min sind wie viele Stunden?',
     answer:3,maxAnswerValue:3,answerSuffix:'h'),
   AssessmentTask(mode:TrainingMode.advancedMeasures,taskKey:'time:seconds:min-to-sec:4',prompt:'4 min sind wie viele Sekunden?',
     answer:240,maxAnswerValue:900,answerSuffix:'s'),
 ];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Alle fünf Zeitkeys verwenden ihre echten Faktoren und Richtungen, keine Zielgrenze',(){
   for(final (mode,key,units,factor,op,correct) in [
     (TrainingMode.advancedMeasures,'time:min:180',['min','h'],60,'÷',0),
     (TrainingMode.advancedMeasures,'time:seconds:min-to-sec:4',['min','s'],60,'×',2),
     (TrainingMode.advancedMeasures,'time:seconds:sec-to-min:240',['s','min'],60,'÷',0),
     (TrainingMode.timeDurations,'duration:weeks:3',['Wochen','Tage'],7,'×',2),
     (TrainingMode.timeDurations,'duration:days:2',['Tage','h'],24,'×',0),
   ]){
     final given=UnitConversionGiven.fromTaskKey(key)!;
     expect(given.units,units);expect(given.factor,factor);expect(given.operation,op);
     final answer=given.dividing?given.source~/factor:given.source*factor;
     final plan=TouchInteractionPlan.forTask(mode:mode,taskKey:key,answer:answer,maxValue:answer,answerSuffix:given.to)!;
     expect(plan.maxValue,given.publicMax);expect(plan.maxValue,isNot(answer));
     expect(plan.correctSelectionIndexes.single,correct);expect(plan.answerChoices[correct],'$op $factor');
   }
   expect(UnitConversionGiven.fromTaskKey('duration:465:90'),isNull);
   expect(UnitConversionGiven.fromTaskKey('calendar:add:April:10:7'),isNull);
 });
 for(final key in ['time:min:180','time:seconds:min-to-sec:4','time:seconds:sec-to-min:240','duration:weeks:3','duration:days:2']){
   testWidgets('Exakte Zeitreferenz $key bei 320/200',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=UnitConversionGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       WorkbookUnitConversion.forGiven(given:given,reference:true)))));
     expect(find.text('? ${given.to}'),findsOneWidget);
     expect(find.text('${given.operation} ${given.factor}'),findsOneWidget);
     expect(find.byType(WorkbookThousandReference),findsNothing);
     if(given.factor==60){
       final paint=find.byKey(const ValueKey('workbook-time-sixty-ticks'));
       expect(tester.widget<CustomPaint>(paint).painter,isA<WorkbookSixtyTickPainter>());
       expect(WorkbookSixtyTickPainter.tickCount,60);
       expect(tester.getRect(paint).right,lessThanOrEqualTo(320.001));
     }else{
       final sizes=<Size>[];
       for(var i=0;i<given.factor;i++){
         final rect=tester.getRect(find.byKey(ValueKey('workbook-time-reference-cell-$i')));
         sizes.add(rect.size);expect(rect.right,lessThanOrEqualTo(320.001));
       }
       for(final size in sizes){
         expect(size.width,closeTo(sizes.first.width,.001));
         expect(size.height,closeTo(sizes.first.height,.001));
       }
       expect(find.byKey(ValueKey('workbook-time-reference-cell-${given.factor}')),findsNothing);
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Volumenumrechnung hat Einheitenhilfe, Würfelkörper behält Schichtenhilfe',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(
     child:LearningVisualAid(pattern:ErrorPattern.unitConversion,taskKey:'volume:l:2',expected:2000),
   ))));
   expect(find.byKey(const ValueKey('help-unit-conversion')),findsOneWidget);
   expect(find.byType(WorkbookThousandReference),findsOneWidget);
   expect(find.byKey(const ValueKey('help-volume-layers')),findsNothing);
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:LearningVisualAid(
     pattern:ErrorPattern.volume,taskKey:'volume:2:3:4',expected:24,
   ))));
   expect(find.byKey(const ValueKey('help-volume-layers')),findsOneWidget);
   expect(find.byKey(const ValueKey('help-unit-conversion')),findsNothing);
 });
 testWidgets('Lerncheck klassische Wahl bewahrt offene Stundenbeziehung und Antwortgrenze',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookUnitConversion>(find.byType(WorkbookUnitConversion)).reference,isFalse);
   expect(find.byType(WorkbookTimeUnitReference),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookUnitConversion>(find.byKey(const ValueKey('workbook-given-unit-conversion')));
   expect(visual.given.units,['min','h']);expect(visual.reference,isFalse);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,100);
   final digit=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text('3'));
   await tester.ensureVisible(digit);await tester.pumpAndSettle();await tester.tap(digit);await tester.pumpAndSettle();
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf Tage/Stunden behält echte Einheit und keine Dauer-Timeline',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.timeDuration,mode:TrainingMode.timeDurations,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.timeDurations,
       taskKey:'remediation:timeDuration:duration:days:2',prompt:'2 Tage sind wie viele Stunden?',
       answer:48,maxAnswerValue:48,hint:'Ein Tag hat 24 Stunden.',answerSuffix:'h')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.timeDuration,preferredMode:TrainingMode.timeDurations)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-unit-conversion'));
   expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.byType(WorkbookTimeUnitReference)),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final input=find.byKey(const ValueKey('touch-conversion-relation'));
   await tester.scrollUntilVisible(input,220,scrollable:list);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookUnitConversion>(input);
   expect(visual.given.units,['Tage','h']);expect(visual.given.source,2);expect(visual.reference,isFalse);
   expect(tester.takeException(),isNull);
 });
 for(final (relation,number,message) in [(1,240,'Rechenrichtung passt noch nicht'),(0,40,'Zeiteinheiten folgen nicht dem Zehnersystem')]){
   testWidgets('Zeit $relation / $number: echte Fehlerhilfe, eigene Korrektur und Rückumrechnung',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedTimes())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){
         await tester.scrollUntilVisible(f,220,scrollable:list);
       }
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
     expect(model.reference,isTrue);expect(model.given.stepFactors,[60]);
     expect(find.descendant(of:aid,matching:find.text('240 s')),findsNothing);
     expect(find.descendant(of:aid,matching:find.byKey(const ValueKey('workbook-time-sixty-ticks'))),findsOneWidget);
     await answer(2,240);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(0,4);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
