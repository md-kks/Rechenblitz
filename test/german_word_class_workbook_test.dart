import 'dart:ui' show SemanticsAction, SemanticsFlag;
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
const sheetKey = ValueKey('german-inline-word-class-marking');
const submitKey = ValueKey('german-token-submit');
Finder target(GermanTask task, String choice) =>
    find.byKey(ValueKey('german-token-${task.id}-${task.choices.indexOf(choice)}'));

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 100, scrollable: find.byType(Scrollable).first);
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

void main() {
  test('36 exact word-class sources reconstruct all original sentence parts', () {
    final tasks = GermanTaskCatalog.tasks.where((task) => task.usesInlineWordClassMarking).toList();
    expect(tasks, hasLength(36));
    for (final competency in [GermanCompetencyId.nounArticle, GermanCompetencyId.adjectiveRecognition, GermanCompetencyId.verbRecognition]) {
      expect(tasks.where((t) => t.competencyId == competency), hasLength(12));
    }
    for (final exercise in tasks) {
      expect('${exercise.choices.join(' ')}.', exercise.prompt);
      expect(exercise.acceptsSelection(exercise.acceptedAnswers), isTrue);
      expect(exercise.acceptsSelection(exercise.acceptedAnswers.take(1)), isFalse);
    }
    expect(task('g2-mark-adjectives-scarf').acceptedAnswers, ['lange','warm','weich']);
  });

  test('three word classes get different staged hints for three observed errors', () {
    final exercises = [task('g2-mark-nouns-teacher-window'),task('g2-mark-adjectives-scarf'),task('g2-mark-verbs-tom')];
    final kinds = [GermanMistakeKind.selectionMissing,GermanMistakeKind.selectionExtra,GermanMistakeKind.selectionSwap];
    for (final error in kinds) {
      final firsts = <String>{};
      final seconds = <String>{};
      for (final exercise in exercises) {
        final first = GermanSupportCatalog.firstHintForTask(exercise,mistakeKind:error);
        final second = GermanSupportCatalog.secondHintForTask(exercise,mistakeKind:error);
        expect(first, isNot(second));
        expect(second, isNot(contains(exercise.prompt)));
        firsts.add(first);
        seconds.add(second);
      }
      expect(firsts, hasLength(3));
      expect(seconds, hasLength(3));
    }
  });

  testWidgets('own noun marks distinguish missing and extra, restore, then independent adjective', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g2-mark-nouns-teacher-window');
    final next = task('g2-mark-adjectives-scarf');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(home: GermanTrainingScreen(
      gradeLevel: GradeLevel.second, tasks: [first,next], speak: (_) async {},
      draft: saved, onDraftChanged: (v) => draft = v, onComplete: (v) => completed = v,
    ));
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      expect(find.byKey(sheetKey), findsOneWidget);
      expect(find.text(first.prompt), findsNothing);
      final buttons = find.descendant(of:find.byKey(sheetKey),matching:find.byType(OutlinedButton));
      expect(buttons, findsNWidgets(first.choices.length));
      for (final choice in first.choices) {
        final data = tester.getSemantics(target(first,choice)).getSemanticsData();
        expect(data.hasFlag(SemanticsFlag.isSelected), isFalse);
        expect(data.hasAction(SemanticsAction.tap), isTrue);
      }
      await tap(tester,target(first,'Die Lehrerin'));
      expect(tester.getSemantics(target(first,'Die Lehrerin')).getSemanticsData().hasFlag(SemanticsFlag.isSelected),isTrue);
      await tap(tester,find.byKey(submitKey));
      expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionMissing);
      expect(find.text(GermanSupportCatalog.firstHintForTask(first,mistakeKind:GermanMistakeKind.selectionMissing)),findsOneWidget);
      await tap(tester,target(first,'das Fenster'));
      await tap(tester,target(first,'öffnet'));
      await tap(tester,find.byKey(submitKey));
      expect(draft?.currentLastMistakeKind,GermanMistakeKind.selectionExtra);
      final hint = GermanSupportCatalog.secondHintForTask(first,mistakeKind:GermanMistakeKind.selectionExtra);
      expect(find.text(hint),findsOneWidget);
      final saved = GermanRoundDraft.fromJson(draft!.toJson());
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.pumpWidget(screen(saved:saved));
      await tester.pumpAndSettle();
      expect(find.text(hint),findsOneWidget);
      await tap(tester,target(first,'öffnet'));
      await tap(tester,find.byKey(submitKey));
      for (final answer in next.acceptedAnswers) {
        await tap(tester,target(next,answer));
      }
      await tap(tester,find.byKey(submitKey));
      expect(completed?.taskResults.first.firstMistakeKind,GermanMistakeKind.selectionMissing);
      expect(completed?.taskResults.first.incorrectAttempts,2);
      expect(completed?.taskResults.last.independentCorrectFirstTry,isTrue);
      expect(tester.takeException(),isNull);
    } finally { semantics.dispose(); }
  });

  testWidgets('all sentence glyphs and final punctuation at 320px 200 percent, neutral assessment', (tester) async {
    tester.view.physicalSize = const Size(320,640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final exercise=task('g2-mark-adjectives-bike');
    GermanSessionResult? completed;
    await tester.pumpWidget(MaterialApp(home:GermanTrainingScreen(
      gradeLevel:GradeLevel.second,tasks:[exercise],speak:(_) async {},
      supportEnabled:false,sessionKind:GermanSessionKind.assessment,onComplete:(v)=>completed=v,
    )));
    await tester.pumpAndSettle();
    for(final choice in exercise.choices){
      final button=target(exercise,choice);
      await reveal(tester,button);
      final display=choice==exercise.choices.last?'$choice.':choice;
      final paragraph=tester.renderObject<RenderParagraph>(find.descendant(of:button,matching:find.text(display)));
      expect(paragraph.maxLines,isNull);
      expect(paragraph.overflow,TextOverflow.visible);
      for(final glyph in RegExp(r'\S').allMatches(display)){
        final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:glyph.start,extentOffset:glyph.end));
        expect(boxes,isNotEmpty);
        for(final box in boxes){
          expect(box.left,greaterThanOrEqualTo(-1));
          expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
          expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+1));
        }
      }
      if(exercise.acceptedAnswers.contains(choice)) await tap(tester,button);
    }
    expect(find.text('Denkhinweis'),findsNothing);
    await tap(tester,find.byKey(submitKey));
    expect(completed?.taskResults.single.independentCorrectFirstTry,isTrue);
    expect(tester.takeException(),isNull);
  });
}
