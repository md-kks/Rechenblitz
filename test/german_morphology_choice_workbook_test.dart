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
  test('30 original morphology choices: 12 exact source spans, all 60 distractors and original answers',(){
    final all=GermanTaskCatalog.tasks.where(GermanRuleChoiceWorkbook.isMorphology).toList();
    expect(all,hasLength(30));
    for(final competency in [GermanCompetencyId.nounArticle,GermanCompetencyId.singularPlural,
      GermanCompetencyId.adjectiveRecognition,GermanCompetencyId.verbRecognition,GermanCompetencyId.verbInflection]){
      expect(all.where((t)=>t.competencyId==competency),hasLength(6));
    }
    final projected=all.where((t)=>t.singleGrammarSourceSpans!=null).toList();
    expect(projected,hasLength(12));
    for(final exercise in projected){
      final spans=exercise.singleGrammarSourceSpans!;
      expect(spans.map((s)=>s.text).join(),exercise.prompt);
      expect(spans.where((s)=>s.choiceIndex!=null).map((s)=>s.choiceIndex),unorderedEquals([0,1,2]));
    }
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.acceptedAnswers.length,1);
      expect(exercise.accepts(exercise.acceptedAnswers.single),isTrue);
      for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
        final error=GermanRuleChoiceWorkbook.classify(exercise,wrong);
        expect(error,isNotNull,reason:'${exercise.id}: $wrong');
        final guidance=GermanRuleChoiceWorkbook.guidance(error)!;
        expect(guidance.$2,isNot(guidance.$3));
        if(exercise.competencyId==GermanCompetencyId.singularPlural)
          expect(error,GermanRuleChoiceError.pluralDifferentNoun);
      }
    }
    expect(GermanRuleChoiceWorkbook.classify(task('g2-verb-inflect-read'),'liest'),GermanRuleChoiceError.personDuOrThird);
    expect(GermanRuleChoiceWorkbook.classify(task('g2-verb-inflect-play-he'),'spielen'),GermanRuleChoiceError.personBaseOrPlural);
  });

  testWidgets('own verb form, two actual person-form errors, resume and independent transfer', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g2-verb-inflect-go');final next=task('g2-verb-inflect-paint-you');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    final spoken=<String>[];
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[first,next],speak:(text)async {spoken.add(text);},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      expect(find.text('Du ___ nach Hause.'),findsOneWidget);
      expect(find.text('Grundform: gehen'),findsOneWidget);
      expect(find.text('Du gehst nach Hause.'),findsNothing);
      await tap(tester,option('gehe'));
      expect(find.text('Du gehe nach Hause.'),findsOneWidget);
      expect(draft?.currentRuleChoiceAnswer,'gehe');
      expect(find.text('Noch nicht. Diese Verbform passt zur Person „ich“.'),findsOneWidget);
      await tap(tester,option('geht'));
      expect(find.text('Du geht nach Hause.'),findsOneWidget);
      expect(draft?.currentRuleChoiceAnswer,'geht');
      expect(find.text('Noch nicht. Diese Verbform passt zum Beispiel zu „er, sie, es“ oder „ihr“.'),findsOneWidget);
      final hint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.personThirdOrIhr)!.$3;
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(find.text('Du geht nach Hause.'),findsOneWidget);
      expect(tester.getSemantics(option('geht')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      expect(find.text(hint),findsOneWidget);
      await tap(tester,option('gehst'));await tap(tester,option('malst'));
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    }finally{semantics.dispose();}
  });

  testWidgets('article gap displays own mark and distinct actual wrong article clues', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g2-noun-article-tree');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsOneWidget);
    expect(find.text('der Baum'),findsNothing);
    await tap(tester,option('die'));
    expect(find.text('die Baum'),findsOneWidget);
    expect(find.text('Noch nicht. Deine Wahl ist die weibliche Artikelform in der Einzahl.'),findsOneWidget);
    await tap(tester,option('das'));
    expect(find.text('das Baum'),findsOneWidget);
    expect(find.text('Noch nicht. Deine Wahl ist die sächliche Artikelform in der Einzahl.'),findsOneWidget);
    await tap(tester,option('der'));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('plural worksheet distinguishes original singular and own unrelated plural without invented spelling diagnosis', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g2-plural-ball');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text('der Ball'),findsOneWidget);
    final line=find.byKey(const ValueKey('german-morphology-plural-line'));
    expect(tester.widget<Text>(line).data,'___');
    await tap(tester,option('die Hände'));
    expect(tester.widget<Text>(line).data,'die Hände');
    expect(find.text('Noch nicht. Deine Wahl ist die Mehrzahl eines anderen Nomens.'),findsOneWidget);
    await tap(tester,option('die Bücher'));
    expect(tester.widget<Text>(line).data,'die Bücher');
    expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.pluralDifferentNoun)!.$3),findsOneWidget);
    await tap(tester,option('die Bälle'));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('actual noun and verb choices in original adjective sentence; independent verb recognition', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g2-adjective-soft');final next=task('g2-verb-runs');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[first,next],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('german-single-grammar-workbook')),findsOneWidget);
    expect(find.byKey(sheetKey),findsNothing);
    await tap(tester,direct(first,'Kissen'));
    expect(find.text('Noch nicht. Das gewählte Wort ist ein Nomen oder ein Name.'),findsOneWidget);
    await tap(tester,direct(first,'liegt'));
    expect(find.text('Noch nicht. Das gewählte Wort ist ein Verb.'),findsOneWidget);
    await tap(tester,direct(first,'weiche'));await tap(tester,direct(next,'rennt'));
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
  });

  testWidgets('original direct word spans at 320px 200 percent, no initial answer marking', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g2-adjective-warm');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},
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
