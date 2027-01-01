import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/estimation_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_estimation_sheet.dart';
import 'package:rechenblitz/widgets/workbook_rounding_line.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.estimation,prompt:'462 + 337 soll 1200 ergeben. Ist das plausibel?',
 answer:1,hint:'Runde beide Zahlen grob.',key:'process:plausibility:462:337:1200:100',choices:['plausibel','nicht plausibel']);
const next=CurriculumExercise(mode:TrainingMode.estimation,prompt:'147 + 262 soll 409 ergeben. Ist das plausibel?',
 answer:0,hint:'Runde beide Zahlen grob.',key:'process:plausibility:147:262:409:100',choices:['plausibel','nicht plausibel']);
class _FixedPlausibility extends CurriculumExerciseGenerator{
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
 prompt:task.prompt,answer:task.answer,maxAnswerValue:20,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact proposal source and explicit rounding place, unchanged judgment',(){
   final gen=CurriculumExerciseGenerator();
   for(var i=0;i<60;i++){
     final task=gen.generate(mode:TrainingMode.estimation,gradeLevel:GradeLevel.fourth,maxValue:10000,
       targetCompetency:MicroCompetencyId.plausibilityCheck);
     final given=PlausibilityGiven.fromTaskKey(task.key)!;
     expect(task.prompt,given.prompt);expect(task.prompt,contains(given.summands.placeLabel));
     expect(task.choices![task.answer],given.candidate==given.summands.a+given.summands.b?'plausibel':'nicht plausibel');
   }
   expect(PlausibilityGiven.fromTaskKey('estimate:147:262:100'),isNull);
   expect(EstimationGiven.openPrompt(first.key,first.prompt),contains('Hunderter'));
 });
 for(final key in ['process:plausibility:462:337:1200:100','process:plausibility:452340:329610:800000:1000']){
   testWidgets('320/200 two proportional source lines and open reference $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=PlausibilityGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.estimation,taskKey:key,expected:1)))));
     final sheet=tester.widget<WorkbookEstimationSheet>(find.byType(WorkbookEstimationSheet));
     expect(sheet.selectedA,isNull);expect(sheet.selectedB,isNull);expect(sheet.proposal,given.candidate);
     for(final (id,value) in [('a',given.summands.a),('b',given.summands.b)]){
       final marker=find.byKey(ValueKey('workbook-estimation-marker-$id'));
       await tester.ensureVisible(marker);await tester.pumpAndSettle();
       final painter=tester.widget<CustomPaint>(marker).painter as WorkbookRoundingPainter;
       final rect=tester.getRect(marker);
       expect(painter.given.number,value);expect(painter.given.place,given.summands.place);
       expect((painter.markerX(rect.width)-painter.position(rect.width,0))/(painter.position(rect.width,1)-painter.position(rect.width,0)),closeTo(painter.given.fraction,.000001));
       expect(rect.right,lessThanOrEqualTo(320.001));expect(rect.bottom,lessThanOrEqualTo(640.001));
     }
     expect(find.text('Gerundet: ?'),findsNWidgets(2));expect(find.text('? + ? = ?'),findsOneWidget);
     final proposal=find.byKey(const ValueKey('workbook-plausibility-proposal'));
     await tester.ensureVisible(proposal);await tester.pumpAndSettle();
     expect(tester.getRect(proposal).bottom,lessThanOrEqualTo(640.001));
     expect(find.text('Überschlag: 500 + 300 ≈ 800'),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck klassische Wahl zeigt dieselben ungerundeten Summanden',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final initial=tester.widget<WorkbookEstimationSheet>(find.byType(WorkbookEstimationSheet)).given;
   expect([initial.a,initial.b],[462,337]);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final actual=tester.widget<WorkbookEstimationSheet>(find.byKey(const ValueKey('workbook-given-estimation'))).given;
   expect([actual.a,actual.b],[initial.a,initial.b]);expect(actual.place,initial.place);
   expect(tester.widget<WorkbookEstimationSheet>(find.byKey(const ValueKey('workbook-given-estimation'))).proposal,1200);
   expect(find.byType(LearningVisualAid),findsNothing);
   final choice=find.byKey(const ValueKey('assessment-choice-1'));
   await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
   expect(choice.hitTestable(),findsOneWidget);await tester.tap(choice);await tester.pumpAndSettle();
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält beide Summanden und offene Hilfe',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.estimation,mode:TrainingMode.estimation,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.estimation,
       taskKey:'remediation:estimation:process:plausibility:462:337:1200:100',prompt:'462 + 337 soll 1200 ergeben.',
       answer:1,maxAnswerValue:20,hint:'Runde beide Summanden.',choices:['plausibel','nicht plausibel'])],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.estimation,preferredMode:TrainingMode.estimation)));
   await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('help-plausibility-open'));
   expect(help,findsOneWidget);
   expect(find.descendant(of:help,matching:find.byType(WorkbookEstimationSheet)),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final bag=find.byType(WorkbookEstimationSheet);
   await tester.scrollUntilVisible(bag,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<WorkbookEstimationSheet>(bag).given.a,462);
   expect(tester.widget<WorkbookEstimationSheet>(bag).given.b,337);
   expect(find.byKey(const ValueKey('touch-estimate-reference-checked')),findsNothing);
   expect(find.byKey(const ValueKey('touch-estimate-a-500')),findsOneWidget);
   expect(tester.takeException(),isNull);
 });
 for(final (roundA,roundB,choice,message) in [
   (400,300,1,'erster Rundungswert passt noch nicht'),
   (500,300,0,'Vorschlag akzeptiert'),
 ]){
   testWidgets('Überschlag $roundA/$roundB/$choice: tatsächlicher Fehler, offene Hilfe und unabhängiger Transfer',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedPlausibility())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int a,int b,int result)async{
       await tap(find.byKey(ValueKey('touch-estimate-a-$a')));
       await tap(find.byKey(ValueKey('touch-estimate-b-$b')));
       final input=find.byKey(ValueKey('touch-estimate-result-$result'));
       await tap(input);
     }
     expect(find.text(first.prompt),findsNothing);
     await answer(roundA,roundB,choice);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
     await answer(roundA,roundB,choice);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-plausibility-open'));expect(aid,findsOneWidget);
     expect(find.descendant(of:aid,matching:find.byType(WorkbookEstimationSheet)),findsNothing);
     expect(find.descendant(of:aid,matching:find.text('? + ? = ?')),findsOneWidget);
     await answer(500,300,1);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(100,300,0);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
