import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/money_given.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/touch_interaction.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/workbook_money.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_task_stimulus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=StructuredExercise(mode:TrainingMode.money,
  prompt:'Ein Heft kostet 7 € und ein Buch 5 €. Wie viel kosten beide zusammen?',
  answer:12,hint:'Lege beide Beträge zusammen.',key:'money:add:school:7:5',
  answerSuffix:'€',moneyPartsCents:[1000,200]); // legacy misleading solved list
const next=StructuredExercise(mode:TrainingMode.money,
  prompt:'Ein Heft kostet 3 € und ein Buch 4 €. Wie viel kosten beide zusammen?',
  answer:7,hint:'Lege beide Beträge zusammen.',key:'money:add:school:3:4',answerSuffix:'€');
class _FixedMoney extends StructuredExerciseGenerator {
  int count=0;
  @override
  StructuredExercise generate({
    required TrainingMode mode,required int maxValue,
    Iterable<String> recentKeys=const <String>[],
    MicroCompetencyId? targetCompetency,GradeLevel gradeLevel=GradeLevel.second,
    bool transferEmphasis=false,
  })=>count++==0?first:next;
}
void main(){
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('Alle erzeugten Geldfamilien stellen gegebene Werte vollständig dar',(){
    final seen=<String>{};
    final generator=StructuredExerciseGenerator(random:Random(99));
    for(var i=0;i<500;i++){
      final task=generator.generate(mode:TrainingMode.money,maxValue:100);
      final family=task.key.split(':')[1];seen.add(family);
      final givens=MoneyGiven.fromTaskKey(task.key)!;
      for(final given in givens){
        expect(given.denominations.fold<int>(0,(sum,p)=>sum+p.$1*p.$2),given.euros);
      }
      if(family=='coins'){
        expect(task.moneyPartsCents!.length,task.answer);
        expect(givens.single.singleCoins,isTrue);
      }
      if(family=='add'){
        expect(givens.length,2);
        expect(givens[0].euros+givens[1].euros,task.answer);
        expect(task.moneyPartsCents,isNull);
      }
      if(family=='change'||family=='missing'){
        expect(givens[0].euros-givens[1].euros,task.answer);
      }
    }
    expect(seen,containsAll(['add','change','missing','coins','convert']));
    final huge=MoneyGiven.fromTaskKey('money:change:kiosk:1372:861')!;
    expect(huge.first.denominations.fold<int>(0,(s,p)=>s+p.$1*p.$2),1372);
    final plans=[7,12].map((answer)=>TouchInteractionPlan.forTask(
      mode:TrainingMode.money,taskKey:'money:add:school:5:2',answer:answer,maxValue:20,
      answerSuffix:'€')!);
    expect(plans.first.maxValue,plans.last.maxValue);
    expect(plans.first.denominations,plans.last.denominations);
  });
  testWidgets('Neutraler Lerncheck zeigt alle 17 Münzen bei 320/200', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:WorkbookTaskStimulus.forTask(taskKey:'money:coins:one:17')!,
    ))));
    expect(find.byType(WorkbookMoneyPiece),findsNWidgets(17));
    expect(find.text('17 €'),findsNothing);
    for(var i=0;i<17;i++){
      final coin=find.byKey(ValueKey('workbook-one-euro-$i'));
      final label=find.descendant(of:coin,matching:find.text('1 €'));
      final p=tester.renderObject<RenderParagraph>(label);
      final boxes=p.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:3));
      expect(boxes,isNotEmpty);
      for(final b in boxes){
        expect(b.right,lessThanOrEqualTo(p.size.width+.001));
        expect(b.bottom,lessThanOrEqualTo(p.size.height+.001));
      }
      expect(tester.getRect(coin).right,lessThanOrEqualTo(320.001));
    }
    expect(tester.takeException(),isNull);
  });
  testWidgets('Neutraler Stimulus trennt Preise statt alte gelöste Summe zu zeigen',(tester)async{
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:WorkbookTaskStimulus.forTask(taskKey:first.key)!)));
    final given=tester.widget<WorkbookMoneyGivens>(find.byType(WorkbookMoneyGivens));
    expect(given.givens.map((g)=>g.euros),[7,5]);
    expect(find.text('12 €'),findsNothing);
  });
  testWidgets('Standalone Geldhilfe behält Givens und offene Relation',(tester)async{
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SingleChildScrollView(
      child:LearningVisualAid(pattern:ErrorPattern.moneyCalculation,
        taskKey:'remediation:moneyCalculation:money:add:school:7:5',expected:12),
    ))));
    expect(find.byType(WorkbookMoneyGivens),findsOneWidget);
    expect(find.text('zusammen: ? €'),findsOneWidget);
    expect(find.text('12 €'),findsNothing);
  });
  testWidgets('Förderroute zeigt einmal Givens und danach kompakte Hilfe',(tester)async{
    tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final controller=AppController();await controller.load();
    controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.twenty;
    controller.remediationSessionProgress=RemediationSessionProgress(
      pattern:ErrorPattern.moneyCalculation,mode:TrainingMode.money,
      gradeLevel:GradeLevel.second,numberRange:NumberRangeLevel.twenty,reviewOnly:false,
      tasks:const [
        RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.money,
          taskKey:'remediation:moneyCalculation:money:add:school:7:5',
          prompt:'Ein Heft kostet 7 € und ein Buch 5 €. Wie viel kosten beide?',
          answer:12,maxAnswerValue:20,answerSuffix:'€',hint:'Lege beide Beträge zusammen.'),
      ],index:0,wrongOnCurrent:0,firstAttemptRecorded:false,
      checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now(),
    );
    await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
      pattern:ErrorPattern.moneyCalculation,preferredMode:TrainingMode.money)));
    await tester.pumpAndSettle();
    expect(find.byType(WorkbookMoneyGivens),findsOneWidget);
    final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),
      matching:find.byType(Scrollable)).first;
    final relation=find.text('zusammen: ? €');
    await tester.scrollUntilVisible(relation,220,scrollable:list);
    await tester.pumpAndSettle();
    expect(relation.hitTestable(),findsOneWidget);
    expect(find.descendant(of:find.byType(LearningVisualAid),
      matching:find.byType(WorkbookMoneyGivens)),findsNothing);
    expect(tester.takeException(),isNull);
  });
  for(final (wrong,pieces,message) in [
    (7,[5,2],'einzelnen Betrag'),
    (2,[2],'zum Unterschied'),
  ]){
    testWidgets('Geld $wrong: eigene Geldstücke, Hilfe und selbständige Folgeaufgabe',(tester)async{
      tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final controller=AppController();await controller.load();
      controller.gradeLevel=GradeLevel.second;controller.numberRange=NumberRangeLevel.twenty;
      await tester.pumpWidget(MaterialApp(home:StructuredTrainingScreen(
        controller:controller,mode:first.mode,targetTasks:2,exerciseGenerator:_FixedMoney(),
      )));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f);await tester.pumpAndSettle();
        expect(f.hitTestable(),findsOneWidget);await tester.tap(f);await tester.pumpAndSettle();
      }
      Future<void> add(List<int> amounts)async{
        for(final v in amounts)await tap(find.byKey(ValueKey('touch-money-add-$v')));
      }
      final submit=find.byKey(const ValueKey('touch-money-submit'));
      final reset=find.byKey(const ValueKey('touch-money-reset'));
      final total=find.byKey(const ValueKey('touch-money-total'));
      expect(find.text('12 €'),findsNothing);
      await add(pieces);
      expect(tester.widget<Text>(total).data,'$wrong €');
      await tap(submit);expect(find.textContaining(message),findsOneWidget);
      await tap(submit);
      await tap(find.byKey(const ValueKey('help-show-visual')));
      final relation = find.text('zusammen: ? €');
      expect(relation,findsOneWidget);
      expect(find.descendant(of:find.byType(LearningVisualAid),matching:find.byType(WorkbookMoneyGivens)),findsNothing);
      expect(find.text('12 €'),findsNothing);
      // The training ListView lazily unmounts the original task panel when
      // scrolled down to its helper. Verify both reachable viewports.
      final list = find.descendant(of:find.byType(StructuredTrainingScreen),
          matching:find.byType(Scrollable)).first;
      final position = tester.state<ScrollableState>(list).position;
      position.jumpTo(position.minScrollExtent);
      await tester.pumpAndSettle();
      final givensFinder = find.byType(WorkbookMoneyGivens);
      expect(givensFinder, findsOneWidget);
      expect(tester.widget<WorkbookMoneyGivens>(givensFinder).givens.map((g)=>g.euros),[7,5]);
      expect(find.text('12 €'),findsNothing);
      await tester.scrollUntilVisible(relation,220,scrollable:list);
      await tester.pumpAndSettle();
      expect(relation.hitTestable(),findsOneWidget);
      expect(find.descendant(of:find.byType(LearningVisualAid),matching:givensFinder),findsNothing);
      await tester.scrollUntilVisible(reset,220,scrollable:list);
      await tap(reset);await add([10,2]);expect(tester.widget<Text>(total).data,'12 €');
      await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(find.text('zusammen: ? €'),findsNothing);
      await add([5,2]);await tap(submit);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
