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
void main(){
  test('last 20 choice exercises retain the catalog answers and classify all 40 distractors',(){
    final all=GermanTaskCatalog.tasks.where(GermanRuleChoiceWorkbook.isEditingWorkbook).toList();
    expect(all,hasLength(20));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.dictionarySkills),hasLength(8));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.sentenceConnections),hasLength(6));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.textRevision),hasLength(6));
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue,reason:exercise.id);
      expect(exercise.acceptedAnswers.length,1);
      expect(GermanRuleChoiceWorkbook.classify(exercise,exercise.acceptedAnswers.single),isNull);
      for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
        final error=GermanRuleChoiceWorkbook.classify(exercise,wrong);
        expect(error,isNotNull,reason:'${exercise.id}: $wrong');
        final guidance=GermanRuleChoiceWorkbook.guidance(error)!;
        expect(guidance.$2,isNot(guidance.$3));
        expect(guidance.$2,isNot(contains(exercise.acceptedAnswers.single)));
        expect(guidance.$3,isNot(contains(exercise.acceptedAnswers.single)));
      }
    }
    expect(GermanRuleChoiceWorkbook.classify(task('g4-dictionary-guide-schraubenzieher'),'Schlange – Schrank'),GermanRuleChoiceError.dictionaryRangeEarly);
    expect(GermanRuleChoiceWorkbook.classify(task('g4-dictionary-guide-schraubenzieher'),'Schule – See'),GermanRuleChoiceError.dictionaryRangeLate);
  });

  testWidgets('connector gap shows only own choice, distinguishes two actual errors, resumes and transfers', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g4-connect-rain');final next=task('g4-connect-reason');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final line=find.byKey(const ValueKey('german-rule-choice-line'));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      expect(tester.widget<Text>(line).data,first.prompt);
      await tap(tester,option('Trotzdem'));
      expect(tester.widget<Text>(line).data,first.prompt.replaceFirst('___','Trotzdem'));
      expect(draft?.currentRuleChoiceAnswer,'Trotzdem');
      expect(find.text('Noch nicht. Deine Wahl drückt einen Gegensatz aus.'),findsOneWidget);
      await tap(tester,option('Oder'));
      expect(draft?.currentRuleChoiceAnswer,'Oder');
      expect(tester.widget<Text>(line).data,first.prompt.replaceFirst('___','Oder'));
      expect(find.text('Noch nicht. Deine Wahl stellt eine Alternative gegenüber.'),findsOneWidget);
      final hint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.connectorAlternative)!.$3;
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(tester.getSemantics(option('Oder')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      expect(tester.widget<Text>(line).data,first.prompt.replaceFirst('___','Oder'));
      expect(find.text(hint),findsOneWidget);
      await tap(tester,option(first.acceptedAnswers.single));
      expect(tester.widget<Text>(line).data,next.prompt);
      await tap(tester,option(next.acceptedAnswers.single));
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    }finally{semantics.dispose();}
  });

  testWidgets('dictionary guide bounds show own interval and distinct actual early and late errors', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-dictionary-guide-schraubenzieher');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    final line=find.byKey(const ValueKey('german-dictionary-choice-line'));
    expect(tester.widget<Text>(line).data,'___');
    await tap(tester,option('Schlange – Schrank'));
    expect(tester.widget<Text>(line).data,'Schlange – Schrank');
    expect(find.text('Noch nicht. Der gewählte Leitwortbereich endet alphabetisch zu früh.'),findsOneWidget);
    await tap(tester,option('Schule – See'));
    expect(tester.widget<Text>(line).data,'Schule – See');
    expect(find.text('Noch nicht. Der gewählte Leitwortbereich beginnt alphabetisch zu spät.'),findsOneWidget);
    expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.dictionaryRangeLate)!.$3),findsOneWidget);
    await tap(tester,option(exercise.acceptedAnswers.single));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('revision distinguishes actual unchanged repetition and incomplete fragments', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-revision-pronoun');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.descendant(of:find.byKey(const ValueKey('german-rule-choice-source')),matching:find.text(exercise.prompt)),findsOneWidget);
    await tap(tester,option(exercise.choices[1]));
    expect(find.text('Noch nicht. Die unnötigen Wiederholungen bleiben in deiner Wahl erhalten.'),findsOneWidget);
    await tap(tester,option(exercise.choices[2]));
    expect(find.text('Noch nicht. Deine Wahl besteht nur aus Stichwörtern statt vollständigen Sätzen.'),findsOneWidget);
    expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.revisionFragments)!.$3),findsOneWidget);
    await tap(tester,option(exercise.acceptedAnswers.single));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('all revision source and answer glyphs at 320px 200 percent; no assessment hint', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g4-revision-order');GermanSessionResult? completed;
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
