import 'german_competency.dart';
import 'german_task.dart';

enum GermanSequenceError { beginning, laterDependency }

class GermanSequenceWorkbook {
  const GermanSequenceWorkbook._();

  static List<List<String>> acceptedSteps(GermanTask task) {
    final results = <List<String>>[];
    for (final answer in task.acceptedAnswers) {
      final pieces = answer.split('. ');
      final steps = [
        for (var index = 0; index < pieces.length; index++)
          index == pieces.length - 1 ? pieces[index] : '${pieces[index]}.',
      ];
      if (steps.length != task.choices.length ||
          steps.toSet().length != steps.length ||
          !steps.every(task.choices.contains) ||
          steps.join(' ') != answer) return const [];
      results.add(steps);
    }
    return results;
  }

  /// Only the authored written work-step lists, with exact sentence
  /// fragments and explicitly vetted complete valid permutations.
  static bool appliesTo(GermanTask task) =>
      task.competencyId == GermanCompetencyId.textSequence &&
      task.interaction == GermanTaskInteraction.wordOrder &&
      !task.requiresSpeech && task.accessiblePrompt == null &&
      (task.id.startsWith('g3-sequence-') || task.id.startsWith('g4-sequence-')) &&
      task.choices.length >= 3 &&
      task.choices.toSet().length == task.choices.length &&
      task.choices.every((step) => step.endsWith('.') && !step.substring(0, step.length - 1).contains('.')) &&
      acceptedSteps(task).isNotEmpty;

  static List<String> sourceSteps(GermanTask task) {
    final source = [...task.choices];
    if (!task.accepts(source.join(' '))) return source;
    // Keep an unsolved source list, even if a newly recognized alternative
    // happened to equal the authored display order.
    for (var shift = 1; shift < source.length; shift++) {
      final rotated = [...source.skip(shift), ...source.take(shift)];
      if (!task.accepts(rotated.join(' '))) return rotated;
    }
    final reversed = source.reversed.toList();
    return reversed;
  }

  static GermanSequenceError? classify(GermanTask task, List<String> submission) {
    if (!appliesTo(task) || submission.length != task.choices.length ||
        submission.toSet().length != submission.length ||
        !submission.every(task.choices.contains) || task.accepts(submission.join(' '))) return null;
    // Compare against *all* verified valid orders, not only the original.
    // The first unsupported prefix is evidence of a preparation/dependency
    // mismatch. Do not expose the particular step or correct sequence.
    final accepted = acceptedSteps(task);
    for (var index = 0; index < submission.length; index++) {
      final possible = accepted.any((steps) {
        for (var i = 0; i <= index; i++) {
          if (steps[i] != submission[i]) return false;
        }
        return true;
      });
      if (!possible) return index == 0 ? GermanSequenceError.beginning : GermanSequenceError.laterDependency;
    }
    return null;
  }
}
