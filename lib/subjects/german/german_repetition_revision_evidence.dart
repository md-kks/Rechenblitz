import 'german_competency.dart';
import 'german_task.dart';

/// Explicitly authored repetition/pronoun goals; mixed sequence/repetition
/// tasks are not treated as isolated evidence of pronoun revision.
class GermanRepetitionRevisionEvidence {
  const GermanRepetitionRevisionEvidence._();
  static const taskIds = <String>{
    'g4-revision-repetition','g4-revision-pronoun',
    'g4-revision-pronoun-write','g4-revision-jacket-pronouns','g4-revision-bird-pronoun',
    'g4-revision-repeat-gardener',
    'g4-revision-repeat-boat',
    'g4-revision-repeat-cat-write',
    'g4-revision-repeat-bicycle-write',
    'g4-revision-repeat-siblings-write',
  };
  static const pairedSources = <String,String>{
    'g4-revision-repetition':'dog-gate',
    'g4-revision-pronoun-write':'dog-gate',
    'g4-revision-pronoun':'mia-belongings',
    'g4-revision-jacket-pronouns':'mia-belongings',
  };
  static bool appliesTo(GermanTask task) =>
      task.competencyId == GermanCompetencyId.textRevision && !task.requiresSpeech &&
      taskIds.contains(task.id) &&
      (task.interaction == GermanTaskInteraction.singleChoice ||
       task.interaction == GermanTaskInteraction.typedText);
  static String key(GermanTask task) => pairedSources[task.id] == null
      ? 'source:${task.prompt}' : 'pair:${pairedSources[task.id]}';
  static bool isGuided(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.singleChoice;
  static bool isProductive(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.typedText;
}
