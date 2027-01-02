import 'german_competency.dart';
import 'german_task.dart';

/// Exact valid but mismatching present-tense forms of a stem-stable verb.
/// This is an observed form selection, not an inferred grammar diagnosis.
class GermanVerbPersonEvidence {
  const GermanVerbPersonEvidence._();

  static const _guided = <String,String>{
    'g2-verb-inflect-go':'geh',
    'g2-verb-inflect-play-he':'spiel',
    'g2-verb-inflect-jump-we':'spring',
    'g2-verb-inflect-paint-you':'mal',
    'g2-verb-inflect-play':'spiel',
    'g2-inflect-go-you-build':'geh',
    'g2-inflect-play-he-build':'spiel',
    'g2-inflect-jump-we-build':'spring',
    'g2-inflect-paint-you-build':'mal',
    'g2-inflect-run-she-build':'renn',
    'g2-inflect-make-you-plural-build':'mach',
    'g2-inflect-learn-i-build':'lern',
    'g2-inflect-live-you-depth':'wohn',
    'g2-inflect-ask-he-depth':'frag',
    'g2-inflect-cook-we-depth':'koch',
    'g2-inflect-gym-you-plural-depth':'turn',
  };
  static const _written = <String,String>{
    'g2-verb-person-write-laugh':'lach',
    'g2-verb-person-write-search':'such',
    'g2-verb-person-write-buy':'kauf',
    'g2-verb-person-write-hear':'hör',
    'g2-verb-person-write-show':'zeig',
    'g2-verb-person-write-glue':'kleb',
    'g2-verb-person-write-tidy':'räum',
    'g2-verb-person-write-count':'zähl',
    'g2-verb-person-write-fetch':'hol',
    'g2-verb-person-write-wave':'wink',
    'g2-verb-person-write-plan':'plan',
    'g2-verb-person-write-bark':'bell',
  };
  static bool isGuided(GermanTask task)=>
      task.competencyId==GermanCompetencyId.verbInflection &&
      (task.interaction==GermanTaskInteraction.wordBuilder ||
       task.interaction==GermanTaskInteraction.singleChoice) && _guided.containsKey(task.id);
  static bool isIndependent(GermanTask task)=>
      task.competencyId==GermanCompetencyId.verbInflection &&
      task.interaction==GermanTaskInteraction.typedText && _written.containsKey(task.id);
  static bool appliesTo(GermanTask task)=>isGuided(task)||isIndependent(task);
  static String key(GermanTask task)=>_guided[task.id]??_written[task.id]!;
  static bool wrongPersonForm(GermanTask task,String answer){
    if(!appliesTo(task)||task.accepts(answer))return false;
    final stem=key(task);
    final typed=answer.trim();
    return const ['e','st','t','en'].any((ending)=>
        typed==stem+ending &&
        (task.interaction==GermanTaskInteraction.typedText ||
         (task.interaction==GermanTaskInteraction.singleChoice && task.choices.contains(typed)) ||
         (task.interaction==GermanTaskInteraction.wordBuilder &&
            task.choices.contains(stem) && task.choices.contains(ending))));
  }

  static String? feedback(GermanTask task,String answer){
    if(!isIndependent(task)||task.accepts(answer))return null;
    final expected=task.acceptedAnswers.single;
    final typed=answer.trim();
    if(wrongPersonForm(task,typed))return 'Das ist eine Verbform der Grundform, aber sie passt nicht zur Person im Satz.';
    if(typed.toLowerCase()==expected.toLowerCase())return 'Die Verbform passt. Ein Verb mitten im Satz wird kleingeschrieben.';
    if(typed.startsWith(key(task)))return 'Der Verbstamm passt. Prüfe noch die Endung der Verbform.';
    return 'Prüfe, ob du das Verb aus der angegebenen Grundform gebildet hast.';
  }

  static String? hint(GermanTask task,{required bool second,required bool person,required bool capitalization}){
    if(!isIndependent(task))return null;
    if(capitalization)return second
        ? 'Lies den ganzen Satz. Die Verbform steht nicht am Anfang des Satzes. Prüfe ihren ersten Buchstaben.'
        : 'Achte darauf, wie Verben mitten im Satz geschrieben werden.';
    if(person)return second
        ? 'Sprich den Satz mit der Person, die dort steht. Vergleiche ihn mit einem Satz, in dem eine andere Person handelt. Ändere nur die Verbendung.'
        : 'Wer handelt in diesem Satz? Sprich die passende Verbform mit dieser Person.';
    return second
        ? 'Lies die Grundform. Trenne gedanklich den Verbstamm und die Endung. Prüfe dann, welche Verbform zur handelnden Person passt.'
        : 'Vergleiche deine Verbform mit der Grundform und der Person im Satz.';
  }
}
