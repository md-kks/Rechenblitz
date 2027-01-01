import 'german_competency.dart';
import 'german_history_scope.dart';
import 'german_session.dart';

enum GermanCompetencyState { newSkill, learning, secure }

enum GermanPracticeAttention { needsPractice, reviewDue, none }

// This describes the quality of observed evidence, not the child's confidence.
enum GermanEvidenceConfidenceLevel {
  insufficient,
  building,
  current,
  reconfirmationNeeded,
  reviewDue,
}

extension GermanEvidenceConfidenceLabel on GermanEvidenceConfidenceLevel {
  String get label => switch (this) {
    GermanEvidenceConfidenceLevel.insufficient =>
      'Noch keine selbstständigen Belege',
    GermanEvidenceConfidenceLevel.building => 'Sicherheit wird noch geprüft',
    GermanEvidenceConfidenceLevel.current =>
      'Durch zeitliche Abstände bestätigt',
    GermanEvidenceConfidenceLevel.reconfirmationNeeded =>
      'Erneute Bestätigung nötig',
    GermanEvidenceConfidenceLevel.reviewDue => 'Wiederholung ist fällig',
  };
}

class GermanCompetencyProgress {
  const GermanCompetencyProgress({
    required this.competencyId,
    required this.attempts,
    required this.independentAttempts,
    required this.correctFirstTry,
    required this.incorrectAttempts,
    required this.averageResponseMs,
    required this.distinctTaskCount,
    required this.sessionCount,
    required this.recentAttempts,
    required this.recentCorrectFirstTry,
    required this.recentDistinctFailedTaskCount,
    this.spacedIndependentSuccessDays = 0,
    this.longTermIndependentEvidence = false,
    this.latestIndependentCorrect = true,
    this.lastPracticedAt,
  });

  final GermanCompetencyId competencyId;
  final int attempts;
  final int independentAttempts;
  final int correctFirstTry;
  final int incorrectAttempts;
  final double averageResponseMs;
  final int distinctTaskCount;
  final int sessionCount;
  final int recentAttempts;
  final int recentCorrectFirstTry;
  final int recentDistinctFailedTaskCount;
  // Only independently correct first attempts, on meaningfully separated days.
  final int spacedIndependentSuccessDays;
  final bool longTermIndependentEvidence;
  final bool latestIndependentCorrect;
  final DateTime? lastPracticedAt;

  double get accuracy =>
      independentAttempts == 0 ? 0 : correctFirstTry / independentAttempts;
  double get recentAccuracy =>
      recentAttempts == 0 ? 0 : recentCorrectFirstTry / recentAttempts;

  int get assistedAttempts => attempts - independentAttempts;

  bool get needsMoreIndependentEvidence =>
      state == GermanCompetencyState.learning &&
      assistedAttempts > 0 &&
      (independentAttempts < 3 || distinctTaskCount < 3 || sessionCount < 2);

  GermanCompetencyState get state {
    if (attempts == 0) return GermanCompetencyState.newSkill;
    if (independentAttempts >= 3 &&
        distinctTaskCount >= 3 &&
        sessionCount >= 2 &&
        accuracy >= 0.8 &&
        recentAccuracy >= 0.75) {
      return GermanCompetencyState.secure;
    }
    return GermanCompetencyState.learning;
  }

  // Conservative, transparent spacing: never upgrade the interval through
  // repeated tasks in one session, assisted reading, or response speed alone.
  Duration get recommendedReviewInterval {
    if (!latestIndependentCorrect) return const Duration(days: 1);
    if (longTermIndependentEvidence) return const Duration(days: 14);
    if (spacedIndependentSuccessDays >= 2) return const Duration(days: 7);
    return const Duration(days: 2);
  }

  bool needsReview({DateTime? now, Duration? interval}) {
    final last = lastPracticedAt;
    if (state != GermanCompetencyState.secure || last == null) return false;
    final reference = now ?? DateTime.now();
    return reference.difference(last) >=
        (interval ?? recommendedReviewInterval);
  }

  GermanEvidenceConfidenceLevel evidenceConfidence({DateTime? now}) {
    if (independentAttempts == 0) {
      return GermanEvidenceConfidenceLevel.insufficient;
    }
    if (!latestIndependentCorrect) {
      return GermanEvidenceConfidenceLevel.reconfirmationNeeded;
    }
    if (state != GermanCompetencyState.secure ||
        spacedIndependentSuccessDays < 2) {
      return GermanEvidenceConfidenceLevel.building;
    }
    if (needsReview(now: now)) {
      return GermanEvidenceConfidenceLevel.reviewDue;
    }
    return GermanEvidenceConfidenceLevel.current;
  }

  GermanPracticeAttention attention({DateTime? now}) {
    // One independent miss is evidence that the skill is still developing,
    // but not enough to label it a proven weakness. Escalate only after
    // repeated independent evidence shows a real pattern.
    if (state == GermanCompetencyState.learning &&
        independentAttempts >= 2 &&
        recentAttempts - recentCorrectFirstTry >= 2 &&
        recentDistinctFailedTaskCount >= 2 &&
        recentAccuracy < 0.8) {
      return GermanPracticeAttention.needsPractice;
    }
    if (needsReview(now: now)) return GermanPracticeAttention.reviewDue;
    return GermanPracticeAttention.none;
  }

  String get shortLabel => switch (state) {
    GermanCompetencyState.newSkill => 'Neu',
    GermanCompetencyState.learning => 'Im Aufbau',
    GermanCompetencyState.secure => 'Sicher',
  };
}

class GermanProgressAnalyzer {
  const GermanProgressAnalyzer._();

  static GermanCompetencyProgress forCompetency(
    GermanCompetencyId competencyId,
    Iterable<GermanSessionResult> history,
  ) => forCompetencyInUniqueHistory(
    competencyId,
    GermanHistoryScope.unique(history),
  );

  static GermanCompetencyProgress forCompetencyInUniqueHistory(
    GermanCompetencyId competencyId,
    List<GermanSessionResult> sessions,
  ) {
    final matching = <({GermanTaskResult result, DateTime finishedAt})>[];
    // The session completion time alone does not order attempts within a
    // round. Preserve recorded task order, newest first, with stable session
    // ties so the recent-five window and spacing do not depend on input order.
    for (final session in GermanHistoryScope.chronological(sessions).reversed) {
      for (final result in session.taskResults.reversed) {
        if (result.competencyId == competencyId) {
          matching.add((result: result, finishedAt: session.finishedAt));
        }
      }
    }

    if (matching.isEmpty) {
      return GermanCompetencyProgress(
        competencyId: competencyId,
        attempts: 0,
        independentAttempts: 0,
        correctFirstTry: 0,
        incorrectAttempts: 0,
        averageResponseMs: 0,
        distinctTaskCount: 0,
        sessionCount: 0,
        recentAttempts: 0,
        recentCorrectFirstTry: 0,
        recentDistinctFailedTaskCount: 0,
      );
    }

    final independent = matching
        .where((entry) => !entry.result.usedReadAloud)
        .toList(growable: false);
    final recent = independent.take(5).toList(growable: false);
    // Count successful independent retrievals separated by at least two
    // calendar days; a failure breaks the streak and requires reconfirmation.
    final spacedDays = <DateTime>[];
    for (final entry in independent) {
      if (!entry.result.correctFirstTry || entry.result.incorrectAttempts > 0) {
        break;
      }
      final at = entry.finishedAt;
      final day = DateTime.utc(at.year, at.month, at.day);
      if (spacedDays.isEmpty || spacedDays.last.difference(day).inDays >= 2) {
        spacedDays.add(day);
      }
    }
    final longTermEvidence =
        spacedDays.length >= 3 &&
        spacedDays.first.difference(spacedDays.last).inDays >= 7;
    final correct = independent
        .where((entry) => entry.result.correctFirstTry)
        .length;
    final recentCorrect = recent
        .where((entry) => entry.result.correctFirstTry)
        .length;
    final recentDistinctFailedTaskCount = recent
        .where(
          (entry) =>
              !entry.result.correctFirstTry ||
              entry.result.incorrectAttempts > 0,
        )
        .map((entry) => entry.result.taskId)
        .toSet()
        .length;
    final distinctTaskCount = independent
        .map((entry) => entry.result.taskId)
        .toSet()
        .length;
    var sessionCount = 0;
    for (final session in sessions) {
      if (session.taskResults.any(
        (result) =>
            result.competencyId == competencyId && !result.usedReadAloud,
      )) {
        sessionCount += 1;
      }
    }
    // Keep assisted attempts in the history, but do not turn mistakes made
    // with reading support into independent evidence of a weak competency.
    final incorrect = independent.fold<int>(
      0,
      (sum, entry) => sum + entry.result.incorrectAttempts,
    );
    final responseTotal = matching.fold<int>(
      0,
      (sum, entry) => sum + entry.result.responseMs,
    );
    final recencyEvidence = independent.isEmpty ? matching : independent;
    final lastPracticedAt = recencyEvidence
        .map((entry) => entry.finishedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    return GermanCompetencyProgress(
      competencyId: competencyId,
      attempts: matching.length,
      independentAttempts: independent.length,
      correctFirstTry: correct,
      incorrectAttempts: incorrect,
      averageResponseMs: responseTotal / matching.length,
      distinctTaskCount: distinctTaskCount,
      sessionCount: sessionCount,
      recentAttempts: recent.length,
      recentCorrectFirstTry: recentCorrect,
      recentDistinctFailedTaskCount: recentDistinctFailedTaskCount,
      spacedIndependentSuccessDays: spacedDays.length,
      longTermIndependentEvidence: longTermEvidence,
      latestIndependentCorrect:
          independent.isEmpty ||
          (independent.first.result.correctFirstTry &&
              independent.first.result.incorrectAttempts == 0),
      lastPracticedAt: lastPracticedAt,
    );
  }
}
