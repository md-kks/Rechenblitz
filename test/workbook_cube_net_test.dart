import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/cube_net.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_cube_net.dart';
import 'package:shared_preferences/shared_preferences.dart';

const yesKey='body:cube-net:fold:yes:local:opposite:1,0;0,1;1,1;2,1;3,1;1,2';
const noKey='body:cube-net:fold:no:local:adjacent:0,0;1,0;2,0;0,1;1,1;2,1';
final yesLabels={GridCell(0,1):'A',GridCell(1,1):'B',GridCell(2,1):'C'};
final noLabels={GridCell(0,1):'A',GridCell(0,0):'B',GridCell(1,0):'C'};
const choices=['Ja, es lässt sich falten','Nein, es lässt sich nicht falten'];
const prompt='Kann dieses Netz aus sechs Quadraten ohne Überlappung zu einem Würfel gefaltet werden?';
CubeNetGiven given(bool yes)=>CubeNetGiven.fromTaskKey(yes?yesKey:noKey,labels:yes?yesLabels:noLabels)!;
CurriculumExercise exercise(bool yes)=>CurriculumExercise(mode:TrainingMode.geometryBodies,
    prompt:prompt,answer:yes?0:1,hint:'Prüfe alle Flächen.',key:yes?yesKey:noKey,
    choices:choices,cubeNetCells:given(yes).cells,cubeNetLabels:given(yes).labels);
AssessmentTask assessment(bool yes)=>AssessmentTask(mode:TrainingMode.geometryBodies,
    taskKey:yes?yesKey:noKey,prompt:prompt,answer:yes?0:1,maxAnswerValue:20,
    choices:choices,cubeNetGiven:given(yes));
class _FixedNets extends CurriculumExerciseGenerator{
  _FixedNets(this.yes);
  final bool yes;int count=0;
  @override
  CurriculumExercise generate({required TrainingMode mode,required GradeLevel gradeLevel,
    required int maxValue,Iterable<String> recentKeys=const [],MicroCompetencyId? targetCompetency})
    =>exercise(count++==0?yes:!yes);
}
class _FixedAssessment extends AssessmentGenerator{
  @override
  List<AssessmentTask> generate({required GradeLevel grade,required NumberRangeLevel range})
    =>[assessment(true),assessment(false)];
}
void main(){
  setUp(()=>SharedPreferences.setMockInitialValues({}));
  test('Originale und alte Drafts behalten exakt die sechs Zellen, niemals erfundene Labels',(){
    for(final yes in [true,false]){
      final original=assessment(yes);
      final json=original.toJson();
      final restored=AssessmentTask.fromJson(json);
      expect(restored.cubeNetGiven!.cells,given(yes).cells);
      expect(restored.cubeNetGiven!.labels,given(yes).labels);
      expect(CubeNetValidator.isFoldable(restored.cubeNetGiven!.cells),yes);
      json.remove('cubeNetGiven');
      final old=AssessmentTask.fromJson(json);
      expect(old.cubeNetGiven!.cells,given(yes).cells);
      expect(old.cubeNetGiven!.labels,isEmpty);
    }
    expect(CubeNetGiven.fromTaskKey('body:cube-net:fold:yes:local:opposite:0,0;1,0'),isNull);
    expect(CubeNetGiven.fromTaskKey('cube-net-local-face:opposite'),isNull);
  });
  testWidgets('Schmales Netz zeigt alle sechs gleich großen Zellen und Originalbuchstaben', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:WorkbookCubeNet(given:given(true)))));
    final sizes=<Size>[];
    for(final cell in given(true).cells){
      final finder=find.byKey(ValueKey('workbook-cube-cell-${cell.x}-${cell.y}'));
      final rect=tester.getRect(finder);sizes.add(rect.size);
      expect(rect.width,rect.height);expect(rect.left,greaterThanOrEqualTo(0));expect(rect.right,lessThanOrEqualTo(320.001));
    }
    expect(sizes.toSet(),hasLength(1));
    for(final label in ['A','B','C']){
      final f=find.text(label);final p=tester.renderObject<RenderParagraph>(f);
      final boxes=p.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:1));
      expect(boxes,isNotEmpty);
      for(final box in boxes){expect(box.right,lessThanOrEqualTo(p.size.width+.001));expect(box.bottom,lessThanOrEqualTo(p.size.height+.001));}
    }
    expect(tester.takeException(),isNull);
  });
  testWidgets('Lerncheck klassische Wahl bewahrt exakt dasselbe Netz und Draft',(tester)async{
    tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final controller=AppController();await controller.load();
    controller.gradeLevel=GradeLevel.fourth;controller.numberRange=NumberRangeLevel.thousand;
    await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
    await tester.pumpAndSettle();
    final original=tester.widget<WorkbookCubeNet>(find.byType(WorkbookCubeNet)).given;
    expect(original.labels,yesLabels);
    expect(original.cells,given(true).cells);
    final scroll=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),
      matching:find.byType(Scrollable)).first;
    final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
    await tester.scrollUntilVisible(fallback,220,scrollable:scroll);
    await tester.pumpAndSettle();
    expect(fallback.hitTestable(),findsOneWidget);
    await tester.tap(fallback);await tester.pumpAndSettle();
    final position=tester.state<ScrollableState>(scroll).position;
    position.jumpTo(position.minScrollExtent);await tester.pumpAndSettle();
    final classical=tester.widget<WorkbookCubeNet>(find.byType(WorkbookCubeNet)).given;
    expect(classical.labels,original.labels);
    expect(classical.cells,original.cells);
    for(final cell in original.cells){
      expect(find.byKey(ValueKey('workbook-cube-cell-${cell.x}-${cell.y}')),findsOneWidget);
    }
    expect(find.byType(LearningVisualAid),findsNothing);
    final choice=find.byKey(const ValueKey('assessment-choice-0'));
    await tester.scrollUntilVisible(choice,220,scrollable:scroll);
    await tester.pumpAndSettle();
    expect(choice.hitTestable(),findsOneWidget);
    await tester.tap(choice);await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
    final draft=controller.resumableAssessment()!;
    expect(draft.taskResults.single.correct,isTrue);
    expect(AssessmentTask.fromJson(draft.tasks.last.toJson()).cubeNetGiven!.labels,noLabels);
  });
  testWidgets('Förderung erhält gespeicherte Originalzellen und Beschriftung',(tester)async{
    tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
    controller.numberRange=NumberRangeLevel.thousand;
    final draft=RemediationSessionProgress(pattern:ErrorPattern.spatialReasoning,
      mode:TrainingMode.geometryBodies,gradeLevel:GradeLevel.fourth,numberRange:NumberRangeLevel.thousand,
      reviewOnly:false,tasks:[RemediationTask(stage:RemediationStage.guided,mode:TrainingMode.geometryBodies,
        taskKey:'remediation:spatialReasoning:$yesKey',prompt:prompt,answer:0,maxAnswerValue:20,
        hint:'Prüfe das Netz.',choices:choices,cubeNetGiven:given(true))],index:0,wrongOnCurrent:0,
      firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,showHint:false,updatedAt:DateTime.now());
    controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
    expect(controller.remediationSessionProgress!.tasks.single.cubeNetGiven!.labels,yesLabels);
    await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,pattern:ErrorPattern.spatialReasoning,preferredMode:TrainingMode.geometryBodies)));
    await tester.pumpAndSettle();
    final f=find.byType(WorkbookCubeNet);
    await tester.scrollUntilVisible(f,220,scrollable:find.byType(Scrollable).first);
    await tester.pumpAndSettle();expect(tester.widget<WorkbookCubeNet>(f).given.labels,yesLabels);
    expect(tester.takeException(),isNull);
  });
  for(final yes in [true,false]){
    testWidgets('Netz $yes: falsche Wahl, individuelle Hilfe, eigene Korrektur und unabhängige Folgeübung',(tester)async{
      tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.fourth;
      controller.numberRange=NumberRangeLevel.thousand;
      await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
        mode:TrainingMode.geometryBodies,targetTasks:2,exerciseGenerator:_FixedNets(yes))));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
        await tester.tap(f);await tester.pumpAndSettle();
      }
      Future<void> choose(bool answer)async{
        await tap(find.byKey(ValueKey('touch-cube-net-${answer?'yes':'no'}')));
        await tap(find.byKey(const ValueKey('touch-cube-net-submit')));
      }
      await choose(!yes);expect(find.textContaining(yes?'ungewöhnliche Form':'Sechs Quadrate allein'),findsOneWidget);
      await choose(!yes);await tap(find.byKey(const ValueKey('help-show-visual')));
      expect(find.byKey(const ValueKey('help-cube-net-fold')),findsOneWidget);
      await choose(yes);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('help-cube-net-fold')),findsNothing);
      await choose(!yes);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(find.text('Runde geschafft!'),findsOneWidget);
      final session=controller.history.singleWhere((e)=>e.mode==TrainingMode.geometryBodies);
      expect(session.total,2);expect(session.correctFirstTry,1);expect(session.incorrectAttempts,2);
      expect(controller.coreTrainingSessionProgress,isNull);
      final firstKey=yes?yesKey:noKey;final nextKey=yes?noKey:yesKey;
      expect(controller.diagnostics.singleWhere((e)=>e.taskKey==firstKey).actual,yes?1:0);
      final assisted=controller.microObservations.where((e)=>e.taskKey==firstKey&&e.correct);
      final independent=controller.microObservations.where((e)=>e.taskKey==nextKey&&e.correct);
      expect(assisted,isNotEmpty);expect(assisted.every((e)=>e.usedHelp),isTrue);
      expect(independent,isNotEmpty);expect(independent.every((e)=>!e.usedHelp),isTrue);
    });
  }
}
