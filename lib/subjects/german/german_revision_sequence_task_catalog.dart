import '../../core/grade_level.dart';
import 'german_competency.dart';
import 'german_task.dart';

/// Separate original contexts for revising a described sequence.
class GermanRevisionSequenceTaskCatalog {
  const GermanRevisionSequenceTaskCatalog._();
  static const tasks = <GermanTask>[
    GermanTask(
      id: 'g4-revision-time-lamp',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Welche Fassung macht den Ablauf besonders klar?',
      prompt: 'Ich schaltete die Taschenlampe ein. Ich ging durch den dunklen Flur. Ich schaltete sie wieder aus.',
      interaction: GermanTaskInteraction.singleChoice,
      acceptedAnswers: <String>['Zuerst schaltete ich die Taschenlampe ein. Dann ging ich durch den dunklen Flur. Zum Schluss schaltete ich sie wieder aus.'],
      choices: <String>['Zuerst schaltete ich die Taschenlampe ein. Dann ging ich durch den dunklen Flur. Zum Schluss schaltete ich sie wieder aus.', 'Ich schaltete die Taschenlampe aus. Ich ging durch den dunklen Flur. Ich schaltete sie ein.', 'Taschenlampe, Flur, Licht.'],
    ),
    GermanTask(
      id: 'g4-revision-time-photo',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Welche Fassung macht den Ablauf besonders klar?',
      prompt: 'Ich hob die Kamera. Ich drückte auf den Auslöser. Ich sah mir das Foto an.',
      interaction: GermanTaskInteraction.singleChoice,
      acceptedAnswers: <String>['Zuerst hob ich die Kamera. Dann drückte ich auf den Auslöser. Danach sah ich mir das Foto an.'],
      choices: <String>['Zuerst hob ich die Kamera. Dann drückte ich auf den Auslöser. Danach sah ich mir das Foto an.', 'Ich sah mir das Foto an. Ich hob die Kamera. Ich drückte auf den Auslöser.', 'Kamera, Auslöser, Foto.'],
    ),
    GermanTask(
      id: 'g4-revision-time-coins-write',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Überarbeite mit „Zuerst“, „Dann“ und „Zum Schluss“.',
      prompt: 'Ich zählte die Münzen. Ich legte sie in den Umschlag. Ich verschloss ihn.',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Zuerst zählte ich die Münzen. Dann legte ich sie in den Umschlag. Zum Schluss verschloss ich ihn.', 'Ich zählte zuerst die Münzen. Ich legte sie dann in den Umschlag. Ich verschloss ihn zum Schluss.'],
    ),
    GermanTask(
      id: 'g4-revision-time-paint-write',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Überarbeite mit „Zuerst“, „Danach“ und „Zum Schluss“.',
      prompt: 'Ich öffnete die Farbdose. Ich tauchte den Pinsel hinein. Ich strich das Brett an.',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Zuerst öffnete ich die Farbdose. Danach tauchte ich den Pinsel hinein. Zum Schluss strich ich das Brett an.', 'Ich öffnete zuerst die Farbdose. Ich tauchte den Pinsel danach hinein. Ich strich das Brett zum Schluss an.'],
    ),
    GermanTask(
      id: 'g4-revision-time-snack-write',
      competencyId: GermanCompetencyId.textRevision,
      recommendedFromGrade: GradeLevel.fourth,
      instruction: 'Überarbeite mit „Zuerst“, „Dann“ und „Danach“.',
      prompt: 'Ich öffnete die Brotdose. Ich nahm das Obst heraus. Ich aß es.',
      interaction: GermanTaskInteraction.typedText,
      acceptedAnswers: <String>['Zuerst öffnete ich die Brotdose. Dann nahm ich das Obst heraus. Danach aß ich es.', 'Ich öffnete zuerst die Brotdose. Ich nahm dann das Obst heraus. Ich aß es danach.'],
    ),
  ];
}
