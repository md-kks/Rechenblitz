import 'german_competency.dart';
import 'german_strong_participle_evidence.dart';
import 'german_verb_person_evidence.dart';
import 'german_plural_umlaut_evidence.dart';
import 'german_final_consonant_evidence.dart';
import 'german_compound_error.dart';
import 'german_basic_word_workbook.dart';
import 'german_alphabetical_workbook.dart';
import 'german_sentence_order_workbook.dart';
import 'german_sequence_workbook.dart';
import 'german_listening_order_workbook.dart';
import 'german_direct_speech_template.dart';
import 'german_spelling_transform.dart';
import 'german_verb_gap.dart';
import 'german_competency_catalog.dart';
import 'german_foundation_diagnostics.dart';
import 'german_mistake_kind.dart';
import 'german_task.dart';
import 'german_rule_choice_workbook.dart';
import 'german_writing_workbook.dart';
import 'german_listening_choice_workbook.dart';

class GermanSupportCatalog {
  const GermanSupportCatalog._();

  // A diagnostic suggestion, not a claim that the prerequisite is missing.
  // Never reveals the answer to the current task.
  static String? foundationalHintForTask(
    GermanTask task, {
    GermanMistakeKind? mistakeKind,
  }) {
    if (mistakeKind == null) return null;
    final prerequisites = GermanCompetencyCatalog.definition(task.competencyId)
        .prerequisites
        .where((id) => GermanFoundationDiagnostics.relevant(mistakeKind, id));
    if (prerequisites.isEmpty) return null;
    final first = prerequisites.first;
    final label = GermanCompetencyCatalog.definition(first).label;
    return 'Prüfe zuerst den Baustein „$label“: ${firstHint(first)}';
  }

  static String firstHint(GermanCompetencyId id) => switch (id) {
    GermanCompetencyId.letterSoundMatch =>
      'Sprich den Laut langsam. Welcher Buchstabe klingt genauso?',
    GermanCompetencyId.vowelConsonantRecognition =>
      'Selbstlaute kannst du lang sprechen: a, e, i, o, u.',
    GermanCompetencyId.alphabeticalOrder =>
      'Vergleiche zuerst den ersten Buchstaben der Wörter.',
    GermanCompetencyId.syllableSegmentation =>
      'Sprich das Wort langsam und klatsche bei jeder Sprechsilbe.',
    GermanCompetencyId.wordBuilding =>
      'Sprich die Teile nacheinander und ziehe sie dann zusammen.',
    GermanCompetencyId.wordFamilies =>
      'Suche den Wortstamm, der in beiden Wörtern wiederkommt.',
    GermanCompetencyId.nounArticle =>
      'Probiere der, die und das vor dem Nomen. Was klingt richtig?',
    GermanCompetencyId.singularPlural =>
      'Sag zuerst „ein …“ und dann „viele …“.',
    GermanCompetencyId.adjectiveRecognition =>
      'Frage: Wie ist etwas? Das beschreibende Wort ist das Adjektiv.',
    GermanCompetencyId.verbRecognition =>
      'Frage: Was tut jemand? Das Tätigkeitswort ist das Verb.',
    GermanCompetencyId.verbInflection =>
      'Schau zuerst, wer handelt. Passe die Verbform an diese Person an.',
    GermanCompetencyId.sentenceWordOrder =>
      'Beginne mit der Person oder Sache und frage dann: Was passiert?',
    GermanCompetencyId.sentencePunctuation =>
      'Überlege: Ist der Satz eine Aussage, eine Frage oder ein Ausruf?',
    GermanCompetencyId.sentenceTypes =>
      'Achte darauf, ob etwas gesagt, gefragt oder verlangt wird.',
    GermanCompetencyId.wordRecognition =>
      'Lies das Wort in kleinen Teilen oder Silben und füge sie zusammen.',
    GermanCompetencyId.sentenceComprehension =>
      'Suche zuerst: Wer kommt im Satz vor? Was tut diese Person oder Sache?',
    GermanCompetencyId.textInformation =>
      'Lies die Frage zuerst und suche dann genau die passende Textstelle.',
    GermanCompetencyId.listeningComprehension =>
      'Hör noch einmal und achte nur auf das gesuchte Schlüsselwort.',
    GermanCompetencyId.conversationRules =>
      'Überlege: Wer spricht gerade, und wie kannst du zeigen, dass du zuhörst?',
    GermanCompetencyId.oralRetelling =>
      'Suche zuerst Anfang, wichtiges Ereignis und Schluss der Geschichte.',
    GermanCompetencyId.sentenceWriting =>
      'Beginne groß, ordne die Wörter sinnvoll und denke an das Satzzeichen.',
    GermanCompetencyId.spellingStrategies =>
      'Prüfe das Wort: Kannst du es verlängern oder ein verwandtes Wort finden?',
    GermanCompetencyId.dictionarySkills =>
      'Suche nach der Grundform und vergleiche die Buchstaben von links nach rechts.',
    GermanCompetencyId.compoundWords =>
      'Zerlege das lange Wort in bekannte Wörter und prüfe ihre Bedeutung.',
    GermanCompetencyId.subjectPredicate =>
      'Frage zuerst „Wer oder was?“ und suche danach das Verb als Prädikat.',
    GermanCompetencyId.sentenceConstituents =>
      'Nutze eine W-Frage und verschiebe den ganzen Satzteil probeweise.',
    GermanCompetencyId.verbTenses =>
      'Achte auf Zeitwörter wie heute oder gestern und passe die Verbform an.',
    GermanCompetencyId.readingInference =>
      'Suche mehrere Hinweise im Text. Die Antwort muss zu allen Hinweisen passen.',
    GermanCompetencyId.textSequence =>
      'Achte auf Wörter wie zuerst, danach, anschließend und zum Schluss.',
    GermanCompetencyId.textMainIdea =>
      'Frage dich: Welche Aussage fasst den ganzen Text zusammen, nicht nur ein Detail?',
    GermanCompetencyId.sentenceConnections =>
      'Prüfe die Beziehung: Grund, Folge, Gegensatz oder zeitliche Reihenfolge?',
    GermanCompetencyId.textRevision =>
      'Lies den Text noch einmal und prüfe Reihenfolge, Wiederholungen und genaue Wörter.',
    GermanCompetencyId.listeningMainIdeas =>
      'Hör auf das Thema und die wichtigste Botschaft statt auf einzelne Nebendetails.',
    GermanCompetencyId.presentationStructure =>
      'Plane einen klaren Anfang, wenige wichtige Punkte und einen kurzen Abschluss.',
    GermanCompetencyId.discussionReasoning =>
      'Greife den Beitrag auf und nenne einen verständlichen Grund für deine Meinung.',
    GermanCompetencyId.directSpeechPunctuation =>
      'Trenne Begleitsatz und wörtliche Rede und prüfe Doppelpunkt, Anführungszeichen und Satzzeichen.',
  };

  // A missing and an extra marking are different observed states, not
  // automatically the cause of the child's difficulty. Never name the answer.
  static String? _wordFamilyHint(
    GermanTask task,
    GermanMistakeKind? mistakeKind, {
    required bool second,
  }) {
    if (task.interaction != GermanTaskInteraction.tokenSelection ||
        task.competencyId != GermanCompetencyId.wordFamilies) {
      return null;
    }
    return switch (mistakeKind) {
      GermanMistakeKind.selectionMissing => second
          ? 'Gehe jedes noch unmarkierte Wort durch. Suche den gemeinsamen '
              'Stamm auch hinter einer Vorsilbe und prüfe seine Bedeutung.'
          : 'Schau bei den noch unmarkierten Wörtern nach verwandten '
              'Wörtern. Auch zusammengesetzte Wörter können dazugehören.',
      GermanMistakeKind.selectionExtra => second
          ? 'Prüfe jedes markierte Wort: Kannst du seine Bedeutung mit dem '
              'gesuchten Grundwort erklären? Ähnlicher Klang allein reicht nicht.'
          : 'Vergleiche die markierten Wörter mit dem Grundwort. Entferne '
              'Wörter, die nur ähnlich klingen oder aussehen.',
      GermanMistakeKind.selectionSwap ||
      GermanMistakeKind.selectionMixed => second
          ? 'Prüfe erst jedes markierte Wort auf seine Grundbedeutung. '
              'Suche danach bei den noch unmarkierten Wörtern nach Verwandten.'
          : 'Prüfe sowohl deine Markierungen als auch die noch '
              'unmarkierten Wörter. Gleiche Buchstaben allein genügen nicht.',
      _ => null,
    };
  }

  static String? _inlinePassageHint(
    GermanTask task,
    GermanMistakeKind? mistakeKind, {
    required bool second,
  }) {
    if (!task.usesInlinePassageMarking) return null;
    final missing = mistakeKind == GermanMistakeKind.selectionMissing;
    final extra = mistakeKind == GermanMistakeKind.selectionExtra;
    final mixed = mistakeKind == GermanMistakeKind.selectionSwap ||
        mistakeKind == GermanMistakeKind.selectionMixed;
    if (!missing && !extra && !mixed) return null;

    switch (task.competencyId) {
      case GermanCompetencyId.textInformation:
        if (missing) {
          return second
              ? 'Lies jede gesuchte Information einzeln. Prüfe, ob du '
                  'für jede davon eine passende Textstelle markiert hast.'
              : 'Welche gesuchte Information fehlt in deinen Markierungen?';
        }
        if (extra) {
          return second
              ? 'Vergleiche jede markierte Aussage mit der Frage. '
                  'Entferne Aussagen, die keine gesuchte Information enthalten.'
              : 'Lies deine Markierungen: Gehört jede davon zur Frage?';
        }
        return second
            ? 'Entferne zuerst nicht gefragte Angaben. Suche danach '
                'für jede noch offene Information eine passende Textstelle.'
            : 'Vergleiche die gefragten Informationen einzeln mit deinen Markierungen.';
      case GermanCompetencyId.readingInference:
        if (missing) {
          return second
              ? 'Lies die noch unmarkierten Sätze. Überlege für jeden, '
                  'wie er deine Schlussfolgerung stützen könnte.'
              : 'Suche noch einen Hinweis, der zu deiner Schlussfolgerung passt.';
        }
        if (extra) {
          return second
              ? 'Erkläre dir für jeden markierten Satz, warum er deine '
                  'Schlussfolgerung stützt. Ein bloßes Detail genügt nicht.'
              : 'Prüfe, ob jede Markierung wirklich ein Beleg ist.';
        }
        return second
            ? 'Trenne Belege von Nebendetails. Suche danach weitere '
                'Hinweise, die zusammen deine Schlussfolgerung stützen.'
            : 'Unterscheide Hinweise von bloßen Nebendetails und lies den Text noch einmal.';
      case GermanCompetencyId.textMainIdea:
        if (missing) {
          return second
              ? 'Fasse den Text in eigenen Worten zusammen. Suche noch '
                  'einen Satz, ohne den diese Zusammenfassung unvollständig wäre.'
              : 'Fehlt noch eine Aussage, die für die Kernaussage wichtig ist?';
        }
        if (extra) {
          return second
              ? 'Überlege bei jedem markierten Satz: Bliebe die '
                  'Kernaussage ohne diesen Satz erhalten? Ist er nur ein Nebendetail?'
              : 'Prüfe, ob jede Markierung zum Hauptgedanken gehört.';
        }
        return second
            ? 'Fasse den Hauptgedanken in eigenen Worten zusammen. '
                'Entferne Nebendetails und ergänze fehlende zentrale Aussagen.'
            : 'Vergleiche jede Markierung mit dem Hauptgedanken des ganzen Textes.';
      default:
        return null;
    }
  }

  static String? _inlineReadingHint(
    GermanTask task,
    GermanMistakeKind? mistakeKind, {
    required bool second,
  }) {
    if (!task.usesInlineSentenceMarking) return null;
    return switch (mistakeKind) {
      GermanMistakeKind.selectionMissing => second
          ? 'Lies jede Frage einzeln. Zeige im Satz auf eine Antwort '
              'und prüfe, ob du auch die andere Frage beantwortet hast.'
          : 'Lies die Frage noch einmal. Hast du für jedes Fragewort '
              'eine Textstelle markiert?',
      GermanMistakeKind.selectionExtra => second
          ? 'Prüfe jede markierte Stelle einzeln: Auf welche Frage '
              'antwortet sie? Entferne nur Markierungen ohne passende Frage.'
          : 'Lies nur die markierten Stellen. Beantwortet wirklich '
              'jede davon eine der Fragen?',
      GermanMistakeKind.selectionSwap ||
      GermanMistakeKind.selectionMixed => second
          ? 'Prüfe erst, welche Markierungen eine Frage beantworten. '
              'Suche danach für die noch offene Frage eine Textstelle.'
          : 'Eine Markierung kann fehlen und eine andere zu viel sein. '
              'Vergleiche jede Frage mit dem Satz.',
      _ => null,
    };
  }

  static String? _inlineGrammarHint(
    GermanTask task,
    GermanMistakeKind? mistakeKind, {
    required bool second,
  }) {
    if (!task.usesInlineGrammarMarking) return null;
    final completePredicate = task.instruction.contains('alle Teile') ||
        task.instruction.contains('vollständige');
    if (completePredicate) {
      return switch (mistakeKind) {
        GermanMistakeKind.selectionMissing => second
            ? 'Frage „Wer oder was?“. Suche dann die gebeugte Verbform. '
                'Lies bis zum Satzende: Gehört noch ein Verbteil dazu?'
            : 'Prüfe, ob du das Subjekt und wirklich alle Teile des '
                'Prädikats markiert hast. Verbteile können getrennt stehen.',
        GermanMistakeKind.selectionExtra => second
            ? 'Stelle zu jeder Markierung eine Frage: Wer oder was handelt? '
                'Welcher Teil gehört zum Verb? Zeit-, Orts- oder Objektangaben '
                'gehören nicht allein deshalb zum Prädikat.'
            : 'Prüfe jede markierte Stelle: Ist sie das Subjekt oder '
                'wirklich ein Teil des Verbs?',
        GermanMistakeKind.selectionSwap ||
        GermanMistakeKind.selectionMixed => second
            ? 'Suche erst mit der Frageprobe das Subjekt. Prüfe danach '
                'die gebeugte Verbform und alle dazugehörigen Verbteile. '
                'Entferne Markierungen, die zu keinem von beiden gehören.'
            : 'Prüfe deine Markierungen und suche zusätzlich, ob ein '
                'Teil des Prädikats an anderer Stelle im Satz fehlt.',
        _ => null,
      };
    }
    return switch (mistakeKind) {
      GermanMistakeKind.selectionMissing => second
          ? 'Frage zuerst „Wer oder was?“. Prüfe dann, was diese Person '
              'oder Sache tut oder was mit ihr geschieht. Markiere beides.'
          : 'Hast du sowohl das Subjekt als auch das Prädikat markiert?',
      GermanMistakeKind.selectionExtra => second
          ? 'Prüfe die markierten Satzteile einzeln. Antworten sie auf '
              '„Wer oder was?“ oder bilden sie das Prädikat? '
              'Andere Angaben kannst du unmarkiert lassen.'
          : 'Nicht jeder Satzteil gehört zu Subjekt oder Prädikat. '
              'Prüfe deine Markierungen mit der Frageprobe.',
      GermanMistakeKind.selectionSwap ||
      GermanMistakeKind.selectionMixed => second
          ? 'Suche zuerst mit „Wer oder was?“ den Satzgegenstand. '
              'Prüfe dann die Verbform. Entferne Markierungen, '
              'die weder zum Subjekt noch zum Prädikat gehören.'
          : 'Prüfe, welche deiner Markierungen wirklich Subjekt oder '
              'Prädikat sind und ob noch eines fehlt.',
      _ => null,
    };
  }

  static String? compoundHint(
    GermanTask task,
    GermanCompoundError? error, {
    required bool second,
  }) {
    if (!GermanCompoundAnalysis.appliesTo(task)) return null;
    return switch (error) {
      GermanCompoundError.incomplete => second
          ? 'Lies die Beschreibung noch einmal. Das letzte Grundwort '
              'benennt die Sache, die vorderen Teile beschreiben sie genauer. '
              'Welcher Teil deiner Beschreibung fehlt noch?'
          : 'Deine gewählten Teile sind in passender Reihenfolge. '
              'Prüfe, welcher Wortbaustein noch fehlt.',
      GermanCompoundError.order => second
          ? 'Bestimme zuerst die Sache, um die es geht. Ihr Grundwort '
              'steht am Ende. Setze die näher beschreibenden Teile davor.'
          : 'Die gewählten Bausteine passen zur Aufgabe. '
              'Prüfe ihre Reihenfolge und besonders das Grundwort.',
      GermanCompoundError.otherParts => second
          ? 'Vergleiche jeden Baustein mit der Beschreibung. '
              'Erkläre, was er zur Bedeutung beiträgt. Entferne unpassende '
              'Teile und suche danach die noch fehlenden.'
          : 'Nicht jeder gewählte Baustein gehört zu diesem Wort. '
              'Prüfe, welche Teile die beschriebene Sache benennen.',
      null => null,
    };
  }

  static String? directSpeechHint(
    GermanTask task,
    GermanDirectSpeechError? error, {
    required bool second,
  }) {
    final template = GermanDirectSpeechTemplate.forTask(task);
    if (template == null) return null;
    return switch (error) {
      GermanDirectSpeechError.incomplete => second
          ? 'Lies den ganzen Satz. Prüfe, wo der Redebegleitsatz steht '
              'und wo die wörtliche Rede beginnt und endet.'
          : 'Prüfe, ob du alle offenen Zeichenstellen ausgefüllt hast.',
      GermanDirectSpeechError.opening => second
          ? 'Schau auf den Begleitsatz vor der Rede: Er kündigt an, was '
              'gesagt wird. Welches Zeichen leitet die Rede ein?'
          : 'Prüfe zuerst die Zeichen zwischen Begleitsatz und Rede.',
      GermanDirectSpeechError.closing => template.beforeSpeech
          ? (second
              ? 'Frage dich, ob in der Rede etwas gefragt, ausgerufen '
                  'oder erzählt wird. Prüfe dann, wo die Rede endet.'
              : 'Prüfe, welches Satzzeichen zur Rede passt und wo ihre '
                  'schließenden Anführungszeichen stehen.')
          : (second
              ? 'Bei nachgestelltem Begleitsatz bleibt ein Frage- oder '
                  'Ausrufezeichen in der Rede. Ein Punkt der Rede entfällt. '
                  'Prüfe die Trennung zum Begleitsatz und dessen Satzende.'
              : 'Prüfe die Zeichen am Ende der Rede und den Übergang '
                  'zum nachgestellten Begleitsatz.'),
      GermanDirectSpeechError.transition => second
          ? 'Lies erst die wörtliche Rede, dann den nachgestellten '
              'Begleitsatz. Welches Zeichen trennt beide? Prüfe die '
              'Stelle direkt nach den schließenden Anführungszeichen.'
          : 'Prüfe, wie du die wörtliche Rede vom folgenden Begleitsatz trennst.',
      GermanDirectSpeechError.both => second
          ? 'Prüfe erst den Übergang vom Begleitsatz zur Rede. Lies danach '
              'die Rede selbst: Welches Zeichen passt zu ihrer Satzart, '
              'und wo endet sie?'
          : 'Prüfe beide Zeichenstellen getrennt: Beginn und Ende der Rede.',
      null => null,
    };
  }

  static String? spellingTransformHint(
    GermanTask task,
    GermanSpellingTransformError? error, {
    required bool second,
  }) {
    final transform = GermanSpellingTransform.forTask(task);
    if (transform == null || error == null) return null;
    if (transform.isPlural && error == GermanSpellingTransformError.incomplete) {
      return second
          ? 'Sag „viele“ und das ganze Wort. Klatsche die Silben und prüfe, ob du das Wort vollständig gebaut hast.'
          : 'Dein Wort ist noch nicht fertig. Sprich die Mehrzahl langsam.';
    }
    if (transform.isPlural && error == GermanSpellingTransformError.sequence) {
      return second
          ? 'Sprich die Mehrzahl langsam. Welchen Baustein hörst du zuerst? Beginne mit dem großen Anfangsbuchstaben.'
          : 'Die Bausteine passen. Lies sie in der richtigen Reihenfolge.';
    }
    if (error == GermanSpellingTransformError.incomplete) {
      return second
          ? 'Sprich das gesuchte Wort vollständig mit dem Wort davor. '
              'Vergleiche, ob alle hörbaren Wortteile in deiner Lösung stehen.'
          : 'Du hast passende Bausteine gewählt, aber das Wort ist noch '
              'nicht vollständig. Lies es langsam.';
    }
    if (error == GermanSpellingTransformError.sequence) {
      return second
          ? 'Beginne das Nomen mit seinem großgeschriebenen Wortanfang. '
              'Setze die passende Endung dahinter und lies das Wort ganz.'
          : 'Die Bausteine passen, aber prüfe ihre Reihenfolge.';
    }
    return switch (transform.kind) {
      GermanSpellingTransformKind.pluralUmlaut => second
          ? 'Sprich Einzahl und Mehrzahl im Wechsel. Achte auf den veränderten Selbstlaut oder Doppellaut und vergleiche die Wortanfänge.'
          : 'Sag das Wort mit „viele“. Klingt der Wortanfang anders als in der Einzahl?',
      GermanSpellingTransformKind.pluralEnding => second
          ? 'Sprich Einzahl und Mehrzahl langsam. Höre auf die letzte Silbe der Mehrzahl und vergleiche die angebotenen Endungen.'
          : 'Lies dein Wort mit „viele“. Prüfe, wie die Mehrzahl endet.',
      GermanSpellingTransformKind.backConsonant => second
          ? 'Sprich das gegebene Prüfwort langsam. Achte auf den Mitlaut direkt vor der Endung und vergleiche ihn mit deinen Bausteinen.'
          : 'Nutze das verlängerte Prüfwort für den unsicheren letzten Laut.',
      GermanSpellingTransformKind.consonantLink => transform.targetLabel == 'Mehrzahl'
          ? (second
              ? 'Sprich Grundwort und Mehrzahl im Wechsel. Welchen Laut hörst '
                  'du direkt vor dem unbetonten e in der Mehrzahl?'
              : 'Sprich die gesuchte Mehrzahl in Silben. Achte auf den '
                  'Laut am Anfang der letzten Silbe.')
          : (second
              ? 'Sprich das verwandte Verb langsam. Achte auf den Laut '
                  'vor seiner Endung und prüfe den entsprechenden Baustein.'
              : 'Vergleiche das Nomen mit dem verwandten Verb. Höre auf '
                  'den Laut vor der Verbendung.'),
      GermanSpellingTransformKind.umlaut => second
          ? 'Suche den Doppellaut im Grundwort. Bei der Ableitung kann '
              'sich dieser Laut verändern. Prüfe, welche Schreibweise '
              'seine Beziehung zum Grundwort zeigt.'
          : 'Vergleiche den Doppellaut des Grundworts mit deiner Mehrzahl. '
              'Ähnlicher Klang allein reicht nicht aus.',
      GermanSpellingTransformKind.nounEnding => second
          ? 'Sprich das abgeleitete Nomen zusammen mit seinem Artikel. '
              'Höre auf die unbetonte letzte Silbe und prüfe die Endung.'
          : 'Lies das abgeleitete Nomen ganz. Prüfe, ob die Endung '
              'zur gesuchten Wortform passt.',
      GermanSpellingTransformKind.voicedS => second
          ? 'Sprich die Mehrzahl: Ein stimmhafter s-Laut klingt anders '
              'als ein stimmloser Laut. Vergleiche damit deine Einzahl.'
          : 'Prüfe den s-Laut mithilfe der Mehrzahl; dort kannst du ihn '
              'deutlicher hören.',
      GermanSpellingTransformKind.longVowel => second
          ? 'Doppelkonsonanten zeigen normalerweise einen kurzen betonten '
              'Selbstlaut an. Prüfe, ob diese Regel nach dem Doppellaut passt.'
          : 'Achte auf den Doppellaut vor dem letzten Mitlaut. '
              'Prüfe, ob eine Verdopplung dazu passt.',
    };
  }

  static String? verbGapHint(
    GermanTask task,
    GermanVerbGapError? error, {
    required bool second,
  }) {
    final gap = GermanVerbGap.forTask(task);
    if (gap == null || error == null) return null;
    if (error == GermanVerbGapError.incomplete) {
      return second
          ? 'Lies den ganzen Lückensatz. Prüfe, ob die Verbform '
              'mit Anfang, Stamm und Endung vollständig ist.'
          : 'Ein passender Wortteil ist schon da. Prüfe, ob die Verbform vollständig ist.';
    }
    if (error == GermanVerbGapError.sequence) {
      return second
          ? 'Ordne die Bausteine so, wie du die Verbform sprichst. '
              'Die Endung gehört hinter den Wortstamm.'
          : 'Prüfe die Reihenfolge deiner gewählten Verbbausteine.';
    }
    return switch (gap.kind) {
      GermanVerbGapKind.present => second
          ? 'Frage „Wer oder was?“. Sprich diese Person mit dem Verb '
              'und höre auf die Endung. Vergleiche sie mit deinen Bausteinen.'
          : 'Prüfe, welche Verbform zur Person im Satz passt.',
      GermanVerbGapKind.pastRegular => second
          ? 'Vergleiche den Stamm in Heute und Gestern. Bei regelmäßigen '
              'Verben verändert die Vergangenheitsendung die Zeitform.'
          : 'Achte auf die Endung der Verbform für Gestern.',
      GermanVerbGapKind.pastStrong => second
          ? 'Sprich den Heute-Satz und dann den Gestern-Satz. Bei starken '
              'Verben kann sich der Wortstamm verändern. Prüfe die ganze Form.'
          : 'Vergleiche die ganze Verbform im Gestern-Satz, nicht nur ihre Endung.',
      GermanVerbGapKind.perfectRegular => second
          ? 'Prüfe den Stamm der Grundform, den Anfang des Partizips '
              'und seine Endung einzeln. Das Hilfsverb steht schon im Satz.'
          : 'Lies die Grundform und prüfe die Endung des Partizips.',
      GermanVerbGapKind.perfectStrong => second
          ? 'Sprich die Grundform und die Form nach dem Hilfsverb. '
              'Bei starken Verben kann sich ihr Stamm ändern; prüfe '
              'auch die Partizipendung.'
          : 'Prüfe die besondere Partizipform dieses Verbs und ihre Endung.',
    };
  }

  static String? alphabeticalWorkbookHint(
    GermanTask task,
    GermanAlphabeticalError? error, {
    required bool second,
  }) {
    if (!GermanAlphabeticalWorkbook.appliesTo(task)) return null;
    return switch (error) {
      GermanAlphabeticalError.firstLetter => second
          ? 'Sprich das ABC langsam. Vergleiche bei zwei benachbarten Wörtern '
              'nur ihre Anfangsbuchstaben: Welcher kommt im ABC zuerst?'
          : 'Prüfe die Anfangsbuchstaben deiner geordneten Wörter.',
      GermanAlphabeticalError.nextLetter => second
          ? 'Vergleiche benachbarte Wörter Buchstabe für Buchstabe. '
              'Überspringe gleiche Buchstaben und prüfe die erste Stelle, '
              'an der sie verschieden sind.'
          : 'Einige Wortanfänge sind gleich. Vergleiche die folgenden Buchstaben.',
      GermanAlphabeticalError.longerPrefix => second
          ? 'Wenn alle Buchstaben des kürzeren Wortes am Anfang des längeren '
              'Wortes gleich sind, steht im Wörterbuch das kürzere zuerst.'
          : 'Prüfe Wörter, bei denen ein ganzes Wort am Anfang eines längeren steht.',
      null => null,
    };
  }

  static String? sentenceOrderWorkbookHint(
    GermanTask task,
    GermanSentenceOrderError? error, {
    required bool second,
  }) {
    if (!GermanSentenceOrderWorkbook.appliesTo(task)) return null;
    return switch (error) {
      GermanSentenceOrderError.beginning => second
          ? 'Lies den Arbeitsauftrag noch einmal. Suche den Satzteil, mit dem '
              'du beginnen sollst, und prüfe deinen Anfang.'
          : 'Prüfe, ob dein Satz wie im Auftrag beschrieben beginnt.',
      GermanSentenceOrderError.verbPosition => second
          ? 'Frage: Was geschieht? Suche das gebeugte Verb. In einem '
              'Aussagesatz steht es an zweiter Satzgliedstelle.'
          : 'Prüfe die Stellung des Verbs nach dem ersten Satzteil.',
      GermanSentenceOrderError.separatedPart => second
          ? 'Sprich das trennbare Verb in der Grundform. Im Hauptsatz '
              'steht der abgetrennte Verbteil am Satzende.'
          : 'Prüfe, wo der getrennte Verbteil in deinem Satz steht.',
      GermanSentenceOrderError.otherOrder => second
          ? 'Lies den ganzen Satz und prüfe, ob die Satzteile zu den '
              'Vorgaben im Arbeitsauftrag passen.'
          : 'Prüfe die Reihenfolge der restlichen Satzteile im Arbeitsauftrag.',
      null => null,
    };
  }

  static String? sequenceWorkbookHint(
    GermanTask task,
    GermanSequenceError? error, {
    required bool second,
  }) {
    if (GermanListeningOrderWorkbook.appliesTo(task)) {
      final presentation = task.competencyId == GermanCompetencyId.presentationStructure;
      return switch (error) {
        GermanSequenceError.beginning => presentation
            ? (second
                ? 'Hör den Vortrag erneut. Achte diesmal nur darauf, wie er beginnt. Vergleiche den Einstieg mit deiner ersten Auswahl.'
                : 'Hör noch einmal auf den Einstieg des Vortrags.')
            : (second
                ? 'Hör die Geschichte erneut. Achte zuerst darauf, was am Anfang passiert, bevor du über die weiteren Ereignisse nachdenkst.'
                : 'Hör noch einmal auf den Anfang der Geschichte.'),
        GermanSequenceError.laterDependency => presentation
            ? (second
                ? 'Hör auf die Übergänge im Vortrag. Notiere dir im Kopf, welcher Teil als Nächstes angekündigt wird und wie der Vortrag endet.'
                : 'Prüfe die Übergänge zwischen den gehörten Vortragsteilen.')
            : (second
                ? 'Hör auf Wörter wie zuerst, danach und zum Schluss. Achte darauf, wie die Ereignisse tatsächlich nacheinander erzählt werden.'
                : 'Prüfe, welches Ereignis im Hörtext als Nächstes kam.'),
        null => null,
      };
    }
    if (!GermanSequenceWorkbook.appliesTo(task)) return null;
    return switch (error) {
      GermanSequenceError.beginning => second
          ? 'Stell dir vor, du hast mit der Aufgabe noch gar nicht begonnen. '
              'Welche Handlung kannst du ausführen, ohne erst etwas anderes '
              'vorbereiten zu müssen? Prüfe deinen Anfang.'
          : 'Prüfe deinen ersten Schritt: Was muss davor schon passiert sein?',
      GermanSequenceError.laterDependency => second
          ? 'Lies deine Schritte einzeln und stelle sie dir vor. Prüfe bei '
              'jedem, ob alles Nötige schon bereit ist. Manche Vorbereitungen '
              'können ihre Reihenfolge tauschen.'
          : 'Prüfe, ob jeder folgende Schritt mit den vorigen möglich ist.',
      null => null,
    };
  }

  static String? basicWordHint(
    GermanTask task,
    GermanCompoundError? error, {
    required bool second,
  }) {
    if (!GermanBasicWordWorkbook.appliesTo(task) || error == null) return null;
    if (error == GermanCompoundError.incomplete) {
      return second
          ? 'Sprich das gesuchte Wort langsam ganz aus. Prüfe, ob du jeden hörbaren Wortteil gebaut hast.'
          : 'Dein Wort ist noch nicht fertig. Sprich es langsam.';
    }
    if (error == GermanCompoundError.order) {
      return second
          ? 'Höre, welcher Wortteil zuerst und welcher danach kommt. Beginne mit dem großen Anfangsbuchstaben.'
          : 'Die Bausteine passen. Prüfe, in welcher Reihenfolge du sie sprichst.';
    }
    if (task.competencyId == GermanCompetencyId.wordFamilies) {
      return second
          ? 'Vergleiche das gegebene Wort und das gesuchte Wort. Welcher gemeinsame Stamm hat dieselbe Bedeutung? Prüfe deinen Wortanfang.'
          : 'Suche den gemeinsamen Wortstamm im gegebenen Wort.';
    }
    if (task.id == 'g1-build-touch-haus' || task.id == 'g1-build-touch-mond') {
      return second
          ? 'Sag das gesuchte Wort mit „viele“. Höre auf den Laut vor der Endung. Vergleiche, wie er in der Einzahl geschrieben wird.'
          : 'Wenn das Wortende schwer zu hören ist, sprich die Mehrzahl.';
    }
    if (task.id == 'g1-build-sun') {
      return second
          ? 'Sprich den Anfangsteil ganz langsam. Achte auf den Mitlaut am Ende dieses Teils, bevor du den nächsten anhängst.'
          : 'Vergleiche die Wortanfänge. Welcher klingt richtig?';
    }
    return second
        ? 'Sprich das Wort langsam und höre besonders auf den letzten Wortteil. Vergleiche die angebotenen Enden Laut für Laut.'
        : 'Höre noch einmal auf das Wortende und prüfe deinen Baustein.';
  }

  static String? wordClassHint(
    GermanTask task,
    GermanMistakeKind? mistakeKind, {
    required bool second,
  }) {
    if (!task.usesInlineWordClassMarking) return null;
    final missing = mistakeKind == GermanMistakeKind.selectionMissing;
    final extra = mistakeKind == GermanMistakeKind.selectionExtra;
    final mixed = mistakeKind == GermanMistakeKind.selectionSwap ||
        mistakeKind == GermanMistakeKind.selectionMixed;
    if (!missing && !extra && !mixed) return null;
    switch (task.competencyId) {
      case GermanCompetencyId.nounArticle:
        if (missing) {
          return second
              ? 'Lies den Satz bis zum Ende. Suche Menschen, Tiere, Pflanzen oder Dinge und prüfe, ob ihr Artikel dabei steht.'
              : 'Suche noch nach einem Nomen mit Artikel im Satz.';
        }
        if (extra) {
          return second
              ? 'Prüfe jede Markierung mit der Artikelprobe: Kann das Nomen einen Artikel haben? Der Großbuchstabe am Satzanfang allein reicht nicht.'
              : 'Prüfe, ob jede markierte Stelle ein Nomen mit Artikel ist.';
        }
        return second
            ? 'Gehe erst deine Markierungen mit der Artikelprobe durch. Suche danach bei den noch unmarkierten Stellen nach Nomen mit Artikel.'
            : 'Vergleiche markierte und noch unmarkierte Stellen mit der Artikelprobe.';
      case GermanCompetencyId.adjectiveRecognition:
        if (missing) {
          return second
              ? 'Frage bei den noch unmarkierten Wörtern: Wie ist etwas? Eine Eigenschaft kann auch nach einem Verb wie „ist“ stehen.'
              : 'Suche noch ein Wort, das eine Eigenschaft beschreibt.';
        }
        if (extra) {
          return second
              ? 'Prüfe jedes markierte Wort: Beschreibt es eine Eigenschaft, benennt es etwas oder sagt es, was geschieht?'
              : 'Prüfe, ob jede Markierung wirklich eine Eigenschaft beschreibt.';
        }
        return second
            ? 'Prüfe mit „Wie ist etwas?“ deine Markierungen und danach die übrigen Wörter. Denke auch an Eigenschaften nach dem Verb.'
            : 'Überlege bei den markierten und unmarkierten Wörtern, welche eine Eigenschaft ausdrücken.';
      case GermanCompetencyId.verbRecognition:
        if (missing) {
          return second
              ? 'Frage bei den noch unmarkierten Wörtern: Was tut jemand oder was geschieht? Probiere das Wort mit ich oder du.'
              : 'Suche noch ein Verb. Was geschieht außerdem im Satz?';
        }
        if (extra) {
          return second
              ? 'Probiere bei jedem markierten Wort die Form mit ich und du. Passt es als Verb oder beschreibt es zum Beispiel nur Ort, Art oder Zeit?'
              : 'Prüfe, ob jede Markierung wirklich ein Verb ist.';
        }
        return second
            ? 'Prüfe erst deine Markierungen mit ich und du. Suche danach bei den noch unmarkierten Wörtern nach weiteren Verben.'
            : 'Prüfe markierte und unmarkierte Wörter mit der Verbprobe.';
      default:
        return null;
    }
  }

  static String? letterMarkingHint(
    GermanTask task,
    GermanMistakeKind? mistakeKind, {
    required bool second,
  }) {
    if (!task.usesInlineLetterMarking) return null;
    final word = task.prompt.toLowerCase();
    final diphthong = word.contains('au') || word.contains('ei') || word.contains('eu') || word.contains('äu');
    return switch (mistakeKind) {
      GermanMistakeKind.selectionMissing => second
          ? (diphthong
              ? 'Ein Doppellaut kann mit zwei Selbstlautbuchstaben geschrieben werden. Prüfe jeden Buchstaben einzeln, auch wenn zwei zusammen klingen.'
              : 'Geh das Wort von links nach rechts durch. Suche die noch unmarkierten Selbstlautbuchstaben, auch am Anfang oder am Ende.')
          : 'Es fehlt noch ein Selbstlautbuchstabe. Schau das Wort Buchstabe für Buchstabe an.',
      GermanMistakeKind.selectionExtra => second
          ? 'Prüfe die Buchstaben selbst, nicht ihren Namen. Manche Mitlautbuchstaben haben einen Selbstlaut in ihrem Namen, bleiben aber Mitlaute.'
          : 'Prüfe deine Markierungen: Gehört jeder markierte Buchstabe wirklich zu den Selbstlautbuchstaben?',
      GermanMistakeKind.selectionSwap ||
      GermanMistakeKind.selectionMixed => second
          ? (diphthong
              ? 'Prüfe zuerst deine markierten Buchstaben. Denk daran: Ein Doppellaut kann zwei Selbstlautbuchstaben enthalten. Gehe alle übrigen Buchstaben durch.'
              : 'Vergleiche erst deine Markierungen mit den gelernten Selbstlautbuchstaben. Suche dann unter den übrigen Buchstaben weiter.')
          : 'Prüfe die markierten und noch unmarkierten Buchstaben einzeln.',
      _ => null,
    };
  }

  static String? sentencePairHint(
    GermanTask task,
    GermanSentencePairError? error, {
    required bool second,
  }) {
    if (!task.usesSentencePairWorkbook) return null;
    return switch (error) {
      GermanSentencePairError.incomplete => second
          ? 'Lies den Satz. Entscheide zuerst, was er ausdrückt. Ergänze danach das Zeichen am Satzende.'
          : 'Bearbeite beide Felder: die Satzart und das Zeichen am Ende.',
      GermanSentencePairError.multiple => second
          ? 'Entscheide dich für genau eine Absicht des Satzes und ein dazu passendes Satzzeichen.'
          : 'Wähle in jedem Feld nur eine Möglichkeit.',
      GermanSentencePairError.sentenceType => second
          ? 'Will jemand eine Antwort wissen, etwas mitteilen oder jemanden zu einer Handlung bewegen? Prüfe die Absicht des Satzes.'
          : 'Lass das Satzzeichen zunächst stehen. Überlege, was der Satz ausdrückt.',
      GermanSentencePairError.punctuation => second
          ? 'Denke daran: Fragen, ruhige Aussagen und Aufforderungen haben unterschiedliche Satzenden. Bei Aufforderungen kommt es auch auf den Nachdruck an.'
          : 'Lass die Satzart stehen und lies den Satz mit passender Betonung. Welches Zeichen gehört ans Ende?',
      GermanSentencePairError.both => second
          ? 'Prüfe zuerst die Absicht des Satzes: mitteilen, fragen oder zu einer Handlung bewegen. Entscheide erst danach über das Satzzeichen.'
          : 'Lies den Satz noch einmal. Überlege zuerst seine Absicht und dann das passende Satzzeichen.',
      null => null,
    };
  }

  static String? listeningMarkingHint(
    GermanTask task, GermanMistakeKind? kind, {required bool second}
  ) {
    if (!task.usesListeningMarkingWorkbook || kind == null) return null;
    final missing = kind == GermanMistakeKind.selectionMissing;
    final extra = kind == GermanMistakeKind.selectionExtra;
    switch (task.competencyId) {
      case GermanCompetencyId.listeningComprehension:
        if (missing) return second
            ? 'Höre erneut und achte darauf, welche Person was tut, hat oder braucht. Prüfe auch die noch nicht markierten Möglichkeiten.'
            : 'Eine gesuchte Information fehlt. Höre noch einmal genau auf den Arbeitsauftrag.';
        if (extra) return second
            ? 'Manche Dinge werden nur erwähnt, bleiben aber zurück oder geschehen später. Prüfe, ob jede Markierung wirklich zur Frage passt.'
            : 'Prüfe beim erneuten Hören, welche markierte Information wirklich zur Frage gehört.';
        return second
            ? 'Halte beim Hören jede Möglichkeit gegen die Frage: Gehört sie zur gesuchten Person, Handlung oder Zeit? Ergänze danach Fehlendes.'
            : 'Höre erneut. Prüfe deine Markierungen und suche noch fehlende Informationen.';
      case GermanCompetencyId.conversationRules:
        if (missing) return second
            ? 'Stell dir vor, du bist selbst in der gehörten Situation. Was hilft allen, einander zu verstehen? Prüfe auch die übrigen Reaktionen.'
            : 'Noch eine hilfreiche Reaktion fehlt. Denke an die anderen Kinder in der Situation.';
        if (extra) return second
            ? 'Überlege bei jeder markierten Reaktion, ob sie anderen Zeit lässt, freundlich bleibt und gegenseitiges Verstehen ermöglicht.'
            : 'Prüfe, ob jede markierte Reaktion dem Gespräch wirklich hilft.';
        return second
            ? 'Höre die Situation noch einmal. Prüfe zuerst, welche Handlung das Gespräch stört, und suche dann Reaktionen, die allen helfen.'
            : 'Denke über die gehörte Situation nach: Welche Reaktionen helfen wirklich?';
      case GermanCompetencyId.listeningMainIdeas:
        if (missing) return second
            ? 'Überlege, wie du den Inhalt jemandem in zwei kurzen Sätzen erklären würdest. Welche wichtige Aussage hast du noch nicht markiert?'
            : 'Eine Hauptaussage fehlt. Höre noch einmal darauf, worum es insgesamt geht.';
        if (extra) return second
            ? 'Eine Aussage kann wahr sein und trotzdem nicht zum Hauptgedanken gehören. Prüfe, ob deine Markierung für eine Zusammenfassung nötig ist.'
            : 'Prüfe, ob jede Markierung eine Hauptaussage und nicht nur ein Detail ist.';
        return second
            ? 'Formuliere nach dem Hören den Kern des Textes in eigenen Worten. Vergleiche damit deine markierten und noch freien Aussagen.'
            : 'Höre erneut und unterscheide wichtige Hauptaussagen von unwichtigen Einzelheiten.';
      case GermanCompetencyId.discussionReasoning:
        if (missing) return second
            ? 'Höre, was die Person vorschlägt und warum. Frage nach jedem gehörten Grund: Wie unterstützt er den Vorschlag?'
            : 'Ein genannter Grund fehlt. Höre noch einmal darauf, warum die Person ihren Vorschlag macht.';
        if (extra) return second
            ? 'Ein Grund muss den Vorschlag stützen und im Beitrag vorkommen. Eine bloß passende oder eigene Idee genügt hier nicht.'
            : 'Prüfe, ob jede Markierung wirklich ein genannter Grund ist.';
        return second
            ? 'Trenne im Gespräch den Vorschlag von seiner Begründung. Prüfe deine Markierungen und suche weitere ausdrücklich genannte Gründe.'
            : 'Höre noch einmal und prüfe, welche Gründe die Person tatsächlich nennt.';
      default: return null;
    }
  }

  static String? sourceMarkingHint(
    GermanTask task, GermanMistakeKind? kind, {required bool second}
  ) {
    if ((!task.usesSourceMarkingWorkbook && !task.usesSeparateEvidenceWorkbook &&
        !task.usesSeparateGrammarWorkbook) || kind == null) return null;
    final missing = kind == GermanMistakeKind.selectionMissing;
    final extra = kind == GermanMistakeKind.selectionExtra;
    if (task.competencyId == GermanCompetencyId.sentenceConstituents) {
      if (missing) return second
          ? 'Stelle beide Fragen aus dem Arbeitsauftrag an den vollständigen Satz. Welche Frage hat noch keine markierte Antwort? Markiere den ganzen Satzteil.'
          : 'Eine Antwort auf die beiden Satzgliedfragen fehlt noch. Prüfe jede Frage einzeln.';
      if (extra) return second
          ? 'Lies jede markierte Wortgruppe mit der Frageprobe. Passt sie zu keiner der beiden Fragen, gehört sie nicht zur Auswahl. Prüfe auch, ob die Wortgruppe beim Verschieben zusammenbleibt.'
          : 'Prüfe, ob jede markierte Wortgruppe wirklich auf eine der beiden Fragen antwortet.';
      return second
          ? 'Stelle jede geforderte Frage an den Satz, ohne dich von den bisherigen Markierungen leiten zu lassen. Vergleiche die vollständigen Antworten mit deiner Auswahl.'
          : 'Nutze die Frageprobe am ganzen Satz. Entferne unpassende Markierungen und suche die fehlende Antwort.';
    }
    if (task.usesSeparateGrammarWorkbook) {
      if (missing) return second
          ? 'Frage „Wer oder was?“ und prüfe alle Teile des Verbs. Beim reflexiven trennbaren Verb können sich die zusammengehörenden Teile an verschiedenen Stellen befinden.'
          : 'Suche noch einen Teil von Subjekt oder Prädikat. Prüfe das vollständige Verb.';
      if (extra) return second
          ? 'Prüfe jede Auswahl: Beantwortet sie „Wer oder was?“ oder gehört sie zum vollständigen Verb? Andere Satzglieder bleiben unmarkiert.'
          : 'Prüfe, ob jede Auswahl wirklich Subjekt oder Teil des Prädikats ist.';
      return second
          ? 'Unterscheide zuerst das Subjekt vom Verb. Lies dann das vollständige Verb mit seinen getrennten Teilen und vergleiche es mit den Optionen.'
          : 'Prüfe Subjekt und vollständiges Prädikat getrennt.';
    }
    if (missing) return second
        ? 'Lies den Arbeitsauftrag in zwei Teilen. Suche zu jedem Teil die genaue Textstelle; achte darauf, wer, wann, wo oder was tatsächlich beschrieben wird.'
        : 'Eine gesuchte Textinformation fehlt. Prüfe, welchen Teil der Frage du noch nicht beantwortet hast.';
    if (extra) return second
        ? 'Eine Angabe kann im Text stehen und trotzdem nicht zur Frage passen. Vergleiche jede Auswahl mit dem vollständigen Satz und dem Arbeitsauftrag.'
        : 'Prüfe jede Auswahl: Steht sie im Text und beantwortet sie wirklich die Frage?';
    return second
        ? 'Lies den Text und den Arbeitsauftrag noch einmal getrennt. Ordne jeder Teilfrage eine genaue Textstelle zu; lass nicht passende oder nicht vorkommende Angaben weg.'
        : 'Prüfe, welche Textstelle wirklich zu welcher Teilfrage passt.';
  }

  static String firstHintForTask(
    GermanTask task, {
    GermanMistakeKind? mistakeKind,
    GermanCompoundError? compoundError,
    GermanDirectSpeechError? directSpeechError,
    GermanSpellingTransformError? spellingTransformError,
    GermanVerbGapError? verbGapError,
    GermanAlphabeticalError? alphabeticalError,
    GermanSentenceOrderError? sentenceOrderError,
    GermanSequenceError? sequenceError,
    GermanSentencePairError? sentencePairError,
    GermanListeningChoiceError? listeningChoiceError,
    GermanWritingWorkbookError? writingWorkbookError,
    GermanRuleChoiceError? ruleChoiceError,
  }) {
    final participleHint=GermanStrongParticipleEvidence.hint(task,second:false,ending:mistakeKind==GermanMistakeKind.strongParticipleEnding,capitalization:mistakeKind==GermanMistakeKind.capitalization);
    if(participleHint!=null)return participleHint;
    final personHint=GermanVerbPersonEvidence.hint(task,second:false,person:mistakeKind==GermanMistakeKind.verbPersonEnding,capitalization:mistakeKind==GermanMistakeKind.capitalization);
    if(personHint!=null)return personHint;
    final pluralHint=GermanPluralUmlautEvidence.hint(task,second:false,umlaut:mistakeKind==GermanMistakeKind.pluralUmlaut,capitalization:mistakeKind==GermanMistakeKind.capitalization);
    if(pluralHint!=null)return pluralHint;
    final choiceGuidance = GermanListeningChoiceWorkbook.guidance(listeningChoiceError);
    if (GermanListeningChoiceWorkbook.appliesTo(task) && choiceGuidance != null) return choiceGuidance.$2;
    final ruleGuidance = GermanRuleChoiceWorkbook.guidance(ruleChoiceError);
    if (GermanRuleChoiceWorkbook.appliesTo(task) && ruleGuidance != null) return ruleGuidance.$2;
    final writing = GermanWritingWorkbook.hint(task, mistakeKind, writingWorkbookError, second: false);
    if (writing != null) return writing;
    final source = sourceMarkingHint(task, mistakeKind, second: false);
    if (source != null) return source;
    final listening = listeningMarkingHint(task, mistakeKind, second: false);
    if (listening != null) return listening;
    final pair = sentencePairHint(task, sentencePairError, second: false);
    if (pair != null) return pair;
    final letter = letterMarkingHint(task, mistakeKind, second: false);
    if (letter != null) return letter;
    final wordClass = wordClassHint(task, mistakeKind, second: false);
    if (wordClass != null) return wordClass;
    final sequence = sequenceWorkbookHint(task, sequenceError, second: false);
    if (sequence != null) return sequence;
    final sentenceOrder = sentenceOrderWorkbookHint(task, sentenceOrderError, second: false);
    if (sentenceOrder != null) return sentenceOrder;
    final alpha = alphabeticalWorkbookHint(task, alphabeticalError, second: false);
    if (alpha != null) return alpha;
    final verb = verbGapHint(task, verbGapError, second: false);
    if (verb != null) return verb;
    final transform = spellingTransformHint(task, spellingTransformError, second: false);
    if (transform != null) return transform;
    final speech = directSpeechHint(task, directSpeechError, second: false);
    if (speech != null) return speech;
    final basic = basicWordHint(task, compoundError, second: false);
    if (basic != null) return basic;
    final compound = compoundHint(task, compoundError, second: false);
    if (compound != null) return compound;
    final grammarHint = _inlineGrammarHint(task, mistakeKind, second: false);
    if (grammarHint != null) return grammarHint;
    final passageHint = _inlinePassageHint(task, mistakeKind, second: false);
    if (passageHint != null) return passageHint;
    final inlineHint = _inlineReadingHint(task, mistakeKind, second: false);
    if (inlineHint != null) return inlineHint;
    final familyHint = _wordFamilyHint(task, mistakeKind, second: false);
    if (familyHint != null) return familyHint;
    if (GermanFinalConsonantEvidence.isIndependent(task)) {
      return 'Bilde die Mehrzahl im Kopf. Sprich dieses Prüfwort langsam.';
    }
    if (task.spellingBlankBase != null) {
      return 'Sprich das Prüfwort langsam. In der Mehrzahl kannst du den '
          'gesuchten Laut besser hören.';
    }
    if (task.requiresSpeech &&
        task.interaction == GermanTaskInteraction.tokenSelection) {
      return 'Hör den Text noch einmal mit der Frage im Kopf. Markiere nur '
          'Aussagen, die im Hörtext wirklich vorkommen oder klar daraus folgen.';
    }
    if (task.requiresSpeech &&
        task.interaction == GermanTaskInteraction.wordOrder) {
      return 'Hör gezielt auf Reihenfolgewörter und Ereignisse. Suche zuerst '
          'den Anfang, dann den nächsten Schritt und zuletzt den Schluss.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        task.competencyId == GermanCompetencyId.wordFamilies) {
      return 'Suche den gemeinsamen Wortstamm. Verwandte Wörter behalten '
          'denselben Bedeutungskern, auch wenn Vor- oder Nachsilben dazukommen.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.compoundWords) {
      return 'Bestimme zuerst das Grundwort: Der letzte Wortteil sagt meist, '
          'was die Sache hauptsächlich ist. Setze davor die genaueren Teile.';
    }
    if (task.interaction == GermanTaskInteraction.listeningChoice &&
        task.competencyId == GermanCompetencyId.letterSoundMatch) {
      return 'Hör nur auf den allerersten Laut des Wortes. Sprich das Wort '
          'langsam nach und halte den Anfang kurz fest.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        task.competencyId == GermanCompetencyId.subjectPredicate) {
      return 'Frage zuerst: Wer oder was tut etwas? Das ist das Subjekt. '
          'Suche danach alle Verbteile des Prädikats – sie können getrennt stehen.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        task.competencyId == GermanCompetencyId.sentenceConstituents) {
      return 'Stelle die Frageprobe direkt an den Satz: Wann? Wo? Wohin? '
          'Womit? Warum? Wer? oder Was? Markiere jeweils den ganzen Satzteil.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        (task.competencyId == GermanCompetencyId.sentencePunctuation ||
            task.competencyId == GermanCompetencyId.sentenceTypes)) {
      return 'Lies den Satz mit passender Betonung: Wird etwas gesagt, '
          'gefragt oder nachdrücklich verlangt? Wähle dazu Satzart und Zeichen.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.directSpeechPunctuation) {
      return 'Prüfe zuerst, wo der Begleitsatz steht. Vorangestellt folgt '
          'meist ein Doppelpunkt; nachgestellte Begleitsätze werden mit '
          'Komma an die wörtliche Rede angeschlossen.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        (task.competencyId == GermanCompetencyId.sentenceComprehension ||
            task.competencyId == GermanCompetencyId.textInformation ||
            task.competencyId == GermanCompetencyId.readingInference ||
            task.competencyId == GermanCompetencyId.textMainIdea)) {
      return 'Lies zuerst die Frage. Markiere nur Textstellen, die deine '
          'Antwort wirklich belegen. Ein bloß passendes Stichwort reicht nicht.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.syllableSegmentation) {
      return 'Sprich das Wort langsam und klatsche mit. Für jede Sprechsilbe '
          'brauchst du genau einen passenden Baustein.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.verbInflection) {
      return 'Schau auf die Person im Satz: ich, du, er/sie/es oder wir. '
          'Wähle zum Verbstamm die Endung, die zu dieser Person passt.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.verbTenses) {
      return 'Achte auf das Zeitwort im Satz. Baue die Verbform so, dass sie '
          'genau zu gestern oder zur verlangten Zeitform passt.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder) {
      return 'Sprich das gesuchte Wort langsam. Welche Bausteine hörst du '
          'nacheinander? Nicht jeder angebotene Baustein muss passen.';
    }
    if (task.interaction == GermanTaskInteraction.wordOrder &&
        (task.competencyId == GermanCompetencyId.alphabeticalOrder ||
            task.competencyId == GermanCompetencyId.dictionarySkills)) {
      return 'Vergleiche zuerst den ersten Buchstaben. Sind sie gleich, '
          'vergleiche den zweiten, dann den dritten Buchstaben.';
    }
    if (task.interaction == GermanTaskInteraction.wordOrder &&
        task.competencyId == GermanCompetencyId.textSequence) {
      return 'Suche zuerst den Schritt, der noch nichts Vorheriges voraussetzt. '
          'Ordne danach Ursache und Folge Schritt für Schritt.';
    }
    if (task.interaction == GermanTaskInteraction.wordOrder &&
        task.instruction.toLowerCase().contains('beginnt')) {
      return 'Nutze zuerst den vorgegebenen Satzanfang. Im Aussagesatz steht '
          'das gebeugte Verb meist an zweiter Stelle.';
    }
    return firstHint(task.competencyId);
  }

  static String secondHintForTask(
    GermanTask task, {
    GermanMistakeKind? mistakeKind,
    GermanCompoundError? compoundError,
    GermanDirectSpeechError? directSpeechError,
    GermanSpellingTransformError? spellingTransformError,
    GermanVerbGapError? verbGapError,
    GermanAlphabeticalError? alphabeticalError,
    GermanSentenceOrderError? sentenceOrderError,
    GermanSequenceError? sequenceError,
    GermanSentencePairError? sentencePairError,
    GermanListeningChoiceError? listeningChoiceError,
    GermanWritingWorkbookError? writingWorkbookError,
    GermanRuleChoiceError? ruleChoiceError,
  }) {
    final participleHint=GermanStrongParticipleEvidence.hint(task,second:true,ending:mistakeKind==GermanMistakeKind.strongParticipleEnding,capitalization:mistakeKind==GermanMistakeKind.capitalization);
    if(participleHint!=null)return participleHint;
    final personHint=GermanVerbPersonEvidence.hint(task,second:true,person:mistakeKind==GermanMistakeKind.verbPersonEnding,capitalization:mistakeKind==GermanMistakeKind.capitalization);
    if(personHint!=null)return personHint;
    final pluralHint=GermanPluralUmlautEvidence.hint(task,second:true,umlaut:mistakeKind==GermanMistakeKind.pluralUmlaut,capitalization:mistakeKind==GermanMistakeKind.capitalization);
    if(pluralHint!=null)return pluralHint;
    final choiceGuidance = GermanListeningChoiceWorkbook.guidance(listeningChoiceError);
    if (GermanListeningChoiceWorkbook.appliesTo(task) && choiceGuidance != null) return choiceGuidance.$3;
    final ruleGuidance = GermanRuleChoiceWorkbook.guidance(ruleChoiceError);
    if (GermanRuleChoiceWorkbook.appliesTo(task) && ruleGuidance != null) return ruleGuidance.$3;
    final writing = GermanWritingWorkbook.hint(task, mistakeKind, writingWorkbookError, second: true);
    if (writing != null) return writing;
    final source = sourceMarkingHint(task, mistakeKind, second: true);
    if (source != null) return source;
    final listening = listeningMarkingHint(task, mistakeKind, second: true);
    if (listening != null) return listening;
    final pair = sentencePairHint(task, sentencePairError, second: true);
    if (pair != null) return pair;
    final letter = letterMarkingHint(task, mistakeKind, second: true);
    if (letter != null) return letter;
    final wordClass = wordClassHint(task, mistakeKind, second: true);
    if (wordClass != null) return wordClass;
    final sequence = sequenceWorkbookHint(task, sequenceError, second: true);
    if (sequence != null) return sequence;
    final sentenceOrder = sentenceOrderWorkbookHint(task, sentenceOrderError, second: true);
    if (sentenceOrder != null) return sentenceOrder;
    final alpha = alphabeticalWorkbookHint(task, alphabeticalError, second: true);
    if (alpha != null) return alpha;
    final verb = verbGapHint(task, verbGapError, second: true);
    if (verb != null) return verb;
    final transform = spellingTransformHint(task, spellingTransformError, second: true);
    if (transform != null) return transform;
    final speech = directSpeechHint(task, directSpeechError, second: true);
    if (speech != null) return speech;
    final basic = basicWordHint(task, compoundError, second: true);
    if (basic != null) return basic;
    final compound = compoundHint(task, compoundError, second: true);
    if (compound != null) return compound;
    final grammarHint = _inlineGrammarHint(task, mistakeKind, second: true);
    if (grammarHint != null) return grammarHint;
    final passageHint = _inlinePassageHint(task, mistakeKind, second: true);
    if (passageHint != null) return passageHint;
    final inlineHint = _inlineReadingHint(task, mistakeKind, second: true);
    if (inlineHint != null) return inlineHint;
    final familyHint = _wordFamilyHint(task, mistakeKind, second: true);
    if (familyHint != null) return familyHint;
    if (GermanFinalConsonantEvidence.isIndependent(task)) {
      return 'Sprich Einzahl und Mehrzahl nacheinander. Welchen Laut hörst du in der Mehrzahl direkt vor -e oder -er? Ergänze den passenden Buchstaben.';
    }
    if (task.spellingBlankBase != null) {
      return 'Achte im Prüfwort auf den Laut direkt vor der Endung -e '
          'oder -er. Wähle den passenden Buchstaben für die Lücke.';
    }
    if (task.requiresSpeech &&
        task.interaction == GermanTaskInteraction.tokenSelection) {
      return 'Prüfe jede Markierung einzeln: Hast du diese Aussage wirklich '
          'gehört? Streiche Nebendetails und ergänze nur Aussagen, die zur '
          'Frage gehören.';
    }
    if (task.requiresSpeech &&
        task.interaction == GermanTaskInteraction.wordOrder) {
      return 'Sprich den Ablauf nach dem Hören leise mit: zuerst – dann – '
          'danach – zuletzt. Ordne die Schritte genau in diese Kette.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        task.competencyId == GermanCompetencyId.wordFamilies) {
      return 'Lass ähnlich klingende Fremdwörter weg. Prüfe, ob sich bei allen '
          'markierten Wörtern der gleiche Stamm und dieselbe Grundbedeutung '
          'wiederfinden.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.compoundWords) {
      return 'Lies das fertige Kompositum von hinten nach vorn: Das Grundwort '
          'steht zuletzt, die vorderen Wortteile grenzen seine Bedeutung ein.';
    }
    if (task.interaction == GermanTaskInteraction.listeningChoice &&
        task.competencyId == GermanCompetencyId.letterSoundMatch) {
      return 'Vergleiche den gehörten Anfangslaut mit den Buchstaben. Denke '
          'nicht an den Buchstabennamen, sondern an den Laut im Wortanfang.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        task.competencyId == GermanCompetencyId.subjectPredicate) {
      return 'Prüfe das Prädikat als Verbklammer: Hilfsverb, Modalverb oder '
          'abgetrennter Verbteil gehören gemeinsam dazu. Lass Objekte und '
          'Zeit- oder Ortsangaben unmarkiert.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        task.competencyId == GermanCompetencyId.sentenceConstituents) {
      return 'Verschiebeprobe hilft zusätzlich: Ein Satzglied lässt sich oft '
          'als ganzer Block an eine andere Stelle setzen. Markiere nicht nur '
          'ein einzelnes Wort, wenn mehrere Wörter zusammengehören.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        (task.competencyId == GermanCompetencyId.sentencePunctuation ||
            task.competencyId == GermanCompetencyId.sentenceTypes)) {
      return 'Fragen enden mit ?, Aussagen meist mit . und deutliche '
          'Aufforderungen oder Ausrufe oft mit !. Prüfe, ob beide Markierungen '
          'zusammenpassen.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.directSpeechPunctuation) {
      return 'Die wörtliche Rede steht in Anführungszeichen. Fragezeichen und '
          'Ausrufezeichen bleiben in der Rede; bei nachgestelltem Begleitsatz '
          'steht danach ein Komma.';
    }
    if (task.interaction == GermanTaskInteraction.tokenSelection &&
        (task.competencyId == GermanCompetencyId.sentenceComprehension ||
            task.competencyId == GermanCompetencyId.textInformation ||
            task.competencyId == GermanCompetencyId.readingInference ||
            task.competencyId == GermanCompetencyId.textMainIdea)) {
      return 'Prüfe jede markierte Stelle einzeln: Würdest du mit genau '
          'dieser Textstelle die Frage beantworten oder deine Schlussfolgerung '
          'begründen können?';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.syllableSegmentation) {
      return 'Lege für jeden hörbaren Silbenschlag einen Baustein. Lies das '
          'fertige Wort danach noch einmal Silbe für Silbe.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.verbInflection) {
      return 'Nimm zuerst den Verbstamm. Prüfe dann die Person: bei „du“ '
          'endet die Form oft auf -st, bei „er/sie/es“ oft auf -t.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder &&
        task.competencyId == GermanCompetencyId.verbTenses) {
      return 'Bei regelmäßiger Vergangenheit hilft oft -te. Beim Perfekt '
          'steht häufig ge- vor dem Stamm und -t am Ende.';
    }
    if (task.interaction == GermanTaskInteraction.wordBuilder) {
      return 'Prüfe Anfang, Mitte und Ende getrennt. Entferne einen Baustein, '
          'wenn er beim langsamen Sprechen nicht zum Wort passt.';
    }
    if (task.interaction == GermanTaskInteraction.wordOrder) {
      if (task.competencyId == GermanCompetencyId.alphabeticalOrder ||
          task.competencyId == GermanCompetencyId.dictionarySkills) {
        return 'Gehe nur bis zur ersten Stelle, an der sich die Wörter '
            'unterscheiden. Der frühere Buchstabe entscheidet die Reihenfolge.';
      }
      if (task.competencyId == GermanCompetencyId.textSequence) {
        return 'Prüfe jeden Übergang: Kann dieser Schritt wirklich erst nach '
            'dem vorherigen passieren? Wenn nicht, ordne noch einmal um.';
      }
      if (task.instruction.toLowerCase().contains('beginnt')) {
        return 'Lass den vorgegebenen Anfang stehen. Setze danach das Verb '
            'an die zweite Stelle. Bei trennbaren Verben kann ein Teil wie '
            '„auf“ oder „vor“ am Satzende stehen.';
      }
      return 'Suche zuerst Wer oder was handelt. Danach kommt im einfachen '
          'Aussagesatz meist das Verb. Ergänze dann die übrigen Wörter.';
    }
    return secondHint(task.competencyId);
  }

  static String secondHint(GermanCompetencyId id) => switch (id) {
    GermanCompetencyId.letterSoundMatch ||
    GermanCompetencyId.vowelConsonantRecognition ||
    GermanCompetencyId.syllableSegmentation ||
    GermanCompetencyId.wordRecognition =>
      'Sprich oder lies noch einmal langsam. Du musst nicht raten.',
    GermanCompetencyId.alphabeticalOrder ||
    GermanCompetencyId.dictionarySkills =>
      'Vergleiche die Wörter Buchstabe für Buchstabe von links nach rechts.',
    GermanCompetencyId.wordBuilding ||
    GermanCompetencyId.wordFamilies ||
    GermanCompetencyId.compoundWords =>
      'Markiere den Wortstamm oder die einzelnen Wortteile. Prüfe dann, '
          'welche Teile wirklich zusammengehören.',
    GermanCompetencyId.nounArticle ||
    GermanCompetencyId.singularPlural ||
    GermanCompetencyId.adjectiveRecognition ||
    GermanCompetencyId.verbRecognition ||
    GermanCompetencyId.verbInflection =>
      'Bestimme zuerst die Aufgabe des Wortes im Satz und prüfe danach seine '
          'passende Form.',
    GermanCompetencyId.sentenceWordOrder ||
    GermanCompetencyId.sentencePunctuation ||
    GermanCompetencyId.sentenceTypes ||
    GermanCompetencyId.sentenceWriting =>
      'Baue zuerst einen verständlichen Satz und prüfe danach Reihenfolge, '
          'Großschreibung und Satzzeichen.',
    GermanCompetencyId.sentenceComprehension ||
    GermanCompetencyId.textInformation =>
      'Lies die Frage noch einmal und markiere im Satz oder Text genau die '
          'Stelle, die deine Antwort belegt.',
    GermanCompetencyId.readingInference =>
      'Suche mindestens zwei Hinweise im Text. Deine Antwort muss zu beiden '
          'passen, auch wenn sie nicht wörtlich dasteht.',
    GermanCompetencyId.textSequence =>
      'Ordne zuerst Anfang und Schluss. Setze danach die Zwischenschritte '
          'mithilfe von Zeit- und Reihenfolgewörtern ein.',
    GermanCompetencyId.textMainIdea =>
      'Streiche Antworten, die nur ein Detail nennen. Gesucht ist die '
          'Aussage, die möglichst viel vom ganzen Text erklärt.',
    GermanCompetencyId.listeningComprehension ||
    GermanCompetencyId.listeningMainIdeas =>
      'Hör noch einmal. Konzentriere dich diesmal nur auf die Frage und die '
          'wichtigste Aussage, nicht auf jedes Detail.',
    GermanCompetencyId.conversationRules ||
    GermanCompetencyId.discussionReasoning =>
      'Hör auf den letzten Beitrag. Deine Antwort soll dazu passen und einen '
          'verständlichen Grund oder Anschluss enthalten.',
    GermanCompetencyId.oralRetelling =>
      'Hör noch einmal und merke dir nur drei Punkte: Anfang, wichtigstes '
          'Ereignis und Ende.',
    GermanCompetencyId.presentationStructure =>
      'Prüfe die Reihenfolge: kurze Einleitung, wichtige Punkte in sinnvoller '
          'Ordnung und ein klarer Abschluss.',
    GermanCompetencyId.spellingStrategies =>
      'Probiere gezielt eine Strategie: verlängern, ableiten oder ein '
          'verwandtes Wort suchen.',
    GermanCompetencyId.subjectPredicate =>
      'Finde zuerst mit „Wer oder was?“ das Subjekt. Suche dann alle Teile '
          'des Prädikats, auch einen abgetrennten Verbteil.',
    GermanCompetencyId.sentenceConstituents =>
      'Stelle die passende W-Frage und verschiebe den vermuteten Satzteil '
          'als ganzen Block.',
    GermanCompetencyId.verbTenses =>
      'Suche das Zeitwort und prüfe Hilfsverb und Verbform gemeinsam.',
    GermanCompetencyId.sentenceConnections =>
      'Entscheide zuerst: Grund, Folge oder Gegensatz? Wähle danach ein '
          'Verbindungswort, das genau diese Beziehung ausdrückt.',
    GermanCompetencyId.textRevision =>
      'Überarbeite nur eine Sache nach der anderen: zuerst Reihenfolge, dann '
          'Wiederholungen, danach genaue Wörter.',
    GermanCompetencyId.directSpeechPunctuation =>
      'Finde zuerst Begleitsatz und wörtliche Rede. Setze dann Doppelpunkt, '
          'Anführungszeichen und das Satzzeichen der Rede.',
  };
}
