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
import 'package:rechenblitz/models/story_equation_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_equation.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'In einer Schachtel sind 18 Karten. 7 Karten werden weggenommen. Welche Rechnung passt?',answer:0,hint:'Prüfe die Handlung.',key:'story:equation:-:18:7',choices:['18 − 7','18 + 7','7 − 18','18 − 6'],maxAnswerValue:100);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'24 Stifte werden gleichmäßig auf 6 Schachteln verteilt. Welche Rechnung passt für die Anzahl pro Schachtel?',answer:0,hint:'Prüfe die Handlung.',key:'story:equation:divide:24:6',choices:['24 ÷ 6','24 − 6','24 + 6','6 ÷ 24'],maxAnswerValue:100);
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
 test('Exact context roles and only one mathematically correct guided equation',(){
   final g=StoryEquationGiven.fromTaskKey('story:equation:+:5:5')!;
   expect(g.values,[5,5]);expect(g.roles,['Kinder spielen','Kinder kommen dazu']);
   final guide=GuidedMethodFactory.forTask(mode:TrainingMode.wordProblems,taskKey:'story:equation:+:5:5',expected:0,preferences:const MethodPreferences());
   final step=guide.steps.singleWhere((s)=>s.evidenceKey=='storyEquation');
   expect(step.choices.toSet(),hasLength(4));expect(step.choices[step.correctChoice!],'5 + 5');
   final other=GuidedMethodFactory.forTask(mode:TrainingMode.wordProblems,taskKey:'story:equation:+:5:6',expected:0,preferences:const MethodPreferences());
   expect(other.steps.singleWhere((s)=>s.evidenceKey=='storyEquation').choices, isNot(contains('6 + 5')));
 });
 for(final task in [first,next]){
   testWidgets('320/200 exact roles and open native choices ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=StoryEquationGiven.fromTaskKey(task.key)!;
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.wordProblems,taskKey:task.key,answer:0,maxValue:100,choices:task.choices)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TouchAnswerInteraction(plan:plan,onAnswer:(_){ })))));
     for(var i=0;i<2;i++){
       final tile=find.byKey(ValueKey('workbook-story-equation-given-$i'));
       expect(find.descendant(of:tile,matching:find.text('${given.values[i]} ${given.roles[i]}')),findsOneWidget);
       await tester.ensureVisible(tile);await tester.pumpAndSettle();
       final button=find.byKey(ValueKey('touch-story-equation-left-$i'));await tester.ensureVisible(button);await tester.pumpAndSettle();expect(button.hitTestable(),findsOneWidget);
     }
     expect(find.text('?  ?  ? = ?'),findsOneWidget);
     for(final f in find.descendant(of:find.byType(WorkbookStoryEquation),matching:find.byType(Text)).evaluate()){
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
   expect(find.byKey(const ValueKey('workbook-given-story-equation')),findsOneWidget);
   final answer=find.text('18 − 7');if(answer.evaluate().isEmpty)await tester.scrollUntilVisible(answer,150,scrollable:list);
   await tester.ensureVisible(answer);await tester.pumpAndSettle();expect(answer.hitTestable(),findsOneWidget);await tester.tap(answer);
   await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Resumed remediation uses open actual roles and no duplicate source',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.wordProblem,mode:TrainingMode.wordProblems,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.wordProblems,
       taskKey:'remediation:wordProblem:story:equation:-:18:7',prompt:'In einer Schachtel sind 18 Karten. 7 Karten werden weggenommen. Welche Rechnung passt?',
       answer:0,maxAnswerValue:100,choices:['18 − 7','18 + 7','7 − 18','18 − 6'],hint:'Prüfe die Handlung.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('touch-story-equation-givens')),findsOneWidget);
   expect(find.byKey(const ValueKey('workbook-given-story-equation')),findsNothing);
   expect(find.text('?   ?   ? = ?'),findsOneWidget);
 });
 for(final error in ['operator','swapped','duplicate']){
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
     Future<void> answer(int l,int r,String op)async{
       final plan=tester.widget<TouchAnswerInteraction>(find.byType(TouchAnswerInteraction)).plan;
       await tap(find.byKey(ValueKey('touch-story-equation-left-$l')));
       await tap(find.byKey(ValueKey('touch-story-equation-right-$r')));
       await tap(find.byKey(ValueKey('touch-story-equation-op-${plan.dataLabels.indexOf(op)}')));
       await tap(find.byKey(const ValueKey('touch-story-equation-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     await answer(error=='swapped'?1:0,error=='swapped'||error=='duplicate'?0:1,error=='operator'?'+':'-');
     final f=find.textContaining(error=='operator'?'Dein Rechenzeichen passt noch nicht':error=='swapped'?'Du hast die Angaben vertauscht':'dieselbe Angabe zweimal');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(0,1,'-');await answer(0,1,'divide');
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
