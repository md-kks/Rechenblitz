import 'german_competency.dart';
import 'german_task.dart';

/// Describes the actually chosen distractor, not a diagnosis of a child.
enum GermanRuleChoiceError {
  unrelatedWord, unchangedWord, compoundBoundary, articleOnly, fasterSpeech,
  chosenPeriod, chosenQuestionMark, chosenExclamation,
  chosenStatement, chosenQuestion, chosenCommand,
  speechIntroducer, speechEndAndIntroducer, speechAfterComma, speechAfterMultiple,
}

class GermanRuleChoiceWorkbook {
  const GermanRuleChoiceWorkbook._();

  static bool appliesTo(GermanTask task) =>
      task.interaction == GermanTaskInteraction.singleChoice &&
      !task.requiresSpeech && task.choices.length == 3 &&
      task.acceptedAnswers.length == 1 &&
      const <GermanCompetencyId>[
        GermanCompetencyId.spellingStrategies,
        GermanCompetencyId.sentencePunctuation,
        GermanCompetencyId.sentenceTypes,
        GermanCompetencyId.directSpeechPunctuation,
      ].contains(task.competencyId);

  static GermanRuleChoiceError? classify(GermanTask task, String answer) {
    if (!appliesTo(task) || task.accepts(answer) || !task.choices.contains(answer)) return null;
    switch(task.competencyId) {
      case GermanCompetencyId.sentencePunctuation:
        return switch(answer) {
          '.' => GermanRuleChoiceError.chosenPeriod,
          '?' => GermanRuleChoiceError.chosenQuestionMark,
          '!' => GermanRuleChoiceError.chosenExclamation,
          _ => null,
        };
      case GermanCompetencyId.sentenceTypes:
        return switch(answer) {
          'Aussagesatz' => GermanRuleChoiceError.chosenStatement,
          'Fragesatz' => GermanRuleChoiceError.chosenQuestion,
          'Aufforderungssatz' => GermanRuleChoiceError.chosenCommand,
          _ => null,
        };
      case GermanCompetencyId.spellingStrategies:
        final lower=answer.toLowerCase();
        if (lower.contains('artikel')) return GermanRuleChoiceError.articleOnly;
        if (lower.contains('schneller')) return GermanRuleChoiceError.fasterSpeech;
        if (task.id=='g3-spelling-strategy-tag' && answer=='Tag') return GermanRuleChoiceError.unchangedWord;
        if ((task.id=='g3-spelling-strategy-tag' && answer=='tagsüber') ||
            (task.id=='g4-spelling-extension-wald' && answer=='Waldweg')) {
          return GermanRuleChoiceError.compoundBoundary;
        }
        return GermanRuleChoiceError.unrelatedWord;
      case GermanCompetencyId.directSpeechPunctuation:
        if (answer.startsWith('„')) {
          if (answer.contains('.“')) return GermanRuleChoiceError.speechAfterMultiple;
          return GermanRuleChoiceError.speechAfterComma;
        }
        if (answer.contains('“!') || answer.contains('“?') || answer.contains('“.')) {
          return GermanRuleChoiceError.speechEndAndIntroducer;
        }
        return GermanRuleChoiceError.speechIntroducer;
      default: return null;
    }
  }

  static (String,String,String)? guidance(GermanRuleChoiceError? error) => switch(error) {
    GermanRuleChoiceError.unrelatedWord => (
      'Das gewählte Wort ist kein geeignetes Prüfwort.',
      'Ähnliche Buchstaben oder Laute allein machen Wörter nicht verwandt.',
      'Prüfe, ob beide Wörter dieselbe Bedeutung bzw. denselben Wortstamm haben. Hilft dir die verwandte Form wirklich bei der unsicheren Stelle?'),
    GermanRuleChoiceError.unchangedWord => (
      'Das Wort bleibt in deiner Wahl unverändert.',
      'Der unsichere Laut steht noch am Wortende.',
      'Suche eine verwandte Form, bei der hinter dem unsicheren letzten Laut ein Selbstlaut folgt. Sprich beide Formen langsam.'),
    GermanRuleChoiceError.compoundBoundary => (
      'Die gewählte Zusammensetzung macht den letzten Laut nicht deutlich.',
      'Prüfe, welcher Laut direkt auf die unsichere Stelle folgt.',
      'Eine Zusammensetzung ist nicht immer ein gutes Prüfwort. Suche eine Wortform, in der direkt nach dem unsicheren Laut ein Selbstlaut steht.'),
    GermanRuleChoiceError.articleOnly => (
      'Nur der Artikel würde sich ändern, nicht der unsichere Laut.',
      'Verändere die Form des Wortes selbst.',
      'Sprich eine verwandte, längere Wortform und prüfe, ob der letzte Mitlaut darin vor einem Selbstlaut hörbar wird.'),
    GermanRuleChoiceError.fasterSpeech => (
      'Schnelleres Sprechen macht den letzten Laut nicht zuverlässiger.',
      'Sprich das Wort langsam und verändere seine Form.',
      'Verlängere das Wort so, dass nach dem unsicheren Laut noch ein Selbstlaut folgt, und vergleiche beim Sprechen.'),
    GermanRuleChoiceError.chosenPeriod => (
      'Prüfe, ob ein Punkt hier zur Absicht des Satzes passt.',
      'Lies den Satz so, wie er gemeint ist.',
      'Überlege, ob jemand nur etwas mitteilt, eine Antwort erwartet oder etwas besonders nachdrücklich ruft.'),
    GermanRuleChoiceError.chosenQuestionMark => (
      'Prüfe, ob hier wirklich eine Antwort erwartet wird.',
      'Achte beim Lesen auf die Absicht des Satzes.',
      'Stelle dir vor, jemand sagt den Satz zu dir. Sollst du darauf antworten oder etwas anderes tun?'),
    GermanRuleChoiceError.chosenExclamation => (
      'Prüfe, ob hier besonderer Nachdruck gemeint ist.',
      'Achte darauf, wie der Satz gesprochen werden soll.',
      'Unterscheide einen nachdrücklichen Ruf, eine neutrale Mitteilung und eine Frage. Welches Satzende passt dazu?'),
    GermanRuleChoiceError.chosenStatement => (
      'Prüfe, ob dieser Satz wirklich nur etwas mitteilt.',
      'Überlege, was die sprechende Person erreichen möchte.',
      'Prüfe Wortstellung, Satzende und Absicht gemeinsam. Will jemand etwas mitteilen, eine Antwort oder eine Handlung?'),
    GermanRuleChoiceError.chosenQuestion => (
      'Prüfe, ob die sprechende Person eine Antwort wissen möchte.',
      'Lies den Satz mit seiner tatsächlichen Betonung.',
      'Achte auf Fragewörter, Wortstellung und Satzzeichen. Vergleiche diese Merkmale mit der Satzart, die du gewählt hast.'),
    GermanRuleChoiceError.chosenCommand => (
      'Prüfe, ob jemand wirklich zu einer Handlung aufgefordert wird.',
      'Überlege, was die angesprochene Person tun soll.',
      'Lies den Satz genau. Achte auf die Absicht und die Verbform, statt nur auf ein einzelnes Wort oder Zeichen.'),
    GermanRuleChoiceError.speechIntroducer => (
      'Prüfe den Übergang vom Begleitsatz zur wörtlichen Rede.',
      'Wo endet der vorangestellte Begleitsatz und wo beginnt das Gesagte?',
      'Kontrolliere zuerst das Zeichen zwischen Begleitsatz und wörtlicher Rede. Prüfe danach die Anführungszeichen.'),
    GermanRuleChoiceError.speechEndAndIntroducer => (
      'Prüfe sowohl den Übergang zur Rede als auch ihr Satzende.',
      'Unterscheide Begleitsatz und gesprochenen Satz.',
      'Kontrolliere das Zeichen vor der Rede und die Lage des Satzendzeichens im Verhältnis zu den Anführungszeichen.'),
    GermanRuleChoiceError.speechAfterComma => (
      'Das Zeichen zwischen wörtlicher Rede und Begleitsatz fehlt.',
      'Achte auf den Übergang nach den schließenden Anführungszeichen.',
      'Prüfe, wie ein nachgestellter Begleitsatz an die Rede angeschlossen wird. Lies die Stelle nach dem Schlusszeichen genau.'),
    GermanRuleChoiceError.speechAfterMultiple => (
      'Prüfe das Satzende der Rede und den Anschluss des Begleitsatzes.',
      'Der Begleitsatz steht hier nach dem gesprochenen Satz.',
      'Unterscheide eine Aussage von einer Frage oder einem Ausruf in der Rede. Kontrolliere danach das notwendige Zeichen zum Begleitsatz.'),
    null => null,
  };
}
