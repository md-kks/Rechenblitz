import 'german_competency.dart';
import 'german_strong_participle_evidence.dart';
import 'german_verb_person_evidence.dart';
import 'german_plural_umlaut_evidence.dart';
import 'german_final_consonant_evidence.dart';
import 'german_competency_catalog.dart';
import 'german_mistake_focus.dart';
import 'german_progress.dart';
import 'german_session.dart';
import 'german_task_catalog.dart';
import 'german_revision_evidence_goal.dart';
import 'german_listening_detail_evidence.dart';
import 'german_listening_main_idea_evidence.dart';
import 'german_listening_chronology_evidence.dart';

enum GermanLearningTrend {
  improving,
  steady,
  renewedAttention,
  insufficientEvidence,
}

enum GermanLearningInsightState {
  tentative,
  needsPractice,
  consolidating,
  transferCheck,
  independentlyConfirmed,
}

class GermanLearningInsight {
  const GermanLearningInsight({
    required this.competencyId,
    required this.state,
    required this.title,
    required this.explanation,
    required this.nextStep,
    required this.adultSupport,
    required this.trend,
    required this.trendText,
  });

  final GermanCompetencyId competencyId;
  final GermanLearningInsightState state;
  final String title;
  final String explanation;
  final String nextStep;
  final String adultSupport;
  final GermanLearningTrend trend;
  final String trendText;
}

class GermanLearningInsightAnalyzer {
  const GermanLearningInsightAnalyzer._();

  static List<GermanLearningInsight> analyze({
    required Iterable<GermanSessionResult> history,
    required Iterable<GermanCompetencyProgress> progress,
    DateTime? now,
  }) {
    final sessions = history.toList(growable: false);
    final focus = GermanMistakeFocusAnalyzer.analyze(
      history: sessions,
      now: now,
    );
    final focusByCompetency = <GermanCompetencyId, GermanMistakeFocusPattern>{};
    for (final pattern in focus.patterns) {
      focusByCompetency.putIfAbsent(pattern.competencyId, () => pattern);
    }
    final insights = <GermanLearningInsight>[];
    for (final entry in progress) {
      if (entry.attempts == 0) continue;
      final label = GermanCompetencyCatalog.definition(
        entry.competencyId,
      ).label;
      final pattern = focusByCompetency[entry.competencyId];
      final trend = _trend(entry.competencyId, sessions);
      final trendText = _trendText(trend);
      if (pattern != null) {
        final noFreshSequenceWriting=pattern.sequenceRevision &&
            !GermanTaskCatalog.forCompetency(entry.competencyId).any((task)=>
                GermanRevisionEvidence.isProductive(pattern.revisionGoal,task) &&
                GermanMistakeFocus.isFreshFor(pattern,task));
        final noFreshListeningMarking=pattern.scopedListening &&
            !GermanTaskCatalog.forCompetency(entry.competencyId).any((task)=>
                (pattern.listeningChronology ? GermanListeningChronologyEvidence.isCompleteOrder(task)
                  : pattern.listeningMainIdea ? GermanListeningMainIdeaEvidence.isFullMarking(task)
                  : GermanListeningDetailEvidence.isFullMarking(task)) &&
                GermanMistakeFocus.isFreshFor(pattern,task));
        if (pattern.strongParticipleEnding) {
          final hasFresh=GermanTaskCatalog.forCompetency(entry.competencyId).any((task)=>
              GermanStrongParticipleEvidence.isIndependent(task) && GermanMistakeFocus.isFreshFor(pattern,task));
          insights.add(GermanLearningInsight(
            competencyId:entry.competencyId,
            state:pattern.needsGuidedPractice ? GermanLearningInsightState.needsPractice : GermanLearningInsightState.transferCheck,
            title:pattern.needsGuidedPractice ? 'Braucht noch Übung · ${pattern.label}' : 'Anwendung wird geprüft · ${pattern.label}',
            explanation:pattern.needsGuidedPractice
                ? 'Bei unterschiedlichen unregelmäßigen Verben wurde das Partizip mit t statt mit en beendet, obwohl der übrige Wortteil passte. Wortblitz übt diese Formen gezielt.'
                : 'Eine passende Übung gelang beim ersten Versuch. Nun prüft Wortblitz das selbst geschriebene Partizip ohne Wortbausteine.',
            nextStep:!hasFresh
                ? 'Vorhandene Verben weiter üben. Für neue Bestätigungsbelege fehlen noch nicht im Verlauf bearbeitete Verben.'
                : pattern.needsGuidedPractice
                  ? 'Als Nächstes: ein unregelmäßiges Partizip aus Wortbausteinen bilden.'
                  : 'Als Nächstes: das Partizip eines neuen Verbs ohne Bausteine im vorgegebenen Perfektsatz schreiben.',
            adultSupport:'Unterstützung: ${pattern.tip} Das Hilfsverb ist vorgegeben; nicht jedes Partizip endet gleich.',
            trend:trend,trendText:trendText,
          ));
          continue;
        }
        if (pattern.verbPersonEnding) {
          final hasFresh=GermanTaskCatalog.forCompetency(entry.competencyId).any((task)=>
              GermanVerbPersonEvidence.isIndependent(task) && GermanMistakeFocus.isFreshFor(pattern,task));
          insights.add(GermanLearningInsight(
            competencyId:entry.competencyId,
            state:pattern.needsGuidedPractice ? GermanLearningInsightState.needsPractice : GermanLearningInsightState.transferCheck,
            title:pattern.needsGuidedPractice ? 'Braucht noch Übung · ${pattern.label}' : 'Anwendung wird geprüft · ${pattern.label}',
            explanation:pattern.needsGuidedPractice
                ? 'Bei unterschiedlichen Verben wurde eine Verbform gewählt, die nicht zur handelnden Person passte. Wortblitz übt diese Zuordnung gezielt.'
                : 'Eine passende Übung gelang beim ersten Versuch. Nun prüft Wortblitz die selbst geschriebene Verbform ohne Wortbausteine.',
            nextStep:!hasFresh
                ? 'Vorhandene Verben weiter üben. Für neue Bestätigungsbelege fehlen noch nicht im Verlauf bearbeitete Verben.'
                : pattern.needsGuidedPractice
                  ? 'Als Nächstes: eine passende Verbform auswählen oder aus Stamm und Endung bilden.'
                  : 'Als Nächstes: die passende Gegenwartsform eines neuen Verbs ohne Bausteine selbst schreiben.',
            adultSupport:'Unterstützung: ${pattern.tip} Dabei geht es um Verben mit gleichbleibendem Wortstamm.',
            trend:trend,trendText:trendText,
          ));
          continue;
        }
        if (pattern.pluralUmlaut) {
          final hasFresh=GermanTaskCatalog.forCompetency(entry.competencyId).any((task)=>
              GermanPluralUmlautEvidence.isIndependent(task) && GermanMistakeFocus.isFreshFor(pattern,task));
          insights.add(GermanLearningInsight(
            competencyId:entry.competencyId,
            state:pattern.needsGuidedPractice ? GermanLearningInsightState.needsPractice : GermanLearningInsightState.transferCheck,
            title:pattern.needsGuidedPractice ? 'Braucht noch Übung · ${pattern.label}' : 'Anwendung wird geprüft · ${pattern.label}',
            explanation:pattern.needsGuidedPractice
                ? 'Bei unterschiedlichen Nomen fehlte der Umlaut in einer sonst passenden Mehrzahl. Wortblitz übt solche Wortformen gezielt.'
                : 'Eine passende Übung gelang beim ersten Versuch. Nun prüft Wortblitz die selbst geschriebene Mehrzahl ohne vorgegebene Bausteine.',
            nextStep:!hasFresh
                ? 'Vorhandene Wörter weiter üben. Für neue Bestätigungsbelege fehlen noch nicht im Verlauf bearbeitete Wortfamilien.'
                : pattern.needsGuidedPractice
                  ? 'Als Nächstes: eine Mehrzahl mit passenden Wortbausteinen bilden.'
                  : 'Als Nächstes: die Mehrzahl eines neuen Nomens ohne Bausteine selbst schreiben.',
            adultSupport:'Unterstützung: ${pattern.tip} Nicht jedes Nomen ändert seinen Selbstlaut in der Mehrzahl.',
            trend:trend,trendText:trendText,
          ));
          continue;
        }
        if (pattern.finalConsonant) {
          final hasFresh=GermanTaskCatalog.forCompetency(entry.competencyId).any((task)=>
              GermanFinalConsonantEvidence.isIndependent(task) && GermanMistakeFocus.isFreshFor(pattern,task));
          insights.add(GermanLearningInsight(
            competencyId:entry.competencyId,
            state:pattern.needsGuidedPractice ? GermanLearningInsightState.needsPractice : GermanLearningInsightState.transferCheck,
            title:pattern.needsGuidedPractice ? 'Braucht noch Übung · ${pattern.label}' : 'Anwendung wird geprüft · ${pattern.label}',
            explanation:pattern.needsGuidedPractice
                ? 'Bei unterschiedlichen Wortfamilien gab es Fehlversuche zum letzten Konsonanten. Wortblitz übt das Verlängern mit vorgegebenen Prüfwörtern.'
                : 'Eine passende Übung gelang beim ersten Versuch. Nun prüft Wortblitz die Wahl des letzten Buchstabens ohne vorgegebenes Prüfwort.',
            nextStep:!hasFresh
                ? 'Vorhandene Wörter weiter üben. Für neue Bestätigungsbelege fehlen noch nicht im Verlauf bearbeitete Wortfamilien.'
                : pattern.needsGuidedPractice
                  ? 'Als Nächstes: ein Prüfwort wählen oder den letzten Buchstaben mit einer vorgegebenen Mehrzahl ergänzen.'
                  : 'Als Nächstes: den letzten Buchstaben eines neuen Wortes wählen, ohne dass seine Mehrzahl gezeigt wird.',
            adultSupport:'Unterstützung: ${pattern.tip}',
            trend:trend,trendText:trendText,
          ));
          continue;
        }
        if (pattern.needsGuidedPractice) {
          insights.add(
            GermanLearningInsight(
              competencyId: entry.competencyId,
              state: GermanLearningInsightState.needsPractice,
              title: (pattern.revisionGoal!=null || pattern.scopedListening) ? 'Braucht noch Übung · ${pattern.label}' : 'Braucht noch Übung · $label',
              explanation: pattern.precisionRevision
                  ? 'Bei unterschiedlichen Aufgaben zur genaueren Wortwahl gab es Fehlversuche. Wortblitz übt diesen Lernschritt gezielt.'
                  : pattern.repetitionRevision
                      ? 'Bei unterschiedlichen Aufgaben zur Vermeidung von Wiederholungen gab es Fehlversuche. Wortblitz übt diesen Lernschritt gezielt.'
                      : pattern.sequenceRevision
                          ? 'Bei unterschiedlichen Aufgaben zur verständlichen Zeitfolge gab es Fehlversuche. Wortblitz übt diesen Lernschritt gezielt.'
                          : pattern.listeningDetail
                              ? 'Bei unterschiedlichen Hörfragen gab es Fehlversuche. Wortblitz übt gezielt das Zuordnen der gehörten Angaben zur Frage.'
                              : pattern.listeningMainIdea
                                  ? 'Bei unterschiedlichen Hörtexten gab es Fehlversuche zu Hauptaussagen. Wortblitz übt gezielt den Unterschied zwischen Hauptgedanke und Einzelheit.'
                                  : pattern.listeningChronology
                                      ? 'Bei unterschiedlichen Hörgeschichten gab es Fehlversuche zur Ereignisfolge. Wortblitz übt gezielt das Ordnen vorgegebener Zusammenfassungen.'
                                      : 'Bei mehreren unterschiedlichen Aufgaben zeigte sich dieselbe Stolperstelle. Wortblitz übt diesen Lernschritt deshalb gezielt und mit frischen Aufgaben.',
              nextStep: pattern.precisionRevision
                  ? 'Als Nächstes: eine passende Wahl- oder Schreibübung zur genaueren Formulierung.'
                  : pattern.repetitionRevision
                      ? 'Als Nächstes: eine passende Wahl- oder Schreibübung zum eindeutigen Fürwortbezug.'
                      : pattern.sequenceRevision
                          ? (noFreshSequenceWriting
                              ? 'Als Nächstes: vorhandene Texte weiter üben. Für neue Bestätigungsbelege fehlen bislang noch nicht im Verlauf bearbeitete Texte.'
                              : 'Als Nächstes: die zeitliche Abfolge mit einer Wahl- oder Schreibaufgabe verdeutlichen.')
                          : pattern.listeningDetail
                              ? (noFreshListeningMarking
                                  ? 'Als Nächstes: vorhandene Hörtexte weiter üben; neue Bestätigungsbelege brauchen noch nicht im Verlauf bearbeitete Texte.'
                                  : 'Als Nächstes: eine Hörfrage zu einer einzelnen Angabe. Der Hörtext darf wiederholt werden.')
                              : pattern.listeningMainIdea
                                  ? (noFreshListeningMarking
                                      ? 'Als Nächstes: vorhandene Hörtexte weiter üben; neue Bestätigungsbelege brauchen noch nicht im Verlauf bearbeitete Texte.'
                                      : 'Als Nächstes: die wichtigste Aussage einer kurzen Hörnachricht auswählen. Wiederholtes Anhören bleibt erlaubt.')
                                  : pattern.listeningChronology
                                      ? (noFreshListeningMarking
                                          ? 'Als Nächstes: vorhandene Hörgeschichten weiter üben; neue Bestätigungsbelege brauchen noch nicht im Verlauf bearbeitete Quellen.'
                                          : 'Als Nächstes: eine passende Ereignisfolge auswählen oder ordnen. Wiederholtes Anhören bleibt erlaubt.')
                                      : 'Als Nächstes: eine passende, stärker geführte Übung und danach eine neue selbstständige Aufgabe.',
              trend: trend,
              trendText: trendText,
              adultSupport: 'Unterstützung: ${pattern.tip}',
            ),
          );
        } else {
          insights.add(
            GermanLearningInsight(
              competencyId: entry.competencyId,
              state: GermanLearningInsightState.transferCheck,
              title: (pattern.revisionGoal!=null || pattern.scopedListening) ? 'Anwendung wird geprüft · ${pattern.label}' : 'Transfer wird geprüft · $label',
              explanation: pattern.revisionGoal!=null
                  ? 'Eine passende Übung gelang selbstständig. Jetzt prüft Wortblitz die schriftliche Anwendung an weiteren Texten.'
                  : pattern.listeningDetail
                      ? (noFreshListeningMarking
                          ? 'Eine passende Hörfrage gelang beim ersten Antwortversuch. Weitere neue Bestätigungsbelege fehlen noch.'
                          : 'Eine passende Hörfrage gelang beim ersten Antwortversuch. Jetzt prüft Wortblitz die Zuordnung mehrerer Angaben in noch nicht im Verlauf bearbeiteten Hörtexten.')
                      : pattern.listeningMainIdea
                          ? (noFreshListeningMarking
                              ? 'Eine passende Hörfrage gelang beim ersten Antwortversuch. Weitere neue Bestätigungsbelege fehlen noch.'
                              : 'Eine passende Hörfrage gelang beim ersten Antwortversuch. Jetzt prüft Wortblitz die wichtigsten Gedanken in noch nicht im Verlauf bearbeiteten Hörtexten.')
                          : pattern.listeningChronology
                              ? (noFreshListeningMarking
                                  ? 'Eine passende Aufgabe gelang beim ersten Antwortversuch. Weitere neue Bestätigungsbelege fehlen noch.'
                                  : 'Eine passende Aufgabe gelang beim ersten Antwortversuch. Jetzt prüft Wortblitz die vollständige Reihenfolge vorgegebener Ereignisse in anderen Hörgeschichten.')
                              : 'Eine passende Übung gelang bereits selbstständig. Jetzt prüft Wortblitz, ob der Lernschritt auch in einer neuen Aufgabe sicher angewendet wird.',
              nextStep: pattern.precisionRevision
                  ? 'Als Nächstes: einen neuen Text mit dem vorgegebenen genaueren Wort selbst überarbeiten.'
                  : pattern.repetitionRevision
                      ? 'Als Nächstes: einen neuen Text mit dem vorgegebenen Fürwort selbst überarbeiten.'
                      : pattern.sequenceRevision
                          ? (noFreshSequenceWriting
                              ? 'Als Nächstes: vorhandene Texte weiter üben; für neue Bestätigung fehlen bisher nicht im Verlauf bearbeitete Texte.'
                              : 'Als Nächstes: einen bisher nicht im Verlauf bearbeiteten Text mit den vorgegebenen Zeitwörtern selbst überarbeiten.')
                          : pattern.listeningDetail
                              ? (noFreshListeningMarking
                                  ? 'Als Nächstes: vorhandene Hörtexte weiter üben. Für neue Bestätigungsbelege fehlen noch nicht im Verlauf bearbeitete Hörtexte. Wiederholtes Anhören bleibt erlaubt.'
                                  : 'Als Nächstes: zwei passende Angaben in einem bisher nicht im Verlauf bearbeiteten Hörtext selbst markieren. Wiederholtes Anhören bleibt erlaubt.')
                              : pattern.listeningMainIdea
                                  ? (noFreshListeningMarking
                                      ? 'Als Nächstes: vorhandene Hörtexte weiter üben. Für neue Bestätigungsbelege fehlen noch nicht im Verlauf bearbeitete Hörtexte. Wiederholtes Anhören bleibt erlaubt.'
                                      : 'Als Nächstes: zwei Hauptaussagen in einem bisher nicht im Verlauf bearbeiteten Hörtext selbst markieren. Wiederholtes Anhören bleibt erlaubt.')
                                  : pattern.listeningChronology
                                      ? (noFreshListeningMarking
                                          ? 'Als Nächstes: vorhandene Hörgeschichten weiter üben. Für neue Bestätigungsbelege fehlen noch nicht im Verlauf bearbeitete Quellen. Wiederholtes Anhören bleibt erlaubt.'
                                          : 'Als Nächstes: drei vorgegebene Ereignisse einer bisher nicht im Verlauf bearbeiteten Hörgeschichte selbst ordnen. Wiederholtes Anhören bleibt erlaubt.')
                                      : 'Als Nächstes: eine neue Aufgabe, in der das Gelernte ohne direkte Vorgabe angewendet wird.',
              trend: trend,
              trendText: trendText,
              adultSupport:
                  'Unterstützung: Erst selbst versuchen lassen; nur bei Bedarf einen kurzen Denkhinweis geben.',
            ),
          );
        }
        continue;
      }
      if (entry.state == GermanCompetencyState.secure) {
        insights.add(
          GermanLearningInsight(
            competencyId: entry.competencyId,
            state: GermanLearningInsightState.independentlyConfirmed,
            title: 'Selbstständig bestätigt · $label',
            explanation:
                'Mehrere unterschiedliche Aufgaben wurden über verschiedene Runden hinweg überwiegend selbstständig direkt richtig gelöst.',
            nextStep:
                'Als Nächstes: im normalen Übungsrhythmus wiederholen, damit das Gelernte erhalten bleibt.',
            trend: trend,
            trendText: trendText,
            adultSupport:
                'Unterstützung: Keine zusätzliche Hilfe nötig; selbstständiges Anwenden reicht.',
          ),
        );
      } else if (entry.attention(now: now) ==
              GermanPracticeAttention.needsPractice &&
          !_hasResolvedRecentMistakeFocus(entry.competencyId, sessions)) {
        insights.add(
          GermanLearningInsight(
            competencyId: entry.competencyId,
            state: GermanLearningInsightState.needsPractice,
            title: 'Braucht noch Übung · $label',
            explanation:
                'Bei mindestens zwei unterschiedlichen Aufgaben gab es zuletzt selbstständige Fehlversuche. Wortblitz berücksichtigt das bei den nächsten Runden.',
            nextStep:
                'Als Nächstes: gezielte Wiederholung mit einer anderen Aufgabe desselben Lernschritts.',
            trend: trend,
            trendText: trendText,
            adultSupport:
                'Unterstützung: Nach dem Lösungsweg fragen und Zeit zum eigenen Verbessern geben.',
          ),
        );
      } else if (entry.needsMoreIndependentEvidence) {
        insights.add(
          GermanLearningInsight(
            competencyId: entry.competencyId,
            state: GermanLearningInsightState.consolidating,
            title: 'Wird gerade gefestigt · $label',
            explanation:
                'Der Lernschritt wurde bereits geübt, teilweise mit Unterstützung. Für eine sichere Einschätzung sammelt Wortblitz weitere selbstständige Belege.',
            nextStep:
                'Als Nächstes: ähnliche Aufgaben erneut ohne Vorlesen oder andere Hilfe bearbeiten.',
            trend: trend,
            trendText: trendText,
            adultSupport:
                'Unterstützung: Hilfe erst anbieten, nachdem das Kind einen eigenen Versuch gemacht hat.',
          ),
        );
      } else {
        insights.add(
          GermanLearningInsight(
            competencyId: entry.competencyId,
            state: GermanLearningInsightState.tentative,
            title: 'Einzelne Unsicherheit · $label',
            explanation:
                'Es gibt noch nicht genug wiederholte Hinweise für einen besonderen Förderbedarf. Wortblitz beobachtet den Lernschritt in weiteren Aufgaben.',
            nextStep:
                'Als Nächstes: normal weiterüben und erst bei wiederholten Schwierigkeiten gezielt fördern.',
            trend: trend,
            trendText: trendText,
            adultSupport:
                'Unterstützung: Nicht vorsagen; ruhig einen weiteren eigenen Versuch ermöglichen.',
          ),
        );
      }
    }
    insights.sort((a, b) => _priority(a.state).compareTo(_priority(b.state)));
    return List<GermanLearningInsight>.unmodifiable(insights);
  }

  static bool _hasResolvedRecentMistakeFocus(
    GermanCompetencyId competencyId,
    List<GermanSessionResult> sessions,
  ) {
    final relevant = <({GermanTaskResult result, DateTime at})>[];
    for (final session in sessions) {
      for (final result in session.taskResults) {
        if (result.competencyId == competencyId && !result.usedReadAloud) {
          relevant.add((result: result, at: session.finishedAt));
        }
      }
    }
    final mistakes = relevant
        .where((entry) => entry.result.firstMistakeKind != null)
        .toList(growable: false);
    if (mistakes.length < 2) return false;
    mistakes.sort((a, b) => b.at.compareTo(a.at));
    final latestKind = mistakes.first.result.firstMistakeKind;
    final sameKind = mistakes
        .where((entry) => entry.result.firstMistakeKind == latestKind)
        .toList(growable: false);
    if (sameKind.length < 2 ||
        sameKind.map((entry) => entry.result.taskId).toSet().length < 2) {
      return false;
    }
    final latestMistakeAt = sameKind
        .map((entry) => entry.at)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final confirmationCutoff = latestMistakeAt.add(const Duration(hours: 12));
    final cleanIds = relevant
        .where(
          (entry) =>
              !entry.at.isBefore(confirmationCutoff) &&
              entry.result.independentCorrectFirstTry &&
              entry.result.incorrectAttempts == 0 &&
              entry.result.firstMistakeKind == null,
        )
        .map((entry) => entry.result.taskId)
        .toSet();
    return cleanIds.length >= 2;
  }

  static GermanLearningTrend _trend(
    GermanCompetencyId competencyId,
    List<GermanSessionResult> sessions,
  ) {
    final independent = <GermanTaskResult>[];
    final ordered = sessions.toList()
      ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
    for (final session in ordered) {
      for (final result in session.taskResults.reversed) {
        if (result.competencyId == competencyId && !result.usedReadAloud) {
          independent.add(result);
        }
      }
    }
    if (independent.length < 4) return GermanLearningTrend.insufficientEvidence;
    final recent = independent.take(3).toList(growable: false);
    final previous = independent.skip(3).take(3).toList(growable: false);
    if (previous.length < 2) return GermanLearningTrend.insufficientEvidence;
    double accuracy(List<GermanTaskResult> values) =>
        values.where((result) => result.correctFirstTry).length / values.length;
    final recentAccuracy = accuracy(recent);
    final previousAccuracy = accuracy(previous);
    if (recentAccuracy >= previousAccuracy + 0.25) {
      return GermanLearningTrend.improving;
    }
    if (previousAccuracy >= 0.75 && recentAccuracy <= previousAccuracy - 0.25) {
      return GermanLearningTrend.renewedAttention;
    }
    return GermanLearningTrend.steady;
  }

  static String _trendText(GermanLearningTrend trend) => switch (trend) {
    GermanLearningTrend.improving =>
      'Verlauf: In den letzten selbstständigen Aufgaben zeigt sich eine positive Entwicklung.',
    GermanLearningTrend.steady =>
      'Verlauf: Die letzten selbstständigen Aufgaben zeigen derzeit ein ähnliches Bild.',
    GermanLearningTrend.renewedAttention =>
      'Verlauf: Nach früher sichereren Aufgaben braucht dieser Lernschritt wieder etwas Aufmerksamkeit.',
    GermanLearningTrend.insufficientEvidence =>
      'Verlauf: Für einen belastbaren zeitlichen Vergleich gibt es noch zu wenige selbstständige Aufgaben.',
  };

  static int _priority(GermanLearningInsightState state) => switch (state) {
    GermanLearningInsightState.needsPractice => 0,
    GermanLearningInsightState.transferCheck => 1,
    GermanLearningInsightState.consolidating => 2,
    GermanLearningInsightState.tentative => 3,
    GermanLearningInsightState.independentlyConfirmed => 4,
  };
}
