import 'german_task.dart';
import 'german_precision_revision_evidence.dart';
import 'german_repetition_revision_evidence.dart';
import 'german_sequence_revision_evidence.dart';

/// Derived from a known authored task, never persisted as a latent diagnosis.
enum GermanRevisionEvidenceGoal { precision, repetition, sequence }

class GermanRevisionEvidence {
  const GermanRevisionEvidence._();
  static GermanRevisionEvidenceGoal? goalFor(GermanTask task) {
    if (GermanPrecisionRevisionEvidence.appliesTo(task)) return GermanRevisionEvidenceGoal.precision;
    if (GermanRepetitionRevisionEvidence.appliesTo(task)) return GermanRevisionEvidenceGoal.repetition;
    if (GermanSequenceRevisionEvidence.appliesTo(task)) return GermanRevisionEvidenceGoal.sequence;
    return null;
  }
  static bool appliesTo(GermanRevisionEvidenceGoal? goal,GermanTask task) => goal!=null && goalFor(task)==goal;
  static bool isGuided(GermanRevisionEvidenceGoal? goal,GermanTask task) => appliesTo(goal,task) && task.interaction==GermanTaskInteraction.singleChoice;
  static bool isProductive(GermanRevisionEvidenceGoal? goal,GermanTask task) => appliesTo(goal,task) && task.interaction==GermanTaskInteraction.typedText;
  static String key(GermanRevisionEvidenceGoal? goal,GermanTask task) => switch(goal) {
    GermanRevisionEvidenceGoal.repetition => GermanRepetitionRevisionEvidence.key(task),
    GermanRevisionEvidenceGoal.sequence => GermanSequenceRevisionEvidence.key(task),
    _ => GermanPrecisionRevisionEvidence.key(task),
  };
}
