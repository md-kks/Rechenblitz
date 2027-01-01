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
  grammarSubject, grammarPredicate, grammarTime, grammarPlace, grammarDirection,
  grammarMeans, grammarObject, grammarManner, grammarCircumstances,
  tensePresent, tensePast, tenseFuture, tenseInfinitive, tenseAgreement, tenseAuxiliary, tenseSimplePast,
  articleMasculine, articleFeminine, articleNeuter, pluralDifferentNoun,
  wordNoun, wordVerb, wordManner, personIch, personDu, personThirdOrIhr, personBaseOrPlural, personDuOrThird,
  letterCaseCue, selectedVowel, selectedConsonant, alphabetLater, syllablesTooFew, syllablesTooMany,
  buildStart, buildMiddle, buildOrder, buildSeveral,
  detailPlace, detailThing, detailAction, detailMethod, detailOtherEvent, detailAbsentTime,
  detailWrongPerson, detailOtherPersonEvent, detailLater, inferenceConflict, inferenceUnsupported,
  sequenceEarlier, sequenceLater, sequenceAbsent, sequenceFirstDependency, sequenceDependency,
  mainTopicShift, mainUnsupported,
  dictionaryLater, dictionaryInflectedVerb, dictionaryInflectedAdjective, dictionaryRelatedNoun, dictionaryRangeLate, dictionaryRangeEarly, connectorContrast, connectorAlternative, connectorTime, connectorReason, connectorResult, connectorSubordinator, connectorBefore, revisionRepetition, revisionFragments, revisionWrongOrder, revisionVagueAction, revisionMissingAction,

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
        GermanCompetencyId.subjectPredicate,
        GermanCompetencyId.sentenceConstituents,
        GermanCompetencyId.verbTenses,
        GermanCompetencyId.nounArticle, GermanCompetencyId.singularPlural,
        GermanCompetencyId.adjectiveRecognition, GermanCompetencyId.verbRecognition,
        GermanCompetencyId.verbInflection,
        GermanCompetencyId.letterSoundMatch, GermanCompetencyId.vowelConsonantRecognition,
        GermanCompetencyId.alphabeticalOrder, GermanCompetencyId.syllableSegmentation,
        GermanCompetencyId.wordBuilding,
        GermanCompetencyId.sentenceComprehension, GermanCompetencyId.textInformation,
        GermanCompetencyId.readingInference, GermanCompetencyId.textSequence, GermanCompetencyId.textMainIdea,
        GermanCompetencyId.dictionarySkills, GermanCompetencyId.sentenceConnections, GermanCompetencyId.textRevision,
      ].contains(task.competencyId);

  static bool isLexical(GermanTask task) => appliesTo(task) &&
      const <GermanCompetencyId>[
        GermanCompetencyId.wordRecognition, GermanCompetencyId.wordFamilies, GermanCompetencyId.compoundWords,
      ].contains(task.competencyId);

  static bool isGrammar(GermanTask task) => appliesTo(task) &&
      const <GermanCompetencyId>[
        GermanCompetencyId.subjectPredicate, GermanCompetencyId.sentenceConstituents, GermanCompetencyId.verbTenses,
      ].contains(task.competencyId);

  // The actual original distractors describe these grammatical roles. Their
  // order is the authored choice order, never the shuffled screen order.
  static const _grammarDistractors=<String,List<GermanRuleChoiceError>>{
    'g4-predicate-separable-rest': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarTime],
    'g4-predicate-separable-prepare': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarObject],
    'g4-constituent-means-train': [GermanRuleChoiceError.grammarTime,GermanRuleChoiceError.grammarDirection],
    'g4-constituent-reason-rain': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarCircumstances],
    'g4-tense-perfect-read': [GermanRuleChoiceError.tenseSimplePast,GermanRuleChoiceError.tensePresent],
    'g4-tense-future-plan': [GermanRuleChoiceError.tensePast,GermanRuleChoiceError.tenseAuxiliary],
    'g3-subject-sister': [GermanRuleChoiceError.grammarPredicate,GermanRuleChoiceError.grammarTime],
    'g3-predicate-birds': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarDirection],
    'g3-subject-friends': [GermanRuleChoiceError.grammarPredicate,GermanRuleChoiceError.grammarObject],
    'g3-constituent-where-playground': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarObject],
    'g3-constituent-when-afternoon': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarObject],
    'g3-constituent-where-to-library': [GermanRuleChoiceError.grammarTime,GermanRuleChoiceError.grammarSubject],
    'g3-tense-read': [GermanRuleChoiceError.tensePresent,GermanRuleChoiceError.tenseInfinitive],
    'g3-tense-come': [GermanRuleChoiceError.tensePresent,GermanRuleChoiceError.tenseInfinitive],
    'g3-tense-present': [GermanRuleChoiceError.tensePast,GermanRuleChoiceError.tenseFuture],
    'g3-subject-dog': [GermanRuleChoiceError.grammarPredicate,GermanRuleChoiceError.grammarManner],
    'g3-predicate-play': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarPlace],
    'g3-subject-build': [GermanRuleChoiceError.grammarPredicate,GermanRuleChoiceError.grammarObject],
    'g3-constituent-when': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarMeans],
    'g3-constituent-where': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarObject],
    'g3-constituent-how': [GermanRuleChoiceError.grammarSubject,GermanRuleChoiceError.grammarDirection],
    'g3-tense-play': [GermanRuleChoiceError.tensePresent,GermanRuleChoiceError.tenseInfinitive],
    'g3-tense-go': [GermanRuleChoiceError.tensePresent,GermanRuleChoiceError.tenseAgreement],
    'g3-tense-recognize': [GermanRuleChoiceError.tensePresent,GermanRuleChoiceError.tenseFuture],
  };

  static bool isMorphology(GermanTask task) => appliesTo(task) &&
      const <GermanCompetencyId>[
        GermanCompetencyId.nounArticle, GermanCompetencyId.singularPlural,
        GermanCompetencyId.adjectiveRecognition, GermanCompetencyId.verbRecognition,
        GermanCompetencyId.verbInflection,
      ].contains(task.competencyId);

  static const _inflectionDistractors = <String,List<GermanRuleChoiceError>>{
    'g2-verb-inflect-go': [GermanRuleChoiceError.personIch,GermanRuleChoiceError.personThirdOrIhr],
    'g2-verb-inflect-play-he': [GermanRuleChoiceError.personIch,GermanRuleChoiceError.personBaseOrPlural],
    'g2-verb-inflect-jump-we': [GermanRuleChoiceError.personIch,GermanRuleChoiceError.personThirdOrIhr],
    'g2-verb-inflect-paint-you': [GermanRuleChoiceError.personIch,GermanRuleChoiceError.personThirdOrIhr],
    'g2-verb-inflect-read': [GermanRuleChoiceError.personDuOrThird,GermanRuleChoiceError.personBaseOrPlural],
    'g2-verb-inflect-play': [GermanRuleChoiceError.personThirdOrIhr,GermanRuleChoiceError.personDu],
  };

  static bool isFoundational(GermanTask task) => appliesTo(task) &&
      const <GermanCompetencyId>[
        GermanCompetencyId.letterSoundMatch, GermanCompetencyId.vowelConsonantRecognition,
        GermanCompetencyId.alphabeticalOrder, GermanCompetencyId.syllableSegmentation,
        GermanCompetencyId.wordBuilding,
      ].contains(task.competencyId);

  // Exact authored elementary words. The split is teacher feedback for a
  // submitted distractor, never a pre-marked target.
  static const _syllables=<String,List<String>>{
    'Tomate':['To','ma','te'], 'Tisch':['Tisch'], 'Hase':['Ha','se'],
    'Rakete':['Ra','ke','te'], 'Schuh':['Schuh'], 'Ball':['Ball'],
    'Elefant':['E','le','fant'], 'Wolke':['Wol','ke'], 'Banane':['Ba','na','ne'],
    'Brot':['Brot'], 'Lampe':['Lam','pe'], 'Haus':['Haus'],
  };
  static List<String>? syllablesForSubmittedChoice(GermanTask task,String? answer) =>
      task.competencyId==GermanCompetencyId.syllableSegmentation && answer!=null &&
          task.choices.contains(answer) && !task.accepts(answer) ? _syllables[answer] : null;

  static bool isEditingWorkbook(GermanTask task) => appliesTo(task) &&
      const <GermanCompetencyId>[
        GermanCompetencyId.dictionarySkills, GermanCompetencyId.sentenceConnections, GermanCompetencyId.textRevision,
      ].contains(task.competencyId);

  static bool isDictionaryOrder(GermanTask task) =>
      task.competencyId == GermanCompetencyId.dictionarySkills &&
      const ['g3-dictionary-order', 'g3-dictionary-band'].contains(task.id);

  static bool isDictionaryGuide(GermanTask task) =>
      task.competencyId == GermanCompetencyId.dictionarySkills &&
      const ['g4-dictionary-guide-schmetterling', 'g4-dictionary-guide-schraubenzieher'].contains(task.id);

  // Original catalog distractors in authored order, not presentation order.
  static const _editingDistractors=<String,List<GermanRuleChoiceError>>{
    'g4-revision-time-lamp': [GermanRuleChoiceError.revisionWrongOrder,GermanRuleChoiceError.revisionFragments],
    'g4-revision-time-photo': [GermanRuleChoiceError.revisionWrongOrder,GermanRuleChoiceError.revisionFragments],
    'g4-revision-repeat-gardener': [GermanRuleChoiceError.revisionRepetition,GermanRuleChoiceError.revisionFragments],
    'g4-revision-repeat-boat': [GermanRuleChoiceError.revisionRepetition,GermanRuleChoiceError.revisionFragments],
    'g3-dictionary-order': [GermanRuleChoiceError.dictionaryLater, GermanRuleChoiceError.dictionaryLater],
    'g3-dictionary-band': [GermanRuleChoiceError.dictionaryLater, GermanRuleChoiceError.dictionaryLater],
    'g3-dictionary-lief': [GermanRuleChoiceError.dictionaryInflectedVerb, GermanRuleChoiceError.dictionaryRelatedNoun],
    'g3-dictionary-ging': [GermanRuleChoiceError.dictionaryInflectedVerb, GermanRuleChoiceError.dictionaryRelatedNoun],
    'g3-dictionary-groesser': [GermanRuleChoiceError.dictionaryRelatedNoun, GermanRuleChoiceError.dictionaryInflectedAdjective],
    'g3-dictionary-schoensten': [GermanRuleChoiceError.dictionaryRelatedNoun, GermanRuleChoiceError.dictionaryInflectedAdjective],
    'g4-dictionary-guide-schmetterling': [GermanRuleChoiceError.dictionaryRangeLate, GermanRuleChoiceError.dictionaryRangeEarly],
    'g4-dictionary-guide-schraubenzieher': [GermanRuleChoiceError.dictionaryRangeEarly, GermanRuleChoiceError.dictionaryRangeLate],
    'g4-connect-rain': [GermanRuleChoiceError.connectorContrast, GermanRuleChoiceError.connectorAlternative],
    'g4-connect-sick': [GermanRuleChoiceError.connectorTime, GermanRuleChoiceError.connectorContrast],
    'g4-connect-sequence': [GermanRuleChoiceError.connectorReason, GermanRuleChoiceError.connectorSubordinator],
    'g4-connect-contrast': [GermanRuleChoiceError.connectorReason, GermanRuleChoiceError.connectorResult],
    'g4-connect-reason': [GermanRuleChoiceError.connectorContrast, GermanRuleChoiceError.connectorBefore],
    'g4-connect-time': [GermanRuleChoiceError.connectorReason, GermanRuleChoiceError.connectorContrast],
    'g4-revision-repetition': [GermanRuleChoiceError.revisionRepetition, GermanRuleChoiceError.revisionFragments],
    'g4-revision-order': [GermanRuleChoiceError.revisionWrongOrder, GermanRuleChoiceError.revisionFragments],
    'g4-revision-precise': [GermanRuleChoiceError.revisionVagueAction, GermanRuleChoiceError.revisionMissingAction],
    'g4-revision-specific-verb': [GermanRuleChoiceError.revisionVagueAction, GermanRuleChoiceError.revisionMissingAction],
    'g4-revision-pronoun': [GermanRuleChoiceError.revisionRepetition, GermanRuleChoiceError.revisionFragments],
    'g4-revision-logical-order': [GermanRuleChoiceError.revisionWrongOrder, GermanRuleChoiceError.revisionFragments],
  };

  static bool isReadingWorkbook(GermanTask task) => appliesTo(task) &&
      const <GermanCompetencyId>[
        GermanCompetencyId.sentenceComprehension, GermanCompetencyId.textInformation,
        GermanCompetencyId.readingInference, GermanCompetencyId.textSequence, GermanCompetencyId.textMainIdea,
      ].contains(task.competencyId);

  // The distractor order is the original catalog order, not the shuffled UI.
  static const _readingDistractors=<String,List<GermanRuleChoiceError>>{
    'g2-transfer-parcel': [GermanRuleChoiceError.detailOtherEvent, GermanRuleChoiceError.detailAbsentTime],
    'g2-transfer-puppet': [GermanRuleChoiceError.detailWrongPerson, GermanRuleChoiceError.detailOtherPersonEvent],
    'g2-transfer-seed-box': [GermanRuleChoiceError.detailPlace, GermanRuleChoiceError.detailPlace],
    'g2-transfer-pottery': [GermanRuleChoiceError.detailLater, GermanRuleChoiceError.detailThing],
    'g2-transfer-radio': [GermanRuleChoiceError.detailOtherEvent, GermanRuleChoiceError.detailAbsentTime],
    'g2-transfer-market': [GermanRuleChoiceError.detailThing, GermanRuleChoiceError.detailThing],
    'g2-transfer-ice-rink': [GermanRuleChoiceError.detailWrongPerson, GermanRuleChoiceError.detailOtherPersonEvent],
    'g2-transfer-observatory': [GermanRuleChoiceError.detailPlace, GermanRuleChoiceError.detailPlace],
    'g3-transfer-inference-spill': [GermanRuleChoiceError.inferenceConflict, GermanRuleChoiceError.inferenceUnsupported],
    'g3-transfer-inference-bird-nest': [GermanRuleChoiceError.inferenceConflict, GermanRuleChoiceError.inferenceUnsupported],
    'g3-transfer-inference-picnic-wind': [GermanRuleChoiceError.inferenceConflict, GermanRuleChoiceError.inferenceUnsupported],
    'g3-transfer-inference-frozen-pond': [GermanRuleChoiceError.inferenceConflict, GermanRuleChoiceError.inferenceUnsupported],
    'g1-sentence-understand-cat': [GermanRuleChoiceError.detailPlace,GermanRuleChoiceError.detailPlace],
    'g1-sentence-understand-lina': [GermanRuleChoiceError.detailPlace,GermanRuleChoiceError.detailPlace],
    'g1-sentence-understand-tom': [GermanRuleChoiceError.detailThing,GermanRuleChoiceError.detailThing],
    'g1-sentence-understand-ball': [GermanRuleChoiceError.detailPlace,GermanRuleChoiceError.detailPlace],
    'g1-sentence-understand-grandma': [GermanRuleChoiceError.detailThing,GermanRuleChoiceError.detailThing],
    'g1-sentence-understand-dog': [GermanRuleChoiceError.detailAction,GermanRuleChoiceError.detailAction],
    'g2-text-info-library': [GermanRuleChoiceError.detailThing,GermanRuleChoiceError.detailThing],
    'g2-text-info-zoo': [GermanRuleChoiceError.detailLater,GermanRuleChoiceError.detailThing],
    'g2-text-info-bus': [GermanRuleChoiceError.detailMethod,GermanRuleChoiceError.detailMethod],
    'g2-text-info-cake': [GermanRuleChoiceError.detailWrongPerson,GermanRuleChoiceError.detailOtherPersonEvent],
    'g2-text-info-tuesday': [GermanRuleChoiceError.detailOtherEvent,GermanRuleChoiceError.detailAbsentTime],
    'g2-text-info-school': [GermanRuleChoiceError.detailOtherEvent,GermanRuleChoiceError.detailAbsentTime],
    'g4-inference-wet-dog': [GermanRuleChoiceError.inferenceUnsupported,GermanRuleChoiceError.inferenceUnsupported],
    'g4-inference-early-alarm': [GermanRuleChoiceError.inferenceUnsupported,GermanRuleChoiceError.inferenceUnsupported],
    'g3-inference-sleep': [GermanRuleChoiceError.inferenceConflict,GermanRuleChoiceError.inferenceConflict],
    'g3-inference-raincoat': [GermanRuleChoiceError.inferenceConflict,GermanRuleChoiceError.inferenceUnsupported],
    'g3-inference-lunchbox': [GermanRuleChoiceError.inferenceConflict,GermanRuleChoiceError.inferenceUnsupported],
    'g3-inference-rain': [GermanRuleChoiceError.inferenceConflict,GermanRuleChoiceError.inferenceUnsupported],
    'g3-inference-birthday': [GermanRuleChoiceError.inferenceUnsupported,GermanRuleChoiceError.inferenceUnsupported],
    'g3-inference-cold': [GermanRuleChoiceError.inferenceConflict,GermanRuleChoiceError.inferenceUnsupported],
    'g4-sequence-plant': [GermanRuleChoiceError.sequenceFirstDependency,GermanRuleChoiceError.sequenceDependency],
    'g4-sequence-library': [GermanRuleChoiceError.sequenceFirstDependency,GermanRuleChoiceError.sequenceDependency],
    'g3-sequence-bike': [GermanRuleChoiceError.sequenceLater,GermanRuleChoiceError.sequenceLater],
    'g3-sequence-cocoa': [GermanRuleChoiceError.sequenceEarlier,GermanRuleChoiceError.sequenceAbsent],
    'g3-sequence-homework': [GermanRuleChoiceError.sequenceEarlier,GermanRuleChoiceError.sequenceEarlier],
    'g3-sequence-plant': [GermanRuleChoiceError.sequenceLater,GermanRuleChoiceError.sequenceLater],
    'g3-sequence-salad': [GermanRuleChoiceError.sequenceEarlier,GermanRuleChoiceError.sequenceAbsent],
    'g3-sequence-library': [GermanRuleChoiceError.sequenceEarlier,GermanRuleChoiceError.sequenceEarlier],
    'g4-mainidea-water': [GermanRuleChoiceError.mainTopicShift,GermanRuleChoiceError.mainTopicShift],
    'g4-mainidea-hedgehog': [GermanRuleChoiceError.mainUnsupported,GermanRuleChoiceError.mainUnsupported],
    'g4-mainidea-reading': [GermanRuleChoiceError.mainUnsupported,GermanRuleChoiceError.mainUnsupported],
    'g4-mainidea-bees': [GermanRuleChoiceError.mainTopicShift,GermanRuleChoiceError.mainTopicShift],
    'g4-mainidea-recycling': [GermanRuleChoiceError.mainUnsupported,GermanRuleChoiceError.mainUnsupported],
    'g4-mainidea-birds': [GermanRuleChoiceError.mainUnsupported,GermanRuleChoiceError.mainUnsupported],
  };

  static bool hasCodedSequence(GermanTask task) =>
      isReadingWorkbook(task) && task.competencyId==GermanCompetencyId.textSequence &&
      (task.id=='g4-sequence-plant' || task.id=='g4-sequence-library');

  static List<String> sequenceSourceRows(GermanTask task) {
    final parts=task.prompt.split(' · ');
    if(!hasCodedSequence(task) || parts.length!=4)return parts;
    // Fixed neutral source order, independent of the child's answer.
    return [parts[1],parts[0],parts[3],parts[2]];
  }

  static GermanRuleChoiceError? classify(GermanTask task, String answer) {
    if (!appliesTo(task) || task.accepts(answer) || !task.choices.contains(answer)) return null;
    if(isEditingWorkbook(task)) {
      final wrong=task.choices.where((value)=>!task.accepts(value)).toList();
      final index=wrong.indexOf(answer);
      final errors=_editingDistractors[task.id];
      return errors!=null && index>=0 && index<errors.length ? errors[index]:null;
    }
    if(isReadingWorkbook(task)) {
      final wrong=task.choices.where((value)=>!task.accepts(value)).toList();
      final index=wrong.indexOf(answer);
      final errors=_readingDistractors[task.id];
      return errors!=null && index>=0 && index<errors.length ? errors[index]:null;
    }
    if (isGrammar(task)) {
      final choices=task.choices.where((value)=>!task.accepts(value)).toList();
      final index=choices.indexOf(answer);
      final errors=_grammarDistractors[task.id];
      return errors!=null && index>=0 && index<errors.length ? errors[index] : null;
    }
    if(isFoundational(task)) {
      switch(task.competencyId) {
        case GermanCompetencyId.letterSoundMatch:
          return GermanRuleChoiceError.letterCaseCue;
        case GermanCompetencyId.vowelConsonantRecognition:
          return const ['A','E','I','O','U','Ä','Ö','Ü'].contains(answer)
              ? GermanRuleChoiceError.selectedVowel : GermanRuleChoiceError.selectedConsonant;
        case GermanCompetencyId.alphabeticalOrder:
          // All three original words have distinct first letters.
          return GermanRuleChoiceError.alphabetLater;
        case GermanCompetencyId.syllableSegmentation:
          final selected=_syllables[answer];
          final expected=_syllables[task.acceptedAnswers.single];
          if(selected==null || expected==null || selected.length==expected.length)return null;
          return selected.length<expected.length
              ? GermanRuleChoiceError.syllablesTooFew : GermanRuleChoiceError.syllablesTooMany;
        case GermanCompetencyId.wordBuilding:
          final expected=task.acceptedAnswers.single.toLowerCase();
          final actual=answer.toLowerCase();
          final sortedExpected=expected.split('')..sort();
          final sortedActual=actual.split('')..sort();
          if(sortedExpected.join()==sortedActual.join()) return GermanRuleChoiceError.buildOrder;
          if(expected.length==actual.length && expected.substring(1)==actual.substring(1))return GermanRuleChoiceError.buildStart;
          if(expected.length==actual.length && expected[0]==actual[0] &&
              expected[expected.length-1]==actual[actual.length-1])return GermanRuleChoiceError.buildMiddle;
          return GermanRuleChoiceError.buildSeveral;
        default:return null;
      }
    }
    if (isMorphology(task)) {
      final wrongChoices=task.choices.where((value)=>!task.accepts(value)).toList();
      final index=wrongChoices.indexOf(answer);
      switch(task.competencyId) {
        case GermanCompetencyId.nounArticle:
          return switch(answer) {
            'der'=>GermanRuleChoiceError.articleMasculine,
            'die'=>GermanRuleChoiceError.articleFeminine,
            'das'=>GermanRuleChoiceError.articleNeuter,
            _=>null,
          };
        case GermanCompetencyId.singularPlural:
          // Each authored distractor really is the plural of a different noun.
          // It does not show how the child would form the requested plural.
          return GermanRuleChoiceError.pluralDifferentNoun;
        case GermanCompetencyId.adjectiveRecognition:
          return index==0 ? GermanRuleChoiceError.wordNoun : GermanRuleChoiceError.wordVerb;
        case GermanCompetencyId.verbRecognition:
          if(index==0)return GermanRuleChoiceError.wordNoun;
          return const ['g2-verb-jumps','g2-verb-laughs','g2-verb-runs'].contains(task.id)
              ? GermanRuleChoiceError.wordManner : GermanRuleChoiceError.wordNoun;
        case GermanCompetencyId.verbInflection:
          final types=_inflectionDistractors[task.id];
          return types!=null && index>=0 && index<types.length ? types[index] : null;
        default:return null;
      }
    }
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
    GermanRuleChoiceError.dictionaryLater => (
      'Das gewählte Wort steht alphabetisch später.',
      'Vergleiche bei gleichem Anfang die nächsten Buchstaben.',
      'Gehe Buchstabe für Buchstabe vor, bis sich die Wörter unterscheiden. Vergleiche erst dort ihre Reihenfolge im ABC.',),
    GermanRuleChoiceError.dictionaryInflectedVerb => (
      'Deine Wahl ist die gebeugte Verbform aus dem Satz.',
      'Suche die Grundform eines Verbs, nicht seine Zeitform.',
      'Sprich die Form mit „wir“ und denke an die Form, die im Wörterbuch als Stichwort steht.',),
    GermanRuleChoiceError.dictionaryInflectedAdjective => (
      'Deine Wahl ist noch eine gesteigerte Adjektivform.',
      'Bilde die einfache Eigenschaft ohne Vergleich.',
      'Sprich eine Person oder Sache mit dieser Eigenschaft, dann vergleiche die Grundform mit den Möglichkeiten.',),
    GermanRuleChoiceError.dictionaryRelatedNoun => (
      'Deine Wahl ist ein verwandtes Nomen, nicht die gesuchte Grundform.',
      'Prüfe, welche Wortart das Wort in der Aufgabe hat.',
      'Bilde die Grundform derselben Wortart. Ein verwandtes Nomen kann ein eigenes Wörterbuch-Stichwort sein.',),
    GermanRuleChoiceError.dictionaryRangeLate => (
      'Der gewählte Leitwortbereich beginnt alphabetisch zu spät.',
      'Vergleiche das Suchwort mit dem ersten Leitwort.',
      'Vergleiche die Buchstaben bis zur ersten unterschiedlichen Stelle. Prüfe danach, ob das Suchwort zwischen beiden Leitwörtern liegt.',),
    GermanRuleChoiceError.dictionaryRangeEarly => (
      'Der gewählte Leitwortbereich endet alphabetisch zu früh.',
      'Vergleiche das Suchwort mit dem letzten Leitwort.',
      'Prüfe zuerst die gemeinsame Buchstabenfolge, dann die erste unterschiedliche Stelle. Das Suchwort darf nicht erst nach dem letzten Leitwort stehen.',),
    GermanRuleChoiceError.connectorContrast => (
      'Deine Wahl drückt einen Gegensatz aus.',
      'Prüfe, ob die zweite Aussage der ersten widerspricht oder aus ihr folgt.',
      'Lies beide Gedanken. Frage, ob das zweite Ereignis trotz des ersten passiert oder gerade deswegen.',),
    GermanRuleChoiceError.connectorAlternative => (
      'Deine Wahl stellt eine Alternative gegenüber.',
      'Prüfe, ob sich die beiden Aussagen gegenseitig ausschließen.',
      'Überlege, ob du zwischen zwei Möglichkeiten wählen sollst oder ob der zweite Gedanke aus dem ersten entsteht.',),
    GermanRuleChoiceError.connectorTime => (
      'Deine Wahl bezeichnet eine zeitliche Abfolge.',
      'Prüfe, welche Beziehung zwischen den Gedanken gesucht ist.',
      'Unterscheide zeitliches Nacheinander von Grund oder Folge. Lies auch, wo das gebeugte Verb im zweiten Satz steht.',),
    GermanRuleChoiceError.connectorReason => (
      'Deine Wahl leitet eine Begründung ein.',
      'Prüfe, ob nach einem Grund oder einer anderen Beziehung gefragt wird.',
      'Untersuche, ob die zweite Aussage einen Grund, einen Gegensatz oder die zeitliche Reihenfolge beschreibt. Prüfe auch die Verbposition.',),
    GermanRuleChoiceError.connectorResult => (
      'Deine Wahl bezeichnet eine Folge.',
      'Prüfe, ob die zweite Handlung wirklich eine Folge der ersten ist.',
      'Vergleiche Ursache und Folge mit einem Gegensatz. Lies den ganzen Satz und achte darauf, an welcher Stelle das Verb steht.',),
    GermanRuleChoiceError.connectorSubordinator => (
      'Deine Wahl leitet einen Nebensatz ein.',
      'Prüfe die Beziehung im Satz und die Stellung der gebeugten Verbform.',
      'Lies die vollständige Verbindung. Ein Nebensatz hat meist das gebeugte Verb am Ende; prüfe, ob die vorhandene Satzstellung dazu passt.',),
    GermanRuleChoiceError.connectorBefore => (
      'Deine Wahl bezeichnet ein früheres Ereignis, passt aber hier nicht zur Satzstellung.',
      'Prüfe, ob eine Zeitfolge oder eine Ursache mit Folge ausgedrückt werden soll.',
      'Lies beide Sätze. Prüfe, welche Handlung aus welcher anderen entsteht und ob ein Nebensatz oder ein Hauptsatz gebraucht wird.',),
    GermanRuleChoiceError.revisionRepetition => (
      'Die unnötigen Wiederholungen bleiben in deiner Wahl erhalten.',
      'Suche Wörter, die mehrmals dieselbe Person oder Sache nennen.',
      'Prüfe, wo ein eindeutiges Fürwort statt der erneuten Nennung stehen kann. Alle wichtigen Informationen müssen erhalten bleiben.',),
    GermanRuleChoiceError.revisionFragments => (
      'Deine Wahl besteht nur aus Stichwörtern statt vollständigen Sätzen.',
      'Lies den Ausgangstext und prüfe, welche Informationen deine Wahl noch enthält.',
      'Eine Überarbeitung braucht verständliche vollständige Sätze. Prüfe für jede Handlung, wer was tut und in welcher Reihenfolge.',),
    GermanRuleChoiceError.revisionWrongOrder => (
      'Die Handlungen sind in deiner Wahl in einer unpassenden Reihenfolge.',
      'Überlege, welche Handlung Voraussetzung für die nächste ist.',
      'Stelle dir den Ablauf Schritt für Schritt vor. Prüfe dann, ob die gewählte Fassung mit einer möglichen ersten Handlung beginnt und das Ergebnis am Schluss steht.',),
    GermanRuleChoiceError.revisionVagueAction => (
      'Deine Wahl bezeichnet die Handlung nicht genauer.',
      'Suche das Wort, das die Bewegung oder Handlung beschreibt.',
      'Stell dir die Bewegung aus dem Ausgangssatz vor. Prüfe, welches Verb sie genauer beschreibt, ohne wichtige Informationen wegzulassen.',),
    GermanRuleChoiceError.revisionMissingAction => (
      'In deiner Wahl fehlt die eigentliche Bewegung aus dem Ausgangstext.',
      'Eine Ortsangabe allein beschreibt noch keine Handlung.',
      'Prüfe, ob deine Fassung weiterhin sagt, was das Tier tut und wie es sich bewegt. Wähle eine Fassung mit einer genaueren Handlung.',),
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
    GermanRuleChoiceError.grammarSubject => (
      'Deine Wahl bezeichnet, wer oder was im Satz handelt.',
      'Vergleiche die gewählte Wortgruppe mit der Frage im Arbeitsauftrag.',
      'Stelle zuerst die Frage „Wer oder was?“ an den Satz. Prüfe danach, welche andere Frage der Arbeitsauftrag stellt oder welcher Verbteil gesucht wird.'),
    GermanRuleChoiceError.grammarPredicate => (
      'Deine Wahl ist eine Verbform.',
      'Prüfe, ob nach der Handlung oder nach der handelnden Person gefragt wird.',
      'Suche die Verbform und stelle dann die Frage „Wer oder was?“ an den ganzen Satz. Achte auch auf zusammengehörende Wortgruppen.'),
    GermanRuleChoiceError.grammarTime => (
      'Deine Wahl ist eine Zeitangabe.',
      'Diese Wortgruppe beantwortet die Frage, wann etwas geschieht. Vergleiche das mit dem Auftrag.',
      'Stelle die geforderte Frage direkt an den vollständigen Satz. Wähle die Wortgruppe, die genau darauf antwortet, statt nur den Satzanfang.'),
    GermanRuleChoiceError.grammarPlace => (
      'Deine Wahl bezeichnet einen Ort.',
      'Prüfe, ob nach einem Ort oder nach einem anderen Satzteil gefragt wird.',
      'Stelle die geforderte Frage direkt an den Satz. Prüfe, welche vollständige Wortgruppe wirklich darauf antwortet.'),
    GermanRuleChoiceError.grammarDirection => (
      'Deine Wahl beschreibt einen Weg oder eine Richtung.',
      'Vergleiche die Bedeutung dieser Angabe mit der Frage oder dem gesuchten Satzteil.',
      'Stelle gedanklich die Frage nach dem Weg oder der Richtung und danach die Frage aus dem Arbeitsauftrag. Welche Wortgruppe beantwortet genau die zweite Frage?'),
    GermanRuleChoiceError.grammarMeans => (
      'Deine Wahl beschreibt, womit jemand etwas tut.',
      'Prüfe, ob nach einem Mittel oder nach einer anderen Information gefragt wird.',
      'Stelle die Frage „Womit?“ und anschließend die geforderte Frage an den Satz. Achte darauf, welche Wortgruppe jeweils antwortet.'),
    GermanRuleChoiceError.grammarObject => (
      'Deine Wahl bezeichnet, worauf sich die Handlung richtet.',
      'Überlege, welche Frage die gewählte Wortgruppe beantwortet.',
      'Unterscheide die handelnde Person, das Verb und die Gegenstände oder Personen, auf die sich die Handlung richtet. Vergleiche das mit dem Arbeitsauftrag.'),
    GermanRuleChoiceError.grammarManner => (
      'Deine Wahl beschreibt, wie etwas geschieht.',
      'Prüfe, ob nach der Art und Weise oder nach einem anderen Satzteil gefragt wird.',
      'Stelle die geforderte Frage an den vollständigen Satz und suche die ganze Wortgruppe, die darauf antwortet.'),
    GermanRuleChoiceError.grammarCircumstances => (
      'Deine Wahl enthält Angaben zu Zeit und Ort, nicht zum Grund.',
      'Unterscheide, wann und wo etwas geschieht, von der Frage nach seinem Grund.',
      'Stelle „Wann?“, „Wo?“ und danach die Frage aus dem Auftrag an den Satz. Vergleiche jeweils die vollständigen Antworten.'),
    GermanRuleChoiceError.tensePresent => (
      'Deine Wahl steht für die Gegenwart.',
      'Achte darauf, ob der Satz von heute, früher oder später erzählt.',
      'Lies den Zeithinweis und prüfe das Verb. Steht bereits ein Hilfsverb im Satz, muss die eingesetzte Form auch dazu passen.'),
    GermanRuleChoiceError.tensePast => (
      'Deine Wahl steht für die Vergangenheit.',
      'Prüfe, zu welcher Zeit der Satz etwas beschreibt.',
      'Vergleiche Zeithinweise und Verbformen. Prüfe auch, ob ein Hilfsverb zur Grundform am Satzende passt.'),
    GermanRuleChoiceError.tenseFuture => (
      'Deine Wahl steht für die Zukunft.',
      'Vergleiche die gewählte Zeitform mit der tatsächlichen Verbform.',
      'Lies den Satz langsam und prüfe, ob die Handlung gerade geschieht, schon geschehen ist oder erst erwartet wird.'),
    GermanRuleChoiceError.tenseInfinitive => (
      'Deine Wahl ist die Grundform des Verbs.',
      'Prüfe, ob eine gebeugte Form zur Person und Zeit des Satzes gebraucht wird.',
      'Sprich den vollständigen Satz und frage, wer handelt und wann. Vergleiche die Verbformen damit.'),
    GermanRuleChoiceError.tenseAgreement => (
      'Deine Wahl passt nicht zur Person und Zeit des Satzes.',
      'Prüfe, wer handelt und zu welchem Zeitpunkt.',
      'Vergleiche Einzahl und Mehrzahl der handelnden Person. Kontrolliere danach, welche Verbform zur Zeitangabe passt.'),
    GermanRuleChoiceError.tenseAuxiliary => (
      'Die gewählte Hilfsverbform bildet hier nicht die verlangte Zeitform.',
      'Prüfe, welches Hilfsverb mit der vorhandenen Grundform zusammenpasst.',
      'Lies den Satz mit Zeitangabe und Grundform am Ende. Überlege, wie eine zukünftige Handlung mit einem Hilfsverb gebildet wird.'),
    GermanRuleChoiceError.tenseSimplePast => (
      'Deine Wahl ist eine einfache Vergangenheitsform.',
      'Im Satz steht bereits ein Hilfsverb. Prüfe, welche Verbform es ergänzt.',
      'Unterscheide eine einzelne gebeugte Vergangenheitsform vom Perfekt aus Hilfsverb und zweitem Verbteil.'),
    GermanRuleChoiceError.articleMasculine => (
      'Deine Wahl ist die männliche Artikelform in der Einzahl.',
      'Sprich den gewählten Artikel zusammen mit dem Nomen.',
      'Vergleiche, wie die drei möglichen bestimmten Artikel mit dem Nomen in seiner Grundform klingen. Denke an die Form, die du im Alltag zu diesem Wort verwendest.'),
    GermanRuleChoiceError.articleFeminine => (
      'Deine Wahl ist die weibliche Artikelform in der Einzahl.',
      'Lies Artikel und Nomen als gemeinsame Wortgruppe.',
      'Prüfe den bestimmten Artikel beim einzelnen Gegenstand. Verwechsle ihn nicht mit der Artikelform bei mehreren Gegenständen.'),
    GermanRuleChoiceError.articleNeuter => (
      'Deine Wahl ist die sächliche Artikelform in der Einzahl.',
      'Sprich das Nomen mit jedem möglichen bestimmten Artikel.',
      'Überlege, welche Artikel-Nomen-Verbindung du in einem einfachen Satz verwenden würdest, wenn du von einem einzelnen Gegenstand sprichst.'),
    GermanRuleChoiceError.pluralDifferentNoun => (
      'Deine Wahl ist die Mehrzahl eines anderen Nomens.',
      'Vergleiche die Bedeutung von Einzahl und Mehrzahl. Gemeint sein müssen dieselben Dinge.',
      'Stell dir den einzelnen Gegenstand und mehrere davon vor. Prüfe den Wortstamm und ob die gewählte Mehrzahl wirklich dasselbe Nomen bezeichnet.'),
    GermanRuleChoiceError.wordNoun => (
      'Das gewählte Wort ist ein Nomen oder ein Name.',
      'Überlege, ob das Wort etwas benennt oder etwas über die Handlung bzw. Eigenschaft aussagt.',
      'Versuche die Artikelprobe beim Nomen. Vergleiche dann, welche Wortart der Arbeitsauftrag tatsächlich sucht.'),
    GermanRuleChoiceError.wordVerb => (
      'Das gewählte Wort ist ein Verb.',
      'Diese Form sagt, was geschieht. Gesucht ist eine Eigenschaft beim Nomen.',
      'Verwende die Verbprobe: Ändere ich und du und beobachte die Wortform. Prüfe danach, welches andere Wort das Nomen genauer beschreibt.'),
    GermanRuleChoiceError.wordManner => (
      'Deine Wahl beschreibt, wie die Handlung geschieht.',
      'Unterscheide die Handlung selbst von ihrer Art und Weise.',
      'Stelle zuerst die Frage, was jemand tut. Prüfe anschließend mit der Ich-du-Probe, welches Wort seine Form verändert.'),
    GermanRuleChoiceError.personIch => (
      'Diese Verbform passt zur Person „ich“.',
      'Lies, wer im vorgegebenen Satz handelt.',
      'Sprich die Grundform mit verschiedenen Personen. Vergleiche die Verbendungen mit der Person, die im Satz steht.'),
    GermanRuleChoiceError.personDu => (
      'Diese Verbform passt zur Person „du“.',
      'Prüfe, welche Person im Lückensatz genannt wird.',
      'Sprich die Verbformen für eine und mehrere handelnde Personen langsam. Vergleiche, welche Endung mit der Person im Satz zusammenpasst.'),
    GermanRuleChoiceError.personThirdOrIhr => (
      'Diese Verbform passt zum Beispiel zu „er, sie, es“ oder „ihr“.',
      'Lies das Fürwort im Satz noch einmal.',
      'Setze das vorgegebene Fürwort vor die verschiedenen Verbformen und sprich jede Wortgruppe langsam. Prüfe, welche Person und Endung zusammenpassen.'),
    GermanRuleChoiceError.personBaseOrPlural => (
      'Deine Wahl ist die Grundform oder eine dazu gleichlautende Mehrzahlform.',
      'Prüfe, ob im Satz eine oder mehrere Personen handeln.',
      'Vergleiche die Grundform mit den gebeugten Formen. Stelle das im Satz genannte Fürwort vor jede Möglichkeit und achte auf die Endung.'),
    GermanRuleChoiceError.personDuOrThird => (
      'Diese Verbform passt zu „du“ oder „er, sie, es“.',
      'Prüfe das Fürwort, das tatsächlich vor der Lücke steht.',
      'Sprich die Form mit dem angegebenen Fürwort. Vergleiche auch andere Personenformen und achte auf die Veränderung des Wortstamms.'),
    GermanRuleChoiceError.letterCaseCue => (
      'Deine Wahl passt nicht zu den kleinen Buchstaben.',
      'Vergleiche die kleinen Buchstaben mit der Form des Großbuchstabens.',
      'Sprich den Laut der kleinen Buchstaben selbst, und prüfe, welcher Großbuchstabe zu demselben Lautzeichen gehört.'),
    GermanRuleChoiceError.selectedVowel => (
      'Der gewählte Buchstabe ist ein Selbstlautbuchstabe.',
      'Prüfe, welche Buchstabenart gefragt ist.',
      'Sprich den Buchstaben als Laut. Vergleiche ihn mit der gelernten Gruppe der Selbstlautbuchstaben; prüfe, welche Buchstabenart gefragt ist.'),
    GermanRuleChoiceError.selectedConsonant => (
      'Der gewählte Buchstabe ist ein Mitlautbuchstabe.',
      'Achte darauf, welche Buchstabenart gesucht wird.',
      'Sprich den Laut, nicht den Buchstabennamen. Prüfe, welche der drei Möglichkeiten ein Selbstlautbuchstabe ist.'),
    GermanRuleChoiceError.alphabetLater => (
      'Dein Wort beginnt mit einem Buchstaben, der im ABC später steht als ein anderer.',
      'Vergleiche nur die Anfangsbuchstaben der drei Wörter.',
      'Sprich das ABC langsam in seiner Reihenfolge. Achte darauf, welcher Anfangsbuchstabe der drei Wörter zuerst vorkommt.'),
    GermanRuleChoiceError.syllablesTooFew => (
      'Dein gewähltes Wort hat weniger Sprechsilben als gesucht.',
      'Sprich das gewählte Wort langsam und klatsche bei jeder Sprechsilbe.',
      'Klatsche bei jedem Wort einmal pro Sprechsilbe. Vergleiche die Anzahl mit der im Arbeitsauftrag geforderten Anzahl.'),
    GermanRuleChoiceError.syllablesTooMany => (
      'Dein gewähltes Wort hat mehr Sprechsilben als gesucht.',
      'Sprich dein Wort in Sprechsilben und zähle mit.',
      'Klatsche die Wörter in ihren Sprechsilben. Prüfe, welches Wort genau so viele Sprechsilben hat wie gefordert.'),
    GermanRuleChoiceError.buildStart => (
      'Deine Wortwahl unterscheidet sich am Anfang vom ersten Baustein.',
      'Sprich den ersten Baustein langsam und beginne damit.',
      'Lies alle Bausteine von links nach rechts. Verbinde ihre Laute, ohne den ersten Baustein auszutauschen.'),
    GermanRuleChoiceError.buildMiddle => (
      'In deiner Wortwahl passt ein mittlerer Baustein nicht.',
      'Vergleiche die geschriebenen Bausteine in der Mitte.',
      'Sprich jeden Baustein langsam. Verbinde sie in der vorgegebenen Reihenfolge und achte besonders auf den mittleren Laut.'),
    GermanRuleChoiceError.buildOrder => (
      'Die Buchstaben stehen in deiner Wahl in einer anderen Reihenfolge.',
      'Lies die Bausteine einzeln von links nach rechts.',
      'Verbinde die Bausteine nacheinander. Prüfe, dass kein Baustein an eine andere Stelle rutscht.'),
    GermanRuleChoiceError.buildSeveral => (
      'Deine Wortwahl passt nicht vollständig zu den Bausteinen.',
      'Vergleiche Anfang, Mitte und Ende mit den Bausteinen.',
      'Sprich alle vorgegebenen Bausteine langsam und verbinde sie. Prüfe danach, ob dein gewähltes Wort wirklich alle geschriebenen Bausteine enthält.'),
    GermanRuleChoiceError.detailPlace => (
      'Diese Ortsangabe steht nicht im Satz.',
      'Lies den Satz vollständig und achte darauf, wo oder wohin etwas geschieht.',
      'Stelle die Ortsfrage aus dem Arbeitsauftrag an den Satz. Suche danach die Wortgruppe, die wirklich darauf antwortet.'),
    GermanRuleChoiceError.detailThing => (
      'Diese Sache oder dieses Tier wird nicht genannt.',
      'Prüfe, was im Satz oder Text tatsächlich vorkommt.',
      'Vergleiche die gewählte Angabe mit dem Text. Lies die Stelle noch einmal und prüfe, ob sie genau die Frage beantwortet.'),
    GermanRuleChoiceError.detailAction => (
      'Diese Handlung steht nicht im Satz.',
      'Lies genau, was die Person oder das Tier im Satz tut.',
      'Suche das Wort, das die Handlung bezeichnet. Vergleiche seine Bedeutung mit deiner Wahl.'),
    GermanRuleChoiceError.detailMethod => (
      'Diese Art der Fortbewegung wird im Text nicht genannt.',
      'Lies die Frage nach der Art der Fahrt noch einmal.',
      'Suche im Text die Information, wie die Person unterwegs ist, und vergleiche sie mit deiner Wahl.'),
    GermanRuleChoiceError.detailOtherEvent => (
      'Diese Zeit gehört zu einem anderen Ereignis im Text.',
      'Prüfe, zu welcher Handlung die gewählte Zeit gehört.',
      'Ordne jede erwähnte Zeit der richtigen Handlung zu. Lies anschließend die Frage erneut.'),
    GermanRuleChoiceError.detailAbsentTime => (
      'Diese Zeit wird im Text nicht genannt.',
      'Suche die Zeitangaben im Text und prüfe sie genau.',
      'Vergleiche jede erwähnte Zeit mit der dazugehörigen Handlung. Welche Zeit beantwortet die Frage?'),
    GermanRuleChoiceError.detailWrongPerson => (
      'Diese Person kommt vor, tut aber etwas anderes.',
      'Prüfe, welche Handlung zu welcher Person gehört.',
      'Lies die Sätze einzeln. Frage bei jeder Handlung: Wer tut das? Vergleiche mit der gesuchten Handlung.'),
    GermanRuleChoiceError.detailOtherPersonEvent => (
      'Diese Antwort bezieht sich auf ein anderes Ereignis.',
      'Unterscheide die einzelnen Handlungen im Text.',
      'Lies die Ereignisse nacheinander. Suche genau die Handlung aus der Frage und prüfe, wer sie ausführt.'),
    GermanRuleChoiceError.detailLater => (
      'Diese Angabe steht im Text, kommt aber später.',
      'Achte auf die Reihenfolge der Ereignisse.',
      'Lies die Zeit- und Reihenfolgewörter. Prüfe, welche Angabe zu dem im Arbeitsauftrag gefragten Zeitpunkt gehört.'),
    GermanRuleChoiceError.inferenceConflict => (
      'Diese Schlussfolgerung passt nicht zu wichtigen Hinweisen im Text.',
      'Lies die Hinweise und prüfe, ob sie zu deiner Wahl passen.',
      'Suche mindestens zwei Hinweise. Überlege, welche Schlussfolgerung zu beiden passt, statt nur eine einzelne Vermutung zu wählen.'),
    GermanRuleChoiceError.inferenceUnsupported => (
      'Für diese Vermutung fehlen passende Hinweise im Text.',
      'Überlege, welche Textstelle deine Vermutung stützen würde.',
      'Lies die Hinweise gemeinsam. Wähle eine Schlussfolgerung, für die tatsächlich mehrere Hinweise sprechen, auch wenn sie nicht wörtlich im Text steht.'),
    GermanRuleChoiceError.sequenceEarlier => (
      'Deine Wahl geschieht früher im beschriebenen Ablauf.',
      'Achte darauf, nach welchem Zeitpunkt oder Schritt gefragt wird.',
      'Lies die Ereignisse in ihrer Reihenfolge und achte auf Signalwörter. Prüfe, an welcher Stelle die gesuchte Handlung liegt.'),
    GermanRuleChoiceError.sequenceLater => (
      'Deine Wahl geschieht später im beschriebenen Ablauf.',
      'Prüfe, welche Handlung am verlangten Zeitpunkt stattfindet.',
      'Gehe den Ablauf vom Anfang an durch. Frage bei jedem Schritt, ob er vor oder nach dem gesuchten Zeitpunkt liegt.'),
    GermanRuleChoiceError.sequenceAbsent => (
      'Diese Handlung steht nicht im beschriebenen Ablauf.',
      'Vergleiche deine Wahl mit den tatsächlich beschriebenen Schritten.',
      'Lies die Ereignisse nacheinander und suche nur eine Handlung, die im Text vorkommt und an die gefragte Stelle passt.'),
    GermanRuleChoiceError.sequenceFirstDependency => (
      'Der Beginn dieser Reihenfolge passt nicht zum geforderten Ablauf.',
      'Prüfe, welcher Schritt zuerst vorbereitet werden muss.',
      'Lies die vier Schrittbeschreibungen. Überlege, welche Voraussetzungen erfüllt sein müssen, bevor weitere Schritte möglich sind.'),
    GermanRuleChoiceError.sequenceDependency => (
      'In dieser Reihenfolge fehlen vor einem späteren Schritt nötige Voraussetzungen.',
      'Prüfe jeden Schritt zusammen mit dem vorherigen.',
      'Denke bei jedem Schritt: Was muss bereits passiert sein? Nutze die Kennzeichen nur, um die Reihenfolge einzutragen.'),
    GermanRuleChoiceError.mainTopicShift => (
      'Diese Antwort greift ein Wort aus dem Thema auf, aber nicht die Kernaussage.',
      'Überlege, worum es im gesamten Text geht.',
      'Fasse den Text in eigenen Worten in einem Satz zusammen. Vergleiche, welche Wahl diesen ganzen Gedanken und nicht bloß ein Stichwort wiedergibt.'),
    GermanRuleChoiceError.mainUnsupported => (
      'Diese Aussage wird durch den Text nicht als Hauptgedanke gestützt.',
      'Prüfe, was der Text insgesamt mitteilen möchte.',
      'Lies Anfang und Ende zusammen. Unterscheide die wichtigste Aussage von Vermutungen und neuen Behauptungen, die der Text nicht belegt.'),
    null => null,
  };
}
