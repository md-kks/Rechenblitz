import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/guided_method.dart';
import 'package:rechenblitz/models/learning_methods.dart';
import 'package:rechenblitz/screens/training_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:rechenblitz/models/basic_groups_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_basic_groups.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.multiply,prompt:'4 × 6 = ?',answer:24,hint:'Nutze den Zehner.',key:'multiply:4:6',maxAnswerValue:100);
const next=CurriculumExercise(mode:TrainingMode.divide,prompt:'42 ÷ 7 = ?',answer:6,hint:'Nutze den Zehner.',key:'divide:42:7',maxAnswerValue:100);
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
 prompt:task.prompt,answer:task.answer,maxAnswerValue:100,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact basic groups, including zero and excluding large arithmetic',(){
   expect(BasicGroupsGiven.fromTaskKey('multiply:10:10')!.result,100);
   expect(BasicGroupsGiven.fromTaskKey('multiply:0:7')!.result,0);
   expect(BasicGroupsGiven.fromTaskKey('divide:42:7')!.result,6);
   expect(BasicGroupsGiven.fromTaskKey('divide:0:7')!.result,0);
   expect(BasicGroupsGiven.fromTaskKey('divide:42:0'),isNull);
   expect(BasicGroupsGiven.fromTaskKey('multiply:47:6'),isNull);
   expect(BasicGroupsGiven.fromTaskKey('divide:84:3'),isNull);
 });
 for(final task in [first,next]){
   testWidgets('320/200 exact rows and neutral known points ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=BasicGroupsGiven.fromTaskKey(task.key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.multiplicationFact,taskKey:task.key,expected:task.answer)))));
     final rows=given.divide?(given.a+9)~/10:given.a;
     final cols=given.divide?10:given.b;
     for(var r=0;r<rows;r++){
       final tile=find.byKey(ValueKey('workbook-basic-row-$r'));
       expect(tile,findsOneWidget);await tester.ensureVisible(tile);await tester.pumpAndSettle();
       for(var c=0;c<cols;c++){
         expect(find.byKey(ValueKey('workbook-basic-dot-$r-$c')),given.divide&&r*10+c>=given.a?findsNothing:findsOneWidget);
       }
       final rect=tester.getRect(tile);expect(rect.left,greaterThanOrEqualTo(0));expect(rect.right,lessThanOrEqualTo(320.001));
     }
     expect(find.text(given.divide?'${given.b} × ? = ${given.a}':'${given.a} × ${given.b} = ?'),findsOneWidget);
     expect(find.text('${task.answer}'),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Actual group composer distinguishes uneven groups from equal wrong groups',(tester)async{
   final plan=TouchInteractionPlan.forTask(mode:TrainingMode.multiply,taskKey:'multiply:2:3',answer:6,maxValue:100,targetCompetency:MicroCompetencyId.multiplicationGroups)!;
   final attempts=<int>[];
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TouchAnswerInteraction(plan:plan,onAnswer:attempts.add)))));
   Future<void> tap(String key)async{final f=find.byKey(ValueKey(key));await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();}
   await tap('touch-equal-group-0-add');await tap('touch-equal-groups-submit');
   expect(find.textContaining('unterschiedlich groß'),findsOneWidget);
   await tap('touch-equal-group-1-add');await tap('touch-equal-groups-submit');
   expect(find.textContaining('gleich groß. Prüfe'),findsOneWidget);
   for(final i in [0,1]){await tap('touch-equal-group-$i-add');await tap('touch-equal-group-$i-add');}
   await tap('touch-equal-groups-submit');expect(attempts.last,6);
   expect(attempts.take(2).every((n)=>n!=6),isTrue);
 });
 testWidgets('Lerncheck neutral number line retains actual own answer',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final model=tester.widget<WorkbookBasicGroups>(find.byKey(const ValueKey('workbook-given-basic-groups')));
   expect(model.given.a,4);expect(model.given.b,6);expect(model.showHelp,isFalse);
   for(final digit in ['2','4']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 for(final addedFactors in [true,false]){
   testWidgets('Actual ${addedFactors?'addedFactors at ten':'one factor'} and independent subtraction',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,mode:TrainingMode.mixed,targetTasks:2,exerciseGenerator:_FixedParts())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int n)async{
       for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     await answer(addedFactors?10:6);
     final f=find.textContaining(addedFactors?'Das passt zum Addieren der beiden Faktoren':'Das ist eine gegebene Zahl');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(24);await answer(6);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.mixed);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
