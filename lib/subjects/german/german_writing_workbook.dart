import 'german_competency.dart';
import 'german_mistake_kind.dart';
import 'german_task.dart';

/// Specific observations for the broad sentence-connection/revision errors.
/// These are not persistent learning diagnoses.
enum GermanWritingWorkbookError {
  missingConnector, connectionContent, oldPhrase, missingReplacement,
  missingSequenceMarkers, remainingRepetition, revisionContent, sentenceContent,
}

class GermanWritingWorkbook {
  const GermanWritingWorkbook._();

  static bool appliesTo(GermanTask task) =>
      task.interaction == GermanTaskInteraction.typedText &&
      const <GermanCompetencyId>[
        GermanCompetencyId.sentenceWriting, GermanCompetencyId.sentenceConnections,
        GermanCompetencyId.textRevision,
      ].contains(task.competencyId);

  static List<String> _quotedWords(GermanTask task) =>
      RegExp('„([^“]+)“').allMatches(task.instruction)
          .map((match)=>match.group(1)!.toLowerCase()).toList();

  static String _normalized(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-zäöüß0-9]+'), ' ').trim();

  static bool _containsPhrase(String text, String phrase) =>
      ' ${_normalized(text)} '.contains(' ${_normalized(phrase)} ');

  static GermanWritingWorkbookError? classify(GermanTask task, String answer) {
    if (!appliesTo(task) || task.accepts(answer)) return null;
    final words = _quotedWords(task);
    if (task.competencyId == GermanCompetencyId.sentenceConnections) {
      return words.isNotEmpty && !_containsPhrase(answer, words.first)
          ? GermanWritingWorkbookError.missingConnector
          : GermanWritingWorkbookError.connectionContent;
    }
    if (task.competencyId == GermanCompetencyId.sentenceWriting) {
      return GermanWritingWorkbookError.sentenceContent;
    }
    if (words.any((word)=>['zuerst','dann','danach','zum schluss'].contains(word))) {
      if (words.any((word)=>!_containsPhrase(answer,word))) {
        return GermanWritingWorkbookError.missingSequenceMarkers;
      }
      return GermanWritingWorkbookError.revisionContent;
    }
    if (words.length == 2 && _containsPhrase(task.prompt, words.first) &&
        _containsPhrase(answer, words.first)) return GermanWritingWorkbookError.oldPhrase;
    if (words.any((word)=>!_containsPhrase(answer,word))) {
      // Pronouns are requested explicitly, not inferred from a missing word.
      return words.every((word)=>['er','sie','ihre'].contains(word))
          ? GermanWritingWorkbookError.remainingRepetition
          : GermanWritingWorkbookError.missingReplacement;
    }
    return GermanWritingWorkbookError.revisionContent;
  }

  static (String, String, String)? guidance(GermanWritingWorkbookError? error) => switch(error) {
    GermanWritingWorkbookError.missingConnector => (
      'Das geforderte Verbindungswort fehlt noch.',
      'Lies den Arbeitsauftrag. Welches Wort soll die beiden Aussagen verbinden?',
      'Prüfe, welche Beziehung die beiden Ausgangssätze ausdrücken. Setze das verlangte Verbindungswort ein und kontrolliere danach die Satzstellung.'),
    GermanWritingWorkbookError.connectionContent => (
      'Prüfe das Verbindungswort und ob beide ursprünglichen Aussagen erhalten bleiben.',
      'Vergleiche die verbundenen Aussagen mit den zwei Ausgangssätzen.',
      'Prüfe nacheinander den Inhalt beider Aussagen, die passende Stellung des Verbs und die Satzzeichen.'),
    GermanWritingWorkbookError.oldPhrase => (
      'Die Formulierung, die du ändern sollst, steht noch in deinem Text.',
      'Lies den Auftrag und suche die dort genannte Stelle in deinem Text.',
      'Vergleiche Ausgangstext und Überarbeitung. Ändere die verlangte Formulierung, ohne den übrigen Inhalt zu verändern.'),
    GermanWritingWorkbookError.missingReplacement => (
      'Das verlangte neue Wort oder die verlangte Verbindung fehlt noch.',
      'Prüfe, welche genaue Änderung im Auftrag steht.',
      'Suche die Stelle im Ausgangstext, ersetze oder verbinde sie wie verlangt und kontrolliere den restlichen Inhalt.'),
    GermanWritingWorkbookError.missingSequenceMarkers => (
      'Nicht alle verlangten Reihenfolgewörter stehen in deinem Text.',
      'Vergleiche die Reihenfolgewörter im Auftrag mit deinem Satzanfang oder Satzinneren.',
      'Lies die ursprünglichen Schritte in ihrer Abfolge. Prüfe, ob jeder Schritt mit einem geforderten Reihenfolgewort verbunden ist und die Handlung erhalten bleibt.'),
    GermanWritingWorkbookError.remainingRepetition => (
      'Nicht alle verlangten Fürwörter stehen in deiner Überarbeitung.',
      'Prüfe, wo ein Name oder ein Nomen durch ein Fürwort ersetzt werden soll.',
      'Lies den Text und frage, wer oder was jeweils gemeint ist. Ersetze die Wiederholungen so, dass die Zuordnung klar bleibt.'),
    GermanWritingWorkbookError.revisionContent => (
      'Vergleiche deinen Text mit dem Auftrag und dem Ausgangstext.',
      'Prüfe, ob du genau die verlangte Änderung vorgenommen hast.',
      'Geh die Ausgangssätze einzeln durch. Prüfe die Änderung, den erhaltenen Inhalt und anschließend Satzbau und Zeichen.'),
    GermanWritingWorkbookError.sentenceContent => (
      'Prüfe, ob alle vorgegebenen Wörter in deinem vollständigen Aussagesatz vorkommen.',
      'Vergleiche jeden Satzbaustein mit deinem Text.',
      'Lies deinen Satz laut oder leise. Prüfe, ob jedes vorgegebene Wort enthalten ist, ob der Satz verständlich ist und mit einem passenden Satzzeichen endet.'),
    null => null,
  };

  static String? hint(GermanTask task, GermanMistakeKind? kind,
      GermanWritingWorkbookError? error, {required bool second}) {
    if (!appliesTo(task)) return null;
    switch (kind) {
      case GermanMistakeKind.capitalization:
        return second
            ? 'Prüfe jeden Satzanfang und jedes Nomen getrennt. Achte auch auf klein geschriebene Wörter im Satz.'
            : 'Vergleiche die Groß- und Kleinschreibung. Prüfe besonders Satzanfang und Nomen.';
      case GermanMistakeKind.endingPunctuation:
        return second
            ? 'Lies die Aussage vollständig. Prüfe, ob am Ende ein Zeichen steht, das zur Satzart passt.'
            : 'Deine Wörter passen. Schau noch einmal auf das Satzzeichen am Ende.';
      case GermanMistakeKind.punctuation:
        return second
            ? 'Lies die Satzteile getrennt und prüfe, wo ein Komma oder Satzende nötig ist.'
            : 'Prüfe die Zeichensetzung, insbesondere die Grenze zwischen den Aussagen.';
      case GermanMistakeKind.capitalizationAndPunctuation:
        return second
            ? 'Kontrolliere zuerst Satzanfänge und Nomen, danach Satzenden und Kommas. Ändere nicht die Wörter.'
            : 'Prüfe zwei Dinge getrennt: Groß- und Kleinschreibung und Satzzeichen.';
      case GermanMistakeKind.spelling:
        return second
            ? 'Vergleiche jedes Wort Buchstabe für Buchstabe mit den vorgegebenen Wörtern. Suche die Stelle, die sich unterscheidet.'
            : 'Ein Wort ist noch nicht richtig geschrieben. Vergleiche die Schreibweise mit den Satzbausteinen.';
      case GermanMistakeKind.missingWord:
        return second
            ? 'Gehe durch jeden vorgegebenen Satzbaustein und hake gedanklich die Wörter ab, die im eigenen Satz stehen.'
            : 'Ein Wort fehlt noch. Prüfe jeden Satzbaustein.';
      case GermanMistakeKind.extraWord:
        return second
            ? 'Vergleiche alle Wörter deines Satzes mit der Vorgabe. Prüfe insbesondere, ob du versehentlich ein Wort zweimal geschrieben hast.'
            : 'Ein Wort ist zu viel. Vergleiche deinen Satz mit der Vorgabe.';
      case GermanMistakeKind.wordOrder:
        if (task.competencyId == GermanCompetencyId.sentenceConnections) {
          final words = _quotedWords(task);
          final connector = words.isEmpty ? null : words.first;
          if (const ['weil','obwohl','bevor'].contains(connector)) {
            return second
                ? 'Trenne Hauptsatz und Nebensatz gedanklich. Prüfe die Verbposition: im Nebensatz steht das gebeugte Verb am Ende.'
                : 'Die Wörter sind da. Prüfe die Verbposition im verbundenen Satz.';
          }
          return second
              ? 'Prüfe, ob beide Aussagen verständlich bleiben und das gebeugte Verb an der passenden Stelle steht.'
              : 'Prüfe die Stellung des Verbindungswortes und der Verben.';
        }
        return second
            ? 'Prüfe den Aussagesatz: Welcher Satzteil steht vorne, wo steht das gebeugte Verb und bei einem trennbaren Verb der zweite Verbteil?'
            : 'Die Wörter sind da. Prüfe ihre Reihenfolge und die Stellung des Verbs.';
      default:
        final g = guidance(error);
        return g == null ? null : second ? g.$3 : g.$2;
    }
  }
}
