import '../../core/grade_level.dart';
import 'german_competency.dart';

enum GermanTaskInteraction {
  singleChoice,
  tokenSelection,
  wordOrder,
  wordBuilder,
  typedText,
  listeningChoice,
}

class GermanTask {
  const GermanTask({
    required this.id,
    required this.competencyId,
    required this.recommendedFromGrade,
    required this.instruction,
    required this.prompt,
    required this.interaction,
    required this.acceptedAnswers,
    this.choices = const <String>[],
    this.spokenText,
    this.accessiblePrompt,
    this.spellingBlankBase,
  });

  final String id;
  final GermanCompetencyId competencyId;
  final GradeLevel recommendedFromGrade;
  final String instruction;
  final String prompt;
  final GermanTaskInteraction interaction;
  final List<String> acceptedAnswers;
  final List<String> choices;
  final String? spokenText;

  /// Optional non-visual description for prompts such as symbols or images.
  ///
  /// It is used for semantics and automatic read-aloud instead of [prompt].
  final String? accessiblePrompt;

  /// Authored word beginning for a final-letter spelling exercise.
  /// The missing letters remain ordinary word-builder choices and evaluation
  /// continues to use the complete assembled word.
  final String? spellingBlankBase;

  List<String> get spellingBlankLetters => choices
      .where((choice) => choice != spellingBlankBase)
      .toList(growable: false);

  String get promptForSpeech => accessiblePrompt ?? prompt;

  bool get requiresSpeech => spokenText?.trim().isNotEmpty ?? false;

  /// The given sentence parts must reconstruct the original reading text
  /// exactly. No answer key is used to decide whether text can be marked.
  /// Other tasks retain their existing prompt and separate choice list.
  bool get usesInlineSentenceMarking =>
      recommendedFromGrade == GradeLevel.first &&
      competencyId == GermanCompetencyId.sentenceComprehension &&
      interaction == GermanTaskInteraction.tokenSelection &&
      !requiresSpeech &&
      accessiblePrompt == null &&
      choices.length >= 2 &&
      choices.toSet().length == choices.length &&
      choices.every((part) => part.isNotEmpty && part.trim() == part) &&
      prompt == '${choices.join(' ')}.';

  /// Long passages use the original full sentence text exactly once.
  /// Partial phrases, paraphrases and choices absent from the source remain
  /// ordinary marking tasks. Eligibility depends only on the source text.
  bool get usesInlinePassageMarking =>
      recommendedFromGrade != GradeLevel.first &&
      (competencyId == GermanCompetencyId.textInformation ||
          competencyId == GermanCompetencyId.readingInference ||
          competencyId == GermanCompetencyId.textMainIdea) &&
      interaction == GermanTaskInteraction.tokenSelection &&
      !requiresSpeech &&
      accessiblePrompt == null &&
      choices.length >= 2 &&
      choices.toSet().length == choices.length &&
      choices.every(
        (part) => part.trim() == part && RegExp(r'[.!?]$').hasMatch(part),
      ) &&
      prompt == choices.join(' ');

  bool get usesInlineReadingMarking =>
      usesInlineSentenceMarking || usesInlinePassageMarking;

  /// Only present grammar choices as parts of the sentence when they
  /// reconstruct the original source in order, including its punctuation.
  /// Non-contiguous groups (for example a reflexive pronoun plus a separated
  /// verb prefix) must keep the original prompt and choice list.
  bool get usesInlineGrammarMarking =>
      competencyId == GermanCompetencyId.subjectPredicate &&
      interaction == GermanTaskInteraction.tokenSelection &&
      !requiresSpeech &&
      accessiblePrompt == null &&
      choices.length >= 2 &&
      choices.toSet().length == choices.length &&
      choices.every((part) => part.isNotEmpty && part.trim() == part) &&
      prompt == '${choices.join(' ')}.';

  /// Word-class tasks preserve the entire authored sentence exactly.
  /// Grouped noun/article phrases remain the original marking units.
  bool get usesInlineWordClassMarking =>
      (competencyId == GermanCompetencyId.nounArticle ||
          competencyId == GermanCompetencyId.adjectiveRecognition ||
          competencyId == GermanCompetencyId.verbRecognition) &&
      interaction == GermanTaskInteraction.tokenSelection &&
      !requiresSpeech &&
      accessiblePrompt == null &&
      choices.length >= 2 &&
      choices.toSet().length == choices.length &&
      choices.every((part) => part.isNotEmpty && part.trim() == part) &&
      prompt == '${choices.join(' ')}.';

  /// Complete, uniquely selectable letters in their original word. Repeated
  /// letters require positional answer data and must retain the fallback.
  bool get usesInlineLetterMarking =>
      competencyId == GermanCompetencyId.vowelConsonantRecognition &&
      interaction == GermanTaskInteraction.tokenSelection &&
      !requiresSpeech && accessiblePrompt == null &&
      choices.length >= 2 && choices.length <= 5 &&
      choices.every((letter) => RegExp(r'^[A-Za-zÄÖÜäöüß]
      usesInlineReadingMarking || usesInlineGrammarMarking || usesInlineWordClassMarking || usesInlineLetterMarking;

  bool acceptsSelection(Iterable<String> selection) {
    if (interaction != GermanTaskInteraction.tokenSelection) return false;
    final selected = selection.map(_normalize).toSet();
    final expected = acceptedAnswers.map(_normalize).toSet();
    return selected.length == expected.length && selected.containsAll(expected);
  }

  bool accepts(String answer) {
    if (interaction == GermanTaskInteraction.typedText) {
      final normalized = _normalizeTyped(answer);
      return acceptedAnswers.any(
        (value) => _normalizeTyped(value) == normalized,
      );
    }
    final normalized = _normalize(answer);
    return acceptedAnswers.any((value) => _normalize(value) == normalized);
  }

  bool get isWellFormed {
    if (id.trim().isEmpty ||
        instruction.trim().isEmpty ||
        prompt.trim().isEmpty) {
      return false;
    }
    if (acceptedAnswers.isEmpty ||
        acceptedAnswers.any((answer) => answer.trim().isEmpty) ||
        !_allUniqueNormalized(acceptedAnswers)) {
      return false;
    }
    if (choices.any((choice) => choice.trim().isEmpty) ||
        !_allUniqueNormalized(choices)) {
      return false;
    }
    if (interaction == GermanTaskInteraction.listeningChoice &&
        !requiresSpeech) {
      return false;
    }
    if (accessiblePrompt != null && accessiblePrompt!.trim().isEmpty) {
      return false;
    }

    final blankBase = spellingBlankBase;
    if (blankBase != null && !_validSpellingBlank(blankBase)) return false;

    switch (interaction) {
      case GermanTaskInteraction.singleChoice:
      case GermanTaskInteraction.listeningChoice:
        return _singleChoiceAnswersValid();
      case GermanTaskInteraction.tokenSelection:
        return _tokenSelectionAnswersValid();
      case GermanTaskInteraction.wordOrder:
        return choices.length >= 2 &&
            acceptedAnswers.every(_canBuildAnswerFromChoices);
      case GermanTaskInteraction.wordBuilder:
        return choices.length >= 2 &&
            acceptedAnswers.every(_canBuildJoinedAnswerFromChoices);
      case GermanTaskInteraction.typedText:
        return choices.isEmpty;
    }
  }

  bool _validSpellingBlank(String base) {
    final letters = spellingBlankLetters;
    return competencyId == GermanCompetencyId.spellingStrategies &&
        interaction == GermanTaskInteraction.wordBuilder &&
        base.trim() == base &&
        base.length > 1 &&
        choices.contains(base) &&
        letters.length >= 2 &&
        letters.every((letter) => RegExp(r'^[a-zäöüß]$').hasMatch(letter)) &&
        acceptedAnswers.length == 1 &&
        letters.any((letter) => acceptedAnswers.single == '$base$letter');
  }

  bool _singleChoiceAnswersValid() {
    if (choices.length < 2 || acceptedAnswers.length != 1) return false;
    final accepted = _normalize(acceptedAnswers.single);
    return choices.where((choice) => _normalize(choice) == accepted).length ==
        1;
  }

  bool _tokenSelectionAnswersValid() {
    if (choices.length < 2 ||
        acceptedAnswers.isEmpty ||
        acceptedAnswers.length >= choices.length) {
      return false;
    }
    final available = choices.map(_normalize).toSet();
    return acceptedAnswers.every(
      (answer) => available.contains(_normalize(answer)),
    );
  }

  bool _canBuildAnswerFromChoices(String answer) {
    final target = _normalize(answer);
    final normalizedChoices = choices.map(_normalize).toList(growable: false);
    return _matchesChoiceSequence(
      target,
      normalizedChoices,
      List<bool>.filled(normalizedChoices.length, false),
      0,
    );
  }

  bool _canBuildJoinedAnswerFromChoices(String answer) {
    final target = _normalize(answer);
    final normalizedChoices = choices.map(_normalize).toList(growable: false);
    return _matchesJoinedChoiceSequence(
      target,
      normalizedChoices,
      List<bool>.filled(normalizedChoices.length, false),
    );
  }

  static bool _matchesChoiceSequence(
    String target,
    List<String> chunks,
    List<bool> used,
    int usedCount,
  ) {
    if (usedCount == chunks.length) return target.isEmpty;
    for (var index = 0; index < chunks.length; index++) {
      if (used[index]) continue;
      final chunk = chunks[index];
      if (target == chunk) {
        if (usedCount + 1 == chunks.length) return true;
        continue;
      }
      final prefix = '$chunk ';
      if (!target.startsWith(prefix)) continue;
      used[index] = true;
      if (_matchesChoiceSequence(
        target.substring(prefix.length),
        chunks,
        used,
        usedCount + 1,
      )) {
        return true;
      }
      used[index] = false;
    }
    return false;
  }

  static bool _matchesJoinedChoiceSequence(
    String target,
    List<String> chunks,
    List<bool> used,
  ) {
    if (target.isEmpty) return true;
    for (var index = 0; index < chunks.length; index++) {
      if (used[index]) continue;
      final chunk = chunks[index];
      if (!target.startsWith(chunk)) continue;
      used[index] = true;
      if (_matchesJoinedChoiceSequence(
        target.substring(chunk.length),
        chunks,
        used,
      )) {
        return true;
      }
      used[index] = false;
    }
    return false;
  }

  static bool _allUniqueNormalized(List<String> values) {
    final seen = <String>{};
    for (final value in values) {
      if (!seen.add(_normalize(value))) return false;
    }
    return true;
  }

  static String _normalizeTyped(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _normalize(String value) =>
      _normalizeTyped(value).toLowerCase();
}
).hasMatch(letter)) &&
      choices.map((letter) => letter.toLowerCase()).toSet().length == choices.length &&
      prompt == choices.join() &&
      acceptsSelection(choices.where((letter) => RegExp(r'^[AEIOUaeiouÄÖÜäöü]
      usesInlineReadingMarking || usesInlineGrammarMarking || usesInlineWordClassMarking;

  bool acceptsSelection(Iterable<String> selection) {
    if (interaction != GermanTaskInteraction.tokenSelection) return false;
    final selected = selection.map(_normalize).toSet();
    final expected = acceptedAnswers.map(_normalize).toSet();
    return selected.length == expected.length && selected.containsAll(expected);
  }

  bool accepts(String answer) {
    if (interaction == GermanTaskInteraction.typedText) {
      final normalized = _normalizeTyped(answer);
      return acceptedAnswers.any(
        (value) => _normalizeTyped(value) == normalized,
      );
    }
    final normalized = _normalize(answer);
    return acceptedAnswers.any((value) => _normalize(value) == normalized);
  }

  bool get isWellFormed {
    if (id.trim().isEmpty ||
        instruction.trim().isEmpty ||
        prompt.trim().isEmpty) {
      return false;
    }
    if (acceptedAnswers.isEmpty ||
        acceptedAnswers.any((answer) => answer.trim().isEmpty) ||
        !_allUniqueNormalized(acceptedAnswers)) {
      return false;
    }
    if (choices.any((choice) => choice.trim().isEmpty) ||
        !_allUniqueNormalized(choices)) {
      return false;
    }
    if (interaction == GermanTaskInteraction.listeningChoice &&
        !requiresSpeech) {
      return false;
    }
    if (accessiblePrompt != null && accessiblePrompt!.trim().isEmpty) {
      return false;
    }

    final blankBase = spellingBlankBase;
    if (blankBase != null && !_validSpellingBlank(blankBase)) return false;

    switch (interaction) {
      case GermanTaskInteraction.singleChoice:
      case GermanTaskInteraction.listeningChoice:
        return _singleChoiceAnswersValid();
      case GermanTaskInteraction.tokenSelection:
        return _tokenSelectionAnswersValid();
      case GermanTaskInteraction.wordOrder:
        return choices.length >= 2 &&
            acceptedAnswers.every(_canBuildAnswerFromChoices);
      case GermanTaskInteraction.wordBuilder:
        return choices.length >= 2 &&
            acceptedAnswers.every(_canBuildJoinedAnswerFromChoices);
      case GermanTaskInteraction.typedText:
        return choices.isEmpty;
    }
  }

  bool _validSpellingBlank(String base) {
    final letters = spellingBlankLetters;
    return competencyId == GermanCompetencyId.spellingStrategies &&
        interaction == GermanTaskInteraction.wordBuilder &&
        base.trim() == base &&
        base.length > 1 &&
        choices.contains(base) &&
        letters.length >= 2 &&
        letters.every((letter) => RegExp(r'^[a-zäöüß]$').hasMatch(letter)) &&
        acceptedAnswers.length == 1 &&
        letters.any((letter) => acceptedAnswers.single == '$base$letter');
  }

  bool _singleChoiceAnswersValid() {
    if (choices.length < 2 || acceptedAnswers.length != 1) return false;
    final accepted = _normalize(acceptedAnswers.single);
    return choices.where((choice) => _normalize(choice) == accepted).length ==
        1;
  }

  bool _tokenSelectionAnswersValid() {
    if (choices.length < 2 ||
        acceptedAnswers.isEmpty ||
        acceptedAnswers.length >= choices.length) {
      return false;
    }
    final available = choices.map(_normalize).toSet();
    return acceptedAnswers.every(
      (answer) => available.contains(_normalize(answer)),
    );
  }

  bool _canBuildAnswerFromChoices(String answer) {
    final target = _normalize(answer);
    final normalizedChoices = choices.map(_normalize).toList(growable: false);
    return _matchesChoiceSequence(
      target,
      normalizedChoices,
      List<bool>.filled(normalizedChoices.length, false),
      0,
    );
  }

  bool _canBuildJoinedAnswerFromChoices(String answer) {
    final target = _normalize(answer);
    final normalizedChoices = choices.map(_normalize).toList(growable: false);
    return _matchesJoinedChoiceSequence(
      target,
      normalizedChoices,
      List<bool>.filled(normalizedChoices.length, false),
    );
  }

  static bool _matchesChoiceSequence(
    String target,
    List<String> chunks,
    List<bool> used,
    int usedCount,
  ) {
    if (usedCount == chunks.length) return target.isEmpty;
    for (var index = 0; index < chunks.length; index++) {
      if (used[index]) continue;
      final chunk = chunks[index];
      if (target == chunk) {
        if (usedCount + 1 == chunks.length) return true;
        continue;
      }
      final prefix = '$chunk ';
      if (!target.startsWith(prefix)) continue;
      used[index] = true;
      if (_matchesChoiceSequence(
        target.substring(prefix.length),
        chunks,
        used,
        usedCount + 1,
      )) {
        return true;
      }
      used[index] = false;
    }
    return false;
  }

  static bool _matchesJoinedChoiceSequence(
    String target,
    List<String> chunks,
    List<bool> used,
  ) {
    if (target.isEmpty) return true;
    for (var index = 0; index < chunks.length; index++) {
      if (used[index]) continue;
      final chunk = chunks[index];
      if (!target.startsWith(chunk)) continue;
      used[index] = true;
      if (_matchesJoinedChoiceSequence(
        target.substring(chunk.length),
        chunks,
        used,
      )) {
        return true;
      }
      used[index] = false;
    }
    return false;
  }

  static bool _allUniqueNormalized(List<String> values) {
    final seen = <String>{};
    for (final value in values) {
      if (!seen.add(_normalize(value))) return false;
    }
    return true;
  }

  static String _normalizeTyped(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _normalize(String value) =>
      _normalizeTyped(value).toLowerCase();
}
).hasMatch(letter)));

  bool get usesInlineTokenMarking =>
      usesInlineReadingMarking || usesInlineGrammarMarking || usesInlineWordClassMarking;

  bool acceptsSelection(Iterable<String> selection) {
    if (interaction != GermanTaskInteraction.tokenSelection) return false;
    final selected = selection.map(_normalize).toSet();
    final expected = acceptedAnswers.map(_normalize).toSet();
    return selected.length == expected.length && selected.containsAll(expected);
  }

  bool accepts(String answer) {
    if (interaction == GermanTaskInteraction.typedText) {
      final normalized = _normalizeTyped(answer);
      return acceptedAnswers.any(
        (value) => _normalizeTyped(value) == normalized,
      );
    }
    final normalized = _normalize(answer);
    return acceptedAnswers.any((value) => _normalize(value) == normalized);
  }

  bool get isWellFormed {
    if (id.trim().isEmpty ||
        instruction.trim().isEmpty ||
        prompt.trim().isEmpty) {
      return false;
    }
    if (acceptedAnswers.isEmpty ||
        acceptedAnswers.any((answer) => answer.trim().isEmpty) ||
        !_allUniqueNormalized(acceptedAnswers)) {
      return false;
    }
    if (choices.any((choice) => choice.trim().isEmpty) ||
        !_allUniqueNormalized(choices)) {
      return false;
    }
    if (interaction == GermanTaskInteraction.listeningChoice &&
        !requiresSpeech) {
      return false;
    }
    if (accessiblePrompt != null && accessiblePrompt!.trim().isEmpty) {
      return false;
    }

    final blankBase = spellingBlankBase;
    if (blankBase != null && !_validSpellingBlank(blankBase)) return false;

    switch (interaction) {
      case GermanTaskInteraction.singleChoice:
      case GermanTaskInteraction.listeningChoice:
        return _singleChoiceAnswersValid();
      case GermanTaskInteraction.tokenSelection:
        return _tokenSelectionAnswersValid();
      case GermanTaskInteraction.wordOrder:
        return choices.length >= 2 &&
            acceptedAnswers.every(_canBuildAnswerFromChoices);
      case GermanTaskInteraction.wordBuilder:
        return choices.length >= 2 &&
            acceptedAnswers.every(_canBuildJoinedAnswerFromChoices);
      case GermanTaskInteraction.typedText:
        return choices.isEmpty;
    }
  }

  bool _validSpellingBlank(String base) {
    final letters = spellingBlankLetters;
    return competencyId == GermanCompetencyId.spellingStrategies &&
        interaction == GermanTaskInteraction.wordBuilder &&
        base.trim() == base &&
        base.length > 1 &&
        choices.contains(base) &&
        letters.length >= 2 &&
        letters.every((letter) => RegExp(r'^[a-zäöüß]$').hasMatch(letter)) &&
        acceptedAnswers.length == 1 &&
        letters.any((letter) => acceptedAnswers.single == '$base$letter');
  }

  bool _singleChoiceAnswersValid() {
    if (choices.length < 2 || acceptedAnswers.length != 1) return false;
    final accepted = _normalize(acceptedAnswers.single);
    return choices.where((choice) => _normalize(choice) == accepted).length ==
        1;
  }

  bool _tokenSelectionAnswersValid() {
    if (choices.length < 2 ||
        acceptedAnswers.isEmpty ||
        acceptedAnswers.length >= choices.length) {
      return false;
    }
    final available = choices.map(_normalize).toSet();
    return acceptedAnswers.every(
      (answer) => available.contains(_normalize(answer)),
    );
  }

  bool _canBuildAnswerFromChoices(String answer) {
    final target = _normalize(answer);
    final normalizedChoices = choices.map(_normalize).toList(growable: false);
    return _matchesChoiceSequence(
      target,
      normalizedChoices,
      List<bool>.filled(normalizedChoices.length, false),
      0,
    );
  }

  bool _canBuildJoinedAnswerFromChoices(String answer) {
    final target = _normalize(answer);
    final normalizedChoices = choices.map(_normalize).toList(growable: false);
    return _matchesJoinedChoiceSequence(
      target,
      normalizedChoices,
      List<bool>.filled(normalizedChoices.length, false),
    );
  }

  static bool _matchesChoiceSequence(
    String target,
    List<String> chunks,
    List<bool> used,
    int usedCount,
  ) {
    if (usedCount == chunks.length) return target.isEmpty;
    for (var index = 0; index < chunks.length; index++) {
      if (used[index]) continue;
      final chunk = chunks[index];
      if (target == chunk) {
        if (usedCount + 1 == chunks.length) return true;
        continue;
      }
      final prefix = '$chunk ';
      if (!target.startsWith(prefix)) continue;
      used[index] = true;
      if (_matchesChoiceSequence(
        target.substring(prefix.length),
        chunks,
        used,
        usedCount + 1,
      )) {
        return true;
      }
      used[index] = false;
    }
    return false;
  }

  static bool _matchesJoinedChoiceSequence(
    String target,
    List<String> chunks,
    List<bool> used,
  ) {
    if (target.isEmpty) return true;
    for (var index = 0; index < chunks.length; index++) {
      if (used[index]) continue;
      final chunk = chunks[index];
      if (!target.startsWith(chunk)) continue;
      used[index] = true;
      if (_matchesJoinedChoiceSequence(
        target.substring(chunk.length),
        chunks,
        used,
      )) {
        return true;
      }
      used[index] = false;
    }
    return false;
  }

  static bool _allUniqueNormalized(List<String> values) {
    final seen = <String>{};
    for (final value in values) {
      if (!seen.add(_normalize(value))) return false;
    }
    return true;
  }

  static String _normalizeTyped(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static String _normalize(String value) =>
      _normalizeTyped(value).toLowerCase();
}
