import 'german_competency.dart';
import 'german_task.dart';

/// Only three authored choice/write pairs expose the same pair of ideas.
/// A supplied conjunction in a writing task tests applying the connection,
/// not independently selecting the conjunction.
class GermanSentenceConnectionEvidence {
  const GermanSentenceConnectionEvidence._();
  static const pairedSources = <String,String>{
    'g4-connect-rain':'rain-umbrella',
    'g4-connect-rain-write':'rain-umbrella',
    'g4-connect-sick':'ben-sick',
    'g4-connect-sick-write':'ben-sick',
    'g4-connect-contrast':'rain-play',
    'g4-connect-contrast-write':'rain-play',
  };
  static bool appliesTo(GermanTask task) =>
      task.competencyId == GermanCompetencyId.sentenceConnections && !task.requiresSpeech &&
      (task.interaction == GermanTaskInteraction.singleChoice ||
       task.interaction == GermanTaskInteraction.typedText);
  static String key(GermanTask task) => pairedSources[task.id] == null
      ? 'source:${task.prompt}' : 'pair:${pairedSources[task.id]}';
  static bool isGuided(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.singleChoice;
  static bool isProductive(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.typedText;
}
