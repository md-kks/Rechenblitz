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
import 'package:rechenblitz/subjects/german/widgets/german_workbook_picture.dart';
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
bool containsWholeWord(String text,String word) => RegExp(r'[\p{L}\p{M}]+', unicode: true)
    .allMatches(text.toLowerCase()).any((m)=>m.group(0)==word.toLowerCase());

void main(){
  test('44 lexical choices preserve original answers and classify every actual distractor',(){
    final all=GermanTaskCatalog.tasks.where(GermanRuleChoiceWorkbook.isLexical).toList();
    expect(all,hasLength(44));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.wordRecognition),hasLength(24));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.wordFamilies),hasLength(10));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.compoundWords),hasLength(10));
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue);
      expect(exercise.acceptedAnswers.length,1);
      expect(exercise.accepts(exercise.acceptedAnswers.single),isTrue);
      if(exercise.competencyId==GermanCompetencyId.wordRecognition){
        expect(exercise.prompt,startsWith('Bild:'));
        expect(exercise.accessiblePrompt,isNotNull);
        expect(containsWholeWord(exercise.accessiblePrompt!, exercise.acceptedAnswers.single),isFalse);
      }
      for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
        final error=GermanRuleChoiceWorkbook.classify(exercise,wrong);
        expect(error,isNotNull,reason:'${exercise.id}: $wrong');
        final guidance=GermanRuleChoiceWorkbook.guidance(error)!;
        expect(guidance.$2,isNot(guidance.$3));
        if(exercise.competencyId==GermanCompetencyId.wordRecognition){
          for(final text in [guidance.$1,guidance.$2,guidance.$3]){
            expect(containsWholeWord(text,exercise.acceptedAnswers.single),isFalse,reason:exercise.id);
          }
        }
      }
    }
    final sun=task('g1-read-word-sonne');
    expect(GermanRuleChoiceWorkbook.classify(sun,'Tonne'),GermanRuleChoiceError.readingStart);
    expect(GermanRuleChoiceWorkbook.classify(sun,'Sinne'),GermanRuleChoiceError.readingMiddle);
    expect(GermanRuleChoiceWorkbook.classify(task('g1-read-word-ball'),'Bald'),GermanRuleChoiceError.readingEnd);
    expect(GermanRuleChoiceWorkbook.classify(task('g4-compound-bike-workshop'),'Werkstatt aus Fahrrädern'),GermanRuleChoiceError.compoundRelation);
    expect(GermanRuleChoiceWorkbook.classify(task('g4-compound-rain-water-tank'),'Regen + Waschen + Behälter'),GermanRuleChoiceError.compoundMiddle);
  });

  testWidgets('picture reading actual beginning and middle mistakes, resume and independent new word', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g1-read-word-sonne');final next=task('g1-read-word-blume');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    final spoken=<String>[];
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[first,next],speak:(text)async {spoken.add(text);},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(screen());await tester.pumpAndSettle();
      final picture=find.byKey(const ValueKey('german-reading-picture'));
      expect((tester.widget<CustomPaint>(picture).painter as GermanWorkbookPicturePainter).taskId,first.id);
      final pictureSemantics = find.byKey(const ValueKey('german-reading-picture-semantics'));
      final node = tester.getSemantics(pictureSemantics).getSemanticsData();
      expect(node.label, first.accessiblePrompt);
      expect(containsWholeWord(node.label,first.acceptedAnswers.single),isFalse);
      for(final value in first.choices)expect(tester.getSemantics(option(value)).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isFalse);
      await tap(tester,option('Tonne'));
      expect(draft?.currentRuleChoiceAnswer,'Tonne');
      expect(find.text('Noch nicht. Das gewählte Wort unterscheidet sich am Anfang.'),findsOneWidget);
      expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.readingStart)!.$2),findsOneWidget);
      await tap(tester,option('Sinne'));
      expect(draft?.currentRuleChoiceAnswer,'Sinne');
      expect(find.text('Noch nicht. Das gewählte Wort unterscheidet sich in der Mitte.'),findsOneWidget);
      final hint=GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.readingMiddle)!.$3;
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
      expect(tester.getSemantics(option('Sinne')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      expect(find.text(hint),findsOneWidget);
      await tap(tester,option('Sonne'));await tap(tester,option('Blume'));
      expect(completed?.taskResults.first.firstMistakeKind,GermanMistakeKind.wordRecognition);
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
      expect(spoken,isEmpty);
    }finally{semantics.dispose();}
  });

  testWidgets('word families distinguish a topical neighbor from an unrelated word', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g2-word-family-play');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsOneWidget);
    await tap(tester,option('Schulhof'));
    expect(find.text('Noch nicht. Ein Wort kann thematisch passen und trotzdem einen anderen Wortstamm haben.'),findsOneWidget);
    await tap(tester,option('Lesebuch'));
    expect(find.text('Noch nicht. Das gewählte Wort gehört nicht zur gesuchten Wortfamilie.'),findsOneWidget);
    await tap(tester,option('Spielplatz'));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('compound choice actual wrong first versus last constituent gets separate clues', (tester)async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g3-compound-garden-fence');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    await tap(tester,option('Gabel + Zaun'));
    expect(find.text('Noch nicht. Der erste Wortteil deiner Zerlegung passt nicht.'),findsOneWidget);
    await tap(tester,option('Garten + Zahn'));
    expect(find.text('Noch nicht. Der letzte Wortteil deiner Zerlegung passt nicht.'),findsOneWidget);
    expect(find.text(GermanRuleChoiceWorkbook.guidance(GermanRuleChoiceError.compoundLast)!.$3),findsOneWidget);
    await tap(tester,option('Garten + Zaun'));
    expect(completed?.taskResults.first.firstMistakeKind,GermanMistakeKind.wordBuilding);
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('full triple-word choices at 320px 200 percent, no prespecified markings', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g3-word-family-write');GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[exercise],speak:(_)async {},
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
