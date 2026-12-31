import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/double_half_given.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_double_half.dart';
import 'package:shared_preferences/shared_preferences.dart';

const doubleTask=StructuredExercise(mode:TrainingMode.doublesHalves,prompt:'Was ist das Doppelte von 4?',answer:8,hint:'Doppelt bedeutet zweimal gleich viel.',key:'double:4');
const halfTask=StructuredExercise(mode:TrainingMode.doublesHalves,prompt:'Was ist die Hälfte von 8?',answer:4,hint:'Verteile das Ganze gleichmäßig.',key:'half:8');
class _FixedPairs extends StructuredExerciseGenerator{
 _FixedPairs(this.first,this.next);
 final StructuredExercise first,next;
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,
 Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final task in [doubleTask,halfTask])AssessmentTask(mode:task.mode,taskKey:task.key,
    prompt:task.prompt,answer:task.answer,maxAnswerValue:20)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact public sources, zero and large classic variants',(){
   for(final (key,n,doubling,touch) in [('double:0',0,true,false),('half:0',0,false,false),
     ('double:4',4,true,true),('half:8',8,false,true),('double:53',53,true,false),('half:100',100,false,false)]){
     final given=DoubleHalfGiven.fromTaskKey(key)!;expect(given.source,n);expect(given.doubling,doubling);
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.doublesHalves,taskKey:key,answer:doubling?n*2:n~/2,maxValue:200);
     expect(plan!=null,touch);
   }
   expect(DoubleHalfGiven.fromTaskKey('half:7'),isNull);
 });
 for(final key in ['double:4','half:8','double:53','half:0']){
   testWidgets('320/200 offene Mengen ohne Zielprodukt $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=DoubleHalfGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.numberBond,taskKey:key,expected:given.doubling?given.source*2:given.source~/2)))));
     final model=tester.widget<WorkbookDoubleHalf>(find.byType(WorkbookDoubleHalf));
     expect(model.counts,isNull);
     final single=given.source<=24?given.source:given.source%10;
     for(var i=0;i<single;i++){
       final dot=find.byKey(ValueKey('workbook-pair-source-dot-$i'));
       await tester.ensureVisible(dot);await tester.pumpAndSettle();
       final rect=tester.getRect(dot);expect(rect.right,lessThanOrEqualTo(320.001));
     }
     expect(find.byKey(ValueKey('workbook-pair-source-dot-$single')),findsNothing);
     if(given.source>24)expect(find.text('${given.source~/10} × 10'),findsOneWidget);
     expect(find.text('Teil 1: ?'),findsOneWidget);expect(find.text('Teil 2: ?'),findsOneWidget);
     expect(find.byKey(const ValueKey('workbook-pair-part-0-dot-0')),findsNothing);
     final end=find.text(given.doubling?'Teil 1 + Teil 2 = ?':'Teil 1 = Teil 2 = ?');
     await tester.ensureVisible(end);await tester.pumpAndSettle();expect(tester.getRect(end).bottom,lessThanOrEqualTo(640.001));
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck Fallback behält offene Verdopplung',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookDoubleHalf>(find.byType(WorkbookDoubleHalf)).counts,[0,0]);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookDoubleHalf>(find.byKey(const ValueKey('workbook-given-double-half')));
   expect(visual.given.source,4);expect(visual.counts,isNull);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,20);
   expect(find.text('Teil 1: 4'),findsNothing);
   final grid=find.byKey(const ValueKey('number-pad-grid'));
   for(final digit in '8'.split('')){
     final key=find.descendant(of:grid,matching:find.text(digit));
     await tester.ensureVisible(key);await tester.pumpAndSettle();expect(key.hitTestable(),findsOneWidget);
     await tester.tap(key);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält Ganzes und offene Teile',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;
   controller.numberRange=NumberRangeLevel.twenty;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.numberBond,mode:TrainingMode.doublesHalves,
     gradeLevel:GradeLevel.second,numberRange:NumberRangeLevel.twenty,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.doublesHalves,
       taskKey:'remediation:numberBond:half:8',prompt:'Was ist die Hälfte von 8?',
       answer:4,maxAnswerValue:20,hint:'Verteile das Ganze.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.numberBond,preferredMode:TrainingMode.doublesHalves)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-double-half-groups'));
   expect(aid,findsOneWidget);
   expect(tester.widget<WorkbookDoubleHalf>(find.descendant(of:aid,matching:find.byType(WorkbookDoubleHalf))).counts,isNull);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final input=find.byKey(const ValueKey('touch-sharing-group-0-add'));
   await tester.scrollUntilVisible(input,200,scrollable:list);await tester.pumpAndSettle();
   expect(input.hitTestable(),findsOneWidget);
 });
 for(final (first,next,wrong,message) in [
   (doubleTask,halfTask,[3,5],'Gruppen sind unterschiedlich groß'),
   (halfTask,doubleTask,[3,3],'noch nicht alle gegebenen Punkte sind verteilt'),
 ]){
   testWidgets('Paar ${first.key}: eigener Aufbau, spezifische Hilfe, Korrektur und unabhängige Folgeübung',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;
     controller.numberRange=NumberRangeLevel.twenty;
     await tester.pumpWidget(MaterialApp(home:StructuredTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedPairs(first,next))));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('structured-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){
         tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
         if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
       }
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     String prefix(StructuredExercise task)=>task.key.startsWith('double:')?'touch-equal-group':'touch-sharing-group';
     Finder submit(StructuredExercise task)=>find.byKey(ValueKey(task.key.startsWith('double:')
       ?'touch-equal-groups-submit':'touch-sharing-submit'));
     Future<void> adjust(StructuredExercise task,List<int> current,List<int> target)async{
       // Remove first to free real points before adding in the other half.
       for(var i=0;i<2;i++)for(var n=current[i];n>target[i];n--)
         await tap(find.byKey(ValueKey('${prefix(task)}-$i-remove')));
       for(var i=0;i<2;i++)for(var n=current[i];n<target[i];n++)
         await tap(find.byKey(ValueKey('${prefix(task)}-$i-add')));
     }
     await adjust(first,[0,0],wrong);await tap(submit(first));
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
     await tap(submit(first));await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-double-half-groups'));expect(aid,findsOneWidget);
     expect(tester.widget<WorkbookDoubleHalf>(find.descendant(of:aid,matching:find.byType(WorkbookDoubleHalf))).counts,isNull);
     expect(find.descendant(of:aid,matching:find.byKey(const ValueKey('workbook-pair-part-0-dot-0'))),findsNothing);
     await adjust(first,wrong,[4,4]);await tap(submit(first));
     await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await adjust(next,[0,0],[4,4]);await tap(submit(next));
     await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
