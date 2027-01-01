import 'german_competency.dart';
import 'german_task.dart';

/// Authored overlapping written sequences, conservatively grouped by the
/// shared central sequence rather than wording or choice format. Different
/// processes on a similar topic (bike cleaning or plant experiment) stay apart.
class GermanWrittenSequenceEvidence {
  const GermanWrittenSequenceEvidence._();
  static const pairedSources = <String,String>{
    'g3-sequence-bike': 'bike-prep',
    'g3-sequence-bike-order': 'bike-prep',
    'g3-sequence-cocoa': 'cocoa',
    'g3-sequence-cocoa-order': 'cocoa',
    'g3-sequence-salad': 'tomato-salad',
    'g3-sequence-salad-order': 'tomato-salad',
    'g3-sequence-plant': 'pot-plant',
    'g4-sequence-plant': 'pot-plant',
    'g3-sequence-plant-order': 'pot-plant',
    'g3-sequence-library': 'library-loan',
    'g4-sequence-library': 'library-loan',
    'g4-sequence-library-order': 'library-loan',
    'g3-sequence-poster-order': 'poster-preparation',
    'g4-sequence-poster-order': 'poster-preparation',
  };
  static bool appliesTo(GermanTask task) =>
      task.competencyId == GermanCompetencyId.textSequence && !task.requiresSpeech &&
      (task.interaction == GermanTaskInteraction.singleChoice ||
       task.interaction == GermanTaskInteraction.wordOrder);
  static String key(GermanTask task) => pairedSources[task.id] == null
      ? 'source:${task.prompt}' : 'group:${pairedSources[task.id]}';
  static bool isGuided(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.singleChoice;
  static bool isCompleteOrder(GermanTask task) => appliesTo(task) && task.interaction == GermanTaskInteraction.wordOrder;
}
