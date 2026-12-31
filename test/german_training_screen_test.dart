import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/accessibility_preferences.dart';
import 'package:rechenblitz/core/learning_app_theme.dart';
import 'package:rechenblitz/core/learning_subject.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/widgets/german_workbook_picture.dart';
import 'package:rechenblitz/subjects/german/german_starter_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_listening_choice_workbook.dart';
import 'package:rechenblitz/subjects/german/german_touch_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

Widget _app({
  required GermanTask task,
  required Future<void> Function(String) speak,
  Future<void> Function(String)? autoSpeak,
  bool readAloudEnabled = false,
  void Function(GermanSessionResult)? onComplete,
  void Function(GermanRoundDraft)? onDraftChanged,
  bool speakCompletion = false,
  bool supportEnabled = true,
  GermanRoundDraft? draft,
  DateTime Function()? now,
}) => MaterialApp(
  theme: LearningAppTheme.build(
    subject: LearningSubject.german,
    accessibility: const AccessibilityPreferences(),
  ),
  home: GermanTrainingScreen(
    gradeLevel: task.recommendedFromGrade,
    tasks: <GermanTask>[task],
    speak: speak,
    autoSpeak: autoSpeak,
    readAloudEnabled: readAloudEnabled,
    speakCompletion: speakCompletion,
    supportEnabled: supportEnabled,
    draft: draft,
    now: now ?? DateTime.now,
    onComplete: onComplete,
    onDraftChanged: onDraftChanged,
  ),
);

void main() {
  testWidgets('workbook presentation preserves short and long task text', (
    tester,
  ) async {
    final short = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-noun-article-tree',
    );
    final passage = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-inference-wet-dog',
    );
    for (final (task, alignment) in <(GermanTask, TextAlign)>[
      (short, TextAlign.center),
      (passage, TextAlign.start),
    ]) {
      await tester.pumpWidget(_app(task: task, speak: (_) async {}));
      final prompt = find.descendant(
        of: find.byKey(ValueKey(task == short ? 'german-rule-choice-source' : 'german-workbook-prompt')),
        matching: find.text(task.prompt),
      );
      expect(prompt, findsOneWidget);
      expect(tester.widget<Text>(prompt).textAlign, alignment);
      expect(find.text(task.instruction), findsOneWidget);
      final answer = find.widgetWithText(
        FilledButton,
        task.acceptedAnswers.first,
      );
      await tester.scrollUntilVisible(answer, 150);
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      expect(answer.hitTestable(), findsOneWidget);
      await tester.tap(answer);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Runde geschafft'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('typed answers use a workbook writing line', (tester) async {
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.typedText,
    );
    await tester.pumpWidget(_app(task: task, speak: (_) async {}));
    final field = find.byKey(const ValueKey('german-workbook-writing-line'));
    expect(field, findsOneWidget);
    expect(
      tester.widget<TextField>(field).decoration?.border,
      isA<UnderlineInputBorder>(),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('choice task records retry and completes the German round', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-noun-article-tree',
    );
    GermanSessionResult? completed;
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        onComplete: (result) => completed = result,
      ),
    );

    final wrong = find.widgetWithText(FilledButton, 'die');
    await tester.ensureVisible(wrong);
    await tester.pumpAndSettle();
    expect(wrong.hitTestable(), findsOneWidget);
    await tester.tap(wrong.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('die Baum'), findsOneWidget);
    expect(find.text('Noch nicht. Deine Wahl ist die weibliche Artikelform in der Einzahl.'), findsOneWidget);
    final hint = find.text('Lies Artikel und Nomen als gemeinsame Wortgruppe.');
    if (hint.evaluate().isEmpty) {
      await tester.scrollUntilVisible(hint, 100, scrollable: find.byType(Scrollable).first);
    }
    await tester.ensureVisible(hint);
    await tester.pumpAndSettle();
    expect(hint.hitTestable(), findsOneWidget);
    expect(find.text('Denkhinweis'), findsOneWidget);

    final correct = find.widgetWithText(FilledButton, 'der');
    await tester.ensureVisible(correct);
    await tester.pumpAndSettle();
    expect(correct.hitTestable(), findsOneWidget);
    await tester.tap(correct.hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Runde geschafft'), findsWidgets);
    expect(completed, isNotNull);
    expect(completed!.taskResults.single.correctFirstTry, isFalse);
    expect(completed!.incorrectAttempts, 1);
  });

  testWidgets('shared read-aloud callback reads the current German task', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-noun-article-tree',
    );
    final spoken = <String>[];
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        autoSpeak: (text) async => spoken.add(text),
        readAloudEnabled: true,
      ),
    );
    await tester.pump();

    expect(spoken, hasLength(1));
    expect(spoken.single, contains(task.instruction));
    expect(spoken.single, contains(task.prompt));
  });

  testWidgets('visual word clue uses non-spoiling accessibility text', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-read-word-sonne',
    );
    final spoken = <String>[];

    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        autoSpeak: (text) async => spoken.add(text),
        readAloudEnabled: true,
      ),
    );
    await tester.pump();

    expect(task.accessiblePrompt, isNotNull);
    expect(spoken, hasLength(1));
    expect(spoken.single, contains(task.accessiblePrompt!));
    expect(spoken.single, isNot(contains(task.prompt)));
    expect(spoken.single, isNot(contains(task.acceptedAnswers.single)));

    final visualPrompt = find.byKey(const ValueKey('german-reading-picture'));
    expect(visualPrompt, findsOneWidget);
    expect((tester.widget<CustomPaint>(visualPrompt).painter as GermanWorkbookPicturePainter).taskId, task.id);
    final semanticsFinder = find.ancestor(
      of: visualPrompt,
      matching: find.byType(Semantics),
    );
    final semantics = tester.widget<Semantics>(semanticsFinder.first);
    expect(semantics.properties.label, task.accessiblePrompt);
    expect(semantics.excludeSemantics, isTrue);
  });

  testWidgets(
    'manual read-aloud marks only the selected reading task as assisted',
    (tester) async {
      final task = GermanStarterTaskCatalog.tasks.firstWhere(
        (task) => task.id == 'g1-read-word-sonne',
      );
      final spoken = <String>[];
      GermanRoundDraft? draft;
      GermanSessionResult? completed;

      await tester.pumpWidget(
        _app(
          task: task,
          speak: (text) async => spoken.add(text),
          readAloudEnabled: false,
          onDraftChanged: (value) => draft = value,
          onComplete: (result) => completed = result,
        ),
      );
      await tester.pump();

      expect(spoken, isEmpty);
      expect(draft?.currentReadAloudUsed ?? false, isFalse);

      await tester.tap(find.byKey(const ValueKey('german-task-read-aloud')));
      await tester.pump();

      expect(spoken, hasLength(1));
      expect(spoken.single, task.promptForSpeech);
      expect(spoken.single, isNot(contains(task.instruction)));
      expect(draft, isNotNull);
      expect(draft!.currentReadAloudUsed, isTrue);

      final answer = find.widgetWithText(FilledButton, task.acceptedAnswers.single);
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      expect(answer.hitTestable(), findsOneWidget);
      await tester.tap(answer.hitTestable());
      await tester.pump();

      expect(completed, isNotNull);
      expect(completed!.taskResults.single.usedReadAloud, isTrue);
      expect(completed!.taskResults.single.independentCorrectFirstTry, isFalse);
    },
  );

  testWidgets(
    'reading instruction can be spoken without marking reading as assisted',
    (tester) async {
      final task = GermanStarterTaskCatalog.tasks.firstWhere(
        (task) => task.id == 'g1-read-word-sonne',
      );
      final spoken = <String>[];
      GermanRoundDraft? draft;
      GermanSessionResult? completed;

      await tester.pumpWidget(
        _app(
          task: task,
          speak: (text) async => spoken.add(text),
          readAloudEnabled: false,
          onDraftChanged: (value) => draft = value,
          onComplete: (result) => completed = result,
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('german-instruction-read-aloud')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('german-reading-assistance-note')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('german-instruction-read-aloud')),
      );
      await tester.pump();

      expect(spoken, <String>[task.instruction]);
      expect(draft?.currentReadAloudUsed ?? false, isFalse);

      final answer = find.widgetWithText(FilledButton, task.acceptedAnswers.single);
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      expect(answer.hitTestable(), findsOneWidget);
      await tester.tap(answer.hitTestable());
      await tester.pump();

      expect(completed, isNotNull);
      expect(completed!.taskResults.single.usedReadAloud, isFalse);
      expect(completed!.taskResults.single.independentCorrectFirstTry, isTrue);
    },
  );

  testWidgets(
    'assisted reading completion shows no fake independent percentage',
    (tester) async {
      final task = GermanStarterTaskCatalog.tasks.firstWhere(
        (task) => task.id == 'g1-read-word-sonne',
      );

      await tester.pumpWidget(
        _app(task: task, speak: (_) async {}, readAloudEnabled: false),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('german-task-read-aloud')));
      await tester.pump();
      final answer = find.widgetWithText(FilledButton, task.acceptedAnswers.single);
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      expect(answer.hitTestable(), findsOneWidget);
      await tester.tap(answer.hitTestable());
      await tester.pumpAndSettle();

      expect(
        find.textContaining('selbstständig noch keine Beobachtung'),
        findsOneWidget,
      );
      expect(find.textContaining('100 %'), findsNothing);
    },
  );

  testWidgets('manual read-aloud keeps non-reading evidence independent', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-noun-article-tree',
    );
    final spoken = <String>[];
    GermanSessionResult? completed;

    await tester.pumpWidget(
      _app(
        task: task,
        speak: (text) async => spoken.add(text),
        readAloudEnabled: false,
        onComplete: (result) => completed = result,
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('german-task-read-aloud')));
    await tester.pump();
    final answer = find.widgetWithText(FilledButton, task.acceptedAnswers.single);
    await tester.ensureVisible(answer);
    await tester.pumpAndSettle();
    expect(answer.hitTestable(), findsOneWidget);
    await tester.tap(answer.hitTestable());
    await tester.pump();

    expect(spoken, hasLength(1));
    expect(completed, isNotNull);
    expect(completed!.taskResults.single.usedReadAloud, isFalse);
    expect(completed!.taskResults.single.independentCorrectFirstTry, isTrue);
  });

  testWidgets('read-aloud reading task is stored as assisted evidence', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-read-word-sonne',
    );
    GermanSessionResult? completed;

    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        autoSpeak: (_) async {},
        readAloudEnabled: true,
        onComplete: (result) => completed = result,
      ),
    );
    await tester.pump();

    final answer = find.widgetWithText(FilledButton, task.acceptedAnswers.single);
    await tester.ensureVisible(answer);
    await tester.pumpAndSettle();
    expect(answer.hitTestable(), findsOneWidget);
    await tester.tap(answer.hitTestable());
    await tester.pump();

    final result = completed!.taskResults.single;
    expect(result.correctFirstTry, isTrue);
    expect(result.usedReadAloud, isTrue);
    expect(result.independentCorrectFirstTry, isFalse);
  });

  testWidgets(
    'resumed reading draft is marked assisted when auto read-aloud is enabled',
    (tester) async {
      final task = GermanStarterTaskCatalog.tasks.firstWhere(
        (task) => task.id == 'g1-read-word-sonne',
      );
      final startedAt = DateTime(2026, 9, 19, 10);
      final legacyDraft = GermanRoundDraft(
        gradeLevel: task.recommendedFromGrade,
        taskIds: <String>[task.id],
        currentIndex: 0,
        startedAt: startedAt,
        updatedAt: startedAt,
        completedResults: const <GermanTaskResult>[],
        currentReadAloudUsed: false,
      );
      GermanSessionResult? completed;

      await tester.pumpWidget(
        _app(
          task: task,
          speak: (_) async {},
          autoSpeak: (_) async {},
          readAloudEnabled: true,
          draft: legacyDraft,
          now: () => startedAt.add(const Duration(seconds: 1)),
          onComplete: (result) => completed = result,
        ),
      );

      final answer = find.widgetWithText(FilledButton, task.acceptedAnswers.single);
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      expect(answer.hitTestable(), findsOneWidget);
      await tester.tap(answer.hitTestable());
      await tester.pump();

      expect(completed, isNotNull);
      expect(completed!.taskResults.single.usedReadAloud, isTrue);
      expect(completed!.taskResults.single.independentCorrectFirstTry, isFalse);
    },
  );

  testWidgets('read-aloud state is persisted in the current German draft', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-read-word-sonne',
    );
    GermanRoundDraft? draft;

    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        autoSpeak: (_) async {},
        readAloudEnabled: true,
        onDraftChanged: (value) => draft = value,
      ),
    );
    await tester.pump();

    expect(draft, isNotNull);
    expect(draft!.currentReadAloudUsed, isTrue);
    final restored = GermanRoundDraft.fromJson(draft!.toJson());
    expect(restored.currentReadAloudUsed, isTrue);
  });

  testWidgets(
    'intrinsic listening audio plays without general read-aloud and is independent',
    (tester) async {
      final task = GermanStarterTaskCatalog.tasks.firstWhere(
        (task) => task.interaction == GermanTaskInteraction.listeningChoice,
      );
      GermanSessionResult? completed;
      final spoken = <String>[];

      await tester.pumpWidget(
        _app(
          task: task,
          speak: (_) async {},
          autoSpeak: (text) async => spoken.add(text),
          readAloudEnabled: false,
          onComplete: (result) => completed = result,
        ),
      );
      await tester.pump();

      expect(spoken, <String>[task.spokenText!]);
      await tester.tap(
        find.widgetWithText(FilledButton, task.acceptedAnswers.single),
      );
      await tester.pump();

      final result = completed!.taskResults.single;
      expect(result.correctFirstTry, isTrue);
      expect(result.usedReadAloud, isFalse);
      expect(result.independentCorrectFirstTry, isTrue);
    },
  );

  testWidgets('listening task uses supplied local speech callback', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.listeningChoice,
    );
    String? spoken;
    await tester.pumpWidget(
      _app(task: task, speak: (text) async => spoken = text),
    );

    await tester.tap(find.text('Anhören'));
    await tester.pump();
    expect(spoken, task.spokenText);
  });

  testWidgets('listening hint can replay the task without scrolling back', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.listeningChoice,
    );
    final spoken = <String>[];
    await tester.pumpWidget(
      _app(task: task, speak: (text) async => spoken.add(text)),
    );

    expect(find.widgetWithText(FilledButton, task.acceptedAnswers.single), findsNothing);
    await tester.tap(find.text('Anhören'));
    await tester.pumpAndSettle();
    final wrong = task.choices.firstWhere(
      (choice) => !task.acceptedAnswers.contains(choice),
    );
    final wrongButton = find.widgetWithText(FilledButton, wrong);
    await tester.ensureVisible(wrongButton);
    await tester.pump();
    await tester.tap(wrongButton);
    await tester.pump();

    final replay = find.byKey(const ValueKey('german-listening-replay-hint'));
    await tester.scrollUntilVisible(
      replay,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Denkhinweis'), findsOneWidget);
    expect(replay.hitTestable(), findsOneWidget);
    await tester.tap(replay);
    await tester.pump();

    expect(spoken, <String>[task.spokenText!, task.spokenText!]);

    final hintSpeak = find.byKey(const ValueKey('german-hint-speak'));
    await tester.ensureVisible(hintSpeak);
    await tester.tap(hintSpeak);
    await tester.pump();

    expect(spoken, hasLength(3));
    expect(spoken.last, GermanSupportCatalog.firstHintForTask(task,
        listeningChoiceError: GermanListeningChoiceWorkbook.classify(task, wrong)));
  });

  testWidgets('listening time is not counted as answer time', (tester) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.listeningChoice,
    );
    var clock = DateTime(2026, 9, 18, 9);
    final speechDone = Completer<void>();
    GermanSessionResult? completed;
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) => speechDone.future,
        now: () => clock,
        onComplete: (result) => completed = result,
      ),
    );

    await tester.tap(find.text('Anhören'));
    await tester.pump();
    expect(find.widgetWithText(FilledButton, task.acceptedAnswers.first), findsNothing);
    clock = clock.add(const Duration(seconds: 20));
    speechDone.complete();
    await tester.pumpAndSettle();
    clock = clock.add(const Duration(milliseconds: 1200));
    await tester.tap(
      find.widgetWithText(FilledButton, task.acceptedAnswers.first),
    );
    await tester.pump();

    expect(completed, isNotNull);
    expect(completed!.taskResults.single.responseMs, 1200);
  });

  testWidgets('word-order choices are not shown in answer order', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.wordOrder,
    );
    final fixedNow = DateTime(2026, 9, 18, 9);
    await tester.pumpWidget(
      _app(task: task, speak: (_) async {}, now: () => fixedNow),
    );

    final shown = <String>[];
    for (var index = 0; index < task.choices.length; index++) {
      final button = tester.widget<FilledButton>(
        find.byKey(ValueKey('german-word-choice-${task.id}-$index')),
      );
      shown.add((button.child! as Text).data!);
    }

    expect(shown, isNot(orderedEquals(task.choices)));
    expect(shown.toSet(), task.choices.toSet());
  });

  testWidgets('word-order task can be solved entirely by touch', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.wordOrder,
    );
    await tester.pumpWidget(_app(task: task, speak: (_) async {}));

    for (final word in task.choices) {
      await tester.tap(find.widgetWithText(FilledButton, word));
      await tester.pump();
    }
    await tester.tap(find.text('Prüfen'));
    await tester.pump();

    expect(find.text('Runde geschafft'), findsWidgets);
  });

  testWidgets('word-order touch can undo one chunk without clearing progress', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.wordOrder,
    );
    GermanRoundDraft? saved;
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        onDraftChanged: (draft) => saved = draft,
      ),
    );

    final first = task.choices.first;
    final second = task.choices[1];
    await tester.tap(find.widgetWithText(FilledButton, first));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, second));
    await tester.pump();

    expect(find.text('$first $second'), findsOneWidget);
    expect(saved!.currentOrderedWords, <String>[first, second]);

    await tester.tap(find.byKey(const ValueKey('german-word-undo')));
    await tester.pump();

    expect(find.text(first), findsWidgets);
    expect(find.widgetWithText(FilledButton, second), findsOneWidget);
    expect(saved!.currentOrderedWords, <String>[first]);
  });

  testWidgets('completion feedback can speak automatically and be replayed', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-noun-article-tree',
    );
    final spoken = <String>[];
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (text) async => spoken.add(text),
        speakCompletion: true,
      ),
    );

    final correctArticle = find.widgetWithText(FilledButton, 'der');
    await tester.ensureVisible(correctArticle);
    await tester.pumpAndSettle();
    expect(correctArticle.hitTestable(), findsOneWidget);
    await tester.tap(correctArticle.hitTestable());
    await tester.pumpAndSettle();
    expect(spoken, hasLength(1));
    expect(spoken.single, contains('direkt richtig'));
    expect(spoken.single, contains('Nomen und Artikel erkennen'));
    expect(find.textContaining('Nomen und Artikel erkennen'), findsOneWidget);
    expect(find.text('Feedback anhören'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('german-round-feedback-replay')),
    );
    await tester.pump();
    expect(spoken, hasLength(2));
  });

  testWidgets('completion feedback shows and speaks a concrete learning tip', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-noun-article-tree',
    );
    final spoken = <String>[];
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (text) async => spoken.add(text),
        speakCompletion: true,
      ),
    );

    final wrongArticle = find.widgetWithText(FilledButton, 'die');
    await tester.ensureVisible(wrongArticle);
    await tester.pumpAndSettle();
    expect(wrongArticle.hitTestable(), findsOneWidget);
    await tester.tap(wrongArticle.hitTestable());
    await tester.pumpAndSettle();
    final correctArticle = find.widgetWithText(FilledButton, 'der');
    await tester.ensureVisible(correctArticle);
    await tester.pumpAndSettle();
    expect(correctArticle.hitTestable(), findsOneWidget);
    await tester.tap(correctArticle.hitTestable());
    await tester.pumpAndSettle();

    expect(find.textContaining('Tipp:'), findsOneWidget);
    expect(find.textContaining('der, die oder das'), findsOneWidget);
    expect(spoken, hasLength(1));
    expect(spoken.single, contains('der, die oder das'));
  });

  testWidgets('completed German round returns its session result to caller', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-noun-article-tree',
    );
    GermanSessionResult? returned;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => FilledButton(
            onPressed: () async {
              returned = await Navigator.of(context).push<GermanSessionResult>(
                MaterialPageRoute<GermanSessionResult>(
                  builder: (_) => GermanTrainingScreen(
                    gradeLevel: task.recommendedFromGrade,
                    tasks: <GermanTask>[task],
                    speak: (_) async {},
                  ),
                ),
              );
            },
            child: const Text('Start'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    final correctArticle = find.widgetWithText(FilledButton, 'der');
    await tester.ensureVisible(correctArticle);
    await tester.pumpAndSettle();
    expect(correctArticle.hitTestable(), findsOneWidget);
    await tester.tap(correctArticle.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('german-round-done')));
    await tester.pumpAndSettle();

    expect(returned, isNotNull);
    expect(returned!.total, 1);
    expect(returned!.correctFirstTry, 1);
  });

  testWidgets('typed answer accepts correct sentence form with extra spaces', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.typedText,
    );
    await tester.pumpWidget(_app(task: task, speak: (_) async {}));

    await tester.enterText(find.byType(TextField), 'Heute   regnet es.');
    await tester.tap(find.text('Prüfen'));
    await tester.pump();

    expect(find.text('Runde geschafft'), findsWidgets);
  });

  testWidgets('typed answer gets a concrete non-spoiling correction hint', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.typedText,
    );
    await tester.pumpWidget(_app(task: task, speak: (_) async {}));

    await tester.enterText(find.byType(TextField), 'heute regnet es.');
    await tester.tap(find.text('Prüfen'));
    await tester.pump();

    expect(find.textContaining('Groß- und Kleinschreibung'), findsOneWidget);
    final hint = find.text('Prüfe, welches Wort am Satzanfang steht und welche Wörter Nomen sind.');
    if (hint.evaluate().isEmpty) {
      await tester.scrollUntilVisible(hint, 100,
          scrollable: find.byType(Scrollable).first);
    }
    await tester.ensureVisible(hint);
    await tester.pumpAndSettle();
    expect(hint.hitTestable(), findsOneWidget);
    expect(find.text('Denkhinweis'), findsOneWidget);
    expect(find.text(task.acceptedAnswers.first), findsNothing);
  });

  testWidgets('syllable bows follow chosen parts without revealing the answer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-syllable-build-ananas-depth',
    );
    GermanSessionResult? completed;
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        onComplete: (result) => completed = result,
      ),
    );
    const strip = ValueKey('german-syllable-bows');
    expect(find.byKey(strip), findsNothing);

    Future<void> tapVisible(Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(finder);
      await tester.pump();
    }

    await tapVisible(find.widgetWithText(FilledButton, 'nis'));
    expect(find.byKey(strip), findsOneWidget);
    expect(find.byKey(const ValueKey('german-syllable-bow-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('german-syllable-bow-1')), findsNothing);
    expect(find.text('Denkhinweis'), findsNothing);

    await tapVisible(find.byKey(const ValueKey('german-word-builder-undo')));
    expect(find.byKey(strip), findsNothing);
    await tapVisible(find.widgetWithText(FilledButton, 'A'));
    await tapVisible(find.widgetWithText(FilledButton, 'na'));
    await tapVisible(find.widgetWithText(FilledButton, 'nas'));
    expect(find.byKey(const ValueKey('german-syllable-bow-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('german-syllable-bow-3')), findsNothing);
    await tapVisible(find.byKey(const ValueKey('german-word-builder-submit')));
    expect(completed?.taskResults.single.correctFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  test('authored spelling gaps have one valid full-word answer', () {
    final tasks = GermanTaskCatalog.tasks
        .where((task) => task.spellingBlankBase != null)
        .toList();
    expect(tasks, hasLength(13));
    for (final task in tasks) {
      expect(task.isWellFormed, isTrue, reason: task.id);
      expect(task.spellingBlankLetters, hasLength(2), reason: task.id);
      final words = task.spellingBlankLetters
          .map((letter) => '${task.spellingBlankBase}$letter')
          .toList();
      expect(words.where(task.accepts), hasLength(1), reason: task.id);
    }
  });

  testWidgets('final-letter gap preserves word-builder scoring and draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-spell-hand-build',
    );
    GermanSessionResult? completed;
    GermanRoundDraft? draft;
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        onComplete: (result) => completed = result,
        onDraftChanged: (value) => draft = value,
      ),
    );
    final blank = find.byKey(const ValueKey('german-spelling-blank'));
    final submit = find.byKey(const ValueKey('german-word-builder-submit'));
    expect(tester.widget<Text>(blank).data, ' ');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(find.text('Han'), findsOneWidget);
    expect(find.text('Hand'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('german-spelling-choice-t')));
    await tester.pump();
    expect(tester.widget<Text>(blank).data, 't');
    expect(draft?.currentOrderedWords, <String>['Han', 't']);
    expect(find.text('Denkhinweis'), findsNothing);

    // Recreate the screen from the same existing word-builder draft.
    final saved = draft!;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(
      _app(
        task: task,
        speak: (_) async {},
        draft: saved,
        onComplete: (result) => completed = result,
        onDraftChanged: (value) => draft = value,
      ),
    );
    expect(tester.widget<Text>(blank).data, 't');

    await tester.tap(find.byKey(const ValueKey('german-spelling-clear')));
    await tester.pump();
    expect(tester.widget<Text>(blank).data, ' ');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('german-spelling-choice-t')));
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Denkhinweis'), findsOneWidget);
    expect(find.textContaining('In der Mehrzahl'), findsOneWidget);
    expect(completed, isNull);

    await tester.tap(find.byKey(const ValueKey('german-spelling-choice-d')));
    await tester.pump();
    expect(draft?.currentOrderedWords, <String>['Han', 'd']);
    await tester.tap(submit);
    await tester.pump();
    expect(completed?.taskResults.single.correctFirstTry, isFalse);
    expect(completed?.incorrectAttempts, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('final-letter gap remains reachable at 320px and 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-spell-zwerg-build',
    );
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    await tester.pumpWidget(_app(
      task: task, speak: (_) async {},
      onDraftChanged: (value) => draft = value,
      onComplete: (result) => completed = result,
    ));
    final choice = find.byKey(const ValueKey('german-spelling-choice-g'));
    await tester.scrollUntilVisible(
      choice,
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(choice);
    await tester.pumpAndSettle();
    expect(choice.hitTestable(), findsOneWidget);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(draft?.currentOrderedWords, <String>[task.spellingBlankBase!, 'g']);
    final submit = find.byKey(const ValueKey('german-word-builder-submit'));
    await tester.scrollUntilVisible(submit, 140);
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(submit.hitTestable(), findsOneWidget);
    await tester.tap(submit);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(completed?.taskResults.single.correctFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('word builder is fully solvable by touch with distractors', (
    tester,
  ) async {
    final task = GermanTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-build-sun',
    );
    await tester.pumpWidget(_app(task: task, speak: (_) async {}));

    await tester.tap(find.widgetWithText(FilledButton, 'Son'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'ne'));
    await tester.pump();

    expect(
      find.byKey(const ValueKey('german-word-builder-result')),
      findsOneWidget,
    );
    expect(find.text('Sonne'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Som'), findsOneWidget);

    final submit = find.byKey(const ValueKey('german-word-builder-submit'));
    await tester.scrollUntilVisible(
      submit,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();

    expect(find.text('Runde geschafft'), findsWidgets);
  });

  testWidgets('word builder gives a hint and supports touch correction', (
    tester,
  ) async {
    final task = GermanTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-spell-forest-build',
    );
    await tester.pumpWidget(_app(task: task, speak: (_) async {}));

    await tester.tap(find.widgetWithText(FilledButton, 'Wal'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 't'));
    await tester.pump();
    final submit = find.byKey(const ValueKey('german-word-builder-submit'));
    await tester.scrollUntilVisible(
      submit,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();

    expect(find.textContaining('Sprich das Wort langsam'), findsWidgets);
    await tester.drag(find.byType(ListView), const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(find.text('Denkhinweis'), findsOneWidget);
    expect(
      find.textContaining('verlängerte Prüfwort'),
      findsOneWidget,
    );

    final undo = find.byKey(const ValueKey('german-word-builder-undo'));
    await tester.scrollUntilVisible(
      undo,
      -180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(undo);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'd'));
    await tester.pump();
    await tester.scrollUntilVisible(
      submit,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();

    expect(find.text('Runde geschafft'), findsWidgets);
  });

  testWidgets('support-free round keeps wrong-answer feedback neutral', (
    tester,
  ) async {
    final task = GermanStarterTaskCatalog.tasks.firstWhere(
      (task) => task.interaction == GermanTaskInteraction.typedText,
    );
    await tester.pumpWidget(
      _app(task: task, speak: (_) async {}, supportEnabled: false),
    );

    await tester.enterText(find.byType(TextField), 'heute regnet es.');
    await tester.tap(find.text('Prüfen'));
    await tester.pump();

    expect(find.text('Noch nicht. Versuch es noch einmal.'), findsOneWidget);
    expect(find.text('Denkhinweis'), findsNothing);
  });
}
