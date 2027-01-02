import 'german_competency.dart';
import 'german_task.dart';

/// Exact weak-style -t ending on the otherwise correct strong participle.
/// Does not diagnose irregular stems, prefix use, auxiliary choice or all verbs.
class GermanStrongParticipleEvidence {
  const GermanStrongParticipleEvidence._();

  static const _guided = <String,String>{
    'g4-tense-go-perfect-build':'gehen',
    'g4-tense-see-perfect-build':'sehen',
    'g4-tense-find-perfect-build':'finden',
    'g4-tense-come-perfect-build':'kommen',
    'g4-tense-write-perfect-build':'schreiben',
    'g4-tense-drink-perfect-build':'trinken',
    'g4-tense-read-perfect-build':'lesen',
    'g4-tense-drive-perfect-build':'fahren',
  };
  static const _otherExposure = <String,String>{
    'g4-tense-perfect-read':'lesen',
    'g3-tense-go-past-build':'gehen','g3-tense-go':'gehen',
    'g3-tense-read-past-build':'lesen','g3-tense-read':'lesen',
    'g3-tense-come-past-build':'kommen','g3-tense-come':'kommen',
    'g3-tense-see-past-build':'sehen','g3-tense-find-past-build':'finden',
    'g3-tense-write-past-build':'schreiben',
  };
  static const _written = <String,String>{
    'g4-strong-participle-write-sing':'singen',
    'g4-strong-participle-write-sit':'sitzen',
    'g4-strong-participle-write-eat':'essen',
    'g4-strong-participle-write-sleep':'schlafen',
    'g4-strong-participle-write-speak':'sprechen',
    'g4-strong-participle-write-help':'helfen',
    'g4-strong-participle-write-throw':'werfen',
    'g4-strong-participle-write-carry':'tragen',
    'g4-strong-participle-write-fall':'fallen',
    'g4-strong-participle-write-climb':'steigen',
    'g4-strong-participle-write-stay':'bleiben',
    'g4-strong-participle-write-swim':'schwimmen',
  };
  static bool isGuided(GermanTask task)=>
      task.competencyId==GermanCompetencyId.verbTenses &&
      task.interaction==GermanTaskInteraction.wordBuilder && _guided.containsKey(task.id);
  static bool isIndependent(GermanTask task)=>
      task.competencyId==GermanCompetencyId.verbTenses &&
      task.interaction==GermanTaskInteraction.typedText && _written.containsKey(task.id);
  static bool appliesTo(GermanTask task)=>isGuided(task)||isIndependent(task);
  static bool isRecordedSource(GermanTask task)=>appliesTo(task) ||
      (task.competencyId==GermanCompetencyId.verbTenses && _otherExposure.containsKey(task.id));
  static String key(GermanTask task)=>_guided[task.id]??_otherExposure[task.id]??_written[task.id]!;
  static String _beforeEnding(GermanTask task){
    final answer=task.acceptedAnswers.single;
    return answer.substring(0,answer.length-2);
  }

  static bool wrongEnding(GermanTask task,String answer){
    if(!appliesTo(task)||task.accepts(answer) ||
        !task.acceptedAnswers.single.endsWith('en'))return false;
    return answer.trim()==_beforeEnding(task)+'t';
  }

  static String? feedback(GermanTask task,String answer){
    if(!isIndependent(task)||task.accepts(answer))return null;
    final expected=task.acceptedAnswers.single;
    final typed=answer.trim();
    if(wrongEnding(task,typed))return 'Wortanfang und Stamm passen. Prüfe noch die Endung des Partizips.';
    if(typed.toLowerCase()==expected.toLowerCase())return 'Die Verbform passt. Ein Verb mitten im Satz wird kleingeschrieben.';
    if(typed==expected.substring(2))return 'Stamm und Endung passen. Am Anfang des Partizips fehlt noch etwas.';
    if(typed.startsWith(_beforeEnding(task)))return 'Wortanfang und Stamm passen. Prüfe noch die Endung.';
    return 'Prüfe, wie sich das vorgegebene Verb im Perfekt verändert.';
  }

  static String? hint(GermanTask task,{required bool second,required bool ending,required bool capitalization}){
    if(!isIndependent(task))return null;
    if(capitalization)return second
        ? 'Lies den ganzen Satz. Die Verbform steht nicht am Satzanfang. Prüfe ihren ersten Buchstaben.'
        : 'Achte darauf, wie Verben mitten im Satz geschrieben werden.';
    if(ending)return second
        ? 'Sprich den vollständigen Satz mit dem Hilfsverb. Prüfe, welche Endung du bei diesem unregelmäßigen Partizip hörst. Nicht jedes Partizip endet gleich.'
        : 'Lass den Wortanfang und den Stamm stehen. Sprich das Partizip und achte auf seine Endung.';
    return second
        ? 'Sprich Grundform und Partizip nacheinander. Prüfe den Anfang, den Wortstamm und die Endung getrennt.'
        : 'Lies den Satz mit dem Hilfsverb. Prüfe dann, wie das Partizip gebildet wird.';
  }
}
