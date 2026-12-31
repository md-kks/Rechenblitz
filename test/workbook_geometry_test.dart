import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/assessment.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/geometry_candidate.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/error_diagnosis.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/models/remediation_path.dart';
import 'package:rechenblitz/models/support_session_progress.dart';
import 'package:rechenblitz/screens/remediation_screen.dart';
import 'package:rechenblitz/screens/assessment_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/widgets/learning_visual_aid.dart';
import 'package:rechenblitz/widgets/workbook_geometry.dart';
import 'package:shared_preferences/shared_preferences.dart';

const first=CurriculumExercise(mode:TrainingMode.geometryRelations,
  prompt:'Wie heißt die Strecke, die von einem Randpunkt durch den Mittelpunkt zum gegenüberliegenden Randpunkt führt?',
  answer:1,hint:'Prüfe Anfang und Ende.',key:'geomrel:circle:diameter:third',
  choices:['Radius','Durchmesser','Mittelpunkt']);
const next=CurriculumExercise(mode:TrainingMode.geometryRelations,
  prompt:'Wie heißt die Strecke vom Mittelpunkt bis zum Rand?',
  answer:0,hint:'Prüfe Anfang und Ende.',key:'geomrel:circle:radius:third',
  choices:['Radius','Durchmesser','Mittelpunkt']);
class _FixedGeometry extends CurriculumExerciseGenerator{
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
  test('Geometriedarstellung hat mathematisch tatsächliche Seitenlängen und Winkel',(){
    List<double> sides(GeometryCandidate c){
      final v=WorkbookGeometryPainter.vertices(c);
      return [for(var i=0;i<v.length;i++)(v[i]-v[(i+1)%v.length]).distance];
    }
    final eq=sides(GeometryCandidate.equilateralTriangle);
    expect(eq[0],closeTo(eq[1],1e-8));expect(eq[1],closeTo(eq[2],1e-8));
    final iso=sides(GeometryCandidate.isoscelesTriangle);
    expect(iso[0],closeTo(iso[2],1e-8));expect(iso[0],isNot(closeTo(iso[1],1e-8)));
    final sq=sides(GeometryCandidate.square);expect(sq.toSet(),hasLength(1));
    final rect=sides(GeometryCandidate.rectangle);expect(rect.toSet(),hasLength(2));
    expect(WorkbookGeometryPainter.angle(GeometryCandidate.rightAngle),90);
    expect(WorkbookGeometryPainter.angle(GeometryCandidate.acuteAngle),lessThan(90));
    expect(WorkbookGeometryPainter.angle(GeometryCandidate.obtuseAngle),greaterThan(90));
    expect(GeometryCandidate.fromChoice('circle','Mittelpunkt'),GeometryCandidate.center);
    expect(GeometryCandidate.clarifyPrompt('geomrel:figure:3:third','Welche Figur hat mindestens zwei gleich lange Seiten und ist ein Dreieck?'),contains('genau zwei'));
    expect(GeometryCandidate.clarifyPrompt('geomrel:figure:1:third','Welche Figur hat vier rechte Winkel, aber nicht zwingend vier gleich lange Seiten?'),contains('unterschiedlich lange'));
  });
  testWidgets('Alle Kandidaten bei 320/200 samt klassischen Beschriftungen',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final cases=[('lines',['parallel','senkrecht','weder noch']),('angle',['rechter Winkel','spitzer Winkel','stumpfer Winkel']),
      ('figure',['Quadrat','Rechteck','gleichseitiges Dreieck','gleichschenkliges Dreieck']),('circle',['Radius','Durchmesser','Mittelpunkt'])];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:Column(children:[
      for(final (family,labels) in cases)for(final label in labels)
        FilledButton.tonal(onPressed:(){},child:WorkbookGeometryChoiceContent(taskKey:'geomrel:$family:third',label:label)),
    ])))));
    expect(find.byType(WorkbookGeometryDiagram),findsNWidgets(13));
    for(final diagram in find.byType(WorkbookGeometryDiagram).evaluate()){
      final widget=diagram.widget as WorkbookGeometryDiagram;
      final rect=tester.getRect(find.byWidget(widget));
      expect(rect.left,greaterThanOrEqualTo(0));expect(rect.right,lessThanOrEqualTo(320.001));
    }
    expect(tester.takeException(),isNull);
  });
  testWidgets('Lerncheck alternative Wahl enthält dieselben Bilder in derselben Reihenfolge',(tester)async{
    tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
    await tester.pumpWidget(MaterialApp(home:AssessmentScreen(controller:controller,generator:_FixedAssessment())));
    await tester.pumpAndSettle();
    expect(tester.widgetList<WorkbookGeometryDiagram>(find.byType(WorkbookGeometryDiagram)).map((w)=>w.candidate),
      [GeometryCandidate.radius,GeometryCandidate.diameter,GeometryCandidate.center]);
    final list=find.descendant(of:find.byKey(const ValueKey('assessment-scroll-0')),matching:find.byType(Scrollable)).first;
    final fallback=find.byKey(const ValueKey('assessment-touch-switch-classic'));
    await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
    expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
    tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
    for(var i=0;i<3;i++){
      final option=find.byKey(ValueKey('assessment-choice-$i'));
      await tester.scrollUntilVisible(option,180,scrollable:list);await tester.pumpAndSettle();
      final diagram=find.descendant(of:option,matching:find.byType(WorkbookGeometryDiagram));
      expect(tester.widget<WorkbookGeometryDiagram>(diagram).candidate,
        [GeometryCandidate.radius,GeometryCandidate.diameter,GeometryCandidate.center][i]);
    }
    expect(find.byType(LearningVisualAid),findsNothing);
    final choice=find.byKey(const ValueKey('assessment-choice-1'));
    if(choice.evaluate().isEmpty)await tester.scrollUntilVisible(choice,-180,scrollable:list);
    await tester.ensureVisible(choice);await tester.pumpAndSettle();expect(choice.hitTestable(),findsOneWidget);
    await tester.tap(choice);await tester.pumpAndSettle();await tester.pump(const Duration(milliseconds:350));await tester.pumpAndSettle();
    expect(controller.resumableAssessment()!.taskResults.single.correct,isTrue);
  });
  testWidgets('Förderroute erhält Kandidaten auch nach Entwurfs-Roundtrip und klassischer Wahl',(tester)async{
    tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final controller=AppController();await controller.load();controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
    final draft=RemediationSessionProgress(pattern:ErrorPattern.geometryProperty,mode:TrainingMode.geometryRelations,
      gradeLevel:GradeLevel.third,numberRange:NumberRangeLevel.thousand,reviewOnly:false,
      tasks:[RemediationTask(stage:RemediationStage.transfer,mode:first.mode,
        taskKey:'remediation:geometryProperty:${first.key}',prompt:first.prompt,
        answer:first.answer,maxAnswerValue:20,hint:'Prüfe Anfang und Ende.',choices:first.choices)],
      index:0,wrongOnCurrent:0,firstAttemptRecorded:false,checkCorrect:0,checkTotal:0,
      showHint:false,updatedAt:DateTime.now());
    controller.remediationSessionProgress=RemediationSessionProgress.fromJson(draft.toJson());
    await tester.pumpWidget(MaterialApp(home:RemediationScreen(controller:controller,
      pattern:ErrorPattern.geometryProperty,preferredMode:TrainingMode.geometryRelations)));
    await tester.pumpAndSettle();
    final list=find.descendant(of:find.byKey(const ValueKey('remediation-scroll')),matching:find.byType(Scrollable)).first;
    final fallback=find.byKey(const ValueKey('remediation-touch-switch-classic'));
    await tester.scrollUntilVisible(fallback,220,scrollable:list);await tester.pumpAndSettle();
    expect(fallback.hitTestable(),findsOneWidget);await tester.tap(fallback);await tester.pumpAndSettle();
    tester.state<ScrollableState>(list).position.jumpTo(0);await tester.pumpAndSettle();
    for(final label in first.choices!){
      final choice=find.text(label);
      await tester.scrollUntilVisible(choice,200,scrollable:list);await tester.pumpAndSettle();
      final content=find.ancestor(of:choice,matching:find.byType(WorkbookGeometryChoiceContent));
      expect(tester.widget<WorkbookGeometryDiagram>(find.descendant(of:content,matching:find.byType(WorkbookGeometryDiagram))).candidate,
        GeometryCandidate.fromChoice('circle',label));
    }
    expect(find.byType(LearningVisualAid),findsNothing);
    expect(tester.takeException(),isNull);
  });
  for(final (wrong,message) in [(0,'Endpunkte deiner Strecke'),(2,'einzelnen Punkt')]){
    testWidgets('Kreisbild $wrong: eigene Wahl, Hilfe und selbständige Folgeaufgabe',(tester)async{
      tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
      final controller=AppController();await controller.load();
      controller.gradeLevel=GradeLevel.third;controller.numberRange=NumberRangeLevel.thousand;
      await tester.pumpWidget(MaterialApp(home:CurriculumTrainingScreen(controller:controller,
        mode:first.mode,targetTasks:2,exerciseGenerator:_FixedGeometry())));
      await tester.pumpAndSettle();
      Future<void> tap(Finder f)async{
        await tester.ensureVisible(f);await tester.pumpAndSettle();expect(f.hitTestable(),findsOneWidget);
        await tester.tap(f);await tester.pumpAndSettle();
      }
      Future<void> answer(int choice)async{
        await tap(find.byKey(ValueKey('touch-geometry-option-$choice')));
        await tap(find.byKey(const ValueKey('touch-geometry-submit')));
      }
      await answer(wrong);expect(find.textContaining(message),findsOneWidget);
      await answer(wrong);await tap(find.byKey(const ValueKey('help-show-visual')));
      final aid=find.byKey(const ValueKey('help-geomrel-circle'));
      expect(aid,findsOneWidget);
      expect(find.descendant(of:aid,matching:find.byType(WorkbookGeometryDiagram)),findsNWidgets(3));
      expect(find.descendant(of:aid,matching:find.text('Durchmesser')),findsNothing);
      await answer(1);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
      expect(aid,findsNothing);
      await answer(0);await tester.pump(const Duration(milliseconds:650));await tester.pumpAndSettle();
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
