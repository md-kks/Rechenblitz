import 'german_competency.dart';
import 'german_task.dart';

/// Describes the actually chosen distractor, not a diagnosis of a child.
enum GermanRuleChoiceError {
  unrelatedWord, unchangedWord, compoundBoundary, articleOnly, fasterSpeech,
  chosenPeriod, chosenQuestionMark, chosenExclamation,
  chosenStatement, chosenQuestion, chosenCommand,
  speechIntroducer, speechEndAndIntroducer, speechAfterComma, speechAfterMultiple,
  readingStart, readingMiddle, readingEnd, readingSeveral,
  familyTopic, familyEnding, familyMixed, familyUnrelated,
  compoundFirst, compoundMiddle, compoundLast, compoundHead, compoundRelation, compoundModifier,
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
        GermanCompetencyId.wordRecognition,
        GermanCompetencyId.wordFamilies,
        GermanCompetencyId.compoundWords,
      ].contains(task.competencyId);

  static bool isLexical(GermanTask task) => appliesTo(task) &&
      const <GermanCompetencyId>[
        GermanCompetencyId.wordRecognition, GermanCompetencyId.wordFamilies, GermanCompetencyId.compoundWords,
      ].contains(task.competencyId);

  static GermanRuleChoiceError? classify(GermanTask task, String answer) {
    if (!appliesTo(task) || task.accepts(answer) || !task.choices.contains(answer)) return null;
    switch(task.competencyId) {
      case GermanCompetencyId.wordRecognition:
        // Identify the portion of the written contrast, not the child's
        // unseen recognition process. Never include the target letters.
        final expected=task.acceptedAnswers.single.toLowerCase();
        final selected=answer.toLowerCase();
        var prefix=0;
        while(prefix<expected.length && prefix<selected.length && expected[prefix]==selected[prefix]) { prefix++; }
        var suffix=0;
        while(suffix<expected.length-prefix && suffix<selected.length-prefix &&
            expected[expected.length-1-suffix]==selected[selected.length-1-suffix]) { suffix++; }
        final changedExpected=expected.length-prefix-suffix;
        final changedSelected=selected.length-prefix-suffix;
        if (prefix==0 && suffix>0 && changedExpected<=1 && changedSelected<=1) return GermanRuleChoiceError.readingStart;
        if (suffix==0 && prefix>0 && changedExpected<=1 && changedSelected<=1) return GermanRuleChoiceError.readingEnd;
        if (prefix>0 && suffix>0) return GermanRuleChoiceError.readingMiddle;
        return GermanRuleChoiceError.readingSeveral;
      case GermanCompetencyId.wordFamilies:
        if (answer.contains(' · ')) return GermanRuleChoiceError.familyMixed;
        if (task.id=='g2-word-family-drive') return GermanRuleChoiceError.familyEnding;
        if ((task.id=='g2-word-family-play' && answer=='Lesebuch') ||
            (task.id=='g2-word-family-read' && answer=='Spielplatz')) return GermanRuleChoiceError.familyUnrelated;
        return GermanRuleChoiceError.familyTopic;
      case GermanCompetencyId.compoundWords:
        if (answer.contains(' + ')) {
          final actual=answer.split(' + ');
          final expected=task.acceptedAnswers.single.split(' + ');
          if (actual.length==expected.length) {
            final mismatch=<int>[for(var i=0;i<actual.length;i++) if(actual[i]!=expected[i]) i];
            if (mismatch.length==1) {
              if(mismatch.single==0) return GermanRuleChoiceError.compoundFirst;
              if(mismatch.single==actual.length-1) return GermanRuleChoiceError.compoundLast;
              return GermanRuleChoiceError.compoundMiddle;
            }
          }
        }
        if (task.id=='g4-compound-bike-workshop' && answer=='Werkstatt aus Fahrrädern') return GermanRuleChoiceError.compoundRelation;
        if (task.id=='g4-compound-bike-workshop' || task.id=='g4-compound-children-book-author' ||
            task.id=='g4-compound-school-library-card') return GermanRuleChoiceError.compoundHead;
        return GermanRuleChoiceError.compoundModifier;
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
    GermanRuleChoiceError.readingStart => (
      'Das gewählte Wort unterscheidet sich am Anfang.',
      'Lies von links nach rechts. Achte diesmal besonders auf den Wortanfang.',
      'Sprich den ersten Laut des gewählten Wortes. Vergleiche die Wortanfänge aller Möglichkeiten und prüfe, welches gelesene Wort zum Bild passt.'),
    GermanRuleChoiceError.readingMiddle => (
      'Das gewählte Wort unterscheidet sich in der Mitte.',
      'Lies das ganze Wort. Bleibe nicht beim Anfang stehen.',
      'Lies jedes Wort langsam in Sprechsilben. Unterscheide die Buchstaben in der Mitte und vergleiche die Bedeutung mit dem Bild.'),
    GermanRuleChoiceError.readingEnd => (
      'Das gewählte Wort unterscheidet sich am Ende.',
      'Lies von links nach rechts bis zum letzten Buchstaben.',
      'Vergleiche bei den ähnlich beginnenden Wörtern jedes Wortende. Sprich danach das ganze Wort und prüfe, ob es zum Bild passt.'),
    GermanRuleChoiceError.readingSeveral => (
      'Das gewählte Wort unterscheidet sich an mehreren Stellen.',
      'Lies von links nach rechts und prüfe Anfang, Mitte und Ende.',
      'Sprich die Wörter langsam in Silben und vergleiche auch ihre Länge. Überlege erst nach dem vollständigen Lesen, welches zum Bild passt.'),
    GermanRuleChoiceError.familyTopic => (
      'Ein Wort kann thematisch passen und trotzdem einen anderen Wortstamm haben.',
      'Achte darauf, welche Wortteile wirklich verwandt sind.',
      'Vergleiche die Bedeutung und die Wortstämme. Zwei Dinge können zusammenpassen, ohne zur selben Wortfamilie zu gehören.'),
    GermanRuleChoiceError.familyEnding => (
      'Gleiche Wortendungen allein machen Wörter nicht verwandt.',
      'Prüfe den Wortstamm statt nur die Endung.',
      'Trenne bei den Wörtern Stamm und Endung gedanklich. Welche Wortstämme haben dieselbe Grundbedeutung?'),
    GermanRuleChoiceError.familyMixed => (
      'In dieser Gruppe ist ein Wort nicht Teil derselben Wortfamilie.',
      'Lies alle Wörter einer Gruppe. Ähnlicher Klang allein reicht nicht.',
      'Prüfe bei jedem Wort den Wortstamm und seine Bedeutung. Suche eine Gruppe, in der alle Wörter wirklich verwandt sind.'),
    GermanRuleChoiceError.familyUnrelated => (
      'Das gewählte Wort gehört nicht zur gesuchten Wortfamilie.',
      'Vergleiche den Wortstamm und die Bedeutung.',
      'Suche den gemeinsamen Wortstamm. Prüfe, ob das Wort eine verwandte Bedeutung hat und nicht bloß ein anderes Ding bezeichnet.'),
    GermanRuleChoiceError.compoundFirst => (
      'Der erste Wortteil deiner Zerlegung passt nicht.',
      'Lies das zusammengesetzte Wort vom Anfang bis zur nächsten Wortgrenze.',
      'Vergleiche die ersten Teile der möglichen Zerlegungen. Prüfe, welcher Wortteil in Schreibweise und Bedeutung zum ganzen Wort passt.'),
    GermanRuleChoiceError.compoundMiddle => (
      'Der mittlere Wortteil deiner Zerlegung passt nicht.',
      'Prüfe den Teil zwischen Anfang und Ende des Wortes.',
      'Sprich das ganze Wort und trenne seine Bedeutungsbausteine. Vergleiche danach besonders den mittleren Teil.'),
    GermanRuleChoiceError.compoundLast => (
      'Der letzte Wortteil deiner Zerlegung passt nicht.',
      'Lies das Ende des zusammengesetzten Wortes genau.',
      'Überlege, was für ein Gegenstand oder Wesen mit dem ganzen Wort gemeint ist. Der letzte Wortteil benennt meistens diese Grundbedeutung.'),
    GermanRuleChoiceError.compoundHead => (
      'Diese Wahl trifft die Grundbedeutung des zusammengesetzten Nomens nicht.',
      'Achte darauf, was der Gegenstand oder die Person hauptsächlich ist.',
      'Lies den letzten bedeutungstragenden Teil. Prüfe dann, wie die vorderen Wortteile dessen Bedeutung genauer bestimmen.'),
    GermanRuleChoiceError.compoundRelation => (
      'Diese Erklärung beschreibt den Zusammenhang der Wortteile nicht richtig.',
      'Überlege, wie die beiden Wortteile inhaltlich zusammengehören.',
      'Prüfe, ob die vorderen Wortteile dem letzten Teil eine Aufgabe, Herkunft, Verwendung oder andere Eigenschaft geben.'),
    GermanRuleChoiceError.compoundModifier => (
      'Die Grundbedeutung passt, aber der bestimmende Wortteil stimmt nicht.',
      'Achte darauf, wofür oder für wen das zusammengesetzte Wort steht.',
      'Vergleiche die vorderen Teile der Wahlwörter mit der gegebenen Erklärung. Prüfe, welcher die Grundbedeutung genau ergänzt.'),
    null => null,
  };
}
