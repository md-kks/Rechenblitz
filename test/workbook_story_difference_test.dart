import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/guided_method.dart';
import 'package:rechenblitz/models/learning_methods.dart';
import 'package:rechenblitz/screens/training_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:rechenblitz/models/story_difference_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_difference.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Eine Klasse sammelt 42 Kastanien, eine andere 26. Um wie viele Kastanien hat die erste Klasse mehr gesammelt?',answer:16,hint:'Vergleiche beide Mengen.',key:'story:transfer:difference:42:26',maxAnswerValue:100);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Eine Klasse sammelt 51 Kastanien, eine andere 34. Um wie viele Kastanien hat die erste Klasse mehr gesammelt?',answer:17,hint:'Vergleiche beide Mengen.',key:'story:transfer:difference:51:34',maxAnswerValue:100);
class _FixedParts extends StructuredExerciseGenerator{
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final task in [first,next]) AssessmentTask(mode:task.mode,taskKey:task.key,prompt:task.prompt,answer:task.answer,maxAnswerValue:100)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact comparison family only; zero quantity supported',(){
   expect(StoryDifferenceGiven.fromTaskKey(first.key)!.first,42);
   expect(StoryDifferenceGiven.fromTaskKey('remediation:wordProblem:story:transfer:difference:20:0')!.second,0);
   expect(StoryDifferenceGiven.fromTaskKey('story:transfer:reverse:20:5'),isNull);
   expect(StoryDifferenceGiven.fromTaskKey('story:transfer:difference:5:20'),isNull);
 });
 for(final given in [const StoryDifferenceGiven(42,26),const StoryDifferenceGiven(180,175),const StoryDifferenceGiven(20,0)]){
   testWidgets('320/200 exact common-origin comparison ${given.first}:${given.second}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.wordProblem,taskKey:'story:transfer:difference:${given.first}:${given.second}',expected:given.first-given.second)))));
     final a=tester.getRect(find.byKey(const ValueKey('workbook-story-bar-first')));
     final b=tester.getRect(find.byKey(const ValueKey('workbook-story-bar-second')));
     expect(a.left,closeTo(b.left,.001));expect(b.width,closeTo(a.width*given.second/given.first,.001));
     expect(a.right,lessThanOrEqualTo(320.001));expect(b.right,lessThanOrEqualTo(320.001));
     expect(find.text('${given.second} + ? = ${given.first}'),findsOneWidget);
     expect(find.text('${given.first-given.second}'),findsNothing);
     for(final f in find.descendant(of:find.byType(WorkbookStoryDifference),matching:find.byType(Text)).evaluate()){
       final p=f.renderObject;
       if(p is! RenderParagraph)continue;
       for(final glyph in RegExp(r'\S').allMatches(p.text.toPlainText())){
         final boxes=p.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
         for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(p.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(p.size.height+1));}
       }
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck neutral number line retains actual own answer',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('touch-story-difference-bars')),findsOneWidget);
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   if(fallback.evaluate().isEmpty)await tester.scrollUntilVisible(fallback,200,scrollable:list);
   await tester.ensureVisible(fallback);await tester.pumpAndSettle();expect(fallback.hitTestable(),findsOneWidget);
   await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final model=tester.widget<WorkbookStoryDifference>(find.byKey(const ValueKey('workbook-given-story-difference')));
   expect(model.given.first,42);expect(model.given.second,26);expect(model.showHelp,isFalse);
   for(final digit in ['1','6']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Resumed remediation uses original comparison and open relation',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.wordProblem,mode:TrainingMode.wordProblems,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.wordProblems,
       taskKey:'remediation:wordProblem:story:transfer:difference:42:26',prompt:'Eine Klasse sammelt 42 Kastanien, eine andere 26. Um wie viele mehr?',
       answer:16,maxAnswerValue:100,hint:'Vergleiche beide Mengen.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-story-bar-first')),findsOneWidget);
   expect(find.text('26 + ? = 42'),findsOneWidget);
 });
 for(final error in ['sum','given','near']){
   testWidgets('Actual $error error and independent comparison',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
     await tester.pumpWidget(MaterialApp(home:StructuredTrainingScreen(controller:controller,mode:TrainingMode.wordProblems,targetTasks:2,exerciseGenerator:_FixedParts())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('structured-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
     }
     final slider=find.byKey(const ValueKey('touch-story-difference-slider'));
     Future<void> answer(int n)async{
       if(slider.evaluate().isEmpty){
         tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
       }
       if(slider.evaluate().isNotEmpty){
         await tester.ensureVisible(slider);await tester.pumpAndSettle();expect(slider.hitTestable(),findsOneWidget);
         final r=tester.getRect(slider);final initial=tester.widget<Slider>(slider);
         double x=r.left+20+(r.width-40)*(n-initial.min)/(initial.max-initial.min);
         for(var i=0;i<8;i++){
           await tester.tapAt(Offset(x.clamp(r.left+1,r.right-1).toDouble(),r.center.dy));await tester.pumpAndSettle();
           final current=tester.widget<Slider>(slider).value;
           if(current.round()==n)break;
           x+=(n-current)*(r.width-40)/(initial.max-initial.min);
         }
         expect(tester.widget<Slider>(slider).value,n);
         await tap(find.byKey(const ValueKey('touch-story-difference-submit')));
       }else{
         for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
         await tap(find.byKey(const ValueKey('number-pad-submit')));
       }
       await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     expect(find.byKey(const ValueKey('touch-story-difference-bars')),findsOneWidget);
     expect(find.byKey(const ValueKey('workbook-given-story-difference')),findsNothing);
     if(error=='sum')await tap(find.byKey(const ValueKey('touch-switch-keypad')));
     await answer(error=='sum'?68:error=='given'?42:15);
     final f=find.textContaining(error=='sum'?'Das ist die gemeinsame Menge':error=='given'?'Das ist eine gegebene Menge':'Zähle jeden Schritt genau einmal');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(16);await answer(17);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
