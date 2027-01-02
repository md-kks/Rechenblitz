import 'story_interpret_given.dart';
import 'story_equation_given.dart';
import 'story_operation_given.dart';
import 'story_calculation_given.dart';
import 'story_multi_given.dart';
import 'length_conversion_given.dart';
import 'strategy_anchor_given.dart';
import 'body_property_given.dart';
import 'mental_chunks_given.dart';
import 'ten_bridge_given.dart';
import 'direct_hundred_given.dart';
import 'basic_groups_given.dart';
import 'story_difference_given.dart';
import 'story_reverse_given.dart';
import 'story_irrelevant_given.dart';
import 'estimation_given.dart';
import 'rounding_given.dart';
import 'fact_family_given.dart';
import 'double_half_given.dart';
import 'experiment_comparison_given.dart';
import 'volume_cuboid_given.dart';
import 'dice_event_given.dart';
import 'probability_bag_given.dart';
import 'relative_frequency_given.dart';
import 'measure_fraction_given.dart';
import 'arithmetic_strategy.dart';
import 'math_fact.dart';
import 'number_wall_relation.dart';
import 'fraction_quantity.dart';
import 'clock_reading.dart';
import 'geometry_candidate.dart';
import 'training.dart';

enum ErrorPattern {
  countingStep,
  tenBridge,
  carryOmitted,
  borrowAvoided,
  partialOperand,
  numberBond,
  operationChoice,
  placeValue,
  multiplicationFact,
  multiplicationAsAddition,
  divisionFact,
  divisionAsSubtraction,
  inverseOperation,
  numberRelations,
  patternRule,
  wordProblem,
  wordProblemRelevantInformation,
  wordProblemModel,
  wordProblemInterpretation,
  representationTranslation,
  moneyCalculation,
  clockReading,
  unitConversion,
  geometryProperty,
  roundingPlace,
  mentalStrategy,
  writtenRegrouping,
  writtenProcedure,
  estimation,
  arithmeticLaw,
  romanNumeral,
  fractionPart,
  timeDuration,
  dataReading,
  probabilityReasoning,
  combinatorics,
  proportionalReasoning,
  perimeterArea,
  spatialReasoning,
  symmetry,
  planScale,
  volume,
  unknown,
}

extension ErrorPatternX on ErrorPattern {
  String get label => switch (this) {
        ErrorPattern.countingStep => 'Zählschritt / Nachbarzahl',
        ErrorPattern.tenBridge => 'Zehnerübergang',
        ErrorPattern.carryOmitted => 'Übertrag beim Plus vergessen',
        ErrorPattern.borrowAvoided => 'Entbündeln beim Minus vermieden',
        ErrorPattern.partialOperand => 'Teilrechnung unvollständig',
        ErrorPattern.numberBond => 'Zahlzerlegung / Grundaufgabe',
        ErrorPattern.operationChoice => 'Rechenart verwechselt',
        ErrorPattern.placeValue => 'Stellenwert',
        ErrorPattern.multiplicationFact => 'Einmaleins-Fakt',
        ErrorPattern.multiplicationAsAddition =>
          'Malaufgabe wie Plus gerechnet',
        ErrorPattern.divisionFact => 'Geteilt-Fakt / Umkehraufgabe',
        ErrorPattern.divisionAsSubtraction =>
          'Geteiltaufgabe wie Minus gerechnet',
        ErrorPattern.inverseOperation => 'Umkehraufgabe / fehlende Zahl',
        ErrorPattern.numberRelations => 'Zahlbeziehungen',
        ErrorPattern.patternRule => 'Musterregel',
        ErrorPattern.wordProblem => 'Sachaufgabe in Rechnung übersetzen',
        ErrorPattern.wordProblemRelevantInformation =>
          'Wichtige Angaben in der Sachaufgabe',
        ErrorPattern.wordProblemModel =>
          'Sachaufgabe als Rechnung darstellen',
        ErrorPattern.wordProblemInterpretation =>
          'Ergebnis im Sachzusammenhang deuten',
        ErrorPattern.representationTranslation =>
          'Zwischen Darstellungen wechseln',
        ErrorPattern.moneyCalculation => 'Geld rechnen',
        ErrorPattern.clockReading => 'Uhrzeit lesen',
        ErrorPattern.unitConversion => 'Größen und Einheiten umwandeln',
        ErrorPattern.geometryProperty => 'Eigenschaften von Formen',
        ErrorPattern.roundingPlace => 'Rundungsstelle',
        ErrorPattern.mentalStrategy => 'Halbschriftlicher Rechenweg',
        ErrorPattern.writtenRegrouping => 'Übertrag / Entbündeln',
        ErrorPattern.writtenProcedure => 'Schriftliches Rechenverfahren',
        ErrorPattern.estimation => 'Überschlag',
        ErrorPattern.arithmeticLaw => 'Rechenvorteil / Rechengesetz',
        ErrorPattern.romanNumeral => 'Römische Zahl',
        ErrorPattern.fractionPart => 'Bruchteil einer Größe',
        ErrorPattern.timeDuration => 'Zeitspanne',
        ErrorPattern.dataReading => 'Daten und Diagramme lesen',
        ErrorPattern.probabilityReasoning => 'Wahrscheinlichkeit einschätzen',
        ErrorPattern.combinatorics => 'Möglichkeiten systematisch finden',
        ErrorPattern.proportionalReasoning => 'Proportionale Zuordnung',
        ErrorPattern.perimeterArea => 'Umfang und Fläche unterscheiden',
        ErrorPattern.spatialReasoning => 'Körper und räumliche Vorstellung',
        ErrorPattern.symmetry => 'Symmetrie',
        ErrorPattern.planScale => 'Plan, Weg oder Maßstab',
        ErrorPattern.volume => 'Rauminhalt',
        ErrorPattern.unknown => 'noch nicht eindeutig',
      };

  String get action => switch (this) {
        ErrorPattern.countingStep =>
          'Kurz am Zahlenstrahl oder mit Nachbarzahlen arbeiten und jeden Schritt sichtbar machen.',
        ErrorPattern.tenBridge =>
          'Den Zehnerübergang mit dem gewählten Schul-Rechenweg langsam sichtbar machen; Tempo noch nicht trainieren.',
        ErrorPattern.carryOmitted =>
          'Den Einerübertrag sichtbar notieren: erst die Einer bündeln, den neuen Zehner weitergeben und dann die Zehner addieren.',
        ErrorPattern.borrowAvoided =>
          'Vor dem Subtrahieren einen Zehner entbündeln und Einer sowie Zehner getrennt sichtbar bearbeiten.',
        ErrorPattern.partialOperand =>
          'Die Rechnung in Stellenwertblöcke zerlegen und prüfen, ob wirklich jeder Teil verrechnet wurde.',
        ErrorPattern.numberBond =>
          'Zahlzerlegungen und passende Grundaufgaben in kleinen Mengen wiederholen.',
        ErrorPattern.operationChoice =>
          'Rechenzeichen und Bedeutung der Aufgabe vor dem Rechnen bewusst benennen.',
        ErrorPattern.placeValue =>
          'Mit Stellenwerttafel und Bündeln/Entbündeln arbeiten, bevor größere Zahlen gerechnet werden.',
        ErrorPattern.multiplicationFact =>
          'Die betroffene Malaufgabe über Punktefelder, Zerlegen oder Nachbaraufgaben herleiten.',
        ErrorPattern.multiplicationAsAddition =>
          'Multiplikation als mehrere gleich große Gruppen darstellen und erst danach zur Malaufgabe zurückkehren.',
        ErrorPattern.divisionFact =>
          'Die passende Mal-Umkehraufgabe dazunehmen und Teilen als gleichmäßiges Verteilen darstellen.',
        ErrorPattern.divisionAsSubtraction =>
          'Teilen als gleichmäßiges Verteilen darstellen und die passende Mal-Umkehraufgabe danebenlegen.',
        ErrorPattern.inverseOperation =>
          'Vorwärts- und Umkehraufgabe direkt nebeneinander legen und die gesuchte Zahl markieren.',
        ErrorPattern.numberRelations =>
          'Zahlenmauer oder Zahlbeziehung zunächst mit kleineren Zahlen Schritt für Schritt aufbauen.',
        ErrorPattern.patternRule =>
          'Die Veränderung zwischen zwei benachbarten Zahlen markieren und erst dann fortsetzen.',
        ErrorPattern.wordProblem =>
          'Schlüsselhandlung der Geschichte in eigenen Worten sagen und erst danach die Rechenart auswählen.',
        ErrorPattern.wordProblemRelevantInformation =>
          'Nur die Frage markieren und anschließend jede Angabe darauf prüfen, ob sie zum Beantworten wirklich gebraucht wird.',
        ErrorPattern.wordProblemModel =>
          'Die wichtigen Angaben zuerst markieren und danach eine Rechnung wählen, die genau die Handlung der Geschichte abbildet.',
        ErrorPattern.wordProblemInterpretation =>
          'Das Rechenergebnis mit Einheit oder Gegenstand in einen Antwortsatz zurück zur ursprünglichen Frage setzen.',
        ErrorPattern.representationTranslation =>
          'Dieselbe Zahl oder Rechenidee nacheinander als Stellenwertdarstellung, Zerlegung, Gruppenbild und Symbolform lesen und vergleichen.',
        ErrorPattern.moneyCalculation =>
          'Beträge mit echten oder gezeichneten Münzen darstellen und erst danach rechnen.',
        ErrorPattern.clockReading =>
          'Stunden- und Minutenzeiger getrennt lesen und mit vollen/halben Stunden beginnen.',
        ErrorPattern.unitConversion =>
          'Einheitenleiter oder Größentabelle verwenden und die Umwandlungsbeziehung sichtbar notieren.',
        ErrorPattern.geometryProperty =>
          'Formen anfassen/zeichnen und Seiten, Ecken oder Flächen direkt markieren.',
        ErrorPattern.roundingPlace =>
          'Die Rundungsstelle markieren und nur die direkt folgende Ziffer als Entscheidungshilfe betrachten.',
        ErrorPattern.mentalStrategy =>
          'Den Rechenweg in Teilschritte zerlegen und jeden Zwischenschritt notieren.',
        ErrorPattern.writtenRegrouping =>
          'Übertrag bzw. Entbündeln mit Stellenwertmaterial darstellen und anschließend schriftlich übertragen.',
        ErrorPattern.writtenProcedure =>
          'Stellen sauber untereinander schreiben und das Verfahren Schritt für Schritt mit Probe kontrollieren.',
        ErrorPattern.estimation =>
          'Zuerst beide Zahlen sinnvoll runden und den Überschlag getrennt vom exakten Ergebnis notieren.',
        ErrorPattern.arithmeticLaw =>
          'Die Aufgabe in zwei gleichwertige Rechenwege zerlegen und vergleichen, welcher einfacher ist.',
        ErrorPattern.romanNumeral =>
          'Römische Zeichen zunächst einzeln zuordnen und dann von links nach rechts zusammensetzen.',
        ErrorPattern.fractionPart =>
          'Die ganze Menge zuerst in gleich große Teile zerlegen und den gesuchten Anteil markieren.',
        ErrorPattern.timeDuration =>
          'Start- und Endzeit auf einer Zeitlinie markieren und die Dauer in Etappen berechnen.',
        ErrorPattern.dataReading =>
          'Achsen, Legende und Einheit zuerst lesen; danach genau die benötigten Werte markieren.',
        ErrorPattern.probabilityReasoning =>
          'Alle möglichen Ergebnisse sichtbar sammeln und erst danach vergleichen, was wahrscheinlicher ist.',
        ErrorPattern.combinatorics =>
          'Möglichkeiten systematisch mit Tabelle, Baum oder geordneter Liste sammeln.',
        ErrorPattern.proportionalReasoning =>
          'Zuerst den Wert für eine Einheit bestimmen und von dort weiterrechnen.',
        ErrorPattern.perimeterArea =>
          'Umfang als Rand und Fläche als Inneres sichtbar markieren und die passende Rechenregel dazu schreiben.',
        ErrorPattern.spatialReasoning =>
          'Körper drehen, Netz/Flächen markieren und Ecken, Kanten und Flächen getrennt zählen.',
        ErrorPattern.symmetry =>
          'Eine mögliche Achse einzeichnen und prüfen, ob beide Hälften beim Falten deckungsgleich wären.',
        ErrorPattern.planScale =>
          'Reale Strecke und Planstrecke getrennt notieren und die Maßstabsbeziehung daneben schreiben.',
        ErrorPattern.volume =>
          'Rauminhalt mit Schichten aus Einheitswürfeln aufbauen: Länge × Breite × Höhe.',
        ErrorPattern.unknown =>
          'Noch keine feste Ursache annehmen; erst weitere ähnliche Aufgaben beobachten.',
      };

  String get firstResponseHint => switch (this) {
        ErrorPattern.carryOmitted =>
          'Schau auf die Einer: Entsteht dort ein neuer Zehner, der weitergegeben werden muss?',
        ErrorPattern.borrowAvoided =>
          'Bei den Einern reicht die obere Ziffer nicht. Entbündele zuerst einen Zehner.',
        ErrorPattern.partialOperand =>
          'Prüfe deine Teilrechnungen: Hast du wirklich jeden Stellenwertblock berücksichtigt?',
        ErrorPattern.multiplicationAsAddition =>
          '× bedeutet gleich große Gruppen. Addiere nicht nur die beiden Faktoren.',
        ErrorPattern.divisionAsSubtraction =>
          '÷ bedeutet gleichmäßig aufteilen. Suche die passende Mal-Umkehraufgabe.',
        ErrorPattern.wordProblemRelevantInformation =>
          'Lies nur die Frage: Welche Angaben werden dafür wirklich gebraucht?',
        ErrorPattern.wordProblemModel =>
          'Welche Rechnung beschreibt genau die Handlung und die wichtigen Angaben?',
        ErrorPattern.wordProblemInterpretation =>
          'Was bedeutet das Ergebnis für die ursprüngliche Frage?',
        ErrorPattern.representationTranslation =>
          'Beschreibe zuerst, was du siehst: Stellenwerte oder gleich große Gruppen. Übersetze erst danach in Zahl oder Rechnung.',
        ErrorPattern.operationChoice =>
          'Prüfe zuerst die Handlung: Wird etwas mehr, weniger, vervielfacht oder verteilt?',
        ErrorPattern.tenBridge =>
          'Suche den nächsten glatten Zehner und rechne den Übergang in zwei Schritten.',
        ErrorPattern.placeValue =>
          'Prüfe Einer, Zehner und Hunderter getrennt.',
        ErrorPattern.multiplicationFact =>
          'Stelle die Malaufgabe als gleich große Gruppen vor.',
        ErrorPattern.divisionFact =>
          'Welche Malaufgabe ist die Umkehrung dieser Geteiltaufgabe?',
        ErrorPattern.numberRelations =>
          'Welche beiden Steine oder Zahlen gehören direkt zusammen?',
        ErrorPattern.patternRule =>
          'Vergleiche zwei Nachbarzahlen: Um wie viel verändert sich die Folge jedes Mal?',
        ErrorPattern.moneyCalculation =>
          'Stelle zuerst nur die vorhandenen Geldbeträge dar. Was wird zusammengelegt oder weggenommen?',
        ErrorPattern.clockReading =>
          'Lies zuerst nur den langen Minutenzeiger. Danach kommt die Stunde.',
        ErrorPattern.unitConversion =>
          'Welche Einheit ist gegeben und in welche Einheit soll umgewandelt werden?',
        ErrorPattern.geometryProperty =>
          'Markiere zuerst direkt an der Figur die Eigenschaft, nach der gefragt wird.',
        ErrorPattern.roundingPlace =>
          'Markiere die Rundungsstelle und schau nur auf die Ziffer direkt rechts daneben.',
        ErrorPattern.mentalStrategy =>
          'Welcher erste Teilschritt macht die Zahl glatter oder leichter?',
        ErrorPattern.writtenRegrouping =>
          'Prüfe die aktuelle Spalte: Muss hier gebündelt oder entbündelt werden?',
        ErrorPattern.writtenProcedure =>
          'Beginne an der richtigen Stelle und prüfe jeden schriftlichen Teilschritt einzeln.',
        ErrorPattern.estimation =>
          'Runde zuerst beide Zahlen passend. Rechne den Überschlag noch nicht exakt.',
        ErrorPattern.arithmeticLaw =>
          'Was verändert sich an der Rechnung – und was bleibt dabei gleich?',
        ErrorPattern.romanNumeral =>
          'Lies die römische Zahl in Blöcken. Prüfe besonders IV, IX, XL und XC.',
        ErrorPattern.fractionPart =>
          'Wie viele gleich große Teile hat das Ganze? Bestimme zuerst die Größe eines Teils.',
        ErrorPattern.timeDuration =>
          'Markiere Start und Ende und gehe zuerst bis zu einer gut erreichbaren Uhrzeit.',
        ErrorPattern.dataReading =>
          'Lies zuerst Beschriftung und Einheit. Welche Werte brauchst du wirklich?',
        ErrorPattern.probabilityReasoning =>
          'Welche Ergebnisse sind überhaupt möglich? Zähle sie, bevor du die Chance vergleichst.',
        ErrorPattern.combinatorics =>
          'Halte eine Möglichkeit fest und variiere danach nur einen Bestandteil systematisch.',
        ErrorPattern.proportionalReasoning =>
          'Bestimme zuerst den Wert für genau eine Einheit.',
        ErrorPattern.perimeterArea =>
          'Geht es um den Rand oder um das Innere der Figur?',
        ErrorPattern.spatialReasoning =>
          'Betrachte den Körper aus einer zweiten Richtung und prüfe nur eine Eigenschaft zugleich.',
        ErrorPattern.symmetry =>
          'Würde die Figur an dieser Linie beim Falten genau auf sich selbst liegen?',
        ErrorPattern.planScale =>
          'Trenne Planstrecke und reale Strecke. Welche Beziehung verbindet beide?',
        ErrorPattern.volume =>
          'Bestimme zuerst, wie viele Würfel in einer einzigen Schicht liegen.',
        _ => 'Prüfe genau den Rechenschritt, bei dem sich dein Ergebnis verändert hat.',
      };
}

class DiagnosticAttempt {
  const DiagnosticAttempt({
    required this.occurredAt,
    required this.mode,
    required this.taskKey,
    required this.expected,
    required this.actual,
    required this.correct,
    required this.gradeLevel,
    required this.numberRange,
    this.pattern,
  });

  final DateTime occurredAt;
  final TrainingMode mode;
  final String taskKey;
  final int expected;
  final int actual;
  final bool correct;
  final GradeLevel gradeLevel;
  final NumberRangeLevel numberRange;
  final ErrorPattern? pattern;

  Map<String, dynamic> toJson() => {
        'occurredAt': occurredAt.toIso8601String(),
        'mode': mode.name,
        'taskKey': taskKey,
        'expected': expected,
        'actual': actual,
        'correct': correct,
        'gradeLevel': gradeLevel.name,
        'numberRange': numberRange.name,
        'pattern': pattern?.name,
      };

  factory DiagnosticAttempt.fromJson(Map<String, dynamic> json) {
    final rawPattern = json['pattern'] as String?;
    ErrorPattern? pattern;
    if (rawPattern != null) {
      for (final value in ErrorPattern.values) {
        if (value.name == rawPattern) {
          pattern = value;
          break;
        }
      }
    }
    return DiagnosticAttempt(
      occurredAt: DateTime.tryParse(json['occurredAt'] as String? ?? '') ??
          DateTime(2026, 1, 1),
      mode: TrainingMode.values.byName(json['mode'] as String),
      taskKey: json['taskKey'] as String? ?? '',
      expected: json['expected'] as int? ?? 0,
      actual: json['actual'] as int? ?? 0,
      correct: json['correct'] as bool? ?? false,
      gradeLevel: json['gradeLevel'] == null
          ? GradeLevel.second
          : GradeLevel.values.byName(json['gradeLevel'] as String),
      numberRange: json['numberRange'] == null
          ? NumberRangeLevel.hundred
          : NumberRangeLevel.values.byName(json['numberRange'] as String),
      pattern: pattern,
    );
  }
}

class DiagnosticSummary {
  const DiagnosticSummary({
    required this.pattern,
    required this.errors,
    required this.lastSeen,
    required this.modes,
  });

  final ErrorPattern pattern;
  final int errors;
  final DateTime lastSeen;
  final Set<TrainingMode> modes;

  bool get isRecurring => errors >= 2;

  String get confidenceLabel => switch (errors) {
        >= 4 => 'wiederholt auffällig',
        3 => 'mehrfach auffällig',
        2 => 'zweimal aufgefallen',
        _ => 'einmal aufgefallen',
      };
}

class ErrorClassifier {
  const ErrorClassifier._();

  /// A cautious immediate hint for the observed answer, not a second
  /// diagnosis system. Persistent evidence and recovery still use classify.
  /// Only directly interpretable numeric answers are used; a transformed
  /// choice index cannot reliably tell us which mistake a learner made.
  static String? firstResponseHintForAttempt({
    required TrainingMode mode,
    required String taskKey,
    required int expected,
    required int actual,
    required ErrorPattern? pattern,
    MathFact? fact,
    int? fractionPartSize,
    int? fractionMarkedCount,
    int? observedClockHour,
    int? observedClockMinute,
    List<String>? clockChoices,
    List<String>? geometryChoices,
    List<String>? measureFractionChoices,
    int? observedMeasureChoice,
    int? observedMeasureMarkedCount,
    int? observedRelativePercent,
    Set<int>? observedDiceIndexes,
    bool? observedDiceNone,
    Set<int>? observedBodyIndexes,
    bool? observedBodyNone,
    int? observedStrategyJump,
    List<String>? strategyChoices,
    int? observedVolumeLayers,
    int? observedVolumeNumber,
    List<int>? observedDoubleHalfGroups,
    bool? observedFamilyOperationCorrect,
    int? observedFamilyNumber,
    Set<int>? observedStoryFacts,
    int? observedStoryLeft,int? observedStoryRight,String? observedStoryOperation,List<String>? storyChoices,
    String? observedStoryMeaning,String? observedStoryUnit,
    int? observedEstimationA,
    int? observedEstimationB,
    int? observedEstimationChoice,
    List<String>? estimationChoices,
    List<String>? relativeFrequencyChoices,
    List<String>? probabilityBagChoices,
    List<String>? probabilityExperimentChoices,
    String? observedLengthRelation,
    int? observedLengthNumber,
  }) {
    if (actual == expected) return null;
    final parts = taskKey.split(':');
    final calculation=StoryCalculationGiven.fromTaskKey(taskKey);
    if(calculation!=null&&mode==TrainingMode.wordProblems&&expected==calculation.result)return calculation.answerHint(actual);
    final operation=StoryOperationGiven.fromTaskKey(taskKey);
    if(operation!=null&&mode==TrainingMode.wordProblems)return operation.answerHint(selected:observedStoryOperation,choice:storyChoices!=null&&actual>=0&&actual<storyChoices.length?storyChoices[actual]:null);
    final interpretation=StoryInterpretGiven.fromTaskKey(taskKey);
    if(interpretation!=null&&mode==TrainingMode.wordProblems)return interpretation.answerHint(selectedMeaning:observedStoryMeaning,selectedUnit:observedStoryUnit,choice:storyChoices!=null&&actual>=0&&actual<storyChoices.length?storyChoices[actual]:null);
    final equation=StoryEquationGiven.fromTaskKey(taskKey);
    if(equation!=null&&mode==TrainingMode.wordProblems)return equation.answerHint(left:observedStoryLeft,right:observedStoryRight,chosenOperation:observedStoryOperation,choice:storyChoices!=null&&actual>=0&&actual<storyChoices.length?storyChoices[actual]:null);
    final multi=StoryMultiGiven.fromTaskKey(taskKey);
    if(multi!=null&&mode==TrainingMode.wordProblems)return multi.answerHint(actual);
    final relevant=StoryIrrelevantGiven.fromTaskKey(taskKey);
    if(relevant!=null&&mode==TrainingMode.wordProblems)return relevant.answerHint(actual,selected:observedStoryFacts);
    final reverse=StoryReverseGiven.fromTaskKey(taskKey);
    if(reverse!=null&&mode==TrainingMode.wordProblems)return reverse.answerHint(observedFamilyNumber??actual,operationCorrect:observedFamilyOperationCorrect);
    final comparison=StoryDifferenceGiven.fromTaskKey(taskKey);
    if(comparison!=null&&mode==TrainingMode.wordProblems&&expected==comparison.first-comparison.second)return comparison.answerHint(actual);
    final basic=BasicGroupsGiven.fromTaskKey(taskKey);
    if(basic!=null&&BasicGroupsGiven.supportsMode(mode)&&expected==basic.result)return basic.answerHint(actual);
    final plain=DirectHundredGiven.fromTaskKey(taskKey);
    if(plain!=null&&DirectHundredGiven.supportsMode(mode)&&expected==plain.result)return plain.answerHint(actual);
    final bridge=TenBridgeGiven.fromTaskKey(taskKey);
    if(bridge!=null&&TenBridgeGiven.supportsMode(mode)&&expected==bridge.result)return bridge.answerHint(actual);

    final length=UnitConversionGiven.fromTaskKey(taskKey);
    if(length!=null){
      final relationship=observedLengthRelation?.split(' ');
      if(relationship!=null&&relationship.length==2){
        if(relationship.first!=length.operation){
          return length.dividing
            ? 'Deine Rechenrichtung passt noch nicht. In der größeren Zieleinheit brauchst du weniger gleich große Einheiten.'
            : 'Deine Rechenrichtung passt noch nicht. In der kleineren Zieleinheit brauchst du mehr gleich große Einheiten.';
        }
        if(int.tryParse(relationship.last)!=length.factor){
          return length.dimension=='Zeit'
              ? 'Deine Rechenrichtung stimmt. Zeiteinheiten folgen nicht dem Zehnersystem. Prüfe die feste Beziehung zwischen Start und Ziel.'
              : length.dimension=='Geld'
                ? 'Deine Rechenrichtung stimmt. Prüfe, wie viele Cent zu einem ganzen Euro gehören, statt nur ein Zehnerbündel zu verwenden.'
                : 'Deine Rechenrichtung stimmt. Prüfe den Umrechnungsfaktor für alle Etappen zwischen Start und Ziel.';
        }
      }
      final number=observedLengthNumber??actual;
      if(observedLengthRelation==null&&observedLengthNumber!=null){
        return 'Wähle zuerst die Umrechnungsbeziehung und berechne danach deinen Zahlenwert.';
      }
      if(number==length.source){
        return 'Dein Zahlenwert ist noch unverändert. Die Größe bleibt gleich, aber die Zahl hängt von der Einheit ab.';
      }
      if(length.stepFactors.length>1&&number==(length.dividing
          ?length.source~/length.stepFactors.first:length.source*length.stepFactors.first)){
        return 'Deine Zahl passt zur ersten Etappe. Prüfe auch den nächsten Schritt bis zur gesuchten Einheit.';
      }
      return 'Prüfe die gewählte Beziehung und rechne den Zahlenwert noch einmal. Die Größe selbst bleibt unverändert.';
    }

    final plausibility=PlausibilityGiven.fromTaskKey(taskKey);
    if(plausibility!=null){
      final sums=plausibility.summands;
      if(observedEstimationA!=null&&observedEstimationB!=null){
        final wrongA=observedEstimationA!=sums.rounded(sums.a);
        final wrongB=observedEstimationB!=sums.rounded(sums.b);
        if(wrongA||wrongB){
          return wrongA&&wrongB?'Prüfe beide Rundungswerte, bevor du den Vorschlag beurteilst.':
            wrongA?'Dein erster Rundungswert passt noch nicht. Vergleiche seine Lage zur Mitte, bevor du den Vorschlag beurteilst.':
              'Dein zweiter Rundungswert passt noch nicht. Vergleiche seine Lage zur Mitte, bevor du den Vorschlag beurteilst.';
        }
      }
      final choice=observedEstimationChoice??actual;
      final options=estimationChoices??const ['plausibel','nicht plausibel'];
      if(choice>=0&&choice<options.length&&options[choice]=='plausibel'){
        return 'Du hast den Vorschlag akzeptiert. Vergleiche seinen Abstand zu deinem Überschlag: Ist er für diese Rundungsstelle nicht zu groß?';
      }
      return 'Du hast den Vorschlag abgelehnt. Ein Überschlag darf vom genauen Ergebnis abweichen. Prüfe, wie groß die Abweichung im Verhältnis zur Rundungsstelle ist.';
    }

    final estimate=EstimationGiven.fromTaskKey(taskKey);
    if(estimate!=null){
      if(observedEstimationA!=null&&observedEstimationB!=null){
        final wrongA=observedEstimationA!=estimate.rounded(estimate.a);
        final wrongB=observedEstimationB!=estimate.rounded(estimate.b);
        if(wrongA&&wrongB)return 'Beide Summanden sind noch nicht passend gerundet. Vergleiche bei jeder Zahl die Lage zur Mitte.';
        if(wrongA)return 'Beim ersten Summanden passt der gewählte Nachbarwert noch nicht. Vergleiche seine Lage zur Mitte.';
        if(wrongB)return 'Beim zweiten Summanden passt der gewählte Nachbarwert noch nicht. Vergleiche seine Lage zur Mitte.';
        return 'Deine beiden Rundungswerte stimmen. Prüfe jetzt ihre Summe, nicht die ungerundete Rechnung.';
      }
      final choice=observedEstimationChoice??actual;
      if(estimationChoices!=null&&choice>=0&&choice<estimationChoices.length){
        final number=int.tryParse(estimationChoices[choice].replaceAll(RegExp(r'[. ]'),''));
        if(number==estimate.a+estimate.b)return 'Deine Wahl passt zur genauen Rechnung. Beim Überschlag werden beide Summanden zuerst gerundet.';
      }
      return 'Runde die beiden Summanden getrennt auf dieselbe Stelle und addiere erst danach.';
    }

    final rounding=RoundingGiven.fromTaskKey(taskKey);
    if(rounding!=null){
      if(rounding.number==rounding.lower){
        return 'Die gegebene Zahl liegt bereits genau auf einem glatten Nachbarwert. Prüfe, ob sie beim Runden unverändert bleiben kann.';
      }
      if(rounding.number==rounding.midpoint&&actual==rounding.lower){
        return 'Die Zahl liegt genau auf der Mitte. Beim schulischen Runden entscheidet die 5 für das Aufrunden.';
      }
      if(actual==rounding.lower||actual==rounding.upper){
        return 'Vergleiche den Abstand zu beiden Nachbarwerten. Auf welcher Seite der Mitte liegt die markierte Zahl?';
      }
      if(actual==rounding.number){
        return 'Deine Zahl ist noch unverändert. Prüfe, ob sie bereits ein glatter Wert der verlangten Stelle ist.';
      }
      if(actual%rounding.place!=0){
        return 'Dein Ergebnis passt noch nicht zur verlangten Rundungsstelle. Die Stellen rechts davon müssen null sein.';
      }
      return 'Suche die beiden direkt benachbarten glatten Werte zur gegebenen Zahl und vergleiche ihre Abstände.';
    }

    final strategy=StrategyAnchorGiven.fromTaskKey(taskKey);
    if(strategy!=null){
      int? jump=observedStrategyJump;
      if(jump==null&&strategyChoices!=null&&actual>=0&&actual<strategyChoices.length){
        final parts=strategyChoices[actual].split('+').map((p)=>int.tryParse(p.trim())).toList();
        if(parts.length==3)jump=parts[1];
        else return 'Zerlege die zweite Zahl ausdrücklich in zwei Sprünge. Der zweite darf 0 sein.';
      }
      if(jump!=null){
        if(jump<strategy.gap)return 'Dein erster Sprung landet noch vor der glatten Zielzahl. Prüfe, wie viel Strecke noch fehlt.';
        if(jump>strategy.gap)return 'Dein erster Sprung geht über die glatte Zielzahl hinaus. Wähle nur so viel, wie bis dorthin fehlt.';
      }
      return 'Prüfe, ob der erste Sprung die Zielzahl erreicht und beide Sprünge zusammen die zweite Zahl ergeben.';
    }

    final mental=MentalChunksGiven.fromTaskKey(taskKey);
    if(mental!=null){
      if(actual==mental.start)return 'Deine Zahl entspricht noch dem Startwert. Rechne die gewählten Stellenwertblöcke dazu oder weg.';
      if(mental.chunks.length>1&&actual==(mental.subtract?mental.start-mental.chunks.first:mental.start+mental.chunks.first)){
        return 'Deine Zahl passt zum ersten Stellenwertschritt. Prüfe, welche Blöcke danach noch offen sind.';
      }
      return 'Prüfe den letzten Stellenwertschritt: Rechne vom bisherigen Zwischenwert nur den noch offenen Block.';
    }

    final family=FactFamilyGiven.fromTaskKey(taskKey);
    if(family!=null){
      if(observedFamilyOperationCorrect==false){
        return 'Deine gewählte Rechenoperation führt noch in die Vorwärtsrichtung. Suche die Gegenoperation, auch wenn deine Zahl passen könnte.';
      }
      final number=observedFamilyNumber??actual;
      if(number==family.result)return 'Du hast das bekannte Ergebnis übernommen. Rechne von diesem Ergebnis mit der Gegenoperation zurück.';
      if(number==(family.multiply?family.result*family.operand:family.result+family.operand)){
        return 'Deine Zahl passt zur Vorwärtsrechnung. Wende die Gegenoperation auf das bekannte Ergebnis an, nicht dieselbe Rechnung nochmals.';
      }
      if(number==family.operand)return 'Du hast den bekannten Teil übernommen. Gesucht ist der fehlende andere Teil.';
      return 'Prüfe deine Rechnung rückwärts: Führt deine eingesetzte Zahl vorwärts zum gegebenen Ergebnis?';
    }

    final pair=DoubleHalfGiven.fromTaskKey(taskKey);
    if(pair!=null){
      final groups=observedDoubleHalfGroups;
      if(groups!=null&&groups.length==2){
        if(groups[0]!=groups[1]){
          return pair.doubling?'Deine beiden Gruppen sind unterschiedlich groß. Beim Doppeln brauchst du zweimal dieselbe Menge.':
            'Deine beiden Teile sind unterschiedlich groß. Verschiebe Punkte, bis beide gleich viel enthalten.';
        }
        if(pair.doubling)return 'Deine Gruppen sind gleich groß, stimmen aber noch nicht mit der gegebenen Menge überein. Vergleiche jede Reihe mit der Vorlage.';
        return 'Deine beiden Teile sind gleich groß, aber noch nicht alle gegebenen Punkte sind verteilt. Verteile auch den Rest fair.';
      }
      if(actual==pair.source&&pair.source>0)return 'Du hast die gegebene Menge unverändert übernommen. Prüfe, welche Veränderung das Wort in der Aufgabe verlangt.';
      if(pair.doubling&&actual*2==pair.source)return 'Deine Zahl passt zur Hälfte. Beim Doppeln wird die gleiche Menge noch einmal dazugenommen.';
      if(!pair.doubling&&actual==pair.source*2)return 'Deine Zahl passt zum Doppeln. Beim Halbieren wird die gegebene Menge auf zwei gleich große Teile verteilt.';
      return pair.doubling?'Vergleiche zwei gleich große Mengen mit der Vorlage. Zähle danach beide zusammen.':
        'Verteile das Ganze auf zwei gleich große Teile. Gesucht ist nur einer davon.';
    }

    final cuboid=VolumeCuboidGiven.fromTaskKey(taskKey);
    if(cuboid!=null){
      if(observedVolumeLayers!=null&&observedVolumeLayers!=cuboid.height){
        return 'Dein Bau hat noch nicht die vorgegebene Höhe. Vergleiche die Zahl deiner Schichten mit dem gestrichelten Quaderrahmen.';
      }
      final entered=observedVolumeNumber??actual;
      if(cuboid.height>1&&entered==cuboid.length*cuboid.width){
        return 'Deine Zahl passt zu einer einzelnen Schicht. Berücksichtige auch die übrigen gleich großen Schichten.';
      }
      if(entered==cuboid.length+cuboid.width+cuboid.height){
        return 'Die Kantenlängen werden nicht einfach addiert. Zähle erst die Würfel einer Schicht und vervielfache sie.';
      }
      return 'Prüfe zuerst die Würfel in einer Schicht und danach die Anzahl der Schichten.';
    }

    final body=BodyPropertyGiven.fromTaskKey(taskKey);
    if(body!=null){
      if(observedBodyIndexes!=null&&observedBodyIndexes.isEmpty&&observedBodyNone!=true){
        return 'Du hast noch nichts markiert. Untersuche den Körper oder wähle ausdrücklich, dass er keine ${body.property} hat.';
      }
      if(observedBodyNone==true||actual==0){
        return 'Prüfe deine Behauptung, dass kein Merkmal vorhanden ist. Betrachte auch die hinteren und gekrümmten Teile.';
      }
      if(observedBodyIndexes!=null&&observedBodyIndexes.length<body.count){
        return 'Du hast erst einen Teil der ${body.property} markiert. Prüfe den Körper systematisch, auch hinten.';
      }
      return 'Zähle nur die gesuchte Eigenschaft: Ecken, Kanten und Flächen sind verschiedene Merkmale.';
    }

    final dice=DiceEventGiven.fromTaskKey(taskKey);
    if(dice!=null){
      final matching=dice.matchingIndexes;
      if(observedDiceIndexes!=null){
        if(observedDiceIndexes.isEmpty&&observedDiceNone!=true){
          return 'Du hast noch kein Ergebnis markiert. Prüfe jede Würfelseite oder wähle ausdrücklich, dass keines passt.';
        }
        final omitted=matching.difference(observedDiceIndexes);
        final extra=observedDiceIndexes.difference(matching);
        if(omitted.isNotEmpty&&extra.isNotEmpty)return 'Einige passende Seiten fehlen und andere Markierungen passen nicht. Vergleiche jede Seite einzeln mit der Aussage.';
        if(omitted.isNotEmpty)return 'Du hast nicht alle passenden Ergebnisse markiert. Prüfe auch die übrigen Würfelseiten einzeln.';
        if(extra.isNotEmpty)return 'Du hast auch Ergebnisse markiert, die die Aussage nicht erfüllen. Prüfe jede deiner Markierungen noch einmal.';
      }else if(actual>=0&&actual<3){
        if(actual==0)return 'Du hast sicher gewählt. Prüfe, ob wirklich jede der sechs Seiten die Aussage erfüllt.';
        if(actual==1)return 'Du hast möglich gewählt. Prüfe, ob nur ein Teil oder doch alle beziehungsweise keine Seiten passen.';
        return 'Du hast unmöglich gewählt. Prüfe, ob es wirklich keine passende Würfelseite gibt.';
      }
    }

    final experiment=ExperimentComparisonGiven.fromTaskKey(taskKey);
    if(experiment!=null){
      final choices=probabilityExperimentChoices??ExperimentComparisonGiven.choices;
      if(actual>=0&&actual<choices.length){
        final choice=choices[actual];
        if(choice=='beide gleich oft'&&experiment.red!=experiment.blue){
          return 'Du hast gleiche Häufigkeit gewählt. Vergleiche die vollständigen Fünfergruppen und danach die übrigen Striche.';
        }
        if(experiment.red==experiment.blue){
          return 'Du hast eine Farbe bevorzugt. Prüfe, ob beide Strichlisten dieselbe Anzahl haben.';
        }
        return 'Lies die beiden Farbnamen noch einmal. Vergleiche die Anzahl der beobachteten Striche, nicht die Farbe oder eine Vorhersage.';
      }
    }

    final bag=ProbabilityBagGiven.fromTaskKey(taskKey);
    if(bag!=null){
      final choices=probabilityBagChoices??ProbabilityBagGiven.choices;
      if(actual>=0&&actual<choices.length){
        final selected=choices[actual];
        if(selected=='gleich wahrscheinlich'&&bag.red!=bag.blue){
          return 'Du hast Gleichstand gewählt. Ordne jedem roten Stück ein blaues zu. Prüfe, ob Stücke ohne Partner bleiben.';
        }
        if(bag.red==bag.blue){
          return 'Du hast eine Farbe bevorzugt. Ordne die Stücke paarweise zu und prüfe, ob überhaupt ein Stück ohne Partner bleibt.';
        }
        if(selected=='Rot wahrscheinlicher'||selected=='Blau wahrscheinlicher'){
          return 'Vergleiche die Anzahl, nicht die Lage oder Farbe der Stücke. Prüfe, bei welcher Reihe mehr Stücke ohne Partner bleiben.';
        }
      }
    }

    final frequency=RelativeFrequencyGiven.fromTaskKey(taskKey);
    if(frequency!=null){
      final selected=observedRelativePercent ??
        (relativeFrequencyChoices!=null&&actual>=0&&actual<relativeFrequencyChoices.length
          ? int.tryParse(relativeFrequencyChoices[actual].replaceAll('%','').trim()):null);
      if(selected!=null){
        final exact=frequency.hits*100/frequency.trials;
        if(selected==frequency.hits)
          return 'Deine Zahl passt zur beobachteten Trefferanzahl. Gesucht ist der Anteil von 100, nicht die absolute Anzahl.';
        if(exact!=exact.roundToDouble()&&selected==exact.floor()&&selected!=exact.round())
          return 'Dein Anteil liegt knapp unter dem passend gerundeten Wert. Prüfe, wie du ab einer halben Einheit auf ganze Prozent rundest.';
        if(selected==frequency.trials)
          return 'Deine Zahl passt zur Anzahl aller Versuche. Setze zuerst die Treffer zur gesamten Versuchsanzahl in Beziehung.';
        return selected<exact
            ? 'Dein markierter Anteil ist noch zu klein. Vergleiche die Treffer mit allen Versuchen und übertrage das Verhältnis auf 100.'
            : 'Dein markierter Anteil ist noch zu groß. Vergleiche die Treffer mit allen Versuchen und übertrage das Verhältnis auf 100.';
      }
    }

    final measure=MeasureFractionGiven.fromTaskKey(taskKey);
    if(measure!=null){
      if(observedMeasureMarkedCount!=null && observedMeasureMarkedCount!=measure.numerator){
        return observedMeasureMarkedCount<measure.numerator
            ? 'Du hast zu wenige Viertel markiert. Vergleiche die Anzahl mit dem Zähler.'
            : 'Du hast zu viele Viertel markiert. Vergleiche die Anzahl mit dem Zähler.';
      }
      final choice=observedMeasureChoice??actual;
      if(measureFractionChoices!=null&&choice>=0&&choice<measureFractionChoices.length){
        final value=int.tryParse(measureFractionChoices[choice].split(' ').first);
        if(value!=null){
          if(value==measure.whole)return 'Deine Zahl passt zur ganzen Größe. Gesucht ist nur der angegebene Anteil.';
          if(value==measure.whole~/measure.denominator&&measure.numerator>1)
            return 'Deine Zahl passt zu einem einzelnen Viertel. Gesucht sind mehrere gleich große Viertel.';
          return 'Prüfe zuerst den Wert eines Viertels und dann die Anzahl der angeforderten Viertel.';
        }
      }
    }

    final geometryFamily=GeometryCandidate.familyFromKey(taskKey);
    if(geometryFamily!=null && geometryChoices!=null && actual>=0 && actual<geometryChoices.length){
      final selected=GeometryCandidate.fromChoice(geometryFamily,geometryChoices[actual]);
      if(selected!=null) return switch(selected){
        GeometryCandidate.center=>'Du hast einen einzelnen Punkt markiert. Gesucht ist eine Strecke. Prüfe ihren Anfang und ihr Ende.',
        GeometryCandidate.radius||GeometryCandidate.diameter=>'Prüfe die Endpunkte deiner Strecke: Liegt einer in der Mitte oder liegen beide am Kreisrand?',
        GeometryCandidate.parallel=>'Dein Bild zeigt getrennte Geraden. Prüfe, ob die Aufgabe einen Schnittpunkt beschreibt.',
        GeometryCandidate.perpendicular||GeometryCandidate.oblique=>'Dein Bild zeigt einen Schnittpunkt. Vergleiche die geforderte Lage und die Winkel am Schnittpunkt.',
        GeometryCandidate.rightAngle=>'Deine Öffnung entspricht der Quadratecke. Prüfe, ob die Beschreibung kleiner oder größer verlangt.',
        GeometryCandidate.acuteAngle=>'Deine Öffnung ist kleiner als die Quadratecke. Vergleiche damit die beschriebene Öffnung.',
        GeometryCandidate.obtuseAngle=>'Deine Öffnung ist größer als die Quadratecke. Vergleiche nochmals die beschriebene Öffnung.',
        GeometryCandidate.square||GeometryCandidate.rectangle=>'Dein Bild hat vier Seiten. Prüfe auch, welche Seiten gleich lang sein sollen.',
        GeometryCandidate.equilateralTriangle||GeometryCandidate.isoscelesTriangle=>'Dein Bild hat drei Seiten. Vergleiche die Längenstriche: Wie viele Seiten sollen gleich lang sein?',
      };
    }

    if(mode==TrainingMode.geometryBodies && taskKey.contains('body:cube-net:fold:') &&
        (actual==0||actual==1) && (expected==0||expected==1)) {
      return actual==0
          ? 'Sechs Quadrate allein reichen nicht. Prüfe, ob beim Falten zwei Flächen denselben Platz einnehmen könnten.'
          : 'Eine ungewöhnliche Form kann trotzdem faltbar sein. Wähle eine Bodenfläche und klappe die Nachbarn Schritt für Schritt hoch.';
    }

    final money = parts.indexOf('money');
    if(money >= 0 && parts.length >= money + 4) {
      final family = parts[money+1];
      if(parts.length == money+5) {
        final a=int.tryParse(parts[money+3]),b=int.tryParse(parts[money+4]);
        if(a!=null&&b!=null&&a>=0&&b>=0) {
          if(family=='add'&&expected==a+b) {
            if(actual==a||actual==b) return 'Deine Zahl passt zu einem einzelnen Betrag. Lege auch das Geld für den anderen Preis dazu.';
            if(actual==(a-b).abs()) return 'Deine Zahl passt zum Unterschied. Gefragt ist aber der gemeinsame Preis beider Dinge.';
            return 'Lege beide gegebenen Beträge getrennt und zähle danach alles zusammen.';
          }
          if((family=='change'||family=='missing')&&expected==a-b) {
            if(actual==a+b) return 'Deine Zahl passt zum Zusammenlegen. Hier musst du den bekannten Preis vom Gesamtbetrag abziehen.';
            if(actual==a) return 'Das ist noch der ganze Geldbetrag. Nimm das Geld für den bekannten Preis weg.';
            if(actual==b) return 'Das ist der bekannte Preis. Gesucht ist der fehlende oder übrige Geldbetrag.';
            return 'Prüfe, wie viel du vom Gesamtbetrag wegnimmst. Zähle nur das Geld, das übrig bleibt.';
          }
        }
      }
      final n=int.tryParse(parts.last);
      if(family=='coins'&&n==expected) {
        return actual<expected ? 'Prüfe, ob du jede Ein-Euro-Münze berücksichtigt hast.'
            : 'Zähle jede Ein-Euro-Münze genau einmal.';
      }
      if(family=='convert'&&n!=null&&expected==n*100) {
        if(actual==n) return 'Deine Zahl passt zu Euro. Gefragt sind Cent; jeder Euro besteht aus 100 Cent.';
        return 'Lege für jeden gegebenen Euro einen 100-Cent-Block. Zähle dann alle Cent.';
      }
    }

    final written = parts.indexOf('written');
    if (written >= 0 && parts.length == written + 4) {
      final op = parts[written + 1];
      final a = int.tryParse(parts[written + 2]);
      final b = int.tryParse(parts[written + 3]);
      if (a != null && b != null && a >= 0 && b > 0) {
        if (op == '+' && expected == a + b) {
          final carries = ArithmeticStrategy.additionCarryPlaces(
              MathFact(a: a, b: b, operation: MathOperation.plus));
          if (carries.contains(expected - actual)) {
            return 'Deine Zahl passt zu einem fehlenden Übertrag. Prüfe die Spalte, in der du ein neues Bündel bildest.';
          }
          if (a >= b && actual == a - b) {
            return 'Deine Zahl passt zum Abziehen. Achte auf das Pluszeichen und addiere die Spalten.';
          }
          if (actual == a || actual == b) {
            return 'Diese Zahl steht schon in der Rechnung. Berücksichtige beide Summanden in jeder Spalte.';
          }
          return 'Prüfe die Stellen untereinander und beginne bei den Einern. Notiere jeden Übertrag.';
        }
        if (op == '-' && expected == a - b) {
          final fact = MathFact(a: a, b: b, operation: MathOperation.minus);
          if (ArithmeticStrategy.subtractionBorrowPlaces(fact).isNotEmpty &&
              actual == ArithmeticStrategy.digitwiseAbsoluteSubtraction(fact)) {
            return 'Deine Zahl passt zum Vertauschen der Ziffern in einer Spalte. Prüfe dort das Entbündeln oder Ergänzen.';
          }
          if (actual == a + b) return 'Deine Zahl passt zum Addieren. Prüfe das Minuszeichen.';
          return 'Prüfe jede Stelle: Was wird abgezogen, und wo brauchst du einen Übertrag?';
        }
        if (op == 'x' && expected == a * b) {
          if (actual == a + b) return 'Deine Zahl passt zum Addieren. Multipliziere stattdessen jede Stelle.';
          if (b >= 10 && actual == a * (b % 10)) {
            return 'Deine Zahl passt zum Teilprodukt der Einer. Berücksichtige auch die Zehner des zweiten Faktors.';
          }
          if (b >= 10 && actual == a * ((b % 10) + (b ~/ 10))) {
            return 'Prüfe die Stellenlage des zweiten Teilprodukts: Die Zehner stehen eine Spalte weiter links.';
          }
          return 'Prüfe die Teilprodukte und Überträge einzeln, bevor du sie zusammenfasst.';
        }
        if (op == 'divide' && a % b == 0 && expected == a ~/ b) {
          if (actual == a - b) return 'Deine Zahl passt zu einmaligem Abziehen. Prüfe, wie oft der Divisor insgesamt hineinpasst.';
          if (actual * b < a) return 'Deine Probe ergibt zu wenig. Prüfe von links nach rechts jede Quotientenziffer.';
          return 'Deine Probe ergibt zu viel. Prüfe die Quotientenziffern und die dabei entstehenden Reste.';
        }
        // For divide-rest, actual and expected are option indexes, not quantities.
        if (op == 'divide-rest') return 'Prüfe beide Angaben: Multipliziere den Quotienten mit dem Divisor und addiere den Rest. Der Rest muss kleiner als der Divisor sein.';
      }
    }

    if (mode == TrainingMode.numberFriends && fact != null) {
      final whole = fact.result;
      if (actual == whole) {
        return 'Das Ganze ist bereits gegeben. Gesucht ist nur der fehlende Teil.';
      }
      if (actual == fact.a) {
        return 'Diesen Teil kennst du schon. Ergänze die Punkte bis zum Ganzen.';
      }
      return fact.a + actual < whole
          ? 'Dein gewählter Teil ist noch zu klein. Ergänze weiter bis zum Ganzen.'
          : 'Zusammen sind es zu viele Punkte. Entferne Punkte aus deinem Teil.';
    }

    final wall = NumberWallRelation.fromTaskKey(taskKey);
    if (wall != null && wall.values[wall.hidden] == expected) {
      return wall.feedback(actual);
    }

    final rectIndex = parts.indexOf('rect');
    if (rectIndex >= 0 &&
        parts.length > rectIndex + 4 &&
        parts[rectIndex + 1] == 'perimeter') {
      final width = int.tryParse(parts[rectIndex + 3]);
      final height = int.tryParse(parts[rectIndex + 4]);
      if (width != null && height != null && width > 0 && height > 0 &&
          expected == 2 * (width + height)) {
        if (actual == width + height) {
          return 'Deine Zahl passt zu einer Länge und einer Breite. Denke auch an die gegenüberliegenden Seiten.';
        }
        if (actual == width * height) {
          return 'Deine Zahl passt zur Flächenrechnung. Beim Umfang bestimmst du aber die Länge des Randes.';
        }
        if (actual == 2 * width || actual == 2 * height) {
          return 'Deine Zahl passt zu zwei gleich langen Seiten. Zum Rand gehören auch die beiden anderen Seiten.';
        }
        if (actual == 0) {
          return 'Fahre einmal am Rand entlang. Markiere jede Seite, die du dabei entlanggehst.';
        }
        if (actual < expected) {
          return 'Der Rand ist noch nicht vollständig erfasst. Prüfe, welche Seiten in deiner Rechnung fehlen.';
        }
        return 'Prüfe, ob eine Randseite mehrfach gezählt wurde. Jede Seite gehört genau einmal zum Umfang.';
      }
    }

    final measureIndex = parts.indexOf('measure');
    if (measureIndex >= 0 && parts.length > measureIndex + 4 &&
        (parts[measureIndex + 1] == 'add' || parts[measureIndex + 1] == 'subtract')) {
      final first = int.tryParse(parts[measureIndex + 3]);
      final second = int.tryParse(parts[measureIndex + 4]);
      final subtract = parts[measureIndex + 1] == 'subtract';
      if (first != null && second != null &&
          expected == (subtract ? first - second : first + second)) {
        if (actual == (subtract ? first + second : (first - second).abs())) {
          return subtract
              ? 'Prüfe die Rechenrichtung: Beim Abschneiden wird das Seil kürzer, nicht länger.'
              : 'Prüfe die Rechenrichtung: Beim Aneinanderlegen wird die gesamte Strecke länger.';
        }
        if (actual == first) {
          return subtract
              ? 'Du hast noch die ganze Seillänge. Gehe um das abgeschnittene Stück zurück.'
              : 'Du hast erst die erste Länge. Lege auch das zweite Stück ohne Lücke an.';
        }
        if (actual == second) {
          return subtract
              ? 'Diese Zahl passt zum abgeschnittenen Stück. Gesucht ist aber der Rest des Seils.'
              : 'Du hast nur die zweite Länge. Gesucht sind beide Stücke zusammen.';
        }
        return actual < expected
            ? 'Dein Endpunkt liegt noch zu weit links. Prüfe den Abstand auf dem Zentimeter-Lineal.'
            : 'Dein Endpunkt liegt zu weit rechts. Prüfe den Abstand auf dem Zentimeter-Lineal.';
      }
    }

    final dataIndex = parts.indexOf('data');
    if (dataIndex >= 0 && parts.length > dataIndex + 2) {
      final kind = parts[dataIndex + 1];
      final parsed = parts[dataIndex + 2].split('-').map(int.tryParse).toList();
      if (parsed.length == 4 && parsed.every((value) => value != null)) {
        final values = parsed.cast<int>();
        if (kind == 'diff' && expected == (values[0] - values[1]).abs()) {
          if (actual == values[0] + values[1]) {
            return 'Deine Zahl passt zur Summe von Rot und Blau. Gesucht ist der Unterschied, nicht die Gesamtzahl.';
          }
          if (actual == values[0] || actual == values[1]) {
            return 'Deine Zahl passt zu einem einzelnen Balken. Lies beide Werte ab und bestimme ihren Abstand.';
          }
          return 'Prüfe, ob Rot und Blau markiert sind. Vergleiche ihre Endpunkte auf derselben Skala.';
        }
        if (kind == 'sum' && expected == values.fold<int>(0, (a, b) => a + b)) {
          if (values.contains(actual)) {
            return 'Deine Zahl passt zu einem Balken. Für die Gesamtzahl brauchst du alle vier Werte.';
          }
          return 'Prüfe, ob alle vier Balken berücksichtigt sind. Lies jeden Wert an der Skala ab und addiere.';
        }
        if (kind == 'max') {
          return 'Vergleiche die vier Endpunkte auf derselben Skala. Markiere nur einen Balken mit der größten Anzahl.';
        }
      }
    }

    final fraction = FractionQuantity.fromTaskKey(taskKey);
    if (fraction != null &&
        expected == fraction.whole ~/ fraction.denominator * fraction.numerator) {
      if (fractionPartSize != null && fractionMarkedCount != null) {
        final builtWhole = fractionPartSize * fraction.denominator;
        if (builtWhole < fraction.whole) {
          return 'Deine gleich großen Teile ergeben zusammen noch zu wenig. Vergrößere die Teile, bis das Ganze vollständig aufgeteilt ist.';
        }
        if (builtWhole > fraction.whole) {
          return 'Deine gleich großen Teile ergeben zusammen zu viel. Verkleinere die Teile, bis sie genau das Ganze ergeben.';
        }
        if (fractionMarkedCount < fraction.numerator) {
          return 'Die Einteilung stimmt. Du hast noch zu wenige Teile markiert. Prüfe den Zähler des Bruchs.';
        }
        if (fractionMarkedCount > fraction.numerator) {
          return 'Die Einteilung stimmt. Du hast zu viele Teile markiert. Prüfe den Zähler des Bruchs.';
        }
      }
      if (actual == fraction.whole) {
        return 'Deine Zahl passt zum ganzen Balken. Gesucht ist nur der angegebene Anteil.';
      }
      if (fraction.numerator > 1 &&
          actual == fraction.whole ~/ fraction.denominator) {
        return 'Deine Zahl passt zu einem einzelnen Teil. Nimm so viele gleiche Teile, wie der Zähler angibt.';
      }
      return 'Teile zuerst das Ganze in gleich große Abschnitte. Nimm danach die gesuchte Anzahl dieser Abschnitte.';
    }

    final clock = ClockReading.fromTaskKey(taskKey);
    if (clock != null) {
      final observed = observedClockHour != null && observedClockMinute != null
          ? ClockReading(observedClockHour, observedClockMinute)
          : clockChoices != null && actual >= 0 && actual < clockChoices.length
              ? ClockReading.fromLabel(clockChoices[actual]) : null;
      if (observed != null) return clock.feedback(observed);
    }

    final durationIndex = parts.indexOf('duration');
    if (durationIndex >= 0 && parts.length > durationIndex + 2) {
      final start = int.tryParse(parts[durationIndex + 1]);
      final duration = int.tryParse(parts[durationIndex + 2]);
      if (start != null && duration != null && duration == expected && duration > 0) {
        final bridge = 60 - start % 60;
        if (actual == bridge && actual < duration) {
          return 'Du bist bis zur nächsten vollen Stunde gegangen. Gehe von dort bis zur Endzeit weiter.';
        }
        if (actual < duration) {
          return 'Deine Zeitspanne endet noch vor der Endzeit. Gehe auf der Zeitlinie weiter.';
        }
        return 'Deine Zeitspanne reicht über die Endzeit hinaus. Gehe in kleineren Etappen und prüfe den Endpunkt.';
      }
    }

    final isSmallNeighbor = taskKey.startsWith('neighbor:');
    final isLargeNeighbor = taskKey.startsWith('large:neighbor:');
    if (isSmallNeighbor || isLargeNeighbor) {
      final index = isLargeNeighbor ? 2 : 1;
      final start = parts.length > index ? int.tryParse(parts[index]) : null;
      if (start != null && (expected - start).abs() == 1) {
        if (actual == start) {
          return 'Du stehst noch auf der Ausgangszahl. Bewege den Punkt um einen Strich.';
        }
        if ((actual - start).sign != (expected - start).sign) {
          return expected < start
              ? 'Prüfe die Richtung: Beim Vorgänger gehst du nach links.'
              : 'Prüfe die Richtung: Beim Nachfolger gehst du nach rechts.';
        }
        return 'Die Richtung stimmt. Gehe nur einen Strich statt mehrere.';
      }
    }

    if (taskKey.startsWith('gap:') && parts.length >= 5) {
      final a = int.tryParse(parts[2]);
      final b = int.tryParse(parts[3]);
      final hidden = parts[4];
      if (a != null && b != null && (hidden == 'a' || hidden == 'b')) {
        if (parts[1] == '+') {
          final known = hidden == 'b' ? a : b;
          final whole = a + b;
          if (actual == whole) {
            return 'Die Summe ist gegeben. Gesucht ist nur der Teil in der Lücke.';
          }
          if (actual == known) {
            return 'Diese Zahl steht schon in der Rechnung. Ergänze von ihr bis zur Summe.';
          }
          return 'Prüfe den Abstand zwischen der bekannten Zahl und der Summe.';
        }
        if (parts[1] == '-') {
          return hidden == 'b'
              ? 'Gesucht ist die weggenommene Menge. Vergleiche Startzahl und Rest.'
              : 'Gesucht ist die ursprüngliche Menge. Mache das Wegnehmen rückgängig.';
        }
      }
    }

    if (taskKey.startsWith('sequence:') && parts.length >= 4) {
      final start = int.tryParse(parts[2]);
      final step = int.tryParse(parts[3]);
      if (start != null && step != null && step > 0) {
        final last = start + (parts[1] == '-' ? -2 : 2) * step;
        final correctDirection = (expected - last).sign;
        if (actual == last) {
          return 'Das ist die letzte sichtbare Zahl. Setze die Folge mit einem weiteren Schritt fort.';
        }
        if ((actual - last).sign != correctDirection) {
          return 'Prüfe zuerst die Richtung: Werden die sichtbaren Zahlen größer oder kleiner?';
        }
        return 'Die Richtung stimmt. Vergleiche die Abstände zwischen den sichtbaren Zahlen und übertrage genau diese Schrittweite.';
      }
    }

    if ((taskKey.startsWith('place:') ||
            taskKey.startsWith('large:decompose:')) &&
        expected >= 10 && actual >= 0) {
      if (expected < 100 &&
          actual == expected % 10 * 10 + expected ~/ 10) {
        return 'Prüfe die Reihenfolge: Zehner stehen links von den Einern.';
      }
      final digits = expected.toString();
      if (digits.contains('0') &&
          digits.replaceAll('0', '') == actual.toString()) {
        return 'Prüfe die Nullstellen: Auch nicht genannte Stellen brauchen einen Platz.';
      }
      return 'Vergleiche jede Spalte mit der angegebenen Zerlegung. Prüfe danach deine ganze Zahl.';
    }

    return pattern?.firstResponseHint;
  }

  static ErrorPattern? classify({
    required TrainingMode mode,
    required String taskKey,
    required int expected,
    required int actual,
    MathFact? fact,
  }) {
    if (fact != null) {
      return _classifyFact(
        mode: mode,
        fact: fact,
        expected: expected,
        actual: actual,
      );
    }

    if (taskKey.startsWith('remediation:')) {
      final parts = taskKey.split(':');
      if (parts.length > 1) {
        for (final value in ErrorPattern.values) {
          if (value.name == parts[1]) return value;
        }
      }
    }
    if (taskKey.startsWith('wall:')) return ErrorPattern.numberRelations;
    if (taskKey.startsWith('gap:')) return ErrorPattern.inverseOperation;
    if (taskKey.startsWith('neighbor:')) return ErrorPattern.countingStep;
    if (taskKey.startsWith('place:')) return ErrorPattern.placeValue;
    if (taskKey.startsWith('double:') || taskKey.startsWith('half:')) {
      return ErrorPattern.numberBond;
    }
    if (taskKey.startsWith('sequence:')) return ErrorPattern.patternRule;
    if (taskKey.startsWith('family:')) return ErrorPattern.inverseOperation;
    if (taskKey.startsWith('process:representation:')) {
      return ErrorPattern.representationTranslation;
    }
    if (taskKey.startsWith('story:transfer:skill:')) {
      return _transferStoryPattern(
        taskKey,
        expected: expected,
        actual: actual,
      );
    }
    if (taskKey.startsWith('story:info:') ||
        taskKey.startsWith('story:transfer:irrelevant:')) {
      return ErrorPattern.wordProblemRelevantInformation;
    }
    if (taskKey.startsWith('story:operation:')) {
      return ErrorPattern.operationChoice;
    }
    if (taskKey.startsWith('story:equation:')) {
      return ErrorPattern.wordProblemModel;
    }
    if (taskKey.startsWith('story:interpret:')) {
      return ErrorPattern.wordProblemInterpretation;
    }
    if (taskKey.startsWith('story:calc:')) {
      return _storyCalculationPattern(
        taskKey,
        expected: expected,
        actual: actual,
      );
    }
    if (taskKey.startsWith('story:')) return ErrorPattern.wordProblem;
    if (taskKey.startsWith('money:')) return ErrorPattern.moneyCalculation;
    if (taskKey.startsWith('clock:')) return ErrorPattern.clockReading;
    if (taskKey.startsWith('measure:')) return ErrorPattern.unitConversion;
    if (taskKey.startsWith('geometry:')) return ErrorPattern.geometryProperty;

    return switch (mode) {
      TrainingMode.largeNumbers => taskKey.startsWith('large:neighbor:')
          ? ErrorPattern.countingStep
          : ErrorPattern.placeValue,
      TrainingMode.rounding => ErrorPattern.roundingPlace,
      TrainingMode.mentalStrategies => _mentalPattern(taskKey),
      TrainingMode.writtenAddSub => _writtenAddSubPattern(taskKey),
      TrainingMode.writtenMultiply ||
      TrainingMode.writtenDivide => ErrorPattern.writtenProcedure,
      TrainingMode.estimation => ErrorPattern.estimation,
      TrainingMode.arithmeticLaws => ErrorPattern.arithmeticLaw,
      TrainingMode.romanNumerals => ErrorPattern.romanNumeral,
      TrainingMode.fractions => ErrorPattern.fractionPart,
      TrainingMode.advancedMeasures => ErrorPattern.unitConversion,
      TrainingMode.timeDurations => ErrorPattern.timeDuration,
      TrainingMode.dataCharts => ErrorPattern.dataReading,
      TrainingMode.probability => ErrorPattern.probabilityReasoning,
      TrainingMode.combinatorics => ErrorPattern.combinatorics,
      TrainingMode.proportionality => ErrorPattern.proportionalReasoning,
      TrainingMode.perimeterArea => ErrorPattern.perimeterArea,
      TrainingMode.geometryRelations => ErrorPattern.geometryProperty,
      TrainingMode.geometryBodies => ErrorPattern.spatialReasoning,
      TrainingMode.symmetry => ErrorPattern.symmetry,
      TrainingMode.plansAndOrientation => ErrorPattern.planScale,
      TrainingMode.volumeCubes => ErrorPattern.volume,
      TrainingMode.wordProblems => ErrorPattern.wordProblem,
      TrainingMode.money => ErrorPattern.moneyCalculation,
      TrainingMode.clock => ErrorPattern.clockReading,
      TrainingMode.measures => ErrorPattern.unitConversion,
      TrainingMode.geometry => ErrorPattern.geometryProperty,
      TrainingMode.numberWall => ErrorPattern.numberRelations,
      TrainingMode.missingNumber => ErrorPattern.inverseOperation,
      TrainingMode.neighbors => ErrorPattern.countingStep,
      TrainingMode.placeValue => ErrorPattern.placeValue,
      TrainingMode.doublesHalves => ErrorPattern.numberBond,
      TrainingMode.sequences => ErrorPattern.patternRule,
      TrainingMode.factFamilies => ErrorPattern.inverseOperation,
      _ => ErrorPattern.unknown,
    };
  }

  static ErrorPattern _classifyFact({
    required TrainingMode mode,
    required MathFact fact,
    required int expected,
    required int actual,
  }) {
    if (mode == TrainingMode.numberFriends) return ErrorPattern.numberBond;
    final strategic = ArithmeticStrategy.usesPlaceValueStrategy(fact);

    switch (fact.operation) {
      case MathOperation.plus:
        if (fact.a >= fact.b && actual == fact.a - fact.b) {
          return ErrorPattern.operationChoice;
        }
        if (actual != expected &&
            (_usedOnlyPartOfSecondOperand(fact, actual) ||
                ArithmeticStrategy.looksLikePartialStrategy(fact, actual))) {
          return ErrorPattern.partialOperand;
        }
        final crossesTen = needsAdditionTenBridge(fact.a, fact.b);
        if (strategic) {
          final carryPlaces = ArithmeticStrategy.additionCarryPlaces(fact);
          if (actual != expected &&
              carryPlaces.contains(expected - actual)) {
            return ErrorPattern.carryOmitted;
          }
          if ((actual - expected).abs() == 1) {
            return ErrorPattern.countingStep;
          }
          if ((actual - expected).abs() >= 10 &&
              (actual - expected).abs() % 10 == 0 &&
              !carryPlaces.contains((actual - expected).abs())) {
            return ErrorPattern.placeValue;
          }
          return ErrorPattern.mentalStrategy;
        }
        if (actual != expected &&
            crossesTen &&
            actual == expected - 10) {
          return ErrorPattern.carryOmitted;
        }
        if (crossesTen) return ErrorPattern.tenBridge;
        if ((actual - expected).abs() == 1) return ErrorPattern.countingStep;
        if ((actual - expected).abs() >= 10 &&
            (actual - expected).abs() % 10 == 0) {
          return ErrorPattern.placeValue;
        }
        return ErrorPattern.numberBond;

      case MathOperation.minus:
        if (actual == fact.a + fact.b) return ErrorPattern.operationChoice;
        final needsBorrow = needsSubtractionTenBridge(fact.a, fact.b);
        final borrowPlaces = ArithmeticStrategy.subtractionBorrowPlaces(fact);
        if (actual != expected &&
            borrowPlaces.isNotEmpty &&
            actual == ArithmeticStrategy.digitwiseAbsoluteSubtraction(fact)) {
          return ErrorPattern.borrowAvoided;
        }
        if (actual != expected &&
            (_usedOnlyPartOfSecondOperand(fact, actual) ||
                ArithmeticStrategy.looksLikePartialStrategy(fact, actual))) {
          return ErrorPattern.partialOperand;
        }
        if (!strategic &&
            actual != expected &&
            needsBorrow &&
            _looksLikeDigitwiseSubtraction(fact, actual)) {
          return ErrorPattern.borrowAvoided;
        }
        if (strategic) {
          if ((actual - expected).abs() == 1) {
            return ErrorPattern.countingStep;
          }
          if ((actual - expected).abs() >= 10 &&
              (actual - expected).abs() % 10 == 0) {
            return ErrorPattern.placeValue;
          }
          return ErrorPattern.mentalStrategy;
        }
        if (needsBorrow) return ErrorPattern.tenBridge;
        if ((actual - expected).abs() == 1) return ErrorPattern.countingStep;
        if ((actual - expected).abs() >= 10 &&
            (actual - expected).abs() % 10 == 0) {
          return ErrorPattern.placeValue;
        }
        return ErrorPattern.numberBond;

      case MathOperation.multiply:
        if (actual != expected && actual == fact.a + fact.b) {
          return ErrorPattern.multiplicationAsAddition;
        }
        if (strategic &&
            ArithmeticStrategy.looksLikePartialStrategy(fact, actual)) {
          return ErrorPattern.partialOperand;
        }
        return strategic
            ? ErrorPattern.mentalStrategy
            : ErrorPattern.multiplicationFact;

      case MathOperation.divide:
        if (actual != expected && actual == fact.a - fact.b) {
          return ErrorPattern.divisionAsSubtraction;
        }
        if (actual == fact.a * fact.b) return ErrorPattern.operationChoice;
        if (strategic &&
            ArithmeticStrategy.looksLikePartialStrategy(fact, actual)) {
          return ErrorPattern.partialOperand;
        }
        return strategic ? ErrorPattern.mentalStrategy : ErrorPattern.divisionFact;
    }
  }

  static bool _usedOnlyPartOfSecondOperand(
    MathFact fact,
    int actual,
  ) {
    if (fact.b < 10) return false;
    final ones = fact.b % 10;
    final higherPlaces = fact.b - ones;
    return switch (fact.operation) {
      MathOperation.plus =>
        actual == fact.a + ones || actual == fact.a + higherPlaces,
      MathOperation.minus =>
        actual == fact.a - ones || actual == fact.a - higherPlaces,
      _ => false,
    };
  }

  static bool _looksLikeDigitwiseSubtraction(
    MathFact fact,
    int actual,
  ) =>
      actual == ArithmeticStrategy.digitwiseAbsoluteSubtraction(fact);

  static ErrorPattern _transferStoryPattern(
    String key, {
    required int expected,
    required int actual,
  }) {
    final parts = key.split(':');
    if (parts.length < 8) return ErrorPattern.wordProblem;
    final a = int.tryParse(parts[6]);
    final b = int.tryParse(parts[7]);
    if (a == null || b == null) return ErrorPattern.wordProblem;
    final operation = switch (parts[4]) {
      '+' => MathOperation.plus,
      '-' => MathOperation.minus,
      'x' => MathOperation.multiply,
      'divide' => MathOperation.divide,
      _ => null,
    };
    if (operation == null) return ErrorPattern.wordProblem;
    return _classifyFact(
      mode: TrainingMode.wordProblems,
      fact: MathFact(a: a, b: b, operation: operation),
      expected: expected,
      actual: actual,
    );
  }

  static ErrorPattern _storyCalculationPattern(
    String key, {
    required int expected,
    required int actual,
  }) {
    final parts = key.split(':');
    if (parts.length < 5) return ErrorPattern.wordProblem;
    final a = int.tryParse(parts[3]);
    final b = int.tryParse(parts[4]);
    if (a == null || b == null) return ErrorPattern.wordProblem;
    final operation = switch (parts[2]) {
      '+' => MathOperation.plus,
      '-' => MathOperation.minus,
      'x' => MathOperation.multiply,
      'divide' => MathOperation.divide,
      _ => null,
    };
    if (operation == null) return ErrorPattern.wordProblem;
    return _classifyFact(
      mode: TrainingMode.wordProblems,
      fact: MathFact(a: a, b: b, operation: operation),
      expected: expected,
      actual: actual,
    );
  }

  static ErrorPattern _mentalPattern(String key) {
    final parts = key.split(':');
    if (parts.length < 4) return ErrorPattern.mentalStrategy;
    final a = int.tryParse(parts[2]);
    final b = int.tryParse(parts[3]);
    if (a == null || b == null) return ErrorPattern.mentalStrategy;

    if (parts[1] == '+' && needsAdditionTenBridge(a, b)) {
      return ErrorPattern.tenBridge;
    }
    if (parts[1] == '-' && needsSubtractionTenBridge(a, b)) {
      return ErrorPattern.tenBridge;
    }
    return ErrorPattern.mentalStrategy;
  }

  static ErrorPattern _writtenAddSubPattern(String key) {
    final parts = key.split(':');
    if (parts.length < 4) return ErrorPattern.writtenProcedure;
    final a = int.tryParse(parts[2]);
    final b = int.tryParse(parts[3]);
    if (a == null || b == null) return ErrorPattern.writtenProcedure;

    final needsRegrouping = parts[1] == '+'
        ? _additionNeedsCarry(a, b)
        : _subtractionNeedsBorrow(a, b);
    return needsRegrouping
        ? ErrorPattern.writtenRegrouping
        : ErrorPattern.writtenProcedure;
  }

  static bool _additionNeedsCarry(int a, int b) {
    var left = a;
    var right = b;
    while (left > 0 || right > 0) {
      if ((left % 10) + (right % 10) >= 10) return true;
      left ~/= 10;
      right ~/= 10;
    }
    return false;
  }

  static bool _subtractionNeedsBorrow(int a, int b) {
    var left = a;
    var right = b;
    while (left > 0 || right > 0) {
      if ((left % 10) < (right % 10)) return true;
      left ~/= 10;
      right ~/= 10;
    }
    return false;
  }
}
