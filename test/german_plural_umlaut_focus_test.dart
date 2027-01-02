import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_plural_umlaut_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_answer_feedback.dart';
import 'package:rechenblitz/subjects/german/german_learning_insight.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);

Future<void> reveal(WidgetTester tester, Finder target, {double delta = 100}) async {
  if (target.evaluate().isEmpty) {
    final position=tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.minScrollExtent);await tester.pumpAndSettle();
    if(target.evaluate().isEmpty)await tester.scrollUntilVisible(target,240,maxScrolls:120,scrollable:find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  final visible = tester.getRect(target).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(visible.isEmpty, isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}
GermanSessionResult evidence(String id,DateTime time,{String? wrong,bool readAloud=false}){
  final exercise=task(id);
  return GermanSessionResult(gradeLevel:exercise.recommendedFromGrade,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong))]);
}
void main(){
  test('only exactly observed missing umlaut is specific evidence',(){
    final all=GermanTaskCatalog.tasks.where(GermanPluralUmlautEvidence.appliesTo);
    expect(all.where(GermanPluralUmlautEvidence.isGuided),hasLength(9));
    expect(all.where(GermanPluralUmlautEvidence.isIndependent),hasLength(12));
    expect(all.where(GermanPluralUmlautEvidence.isIndependent).map(GermanPluralUmlautEvidence.key).toSet(),hasLength(12));
    final hut=task('g2-plural-write-hut'),ball=task('g2-plural-balls-build');
    expect(GermanAnswerFeedback.kindForIncorrect(hut,'Hute'),GermanMistakeKind.pluralUmlaut);
    expect(GermanAnswerFeedback.kindForIncorrect(hut,'Hüten'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(hut,'hüte'),GermanMistakeKind.capitalization);
    expect(GermanAnswerFeedback.kindForIncorrect(hut,'hute'),isNot(GermanMistakeKind.pluralUmlaut));
    expect(GermanAnswerFeedback.kindForIncorrect(ball,'Balle'),GermanMistakeKind.pluralUmlaut);
    expect(GermanAnswerFeedback.kindForIncorrect(ball,'Bal'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(ball,'leBäl'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(task('g2-plural-chairs-build'),'Stule'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(task('g2-plural-house'),'die Hunde'),isNot(GermanMistakeKind.pluralUmlaut));
    for(final exercise in all.where(GermanPluralUmlautEvidence.isIndependent)){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.choices,isEmpty);
      expect(exercise.prompt,isNot(contains(exercise.acceptedAnswers.single)));
    }
  });
  test('two full fresh written plural rounds preserve strongest-evidence requirement',(){
    final at=DateTime(2027,1,1,9);
    final first=GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.singularPlural,
      history:const <GermanSessionResult>[],taskCount:6,now:at);
    expect(first,hasLength(6));
    expect(first.every(GermanPluralUmlautEvidence.isIndependent),isTrue);
    final finished=GermanSessionResult(gradeLevel:GradeLevel.second,
      startedAt:at,finishedAt:at.add(const Duration(minutes:5)),taskResults:[
        for(final exercise in first) GermanTaskResult(taskId:exercise.id,
          competencyId:exercise.competencyId,correctFirstTry:true,
          incorrectAttempts:0,responseMs:1000),
      ]);
    final second=GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.singularPlural,
      history:[finished],taskCount:6,now:at.add(const Duration(minutes:6)));
    expect(second,hasLength(6));
    expect(second.every(GermanPluralUmlautEvidence.isIndependent),isTrue);
    expect([...first,...second].map(GermanPluralUmlautEvidence.key).toSet(),hasLength(12));
  });

  test('actual recurrence guides builders then two first-recorded independent written forms',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final history=[
      evidence('g2-plural-write-hut',at.subtract(const Duration(days:40))),
      evidence('g2-plural-balls-build',at,wrong:'Balle'),
      evidence('g2-plural-balls-build',at.add(const Duration(hours:1)),wrong:'Balle'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g2-plural-hands-build',latest,wrong:'Hande',readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g2-plural-hands-build',latest,wrong:'Hande'));
    expect(focus().patterns.single.kind,GermanMistakeKind.pluralUmlaut);
    expect(focus().priorityFor(task('g2-plural-child')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.singularPlural,history:history,taskCount:4,now:now);
    final guided=round().first;
    expect(GermanPluralUmlautEvidence.isGuided(guided),isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    history.add(evidence('g2-plural-write-nuss',latest.add(const Duration(hours:11))));
    history.add(evidence('g2-plural-write-topf',latest.add(const Duration(days:1,hours:1)),readAloud:true));
    for(final id in ['g2-plural-write-hut','g2-plural-write-nuss','g2-plural-write-topf']){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2))));
    }
    history.add(evidence('g2-plural-house',latest.add(const Duration(days:2,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final first=round().first;
    expect(GermanPluralUmlautEvidence.isIndependent(first),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,first),isTrue);
    history.add(evidence(first.id,latest.add(const Duration(days:3))));
    history.add(evidence(first.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final second=round().first;
    expect(GermanPluralUmlautEvidence.isIndependent(second),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,second),isTrue);
    expect(second.id,isNot(first.id));
    history.add(evidence(second.id,latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });
  test('exhausted productive pool stays open, old broad builder mistakes do not become umlaut diagnoses',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final old=GermanTaskCatalog.tasks.where(GermanPluralUmlautEvidence.isIndependent);
    final history=[
      for(final exercise in old)evidence(exercise.id,at.subtract(const Duration(days:40))),
      evidence('g2-plural-balls-build',at,wrong:'Balle'),
      evidence('g2-plural-hands-build',latest,wrong:'Hande'),
      evidence('g2-plural-apples-build',latest.add(const Duration(days:1))),
      for(final exercise in old)evidence(exercise.id,latest.add(const Duration(days:2))),
    ];
    final now=latest.add(const Duration(days:4));
    var focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.single.cleanEvidenceCount,0);
    expect(focus.patterns.single.guidedEvidenceCount,1);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.singularPlural,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    final broad=[
      evidence('g2-plural-balls-build',at,wrong:'Bal'),
      evidence('g2-plural-hands-build',latest,wrong:'Han'),
    ];
    focus=GermanMistakeFocusAnalyzer.analyze(history:broad,now:now);
    expect(focus.patterns.single.kind,GermanMistakeKind.wordBuilding);
  });
  testWidgets('open writing line at 320/200, two distinct errors, raw resume and real independent writing',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final hut=task('g2-plural-write-hut'),nuss=task('g2-plural-write-nuss'),next=task('g2-plural-write-topf');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[hut,nuss,next],speak:(_) async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final field=find.byKey(const ValueKey('german-workbook-writing-line'));
    Future<void> put(String text)async{
      await reveal(tester,field);await tester.enterText(field,text);await tester.pumpAndSettle();
      await tap(tester,find.widgetWithText(FilledButton,'Prüfen'));
    }
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await reveal(tester,field);
    expect(tester.widget<TextField>(field).autocorrect,isFalse);
    expect(tester.widget<TextField>(field).enableSuggestions,isFalse);
    expect(find.text('Hüte'),findsNothing);
    await put('Hute');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.pluralUmlaut);
    final first=GermanSupportCatalog.firstHintForTask(hut,mistakeKind:GermanMistakeKind.pluralUmlaut);
    await reveal(tester,find.text(first));expect(find.text(first),findsOneWidget);
    await put('Hüten');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.pluralUmlaut);
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.wordBuilding);
    final feedback=GermanAnswerFeedback.forIncorrect(hut,'Hüten');
    await reveal(tester,find.text(feedback));expect(find.text(feedback),findsOneWidget);
    final hint=GermanSupportCatalog.secondHintForTask(hut,mistakeKind:GermanMistakeKind.wordBuilding);
    await reveal(tester,find.text(hint));
    final paragraph=tester.renderObject<RenderParagraph>(find.text(hint));
    for(final glyph in RegExp(r'\S').allMatches(hint)){
      final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
      expect(boxes,isNotEmpty);
      for(final box in boxes){
        expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
        expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
      }
    }
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    expect(saved.currentAnswer,'Hüten');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(hint));expect(find.text(hint),findsOneWidget);
    await put('Hüte');
    await put('Nusse');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.pluralUmlaut);
    await put('Nüsse');
    await put('Töpfe');
    expect(completed?.taskResults[0].firstMistakeKind,GermanMistakeKind.pluralUmlaut);
    expect(completed?.taskResults[1].firstMistakeKind,GermanMistakeKind.pluralUmlaut);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final observed=GermanMistakeFocusAnalyzer.analyze(history:[GermanSessionResult.fromJson(completed!.toJson())]);
    expect(observed.patterns.single.pluralUmlaut,isTrue);
    expect(observed.patterns.single.cleanEvidenceCount,0);
    expect(tester.takeException(),isNull);
  });
}
