import 'german_competency.dart';
import 'german_history_scope.dart';
import 'german_mistake_kind.dart';
import 'german_session.dart';
import 'german_task.dart';
import 'german_task_catalog.dart';
import 'german_reading_evidence_source.dart';
import 'german_sentence_connection_evidence.dart';
import 'german_written_sequence_evidence.dart';
import 'german_revision_evidence_goal.dart';
import 'german_listening_detail_evidence.dart';
import 'german_listening_main_idea_evidence.dart';
import 'german_listening_chronology_evidence.dart';
import 'german_final_consonant_evidence.dart';
import 'german_plural_umlaut_evidence.dart';
import 'german_verb_person_evidence.dart';
import 'german_strong_participle_evidence.dart';

class GermanMistakeFocusPattern {
  const GermanMistakeFocusPattern({
    required this.kind,
    required this.competencyId,
    required this.count,
    required this.latestAt,
    required this.evidenceTaskIds,
    required this.cleanEvidenceCount,
    required this.guidedEvidenceCount,
    this.guidedTaskIds = const <String>{},
    this.scaffoldExposureTaskIds = const <String>{},
    this.revisionGoal,
    this.recordedExposureTaskIds=const <String>{},
  });

  final GermanMistakeKind kind;
  final GermanCompetencyId competencyId;
  final int count;
  final DateTime latestAt;
  final Set<String> evidenceTaskIds;
  final int cleanEvidenceCount;
  final int guidedEvidenceCount;
  final Set<String> guidedTaskIds;
  final Set<String> scaffoldExposureTaskIds;
  // Transient scope derived from the authored revision goal; no stored subtype.
  final GermanRevisionEvidenceGoal? revisionGoal;
  // All recorded source exposures for goals requiring unseen confirmation.
  final Set<String> recordedExposureTaskIds;
  bool get precisionRevision => revisionGoal==GermanRevisionEvidenceGoal.precision;
  bool get repetitionRevision => revisionGoal==GermanRevisionEvidenceGoal.repetition;
  bool get sequenceRevision => revisionGoal==GermanRevisionEvidenceGoal.sequence;
  bool get listeningDetail => GermanMistakeFocus.isListeningDetailFocus(kind,competencyId);
  bool get listeningMainIdea => GermanMistakeFocus.isListeningMainIdeaFocus(kind,competencyId);
  bool get listeningChronology => GermanMistakeFocus.isListeningChronologyFocus(kind,competencyId);
  bool get scopedListening => listeningDetail || listeningMainIdea || listeningChronology;
  bool get finalConsonant => GermanMistakeFocus.isFinalConsonantFocus(kind,competencyId);
  bool get pluralUmlaut => GermanMistakeFocus.isPluralUmlautFocus(kind,competencyId);
  bool get verbPersonEnding => GermanMistakeFocus.isVerbPersonFocus(kind,competencyId);
  bool get strongParticipleEnding => GermanMistakeFocus.isStrongParticipleFocus(kind,competencyId);
  bool get requiresUnseenSourceConfirmation => sequenceRevision || scopedListening || finalConsonant || pluralUmlaut || verbPersonEnding || strongParticipleEnding;
  String get label => precisionRevision ? 'genauere Wortwahl anwenden'
      : repetitionRevision ? 'Wiederholungen mit passenden Fürwörtern vermeiden'
      : sequenceRevision ? 'Zeitfolge im Text verständlich ausdrücken'
      : listeningDetail ? 'gehörte Informationen der Frage zuordnen'
      : listeningMainIdea ? 'Hauptaussagen von gehörten Einzelheiten unterscheiden'
      : listeningChronology ? 'gehörte Ereignisse in ihre Reihenfolge bringen' : kind.label;
  String get tip => precisionRevision
      ? 'Ersetze nur die verlangte ungenaue Formulierung und erhalte die Aussage.'
      : repetitionRevision
          ? 'Prüfe, auf wen oder was sich das Fürwort bezieht, und erhalte alle Aussagen.'
          : sequenceRevision
              ? 'Ordne die Handlungen gedanklich und prüfe, ob die verlangten Zeitwörter zu den jeweiligen Schritten passen.'
              : listeningDetail
                  ? 'Lass erst die Frage erfassen und den Hörtext bei Bedarf erneut abspielen. Prüfe jede Auswahl einzeln.'
                  : listeningMainIdea
                      ? 'Frage nach dem wichtigsten Gedanken. Eine wirklich gehörte Einzelheit muss nicht zur Hauptaussage gehören.'
                      : listeningChronology
                          ? 'Lass die Geschichte bei Bedarf erneut abspielen. Frage nach dem Anfang und danach, welches Ereignis jeweils folgt.'
                          : kind.tip;

  bool get needsGuidedPractice =>
      cleanEvidenceCount == 0 && guidedEvidenceCount == 0;
  bool get needsIndependentConfirmation => !needsGuidedPractice;
}

class GermanMistakeFocus {
  const GermanMistakeFocus(this.patterns);

  final List<GermanMistakeFocusPattern> patterns;

  bool get isEmpty => patterns.isEmpty;

  static bool isProductiveConnectionFocus(GermanMistakeKind kind, GermanCompetencyId competency) =>
      kind == GermanMistakeKind.sentenceConnection &&
      competency == GermanCompetencyId.sentenceConnections;

  static bool isWrittenSequenceFocus(GermanMistakeKind kind, GermanCompetencyId competency) =>
      kind == GermanMistakeKind.textSequence && competency == GermanCompetencyId.textSequence;
  static bool isListeningDetailFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      kind==GermanMistakeKind.listening && competency==GermanCompetencyId.listeningComprehension;
  static bool isListeningMainIdeaFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      kind==GermanMistakeKind.listening && competency==GermanCompetencyId.listeningMainIdeas;
  static bool isListeningChronologyFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      kind==GermanMistakeKind.textSequence && competency==GermanCompetencyId.oralRetelling;
  static bool isScopedListeningFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      isListeningDetailFocus(kind,competency) || isListeningMainIdeaFocus(kind,competency) ||
      isListeningChronologyFocus(kind,competency);
  static bool isFinalConsonantFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      kind==GermanMistakeKind.finalConsonant && competency==GermanCompetencyId.spellingStrategies;
  static bool isPluralUmlautFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      kind==GermanMistakeKind.pluralUmlaut && competency==GermanCompetencyId.singularPlural;
  static bool isVerbPersonFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      kind==GermanMistakeKind.verbPersonEnding && competency==GermanCompetencyId.verbInflection;
  static bool isStrongParticipleFocus(GermanMistakeKind kind,GermanCompetencyId competency) =>
      kind==GermanMistakeKind.strongParticipleEnding && competency==GermanCompetencyId.verbTenses;
  static bool isStructuredApplicationFocus(GermanMistakeKind kind, GermanCompetencyId competency,
      {GermanRevisionEvidenceGoal? revisionGoal}) =>
      isProductiveConnectionFocus(kind,competency) || isWrittenSequenceFocus(kind,competency) || isScopedListeningFocus(kind,competency) ||
      isFinalConsonantFocus(kind,competency) || isPluralUmlautFocus(kind,competency) || isVerbPersonFocus(kind,competency) || isStrongParticipleFocus(kind,competency) ||
      (revisionGoal!=null && kind==GermanMistakeKind.textRevision && competency==GermanCompetencyId.textRevision);

  static bool _structuredApplies(GermanCompetencyId competency,GermanTask task,{GermanRevisionEvidenceGoal? revisionGoal}) =>
      competency == GermanCompetencyId.verbTenses
          ? GermanStrongParticipleEvidence.appliesTo(task)
          : competency == GermanCompetencyId.verbInflection
          ? GermanVerbPersonEvidence.appliesTo(task)
          : competency == GermanCompetencyId.singularPlural
          ? GermanPluralUmlautEvidence.appliesTo(task)
          : competency == GermanCompetencyId.spellingStrategies
          ? GermanFinalConsonantEvidence.appliesTo(task)
          : competency == GermanCompetencyId.oralRetelling
          ? GermanListeningChronologyEvidence.appliesTo(task)
          : competency == GermanCompetencyId.listeningMainIdeas
          ? GermanListeningMainIdeaEvidence.appliesTo(task)
          : competency == GermanCompetencyId.listeningComprehension
          ? GermanListeningDetailEvidence.appliesTo(task)
          : competency == GermanCompetencyId.textSequence
          ? GermanWrittenSequenceEvidence.appliesTo(task)
          : competency==GermanCompetencyId.textRevision
              ? GermanRevisionEvidence.appliesTo(revisionGoal,task)
              : GermanSentenceConnectionEvidence.appliesTo(task);
  static bool _structuredGuided(GermanCompetencyId competency,GermanTask task,{GermanRevisionEvidenceGoal? revisionGoal}) =>
      competency == GermanCompetencyId.verbTenses
          ? GermanStrongParticipleEvidence.isGuided(task)
          : competency == GermanCompetencyId.verbInflection
          ? GermanVerbPersonEvidence.isGuided(task)
          : competency == GermanCompetencyId.singularPlural
          ? GermanPluralUmlautEvidence.isGuided(task)
          : competency == GermanCompetencyId.spellingStrategies
          ? GermanFinalConsonantEvidence.isGuided(task)
          : competency == GermanCompetencyId.oralRetelling
          ? GermanListeningChronologyEvidence.isGuided(task)
          : competency == GermanCompetencyId.listeningMainIdeas
          ? GermanListeningMainIdeaEvidence.isGuided(task)
          : competency == GermanCompetencyId.listeningComprehension
          ? GermanListeningDetailEvidence.isGuided(task)
          : competency == GermanCompetencyId.textSequence
          ? GermanWrittenSequenceEvidence.isGuided(task)
          : competency==GermanCompetencyId.textRevision
              ? GermanRevisionEvidence.isGuided(revisionGoal,task)
              : GermanSentenceConnectionEvidence.isGuided(task);
  static bool _structuredIndependent(GermanCompetencyId competency,GermanTask task,{GermanRevisionEvidenceGoal? revisionGoal}) =>
      competency == GermanCompetencyId.verbTenses
          ? GermanStrongParticipleEvidence.isIndependent(task)
          : competency == GermanCompetencyId.verbInflection
          ? GermanVerbPersonEvidence.isIndependent(task)
          : competency == GermanCompetencyId.singularPlural
          ? GermanPluralUmlautEvidence.isIndependent(task)
          : competency == GermanCompetencyId.spellingStrategies
          ? GermanFinalConsonantEvidence.isIndependent(task)
          : competency == GermanCompetencyId.oralRetelling
          ? GermanListeningChronologyEvidence.isCompleteOrder(task)
          : competency == GermanCompetencyId.listeningMainIdeas
          ? GermanListeningMainIdeaEvidence.isFullMarking(task)
          : competency == GermanCompetencyId.listeningComprehension
          ? GermanListeningDetailEvidence.isFullMarking(task)
          : competency == GermanCompetencyId.textSequence
          ? GermanWrittenSequenceEvidence.isCompleteOrder(task)
          : competency==GermanCompetencyId.textRevision
              ? GermanRevisionEvidence.isProductive(revisionGoal,task)
              : GermanSentenceConnectionEvidence.isProductive(task);
  static String _structuredKey(GermanCompetencyId competency,GermanTask task,{GermanRevisionEvidenceGoal? revisionGoal}) =>
      competency == GermanCompetencyId.verbTenses
          ? GermanStrongParticipleEvidence.key(task)
          : competency == GermanCompetencyId.verbInflection
          ? GermanVerbPersonEvidence.key(task)
          : competency == GermanCompetencyId.singularPlural
          ? GermanPluralUmlautEvidence.key(task)
          : competency == GermanCompetencyId.spellingStrategies
          ? GermanFinalConsonantEvidence.key(task)
          : competency == GermanCompetencyId.oralRetelling
          ? GermanListeningChronologyEvidence.key(task)
          : competency == GermanCompetencyId.listeningMainIdeas
          ? GermanListeningMainIdeaEvidence.key(task)
          : competency == GermanCompetencyId.listeningComprehension
          ? GermanListeningDetailEvidence.key(task)
          : competency == GermanCompetencyId.textSequence
          ? GermanWrittenSequenceEvidence.key(task)
          : competency==GermanCompetencyId.textRevision
              ? GermanRevisionEvidence.key(revisionGoal,task)
              : GermanSentenceConnectionEvidence.key(task);

  // A different ID or paraphrase of an authored scenario is not fresh
  // evidence. These keys are explicit and scoped to the reading competency.
  static bool isFreshFor(GermanMistakeFocusPattern pattern, GermanTask task) {
    if (pattern.evidenceTaskIds.contains(task.id)) return false;
    if (isStructuredApplicationFocus(pattern.kind,pattern.competencyId,revisionGoal:pattern.revisionGoal)) {
      if (!_structuredApplies(pattern.competencyId,task,revisionGoal:pattern.revisionGoal)) return true;
      final priorIds = <String>{
        ...pattern.evidenceTaskIds,
        if (_structuredIndependent(pattern.competencyId,task,revisionGoal:pattern.revisionGoal))
          ...pattern.scaffoldExposureTaskIds,
        if (pattern.requiresUnseenSourceConfirmation) ...pattern.recordedExposureTaskIds,
      };
      final source=_structuredKey(pattern.competencyId,task,revisionGoal:pattern.revisionGoal);
      return !priorIds.any((id){
        final previous=GermanTaskCatalog.byId(id);
        return previous!=null && _structuredKey(pattern.competencyId,previous,revisionGoal:pattern.revisionGoal)==source;
      });
    }
    if (readingEvidenceCompetency(pattern.kind) == null) return true;
    final priorIds = <String>{
      ...pattern.evidenceTaskIds,
      if (task.interaction == GermanTaskInteraction.singleChoice)
        ...pattern.scaffoldExposureTaskIds,
    };
    final source=GermanReadingEvidenceSource.key(task);
    return !priorIds.any((id) {
      final previous=GermanTaskCatalog.byId(id);
      return previous!=null && GermanReadingEvidenceSource.key(previous)==source;
    });
  }

  static GermanCompetencyId? readingEvidenceCompetency(GermanMistakeKind kind) =>
      switch(kind) {
        GermanMistakeKind.readingInferenceEvidence => GermanCompetencyId.readingInference,
        GermanMistakeKind.readingDetailEvidence => GermanCompetencyId.textInformation,
        _ => null,
      };

  bool isGuidedPriority(GermanTask task) {
    for (final pattern in patterns) {
      if (!pattern.needsGuidedPractice) continue;
      if (!isFreshFor(pattern, task)) continue;
      if (pattern.kind==GermanMistakeKind.spelling &&
          pattern.competencyId==GermanCompetencyId.spellingStrategies &&
          GermanFinalConsonantEvidence.appliesTo(task)) continue;
      if (pattern.kind==GermanMistakeKind.listening &&
          pattern.competencyId==GermanCompetencyId.oralRetelling &&
          GermanListeningChronologyEvidence.appliesTo(task)) continue;
      if (pattern.kind==GermanMistakeKind.textRevision && pattern.competencyId==GermanCompetencyId.textRevision &&
          pattern.revisionGoal==null && GermanRevisionEvidence.goalFor(task)!=null) continue;
      if (isStructuredApplicationFocus(pattern.kind,pattern.competencyId,revisionGoal:pattern.revisionGoal)) {
        if (_structuredGuided(pattern.competencyId,task,revisionGoal:pattern.revisionGoal)) return true;
        continue;
      }
      final matches =
          task.competencyId == pattern.competencyId ||
          _relatedCompetencies(pattern.kind).contains(task.competencyId);
      if (matches && _guidedInteraction(pattern.kind, task)) return true;
    }
    return false;
  }

  int priorityFor(GermanTask task) {
    var best = 0;
    for (final pattern in patterns) {
      if (pattern.kind==GermanMistakeKind.spelling &&
          pattern.competencyId==GermanCompetencyId.spellingStrategies &&
          GermanFinalConsonantEvidence.appliesTo(task)) continue;
      if (pattern.kind==GermanMistakeKind.listening &&
          pattern.competencyId==GermanCompetencyId.oralRetelling &&
          GermanListeningChronologyEvidence.appliesTo(task)) continue;
      if (pattern.kind==GermanMistakeKind.textRevision && pattern.competencyId==GermanCompetencyId.textRevision &&
          pattern.revisionGoal==null && GermanRevisionEvidence.goalFor(task)!=null) continue;
      final structuredApplication=isStructuredApplicationFocus(pattern.kind,pattern.competencyId,revisionGoal:pattern.revisionGoal);
      if (structuredApplication && !_structuredApplies(pattern.competencyId,task,revisionGoal:pattern.revisionGoal)) continue;
      var match = 0;
      if (task.competencyId == pattern.competencyId) {
        match = 3;
      } else if (_relatedCompetencies(
        pattern.kind,
      ).contains(task.competencyId)) {
        match = 2;
      }
      if (match == 0) continue;

      var score = match * 100 + (pattern.count > 9 ? 9 : pattern.count);
      if (pattern.needsGuidedPractice) {
        if (structuredApplication ? _structuredGuided(pattern.competencyId,task,revisionGoal:pattern.revisionGoal) : _guidedInteraction(pattern.kind, task)) score += 120;
        if (task.competencyId != pattern.competencyId) score += 25;
      } else {
        if (structuredApplication ? _structuredIndependent(pattern.competencyId,task,revisionGoal:pattern.revisionGoal) : _independentInteraction(pattern.kind, task)) {
          score += 45;
          // Once structured practice has succeeded, prefer transfer into a
          // related productive task over another copy of the original format.
          if (task.competencyId != pattern.competencyId) score += 130;
        }
        if (task.competencyId == pattern.competencyId) score += 25;
      }
      if (_preferredInteraction(pattern.kind, task)) score += 10;
      // A recurring pattern should be checked with fresh evidence rather than
      // by serving the exact task whose answer may now be memorised.
      if (!isFreshFor(pattern, task)) {
        score -= readingEvidenceCompetency(pattern.kind) != null || structuredApplication ? 160 : 80;
      }
      if (score > best) best = score;
    }
    return best;
  }

  static bool _guidedInteraction(GermanMistakeKind kind, GermanTask task) =>
      switch (kind) {
        GermanMistakeKind.capitalization ||
        GermanMistakeKind.spelling ||
        GermanMistakeKind.punctuation ||
        GermanMistakeKind.capitalizationAndPunctuation ||
        GermanMistakeKind.endingPunctuation ||
        GermanMistakeKind.directSpeechPunctuation =>
          task.interaction == GermanTaskInteraction.tokenSelection ||
              task.interaction == GermanTaskInteraction.wordBuilder,
        GermanMistakeKind.readingInferenceEvidence ||
        GermanMistakeKind.readingDetailEvidence =>
          task.competencyId == readingEvidenceCompetency(kind) &&
              task.interaction == GermanTaskInteraction.tokenSelection &&
              !task.requiresSpeech,
        GermanMistakeKind.textRevision =>
          task.interaction == GermanTaskInteraction.singleChoice ||
              task.interaction == GermanTaskInteraction.tokenSelection ||
              task.interaction == GermanTaskInteraction.wordBuilder,
        GermanMistakeKind.wordOrder ||
        GermanMistakeKind.textSequence ||
        GermanMistakeKind.sentenceConnection =>
          task.interaction == GermanTaskInteraction.wordOrder,
        GermanMistakeKind.wordBuilding =>
          task.interaction == GermanTaskInteraction.wordBuilder,
        GermanMistakeKind.listening =>
          task.requiresSpeech &&
              (task.interaction == GermanTaskInteraction.listeningChoice ||
                  task.interaction == GermanTaskInteraction.tokenSelection),
        _ => _preferredInteraction(kind, task),
      };

  static bool _independentInteraction(
    GermanMistakeKind kind,
    GermanTask task,
  ) => switch (kind) {
    GermanMistakeKind.readingInferenceEvidence ||
    GermanMistakeKind.readingDetailEvidence =>
      task.competencyId == readingEvidenceCompetency(kind) &&
          task.interaction == GermanTaskInteraction.singleChoice &&
          !task.requiresSpeech,
    GermanMistakeKind.capitalization ||
    GermanMistakeKind.spelling ||
    GermanMistakeKind.punctuation ||
    GermanMistakeKind.capitalizationAndPunctuation ||
    GermanMistakeKind.endingPunctuation ||
    GermanMistakeKind.directSpeechPunctuation ||
    GermanMistakeKind.missingWord ||
    GermanMistakeKind.extraWord ||
    GermanMistakeKind.sentenceConnection ||
    GermanMistakeKind.textRevision =>
      task.interaction == GermanTaskInteraction.typedText,
    GermanMistakeKind.wordOrder || GermanMistakeKind.textSequence =>
      task.interaction == GermanTaskInteraction.wordOrder ||
          task.interaction == GermanTaskInteraction.typedText,
    GermanMistakeKind.wordBuilding =>
      task.interaction == GermanTaskInteraction.wordBuilder ||
          task.interaction == GermanTaskInteraction.typedText,
    GermanMistakeKind.listening =>
      task.requiresSpeech &&
          (task.interaction == GermanTaskInteraction.wordOrder ||
              task.interaction == GermanTaskInteraction.tokenSelection),
    _ => _preferredInteraction(kind, task),
  };

  static bool _preferredInteraction(GermanMistakeKind kind, GermanTask task) =>
      switch (kind) {
        GermanMistakeKind.selectionMissing ||
        GermanMistakeKind.selectionExtra ||
        GermanMistakeKind.selectionSwap ||
        GermanMistakeKind.selectionMixed =>
          task.interaction == GermanTaskInteraction.tokenSelection,
        GermanMistakeKind.wordOrder ||
        GermanMistakeKind.alphabeticalOrder ||
        GermanMistakeKind.textSequence =>
          task.interaction == GermanTaskInteraction.wordOrder,
        GermanMistakeKind.wordBuilding =>
          task.interaction == GermanTaskInteraction.wordBuilder,
        GermanMistakeKind.listening => task.requiresSpeech,
        _ => false,
      };

  static Set<GermanCompetencyId> _relatedCompetencies(GermanMistakeKind kind) =>
      switch (kind) {
        GermanMistakeKind.capitalization => <GermanCompetencyId>{
          GermanCompetencyId.nounArticle,
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.endingPunctuation => <GermanCompetencyId>{
          GermanCompetencyId.sentencePunctuation,
          GermanCompetencyId.sentenceTypes,
          GermanCompetencyId.sentenceWriting,
        },
        GermanMistakeKind.punctuation ||
        GermanMistakeKind.capitalizationAndPunctuation => <GermanCompetencyId>{
          GermanCompetencyId.sentencePunctuation,
          GermanCompetencyId.directSpeechPunctuation,
          GermanCompetencyId.sentenceConnections,
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.wordOrder => <GermanCompetencyId>{
          GermanCompetencyId.sentenceWordOrder,
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.sentenceConnections,
          GermanCompetencyId.textSequence,
        },
        GermanMistakeKind.spelling => <GermanCompetencyId>{
          GermanCompetencyId.spellingStrategies,
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.missingWord ||
        GermanMistakeKind.extraWord => <GermanCompetencyId>{
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.sentenceConnections,
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.readingInferenceEvidence ||
        GermanMistakeKind.readingDetailEvidence ||
        GermanMistakeKind.finalConsonant ||
        GermanMistakeKind.pluralUmlaut ||
        GermanMistakeKind.verbPersonEnding ||
        GermanMistakeKind.strongParticipleEnding => const <GermanCompetencyId>{},
        GermanMistakeKind.wordRecognition => <GermanCompetencyId>{
          GermanCompetencyId.wordRecognition,
        },
        GermanMistakeKind.letterSound => <GermanCompetencyId>{
          GermanCompetencyId.letterSoundMatch,
        },
        GermanMistakeKind.listening => <GermanCompetencyId>{
          GermanCompetencyId.listeningComprehension,
          GermanCompetencyId.conversationRules,
          GermanCompetencyId.oralRetelling,
          GermanCompetencyId.listeningMainIdeas,
          GermanCompetencyId.presentationStructure,
          GermanCompetencyId.discussionReasoning,
        },
        GermanMistakeKind.alphabeticalOrder => <GermanCompetencyId>{
          GermanCompetencyId.alphabeticalOrder,
          GermanCompetencyId.dictionarySkills,
        },
        GermanMistakeKind.textSequence => <GermanCompetencyId>{
          GermanCompetencyId.textSequence,
          GermanCompetencyId.oralRetelling,
          GermanCompetencyId.presentationStructure,
        },
        GermanMistakeKind.wordBuilding => <GermanCompetencyId>{
          GermanCompetencyId.wordBuilding,
          GermanCompetencyId.syllableSegmentation,
          GermanCompetencyId.spellingStrategies,
          GermanCompetencyId.compoundWords,
          GermanCompetencyId.verbInflection,
          GermanCompetencyId.verbTenses,
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.directSpeechPunctuation => <GermanCompetencyId>{
          GermanCompetencyId.directSpeechPunctuation,
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.sentenceConnection => <GermanCompetencyId>{
          GermanCompetencyId.sentenceConnections,
          GermanCompetencyId.sentenceWriting,
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.textRevision => <GermanCompetencyId>{
          GermanCompetencyId.textRevision,
        },
        GermanMistakeKind.selectionMissing ||
        GermanMistakeKind.selectionExtra ||
        GermanMistakeKind.selectionSwap ||
        GermanMistakeKind.selectionMixed => const <GermanCompetencyId>{},
      };
}

class GermanMistakeFocusAnalyzer {
  const GermanMistakeFocusAnalyzer._();

  static GermanMistakeFocus analyze({
    required Iterable<GermanSessionResult> history,
    DateTime? now,
    Duration window = const Duration(days: 21),
    int minimumOccurrences = 2,
    int minimumDistinctEvidenceTasks = 2,
    int cleanEvidenceToResolve = 2,
    Duration minimumConfirmationDelay = const Duration(hours: 12),
  }) {
    final sessions = GermanHistoryScope.unique(history).toList(growable: false);
    if (sessions.isEmpty) {
      return const GermanMistakeFocus(<GermanMistakeFocusPattern>[]);
    }

    final latestSession = sessions
        .map((session) => session.finishedAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final reference = now ?? latestSession;
    final cutoff = reference.subtract(window);
    final recent = sessions
        .where(
          (session) =>
              !session.finishedAt.isAfter(reference) &&
              !session.finishedAt.isBefore(cutoff),
        )
        .toList(growable: false);

    final stats =
        <
          ({GermanMistakeKind kind, GermanCompetencyId competency, GermanRevisionEvidenceGoal? revisionGoal}),
          _MistakeStats
        >{};
    for (final session in recent) {
      for (final result in session.taskResults) {
        final observedKind = result.firstMistakeKind;
        // Reading with read-aloud support cannot diagnose independent decoding.
        if (observedKind == null || result.usedReadAloud) continue;
        final observedTask=GermanTaskCatalog.byId(result.taskId);
        // Keep the original stored error shape for immediate feedback. At
        // focus analysis only, two actual detail tasks can share a listening
        // goal even if one response missed or added a marked detail.
        var kind=observedKind;
        if(result.competencyId==GermanCompetencyId.spellingStrategies &&
            observedKind==GermanMistakeKind.spelling && observedTask!=null &&
            GermanFinalConsonantEvidence.appliesTo(observedTask) && result.incorrectAttempts>0){
          kind=GermanMistakeKind.finalConsonant;
        }
        if(result.competencyId==GermanCompetencyId.oralRetelling &&
            (observedKind==GermanMistakeKind.listening || observedKind==GermanMistakeKind.textSequence)){
          if(observedTask==null || result.incorrectAttempts==0 || observedTask.competencyId!=result.competencyId)continue;
          if(GermanListeningChronologyEvidence.observes(observedTask,observedKind)){
            kind=GermanMistakeKind.textSequence;
          }else if(observedKind==GermanMistakeKind.textSequence || GermanListeningChronologyEvidence.appliesTo(observedTask)){
            continue;
          }
        }
        if((result.competencyId==GermanCompetencyId.listeningComprehension ||
            result.competencyId==GermanCompetencyId.listeningMainIdeas) &&
           GermanListeningDetailEvidence.isDetailObservationKind(observedKind)){
          if(observedTask==null || result.incorrectAttempts==0 ||
             observedTask.competencyId!=result.competencyId)continue;
          final observed=result.competencyId==GermanCompetencyId.listeningMainIdeas
              ? GermanListeningMainIdeaEvidence.observes(observedTask,observedKind)
              : GermanListeningDetailEvidence.observes(observedTask,observedKind);
          if(!observed)continue;
          kind=GermanMistakeKind.listening;
        }
        final readingCompetency = GermanMistakeFocus.readingEvidenceCompetency(kind);
        if (readingCompetency != null) {
          final task = GermanTaskCatalog.byId(result.taskId);
          if (task == null || task.requiresSpeech ||
              task.competencyId != readingCompetency ||
              result.competencyId != task.competencyId ||
              task.interaction != GermanTaskInteraction.singleChoice ||
              result.incorrectAttempts == 0) continue;
        }
        final revisionGoal=kind==GermanMistakeKind.textRevision &&
            result.competencyId==GermanCompetencyId.textRevision && observedTask!=null
            ? GermanRevisionEvidence.goalFor(observedTask) : null;
        if (GermanMistakeFocus.isStructuredApplicationFocus(kind,result.competencyId,revisionGoal:revisionGoal)) {
          final task=GermanTaskCatalog.byId(result.taskId);
          if(task==null || !GermanMistakeFocus._structuredApplies(result.competencyId,task,revisionGoal:revisionGoal) ||
             result.incorrectAttempts==0) continue;
        }
        final key = (kind: kind, competency: result.competencyId, revisionGoal:revisionGoal);
        final stat = stats.putIfAbsent(key, _MistakeStats.new);
        stat.count += 1;
        stat.taskIds.add(result.taskId);
        if (stat.firstAt == null || session.finishedAt.isBefore(stat.firstAt!)) {
          stat.firstAt = session.finishedAt;
        }
        if (stat.latestAt == null ||
            session.finishedAt.isAfter(stat.latestAt!)) {
          stat.latestAt = session.finishedAt;
        }
      }
    }

    final patterns = <GermanMistakeFocusPattern>[];
    for (final entry in stats.entries) {
      final stat = entry.value;
      final latestAt = stat.latestAt;
      final readingCompetency = GermanMistakeFocus.readingEvidenceCompetency(entry.key.kind);
      final structuredApplication=GermanMistakeFocus.isStructuredApplicationFocus(entry.key.kind,entry.key.competency,revisionGoal:entry.key.revisionGoal);
      final usesSources=readingCompetency!=null || structuredApplication;
      String sourceKey(GermanTask task) => structuredApplication
          ? GermanMistakeFocus._structuredKey(entry.key.competency,task,revisionGoal:entry.key.revisionGoal) : GermanReadingEvidenceSource.key(task);
      final errorSources = usesSources
          ? stat.taskIds.map((id)=>sourceKey(GermanTaskCatalog.byId(id)!)).toSet()
          : const <String>{};
      final distinctErrors = usesSources ? errorSources.length : stat.taskIds.length;
      if (stat.count < minimumOccurrences ||
          distinctErrors < minimumDistinctEvidenceTasks ||
          latestAt == null) {
        continue;
      }

      // A recurring error is not considered resolved by immediate retry
      // success. Require later, independent evidence and count distinct tasks
      // so memorising one answer cannot clear the focus by itself.
      final confirmationCutoff = latestAt.add(minimumConfirmationDelay);
      final cleanTaskIds = <String>{};
      final guidedTaskIds = <String>{};
      final related = GermanMistakeFocus._relatedCompetencies(entry.key.kind);
      final scaffoldExposureTaskIds = <String>{};
      final firstExposureBySource = <String,DateTime>{};
      final recordedExposureTaskIds = <String>{};
      final earliestRecordedSource = <String,DateTime>{};
      final earliestRecordedCount = <String,int>{};
      final strictUnseen = entry.key.revisionGoal==GermanRevisionEvidenceGoal.sequence ||
          GermanMistakeFocus.isScopedListeningFocus(entry.key.kind,entry.key.competency) ||
          GermanMistakeFocus.isFinalConsonantFocus(entry.key.kind,entry.key.competency) ||
          GermanMistakeFocus.isPluralUmlautFocus(entry.key.kind,entry.key.competency) ||
          GermanMistakeFocus.isVerbPersonFocus(entry.key.kind,entry.key.competency) ||
          GermanMistakeFocus.isStrongParticipleFocus(entry.key.kind,entry.key.competency);
      if (strictUnseen) {
        // Use the entire available history, not merely the 21-day error
        // window. Any recorded earlier exposure to this source disqualifies
        // unseen transfer, regardless of help, answer or format.
        for(final session in sessions){
          if(session.finishedAt.isAfter(reference))continue;
          for(final result in session.taskResults){
            if(result.competencyId!=entry.key.competency)continue;
            final task=GermanTaskCatalog.byId(result.taskId);
            if(task==null || !(GermanMistakeFocus.isListeningChronologyFocus(entry.key.kind,entry.key.competency)
                ? GermanListeningChronologyEvidence.isRecordedSource(task)
                : GermanMistakeFocus.isFinalConsonantFocus(entry.key.kind,entry.key.competency)
                  ? GermanFinalConsonantEvidence.isRecordedSource(task)
                  : GermanMistakeFocus.isPluralUmlautFocus(entry.key.kind,entry.key.competency)
                    ? GermanPluralUmlautEvidence.isRecordedSource(task)
                    : GermanMistakeFocus.isStrongParticipleFocus(entry.key.kind,entry.key.competency)
                      ? GermanStrongParticipleEvidence.isRecordedSource(task)
                      : GermanMistakeFocus._structuredApplies(entry.key.competency,task,revisionGoal:entry.key.revisionGoal)))continue;
            recordedExposureTaskIds.add(result.taskId);
            final source=sourceKey(task);
            final previous=earliestRecordedSource[source];
            if(previous==null || session.finishedAt.isBefore(previous)){
              earliestRecordedSource[source]=session.finishedAt;
              earliestRecordedCount[source]=1;
            }else if(session.finishedAt.isAtSameMomentAs(previous)){
              earliestRecordedCount[source]=(earliestRecordedCount[source]??0)+1;
            }
          }
        }
      }
      if (usesSources) {
        // Exposure is not success: early, incorrect, or read-aloud-supported
        // marking still shows the text. Record it independently of the 12h
        // clean-evidence cutoff. Use session timestamps conservatively.
        for (final session in recent) {
          if (session.finishedAt.isBefore(stat.firstAt!)) continue;
          for (final result in session.taskResults) {
            if (result.competencyId != entry.key.competency) continue;
            final task = GermanTaskCatalog.byId(result.taskId);
            if (task == null ||
                (task.requiresSpeech && !GermanMistakeFocus.isScopedListeningFocus(entry.key.kind,entry.key.competency)) ||
                task.competencyId != entry.key.competency) continue;
            final scaffold = structuredApplication
                ? GermanMistakeFocus._structuredGuided(entry.key.competency,task,revisionGoal:entry.key.revisionGoal)
                : task.interaction == GermanTaskInteraction.tokenSelection;
            if (!scaffold) continue;
            scaffoldExposureTaskIds.add(result.taskId);
            final source=sourceKey(task);
            final previous = firstExposureBySource[source];
            if (previous == null || session.finishedAt.isBefore(previous)) {
              firstExposureBySource[source] = session.finishedAt;
            }
          }
        }
      }
      for (final session in recent) {
        if (session.finishedAt.isBefore(confirmationCutoff)) continue;
        for (final result in session.taskResults) {
          final clean =
              result.independentCorrectFirstTry &&
              result.incorrectAttempts == 0 &&
              result.firstMistakeKind == null;
          if (!clean) continue;
          if (structuredApplication) {
            if(result.competencyId!=entry.key.competency)continue;
            final task=GermanTaskCatalog.byId(result.taskId);
            if(task==null || !GermanMistakeFocus._structuredApplies(entry.key.competency,task,revisionGoal:entry.key.revisionGoal))continue;
            final source=sourceKey(task);
            if(errorSources.contains(source))continue;
            if(GermanMistakeFocus._structuredGuided(entry.key.competency,task,revisionGoal:entry.key.revisionGoal)){
              guidedTaskIds.add(result.taskId);
            }else if(GermanMistakeFocus._structuredIndependent(entry.key.competency,task,revisionGoal:entry.key.revisionGoal)){
              final exposure=firstExposureBySource[source];
              final firstRecorded=earliestRecordedSource[source];
              final unseenAtAnswer=!strictUnseen ||
                  (firstRecorded!=null && firstRecorded.isAtSameMomentAs(session.finishedAt) &&
                      earliestRecordedCount[source]==1);
              if(unseenAtAnswer && (exposure==null || exposure.isAfter(session.finishedAt))) {
                cleanTaskIds.add(result.taskId);
              }
            }
            continue;
          }
          if (readingCompetency != null) {
            // Marking evidence is targeted practice; a fresh complete answer
            // to a question about a different passage is transfer.
            if (result.competencyId != entry.key.competency ||
                stat.taskIds.contains(result.taskId)) continue;
            final task = GermanTaskCatalog.byId(result.taskId);
            if (task == null || task.requiresSpeech ||
                task.competencyId != readingCompetency) continue;
            final source=GermanReadingEvidenceSource.key(task);
            if (errorSources.contains(source)) continue;
            if (task.interaction == GermanTaskInteraction.tokenSelection) {
              guidedTaskIds.add(result.taskId);
            } else if (task.interaction == GermanTaskInteraction.singleChoice) {
              final exposure = firstExposureBySource[source];
              if (exposure == null || exposure.isAfter(session.finishedAt)) {
                cleanTaskIds.add(result.taskId);
              }
            }
            continue;
          }
          if (result.competencyId == entry.key.competency) {
            if(entry.key.kind==GermanMistakeKind.spelling && entry.key.competency==GermanCompetencyId.spellingStrategies){
              final task=GermanTaskCatalog.byId(result.taskId);
              if(task!=null && GermanFinalConsonantEvidence.appliesTo(task))continue;
            }
            if(entry.key.kind==GermanMistakeKind.listening &&
               entry.key.competency==GermanCompetencyId.oralRetelling){
              final task=GermanTaskCatalog.byId(result.taskId);
              if(task!=null && GermanListeningChronologyEvidence.appliesTo(task))continue;
            }
            if(entry.key.kind==GermanMistakeKind.textRevision &&
               entry.key.competency==GermanCompetencyId.textRevision){
              final task=GermanTaskCatalog.byId(result.taskId);
              if(task!=null && GermanRevisionEvidence.goalFor(task)!=null)continue;
            }
            cleanTaskIds.add(result.taskId);
          } else if (related.contains(result.competencyId)) {
            guidedTaskIds.add(result.taskId);
          }
        }
      }
      final cleanEvidenceCount = usesSources
          ? cleanTaskIds.map((id)=>sourceKey(GermanTaskCatalog.byId(id)!)).toSet().length
          : cleanTaskIds.length;
      final guidedEvidenceCount = usesSources
          ? guidedTaskIds.map((id)=>sourceKey(GermanTaskCatalog.byId(id)!)).toSet().length
          : guidedTaskIds.length;
      if (cleanEvidenceCount >= cleanEvidenceToResolve) continue;

      patterns.add(
        GermanMistakeFocusPattern(
          kind: entry.key.kind,
          competencyId: entry.key.competency,
          count: stat.count,
          latestAt: latestAt,
          evidenceTaskIds: Set<String>.unmodifiable(stat.taskIds),
          cleanEvidenceCount: cleanEvidenceCount,
          guidedEvidenceCount: guidedEvidenceCount,
          scaffoldExposureTaskIds: Set<String>.unmodifiable(scaffoldExposureTaskIds),
          guidedTaskIds: Set<String>.unmodifiable(guidedTaskIds),
          revisionGoal:entry.key.revisionGoal,
          recordedExposureTaskIds:Set<String>.unmodifiable(recordedExposureTaskIds),
        ),
      );
    }

    patterns.sort((a, b) {
      final count = b.count.compareTo(a.count);
      if (count != 0) return count;
      final recency = b.latestAt.compareTo(a.latestAt);
      if (recency != 0) return recency;
      final kind = a.kind.index.compareTo(b.kind.index);
      if (kind != 0) return kind;
      final competency=a.competencyId.index.compareTo(b.competencyId.index);
      if(competency!=0)return competency;
      return (a.revisionGoal?.index ?? -1).compareTo(b.revisionGoal?.index ?? -1);
    });
    return GermanMistakeFocus(
      List<GermanMistakeFocusPattern>.unmodifiable(patterns),
    );
  }
}

class _MistakeStats {
  int count = 0;
  DateTime? latestAt;
  DateTime? firstAt;
  final Set<String> taskIds = <String>{};
}
