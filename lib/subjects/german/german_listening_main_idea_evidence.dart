import 'german_competency.dart';
import 'german_mistake_kind.dart';
import 'german_task.dart';
import 'german_listening_detail_evidence.dart';

/// Main-idea hearing has a different goal from literal detail matching.
class GermanListeningMainIdeaEvidence {
  const GermanListeningMainIdeaEvidence._();
  static bool appliesTo(GermanTask task) =>
      task.competencyId==GermanCompetencyId.listeningMainIdeas && task.requiresSpeech &&
      (task.interaction==GermanTaskInteraction.listeningChoice ||
       task.interaction==GermanTaskInteraction.tokenSelection);
  static bool isGuided(GermanTask task)=>appliesTo(task) && task.interaction==GermanTaskInteraction.listeningChoice;
  static bool isFullMarking(GermanTask task)=>appliesTo(task) && task.interaction==GermanTaskInteraction.tokenSelection;
  static String key(GermanTask task)=>task.spokenText!.trim();
  static bool observes(GermanTask task,GermanMistakeKind kind){
    if(isGuided(task))return kind==GermanMistakeKind.listening;
    if(!isFullMarking(task))return false;
    return GermanListeningDetailEvidence.isDetailObservationKind(kind) && kind!=GermanMistakeKind.listening;
  }
}
