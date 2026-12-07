import 'micro_competency.dart';
import 'training.dart';

/// Descriptive error-follow-up telemetry only. Not a mastery, confidence,
/// or attention diagnosis. Different tasks can require different response times.
class MicroErrorRecoverySummary {
  const MicroErrorRecoverySummary({
    required this.transitions,
    required this.nextCorrect,
    required this.nextSlower,
  });

  final int transitions;
  final int nextCorrect;
  final int nextSlower;

  static MicroErrorRecoverySummary analyze({
    required Iterable<MicroCompetencyObservation> observations,
    required MicroCompetencyId competency,
    required GradeLevel gradeLevel,
    required NumberRangeLevel numberRange,
  }) {
    final ordered =
        observations
            .where(
              (entry) =>
                  entry.id == competency &&
                  entry.gradeLevel == gradeLevel &&
                  entry.numberRange == numberRange,
            )
            .toList()
          ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));

    bool eligible(MicroCompetencyObservation item) =>
        !item.usedHelp &&
        item.helpLevel == 0 &&
        item.responseMs != null &&
        item.responseMs! > 0 &&
        (item.source == MicroEvidenceSource.practice ||
            item.source == MicroEvidenceSource.review ||
            item.source == MicroEvidenceSource.transfer);

    var transitions = 0;
    var correct = 0;
    var slower = 0;
    for (var index = 0; index + 1 < ordered.length; index++) {
      final failed = ordered[index];
      final next = ordered[index + 1];
      if (failed.correct || !eligible(failed) || !eligible(next)) continue;
      if (failed.mode != next.mode || failed.taskKey == next.taskKey) {
        continue;
      }
      final elapsed = next.occurredAt.difference(failed.occurredAt);
      if (elapsed <= Duration.zero || elapsed > const Duration(minutes: 30)) {
        continue;
      }
      transitions++;
      if (next.correct) correct++;
      if (next.responseMs! > failed.responseMs!) slower++;
    }
    return MicroErrorRecoverySummary(
      transitions: transitions,
      nextCorrect: correct,
      nextSlower: slower,
    );
  }
}
