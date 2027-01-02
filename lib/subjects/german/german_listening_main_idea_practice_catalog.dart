import '../../core/grade_level.dart';
import 'german_competency.dart';
import 'german_task.dart';

/// Original Hörtexte with a genuinely mentioned but noncentral detail.
class GermanListeningMainIdeaPracticeCatalog {
  const GermanListeningMainIdeaPracticeCatalog._();
  static const tasks=<GermanTask>[
    GermanTask(
      id:'g4-listen-mainidea-food-donation',
      competencyId:GermanCompetencyId.listeningMainIdeas,
      recommendedFromGrade:GradeLevel.fourth,
      instruction:'Hör zu. Was ist die wichtigste Nachricht?',
      prompt:'Tippe auf Anhören und wähle die Kernaussage.',
      interaction:GermanTaskInteraction.listeningChoice,
      acceptedAnswers:<String>['Die Klasse sammelt haltbare Lebensmittel für die Tafel.'],
      choices:<String>[
        'Die Klasse sammelt haltbare Lebensmittel für die Tafel.',
        'Der Karton ist braun.',
        'Die Klasse sammelt Spielzeug.',
      ],
      spokenText:'Wir sammeln diese Woche haltbare Lebensmittel für die Tafel. Bitte legt mitgebrachte Lebensmittel bis Freitag in den Karton am Fenster. Der Karton ist braun.',
    ),
    GermanTask(
      id:'g4-listen-main-mark-paper',
      competencyId:GermanCompetencyId.listeningMainIdeas,
      recommendedFromGrade:GradeLevel.fourth,
      instruction:'Markiere die zwei Hauptaussagen des Hörtexts.',
      prompt:'Hörtext',
      interaction:GermanTaskInteraction.tokenSelection,
      acceptedAnswers:<String>[
        'Wir können Papier auf beiden Seiten beschreiben.',
        'Fehldrucke können für Notizen verwendet werden.',
      ],
      choices:<String>[
        'Wir können Papier auf beiden Seiten beschreiben.',
        'Fehldrucke können für Notizen verwendet werden.',
        'Die Kiste ist blau.',
        'Jedes Kind hat einen eigenen Papierkorb.',
      ],
      spokenText:'Wir können in der Klasse Papier sparen, indem wir Blätter auf beiden Seiten beschreiben. Fehlerhafte Ausdrucke mit einer freien Rückseite sammeln wir für Notizen. Dafür steht eine blaue Kiste am Fenster.',
    ),
  ];
}
