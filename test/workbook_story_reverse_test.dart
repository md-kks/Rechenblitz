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
import 'package:rechenblitz/models/story_reverse_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_story_reverse.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Nach dem Verschenken von 7 Stickern sind noch 18 Sticker übrig. Wie viele Sticker waren vorher da?',answer:25,hint:'Vergleiche beide Mengen.',key:'story:transfer:reverse:18:7',maxAnswerValue:100);
const next=StructuredExercise(mode:TrainingMode.wordProblems,prompt:'Nach dem Verschenken von 9 Stickern sind noch 26 Sticker übrig. Wie viele Sticker waren vorher da?',answer:35,hint:'Vergleiche beide Mengen.',key:'story:transfer:reverse:26:9',maxAnswerValue:100);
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
 test('Exact reverse-story model retains only known quantities',(){
   final g=StoryReverseGiven.fromTaskKey(first.key)!;expect([g.rest,g.removed],[18,7]);
   expect(StoryReverseGiven.fromTaskKey('remediation:wordProblem:story:transfer:reverse:0:7')!.rest,0);
   expect(StoryReverseGiven.fromTaskKey('story:transfer:difference:42:26'),isNull);
   expect(StoryReverseGiven.fromTaskKey('story:transfer:reverse:18:0'),isNull);
 });
 for(final given in [const StoryReverseGiven(18,7),const StoryReverseGiven(0,7),const StoryReverseGiven(120,30)]){
   testWidgets('320/200 exact open known parts ${given.rest}:${given.removed}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.wordProblem,taskKey:'story:transfer:reverse:${given.rest}:${given.removed}',expected:given.rest+given.removed)))));
     for(final (id,value) in [('before','?'),('removed','${given.removed}'),('rest','${given.rest}')]){
       final tile=find.byKey(ValueKey('workbook-reverse-$id'));expect(find.descendant(of:tile,matching:find.text(value)),findsOneWidget);
       await tester.ensureVisible(tile);await tester.pumpAndSettle();
       final rect=tester.getRect(tile);expect(rect.left,greaterThanOrEqualTo(0));expect(rect.right,lessThanOrEqualTo(320.001));
     }
     expect(find.text('? − ${given.removed} = ${given.rest}'),findsOneWidget);
     expect(find.text('${given.rest} ? ${given.removed} = ?'),findsOneWidget);
     if(given.rest>0)expect(find.text('${given.rest+given.removed}'),findsNothing);
     for(final f in find.descendant(of:find.byType(WorkbookStoryReverse),matching:find.byType(Text)).evaluate()){
       final p=f.renderObject;if(p is! RenderParagraph)continue;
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
   expect(find.byKey(const ValueKey('touch-family-forward')),findsOneWidget);
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   if(fallback.evaluate().isEmpty)await tester.scrollUntilVisible(fallback,200,scrollable:list);
   await tester.ensureVisible(fallback);await tester.pumpAndSettle();expect(fallback.hitTestable(),findsOneWidget);
   await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final model=tester.widget<WorkbookStoryReverse>(find.byKey(const ValueKey('workbook-given-story-reverse')));
   expect(model.given.rest,18);expect(model.given.removed,7);expect(model.showHelp,isFalse);
   for(final digit in ['2','5']){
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
       taskKey:'remediation:wordProblem:story:transfer:reverse:18:7',prompt:'Nach dem Verschenken von 7 Stickern sind noch 18 übrig. Wie viele waren vorher da?',
       answer:25,maxAnswerValue:100,hint:'Vergleiche beide Mengen.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.wordProblem,preferredMode:TrainingMode.wordProblems)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-reverse-before')),findsOneWidget);
   expect(find.text('18 ? 7 = ?'),findsOneWidget);
 });
 for(final wrongOperation in [true,false]){
   testWidgets('Actual ${wrongOperation?'wrong inverse despite correct number':'correct inverse with wrong number'} and independent new reverse story',(tester)async{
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
     Future<void> answer(int op,int n)async{
       await tap(find.byKey(ValueKey('touch-family-operation-$op')));
       for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     expect(find.byKey(const ValueKey('touch-family-forward')),findsOneWidget);
     expect(find.byKey(const ValueKey('workbook-given-story-reverse')),findsNothing);
     await answer(wrongOperation?0:1,wrongOperation?25:11);
     final f=find.textContaining(wrongOperation?'Du hast rückwärts erneut Minus gewählt':'Damit gibst du vom Rest nochmals Sticker weg');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(1,25);await answer(1,35);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.wordProblems);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
