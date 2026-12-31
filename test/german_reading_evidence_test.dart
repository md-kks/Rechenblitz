import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_reading_evidence_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_reading_diversity_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

void main() {
  test('reading evidence catalog is valid across grades one to four', () {
    expect(GermanReadingEvidenceTaskCatalog.tasks, hasLength(24));
    expect(
      GermanReadingEvidenceTaskCatalog.tasks
          .map((task) => task.recommendedFromGrade)
          .toSet(),
      <GradeLevel>{
        GradeLevel.first,
        GradeLevel.second,
        GradeLevel.third,
        GradeLevel.fourth,
      },
    );
    expect(
      GermanReadingEvidenceTaskCatalog.tasks
          .map((task) => task.competencyId)
          .toSet(),
      <GermanCompetencyId>{
        GermanCompetencyId.sentenceComprehension,
        GermanCompetencyId.textInformation,
        GermanCompetencyId.readingInference,
        GermanCompetencyId.textMainIdea,
      },
    );
    for (final task in GermanReadingEvidenceTaskCatalog.tasks) {
      expect(task.interaction, GermanTaskInteraction.tokenSelection);
      expect(task.isWellFormed, isTrue, reason: task.id);
    }
  });

  test('reading evidence requires the exact supporting set', () {
    final task = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-evidence-inference-cold',
    );

    expect(
      task.acceptsSelection(<String>[
        'Lea zieht Mütze und Schal an.',
        'Sie nimmt dicke Handschuhe mit.',
      ]),
      isTrue,
    );
    expect(
      task.acceptsSelection(<String>['Lea zieht Mütze und Schal an.']),
      isFalse,
    );
    expect(
      task.acceptsSelection(<String>[
        'Lea zieht Mütze und Schal an.',
        'Sie nimmt dicke Handschuhe mit.',
        'Ihr Rucksack ist blau.',
      ]),
      isFalse,
    );
  });

  test('targeted reading practice surfaces evidence marking', () {
    final cases = <(GradeLevel, GermanCompetencyId)>[
      (GradeLevel.first, GermanCompetencyId.sentenceComprehension),
      (GradeLevel.second, GermanCompetencyId.textInformation),
      (GradeLevel.third, GermanCompetencyId.readingInference),
      (GradeLevel.fourth, GermanCompetencyId.textMainIdea),
    ];

    for (final entry in cases) {
      final round = GermanPracticePlanner.buildCompetencyRound(
        gradeLevel: entry.$1,
        competencyId: entry.$2,
        history: const <GermanSessionResult>[],
      );
      expect(
        round.any(
          (task) => task.interaction == GermanTaskInteraction.tokenSelection,
        ),
        isTrue,
        reason: '${entry.$1.name}/${entry.$2.name}',
      );
    }
  });

  test('reading evidence hints focus on proof instead of guessing', () {
    final task = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-evidence-inference-wet-dog',
    );

    expect(
      GermanSupportCatalog.firstHintForTask(task),
      contains('wirklich belegen'),
    );
    expect(GermanSupportCatalog.secondHintForTask(task), contains('begründen'));
  });

  test('inline marking reconstructs the twelve first-grade sentences', () {
    final tasks = <GermanTask>[
      ...GermanReadingEvidenceTaskCatalog.tasks,
      ...GermanReadingDiversityTaskCatalog.tasks,
    ].where((task) => task.recommendedFromGrade == GradeLevel.first).toList();
    expect(tasks, hasLength(12));
    for (final task in tasks) {
      expect(task.usesInlineSentenceMarking, isTrue, reason: task.id);
      expect('${task.choices.join(' ')}.', task.prompt, reason: task.id);
    }
    const differentOrder = GermanTask(
      id: 'mismatch',
      competencyId: GermanCompetencyId.sentenceComprehension,
      recommendedFromGrade: GradeLevel.first,
      instruction: 'Markiere den Satzteil.',
      prompt: 'Der Hund schläft im Korb.',
      interaction: GermanTaskInteraction.tokenSelection,
      acceptedAnswers: <String>['Der Hund'],
      choices: <String>['schläft', 'Der Hund', 'im Korb'],
    );
    expect(differentOrder.usesInlineSentenceMarking, isFalse);
  });

  test('reading marking focus needs fresh independent evidence after delay', () {
    final tasks = GermanReadingEvidenceTaskCatalog.tasks
        .where((task) => task.usesInlineSentenceMarking)
        .toList();
    GermanSessionResult session(
      GermanTask task,
      DateTime when, {
      bool correct = true,
      bool readAloud = false,
    }) => GermanSessionResult(
      gradeLevel: GradeLevel.first,
      startedAt: when.subtract(const Duration(minutes: 5)),
      finishedAt: when,
      taskResults: <GermanTaskResult>[
        GermanTaskResult(
          taskId: task.id,
          competencyId: task.competencyId,
          correctFirstTry: correct,
          incorrectAttempts: correct ? 0 : 1,
          responseMs: 1200,
          usedReadAloud: readAloud,
          firstMistakeKind: correct ? null : GermanMistakeKind.selectionMissing,
        ),
      ],
    );
    final history = <GermanSessionResult>[
      session(tasks[0], DateTime(2026, 9, 29, 10), correct: false),
      session(tasks[1], DateTime(2026, 9, 30, 10), correct: false),
    ];
    GermanMistakeFocus focus() => GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 4),
    );
    expect(focus().isGuidedPriority(tasks[2]), isTrue);
    expect(focus().isGuidedPriority(tasks[0]), isFalse);
    history.add(session(tasks[2], DateTime(2026, 9, 30, 10, 5)));
    expect(focus().patterns.single.cleanEvidenceCount, 0);
    history.add(session(tasks[2], DateTime(2026, 10, 1, 10), readAloud: true));
    expect(focus().patterns.single.cleanEvidenceCount, 0);
    history.add(session(tasks[3], DateTime(2026, 10, 2, 10)));
    expect(focus().patterns.single.needsIndependentConfirmation, isTrue);
    history.add(session(tasks[4], DateTime(2026, 10, 3, 10)));
    expect(focus().isEmpty, isTrue);
  });

  testWidgets('inline reading changes hints and preserves corrected/clean evidence', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-evidence-dog-basket',
    );
    final second = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-evidence-lina-park',
    );
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.first,
        tasks: <GermanTask>[first, second],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
        onComplete: (value) => completed = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('german-inline-sentence-marking'));
    expect(card, findsOneWidget);
    expect(find.text(first.prompt), findsNothing);
    final chips = find.descendant(of: card, matching: find.byType(FilterChip));
    expect(chips, findsNWidgets(first.choices.length));
    for (final word in first.choices) {
      final chip = find.widgetWithText(FilterChip, word);
      expect(chip, findsOneWidget);
      expect(tester.widget<FilterChip>(chip).selected, isFalse);
    }
    for (var index = 0; index < first.choices.length; index++) {
      expect(
        tester.widget<FilterChip>(chips.at(index)).key,
        ValueKey('german-token-${first.id}-$index'),
      );
    }
    expect(find.descendant(of: card, matching: find.text('.')), findsOneWidget);

    Future<void> tapWord(String word) async {
      final target = find.widgetWithText(FilterChip, word);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    Future<void> submit() async {
      final target = find.byKey(const ValueKey('german-token-submit'));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tapWord('Der Hund');
    await submit();
    expect(draft?.currentLastMistakeKind, GermanMistakeKind.selectionMissing);
    expect(
      find.text(GermanSupportCatalog.firstHintForTask(
        first, mistakeKind: GermanMistakeKind.selectionMissing,
      )),
      findsOneWidget,
    );
    await tapWord('im Korb');
    await tapWord('schläft');
    await submit();
    expect(draft?.currentLastMistakeKind, GermanMistakeKind.selectionExtra);
    final extraHint = GermanSupportCatalog.secondHintForTask(
      first, mistakeKind: GermanMistakeKind.selectionExtra,
    );
    expect(find.text(extraHint), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(find.text(extraHint), findsOneWidget);
    expect(
      tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'schläft'),
      ).selected,
      isTrue,
    );
    await tapWord('schläft');
    await submit();

    expect(find.text('Denkhinweis'), findsNothing);
    expect(draft?.currentLastMistakeKind, isNull);
    await tapWord('Lina');
    await tapWord('zum Park');
    await submit();
    expect(completed, isNotNull);
    final corrected = completed!.taskResults.first;
    expect(corrected.correctFirstTry, isFalse);
    expect(corrected.incorrectAttempts, 2);
    expect(corrected.firstMistakeKind, GermanMistakeKind.selectionMissing);
    expect(corrected.independentCorrectFirstTry, isFalse);
    expect(completed!.taskResults.last.independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('inline sentence marks remain reachable at 320px and 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final task = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-evidence-ball-table',
    );
    await tester.pumpWidget(MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.first,
        tasks: <GermanTask>[task],
        speak: (_) async {},
      ),
    ));
    final target = find.widgetWithText(FilterChip, 'unter dem Tisch');
    await tester.scrollUntilVisible(
      target,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(target).selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('read-aloud evidence marking stays assisted reading', (
    tester,
  ) async {
    final task = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-evidence-dog-basket',
    );
    GermanSessionResult? completed;

    await tester.pumpWidget(
      MaterialApp(
        home: GermanTrainingScreen(
          gradeLevel: GradeLevel.first,
          tasks: <GermanTask>[task],
          speak: (_) async {},
          autoSpeak: (_) async {},
          readAloudEnabled: true,
          onComplete: (result) => completed = result,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.widgetWithText(FilterChip, 'Der Hund'));
    await tester.tap(find.widgetWithText(FilterChip, 'im Korb'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('german-token-submit')));
    await tester.pump();

    final result = completed!.taskResults.single;
    expect(result.correctFirstTry, isTrue);
    expect(result.usedReadAloud, isTrue);
    expect(result.independentCorrectFirstTry, isFalse);
  });

  testWidgets('evidence marking without read-aloud is independent reading', (
    tester,
  ) async {
    final task = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-evidence-lina-park',
    );
    GermanSessionResult? completed;

    await tester.pumpWidget(
      MaterialApp(
        home: GermanTrainingScreen(
          gradeLevel: GradeLevel.first,
          tasks: <GermanTask>[task],
          speak: (_) async {},
          readAloudEnabled: false,
          onComplete: (result) => completed = result,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.widgetWithText(FilterChip, 'Lina'));
    await tester.tap(find.widgetWithText(FilterChip, 'zum Park'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('german-token-submit')));
    await tester.pump();

    final result = completed!.taskResults.single;
    expect(result.correctFirstTry, isTrue);
    expect(result.usedReadAloud, isFalse);
    expect(result.independentCorrectFirstTry, isTrue);
  });
}
