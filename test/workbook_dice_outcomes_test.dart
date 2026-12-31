import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/dice_event_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_dice_outcomes.dart';
import 'package:shared_preferences/shared_preferences.dart';

const choices=['sicher','möglich','unmöglich'];
const first=CurriculumExercise(mode:TrainingMode.probability,prompt:'Normaler Würfel: Es fällt eine 4.',
 answer:1,hint:'Prüfe alle sechs Würfelseiten.',key:'prob:possible:face:4',choices:choices);
const next=CurriculumExercise(mode:TrainingMode.probability,prompt:'Normaler Würfel: Es fällt eine 9.',
 answer:2,hint:'Prüfe alle sechs Würfelseiten.',key:'prob:impossible:face:9',choices:choices);
class _FixedDice extends CurriculumExerciseGenerator{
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
 prompt:task.prompt,answer:task.answer,maxAnswerValue:20,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Alle Würfelereignisse, exakte Augen und explizite Leermenge',(){
   for(final (key,matching) in [('prob:sure:below:9',{0,1,2,3,4,5}),('prob:possible:face:4',{3}),('prob:impossible:face:9',<int>{})]){
     expect(DiceEventGiven.fromTaskKey(key)!.matchingIndexes,matching);
   }
   for(var face=1;face<=6;face++){
     final p=WorkbookDicePipPainter.positions(face);
     expect(p.length,face);expect(p.toSet().length,face);
   }
   expect(DiceEventGiven.fromTaskKey('prob:bag:kugeln:7:4'),isNull);
   final hint=ErrorClassifier.firstResponseHintForAttempt(mode:first.mode,taskKey:next.key,
      expected:2,actual:0,pattern:ErrorPattern.probabilityReasoning,
      observedDiceIndexes:{},observedDiceNone:false);
   expect(hint,contains('noch kein Ergebnis markiert'));
 });
 testWidgets('320/200: sechs neutrale exakte Würfelflächen und unbeschnittene Zahlenglyphen',(tester)async{
   tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
   tester.platformDispatcher.textScaleFactorTestValue=2;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:Padding(padding:EdgeInsets.all(24),
     child:WorkbookDiceOutcomes()))));
   for(var face=1;face<=6;face++){
     final tile=find.byKey(ValueKey('workbook-dice-face-$face'));
     final pip=find.byKey(ValueKey('workbook-dice-pips-$face'));
     final painter=tester.widget<CustomPaint>(pip).painter as WorkbookDicePipPainter;
     expect(painter.face,face);expect(tester.getRect(tile).right,lessThanOrEqualTo(320.001));
     final label=find.descendant(of:tile,matching:find.text('$face'));
     final paragraph=tester.renderObject<RenderParagraph>(label);
     final boxes=paragraph.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:1));
     expect(boxes,isNotEmpty);
     // Allow the same subpixel font-metric overhang as the catalog audit,
     // while checking all four edges of the actual rendered glyph bounds.
     for(final box in boxes){
       expect(box.left,greaterThanOrEqualTo(-1));
       expect(box.top,greaterThanOrEqualTo(-1));
       expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
       expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
     }
   }
   expect(find.text('möglich'),findsNothing);
   expect(tester.widget<WorkbookDiceOutcomes>(find.byType(WorkbookDiceOutcomes)).selected,isEmpty);
   expect(tester.takeException(),isNull);
 });
 testWidgets('Lerncheck klassische Wahl zeigt dieselben sechs Würfelflächen',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final initial=tester.widget<WorkbookDiceOutcomes>(find.byType(WorkbookDiceOutcomes));
   expect(initial.selected,isEmpty);expect(initial.interactive,isTrue);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final actual=tester.widget<WorkbookDiceOutcomes>(find.byKey(const ValueKey('workbook-given-dice-outcomes')));
   expect(actual.selected,isEmpty);expect(actual.interactive,isFalse);
   for(var face=1;face<=6;face++)expect(find.byKey(ValueKey('workbook-dice-pips-$face')),findsOneWidget);
   expect(find.byType(LearningVisualAid),findsNothing);
   final choice=find.byKey(const ValueKey('assessment-choice-1'));
   await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
   expect(choice.hitTestable(),findsOneWidget);await tester.tap(choice);await tester.pumpAndSettle();
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält sechs Würfelflächen und offene Hilfe',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.probabilityReasoning,mode:TrainingMode.probability,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.probability,
       taskKey:'remediation:probabilityReasoning:prob:possible:face:4',prompt:'Normaler Würfel: Es fällt eine 4.',
       answer:1,maxAnswerValue:20,hint:'Prüfe jede Seite.',choices:choices)],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.probabilityReasoning,preferredMode:TrainingMode.probability)));
   await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('help-probability-sample-space'));
   expect(help,findsOneWidget);
   expect(find.descendant(of:help,matching:find.byType(WorkbookDiceOutcomes)),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final bag=find.byKey(const ValueKey('touch-probability-face-3'));
   await tester.scrollUntilVisible(bag,200,scrollable:list);await tester.pumpAndSettle();
   expect(bag.hitTestable(),findsOneWidget);
   expect(tester.takeException(),isNull);
 });
 for(final (wrong,message) in [([2],'Einige passende Seiten fehlen'),([3,4],'auch Ergebnisse markiert')]){
   testWidgets('Würfel $wrong: echte Markierung, gezielte Hilfe, Korrektur und unabhängige Leermenge',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedDice())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> mark(int i)=>tap(find.byKey(ValueKey('touch-probability-face-$i')));
     final submit=find.byKey(const ValueKey('touch-probability-submit'));
     for(final i in wrong)await mark(i);
     await tap(submit);expect(find.textContaining(message),findsOneWidget);
     await tap(submit);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-probability-sample-space'));expect(aid,findsOneWidget);
     final neutral=tester.widget<WorkbookDiceOutcomes>(find.descendant(of:aid,matching:find.byType(WorkbookDiceOutcomes)));
     expect(neutral.selected,isEmpty);expect(neutral.interactive,isFalse);
     expect(find.descendant(of:aid,matching:find.text('möglich')),findsNothing);
     for(final i in wrong.where((i)=>i!=3))await mark(i);
     if(!wrong.contains(3))await mark(3);
     await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await tap(find.byKey(const ValueKey('touch-probability-none')));
     await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
