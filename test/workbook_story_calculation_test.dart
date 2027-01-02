import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/guided_method.dart';
import 'package:rechenblitz/models/learning_methods.dart';
import 'package:rechenblitz/screens/training_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:rechenblitz/models/story_calculation_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_calculation.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Auf einem Tisch liegen 18 Karten. 7 Karten werden weggenommen. Wie viele bleiben?',answer:11,hint:'Die passende Rechnung ist 18 − 7.',key:'story:calc:-:18:7',maxAnswerValue:100);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'24 Bonbons werden gleichmäßig auf 6 Tüten verteilt. Wie viele kommen in jede Tüte?',answer:4,hint:'Die passende Rechnung ist 24 ÷ 6.',key:'story:calc:divide:24:6',maxAnswerValue:100);
class _FixedParts extends StructuredExerciseGenerator{
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _LegacyAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final t in [first,next]) AssessmentTask(mode:t.mode,taskKey:t.key,prompt:t.prompt,answer:t.answer,maxAnswerValue:100)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Original four contexts and exact results',(){
   for(final entry in [('story:calc:+:8:7',15),('story:calc:-:18:7',11),('story:calc:x:4:6',24),('story:calc:divide:24:6',4)]){
     final given=StoryCalculationGiven.fromTaskKey(entry.$1)!;expect(given.result,entry.$2);
     expect(given.roles,hasLength(2));expect(given.target,isNotEmpty);
   }
   expect(StoryCalculationGiven.fromTaskKey('story:calc:divide:25:6'),isNull);
   final given=StoryCalculationGiven.fromTaskKey(first.key)!;
   expect(given.answerHint(25),contains('andere Rechenart'));expect(given.answerHint(18),contains('gegebene Zahl'));
 });
 for(final task in [first,next]){
   testWidgets('320/200 known multi-stage figures and exact open equations ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=StoryCalculationGiven.fromTaskKey(task.key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.wordProblem,taskKey:task.key,expected:task.answer)))));
     expect(find.byType(WorkbookStoryCalculation),findsOneWidget);
     expect(find.text('${given.a} ${given.roles[0]}'),findsOneWidget);
     expect(find.text('${given.b} ${given.roles[1]}'),findsOneWidget);
     expect(find.text('Gesucht: ${given.target}'),findsOneWidget);
     expect(find.text('?'),findsOneWidget);
     expect(find.text('${task.answer}'),findsNothing);
     for(final f in find.descendant(of:find.byType(WorkbookStoryCalculation),matching:find.byType(Text)).evaluate()){
       final p=f.renderObject;if(p is! RenderParagraph)continue;
       for(final glyph in RegExp(r'\S').allMatches(p.text.toPlainText())){
         final boxes=p.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
         for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(p.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(p.size.height+1));}
       }
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck exact roles and open independent number',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_LegacyAssessment())));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-story-calculation')),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   for(final digit in ['1','1']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   expect(tester.widget<NumberAnswerPad>(find.byType(NumberAnswerPad)).maxValue,100);
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Resumed remediation retains exact roles and open answer',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.wordProblem,mode:TrainingMode.wordProblems,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.wordProblems,
       taskKey:'remediation:wordProblem:story:calc:-:18:7',prompt:'Auf einem Tisch liegen 18 Karten. 7 Karten werden weggenommen. Wie viele bleiben?',
       answer:11,maxAnswerValue:100,hint:'Rechne schrittweise.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-story-calculation')),findsOneWidget);
   expect(find.text('18 Karten vorher'),findsOneWidget);expect(find.text('7 Karten weggenommen'),findsOneWidget);expect(find.text('Gesucht: Karten übrig'),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final pad=find.byType(NumberAnswerPad);if(pad.evaluate().isEmpty)await tester.scrollUntilVisible(pad,150,scrollable:list);
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,100);
 });
 for(final copiedGiven in [true,false]){
   testWidgets('Actual ${copiedGiven?'copied given':'another operation'} and independent distribution story',(tester)async{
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
     Future<void> answer(int n)async{
       for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     await answer(copiedGiven?18:25);
     final f=find.textContaining(copiedGiven?'Du hast eine gegebene Zahl eingetragen':'Deine Zahl passt zu einer anderen Rechenart');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(11);await answer(4);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
