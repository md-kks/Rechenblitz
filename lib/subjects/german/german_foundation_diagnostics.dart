import 'german_competency.dart';
import 'german_mistake_kind.dart';

/// Only tests a prerequisite when the *observed* error can plausibly depend
/// on that prerequisite. Never interprets a wrong answer as a diagnosis.
class GermanFoundationDiagnostics {
  const GermanFoundationDiagnostics._();

  static bool relevant(
    GermanMistakeKind kind,
    GermanCompetencyId prerequisite,
  ) => switch (kind) {
    GermanMistakeKind.wordRecognition =>
      prerequisite == GermanCompetencyId.letterSoundMatch,
    GermanMistakeKind.wordBuilding || GermanMistakeKind.spelling =>
      prerequisite == GermanCompetencyId.letterSoundMatch ||
          prerequisite == GermanCompetencyId.syllableSegmentation,
    GermanMistakeKind.textSequence =>
      prerequisite == GermanCompetencyId.sentenceComprehension,
    GermanMistakeKind.listening =>
      prerequisite == GermanCompetencyId.listeningComprehension,
    _ => false,
  };
}
