import 'german_competency.dart';
import 'german_task.dart';

/// Authored goal, not an inferred latent error subtype: these seven tasks
/// specifically replace vague language with a more precise expression.
class GermanPrecisionRevisionEvidence {
  const GermanPrecisionRevisionEvidence._();
  static const taskIds = <String>{
    'g4-revision-precise', 'g4-revision-specific-verb',
    'g4-revision-precise-write', 'g4-revision-dog-ran',
    'g4-revision-whispered', 'g4-revision-huge-tent', 'g4-revision-exhausted',
  };
  static bool appliesTo(GermanTask task) =>
      task.competencyId == GermanCompetencyId.textRevision && !task.requiresSpeech &&
      taskIds.contains(task.id) &&
      (task.interaction == GermanTaskInteraction.singleChoice ||
       task.interaction == GermanTaskInteraction.typedText);
  static String key(GermanTask task) =>
      const ['g4-revision-precise','g4-revision-precise-write'].contains(task.id)
          ? 'pair:fox-meadow' : 'source:${task.prompt}';
  static bool isGuided(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.singleChoice;
  static bool isProductive(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.typedText;
}
