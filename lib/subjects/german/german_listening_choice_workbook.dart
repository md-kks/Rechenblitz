import 'german_competency.dart';
import 'german_task.dart';

/// The subtype describes the submitted distractor, not a diagnosis of a child.
enum GermanListeningChoiceError {
  voiceContrast, fricativeVoice, mouthPlace, vowelContrast, otherSound,
  color, place, amount, animal,
  interruption, notListening, unfriendly, guessing,
  retellOrder, retellCore, retellEnding, retellResolution,
  presentationTopic, presentationOrder, presentationClarity, missingContent,
  noReason, selfAssertion, insult, unrelated,
  wrongTime, wrongMessage, mentionedDetail,
}

class GermanListeningChoiceWorkbook {
  const GermanListeningChoiceWorkbook._();

  static bool appliesTo(GermanTask task) =>
      task.interaction == GermanTaskInteraction.listeningChoice &&
      task.requiresSpeech && task.accessiblePrompt == null &&
      task.prompt != task.spokenText &&
      task.choices.length == 3 && task.choices.toSet().length == 3 &&
      task.acceptedAnswers.length == 1;

  // Original catalogue distractor order (never presentation order).
  // Entries describe only the authored response, not inferred hidden intent.
  static const _errors = <String, List<GermanListeningChoiceError>>{
    'g1-listen-dog': [GermanListeningChoiceError.place, GermanListeningChoiceError.place],
    'g1-listen-blue-bag': [GermanListeningChoiceError.color, GermanListeningChoiceError.color],
    'g1-listen-playground': [GermanListeningChoiceError.place, GermanListeningChoiceError.place],
    'g1-listen-two-apples': [GermanListeningChoiceError.amount, GermanListeningChoiceError.amount],
    'g1-listen-red-pencil': [GermanListeningChoiceError.color, GermanListeningChoiceError.color],
    'g1-listen-cat': [GermanListeningChoiceError.animal, GermanListeningChoiceError.animal],
    'g1-talk-raise-hand': [GermanListeningChoiceError.interruption, GermanListeningChoiceError.notListening],
    'g1-talk-ask-politely': [GermanListeningChoiceError.unfriendly, GermanListeningChoiceError.notListening],
    'g1-talk-take-turns': [GermanListeningChoiceError.interruption, GermanListeningChoiceError.notListening],
    'g1-talk-wait-turn': [GermanListeningChoiceError.interruption, GermanListeningChoiceError.notListening],
    'g1-talk-listen': [GermanListeningChoiceError.notListening, GermanListeningChoiceError.interruption],
    'g1-talk-clarify': [GermanListeningChoiceError.unfriendly, GermanListeningChoiceError.guessing],
    'g2-retell-scarf': [GermanListeningChoiceError.retellOrder, GermanListeningChoiceError.retellOrder],
    'g2-retell-seed': [GermanListeningChoiceError.retellCore, GermanListeningChoiceError.retellCore],
    'g2-retell-bike': [GermanListeningChoiceError.retellEnding, GermanListeningChoiceError.retellEnding],
    'g2-retell-trip': [GermanListeningChoiceError.retellOrder, GermanListeningChoiceError.retellOrder],
    'g2-retell-important': [GermanListeningChoiceError.retellCore, GermanListeningChoiceError.retellCore],
    'g2-retell-ending': [GermanListeningChoiceError.retellEnding, GermanListeningChoiceError.retellEnding],
    'g3-retell-missed-bus': [GermanListeningChoiceError.retellResolution, GermanListeningChoiceError.retellOrder],
    'g3-retell-project-sequence': [GermanListeningChoiceError.retellOrder, GermanListeningChoiceError.retellOrder],
    'g3-present-opening': [GermanListeningChoiceError.presentationTopic, GermanListeningChoiceError.presentationOrder],
    'g3-present-order': [GermanListeningChoiceError.presentationOrder, GermanListeningChoiceError.presentationOrder],
    'g3-present-clear': [GermanListeningChoiceError.presentationClarity, GermanListeningChoiceError.missingContent],
    'g3-present-topic': [GermanListeningChoiceError.presentationTopic, GermanListeningChoiceError.presentationTopic],
    'g3-present-three-parts': [GermanListeningChoiceError.presentationOrder, GermanListeningChoiceError.presentationOrder],
    'g3-present-audience': [GermanListeningChoiceError.presentationOrder, GermanListeningChoiceError.missingContent],
    'g4-discuss-reason': [GermanListeningChoiceError.noReason, GermanListeningChoiceError.selfAssertion],
    'g4-discuss-disagree': [GermanListeningChoiceError.insult, GermanListeningChoiceError.notListening],
    'g4-discuss-connect': [GermanListeningChoiceError.unrelated, GermanListeningChoiceError.notListening],
    'g4-discuss-schoolyard': [GermanListeningChoiceError.noReason, GermanListeningChoiceError.selfAssertion],
    'g4-discuss-counterargument': [GermanListeningChoiceError.noReason, GermanListeningChoiceError.insult],
    'g4-discuss-build-on': [GermanListeningChoiceError.unrelated, GermanListeningChoiceError.notListening],
    'g4-listen-mainidea-food-donation': [GermanListeningChoiceError.mentionedDetail,GermanListeningChoiceError.wrongMessage],
    'g4-listen-mainidea-weather': [GermanListeningChoiceError.wrongMessage, GermanListeningChoiceError.wrongTime],
    'g4-listen-mainidea-museum': [GermanListeningChoiceError.wrongMessage, GermanListeningChoiceError.wrongMessage],
    'g4-listen-mainidea-homework': [GermanListeningChoiceError.wrongMessage, GermanListeningChoiceError.wrongMessage],
    'g4-listen-mainidea-trip': [GermanListeningChoiceError.wrongMessage, GermanListeningChoiceError.wrongMessage],
    'g4-listen-mainidea-library': [GermanListeningChoiceError.wrongMessage, GermanListeningChoiceError.wrongMessage],
    'g4-listen-mainidea-sports': [GermanListeningChoiceError.wrongMessage, GermanListeningChoiceError.wrongTime],
  };

  static GermanListeningChoiceError? classify(GermanTask task, String answer) {
    if (!appliesTo(task) || task.accepts(answer) || !task.choices.contains(answer)) return null;
    if (task.competencyId == GermanCompetencyId.letterSoundMatch) {
      final pair = {task.acceptedAnswers.single, answer};
      if (const [ {'B','P'}, {'D','T'}, {'G','K'} ]
          .any((contrast) => contrast.containsAll(pair))) {
        return GermanListeningChoiceError.voiceContrast;
      }
      if (const {'F','W'}.containsAll(pair)) return GermanListeningChoiceError.fricativeVoice;
      if (pair.every(const {'A','E','I','O','U'}.contains)) return GermanListeningChoiceError.vowelContrast;
      if (const [ {'M','N'}, {'B','D'}, {'P','T'}, {'K','T'}, {'G','B'}, {'L','N'} ]
          .any((contrast) => contrast.containsAll(pair))) return GermanListeningChoiceError.mouthPlace;
      return GermanListeningChoiceError.otherSound;
    }
    final distractors = task.choices.where((value) => !task.accepts(value)).toList();
    final index = distractors.indexOf(answer);
    final types = _errors[task.id];
    return types != null && index >= 0 && index < types.length ? types[index] : null;
  }

  /// Upper feedback and the two distinct support stages are derived only from
  /// the observed wrong option. No answer string, actual first letter or
  /// transcript is included in this guidance.
  static (String, String, String)? guidance(GermanListeningChoiceError? error) => switch(error) {
    GermanListeningChoiceError.voiceContrast => (
      'Diese beiden Laute klingen ähnlich. Achte auf den Luftstoß.', 'Hör auf den Beginn und achte beim Nachsprechen auf den Luftstoß.',
      'Halte beim Sprechen die Hand vor den Mund. Vergleiche den Luftstoß des ersten Lauts mit dem Laut des gewählten Buchstabens.'),
    GermanListeningChoiceError.fricativeVoice => (
      'Diese beiden Laute klingen ähnlich. Achte auf den Stimmklang.', 'Verlängere den ersten Laut beim Nachsprechen und spüre, ob deine Stimme mitschwingt.',
      'Lege beim leisen Nachsprechen zwei Finger an den Hals. Vergleiche, ob der gewählte Laut genauso klingt und schwingt.'),
    GermanListeningChoiceError.mouthPlace => (
      'Prüfe, wo der erste Laut im Mund entsteht.', 'Sprich das gehörte Wort langsam nach und achte auf Lippen und Zunge.',
      'Vergleiche, wo Lippen oder Zunge den ersten Laut bilden, mit dem gewählten Buchstabenlaut.'),
    GermanListeningChoiceError.vowelContrast => (
      'Der erste Selbstlaut passt noch nicht.', 'Hör nur auf den ersten Laut. Sprich ihn langsam nach.',
      'Achte beim Nachsprechen des ersten Selbstlauts darauf, wie weit und wie rund dein Mund geöffnet ist.'),
    GermanListeningChoiceError.otherSound => (
      'Der gewählte Buchstabe passt noch nicht zum ersten Laut.', 'Hör den Wortanfang und sprich ihn nach.',
      'Sprich das Wort langsam und halte vor dem zweiten Laut an. Vergleiche den ersten Laut mit dem gewählten Buchstaben.'),
    GermanListeningChoiceError.color => ('Die Farbe passt noch nicht.', 'Hör noch einmal auf die Farbangabe.', 'Achte beim Hören darauf, welche Farbe direkt beim gesuchten Gegenstand genannt wird.'),
    GermanListeningChoiceError.place => ('Der gewählte Ort passt noch nicht.', 'Hör auf den Ort oder die Richtung.', 'Frage beim Hören: Wo ist die Person oder das Tier, oder wohin geht es?'),
    GermanListeningChoiceError.amount => ('Die gewählte Anzahl passt noch nicht.', 'Hör noch einmal auf das Zahlwort.', 'Sprich das gehörte Zahlwort nach und zeige die Anzahl mit deinen Fingern.'),
    GermanListeningChoiceError.animal => ('Das gewählte Tier passt noch nicht.', 'Hör auf das Wort, das das Tier bezeichnet.', 'Wiederhole den Satz im Kopf und achte darauf, wer darin etwas tut.'),
    GermanListeningChoiceError.interruption => ('Diese Reaktion unterbricht das Gespräch.', 'Überlege, wie jedes Kind zu Wort kommen kann.', 'Stell dir vor, du erzählst selbst etwas: Was hilft dir, deinen Gedanken zu Ende zu sagen?'),
    GermanListeningChoiceError.notListening => ('Diese Reaktion zeigt kein aufmerksames Zuhören.', 'Überlege, wie du dem anderen Kind Aufmerksamkeit zeigen kannst.', 'Versuche dich in die Situation hineinzuversetzen: Wie könnt ihr euch gegenseitig besser verstehen?'),
    GermanListeningChoiceError.unfriendly => ('Diese Reaktion hilft dem anderen Kind nicht freundlich weiter.', 'Überlege, wie eine höfliche Reaktion klingen könnte.', 'Stell dir vor, jemand spricht so zu dir. Welche Art zu fragen oder zu antworten hilft euch beiden?'),
    GermanListeningChoiceError.guessing => ('Raten kann zu Missverständnissen führen.', 'Was kannst du tun, wenn dir ein Teil der Erklärung fehlt?', 'Überlege, wie du freundlich sicherstellen kannst, dass du den Gedanken des anderen Kindes richtig verstanden hast.'),
    GermanListeningChoiceError.retellOrder => ('Die Reihenfolge passt nicht zur Geschichte.', 'Hör noch einmal auf Anfang, Mitte und Schluss.', 'Achte beim Hören auf Signalwörter und prüfe, welches Ereignis vor dem nächsten passiert.'),
    GermanListeningChoiceError.retellCore => ('Diese Kurzfassung enthält nicht den Kern der Geschichte.', 'Hör darauf, was den Personen wirklich passiert.', 'Überlege nach dem Hören: Was war das wichtigste Ereignis, und wie ging es aus?'),
    GermanListeningChoiceError.retellEnding => ('Dieser Schluss passt nicht zur gehörten Geschichte.', 'Hör noch einmal besonders auf das Ende.', 'Prüfe, was zuletzt passiert und wie die Geschichte damit abgeschlossen wird.'),
    GermanListeningChoiceError.retellResolution => ('Diese Nacherzählung passt nicht zur Lösung des Problems.', 'Hör auf das Problem und darauf, was die Person anschließend tut.', 'Fasse zunächst in eigenen Worten zusammen, was schiefgeht und wie die Person damit umgeht.'),
    GermanListeningChoiceError.presentationTopic => ('Dieser Einstieg macht das Thema nicht klar.', 'Überlege, was die Zuhörenden am Anfang wissen müssen.', 'Hör den Auftrag erneut. Prüfe, ob die Einleitung den Gegenstand des Vortrags verständlich nennt.'),
    GermanListeningChoiceError.presentationOrder => ('Dieser Aufbau hilft den Zuhörenden noch nicht.', 'Überlege, welche Schritte einen Vortrag verständlich gliedern.', 'Denk an Anfang, Erklärung und Abschluss. Prüfe, ob die gewählte Gliederung einen roten Faden ergibt.'),
    GermanListeningChoiceError.presentationClarity => ('So können die Zuhörenden schwer folgen.', 'Überlege, wie du Informationen verständlich erklären kannst.', 'Stell dir vor, du hörst das Thema zum ersten Mal. Was hilft dir, Schritt für Schritt zu folgen?'),
    GermanListeningChoiceError.missingContent => ('Wichtige Informationen würden bei dieser Wahl fehlen.', 'Hör noch einmal darauf, was die Zuhörenden wissen sollen.', 'Prüfe, ob alle für den Auftrag wichtigen Schritte oder Punkte erklärt werden.'),
    GermanListeningChoiceError.noReason => ('Diese Antwort enthält noch keinen nachvollziehbaren Grund.', 'Unterscheide eine Meinung von ihrer Begründung.', 'Frage nach dem Warum: Erklärt der Beitrag wirklich, weshalb die Person so denkt?'),
    GermanListeningChoiceError.selfAssertion => ('Die eigene Überzeugung allein ist keine Begründung.', 'Überlege, welcher Grund auch für andere verständlich wäre.', 'Prüfe, ob der Beitrag einen sachlichen Zusammenhang erklärt statt nur zu behaupten, recht zu haben.'),
    GermanListeningChoiceError.insult => ('Diese Antwort bleibt nicht sachlich und freundlich.', 'Überlege, wie du einer Idee widersprechen kannst, ohne das Kind anzugreifen.', 'Trenne die Person von ihrer Meinung. Prüfe, ob der Widerspruch einen nachvollziehbaren Grund nennt.'),
    GermanListeningChoiceError.unrelated => ('Diese Antwort knüpft nicht an den gehörten Beitrag an.', 'Höre den Vorschlag noch einmal und bleibe bei seinem Thema.', 'Prüfe, ob die Antwort den Gedanken des anderen Kindes aufgreift und sinnvoll ergänzt.'),
    GermanListeningChoiceError.wrongTime => ('Die gewählte Zeitangabe passt nicht zur Ansage.', 'Hör auf Änderungen und unveränderte Zeiten.', 'Unterscheide, was laut Ansage geändert wird und was wie geplant bleibt.'),
    GermanListeningChoiceError.mentionedDetail => ('Die Angabe wurde genannt, ist aber nicht die Hauptnachricht.', 'Hör auf den wichtigsten Auftrag. Eine richtige Einzelheit ist noch keine Kernaussage.', 'Überlege, welche Nachricht du jemandem weitergeben müsstest, der die Ansage nicht gehört hat. Prüfe, welche Wahl diesen ganzen Gedanken enthält.'),
    GermanListeningChoiceError.wrongMessage => ('Die gewählte Aussage passt nicht zur Hauptinformation.', 'Hör darauf, worum es bei der Ansage insgesamt geht.', 'Fasse nach dem Hören den wichtigsten Auftrag oder die wichtigste Nachricht in einem kurzen Satz zusammen.'),
    null => null,
  };
}
