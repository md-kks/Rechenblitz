import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/strategy_anchor_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_strategy_jump.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.mentalStrategies,prompt:'196 + 9. Welcher Rechenweg erreicht zuerst 200?',
 answer:0,hint:'Ergänze zur Zielzahl.',key:'process:strategy:Hunderter:196:9:200',
 choices:['196 + 4 + 5','196 + 3 + 6','196 + 5 + 4','196 + 9']);
const next=CurriculumExercise(mode:TrainingMode.mentalStrategies,prompt:'975 + 50. Welcher Rechenweg erreicht zuerst 1000?',
 answer:1,hint:'Ergänze zur Zielzahl.',key:'process:strategy:Tausender:975:50:1000',
 choices:['975 + 20 + 30','975 + 25 + 25','975 + 30 + 20','975 + 50']);
class _FixedStrategies extends CurriculumExerciseGenerator{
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
 test('Exact start, anchor, whole interval and zero-rest legacy ambiguity',(){
   final gen=CurriculumExerciseGenerator();
   for(var i=0;i<60;i++){
     final task=gen.generate(mode:TrainingMode.mentalStrategies,gradeLevel:GradeLevel.fourth,maxValue:10000,
       targetCompetency:MicroCompetencyId.strategyChoice);
     final given=StrategyAnchorGiven.fromTaskKey(task.key)!;
     expect(task.prompt,given.prompt);expect(task.prompt,contains('zweite Sprung darf 0 sein'));
     expect(task.choices![task.answer],'${given.start} + ${given.gap} + ${given.rest}');
   }
   final zero=StrategyAnchorGiven.fromTaskKey('process:strategy:Zehner:37:3:40')!;
   expect(zero.gap,3);expect(zero.rest,0);expect(zero.prompt,contains('zwei Sprünge'));
 });
 for(final key in ['process:strategy:Hunderter:196:9:200','process:strategy:Zehner:37:3:40','process:strategy:Tausender:999625:800:1000000']){
   testWidgets('320/200 mathematically proportional open jump $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=StrategyAnchorGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.mentalStrategy,taskKey:key,expected:0)))));
     final sheet=tester.widget<WorkbookStrategyJump>(find.byType(WorkbookStrategyJump));
     expect(sheet.selectedJump,isNull);
     final line=find.byKey(const ValueKey('workbook-strategy-proportional-line'));
     await tester.ensureVisible(line);await tester.pumpAndSettle();
     final painter=tester.widget<CustomPaint>(line).painter as WorkbookStrategyJumpPainter;
     final rect=tester.getRect(line);expect(rect.right,lessThanOrEqualTo(320.001));
     expect((painter.x(rect.width,given.gap)-painter.x(rect.width,0))/(painter.x(rect.width,given.second)-painter.x(rect.width,0)),closeTo(given.gap/given.second,.000001));
     expect(find.text('? + ? = ${given.second}'),findsOneWidget);
     expect(find.byKey(const ValueKey('touch-strategy-status')),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck klassische Wahl zeigt dieselben Sprung-Givens',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final initial=tester.widget<WorkbookStrategyJump>(find.byType(WorkbookStrategyJump)).given;
   expect([initial.start,initial.second],[196,9]);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final actual=tester.widget<WorkbookStrategyJump>(find.byKey(const ValueKey('workbook-given-strategy'))).given;
   expect([actual.start,actual.second],[initial.start,initial.second]);expect(actual.anchor,initial.anchor);
   expect(find.byType(LearningVisualAid),findsNothing);
   final choice=find.byKey(const ValueKey('assessment-choice-0'));
   await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
   expect(choice.hitTestable(),findsOneWidget);await tester.tap(choice);await tester.pumpAndSettle();
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält Start und Zielzahl und offene Hilfe',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.mentalStrategy,mode:TrainingMode.mentalStrategies,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.mentalStrategies,
       taskKey:'remediation:mentalStrategy:process:strategy:Hunderter:196:9:200',prompt:'196 + 9. Erreiche zuerst 200.',
       answer:0,maxAnswerValue:20,hint:'Ergänze zur Zielzahl.',choices:['196 + 4 + 5','196 + 3 + 6','196 + 5 + 4','196 + 9'])],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.mentalStrategy,preferredMode:TrainingMode.mentalStrategies)));
   await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('help-strategy-anchor-open'));
   expect(help,findsOneWidget);
   expect(tester.widget<WorkbookStrategyJump>(find.descendant(of:help,matching:find.byType(WorkbookStrategyJump))).selectedJump,isNull);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final bag=find.byKey(const ValueKey('touch-strategy-anchor'));
   await tester.scrollUntilVisible(bag,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<WorkbookStrategyJump>(bag).given.start,196);
   expect(tester.widget<WorkbookStrategyJump>(bag).given.anchor,200);
   expect(tester.takeException(),isNull);
 });
 for(final (jump,message) in [(3,'landet noch vor'),(5,'geht über die glatte Zielzahl hinaus')]){
   testWidgets('Sprung $jump: tatsächlich gewählter Fehler und unabhängige Folgeübung',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedStrategies())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> choose(int n)async{
       await tap(find.byKey(ValueKey('touch-strategy-jump-$n')));
       final sheet=tester.widget<WorkbookStrategyJump>(find.byKey(const ValueKey('touch-strategy-anchor')));
       expect(sheet.selectedJump,n);
       await tap(find.byKey(const ValueKey('touch-strategy-submit')));
     }
     expect(find.text(first.prompt),findsNothing);
     await choose(jump);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
     await choose(jump);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-strategy-anchor-open'));expect(aid,findsOneWidget);
     final sheet=tester.widget<WorkbookStrategyJump>(find.descendant(of:aid,matching:find.byType(WorkbookStrategyJump)));
     expect(sheet.selectedJump,isNull);
     expect(find.descendant(of:aid,matching:find.text('? + ? = 9')),findsOneWidget);
     await choose(4);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await choose(25);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==first.mode);
     expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
     final independent=controller.microObservations.where((e)=>e.taskKey==next.key&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
