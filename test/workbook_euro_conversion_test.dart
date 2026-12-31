import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/length_conversion_given.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_length_conversion.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.advancedMeasures,prompt:'4 € sind wie viele Cent?',answer:400,
 hint:'1 € = 100 ct.',key:'money:euro:4',answerSuffix:'ct',maxAnswerValue:5000);
const next=CurriculumExercise(mode:TrainingMode.advancedMeasures,prompt:'7 € sind wie viele Cent?',answer:700,
 hint:'1 € = 100 ct.',key:'money:euro:7',answerSuffix:'ct',maxAnswerValue:5000);
class _FixedMoney extends CurriculumExerciseGenerator{
 int count=0;
 @override
 CurriculumExercise generate({required TrainingMode mode,required GradeLevel gradeLevel,
 required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency})
 =>count++==0?first:next;
}
class _FixedAssessment extends AssessmentGenerator{
 @override
 List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
 =>const [
   AssessmentTask(mode:TrainingMode.advancedMeasures,taskKey:'money:euro:3',prompt:'3 € sind wie viele Cent?',
     answer:300,maxAnswerValue:300,answerSuffix:'ct'),
   AssessmentTask(mode:TrainingMode.advancedMeasures,taskKey:'money:euro:4',prompt:'4 € sind wie viele Cent?',
     answer:400,maxAnswerValue:5000,answerSuffix:'ct'),
 ];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Euro-Cent retains original relation IDs and fixed public range',(){
   for(final source in [1,4,50]){
     final key='money:euro:$source';
     final given=UnitConversionGiven.fromTaskKey(key)!;
     expect(given.units,['€','ct']);expect(given.operation,'×');expect(given.factor,100);
     final plan=TouchInteractionPlan.forTask(mode:TrainingMode.advancedMeasures,taskKey:key,
       answer:source*100,maxValue:source*100,answerSuffix:'ct')!;
     expect(plan.maxValue,10000);expect(plan.answerChoices,['÷ 100','× 10','× 100']);
     expect(plan.correctSelectionIndexes,[2]);
   }
   expect(UnitConversionGiven.fromTaskKey('money:add:euro:2:4'),isNull);
   expect(UnitConversionGiven.fromTaskKey('money:convert:euro-cent:4'),isNull);
   final structured=TouchInteractionPlan.forTask(mode:TrainingMode.money,
     taskKey:'money:convert:euro-cent:4',answer:400,maxValue:400,answerSuffix:'ct')!;
   expect(structured.kind,TouchInteractionKind.moneyComposer);
   expect(structured.maxValue,1000);expect(structured.denominations,[100]);
 });
 testWidgets('Zehn gleich große 10-Cent-Referenzmünzen, offene Zielstation 320/200',(tester)async{
   tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
   tester.platformDispatcher.textScaleFactorTestValue=2;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
     LearningVisualAid(pattern:ErrorPattern.unitConversion,taskKey:'money:euro:4',expected:400)))));
   expect(find.text('4 €'),findsOneWidget);expect(find.text('? ct'),findsOneWidget);
   expect(find.text('× 100'),findsOneWidget);expect(find.text('400 ct'),findsNothing);
   expect(find.byType(WorkbookThousandReference),findsNothing);
   final sizes=<Size>[];
   final centers=<Offset>[];
   for(var i=0;i<10;i++){
     final coin=find.byKey(ValueKey('workbook-euro-ten-cent-$i'));
     final rect=tester.getRect(coin);sizes.add(rect.size);centers.add(rect.center);
     expect(rect.right,lessThanOrEqualTo(320.001));expect(rect.width,closeTo(rect.height,.001));
     final label=find.descendant(of:coin,matching:find.text('10\nct'));
     expect(label,findsOneWidget);
     final paragraph=tester.renderObject<RenderParagraph>(label);
     final boxes=paragraph.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:5));
     expect(boxes,isNotEmpty);
     for(final box in boxes){
       expect(box.left,greaterThanOrEqualTo(-.001));
       expect(box.top,greaterThanOrEqualTo(-.001));
       expect(box.right,lessThanOrEqualTo(paragraph.size.width+.001));
       expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+.001));
     }
   }
   for(final size in sizes){expect(size.width,closeTo(sizes.first.width,.001));}
   for(var row=0;row<5;row++){
     expect(centers[2*row].dy,closeTo(centers[2*row+1].dy,.001));
     expect(centers[2*row].dx,closeTo(centers.first.dx,.001));
     expect(centers[2*row+1].dx,closeTo(centers[1].dx,.001));
     if(row>0)expect(centers[2*row].dy,greaterThan(centers[2*(row-1)].dy));
   }
   expect(find.byKey(const ValueKey('workbook-euro-ten-cent-10')),findsNothing);
   expect(tester.takeException(),isNull);
 });
 testWidgets('Zehnerstruktur bei 412/100: genau zwei Fünferreihen',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
     LearningVisualAid(pattern:ErrorPattern.unitConversion,taskKey:'money:euro:4',expected:400)))));
   final rects=[for(var i=0;i<10;i++)tester.getRect(find.byKey(ValueKey('workbook-euro-ten-cent-$i')))];
   for(var i=0;i<10;i++){
     expect(rects[i].width,closeTo(rects.first.width,.001));
     expect(rects[i].height,closeTo(rects.first.height,.001));
     expect(rects[i].center.dy,closeTo(rects[i<5?0:5].center.dy,.001));
     expect(rects[i].center.dx,closeTo(rects[i%5].center.dx,.001));
     if(i%5>0)expect(rects[i].left,greaterThan(rects[i-1].right));
   }
   expect(rects[5].top,greaterThan(rects.first.bottom));
   expect(rects.last.right,lessThanOrEqualTo(412.001));
   expect(find.text('400 ct'),findsNothing);
   expect(tester.takeException(),isNull);
 });
 testWidgets('Lerncheck klassische Wahl bewahrt offene Geldbeziehung und Antwortgrenze',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   expect(tester.widget<WorkbookUnitConversion>(find.byType(WorkbookUnitConversion)).reference,isFalse);
   expect(find.byType(WorkbookEuroReference),findsNothing);
   final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
   final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
   await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
   expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
   tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookUnitConversion>(find.byKey(const ValueKey('workbook-given-unit-conversion')));
   expect(visual.given.units,['€','ct']);expect(visual.reference,isFalse);
   final pad=find.byType(NumberAnswerPad);
   await tester.scrollUntilVisible(pad,200,scrollable:list);await tester.pumpAndSettle();
   expect(tester.widget<NumberAnswerPad>(pad).maxValue,10000);
   for(final d in ['3','0','0']){
     final digit=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(d));
     await tester.ensureVisible(digit);await tester.pumpAndSettle();expect(digit.hitTestable(),findsOneWidget);
     await tester.tap(digit);await tester.pumpAndSettle();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));
   await tester.ensureVisible(submit);await tester.pumpAndSettle();expect(submit.hitTestable(),findsOneWidget);
   await tester.tap(submit);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf Euro-Cent behält echte Einheit und Referenz',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
   controller.numberRange=NumberRangeLevel.thousand;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.unitConversion,mode:TrainingMode.advancedMeasures,
     gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.advancedMeasures,
       taskKey:'remediation:unitConversion:money:euro:4',prompt:'4 € sind wie viele Cent?',
       answer:400,maxAnswerValue:400,hint:'1 € = 100 ct.',answerSuffix:'ct')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
     pattern:ErrorPattern.unitConversion,preferredMode:TrainingMode.advancedMeasures)));
   await tester.pumpAndSettle();
   final aid=find.byKey(const ValueKey('help-unit-conversion'));
   expect(aid,findsOneWidget);
   expect(find.descendant(of:aid,matching:find.byType(WorkbookEuroReference)),findsOneWidget);
   final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
   final input=find.byKey(const ValueKey('touch-conversion-relation'));
   await tester.scrollUntilVisible(input,220,scrollable:list);await tester.pumpAndSettle();
   final visual=tester.widget<WorkbookUnitConversion>(input);
   expect(visual.given.units,['€','ct']);expect(visual.given.source,4);expect(visual.reference,isFalse);
   expect(tester.takeException(),isNull);
 });
 for(final (relation,number,message) in [(0,400,'Rechenrichtung passt noch nicht'),(1,40,'wie viele Cent zu einem ganzen Euro gehören')]){
   testWidgets('Geld $relation / $number: echte Fehlerhilfe, eigene Korrektur und Folgeumrechnung',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
     controller.numberRange=NumberRangeLevel.thousand;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
       mode:first.mode,targetTasks:2,exerciseGenerator:_FixedMoney())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){
         await tester.scrollUntilVisible(f,220,scrollable:list);
       }
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
       await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int choice,int number)async{
       await tap(find.byKey(ValueKey('touch-conversion-choice-$choice')));
       final grid=find.byKey(const ValueKey('number-pad-grid'));
       for(final digit in '$number'.split(''))await tap(find.descendant(of:grid,matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));
     }
     await answer(relation,number);expect(find.textContaining(message),findsOneWidget);
     await answer(relation,number);await tap(find.byKey(const ValueKey('help-show-visual')));
     final aid=find.byKey(const ValueKey('help-unit-conversion'));expect(aid,findsOneWidget);
     final model=tester.widget<WorkbookUnitConversion>(find.descendant(of:aid,matching:find.byType(WorkbookUnitConversion)));
     expect(model.reference,isTrue);expect(model.given.stepFactors,[100]);
     expect(find.descendant(of:aid,matching:find.text('400 ct')),findsNothing);
     expect(find.descendant(of:aid,matching:find.byKey(const ValueKey('workbook-euro-reference'))),findsOneWidget);
     await answer(2,400);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     expect(aid,findsNothing);
     await answer(2,700);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
