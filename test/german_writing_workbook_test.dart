import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_writing_workbook.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id)=>GermanTaskCatalog.tasks.firstWhere((t)=>t.id==id);
final field=find.byKey(const ValueKey('german-workbook-writing-line'));
final source=find.byKey(const ValueKey('german-writing-source-workbook'));
Future<void> reveal(WidgetTester tester, Finder finder) async {
  if(finder.evaluate().isEmpty) await tester.scrollUntilVisible(finder,100,scrollable:find.byType(Scrollable).first);
  await tester.ensureVisible(finder);await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester,Finder finder)async {
  await reveal(tester,finder);
  final rect=tester.getRect(finder).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(rect.isEmpty,isFalse);await tester.tapAt(rect.center);await tester.pumpAndSettle();
}
Future<void> write(WidgetTester tester,String text)async{
  await reveal(tester,field);await tester.enterText(field,text);await tester.pumpAndSettle();
  await tap(tester,find.widgetWithText(FilledButton,'Prüfen'));
}
void main(){
  test('all 54 writing tasks have exact canonical forms and vetted grammatical alternatives',(){
    final all=GermanTaskCatalog.tasks.where(GermanWritingWorkbook.appliesTo).toList();
    expect(all,hasLength(54));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.sentenceWriting),hasLength(24));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.sentenceConnections),hasLength(12));
    expect(all.where((t)=>t.competencyId==GermanCompetencyId.textRevision),hasLength(18));
    for(final exercise in all){
      expect(exercise.isWellFormed,isTrue,reason:exercise.id);
      for(final answer in exercise.acceptedAnswers)expect(exercise.accepts(answer),isTrue);
    }
    expect(task('g2-write-tom-book-depth').accepts('Ein Buch liest Tom.'),isTrue);
    expect(task('g3-write-library-book').accepts('Ein Sachbuch leiht Ben in der Bücherei aus.'),isTrue);
    expect(task('g4-connect-sick-write').accepts('Ben bleibt heute zu Hause, weil Ben krank ist.'),isTrue);
    expect(task('g4-revision-wind-combine').accepts('Der Wind wird stärker, und die Wolken werden dunkel. Es beginnt zu regnen.'),isTrue);
    expect(task('g2-write-tom-book-depth').accepts('Tom ein Buch liest.'),isFalse);
    expect(task('g4-connect-sick-write').accepts('Ben bleibt zu Hause, obwohl er krank ist.'),isFalse);
  });
  test('observed connection and revision errors have specific staged guidance without copying target',(){
    final sick=task('g4-connect-sick-write');
    expect(GermanWritingWorkbook.classify(sick,'Ben bleibt heute zu Hause. Ben ist krank.'),GermanWritingWorkbookError.missingConnector);
    final precise=task('g4-revision-dog-ran');
    expect(GermanWritingWorkbook.classify(precise,precise.prompt),GermanWritingWorkbookError.oldPhrase);
    final seq=task('g4-revision-bag-sequence');
    expect(GermanWritingWorkbook.classify(seq,seq.prompt),GermanWritingWorkbookError.missingSequenceMarkers);
    final pronoun=task('g4-revision-bird-pronoun');
    expect(GermanWritingWorkbook.classify(pronoun,pronoun.prompt),GermanWritingWorkbookError.remainingRepetition);
    for(final error in GermanWritingWorkbookError.values){
      final help=GermanWritingWorkbook.guidance(error)!;
      expect(help.$2,isNot(help.$3));
    }
  });
  testWidgets('sentence connection actual missing connector, verb order, resume and independent new task', (tester) async{
    tester.view.physicalSize=const Size(800,1400); tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g4-connect-sick-write');final next=task('g4-connect-frost-write');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[first,next],speak:(_)async {},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    expect(source,findsOneWidget);
    expect(find.text('Ben bleibt heute zu Hause.'),findsOneWidget);
    expect(find.text('Ben ist krank.'),findsOneWidget);
    await write(tester,'Ben bleibt heute zu Hause. Ben ist krank.');
    expect(draft?.currentWritingWorkbookError,GermanWritingWorkbookError.missingConnector);
    expect(find.text('Noch nicht. Das geforderte Verbindungswort fehlt noch.'),findsOneWidget);
    expect(find.text(GermanWritingWorkbook.guidance(GermanWritingWorkbookError.missingConnector)!.$2),findsOneWidget);
    final wrong='Ben bleibt heute zu Hause, weil er ist krank.';
    await write(tester,wrong);
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.wordOrder);
    expect(find.textContaining('Reihenfolge'),findsWidgets);
    final hint=GermanWritingWorkbook.hint(first,GermanMistakeKind.wordOrder,draft?.currentWritingWorkbookError,second:true)!;
    expect(find.text(hint),findsOneWidget);
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text,wrong);
    expect(find.text(hint),findsOneWidget);
    await write(tester,'Ben bleibt heute zu Hause, weil Ben krank ist.');
    await write(tester,next.acceptedAnswers.first);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
  });
  testWidgets('unrevised phrase produces a precise clue and accepts an independent written correction', (tester) async{
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-revision-dog-ran');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsOneWidget);
    await write(tester,exercise.prompt);
    expect(find.text('Noch nicht. Die Formulierung, die du ändern sollst, steht noch in deinem Text.'),findsOneWidget);
    await write(tester,'Zum Tor rannte der Hund.');
    expect(completed?.taskResults.single.incorrectAttempts,1);
  });
  testWidgets('own full three-sentence text expands at 320px 200 percent and all source glyphs fit', (tester)async{
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g4-revision-apple-sequence');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},
      supportEnabled:false,sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    final prompt=find.text(exercise.prompt);await reveal(tester,prompt);
    final paragraph=tester.renderObject<RenderParagraph>(prompt);
    for(final glyph in RegExp(r'\S').allMatches(exercise.prompt)){
      final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
      expect(boxes,isNotEmpty);
      for(final box in boxes){expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));}
    }
    await reveal(tester,field);
    expect(tester.widget<TextField>(field).maxLines,isNull);
    final before=tester.getSize(field).height;
    final answer=exercise.acceptedAnswers.first;
    await tester.enterText(field,answer);await tester.pumpAndSettle();
    final after=tester.getSize(field).height;
    expect(after,greaterThan(before));
    final editable=tester.state<EditableTextState>(find.byType(EditableText)).renderEditable;
    for(final glyph in RegExp(r'\S').allMatches(answer)){
      final boxes=editable.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
      expect(boxes,isNotEmpty);
      for(final box in boxes){expect(box.bottom,lessThanOrEqualTo(editable.size.height+1));}
    }
    await tap(tester,find.widgetWithText(FilledButton,'Prüfen'));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
