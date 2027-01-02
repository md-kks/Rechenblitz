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
import 'package:rechenblitz/models/story_interpret_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_interpret.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Mara hat 12 Sticker und bekommt 5 dazu. Die Rechnung 12 + 5 = 17 ist schon gelöst. Welche Antwort passt zur Situation?',answer:2,hint:'Prüfe die Bedeutung.',key:'story:interpret:+:12:5:17',choices:['Mara hat 17 Sticker abgegeben.','Im Raum sind 17 Kinder.','Mara hat jetzt 17 Sticker.','Es kommen noch 17 Sticker dazu.'],maxAnswerValue:100);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Auf dem Tisch liegen 24 Karten. 6 werden weggenommen. Die Rechnung 24 − 6 = 18 ist schon gelöst. Welche Antwort passt zur Situation?',answer:1,hint:'Prüfe die Bedeutung.',key:'story:interpret:-:24:6:18',choices:['Es wurden 18 Karten weggenommen.','Es bleiben 18 Karten übrig.','Am Anfang lagen 18 Karten dort.','Es kommen 18 Karten dazu.'],maxAnswerValue:100);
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
 test('Exact solved result genuinely given, mismatching or unrelated keys rejected',(){
   final g=StoryInterpretGiven.fromTaskKey(first.key)!;expect([g.a,g.b,g.result,g.unit],[12,5,17,'Sticker']);
   expect(StoryInterpretGiven.fromTaskKey('story:interpret:+:12:5:18'),isNull);
   expect(StoryInterpretGiven.fromTaskKey('story:equation:+:12:5'),isNull);
 });
 for(final task in [first,next]){
   testWidgets('320/200 whole native labels and exact solved given ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=StoryInterpretGiven.fromTaskKey(task.key)!;
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.wordProblems,taskKey:task.key,answer:task.answer,maxValue:100,choices:task.choices)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TouchAnswerInteraction(plan:plan,onAnswer:(_){ })))));
     expect(find.text('${given.a} ${given.symbol} ${given.b} = ${given.result}'),findsOneWidget);
     expect(find.byKey(const ValueKey('touch-story-interpretation-preview')),findsNothing);
     for(final (prefix,labels) in [('meaning',plan.dataLabels),('unit',plan.selectionLabels)]){
       for(var i=0;i<labels.length;i++){
         final button=find.byKey(ValueKey('touch-story-interpretation-$prefix-$i'));
         await tester.ensureVisible(button);await tester.pumpAndSettle();expect(button.hitTestable(),findsOneWidget);
         final p=tester.renderObject<RenderParagraph>(find.descendant(of:button,matching:find.byType(Text)));
         expect(p.text.toPlainText(),labels[i]);
         for(final glyph in RegExp(r'\S').allMatches(p.text.toPlainText())){
           final boxes=p.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
           for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(p.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(p.size.height+1));}
         }
       }
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck fallback preserves solved given and actual original answer index',(tester)async{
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
   expect(find.byKey(const ValueKey('workbook-given-story-interpret')),findsOneWidget);
   expect(find.text('12 + 5 = 17'),findsOneWidget);
   final answer=find.text('Mara hat jetzt 17 Sticker.');if(answer.evaluate().isEmpty)await tester.scrollUntilVisible(answer,150,scrollable:list);
   await tester.ensureVisible(answer);await tester.pumpAndSettle();expect(answer.hitTestable(),findsOneWidget);await tester.tap(answer);
   await tester.pump(const Duration(milliseconds:500));await tester.pumpAndSettle();expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Resumed remediation uses open meaning and no duplicate given',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.wordProblem,mode:TrainingMode.wordProblems,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.wordProblems,
       taskKey:'remediation:wordProblem:story:interpret:+:12:5:17',prompt:'Mara hat 12 Sticker und bekommt 5 dazu. 12 + 5 = 17 ist gelöst. Welche Antwort passt?',
       answer:2,maxAnswerValue:100,choices:['Mara hat 17 Sticker abgegeben.','Im Raum sind 17 Kinder.','Mara hat jetzt 17 Sticker.','Es kommen noch 17 Sticker dazu.'],hint:'Prüfe die Bedeutung.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('touch-story-interpretation-result')),findsOneWidget);
   expect(find.byKey(const ValueKey('workbook-given-story-interpret')),findsNothing);
   expect(find.text('17  ?  ·  Bedeutung: ?'),findsOneWidget);
 });
 for(final error in ['meaning','unit','both']){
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
     Future<void> answer(bool wrongMeaning,bool wrongUnit)async{
       final plan=tester.widget<TouchAnswerInteraction>(find.byType(TouchAnswerInteraction)).plan;
       final mi=plan.correctSelectionIndexes[0],ui=plan.correctSelectionIndexes[1];
       await tap(find.byKey(ValueKey('touch-story-interpretation-meaning-${wrongMeaning?(mi+1)%plan.dataLabels.length:mi}')));
       await tap(find.byKey(ValueKey('touch-story-interpretation-unit-${wrongUnit?(ui+1)%plan.selectionLabels.length:ui}')));
       await tap(find.byKey(const ValueKey('touch-story-interpretation-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     await answer(error!='unit',error!='meaning');
     final f=find.textContaining(error=='meaning'?'Deine Einheit passt':error=='unit'?'Deine Bedeutung passt':'Deine gewählte Bedeutung und Einheit passen noch nicht');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(false,false);await answer(false,false);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
