import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_coded_sequence_presentation.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_written_sequence_evidence.dart';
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
    if(finder.evaluate().isEmpty)await tester.scrollUntilVisible(finder,240,maxScrolls:120,scrollable:find.byType(Scrollable).first);
  }
  await tester.ensureVisible(finder);await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester,Finder finder)async {
  await reveal(tester,finder);
  final rect=tester.getRect(finder).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(rect.isEmpty,isFalse);await tester.tapAt(rect.center);await tester.pumpAndSettle();
}
const kind=GermanMistakeKind.textSequence;
GermanSessionResult evidence(String id,DateTime time,{String? wrong,bool readAloud=false}){
  final exercise=task(id);
  final result=GermanTaskResult(taskId:id,competencyId:exercise.competencyId,
      correctFirstTry:wrong==null,incorrectAttempts:wrong==null?0:1,responseMs:1000,usedReadAloud:readAloud,
      firstMistakeKind:wrong==null?null:GermanAnswerFeedback.kindForIncorrect(exercise,wrong));
  return GermanSessionResult(gradeLevel:GradeLevel.fourth,startedAt:time.subtract(const Duration(minutes:1)),
      finishedAt:time,taskResults:[result]);
}
String displayed(GermanTask task,String raw)=>GermanCodedSequencePresentation.displayChoice(task.id,raw);
void main(){
  test('plant display is a bijection, not ascending, with unchanged raw answers and classifier',(){
    final plant=task('g4-sequence-plant');final library=task('g4-sequence-library');
    expect(plant.acceptedAnswers.single,'1 – 2 – 3 – 4');
    expect(plant.choices,['1 – 2 – 3 – 4','3 – 1 – 4 – 2','4 – 2 – 1 – 3']);
    expect(plant.choices.map((v)=>displayed(plant,v)).toList(),
      ['C – A – D – B','D – C – B – A','B – A – C – D']);
    expect(plant.accepts(displayed(plant,plant.acceptedAnswers.single)),isFalse);
    expect(plant.accepts(plant.acceptedAnswers.single),isTrue);
    expect(GermanRuleChoiceWorkbook.classify(plant,plant.choices[1]),GermanRuleChoiceError.sequenceFirstDependency);
    expect(GermanRuleChoiceWorkbook.classify(plant,plant.choices[2]),GermanRuleChoiceError.sequenceDependency);
    final rows=GermanCodedSequencePresentation.displayRows(plant.id,plant.prompt);
    expect(rows,['A Samen einsetzen','C Erde in den Topf füllen','B Topf ans Licht stellen','D vorsichtig gießen']);
    expect(rows.map((row)=>row.split(' ').first).join(' – '),isNot(displayed(plant,plant.acceptedAnswers.single)));
    expect(plant.promptForSpeech,'A: Samen einsetzen. C: Erde in den Topf füllen. B: Topf ans Licht stellen. D: vorsichtig gießen');
    expect(library.choices.map((v)=>displayed(library,v)),library.choices);
    expect(library.promptForSpeech,'B: im Katalog suchen. A: Buch auswählen. D: Regalnummer finden. C: mit Ausweis ausleihen');
    expect(GermanCodedSequencePresentation.displayChoice(plant.id,'___'),'___');
  });

  test('coded error enters same written chronology scaffold and later complete ordering on new sources',(){
    final at=DateTime(2027,1,1,9);final later=at.add(const Duration(days:1));
    final now=at.add(const Duration(days:5));
    final history=[evidence('g4-sequence-plant',at,wrong:'3 – 1 – 4 – 2')];
    GermanMistakeFocus focus()=>GermanMistakeFocusAnalyzer.analyze(history:history,now:now);
    expect(focus().isEmpty,isTrue);
    history.add(evidence('g3-sequence-cocoa',at,wrong:'Sie erwärmt die Milch.'));
    expect(focus().patterns.single.kind,kind);
    expect(focus().isGuidedPriority(task('g3-sequence-plant')),isFalse);
    List<GermanTask> round()=>GermanPracticePlanner.buildCompetencyRound(
      gradeLevel:GradeLevel.fourth,competencyId:GermanCompetencyId.textSequence,history:history,taskCount:4,now:now);
    final guide=round().first;
    expect(guide.interaction,GermanTaskInteraction.singleChoice);
    history.add(evidence(guide.id,at.add(const Duration(minutes:5))));
    expect(focus().patterns.single.needsGuidedPractice,isTrue);
    history.add(evidence(guide.id,later));
    expect(focus().patterns.single.needsIndependentConfirmation,isTrue);
    expect(round().first.interaction,GermanTaskInteraction.wordOrder);
    history.add(evidence('g3-sequence-plant-order',later.add(const Duration(hours:1))));
    expect(focus().patterns.single.cleanEvidenceCount,0);
    final first=round().first;
    expect(first.id,isNot('g3-sequence-plant-order'));
    history.add(evidence(first.id,later.add(const Duration(days:1))));
    expect(focus().patterns.single.cleanEvidenceCount,1);
    final next=round().firstWhere((t)=>t.interaction==GermanTaskInteraction.wordOrder &&
        GermanWrittenSequenceEvidence.key(t)!=GermanWrittenSequenceEvidence.key(first) &&
        GermanMistakeFocus.isFreshFor(focus().patterns.single,t));
    history.add(evidence(next.id,later.add(const Duration(days:2))));
    expect(focus().isEmpty,isTrue);
  });

  testWidgets('320px 200 percent actual displayed wrong codes preserve raw draft and staged feedback', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final plant=task('g4-sequence-plant');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[plant],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    final line=find.byKey(const ValueKey('german-coded-sequence-line'));
    await reveal(tester,line);
    expect(tester.widget<Text>(line).data,'___');
    for(final raw in plant.choices){
      final label=displayed(plant,raw);
      final finder=find.descendant(of:option(label),matching:find.text(label));
      await reveal(tester,finder);
      expect(find.text(raw),findsNothing);
      final paragraph=tester.renderObject<RenderParagraph>(finder);
      for(final glyph in RegExp(r'\S').allMatches(label)){
        final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
        expect(boxes,isNotEmpty);
        for(final box in boxes){
          expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
          expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
        }
      }
    }
    await tap(tester,option('D – C – B – A'));
    expect(draft?.currentRuleChoiceAnswer,'3 – 1 – 4 – 2');
    final firstHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.sequenceFirstDependency)!.$2;
    await reveal(tester,find.text(firstHint));
    expect(find.text(firstHint),findsOneWidget);
    await tap(tester,option('B – A – C – D'));
    expect(draft?.currentRuleChoiceAnswer,'4 – 2 – 1 – 3');
    expect(draft?.incorrectAttempts,2);
    final secondHint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.sequenceDependency)!.$3;
    await reveal(tester,find.text(secondHint));
    expect(find.text(secondHint),findsOneWidget);
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    expect(saved.currentRuleChoiceAnswer,'4 – 2 – 1 – 3');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    await reveal(tester,line);
    expect(tester.widget<Text>(line).data,'B – A – C – D');
    await reveal(tester,find.text(secondHint));expect(find.text(secondHint),findsOneWidget);
    await tap(tester,option('C – A – D – B'));
    expect(completed?.taskResults.single.incorrectAttempts,2);
    expect(completed?.taskResults.single.firstMistakeKind,kind);
    expect(tester.takeException(),isNull);
  });

  testWidgets('assessment and actual read aloud use visible codes, not raw numeric prompt', (tester)async{
    tester.view.physicalSize=const Size(412,915);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final plant=task('g4-sequence-plant');final library=task('g4-sequence-library');
    final independent=task('g3-sequence-homework');
    final spoken=<String>[];GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[plant,library,independent],speak:(value)async{spoken.add(value);},
      supportEnabled:false,sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    await tap(tester,find.byKey(const ValueKey('german-task-read-aloud')));
    expect(spoken.single,plant.promptForSpeech);
    expect(spoken.single,isNot(contains('1 Erde')));
    await tap(tester,option('C – A – D – B'));
    await tap(tester,option(library.choices[1]));
    await reveal(tester,find.text(GermanAnswerFeedback.retry));
    expect(find.text(GermanAnswerFeedback.retry),findsOneWidget);
    expect(find.text('Denkhinweis'),findsNothing);
    await tap(tester,option(library.acceptedAnswers.single));
    await tap(tester,option(independent.acceptedAnswers.single));
    expect(completed?.kind,GermanSessionKind.assessment);
    expect(completed?.taskResults.first.usedReadAloud,isTrue);
    expect(completed?.taskResults.first.independentCorrectFirstTry,isFalse);
    expect(completed?.taskResults[1].incorrectAttempts,1);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(find.text('Denkhinweis'),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
