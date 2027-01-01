import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/mental_chunks_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_mental_path.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.mentalStrategies,prompt:'347 + 26 = ?',answer:373,hint:'Zerlege den zweiten Summanden.',key:'mental:+:347:26',maxAnswerValue:1000);
const next=CurriculumExercise(mode:TrainingMode.mentalStrategies,prompt:'482 − 35 = ?',answer:447,hint:'Zerlege den Subtrahenden.',key:'mental:-:482:35',maxAnswerValue:1000);
class _FixedMental extends CurriculumExerciseGenerator{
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
 test('Exact nonzero decimal chunks including skipped zero places',(){
   expect(MentalChunksGiven.fromTaskKey('mental:+:347:26')!.chunks,[20,6]);
   expect(MentalChunksGiven.fromTaskKey('mental:-:482:305')!.chunks,[300,5]);
   expect(MentalChunksGiven.fromTaskKey('mental:+:1000:40207')!.chunks,[40000,200,7]);
   expect(MentalChunksGiven.fromTaskKey('mental:+:12:0')!.chunks,isEmpty);
 });
 for(final key in ['mental:+:347:26','mental:-:482:305','mental:+:123456:40207']){
   testWidgets('320/200 all exact chunks and open arithmetic rows $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=MentalChunksGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.mentalStrategy,taskKey:key,expected:0)))));
     final path=tester.widget<WorkbookMentalPath>(find.byType(WorkbookMentalPath));
     expect(path.results,isEmpty);expect(path.chosen,isEmpty);expect(path.showChunks,isTrue);
     for(var i=0;i<given.chunks.length;i++){
       final tile=find.byKey(ValueKey('workbook-mental-line-$i'));
       await tester.ensureVisible(tile);await tester.pumpAndSettle();
       expect(find.descendant(of:tile,matching:find.text('${i==0?given.start:'?'} ${given.op} ${given.chunks[i]} = ?')),findsOneWidget);
       final rect=tester.getRect(tile);expect(rect.right,lessThanOrEqualTo(320.001));expect(rect.bottom,lessThanOrEqualTo(640.001));
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Targeted chunk checkpoint checks only choice, not first intermediate',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
     mode:first.mode,targetTasks:1,targetCompetency:MicroCompetencyId.mentalStrategy,exerciseGenerator:_FixedMental())));
   await tester.pumpAndSettle();
   final checkpoint=find.widgetWithText(FilledButton,'20');
   final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
   if(checkpoint.evaluate().isEmpty)await tester.scrollUntilVisible(checkpoint,200,scrollable:list);
   await tester.ensureVisible(checkpoint);await tester.pumpAndSettle();expect(checkpoint.hitTestable(),findsOneWidget);
   await tester.tap(checkpoint);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
   final equation=find.byKey(const ValueKey('touch-mental-step-equation'));
   if(equation.evaluate().isEmpty)await tester.scrollUntilVisible(equation,200,scrollable:list);
   expect(tester.widget<Text>(equation).data,'347 + 20 = ?');
   final path=tester.widget<WorkbookMentalPath>(find.descendant(of:find.byKey(const ValueKey('touch-mental-path')),matching:find.byType(WorkbookMentalPath)));
   expect(path.chosen,[20]);expect(path.results,isEmpty);expect(path.firstChunkChecked,isTrue);
   expect(controller.microObservations.where((entry)=>entry.taskKey.contains('independent:firstMentalChunk')&&entry.correct),isNotEmpty);
 });
 testWidgets('Lerncheck klassische Wahl bewahrt offene Rechenzeilen',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final model=tester.widget<WorkbookMentalPath>(find.byKey(const ValueKey('workbook-given-mental-path')));
   expect(model.given.start,347);expect(model.given.operand,26);expect(model.results,isEmpty);expect(model.showChunks,isFalse);
   final grid=find.byKey(const ValueKey('number-pad-grid'));
   for(final digit in ['3','7','3']){
     final f=find.descendant(of:grid,matching:find.text(digit));
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält offenen Weg und nicht geprüften ersten Block',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.mentalStrategy,mode:TrainingMode.mentalStrategies,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.mentalStrategies,
       taskKey:'remediation:mentalStrategy:mental:+:347:26',prompt:'347 + 26 = ?',
       answer:373,maxAnswerValue:1000,hint:'Zerlege den zweiten Summanden.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.mentalStrategy,preferredMode:TrainingMode.mentalStrategies)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-mental-chunks'));expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.text('347 + 20 = ?')),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final control=find.byKey(const ValueKey('touch-mental-chunk-20'));
   if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,200,scrollable:list);
   await tester.ensureVisible(control);await tester.pumpAndSettle();expect(control.hitTestable(),findsOneWidget);
 });
 for(final wrongOrder in [true,false]){
   testWidgets('Mental actual ${wrongOrder?'wrong order':'wrong intermediate'} and independent subtraction',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedMental())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> chunk(int n)=>tap(find.byKey(ValueKey('touch-mental-chunk-$n')));
     Future<void> partial(int n)=>tap(find.byKey(ValueKey('touch-mental-step-$n')));
     Future<void> feedback(String text)async{
       final f=find.textContaining(text);
       if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150,scrollable:list);
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     }
     Future<void> finalAnswer(int n)async{
       for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));
       await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     expect(find.text('347 + 26 = ?'),findsOneWidget);
     if(wrongOrder){await chunk(6);await feedback('größten noch offenen Stellenwertblock');}
     await chunk(20);
     expect(find.text('347 + 20 = ?'),findsOneWidget);
     if(!wrongOrder){await partial(369);await feedback('Der Block 20 stimmt. Prüfe die Zwischenrechnung');
       expect(find.textContaining('Du hast 369 gewählt.'),findsOneWidget);}
     await partial(367);await chunk(6);await finalAnswer(373);
     await chunk(30);await partial(452);await chunk(5);await finalAnswer(447);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==first.mode);
     expect(session.total,2);expect(session.correctFirstTry,1);
     final wrong=controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&e.taskKey.contains('process:')&&!e.correct);
     expect(wrong,isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
