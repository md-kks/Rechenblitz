import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/subjects/german/german_strong_participle_evidence.dart';
import 'package:rechenblitz/subjects/german/german_verb_person_evidence.dart';
import 'package:rechenblitz/subjects/german/german_plural_umlaut_evidence.dart';
import 'package:rechenblitz/subjects/german/german_choice_presentation.dart';
import 'package:rechenblitz/subjects/german/german_alphabetical_workbook.dart';
import 'package:rechenblitz/subjects/german/german_sentence_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_sequence_workbook.dart';
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/german_listening_choice_workbook.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_compound_error.dart';
import 'package:rechenblitz/subjects/german/german_basic_word_workbook.dart';
import 'package:rechenblitz/subjects/german/german_direct_speech_template.dart';
import 'package:rechenblitz/subjects/german/german_spelling_transform.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_rule_choice_workbook.dart';
import 'package:rechenblitz/subjects/german/german_writing_workbook.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_verb_gap.dart';

String layoutFamily(GermanTask task) {
  switch (task.interaction) {
    case GermanTaskInteraction.tokenSelection:
      if (task.usesSourceMarkingWorkbook) return 'sourceMarking';
      if (task.usesSeparateEvidenceWorkbook) return 'separateEvidence';
      if (task.usesSeparateGrammarWorkbook) return 'separateGrammar';
      if (task.usesInlineSentenceMarking) return 'inlineSentence';
      if (task.usesInlinePassageMarking) return 'inlinePassage';
      if (task.usesInlineGrammarMarking) return 'inlineGrammar';
      if (task.usesInlineWordClassMarking) return 'inlineWordClass';
      if (task.usesListeningMarkingWorkbook) return 'listeningMarking';
      if (task.usesSentencePairWorkbook) return 'sentencePair';
      if (task.usesInlineLetterMarking) return 'inlineLetters';
      if (task.competencyId == GermanCompetencyId.wordFamilies) return 'wordFamilies';
      return 'tokenFallback';
    case GermanTaskInteraction.wordBuilder:
      if (task.spellingBlankBase != null) return 'spellingBlank';
      if (GermanDirectSpeechTemplate.forTask(task) != null) return 'directSpeech';
      if (GermanCompoundAnalysis.appliesTo(task)) return 'compound';
      if (GermanBasicWordWorkbook.appliesTo(task)) return 'basicWord';
      final transform = GermanSpellingTransform.forTask(task);
      if (transform != null) return transform.isPlural ? 'pluralTransform' : 'spellingTransform';
      if (GermanVerbGap.forTask(task) != null) return 'verbGap';
      if (task.competencyId == GermanCompetencyId.syllableSegmentation) return 'syllable';
      return 'builderFallback';
    case GermanTaskInteraction.wordOrder:
      return GermanAlphabeticalWorkbook.appliesTo(task) ? 'alphabeticalWorkbook' :
          GermanSentenceOrderWorkbook.appliesTo(task) ? 'sentenceOrderWorkbook' :
          GermanSequenceWorkbook.appliesTo(task) ? 'sequenceWorkbook' :
          GermanListeningOrderWorkbook.appliesTo(task) ? 'listeningOrderWorkbook' : 'wordOrder';
    case GermanTaskInteraction.listeningChoice:
      return GermanListeningChoiceWorkbook.appliesTo(task) ? 'listeningChoiceWorkbook' : 'listeningChoice';
    case GermanTaskInteraction.typedText:
      return GermanStrongParticipleEvidence.isIndependent(task) ? 'strongParticipleWritten' :
          GermanVerbPersonEvidence.isIndependent(task) ? 'verbPersonWritten' :
          GermanPluralUmlautEvidence.isIndependent(task) ? 'pluralWritten' :
          GermanWritingWorkbook.appliesTo(task) ? 'writingWorkbook' : 'typedText';
    case GermanTaskInteraction.singleChoice:
      return GermanRuleChoiceWorkbook.isEditingWorkbook(task) ? 'editingChoiceWorkbook' :
          GermanRuleChoiceWorkbook.isReadingWorkbook(task) ? 'readingChoiceWorkbook' :
          GermanRuleChoiceWorkbook.isFoundational(task) ? 'foundationalChoiceWorkbook' :
          GermanRuleChoiceWorkbook.isMorphology(task) ? 'morphologyChoiceWorkbook' :
          GermanRuleChoiceWorkbook.isGrammar(task) ? 'grammarChoiceWorkbook' :
          GermanRuleChoiceWorkbook.isLexical(task) ? 'lexicalChoiceWorkbook' :
          GermanRuleChoiceWorkbook.appliesTo(task) ? 'ruleChoiceWorkbook' : 'singleChoice';
    default:
      return task.interaction.name;
  }
}

void main() {
  test('every catalog row has a well-formed answer and explicit rendering family', () {
    final tasks = GermanTaskCatalog.tasks;
    expect(tasks, hasLength(904));
    expect(tasks.map((task) => task.id).toSet(), hasLength(tasks.length));
    final families = <String, int>{};
    final gradeCounts = <String, int>{};
    final interactions = <String, int>{};
    for (final task in tasks) {
      expect(task.isWellFormed, isTrue, reason: task.id);
      final family = layoutFamily(task);
      interactions.update(task.interaction.name,(n)=>n+1,ifAbsent:()=>1);
      expect(['singleChoice','listeningChoice','wordOrder','typedText','builderFallback','tokenFallback'],
        isNot(contains(family)), reason:task.id);
      if(task.interaction==GermanTaskInteraction.singleChoice){
        expect(GermanRuleChoiceWorkbook.appliesTo(task),isTrue,reason:task.id);
        for(final wrong in task.choices.where((value)=>!task.accepts(value))){
          expect(GermanRuleChoiceWorkbook.classify(task,wrong),isNotNull,reason:'${task.id}: $wrong');
        }
      }
      families.update(family, (n) => n + 1, ifAbsent: () => 1);
      gradeCounts.update(task.recommendedFromGrade.name, (n) => n + 1, ifAbsent: () => 1);
      if (task.choices.isNotEmpty) {
        final presented = GermanChoicePresentation.present(task: task, seedMaterial: 'catalog-audit-${task.id}');
        expect(presented, unorderedEquals(task.choices), reason: task.id);
      }
      if (task.usesInlineSentenceMarking || task.usesInlineGrammarMarking || task.usesInlineWordClassMarking) {
        expect('${task.choices.join(' ')}.', task.prompt, reason: task.id);
      }
      if (task.usesInlinePassageMarking) {
        expect(task.choices.join(' '), task.prompt, reason: task.id);
      }
      final verb = GermanVerbGap.forTask(task);
      if (verb != null) {
        expect(verb.preview(''), contains('___'), reason: task.id);
        expect(verb.targetParts.join(), task.acceptedAnswers.single, reason: task.id);
        expect(verb.preview(verb.targetParts.join()), isNot(contains('___')), reason: task.id);
      }
    }
    expect(gradeCounts, <String, int>{
      'first': 188, 'second': 230, 'third': 226, 'fourth': 260,
    });
    expect(interactions,<String,int>{
      'singleChoice':224,'listeningChoice':59,'wordOrder':120,
      'typedText':90,'wordBuilder':140,'tokenSelection':271,
    });
    expect(families, <String, int>{
      'editingChoiceWorkbook': 24, 'readingChoiceWorkbook': 46, 'foundationalChoiceWorkbook': 30, 'morphologyChoiceWorkbook': 30, 'grammarChoiceWorkbook': 24, 'ruleChoiceWorkbook': 26, 'lexicalChoiceWorkbook': 44, 'listeningChoiceWorkbook': 59, 'listeningOrderWorkbook': 36, 'sequenceWorkbook': 24, 'sentenceOrderWorkbook': 24, 'alphabeticalWorkbook': 36,
      'writingWorkbook': 54, 'pluralWritten': 12, 'verbPersonWritten': 12, 'strongParticipleWritten': 12, 'spellingBlank': 19, 'spellingTransform': 11,
      'verbGap': 36, 'pluralTransform': 12, 'basicWord': 14, 'compound': 24,
      'inlineGrammar': 23, 'inlinePassage': 47, 'syllable': 12,
      'directSpeech': 12, 'inlineSentence': 12, 'wordFamilies': 36,
      'inlineWordClass': 36, 'inlineLetters': 12, 'sentencePair': 24, 'listeningMarking': 49, 'sourceMarking': 29, 'separateEvidence': 2, 'separateGrammar': 1,
    });
  });
}
