import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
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
void main(){
  test('26 original language-rule choices, every distractor classified, warning contexts explicit',(){
    final all=GermanTaskCatalog.tasks.where((t)=>GermanRuleChoiceWorkbook.appliesTo(t) && !GermanRuleChoiceWorkbook.isLexical(t) && !GermanRuleChoiceWorkbook.isGrammar(t) && !GermanRuleChoiceWorkbook.isMorphology(t) && !GermanRuleChoiceWorkbook.isFoundational(t) && !GermanRuleChoiceWorkbook.isReadingWorkbook(t) && !GermanRuleChoiceWorkbook.isEditingWorkbook(t)).toList();
    expect(all,hasLength(26));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.spellingStrategies),hasLength(8));
    for(final competency in [GermanCompetencyId.directSpeechPunctuation,GermanCompetencyId.sentencePunctuation,GermanCompetencyId.sentenceTypes]){
      expect(all.where((t)=>t.competencyId==competency),hasLength(6));
    }
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.acceptedAnswers.length,1);
      expect(exercise.accepts(exercise.acceptedAnswers.single),isTrue);
      expect(GermanRuleChoiceWorkbook.classify(exercise,exercise.acceptedAnswers.single),isNull);
      for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
        final error=GermanRuleChoiceWorkbook.classify(exercise,wrong);
        expect(error,isNotNull,reason:'${exercise.id}: $wrong');
        final guidance=GermanRuleChoiceWorkbook.guidance(error)!;
        expect(guidance.$2,isNot(guidance.$3));
      }
    }
    expect(task('g2-punctuation-stop').instruction,contains('deutlicher Warnruf'));
    expect(task('g2-punctuation-warning').instruction,contains('deutlicher Warnruf'));
    expect(task('g2-punctuation-sun').instruction,contains('ohne besonderen Nachdruck'));
    final tag=task('g3-spelling-strategy-tag');
    expect(GermanRuleChoiceWorkbook.classify(tag,'Tag'),GermanRuleChoiceError.unchangedWord);
    expect(GermanRuleChoiceWorkbook.classify(tag,'tagsüber'),GermanRuleChoiceError.compoundBoundary);
  });

  testWidgets('actual spelling strategy choices show distinct feedback, resume and independent new word', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g3-spelling-strategy-tag');final next=task('g3-spelling-strategy-korb');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      expect(find.byKey(sheetKey),findsOneWidget);
      for(final value in first.choices)expect(tester.getSemantics(option(value)).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isFalse);
      await tap(tester,option('Tag'));
      expect(draft?.currentRuleChoiceAnswer,'Tag');
      expect(find.text('Noch nicht. Das Wort bleibt in deiner Wahl unverändert.'),findsOneWidget);
      expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.unchangedWord)!.$2),findsOneWidget);
      await tap(tester,option('tagsüber'));
      expect(draft?.currentRuleChoiceAnswer,'tagsüber');
      expect(find.text('Noch nicht. Die gewählte Zusammensetzung macht den letzten Laut nicht deutlich.'),findsOneWidget);
      final hint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.compoundBoundary)!.$3;
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(tester.getSemantics(option('tagsüber')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      expect(find.text(hint),findsOneWidget);
      await tap(tester,option('Tage'));await tap(tester,option('Körbe'));
      expect(completed?.taskResults.first.firstMistakeKind,GermanMistakeKind.spelling);
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    }finally{semantics.dispose();}
  });

  testWidgets('only own sentence-ending mark is placed; two wrong marks produce separate guidance', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g2-punctuation-sun');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text('${exercise.prompt} ___'),findsOneWidget);
    expect(find.text('${exercise.prompt}.'),findsNothing);
    await tap(tester,option('?'));
    expect(find.text('${exercise.prompt}?'),findsOneWidget);
    expect(find.text('Noch nicht. Prüfe, ob hier wirklich eine Antwort erwartet wird.'),findsOneWidget);
    await tap(tester,option('!'));
    expect(find.text('${exercise.prompt}!'),findsOneWidget);
    expect(find.text('Noch nicht. Prüfe, ob hier besonderer Nachdruck gemeint ist.'),findsOneWidget);
    await tap(tester,option('.'));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('direct speech selection differentiates missing and misplaced punctuation', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-direct-speech-call');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    await tap(tester,option(exercise.choices[1]));
    expect(find.text('Noch nicht. Prüfe sowohl den Übergang zur Rede als auch ihr Satzende.'),findsOneWidget);
    await tap(tester,option(exercise.choices[2]));
    expect(find.text('Noch nicht. Prüfe den Übergang vom Begleitsatz zur wörtlichen Rede.'),findsOneWidget);
    await tap(tester,option(exercise.acceptedAnswers.single));
    expect(completed?.taskResults.single.firstMistakeKind,GermanMistakeKind.directSpeechPunctuation);
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('full speech options and source glyphs at 320px 200 percent, no answer revealed in assessment', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g4-direct-speech-reply');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},
      supportEnabled:false,sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    for(final value in [exercise.prompt,...exercise.choices]){
      final label=value==exercise.prompt?find.text(value):find.descendant(of:option(value),matching:find.text(value));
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
    await tap(tester,option(exercise.acceptedAnswers.single));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(find.text('Denkhinweis'),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
