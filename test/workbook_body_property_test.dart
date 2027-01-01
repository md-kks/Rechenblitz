import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/body_property_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_body_property.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.geometryBodies,prompt:'Wie viele Ecken hat ein Würfel?',answer:8,hint:'Zähle systematisch.',key:'body:Würfel:Ecken',maxAnswerValue:20);
const next=CurriculumExercise(mode:TrainingMode.geometryBodies,prompt:'Wie viele Ecken hat eine Kugel?',answer:0,hint:'Zähle systematisch.',key:'body:Kugel:Ecken',maxAnswerValue:20);
class _FixedBodies extends CurriculumExerciseGenerator{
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
 prompt:task.prompt,answer:task.answer,maxAnswerValue:20)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('All 18 canonical properties, no cube-net or volume conflation',(){
   for(final entry in BodyPropertyGiven.counts.entries){
     for(var i=0;i<3;i++){
       final property=BodyPropertyGiven.properties[i];
       final given=BodyPropertyGiven.fromTaskKey('body:${entry.key}:$property')!;
       expect(given.count,entry.value[i]);
       final size=const Size(250,190);
       final points=property=='Flächen'?WorkbookBodyGeometry.faceCenters(given.body,size)
         :property=='Ecken'?WorkbookBodyGeometry.cornerPoints(given.body,size)
         :WorkbookBodyGeometry.edgeTargets(given.body,size);
       expect(points.length,given.count);expect(points.toSet().length,given.count);
     }
   }
   expect(BodyPropertyGiven.fromTaskKey('body:cube-net:faces'),isNull);
   expect(BodyPropertyGiven.fromTaskKey('volume:3:2:4'),isNull);
   expect(BodyPropertyGiven('Kugel','Ecken').prompt,'Wie viele Ecken hat eine Kugel?');
   expect(BodyPropertyGiven('Pyramide','Flächen').prompt,'Wie viele Flächen hat eine Pyramide?');
   expect(BodyPropertyGiven('Würfel','Ecken').markedLabel(1),'1 Ecke markiert');
   expect(BodyPropertyGiven('Würfel','Ecken').markedLabel(2),'2 Ecken markiert');
   expect(BodyPropertyGiven('Zylinder','Kanten').markedLabel(1),'1 Kante markiert');
   expect(BodyPropertyGiven('Kegel','Flächen').markedLabel(1),'1 Fläche markiert');
   for(final name in ['Würfel','Quader']){
     final corners=WorkbookBodyGeometry.cornerPoints(name,const Size(250,190));
     final width=(corners[1]-corners[0]).distance,height=(corners[3]-corners[0]).distance;
     if(name=='Würfel')expect(width,closeTo(height,.001));else expect((width-height).abs(),greaterThan(1));
   }
   final quader=WorkbookBodyFaceGeometry.forBody('Quader',const Size(250,190));
   final sizes=quader.map((f)=>f.path.getBounds().size).toList();
   expect(sizes,hasLength(6));
   for(final (index,width,height) in [(0,52.0,38.0),(2,52.0,26.0),(4,38.0,26.0)]){
     for(final i in [index,index+1]){
       expect(sizes[i].width,closeTo(width,.001));
       expect(sizes[i].height,closeTo(height,.001));
     }
   }
 });
 for(final key in ['body:Würfel:Kanten','body:Quader:Flächen','body:Kugel:Flächen','body:Kegel:Flächen','body:Pyramide:Ecken']){
   testWidgets('320/200 distinct, reachable targets $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=BodyPropertyGiven.fromTaskKey(key)!;final selected=<int>[];
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       Padding(padding:const EdgeInsets.all(24),child:WorkbookBodyProperty(given:given,interactive:true,onToggle:selected.add))))));
     final rects=<Rect>[];
     for(var i=0;i<given.count;i++){
       final target=find.byKey(ValueKey('touch-body-feature-$i'));
       await tester.ensureVisible(target);await tester.pumpAndSettle();
       final box=tester.getRect(target);expect(box.right,lessThanOrEqualTo(320.001));
       for(final earlier in rects)expect(box.overlaps(earlier),isFalse);
       rects.add(box);
       expect(target.hitTestable(),findsOneWidget);await tester.tap(target);await tester.pumpAndSettle();
     }
     expect(selected,List<int>.generate(given.count,(i)=>i));
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck klassische Wahl bewahrt Körper und unabhängige Antwort',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final model=tester.widget<WorkbookBodyProperty>(find.byKey(const ValueKey('workbook-given-body-property')));
   expect([model.given.body,model.given.property],['Würfel','Ecken']);expect(model.interactive,isFalse);expect(model.selected,isEmpty);
   final digit=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text('8'));
   if(digit.evaluate().isEmpty)await tester.scrollUntilVisible(digit,200,scrollable:list);
   await tester.ensureVisible(digit);await tester.pumpAndSettle();expect(digit.hitTestable(),findsOneWidget);await tester.tap(digit);await tester.pumpAndSettle();
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält unmarkiertes Körpermodell',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.spatialReasoning,mode:TrainingMode.geometryBodies,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.geometryBodies,
       taskKey:'remediation:spatialReasoning:body:Würfel:Ecken',prompt:'Wie viele Ecken hat ein Würfel?',
       answer:8,maxAnswerValue:20,hint:'Zähle systematisch.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.spatialReasoning,preferredMode:TrainingMode.geometryBodies)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('body-aid:Würfel:Ecken'));expect(aid,findsOneWidget);
   expect(tester.widget<WorkbookBodyProperty>(find.descendant(of:aid,matching:find.byType(WorkbookBodyProperty))).selected,isEmpty);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final control=find.byKey(const ValueKey('touch-body-feature-0'));
   if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,200,scrollable:list);
   await tester.ensureVisible(control);await tester.pumpAndSettle();expect(control.hitTestable(),findsOneWidget);
 });
 for(final (none,message) in [(true,'Prüfe deine Behauptung'),(false,'erst einen Teil')]){
   testWidgets('Körper $none: echtes Missverständnis, offene Hilfe und unabhängige Kugel',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedBodies())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> mark(int i)=>tap(find.byKey(ValueKey('touch-body-feature-$i')));
     final submit=find.byKey(const ValueKey('touch-body-submit'));
     if(none)await tap(find.byKey(const ValueKey('touch-body-none')));else {
       await mark(0);
       expect(find.text('1 Ecke markiert'),findsOneWidget);
     }
     await tap(submit);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
     await tap(submit);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('body-aid:Würfel:Ecken'));expect(aid,findsOneWidget);
     final model=tester.widget<WorkbookBodyProperty>(find.descendant(of:aid,matching:find.byType(WorkbookBodyProperty)));
     expect(model.selected,isEmpty);expect(model.interactive,isFalse);
     for(var i=none?0:1;i<8;i++)await mark(i);
     await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await tap(find.byKey(const ValueKey('touch-body-none')));await tap(submit);
     await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==first.mode);
     expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
     final independent=controller.microObservations.where((e)=>e.taskKey==next.key&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
