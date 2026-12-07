import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/grade_level.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_foundation_diagnostics.dart';
import 'package:rechenblitz/subjects/german/german_mistake_focus.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_progress.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';

GermanSessionResult resultAt(
  DateTime at,
  String taskId, {
  GermanCompetencyId skill = GermanCompetencyId.wordRecognition,
  bool correct = true,
  bool readAloud = false,
  GermanMistakeKind? mistake,
}) => GermanSessionResult(
  gradeLevel: GradeLevel.second,
  startedAt: at.subtract(const Duration(minutes: 2)),
  finishedAt: at,
  taskResults: <GermanTaskResult>[
    GermanTaskResult(
      taskId: taskId,
      competencyId: skill,
      correctFirstTry: correct,
      incorrectAttempts: correct ? 0 : 1,
      responseMs: 1800,
      usedReadAloud: readAloud,
      firstMistakeKind: mistake,
    ),
  ],
);

GermanCompetencyProgress progress(List<GermanSessionResult> sessions) =>
    GermanProgressAnalyzer.forCompetency(
      GermanCompetencyId.wordRecognition,
      sessions,
    );

void main() {
  test('many immediate successes do not imply long-term retention', () {
    final sessions = [
      for (var i = 0; i < 3; i++)
        resultAt(DateTime(2026, 12, 1, 10 + i), 'immediate-$i'),
    ];
    final p = progress(sessions);
    expect(p.state, GermanCompetencyState.secure);
    expect(p.spacedIndependentSuccessDays, 1);
    expect(p.recommendedReviewInterval, const Duration(days: 2));
    expect(
      p.evidenceConfidence(now: DateTime(2026, 12, 2)),
      GermanEvidenceConfidenceLevel.building,
    );
    expect(p.needsReview(now: DateTime(2026, 12, 3, 11)), isFalse);
    expect(p.needsReview(now: DateTime(2026, 12, 3, 13)), isTrue);
  });

  test('spaced independent retrieval gradually extends review interval', () {
    final twoDays = progress([
      resultAt(DateTime(2026, 12, 1, 12), 'first'),
      resultAt(DateTime(2026, 12, 4, 12), 'second'),
      resultAt(DateTime(2026, 12, 4, 13), 'third'),
    ]);
    expect(twoDays.spacedIndependentSuccessDays, 2);
    expect(twoDays.recommendedReviewInterval, const Duration(days: 7));
    expect(
      twoDays.evidenceConfidence(now: DateTime(2026, 12, 5)),
      GermanEvidenceConfidenceLevel.current,
    );
    expect(twoDays.needsReview(now: DateTime(2026, 12, 10)), isFalse);
    expect(twoDays.needsReview(now: DateTime(2026, 12, 11, 13)), isTrue);

    final longTerm = progress([
      resultAt(DateTime(2026, 11, 1, 12), 'first'),
      resultAt(DateTime(2026, 11, 5, 12), 'second'),
      resultAt(DateTime(2026, 11, 10, 12), 'third'),
    ]);
    expect(longTerm.longTermIndependentEvidence, isTrue);
    expect(longTerm.recommendedReviewInterval, const Duration(days: 14));
  });

  test('independent setback demands reconfirmation, not silent mastery', () {
    final sessions = [
      for (var i = 0; i < 5; i++)
        resultAt(DateTime(2026, 11, 1 + i * 2, 12), 'good-$i'),
      resultAt(DateTime(2026, 11, 11, 12), 'miss', correct: false),
    ];
    final p = progress(sessions);
    expect(p.state, GermanCompetencyState.secure);
    expect(p.latestIndependentCorrect, isFalse);
    expect(p.recommendedReviewInterval, const Duration(days: 1));
    expect(
      p.evidenceConfidence(now: DateTime(2026, 11, 11, 15)),
      GermanEvidenceConfidenceLevel.reconfirmationNeeded,
    );
    expect(p.needsReview(now: DateTime(2026, 11, 12, 12)), isTrue);
  });

  test('reading aloud does not extend independent spacing evidence', () {
    final sessions = [
      resultAt(DateTime(2026, 12, 1, 12), 'a'),
      resultAt(DateTime(2026, 12, 1, 13), 'b'),
      resultAt(DateTime(2026, 12, 1, 14), 'c'),
      resultAt(DateTime(2026, 12, 8, 12), 'read', readAloud: true),
    ];
    final p = progress(sessions);
    expect(p.independentAttempts, 3);
    expect(p.spacedIndependentSuccessDays, 1);
    expect(p.lastPracticedAt, DateTime(2026, 12, 1, 14));
  });

  test(
    'assisted reading mistakes never create an independent error pattern',
    () {
      final sessions = [
        resultAt(
          DateTime(2026, 12, 1),
          'read-a',
          correct: false,
          readAloud: true,
          mistake: GermanMistakeKind.wordRecognition,
        ),
        resultAt(
          DateTime(2026, 12, 2),
          'read-b',
          correct: false,
          readAloud: true,
          mistake: GermanMistakeKind.wordRecognition,
        ),
      ];
      expect(
        GermanMistakeFocusAnalyzer.analyze(
          history: sessions,
          now: DateTime(2026, 12, 3),
        ).isEmpty,
        isTrue,
      );
    },
  );

  test('only mistake-relevant prerequisites are suggested', () {
    expect(
      GermanFoundationDiagnostics.relevant(
        GermanMistakeKind.wordRecognition,
        GermanCompetencyId.letterSoundMatch,
      ),
      isTrue,
    );
    expect(
      GermanFoundationDiagnostics.relevant(
        GermanMistakeKind.capitalization,
        GermanCompetencyId.sentenceWordOrder,
      ),
      isFalse,
    );
    final task = GermanTaskCatalog.forCompetency(
      GermanCompetencyId.wordRecognition,
    ).first;
    expect(
      GermanSupportCatalog.foundationalHintForTask(
        task,
        mistakeKind: GermanMistakeKind.wordRecognition,
      ),
      contains('Laute und Buchstaben'),
    );
    expect(
      GermanSupportCatalog.foundationalHintForTask(
        task,
        mistakeKind: GermanMistakeKind.capitalization,
      ),
      isNull,
    );
  });

  test('two failures of the same German task rotate to a fresh example', () {
    final pool =
        GermanTaskCatalog.forCompetency(
          GermanCompetencyId.sentenceWriting,
        ).where(
          (task) => task.recommendedFromGrade.index <= GradeLevel.third.index,
        );
    final repeatedId = pool.first.id;
    final sessions = [
      resultAt(
        DateTime(2026, 12, 1, 10),
        repeatedId,
        skill: GermanCompetencyId.sentenceWriting,
        correct: false,
        mistake: GermanMistakeKind.capitalization,
      ),
      resultAt(
        DateTime(2026, 12, 2, 10),
        repeatedId,
        skill: GermanCompetencyId.sentenceWriting,
        correct: false,
        mistake: GermanMistakeKind.capitalization,
      ),
    ];
    final round = GermanPracticePlanner.buildCompetencyRound(
      gradeLevel: GradeLevel.third,
      competencyId: GermanCompetencyId.sentenceWriting,
      history: sessions,
      taskCount: 1,
      now: DateTime(2026, 12, 3),
    );
    expect(round, hasLength(1));
    expect(round.single.id, isNot(repeatedId));
  });

  test(
    'repeated independent decoding errors prioritize a foundation check',
    () {
      final sessions = [
        resultAt(
          DateTime(2026, 12, 1),
          'word-a',
          correct: false,
          mistake: GermanMistakeKind.wordRecognition,
        ),
        resultAt(
          DateTime(2026, 12, 2),
          'word-b',
          correct: false,
          mistake: GermanMistakeKind.wordRecognition,
        ),
      ];
      final round = GermanPracticePlanner.buildDailyRound(
        gradeLevel: GradeLevel.second,
        history: sessions,
        taskCount: 6,
        now: DateTime(2026, 12, 3),
      );
      expect(round.first.competencyId, GermanCompetencyId.letterSoundMatch);
    },
  );
}
