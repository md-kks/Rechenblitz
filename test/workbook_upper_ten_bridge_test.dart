import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/guided_method.dart';
import 'package:rechenblitz/models/learning_methods.dart';
import 'package:rechenblitz/screens/training_screen.dart';
import 'package:flutter/rendering.dart';
import 'package:rechenblitz/models/ten_bridge_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_ten_bridge.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.practice,prompt:'47 + 38 = ?',answer:85,hint:'Nutze den Zehner.',key:'plus:47:38',maxAnswerValue:100);
const next=CurriculumExercise(mode:TrainingMode.minus,prompt:'73 − 38 = ?',answer:35,hint:'Nutze den Zehner.',key:'minus:73:38',maxAnswerValue:100);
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
 prompt:task.prompt,answer:task.answer,maxAnswerValue:100,choices:task.choices)];
}
void main(){
 setUp(()=>SharedPreferences.setMockInitialValues({}));
 test('Exact higher bridge keys and public local windows; other families remain separate',(){
   final a=TenBridgeGiven.fromTaskKey(first.key)!;expect([a.a,a.b,a.subtract,a.bridge,a.localMin,a.localMax],[47,38,false,50,40,60]);
   final b=TenBridgeGiven.fromTaskKey('remediation:tenBridge:${next.key}')!;
   expect([b.a,b.b,b.subtract,b.bridge,b.localMin,b.localMax],[73,38,true,70,60,80]);
   expect(b.complementStops,[38,40,70,73]);
   expect(TenBridgeGiven.fromTaskKey('plus:47:8')!.bridge,50);
   expect(TenBridgeGiven.fromTaskKey('minus:53:8')!.bridge,50);
   expect(TenBridgeGiven.fromTaskKey('plus:8:7')!.upperRange,isFalse);
   for(final key in ['plus:47:3','plus:42:3','minus:73:21','plus:347:286','mental:+:47:38','plus:98:7'])expect(TenBridgeGiven.fromTaskKey(key),isNull,reason:key);
 });
 for(final task in [first,next]){
   testWidgets('320/200 exact neutral ticks and open requested help ${task.key}',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     final given=TenBridgeGiven.fromTaskKey(task.key)!;
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:
       Column(children:[WorkbookTenBridge(given:given),LearningVisualAid(pattern:ErrorPattern.tenBridge,
         taskKey:task.key,expected:task.answer,methodKey:given.subtract?'subtraction:bridgeToTen':'addition:bridgeToTen',
         tenBridgeGivenVisible:true)])))));
     final ticks=find.byKey(const ValueKey('workbook-ten-bridge-ticks'));expect(ticks,findsOneWidget);
     final painter=tester.widget<CustomPaint>(ticks).painter! as TenBridgeTicksPainter;
     expect(painter.start,given.a);expect(painter.endpoint,isNull);expect([painter.lower,painter.upper,painter.tickStep],[given.localMin,given.localMax,1]);
     expect(find.text('Ausschnitt am Start: ${given.a}'),findsOneWidget);
     final positions=painter.tickPositions(tester.getSize(ticks).width);expect(positions,hasLength(21));
     for(var i=1;i<21;i++)expect(positions[i]-positions[i-1],closeTo((positions.last-positions.first)/20,.001));
     expect(find.text('${given.a} ${given.op} ? = ${given.bridge}'),findsOneWidget);
     expect(find.text('? + ? = ${given.b}'),findsOneWidget);
     expect(find.text('${given.bridge} ${given.op} ? = ?'),findsOneWidget);
     final aid=find.byKey(const ValueKey('help-ten-bridge-open'));
     expect(find.descendant(of:aid,matching:find.byKey(const ValueKey('workbook-ten-bridge-ticks'))),findsNothing);
     for(final f in find.descendant(of:aid,matching:find.byType(Text)).evaluate()){
       final paragraph=f.renderObject;
       if(paragraph is! RenderParagraph)continue;
       for(final glyph in RegExp(r'\S').allMatches(paragraph.text.toPlainText())){
         final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));expect(boxes,isNotEmpty);
         for(final box in boxes){expect(box.left,greaterThanOrEqualTo(-1));expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));expect(box.top,greaterThanOrEqualTo(-1));expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));}
       }
     }
     expect(tester.takeException(),isNull);
   });
 }
 for(final method in ['subtraction:complement','subtraction:takeAway']){
   testWidgets('320/200 $method uses an exact overview and open genuine steps',(tester)async{
     tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
     tester.platformDispatcher.textScaleFactorTestValue=2;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
     await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:LearningVisualAid(pattern:ErrorPattern.tenBridge,
       taskKey:next.key,expected:next.answer,methodKey:method,tenBridgeGivenVisible:true)))));
     final ticks=find.byKey(const ValueKey('workbook-ten-bridge-ticks'));
     final painter=tester.widget<CustomPaint>(ticks).painter as TenBridgeTicksPainter;
     expect([painter.lower,painter.upper,painter.tickStep],[0,100,10]);
     expect(painter.tickPositions(tester.getSize(ticks).width),hasLength(11));
     if(method.endsWith('complement')){
       expect([painter.start,painter.endpoint],[38,73]);
       for(final text in ['38 + ? = 40','40 + ? = 70','70 + ? = 73','? + ? + ? = ?'])expect(find.text(text),findsOneWidget);
     }else{
       expect([painter.start,painter.endpoint],[73,null]);
       expect(find.text('38 = 30 + ?'),findsOneWidget);expect(find.text('73 − 30 = ?'),findsOneWidget);
       expect(find.text('? − ? = ?'),findsNWidgets(2));expect(find.text('43'),findsNothing);
     }
     expect(find.text('35'),findsNothing);
     expect(tester.takeException(),isNull);
   });
 }
 test('Guided higher bridge methods retain complete actual choices without solved steps',(){
   final a=MathFact(a:47,b:38,operation:MathOperation.plus);
   final b=MathFact(a:73,b:38,operation:MathOperation.minus);
   final plus=GuidedMethodFactory.forTask(mode:TrainingMode.practice,taskKey:a.key,expected:85,preferences:const MethodPreferences(),fact:a);
   expect(plus.steps.first.choices[plus.steps.first.correctChoice!],'3');
   expect(plus.steps[1].choices[plus.steps[1].correctChoice!],'35');
   expect(plus.steps.last.instruction,isNot(contains('85')));
   for(final strategy in SubtractionStrategy.values){
     final guide=GuidedMethodFactory.forTask(mode:TrainingMode.minus,taskKey:b.key,expected:35,preferences:MethodPreferences(subtraction:strategy),fact:b);
     expect(guide.steps.last.instruction,isNot(contains('= 35')));
     expect(guide.steps.last.choices[guide.steps.last.correctChoice!],'35');
     if(strategy==SubtractionStrategy.takeAway){
       expect(guide.steps.first.instruction,'Rechne 73 − 30.');
       expect(guide.steps.first.choices[guide.steps.first.correctChoice!],'43');
       expect(guide.steps[1].instruction,isNot(contains('43')));
       expect(guide.steps[1].choices[guide.steps[1].correctChoice!],'40');
     }
     if(strategy==SubtractionStrategy.complement){
       expect(guide.steps.take(3).map((step)=>step.choices[step.correctChoice!]),['2','30','3']);
     }
   }
 });
 testWidgets('Short ordinary phone keeps keypad and explicit open figure, larger phone shows neutral figure',(tester)async{
   tester.view.devicePixelRatio=1;tester.view.physicalSize=const Size(320,568);
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   controller.facts=[MathFact(a:47,b:38,operation:MathOperation.plus)];
   await tester.pumpWidget(MaterialApp(home:TrainingScreen(controller:controller,mode:TrainingMode.practice,targetTasks:1,reviewEmphasis:true)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-ten-bridge')),findsNothing);
   final submit=find.byKey(const ValueKey('number-pad-submit'));expect(submit.hitTestable(),findsOneWidget);
   expect(tester.getRect(submit).bottom,lessThanOrEqualTo(568));
   final list=find.descendant(of:find.byKey(const ValueKey('training-scroll')),matching:find.byType(Scrollable)).first;
   expect(tester.state<ScrollableState>(list).position.maxScrollExtent,0);
   tester.view.physicalSize=const Size(412,915);await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-given-ten-bridge')),findsOneWidget);
   tester.view.physicalSize=const Size(320,568);await tester.pumpAndSettle();
   final help=find.byKey(const ValueKey('training-compact-bridge-help'));expect(find.byTooltip('Ich brauche Hilfe'),findsOneWidget);await tester.ensureVisible(help);await tester.pumpAndSettle();expect(help.hitTestable(),findsOneWidget);
   await tester.tap(help);await tester.pumpAndSettle();
   final visual=find.byKey(const ValueKey('help-show-visual'));
   if(visual.evaluate().isNotEmpty){await tester.ensureVisible(visual);await tester.pumpAndSettle();await tester.tap(visual);await tester.pumpAndSettle();}
   final aid=find.byKey(const ValueKey('help-ten-bridge-open'));
   expect(aid,findsOneWidget);expect(find.descendant(of:aid,matching:find.byKey(const ValueKey('workbook-ten-bridge-ticks'))),findsOneWidget);
   expect(find.text('50 + ? = ?'),findsOneWidget);
 });
 testWidgets('Targeted actual independent bridge and remainder choices',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   controller.facts=[MathFact(a:47,b:38,operation:MathOperation.plus)];
   await tester.pumpWidget(MaterialApp(home:TrainingScreen(controller:controller,mode:TrainingMode.practice,targetTasks:1,targetCompetency:MicroCompetencyId.additionTenBridge)));
   await tester.pumpAndSettle();
   Future<void> choice(String value)async{
     final f=find.widgetWithText(FilledButton,value);await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await tester.tap(f);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
   }
   await choice('2');expect(find.textContaining('Der Sprung ist noch zu kurz'),findsOneWidget);
   await choice('3');await choice('36');expect(find.textContaining('Ein Teil der zweiten Zahl wurde schon gerechnet'),findsOneWidget);
   await choice('35');
   for(final digit in ['8','5']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:700));await tester.pumpAndSettle();
   expect(controller.microObservations.where((e)=>!e.correct&&e.source==MicroEvidenceSource.independentStep&&e.taskKey.contains('plus:47:38')),hasLength(2));
 });
 testWidgets('Lerncheck neutral number line retains actual own answer',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final model=tester.widget<WorkbookTenBridge>(find.byKey(const ValueKey('workbook-given-ten-bridge')));
   expect(model.given.a,47);expect(model.given.b,38);expect(model.showHelp,isFalse);
   for(final digit in ['8','5']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:400));await tester.pumpAndSettle();
   expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
 });
 testWidgets('Förderentwurf retains single neutral source and open help',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.tenBridge,mode:TrainingMode.practice,
     gradeLevel:GradeLevel.second,numberRange:NumberRangeLevel.hundred,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.practice,
       taskKey:'remediation:tenBridge:plus:47:38',prompt:'47 + 38 = ?',answer:85,maxAnswerValue:100,hint:'Nutze den Zehner.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.tenBridge,preferredMode:TrainingMode.practice)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-ten-bridge-ticks')),findsOneWidget);
   expect(find.text('47 + ? = 50'),findsOneWidget);expect(find.text('50 + ? = ?'),findsOneWidget);
 });
 for(final stopped in [true,false]){
   testWidgets('Actual ${stopped?'stopped at ten':'wrong direction'} and independent subtraction',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.hundred;
     await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,mode:TrainingMode.mixed,targetTasks:2,exerciseGenerator:_FixedParts())));
     await tester.pumpAndSettle();
     final list=find.descendant(of:find.byKey(const ValueKey('curriculum-training-scroll')),matching:find.byType(Scrollable)).first;
     Future<void> tap(Finder f)async{
       if(f.evaluate().isEmpty){tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,200,scrollable:list);}
       await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
     }
     Future<void> answer(int n)async{
       for(final digit in '$n'.split(''))await tap(find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit)));
       await tap(find.byKey(const ValueKey('number-pad-submit')));await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
     }
     await answer(stopped?50:9);
     final f=find.textContaining(stopped?'Der Zehner ist nur der Zwischenstopp':'Prüfe die Rechenrichtung');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(85);await answer(35);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.mixed);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
