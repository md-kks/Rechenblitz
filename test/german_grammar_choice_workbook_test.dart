import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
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
  if(finder.evaluate().isEmpty)await tester.scrollUntilVisible(finder,100,scrollable:find.byType(Scrollable).first);
  await tester.ensureVisible(finder);await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester,Finder finder)async {
  await reveal(tester,finder);
  final rect=tester.getRect(finder).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(rect.isEmpty,isFalse);await tester.tapAt(rect.center);await tester.pumpAndSettle();
}
Finder direct(GermanTask task,String value){
  final spans=task.singleGrammarSourceSpans;
  final display=spans==null?value:spans.firstWhere((s)=>s.choiceIndex==task.choices.indexOf(value)).text;
  return option(display);
}
void main(){
  test('24 grammar choices retain original answers; only 14 project directly, two detached predicates separate',(){
    final all=GermanTaskCatalog.tasks.where(GermanRuleChoiceWorkbook.isGrammar).toList();
    expect(all,hasLength(24));
    for(final competency in [GermanCompetencyId.subjectPredicate,GermanCompetencyId.sentenceConstituents,GermanCompetencyId.verbTenses]){
      expect(all.where((t)=>t.competencyId==competency),hasLength(8));
    }
    final projected=all.where((t)=>t.singleGrammarSourceSpans!=null).toList();
    expect(projected,hasLength(14));
    for(final exercise in projected){
      final spans=exercise.singleGrammarSourceSpans!;
      expect(spans.map((s)=>s.text).join(),exercise.prompt);
      expect(spans.where((s)=>s.choiceIndex!=null).map((s)=>s.choiceIndex),unorderedEquals([0,1,2]));
    }
    for(final id in ['g4-predicate-separable-rest','g4-predicate-separable-prepare']){
      expect(task(id).singleGrammarSourceSpans,isNull);
      expect(task(id).acceptedAnswers.single.contains(' '),isTrue);
    }
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.verbTenses&&t.prompt.contains('___')),hasLength(6));
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.acceptedAnswers.length,1);
      expect(exercise.accepts(exercise.acceptedAnswers.single),isTrue);
      for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
        final error=GermanRuleChoiceWorkbook.classify(exercise,wrong);
        expect(error,isNotNull,reason:'${exercise.id}: $wrong');
        final guidance=GermanRuleChoiceWorkbook.guidance(error)!;
        expect(guidance.$2,isNot(guidance.$3));
      }
    }
    expect(GermanRuleChoiceWorkbook.classify(task('g3-tense-go'),'geht'),GermanRuleChoiceError.tenseAgreement);
    expect(GermanRuleChoiceWorkbook.classify(task('g4-tense-perfect-read'),'las'),GermanRuleChoiceError.tenseSimplePast);
  });

  testWidgets('actual chosen subject and means in time question, resume and independent direct transfer', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g3-constituent-when');final next=task('g4-constituent-means-train');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    final spoken=<String>[];
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[first,next],speak:(text)async {spoken.add(text);},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('german-single-grammar-workbook')),findsOneWidget);
      expect(find.byKey(sheetKey),findsNothing);
      expect(find.text('fährt'),findsOneWidget);
      expect(option('fährt'),findsNothing);
      for(final value in first.choices)expect(tester.getSemantics(direct(first,value)).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isFalse);
      await tap(tester,direct(first,'Lea'));
      expect(draft?.currentRuleChoiceAnswer,'Lea');
      expect(find.text('Noch nicht. Deine Wahl bezeichnet, wer oder was im Satz handelt.'),findsOneWidget);
      expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.grammarSubject)!.$2),findsOneWidget);
      await tap(tester,direct(first,'mit dem Bus'));
      expect(draft?.currentRuleChoiceAnswer,'mit dem Bus');
      expect(find.text('Noch nicht. Deine Wahl beschreibt, womit jemand etwas tut.'),findsOneWidget);
      final hint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.grammarMeans)!.$3;
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(tester.getSemantics(direct(first,'mit dem Bus')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      expect(find.text(hint),findsOneWidget);
      await tap(tester,direct(first,'Am Morgen'));await tap(tester,direct(next,next.acceptedAnswers.single));
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    }finally{semantics.dispose();}
  });

  testWidgets('tense gap shows only own actual verb, simple past versus present specific clues', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-tense-perfect-read');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsOneWidget);
    expect(find.text(exercise.prompt.replaceFirst('___','gelesen')),findsNothing);
    await tap(tester,option('las'));
    expect(find.text(exercise.prompt.replaceFirst('___','las')),findsOneWidget);
    expect(find.text('Noch nicht. Deine Wahl ist eine einfache Vergangenheitsform.'),findsOneWidget);
    await tap(tester,option('liest'));
    expect(find.text(exercise.prompt.replaceFirst('___','liest')),findsOneWidget);
    expect(find.text('Noch nicht. Deine Wahl steht für die Gegenwart.'),findsOneWidget);
    expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.tensePresent)!.$3),findsOneWidget);
    await tap(tester,option('gelesen'));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('detached predicate is not falsely reconstructed as contiguous text', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-predicate-separable-rest');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsOneWidget);
    expect(find.byKey(const ValueKey('german-single-grammar-workbook')),findsNothing);
    expect(find.byKey(sheetKey),findsOneWidget);
    await tap(tester,option('die Spieler'));
    expect(find.text('Noch nicht. Deine Wahl bezeichnet, wer oder was im Satz handelt.'),findsOneWidget);
    await tap(tester,option('ruhen sich aus'));
    expect(completed?.taskResults.single.incorrectAttempts,1);
  });

  testWidgets('complete original grammar spans at 320px 200 percent, no initial answer marking', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g4-constituent-means-train');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},
      supportEnabled:false,sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    for(final span in exercise.singleGrammarSourceSpans!.where((s)=>s.text.trim().isNotEmpty)){
      final value=span.choiceIndex==null?span.text.trim():span.text;
      final label=span.choiceIndex==null?find.text(value):find.descendant(of:option(value),matching:find.text(value));
      await reveal(tester,label);
      final paragraph=tester.renderObject<RenderParagraph>(label);
      for(final glyph in RegExp(r'\S').allMatches(value)){
        final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
        expect(boxes,isNotEmpty);
        for(final box in boxes){
          expect(box.left,greaterThanOrEqualTo(-1));
          expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
          expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
        }
      }
    }
    await tap(tester,direct(exercise,exercise.acceptedAnswers.single));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(find.text('Denkhinweis'),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
