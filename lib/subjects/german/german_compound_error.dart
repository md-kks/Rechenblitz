import 'german_competency.dart';
import 'german_task.dart';

/// Observed properties of one submitted compound, not a persistent diagnosis.
/// The existing wordBuilding mistake category still drives adaptive practice.
enum GermanCompoundError { incomplete, order, otherParts }

class GermanCompoundAnalysis {
  const GermanCompoundAnalysis._();

  static bool appliesTo(GermanTask task) =>
      task.competencyId == GermanCompetencyId.compoundWords &&
      task.interaction == GermanTaskInteraction.wordBuilder;

  static GermanCompoundError? classify(
    GermanTask task,
    List<String> submitted,
  ) {
    if (!appliesTo(task)) return null;
    return classifyParts(task, submitted);
  }

  static List<String>? uniqueParts(GermanTask task) {
    if (task.acceptedAnswers.length != 1 || task.choices.length > 8) return null;
    // Only classify against a unique authored segmentation. Different
    // valid segmentations or unknown pieces are not guessed.
    final target = task.acceptedAnswers.single;
    final decompositions = <List<String>>[];
    void search(String suffix, List<String> remaining, List<String> prefix) {
      if (decompositions.length > 1) return;
      if (suffix.isEmpty) {
        decompositions.add(prefix);
        return;
      }
      for (var index = 0; index < remaining.length; index++) {
        final part = remaining[index];
        if (part.isEmpty || !suffix.startsWith(part)) continue;
        search(
          suffix.substring(part.length),
          <String>[...remaining]..removeAt(index),
          <String>[...prefix, part],
        );
      }
    }

    search(target, task.choices, const <String>[]);
    return decompositions.length == 1 ? decompositions.single : null;
  }

  static GermanCompoundError? classifyParts(GermanTask task, List<String> submitted) {
    if (submitted.isEmpty || task.accepts(submitted.join())) return null;
    final expected = uniqueParts(task);
    if (expected == null) return null;
    final remaining = <String>[...expected];
    for (final part in submitted) {
      if (!remaining.remove(part)) return GermanCompoundError.otherParts;
    }
    var cursor = 0;
    for (final part in expected) {
      if (cursor < submitted.length && submitted[cursor] == part) cursor++;
    }
    if (cursor == submitted.length && remaining.isNotEmpty) {
      return GermanCompoundError.incomplete;
    }
    return GermanCompoundError.order;
  }
}
