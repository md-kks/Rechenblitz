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
import 'package:rechenblitz/models/direct_hundred_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_direct_hundred.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.practice,prompt:'42 + 35 = ?',answer:77,hint:'Nutze den Zehner.',key:'plus:42:35',maxAnswerValue:100);
const next=CurriculumExercise(mode:TrainingMode.minus,prompt:'76 − 24 = ?',answer:52,hint:'Nutze den Zehner.',key:'minus:76:24',maxAnswerValue:100);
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
 test('Remaining direct keys exclude existing bridges and large families',(){
   expect(DirectHundredGiven.fromTaskKey('plus:42:35')!.result,77);
   expect(DirectHundredGiven.fromTaskKey('plus:17:3')!.result,20);
   expect(DirectHundredGiven.fromTaskKey('minus:100:7')!.result,93);
   expect(DirectHundredGiven.fromTaskKey('plus:0:0')!.result,0);
   expect(DirectHundredGiven.fromTaskKey('plus:47:38'),isNull);
   expect(DirectHundredGiven.fromTaskKey('plus:8:7'),isNull);
   expect(DirectHundredGiven.fromTaskKey('plus:123:234'),isNull);
 });
 for(final task in [first,next]){
   testWidgets('320/200 exact known decimal places and open help ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=DirectHundredGiven.fromTaskKey(task.key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.partialOperand,taskKey:task.key,expected:task.answer)))));
     for(final (prefix,value) in [('workbook-direct-first',given.a),('workbook-direct-second',given.b)]){
       for(final p in [10,1]){
         final tile=find.byKey(ValueKey('$prefix-$p'));expect(find.descendant(of:tile,matching:find.text('${(value~/p)%10}')),findsOneWidget);
         final paragraph=tester.renderObject<RenderParagraph>(find.descendant(of:tile,matching:find.byType(Text)));
         final glyphs=paragraph.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:1));expect(glyphs,isNotEmpty);
         for(final box in glyphs){expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));}
       }
     }
     expect(find.text('${given.a} ${given.op} ${given.tens} = ?'),findsOneWidget);
     expect(find.text('? ${given.op} ${given.ones} = ?'),findsOneWidget);
     expect(find.text('${task.answer}'),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Short ordinary phone keeps keypad and explicit open figure, larger phone shows neutral figure',(tester)async{
   tester.view.devicePixelRatio=1;tester.view.physicalSize=const Size(320,568);
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   controller.facts=[MathFact(a:42,b:35,operation:MathOperation.plus)];
   await tester.pumpWidget(MaterialApp(home:TrainingScreen(controller:controller,mode:TrainingMode.practice,targetTasks:1,reviewEmphasis:true)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-direct-hundred')),findsNothing);
   final submit=find.byKey(const ValueKey('number-pad-submit'));expect(submit.hitTestable(),findsOneWidget);
   expect(tester.getRect(submit).bottom,lessThanOrEqualTo(568));
   final list=find.descendant(of:find.byKey(const ValueKey('training-scroll')),matching:find.byType(Scrollable)).first;
   expect(tester.state<ScrollableState>(list).position.maxScrollExtent,0);
   tester.view.physicalSize=const Size(412,915);await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-direct-hundred')),findsOneWidget);
   tester.view.physicalSize=const Size(320,568);await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('training-compact-bridge-help'));expect(find.byTooltip('Ich brauche Hilfe'),findsOneWidget);await tester.ensureVisible(help);await tester.pumpAndSettle();expect(help.hitTestable(),findsOneWidget);
   await tester.tap(help);await tester.pumpAndSettle();
   final visual=find.byKey(const ValueKey('help-show-visual'));
   if(visual.evaluate().isNotEmpty){await tester.ensureVisible(visual);await tester.pumpAndSettle();await tester.tap(visual);await tester.pumpAndSettle();}
   final aid=find.byKey(const ValueKey('help-direct-hundred-open'));
   expect(aid,findsOneWidget);expect(find.descendant(of:aid,matching:find.byKey(const ValueKey('workbook-direct-first-10'))),findsOneWidget);
   expect(find.text('? + 5 = ?'),findsOneWidget);
 });
 testWidgets('Lerncheck neutral number line retains actual own answer',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final model=tester.widget<WorkbookDirectHundred>(find.byKey(const ValueKey('workbook-given-direct-hundred')));
   expect(model.given.a,42);expect(model.given.b,35);expect(model.showHelp,isFalse);
   for(final digit in ['7','7']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf retains single neutral source and open help',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.tenBridge,mode:TrainingMode.practice,
     gradeLevel:GradeLevel.second,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.practice,
       taskKey:'remediation:tenBridge:plus:42:35',prompt:'42 + 35 = ?',answer:77,maxAnswerValue:100,hint:'Nutze den Zehner.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.tenBridge,preferredMode:TrainingMode.practice)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-direct-first-10')),findsOneWidget);
   expect(find.text('42 + 30 = ?'),findsOneWidget);expect(find.text('? + 5 = ?'),findsOneWidget);
 });
 for(final onlyTens in [true,false]){
   testWidgets('Actual ${onlyTens?'onlyTens at ten':'only ones'} and independent subtraction',(tester)async{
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
     await answer(onlyTens?72:47);
     final f=find.textContaining(onlyTens?'Das passt nur zu den Zehnern':'Das passt nur zu den Einern');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(77);await answer(52);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.mixed);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
