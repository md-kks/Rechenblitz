import '../../core/grade_level.dart';
import 'german_competency.dart';
import 'german_task.dart';

/// Original context clues without the answer or the extended checking word.
class GermanFinalConsonantPracticeCatalog {
  const GermanFinalConsonantPracticeCatalog._();
  static const tasks = <GermanTask>[
    GermanTask(
      id: 'g3-final-consonant-pferd',
      competencyId: GermanCompetencyId.spellingStrategies,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Ergänze den letzten Buchstaben.',
      prompt: 'Im Stall steht ein …',
      interaction: GermanTaskInteraction.wordBuilder,
      spellingBlankBase: 'Pfer',
      acceptedAnswers: <String>['Pferd'],
      choices: <String>['Pfer', 'd', 't'],
    ),
    GermanTask(
      id: 'g3-final-consonant-lied',
      competencyId: GermanCompetencyId.spellingStrategies,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Ergänze den letzten Buchstaben.',
      prompt: 'Wir singen ein …',
      interaction: GermanTaskInteraction.wordBuilder,
      spellingBlankBase: 'Lie',
      acceptedAnswers: <String>['Lied'],
      choices: <String>['Lie', 'd', 't'],
    ),
    GermanTask(
      id: 'g3-final-consonant-sieb',
      competencyId: GermanCompetencyId.spellingStrategies,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Ergänze den letzten Buchstaben.',
      prompt: 'Zum Abgießen der Nudeln brauche ich ein …',
      interaction: GermanTaskInteraction.wordBuilder,
      spellingBlankBase: 'Sie',
      acceptedAnswers: <String>['Sieb'],
      choices: <String>['Sie', 'b', 'p'],
    ),
    GermanTask(
      id: 'g3-final-consonant-stab',
      competencyId: GermanCompetencyId.spellingStrategies,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Ergänze den letzten Buchstaben.',
      prompt: 'Der Zauberer hält einen langen …',
      interaction: GermanTaskInteraction.wordBuilder,
      spellingBlankBase: 'Sta',
      acceptedAnswers: <String>['Stab'],
      choices: <String>['Sta', 'b', 'p'],
    ),
    GermanTask(
      id: 'g3-final-consonant-krug',
      competencyId: GermanCompetencyId.spellingStrategies,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Ergänze den letzten Buchstaben.',
      prompt: 'Das Wasser steht auf dem Tisch in einem …',
      interaction: GermanTaskInteraction.wordBuilder,
      spellingBlankBase: 'Kru',
      acceptedAnswers: <String>['Krug'],
      choices: <String>['Kru', 'g', 'k'],
    ),
    GermanTask(
      id: 'g3-final-consonant-ausflug',
      competencyId: GermanCompetencyId.spellingStrategies,
      recommendedFromGrade: GradeLevel.third,
      instruction: 'Ergänze den letzten Buchstaben.',
      prompt: 'Morgen macht die Klasse einen …',
      interaction: GermanTaskInteraction.wordBuilder,
      spellingBlankBase: 'Ausflu',
      acceptedAnswers: <String>['Ausflug'],
      choices: <String>['Ausflu', 'g', 'k'],
    ),
  ];
}
