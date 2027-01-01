import 'german_competency.dart';
import 'german_task.dart';

/// Authored same-scenario relationships. Different wording does not make the
/// same clues or supplied conclusion independent transfer evidence. No fuzzy
/// similarity matching; unrelated stories keep their exact source identity.
class GermanReadingEvidenceSource {
  const GermanReadingEvidenceSource._();
  static const inferenceScenarios = <String,String>{
    'g3-inference-rain': 'rain',
    'g3-evidence-inference-rain': 'rain',
    'g3-inference-birthday': 'birthday',
    'g3-evidence-inference-birthday': 'birthday',
    'g3-inference-cold': 'cold',
    'g3-evidence-inference-cold': 'cold',
    'g3-inference-sleep': 'sleep',
    'g3-evidence-inference-sleep': 'sleep',
    'g4-inference-wet-dog': 'wet-dog',
    'g4-evidence-inference-wet-dog': 'wet-dog',
    'g4-inference-early-alarm': 'early-alarm',
    'g4-evidence-inference-early-sport': 'early-alarm',
  };

  static String key(GermanTask task) {
    final scenario = task.competencyId == GermanCompetencyId.readingInference
        ? inferenceScenarios[task.id] : null;
    return scenario == null
        ? '${task.competencyId.name}:source:${task.prompt}'
        : '${task.competencyId.name}:scenario:$scenario';
  }
}
