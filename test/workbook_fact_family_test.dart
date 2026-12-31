import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/fact_family_given.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_fact_family.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.factFamilies,prompt:'Wenn 7 + 5 = 12: Mit der passenden Umkehroperation kommst du zurück zu welcher Zahl?',answer:7,
 hint:'Suche die Gegenrechenart.',key:'family:+:7:5');
const next=StructuredExercise(mode:TrainingMode.factFamilies,prompt:'Wenn 6 × 4 = 24, dann ist 24 ÷ 4 = ?',answer:6,
 hint:'Suche die Gegenrechenart.',key:'family:x:6:4');
class _FixedFamilies extends StructuredExerciseGenerator{
 int count=0;
 @override
 StructuredExercise generate({required TrainingMode mode,required int maxValue,
 Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,bool transferEmphasis=false})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>[for(final task in [first,next])AssessmentTask(mode:task.mode,taskKey:task.key,
    prompt:task.prompt,answer:task.answer,maxAnswerValue:100)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Both existing family generators preserve answer but ask open start',(){
   final generator=StructuredExerciseGenerator();
   for(var i=0;i<80;i++){
     for(final target in [null,MicroCompetencyId.inverseRelationship]){
       final task=generator.generate(mode:TrainingMode.factFamilies,maxValue:100,
         gradeLevel:GradeLevel.second,targetCompetency:target);
       final given=FactFamilyGiven.fromTaskKey(task.key)!;
       expect(task.prompt,given.prompt);expect(task.prompt,startsWith('?'));
       expect(task.answer,int.parse(task.key.split(':')[2]));
       if(target!=null)expect(task.checkpoints.single.key,'inverseOperationChoice');
     }
   }
   expect(FactFamilyGiven.fromTaskKey('family:+:0:0')!.prompt,'? + 0 = 0. Welche Zahl fehlt?');
   expect(FactFamilyGiven.fromTaskKey('family:x:6:0'),isNull);
   expect(FactFamilyGiven.fromTaskKey('story:transfer:reverse:7:5'),isNull);
 });
 for(final key in ['family:+:7:5','family:x:6:4','family:+:54321:12345']){
   testWidgets('320/200 offene Aufgabenfamilie $key',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=FactFamilyGiven.fromTaskKey(key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       LearningVisualAid(pattern:ErrorPattern.inverseOperation,taskKey:key,expected:int.parse(key.split(':')[2]))))));
     final family=find.byType(WorkbookFactFamily);
     expect(family,findsOneWidget);
     expect(find.descendant(of:find.byKey(const ValueKey('workbook-family-missing')),matching:find.text('?')),findsOneWidget);
     expect(find.descendant(of:find.byKey(const ValueKey('workbook-family-known')),matching:find.text('${given.operand}')),findsOneWidget);
     expect(find.descendant(of:find.byKey(const ValueKey('workbook-family-total')),matching:find.text('${given.result}')),findsOneWidget);
     expect(find.text(key.split(':')[2]),findsNothing);
     for(final id in ['total','missing','known']){
       final tile=find.byKey(ValueKey('workbook-family-$id'));
       await tester.ensureVisible(tile);await tester.pumpAndSettle();
       final rect=tester.getRect(tile);expect(rect.right,lessThanOrEqualTo(320.001));expect(rect.bottom,lessThanOrEqualTo(640.001));
     }
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck Fallback behält offene Startzahl',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(find.byType(WorkbookFactFamily),findsOneWidget);
   expect(find.text(first.prompt),findsNothing);
   expect(find.text('? + 5 = 12. Welche Zahl fehlt?'),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookFactFamily>(find.byKey(const ValueKey('workbook-given-fact-family')));
   expect([visual.given.operand,visual.given.result],[5,12]);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,100);
   expect(find.text(first.prompt),findsNothing);
   final grid=find.byKey(const ValueKey('number-pad-grid'));
   for(final digit in '7'.split('')){
     final key=find.descendant(of:grid,matching:find.text(digit));
     await tester.ensureVisible(key);await tester.pumpAndSettle();expect(key.hitTestable(),findsOneWidget);
     await tester.tap(key);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf ersetzt alten verratenden Text und zeigt neutrale Familie',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;
   controller.numberRange=NumberRangeLevel.twenty;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.inverseOperation,mode:TrainingMode.factFamilies,
     gradeLevel:GradeLevel.second,numberRange:NumberRangeLevel.twenty,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.factFamilies,
       taskKey:'remediation:inverseOperation:family:+:7:5',prompt:'Wenn 7 + 5 = 12, rechne zurück.',
       answer:7,maxAnswerValue:20,hint:'Suche die Gegenoperation.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.inverseOperation,preferredMode:TrainingMode.factFamilies)));
   await tester.pumpAndSettle();
   expect(find.text('Wenn 7 + 5 = 12, rechne zurück.'),findsNothing);
   final aid=find.byKey(const ValueKey('help-fact-family'));expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.text('7')),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final input=find.byKey(const ValueKey('touch-family-operation-0'));
   await tester.scrollUntilVisible(input,200,scrollable:list);await tester.pumpAndSettle();
   expect(input.hitTestable(),findsOneWidget);
   expect(find.byKey(const ValueKey('touch-family-operation-checked')),findsNothing);
   await tester.tap(input);await tester.pumpAndSettle();
   final digit=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text('7'));
   if(digit.evaluate().isEmpty)await tester.scrollUntilVisible(digit,200,scrollable:list);
   await tester.ensureVisible(digit);await tester.pumpAndSettle();expect(digit.hitTestable(),findsOneWidget);
   await tester.tap(digit);await tester.pumpAndSettle();
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final feedback=find.textContaining('in die Vorwärtsrichtung');
   if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
   await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
 });
 for(final (relation,number,message) in [(0,7,'in die Vorwärtsrichtung'),(1,17,'passt zur Vorwärtsrechnung')]){
   testWidgets('Umkehraufgabe $relation / $number: echte Fehlerhilfe, Korrektur und Folgeaufgabe',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;
     controller.numberRange=NumberRangeLevel.twenty;
     await tester.pumpWidget(MaterialApp(home:StructuredTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedFamilies())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('structured-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int choice,int number)async{
       await tap(find.byKey(ValueKey('touch-family-operation-$choice')));
       final grid=find.byKey(const ValueKey('number-pad-grid'));
       for(final digit in '$number'.split(''))await tap(find.descendant(of:grid,matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));
     }
     expect(find.text(first.prompt),findsNothing);
     expect(find.descendant(of:find.byKey(const ValueKey('touch-family-forward')),matching:find.text('7')),findsNothing);
     await answer(relation,number);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
     await answer(relation,number);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-fact-family'));expect(aid,findsOneWidget);
     final model=tester.widget<WorkbookFactFamily>(find.descendant(of:aid,matching:find.byType(WorkbookFactFamily)));
     expect([model.given.operand,model.given.result],[5,12]);
     expect(find.descendant(of:aid,matching:find.text('7')),findsNothing);
     await answer(1,7);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(1,6);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==first.mode);
     expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
     expect(controller.coreTrainingSessionProgress,isNull);
     final assisted=controller.microObservations.where((e)=>e.taskKey==first.key&&e.correct);
     final independent=controller.microObservations.where((e)=>e.taskKey==next.key&&e.correct);
     expect(assisted,isNotEmpty);expect(assisted.every((e)=>e.usedHelp),isTrue);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
