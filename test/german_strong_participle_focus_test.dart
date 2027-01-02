import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_strong_participle_evidence.dart';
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
  test('strong participle ending errors are exact otherwise-correct forms only',(){
    final all=GermanTaskCatalog.tasks.where(GermanStrongParticipleEvidence.appliesTo);
    expect(all.where(GermanStrongParticipleEvidence.isGuided),hasLength(8));
    expect(all.where(GermanStrongParticipleEvidence.isIndependent),hasLength(12));
    expect(all.where(GermanStrongParticipleEvidence.isIndependent).map(GermanStrongParticipleEvidence.key).toSet(),hasLength(12));
    final sing=task('g4-strong-participle-write-sing');
    expect(GermanAnswerFeedback.kindForIncorrect(sing,'gesungt'),GermanMistakeKind.strongParticipleEnding);
    expect(GermanAnswerFeedback.kindForIncorrect(sing,'gesingt'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(sing,'sungen'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(sing,'Gesungen'),GermanMistakeKind.capitalization);
    expect(GermanAnswerFeedback.kindForIncorrect(sing,'Gesungt'),isNot(GermanMistakeKind.strongParticipleEnding));
    expect(GermanAnswerFeedback.kindForIncorrect(task('g4-tense-go-perfect-build'),'gegangt'),GermanMistakeKind.strongParticipleEnding);
    expect(GermanAnswerFeedback.kindForIncorrect(task('g4-tense-go-perfect-build'),'gegang'),GermanMistakeKind.wordBuilding);
    expect(GermanAnswerFeedback.kindForIncorrect(task('g4-tense-go-perfect-build'),'gangge'),GermanMistakeKind.wordBuilding);
    expect(GermanStrongParticipleEvidence.appliesTo(task('g4-tense-play-perfect-build')),isFalse);
    expect(GermanStrongParticipleEvidence.key(task('g3-tense-go')),
        GermanStrongParticipleEvidence.key(task('g4-tense-go-perfect-build')));
    for(final exercise in all.where(GermanStrongParticipleEvidence.isIndependent)){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.choices,isEmpty);
      final infinitive=exercise.prompt.split('Grundform: ').last;
      expect(exercise.acceptedAnswers.single,isNot(infinitive),reason:exercise.id);
      expect(exercise.prompt.split(' · ').first,contains('___'));
      expect(exercise.acceptedAnswers.single,startsWith('ge'));
      expect(exercise.acceptedAnswers.single,endsWith('en'));
    }
  });
  test('two full fresh written participle rounds preserve strongest-evidence requirement',(){
    final at=DateTime(2027,1,1,9);
    final first=GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.verbTenses,
      history:const <GermanSessionResult>[],taskCount:6,now:at);
    expect(first,hasLength(6));
    expect(first.every(GermanStrongParticipleEvidence.isIndependent),isTrue);
    final finished=GermanSessionResult(gradeLevel:GradeLevel.fourth,
      startedAt:at,finishedAt:at.add(const Duration(minutes:5)),taskResults:[
        for(final exercise in first) GermanTaskResult(taskId:exercise.id,
          competencyId:exercise.competencyId,correctFirstTry:true,
          incorrectAttempts:0,responseMs:1000),
      ]);
    final second=GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.verbTenses,
      history:[finished],taskCount:6,now:at.add(const Duration(minutes:6)));
    expect(second,hasLength(6));
    expect(second.every(GermanStrongParticipleEvidence.isIndependent),isTrue);
    expect([...first,...second].map(GermanStrongParticipleEvidence.key).toSet(),hasLength(12));
  });
  test('two observed roots trigger guided practice; only delayed first-recorded written participles confirm',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final history=[
      evidence('g4-strong-participle-write-sing',at.subtract(const Duration(days:40))),
      evidence('g3-tense-find-past-build',at.subtract(const Duration(days:40))),
      evidence('g4-tense-go-perfect-build',at,wrong:'gegangt'),
      evidence('g4-tense-go-perfect-build',at.add(const Duration(hours:1)),wrong:'gegangt'),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g4-tense-see-perfect-build',latest,wrong:'geseht',readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g4-tense-see-perfect-build',latest,wrong:'geseht'));
    expect(focus().patterns.single.kind,GermanMistakeKind.strongParticipleEnding);
    expect(focus().priorityFor(task('g4-tense-play-perfect-build')),0);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task('g4-tense-find-perfect-build')),isFalse);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.verbTenses,history:history,taskCount:4,now:now);
    final guided=round().first;
    expect(GermanStrongParticipleEvidence.isGuided(guided),isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    history.add(evidence('g4-strong-participle-write-sit',latest.add(const Duration(hours:11))));
    history.add(evidence('g4-strong-participle-write-eat',latest.add(const Duration(days:1,hours:1)),readAloud:true));
    for(final id in ['g4-strong-participle-write-sing','g4-strong-participle-write-sit','g4-strong-participle-write-eat']){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2))));
    }
    history.add(evidence('g4-tense-play-perfect-build',latest.add(const Duration(days:2,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final first=round().first;
    expect(GermanStrongParticipleEvidence.isIndependent(first),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,first),isTrue);
    history.add(evidence(first.id,latest.add(const Duration(days:3))));
    history.add(evidence(first.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final second=round().first;
    expect(GermanStrongParticipleEvidence.isIndependent(second),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,second),isTrue);
    expect(second.id,isNot(first.id));
    history.add(evidence(second.id,latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });
  test('exhausted productive pool stays open and old broad errors stay broad',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final old=GermanTaskCatalog.tasks.where(GermanStrongParticipleEvidence.isIndependent);
    final history=[
      for(final exercise in old)evidence(exercise.id,at.subtract(const Duration(days:40))),
      evidence('g4-tense-go-perfect-build',at,wrong:'gegangt'),
      evidence('g4-tense-see-perfect-build',latest,wrong:'geseht'),
      evidence('g4-tense-find-perfect-build',latest.add(const Duration(days:1))),
      for(final exercise in old)evidence(exercise.id,latest.add(const Duration(days:2))),
    ];
    final now=latest.add(const Duration(days:4));
    var focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.single.cleanEvidenceCount,0);
    expect(focus.patterns.single.guidedEvidenceCount,1);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.verbTenses,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    final broad=[
      evidence('g4-tense-go-perfect-build',at,wrong:'gegang'),
      evidence('g4-tense-see-perfect-build',latest,wrong:'geseh'),
    ];
    focus=GermanMistakeFocusAnalyzer.analyze(history:broad,now:now);
    expect(focus.patterns.single.kind,GermanMistakeKind.wordBuilding);
  });
  testWidgets('open participle line at 320/200, two observed errors, raw resume and independent writing',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final sing=task('g4-strong-participle-write-sing'),sit=task('g4-strong-participle-write-sit'),next=task('g4-strong-participle-write-eat');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[sing,sit,next],speak:(_) async {},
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
    expect(find.text('gesungen'),findsNothing);
    await put('gesungt');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.strongParticipleEnding);
    final first=GermanSupportCatalog.firstHintForTask(sing,mistakeKind:GermanMistakeKind.strongParticipleEnding);
    await reveal(tester,find.text(first));expect(find.text(first),findsOneWidget);
    await put('sungen');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.strongParticipleEnding);
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.wordBuilding);
    final feedback=GermanAnswerFeedback.forIncorrect(sing,'sungen');
    await reveal(tester,find.text(feedback));expect(find.text(feedback),findsOneWidget);
    final hint=GermanSupportCatalog.secondHintForTask(sing,mistakeKind:GermanMistakeKind.wordBuilding);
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
    expect(saved.currentAnswer,'sungen');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(hint));expect(find.text(hint),findsOneWidget);
    await put('gesungen');
    await put('gesesst');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.strongParticipleEnding);
    await put('gesessen');
    await put('gegessen');
    expect(completed?.taskResults[0].firstMistakeKind,GermanMistakeKind.strongParticipleEnding);
    expect(completed?.taskResults[1].firstMistakeKind,GermanMistakeKind.strongParticipleEnding);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final observed=GermanMistakeFocusAnalyzer.analyze(history:[GermanSessionResult.fromJson(completed!.toJson())]);
    expect(observed.patterns.single.strongParticipleEnding,isTrue);
    expect(observed.patterns.single.cleanEvidenceCount,0);
    expect(tester.takeException(),isNull);
  });
}
