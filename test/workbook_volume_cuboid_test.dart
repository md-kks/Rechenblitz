import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/volume_cuboid_given.dart';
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
import 'package:rechenblitz/widgets/workbook_volume_cuboid.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.volumeCubes,prompt:'Quader aus Einheitswürfeln: 3 lang, 2 breit, 4 hoch. Wie viele Würfel sind es?',answer:24,
 hint:'Eine Schicht hat Länge × Breite Würfel.',key:'volume:3:2:4',maxAnswerValue:300);
const next=CurriculumExercise(mode:TrainingMode.volumeCubes,prompt:'Quader aus Einheitswürfeln: 2 lang, 2 breit, 3 hoch. Wie viele Würfel sind es?',answer:12,
 hint:'Eine Schicht hat Länge × Breite Würfel.',key:'volume:2:2:3',maxAnswerValue:300);
class _FixedVolumes extends CurriculumExerciseGenerator{
 int count=0;
 @override
 CurriculumExercise generate({required TrainingMode mode,required GradeLevel gradeLevel,
 required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final task in [first,next])AssessmentTask(mode:task.mode,taskKey:task.key,
    prompt:task.prompt,answer:task.answer,maxAnswerValue:task.answer)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact cuboid dimensions and public capacity, no unit conversion conflation',(){
   for(final (l,w,h) in [(2,2,1),(3,2,4),(8,6,6)]){
     final given=VolumeCuboidGiven.fromTaskKey('volume:$l:$w:$h')!;
     expect([given.length,given.width,given.height],[l,w,h]);
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.volumeCubes,taskKey:'volume:$l:$w:$h',
       answer:l*w*h,maxValue:l*w*h)!;
     expect(plan.maxValue,300);expect(plan.dataValues,[l,w,h]);
   }
   expect(VolumeCuboidGiven.fromTaskKey('volume:l:2'),isNull);
 });
 testWidgets('320/200: own layers govern exact visible cube faces, open public outline',(tester)async{
   tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
   tester.platformDispatcher.textScaleFactorTestValue=2;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
   const given=VolumeCuboidGiven(8,6,5);
   for(final layers in [0,1,3,6]){
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:Padding(padding:const EdgeInsets.all(24),
       child:WorkbookVolumeCuboid(given:given,builtLayers:layers)))));
     final paint=find.byKey(const ValueKey('touch-volume-base-grid'));
     final painter=tester.widget<CustomPaint>(paint).painter as WorkbookVolumePainter;
     expect(painter.topCells,48);expect(painter.frontCells,8*layers);expect(painter.rightCells,6*layers);
     expect(painter.given.height,5);
     expect(tester.getRect(paint).right,lessThanOrEqualTo(320.001));
     expect(find.text('240'),findsNothing);expect(tester.takeException(),isNull);
   }
 });
 testWidgets('Requested reference has one layer and both calculations open',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
     LearningVisualAid(pattern:ErrorPattern.volume,taskKey:'volume:3:2:4',expected:24)))));
   final cuboid=tester.widget<WorkbookVolumeCuboid>(find.byType(WorkbookVolumeCuboid));
   expect(cuboid.builtLayers,1);
   expect(find.text('eine Schicht: 3 × 2 = ?'),findsOneWidget);
   expect(find.text('alle Schichten: ? × 4 = ?'),findsOneWidget);
   expect(find.text('24'),findsNothing);
 });
 testWidgets('Lerncheck klassische Wahl bewahrt offenen Quaderrahmen und Antwortgrenze',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookVolumeCuboid>(find.byType(WorkbookVolumeCuboid)).builtLayers,1);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookVolumeCuboid>(find.byKey(const ValueKey('workbook-given-volume-cuboid')));
   expect([visual.given.length,visual.given.width,visual.given.height],[3,2,4]);expect(visual.builtLayers,0);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,300);
   for(final d in ['2','4']){
     final digit=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(d));
     await tester.ensureVisible(digit);await tester.pumpAndSettle();expect(digit.hitTestable(),findsOneWidget);
     await tester.tap(digit);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf Quader behält echte Maße und offene Schicht',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.volume,mode:TrainingMode.volumeCubes,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.volumeCubes,
       taskKey:'remediation:volume:volume:3:2:4',prompt:'Quader: 3 lang, 2 breit, 4 hoch.',
       answer:24,maxAnswerValue:24,hint:'Denke in Schichten.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.volume,preferredMode:TrainingMode.volumeCubes)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-volume-layers'));
   expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.byType(WorkbookVolumeCuboid)),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final input=find.byKey(const ValueKey('touch-volume-layer-plus'));
   await tester.scrollUntilVisible(input,220,scrollable:list);await tester.pumpAndSettle();
   expect(input.hitTestable(),findsOneWidget);
   final visual=tester.widget<WorkbookVolumeCuboid>(find.byType(WorkbookVolumeCuboid).last);
   expect([visual.given.length,visual.given.width,visual.given.height],[3,2,4]);expect(visual.builtLayers,1);
   expect(tester.takeException(),isNull);
 });
 for(final (layers,number,message) in [(1,24,'nicht die vorgegebene Höhe'),(4,6,'einer einzelnen Schicht')]){
   testWidgets('Volumen $layers / $number: echte Fehlerhilfe, eigene Korrektur und unabhängige Folgeübung',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedVolumes())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f,{double direction=200})async{
       if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,direction,scrollable:list);
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     final plus=find.byKey(const ValueKey('touch-volume-layer-plus'));
     Future<void> build(int desired)async{
       // Locate the actual native layer controls from list top, also after
       // a long help panel has shifted the touch card below the viewport.
       tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
       if(plus.evaluate().isEmpty)await tester.scrollUntilVisible(plus,200,scrollable:list);
       final status=find.byKey(const ValueKey('touch-volume-layer-count'));
       var current=int.parse(tester.widget<Text>(status).data!.split(' ').first);
       while(current<desired){await tap(plus);current++;}
       expect(tester.widget<Text>(status).data,startsWith('$desired '));
     }
     Future<void> answer(int n)async{
       final grid=find.byKey(const ValueKey('number-pad-grid'));
       for(final digit in '$n'.split(''))await tap(find.descendant(of:grid,matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));
     }
     await build(layers);await answer(number);
     // Feedback sits above the touch card in a lazy list. Read the actual
     // visible message, not an offscreen widget or a private controller field.
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();
     expect(feedback.hitTestable(),findsOneWidget);
     await answer(number);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-volume-layers'));expect(aid,findsOneWidget);
     final model=tester.widget<WorkbookVolumeCuboid>(find.descendant(of:aid,matching:find.byType(WorkbookVolumeCuboid)));
     expect(model.builtLayers,1);
     expect(find.descendant(of:aid,matching:find.text('24')),findsNothing);
     await build(4);await answer(24);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await build(3);await answer(12);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
