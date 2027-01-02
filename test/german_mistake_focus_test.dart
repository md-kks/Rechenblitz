import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_competency_catalog.dart';
import 'package:rechenblitz/subjects/german/german_learning_domain.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';

GermanTaskResult _result({
  required String id,
  required GermanCompetencyId competency,
  GermanMistakeKind? mistake,
  bool correct = false,
  bool usedReadAloud = false,
}) => GermanTaskResult(
  taskId: id,
  competencyId: competency,
  correctFirstTry: correct,
  incorrectAttempts: correct ? 0 : 1,
  responseMs: 1200,
  usedReadAloud: usedReadAloud,
  firstMistakeKind: mistake,
);

GermanSessionResult _session(
  DateTime finishedAt,
  List<GermanTaskResult> results, {
  GradeLevel grade = GradeLevel.third,
}) => GermanSessionResult(
  gradeLevel: grade,
  startedAt: finishedAt.subtract(const Duration(minutes: 5)),
  finishedAt: finishedAt,
  taskResults: results,
);

const _sentenceWritingTask = GermanTask(
  id: 'focus-writing',
  competencyId: GermanCompetencyId.sentenceWriting,
  recommendedFromGrade: GradeLevel.third,
  instruction: 'Schreibe.',
  prompt: 'Satz',
  interaction: GermanTaskInteraction.typedText,
  acceptedAnswers: <String>['Ein Satz.'],
);

const _textRevisionTask = GermanTask(
  id: 'focus-revision',
  competencyId: GermanCompetencyId.textRevision,
  recommendedFromGrade: GradeLevel.fourth,
  instruction: 'Überarbeite.',
  prompt: 'Text',
  interaction: GermanTaskInteraction.typedText,
  acceptedAnswers: <String>['Ein Text.'],
);

const _nounMarkingTask = GermanTask(
  id: 'focus-nouns',
  competencyId: GermanCompetencyId.nounArticle,
  recommendedFromGrade: GradeLevel.second,
  instruction: 'Markiere.',
  prompt: 'Der Hund jagt die Katze.',
  interaction: GermanTaskInteraction.tokenSelection,
  acceptedAnswers: <String>['Der Hund', 'die Katze'],
  choices: <String>['Der Hund', 'jagt', 'die Katze'],
);

const _listeningTask = GermanTask(
  id: 'focus-listening',
  competencyId: GermanCompetencyId.listeningComprehension,
  recommendedFromGrade: GradeLevel.first,
  instruction: 'Hör zu.',
  prompt: 'Hörtext',
  interaction: GermanTaskInteraction.listeningChoice,
  acceptedAnswers: <String>['A'],
  choices: <String>['A', 'B'],
  spokenText: 'Ein Hörtext.',
);

void main() {
  test('repeated spelling gaps target fresh spelling practice and confirmation', () {
    final hand = GermanTaskCatalog.byId('g3-spell-hand-build')!;
    final berg = GermanTaskCatalog.byId('g3-spell-berg-build')!;
    final korb = GermanTaskCatalog.byId('g3-spell-korb-build')!;
    final rad = GermanTaskCatalog.byId('g3-spell-rad-build')!;
    GermanTaskResult error(GermanTask task) => _result(
      id: task.id,
      competency: task.competencyId,
      mistake: GermanMistakeKind.spelling,
    );
    GermanTaskResult success(GermanTask task) => _result(
      id: task.id,
      competency: task.competencyId,
      correct: true,
    );
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 29, 10), [error(hand)]),
      _session(DateTime(2026, 9, 30, 10), [error(berg)]),
    ];
    GermanMistakeFocus focus() => GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 3),
    );
    expect(focus().patterns.single.needsGuidedPractice, isTrue);
    expect(focus().isGuidedPriority(korb), isTrue);
    expect(focus().isGuidedPriority(hand), isFalse);
    history.add(_session(DateTime(2026, 9, 30, 10, 5), [success(korb)]));
    expect(focus().patterns.single.needsGuidedPractice, isTrue);
    history.add(_session(DateTime(2026, 10, 1, 10), [success(korb)]));
    expect(focus().patterns.single.needsIndependentConfirmation, isTrue);
    history.add(_session(DateTime(2026, 10, 2, 10), [success(rad)]));
    // Rad has a supplied checking word, so it remains guided evidence.
    expect(focus().patterns.single.cleanEvidenceCount, 0);
    final pferd = GermanTaskCatalog.byId('g3-final-consonant-pferd')!;
    final sieb = GermanTaskCatalog.byId('g3-final-consonant-sieb')!;
    history.add(_session(DateTime(2026, 10, 2, 12), [success(pferd)]));
    expect(focus().patterns.single.cleanEvidenceCount, 1);
    history.add(_session(DateTime(2026, 10, 2, 18), [success(sieb)]));
    expect(focus().isEmpty, isTrue);
  });

  test('one isolated mistake does not create adaptive focus', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'one',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
    ];

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(focus.isEmpty, isTrue);
    expect(focus.priorityFor(_sentenceWritingTask), 0);
  });

  test(
    'same failed task twice is not enough to generalise a mistake pattern',
    () {
      final history = <GermanSessionResult>[
        _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
          _result(
            id: 'same-task',
            competency: GermanCompetencyId.sentenceWriting,
            mistake: GermanMistakeKind.capitalization,
          ),
        ]),
        _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
          _result(
            id: 'same-task',
            competency: GermanCompetencyId.sentenceWriting,
            mistake: GermanMistakeKind.capitalization,
          ),
        ]),
      ];

      final focus = GermanMistakeFocusAnalyzer.analyze(
        history: history,
        now: DateTime(2026, 10, 2),
      );

      expect(focus.isEmpty, isTrue);
    },
  );

  test('fresh task outranks memorised evidence task for active focus', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'focus-writing',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'other-writing-error',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
    ];
    const freshTask = GermanTask(
      id: 'fresh-writing',
      competencyId: GermanCompetencyId.sentenceWriting,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Schreibe.',
      prompt: 'Neuer Satz',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Ein neuer Satz.'],
    );

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );

    expect(focus.patterns.single.evidenceTaskIds, contains('focus-writing'));
    expect(
      focus.priorityFor(freshTask),
      greaterThan(focus.priorityFor(_sentenceWritingTask)),
    );
  });

  test('repeated same mistake activates exact and related practice', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
    ];

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(focus.patterns, hasLength(1));
    expect(focus.patterns.single.kind, GermanMistakeKind.capitalization);
    expect(focus.patterns.single.count, 2);
    expect(
      focus.priorityFor(_sentenceWritingTask),
      greaterThan(focus.priorityFor(_textRevisionTask)),
    );
    expect(focus.priorityFor(_textRevisionTask), greaterThan(0));
    expect(focus.priorityFor(_listeningTask), 0);
  });

  test('capitalization remediation moves from guided marking to writing', () {
    final mistakes = <GermanSessionResult>[
      _session(DateTime(2026, 9, 29, 10), <GermanTaskResult>[
        _result(
          id: 'capital-a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'capital-b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
    ];

    final guided = GermanMistakeFocusAnalyzer.analyze(
      history: mistakes,
      now: DateTime(2026, 10, 1),
    );
    expect(guided.patterns.single.needsGuidedPractice, isTrue);
    expect(
      guided.priorityFor(_nounMarkingTask),
      greaterThan(guided.priorityFor(_sentenceWritingTask)),
    );
    final guidedRound = GermanPracticePlanner.buildDailyRound(
      gradeLevel: GradeLevel.third,
      history: mistakes,
      now: DateTime(2026, 10, 1),
    );
    expect(guidedRound.first.competencyId, GermanCompetencyId.nounArticle);

    final afterGuidedSuccess = <GermanSessionResult>[
      ...mistakes,
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'clean-guided-nouns',
          competency: GermanCompetencyId.nounArticle,
          correct: true,
        ),
      ]),
    ];
    final confirmation = GermanMistakeFocusAnalyzer.analyze(
      history: afterGuidedSuccess,
      now: DateTime(2026, 10, 2),
    );
    expect(confirmation.patterns.single.cleanEvidenceCount, 0);
    expect(confirmation.patterns.single.guidedEvidenceCount, 1);
    expect(confirmation.patterns.single.needsIndependentConfirmation, isTrue);
    expect(
      confirmation.priorityFor(_sentenceWritingTask),
      greaterThan(confirmation.priorityFor(_nounMarkingTask)),
    );
    final confirmationRound = GermanPracticePlanner.buildDailyRound(
      gradeLevel: GradeLevel.third,
      history: afterGuidedSuccess,
      now: DateTime(2026, 10, 2),
    );
    expect(
      confirmationRound.first.competencyId,
      GermanCompetencyId.sentenceWriting,
    );
  });

  test('punctuation remediation progresses from marking to typed transfer', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 29), <GermanTaskResult>[
        _result(
          id: 'p-a',
          competency: GermanCompetencyId.sentencePunctuation,
          mistake: GermanMistakeKind.punctuation,
        ),
      ]),
      _session(DateTime(2026, 9, 30), <GermanTaskResult>[
        _result(
          id: 'p-b',
          competency: GermanCompetencyId.sentencePunctuation,
          mistake: GermanMistakeKind.punctuation,
        ),
      ]),
    ];
    const guided = GermanTask(
      id: 'p-guided',
      competencyId: GermanCompetencyId.sentencePunctuation,
      recommendedFromGrade: GradeLevel.second,
      instruction: 'Markiere.',
      prompt: 'Satz',
      interaction: GermanTaskInteraction.tokenSelection,
      acceptedAnswers: <String>['.'],
      choices: <String>['.', '?'],
    );
    const transfer = GermanTask(
      id: 'p-transfer',
      competencyId: GermanCompetencyId.sentenceWriting,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Schreibe.',
      prompt: 'Satz',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Ein Satz.'],
    );
    final first = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 1),
    );
    expect(first.priorityFor(guided), greaterThan(first.priorityFor(transfer)));
    final afterGuided = <GermanSessionResult>[
      ...history,
      _session(DateTime(2026, 10, 1), <GermanTaskResult>[
        _result(
          id: 'p-guided-clean',
          competency: GermanCompetencyId.directSpeechPunctuation,
          correct: true,
        ),
      ]),
    ];
    final second = GermanMistakeFocusAnalyzer.analyze(
      history: afterGuided,
      now: DateTime(2026, 10, 2),
    );
    expect(
      second.priorityFor(transfer),
      greaterThan(second.priorityFor(guided)),
    );
  });

  test('word-order and word-building remediation transfer into production', () {
    for (final scenario
        in <
          ({
            GermanMistakeKind kind,
            GermanCompetencyId source,
            GermanCompetencyId guided,
          })
        >[
          (
            kind: GermanMistakeKind.wordOrder,
            source: GermanCompetencyId.sentenceWordOrder,
            guided: GermanCompetencyId.sentenceConnections,
          ),
          (
            kind: GermanMistakeKind.wordBuilding,
            source: GermanCompetencyId.wordBuilding,
            guided: GermanCompetencyId.spellingStrategies,
          ),
        ]) {
      final history = <GermanSessionResult>[
        _session(DateTime(2026, 9, 29), <GermanTaskResult>[
          _result(
            id: 'a-${scenario.kind.name}',
            competency: scenario.source,
            mistake: scenario.kind,
          ),
        ]),
        _session(DateTime(2026, 9, 30), <GermanTaskResult>[
          _result(
            id: 'b-${scenario.kind.name}',
            competency: scenario.source,
            mistake: scenario.kind,
          ),
        ]),
        _session(DateTime(2026, 10, 1), <GermanTaskResult>[
          _result(
            id: 'guided-${scenario.kind.name}',
            competency: scenario.guided,
            correct: true,
          ),
        ]),
      ];
      const transfer = GermanTask(
        id: 'productive-transfer',
        competencyId: GermanCompetencyId.sentenceWriting,
        recommendedFromGrade: GradeLevel.third,
        instruction: 'Schreibe.',
        prompt: 'Satz',
        interaction: GermanTaskInteraction.typedText,
        acceptedAnswers: <String>['Ein Satz.'],
      );
      final focus = GermanMistakeFocusAnalyzer.analyze(
        history: history,
        now: DateTime(2026, 10, 2),
      );
      expect(focus.patterns.single.needsIndependentConfirmation, isTrue);
      expect(focus.priorityFor(transfer), greaterThan(0));
    }
  });

  test('listening remediation never leaves auditory tasks', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 29), <GermanTaskResult>[
        _result(
          id: 'g1-listen-cat',
          competency: GermanCompetencyId.listeningComprehension,
          mistake: GermanMistakeKind.listening,
        ),
      ]),
      _session(DateTime(2026, 9, 30), <GermanTaskResult>[
        _result(
          id: 'g1-listen-dog',
          competency: GermanCompetencyId.listeningComprehension,
          mistake: GermanMistakeKind.listening,
        ),
      ]),
    ];
    final auditory=GermanTaskCatalog.byId('g1-listen-red-pencil')!;
    const visual = GermanTask(
      id: 'listen-visual',
      competencyId: GermanCompetencyId.listeningComprehension,
      recommendedFromGrade: GradeLevel.first,
      instruction: 'Lies.',
      prompt: 'Text',
      interaction: GermanTaskInteraction.singleChoice,
      acceptedAnswers: <String>['A'],
      choices: <String>['A', 'B'],
    );
    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 1),
    );
    expect(focus.priorityFor(auditory), greaterThan(focus.priorityFor(visual)));
    expect(focus.isGuidedPriority(auditory), isTrue);
    expect(focus.isGuidedPriority(visual), isFalse);
  });

  test('assisted related success does not advance remediation stage', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 29), <GermanTaskResult>[
        _result(
          id: 'assist-a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
      _session(DateTime(2026, 9, 30), <GermanTaskResult>[
        _result(
          id: 'assist-b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
        ),
      ]),
      _session(DateTime(2026, 10, 1), <GermanTaskResult>[
        _result(
          id: 'assist-guided',
          competency: GermanCompetencyId.nounArticle,
          correct: true,
          usedReadAloud: true,
        ),
      ]),
    ];
    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(focus.patterns.single.guidedEvidenceCount, 0);
    expect(focus.patterns.single.needsGuidedPractice, isTrue);
  });

  test('two clean follow-up results resolve an active mistake focus', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 28, 10), <GermanTaskResult>[
        _result(
          id: 'a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
      ]),
      _session(DateTime(2026, 9, 29, 10), <GermanTaskResult>[
        _result(
          id: 'b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
      ]),
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'clean-1',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
      ]),
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'clean-2',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
      ]),
    ];

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(focus.isEmpty, isTrue);
  });

  test('immediate clean retries do not prematurely resolve a pattern', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'mistake-a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
        _result(
          id: 'mistake-b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
      ]),
      _session(DateTime(2026, 10, 1, 10, 5), <GermanTaskResult>[
        _result(
          id: 'clean-a',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
        _result(
          id: 'clean-b',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
      ]),
    ];

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(focus.patterns, hasLength(1));
  });

  test('repeating one memorised task is not enough to resolve a pattern', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 29, 10), <GermanTaskResult>[
        _result(
          id: 'mistake-a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
      ]),
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'mistake-b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
      ]),
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'same-clean-task',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
      ]),
      _session(DateTime(2026, 10, 2, 10), <GermanTaskResult>[
        _result(
          id: 'same-clean-task',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
      ]),
    ];

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 3),
    );
    expect(focus.patterns, hasLength(1));
  });

  test('mistakes outside the recent window no longer steer practice', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 8, 1, 10), <GermanTaskResult>[
        _result(
          id: 'old-a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.punctuation,
        ),
      ]),
      _session(DateTime(2026, 8, 2, 10), <GermanTaskResult>[
        _result(
          id: 'old-b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.punctuation,
        ),
      ]),
    ];

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(focus.isEmpty, isTrue);
  });

  test('spelling mistakes also prioritize spelling-strategy practice', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'spell-a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
      ]),
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'spell-b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.spelling,
        ),
      ]),
    ];

    const strategyTask = GermanTask(
      id: 'focus-spelling-strategy',
      competencyId: GermanCompetencyId.spellingStrategies,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Prüfe.',
      prompt: 'Wort',
      interaction: GermanTaskInteraction.wordBuilder,
      acceptedAnswers: <String>['Wort'],
      choices: <String>['Wo', 'rt'],
    );
    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(focus.priorityFor(strategyTask), greaterThan(0));
  });

  test('selection mistakes prefer token-selection practice in same skill', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'select-a',
          competency: GermanCompetencyId.readingInference,
          mistake: GermanMistakeKind.selectionMissing,
        ),
      ], grade: GradeLevel.fourth),
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'select-b',
          competency: GermanCompetencyId.readingInference,
          mistake: GermanMistakeKind.selectionMissing,
        ),
      ], grade: GradeLevel.fourth),
    ];
    const tokenTask = GermanTask(
      id: 'focus-token',
      competencyId: GermanCompetencyId.readingInference,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Markiere.',
      prompt: 'Text',
      interaction: GermanTaskInteraction.tokenSelection,
      acceptedAnswers: <String>['A'],
      choices: <String>['A', 'B'],
    );
    const choiceTask = GermanTask(
      id: 'focus-choice',
      competencyId: GermanCompetencyId.readingInference,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Wähle.',
      prompt: 'Text',
      interaction: GermanTaskInteraction.singleChoice,
      acceptedAnswers: <String>['A'],
      choices: <String>['A', 'B'],
    );

    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: history,
      now: DateTime(2026, 10, 2),
    );
    expect(
      focus.priorityFor(tokenTask),
      greaterThan(focus.priorityFor(choiceTask)),
    );
  });

  test('daily round adds bounded focus for a recurring mistake pattern', () {
    final history = <GermanSessionResult>[
      _session(DateTime(2026, 9, 27, 10), <GermanTaskResult>[
        _result(
          id: 'clean-a',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
        _result(
          id: 'clean-b',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
      ]),
      _session(DateTime(2026, 9, 28, 10), <GermanTaskResult>[
        _result(
          id: 'clean-c',
          competency: GermanCompetencyId.sentenceWriting,
          correct: true,
        ),
      ]),
      _session(DateTime(2026, 9, 30, 10), <GermanTaskResult>[
        _result(
          id: 'mistake-a',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
          usedReadAloud: true,
        ),
      ]),
      _session(DateTime(2026, 10, 1, 10), <GermanTaskResult>[
        _result(
          id: 'mistake-b',
          competency: GermanCompetencyId.sentenceWriting,
          mistake: GermanMistakeKind.capitalization,
          usedReadAloud: true,
        ),
      ]),
    ];

    final round = GermanPracticePlanner.buildDailyRound(
      gradeLevel: GradeLevel.third,
      history: history,
      now: DateTime(2026, 10, 2),
    );
    final writingTasks = round.where(
      (task) =>
          GermanCompetencyCatalog.definition(task.competencyId).domain ==
          GermanLearningDomain.writing,
    );

    expect(round, hasLength(12));
    expect(writingTasks, hasLength(3));
    expect(
      writingTasks.where(
        (task) => task.competencyId == GermanCompetencyId.sentenceWriting,
      ),
      isNotEmpty,
    );
  });
}
