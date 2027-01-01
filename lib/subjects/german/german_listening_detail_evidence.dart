import 'german_competency.dart';
import 'german_mistake_kind.dart';
import 'german_task.dart';

/// Actual detail-listening tasks, not an inference about hearing ability.
/// The original selection mistake kind remains in history/drafts so the
/// immediate missing/extra-marking guidance is not lost.
class GermanListeningDetailEvidence {
  const GermanListeningDetailEvidence._();
  static bool appliesTo(GermanTask task) =>
      task.competencyId==GermanCompetencyId.listeningComprehension &&
      task.requiresSpeech &&
      (task.interaction==GermanTaskInteraction.listeningChoice ||
       task.interaction==GermanTaskInteraction.tokenSelection);

  static bool isGuided(GermanTask task) => appliesTo(task) &&
      task.interaction==GermanTaskInteraction.listeningChoice;
  static bool isFullMarking(GermanTask task) => appliesTo(task) &&
      task.interaction==GermanTaskInteraction.tokenSelection;
  static String key(GermanTask task) => task.spokenText!.trim();

  static bool isDetailObservationKind(GermanMistakeKind kind) =>
      kind==GermanMistakeKind.listening || const [
        GermanMistakeKind.selectionMissing,GermanMistakeKind.selectionExtra,
        GermanMistakeKind.selectionSwap,GermanMistakeKind.selectionMixed,
      ].contains(kind);

  static bool observes(GermanTask task,GermanMistakeKind kind) {
    if(isGuided(task))return kind==GermanMistakeKind.listening;
    if(!isFullMarking(task))return false;
    return const [
      GermanMistakeKind.selectionMissing,GermanMistakeKind.selectionExtra,
      GermanMistakeKind.selectionSwap,GermanMistakeKind.selectionMixed,
    ].contains(kind);
  }
}
