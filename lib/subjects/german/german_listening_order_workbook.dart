import 'german_competency.dart';
import 'german_listening_choice_workbook.dart';
import 'german_sequence_workbook.dart';
import 'german_task.dart';

/// Exact authored event/structure summaries for audio-only listening tasks.
class GermanListeningOrderWorkbook {
  const GermanListeningOrderWorkbook._();

  /// Shared audio request gate for both existing listening-workbook formats.
  static bool requiresPlayback(GermanTask task) =>
      appliesTo(task) || task.usesListeningMarkingWorkbook ||
      GermanListeningChoiceWorkbook.appliesTo(task);

  static bool appliesTo(GermanTask task) {
    if (task.interaction != GermanTaskInteraction.wordOrder ||
        (task.competencyId != GermanCompetencyId.oralRetelling &&
            task.competencyId != GermanCompetencyId.presentationStructure) ||
        !task.requiresSpeech || task.accessiblePrompt != null ||
        task.choices.length != 3 || task.choices.toSet().length != 3 ||
        task.acceptedAnswers.length != 1) return false;
    if (task.prompt != 'Hör die Geschichte.' && task.prompt != 'Hör den kurzen Vortrag.') return false;
    return canonical(task) != null;
  }

  static List<String>? canonical(GermanTask task) {
    if (task.choices.length != 3 || task.acceptedAnswers.length != 1) return null;
    final matches = <List<String>>[
      for (final first in task.choices)
        for (final second in task.choices)
          for (final third in task.choices)
            if ({first,second,third}.length == 3 &&
                '$first $second $third' == task.acceptedAnswers.single)
              [first,second,third],
    ];
    return matches.length == 1 ? matches.single : null;
  }

  static List<String> mixed(GermanTask task, List<String> presented) {
    final words = [...presented];
    if (task.accepts(words.join(' '))) words.add(words.removeAt(0));
    return words;
  }

  static GermanSequenceError? classifyAnswer(GermanTask task, String answer) {
    if (!appliesTo(task)) return null;
    final matches = <List<String>>[
      for (final first in task.choices)
        for (final second in task.choices)
          for (final third in task.choices)
            if ({first,second,third}.length == 3 &&
                '$first $second $third' == answer)
              [first,second,third],
    ];
    return matches.length == 1 ? classify(task,matches.single) : null;
  }

  static GermanSequenceError? classify(GermanTask task, List<String> submission) {
    if (!appliesTo(task) || submission.length != 3 ||
        submission.toSet().length != 3 ||
        !submission.every(task.choices.contains) ||
        task.accepts(submission.join(' '))) return null;
    final answer = canonical(task)!;
    return submission.first != answer.first
        ? GermanSequenceError.beginning : GermanSequenceError.laterDependency;
  }
}
