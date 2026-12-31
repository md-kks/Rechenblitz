import 'german_competency.dart';
import 'german_task.dart';

enum GermanSpellingTransformKind { consonantLink, umlaut, nounEnding, voicedS, longVowel, pluralUmlaut, pluralEnding, backConsonant }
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

  bool get isPlural => kind == GermanSpellingTransformKind.pluralUmlaut ||
      kind == GermanSpellingTransformKind.pluralEnding;

  static GermanSpellingTransform? forTask(GermanTask task) {
    if ((task.competencyId != GermanCompetencyId.spellingStrategies &&
            task.competencyId != GermanCompetencyId.singularPlural) ||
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
      'g2-plural-balls-build' => ('Ein Ball', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-hands-build' => ('Eine Hand', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-apples-build' => ('Ein Apfel', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-gardens-build' => ('Ein Garten', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-teeth-build' => ('Ein Zahn', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-birds-build' => ('Ein Vogel', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-chairs-build' => ('Ein Stuhl', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-brothers-build' => ('Ein Bruder', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-houses-build' => ('Ein Haus', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-children-build' => ('Ein Kind', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralEnding),
      'g2-plural-books-build' => ('Ein Buch', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g2-plural-mice-build' => ('Eine Maus', 'viele', 'Mehrzahl', GermanSpellingTransformKind.pluralUmlaut),
      'g4-spell-trip-build' => ('Fahrten', 'die', 'Nomen', GermanSpellingTransformKind.backConsonant),
      'g4-spell-forest-build' => ('Wälder', 'ein', 'Einzahl', GermanSpellingTransformKind.backConsonant),
      'g4-spell-day-root-build' => ('Tage', 'ein', 'Einzahl', GermanSpellingTransformKind.backConsonant),
      'g4-spell-wheel-build' => ('Räder', 'ein', 'Einzahl', GermanSpellingTransformKind.backConsonant),
      _ => null,
    };
    if (spec == null) return null;
    final (source, prefix, label, kind) = spec;
    if (task.competencyId == GermanCompetencyId.singularPlural) {
      if (task.prompt != '$source – $prefix …') return null;
    } else if (task.prompt != '$source → $prefix …' &&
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
