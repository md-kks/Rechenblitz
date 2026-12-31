import 'dart:ui' show SemanticsAction, SemanticsFlag;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const sheetKey = ValueKey('german-sentence-pair-workbook');
const submitKey = ValueKey('german-token-submit');
Finder target(GermanTask task, String letter) =>
    find.byKey(ValueKey('german-token-${task.id}-${task.choices.indexOf(letter)}'));

Future<void> reveal(WidgetTester tester, Finder target) async {
  if(target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 100, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester, Finder target) async {
  await reveal(tester,target);
  final visible=tester.getRect(target).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(visible.isEmpty,isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}
void main() {
  test('all 24 canonical pairs remain accepted; neutral imperatives also accept a period', () {
    final tasks=GermanTaskCatalog.tasks.where((t)=>t.usesSentencePairWorkbook).toList();
    expect(tasks,hasLength(24));
    for(final exercise in tasks){
      expect(exercise.acceptsSelection(exercise.acceptedAnswers),isTrue);
      expect(exercise.choices.length,6);
      expect(exercise.instruction,contains('ohne besonderen Nachdruck'));
      expect(exercise.acceptsSelection(['Aufforderungssatz','.']),
          exercise.acceptedAnswers.contains('Aufforderungssatz'));
      expect(exercise.acceptsSelection(['Aussagesatz','!']),isFalse);
      expect(exercise.acceptsSelection(['Aufforderungssatz','.','!']),isFalse);
    }
    final exercise=task('g2-punctuation-pair-enter');
    expect(exercise.sentencePairError(['Aussagesatz','.']),GermanSentencePairError.sentenceType);
    expect(exercise.sentencePairError(['Aufforderungssatz','?']),GermanSentencePairError.punctuation);
    expect(exercise.sentencePairError(['Fragesatz','?']),GermanSentencePairError.both);
    expect(exercise.sentencePairError(['Aufforderungssatz']),GermanSentencePairError.incomplete);
    expect(exercise.sentencePairError(['Aufforderungssatz','.','!']),GermanSentencePairError.multiple);
  });

  test('different pair errors have independent staged hints without target answers', () {
    final exercise=task('g2-punctuation-pair-heft');
    final first=<String>{}; final second=<String>{};
    for(final error in GermanSentencePairError.values) {
      final a=GermanSupportCatalog.firstHintForTask(exercise,sentencePairError:error);
      final b=GermanSupportCatalog.secondHintForTask(exercise,sentencePairError:error);
      expect(a,isNot(b)); expect(a,isNot(contains(exercise.prompt)));
      expect(b,isNot(contains(exercise.prompt)));
      first.add(a); second.add(b);
    }
    expect(first,hasLength(5)); expect(second,hasLength(5));
  });

  testWidgets('own end mark and sentence type errors, resume, correction, and independent imperative variant', (tester) async {
    tester.view.physicalSize=const Size(800,1400);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g2-punctuation-pair-heft');
    final next=task('g2-punctuation-pair-enter');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    final spoken=<String>[];
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[first,next],speak:(text)async {spoken.add(text);},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    final semantics=tester.ensureSemantics();
    try {
      await tester.pumpWidget(screen()); await tester.pumpAndSettle();
      expect(find.byKey(sheetKey),findsOneWidget);
      expect(find.text('Wo ist dein Heft ___'),findsOneWidget);
      await tap(tester,find.byKey(const ValueKey('german-task-read-aloud')));
      expect(spoken.single,'${first.instruction} Wo ist dein Heft');
      await tap(tester,target(first,'Aussagesatz'));
      await tap(tester,target(first,'?'));
      expect(find.text('Wo ist dein Heft?'),findsOneWidget);
      expect(tester.getSemantics(target(first,'?')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      await tap(tester,find.byKey(submitKey));
      expect(draft?.currentSentencePairError,GermanSentencePairError.sentenceType);
      expect(find.text('Das Satzzeichen passt. Prüfe noch die Satzart.'),findsOneWidget);
      expect(find.text(GermanSupportCatalog.firstHintForTask(first,sentencePairError:GermanSentencePairError.sentenceType)),findsOneWidget);
      await tap(tester,target(first,'Aussagesatz'));
      await tap(tester,target(first,'Fragesatz'));
      await tap(tester,target(first,'?'));
      await tap(tester,target(first,'.'));
      expect(find.text('Wo ist dein Heft.'),findsOneWidget);
      await tap(tester,find.byKey(submitKey));
      expect(draft?.currentSentencePairError,GermanSentencePairError.punctuation);
      expect(find.text('Die Satzart passt. Prüfe noch das Satzzeichen.'),findsOneWidget);
      final hint=GermanSupportCatalog.secondHintForTask(first,sentencePairError:GermanSentencePairError.punctuation);
      expect(find.text(hint),findsOneWidget);
      final saved=GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink()); await tester.pump();
      await tester.pumpWidget(screen(saved:saved)); await tester.pumpAndSettle();
      expect(find.text(hint),findsOneWidget);
      expect(find.text('Wo ist dein Heft.'),findsOneWidget);
      await tap(tester,target(first,'.'));
      await tap(tester,target(first,'?'));
      await tap(tester,find.byKey(submitKey));
      await tap(tester,target(next,'Aufforderungssatz'));
      await tap(tester,target(next,'.'));
      await tap(tester,find.byKey(submitKey));
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
      expect(tester.takeException(),isNull);
    } finally { semantics.dispose(); }
  });

  testWidgets('source and all six controls fit 320px 200 percent; no hints in assessment', (tester) async {
    tester.view.physicalSize=const Size(320,640);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g2-type-pair-window');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},
      sessionKind:GermanSessionKind.assessment,supportEnabled:false,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    final line=find.byKey(const ValueKey('german-sentence-pair-line'));
    final labels=<Finder>[line,...exercise.choices.map((value)=>find.descendant(of:target(exercise,value),matching:find.text(value)))];
    for(final label in labels){
      await reveal(tester,label);
      final paragraph=tester.renderObject<RenderParagraph>(label);
      final text=paragraph.text.toPlainText();
      for(var i=0;i<text.length;i++){
        if(text[i].trim().isEmpty) continue;
        final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:i,extentOffset:i+1));
        expect(boxes,isNotEmpty);
        for(final box in boxes){
          expect(box.left,greaterThanOrEqualTo(-1));
          expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
          expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
        }
      }
    }
    await tap(tester,target(exercise,'!'));
    await tap(tester,target(exercise,'Aufforderungssatz'));
    expect(find.text('Denkhinweis'),findsNothing);
    await tap(tester,find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
