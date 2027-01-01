import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/direct_regroup_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_written_procedure.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/widgets/workbook_regroup_material.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.practice,prompt:'347 + 286 = ?',answer:633,hint:'Bündele bei Bedarf.',key:'plus:347:286',maxAnswerValue:1000);
const next=CurriculumExercise(mode:TrainingMode.minus,prompt:'503 − 278 = ?',answer:225,hint:'Entbündele bei Bedarf.',key:'minus:503:278',maxAnswerValue:1000);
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
 prompt:task.prompt,answer:task.answer,maxAnswerValue:1000,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact direct regroup families, excluding ordinary and mental keys',(){
   final a=DirectRegroupGiven.fromTaskKey(first.key)!;expect([a.a,a.b,a.addition],[347,286,true]);
   final b=DirectRegroupGiven.fromTaskKey('remediation:borrowAvoided:${next.key}')!;
   expect([b.a,b.b,b.addition],[503,278,false]);
   expect(DirectRegroupGiven.fromTaskKey('plus:123:234'),isNull);
   expect(DirectRegroupGiven.fromTaskKey('mental:+:347:286'),isNull);
 });
 for(final task in [first,next]){
   testWidgets('320/200 visual help keeps the exact written work open ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.carryOmitted,taskKey:task.key,expected:task.answer,
         methodKey:task==first?'addition:placeValueChunks':'subtraction:placeValueChunks')))));
     final model=tester.widget<WorkbookWrittenProcedure>(find.byType(WorkbookWrittenProcedure));
     final given=DirectRegroupGiven.fromTaskKey(task.key)!;
     expect([model.a,model.b,model.operation],[given.a,given.b,given.op]);expect(model.givenResult,isNull);
     final open=find.byKey(const ValueKey('written-open-result'));expect(open,findsOneWidget);
     expect(find.descendant(of:open,matching:find.byType(Text)),findsOneWidget);
     expect(find.text('${task.answer}'),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('320/200 exact active regroup material, no printed computed total',(tester)async{
   tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
   tester.platformDispatcher.textScaleFactorTestValue=2;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
   final plan=TouchInteractionPlan.forTask(mode:TrainingMode.practice,taskKey:first.key,answer:first.answer,maxValue:1000)!;
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TouchAnswerInteraction(plan:plan,onAnswer:(_){ })))));
   final material=tester.widget<WorkbookRegroupMaterial>(find.byType(WorkbookRegroupMaterial));
   expect([material.top,material.bottom,material.carry],[7,6,0]);
   for(var i=0;i<7;i++)expect(find.byKey(ValueKey('workbook-regroup-top-dot-$i')),findsOneWidget);
   for(var i=0;i<6;i++)expect(find.byKey(ValueKey('workbook-regroup-bottom-dot-$i')),findsOneWidget);
   expect(find.textContaining('13 Einer bereit'),findsNothing);
   expect(find.text('10 Einer zu 1 Zehner'),findsOneWidget);
   for(var digit=0;digit<10;digit++){
     final key=find.byKey(ValueKey('touch-written-digit-$digit'));
     await tester.ensureVisible(key);await tester.pumpAndSettle();
     expect(key.hitTestable(),findsOneWidget);
     final rect=tester.getRect(key);expect(rect.left,greaterThanOrEqualTo(0));expect(rect.right,lessThanOrEqualTo(320.001));
   }
   expect(tester.takeException(),isNull);
 });
 for(final key in ['plus:347:286','minus:503:278','written:-:503:278']){
   testWidgets('320/200 long action text remains fully visible $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final add=key.startsWith('plus');
     final plan=TouchInteractionPlan.forTask(mode:key.startsWith('written:')?TrainingMode.writtenAddSub:add?TrainingMode.practice:TrainingMode.minus,
       taskKey:key,answer:add?633:225,maxValue:1000)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       TouchAnswerInteraction(plan:plan,onAnswer:(_){ })))));
     final action=find.byKey(const ValueKey('touch-written-regroup-1'));
     await tester.ensureVisible(action);await tester.pumpAndSettle();
     expect(action.hitTestable(),findsOneWidget);
     final text=find.descendant(of:action,matching:find.byType(Text));
     final paragraph=tester.renderObject<RenderParagraph>(text);
     final label=paragraph.text.toPlainText();
     expect(label,add?'10 Einer zu 1 Zehner':'1 Hunderter in 10 Zehner · dann 1 Zehner in 10 Einer');
     // Trailing layout whitespace has no visible glyph; check every painted
     // non-whitespace character exactly as the real-font catalog audit does.
     for(final match in RegExp(r'\S').allMatches(label)){
       final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:match.start,extentOffset:match.end));
       expect(boxes,isNotEmpty,reason:'Missing glyph ${match.group(0)} at ${match.start}');
       for(final glyph in boxes){
         expect(glyph.left,greaterThanOrEqualTo(-1));
         expect(glyph.right,lessThanOrEqualTo(paragraph.size.width+1),reason:'Glyph ${match.group(0)} at ${match.start}');
         expect(glyph.top,greaterThanOrEqualTo(-1));
         expect(glyph.bottom,lessThanOrEqualTo(paragraph.size.height+1));
       }
     }
     expect(tester.getSize(action).height,greaterThanOrEqualTo(48));
     await tester.tap(action);await tester.pumpAndSettle();
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck alternative Eingabe retains exact blank columns',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   if(fallback.evaluate().isEmpty)await tester.scrollUntilVisible(fallback,200,scrollable:list);
   await tester.ensureVisible(fallback);await tester.pumpAndSettle();expect(fallback.hitTestable(),findsOneWidget);
   await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final model=tester.widget<WorkbookWrittenProcedure>(find.byKey(const ValueKey('workbook-given-regroup')));
   expect([model.a,model.b],[347,286]);expect(model.givenResult,isNull);
   final grid=find.byKey(const ValueKey('number-pad-grid'));
   for(final digit in ['6','3','3']){
     final f=find.descendant(of:grid,matching:find.text(digit));
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf retains original operands with open help',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.borrowAvoided,mode:TrainingMode.minus,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.minus,
       taskKey:'remediation:borrowAvoided:minus:503:278',prompt:'503 − 278 = ?',
       answer:225,maxAnswerValue:1000,hint:'Entbündele bei Bedarf.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.borrowAvoided,preferredMode:TrainingMode.minus)));
   await tester.pumpAndSettle();
   final aid=find.byType(WorkbookWrittenProcedure).first;
   final model=tester.widget<WorkbookWrittenProcedure>(aid);expect([model.a,model.b,model.givenResult],[503,278,null]);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final control=find.byKey(const ValueKey('touch-written-regroup-1'));
   if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,200,scrollable:list);
   await tester.ensureVisible(control);await tester.pumpAndSettle();expect(control.hitTestable(),findsOneWidget);
 });
 for(final wrongAction in [true,false]){
   testWidgets('Actual ${wrongAction?'bundle action':'result digit'} error and independent borrow across zero',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:TrainingMode.mixed,targetTasks:2,exerciseGenerator:_FixedParts())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f,{String? anchor})async{
       if(f.evaluate().isEmpty){
         tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
         if(f.evaluate().isEmpty&&anchor!=null)await tester.scrollUntilVisible(find.byKey(ValueKey(anchor)),200,scrollable:list);
         if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150,scrollable:list);
       }
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> key(String k)=>tap(find.byKey(ValueKey(k)),anchor:'touch-written-digits');
     Future<void> step(int digit,int action)async{
       await key('touch-written-digit-$digit');await key('touch-written-regroup-$action');
       await key('touch-written-column-submit');
     }
     await step(wrongAction?3:4,wrongAction?0:1);
     final text=wrongAction?'Du hast „nicht bündeln“ gewählt':'Du hast 4 gewählt';
     final f=find.textContaining(text);if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await step(3,1);await step(3,1);await step(6,0);
     await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     await step(5,1);await step(2,0);await step(2,0);
     await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.mixed);
     expect(session.total,2);expect(session.correctFirstTry,1);
     final errors=controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&e.taskKey.contains('process:column-1-')&&!e.correct);
     expect(errors,isNotEmpty);
     expect(errors.any((e)=>e.taskKey.contains(wrongAction?'column-1-action':'column-1-digit')),isTrue);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
