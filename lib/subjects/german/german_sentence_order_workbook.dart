import '../../core/grade_level.dart';
import 'german_competency.dart';
import 'german_task.dart';

enum GermanSentenceOrderError { beginning, verbPosition, separatedPart, otherOrder }

class GermanSentenceOrderWorkbook {
  const GermanSentenceOrderWorkbook._();

  static bool appliesTo(GermanTask task) {
    if (task.competencyId != GermanCompetencyId.sentenceWordOrder ||
        task.interaction != GermanTaskInteraction.wordOrder ||
        task.requiresSpeech || task.accessiblePrompt != null ||
        task.choices.toSet().length != task.choices.length ||
        task.choices.length < 3 || task.acceptedAnswers.isEmpty ||
        task.choices.join(' ') != task.acceptedAnswers.first ||
        task.choices.any((word) => RegExp(r'[.!?]$').hasMatch(word))) return false;
    final source = task.prompt.split(' · ');
    if (source.length != task.choices.length ||
        source.toSet().length != source.length ||
        !source.every(task.choices.contains)) return false;
    if (task.recommendedFromGrade == GradeLevel.first) {
      return task.choices.length == 3 &&
          task.instruction.contains('Beginne mit der Person oder Sache');
    }
    return task.recommendedFromGrade == GradeLevel.third &&
        task.choices.length >= 5 &&
        task.instruction.contains('„${task.choices.first}“ beginnt') &&
        task.instruction.contains('direkt nach dem Verb') &&
        task.instruction.contains('trennbare Verb');
  }

  static List<String> sourceWords(GermanTask task) {
    final words = task.prompt.split(' · ');
    // The authored source order for older separable-verb tasks happens to
    // be the full sentence. Reverse only such complete accepted layouts.
    return task.accepts(words.join(' ')) ? words.reversed.toList() : words;
  }

  static String display(List<String> words, int total) {
    if (words.isEmpty) return '';
    final first = words.first;
    final sentence = [first[0].toUpperCase() + first.substring(1), ...words.skip(1)].join(' ');
    return words.length == total ? '$sentence.' : sentence;
  }

  static GermanSentenceOrderError? classify(GermanTask task, List<String> words) {
    if (!appliesTo(task) || words.length != task.choices.length ||
        words.toSet().length != words.length ||
        words.any((word) => !task.choices.contains(word)) ||
        task.accepts(words.join(' '))) return null;
    if (words.first != task.choices.first) return GermanSentenceOrderError.beginning;
    if (words[1] != task.choices[1]) return GermanSentenceOrderError.verbPosition;
    if (task.recommendedFromGrade == GradeLevel.third &&
        words.last != task.choices.last) return GermanSentenceOrderError.separatedPart;
    return GermanSentenceOrderError.otherOrder;
  }
}
