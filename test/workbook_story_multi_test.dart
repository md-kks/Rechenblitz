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
import 'package:rechenblitz/models/story_multi_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_multi.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'In der Schulbibliothek stehen 42 Bücher. 13 neue Bücher werden einsortiert. Später werden 9 Bücher ausgeliehen. Wie viele stehen danach im Regal?',answer:46,hint:'Rechne in zwei Schritten.',key:'story:multi:library:42:13:9',maxAnswerValue:100);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'4 Schachteln enthalten jeweils 6 Kreidestücke. 5 Kreidestücke werden verbraucht. Wie viele bleiben?',answer:19,hint:'Rechne in zwei Schritten.',key:'story:multi:boxes:4:6:5',maxAnswerValue:100);
class _FixedParts extends StructuredExerciseGenerator{
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _LegacyAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[const AssessmentTask(mode:TrainingMode.wordProblems,taskKey:'story:multi:library:100:2:1',prompt:'100 Bücher stehen im Regal. 2 kommen hinzu, 1 wird ausgeliehen. Wie viele bleiben?',answer:101,maxAnswerValue:100),AssessmentTask(mode:next.mode,taskKey:next.key,prompt:next.prompt,answer:next.answer,maxAnswerValue:100)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Generator actual higher-near-cap library and boxes respect selected hundred',(){
   final generator=StructuredExerciseGenerator(random:Random(42));
   var libraries=0,boxes=0,nearBoundary=0;
   for(var i=0;i<2000;i++){
     final task=generator.generate(mode:TrainingMode.wordProblems,maxValue:100,gradeLevel:GradeLevel.third,transferEmphasis:true);
     final given=StoryMultiGiven.fromTaskKey(task.key);if(given==null)continue;
     expect(task.maxAnswerValue,100);expect(task.answer,inInclusiveRange(0,100));
     if(given.boxes){boxes++;expect(given.a*given.b,lessThanOrEqualTo(100));}
     else {libraries++;expect(given.a+given.b,lessThanOrEqualTo(100));if(given.a>=96)nearBoundary++;}
   }
   expect(libraries,greaterThan(100));expect(boxes,greaterThan(100));expect(nearBoundary,greaterThan(0));
   expect(StoryMultiGiven.inputMax('story:multi:library:100:2:1',100),200);
   expect(StoryMultiGiven.inputMax(first.key,100),100);
 });
 for(final task in [first,next]){
   testWidgets('320/200 known multi-stage figures and exact open equations ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=StoryMultiGiven.fromTaskKey(task.key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.wordProblem,taskKey:task.key,expected:task.answer)))));
     expect(find.text('${given.a} ${given.boxes?'×':'+'} ${given.b} = ?'),findsOneWidget);
     expect(find.text('? − ${given.removed} = ?'),findsOneWidget);
     expect(find.text('${task.answer}'),findsNothing);
     if(given.boxes){
       for(var r=0;r<given.a;r++)for(var c=0;c<given.b;c++)expect(find.byKey(ValueKey('workbook-basic-dot-$r-$c')),findsOneWidget);
     }
     for(final f in find.descendant(of:find.byType(WorkbookStoryMulti),matching:find.byType(Text)).evaluate()){
       final p=f.renderObject;if(p is! RenderParagraph)continue;
       for(final glyph in RegExp(r'\S').allMatches(p.text.toPlainText())){
         final boxes=p.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
         for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(p.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(p.size.height+1));}
       }
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck old 100-cap question with valid 101 answer remains solvable',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_LegacyAssessment())));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-story-multi')),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   for(final digit in ['1','0','1']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   expect(tester.widget<NumberAnswerPad>(find.byType(NumberAnswerPad)).maxValue,200);
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Resumed old remediation draft retains 101-cap-safe open stages',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.wordProblem,mode:TrainingMode.wordProblems,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.wordProblems,
       taskKey:'remediation:wordProblem:story:multi:library:100:2:1',prompt:'100 Bücher stehen im Regal. 2 kommen hinzu, 1 wird ausgeliehen. Wie viele bleiben?',
       answer:101,maxAnswerValue:100,hint:'Rechne schrittweise.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-story-multi')),findsOneWidget);
   expect(find.text('100 + 2 = ?'),findsOneWidget);expect(find.text('? − 1 = ?'),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final pad=find.byType(NumberAnswerPad);if(pad.evaluate().isEmpty)await tester.scrollUntilVisible(pad,150,scrollable:list);
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,200);
 });
 for(final omitSecond in [true,false]){
   testWidgets('Actual ${omitSecond?'omitted second change':'wrong second direction'} and independent boxes story',(tester)async{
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
     await answer(omitSecond?55:64);
     final f=find.textContaining(omitSecond?'Das passt zur Menge nach dem ersten Schritt':'Prüfe die zweite Veränderung');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(46);await answer(19);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
