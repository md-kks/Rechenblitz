import 'german_competency.dart';
import 'german_task.dart';

/// Isolated goal: clarify the actual sequence with time markers. Mixed tasks
/// that also require pronoun changes are not treated as this narrow goal.
class GermanSequenceRevisionEvidence {
  const GermanSequenceRevisionEvidence._();
  static const taskIds=<String>{
    'g4-revision-order','g4-revision-logical-order',
    'g4-revision-sequence-write','g4-revision-bag-sequence',
    'g4-revision-time-lamp',
    'g4-revision-time-photo',
    'g4-revision-time-coins-write',
    'g4-revision-time-paint-write',
    'g4-revision-time-snack-write',
  };
  static bool appliesTo(GermanTask task) => task.competencyId==GermanCompetencyId.textRevision &&
      !task.requiresSpeech && taskIds.contains(task.id) &&
      (task.interaction==GermanTaskInteraction.singleChoice || task.interaction==GermanTaskInteraction.typedText);
  static String key(GermanTask task) => const ['g4-revision-order','g4-revision-sequence-write'].contains(task.id)
      ? 'pair:shoe-laces' : 'source:${task.prompt}';
}
