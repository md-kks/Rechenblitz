import 'german_competency.dart';
import 'german_listening_order_workbook.dart';
import 'german_mistake_kind.dart';
import 'german_task.dart';

/// Sequencing given summaries of heard events, not free oral retelling.
class GermanListeningChronologyEvidence {
  const GermanListeningChronologyEvidence._();

  static bool isRecordedSource(GermanTask task) =>
      task.competencyId == GermanCompetencyId.oralRetelling && task.requiresSpeech;
  static bool isGuided(GermanTask task) =>
      isRecordedSource(task) &&
      task.interaction == GermanTaskInteraction.listeningChoice &&
      const {
        'g2-retell-trip', 'g2-retell-scarf', 'g3-retell-project-sequence',
      }.contains(task.id);
  static bool isCompleteOrder(GermanTask task) =>
      isRecordedSource(task) && GermanListeningOrderWorkbook.appliesTo(task);
  static bool appliesTo(GermanTask task) => isGuided(task) || isCompleteOrder(task);

  static bool observes(GermanTask task, GermanMistakeKind kind) =>
      (isGuided(task) && kind == GermanMistakeKind.listening) ||
      (isCompleteOrder(task) && kind == GermanMistakeKind.textSequence);

  // Conservative authored source groups: the same underlying event sequence
  // with only such details as names or objects replaced is not a new source.
  static const _groups = <String, String>{
    'g2-retell-order-library': 'library-loan',
    'g3-retell-order-library-book': 'library-loan',
    'g2-retell-scarf': 'lost-clothing',
    'g2-retell-order-glove': 'lost-clothing',
    'g2-retell-seed': 'seed-planting',
    'g2-retell-order-seedling': 'seed-planting',
    'g2-retell-order-seed': 'seed-planting',
    'g2-retell-bike': 'flat-tyre',
    'g3-retell-order-bike-flat': 'flat-tyre',
    'g2-retell-important': 'lost-key',
    'g3-retell-order-key': 'lost-key',
    'g2-retell-order-cookies': 'baking',
    'g3-retell-order-cake': 'baking',
    'g3-retell-project-sequence': 'test-and-improve',
    'g3-retell-order-experiment': 'test-and-improve',
  };

  static String key(GermanTask task) =>
      _groups[task.id] ?? task.spokenText!.trim();
}
