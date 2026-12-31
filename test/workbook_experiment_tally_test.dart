import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/experiment_comparison_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_experiment_tally.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.probability,prompt:'30 Versuche: Rot 18-mal, Blau 12-mal. Was beschreibt die Beobachtung richtig?',
 answer:0,hint:'Vergleiche die beobachteten Häufigkeiten.',key:'prob:experiment:compare:30:18:12',choices:ExperimentComparisonGiven.choices);
const next=CurriculumExercise(mode:TrainingMode.probability,prompt:'20 Versuche: Rot 10-mal, Blau 10-mal. Was beschreibt die Beobachtung richtig?',
 answer:2,hint:'Vergleiche die beobachteten Häufigkeiten.',key:'prob:experiment:compare:20:10:10',choices:ExperimentComparisonGiven.choices);
class _FixedExperiments extends CurriculumExerciseGenerator{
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
 test('Exact historical aggregate counts and reordered choice-text feedback',(){
   final given=ExperimentComparisonGiven.fromTaskKey(first.key)!;
   expect([given.trials,given.red,given.blue],[30,18,12]);
   expect(ExperimentComparisonGiven.tallyGroups(18),[5,5,5,3]);
   expect(ExperimentComparisonGiven.tallyGroups(12),[5,5,2]);
   expect(ExperimentComparisonGiven.fromTaskKey('prob:experiment:compare:20:18:12'),isNull);
   expect(ExperimentComparisonGiven.fromTaskKey('prob:experiment:relative:20:12'),isNull);
   String? hint(int value)=>ErrorClassifier.firstResponseHintForAttempt(mode:first.mode,taskKey:first.key,
     expected:1,actual:value,pattern:ErrorPattern.probabilityReasoning,
     probabilityExperimentChoices:['beide gleich oft','Rot kam häufiger vor','Blau kam häufiger vor']);
   expect(hint(0),contains('gleiche Häufigkeit gewählt'));
   expect(hint(2),contains('beiden Farbnamen'));
 });
 for(final given in [const ExperimentComparisonGiven(40,36,4),const ExperimentComparisonGiven(30,18,12),const ExperimentComparisonGiven(20,10,10)]){
   testWidgets('320/200 exakt gleiche Fünfergruppen ${given.red}/${given.blue}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:Padding(padding:const EdgeInsets.all(24),
       child:WorkbookExperimentTally(given:given))))));
     final ref=tester.getRect(find.byKey(const ValueKey('workbook-experiment-rot-group-0')));
     for(final (name,count) in [('rot',given.red),('blau',given.blue)]){
       final groups=ExperimentComparisonGiven.tallyGroups(count);
       var total=0;
       for(var i=0;i<groups.length;i++){
         final f=find.byKey(ValueKey('workbook-experiment-$name-group-$i'));
         final shape=tester.widget<CustomPaint>(f).painter as WorkbookTallyGroupPainter;
         expect(shape.count,groups[i]);expect(shape.crossingStroke,groups[i]==5);
         total+=shape.verticalStrokes+(shape.crossingStroke?1:0);
         final rect=tester.getRect(f);expect(rect.width,closeTo(ref.width,.001));
         expect(rect.left,closeTo(ref.left+ref.width*i,.001));expect(rect.right,lessThanOrEqualTo(320.001));
       }
       expect(total,count);
       expect(find.byKey(ValueKey('workbook-experiment-$name-group-${groups.length}')),findsNothing);
     }
     expect(find.text('Rot kam häufiger vor'),findsNothing);
     // Same scroll parent as the production task, and every group must be
     // physically reachable even with the very large test-font metrics.
     for(final (name,count) in [('rot',given.red),('blau',given.blue)]){
       for(var i=0;i<ExperimentComparisonGiven.tallyGroups(count).length;i++){
         final f=find.byKey(ValueKey('workbook-experiment-$name-group-$i'));
         await tester.ensureVisible(f);await tester.pumpAndSettle();
         final rect=tester.getRect(f);
         expect(rect.top,greaterThanOrEqualTo(-.001));expect(rect.bottom,lessThanOrEqualTo(640.001));
       }
     }
     final note=find.text('5 Striche = 1 Gruppe. Nur diese Versuche.');
     await tester.ensureVisible(note);await tester.pumpAndSettle();
     expect(tester.getRect(note).bottom,lessThanOrEqualTo(640.001));
     expect(tester.takeException(),isNull);
   });
 }
 testWidgets('Standalone visual help carries true tally and open comparison',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
     LearningVisualAid(pattern:ErrorPattern.probabilityReasoning,taskKey:'prob:experiment:compare:30:18:12',expected:0)))));
   expect(find.byType(WorkbookExperimentTally),findsOneWidget);
   expect(find.text('18 Rot   ?   12 Blau'),findsOneWidget);
   expect(find.text('Rot kam häufiger vor'),findsNothing);
 });
 testWidgets('Lerncheck klassische Wahl zeigt dieselben Beobachtungen',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final initial=tester.widget<WorkbookExperimentTally>(find.byType(WorkbookExperimentTally)).given;
   expect([initial.red,initial.blue],[18,12]);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,200,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final actual=tester.widget<WorkbookExperimentTally>(find.byKey(const ValueKey('workbook-given-experiment-tally'))).given;
   expect([actual.red,actual.blue],[initial.red,initial.blue]);expect(actual.trials,initial.trials);
   expect(find.byType(LearningVisualAid),findsNothing);
   final choice=find.byKey(const ValueKey('assessment-choice-0'));
   await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
   expect(choice.hitTestable(),findsOneWidget);await tester.tap(choice);await tester.pumpAndSettle();
   await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf behält Beobachtungen und kompakte offene Hilfe',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.probabilityReasoning,mode:TrainingMode.probability,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.probability,
       taskKey:'remediation:probabilityReasoning:prob:experiment:compare:30:18:12',prompt:'30 Versuche: Rot 18-mal, Blau 12-mal.',
       answer:0,maxAnswerValue:20,hint:'Vergleiche die beobachteten Häufigkeiten.',choices:ExperimentComparisonGiven.choices)],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.probabilityReasoning,preferredMode:TrainingMode.probability)));
   await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('help-probability-experiment'));
   expect(help,findsOneWidget);
   expect(find.descendant(of:help,matching:find.byType(WorkbookExperimentTally)),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final bag=find.byType(WorkbookExperimentTally);
   await tester.scrollUntilVisible(bag,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<WorkbookExperimentTally>(bag).given.red,18);
   expect(tester.widget<WorkbookExperimentTally>(bag).given.blue,12);
   expect(tester.takeException(),isNull);
 });
 for(final (wrong,message) in [(2,'gleiche Häufigkeit gewählt'),(1,'beiden Farbnamen')]){
   testWidgets('Experiment $wrong: eigene Wahl, gezielte Hilfe, Korrektur und unabhängige Folgeübung',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedExperiments())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int choice)=>tap(find.byKey(ValueKey('touch-experiment-target-$choice')));
     final marker=find.byKey(const ValueKey('touch-experiment-marker'));
     expect(tester.widget<Draggable<int>>(marker).data,-1);
     await answer(wrong);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     final feedback=find.textContaining(message);
     if(feedback.evaluate().isEmpty)await tester.scrollUntilVisible(feedback,200,scrollable:list);
     await tester.ensureVisible(feedback);await tester.pumpAndSettle();expect(feedback.hitTestable(),findsOneWidget);
     await answer(wrong);
     tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
     await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-probability-experiment'));expect(aid,findsOneWidget);
     expect(find.descendant(of:aid,matching:find.byType(WorkbookExperimentTally)),findsNothing);
     expect(find.descendant(of:aid,matching:find.text('18 Rot   ?   12 Blau')),findsOneWidget);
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
