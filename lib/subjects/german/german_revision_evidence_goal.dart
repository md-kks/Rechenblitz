import 'german_task.dart';
import 'german_precision_revision_evidence.dart';
import 'german_repetition_revision_evidence.dart';

/// Derived from a known authored task, never persisted as a latent diagnosis.
enum GermanRevisionEvidenceGoal { precision, repetition }

class GermanRevisionEvidence {
  const GermanRevisionEvidence._();
  static GermanRevisionEvidenceGoal? goalFor(GermanTask task) {
    if (GermanPrecisionRevisionEvidence.appliesTo(task)) return GermanRevisionEvidenceGoal.precision;
    if (GermanRepetitionRevisionEvidence.appliesTo(task)) return GermanRevisionEvidenceGoal.repetition;
    return null;
  }
  static bool appliesTo(GermanRevisionEvidenceGoal? goal,GermanTask task) => goal!=null && goalFor(task)==goal;
  static bool isGuided(GermanRevisionEvidenceGoal? goal,GermanTask task) => appliesTo(goal,task) && task.interaction==GermanTaskInteraction.singleChoice;
  static bool isProductive(GermanRevisionEvidenceGoal? goal,GermanTask task) => appliesTo(goal,task) && task.interaction==GermanTaskInteraction.typedText;
  static String key(GermanRevisionEvidenceGoal? goal,GermanTask task) => goal==GermanRevisionEvidenceGoal.repetition
      ? GermanRepetitionRevisionEvidence.key(task) : GermanPrecisionRevisionEvidence.key(task);
}
