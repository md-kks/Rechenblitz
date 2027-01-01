import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/multiplicative_parts_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_multiplicative_path.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.multiply,prompt:'47 × 6 = ?',answer:282,hint:'Berechne die Teilprodukte.',key:'multiply:47:6',maxAnswerValue:1000);
const next=CurriculumExercise(mode:TrainingMode.divide,prompt:'84 ÷ 3 = ?',answer:28,hint:'Berechne die Teilquotienten.',key:'divide:84:3',maxAnswerValue:1000);
class _FixedParts extends CurriculumExerciseGenerator{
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
 test('Exact direct product/quotient families and place-shift base',(){
   final m=MultiplicativePartsGiven.fromTaskKey('multiply:6:47')!;
   expect([m.source,m.factor],[47,6]);expect(m.chunks,[40,7]);
   final d=MultiplicativePartsGiven.fromTaskKey('divide:84:3')!;
   expect([d.source,d.factor],[84,3]);expect(d.chunks,[60,24]);
   expect(MultiplicativePartsGiven.fromTaskKey('multiply:300:3')!.base,3);
   expect(MultiplicativePartsGiven.fromTaskKey('divide:360:6')!.base,36);
   expect(MultiplicativePartsGiven.fromTaskKey('written:multiply:47:6'),isNull);
 });
 for(final key in ['multiply:47:6','divide:84:3','multiply:300:3','divide:360:6','multiply:123456:7']){
   testWidgets('320/200 all exact blocks and open part results $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=MultiplicativePartsGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.mentalStrategy,taskKey:key,expected:0,
         methodKey:given.divide?'division:placeValueChunks':'multiplication:placeValueChunks')))));
     final path=tester.widget<WorkbookMultiplicativePath>(find.byType(WorkbookMultiplicativePath));
     expect(path.results,isEmpty);expect(path.chosen,isEmpty);expect(path.showChunks,isTrue);
     for(var i=0;i<given.chunks.length;i++){
       final tile=find.byKey(ValueKey('workbook-part-line-$i'));
       await tester.ensureVisible(tile);await tester.pumpAndSettle();
       expect(find.descendant(of:tile,matching:find.text('${given.placeShift?given.base:given.chunks[i]} ${given.op} ${given.factor} = ?')),findsOneWidget);
       final rect=tester.getRect(tile);expect(rect.right,lessThanOrEqualTo(320.001));expect(rect.bottom,lessThanOrEqualTo(640.001));
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Direct division aid without a named method keeps the exact open ledger',(tester)async{
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
     const LearningVisualAid(pattern:ErrorPattern.divisionFact,taskKey:'divide:84:3',expected:28)))));
   final path=tester.widget<WorkbookMultiplicativePath>(find.byType(WorkbookMultiplicativePath));
   expect(path.showChunks,isTrue);expect(path.results,isEmpty);
   expect(find.text('60 ÷ 3 = ?'),findsOneWidget);
   expect(find.text('24 ÷ 3 = ?'),findsOneWidget);
   expect(find.text('28'),findsNothing);
 });
 testWidgets('Actual targeted first product probe still requires its untested placement',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
     mode:TrainingMode.multiply,targetTasks:1,targetCompetency:MicroCompetencyId.largeMultiplicationPartialProducts,exerciseGenerator:_FixedParts())));
   await tester.pumpAndSettle();
   final checkpoint=find.widgetWithText(FilledButton,'240');
   final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
   if(checkpoint.evaluate().isEmpty)await tester.scrollUntilVisible(checkpoint,200,scrollable:list);
   await tester.ensureVisible(checkpoint);await tester.pumpAndSettle();expect(checkpoint.hitTestable(),findsOneWidget);
   await tester.tap(checkpoint);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
   final placement=find.byKey(const ValueKey('touch-mental-product-place-10'));
   if(placement.evaluate().isEmpty)await tester.scrollUntilVisible(placement,200,scrollable:list);
   expect(placement.hitTestable(),findsOneWidget);
   final path=tester.widget<WorkbookMultiplicativePath>(find.descendant(of:find.byKey(const ValueKey('touch-mental-path')),matching:find.byType(WorkbookMultiplicativePath)));
   expect(path.chosen,[40]);expect(path.pendingResult,240);expect(path.results,isEmpty);
   expect(find.text('Zu welcher Stelle gehört der Ausgangsblock 40?'),findsOneWidget);
   expect(find.text('40 × 6 = 240'),findsOneWidget);
   expect(find.textContaining('Wo beginnt dieses Teilprodukt'),findsNothing);
   await tester.tap(placement);await tester.pumpAndSettle();
   expect(tester.widget<WorkbookMultiplicativePath>(find.descendant(of:find.byKey(const ValueKey('touch-mental-path')),matching:find.byType(WorkbookMultiplicativePath))).results,[240]);
 });
 testWidgets('Lerncheck klassische Wahl bewahrt offene Teilprodukte',(tester)async{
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
   final model=tester.widget<WorkbookMultiplicativePath>(find.byKey(const ValueKey('workbook-given-multiplicative-parts')));
   expect(model.given.source,47);expect(model.given.factor,6);expect(model.results,isEmpty);expect(model.showChunks,isFalse);
   final grid=find.byKey(const ValueKey('number-pad-grid'));
   for(final digit in ['2','8','2']){
     final f=find.descendant(of:grid,matching:find.text(digit));
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält offene Teilprodukte und nicht geprüften ersten Block',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.mentalStrategy,mode:TrainingMode.multiply,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.multiply,
       taskKey:'remediation:mentalStrategy:multiply:47:6',prompt:'47 × 6 = ?',
       answer:282,maxAnswerValue:1000,hint:'Berechne die Teilprodukte.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.mentalStrategy,preferredMode:TrainingMode.multiply)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-place-value-multiplication'));expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.text('40 × 6 = ?')),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final control=find.byKey(const ValueKey('touch-mental-chunk-40'));
   if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,200,scrollable:list);
   await tester.ensureVisible(control);await tester.pumpAndSettle();expect(control.hitTestable(),findsOneWidget);
 });
 for(final wrongPartial in [true,false]){
   testWidgets('Actual ${wrongPartial?'partial product error':'placement error'} and independent division',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:TrainingMode.mixed,targetTasks:2,exerciseGenerator:_FixedParts())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> key(String k)=>tap(find.byKey(ValueKey(k)));
     Future<void> feedback(String text)async{
       final f=find.textContaining(text);if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150,scrollable:list);
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     }
     Future<void> answer(int n)async{
       for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
       await key('number-pad-submit');await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     await key('touch-mental-chunk-40');
     if(wrongPartial){await key('touch-mental-step-244');await feedback('Du hast 244 gewählt');}
     await key('touch-mental-step-240');
     if(!wrongPartial){await key('touch-mental-product-place-1');await feedback('Das Teilprodukt stimmt. Du hast');}
     await key('touch-mental-product-place-10');
     await key('touch-mental-chunk-7');await key('touch-mental-step-42');await key('touch-mental-product-place-1');
     await answer(282);
     await key('touch-mental-chunk-60');await key('touch-mental-step-20');await key('touch-mental-remainder-24');
     await key('touch-mental-chunk-24');await key('touch-mental-step-8');await key('touch-mental-remainder-0');
     await answer(28);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.mixed);
     expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&e.taskKey.contains('process:')&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
