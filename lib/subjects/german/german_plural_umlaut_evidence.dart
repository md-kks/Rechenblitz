import 'german_competency.dart';
import 'german_task.dart';

/// Specific, observed omission of the umlaut in an otherwise correct plural.
/// No universal rule that German plurals require an umlaut is implied.
class GermanPluralUmlautEvidence {
  const GermanPluralUmlautEvidence._();
  static const _guided = <String,String>{
    'g2-plural-balls-build':'ball','g2-plural-hands-build':'hand',
    'g2-plural-apples-build':'apfel','g2-plural-gardens-build':'garten',
    'g2-plural-teeth-build':'zahn','g2-plural-birds-build':'vogel',
    'g2-plural-chairs-build':'stuhl','g2-plural-brothers-build':'bruder',
    'g2-plural-books-build':'buch',
  };
  static const _aliases = <String,String>{
    'g2-plural-ball':'ball','g2-plural-hand':'hand','g2-plural-book':'buch',
    'g2-plural-house':'haus','g2-plural-houses-build':'haus',
    'g2-plural-mouse':'maus','g2-plural-mice-build':'maus',
    'g2-plural-child':'kind','g2-plural-children-build':'kind',
  };
  static const _writtenRoots = <String,String>{
    'g2-plural-write-hut':'hut','g2-plural-write-nuss':'nuss',
    'g2-plural-write-topf':'topf','g2-plural-write-frosch':'frosch',
    'g2-plural-write-kuh':'kuh','g2-plural-write-sohn':'sohn',
    'g2-plural-write-wolf':'wolf','g2-plural-write-knopf':'knopf',
    'g2-plural-write-ast':'ast','g2-plural-write-rock':'rock',
    'g2-plural-write-nacht':'nacht','g2-plural-write-wand':'wand',
  };
  static bool isGuided(GermanTask task)=>
      task.competencyId==GermanCompetencyId.singularPlural &&
      task.interaction==GermanTaskInteraction.wordBuilder && _guided.containsKey(task.id);
  static bool isIndependent(GermanTask task)=>
      task.competencyId==GermanCompetencyId.singularPlural &&
      task.interaction==GermanTaskInteraction.typedText && _writtenRoots.containsKey(task.id);
  static bool appliesTo(GermanTask task)=>isGuided(task)||isIndependent(task);
  static bool isRecordedSource(GermanTask task)=>
      appliesTo(task) || (task.competencyId==GermanCompetencyId.singularPlural && _aliases.containsKey(task.id));
  static String key(GermanTask task)=>_guided[task.id]??_aliases[task.id]??_writtenRoots[task.id]!;
  static String _plain(String text)=>text.replaceAll('ä','a').replaceAll('ö','o').replaceAll('ü','u')
      .replaceAll('Ä','A').replaceAll('Ö','O').replaceAll('Ü','U');
  static bool omittedUmlaut(GermanTask task,String answer)=>
      appliesTo(task) && !task.accepts(answer) && answer.trim()==_plain(task.acceptedAnswers.single);

  static String? feedback(GermanTask task,String answer){
    if(!isIndependent(task)||task.accepts(answer))return null;
    final expected=task.acceptedAnswers.single;
    final typed=answer.trim();
    if(omittedUmlaut(task,typed))return 'Die Mehrzahlendung passt. Prüfe noch den Selbstlaut im Wortstamm.';
    if(typed.toLowerCase()==expected.toLowerCase())return 'Die Mehrzahl passt. Prüfe noch den großen Anfangsbuchstaben des Nomens.';
    final stem=expected.substring(0,expected.length-1);
    if(typed.startsWith(stem))return 'Der Wortstamm passt. Prüfe noch die Endung der Mehrzahl.';
    return 'Prüfe, ob dein geschriebenes Wort die Mehrzahl des vorgegebenen Nomens ist.';
  }
  static String? hint(GermanTask task, {required bool second,required bool umlaut,required bool capitalization}){
    if(!isIndependent(task))return null;
    if(capitalization)return second
        ? 'Nomen werden großgeschrieben. Prüfe den ersten Buchstaben deiner Mehrzahl.'
        : 'Achte auf den Anfangsbuchstaben des Nomens.';
    if(umlaut)return second
        ? 'Sprich Einzahl und Mehrzahl nacheinander. Vergleiche den Selbstlaut im Wortstamm. Schreibe die Mehrzahl mit dem passenden Umlaut.'
        : 'Sprich die Mehrzahl aus. Hör darauf, ob sich der Selbstlaut im Wortstamm verändert.';
    return second
        ? 'Sage zuerst das Nomen in der Einzahl und dann mit „viele“. Prüfe Wortstamm und Mehrzahlendung getrennt.'
        : 'Sage die Mehrzahl mit „viele“ und prüfe anschließend die Endung.';
  }
}
