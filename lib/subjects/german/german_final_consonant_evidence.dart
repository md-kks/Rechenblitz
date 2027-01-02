import 'german_competency.dart';
import 'german_task.dart';
import 'german_final_consonant_practice_catalog.dart';

/// Choosing a final consonant from two written letters. Unguided here means
/// that the checking word is not supplied; no claim of free spelling.
class GermanFinalConsonantEvidence {
  const GermanFinalConsonantEvidence._();
  static const _choiceIds = {
    'g3-spelling-strategy-tag','g3-spelling-strategy-hand',
    'g3-spelling-strategy-korb','g3-spelling-strategy-rad',
    'g4-spelling-extension-hand','g4-spelling-extension-wald',
  };
  static final _independentIds=GermanFinalConsonantPracticeCatalog.tasks.map((t)=>t.id).toSet();
  static const _roots = <String,String>{
    'g3-spelling-strategy-tag':'tag',
    'g3-spell-day-build':'tag',
    'g4-spell-day-root-build':'tag',
    'g3-spelling-strategy-hand':'hand',
    'g4-spelling-extension-hand':'hand',
    'g3-spell-hand-build':'hand',
    'g3-spelling-strategy-korb':'korb',
    'g3-spell-korb-build':'korb',
    'g4-spell-korb-build':'korb',
    'g3-spelling-strategy-rad':'rad',
    'g3-spell-rad-build':'rad',
    'g4-spell-wheel-build':'rad',
    'g4-spelling-extension-wald':'wald',
    'g3-spell-wald-build':'wald',
    'g4-spell-forest-build':'wald',
    'g3-spell-berg-build':'berg',
    'g3-spell-bund-build':'bund',
    'g3-spell-kalb-build':'kalb',
    'g3-spell-zug-build':'zug',
    'g4-spell-dieb-build':'dieb',
    'g4-spell-weg-build':'weg',
    'g4-spell-kleid-build':'kleid',
    'g4-spell-zwerg-build':'zwerg',
    'g3-spell-dog-build':'hund',
    'g4-spell-lob-build':'lob',
  };
  static bool isIndependent(GermanTask task) =>
      task.competencyId==GermanCompetencyId.spellingStrategies &&
      task.spellingBlankBase!=null && _independentIds.contains(task.id);
  static bool isGuided(GermanTask task) =>
      task.competencyId==GermanCompetencyId.spellingStrategies &&
      (_choiceIds.contains(task.id) ||
        (task.spellingBlankBase!=null && _roots.containsKey(task.id)));
  static bool appliesTo(GermanTask task)=>isGuided(task)||isIndependent(task);
  static bool isRecordedSource(GermanTask task)=>
      task.competencyId==GermanCompetencyId.spellingStrategies &&
      (_roots.containsKey(task.id)||isIndependent(task));
  static String key(GermanTask task)=>_roots[task.id]??task.acceptedAnswers.single.toLowerCase();
}
