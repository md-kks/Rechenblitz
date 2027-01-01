import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_sentence_connection_evidence.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_answer_feedback.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_rule_choice_workbook.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id)=>GermanTaskCatalog.tasks.firstWhere((t)=>t.id==id);
const sheetKey=ValueKey('german-rule-choice-workbook');
Finder option(String text)=>find.widgetWithText(FilledButton,text);
Future<void> reveal(WidgetTester tester, Finder finder) async {
  if(finder.evaluate().isEmpty){
    // A previous hint may have scrolled below the lazy-built answer cards.
    final position=tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.minScrollExtent);
    await tester.pumpAndSettle();
    if(finder.evaluate().isEmpty)await tester.scrollUntilVisible(finder,100,scrollable:find.byType(Scrollable).first);
  }
  await tester.ensureVisible(finder);await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester,Finder finder)async {
  await reveal(tester,finder);
  final rect=tester.getRect(finder).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(rect.isEmpty,isFalse);await tester.tapAt(rect.center);await tester.pumpAndSettle();
}
const kind=GermanMistakeKind.sentenceConnection;
GermanSessionResult evidence(String id,DateTime time,{String? wrong,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong));
  return GermanSessionResult(gradeLevel:GradeLevel.fourth,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
void main(){
  test('actual sentence connection pool has six guided and twelve productive tasks, three paired sources',(){
    final all=GermanTaskCatalog.tasks.where(GermanSentenceConnectionEvidence.appliesTo).toList();
    expect(all.where(GermanSentenceConnectionEvidence.isGuided),hasLength(6));
    expect(all.where(GermanSentenceConnectionEvidence.isProductive),hasLength(12));
    expect(all.map(GermanSentenceConnectionEvidence.key).toSet(),hasLength(15));
    for(final id in ['g4-connect-rain','g4-connect-sick','g4-connect-contrast']){
      expect(GermanSentenceConnectionEvidence.key(task(id)),GermanSentenceConnectionEvidence.key(task('$id-write')));
      expect(task(id).prompt,isNot(task('$id-write').prompt));
    }
  });

  test('observed connection errors lead to choice scaffolding and delayed productive application',(){
    final first=DateTime(2027,1,1,9);final latest=first.add(const Duration(days:1));
    final now=latest.add(const Duration(days:5));
    const typedWrong='Es regnet stark. Trotzdem nimmt Mia einen Schirm mit.';
    expect(GermanAnswerFeedback.kindForIncorrect(task('g4-connect-rain-write'),typedWrong),kind);
    final history=[
      evidence('g4-connect-rain',first,wrong:'Oder'),
      evidence('g4-connect-rain-write',first.add(const Duration(hours:1)),wrong:typedWrong),
    ];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue); // two errors, only one source
    history.add(evidence('g4-connect-sick',latest,wrong:'danach',readAloud:true));
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g4-connect-sick',latest,wrong:'danach'));
    expect(focus().patterns.single.kind,kind);
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    final guided=task('g4-connect-reason');
    final productive=task('g4-connect-frost-write');
    expect(focus().isGuidedPriority(guided),isTrue);
    expect(focus().isGuidedPriority(task('g4-connect-rain')),isFalse);
    expect(focus().priorityFor(guided),greaterThan(focus().priorityFor(productive)));
    expect(focus().priorityFor(task('g3-write-afternoon-tower')),0);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.sentenceConnections,history:history,taskCount:4,now:now);
    expect(round().first.interaction,GermanTaskInteraction.singleChoice);
    history.add(evidence('g4-connect-contrast',latest.add(const Duration(minutes:5)),readAloud:true));
    history.add(evidence(guided.id,latest.add(const Duration(minutes:10))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(hours:13)),readAloud:true));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guided.id,latest.add(const Duration(days:1))));
    history.add(evidence('g4-connect-sequence',latest.add(const Duration(days:1,hours:1))));
    expect(focus().patterns.single.guidedEvidenceCount,2);
    expect(focus().patterns.single.cleanEvidenceCount,0);
    expect(focus().patterns.single.needsIndependentConfirmation,isTrue);
    expect(round().first.interaction,GermanTaskInteraction.typedText);
    // Old failed source and even early, assisted scaffold do not count as new applications.
    final exposed=task('g4-connect-contrast-write');
    expect(GermanMistakeFocus.isFreshFor(focus().patterns.single,exposed),isFalse);
    history.add(evidence(exposed.id,latest.add(const Duration(days:2))));
    history.add(evidence('g4-connect-rain-write',latest.add(const Duration(days:2))));
    history.add(evidence('g4-revision-pronoun-write',latest.add(const Duration(days:2))));
    history.add(evidence(productive.id,latest.add(const Duration(days:2)),readAloud:true));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    history.add(evidence(productive.id,latest.add(const Duration(days:2,hours:1))));
    history.add(evidence(productive.id,latest.add(const Duration(days:3))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    history.add(evidence('g4-connect-battery-write',latest.add(const Duration(days:4))));
    expect(focus().isEmpty,isTrue);
  });

  testWidgets('actual narrow connector errors, resumed hint and independent written application', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final first=task('g4-connect-rain');final next=task('g4-connect-battery-write');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,option('Trotzdem'));
    expect(draft?.currentFirstMistakeKind,kind);
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.connectorContrast)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option('Oder'));
    expect(draft?.currentRuleChoiceAnswer,'Oder');
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.connectorAlternative)!.$3;
    await reveal(tester,find.text(secondHint));
    final paragraph=tester.renderObject<RenderParagraph>(find.text(secondHint));
    for(final glyph in RegExp(r'\S').allMatches(secondHint)){
      final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
      expect(boxes,isNotEmpty);
      for(final box in boxes){
        expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
        expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
      }
    }
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    expect(saved.currentFirstMistakeKind,kind);
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,find.text(secondHint));
    expect(find.text(secondHint),findsOneWidget);
    await tap(tester,option(first.acceptedAnswers.single));
    final field=find.byKey(const ValueKey('german-workbook-writing-line'));
    await reveal(tester,field);
    expect(tester.widget<TextField>(field).controller!.text,isEmpty);
    await tester.enterText(field,next.acceptedAnswers.last);await tester.pumpAndSettle();
    await tap(tester,find.widgetWithText(FilledButton,'Prüfen'));
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.first.firstMistakeKind,kind);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
