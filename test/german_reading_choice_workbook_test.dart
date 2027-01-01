import 'dart:ui' show SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_coded_sequence_presentation.dart';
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
  test('46 reading choices preserve original answers and classify every actual distractor',(){
    final all=GermanTaskCatalog.tasks.where(GermanRuleChoiceWorkbook.isReadingWorkbook).toList();
    expect(all,hasLength(46));
    for(final competency in [GermanCompetencyId.sentenceComprehension,GermanCompetencyId.textInformation,GermanCompetencyId.textMainIdea]){
      expect(all.where((t)=>t.competencyId==competency),hasLength(competency==GermanCompetencyId.textInformation?14:6));
    }
    for(final competency in [GermanCompetencyId.readingInference,GermanCompetencyId.textSequence]){
      expect(all.where((t)=>t.competencyId==competency),hasLength(competency==GermanCompetencyId.readingInference?12:8));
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
        expect(guidance.$2,isNot(contains(exercise.acceptedAnswers.single)));
        expect(guidance.$3,isNot(contains(exercise.acceptedAnswers.single)));
      }
    }
    final coded=all.where(GermanRuleChoiceWorkbook.hasCodedSequence).toList();
    expect(coded,hasLength(2));
    for(final exercise in coded){
      final rows=GermanRuleChoiceWorkbook.sequenceSourceRows(exercise);
      expect(rows,unorderedEquals(exercise.prompt.split(' · ')));
      expect(exercise.choices, isNot(contains(rows.map((s)=>s.split(' ').first).join(' – '))));
      expect(exercise.instruction,contains('Kennzeichen'));
    }
  });

  testWidgets('literal detail actual later versus absent, resume and independent new passage', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g2-text-info-zoo');final next=task('g2-text-info-school');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      expect(find.text(first.prompt),findsOneWidget);
      await tap(tester,option('die Pinguine'));
      expect(draft?.currentRuleChoiceAnswer,'die Pinguine');
      expect(find.text('Noch nicht. Diese Angabe steht im Text, kommt aber später.'),findsOneWidget);
      await tap(tester,option('die Löwen'));
      expect(draft?.currentRuleChoiceAnswer,'die Löwen');
      expect(find.text('Noch nicht. Diese Sache oder dieses Tier wird nicht genannt.'),findsOneWidget);
      final hint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.detailThing)!.$3;
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(tester.getSemantics(option('die Löwen')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      expect(find.text(hint),findsOneWidget);
      await tap(tester,option('die Giraffen'));await tap(tester,option('um acht Uhr'));
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    }finally{semantics.dispose();}
  });

  testWidgets('inference distinguishes conflicting clues from unsupported explanation', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g3-inference-raincoat');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsOneWidget);
    await tap(tester,option(exercise.choices[1]));
    expect(find.text('Noch nicht. Diese Schlussfolgerung passt nicht zu wichtigen Hinweisen im Text.'),findsOneWidget);
    await tap(tester,option(exercise.choices[2]));
    expect(find.text('Noch nicht. Für diese Vermutung fehlen passende Hinweise im Text.'),findsOneWidget);
    expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.inferenceUnsupported)!.$3),findsOneWidget);
    await tap(tester,option(exercise.acceptedAnswers.single));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('coded sequence displays original steps once and only own submitted order', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-sequence-plant');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    final source=find.byKey(const ValueKey('german-coded-sequence-source'));
    expect(source,findsOneWidget);
    final line=find.byKey(const ValueKey('german-coded-sequence-line'));
    expect(tester.widget<Text>(line).data,'___');
    for(final row in exercise.prompt.split(' · ')){
      expect(find.descendant(of:source,matching:find.text(row.substring(row.indexOf(' ')+1))),findsOneWidget);
    }
    await tap(tester,option(GermanCodedSequencePresentation.displayChoice(exercise.id,exercise.choices[1])));
    expect(tester.widget<Text>(line).data,'D – C – B – A');
    expect(find.text('Noch nicht. Der Beginn dieser Reihenfolge passt nicht zum geforderten Ablauf.'),findsOneWidget);
    await tap(tester,option(GermanCodedSequencePresentation.displayChoice(exercise.id,exercise.choices[2])));
    expect(tester.widget<Text>(line).data,'B – A – C – D');
    expect(find.text('Noch nicht. In dieser Reihenfolge fehlen vor einem späteren Schritt nötige Voraussetzungen.'),findsOneWidget);
    await tap(tester,option(GermanCodedSequencePresentation.displayChoice(exercise.id,exercise.acceptedAnswers.single)));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('all long reading source and answer glyphs at 320px 200 percent; no assessment hint', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g4-mainidea-recycling');GermanSessionResult? completed;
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
