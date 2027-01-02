import '../../core/grade_level.dart';
import 'german_competency.dart';
import 'german_task.dart';

/// Original strong participle forms, written without selectable word chunks.
/// The auxiliary and infinitive are explicitly supplied.
class GermanStrongParticiplePracticeCatalog {
  const GermanStrongParticiplePracticeCatalog._();
  static const tasks = <GermanTask>[
    GermanTask(
      id: 'g4-strong-participle-write-sing',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Lea hat ein Lied ___. · Grundform: singen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['gesungen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-sit',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Opa hat auf der Bank ___. · Grundform: sitzen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['gesessen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-eat',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Ben hat einen Apfel ___. · Grundform: essen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['gegessen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-sleep',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Mia hat lange ___. · Grundform: schlafen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['geschlafen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-speak',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Tom hat mit seiner Freundin ___. · Grundform: sprechen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['gesprochen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-help',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Nora hat ihrem Bruder ___. · Grundform: helfen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['geholfen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-throw',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Sam hat den Ball ___. · Grundform: werfen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['geworfen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-carry',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Lea hat die Kiste ___. · Grundform: tragen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['getragen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-fall',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Ein Blatt ist vom Baum ___. · Grundform: fallen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['gefallen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-climb',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Ben ist auf den Hügel ___. · Grundform: steigen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['gestiegen'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-stay',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Mia ist zu Hause ___. · Grundform: bleiben',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['geblieben'],
    ),
    GermanTask(
      id: 'g4-strong-participle-write-swim',
      competencyId: GermanCompetencyId.verbTenses,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ergänze das Partizip für das Perfekt. Schreibe nur das fehlende Wort.',
      prompt: 'Tom hat im Schwimmbad ___. · Grundform: schwimmen',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['geschwommen'],
    ),
  ];
}
