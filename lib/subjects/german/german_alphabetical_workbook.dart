import 'german_competency.dart';
import 'german_task.dart';

enum GermanAlphabeticalError { firstLetter, nextLetter, longerPrefix }

class GermanAlphabeticalWorkbook {
  const GermanAlphabeticalWorkbook._();

  static String _key(String word) => word.toLowerCase()
      .replaceAll('ä', 'a').replaceAll('ö', 'o').replaceAll('ü', 'u')
      .replaceAll('ß', 'ss');

  /// Only complete, unambiguous single-word source lists are projected.
  /// Compare German dictionary order (umlauts as their base vowel).
  /// Ties are intentionally left to the existing generic interaction.
  static bool appliesTo(GermanTask task) {
    if ((task.competencyId != GermanCompetencyId.alphabeticalOrder &&
            task.competencyId != GermanCompetencyId.dictionarySkills) ||
        task.interaction != GermanTaskInteraction.wordOrder ||
        task.requiresSpeech || task.accessiblePrompt != null ||
        task.choices.length < 2 ||
        task.choices.any((word) => !RegExp(r'^[A-Za-zÄÖÜäöüß]+$').hasMatch(word)) ||
        task.prompt != task.choices.join(' · ') ||
        task.acceptedAnswers.length != 1) return false;
    final keys = task.choices.map(_key).toSet();
    if (keys.length != task.choices.length) return false;
    final sorted = [...task.choices]..sort((a,b) => _key(a).compareTo(_key(b)));
    return sorted.join(' ') == task.acceptedAnswers.single;
  }

  static List<String> sourceWords(GermanTask task) {
    final words = [...task.choices];
    // Keep the authored mixed order. If already alphabetized, rotate once
    // using only the source list; never display the solved list as a cue.
    final ascending = List.generate(words.length - 1, (i) => i)
        .every((i) => _key(words[i]).compareTo(_key(words[i + 1])) < 0);
    if (ascending) words.add(words.removeAt(0));
    return words;
  }

  /// Classify the first descending adjacency in the learner's submitted
  /// list. Only the comparison strategy is exposed, never the word pair.
  static GermanAlphabeticalError? classify(GermanTask task, List<String> words) {
    if (!appliesTo(task) || words.length != task.choices.length ||
        words.toSet().length != words.length ||
        words.any((word) => !task.choices.contains(word)) ||
        task.accepts(words.join(' '))) return null;
    for (var index = 1; index < words.length; index++) {
      final left = _key(words[index - 1]);
      final right = _key(words[index]);
      if (left.compareTo(right) <= 0) continue;
      var common = 0;
      while (common < left.length && common < right.length &&
          left[common] == right[common]) {
        common++;
      }
      if (common == 0) return GermanAlphabeticalError.firstLetter;
      if (common == right.length) return GermanAlphabeticalError.longerPrefix;
      return GermanAlphabeticalError.nextLetter;
    }
    return null;
  }
}
