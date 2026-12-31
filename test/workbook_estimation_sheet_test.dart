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

const first=CurriculumExercise(mode:TrainingMode.estimation,prompt:'Welcher Überschlag passt am besten zu 147 + 262?',
 answer:1,hint:'Runde beide Zahlen zuerst sinnvoll.',key:'estimate:147:262:100',choices:['300','400','500','600']);
const next=CurriculumExercise(mode:TrainingMode.estimation,prompt:'Welcher Überschlag passt zu 650 + 245?',
 answer:2,hint:'Runde beide Zahlen zuerst sinnvoll.',key:'estimate:650:245:100',choices:['700','800','900','1.000']);
class _FixedEstimates extends CurriculumExerciseGenerator{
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
 test('Exact public addends/place in generators and legacy prompts, not rounded sum',(){
   final gen=CurriculumExerciseGenerator();
   for(var i=0;i<60;i++){
     final task=gen.generate(mode:TrainingMode.estimation,gradeLevel:GradeLevel.fourth,maxValue:10000,
       targetCompetency:MicroCompetencyId.estimation);
     final given=EstimationGiven.fromTaskKey(task.key)!;
     expect(task.prompt,given.prompt);expect(task.prompt,contains(given.placeLabel));
     expect(task.choices![task.answer],EstimationGiven.format(given.rounded(given.a)+given.rounded(given.b)));
   }
   expect(EstimationGiven.fromTaskKey('process:plausibility:147:262:400:100'),isNull);
   expect(EstimationGiven.openPrompt(first.key,first.prompt),contains('Hunderter'));
 });
 for(final key in ['estimate:147:262:100','estimate:650:245:100','estimate:452340:329610:1000']){
   testWidgets('320/200 two proportional source lines and open addition $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=EstimationGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:Padding(
       padding:const EdgeInsets.all(20),child:WorkbookEstimationSheet(given:given))))));
     for(final (id,value) in [('a',given.a),('b',given.b)]){
       final marker=find.byKey(ValueKey('workbook-estimation-marker-$id'));
       await tester.ensureVisible(marker);await tester.pumpAndSettle();
       final painter=tester.widget<CustomPaint>(marker).painter as WorkbookRoundingPainter;
       final rect=tester.getRect(marker);
       expect(painter.given.number,value);expect(painter.given.place,given.place);
       expect((painter.markerX(rect.width)-painter.position(rect.width,0))/(painter.position(rect.width,1)-painter.position(rect.width,0)),closeTo(painter.given.fraction,.000001));
       expect(rect.right,lessThanOrEqualTo(320.001));expect(rect.bottom,lessThanOrEqualTo(640.001));
       final rounded=find.byKey(ValueKey('workbook-estimation-rounded-$id'));
       expect(tester.widget<Text>(rounded).data,'Gerundet: ?');
     }
     final result=find.byKey(const ValueKey('workbook-estimation-open-sum'));
     await tester.ensureVisible(result);await tester.pumpAndSettle();
     expect(tester.widget<Text>(result).data,'? + ? = ?');expect(tester.getRect(result).bottom,lessThanOrEqualTo(640.001));
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Standalone aid keeps both givens and both rounded choices open',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
     LearningVisualAid(pattern:ErrorPattern.estimation,taskKey:'estimate:147:262:100',expected:1)))));
   expect(find.byType(WorkbookEstimationSheet),findsOneWidget);expect(find.text('Gerundet: ?'),findsNWidgets(2));
   expect(find.text('? + ? = ?'),findsOneWidget);
 });
 testWidgets('Lerncheck klassische Wahl zeigt dieselben ungerundeten Summanden',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final initial=tester.widget<WorkbookEstimationSheet>(find.byType(WorkbookEstimationSheet)).given;
   expect([initial.a,initial.b],[147,262]);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final actual=tester.widget<WorkbookEstimationSheet>(find.byKey(const ValueKey('workbook-given-estimation'))).given;
   expect([actual.a,actual.b],[initial.red,initial.blue]);expect(actual.place,initial.place);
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
       taskKey:'remediation:estimation:estimate:147:262:100',prompt:'Welcher Überschlag passt zu 147 + 262?',
       answer:1,maxAnswerValue:20,hint:'Runde beide Summanden.',choices:['300','400','500','600'])],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.estimation,preferredMode:TrainingMode.estimation)));
   await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('help-estimation-anchors'));
   expect(help,findsOneWidget);
   expect(find.descendant(of:help,matching:find.byType(WorkbookEstimationSheet)),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final bag=find.byType(WorkbookEstimationSheet);
   await tester.scrollUntilVisible(bag,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<WorkbookEstimationSheet>(bag).given.a,147);
   expect(tester.widget<WorkbookEstimationSheet>(bag).given.b,262);
   expect(tester.takeException(),isNull);
 });
 for(final (roundA,roundB,choice,message) in [
   (200,300,1,'Beim ersten Summanden'),
   (100,200,1,'Beim zweiten Summanden'),
   (100,300,2,'beiden Rundungswerte stimmen'),
 ]){
   testWidgets('Überschlag $roundA/$roundB/$choice: tatsächlicher Fehler, offene Hilfe und unabhängiger Transfer',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedEstimates())));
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
     final aid=find.byKey(const ValueKey('help-estimation-anchors'));expect(aid,findsOneWidget);
     expect(find.descendant(of:aid,matching:find.byType(WorkbookEstimationSheet)),findsNothing);
     expect(find.descendant(of:aid,matching:find.text('? + ? = ?')),findsOneWidget);
     await answer(100,300,1);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(700,200,2);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
