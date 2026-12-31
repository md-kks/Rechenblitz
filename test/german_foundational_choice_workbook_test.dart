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
  test('30 foundational original choices, 60 actual distractors; visual cues are not audio evidence',(){
    final all=GermanTaskCatalog.tasks.where(GermanRuleChoiceWorkbook.isFoundational).toList();
    expect(all,hasLength(30));
    for(final competency in [GermanCompetencyId.letterSoundMatch,GermanCompetencyId.vowelConsonantRecognition,
      GermanCompetencyId.alphabeticalOrder,GermanCompetencyId.syllableSegmentation,GermanCompetencyId.wordBuilding]){
      expect(all.where((t)=>t.competencyId==competency),hasLength(6));
    }
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.acceptedAnswers.length,1);
      expect(exercise.accepts(exercise.acceptedAnswers.single),isTrue);
      if(exercise.competencyId==GermanCompetencyId.letterSoundMatch){
        expect(exercise.requiresSpeech,isFalse);
        expect(exercise.instruction,contains('Großbuchstabe'));
        expect(exercise.prompt,List<String>.filled(3,exercise.acceptedAnswers.single.toLowerCase()).join());
      }
      if(exercise.competencyId==GermanCompetencyId.alphabeticalOrder){
        expect(exercise.prompt.split(' · '),unorderedEquals(exercise.choices));
        expect(exercise.choices.map((v)=>v[0]).toSet(),hasLength(3));
      }
      for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
        final error=GermanRuleChoiceWorkbook.classify(exercise,wrong);
        expect(error,isNotNull,reason:'${exercise.id}: $wrong');
        final guidance=GermanRuleChoiceWorkbook.guidance(error)!;
        expect(guidance.$2,isNot(guidance.$3));
        if(exercise.competencyId==GermanCompetencyId.syllableSegmentation){
          final parts=GermanRuleChoiceWorkbook.syllablesForSubmittedChoice(exercise,wrong)!;
          expect(parts.join(),wrong);
          expect(GermanRuleChoiceWorkbook.syllablesForSubmittedChoice(exercise,exercise.acceptedAnswers.single),isNull);
        }
      }
    }
    expect(GermanRuleChoiceWorkbook.classify(task('g1-build-rot'),'Rat'),GermanRuleChoiceError.buildMiddle);
    expect(GermanRuleChoiceWorkbook.classify(task('g1-build-rot'),'Tor'),GermanRuleChoiceError.buildOrder);
    expect(GermanRuleChoiceWorkbook.classify(task('g1-syllables-hase'),'Ball'),GermanRuleChoiceError.syllablesTooFew);
    expect(GermanRuleChoiceWorkbook.classify(task('g1-syllables-hase'),'Elefant'),GermanRuleChoiceError.syllablesTooMany);
  });

  testWidgets('word synthesis actual middle and order errors, own word, resume and independent transfer', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g1-build-rot');final next=task('g1-build-mouse');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      final line=find.byKey(const ValueKey('german-foundational-word-line'));
      expect(tester.widget<Text>(line).data,'___');
      expect(find.text('R'),findsOneWidget);expect(find.text('o'),findsOneWidget);expect(find.text('t'),findsOneWidget);
      await tap(tester,option('Rat'));
      expect(tester.widget<Text>(line).data,'Rat');
      expect(draft?.currentRuleChoiceAnswer,'Rat');
      expect(find.text('Noch nicht. In deiner Wortwahl passt ein mittlerer Baustein nicht.'),findsOneWidget);
      await tap(tester,option('Tor'));
      expect(tester.widget<Text>(line).data,'Tor');
      expect(draft?.currentRuleChoiceAnswer,'Tor');
      expect(find.text('Noch nicht. Die Buchstaben stehen in deiner Wahl in einer anderen Reihenfolge.'),findsOneWidget);
      final hint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.buildOrder)!.$3;
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(tester.widget<Text>(line).data,'Tor');
      expect(tester.getSemantics(option('Tor')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      expect(find.text(hint),findsOneWidget);
      await tap(tester,option('Rot'));await tap(tester,option('Maus'));
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    }finally{semantics.dispose();}
  });

  testWidgets('syllable probe appears only for own wrong word, less versus more syllables', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g1-syllables-hase');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    final bows=find.byKey(const ValueKey('german-syllable-bows'));
    expect(bows,findsNothing);
    await tap(tester,option('Ball'));
    expect(find.text('Noch nicht. Dein gewähltes Wort hat weniger Sprechsilben als gesucht.'),findsOneWidget);
    expect(bows,findsOneWidget);
    expect(find.byKey(const ValueKey('german-syllable-bow-0')),findsOneWidget);
    expect(find.byKey(const ValueKey('german-syllable-bow-1')),findsNothing);
    await tap(tester,option('Elefant'));
    expect(find.text('Noch nicht. Dein gewähltes Wort hat mehr Sprechsilben als gesucht.'),findsOneWidget);
    expect(find.byKey(const ValueKey('german-syllable-bow-2')),findsOneWidget);
    expect(find.descendant(of:bows,matching:find.text('Ha')),findsNothing);
    await tap(tester,option('Hase'));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('ABC list shown once as neutral choices, actual later letter gets guidance', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g1-alpha-cat-dog');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsNothing);
    for(final value in exercise.choices)expect(find.text(value),findsOneWidget);
    await tap(tester,option('Katze'));
    expect(find.text('Noch nicht. Dein Wort beginnt mit einem Buchstaben, der im ABC später steht als ein anderer.'),findsOneWidget);
    await tap(tester,option('Hund'));
    expect(completed?.taskResults.single.incorrectAttempts,1);
  });

  testWidgets('visual small-to-capital cue has no audio gate or false listening diagnosis', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g1-letter-sound-s');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    final cue=find.byKey(const ValueKey('german-foundational-cue'));
    expect(tester.widget<Text>(cue).data,'sss');
    expect(find.byKey(const ValueKey('german-listening-replay')),findsNothing);
    await tap(tester,option('F'));
    expect(find.text('Noch nicht. Deine Wahl passt nicht zu den kleinen Buchstaben.'),findsOneWidget);
    await tap(tester,option('S'));
    expect(completed?.taskResults.single.incorrectAttempts,1);
    expect(completed!.taskResults.single.firstMistakeKind,isNull);
  });

  testWidgets('320px 200 percent full word choices, neutral before and after wrong in assessment', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g1-syllables-elefant');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[exercise],speak:(_)async {},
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
    await tap(tester,option('Tisch'));
    expect(find.byKey(const ValueKey('german-syllable-bows')),findsNothing);
    expect(find.text('Denkhinweis'),findsNothing);
    await tap(tester,option('Elefant'));
    expect(completed?.taskResults.single.incorrectAttempts,1);
    expect(tester.takeException(),isNull);
  });
}
