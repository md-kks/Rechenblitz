import 'dart:ui' show SemanticsAction, SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_answer_feedback.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_competency_catalog.dart';
import 'package:rechenblitz/subjects/german/german_learning_domain.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_vocabulary_touch_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

void main() {
  test('upper-primary vocabulary touch catalog is valid', () {
    expect(GermanVocabularyTouchTaskCatalog.tasks, hasLength(18));
    expect(
      GermanVocabularyTouchTaskCatalog.tasks
          .map((task) => task.recommendedFromGrade)
          .toSet(),
      <GradeLevel>{GradeLevel.third, GradeLevel.fourth},
    );
    expect(
      GermanVocabularyTouchTaskCatalog.tasks
          .where(
            (task) => task.interaction == GermanTaskInteraction.tokenSelection,
          )
          .length,
      12,
    );
    expect(
      GermanVocabularyTouchTaskCatalog.tasks
          .where(
            (task) => task.interaction == GermanTaskInteraction.wordBuilder,
          )
          .length,
      6,
    );
    for (final task in GermanVocabularyTouchTaskCatalog.tasks) {
      expect(task.isWellFormed, isTrue, reason: task.id);
    }
  });

  test('word-family marking requires the exact related words', () {
    final task = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-family-mark-write',
    );
    expect(
      task.acceptsSelection(<String>['schreiben', 'Schreiber', 'Schreibheft']),
      isTrue,
    );
    expect(
      task.acceptsSelection(<String>['schreiben', 'Schreiber', 'schreien']),
      isFalse,
    );
  });

  test('multi-part compounds must be assembled exactly', () {
    final task = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-compound-build-rain-tank',
    );
    expect(task.accepts('Regenwasserbehälter'), isTrue);
    expect(task.accepts('Regenregelwasserbehälter'), isFalse);
    expect(task.accepts('Wasserregenbehälter'), isFalse);
  });

  test('targeted upper-primary vocabulary prefers active tasks', () {
    final cases = <(GradeLevel, GermanCompetencyId)>[
      (GradeLevel.third, GermanCompetencyId.wordFamilies),
      (GradeLevel.fourth, GermanCompetencyId.wordFamilies),
      (GradeLevel.fourth, GermanCompetencyId.compoundWords),
    ];
    for (final entry in cases) {
      final round = GermanPracticePlanner.buildCompetencyRound(
        gradeLevel: entry.$1,
        competencyId: entry.$2,
        history: const <GermanSessionResult>[],
      );
      expect(
        round.first.interaction == GermanTaskInteraction.tokenSelection ||
            round.first.interaction == GermanTaskInteraction.wordBuilder,
        isTrue,
        reason: '${entry.$1.name}/${entry.$2.name}',
      );
    }
  });

  test('third and fourth grade daily vocabulary slots are active', () {
    for (final grade in <GradeLevel>[GradeLevel.third, GradeLevel.fourth]) {
      final round = GermanPracticePlanner.buildDailyRound(
        gradeLevel: grade,
        history: const <GermanSessionResult>[],
      );
      final vocabulary = round.where(
        (task) =>
            GermanCompetencyCatalog.definition(task.competencyId).domain ==
            GermanLearningDomain.vocabulary,
      );
      expect(vocabulary, hasLength(2), reason: grade.name);
      expect(
        vocabulary.every(
          (task) => task.interaction != GermanTaskInteraction.singleChoice,
        ),
        isTrue,
        reason: grade.name,
      );
    }
  });

  test('vocabulary hints distinguish family and compound strategies', () {
    final family = GermanVocabularyTouchTaskCatalog.tasks.first;
    final compound = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.competencyId == GermanCompetencyId.compoundWords,
    );
    expect(
      GermanSupportCatalog.firstHintForTask(family),
      contains('Wortstamm'),
    );
    expect(
      GermanSupportCatalog.secondHintForTask(family),
      contains('Grundbedeutung'),
    );
    expect(
      GermanSupportCatalog.firstHintForTask(compound),
      contains('Grundwort'),
    );
    expect(
      GermanSupportCatalog.secondHintForTask(compound),
      contains('zuletzt'),
    );
    expect(
      GermanAnswerFeedback.forIncorrect(family, 'schreien'),
      contains('ähnlich'),
    );
  });

  testWidgets('word-family sheet only marks chosen words, including distractors', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final task = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-family-mark-play',
    );
    GermanRoundDraft? draft;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.third,
        tasks: <GermanTask>[task],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('german-word-family-sheet')), findsOneWidget);
    FilterChip chip(String word) =>
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, word));

    for (final word in task.choices) {
      expect(chip(word).selected, isFalse, reason: word);
      expect(chip(word).shape, isA<RoundedRectangleBorder>());
      expect(chip(word).side?.width, 1, reason: word);
    }
    await tester.tap(find.widgetWithText(FilterChip, 'Spiegel'));
    await tester.pumpAndSettle();
    expect(chip('Spiegel').selected, isTrue);
    expect(chip('Spiegel').side?.width, 2);
    expect(chip('Spieler').selected, isFalse);
    expect(chip('Spieler').side?.width, 1);
    await tester.tap(find.widgetWithText(FilterChip, 'Spieler'));
    await tester.pumpAndSettle();
    expect(chip('Spieler').selected, isTrue);
    expect(chip('Spieler').side, chip('Spiegel').side);
    expect(chip('Spieler').selectedColor, chip('Spiegel').selectedColor);
    expect(chip('Spieler').labelStyle, chip('Spiegel').labelStyle);
    await tester.tap(find.widgetWithText(FilterChip, 'Spieler'));
    await tester.pumpAndSettle();
    expect(draft?.currentOrderedWords, <String>['Spiegel']);
    expect(find.text('Denkhinweis'), findsNothing);

    final saved = draft!;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(chip('Spiegel').selected, isTrue);
    expect(chip('spielen').selected, isFalse);
    await tester.tap(find.widgetWithText(FilterChip, 'Spiegel'));
    await tester.pumpAndSettle();
    expect(chip('Spiegel').selected, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('word-family sheet supports large text on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final task = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-family-mark-write',
    );
    GermanSessionResult? completed;
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.third,
            tasks: <GermanTask>[task],
            speak: (_) async {},
            onComplete: (result) => completed = result,
          ),
        ),
      );
      final target = find.widgetWithText(OutlinedButton, 'Schreibheft');
      await tester.scrollUntilVisible(
        target,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(find.text('Schreibheft'));
      expect(paragraph.maxLines, isNull);
      expect(paragraph.overflow, TextOverflow.visible);
      for (final glyph in RegExp(r'\S').allMatches('Schreibheft')) {
        final boxes = paragraph.getBoxesForSelection(
          TextSelection(baseOffset: glyph.start, extentOffset: glyph.end),
        );
        expect(boxes, isNotEmpty);
        for (final box in boxes) {
          expect(box.left, greaterThanOrEqualTo(-1));
          expect(box.right, lessThanOrEqualTo(paragraph.size.width + 1));
          expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 1));
        }
      }
      final before = tester.getSemantics(target).getSemanticsData();
      expect(before.hasAction(SemanticsAction.tap), isTrue);
      expect(before.hasFlag(SemanticsFlag.isSelected), isFalse);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(target).getSemanticsData().hasFlag(SemanticsFlag.isSelected), isTrue);
      for (final word in task.acceptedAnswers.where((word) => word != 'Schreibheft')) {
        final button = find.widgetWithText(OutlinedButton, word);
        final chip = find.widgetWithText(FilterChip, word);
        final choice = button.evaluate().isNotEmpty ? button : chip;
        await tester.ensureVisible(choice);
        await tester.pumpAndSettle();
        expect(choice.hitTestable(), findsOneWidget);
        await tester.tap(choice);
        await tester.pumpAndSettle();
      }
      final submit = find.byKey(const ValueKey('german-token-submit'));
      await tester.scrollUntilVisible(submit, 100, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('word-family help follows latest submitted error across resume', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final task = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-family-mark-play',
    );
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.third,
        tasks: <GermanTask>[task],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
        onComplete: (value) => completed = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('german-token-submit'));
    Future<void> tapWord(String word) async {
      await tester.tap(find.widgetWithText(FilterChip, word));
      await tester.pumpAndSettle();
    }
    await tapWord('spielen');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(draft?.currentFirstMistakeKind, GermanMistakeKind.selectionMissing);
    expect(draft?.currentLastMistakeKind, GermanMistakeKind.selectionMissing);
    expect(
      find.text(GermanSupportCatalog.firstHintForTask(
        task,
        mistakeKind: GermanMistakeKind.selectionMissing,
      )),
      findsOneWidget,
    );

    await tapWord('Spieler');
    await tapWord('Spielplatz');
    await tapWord('Spiegel');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(draft?.currentFirstMistakeKind, GermanMistakeKind.selectionMissing);
    expect(draft?.currentLastMistakeKind, GermanMistakeKind.selectionExtra);
    final extraHint = GermanSupportCatalog.secondHintForTask(
      task,
      mistakeKind: GermanMistakeKind.selectionExtra,
    );
    expect(find.text(extraHint), findsOneWidget);
    expect(
      find.text(GermanSupportCatalog.secondHintForTask(
        task,
        mistakeKind: GermanMistakeKind.selectionMissing,
      )),
      findsNothing,
    );

    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    final oldPayload = draft!.toJson()..remove('currentLastMistakeKind');
    final oldDraft = GermanRoundDraft.fromJson(oldPayload);
    expect(oldDraft.currentFirstMistakeKind, GermanMistakeKind.selectionMissing);
    expect(oldDraft.currentLastMistakeKind, isNull);
    expect(oldDraft.currentOrderedWords, saved.currentOrderedWords);
    expect(oldDraft.incorrectAttempts, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(find.text(extraHint), findsOneWidget);
    await tapWord('Spiegel');
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(completed?.incorrectAttempts, 2);
    expect(
      completed?.taskResults.single.firstMistakeKind,
      GermanMistakeKind.selectionMissing,
    );
    expect(completed?.taskResults.single.correctFirstTry, isFalse);
  });

  testWidgets('word-family task can be corrected entirely by touch', (
    tester,
  ) async {
    final task = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-family-mark-play',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: GermanTrainingScreen(
          gradeLevel: GradeLevel.third,
          tasks: <GermanTask>[task],
          speak: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final value in <String>['spielen', 'Spieler', 'Spiegel']) {
      await tester.tap(find.widgetWithText(FilterChip, value));
    }
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('german-token-submit')));
    await tester.pump();
    expect(find.textContaining('Wortstamm'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Spiegel'));
    await tester.tap(find.widgetWithText(FilterChip, 'Spielplatz'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('german-token-submit')));
    await tester.pump();
    expect(find.text('Runde geschafft'), findsWidgets);
  });
}
