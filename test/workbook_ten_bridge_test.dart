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

const first=CurriculumExercise(mode:TrainingMode.practice,prompt:'8 + 7 = ?',answer:15,hint:'Nutze den Zehner.',key:'plus:8:7',maxAnswerValue:20);
const next=CurriculumExercise(mode:TrainingMode.minus,prompt:'13 − 7 = ?',answer:6,hint:'Nutze den Zehner.',key:'minus:13:7',maxAnswerValue:20);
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
 test('Exact single elementary bridge keys, other families excluded',(){
   final a=TenBridgeGiven.fromTaskKey(first.key)!;expect([a.a,a.b,a.subtract],[8,7,false]);
   final b=TenBridgeGiven.fromTaskKey('remediation:tenBridge:${next.key}')!;expect([b.a,b.b,b.subtract],[13,7,true]);
   for(final key in ['plus:17:3','plus:3:7','minus:10:4','plus:347:286','mental:+:8:7','minus:15:4'])expect(TenBridgeGiven.fromTaskKey(key),isNull,reason:key);
   expect(TenBridgeGiven.supportsMode(TrainingMode.numberFriends),isFalse);
   expect(TenBridgeGiven.supportsMode(TrainingMode.speed),isFalse);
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
     expect(painter.start,given.a);expect(painter.endpoint,isNull);
     final positions=painter.tickPositions(tester.getSize(ticks).width);expect(positions,hasLength(21));
     for(var i=1;i<21;i++)expect(positions[i]-positions[i-1],closeTo((positions.last-positions.first)/20,.001));
     expect(find.text('${given.a} ${given.op} ? = 10'),findsOneWidget);
     expect(find.text('? + ? = ${given.b}'),findsOneWidget);
     expect(find.text('10 ${given.op} ? = ?'),findsOneWidget);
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
 testWidgets('Complement reference has only genuine given endpoints',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:LearningVisualAid(pattern:ErrorPattern.tenBridge,
     taskKey:'minus:13:7',expected:6,methodKey:'subtraction:complement'))));
   final ticks=find.byKey(const ValueKey('workbook-ten-bridge-ticks'));final painter=tester.widget<CustomPaint>(ticks).painter as TenBridgeTicksPainter;
   expect([painter.start,painter.endpoint],[7,13]);expect(find.text('7 + ? = 10'),findsOneWidget);expect(find.text('10 + ? = 13'),findsOneWidget);
   expect(find.text('6'),findsNothing);
 });
 test('Guided methods retain exact bridge/rest choices but not solved results',(){
   final a=MathFact(a:8,b:7,operation:MathOperation.plus);
   final b=MathFact(a:13,b:7,operation:MathOperation.minus);
   final plus=GuidedMethodFactory.forTask(mode:TrainingMode.practice,taskKey:a.key,expected:15,preferences:const MethodPreferences(),fact:a);
   expect(plus.steps.first.choices[plus.steps.first.correctChoice!],'2');
   expect(plus.steps[1].choices[plus.steps[1].correctChoice!],'5');
   expect(plus.steps.last.instruction,isNot(contains('15')));
   for(final strategy in SubtractionStrategy.values){
     final guide=GuidedMethodFactory.forTask(mode:TrainingMode.minus,taskKey:b.key,expected:6,preferences:MethodPreferences(subtraction:strategy),fact:b);
     expect(guide.steps.last.instruction,isNot(contains('= 6')));
     expect(guide.steps.last.choices[guide.steps.last.correctChoice!],'6');
   }
 });
 testWidgets('Short ordinary phone keeps keypad and explicit open figure, larger phone shows neutral figure',(tester)async{
   tester.view.devicePixelRatio=1;tester.view.physicalSize=const Size(320,568);
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.first;controller.numberRange=NumberRangeLevel.twenty;
   controller.facts=[MathFact(a:8,b:7,operation:MathOperation.plus)];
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
   expect(find.text('10 + ? = ?'),findsOneWidget);
 });
 testWidgets('Targeted actual independent bridge and remainder choices',(tester)async{
   tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
   addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.first;controller.numberRange=NumberRangeLevel.twenty;
   controller.facts=[MathFact(a:8,b:7,operation:MathOperation.plus)];
   await tester.pumpWidget(MaterialApp(home:TrainingScreen(controller:controller,mode:TrainingMode.practice,targetTasks:1,targetCompetency:MicroCompetencyId.additionTenBridge)));
   await tester.pumpAndSettle();
   Future<void> choice(String value)async{
     final f=find.widgetWithText(FilledButton,value);await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await tester.tap(f);await tester.pump(const Duration(milliseconds:450));await tester.pumpAndSettle();
   }
   await choice('1');expect(find.textContaining('Der Sprung ist noch zu kurz'),findsOneWidget);
   await choice('2');await choice('6');expect(find.textContaining('Ein Teil der zweiten Zahl wurde schon gerechnet'),findsOneWidget);
   await choice('5');
   for(final digit in ['1','5']){
     final f=find.descendant(of:find.byKey(const ValueKey('number-pad-grid')),matching:find.text(digit));
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pump();
   }
   final submit=find.byKey(const ValueKey('number-pad-submit'));await tester.ensureVisible(submit);await tester.pumpAndSettle();await tester.tap(submit);
   await tester.pump(const Duration(milliseconds:700));await tester.pumpAndSettle();
   expect(controller.microObservations.where((e)=>!e.correct&&e.source==MicroEvidenceSource.independentStep&&e.taskKey.contains('plus:8:7')),hasLength(2));
 });
 testWidgets('Lerncheck neutral number line retains actual own answer',(tester)async{
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.first;controller.numberRange=NumberRangeLevel.twenty;
   await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
   await tester.pumpAndSettle();
   final model=tester.widget<WorkbookTenBridge>(find.byKey(const ValueKey('workbook-given-ten-bridge')));
   expect(model.given.a,8);expect(model.given.b,7);expect(model.showHelp,isFalse);
   for(final digit in ['1','5']){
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
   final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.first;controller.numberRange=NumberRangeLevel.twenty;
   final draft=RemediationSessionProgress(pattern:ErrorPattern.tenBridge,mode:TrainingMode.practice,
     gradeLevel:GradeLevel.first,numberRange:NumberRangeLevel.twenty,reviewOnly:false,
     tasks:const [RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.practice,
       taskKey:'remediation:tenBridge:plus:8:7',prompt:'8 + 7 = ?',answer:15,maxAnswerValue:20,hint:'Nutze den Zehner.')],
     index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
   controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
   await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.tenBridge,preferredMode:TrainingMode.practice)));
   await tester.pumpAndSettle();
   expect(find.byKey(const ValueKey('workbook-ten-bridge-ticks')),findsOneWidget);
   expect(find.text('8 + ? = 10'),findsOneWidget);expect(find.text('10 + ? = ?'),findsOneWidget);
 });
 for(final stopped in [true,false]){
   testWidgets('Actual ${stopped?'stopped at ten':'wrong direction'} and independent subtraction',(tester)async{
     tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
     addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
     final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.first;controller.numberRange=NumberRangeLevel.twenty;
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
     await answer(stopped?10:1);
     final f=find.textContaining(stopped?'Der Zehner ist nur der Zwischenstopp':'Prüfe die Rechenrichtung');
     if(f.evaluate().isEmpty)await tester.scrollUntilVisible(f,-150,scrollable:list);
     await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
     await answer(15);await answer(6);
     expect(find.text('Runde geschafft!'),findsOneWidget);
     final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.mixed);expect(session.total,2);expect(session.correctFirstTry,1);
     expect(controller.microObservations.where((e)=>e.taskKey.contains(first.key)&&!e.correct),isNotEmpty);
     final independent=controller.microObservations.where((e)=>e.taskKey.contains(next.key)&&e.correct);
     expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);expect(tester.takeException(),isNull);
   });
 }
}
