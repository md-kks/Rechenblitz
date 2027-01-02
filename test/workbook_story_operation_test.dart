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
import 'package:rechenblitz/models/story_operation_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_operation.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'In einem Korb liegen 18 Äpfel. 7 werden herausgenommen. Welche Rechenart passt?',answer:0,hint:'Prüfe die Handlung.',key:'story:operation:-:18:7',choices:['Minus (−)','Plus (+)','Mal (×)','Geteilt (÷)'],maxAnswerValue:100);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'24 Karten werden gleichmäßig auf 6 Kinder verteilt. Welche Rechenart passt?',answer:0,hint:'Prüfe die Handlung.',key:'story:operation:divide:24:6',choices:['Geteilt (÷)','Minus (−)','Plus (+)','Mal (×)'],maxAnswerValue:100);
class _FixedParts extends StructuredExerciseGenerator{
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final t in [first,next])AssessmentTask(mode:t.mode,taskKey:t.key,prompt:t.prompt,answer:t.answer,maxAnswerValue:100,choices:t.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact context roles and open differentiated operation guidance',(){
   final g=StoryOperationGiven.fromTaskKey('story:operation:x:5:5')!;
   expect([g.a,g.b],[5,5]);expect(g.roles,['Tüten','Murmeln je Tüte']);
   expect(g.answerHint(selected:'+'),contains('Plus gewählt'));
   expect(g.answerHint(choice:'Geteilt (÷)'),contains('Geteilt gewählt'));
   final guide=GuidedMethodFactory.forTask(mode:TrainingMode.wordProblems,taskKey:'story:operation:x:5:5',expected:0,preferences:const MethodPreferences());
   final step=guide.steps.singleWhere((s)=>s.evidenceKey=='storyOperation');
   expect(step.choices.toSet(),hasLength(4));expect(step.choices[step.correctChoice!],'Mal (×)');
 });
 for(final task in [first,next]){
   testWidgets('320/200 exact roles and open native choices ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=StoryOperationGiven.fromTaskKey(task.key)!;
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.wordProblems,taskKey:task.key,answer:0,maxValue:100,choices:task.choices)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TouchAnswerInteraction(plan:plan,onAnswer:(_){ })))));
     for(var i=0;i<2;i++){
       final tile=find.byKey(ValueKey('workbook-story-operation-given-$i'));
       expect(find.descendant(of:tile,matching:find.text('${i==0?given.a:given.b} ${given.roles[i]}')),findsOneWidget);
       await tester.ensureVisible(tile);await tester.pumpAndSettle();
       final button=find.byKey(ValueKey('touch-story-operation-$i'));await tester.ensureVisible(button);await tester.pumpAndSettle();expect(button.hitTestable(),findsOneWidget);
     }
     expect(tester.widget<FilledButton>(find.byKey(const ValueKey('touch-story-operation-submit'))).onPressed,isNull);
     for(final f in find.descendant(of:find.byType(WorkbookStoryOperation),matching:find.byType(Text)).evaluate()){
       final p=f.renderObject;if(p is! RenderParagraph)continue;
       for(final glyph in RegExp(r'\S').allMatches(p.text.toPlainText())){
         final boxes=p.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
         for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(p.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(p.size.height+1));}
       }
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck fallback preserves known roles and own correct choice',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   if(fallback.evaluate().isEmpty)await tester.scrollUntilVisible(fallback,200,scrollable:list);
   await tester.ensureVisible(fallback);await tester.pumpAndSettle();expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-story-operation')),findsOneWidget);
   final answer=find.text('Minus (−)');if(answer.evaluate().isEmpty)await tester.scrollUntilVisible(answer,150,scrollable:list);
   await tester.ensureVisible(answer);await tester.pumpAndSettle();expect(answer.hitTestable(),findsOneWidget);await tester.tap(answer);
   await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Resumed remediation uses open actual roles and no duplicate source',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.wordProblem,mode:TrainingMode.wordProblems,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.wordProblems,
       taskKey:'remediation:wordProblem:story:operation:-:18:7',prompt:'In einem Korb liegen 18 Äpfel. 7 werden herausgenommen. Welche Rechenart passt?',
       answer:0,maxAnswerValue:100,choices:['Minus (−)','Plus (+)','Mal (×)','Geteilt (÷)'],hint:'Prüfe die Handlung.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('touch-story-operation-givens')),findsOneWidget);
   expect(find.byKey(const ValueKey('workbook-given-story-operation')),findsNothing);
   expect(find.byKey(const ValueKey('touch-story-operation-submit')),findsOneWidget);
 });
 for(final error in ['+','x','divide']){
   testWidgets('Actual $error selection and independent other context',(tester)async{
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
     Future<void> answer(String op)async{
       final plan=tester.widget<TouchAnswerInteraction>(find.byType(TouchAnswerInteraction)).plan;
       await tap(find.byKey(ValueKey('touch-story-operation-${plan.dataLabels.indexOf(op)}')));
       await tap(find.byKey(const ValueKey('touch-story-operation-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     await answer(error);
     final f=find.textContaining(error=='+'?'Du hast Plus gewählt':error=='x'?'Du hast Mal gewählt':'Du hast Geteilt gewählt');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer('-');await answer('divide');
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
