import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_final_consonant_evidence.dart';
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
String wrong(GermanTask exercise){
  if(exercise.spellingBlankBase!=null){
    final base=exercise.spellingBlankBase!;
    return exercise.choices.where((v)=>v!=base).map((v)=>base+v).firstWhere((v)=>!exercise.accepts(v));
  }
  return exercise.choices.firstWhere((v)=>!exercise.accepts(v));
}
void main(){
  test('six unseen-word gaps have context but no displayed checking word',(){
    final all=GermanTaskCatalog.tasks.where(GermanFinalConsonantEvidence.appliesTo);
    final guided=all.where(GermanFinalConsonantEvidence.isGuided);
    final independent=all.where(GermanFinalConsonantEvidence.isIndependent);
    expect(guided,hasLength(19));
    expect(independent,hasLength(6));
    expect(independent.map(GermanFinalConsonantEvidence.key).toSet(),hasLength(6));
    for(final exercise in independent){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.prompt,contains('…'));
      expect(exercise.instruction, isNot(contains(exercise.acceptedAnswers.single)));
      expect(exercise.prompt,isNot(contains(exercise.acceptedAnswers.single)));
      expect(exercise.accepts(wrong(exercise)),isFalse);
      expect(GermanAnswerFeedback.kindForIncorrect(exercise,wrong(exercise)),GermanMistakeKind.spelling);
    }
    expect(GermanFinalConsonantEvidence.key(task('g3-spell-korb-build')),
        GermanFinalConsonantEvidence.key(task('g4-spell-korb-build')));
    expect(GermanFinalConsonantEvidence.appliesTo(task('g3-spelling-strategy-haeuser')),isFalse);
  });
  test('recurrence on separate word families selects guided then two unseen delayed gaps',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    final korb=task('g3-spell-korb-build'),korbob=task('g4-spell-korb-build');
    final hand=task('g3-spell-hand-build');
    final history=[
      evidence('g3-final-consonant-pferd',at.subtract(const Duration(days:40))),
      evidence(korb.id,at,wrong:wrong(korb)),
      evidence(korbob.id,at.add(const Duration(hours:1)),wrong:wrong(korbob)),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence(hand.id,latest,wrong:wrong(hand)));
    expect(focus().patterns.single.kind,GermanMistakeKind.finalConsonant);
    expect(focus().patterns.single.evidenceTaskIds,contains(hand.id));
    expect(focus().priorityFor(task('g3-spelling-strategy-haeuser')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.spellingStrategies,history:history,taskCount:4,now:now);
    final guided=round().first;
    expect(GermanFinalConsonantEvidence.isGuided(guided),isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    expect(focus().patterns.single.guidedEvidenceCount,1);
    history.add(evidence('g3-final-consonant-lied',latest.add(const Duration(hours:11))));
    history.add(evidence('g3-final-consonant-sieb',latest.add(const Duration(days:1,hours:1)),readAloud:true));
    for(final id in ['g3-final-consonant-pferd','g3-final-consonant-lied','g3-final-consonant-sieb']){
      expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,task(id)),isFalse);
      history.add(evidence(id,latest.add(const Duration(days:2))));
    }
    history.add(evidence('g3-spelling-strategy-haeuser',latest.add(const Duration(days:2,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final first=round().first;
    expect(GermanFinalConsonantEvidence.isIndependent(first),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,first),isTrue);
    history.add(evidence(first.id,latest.add(const Duration(days:3))));
    history.add(evidence(first.id,latest.add(const Duration(days:3,hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final second=round().first;
    expect(GermanFinalConsonantEvidence.isIndependent(second),isTrue);
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,second),isTrue);
    expect(second.id,isNot(first.id));
    history.add(evidence(second.id,latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });
  test('exhausted confirmation pool remains open and unrelated derivation focus is separate',(){
    final at=DateTime(2027,1,1,9),latest=at.add(const Duration(days:1));
    final old=GermanTaskCatalog.tasks.where(GermanFinalConsonantEvidence.isIndependent);
    final hand=task('g3-spell-hand-build'),rad=task('g3-spell-rad-build');
    final history=[
      for(final exercise in old)evidence(exercise.id,at.subtract(const Duration(days:40))),
      evidence(hand.id,at,wrong:wrong(hand)),
      evidence(rad.id,latest,wrong:wrong(rad)),
      evidence('g3-spell-berg-build',latest.add(const Duration(days:1))),
      for(final exercise in old)evidence(exercise.id,latest.add(const Duration(days:2))),
    ];
    final now=latest.add(const Duration(days:4));
    var focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.single.cleanEvidenceCount,0);
    expect(focus.patterns.single.guidedEvidenceCount,1);
    final insight=GermanLearningInsightAnalyzer.analyze(history:history,
        progress:[GermanProgressAnalyzer.forCompetency(GermanCompetencyId.spellingStrategies,history)],now:now).single;
    expect(insight.nextStep,contains('fehlen'));
    for(final id in ['g3-spelling-strategy-haeuser','g3-spelling-strategy-baeume']){
      history.add(evidence(id,latest,wrong:wrong(task(id))));
    }
    focus=GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus.patterns.map((p)=>p.kind),unorderedEquals([GermanMistakeKind.spelling,GermanMistakeKind.finalConsonant]));
  });
  testWidgets('actual narrow final letter errors, staged own checking word, raw draft and independent follow-up',(tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final pferd=task('g3-final-consonant-pferd'),sieb=task('g3-final-consonant-sieb'),next=task('g3-final-consonant-krug');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[pferd,sieb,next],speak:(_) async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    Future<void> put(String letter)async{
      await tap(tester,find.byKey(ValueKey('german-spelling-choice-$letter')));
      await tap(tester,find.byKey(const ValueKey('german-word-builder-submit')));
    }
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    expect(find.text('Pferde'),findsNothing);
    await put('t');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.spelling);
    final first=GermanSupportCatalog.firstHintForTask(pferd,mistakeKind:GermanMistakeKind.spelling);
    await reveal(tester,find.text(first));expect(find.text(first),findsOneWidget);
    await put('d');
    await put('p');
    expect(draft?.currentFirstMistakeKind,GermanMistakeKind.spelling);
    final feedback=GermanAnswerFeedback.forIncorrect(sieb,'Siep');
    await reveal(tester,find.text(feedback));expect(find.text(feedback),findsOneWidget);
    await put('p');
    final hint=GermanSupportCatalog.secondHintForTask(sieb,mistakeKind:GermanMistakeKind.spelling);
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
    expect(saved.currentOrderedWords,['Sie','p']);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(hint));expect(find.text(hint),findsOneWidget);
    await put('b');
    await put('g');
    expect(completed?.taskResults[0].firstMistakeKind,GermanMistakeKind.spelling);
    expect(completed?.taskResults[1].firstMistakeKind,GermanMistakeKind.spelling);
    expect(completed?.taskResults[1].incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    final observed=GermanMistakeFocusAnalyzer.analyze(history:[GermanSessionResult.fromJson(completed!.toJson())]);
    expect(observed.patterns.single.finalConsonant,isTrue);
    expect(observed.patterns.single.cleanEvidenceCount,0);
    expect(tester.takeException(),isNull);
  });
}
