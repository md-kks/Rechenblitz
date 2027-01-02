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
import 'package:rechenblitz/models/story_irrelevant_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_facts.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Zu einem Ausflug fahren 20 Kinder und 5 Erwachsene mit. Außerdem werden 5 Bälle eingepackt. Wie viele Personen fahren mit? Welche Rechnung passt?',answer:0,hint:'Prüfe jede Angabe.',key:'story:transfer:irrelevant:20:5:5',choices:['20 + 5','20 + 5','5 + 5','20 − 5'],maxAnswerValue:25);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Zu einem Ausflug fahren 31 Kinder und 4 Erwachsene mit. Außerdem werden 8 Bälle eingepackt. Wie viele Personen fahren mit? Welche Rechnung passt?',answer:0,hint:'Prüfe jede Angabe.',key:'story:transfer:irrelevant:31:4:8',choices:['31 + 4','31 + 8','4 + 8','31 − 4'],maxAnswerValue:35);
class _FixedParts extends StructuredExerciseGenerator{
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final task in [first,next]) AssessmentTask(mode:task.mode,taskKey:task.key,prompt:task.prompt,answer:task.answer,maxAnswerValue:100,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Legacy duplicate numeric equation labels retain original answer IDs',(){
   final g=StoryIrrelevantGiven.fromTaskKey(first.key)!;
   expect(g.labels,['20 Kinder','5 Erwachsene','5 Bälle']);
   expect(first.choices![0],first.choices![1]);
   expect(List.generate(4,(i)=>StoryIrrelevantGiven.choiceLabel(first.key,first.choices!,i)),g.roleChoices);
   expect(g.roleChoices.toSet(),hasLength(4));
   expect(StoryIrrelevantGiven.fromTaskKey('story:info:trip:20:5:5'),isNull);
 });
 testWidgets('320/200 all three actual fact targets have complete readable glyphs',(tester)async{
   tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
   tester.platformDispatcher.textScaleFactorTestValue=2;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
   final plan=TouchInteractionPlan.forTask(mode:TrainingMode.wordProblems,taskKey:first.key,answer:0,maxValue:100,choices:first.choices)!;
   Set<int>? selected;int? score;
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TouchAnswerInteraction(plan:plan,onAnswer:(_){},onStoryFactsAnswer:(n,s){score=n;selected=s;})))));
   for(var i=0;i<3;i++){
     final button=find.byKey(ValueKey('touch-story-fact-$i'));
     await tester.ensureVisible(button);await tester.pumpAndSettle();expect(button.hitTestable(),findsOneWidget);
     final p=tester.renderObject<RenderParagraph>(find.descendant(of:button,matching:find.byType(Text)));
     expect(p.text.toPlainText(),StoryIrrelevantGiven.fromTaskKey(first.key)!.labels[i]);
     for(final glyph in RegExp(r'\S').allMatches(p.text.toPlainText())){
       final boxes=p.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
       for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(p.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(p.size.height+1));}
     }
     await tester.tap(button);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('touch-story-facts-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();
   expect(submit.hitTestable(),findsOneWidget);await tester.tap(submit);await tester.pumpAndSettle();
   expect(selected,{0,1,2});expect(score,isNot(0));expect(tester.takeException(),isNull);
 });
 testWidgets('Lerncheck fallback distinguishes originally identical numeric choices',(tester)async{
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
   expect(find.byKey(const ValueKey('workbook-given-story-facts')),findsOneWidget);
   final wrong=find.text('20 Kinder + 5 Bälle');if(wrong.evaluate().isEmpty)await tester.scrollUntilVisible(wrong,150,scrollable:list);
   await tester.ensureVisible(wrong);await tester.pumpAndSettle();expect(wrong.hitTestable(),findsOneWidget);await tester.tap(wrong);
   await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isFalse);
 });
 testWidgets('Resumed remediation uses exact roles and open help',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.wordProblem,mode:TrainingMode.wordProblems,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.wordProblems,
       taskKey:'remediation:wordProblem:story:transfer:irrelevant:20:5:5',prompt:'Zu einem Ausflug fahren 20 Kinder und 5 Erwachsene mit. Außerdem werden 5 Bälle eingepackt. Welche Rechnung passt?',
       answer:0,maxAnswerValue:25,choices:['20 + 5','20 + 5','5 + 5','20 − 5'],hint:'Prüfe jede Angabe.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('touch-story-facts')),findsOneWidget);
   expect(find.byKey(const ValueKey('workbook-given-story-facts')),findsNothing);
   expect(find.textContaining('Welche Angaben zählen Menschen?'),findsOneWidget);
 });
 for(final error in ['extra','missing','mixed']){
   testWidgets('Actual $error selection and independent new excursion',(tester)async{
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
     Future<void> fact(int i)=>tap(find.byKey(ValueKey('touch-story-fact-$i')));
     Future<void> submit()async{await tap(find.byKey(const ValueKey('touch-story-facts-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();}
     await fact(0);if(error=='extra')await fact(1);if(error!='missing')await fact(2);
     await submit();
     final f=find.textContaining(error=='extra'?'zusätzlich die Bälle':error=='missing'?'noch nicht alle Personengruppen':'aber eine Personengruppe fehlt');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     if(error!='missing')await fact(2);if(error!='extra')await fact(1);
     await submit();await fact(0);await fact(1);await submit();
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
