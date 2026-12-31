import 'dart:ui' show SemanticsAction, SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_round_draft.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';

GermanTask task(String id) =>
    GermanTaskCatalog.tasks.firstWhere((task) => task.id == id);

String displayFor(GermanTask task, String choice) =>
    choice == task.choices.last ? '$choice.' : choice;

Finder targetFor(GermanTask task, String choice) => find.byKey(
  ValueKey('german-token-${task.id}-${task.choices.indexOf(choice)}'),
);

bool selected(WidgetTester tester, Finder button) {
  final marking = find.ancestor(
    of: button,
    matching: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.selected != null,
    ),
  ).first;
  return tester.widget<Semantics>(marking).properties.selected!;
}

Future<void> reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> tapChoice(
  WidgetTester tester,
  GermanTask task,
  String choice,
) async {
  final target = targetFor(task, choice);
  await reveal(tester, target);
  final visible = tester.getRect(target).intersect(
    tester.getRect(find.byType(Scrollable).first),
  );
  expect(visible.isEmpty, isFalse);
  await tester.tapAt(visible.center);
  await tester.pumpAndSettle();
}

Future<void> submit(WidgetTester tester) async {
  final target = find.byKey(const ValueKey('german-token-submit'));
  await reveal(tester, target);
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  test('grammar marking uses only 23 exactly reconstructable source sentences', () {
    final tasks = GermanTaskCatalog.tasks
        .where((task) => task.usesInlineGrammarMarking)
        .toList();
    expect(tasks, hasLength(23));
    expect(
      tasks.where((task) => task.recommendedFromGrade == GradeLevel.third),
      hasLength(12),
    );
    expect(
      tasks.where((task) => task.recommendedFromGrade == GradeLevel.fourth),
      hasLength(11),
    );
    for (final task in tasks) {
      expect(task.choices.join(' ') + '.', task.prompt);
      expect(task.isWellFormed, isTrue);
      expect(task.acceptsSelection(task.acceptedAnswers), isTrue);
    }
    expect(task('g4-subpred-rest-separable').usesInlineGrammarMarking, isFalse);
  });

  test('simple and compound predicates have distinct staged error guidance', () {
    final simple = task('g3-mark-subject-predicate-mia');
    final compound = task('g4-subpred-prepare-separable');
    final kinds = <GermanMistakeKind>[
      GermanMistakeKind.selectionMissing,
      GermanMistakeKind.selectionExtra,
      GermanMistakeKind.selectionSwap,
      GermanMistakeKind.selectionMixed,
    ];
    for (final exercise in <GermanTask>[simple, compound]) {
      final first = kinds.map(
        (kind) => GermanSupportCatalog.firstHintForTask(exercise, mistakeKind: kind),
      ).toList();
      final second = kinds.map(
        (kind) => GermanSupportCatalog.secondHintForTask(exercise, mistakeKind: kind),
      ).toList();
      expect(first.toSet(), hasLength(3));
      expect(second.toSet(), hasLength(3));
      for (var index = 0; index < kinds.length; index++) {
        expect(first[index], isNot(second[index]));
      }
      for (final hint in <String>[...first, ...second]) {
        expect(hint, isNot(contains(exercise.prompt)));
        for (final answer in exercise.acceptedAnswers) {
          expect(hint, isNot(contains(answer)));
        }
      }
    }
    expect(
      GermanSupportCatalog.firstHintForTask(
        compound, mistakeKind: GermanMistakeKind.selectionMissing,
      ),
      contains('getrennt'),
    );
    expect(
      GermanSupportCatalog.firstHintForTask(
        simple, mistakeKind: GermanMistakeKind.selectionMissing,
      ),
      isNot(contains('getrennt')),
    );
  });

  test('grammar focus needs delayed independent evidence on distinct sentences', () {
    final tasks = <GermanTask>[
      task('g4-subpred-prepare-separable'),
      task('g4-subpred-letter-perfect'),
      task('g4-subpred-bike-modal'),
      task('g4-subpred-window-separable'),
      task('g4-subpred-book-modal'),
    ];
    GermanSessionResult attempt(
      GermanTask exercise,
      DateTime when, {
      bool correct = true,
    }) => GermanSessionResult(
      gradeLevel: GradeLevel.fourth,
      startedAt: when.subtract(const Duration(minutes: 2)),
      finishedAt: when,
      taskResults: <GermanTaskResult>[
        GermanTaskResult(
          taskId: exercise.id,
          competencyId: exercise.competencyId,
          correctFirstTry: correct,
          incorrectAttempts: correct ? 0 : 1,
          responseMs: 1200,
          firstMistakeKind: correct ? null : GermanMistakeKind.selectionMissing,
        ),
      ],
    );
    final history = <GermanSessionResult>[
      attempt(tasks[0], DateTime(2026, 12, 27, 10), correct: false),
      attempt(tasks[1], DateTime(2026, 12, 28, 10), correct: false),
    ];
    GermanMistakeFocus focus([List<GermanSessionResult>? attempts]) =>
        GermanMistakeFocusAnalyzer.analyze(
          history: attempts ?? history,
          now: DateTime(2026, 12, 31),
        );
    expect(focus().isGuidedPriority(tasks[2]), isTrue);
    history.add(attempt(tasks[2], DateTime(2026, 12, 28, 10, 5)));
    expect(focus().patterns.single.cleanEvidenceCount, 0);
    history.add(attempt(tasks[2], DateTime(2026, 12, 28, 21, 59)));
    expect(focus().patterns.single.cleanEvidenceCount, 0);

    // Repeated later success at the same task is only one item of
    // confirmation evidence, even when it is a task previously missed.
    final sameTaskOnly = <GermanSessionResult>[
      ...history,
      attempt(tasks[0], DateTime(2026, 12, 28, 22)),
      attempt(tasks[0], DateTime(2026, 12, 29, 10)),
      attempt(tasks[0], DateTime(2026, 12, 30, 10)),
    ];
    expect(focus(sameTaskOnly).patterns.single.cleanEvidenceCount, 1);
    expect(focus(sameTaskOnly).isEmpty, isFalse);

    // Two genuinely new sentences solved after the delay do resolve it.
    history.add(attempt(tasks[3], DateTime(2026, 12, 29, 11)));
    expect(focus().patterns.single.needsIndependentConfirmation, isTrue);
    history.add(attempt(tasks[4], DateTime(2026, 12, 30, 11)));
    expect(focus().isEmpty, isTrue);
  });

  testWidgets('separable predicate retry resumes, perfect and modal are independent', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final first = task('g4-subpred-prepare-separable');
    final perfect = task('g4-subpred-letter-perfect');
    final modal = task('g4-subpred-bike-modal');
    GermanRoundDraft? draft;
    GermanSessionResult? completed;
    Widget screen({GermanRoundDraft? saved}) => MaterialApp(
      home: GermanTrainingScreen(
        gradeLevel: GradeLevel.fourth,
        tasks: <GermanTask>[first, perfect, modal],
        speak: (_) async {},
        draft: saved,
        onDraftChanged: (value) => draft = value,
        onComplete: (value) => completed = value,
      ),
    );
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('german-inline-grammar-marking'));
    expect(card, findsOneWidget);
    expect(find.text(first.prompt), findsNothing);
    final buttons = find.descendant(of: card, matching: find.byType(OutlinedButton));
    expect(buttons, findsNWidgets(first.choices.length));
    for (var i = 0; i < first.choices.length; i++) {
      final choice = first.choices[i];
      expect(tester.widget<OutlinedButton>(buttons.at(i)).key,
          ValueKey('german-token-${first.id}-$i'));
      expect(selected(tester, targetFor(first, choice)), isFalse);
      final text = tester.widget<Text>(find.text(displayFor(first, choice)));
      final span = text.textSpan! as TextSpan;
      expect((span.children!.first as TextSpan).style!.decoration,
          TextDecoration.none);
    }
    await tapChoice(tester, first, 'die Klasse');
    await tapChoice(tester, first, 'bereitet');
    await submit(tester);
    expect(draft?.currentLastMistakeKind, GermanMistakeKind.selectionMissing);
    expect(find.text(GermanSupportCatalog.firstHintForTask(
      first, mistakeKind: GermanMistakeKind.selectionMissing,
    )), findsOneWidget);

    await tapChoice(tester, first, 'vor');
    await tapChoice(tester, first, 'das Fest');
    await submit(tester);
    expect(draft?.currentLastMistakeKind, GermanMistakeKind.selectionExtra);
    final extra = GermanSupportCatalog.secondHintForTask(
      first, mistakeKind: GermanMistakeKind.selectionExtra,
    );
    expect(find.text(extra), findsOneWidget);
    final saved = GermanRoundDraft.fromJson(draft!.toJson());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(screen(saved: saved));
    await tester.pumpAndSettle();
    expect(find.text(extra), findsOneWidget);
    expect(selected(tester, targetFor(first, 'vor')), isTrue);
    final marked = tester.widget<Text>(find.text('vor.')).textSpan! as TextSpan;
    expect((marked.children!.first as TextSpan).style!.decoration,
        TextDecoration.underline);
    expect((marked.children!.last as TextSpan).style?.decoration, isNull);
    await tapChoice(tester, first, 'das Fest');
    await submit(tester);
    expect(find.text('Denkhinweis'), findsNothing);
    for (final next in <GermanTask>[perfect, modal]) {
      expect(find.text(next.prompt), findsNothing);
      for (final answer in next.acceptedAnswers) {
        await tapChoice(tester, next, answer);
      }
      await submit(tester);
    }
    expect(completed, isNotNull);
    final results = completed!.taskResults;
    expect(results.first.firstMistakeKind, GermanMistakeKind.selectionMissing);
    expect(results.first.incorrectAttempts, 2);
    expect(results.first.independentCorrectFirstTry, isFalse);
    expect(results[1].independentCorrectFirstTry, isTrue);
    expect(results[2].independentCorrectFirstTry, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grammar choices expose full glyphs and semantic selection at 320px 200%', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics = tester.ensureSemantics();
    try {
      final exercise = task('g4-subpred-door-separable');
      GermanSessionResult? completed;
      await tester.pumpWidget(MaterialApp(
        home: GermanTrainingScreen(
          gradeLevel: GradeLevel.fourth,
          tasks: <GermanTask>[exercise],
          speak: (_) async {},
          onComplete: (value) => completed = value,
        ),
      ));
      await tester.pumpAndSettle();
      for (final choice in exercise.choices) {
        final target = targetFor(exercise, choice);
        await reveal(tester, target);
        final display = displayFor(exercise, choice);
        final paragraph = tester.renderObject<RenderParagraph>(find.text(display));
        expect(paragraph.maxLines, isNull);
        expect(paragraph.overflow, TextOverflow.visible);
        final tops = <double>[];
        for (final glyph in RegExp(r'\S').allMatches(display)) {
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: glyph.start, extentOffset: glyph.end),
          );
          expect(boxes, isNotEmpty);
          for (final box in boxes) {
            expect(box.left, greaterThanOrEqualTo(-1));
            expect(box.right, lessThanOrEqualTo(paragraph.size.width + 1));
            expect(box.bottom, lessThanOrEqualTo(paragraph.size.height + 1));
            tops.add(box.top);
          }
        }
        if (choice == exercise.choices.first) {
          expect(tops.last, greaterThan(tops.first));
        }
        expect(tester.getSize(target).height,
            greaterThanOrEqualTo(paragraph.size.height));
        if (exercise.acceptedAnswers.contains(choice)) {
          expect(
            tester.getSemantics(target).getSemanticsData().hasFlag(SemanticsFlag.isButton),
            isTrue,
          );
          expect(
            tester.getSemantics(target).getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );
          await tapChoice(tester, exercise, choice);
          expect(selected(tester, target), isTrue);
          expect(
            tester.getSemantics(target).getSemanticsData().hasFlag(SemanticsFlag.isSelected),
            isTrue,
          );
        }
      }
      await submit(tester);
      expect(completed?.taskResults.single.independentCorrectFirstTry, isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });
}
