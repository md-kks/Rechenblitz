import 'german_competency.dart';
import 'german_task.dart';

enum GermanSpellingTransformKind { consonantLink, umlaut, nounEnding, voicedS, longVowel }
enum GermanSpellingTransformError { incomplete, sequence, wrongChoice }

/// These authored exercises already supply a source word. The projection
/// reuses the same chunks, accepted spellings and answer history.
class GermanSpellingTransform {
  const GermanSpellingTransform._({
    required this.source,
    required this.targetPrefix,
    required this.targetLabel,
    required this.kind,
    required this.targetParts,
  });

  final String source;
  final String targetPrefix;
  final String targetLabel;
  final GermanSpellingTransformKind kind;
  final List<String> targetParts;

  static GermanSpellingTransform? forTask(GermanTask task) {
    if (task.competencyId != GermanCompetencyId.spellingStrategies ||
        task.interaction != GermanTaskInteraction.wordBuilder ||
        task.spellingBlankBase != null ||
        task.requiresSpeech ||
        task.accessiblePrompt != null ||
        task.acceptedAnswers.length != 1 ||
        task.choices.length != 3 ||
        task.choices.toSet().length != 3) {
      return null;
    }

    // Only the audited sources below are projected. Some similar tasks
    // practise the same final-letter gap as the existing spellingBlankBase
    // or cannot distinguish their offered consonants from the source alone.
    final spec = switch (task.id) {
      'g3-spell-dog-build' => ('Hund', 'viele', 'Mehrzahl', GermanSpellingTransformKind.consonantLink),
      'g3-spell-day-build' => ('Tag', 'viele', 'Mehrzahl', GermanSpellingTransformKind.consonantLink),
      'g3-spell-tree-build' => ('Baum', 'viele', 'Mehrzahl', GermanSpellingTransformKind.umlaut),
      'g3-spell-cold-build' => ('kalt', 'die', 'Nomen', GermanSpellingTransformKind.nounEnding),
      'g4-spell-lob-build' => ('loben', 'das', 'Nomen', GermanSpellingTransformKind.consonantLink),
      'g4-spell-haus-build' => ('Häuser', 'ein', 'Einzahl', GermanSpellingTransformKind.voicedS),
      'g4-spell-traum-build' => ('Träume', 'ein', 'Einzahl', GermanSpellingTransformKind.longVowel),
      _ => null,
    };
    if (spec == null) return null;
    final (source, prefix, label, kind) = spec;
    if (task.prompt != '$source → $prefix …' &&
        (task.prompt != '$prefix …' || !task.instruction.contains('„$source“'))) {
      return null;
    }
    final sequences = <List<String>>[
      for (final first in task.choices)
        for (final second in task.choices)
          if (first != second && first + second == task.acceptedAnswers.single)
            <String>[first, second],
    ];
    if (sequences.length != 1) return null;
    return GermanSpellingTransform._(
      source: source,
      targetPrefix: prefix,
      targetLabel: label,
      kind: kind,
      targetParts: sequences.single,
    );
  }

  GermanSpellingTransformError? classify(
    GermanTask task,
    List<String> selected,
  ) {
    if (selected.isEmpty || task.accepts(selected.join()) ||
        selected.any((part) => !task.choices.contains(part)) ||
        selected.toSet().length != selected.length) {
      return null;
    }
    if (selected.any((part) => !targetParts.contains(part))) {
      return GermanSpellingTransformError.wrongChoice;
    }
    if (selected.length < targetParts.length) {
      return GermanSpellingTransformError.incomplete;
    }
    return GermanSpellingTransformError.sequence;
  }
}
