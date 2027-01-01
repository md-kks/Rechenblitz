import '../../core/grade_level.dart';
import 'german_competency.dart';
import 'german_task.dart';

/// Separate original contexts for repetition and clear pronoun reference.
class GermanRevisionPracticeTaskCatalog {
  const GermanRevisionPracticeTaskCatalog._();
  static const tasks = <GermanTask>[
    GermanTask(
      id: 'g4-revision-repeat-gardener',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Welche Fassung vermeidet unnötige Wiederholungen?',
      prompt: 'Die Gärtnerin pflückt Erdbeeren. Die Gärtnerin legt die Erdbeeren in den Korb.',
      interaction: GermanTaskInteraction.singleChoice,
      acceptedAnswers: <String>['Die Gärtnerin pflückt Erdbeeren. Sie legt sie in den Korb.'],
      choices: <String>['Die Gärtnerin pflückt Erdbeeren. Sie legt sie in den Korb.', 'Die Gärtnerin pflückt Erdbeeren. Die Gärtnerin legt die Erdbeeren in den Korb.', 'Gärtnerin Erdbeeren Korb.'],
    ),
    GermanTask(
      id: 'g4-revision-repeat-boat',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Welche Fassung vermeidet unnötige Wiederholungen?',
      prompt: 'Das Boot liegt am Ufer. Das Boot schaukelt. Das Boot ist rot.',
      interaction: GermanTaskInteraction.singleChoice,
      acceptedAnswers: <String>['Das Boot liegt am Ufer. Es schaukelt und ist rot.'],
      choices: <String>['Das Boot liegt am Ufer. Es schaukelt und ist rot.', 'Das Boot liegt am Ufer. Das Boot schaukelt. Das Boot ist rot.', 'Boot Ufer rot.'],
    ),
    GermanTask(
      id: 'g4-revision-repeat-cat-write',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ersetze die Wiederholung im zweiten Satz durch „er“.',
      prompt: 'Der Kater liegt auf einem Kissen. Der Kater schläft ein.',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Der Kater liegt auf einem Kissen. Er schläft ein.'],
    ),
    GermanTask(
      id: 'g4-revision-repeat-bicycle-write',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ersetze die Wiederholung im zweiten Satz durch „es“.',
      prompt: 'Das Fahrrad steht im Keller. Das Fahrrad ist kaputt.',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Das Fahrrad steht im Keller. Es ist kaputt.'],
    ),
    GermanTask(
      id: 'g4-revision-repeat-siblings-write',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Ersetze die Wiederholung im zweiten Satz durch „sie“.',
      prompt: 'Die Geschwister wandern zur Hütte. Die Geschwister machen dort Pause.',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Die Geschwister wandern zur Hütte. Sie machen dort Pause.', 'Die Geschwister wandern zur Hütte. Dort machen sie Pause.'],
    ),
  ];
}
