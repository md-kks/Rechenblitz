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
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const sheetKey = ValueKey('german-source-marking-workbook');
const submitKey = ValueKey('german-token-submit');

Future<void> reveal(WidgetTester tester, Finder target, {double delta = 100}) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, delta, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}
Future<void> tap(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  final visible = tester.getRect(target).intersect(tester.getRect(find.byType(Scrollable).first));
  expect(visible.isEmpty, isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}
Finder option(GermanTask task, String value) =>
    find.byKey(ValueKey('german-token-${task.id}-${task.choices.indexOf(value)}'));

void main() {
  test('29 exact source spans reconstruct full sentences; absent and linked options remain separate', () {
    final tasks=GermanTaskCatalog.tasks.where((t)=>t.usesSourceMarkingWorkbook).toList();
    expect(tasks,hasLength(29));
    expect(tasks.where((t)=>t.competencyId==GermanCompetencyId.sentenceConstituents),hasLength(24));
    expect(tasks.where((t)=>t.competencyId==GermanCompetencyId.textInformation),hasLength(5));
    for(final exercise in tasks){
      final spans=exercise.sourceMarkingSpans!;
      expect(spans.map((s)=>s.text).join(),exercise.prompt,reason:exercise.id);
      expect(spans.where((s)=>s.choiceIndex!=null).map((s)=>s.choiceIndex),unorderedEquals(List<int>.generate(exercise.choices.length,(i)=>i)),reason:exercise.id);
      for(final span in spans.where((s)=>s.choiceIndex!=null)){
        expect(span.text.toLowerCase(),startsWith(exercise.choices[span.choiceIndex!].toLowerCase()));
      }
      expect(exercise.acceptsSelection(exercise.acceptedAnswers),isTrue);
    }
    final separate=GermanTaskCatalog.tasks.where((t)=>t.usesSeparateEvidenceWorkbook||t.usesSeparateGrammarWorkbook).toList();
    expect(separate.map((t)=>t.id),unorderedEquals(['g2-evidence-swimming-day','g2-evidence-library-book','g4-subpred-rest-separable']));
    expect(separate.every((t)=>t.sourceMarkingSpans==null),isTrue);
    final quote=task('g4-inference-evidence-surprise-party');
    expect(quote.usesInlinePassageMarking,isTrue);
    expect(quote.choices.join(' '),quote.prompt);
    final capital=task('g2-evidence-bus-school');
    expect(capital.sourceMarkingSpans!.any((s)=>s.text=='Zur Schule'&&s.choiceIndex==capital.choices.indexOf('zur Schule')),isTrue);
  });

  test('three staged error types differentiate sentence questions, reading, and separate reflexive grouping', () {
    for(final id in ['g3-constituents-when-means-school','g2-read-info-trip-meeting','g2-evidence-swimming-day','g4-subpred-rest-separable']){
      final exercise=task(id);final firsts=<String>{};final seconds=<String>{};
      for(final kind in [GermanMistakeKind.selectionMissing,GermanMistakeKind.selectionExtra,GermanMistakeKind.selectionSwap]){
        final first=GermanSupportCatalog.firstHintForTask(exercise,mistakeKind:kind);
        final second=GermanSupportCatalog.secondHintForTask(exercise,mistakeKind:kind);
        expect(first,isNot(second));firsts.add(first);seconds.add(second);
      }
      expect(firsts,hasLength(3));expect(seconds,hasLength(3));
    }
  });

  testWidgets('sentence questions show fixed verb, actual missing and extra marks, resume and independent transfer', (tester) async {
    tester.view.physicalSize=const Size(800,1400); tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g3-constituents-when-means-school');
    final next=task('g3-constituents-when-means-berlin');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    final spoken=<String>[];
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[first,next],speak:(text)async {spoken.add(text);},draft:saved,
      onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    expect(find.byKey(sheetKey),findsOneWidget);
    expect(find.text('fährt'),findsOneWidget);
    expect(find.widgetWithText(OutlinedButton,'fährt'),findsNothing);
    await tap(tester,find.byKey(const ValueKey('german-task-read-aloud')));
    expect(spoken.single,'${first.instruction} ${first.prompt}');
    await tap(tester,option(first,'Am Morgen'));await tap(tester,find.byKey(submitKey));
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionMissing);
    expect(find.text('Eine Antwort auf die Satzgliedfragen fehlt noch.'),findsOneWidget);
    await tap(tester,option(first,'mit dem Bus'));await tap(tester,option(first,'Lea'));await tap(tester,find.byKey(submitKey));
    expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionExtra);
    expect(find.text('Nicht jede markierte Wortgruppe beantwortet eine der Fragen.'),findsOneWidget);
    final hint=GermanSupportCatalog.secondHintForTask(first,mistakeKind:GermanMistakeKind.selectionExtra);
    expect(find.text(hint),findsOneWidget);
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    expect(find.text(hint),findsOneWidget);
    expect(tester.widget<Text>(find.descendant(of:option(first,'Lea'),matching:find.byType(Text))).style?.decoration,TextDecoration.underline);
    await tap(tester,option(first,'Lea'));await tap(tester,find.byKey(submitKey));
    for(final value in next.acceptedAnswers){await tap(tester,option(next,value));}
    await tap(tester,find.byKey(submitKey));
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
  });

  testWidgets('absent distractor remains a separate choice, never part of the original source', (tester) async {
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g2-evidence-library-book');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    expect(find.text(exercise.prompt),findsOneWidget);
    expect(find.byKey(sheetKey),findsNothing);
    final cards=find.byKey(const ValueKey('german-separate-marking-workbook'));
    expect(cards,findsOneWidget);
    Finder answer(String value)=>find.descendant(of:cards,matching:find.widgetWithText(OutlinedButton,value));
    await tap(tester,answer('in die Bücherei'));await tap(tester,answer('am Nachmittag'));
    await tap(tester,find.byKey(submitKey));
    expect(find.text('Eine Textinformation fehlt noch, und nicht jede Auswahl beantwortet die Frage.'),findsOneWidget);
    await tap(tester,answer('am Nachmittag'));await tap(tester,answer('ein Buch über Tiere'));
    await tap(tester,find.byKey(submitKey));
    expect(completed?.taskResults.single.incorrectAttempts,1);
  });

  testWidgets('full partial reading source at 320px 200 percent, no answer revealed then independent assessment', (tester) async {
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g2-read-info-library-return');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_)async {},
      supportEnabled:false,sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    for(final span in exercise.sourceMarkingSpans!.where((s)=>s.text.trim().isNotEmpty)){
      final label=span.choiceIndex==null?find.text(span.text.trim()):
          find.descendant(of:option(exercise,exercise.choices[span.choiceIndex!]),matching:find.byType(Text));
      await reveal(tester,label);
      final paragraph=tester.renderObject<RenderParagraph>(label);
      final rendered=paragraph.text.toPlainText();
      expect(rendered,span.choiceIndex==null?span.text.trim():span.text);
      for(final glyph in RegExp(r'\S').allMatches(rendered)){
        final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
        expect(boxes,isNotEmpty);
        for(final box in boxes){
          expect(box.left,greaterThanOrEqualTo(-1));
          expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
          expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
        }
      }
    }
    for(final value in exercise.acceptedAnswers){await tap(tester,option(exercise,value));}
    await tap(tester,find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
