import 'german_competency.dart';
import 'german_compound_error.dart';
import 'german_task.dart';

/// The remaining short word/picture and related-word builders; no guessed
/// syllable boundaries, target slots, or inferred skill diagnosis.
class GermanBasicWordWorkbook {
  const GermanBasicWordWorkbook._();

  static bool appliesTo(GermanTask task) =>
      (task.competencyId == GermanCompetencyId.wordBuilding ||
          task.competencyId == GermanCompetencyId.wordFamilies) &&
      task.interaction == GermanTaskInteraction.wordBuilder &&
      task.choices.length == 3 &&
      task.choices.toSet().length == task.choices.length &&
      GermanCompoundAnalysis.uniqueParts(task) != null;

  static GermanCompoundError? classify(GermanTask task, List<String> parts) =>
      appliesTo(task) ? GermanCompoundAnalysis.classifyParts(task, parts) : null;
}
