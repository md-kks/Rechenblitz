import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/rounding_given.dart';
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
import 'package:rechenblitz/widgets/workbook_rounding_line.dart';
import 'package:shared_preferences/shared_preferences.dart';

const below=CurriculumExercise(mode:TrainingMode.rounding,prompt:'Runde 347 auf Hunderter.',answer:300,hint:'Vergleiche die Rundungsstelle.',key:'round:347:100',maxAnswerValue:1000);
const tie=CurriculumExercise(mode:TrainingMode.rounding,prompt:'Runde 350 auf Hunderter.',answer:400,hint:'Vergleiche die Rundungsstelle.',key:'round:350:100',maxAnswerValue:1000);
const next=CurriculumExercise(mode:TrainingMode.rounding,prompt:'Runde 6 500 auf Tausender.',answer:7000,hint:'Vergleiche die Rundungsstelle.',key:'round:6500:1000',maxAnswerValue:10000);
class _FixedRounding extends CurriculumExerciseGenerator{
 _FixedRounding(this.first);
 final CurriculumExercise first;
 int count=0;
 @override
 CurriculumExercise generate({required TrainingMode mode,required GradeLevel gradeLevel,
 required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final task in [below,next])AssessmentTask(mode:task.mode,taskKey:task.key,
    prompt:task.prompt,answer:task.answer,maxAnswerValue:task.maxAnswerValue!)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Adjacent decimal anchors, exact multiples, midpoint and large range',(){
   for(final (n,place,lo,hi,mid,fraction,answer) in [
     (347,100,300,400,350,.47,300),(350,100,300,400,350,.5,400),
     (400,100,400,500,450,0.0,400),(0,10,0,10,5,0.0,0),
     (999999,100000,900000,1000000,950000,.99999,1000000),
   ]){
     final given=RoundingGiven.fromTaskKey('round:$n:$place')!;
     expect([given.lower,given.upper,given.midpoint],[lo,hi,mid]);expect(given.fraction,closeTo(fraction,.000001));
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.rounding,taskKey:'round:$n:$place',
       answer:answer,maxValue:1000000)!;
     expect([plan.minValue,plan.startValue,plan.maxValue],[lo,n,hi]);expect(plan.expectedAnswer,answer);
   }
   expect(RoundingGiven.fromTaskKey('round:347:12'),isNull);
 });
 for(final (n,place) in [(347,100),(350,100),(400,100),(999999,100000)]){
   testWidgets('320/200 mathematically proportional source marker $n / $place',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=RoundingGiven(n,place);
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       Padding(padding:const EdgeInsets.all(24),child:WorkbookRoundingLine(given:given))))));
     final marker=find.byKey(const ValueKey('workbook-rounding-position'));
     final painter=tester.widget<CustomPaint>(marker).painter as WorkbookRoundingPainter;
     final rect=tester.getRect(marker),width=rect.width;
     expect(WorkbookRoundingPainter.tickCount,11);
     expect((painter.markerX(width)-painter.position(width,0))/(painter.position(width,1)-painter.position(width,0)),closeTo(given.fraction,.000001));
     final lo=find.byKey(const ValueKey('workbook-rounding-label-lower'));
     final hi=find.byKey(const ValueKey('workbook-rounding-label-upper'));
     final mid=find.byKey(const ValueKey('workbook-rounding-label-midpoint'));
     expect(find.text('${given.lower}'),findsOneWidget);expect(find.text('${given.upper}'),findsOneWidget);
     expect(find.text('Mitte ${given.midpoint}'),findsOneWidget);
     expect(tester.getRect(lo).overlaps(tester.getRect(hi)),isFalse);
     for(final f in [lo,hi,mid]){
       await tester.ensureVisible(f);await tester.pumpAndSettle();
       final box=tester.getRect(f);expect(box.right,lessThanOrEqualTo(320.001));expect(box.bottom,lessThanOrEqualTo(640.001));
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck klassische Wahl bewahrt neutrale Rundungsanker',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookRoundingLine>(find.byType(WorkbookRoundingLine)).given.number,347);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookRoundingLine>(find.byKey(const ValueKey('workbook-given-rounding')));
   expect([visual.given.lower,visual.given.upper,visual.given.midpoint],[300,400,350]);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,1000);
   for(final d in ['3','0','0']){
     final digit=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(d));
     await tester.ensureVisible(digit);await tester.pumpAndSettle();expect(digit.hitTestable(),findsOneWidget);
     await tester.tap(digit);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf Runden behält neutralen Zahlenstrahl',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.roundingPlace,mode:TrainingMode.rounding,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.rounding,
       taskKey:'remediation:roundingPlace:round:350:100',prompt:'Runde 350 auf Hunderter.',
       answer:400,maxAnswerValue:1000,hint:'Vergleiche die Mitte.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.roundingPlace,preferredMode:TrainingMode.rounding)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-rounding-anchors'));
   expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.byType(WorkbookRoundingLine)),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final input=find.byKey(const ValueKey('touch-rounding-position'));
   await tester.scrollUntilVisible(input,220,scrollable:list);await tester.pumpAndSettle();
   final painter=tester.widget<CustomPaint>(input).painter as WorkbookRoundingPainter;
   expect(painter.given.fraction,.5);expect(painter.given.midpoint,350);
   expect(tester.takeException(),isNull);
 });
 for(final (first,wrong,correct,message) in [(below,'upper','lower','Vergleiche den Abstand'),(tie,'lower','upper','genau auf der Mitte')]){
   testWidgets('Runden ${first.key}: echter Fehler, offene Hilfe und unabhängiger Transfer',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedRounding(first))));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> choose(String side)=>tap(find.byKey(ValueKey('touch-rounding-$side')));
     await choose(wrong);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
     await choose(wrong);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-rounding-anchors'));expect(aid,findsOneWidget);
     final visual=tester.widget<WorkbookRoundingLine>(find.descendant(of:aid,matching:find.byType(WorkbookRoundingLine)));
     expect(visual.given.number,first==below?347:350);
     expect(find.descendant(of:aid,matching:find.text('Das Ergebnis ist ${first.answer}.')),findsNothing);
     await choose(correct);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await choose('upper');await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
