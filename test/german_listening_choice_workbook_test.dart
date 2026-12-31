import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_listening_choice_workbook.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) => GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);
const sheetKey = ValueKey('german-listening-choice-workbook');
const replayKey = ValueKey('german-listening-replay');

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
Finder option(String text) => find.widgetWithText(FilledButton, text);
void main() {
  test('all 58 source choices preserve canonical answers and classify actual distractors', () {
    final tasks=GermanTaskCatalog.tasks.where(GermanListeningChoiceWorkbook.appliesTo).toList();
    expect(tasks,hasLength(58));
    for(final exercise in tasks){
      expect(GermanListeningOrderWorkbook.requiresPlayback(exercise),isTrue);
      expect(exercise.acceptedAnswers.length,1);
      expect(exercise.accepts(exercise.acceptedAnswers.single),isTrue);
      expect(GermanListeningChoiceWorkbook.classify(exercise,exercise.acceptedAnswers.single),isNull);
      for(final wrong in exercise.choices.where((v)=>!exercise.accepts(v))){
        final error=GermanListeningChoiceWorkbook.classify(exercise,wrong);
        expect(error,isNotNull,reason:'${exercise.id}: $wrong');
        final guidance=GermanListeningChoiceWorkbook.guidance(error)!;
        expect(guidance.$2,isNot(guidance.$3));
        expect(guidance.$2,isNot(contains(exercise.spokenText!)));
      }
    }
    final ball=task('g1-phonics-listen-ball');
    expect(GermanListeningChoiceWorkbook.classify(ball,'P'),GermanListeningChoiceError.voiceContrast);
    expect(GermanListeningChoiceWorkbook.classify(ball,'D'),GermanListeningChoiceError.mouthPlace);
    final discussion=task('g4-discuss-schoolyard');
    expect(GermanListeningChoiceWorkbook.classify(discussion,discussion.choices[1]),GermanListeningChoiceError.noReason);
    expect(GermanListeningChoiceWorkbook.classify(discussion,discussion.choices[2]),GermanListeningChoiceError.selfAssertion);
  });

  testWidgets('audio choice waits for successful callback and retries failure without script', (tester) async {
    final exercise=task('g1-phonics-listen-ball');
    final pending=Completer<void>(); final spoken=<String>[];
    final semantics=tester.ensureSemantics();
    try{
      await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
        gradeLevel:GradeLevel.first,tasks:[exercise],
        speak:(text)async {spoken.add(text);if(spoken.length==1)throw StateError('audio unavailable');await pending.future;},
      )));
      await tester.pumpAndSettle();
      expect(find.byKey(sheetKey),findsNothing);
      expect(option('B'),findsNothing);
      await tap(tester,find.byKey(replayKey));
      expect(find.byKey(const ValueKey('german-listening-order-playback-error')),findsOneWidget);
      await reveal(tester,find.byKey(replayKey));await tester.tap(find.byKey(replayKey));await tester.pump();
      expect(option('B'),findsNothing);
      pending.complete();await tester.pumpAndSettle();
      expect(spoken,[exercise.spokenText,exercise.spokenText]);
      expect(find.byKey(sheetKey),findsOneWidget);
      expect(find.text(exercise.spokenText!),findsNothing);
      expect(find.bySemanticsLabel(exercise.spokenText!),findsNothing);
      expect(option('B'),findsOneWidget);
    }finally{semantics.dispose();}
  });

  testWidgets('different initial-sound errors with real feedback, resume and independent new word', (tester) async {
    tester.view.physicalSize=const Size(800,1400); tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final first=task('g1-phonics-listen-ball');final next=task('g1-phonics-listen-cat');
    GermanRoundDraft? draft;GermanSessionResult? completed;
    final spoken=<String>[];
    Widget screen({GermanRoundDraft? saved})=>MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.first,tasks:[first,next],speak:(text)async {spoken.add(text);},
      draft:saved,onDraftChanged:(v)=>draft=v,onComplete:(v)=>completed=v,
    ));
    await tester.pumpWidget(screen());await tester.pumpAndSettle();
    await tap(tester,find.byKey(replayKey));await tap(tester,option('P'));
    expect(draft?.currentListeningChoiceError,GermanListeningChoiceError.voiceContrast);
    expect(find.text('Noch nicht. Diese beiden Laute klingen ähnlich. Achte auf den Luftstoß.'),findsOneWidget);
    expect(find.text(GermanListeningChoiceWorkbook.guidance(GermanListeningChoiceError.voiceContrast)!.$2),findsOneWidget);
    await tap(tester,option('D'));
    expect(draft?.currentListeningChoiceError,GermanListeningChoiceError.mouthPlace);
    expect(find.text('Noch nicht. Prüfe, wo der erste Laut im Mund entsteht.'),findsOneWidget);
    final hint=GermanListeningChoiceWorkbook.guidance(GermanListeningChoiceError.mouthPlace)!.$3;
    expect(find.text(hint),findsOneWidget);
    final saved=GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
    await tester.pumpWidget(screen(saved:saved));await tester.pumpAndSettle();
    expect(find.text(hint),findsOneWidget);
    await tap(tester,option('B'));expect(find.byKey(sheetKey),findsNothing);
    await tap(tester,find.byKey(replayKey));await tap(tester,option('K'));
    expect(completed?.taskResults.first.firstMistakeKind,GermanMistakeKind.letterSound);
    expect(completed?.taskResults.first.incorrectAttempts,2);
    expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
    expect(spoken,[first.spokenText,next.spokenText]);
  });

  testWidgets('non-phonics choice distinguishes missing reasons from self-assertion', (tester) async {
    tester.view.physicalSize=const Size(800,1400);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final exercise=task('g4-discuss-reason');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.fourth,tasks:[exercise],speak:(_)async {},onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();await tap(tester,find.byKey(replayKey));
    await tap(tester,option(exercise.choices[1]));
    expect(find.text('Noch nicht. Diese Antwort enthält noch keinen nachvollziehbaren Grund.'),findsOneWidget);
    await tap(tester,option(exercise.choices[2]));
    expect(find.text('Noch nicht. Die eigene Überzeugung allein ist keine Begründung.'),findsOneWidget);
    expect(find.text(GermanListeningChoiceWorkbook.guidance(GermanListeningChoiceError.selfAssertion)!.$3),findsOneWidget);
    await tap(tester,option(exercise.acceptedAnswers.single));
    expect(completed?.taskResults.single.incorrectAttempts,2);
  });

  testWidgets('long choice glyphs at 320px 200 percent, no assessment hint', (tester) async {
    tester.view.physicalSize=const Size(320,640);tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g3-retell-project-sequence');
    final spoken=<String>[];
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.third,tasks:[exercise],speak:(_)async {},
      autoSpeak:(text)async {spoken.add(text);},supportEnabled:false,
      sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();expect(spoken,[exercise.spokenText]);
    for(final value in exercise.choices){
      await reveal(tester,option(value));
      final paragraph=tester.renderObject<RenderParagraph>(find.descendant(of:option(value),matching:find.text(value)));
      expect(paragraph.maxLines,isNull);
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
