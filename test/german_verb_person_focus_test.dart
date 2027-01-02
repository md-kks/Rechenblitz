import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_verb_person_evidence.dart';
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
  test('present verb form mismatch is only observed for complete valid other-person forms',(){
    final all=GermanTaskCatalog.tasks.where(GermanVerbPersonEvidence.appliesTo);
    expect(all.where(GermanVerbPersonEvidence.isGuided),hasLength(16));
    expect(all.where(GermanVerbPersonEvidence.isIndependent),hasLength(12));
    expect(all.where(GermanVerbPersonEvidence.isIndependent).map(GermanVerbPersonEvidence.key).toSet(),hasLength(12));
    final laugh=task('g2-verb-person-write-laugh');
    expect(GermanAnswerFeedback.kindForIncorrect(laugh,'lacht'),GermanMistakeKind.verbPersonEnding);
    expect(GermanAnswerFeedback.kindForIncorrect(laugh,'lachen'),GermanMistakeKind.verbPersonEnding);
    expect(GermanAnswerFeedback.kindForIncorrect(laugh,'lachtt'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(laugh,'Lache'),GermanMistakeKind.capitalization);
    expect(GermanAnswerFeedback.kindForIncorrect(laugh,'Lacht'),isNot(GermanMistakeKind.verbPersonEnding));
    expect(GermanAnswerFeedback.kindForIncorrect(task('g2-inflect-go-you-build'),'geht'),GermanMistakeKind.verbPersonEnding);
    expect(GermanAnswerFeedback.kindForIncorrect(task('g2-inflect-go-you-build'),'geh'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(task('g2-inflect-go-you-build'),'stgeh'),GermanMistakeKind.wordBuilding);
    expect(GermanVerbPersonEvidence.appliesTo(task('g2-inflect-read-i-build')),isFalse);
    for(final exercise in all.where(GermanVerbPersonEvidence.isIndependent)){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.choices,isEmpty);
      final infinitive=exercise.prompt.split('Grundform: ').last;
      expect(exercise.acceptedAnswers.single,isNot(infinitive),reason:exercise.id);
      expect(exercise.prompt.split(' · ').first,contains('___'));
    }
  });
  test('two full fresh written verb rounds preserve strongest-evidence requirement',(){
    final at=DateTime(2027,1,1,9);
    final first=GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.verbInflection,
      history:const <GermanSessionResult>[],taskCount:6,now:at);
    expect(first,hasLength(6));
    expect(first.every(GermanVerbPersonEvidence.isIndependent),isTrue);
    final finished=GermanSessionResult(gradeLevel:GradeLevel.second,
      startedAt:at,finishedAt:at.add(const Duration(minutes:5)),taskResults:[
        for(final exercise in first) GermanTaskResult(taskId:exercise.id,
          competencyId:exercise.competencyId,correctFirstTry:true,
          incorrectAttempts:0,responseMs:1000),
      ]);
    final second=GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.verbInflection,
      history:[finished],taskCount:6,now:at.add(const Duration(minutes:6)));
    expect(second,hasLength(6));
    expect(second.every(GermanVerbPersonEvidence.isIndependent),isTrue);
    expect([...first,...second].map(GermanVerbPersonEvidence.key).toSet(),hasLength(12));
  });
  test('same-root aliases do not establish recurrence; two delayed first recorded written forms confirm',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final history=[
      evidence('g2-verb-person-write-laugh',at.subtract(const Duration(days:40))),
      evidence('g2-verb-inflect-play',at,wrong:'spielt'),
      evidence('g2-inflect-play-he-build',at.add(const Duration(hours:1)),wrong:'spielen'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g2-inflect-go-you-build',latest,wrong:'geht',readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g2-inflect-go-you-build',latest,wrong:'geht'));
    expect(focus().patterns.single.kind,GermanMistakeKind.verbPersonEnding);
    expect(focus().priorityFor(task('g2-inflect-read-i-build')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.second,competencyId:GermanCompetencyId.verbInflection,history:history,taskCount:4,now:now);
    final guided=round().first;
    expect(GermanVerbPersonEvidence.isGuided(guided),isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    history.add(evidence('g2-verb-person-write-search',latest.add(const Duration(hours:11))));
    history.add(evidence('g2-verb-person-write-buy',latest.add(const Duration(days:1,hours:1)),readAloud:true));
    for(final id in ['g2-verb-person-write-laugh','g2-verb-person-write-search','g2-verb-person-write-buy']){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2))));
    }
    history.add(evidence('g2-inflect-read-i-build',latest.add(const Duration(days:2,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final first=round().first;
    expect(GermanVerbPersonEvidence.isIndependent(first),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,first),isTrue);
    history.add(evidence(first.id,latest.add(const Duration(days:3))));
    history.add(evidence(first.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final second=round().first;
    expect(GermanVerbPersonEvidence.isIndependent(second),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,second),isTrue);
    expect(second.id,isNot(first.id));
    history.add(evidence(second.id,latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });
  test('exhausted productive pool stays open, old builder errors are not person ending diagnoses',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final old=GermanTaskCatalog.tasks.where(GermanVerbPersonEvidence.isIndependent);
    final history=[
      for(final exercise in old)evidence(exercise.id,at.subtract(const Duration(days:40))),
      evidence('g2-inflect-go-you-build',at,wrong:'geht'),
      evidence('g2-inflect-play-he-build',latest,wrong:'spielen'),
      evidence('g2-inflect-ask-he-depth',latest.add(const Duration(days:1))),
      for(final exercise in old)evidence(exercise.id,latest.add(const Duration(days:2))),
    ];
    final now=latest.add(const Duration(days:4));
    var focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.single.cleanEvidenceCount,0);
    expect(focus.patterns.single.guidedEvidenceCount,1);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.verbInflection,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    final broad=[
      evidence('g2-inflect-go-you-build',at,wrong:'geh'),
      evidence('g2-inflect-play-he-build',latest,wrong:'spiel'),
    ];
    focus=GermanMistakeFocusAnalyzer.analyze(history:broad,now:now);
    expect(focus.patterns.single.kind,GermanMistakeKind.wordBuilding);
  });
  testWidgets('open verb writing line at 320/200, two distinct errors, raw resume and independent writing',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final laugh=task('g2-verb-person-write-laugh'),search=task('g2-verb-person-write-search'),next=task('g2-verb-person-write-buy');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[laugh,search,next],speak:(_) async {},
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
    expect(find.text('lache'),findsNothing);
    await put('lacht');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.verbPersonEnding);
    final first=GermanSupportCatalog.firstHintForTask(laugh,mistakeKind:GermanMistakeKind.verbPersonEnding);
    await reveal(tester,find.text(first));expect(find.text(first),findsOneWidget);
    await put('lachtt');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.verbPersonEnding);
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.wordBuilding);
    final feedback=GermanAnswerFeedback.forIncorrect(laugh,'lachtt');
    await reveal(tester,find.text(feedback));expect(find.text(feedback),findsOneWidget);
    final hint=GermanSupportCatalog.secondHintForTask(laugh,mistakeKind:GermanMistakeKind.wordBuilding);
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
    expect(saved.currentAnswer,'lachtt');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(hint));expect(find.text(hint),findsOneWidget);
    await put('lache');
    await put('sucht');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.verbPersonEnding);
    await put('suchst');
    await put('kauft');
    expect(completed?.taskResults[0].firstMistakeKind,GermanMistakeKind.verbPersonEnding);
    expect(completed?.taskResults[1].firstMistakeKind,GermanMistakeKind.verbPersonEnding);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final observed=GermanMistakeFocusAnalyzer.analyze(history:[GermanSessionResult.fromJson(completed!.toJson())]);
    expect(observed.patterns.single.verbPersonEnding,isTrue);
    expect(observed.patterns.single.cleanEvidenceCount,0);
    expect(tester.takeException(),isNull);
  });
}
