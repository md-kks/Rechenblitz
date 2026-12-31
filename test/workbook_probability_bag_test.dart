import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/probability_bag_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_probability_bag.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.probability,prompt:'Im Beutel liegen 7 rote und 4 blaue Kugeln. Was stimmt?',
 answer:0,hint:'Vergleiche die Anzahlen.',key:'prob:bag:kugeln:7:4',choices:ProbabilityBagGiven.choices);
const next=CurriculumExercise(mode:TrainingMode.probability,prompt:'Im Beutel liegen 5 rote und 5 blaue Spielsteine. Was stimmt?',
 answer:2,hint:'Vergleiche die Anzahlen.',key:'prob:bag:spielsteine:5:5',choices:ProbabilityBagGiven.choices);
class _FixedBags extends CurriculumExerciseGenerator{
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
 test('Beutel-Givens stammen vom öffentlichen Key und Fehlwahl aus dem tatsächlichen Choice-Text',(){
   final bag=ProbabilityBagGiven.fromTaskKey(first.key)!;expect([bag.red,bag.blue],[7,4]);
   expect(bag.circles,isTrue);expect(ProbabilityBagGiven.fromTaskKey(next.key)!.circles,isFalse);
   expect(ProbabilityBagGiven.fromTaskKey('prob:bag:kugeln:0:20'),isNull);
   String? hint(int actual)=>ErrorClassifier.firstResponseHintForAttempt(mode:first.mode,taskKey:first.key,
     expected:1,actual:actual,pattern:ErrorPattern.probabilityReasoning,
     probabilityBagChoices:['gleich wahrscheinlich','Rot wahrscheinlicher','Blau wahrscheinlicher']);
   expect(hint(0),contains('Gleichstand gewählt'));expect(hint(2),contains('Anzahl, nicht die Lage'));
 });
 for(final task in [first,next]){
   testWidgets('320/200: gleiche echte Stücke und ausgerichtete Paarung ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final bag=ProbabilityBagGiven.fromTaskKey(task.key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:WorkbookProbabilityBag(given:bag))));
     final red0=tester.getRect(find.byKey(const ValueKey('workbook-bag-red-0')));
     final blue0=tester.getRect(find.byKey(const ValueKey('workbook-bag-blue-0')));
     expect(red0.left,blue0.left);expect(red0.size,blue0.size);
     for(final (color,count) in [('red',bag.red),('blue',bag.blue)]){
       for(var i=0;i<count;i++){
         final f=find.byKey(ValueKey('workbook-bag-$color-$i'));
         final rect=tester.getRect(f);expect(rect.size,red0.size);
         expect(rect.right,lessThanOrEqualTo(320.001));
         if(i<bag.red&&i<bag.blue)expect(rect.left,
           tester.getRect(find.byKey(ValueKey('workbook-bag-${color=='red'?'blue':'red'}-$i'))).left);
       }
       expect(find.byKey(ValueKey('workbook-bag-$color-$count')),findsNothing);
     }
     expect(find.text('Rot wahrscheinlicher'),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Lerncheck klassische Wahl zeigt dieselben Beutelmengen',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final initial=tester.widget<WorkbookProbabilityBag>(find.byType(WorkbookProbabilityBag)).given;
   expect([initial.red,initial.blue],[7,4]);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final actual=tester.widget<WorkbookProbabilityBag>(find.byKey(const ValueKey('workbook-given-probability-bag'))).given;
   expect([actual.red,actual.blue],[initial.red,initial.blue]);expect(actual.kind,initial.kind);
   expect(find.byType(LearningVisualAid),findsNothing);
   final choice=find.byKey(const ValueKey('assessment-choice-0'));
   await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
   expect(choice.hitTestable(),findsOneWidget);await tester.tap(choice);await tester.pumpAndSettle();
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält echte Mengen und kompakte offene Hilfe',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.probabilityReasoning,mode:TrainingMode.probability,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.probability,
       taskKey:'remediation:probabilityReasoning:prob:bag:kugeln:7:4',prompt:'7 rote und 4 blaue Kugeln.',
       answer:0,maxAnswerValue:20,hint:'Vergleiche die Anzahlen.',choices:ProbabilityBagGiven.choices)],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.probabilityReasoning,preferredMode:TrainingMode.probability)));
   await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('help-probability-bag'));
   expect(help,findsOneWidget);
   expect(find.descendant(of:help,matching:find.byType(WorkbookProbabilityBag)),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final bag=find.byType(WorkbookProbabilityBag);
   await tester.scrollUntilVisible(bag,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<WorkbookProbabilityBag>(bag).given.red,7);
   expect(tester.widget<WorkbookProbabilityBag>(bag).given.blue,4);
   expect(tester.takeException(),isNull);
 });
 for(final (wrong,message) in [(2,'Gleichstand gewählt'),(1,'Anzahl, nicht die Lage')]){
   testWidgets('Beutel $wrong: eigene Wahl, gezielte Hilfe, Korrektur und unabhängige Folgeübung',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedBags())));
     await tester.pumpAndSettle();
     Future<void> tap(Finder f)async{
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int choice)=>tap(find.byKey(ValueKey('touch-bag-target-$choice')));
     final marker=find.byKey(const ValueKey('touch-bag-marker'));
     expect(tester.widget<Draggable<int>>(marker).data,-1);
     await answer(wrong);expect(find.textContaining(message),findsOneWidget);
     await answer(wrong);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-probability-bag'));expect(aid,findsOneWidget);
     expect(find.descendant(of:aid,matching:find.byType(WorkbookProbabilityBag)),findsNothing);
     expect(find.descendant(of:aid,matching:find.text('Rot: ?     Blau: ?')),findsOneWidget);
     await answer(0);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(2);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==first.mode);
     expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
     expect(controller.coreTrainingSessionProgress,isNull);
     expect(controller.diagnostics.singleWhere((e)=>e.taskKey==first.key).actual,wrong);
     final assisted=controller.microObservations.where((e)=>e.taskKey==first.key&&e.correct);
     final independent=controller.microObservations.where((e)=>e.taskKey==next.key&&e.correct);
     expect(assisted,isNotEmpty);expect(assisted.every((e)=>e.usedHelp),isTrue);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
     expect(tester.takeException(),isNull);
   });
 }
}
