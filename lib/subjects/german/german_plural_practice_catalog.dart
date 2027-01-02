import '../../core/grade_level.dart';
import 'german_competency.dart';
import 'german_task.dart';

/// Original written plural recall, without selectable word chunks.
class GermanPluralPracticeCatalog {
  const GermanPluralPracticeCatalog._();
  static const tasks = <GermanTask>[
    GermanTask(
      id: 'g2-plural-write-hut',
      competencyId: GermanCompetencyId.singularPlural,
      recommendedFromGrade: GradeLevel.second,
      instruction: 'Schreibe nur das Nomen in der Mehrzahl.',
      prompt: 'Ein Hut – viele …',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Hüte'],
    ),
    GermanTask(
      id: 'g2-plural-write-nuss',
      competencyId: GermanCompetencyId.singularPlural,
      recommendedFromGrade: GradeLevel.second,
      instruction: 'Schreibe nur das Nomen in der Mehrzahl.',
      prompt: 'Eine Nuss – viele …',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Nüsse'],
    ),
    GermanTask(
      id: 'g2-plural-write-topf',
      competencyId: GermanCompetencyId.singularPlural,
      recommendedFromGrade: GradeLevel.second,
      instruction: 'Schreibe nur das Nomen in der Mehrzahl.',
      prompt: 'Ein Topf – viele …',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Töpfe'],
    ),
    GermanTask(
      id: 'g2-plural-write-frosch',
      competencyId: GermanCompetencyId.singularPlural,
      recommendedFromGrade: GradeLevel.second,
      instruction: 'Schreibe nur das Nomen in der Mehrzahl.',
      prompt: 'Ein Frosch – viele …',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Frösche'],
    ),
    GermanTask(
      id: 'g2-plural-write-kuh',
      competencyId: GermanCompetencyId.singularPlural,
      recommendedFromGrade: GradeLevel.second,
      instruction: 'Schreibe nur das Nomen in der Mehrzahl.',
      prompt: 'Eine Kuh – viele …',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Kühe'],
    ),
    GermanTask(
      id: 'g2-plural-write-sohn',
      competencyId: GermanCompetencyId.singularPlural,
      recommendedFromGrade: GradeLevel.second,
      instruction: 'Schreibe nur das Nomen in der Mehrzahl.',
      prompt: 'Ein Sohn – viele …',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Söhne'],
    ),
  ];
}
