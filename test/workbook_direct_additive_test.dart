import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/mental_chunks_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_mental_path.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.practice,prompt:'123 + 234 = ?',answer:357,hint:'Rechne in Stellenwertblöcken.',key:'plus:123:234',maxAnswerValue:1000);
const next=CurriculumExercise(mode:TrainingMode.minus,prompt:'786 − 243 = ?',answer:543,hint:'Ziehe die Stellenwertblöcke ab.',key:'minus:786:243',maxAnswerValue:1000);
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
 test('Exact direct non-regroup families, zeros and single blocks',(){
   final a=MentalChunksGiven.fromDirectTaskKey(first.key)!;expect([a.start,a.operand,a.subtract],[123,234,false]);expect(a.chunks,[200,30,4]);
   final b=MentalChunksGiven.fromDirectTaskKey('remediation:partialOperand:${next.key}')!;
   expect([b.start,b.operand,b.subtract],[786,243,true]);expect(b.chunks,[200,40,3]);
   expect(MentalChunksGiven.fromDirectTaskKey('plus:123:200')!.chunks,[200]);
   expect(MentalChunksGiven.fromDirectTaskKey('plus:10203:40302')!.chunks,[40000,300,2]);
   expect(MentalChunksGiven.fromDirectTaskKey('plus:347:286'),isNull);
   expect(MentalChunksGiven.fromDirectTaskKey('mental:+:123:234'),isNull);
 });
 for(final key in [first.key,next.key,'plus:10203:40302','plus:123:200']){
   testWidgets('320/200 direct help keeps own arithmetic open $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=MentalChunksGiven.fromDirectTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.partialOperand,taskKey:key,expected:0,
         methodKey:given.subtract?'subtraction:placeValueChunks':'addition:placeValueChunks')))));
     final path=tester.widget<WorkbookMentalPath>(find.byType(WorkbookMentalPath));
     expect(path.results,isEmpty);expect(path.chosen,isEmpty);expect(path.showChunks,isTrue);
     for(var i=0;i<given.chunks.length;i++){
       final tile=find.byKey(ValueKey('workbook-mental-line-$i'));
       await tester.ensureVisible(tile);await tester.pumpAndSettle();
       expect(find.descendant(of:tile,matching:find.text('${i==0?given.start:'?'} ${given.op} ${given.chunks[i]} = ?')),findsOneWidget);
       final rect=tester.getRect(tile);expect(rect.right,lessThanOrEqualTo(320.001));expect(rect.bottom,lessThanOrEqualTo(640.001));
       final text=find.descendant(of:tile,matching:find.byType(Text));
       final paragraph=tester.renderObject<RenderParagraph>(text);
       for(final glyph in RegExp(r'\S').allMatches(paragraph.text.toPlainText())){
         final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
         for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));}
       }
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('320/200 actual chunk targets and a single-block answer remain open',(tester)async{
   tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
   tester.platformDispatcher.textScaleFactorTestValue=2;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
   final plan=TouchInteractionPlan.forTask(mode:TrainingMode.practice,taskKey:'plus:123:200',answer:323,maxValue:1000,skipFirstArithmeticStep:true)!;
   int? answer;
   await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:TouchAnswerInteraction(plan:plan,onAnswer:(n)=>answer=n)))));
   final path=tester.widget<WorkbookMentalPath>(find.byType(WorkbookMentalPath));
   expect(path.results,isEmpty);expect(path.firstResultChecked,isFalse);
   expect(find.text('323'),findsNothing);
   final chunk=find.byKey(const ValueKey('touch-mental-chunk-200'));
   await tester.ensureVisible(chunk);await tester.pumpAndSettle();expect(chunk.hitTestable(),findsOneWidget);
   await tester.tap(chunk);await tester.pumpAndSettle();
   expect(find.text('123 + 200 = ?'),findsOneWidget);
   for(final digit in ['3','2','3']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);await tester.tap(submit);await tester.pumpAndSettle();
   expect(answer,323);expect(tester.takeException(),isNull);
 });
 testWidgets('Targeted first result is verified only after the actual checkpoint',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
     mode:TrainingMode.practice,targetTasks:1,targetCompetency:MicroCompetencyId.largeAdditionNoRegroup,exerciseGenerator:_FixedParts())));
   await tester.pumpAndSettle();
   final checkpoint=find.widgetWithText(FilledButton,'323');
   final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
   if(checkpoint.evaluate().isEmpty)await tester.scrollUntilVisible(checkpoint,200,scrollable:list);
   await tester.ensureVisible(checkpoint);await tester.pumpAndSettle();expect(checkpoint.hitTestable(),findsOneWidget);
   await tester.tap(checkpoint);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
   final second=find.byKey(const ValueKey('touch-mental-chunk-30'));
   if(second.evaluate().isEmpty)await tester.scrollUntilVisible(second,200,scrollable:list);
   await tester.ensureVisible(second);await tester.pumpAndSettle();expect(second.hitTestable(),findsOneWidget);
   final path=tester.widget<WorkbookMentalPath>(find.descendant(of:find.byKey(const ValueKey('touch-mental-path')),matching:find.byType(WorkbookMentalPath)));
   expect(path.chosen,[200]);expect(path.results,[323]);expect(path.firstResultChecked,isTrue);
   expect(find.text('357'),findsNothing);
   await tester.tap(second);await tester.pumpAndSettle();expect(find.text('323 + 30 = ?'),findsOneWidget);
 });
 testWidgets('Lerncheck alternative Eingabe retains source and own result',(tester)async{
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
   final path=tester.widget<WorkbookMentalPath>(find.byKey(const ValueKey('workbook-given-mental-path')));
   expect([path.given.start,path.given.operand],[123,234]);expect(path.results,isEmpty);expect(path.showChunks,isFalse);
   final grid=find.byKey(const ValueKey('number-pad-grid'));
   for(final digit in ['3','5','7']){
     final f=find.descendant(of:grid,matching:find.text(digit));
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf retains open direct path and unverified first block',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.partialOperand,mode:TrainingMode.practice,
     gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.practice,
       taskKey:'remediation:partialOperand:plus:123:234',prompt:'123 + 234 = ?',
       answer:357,maxAnswerValue:1000,hint:'Rechne in Stellenwertblöcken.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.partialOperand,preferredMode:TrainingMode.practice)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-direct-additive-path'));expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.text('123 + 200 = ?')),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final control=find.byKey(const ValueKey('touch-mental-chunk-200'));
   if(control.evaluate().isEmpty)await tester.scrollUntilVisible(control,200,scrollable:list);
   await tester.ensureVisible(control);await tester.pumpAndSettle();expect(control.hitTestable(),findsOneWidget);
 });
 for(final wrongBlock in [true,false]){
   testWidgets('Actual ${wrongBlock?'block order':'intermediate calculation'} error and independent direct subtraction',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:TrainingMode.mixed,targetTasks:2,exerciseGenerator:_FixedParts())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> key(String k)=>tap(find.byKey(ValueKey(k)));
     Future<void> feedback(String text)async{
       final f=find.textContaining(text);if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,150,scrollable:list);
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     }
     Future<void> answer(int n)async{
       for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
       await key('number-pad-submit');await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     if(wrongBlock){await key('touch-mental-chunk-30');await feedback('Du hast 30 gewählt');}
     await key('touch-mental-chunk-200');
     if(!wrongBlock){await key('touch-mental-step-343');await feedback('Du hast 343 gewählt');}
     await key('touch-mental-step-323');await key('touch-mental-chunk-30');await key('touch-mental-step-353');await key('touch-mental-chunk-4');await answer(357);
     await key('touch-mental-chunk-200');await key('touch-mental-step-586');
     await key('touch-mental-chunk-40');await key('touch-mental-step-546');await key('touch-mental-chunk-3');await answer(543);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.mixed);expect(session.total,2);expect(session.correctFirstTry,1);
     final errors=controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&e.taskKey.contains('process:')&&!e.correct);
     expect(errors,isNotEmpty);expect(errors.any((e)=>e.taskKey.contains(wrongBlock?'placeValueChunkOrder':'firstPlaceValueAddition')),isTrue);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
