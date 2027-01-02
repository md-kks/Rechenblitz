import 'story_interpret_given.dart';
import 'story_multi_given.dart';
import 'length_conversion_given.dart';
import 'dart:math';

import 'arithmetic_strategy.dart';
import 'direct_regroup_given.dart';
import 'mental_chunks_given.dart';
import 'ten_bridge_given.dart';
import 'direct_hundred_given.dart';
import 'basic_groups_given.dart';
import 'story_difference_given.dart';
import 'story_reverse_given.dart';
import 'story_irrelevant_given.dart';
import 'german_number_words.dart';
import 'learning_methods.dart';
import 'math_fact.dart';
import 'micro_competency.dart';
import 'training.dart';

enum HelpLevel { none, nudge, visual, guided }

abstract final class ScaffoldFadingPolicy {
  static HelpLevel? initialLevelForTask(
    int completedTasks, {
    required bool enabled,
  }) {
    if (!enabled) return null;
    return switch (completedTasks) {
      0 => HelpLevel.visual,
      1 => HelpLevel.nudge,
      _ => null,
    };
  }
}

abstract final class IndependentArithmeticStepPolicy {
  static bool shouldProbeTask(
    int completedTasks, {
    required bool scaffoldFading,
  }) =>
      scaffoldFading
          ? completedTasks >= 2 && completedTasks < 4
          : completedTasks < 2;
}

extension HelpLevelX on HelpLevel {
  int get value => index;

  String get label => switch (this) {
        HelpLevel.none => 'Ohne Hilfe',
        HelpLevel.nudge => 'Denkhinweis',
        HelpLevel.visual => 'Darstellung',
        HelpLevel.guided => 'Geführter Rechenweg',
      };
}

class GuidedMethodStep {
  const GuidedMethodStep({
    required this.title,
    required this.instruction,
    this.question,
    this.choices = const <String>[],
    this.correctChoice,
    this.evidenceKey,
    this.evidenceCompetency,
    this.evidenceWeight = 0.35,
  });

  final String title;
  final String instruction;
  final String? question;
  final List<String> choices;
  final int? correctChoice;
  final String? evidenceKey;
  final MicroCompetencyId? evidenceCompetency;
  final double evidenceWeight;

  bool get isInteractive =>
      question != null && choices.isNotEmpty && correctChoice != null;

  bool get recordsIntermediateEvidence =>
      isInteractive &&
      evidenceKey != null &&
      evidenceCompetency != null &&
      evidenceWeight > 0;
}

class GuidedStepCatalog {
  const GuidedStepCatalog._();

  static const labels = <String, String>{
    'onesDigit': 'Einerziffer erkennen',
    'groupCount': 'Anzahl der Gruppen erkennen',
    'itemsPerGroup': 'Elemente je Gruppe erkennen',
    'bridgeAmount': 'Schritt bis zum vollen Zehner bestimmen',
    'remainingSubtrahend': 'verbleibenden Teil des Subtrahenden bestimmen',
    'remainingAddend': 'verbleibenden Teil des zweiten Summanden bestimmen',
    'firstPartialSubtraction': 'ersten Teil korrekt wegnehmen',
    'firstComplementJump': 'ersten Ergänzungssprung bestimmen',
    'secondComplementJump': 'zweiten Ergänzungssprung bestimmen',
    'partialGroups': 'erste Gruppen zusammenfassen',
    'firstPartialProduct': 'erstes Teilprodukt berechnen',
    'secondPartialProduct': 'zweites Teilprodukt berechnen',
    'anchorFact': 'Ankeraufgabe sicher nutzen',
    'onesAlignment': 'Einer in der richtigen Spalte ausrichten',
    'regroupDecision': 'notwendiges Entbündeln erkennen',
    'carryDecision': 'notwendigen Übertrag erkennen',
    'multiplicationCarry': 'Übertrag beim schriftlichen Multiplizieren bestimmen',
    'nextMultiplierDigit': 'nächste Multiplikatorziffer bestimmen',
    'firstQuotientDigit': 'erste Quotientenziffer bestimmen',
    'firstDivisionRemainder': 'Rest nach dem ersten Divisionsschritt bestimmen',
    'storyInfo': 'wichtige Angaben in der Sachaufgabe erkennen',
    'storyOperation': 'passende Rechenart aus der Sachaufgabe wählen',
    'storyEquation': 'Sachaufgabe als passende Rechnung darstellen',
    'storyCalculation': 'modellierte Sachaufgabe korrekt ausrechnen',
    'storyInterpretation': 'Ergebnis passend zur Sachfrage deuten',
    'divisionTargetQuantity':
        'gesuchte Größe beim Teilen erkennen',
    'matchingMultiplicationFact':
        'passende Mal-Umkehraufgabe erkennen',
    'inverseOperationChoice':
        'passende Umkehroperation erkennen',
    'wallOperationChoice':
        'Rechenrichtung in der Zahlenmauer erkennen',
    'moneyOperationChoice':
        'passende Rechenart bei Geldaufgaben erkennen',
    'measureOperationChoice':
        'passende Rechenart bei Längenaufgaben erkennen',
    'doubleHalfMeaning':
        'Bedeutung von Doppeln und Halbieren erkennen',
    'unitValue': 'Wert für eine Einheit bestimmen',
    'minutesToNextHour':
        'Minuten bis zur nächsten vollen Stunde bestimmen',
    'equalPartSize': 'Größe eines gleich großen Bruchteils bestimmen',
    'decidingPlace': 'erste unterschiedliche Stelle beim Vergleichen finden',
    'smallestOrderedNumber':
        'kleinste Zahl vor dem vollständigen Ordnen bestimmen',
    'numberWordTensOnes':
        'Einer und Zehner im deutschen Zahlwort zuordnen',
    'placeValueContribution':
        'Wert einer Ziffer an ihrer Stelle bestimmen',
    'gapToAnchor':
        'Ergänzung bis zur glatten Zielzahl bestimmen',
    'firstMentalChunk':
        'ersten Stellenwertblock beim halbschriftlichen Rechnen wählen',
    'firstPlaceValueAddition':
        'ersten Stellenwertblock beim mehrstelligen Addieren verrechnen',
    'firstPlaceValueSubtraction':
        'ersten Stellenwertblock beim mehrstelligen Subtrahieren verrechnen',
    'firstPlaceValueProduct':
        'erstes Teilprodukt beim mehrstelligen Malnehmen berechnen',
    'firstPlaceValueQuotient':
        'ersten Teilquotienten beim mehrstelligen Teilen berechnen',
    'placeValueChunkOrder':
        'Stellenwertblöcke in sinnvoller Reihenfolge wählen',
    'additionRegroupAction':
        '10 gleiche Stellenwerte zu einem höheren Stellenwert bündeln',
    'subtractionUnbundleAction':
        'einen höheren Stellenwert in 10 kleinere entbündeln',
    'subtractionAcrossZeroUnbundle':
        'über eine leere Stelle hinweg korrekt entbündeln',
    'partialProductPlacement':
        'Teilprodukt am passenden Stellenwert ausrichten',
    'partialQuotientRemainder':
        'Rest nach einem Teilquotienten bestimmen',
    'nextPlaceValueAddition':
        'weiteren Stellenwertblock beim mehrstelligen Addieren verrechnen',
    'finalPlaceValueAddition':
        'letzten Stellenwertblock beim mehrstelligen Addieren verrechnen',
    'nextPlaceValueSubtraction':
        'weiteren Stellenwertblock beim mehrstelligen Subtrahieren verrechnen',
    'finalPlaceValueSubtraction':
        'letzten Stellenwertblock beim mehrstelligen Subtrahieren verrechnen',
    'nextPlaceValueProduct':
        'weiteres Teilprodukt beim mehrstelligen Malnehmen berechnen',
    'combinePlaceValueProducts': 'Teilprodukte vollständig zusammenfügen',
    'placeValueMultiplicationBaseFact':
        'Grundaufgabe bei glatter Stellenwert-Multiplikation nutzen',
    'placeValueMultiplicationResult':
        'Stellenwert auf das Multiplikationsergebnis übertragen',
    'nextPlaceValueQuotient':
        'weiteren Teilquotienten beim mehrstelligen Teilen berechnen',
    'combinePlaceValueQuotients': 'Teilquotienten vollständig zusammenfügen',
    'placeValueDivisionBaseFact':
        'Grundaufgabe bei glatter Stellenwert-Division nutzen',
    'placeValueDivisionResult':
        'Stellenwert auf das Divisionsergebnis übertragen',
    'lawStructureChoice':
        'passende Rechenidee eines Rechengesetzes erkennen',
    'reasoningRelationType':
        'Art einer Rechenbeziehung vor der Begründung erkennen',
    'referenceEstimate':
        'Referenz-Überschlag für die Plausibilitätsprüfung bilden',
    'roundedSummands':
        'beide Summanden passend für den Überschlag runden',
    'errorPlace':
        'erste falsche Stellenwertstelle in einer Rechnung erkennen',
    'unitRelation': 'passende Beziehung zwischen zwei Einheiten erkennen',
    'minuteSecondRelation': 'Beziehung zwischen Minuten und Sekunden erkennen',
    'roundingDecisionDigit': 'entscheidende Ziffer beim Runden erkennen',
    'minuteHandMinutes': 'Minutenwert des langen Zeigers erkennen',
    'sequenceStepSize': 'Richtung und Schrittweite einer Zahlenfolge erkennen',
    'perimeterEdges': 'vier Randstrecken für den Umfang erfassen',
    'areaUnitSquareStructure':
        'Einheitsquadrate als Zeilen und Spalten modellieren',
    'tallyFiveBlocks': 'vollständige Fünferblöcke in der Strichliste erkennen',
    'chartValuesRead': 'Balkenwerte vor der Auswertung korrekt ablesen',
    'chanceCountRelation':
        'Anzahlen vor dem Chancenvergleich mathematisch vergleichen',
    'comboFirstBranchCount':
        'Varianten für eine festgehaltene erste Auswahl bestimmen',
    'calendarWeekRemainder':
        'Kalendersprung in ganze Wochen und Resttage zerlegen',
    'representationPurpose':
        'Zweck einer Datendarstellung vor der Auswahl erkennen',
    'volumeLayerCount':
        'Einheitswürfel in einer einzelnen Schicht erfassen',
    'romanTensBlockValue':
        'Zehnerblock einer römischen Zahl zuerst entschlüsseln',
    'observedFrequencyRelation':
        'beobachtete Häufigkeiten vor der Aussage numerisch vergleichen',
    'scaleOperationChoice':
        'Rechenoperation aus der Maßstabszuordnung erkennen',
    'angleReferenceRelation':
        'Winkelgröße mit einer rechten Referenzecke vergleichen',
    'figureSideFamily':
        'Grundfamilie Dreieck oder Viereck vor der Unterklasse erkennen',
    'candidateSymmetryAxis':
        'eine vorgeschlagene Linie auf Spiegelgleichheit prüfen',
    'cubeNetLocalFaceRelation':
        'Lage zweier Flächen beim lokalen Falten bestimmen',
    'firstRouteSegment':
        'ersten Pfeilblock mit Richtung und Länge lesen',
  };

  static String labelFor(String key) => labels[key] ?? key;

  static String? keyFromTaskKey(String taskKey) {
    for (final key in labels.keys) {
      if (taskKey.contains(':$key:') || taskKey.endsWith(':$key')) {
        return key;
      }
    }
    return null;
  }
}

class GuidedMethodGuide {
  const GuidedMethodGuide({
    required this.methodKey,
    required this.methodLabel,
    required this.nudge,
    required this.steps,
  });

  final String methodKey;
  final String methodLabel;
  final String nudge;
  final List<GuidedMethodStep> steps;
}

class GuidedMethodFactory {
  const GuidedMethodFactory._();

  static GuidedMethodGuide forTask({
    required TrainingMode mode,
    required String taskKey,
    required int expected,
    required MethodPreferences preferences,
    MicroCompetencyId? targetCompetency,
    MathFact? fact,
  }) {
    final resolvedFact = fact ?? _directArithmeticFactFromKey(taskKey);

    if (taskKey.startsWith('process:strategy:')) {
      return _strategyChoiceGuide(taskKey);
    }

    if (mode == TrainingMode.mentalStrategies &&
        (taskKey.startsWith('mental:+:') ||
            taskKey.startsWith('mental:-:'))) {
      return _mentalStrategyGuide(taskKey, expected);
    }

    if (mode == TrainingMode.arithmeticLaws &&
        taskKey.startsWith('process:reasoning:')) {
      return _reasoningJustificationGuide(taskKey);
    }

    if (mode == TrainingMode.arithmeticLaws &&
        taskKey.startsWith('law:')) {
      return _arithmeticLawGuide(taskKey);
    }

    if (taskKey.startsWith('process:error:')) {
      return _errorCheckingGuide(taskKey);
    }

    if (taskKey.startsWith('process:plausibility:')) {
      return _plausibilityGuide(taskKey);
    }

    if (taskKey.startsWith('process:representation:') ||
        taskKey.contains(':process:representation:')) {
      return _representationGuide(taskKey);
    }

    if (mode == TrainingMode.numberFriends) {
      final numberFriendFact = resolvedFact ?? _numberFriendFactFromKey(taskKey);
      if (numberFriendFact != null) {
        return _numberFriendsGuide(numberFriendFact);
      }
    }

    if (resolvedFact != null && ArithmeticStrategy.usesPlaceValueStrategy(resolvedFact)) {
      return switch (resolvedFact.operation) {
        MathOperation.plus => _placeValueAddition(resolvedFact),
        MathOperation.minus => _placeValueSubtraction(resolvedFact),
        MathOperation.multiply => _placeValueMultiplication(resolvedFact),
        MathOperation.divide => _placeValueDivision(resolvedFact),
      };
    }

    if (resolvedFact != null && resolvedFact.operation == MathOperation.plus) {
      if (_landsOnNextTen(resolvedFact)) return _additionToFullTen(resolvedFact);
      if (_needsAdditionBridge(resolvedFact)) return _additionBridge(resolvedFact);
      return _additionWithoutBridge(resolvedFact);
    }

    if (resolvedFact != null && resolvedFact.operation == MathOperation.minus) {
      final strategy = preferences.effectiveSubtraction(taskKey: resolvedFact.key);
      if (resolvedFact.a % 10 == 0 &&
          resolvedFact.b > 0 &&
          strategy == SubtractionStrategy.bridgeToTen) {
        return _subtractionFromFullTen(resolvedFact);
      }
      if (_needsSubtractionBridge(resolvedFact)) {
        return _subtractionBridge(resolvedFact, preferences);
      }
      return _subtractionWithoutBridge(resolvedFact, preferences);
    }

    if (resolvedFact != null && resolvedFact.operation == MathOperation.multiply) {
      return _multiplication(resolvedFact, preferences);
    }

    if (resolvedFact != null && resolvedFact.operation == MathOperation.divide) {
      return _divisionFact(resolvedFact);
    }

    if (mode == TrainingMode.writtenAddSub &&
        (taskKey.contains(':+:') || taskKey.contains(':-:'))) {
      final numbers = _numbers(taskKey);
      if (numbers.length >= 2) {
        final a = numbers[numbers.length - 2];
        final b = numbers.last;
        if (taskKey.contains(':+:')) {
          return _writtenAddition(a, b, expected);
        }
        return _writtenSubtraction(
          a,
          b,
          expected,
          preferences,
        );
      }
    }

    if (mode == TrainingMode.writtenMultiply &&
        taskKey.startsWith('written:x:')) {
      final numbers = _numbers(taskKey);
      if (numbers.length >= 2) {
        return _writtenMultiplication(
          numbers[numbers.length - 2],
          numbers.last,
          expected,
        );
      }
    }

    if (mode == TrainingMode.writtenDivide &&
        (taskKey.startsWith('written:divide:') ||
            taskKey.startsWith('written:divide-rest:'))) {
      final numbers = _numbers(taskKey);
      if (numbers.length >= 2) {
        return _writtenDivision(
          numbers[numbers.length - 2],
          numbers.last,
        );
      }
    }

    if (mode == TrainingMode.doublesHalves ||
        targetCompetency == MicroCompetencyId.doublesHalves ||
        taskKey.startsWith('double:') ||
        taskKey.startsWith('half:')) {
      return _doublesHalvesGuide(taskKey);
    }

    if (mode == TrainingMode.factFamilies ||
        targetCompetency == MicroCompetencyId.inverseRelationship ||
        taskKey.startsWith('family:')) {
      return _inverseRelationshipGuide(taskKey);
    }

    if (mode == TrainingMode.missingNumber || taskKey.startsWith('gap:')) {
      return _missingNumberGuide(taskKey, expected);
    }

    if (mode == TrainingMode.neighbors || taskKey.startsWith('neighbor:')) {
      return _neighborGuide(taskKey, expected);
    }

    if (mode == TrainingMode.placeValue || taskKey.startsWith('place:')) {
      return _placeValueGuide(taskKey);
    }

    if (mode == TrainingMode.geometry || taskKey.startsWith('geometry:')) {
      return _basicGeometryGuide(taskKey);
    }

    if (mode == TrainingMode.numberWall ||
        targetCompetency == MicroCompetencyId.numberRelations ||
        taskKey.startsWith('wall:')) {
      return _numberWallGuide(taskKey);
    }

    if (mode == TrainingMode.money ||
        targetCompetency == MicroCompetencyId.moneyCalculation ||
        taskKey.startsWith('money:')) {
      return _moneyGuide(taskKey);
    }

    if (mode == TrainingMode.wordProblems ||
        targetCompetency == MicroCompetencyId.wordProblemOperation ||
        taskKey.startsWith('story:')) {
      return _wordProblem(taskKey);
    }

    if (mode == TrainingMode.largeNumbers) {
      return _largeNumbers(taskKey);
    }

    if (mode == TrainingMode.estimation &&
        taskKey.startsWith('estimate:')) {
      return _estimationGuide(taskKey);
    }

    if (mode == TrainingMode.romanNumerals && taskKey.startsWith('roman:')) {
      return _romanNumeralGuide(taskKey);
    }

    if (mode == TrainingMode.rounding ||
        targetCompetency == MicroCompetencyId.roundingPlace) {
      return _roundingGuide(taskKey, expected);
    }

    if (mode == TrainingMode.sequences ||
        targetCompetency == MicroCompetencyId.numberPatterns) {
      return _sequenceGuide(taskKey, expected);
    }

    if (mode == TrainingMode.clock ||
        targetCompetency == MicroCompetencyId.clockReading) {
      return _clockReadingGuide(taskKey);
    }

    if (targetCompetency == MicroCompetencyId.secondsConversion ||
        taskKey.startsWith('time:seconds:')) {
      return _minuteSecondConversion(taskKey);
    }

    if (targetCompetency == MicroCompetencyId.measurementCalculation ||
        taskKey.startsWith('measure:add:') ||
        taskKey.startsWith('measure:subtract:')) {
      return _measurementCalculationGuide(taskKey);
    }

    if (mode == TrainingMode.advancedMeasures ||
        mode == TrainingMode.measures ||
        targetCompetency == MicroCompetencyId.unitConversion) {
      return _unitConversion(taskKey);
    }

    if (mode == TrainingMode.fractions ||
        targetCompetency == MicroCompetencyId.fractionEqualParts) {
      return _fraction(taskKey, expected);
    }

    if (targetCompetency == MicroCompetencyId.calendarDate ||
        taskKey.startsWith('calendar:add:')) {
      return _calendarDateGuide(taskKey);
    }

    if (mode == TrainingMode.timeDurations ||
        targetCompetency == MicroCompetencyId.timeDuration) {
      return _timeDuration(taskKey);
    }

    if (mode == TrainingMode.geometryRelations &&
        taskKey.startsWith('geomrel:angle:')) {
      return _rightAngleGuide(taskKey);
    }

    if (mode == TrainingMode.geometryRelations &&
        taskKey.startsWith('geomrel:figure:')) {
      return _figureClassificationGuide(taskKey);
    }

    if (mode == TrainingMode.geometryRelations &&
        taskKey.startsWith('geomrel:')) {
      return _geometryRelationsGuide(taskKey);
    }

    if (mode == TrainingMode.symmetry &&
        taskKey.startsWith('symmetry:target:')) {
      return _symmetryAxisGuide(taskKey);
    }

    if (mode == TrainingMode.symmetry && taskKey.startsWith('symmetry:')) {
      return _symmetryGuide(taskKey);
    }

    if (mode == TrainingMode.geometryBodies &&
        taskKey.startsWith('body:cube-net:fold:') &&
        taskKey.contains(':local:')) {
      return _cubeNetLocalFoldGuide(taskKey);
    }

    if (mode == TrainingMode.geometryBodies && taskKey.startsWith('body:')) {
      return _geometryBodyGuide(taskKey);
    }

    if (mode == TrainingMode.plansAndOrientation &&
        taskKey.startsWith('plan:route:')) {
      return _planRouteGuide(taskKey);
    }

    if (mode == TrainingMode.plansAndOrientation &&
        taskKey.startsWith('plan:scale:')) {
      return _scaleGuide(taskKey);
    }

    if (mode == TrainingMode.plansAndOrientation &&
        taskKey.startsWith('plan:')) {
      return _planPathGuide(taskKey);
    }

    if (mode == TrainingMode.proportionality ||
        targetCompetency == MicroCompetencyId.proportionalUnit) {
      return _proportionalUnit(taskKey);
    }

    if (mode == TrainingMode.dataCharts) {
      if (taskKey.startsWith('data:tally:')) {
        return _tallyTableReadingGuide(taskKey);
      }
      if (taskKey.startsWith('data:representation:')) {
        return _dataRepresentationChoiceGuide(taskKey);
      }
      if (taskKey.startsWith('data:max:') ||
          taskKey.startsWith('data:sum:') ||
          taskKey.startsWith('data:diff:')) {
        return _dataReadingGuide(taskKey);
      }
    }

    if (mode == TrainingMode.probability &&
        taskKey.startsWith('prob:experiment:compare:')) {
      return _probabilityExperimentGuide(taskKey);
    }

    if (mode == TrainingMode.probability &&
        taskKey.startsWith('prob:bag:')) {
      return _probabilityBagGuide(taskKey);
    }

    if (mode == TrainingMode.probability && taskKey.startsWith('prob:')) {
      return _probabilityGuide(taskKey);
    }

    if (mode == TrainingMode.combinatorics &&
        taskKey.startsWith('combo:')) {
      return _combinatoricsGuide(taskKey);
    }

    if (mode == TrainingMode.volumeCubes &&
        taskKey.startsWith('volume:')) {
      return _volumeCubesGuide(taskKey);
    }

    if (mode == TrainingMode.perimeterArea) {
      return _perimeterArea(taskKey);
    }

    return GuidedMethodGuide(
      methodKey: 'general:${mode.name}',
      methodLabel: mode.title,
      nudge: 'Was weißt du schon? Teile die Aufgabe in einen kleinen ersten Schritt.',
      steps: const [
        GuidedMethodStep(
          title: 'Aufgabe lesen',
          instruction: 'Markiere, was gesucht ist und welche Angaben du wirklich brauchst.',
        ),
        GuidedMethodStep(
          title: 'Kleinen Schritt wählen',
          instruction: 'Beginne mit einem Teil, den du sicher lösen kannst.',
        ),
        GuidedMethodStep(
          title: 'Kontrollieren',
          instruction: 'Prüfe, ob dein Ergebnis zur Aufgabe und zum Zahlenraum passt.',
        ),
      ],
    );
  }

  static List<GuidedMethodGuide> alternativesForTask({
    required TrainingMode mode,
    required String taskKey,
    required int expected,
    required MethodPreferences preferences,
    MicroCompetencyId? targetCompetency,
    MathFact? fact,
  }) {
    final candidates = <GuidedMethodGuide>[];
    final resolvedFact = fact ?? _directArithmeticFactFromKey(taskKey);

    void add(MethodPreferences variant) {
      final guide = forTask(
        mode: mode,
        taskKey: taskKey,
        expected: expected,
        preferences: variant,
        targetCompetency: targetCompetency,
        fact: resolvedFact,
      );
      if (!candidates.any((entry) => entry.methodKey == guide.methodKey)) {
        candidates.add(guide);
      }
    }

    if (resolvedFact?.operation == MathOperation.minus) {
      for (final strategy in SubtractionStrategy.values) {
        add(
          preferences.copyWith(
            subtraction: strategy,
            selectionPreference: MethodSelectionPreference.schoolMethod,
          ),
        );
      }
    } else if (resolvedFact?.operation == MathOperation.multiply) {
      for (final strategy in MultiplicationStrategy.values) {
        add(
          preferences.copyWith(
            multiplication: strategy,
            selectionPreference: MethodSelectionPreference.schoolMethod,
          ),
        );
      }
    } else if (mode == TrainingMode.writtenAddSub && taskKey.contains(':-:')) {
      for (final strategy in WrittenSubtractionStrategy.values) {
        add(
          preferences.copyWith(
            writtenSubtraction: strategy,
            selectionPreference: MethodSelectionPreference.schoolMethod,
          ),
        );
      }
    }

    return candidates.length > 1
        ? candidates
        : const <GuidedMethodGuide>[];
  }

  static List<GuidedMethodStep> independentArithmeticStepsForTask({
    required TrainingMode mode,
    required MathFact fact,
    required MethodPreferences preferences,
    MicroCompetencyId? targetCompetency,
  }) {
    if (fact.operation == MathOperation.divide) {
      if ((mode != TrainingMode.divide && mode != TrainingMode.mixed) ||
          targetCompetency != MicroCompetencyId.divisionFacts) {
        return const <GuidedMethodStep>[];
      }
      return _divisionFact(fact)
          .steps
          .where(
            (step) =>
                step.recordsIntermediateEvidence &&
                step.evidenceCompetency == MicroCompetencyId.divisionFacts,
          )
          .take(1)
          .toList(growable: false);
    }

    if (fact.operation == MathOperation.multiply) {
      if ((mode != TrainingMode.multiply && mode != TrainingMode.mixed) ||
          targetCompetency != MicroCompetencyId.multiplicationFacts) {
        return const <GuidedMethodStep>[];
      }
      return _multiplication(fact, preferences)
          .steps
          .where(
            (step) =>
                step.recordsIntermediateEvidence &&
                step.evidenceCompetency ==
                    MicroCompetencyId.multiplicationFacts,
          )
          .take(2)
          .toList(growable: false);
    }

    if (mode != TrainingMode.practice &&
        mode != TrainingMode.minus &&
        mode != TrainingMode.mixed) {
      return const <GuidedMethodStep>[];
    }

    final target = switch (fact.operation) {
      MathOperation.plus => MicroCompetencyId.additionTenBridge,
      MathOperation.minus => MicroCompetencyId.subtractionTenBridge,
      _ => null,
    };
    if (target == null ||
        (targetCompetency != target &&
            targetCompetency != MicroCompetencyId.numberDecomposition)) {
      return const <GuidedMethodStep>[];
    }

    final GuidedMethodGuide guide;
    if (fact.operation == MathOperation.plus) {
      if (!_needsAdditionBridge(fact)) {
        return const <GuidedMethodStep>[];
      }
      guide = _additionBridge(fact);
    } else {
      if (!_needsSubtractionBridge(fact) || fact.a % 10 == 0) {
        return const <GuidedMethodStep>[];
      }
      guide = _subtractionBridge(fact, preferences);
    }

    final evidenceSteps = guide.steps
        .where((step) => step.recordsIntermediateEvidence);

    if (targetCompetency == MicroCompetencyId.numberDecomposition) {
      return evidenceSteps
          .where(
            (step) =>
                step.evidenceCompetency ==
                MicroCompetencyId.numberDecomposition,
          )
          .take(2)
          .toList(growable: false);
    }

    return evidenceSteps.take(2).toList(growable: false);
  }

  static List<GuidedMethodStep> independentWrittenStepsForTask({
    required TrainingMode mode,
    required String taskKey,
    required int expected,
    required MethodPreferences preferences,
    MicroCompetencyId? targetCompetency,
  }) {
    final arithmeticFamily = targetCompetency == null
        ? null
        : MicroCompetencyCatalog.arithmeticFamilyForCompetency(
            targetCompetency,
          );
    if (arithmeticFamily != null) {
      final fact = _directArithmeticFactFromKey(taskKey);
      if (fact == null ||
          !ArithmeticStrategy.matchesFamily(fact, arithmeticFamily)) {
        return const <GuidedMethodStep>[];
      }
      final evidenceSteps =
          forTask(
                mode: mode,
                taskKey: taskKey,
                expected: expected,
                preferences: preferences,
                targetCompetency: targetCompetency,
                fact: fact,
              ).steps
              .where((step) => step.recordsIntermediateEvidence)
              .toList(growable: false);
      final needsConcreteRegroupBoard = switch (fact.operation) {
        MathOperation.plus => ArithmeticStrategy.additionCarryPlaces(fact).isNotEmpty,
        MathOperation.minus => ArithmeticStrategy.subtractionBorrowPlaces(fact).isNotEmpty,
        _ => false,
      };
      if (needsConcreteRegroupBoard ||
          evidenceSteps.isEmpty ||
          evidenceSteps.first.evidenceKey == 'placeValueChunkOrder') {
        return const <GuidedMethodStep>[];
      }
      return evidenceSteps.take(1).toList(growable: false);
    }


    if (mode == TrainingMode.romanNumerals) {
      if (targetCompetency != MicroCompetencyId.romanNumeral ||
          !taskKey.startsWith('roman:read:')) {
        return const <GuidedMethodStep>[];
      }
      return _romanNumeralGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.rounding) {
      if (targetCompetency != MicroCompetencyId.roundingPlace ||
          !taskKey.startsWith('round:')) {
        return const <GuidedMethodStep>[];
      }
      return _roundingGuide(taskKey, expected)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.advancedMeasures) {
      if (targetCompetency == MicroCompetencyId.secondsConversion &&
          taskKey.startsWith('time:seconds:')) {
        return _minuteSecondConversion(taskKey)
            .steps
            .where((step) => step.recordsIntermediateEvidence)
            .take(1)
            .toList(growable: false);
      }
      if (targetCompetency != MicroCompetencyId.unitConversion ||
          taskKey.startsWith('time:seconds:')) {
        return const <GuidedMethodStep>[];
      }
      return _unitConversion(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.writtenAddSub &&
        targetCompetency == MicroCompetencyId.errorChecking &&
        taskKey.startsWith('process:error:')) {
      return _errorCheckingGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.estimation) {
      final validPlausibility =
          targetCompetency == MicroCompetencyId.plausibilityCheck &&
              taskKey.startsWith('process:plausibility:');
      final validEstimation =
          targetCompetency == MicroCompetencyId.estimation &&
              taskKey.startsWith('estimate:');
      if (!validPlausibility && !validEstimation) {
        return const <GuidedMethodStep>[];
      }
      final guide = validEstimation
          ? _estimationGuide(taskKey)
          : _plausibilityGuide(taskKey);
      return guide.steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.mentalStrategies) {
      final validChoice =
          targetCompetency == MicroCompetencyId.strategyChoice &&
              taskKey.startsWith('process:strategy:');
      final validMental =
          targetCompetency == MicroCompetencyId.mentalStrategy &&
              (taskKey.startsWith('mental:+:') ||
                  taskKey.startsWith('mental:-:'));
      if (!validChoice && !validMental) {
        return const <GuidedMethodStep>[];
      }
      final guide = validMental
          ? _mentalStrategyGuide(taskKey, expected)
          : _strategyChoiceGuide(taskKey);
      return guide.steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.arithmeticLaws) {
      final validLaw =
          targetCompetency == MicroCompetencyId.arithmeticLaw &&
              taskKey.startsWith('law:');
      final validReasoning =
          targetCompetency == MicroCompetencyId.reasoningJustification &&
              taskKey.startsWith('process:reasoning:');
      if (!validLaw && !validReasoning) {
        return const <GuidedMethodStep>[];
      }
      final guide = validReasoning
          ? _reasoningJustificationGuide(taskKey)
          : _arithmeticLawGuide(taskKey);
      return guide.steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.largeNumbers) {
      final validCompare =
          targetCompetency == MicroCompetencyId.largeNumberCompare &&
              taskKey.startsWith('large:compare:');
      final validDecompose =
          targetCompetency == MicroCompetencyId.placeValueDecompose &&
              taskKey.startsWith('large:decompose:');
      final validOrder =
          targetCompetency == MicroCompetencyId.largeNumberOrder &&
              taskKey.startsWith('large:order:');
      final validNumberWord =
          targetCompetency == MicroCompetencyId.numberWordReading &&
              taskKey.startsWith('large:word:');
      if (!validCompare &&
          !validDecompose &&
          !validOrder &&
          !validNumberWord) {
        return const <GuidedMethodStep>[];
      }
      return _largeNumbers(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.fractions) {
      if (targetCompetency != MicroCompetencyId.fractionEqualParts ||
          !taskKey.startsWith('fraction:parts:')) {
        return const <GuidedMethodStep>[];
      }
      return _fraction(taskKey, expected)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.timeDurations) {
      if (targetCompetency == MicroCompetencyId.calendarDate &&
          taskKey.startsWith('calendar:add:')) {
        return _calendarDateGuide(taskKey)
            .steps
            .where((step) => step.recordsIntermediateEvidence)
            .take(1)
            .toList(growable: false);
      }
      if (targetCompetency != MicroCompetencyId.timeDuration ||
          !taskKey.startsWith('duration:') ||
          taskKey.startsWith('duration:weeks:') ||
          taskKey.startsWith('duration:days:')) {
        return const <GuidedMethodStep>[];
      }
      return _timeDuration(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.combinatorics) {
      if (targetCompetency != MicroCompetencyId.combinatoricsSystematic ||
          !taskKey.startsWith('combo:')) {
        return const <GuidedMethodStep>[];
      }
      return _combinatoricsGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.probability) {
      if (targetCompetency == MicroCompetencyId.probabilityExperiment &&
          taskKey.startsWith('prob:experiment:compare:')) {
        return _probabilityExperimentGuide(taskKey)
            .steps
            .where((step) => step.recordsIntermediateEvidence)
            .take(1)
            .toList(growable: false);
      }
      if (targetCompetency != MicroCompetencyId.probabilityReasoning ||
          !taskKey.startsWith('prob:bag:')) {
        return const <GuidedMethodStep>[];
      }
      return _probabilityBagGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.dataCharts) {
      final tallyTask =
          targetCompetency == MicroCompetencyId.tallyTableReading &&
              taskKey.startsWith('data:tally:');
      final representationTask =
          targetCompetency == MicroCompetencyId.dataRepresentationChoice &&
              taskKey.startsWith('data:representation:');
      final chartTask =
          targetCompetency == MicroCompetencyId.dataReading &&
              (taskKey.startsWith('data:max:') ||
                  taskKey.startsWith('data:sum:') ||
                  taskKey.startsWith('data:diff:'));
      if (!tallyTask && !representationTask && !chartTask) {
        return const <GuidedMethodStep>[];
      }
      final guide = tallyTask
          ? _tallyTableReadingGuide(taskKey)
          : representationTask
              ? _dataRepresentationChoiceGuide(taskKey)
              : _dataReadingGuide(taskKey);
      return guide.steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.geometryBodies) {
      if (targetCompetency != MicroCompetencyId.cubeNetFoldability ||
          !taskKey.startsWith('body:cube-net:fold:') ||
          !taskKey.contains(':local:')) {
        return const <GuidedMethodStep>[];
      }
      return _cubeNetLocalFoldGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.geometryRelations) {
      if (targetCompetency == MicroCompetencyId.figureClassification &&
          taskKey.startsWith('geomrel:figure:')) {
        return _figureClassificationGuide(taskKey)
            .steps
            .where((step) => step.recordsIntermediateEvidence)
            .take(1)
            .toList(growable: false);
      }
      if (targetCompetency != MicroCompetencyId.rightAngle ||
          !taskKey.startsWith('geomrel:angle:')) {
        return const <GuidedMethodStep>[];
      }
      return _rightAngleGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.symmetry) {
      if (targetCompetency != MicroCompetencyId.symmetryAxes ||
          !taskKey.startsWith('symmetry:target:')) {
        return const <GuidedMethodStep>[];
      }
      return _symmetryAxisGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.plansAndOrientation) {
      if (targetCompetency == MicroCompetencyId.planDirections &&
          taskKey.startsWith('plan:route:')) {
        return _planRouteGuide(taskKey)
            .steps
            .where((step) => step.recordsIntermediateEvidence)
            .take(1)
            .toList(growable: false);
      }
      if (targetCompetency == MicroCompetencyId.scale &&
          taskKey.startsWith('plan:scale:')) {
        return _scaleGuide(taskKey)
            .steps
            .where((step) => step.recordsIntermediateEvidence)
            .take(1)
            .toList(growable: false);
      }
      return const <GuidedMethodStep>[];
    }

    if (mode == TrainingMode.proportionality) {
      if (targetCompetency != MicroCompetencyId.proportionalUnit ||
          !taskKey.startsWith('proportion:')) {
        return const <GuidedMethodStep>[];
      }
      return _proportionalUnit(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.volumeCubes) {
      if (targetCompetency != MicroCompetencyId.volumeCubes ||
          !taskKey.startsWith('volume:')) {
        return const <GuidedMethodStep>[];
      }
      return _volumeCubesGuide(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.perimeterArea) {
      final validPerimeter =
          targetCompetency == MicroCompetencyId.perimeter &&
              taskKey.startsWith('rect:perimeter:');
      final validArea =
          targetCompetency == MicroCompetencyId.area &&
              taskKey.startsWith('rect:area:');
      if (!validPerimeter && !validArea) {
        return const <GuidedMethodStep>[];
      }
      return _perimeterArea(taskKey)
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(1)
          .toList(growable: false);
    }

    if (mode == TrainingMode.writtenMultiply) {
      if (targetCompetency != MicroCompetencyId.writtenMultiplyProcedure ||
          !taskKey.startsWith('written:x:')) {
        return const <GuidedMethodStep>[];
      }
      final numbers = _numbers(taskKey);
      if (numbers.length < 2) return const <GuidedMethodStep>[];
      return _writtenMultiplication(
        numbers[numbers.length - 2],
        numbers.last,
        expected,
      )
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(2)
          .toList(growable: false);
    }

    if (mode == TrainingMode.writtenDivide) {
      if (targetCompetency != MicroCompetencyId.writtenDivideProcedure ||
          (!taskKey.startsWith('written:divide:') &&
              !taskKey.startsWith('written:divide-rest:'))) {
        return const <GuidedMethodStep>[];
      }
      final numbers = _numbers(taskKey);
      if (numbers.length < 2) return const <GuidedMethodStep>[];
      return _writtenDivision(
        numbers[numbers.length - 2],
        numbers.last,
      )
          .steps
          .where((step) => step.recordsIntermediateEvidence)
          .take(2)
          .toList(growable: false);
    }

    if (mode != TrainingMode.writtenAddSub ||
        (targetCompetency != MicroCompetencyId.writtenAlignment &&
            targetCompetency != MicroCompetencyId.writtenRegrouping) ||
        (!taskKey.startsWith('written:+:') &&
            !taskKey.startsWith('written:-:'))) {
      return const <GuidedMethodStep>[];
    }

    final numbers = _numbers(taskKey);
    if (numbers.length < 2) return const <GuidedMethodStep>[];
    final a = numbers[numbers.length - 2];
    final b = numbers.last;
    final guide = taskKey.contains(':+:')
        ? _writtenAddition(a, b, expected)
        : _writtenSubtraction(a, b, expected, preferences);
    final evidenceSteps =
        guide.steps.where((step) => step.recordsIntermediateEvidence).toList();

    if (targetCompetency == MicroCompetencyId.writtenAlignment) {
      return evidenceSteps
          .where(
            (step) =>
                step.evidenceCompetency == MicroCompetencyId.writtenAlignment,
          )
          .take(1)
          .toList(growable: false);
    }

    final hasRegrouping = evidenceSteps.any(
      (step) =>
          step.evidenceCompetency == MicroCompetencyId.writtenRegrouping,
    );
    if (!hasRegrouping) return const <GuidedMethodStep>[];

    return evidenceSteps
        .where(
          (step) =>
              step.evidenceCompetency == MicroCompetencyId.writtenAlignment ||
              step.evidenceCompetency == MicroCompetencyId.writtenRegrouping,
        )
        .take(2)
        .toList(growable: false);
  }

  static GuidedMethodGuide _sequenceGuide(
    String taskKey,
    int expected,
  ) {
    final parts = taskKey.split(':');
    if (!taskKey.startsWith('sequence:') || parts.length < 4) {
      return const GuidedMethodGuide(
        methodKey: 'sequence:constantStep',
        methodLabel: 'Musterregel finden',
        nudge:
            'Vergleiche immer zwei benachbarte Zahlen. Suche eine Veränderung, die jedes Mal gleich bleibt.',
        steps: [
          GuidedMethodStep(
            title: 'Nachbarzahlen vergleichen',
            instruction:
                'Prüfe, ob die Zahlen immer um denselben Betrag größer oder kleiner werden.',
          ),
          GuidedMethodStep(
            title: 'Regel anwenden',
            instruction:
                'Wende die gefundene Regel erst danach auf die letzte sichtbare Zahl an.',
          ),
        ],
      );
    }

    final direction = parts[1];
    final start = int.tryParse(parts[2]);
    final step = int.tryParse(parts[3]);
    if (start == null || step == null || step <= 0) {
      return const GuidedMethodGuide(
        methodKey: 'sequence:constantStep',
        methodLabel: 'Musterregel finden',
        nudge:
            'Vergleiche immer zwei benachbarte Zahlen. Suche eine Veränderung, die jedes Mal gleich bleibt.',
        steps: [
          GuidedMethodStep(
            title: 'Nachbarzahlen vergleichen',
            instruction:
                'Prüfe, ob die Zahlen immer um denselben Betrag größer oder kleiner werden.',
          ),
          GuidedMethodStep(
            title: 'Regel anwenden',
            instruction:
                'Wende die gefundene Regel erst danach auf die letzte sichtbare Zahl an.',
          ),
        ],
      );
    }

    final backwards = direction == '-';
    final alternative = [1, 2, 5, 10]
        .firstWhere((value) => value != step, orElse: () => step + 1);
    final choices = <String>[
      'immer +$step',
      'immer −$step',
      'immer +$alternative',
      'immer −$alternative',
    ];
    final correct = backwards ? 'immer −$step' : 'immer +$step';
    final second = backwards ? start - step : start + step;
    final third = backwards ? start - step * 2 : start + step * 2;

    return GuidedMethodGuide(
      methodKey: 'sequence:constantStep',
      methodLabel: 'Musterregel finden',
      nudge:
          'Vergleiche $start mit $second und danach $second mit $third. Dieselbe Veränderung muss beide Male passen.',
      steps: [
        GuidedMethodStep(
          title: 'Schrittweite erkennen',
          instruction:
              'Vergleiche die sichtbaren Nachbarzahlen. Entscheide gleichzeitig, ob die Folge wächst oder fällt.',
          question: 'Welche Regel beschreibt die Schrittweite der Folge?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'sequenceStepSize',
          evidenceCompetency: MicroCompetencyId.numberPatterns,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Regel benennen',
          instruction: backwards
              ? 'Die Folge wird jedes Mal um $step kleiner: $correct.'
              : 'Die Folge wird jedes Mal um $step größer: $correct.',
        ),
        GuidedMethodStep(
          title: 'Regel fortsetzen',
          instruction: backwards
              ? '$third − $step = $expected.'
              : '$third + $step = $expected.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _clockReadingGuide(String taskKey) {
    final parts = taskKey.split(':');
    if (!taskKey.startsWith('clock:') || parts.length < 3) {
      return const GuidedMethodGuide(
        methodKey: 'clock:readHands',
        methodLabel: 'Uhrzeiger lesen',
        nudge:
            'Lies zuerst den langen Minutenzeiger und danach den kurzen Stundenzeiger.',
        steps: [
          GuidedMethodStep(
            title: 'Langen Zeiger lesen',
            instruction:
                'Der lange Zeiger zeigt die Minuten. Lies ihn zuerst getrennt ab.',
          ),
          GuidedMethodStep(
            title: 'Kurzen Zeiger lesen',
            instruction:
                'Der kurze Zeiger zeigt die Stunde. Lies ihn erst nach den Minuten.',
          ),
        ],
      );
    }

    final hour = int.tryParse(parts[1]);
    final minute = int.tryParse(parts[2]);
    if (hour == null || minute == null) {
      return const GuidedMethodGuide(
        methodKey: 'clock:readHands',
        methodLabel: 'Uhrzeiger lesen',
        nudge:
            'Lies zuerst den langen Minutenzeiger und danach den kurzen Stundenzeiger.',
        steps: [
          GuidedMethodStep(
            title: 'Langen Zeiger lesen',
            instruction:
                'Der lange Zeiger zeigt die Minuten. Lies ihn zuerst getrennt ab.',
          ),
          GuidedMethodStep(
            title: 'Kurzen Zeiger lesen',
            instruction:
                'Der kurze Zeiger zeigt die Stunde. Lies ihn erst nach den Minuten.',
          ),
        ],
      );
    }

    final minuteChoices = (minute == 0 || minute == 30)
        ? const ['0 Minuten', '30 Minuten']
        : const ['0 Minuten', '15 Minuten', '30 Minuten', '45 Minuten'];

    return GuidedMethodGuide(
      methodKey: 'clock:readHands',
      methodLabel: 'Uhrzeiger lesen',
      nudge:
          'Lies die beiden Zeiger getrennt: zuerst den langen Minutenzeiger, dann den kurzen Stundenzeiger.',
      steps: [
        GuidedMethodStep(
          title: 'Minutenzeiger lesen',
          instruction:
              'Schau nur auf den langen Zeiger. Die Stunde ist für diesen Schritt noch nicht wichtig.',
          question: 'Wie viele Minuten zeigt der lange Zeiger?',
          choices: minuteChoices,
          correctChoice: minuteChoices.indexOf('$minute Minuten'),
          evidenceKey: 'minuteHandMinutes',
          evidenceCompetency: MicroCompetencyId.clockReading,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Stundenzeiger lesen',
          instruction: minute == 30
              ? 'Der kurze Zeiger steht bei einer halben Stunde schon zwischen zwei Zahlen. Die begonnene Stunde ist $hour.'
              : 'Lies jetzt den kurzen Zeiger als Stunde $hour.',
        ),
        GuidedMethodStep(
          title: 'Uhrzeit zusammensetzen',
          instruction:
              'Verbinde Stunde und Minuten zu $hour:${minute.toString().padLeft(2, '0')} Uhr.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _roundingGuide(
    String taskKey,
    int expected,
  ) {
    final parts = taskKey.split(':');
    if (!taskKey.startsWith('round:') || parts.length < 3) {
      return const GuidedMethodGuide(
        methodKey: 'rounding:place',
        methodLabel: 'Runden',
        nudge:
            'Markiere die Rundungsstelle. Die Ziffer direkt rechts daneben entscheidet.',
        steps: [
          GuidedMethodStep(
            title: 'Rundungsstelle finden',
            instruction: 'Bestimme zuerst, auf welche Stelle gerundet wird.',
          ),
          GuidedMethodStep(
            title: 'Entscheidende Ziffer ansehen',
            instruction:
                'Schau genau eine Stelle nach rechts: 0–4 abrunden, 5–9 aufrunden.',
          ),
        ],
      );
    }

    final number = int.tryParse(parts[1]);
    final place = int.tryParse(parts[2]);
    if (number == null || place == null || place < 10) {
      return const GuidedMethodGuide(
        methodKey: 'rounding:place',
        methodLabel: 'Runden',
        nudge:
            'Markiere die Rundungsstelle. Die Ziffer direkt rechts daneben entscheidet.',
        steps: [
          GuidedMethodStep(
            title: 'Rundungsstelle finden',
            instruction: 'Bestimme zuerst, auf welche Stelle gerundet wird.',
          ),
          GuidedMethodStep(
            title: 'Entscheidende Ziffer ansehen',
            instruction:
                'Schau genau eine Stelle nach rechts: 0–4 abrunden, 5–9 aufrunden.',
          ),
        ],
      );
    }

    final decisionPlace = place ~/ 10;
    final decisionDigit = (number ~/ decisionPlace) % 10;
    final choices = _numberChoices(decisionDigit, maxValue: 9);
    final placeLabel = _largePlaceLabel(place);
    final decisionLabel = _largePlaceLabel(decisionPlace);

    return GuidedMethodGuide(
      methodKey: 'rounding:place',
      methodLabel: 'Runden',
      nudge:
          'Du rundest auf die $placeLabel. Entscheidend ist genau die Stelle rechts daneben.',
      steps: [
        GuidedMethodStep(
          title: 'Entscheidende Ziffer finden',
          instruction:
              'Suche zuerst die $placeLabel und gehe dann genau eine Stelle nach rechts zur $decisionLabel.',
          question: 'Welche Ziffer entscheidet bei $number über das Runden?',
          choices: choices,
          correctChoice: choices.indexOf('$decisionDigit'),
          evidenceKey: 'roundingDecisionDigit',
          evidenceCompetency: MicroCompetencyId.roundingPlace,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Rundungsrichtung bestimmen',
          instruction: 'Vergleiche deine Entscheidungsziffer mit 5: 0–4 abrunden, 5–9 aufrunden.',
        ),
        GuidedMethodStep(
          title: 'Gerundete Zahl bilden',
          instruction: 'Wähle jetzt den passenden glatten Nachbarwert auf der Zahlengeraden selbst.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _representationGuide(String taskKey) {
    final parts = taskKey.split(':');
    final representationIndex = parts.indexOf('representation');
    final kind = representationIndex >= 0 &&
            representationIndex + 1 < parts.length
        ? parts[representationIndex + 1]
        : '';

    if (kind == 'place' || kind == 'decompose') {
      final valueIndex = representationIndex + 2;
      final number = valueIndex >= 0 && valueIndex < parts.length
          ? int.tryParse(parts[valueIndex])
          : null;
      final ones = number == null ? null : number % 10;
      final onesChoices = ones == null
          ? const <String>[]
          : _numberChoices(ones, maxValue: 9);
      return GuidedMethodGuide(
        methodKey: 'representation:placeValue',
        methodLabel: 'Stellenwerte lesen',
        nudge:
            'Lies jede Stelle einzeln: Einer, Zehner, Hunderter und weiter nach links.',
        steps: [
          GuidedMethodStep(
            title: 'Stellen benennen',
            instruction:
                'Ordne jede sichtbare Ziffer zuerst ihrer Stelle zu. Eine 0 hält eine Stelle frei und darf nicht übersprungen werden.',
            question: ones == null ? null : 'Welche Ziffer steht bei den Einern?',
            choices: onesChoices,
            correctChoice: ones == null ? null : onesChoices.indexOf('$ones'),
            evidenceKey: ones == null ? null : 'onesDigit',
            evidenceCompetency:
                ones == null ? null : MicroCompetencyId.placeValueDigits,
          ),
          GuidedMethodStep(
            title: 'Wert zusammensetzen',
            instruction: number == null
                ? 'Setze die Stellenwerte anschließend wieder zu einer Zahl oder Zerlegung zusammen.'
                : 'Setze danach alle Stellenwerte wieder zur Zahl $number zusammen.',
          ),
          const GuidedMethodStep(
            title: 'Darstellungen vergleichen',
            instruction:
                'Kontrolliere, ob Zahl, Stellenwerttafel und Zerlegung exakt dieselben Stellenwerte enthalten.',
          ),
        ],
      );
    }

    final groupsIndex = representationIndex + 2;
    final eachIndex = representationIndex + 3;
    final groups = groupsIndex >= 0 && groupsIndex < parts.length
        ? int.tryParse(parts[groupsIndex])
        : null;
    final each = eachIndex >= 0 && eachIndex < parts.length
        ? int.tryParse(parts[eachIndex])
        : null;
    final groupChoices = groups == null
        ? const <String>[]
        : _numberChoices(groups, maxValue: max(6, groups + 2));
    final eachChoices = each == null
        ? const <String>[]
        : _numberChoices(each, maxValue: max(6, each + 2));
    return GuidedMethodGuide(
      methodKey: 'representation:equalGroups',
      methodLabel: 'Gleiche Gruppen lesen',
      nudge:
          'Zähle zuerst die Gruppen und danach, wie viele Punkte in jeder Gruppe liegen.',
      steps: [
        GuidedMethodStep(
          title: 'Gruppen zählen',
          instruction: 'Bestimme zuerst nur die Anzahl der gleich großen Gruppen.',
          question: groups == null ? null : 'Wie viele Gruppen siehst du?',
          choices: groupChoices,
          correctChoice:
              groups == null ? null : groupChoices.indexOf('$groups'),
          evidenceKey: groups == null ? null : 'groupCount',
          evidenceCompetency:
              groups == null ? null : MicroCompetencyId.multiplicationGroups,
        ),
        GuidedMethodStep(
          title: 'Inhalt jeder Gruppe',
          instruction: 'Schau jetzt nur auf eine Gruppe und zähle ihren Inhalt.',
          question: each == null ? null : 'Wie viele Punkte sind in jeder Gruppe?',
          choices: eachChoices,
          correctChoice: each == null ? null : eachChoices.indexOf('$each'),
          evidenceKey: each == null ? null : 'itemsPerGroup',
          evidenceCompetency:
              each == null ? null : MicroCompetencyId.multiplicationGroups,
        ),
        GuidedMethodStep(
          title: 'In Symbolsprache übersetzen',
          instruction: groups == null || each == null
              ? 'Schreibe: Anzahl der Gruppen × Anzahl je Gruppe.'
              : '$groups Gruppen mit je $each Punkten entsprechen $groups × $each.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _placeValueAddition(MathFact fact) {
    final chunks = ArithmeticStrategy.placeValueChunks(fact.b);
    final decomposition = chunks.join(' + ');
    final familyCompetency =
        MicroCompetencyCatalog.competencyForArithmeticFamily(
          ArithmeticStrategy.familyFor(fact),
        );
    if (chunks.length == 1) {
      final chunk = chunks.single;
      final choices = _numberChoices(chunk, maxValue: max(chunk * 2, 100));
      return GuidedMethodGuide(
        methodKey: 'addition:placeValueChunks',
        methodLabel: 'Stellenweise addieren',
        nudge:
            'Erkenne zuerst den Stellenwertblock $chunk. Das Endergebnis rechnest du danach selbst.',
        steps: [
          GuidedMethodStep(
            title: '${ArithmeticStrategy.placeLabel(chunk)} erkennen',
            instruction:
                'Konzentriere dich zuerst nur darauf, welcher Stellenwertblock zu ${fact.a} addiert wird.',
            question: 'Welchen Stellenwertblock rechnest du?',
            choices: choices,
            correctChoice: choices.indexOf('$chunk'),
            evidenceKey: 'placeValueChunkOrder',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.25,
          ),
          GuidedMethodStep(
            title: 'Block verrechnen',
            instruction: 'Rechne ${fact.a} + $chunk jetzt selbst zu Ende.',
            question: 'Wo landest du?',
            choices: _numberChoices(
              fact.result,
              maxValue: max(fact.result + 100, 100),
            ),
            correctChoice: _numberChoices(
              fact.result,
              maxValue: max(fact.result + 100, 100),
            ).indexOf('${fact.result}'),
            evidenceKey: 'finalPlaceValueAddition',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.25,
          ),
        ],
      );
    }

    final steps = <GuidedMethodStep>[];
    var current = fact.a;
    for (var index = 0; index < chunks.length; index++) {
      final chunk = chunks[index];
      final next = current + chunk;
      final choices = _numberChoices(
        next,
        maxValue: max(fact.result + 100, next + 10),
      );
      final last = index == chunks.length - 1;
      steps.add(
        GuidedMethodStep(
          title: '${ArithmeticStrategy.placeLabel(chunk)} addieren',
          instruction: index>0&&(DirectRegroupGiven.fromTaskKey(fact.key)!=null||MentalChunksGiven.fromDirectTaskKey(fact.key)!=null)
              ? 'Addiere $chunk zu deinem letzten Zwischenwert.'
              : 'Rechne $current + $chunk.',
          question: 'Wo landest du nach diesem Teil?',
          choices: choices,
          correctChoice: choices.indexOf('$next'),
          evidenceKey: index == 0
              ? 'firstPlaceValueAddition'
              : last
              ? 'finalPlaceValueAddition'
              : 'nextPlaceValueAddition',
          evidenceCompetency: familyCompetency,
          evidenceWeight: index == 0 ? 0.40 : 0.22,
        ),
      );
      current = next;
    }
    return GuidedMethodGuide(
      methodKey: 'addition:placeValueChunks',
      methodLabel: 'Stellenweise addieren',
      nudge:
          'Zerlege ${fact.b} nach Stellenwerten: $decomposition. Rechne die Teile vom größten zum kleinsten.',
      steps: steps,
    );
  }

  static GuidedMethodGuide _placeValueSubtraction(MathFact fact) {
    final chunks = ArithmeticStrategy.placeValueChunks(fact.b);
    final decomposition = chunks.join(' + ');
    final familyCompetency =
        MicroCompetencyCatalog.competencyForArithmeticFamily(
          ArithmeticStrategy.familyFor(fact),
        );
    if (chunks.length == 1) {
      final chunk = chunks.single;
      final choices = _numberChoices(chunk, maxValue: max(chunk * 2, 100));
      return GuidedMethodGuide(
        methodKey: 'subtraction:placeValueChunks',
        methodLabel: 'Stellenweise subtrahieren',
        nudge:
            'Erkenne zuerst den Stellenwertblock $chunk. Das Endergebnis rechnest du danach selbst.',
        steps: [
          GuidedMethodStep(
            title: '${ArithmeticStrategy.placeLabel(chunk)} erkennen',
            instruction:
                'Konzentriere dich zuerst nur darauf, welcher Stellenwertblock von ${fact.a} abgezogen wird.',
            question: 'Welchen Stellenwertblock rechnest du?',
            choices: choices,
            correctChoice: choices.indexOf('$chunk'),
            evidenceKey: 'placeValueChunkOrder',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.25,
          ),
          GuidedMethodStep(
            title: 'Block verrechnen',
            instruction: 'Rechne ${fact.a} − $chunk jetzt selbst zu Ende.',
            question: 'Wo landest du?',
            choices: _numberChoices(
              fact.result,
              maxValue: max(fact.a, fact.result + 10),
            ),
            correctChoice: _numberChoices(
              fact.result,
              maxValue: max(fact.a, fact.result + 10),
            ).indexOf('${fact.result}'),
            evidenceKey: 'finalPlaceValueSubtraction',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.25,
          ),
        ],
      );
    }

    final steps = <GuidedMethodStep>[];
    var current = fact.a;
    for (var index = 0; index < chunks.length; index++) {
      final chunk = chunks[index];
      final next = current - chunk;
      final choices = _numberChoices(next, maxValue: max(fact.a, next + 10));
      final last = index == chunks.length - 1;
      steps.add(
        GuidedMethodStep(
          title: '${ArithmeticStrategy.placeLabel(chunk)} abziehen',
          instruction: index>0&&DirectRegroupGiven.fromTaskKey(fact.key)!=null
              ? 'Ziehe $chunk von deinem letzten Zwischenwert ab.'
              : 'Rechne $current − $chunk.',
          question: 'Wo landest du nach diesem Teil?',
          choices: choices,
          correctChoice: choices.indexOf('$next'),
          evidenceKey: index == 0
              ? 'firstPlaceValueSubtraction'
              : last
              ? 'finalPlaceValueSubtraction'
              : 'nextPlaceValueSubtraction',
          evidenceCompetency: familyCompetency,
          evidenceWeight: index == 0 ? 0.40 : 0.22,
        ),
      );
      current = next;
    }
    final borrows = ArithmeticStrategy.subtractionBorrowPlaces(fact);
    final borrowHint = borrows.isEmpty
        ? ''
        : ' Achte dabei auf ${borrows.length == 1 ? 'eine Stellenwertgrenze' : 'die Stellenwertgrenzen'}.';
    return GuidedMethodGuide(
      methodKey: 'subtraction:placeValueChunks',
      methodLabel: 'Stellenweise subtrahieren',
      nudge:
          'Zerlege ${fact.b} nach Stellenwerten: $decomposition. Ziehe die Teile nacheinander ab.$borrowHint',
      steps: steps,
    );
  }

  static int _withoutTrailingZeros(int value) {
    var reduced = value;
    while (reduced >= 10 && reduced % 10 == 0) {
      reduced ~/= 10;
    }
    return reduced;
  }

  static GuidedMethodGuide _placeValueMultiplication(MathFact fact) {
    final parts = ArithmeticStrategy.multiplicationParts(fact);
    final chunks = ArithmeticStrategy.multiplicationOperandChunks(fact);
    final partials = ArithmeticStrategy.multiplicationPartialProducts(fact);
    final decomposition = chunks.join(' + ');
    final familyCompetency =
        MicroCompetencyCatalog.competencyForArithmeticFamily(
          ArithmeticStrategy.familyFor(fact),
        );
    if (chunks.length == 1) {
      final base = _withoutTrailingZeros(chunks.single);
      final baseProduct = base * parts.$2;
      final choices = _numberChoices(
        baseProduct,
        maxValue: max(20, baseProduct + 10),
      );
      return GuidedMethodGuide(
        methodKey: 'multiplication:placeValueChunks',
        methodLabel: 'Stellenwert verschieben',
        nudge:
            'Nutze zuerst die kleine Grundaufgabe $base × ${parts.$2}. Übertrage danach den Stellenwert.',
        steps: [
          GuidedMethodStep(
            title: 'Grundaufgabe rechnen',
            instruction:
                'Löse zuerst nur $base × ${parts.$2}. Die Nullen bzw. Stellenwerte kommen danach zurück.',
            question: 'Wie lautet die Grundaufgabe?',
            choices: choices,
            correctChoice: choices.indexOf('$baseProduct'),
            evidenceKey: 'placeValueMultiplicationBaseFact',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.40,
          ),
          GuidedMethodStep(
            title: 'Stellenwert übertragen',
            instruction:
                'Übertrage jetzt den Stellenwert von ${chunks.single} auf das Ergebnis, ohne die Grundaufgabe neu zu rechnen.',
            question: 'Welches Produkt entsteht?',
            choices: _numberChoices(
              fact.result,
              maxValue: max(fact.result + 100, 100),
            ),
            correctChoice: _numberChoices(
              fact.result,
              maxValue: max(fact.result + 100, 100),
            ).indexOf('${fact.result}'),
            evidenceKey: 'placeValueMultiplicationResult',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.25,
          ),
        ],
      );
    }

    final steps = <GuidedMethodStep>[];
    for (var index = 0; index < chunks.length; index++) {
      final chunk = chunks[index];
      final partial = partials[index];
      final choices = _numberChoices(
        partial,
        maxValue: max(fact.result + 100, partial + 10),
      );
      steps.add(
        GuidedMethodStep(
          title: '${ArithmeticStrategy.placeLabel(chunk)} malnehmen',
          instruction: 'Rechne $chunk × ${parts.$2}.',
          question: 'Wie groß ist dieses Teilprodukt?',
          choices: choices,
          correctChoice: choices.indexOf('$partial'),
          evidenceKey: index == 0
              ? 'firstPlaceValueProduct'
              : 'nextPlaceValueProduct',
          evidenceCompetency: familyCompetency,
          evidenceWeight: index == 0 ? 0.40 : 0.22,
        ),
      );
    }
    final choices = _numberChoices(
      fact.result,
      maxValue: max(fact.result + 100, 100),
    );
    steps.add(
      GuidedMethodStep(
        title: 'Teilprodukte zusammenfügen',
        instruction: 'Füge deine selbst berechneten Teilprodukte vollständig zusammen.',
        question: 'Wie lautet das Produkt insgesamt?',
        choices: choices,
        correctChoice: choices.indexOf('${fact.result}'),
        evidenceKey: 'combinePlaceValueProducts',
        evidenceCompetency: familyCompetency,
        evidenceWeight: 0.25,
      ),
    );
    return GuidedMethodGuide(
      methodKey: 'multiplication:placeValueChunks',
      methodLabel: 'Mit Teilprodukten rechnen',
      nudge:
          'Zerlege ${parts.$1} nach Stellenwerten: $decomposition. Multipliziere jeden Teil mit ${parts.$2}.',
      steps: steps,
    );
  }

  static GuidedMethodGuide _placeValueDivision(MathFact fact) {
    final quotientChunks = ArithmeticStrategy.divisionQuotientChunks(fact);
    final dividendChunks = ArithmeticStrategy.divisionDividendChunks(fact);
    final familyCompetency =
        MicroCompetencyCatalog.competencyForArithmeticFamily(
          ArithmeticStrategy.familyFor(fact),
        );
    if (quotientChunks.length == 1) {
      var baseDividend = dividendChunks.single;
      while (baseDividend >= 10 &&
          baseDividend % 10 == 0 &&
          (baseDividend ~/ 10) % fact.b == 0) {
        baseDividend ~/= 10;
      }
      final baseQuotient = baseDividend ~/ fact.b;
      final choices = _numberChoices(
        baseQuotient,
        maxValue: max(20, baseQuotient + 10),
      );
      return GuidedMethodGuide(
        methodKey: 'division:placeValueChunks',
        methodLabel: 'Stellenwert verschieben',
        nudge:
            'Nutze zuerst die kleine Grundaufgabe $baseDividend ÷ ${fact.b}. Übertrage danach den Stellenwert.',
        steps: [
          GuidedMethodStep(
            title: 'Grundaufgabe rechnen',
            instruction:
                'Löse zuerst nur $baseDividend ÷ ${fact.b}. Die Stellenwerte kommen danach zurück.',
            question: 'Wie lautet die Grundaufgabe?',
            choices: choices,
            correctChoice: choices.indexOf('$baseQuotient'),
            evidenceKey: 'placeValueDivisionBaseFact',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.40,
          ),
          GuidedMethodStep(
            title: 'Stellenwert übertragen',
            instruction:
                'Übertrage jetzt den Stellenwert auf den Quotienten, ohne die Grundaufgabe neu zu rechnen.',
            question: 'Welcher Quotient entsteht?',
            choices: _numberChoices(
              fact.result,
              maxValue: max(fact.result + 20, 20),
            ),
            correctChoice: _numberChoices(
              fact.result,
              maxValue: max(fact.result + 20, 20),
            ).indexOf('${fact.result}'),
            evidenceKey: 'placeValueDivisionResult',
            evidenceCompetency: familyCompetency,
            evidenceWeight: 0.25,
          ),
        ],
      );
    }

    final steps = <GuidedMethodStep>[];
    for (var index = 0; index < quotientChunks.length; index++) {
      final quotientChunk = quotientChunks[index];
      final dividendChunk = dividendChunks[index];
      final choices = _numberChoices(
        quotientChunk,
        maxValue: max(fact.result + 20, quotientChunk + 10),
      );
      steps.add(
        GuidedMethodStep(
          title: '${ArithmeticStrategy.placeLabel(quotientChunk)} teilen',
          instruction: 'Teile $dividendChunk ÷ ${fact.b}.',
          question: 'Welcher Teilquotient entsteht?',
          choices: choices,
          correctChoice: choices.indexOf('$quotientChunk'),
          evidenceKey: index == 0
              ? 'firstPlaceValueQuotient'
              : 'nextPlaceValueQuotient',
          evidenceCompetency: familyCompetency,
          evidenceWeight: index == 0 ? 0.40 : 0.22,
        ),
      );
    }
    final choices = _numberChoices(
      fact.result,
      maxValue: max(fact.result + 20, 20),
    );
    steps.add(
      GuidedMethodStep(
        title: 'Teilquotienten zusammenfügen',
        instruction: 'Füge deine selbst berechneten Teilquotienten vollständig zusammen.',
        question: 'Wie lautet der Quotient insgesamt?',
        choices: choices,
        correctChoice: choices.indexOf('${fact.result}'),
        evidenceKey: 'combinePlaceValueQuotients',
        evidenceCompetency: familyCompetency,
        evidenceWeight: 0.25,
      ),
    );
    return GuidedMethodGuide(
      methodKey: 'division:placeValueChunks',
      methodLabel: 'Mit Teilquotienten rechnen',
      nudge:
          'Zerlege ${fact.a} in gut teilbare Blöcke: ${dividendChunks.join(' + ')}. Teile jeden Block durch ${fact.b}.',
      steps: steps,
    );
  }

  static GuidedMethodGuide _additionWithoutBridge(MathFact fact) {
    final a = fact.a;
    final b = fact.b;
    return GuidedMethodGuide(
      methodKey: 'addition:direct',
      methodLabel: 'Direkt weiterzählen',
      nudge:
          'Bei $a + $b musst du keinen Zehner überschreiten. Starte bei $a und gehe $b weiter.',
      steps: [
        GuidedMethodStep(
          title: 'Startzahl festhalten',
          instruction: 'Beginne bei $a. Die $a bleiben vollständig erhalten.',
        ),
        GuidedMethodStep(
          title: 'Direkt addieren',
          instruction:
              'Gehe jetzt genau $b weiter. Bestimme den Zielwert selbst.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _additionToFullTen(MathFact fact) {
    final a = fact.a;
    final b = fact.b;
    final result = a + b;
    final choices = _numberChoices(b, maxValue: max(10, b));

    return GuidedMethodGuide(
      methodKey: 'addition:toFullTen',
      methodLabel: 'Zum vollen Zehner',
      nudge: DirectHundredGiven.fromTaskKey(fact.key)!=null?'Ergänze $a um $b. Bestimme den vollen Zehner selbst.':'$a + $b landet genau auf dem vollen Zehner $result.',
      steps: [
        GuidedMethodStep(
          title: 'Bis zum vollen Zehner',
          instruction: DirectHundredGiven.fromTaskKey(fact.key)!=null?'Beginne bei $a und ergänze die zweite Zahl.':'Von $a fehlt genau $b bis $result.',
          question: DirectHundredGiven.fromTaskKey(fact.key)!=null?'Wie viel wird zu $a addiert?':'Wie viel fehlt von $a bis $result?',
          choices: choices,
          correctChoice: choices.indexOf('$b'),
        ),
        GuidedMethodStep(
          title: 'Ergebnis prüfen',
          instruction: DirectHundredGiven.fromTaskKey(fact.key)!=null?'Bestimme den erreichten Zehner selbst.':'$a + $b = $result. Ein weiterer Rechenschritt ist nicht nötig.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _additionBridge(MathFact fact) {
    final a = fact.a;
    final b = fact.b;
    final result = a + b;
    final toTen = 10 - (a % 10);
    final bridge = a + toTen;
    final rest = b - toTen;
    final bridgeChoices = _numberChoices(
      toTen,
      maxValue: max(10, b),
    );
    final restChoices = _numberChoices(
      rest,
      maxValue: max(10, b),
    );
    final resultChoices = _numberChoices(
      result,
      maxValue: max(20, result),
    );

    return GuidedMethodGuide(
      methodKey: 'addition:bridgeToTen',
      methodLabel: 'Erst zum Zehner',
      nudge: 'Ergänze $a zuerst bis zum nächsten vollen Zehner.',
      steps: [
        GuidedMethodStep(
          title: 'Bis zum Zehner',
          instruction: 'Suche zuerst den nächsten vollen Zehner über $a.',
          question: 'Wie viel fehlt von $a bis $bridge?',
          choices: bridgeChoices,
          correctChoice: bridgeChoices.indexOf('$toTen'),
          evidenceKey: 'bridgeAmount',
          evidenceCompetency: MicroCompetencyId.additionTenBridge,
        ),
        GuidedMethodStep(
          title: 'Rest bestimmen',
          instruction: TenBridgeGiven.fromTaskKey(fact.key)!=null
              ? 'Nutze deinen ersten Sprung. Bestimme den noch offenen Teil von $b.'
              : 'Von den $b wurden schon $toTen zum Auffüllen genutzt.',
          question: 'Wie viel von $b bleibt danach übrig?',
          choices: restChoices,
          correctChoice: restChoices.indexOf('$rest'),
          evidenceKey: rest > 0 ? 'remainingAddend' : null,
          evidenceCompetency:
              rest > 0 ? MicroCompetencyId.numberDecomposition : null,
        ),
        GuidedMethodStep(
          title: 'Weiterrechnen',
          instruction: TenBridgeGiven.fromTaskKey(fact.key)!=null
              ? 'Rechne vom Zehner mit deinem noch offenen Teil weiter.'
              : '$bridge + $rest = $result.',
          question: 'Wie lautet das Ergebnis?',
          choices: resultChoices,
          correctChoice: resultChoices.indexOf('$result'),
        ),
      ],
    );
  }

  static GuidedMethodGuide _subtractionBridge(
    MathFact fact,
    MethodPreferences preferences,
  ) {
    final a = fact.a;
    final b = fact.b;
    final result = a - b;
    final toTen = a % 10;
    final bridge = a - toTen;
    final rest = b - toTen;

    final strategy = preferences.effectiveSubtraction(taskKey: fact.key);
    if (strategy == SubtractionStrategy.bridgeToTen && toTen == 0) {
      return _subtractionFromFullTen(fact);
    }

    switch (strategy) {
      case SubtractionStrategy.bridgeToTen:
        final choices1 = _numberChoices(toTen, maxValue: max(10, b));
        final choices2 = _numberChoices(rest, maxValue: max(10, b));
        final choices3 = _numberChoices(result, maxValue: max(20, a));
        return GuidedMethodGuide(
          methodKey: 'subtraction:${strategy.name}',
          methodLabel: strategy.label,
          nudge:
              'Gehe von $a zuerst bis zum vorherigen vollen Zehner $bridge.',
          steps: [
            GuidedMethodStep(
              title: 'Bis zum Zehner',
              instruction:
                  'Von $a gehst du zuerst bis $bridge. So wird der Zehner zum Zwischenstopp.',
              question: 'Wie viel musst du zuerst wegnehmen?',
              choices: choices1,
              correctChoice: choices1.indexOf('$toTen'),
              evidenceKey: 'bridgeAmount',
              evidenceCompetency: MicroCompetencyId.subtractionTenBridge,
            ),
            GuidedMethodStep(
              title: 'Rest bestimmen',
              instruction: TenBridgeGiven.fromTaskKey(fact.key)!=null
                  ? 'Nutze deinen ersten Sprung. Bestimme den noch offenen Teil von $b.'
                  : 'Von den $b wurden schon $toTen weggenommen.',
              question: 'Wie viel musst du noch wegnehmen?',
              choices: choices2,
              correctChoice: choices2.indexOf('$rest'),
              evidenceKey: 'remainingSubtrahend',
              evidenceCompetency: MicroCompetencyId.numberDecomposition,
            ),
            GuidedMethodStep(
              title: 'Weiterrechnen',
              instruction: TenBridgeGiven.fromTaskKey(fact.key)!=null
                  ? 'Ziehe deinen noch offenen Teil vom Zehner ab.'
                  : '$bridge − $rest = $result.',
              question: 'Wie lautet das Ergebnis?',
              choices: choices3,
              correctChoice: choices3.indexOf('$result'),
            ),
          ],
        );

      case SubtractionStrategy.takeAway:
        return _takeAwaySubtraction(fact);

      case SubtractionStrategy.complement:
        return _complementSubtraction(
          fact,
          recordBridgeEvidence: true,
        );
    }
  }

  static GuidedMethodGuide _subtractionFromFullTen(MathFact fact) {
    final a = fact.a;
    final b = fact.b;
    final result = a - b;
    final resultChoices = _numberChoices(result, maxValue: max(20, a));

    return GuidedMethodGuide(
      methodKey: 'subtraction:fromFullTen',
      methodLabel: 'Direkt vom Zehner',
      nudge:
          '$a ist schon ein voller Zehner. Du kannst $b direkt von $a wegnehmen.',
      steps: [
        GuidedMethodStep(
          title: 'Voller Zehner ist schon da',
          instruction:
              'Du startest bereits bei $a. Ein zusätzlicher Null-Schritt bis zum Zehner ist nicht nötig.',
        ),
        GuidedMethodStep(
          title: 'Direkt abziehen',
          instruction: DirectHundredGiven.fromTaskKey(fact.key)!=null?'Rechne $a − $b selbst.':'$a − $b = $result.',
          question: 'Wie lautet das Ergebnis?',
          choices: resultChoices,
          correctChoice: resultChoices.indexOf('$result'),
        ),
      ],
    );
  }

  static GuidedMethodGuide _takeAwaySubtraction(MathFact fact) {
    var current = fact.a;
    var remaining = fact.b;
    final parts = <int>[];

    final wholeTens = (remaining ~/ 10) * 10;
    if (wholeTens > 0) {
      parts.add(wholeTens);
      current -= wholeTens;
      remaining -= wholeTens;
    }

    if (remaining > 0) {
      final toPreviousTen = current % 10;
      if (toPreviousTen > 0 && remaining > toPreviousTen) {
        parts.add(toPreviousTen);
        current -= toPreviousTen;
        remaining -= toPreviousTen;
      }
      if (remaining > 0) parts.add(remaining);
    }

    if (parts.isEmpty) parts.add(fact.b);
    final decomposition = parts.join(' + ');
    final steps = <GuidedMethodStep>[];
    current = fact.a;
    for (var index = 0; index < parts.length; index++) {
      final part = parts[index];
      final before = current;
      final after = before - part;
      final choices = _numberChoices(after, maxValue: max(20, fact.a));
      final title = part >= 10 && part % 10 == 0
          ? 'Zehner wegnehmen'
          : after % 10 == 0 && index + 1 < parts.length
              ? 'Bis zum vollen Zehner'
              : index + 1 == parts.length
                  ? 'Rest wegnehmen'
                  : 'Nächsten Teil wegnehmen';
      steps.add(
        GuidedMethodStep(
          title: title,
          instruction: TenBridgeGiven.fromTaskKey(fact.key)!=null
              ? (index==0?(wholeTens>0?'Rechne ${fact.a} − $wholeTens.':'Rechne von ${fact.a} zuerst bis zum Zehner.'):
                  after%10==0&&index+1<parts.length?'Gehe von deinem Zwischenwert zuerst bis zum Zehner.':'Ziehe deinen noch offenen Teil vom Zwischenwert ab.')
              : DirectHundredGiven.fromTaskKey(fact.key)!=null&&index>0?'Ziehe den nächsten Teil von deinem Zwischenwert ab.':'Rechne jetzt $before − $part.',
          question: 'Wo landest du?',
          choices: choices,
          correctChoice: choices.indexOf('$after'),
          evidenceKey:
              index == 0 && parts.length > 1 ? 'firstPartialSubtraction' : null,
          evidenceCompetency: index == 0 && parts.length > 1
              ? MicroCompetencyId.numberDecomposition
              : null,
        ),
      );
      current = after;
    }

    return GuidedMethodGuide(
      methodKey: 'subtraction:${SubtractionStrategy.takeAway.name}',
      methodLabel: SubtractionStrategy.takeAway.label,
      nudge:
          TenBridgeGiven.fromTaskKey(fact.key)!=null
            ? (wholeTens>0?'Ziehe zuerst die ganzen Zehner von ${fact.b} ab. Zerlege danach die übrigen Einer.':'Zerlege ${fact.b} selbst in zwei Teile. Nimm zuerst den Teil bis zum Zehner weg.')
            : 'Zerlege ${fact.b} in gut rechenbare Teile: $decomposition. Nimm jeden Teil nacheinander weg.',
      steps: steps,
    );
  }

  static GuidedMethodGuide _complementSubtraction(
    MathFact fact, {
    required bool recordBridgeEvidence,
  }) {
    var current = fact.b;
    final targets = <int>[];
    final jumps = <int>[];

    void addTarget(int target) {
      if (target <= current || target > fact.a) return;
      targets.add(target);
      jumps.add(target - current);
      current = target;
    }

    if (current % 10 != 0) {
      addTarget(((current ~/ 10) + 1) * 10);
    }
    addTarget((fact.a ~/ 10) * 10);
    addTarget(fact.a);
    if (jumps.isEmpty) {
      targets.add(fact.a);
      jumps.add(fact.a - fact.b);
    }

    final steps = <GuidedMethodStep>[];
    var from = fact.b;
    for (var index = 0; index < jumps.length; index++) {
      final jump = jumps[index];
      final target = targets[index];
      final choices = _numberChoices(jump, maxValue: max(20, fact.a));
      steps.add(
        GuidedMethodStep(
          title: index == 0 ? 'Ersten Sprung ergänzen' : 'Weiter ergänzen',
          instruction: 'Ergänze von $from bis $target.',
          question: 'Wie groß ist dieser Sprung?',
          choices: choices,
          correctChoice: choices.indexOf('$jump'),
          evidenceKey: recordBridgeEvidence && index < 2
              ? index == 0
                  ? 'firstComplementJump'
                  : 'secondComplementJump'
              : null,
          evidenceCompetency: recordBridgeEvidence && index < 2
              ? MicroCompetencyId.subtractionTenBridge
              : null,
        ),
      );
      from = target;
    }

    final result = fact.a - fact.b;
    final resultChoices = _numberChoices(result, maxValue: max(20, fact.a));
    steps.add(
      GuidedMethodStep(
        title: 'Sprünge zusammenzählen',
        instruction: (TenBridgeGiven.fromTaskKey(fact.key)!=null||DirectHundredGiven.fromTaskKey(fact.key)!=null)
            ? 'Addiere deine selbst berechneten Sprünge.'
            : '${jumps.join(' + ')} = $result.',
        question: 'Wie groß ist der Unterschied insgesamt?',
        choices: resultChoices,
        correctChoice: resultChoices.indexOf('$result'),
      ),
    );

    return GuidedMethodGuide(
      methodKey: 'subtraction:${SubtractionStrategy.complement.name}',
      methodLabel: SubtractionStrategy.complement.label,
      nudge:
          'Starte bei ${fact.b} und ergänze in überschaubaren Sprüngen bis ${fact.a}.',
      steps: steps,
    );
  }

  static GuidedMethodGuide _subtractionWithoutBridge(
    MathFact fact,
    MethodPreferences preferences,
  ) {
    final a = fact.a;
    final b = fact.b;
    final result = a - b;
    final strategy = preferences.effectiveSubtraction(taskKey: fact.key);

    if (strategy == SubtractionStrategy.takeAway) {
      return _takeAwaySubtraction(fact);
    }

    if (strategy == SubtractionStrategy.complement) {
      return _complementSubtraction(
        fact,
        recordBridgeEvidence: false,
      );
    }

    final resultChoices = _numberChoices(result, maxValue: max(20, a));
    return GuidedMethodGuide(
      methodKey: 'subtraction:direct',
      methodLabel: 'Direkt abziehen',
      nudge:
          'Du musst keinen Zehner überschreiten. Ziehe $b direkt von $a ab.',
      steps: [
        const GuidedMethodStep(
          title: 'Einer prüfen',
          instruction:
              'Die Einer reichen aus. Du brauchst keinen Zehner als Zwischenstopp.',
        ),
        GuidedMethodStep(
          title: 'Direkt rechnen',
          instruction: DirectHundredGiven.fromTaskKey(fact.key)!=null?'Rechne $a − $b selbst.':'$a − $b = $result.',
          question: 'Wie lautet das Ergebnis?',
          choices: resultChoices,
          correctChoice: resultChoices.indexOf('$result'),
        ),
      ],
    );
  }

  static GuidedMethodGuide _multiplication(
    MathFact fact,
    MethodPreferences preferences,
  ) {
    final a = fact.a;
    final b = fact.b;
    final result = a * b;
    final strategy = preferences.effectiveMultiplication(taskKey: fact.key);

    switch (strategy) {
      case MultiplicationStrategy.groups:
        final choices = _numberChoices(result, maxValue: max(100, result + 10));
        final firstGroupCount = min(2, a);
        final partialGroups = b * firstGroupCount;
        final partialChoices =
            _numberChoices(partialGroups, maxValue: max(20, result));
        final anchorA = a > 5
            ? 5
            : a > 2
                ? 2
                : a > 1
                    ? 1
                    : a;
        final anchorB = anchorA != a
            ? b
            : b > 5
                ? 5
                : b > 2
                    ? 2
                    : b > 1
                        ? 1
                        : b;
        final hasAnchor = anchorA != a || anchorB != b;
        final anchorProduct = anchorA * anchorB;
        final anchorChoices = hasAnchor
            ? _numberChoices(anchorProduct, maxValue: max(100, result))
            : const <String>[];
        return GuidedMethodGuide(
          methodKey: 'multiplication:${strategy.name}',
          methodLabel: strategy.label,
          nudge: 'Stell dir $a gleich große Gruppen mit je $b Dingen vor.',
          steps: [
            GuidedMethodStep(
              title: 'Erste Gruppen zusammenfassen',
              instruction:
                  'Beginne mit $firstGroupCount gleich großen Gruppen mit je $b.',
              question:
                  'Wie viele sind in $firstGroupCount Gruppen zusammen?',
              choices: partialChoices,
              correctChoice: partialChoices.indexOf('$partialGroups'),
              evidenceKey: a > firstGroupCount ? 'partialGroups' : null,
              evidenceCompetency: a > firstGroupCount
                  ? MicroCompetencyId.multiplicationGroups
                  : null,
            ),
            if (hasAnchor)
              GuidedMethodStep(
                title: 'Bekannte Gruppen als Anker',
                instruction: anchorA != a
                    ? 'Nutze zuerst $anchorA bekannte Gruppen mit je $b.'
                    : 'Nutze in jeder der $a Gruppen zuerst $anchorB bekannte Elemente.',
                question:
                    'Wie groß ist die Ankeraufgabe $anchorA × $anchorB?',
                choices: anchorChoices,
                correctChoice: anchorChoices.indexOf('$anchorProduct'),
                evidenceKey: 'anchorFact',
                evidenceCompetency:
                    MicroCompetencyId.multiplicationFacts,
              ),
            GuidedMethodStep(
              title: 'Alle Gruppen sehen',
              instruction: '${List.filled(min(a, 6), '$b').join(' + ')}${a > 6 ? ' + …' : ''}',
            ),
            GuidedMethodStep(
              title: 'Ergebnis',
              instruction: BasicGroupsGiven.fromTaskKey(fact.key)!=null?'Bestimme das Ergebnis selbst.':'$a × $b = $result.',
              question: 'Wie viele sind es zusammen?',
              choices: choices,
              correctChoice: choices.indexOf('$result'),
            ),
          ],
        );

      case MultiplicationStrategy.decompose:
        final left = b ~/ 2;
        final right = b - left;
        final p1 = a * left;
        final p2 = a * right;
        final choices = _numberChoices(result, maxValue: max(100, result + 10));
        final p1Choices = _numberChoices(p1, maxValue: max(100, result));
        final p2Choices = _numberChoices(p2, maxValue: max(100, result));
        return GuidedMethodGuide(
          methodKey: 'multiplication:${strategy.name}',
          methodLabel: strategy.label,
          nudge: 'Zerlege $b in $left und $right.',
          steps: [
            GuidedMethodStep(
              title: 'Erstes Teilprodukt',
              instruction: 'Rechne zuerst $a × $left.',
              question: 'Wie groß ist das erste Teilprodukt?',
              choices: p1Choices,
              correctChoice: p1Choices.indexOf('$p1'),
              evidenceKey:
                  left > 0 && right > 0 ? 'firstPartialProduct' : null,
              evidenceCompetency: left > 0 && right > 0
                  ? MicroCompetencyId.multiplicationFacts
                  : null,
            ),
            GuidedMethodStep(
              title: 'Zweites Teilprodukt',
              instruction: 'Rechne jetzt $a × $right.',
              question: 'Wie groß ist das zweite Teilprodukt?',
              choices: p2Choices,
              correctChoice: p2Choices.indexOf('$p2'),
              evidenceKey:
                  left > 0 && right > 0 ? 'secondPartialProduct' : null,
              evidenceCompetency: left > 0 && right > 0
                  ? MicroCompetencyId.multiplicationFacts
                  : null,
            ),
            GuidedMethodStep(
              title: 'Zusammenfügen',
              instruction: BasicGroupsGiven.fromTaskKey(fact.key)!=null?'Addiere deine beiden selbst berechneten Teilprodukte.':'$p1 + $p2 = $result.',
              question: 'Wie lautet das Produkt?',
              choices: choices,
              correctChoice: choices.indexOf('$result'),
            ),
          ],
        );

      case MultiplicationStrategy.neighborFacts:
        final anchor = b <= 7 ? 5 : 10;
        final anchorProduct = a * anchor;
        final difference = b - anchor;
        final delta = a * difference.abs();
        final anchorChoices =
            _numberChoices(anchorProduct, maxValue: max(100, result + delta));
        return GuidedMethodGuide(
          methodKey: 'multiplication:${strategy.name}',
          methodLabel: strategy.label,
          nudge: 'Nimm eine leichte Nachbaraufgabe mit ×$anchor als Start.',
          steps: [
            GuidedMethodStep(
              title: 'Ankeraufgabe',
              instruction: 'Starte mit der leichteren Aufgabe $a × $anchor.',
              question: 'Wie groß ist das Ankerprodukt?',
              choices: anchorChoices,
              correctChoice: anchorChoices.indexOf('$anchorProduct'),
              evidenceKey: 'anchorFact',
              evidenceCompetency: MicroCompetencyId.multiplicationFacts,
            ),
            GuidedMethodStep(
              title: 'Zur Zielaufgabe',
              instruction: difference >= 0
                  ? 'Für ×$b kommen $delta dazu.'
                  : 'Für ×$b gehen $delta weg.',
            ),
            GuidedMethodStep(
              title: 'Ergebnis',
              instruction: BasicGroupsGiven.fromTaskKey(fact.key)!=null?'Bestimme das Ergebnis selbst.':'$a × $b = $result.',
            ),
          ],
        );
    }
  }

  static GuidedMethodGuide _missingNumberGuide(
    String taskKey,
    int expected,
  ) {
    final parts = taskKey.split(':');
    if (parts.length < 5 || parts.first != 'gap') {
      return const GuidedMethodGuide(
        methodKey: 'missingNumber:inverse',
        methodLabel: 'Lücke mit der Umkehraufgabe finden',
        nudge: 'Lies die Lücke als Rückwärts- oder Ergänzaufgabe.',
        steps: [
          GuidedMethodStep(
            title: 'Bekannte Zahlen verbinden',
            instruction: 'Suche die Rechnung, die von der bekannten Zahl zum Ergebnis führt.',
          ),
          GuidedMethodStep(
            title: 'Umkehraufgabe prüfen',
            instruction: 'Prüfe die gefundene Zahl mit der Gegenrechenart.',
          ),
        ],
      );
    }

    final operation = parts[1];
    final a = int.tryParse(parts[2]);
    final b = int.tryParse(parts[3]);
    final hidden = parts[4];
    if (a == null || b == null || (operation != '+' && operation != '-')) {
      return const GuidedMethodGuide(
        methodKey: 'missingNumber:inverse',
        methodLabel: 'Lücke mit der Umkehraufgabe finden',
        nudge: 'Lies die Lücke als Rückwärts- oder Ergänzaufgabe.',
        steps: [
          GuidedMethodStep(
            title: 'Umkehraufgabe bilden',
            instruction: 'Nutze die Gegenrechenart, um die fehlende Zahl freizulegen.',
          ),
        ],
      );
    }

    if (operation == '+') {
      final total = a + b;
      final known = hidden == 'b' ? a : b;
      final nextTen = ((known ~/ 10) + 1) * 10;
      final bridge = nextTen > known && nextTen < total ? nextTen : null;
      final bridgeText = bridge == null
          ? '$known + $expected = $total.'
          : '$known → $bridge sind +${bridge - known}; '
              '$bridge → $total sind +${total - bridge}. '
              'Zusammen fehlen $expected.';
      return GuidedMethodGuide(
        methodKey: 'missingNumber:add-complement',
        methodLabel: 'Bis zur Summe ergänzen',
        nudge: 'Starte bei $known. Wie viel fehlt noch bis $total?',
        steps: [
          GuidedMethodStep(
            title: 'Von der bekannten Zahl starten',
            instruction: 'Ergänze von $known bis zur Summe $total.',
          ),
          GuidedMethodStep(
            title: 'Fehlenden Teil bestimmen',
            instruction: bridgeText,
          ),
          GuidedMethodStep(
            title: 'Mit Minus prüfen',
            instruction: '$total − $known = $expected. Damit ist die Lücke $expected.',
          ),
        ],
      );
    }

    final result = a - b;
    if (hidden == 'b') {
      final nextTen = ((result ~/ 10) + 1) * 10;
      final bridge = nextTen > result && nextTen < a ? nextTen : null;
      final bridgeText = bridge == null
          ? '$result + $expected = $a.'
          : '$result → $bridge sind +${bridge - result}; '
              '$bridge → $a sind +${a - bridge}. '
              'Zusammen ist der Abstand $expected.';
      return GuidedMethodGuide(
        methodKey: 'missingNumber:subtrahend-distance',
        methodLabel: 'Den Abstand rückwärts bestimmen',
        nudge: 'Gehe rückwärts: Von $result bis $a ist genau die Zahl, die abgezogen wurde.',
        steps: [
          GuidedMethodStep(
            title: 'Beim Ergebnis starten',
            instruction: 'Ergänze von $result zurück bis $a.',
          ),
          GuidedMethodStep(
            title: 'Abstand bestimmen',
            instruction: bridgeText,
          ),
          GuidedMethodStep(
            title: 'In der Minusaufgabe prüfen',
            instruction: '$a − $expected = $result.',
          ),
        ],
      );
    }

    return GuidedMethodGuide(
      methodKey: 'missingNumber:minuend-inverse',
      methodLabel: 'Die Startzahl rückwärts finden',
      nudge: 'Mache das Wegnehmen rückgängig: Addiere $b wieder zum Ergebnis $result.',
      steps: [
        GuidedMethodStep(
          title: 'Minus rückgängig machen',
          instruction: '$result + $b = $expected.',
        ),
        GuidedMethodStep(
          title: 'Startzahl einsetzen',
          instruction: 'Die fehlende Startzahl ist $expected.',
        ),
        GuidedMethodStep(
          title: 'Probe',
          instruction: '$expected − $b = $result.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _neighborGuide(String taskKey, int expected) {
    final parts = taskKey.split(':');
    final number = parts.length >= 2 ? int.tryParse(parts[1]) : null;
    final before = parts.length >= 3 && parts[2] == 'before';
    final after = parts.length >= 3 && parts[2] == 'after';
    final direction = before ? 'zurück' : 'weiter';
    final sign = before ? '−' : '+';
    return GuidedMethodGuide(
      methodKey: 'neighbors:one-step',
      methodLabel: 'Genau einen Schritt gehen',
      nudge: before
          ? 'Der Vorgänger liegt genau einen Schritt vor der Zahl.'
          : 'Der Nachfolger liegt genau einen Schritt hinter der Zahl.',
      steps: [
        GuidedMethodStep(
          title: 'Richtung erkennen',
          instruction: before
              ? 'Vorgänger bedeutet: auf dem Zahlenstrahl einen Schritt nach links.'
              : after
                  ? 'Nachfolger bedeutet: auf dem Zahlenstrahl einen Schritt nach rechts.'
                  : 'Entscheide, ob du einen Schritt zurück oder weiter gehen musst.',
        ),
        GuidedMethodStep(
          title: 'Einen Schritt rechnen',
          instruction: number == null
              ? 'Gehe genau einen Schritt $direction.'
              : '$number $sign 1 = $expected.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _placeValueGuide(String taskKey) {
    final numbers = _numbers(taskKey);
    final number = numbers.isEmpty ? null : numbers.last;
    if (number == null) {
      return const GuidedMethodGuide(
        methodKey: 'placeValue:tensOnes',
        methodLabel: 'Zehner und Einer zusammensetzen',
        nudge: 'Mache aus den Zehnern zuerst volle Zehnerzahlen und füge dann die Einer hinzu.',
        steps: [
          GuidedMethodStep(
            title: 'Zehnerwert bilden',
            instruction: 'Jeder Zehner steht für 10 Einer.',
          ),
          GuidedMethodStep(
            title: 'Einer ergänzen',
            instruction: 'Addiere danach die einzelnen Einer.',
          ),
        ],
      );
    }
    final tens = number ~/ 10;
    final ones = number % 10;
    final tensValue = tens * 10;
    return GuidedMethodGuide(
      methodKey: 'placeValue:tensOnes',
      methodLabel: 'Zehner und Einer zusammensetzen',
      nudge: '$tens Zehner sind $tensValue. Danach kommen noch $ones Einer dazu.',
      steps: [
        GuidedMethodStep(
          title: 'Zehner in eine Zahl verwandeln',
          instruction: '$tens × 10 = $tensValue.',
        ),
        GuidedMethodStep(
          title: 'Einer ergänzen',
          instruction: '$tensValue + $ones = $number.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _basicGeometryGuide(String taskKey) {
    final parts = taskKey.split(':');
    final kind = parts.length >= 2 ? parts[1] : '';
    final shape = parts.length >= 3 ? parts[2] : '';
    final name = switch (shape) {
      'triangle' => 'Dreieck',
      'square' => 'Quadrat',
      'rectangle' => 'Rechteck',
      'circle' => 'Kreis',
      _ => 'Form',
    };
    final corners = switch (shape) {
      'triangle' => 3,
      'square' || 'rectangle' => 4,
      'circle' => 0,
      _ => null,
    };
    return GuidedMethodGuide(
      methodKey: 'geometry:shape-properties',
      methodLabel: 'Form über ihre Eigenschaften erkennen',
      nudge: 'Schau zuerst auf gerade Seiten, Ecken und die Begrenzung der Form.',
      steps: [
        GuidedMethodStep(
          title: 'Eigenschaften ansehen',
          instruction: shape == 'circle'
              ? 'Der Kreis hat keine geraden Seiten und keine Ecken.'
              : corners == null
                  ? 'Zähle Seiten und Ecken und achte darauf, wie sie angeordnet sind.'
                  : '$name hat $corners Ecken. Nutze Seiten und Ecken als Erkennungsmerkmale.',
        ),
        GuidedMethodStep(
          title: kind == 'corners'
              ? 'Ecken zählen'
              : kind == 'sides'
                  ? 'Seiten zählen'
                  : 'Form benennen',
          instruction: kind == 'corners' && corners != null
              ? 'Zähle jede Ecke genau einmal: $name hat $corners.'
              : kind == 'sides'
                  ? shape == 'circle'
                      ? 'Ein Kreis hat keine geraden Seiten.'
                      : 'Fahre am Rand entlang und zähle jede gerade Seite genau einmal.'
                  : kind == 'name'
                      ? 'Vergleiche die Merkmale mit Dreieck, Quadrat, Rechteck und Kreis.'
                      : 'Nutze die erkannten Eigenschaften für die Antwort.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _numberWallGuide(String taskKey) {
    final parts = taskKey.split(':');
    if (parts.length < 3 || parts[0] != 'wall') {
      return const GuidedMethodGuide(
        methodKey: 'numberWall:relationDirection',
        methodLabel: 'Zahlenmauer vorwärts und rückwärts',
        nudge:
            'Nach oben werden die beiden Steine darunter addiert. Fehlt unten ein Stein, rechnest du von einem bekannten oberen Stein rückwärts.',
        steps: [
          GuidedMethodStep(
            title: 'Richtung prüfen',
            instruction:
                'Liegt der fehlende Stein über zwei bekannten Steinen, brauchst du Plus. Liegt er darunter, brauchst du Minus.',
          ),
        ],
      );
    }

    final values = parts[1]
        .split('-')
        .map(int.tryParse)
        .toList(growable: false);
    final hidden = int.tryParse(parts[2]);
    if (values.length != 6 ||
        values.any((value) => value == null) ||
        hidden == null ||
        hidden < 0 ||
        hidden > 5) {
      return const GuidedMethodGuide(
        methodKey: 'numberWall:relationDirection',
        methodLabel: 'Zahlenmauer vorwärts und rückwärts',
        nudge:
            'Nach oben werden die beiden Steine darunter addiert. Fehlt unten ein Stein, rechnest du rückwärts mit Minus.',
        steps: [
          GuidedMethodStep(
            title: 'Richtung prüfen',
            instruction:
                'Prüfe zuerst, ob du in der Zahlenmauer nach oben oder rückwärts nach unten rechnest.',
          ),
        ],
      );
    }

    final wall = values.cast<int>();
    final addition = hidden >= 3;
    final rawChoices = <String>['Plus (+)', 'Minus (−)'];
    final shift = wall.fold<int>(hidden, (sum, value) => sum + value) % 2;
    final choices = <String>[
      ...rawChoices.skip(shift),
      ...rawChoices.take(shift),
    ];
    final correct = addition ? 'Plus (+)' : 'Minus (−)';
    final calculation = switch (hidden) {
      0 => '${wall[3]} − ${wall[1]} = ?',
      1 => '${wall[3]} − ${wall[0]} = ?',
      2 => '${wall[4]} − ${wall[1]} = ?',
      3 => '${wall[0]} + ${wall[1]} = ?',
      4 => '${wall[1]} + ${wall[2]} = ?',
      _ => '${wall[3]} + ${wall[4]} = ?',
    };

    return GuidedMethodGuide(
      methodKey: 'numberWall:relationDirection',
      methodLabel: 'Zahlenmauer vorwärts und rückwärts',
      nudge:
          'Schau auf die Lage des fehlenden Steins: Nach oben wird addiert, nach unten rechnest du von einem bekannten Summenstein rückwärts.',
      steps: [
        GuidedMethodStep(
          title: 'Rechenrichtung erkennen',
          instruction:
              'Entscheide zuerst, ob du die Mauer nach oben aufbaust oder einen unteren Stein rückwärts bestimmst.',
          question:
              'Welche Rechenart hilft dir direkt beim fehlenden Stein?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'wallOperationChoice',
          evidenceCompetency: MicroCompetencyId.numberRelations,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Passende Nachbarsteine verwenden',
          instruction:
              'Nutze jetzt genau die zusammengehörenden Steine: $calculation',
        ),
      ],
    );
  }

  static GuidedMethodGuide _moneyGuide(String taskKey) {
    final parts = taskKey.split(':');
    final family = parts.length >= 2 ? parts[1] : '';
    final addition = family == 'add';
    final subtraction = family == 'change' || family == 'missing';

    if (!addition && !subtraction) {
      return GuidedMethodGuide(
        methodKey: 'money:representAndCalculate',
        methodLabel: 'Geldbetrag darstellen und rechnen',
        nudge:
            'Stelle den Geldbetrag zuerst mit passenden Münzen oder der Beziehung zwischen Euro und Cent dar.',
        steps: [
          const GuidedMethodStep(
            title: 'Geldwert klären',
            instruction:
                'Achte darauf, welche Münzen oder welche Einheit angegeben sind.',
          ),
          GuidedMethodStep(
            title: 'Passend rechnen',
            instruction: family == 'convert'
                ? 'Nutze die Grundbeziehung 1 € = 100 ct.'
                : 'Bestimme danach den gesamten dargestellten Geldwert.',
          ),
        ],
      );
    }

    final numbers = _numbers(taskKey);
    final shift = numbers.fold<int>(0, (sum, value) => sum + value) % 2;
    final rawChoices = <String>['Plus (+)', 'Minus (−)'];
    final choices = <String>[
      ...rawChoices.skip(shift),
      ...rawChoices.take(shift),
    ];
    final correct = addition ? 'Plus (+)' : 'Minus (−)';

    return GuidedMethodGuide(
      methodKey: 'money:calculationPlan',
      methodLabel: 'Geldaufgabe zuerst als Rechenplan lesen',
      nudge:
          'Überlege zuerst: Werden Geldbeträge zusammengelegt, oder geht ein Betrag von einem vorhandenen bzw. gesamten Betrag weg?',
      steps: [
        GuidedMethodStep(
          title: 'Rechenart erkennen',
          instruction:
              'Entscheide vor dem Rechnen, welche Veränderung mit dem Geld beschrieben wird.',
          question: 'Welche Rechenart passt zu dieser Geldsituation?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'moneyOperationChoice',
          evidenceCompetency: MicroCompetencyId.moneyCalculation,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Mit den Geldbeträgen rechnen',
          instruction: addition
              ? 'Lege beide Preise zusammen und addiere erst jetzt die Beträge.'
              : 'Ziehe den bekannten oder ausgegebenen Betrag erst jetzt vom vorhandenen Gesamtbetrag ab.',
        ),
      ],
    );
  }

  static MathFact? _directArithmeticFactFromKey(String taskKey) {
    final parts = taskKey.split(':');
    if (parts.length != 3) return null;
    final a = int.tryParse(parts[1]);
    final b = int.tryParse(parts[2]);
    if (a == null || b == null || a < 0 || b < 0) return null;
    final operation = switch (parts[0]) {
      'plus' => MathOperation.plus,
      'minus' => MathOperation.minus,
      'multiply' => MathOperation.multiply,
      'divide' => MathOperation.divide,
      _ => null,
    };
    return operation == null
        ? null
        : MathFact(a: a, b: b, operation: operation);
  }

  static MathFact? _numberFriendFactFromKey(String taskKey) {
    final parts = taskKey.split(':');
    if (parts.length != 3 || parts[0] != 'plus') return null;
    final a = int.tryParse(parts[1]);
    final b = int.tryParse(parts[2]);
    if (a == null || b == null || a < 0 || b < 0) return null;
    return MathFact(a: a, b: b, operation: MathOperation.plus);
  }

  static GuidedMethodGuide _numberFriendsGuide(MathFact fact) {
    final whole = fact.result;
    final known = fact.a;
    final missing = fact.b;
    final uniqueWholeChoices = <String>{'$whole', '$known', '$missing'}.toList();
    final missingChoices = <String>{
      '$missing',
      '${max(0, missing - 1)}',
      '${missing + 1}',
    }.toList();
    return GuidedMethodGuide(
      methodKey: 'numberFriends:decomposition',
      methodLabel: 'Ganzes in zwei Teile zerlegen',
      nudge:
          'Die $whole ist das Ganze. Ein Teil ist $known. Suche den zweiten Teil, der zusammen wieder $whole ergibt.',
      steps: [
        GuidedMethodStep(
          title: 'Ganzes erkennen',
          instruction:
              'Bei einer Zahlenfreund-Aufgabe kennst du das Ganze und einen Teil.',
          question: 'Welche Zahl ist hier das Ganze?',
          choices: uniqueWholeChoices,
          correctChoice: uniqueWholeChoices.indexOf('$whole'),
          evidenceKey: 'numberFriendWhole',
          evidenceCompetency: MicroCompetencyId.numberDecomposition,
          evidenceWeight: 0.35,
        ),
        GuidedMethodStep(
          title: 'Fehlenden Teil ergänzen',
          instruction:
              'Ergänze vom bekannten Teil $known bis zum Ganzen $whole.',
          question: 'Welcher zweite Teil fehlt?',
          choices: missingChoices,
          correctChoice: missingChoices.indexOf('$missing'),
          evidenceKey: 'numberFriendMissingPart',
          evidenceCompetency: MicroCompetencyId.numberDecomposition,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Zerlegung prüfen',
          instruction: '$known + $missing = $whole. Beide Teile ergeben zusammen wieder das Ganze.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _doublesHalvesGuide(String taskKey) {
    final isDouble = taskKey.startsWith('double:');
    final isHalf = taskKey.startsWith('half:');
    final values = _numbers(taskKey);
    final value = values.isEmpty ? null : values.last;

    if (!isDouble && !isHalf) {
      return const GuidedMethodGuide(
        methodKey: 'doublesHalves:relationship',
        methodLabel: 'Doppeln und Halbieren verstehen',
        nudge:
            'Überlege zuerst, ob dieselbe Menge zweimal gebraucht oder eine Menge in zwei gleich große Teile geteilt wird.',
        steps: [
          GuidedMethodStep(
            title: 'Beziehung klären',
            instruction:
                'Doppeln und Halbieren sind zwei verschiedene Beziehungen zwischen gleich großen Mengen.',
          ),
        ],
      );
    }

    final choices = <String>[
      'zweimal dieselbe Menge zusammen',
      'in zwei gleich große Teile teilen',
    ];
    final correct = isDouble
        ? 'zweimal dieselbe Menge zusammen'
        : 'in zwei gleich große Teile teilen';

    return GuidedMethodGuide(
      methodKey: 'doublesHalves:relationship',
      methodLabel: 'Doppeln und Halbieren verstehen',
      nudge: isDouble
          ? 'Beim Doppeln brauchst du dieselbe Menge zweimal.'
          : 'Bei der Hälfte entstehen zwei gleich große Teile.',
      steps: [
        GuidedMethodStep(
          title: 'Beziehung erkennen',
          instruction:
              'Entscheide zuerst, was das Wort in der Aufgabe mathematisch bedeutet.',
          question: isDouble
              ? 'Was bedeutet „das Doppelte“?'
              : 'Was bedeutet „die Hälfte“?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'doubleHalfMeaning',
          evidenceCompetency: MicroCompetencyId.doublesHalves,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Beziehung anwenden',
          instruction: value == null
              ? 'Wende die erkannte Beziehung jetzt auf die Zahl an.'
              : isDouble
                  ? 'Nimm $value zweimal: $value + $value.'
                  : 'Teile $value in zwei gleich große Teile.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _inverseRelationshipGuide(
    String taskKey,
  ) {
    final parts = taskKey.split(':');
    if (!taskKey.startsWith('family:') || parts.length < 4) {
      return const GuidedMethodGuide(
        methodKey: 'inverse:operationRelationship',
        methodLabel: 'Umkehraufgabe nutzen',
        nudge:
            'Suche die Gegenrechenart, die den letzten Rechenschritt wieder rückgängig macht.',
        steps: [
          GuidedMethodStep(
            title: 'Gegenrechenart finden',
            instruction:
                'Plus und Minus sowie Mal und Teilen gehören jeweils als Umkehroperationen zusammen.',
          ),
          GuidedMethodStep(
            title: 'Zurückrechnen',
            instruction:
                'Wende die passende Gegenrechenart auf das Ergebnis an.',
          ),
        ],
      );
    }

    final operation = parts[1];
    final a = int.tryParse(parts[2]);
    final b = int.tryParse(parts[3]);
    if (a == null || b == null || (operation != '+' && operation != 'x')) {
      return const GuidedMethodGuide(
        methodKey: 'inverse:operationRelationship',
        methodLabel: 'Umkehraufgabe nutzen',
        nudge:
            'Suche die Gegenrechenart, die den letzten Rechenschritt wieder rückgängig macht.',
        steps: [
          GuidedMethodStep(
            title: 'Gegenrechenart finden',
            instruction:
                'Überlege, welche Rechenart den vorherigen Schritt rückgängig macht.',
          ),
        ],
      );
    }

    final additive = operation == '+';
    final sourceOperation = additive ? '+$b' : '×$b';
    final inverseOperation = additive ? '−$b' : '÷$b';
    final rawChoices =
        additive ? <String>['+$b', '−$b'] : <String>['×$b', '÷$b'];
    final shift = (a + b) % rawChoices.length;
    final choices = <String>[
      ...rawChoices.skip(shift),
      ...rawChoices.take(shift),
    ];
    final result = additive ? a + b : a * b;

    return GuidedMethodGuide(
      methodKey: 'inverse:operationRelationship',
      methodLabel: 'Umkehraufgabe nutzen',
      nudge:
          'Gehe vom Ergebnis zurück. Suche dafür die Gegenrechenart zum letzten Rechenschritt.',
      steps: [
        GuidedMethodStep(
          title: 'Umkehroperation erkennen',
          instruction:
              'Entscheide zuerst, welche Operation $sourceOperation wieder rückgängig macht.',
          question:
              'Welche Rechenoperation macht $sourceOperation wieder rückgängig?',
          choices: choices,
          correctChoice: choices.indexOf(inverseOperation),
          evidenceKey: 'inverseOperationChoice',
          evidenceCompetency: MicroCompetencyId.inverseRelationship,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Zurückrechnen',
          instruction:
              'Wende $inverseOperation auf $result an. So kommst du wieder zur Ausgangszahl zurück.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _divisionFact(MathFact fact) {
    final dividend = fact.a;
    final divisor = fact.b;
    final correct = '$divisor × ? = $dividend';
    final rawChoices = <String>[
      correct,
      '$dividend × ? = $divisor',
      '$divisor + ? = $dividend',
      '$dividend − ? = $divisor',
    ];
    final shift = (dividend + divisor) % rawChoices.length;
    final choices = <String>[
      ...rawChoices.skip(shift),
      ...rawChoices.take(shift),
    ];

    return GuidedMethodGuide(
      methodKey: 'division:inverseMultiplication',
      methodLabel: 'Geteilt mit der Mal-Umkehraufgabe',
      nudge:
          'Suche die passende Malaufgabe mit einer Lücke. Der Teiler wird dabei zu einem bekannten Faktor.',
      steps: [
        GuidedMethodStep(
          title: 'Mal-Umkehraufgabe finden',
          instruction:
              'Forme $dividend ÷ $divisor zuerst in eine passende Malaufgabe mit einer Lücke um.',
          question:
              'Welche Mal-Umkehraufgabe passt zu $dividend ÷ $divisor?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'matchingMultiplicationFact',
          evidenceCompetency: MicroCompetencyId.divisionFacts,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Fehlenden Faktor bestimmen',
          instruction:
              'Bestimme erst danach den fehlenden Faktor. Dieser ist der Quotient der Geteilt-Aufgabe.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _writtenMultiplication(
    int a,
    int b,
    int expected,
  ) {
    if (b < 10) {
      final ones = a % 10;
      final columnProduct = ones * b;
      final carry = columnProduct ~/ 10;
      final productChoices = _numberChoices(
        columnProduct,
        maxValue: max(20, columnProduct + 10),
      );
      final carryChoices = _numberChoices(
        carry,
        maxValue: max(9, carry + 2),
      );
      return GuidedMethodGuide(
        methodKey: 'writtenMultiplication:singleDigit',
        methodLabel: 'Schriftliche Multiplikation',
        nudge:
            'Beginne rechts bei den Einern. Multipliziere Stelle für Stelle und notiere jeden Übertrag.',
        steps: [
          GuidedMethodStep(
            title: 'Einer-Spalte',
            instruction:
                'Rechne zuerst nur die Einerziffer $ones × $b.',
            question: 'Was ergibt $ones × $b in der ersten Spalte?',
            choices: productChoices,
            correctChoice: productChoices.indexOf('$columnProduct'),
            evidenceKey: 'firstPartialProduct',
            evidenceCompetency:
                MicroCompetencyId.writtenMultiplyProcedure,
          ),
          GuidedMethodStep(
            title: 'Übertrag notieren',
            instruction:
                'Die Einerziffer bleibt unten. Alles darüber wird in die nächste Spalte übertragen.',
            question: 'Welchen Übertrag gibst du in die nächste Spalte?',
            choices: carryChoices,
            correctChoice: carryChoices.indexOf('$carry'),
            evidenceKey: 'multiplicationCarry',
            evidenceCompetency:
                MicroCompetencyId.writtenMultiplyProcedure,
          ),
          GuidedMethodStep(
            title: 'Probe',
            instruction:
                'Prüfe dein eigenes Ergebnis mit einem Überschlag oder durch Zerlegen des Faktors.',
          ),
        ],
      );
    }

    final onesMultiplier = b % 10;
    final tensMultiplier = (b ~/ 10) % 10;
    final firstPartialProduct = a * onesMultiplier;
    final productChoices = _numberChoices(
      firstPartialProduct,
      maxValue: max(20, firstPartialProduct + 10),
    );
    final digitChoices = _numberChoices(
      tensMultiplier,
      maxValue: 9,
    );
    return GuidedMethodGuide(
      methodKey: 'writtenMultiplication:partialProducts',
      methodLabel: 'Schriftliche Multiplikation mit Teilprodukten',
      nudge:
          'Beginne mit der Einerziffer des zweiten Faktors. Danach folgt die Zehnerziffer in der nächsten Stellenlage.',
      steps: [
        GuidedMethodStep(
          title: 'Erstes Teilprodukt',
          instruction:
              'Multipliziere $a zuerst mit der Einerziffer $onesMultiplier von $b.',
          question:
              'Welches erste Teilprodukt ergibt $a × $onesMultiplier?',
          choices: productChoices,
          correctChoice:
              productChoices.indexOf('$firstPartialProduct'),
          evidenceKey: 'firstPartialProduct',
          evidenceCompetency:
              MicroCompetencyId.writtenMultiplyProcedure,
        ),
        GuidedMethodStep(
          title: 'Nächste Ziffer',
          instruction:
              'Für die nächste Teilproduktzeile gehst du eine Stelle nach links.',
          question:
              'Mit welcher Ziffer von $b rechnest du als Nächstes?',
          choices: digitChoices,
          correctChoice: digitChoices.indexOf('$tensMultiplier'),
          evidenceKey: 'nextMultiplierDigit',
          evidenceCompetency:
              MicroCompetencyId.writtenMultiplyProcedure,
        ),
        GuidedMethodStep(
          title: 'Teilprodukte addieren',
          instruction:
              'Richte die Teilprodukte stellenrichtig aus und addiere sie. Prüfe danach deine Summe.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _writtenDivision(
    int dividend,
    int divisor,
  ) {
    final firstChunk = _firstDivisionChunk(dividend, divisor);
    final quotientDigit = firstChunk ~/ divisor;
    final remainder = firstChunk % divisor;
    final quotientChoices = _numberChoices(
      quotientDigit,
      maxValue: max(9, quotientDigit + 2),
    );
    final remainderChoices = _numberChoices(
      remainder,
      maxValue: max(divisor - 1, remainder + 2),
    );
    return GuidedMethodGuide(
      methodKey: 'writtenDivision:standard',
      methodLabel: 'Schriftliche Division',
      nudge:
          'Arbeite von links nach rechts: teilen, multiplizieren, abziehen und die nächste Ziffer herunterholen.',
      steps: [
        GuidedMethodStep(
          title: 'Erste Quotientenziffer',
          instruction:
              'Nimm von links so viele Ziffern, bis die Zahl mindestens so groß wie $divisor ist. Hier startest du mit $firstChunk.',
          question: 'Wie oft passt $divisor in $firstChunk?',
          choices: quotientChoices,
          correctChoice: quotientChoices.indexOf('$quotientDigit'),
          evidenceKey: 'firstQuotientDigit',
          evidenceCompetency:
              MicroCompetencyId.writtenDivideProcedure,
        ),
        GuidedMethodStep(
          title: 'Rest des ersten Schritts',
          instruction:
              'Multipliziere $quotientDigit × $divisor und ziehe dieses Ergebnis von $firstChunk ab.',
          question:
              'Welcher Rest bleibt nach diesem ersten Divisionsschritt?',
          choices: remainderChoices,
          correctChoice: remainderChoices.indexOf('$remainder'),
          evidenceKey: 'firstDivisionRemainder',
          evidenceCompetency:
              MicroCompetencyId.writtenDivideProcedure,
        ),
        const GuidedMethodStep(
          title: 'Weiterführen',
          instruction:
              'Hole die nächste Ziffer herunter und wiederhole dieselben vier Schritte bis zum Ende.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _writtenAddition(
    int a,
    int b,
    int expected,
  ) {
    final lowerOnes = b % 10;
    final onesChoices = _numberChoices(lowerOnes, maxValue: 9);
    final carryPlace = _firstDirectRegroupingPlace(
      a,
      b,
      addition: true,
    );
    final needsCarry = carryPlace != null;
    return GuidedMethodGuide(
      methodKey: 'writtenAddition:standard',
      methodLabel: 'Schriftliche Addition',
      nudge:
          'Schreibe Einer unter Einer, Zehner unter Zehner und rechne von rechts nach links.',
      steps: [
        GuidedMethodStep(
          title: 'Stellen ausrichten',
          instruction:
              'Kontrolliere zuerst die Einer-Spalte, bevor du rechnest.',
          question: 'Welche Ziffer steht unten in der Einer-Spalte?',
          choices: onesChoices,
          correctChoice: onesChoices.indexOf('$lowerOnes'),
          evidenceKey: 'onesAlignment',
          evidenceCompetency: MicroCompetencyId.writtenAlignment,
        ),
        GuidedMethodStep(
          title: 'Übertrag prüfen',
          instruction: needsCarry
              ? 'Prüfe die ${_placeLabel(carryPlace)} und notiere den Übertrag in die nächste Stelle.'
              : 'Prüfe jede Spalte, ob ein Übertrag entsteht.',
          question: needsCarry
              ? 'Entsteht in der ${_placeLabel(carryPlace)} ein Übertrag?'
              : 'Entsteht bei dieser Aufgabe ein Übertrag?',
          choices: const ['Ja', 'Nein'],
          correctChoice: needsCarry ? 0 : 1,
          evidenceKey: needsCarry ? 'carryDecision' : null,
          evidenceCompetency:
              needsCarry ? MicroCompetencyId.writtenRegrouping : null,
        ),
        GuidedMethodStep(
          title: 'Probe',
          instruction:
              'Prüfe dein eigenes Ergebnis mit einer Überschlagsrechnung.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _writtenSubtraction(
    int a,
    int b,
    int expected,
    MethodPreferences preferences,
  ) {
    final strategy = preferences.writtenSubtraction;
    final lowerOnes = b % 10;
    final onesChoices = _numberChoices(lowerOnes, maxValue: 9);
    final regroupPlace = _firstDirectRegroupingPlace(
      a,
      b,
      addition: false,
    );
    final needsRegrouping = regroupPlace != null;
    final usesEntbuendeln = strategy == WrittenSubtractionStrategy.regroup;
    return GuidedMethodGuide(
      methodKey: 'writtenSubtraction:${strategy.name}',
      methodLabel: strategy.label,
      nudge: 'Schreibe Einer unter Einer, Zehner unter Zehner und Hunderter unter Hunderter.',
      steps: [
        GuidedMethodStep(
          title: 'Stellen ausrichten',
          instruction:
              'Kontrolliere zuerst die Einer-Spalte, bevor du rechnest.',
          question: 'Welche Ziffer steht unten in der Einer-Spalte?',
          choices: onesChoices,
          correctChoice: onesChoices.indexOf('$lowerOnes'),
          evidenceKey: 'onesAlignment',
          evidenceCompetency: MicroCompetencyId.writtenAlignment,
        ),
        GuidedMethodStep(
          title: usesEntbuendeln ? 'Entbündeln' : 'Ergänzen',
          instruction: strategy.description,
          question: needsRegrouping
              ? usesEntbuendeln
                  ? 'Musst du in der ${_placeLabel(regroupPlace)} entbündeln?'
                  : 'Musst du in der ${_placeLabel(regroupPlace)} über 10 ergänzen und einen Übertrag beachten?'
              : usesEntbuendeln
                  ? 'Musst du bei dieser Aufgabe entbündeln?'
                  : 'Brauchst du bei dieser Aufgabe einen Übertrag?',
          choices: const ['Ja', 'Nein'],
          correctChoice: needsRegrouping ? 0 : 1,
          evidenceKey: needsRegrouping
              ? usesEntbuendeln
                  ? 'regroupDecision'
                  : 'carryDecision'
              : null,
          evidenceCompetency:
              needsRegrouping ? MicroCompetencyId.writtenRegrouping : null,
        ),
        GuidedMethodStep(
          title: 'Probe',
          instruction: 'Prüfe dein eigenes Ergebnis mit der passenden Umkehraufgabe.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _wordProblem(String key) {
    final interpretation=StoryInterpretGiven.fromTaskKey(key);
    if(interpretation!=null)return GuidedMethodGuide(methodKey:'wordProblem:meaning',methodLabel:'Ergebnis verstehen',nudge:'Die Rechnung ist schon gelöst. Die Ergebniszahl braucht noch ihre Bedeutung und Einheit.',steps:[
      const GuidedMethodStep(title:'Veränderung erkennen',instruction:'Vergleiche die Anfangsmenge und die Veränderung mit der gegebenen Rechnung.'),
      if(_wordProblemEvidenceStep(key) case final step?)step,
      const GuidedMethodStep(title:'Antwort prüfen',instruction:'Prüfe, welche Dinge gezählt werden und was die Ergebniszahl in der Geschichte bedeutet.'),
    ]);

    final multi=StoryMultiGiven.fromTaskKey(key);
    if(multi!=null)return GuidedMethodGuide(methodKey:'wordProblem:meaning',methodLabel:'Schrittweise Sachaufgabe',nudge:'In der Geschichte passieren zwei Dinge. Bestimme zuerst die Zwischenmenge.',steps:[
      GuidedMethodStep(title:'Erste Menge',instruction:multi.boxes?'Berechne die Inhalte aller ${multi.a} Schachteln selbst.':'Ergänze die ${multi.a} Bücher um die neu einsortierten ${multi.b}.'),
      const GuidedMethodStep(title:'Zweite Veränderung',instruction:'Was passiert mit der Zwischenmenge?',question:'Welche Rechenart passt zur Entnahme?',choices:['Plus (+)','Minus (−)'],correctChoice:1,evidenceKey:'storyOperation',evidenceCompetency:MicroCompetencyId.wordProblemOperation),
      GuidedMethodStep(title:'Eigene Rechnung',instruction:'Rechne mit deinem Zwischenwert und der gegebenen Entnahme ${multi.removed} weiter.'),
    ]);

    final relevant=StoryIrrelevantGiven.fromTaskKey(key);
    if(relevant!=null)return GuidedMethodGuide(methodKey:'wordProblem:meaning',methodLabel:'Wichtige Angaben finden',nudge:'Lies zuerst die Frage nach Personen. Prüfe jede Angabe nach ihrer Bedeutung.',steps:[
      const GuidedMethodStep(title:'Frage erkennen',instruction:'Was wird gezählt: mitfahrende Personen oder eingepackte Dinge?'),
      GuidedMethodStep(title:'Angaben auswählen',instruction:'Entscheide selbst, welche Angaben zur Frage gehören.',question:'Welche Rechnung zählt alle Personen?',choices:relevant.roleChoices,correctChoice:0,evidenceKey:'storyInfo',evidenceCompetency:MicroCompetencyId.wordProblemRelevantInformation),
      const GuidedMethodStep(title:'Eigene Probe',instruction:'Prüfe, ob jede Zahl in deiner Rechnung wirklich Personen beschreibt.'),
    ]);

    final reverse=StoryReverseGiven.fromTaskKey(key);
    if(reverse!=null)return GuidedMethodGuide(methodKey:'wordProblem:meaning',methodLabel:'Rückwärts denken',nudge:'Gesucht ist die Menge vor dem Verschenken, nicht die Menge danach.',steps:[
      const GuidedMethodStep(title:'Veränderung erkennen',instruction:'Was ist in der Geschichte passiert? Was ist danach noch da?'),
      const GuidedMethodStep(title:'Rückwärts rechnen',instruction:'Mache die Veränderung rückgängig.',question:'Welche Rechenart macht das Weggeben rückgängig?',choices:['Plus (+)','Minus (−)'],correctChoice:0,evidenceKey:'storyOperation',evidenceCompetency:MicroCompetencyId.wordProblemOperation),
      GuidedMethodStep(title:'Eigene Probe',instruction:'Setze deine Anfangsmenge ein. Bleiben nach den ${reverse.removed} verschenkten Stickern wirklich ${reverse.rest} übrig?'),
    ]);

    final comparison=StoryDifferenceGiven.fromTaskKey(key);
    if(comparison!=null)return GuidedMethodGuide(methodKey:'wordProblem:meaning',methodLabel:'Mengen vergleichen',
      nudge:'Vergleiche die beiden Mengen. Wird die gemeinsame Menge oder der Unterschied gesucht?',steps:[
        const GuidedMethodStep(title:'Gefragte Größe',instruction:'Lies die Frage: Um wie viele mehr?'),
        const GuidedMethodStep(title:'Rechenart bestimmen',instruction:'Vergleiche die beiden bekannten Mengen.',question:'Welche Rechnung passt zum Unterschied?',choices:['Plus (+)','Minus (−)'],correctChoice:1,evidenceKey:'storyOperation',evidenceCompetency:MicroCompetencyId.wordProblemOperation),
        GuidedMethodStep(title:'Eigene Rechnung',instruction:'Bestimme selbst, wie viel von ${comparison.second} bis ${comparison.first} fehlt.'),
      ]);

    final operation = key.startsWith('story:+:')
        ? 'Plus'
        : key.startsWith('story:-:')
            ? 'Minus'
            : key.startsWith('story:x:')
                ? 'Mal'
                : key.startsWith('story:divide:') ||
                        key.startsWith('story:sharing:') ||
                        key.startsWith('story:grouping:')
                    ? 'Geteilt'
                    : 'die passende Rechenart';
    final evidenceStep = _wordProblemEvidenceStep(key);
    return GuidedMethodGuide(
      methodKey: 'wordProblem:meaning',
      methodLabel: 'Text zuerst verstehen',
      nudge:
          'Was verändert sich in der Geschichte: wird etwas mehr, weniger, gruppiert oder verteilt?',
      steps: [
        const GuidedMethodStep(
          title: 'Frage finden',
          instruction: 'Lies zuerst nur den letzten Satz: Was wird gesucht?',
        ),
        if (evidenceStep != null)
          evidenceStep
        else
          GuidedMethodStep(
            title: 'Handlung erkennen',
            instruction: 'Hier passt $operation.',
          ),
        const GuidedMethodStep(
          title: 'Angaben prüfen',
          instruction:
              'Nimm nur die Zahlen, die für die Frage wirklich gebraucht werden.',
        ),
      ],
    );
  }

  static GuidedMethodStep? _wordProblemEvidenceStep(String key) {
    final parts = key.split(':');
    if (parts.length < 3 || parts.first != 'story') return null;

    if ((parts[1] == 'sharing' || parts[1] == 'grouping') &&
        parts.length >= 5) {
      final sharing = parts[1] == 'sharing';
      const choices = [
        'Anzahl der Gruppen',
        'Menge in jeder Gruppe',
        'Gesamtmenge',
      ];
      return GuidedMethodStep(
        title: sharing ? 'Verteilen verstehen' : 'Gruppieren verstehen',
        instruction: sharing
            ? 'Die Anzahl der Gruppen ist schon bekannt. Gesucht ist, wie viel jede Gruppe bekommt.'
            : 'Die Größe jeder Gruppe ist schon bekannt. Gesucht ist, wie viele Gruppen entstehen.',
        question: 'Welche Größe musst du herausfinden?',
        choices: choices,
        correctChoice: sharing ? 1 : 0,
        evidenceKey: 'divisionTargetQuantity',
        evidenceCompetency: MicroCompetencyId.divisionSharing,
        evidenceWeight: 0.40,
      );
    }

    if (parts[1] == 'info' && parts.length >= 6) {
      final kind = parts[2];
      final a = int.tryParse(parts[3]);
      final b = int.tryParse(parts[4]);
      final distractor = int.tryParse(parts[5]);
      if (a == null || b == null || distractor == null) return null;

      final (question, correct, choices) = switch (kind) {
        'trip' => (
            'Welche Angaben brauchst du für die Anzahl der Personen?',
            '$a Kinder und $b Erwachsene',
            <String>[
              '$a Kinder und $b Erwachsene',
              '$a Kinder und $distractor Bälle',
              '$b Erwachsene und $distractor Bälle',
              'Nur die $distractor Bälle',
            ],
          ),
        'pencils' => (
            'Welche Angaben brauchst du für die Anzahl aller Stifte?',
            '$a rote und $b blaue Stifte',
            <String>[
              '$a rote und $b blaue Stifte',
              '$a rote Stifte und $distractor Schachteln',
              '$b blaue Stifte und $distractor Schachteln',
              'Nur die $distractor Schachteln',
            ],
          ),
        'groups' => (
            'Welche Angaben brauchst du für die Anzahl aller Kinder?',
            '$a und $b Kinder',
            <String>[
              '$a und $b Kinder',
              '$a Kinder und $distractor Seiten',
              '$b Kinder und $distractor Seiten',
              'Nur die $distractor Seiten',
            ],
          ),
        _ => ('', '', const <String>[]),
      };
      if (choices.isEmpty) return null;
      return GuidedMethodStep(
        title: 'Wichtige Angaben auswählen',
        instruction:
            'Prüfe jede Zahl daran, ob sie wirklich zur gestellten Frage gehört.',
        question: question,
        choices: choices,
        correctChoice: choices.indexOf(correct),
        evidenceKey: 'storyInfo',
        evidenceCompetency:
            MicroCompetencyId.wordProblemRelevantInformation,
      );
    }

    if (parts[1] == 'operation' && parts.length >= 5) {
      final operation = parts[2];
      final choices = operation == 'x' || operation == 'divide'
          ? const ['Plus (+)', 'Minus (−)', 'Mal (×)', 'Geteilt (÷)']
          : const ['Plus (+)', 'Minus (−)'];
      final correct = switch (operation) {
        '+' => 'Plus (+)',
        '-' => 'Minus (−)',
        'x' => 'Mal (×)',
        'divide' => 'Geteilt (÷)',
        _ => '',
      };
      if (correct.isEmpty) return null;
      return GuidedMethodStep(
        title: 'Rechenart wählen',
        instruction:
            'Entscheide nach der Handlung im Text, nicht nur nach einzelnen Signalwörtern.',
        question: 'Welche Rechenart passt zur Handlung?',
        choices: choices,
        correctChoice: choices.indexOf(correct),
        evidenceKey: 'storyOperation',
        evidenceCompetency: MicroCompetencyId.wordProblemOperation,
      );
    }

    if (parts[1] == 'equation' && parts.length >= 5) {
      final operation = parts[2];
      final a = int.tryParse(parts[3]);
      final b = int.tryParse(parts[4]);
      if (a == null || b == null) return null;
      final correct = switch (operation) {
        '+' => '$a + $b',
        '-' => '$a − $b',
        'x' => '$a × $b',
        'divide' => '$a ÷ $b',
        _ => '',
      };
      if (correct.isEmpty) return null;
      final choices = switch (operation) {
        '+' => <String>[correct, '$a − $b', '$a × $b', '$a + ${b+1}'],
        '-' => <String>[correct, '$a + $b', '$b − $a', '$a × $b'],
        'x' => <String>[correct, '$a + $b', '$a − $b', '$b ÷ $a'],
        'divide' => <String>[correct, '$a − $b', '$a + $b', '$b ÷ $a'],
        _ => <String>[],
      };
      return GuidedMethodStep(
        title: 'Rechnung aufschreiben',
        instruction:
            'Ordne die wichtigen Zahlen in genau der Reihenfolge an, die zur Handlung passt.',
        question: 'Welche Rechnung beschreibt die Sachlage?',
        choices: choices,
        correctChoice: choices.indexOf(correct),
        evidenceKey: 'storyEquation',
        evidenceCompetency: MicroCompetencyId.wordProblemModel,
      );
    }

    if (parts[1] == 'calc' && parts.length >= 5) {
      final operation = parts[2];
      final a = int.tryParse(parts[3]);
      final b = int.tryParse(parts[4]);
      if (a == null || b == null) return null;
      final result = switch (operation) {
        '+' => a + b,
        '-' => a - b,
        'x' => a * b,
        'divide' when b != 0 => a ~/ b,
        _ => null,
      };
      if (result == null) return null;
      final choices = _numberChoices(
        result,
        maxValue: max(20, result + 10),
      );
      return GuidedMethodStep(
        title: 'Rechnung ausführen',
        instruction:
            'Die Sachlage ist modelliert. Rechne jetzt nur noch die passende Rechnung korrekt aus.',
        question: 'Welches Rechenergebnis erhältst du?',
        choices: choices,
        correctChoice: choices.indexOf('$result'),
        evidenceKey: 'storyCalculation',
        evidenceCompetency: MicroCompetencyId.wordProblemCalculation,
      );
    }

    if (parts[1] == 'interpret' && parts.length >= 6) {
      final operation = parts[2];
      final result = int.tryParse(parts[5]);
      if (result == null) return null;
      final correct = operation == '+'
          ? 'Mara hat jetzt $result Sticker.'
          : 'Es bleiben $result Karten übrig.';
      final choices = operation == '+'
          ? <String>[
              correct,
              'Mara hat $result Sticker abgegeben.',
              'Es kommen noch $result Sticker dazu.',
              'Im Raum sind $result Kinder.',
            ]
          : <String>[
              correct,
              'Es wurden $result Karten weggenommen.',
              'Am Anfang lagen $result Karten dort.',
              'Es kommen $result Karten dazu.',
            ];
      return GuidedMethodStep(
        title: 'Ergebnis deuten',
        instruction:
            'Verbinde die Ergebniszahl wieder mit der Frage und der Sache, um die es geht.',
        question: 'Welche Antwort passt wirklich zur Situation?',
        choices: choices,
        correctChoice: 0,
        evidenceKey: 'storyInterpretation',
        evidenceCompetency: MicroCompetencyId.wordProblemInterpretation,
      );
    }

    return null;
  }

  static GuidedMethodGuide _largeNumbers(String taskKey) {
    final parts = taskKey.split(':');

    if (taskKey.startsWith('large:compare:') && parts.length >= 4) {
      final a = int.tryParse(parts[2]);
      final b = int.tryParse(parts[3]);
      if (a != null && b != null) {
        final place = _firstDifferentPlace(a, b);
        final aDigit = (a ~/ place) % 10;
        final bDigit = (b ~/ place) % 10;
        final placeChoices = _largePlaceChoices(a, b);
        final placeLabel = _largePlaceLabel(place);
        return GuidedMethodGuide(
          methodKey: 'largeNumbers:compare',
          methodLabel: 'Zahlen vergleichen',
          nudge:
              'Vergleiche von links nach rechts. Überspringe Stellen, an denen beide Ziffern gleich sind.',
          steps: [
            GuidedMethodStep(
              title: 'Erste unterschiedliche Stelle finden',
              instruction:
                  'Beginne ganz links und gehe erst eine Stelle weiter, wenn beide Ziffern dort gleich sind.',
              question: 'Welche Stelle entscheidet bei diesem Vergleich zuerst?',
              choices: placeChoices,
              correctChoice: placeChoices.indexOf(placeLabel),
              evidenceKey: 'decidingPlace',
              evidenceCompetency: MicroCompetencyId.largeNumberCompare,
              evidenceWeight: 0.40,
            ),
            GuidedMethodStep(
              title: 'Ziffern an dieser Stelle vergleichen',
              instruction:
                  'An der $placeLabel stehen $aDigit und $bDigit gegenüber.',
            ),
            GuidedMethodStep(
              title: 'Zeichen wählen',
              instruction: aDigit > bDigit
                  ? '$aDigit ist größer als $bDigit. Deshalb ist die erste Zahl größer.'
                  : '$aDigit ist kleiner als $bDigit. Deshalb ist die erste Zahl kleiner.',
            ),
          ],
        );
      }
    }

    if (taskKey.startsWith('large:place:') && parts.length >= 4) {
      final number = int.tryParse(parts[2]);
      final place = int.tryParse(parts[3]);
      if (number != null && place != null) {
        final digit = (number ~/ place) % 10;
        return GuidedMethodGuide(
          methodKey: 'largeNumbers:placeValue',
          methodLabel: 'Stellenwert lesen',
          nudge:
              'Suche zuerst die ${_largePlaceLabel(place)} und lies dann nur die Ziffer an dieser Stelle ab.',
          steps: [
            GuidedMethodStep(
              title: 'Stelle finden',
              instruction:
                  'Gehe in der Stellenwerttafel zur ${_largePlaceLabel(place)}.',
            ),
            GuidedMethodStep(
              title: 'Ziffer ablesen',
              instruction: 'Bei $number steht dort die Ziffer $digit.',
            ),
          ],
        );
      }
    }

    if (taskKey.startsWith('large:decompose:')) {
      final number = parts.length >= 3 ? int.tryParse(parts[2]) : null;
      final place = parts.length >= 4 ? int.tryParse(parts[3]) : null;
      if (number != null && place != null && place >= 10) {
        final digit = (number ~/ place) % 10;
        final contribution = digit * place;
        final values = <int>{
          contribution,
          digit,
          digit * 10,
          digit * 100,
          digit * 1000,
          digit * 10000,
          digit * 100000,
        }.where((value) => value > 0).toList()
          ..sort();
        var next = contribution + place;
        while (values.length < 4) {
          if (!values.contains(next)) values.add(next);
          next += place;
        }
        final choices = values.take(4).map((value) => '$value').toList();
        if (!choices.contains('$contribution')) {
          choices[choices.length - 1] = '$contribution';
          choices.sort(
            (a, b) => int.parse(a).compareTo(int.parse(b)),
          );
        }
        final placeLabel = _largePlaceLabel(place);
        return GuidedMethodGuide(
          methodKey: 'largeNumbers:decompose',
          methodLabel: 'Stellenwerte zusammensetzen',
          nudge:
              'Bestimme zuerst den Wert einer einzelnen Ziffer an ihrer Stelle, bevor du die ganze Zahl zusammensetzt.',
          steps: [
            GuidedMethodStep(
              title: 'Stellenwertbeitrag bestimmen',
              instruction:
                  'Eine Ziffer erhält ihren Wert erst durch ihre Stelle. Bestimme nur diesen einen Stellenwertbeitrag.',
              question:
                  'Welchen Wert trägt die Ziffer $digit an der $placeLabel bei?',
              choices: choices,
              correctChoice: choices.indexOf('$contribution'),
              evidenceKey: 'placeValueContribution',
              evidenceCompetency: MicroCompetencyId.placeValueDecompose,
              evidenceWeight: 0.40,
            ),
            GuidedMethodStep(
              title: 'Übrige Stellen ergänzen',
              instruction:
                  'Der Beitrag an der $placeLabel ist $contribution. Bestimme danach die Werte der übrigen Ziffern.',
            ),
            const GuidedMethodStep(
              title: 'Zahl zusammensetzen',
              instruction:
                  'Addiere die Stellenwertbeiträge erst am Ende zur vollständigen Zahl.',
            ),
          ],
        );
      }
      return const GuidedMethodGuide(
        methodKey: 'largeNumbers:decompose',
        methodLabel: 'Stellenwerte zusammensetzen',
        nudge:
            'Ordne jede Ziffer ihrer Stelle zu und setze die Zahl von links nach rechts zusammen.',
        steps: [
          GuidedMethodStep(
            title: 'Stellen zuordnen',
            instruction:
                'M, HT, ZT, T, H, Z und E haben feste Plätze. Fehlende Stellen werden mit 0 besetzt.',
          ),
          GuidedMethodStep(
            title: 'Zahl lesen',
            instruction:
                'Lies die vollständig zusammengesetzte Zahl anschließend von links nach rechts.',
          ),
        ],
      );
    }

    if (taskKey.startsWith('large:order:')) {
      final values = _numbers(taskKey);
      if (values.length >= 3) {
        final ordered = values.toList()..sort();
        final choices = ordered.map((value) => '$value').toList();
        return GuidedMethodGuide(
          methodKey: 'largeNumbers:order',
          methodLabel: 'Große Zahlen ordnen',
          nudge:
              'Finde zuerst sicher die kleinste Zahl. Erst danach ordnest du die beiden übrigen.',
          steps: [
            GuidedMethodStep(
              title: 'Kleinste Zahl bestimmen',
              instruction:
                  'Vergleiche die Zahlen von links nach rechts. Die erste unterschiedliche Stelle entscheidet.',
              question:
                  'Welche der drei Zahlen muss beim Ordnen von klein nach groß zuerst stehen?',
              choices: choices,
              correctChoice: choices.indexOf('${ordered.first}'),
              evidenceKey: 'smallestOrderedNumber',
              evidenceCompetency: MicroCompetencyId.largeNumberOrder,
              evidenceWeight: 0.40,
            ),
            const GuidedMethodStep(
              title: 'Übrige Zahlen ordnen',
              instruction:
                  'Vergleiche danach die beiden übrigen Zahlen auf dieselbe Weise.',
            ),
            const GuidedMethodStep(
              title: 'Reihenfolge prüfen',
              instruction:
                  'Lies die fertige Reihe von links nach rechts: Jede Zahl muss größer als die vorherige sein.',
            ),
          ],
        );
      }
      return const GuidedMethodGuide(
        methodKey: 'largeNumbers:order',
        methodLabel: 'Große Zahlen ordnen',
        nudge:
            'Vergleiche die Zahlen von links nach rechts und entscheide an der ersten unterschiedlichen Stelle.',
        steps: [
          GuidedMethodStep(
            title: 'Paarweise vergleichen',
            instruction:
                'Beginne mit der höchsten Stelle. Erst wenn sie gleich ist, gehst du eine Stelle nach rechts.',
          ),
          GuidedMethodStep(
            title: 'Reihenfolge bilden',
            instruction:
                'Setze danach die kleinste Zahl zuerst und ordne die übrigen entsprechend ein.',
          ),
        ],
      );
    }

    if (taskKey.startsWith('large:neighbor:')) {
      return const GuidedMethodGuide(
        methodKey: 'largeNumbers:neighbor',
        methodLabel: 'Nachbarzahl finden',
        nudge: 'Nachfolger bedeutet genau 1 weiter, Vorgänger genau 1 zurück.',
        steps: [
          GuidedMethodStep(
            title: 'Richtung klären',
            instruction:
                'Entscheide zuerst, ob du einen Schritt vorwärts oder rückwärts gehst.',
          ),
          GuidedMethodStep(
            title: 'Genau einen Schritt gehen',
            instruction: 'Verändere die Zahl anschließend nur um 1.',
          ),
        ],
      );
    }

    if (taskKey.startsWith('large:word:')) {
      final values = _numbers(taskKey);
      final number = values.isEmpty ? null : values.last;
      if (number != null) {
        final suffix = number % 100;
        final tens = suffix ~/ 10;
        final ones = suffix % 10;
        if (tens >= 2 && ones > 0 && tens != ones) {
          final suffixWord = GermanNumberWords.spell(suffix);
          final correct = '$tens Zehner und $ones Einer';
          final rawChoices = <String>[
            correct,
            '$ones Zehner und $tens Einer',
            '$tens Zehner und $tens Einer',
            '$ones Zehner und $ones Einer',
          ];
          final shift = number % rawChoices.length;
          final choices = <String>[
            ...rawChoices.skip(shift),
            ...rawChoices.take(shift),
          ];
          return GuidedMethodGuide(
            methodKey: 'largeNumbers:numberWord',
            methodLabel: 'Zahlwort lesen',
            nudge:
                'Achte beim letzten zweistelligen Wortteil besonders auf die deutsche Reihenfolge von Einern und Zehnern.',
            steps: [
              GuidedMethodStep(
                title: 'Einer und Zehner entschlüsseln',
                instruction:
                    'Bestimme nur die beiden letzten Stellen. Die übrigen Stellenwertgruppen brauchst du erst danach.',
                question:
                    'Im Wortteil „$suffixWord“: Welche Zuordnung zu Zehnern und Einern ist richtig?',
                choices: choices,
                correctChoice: choices.indexOf(correct),
                evidenceKey: 'numberWordTensOnes',
                evidenceCompetency: MicroCompetencyId.numberWordReading,
                evidenceWeight: 0.40,
              ),
              GuidedMethodStep(
                title: 'Übrige Stellenwertgruppen ergänzen',
                instruction:
                    'Im Deutschen wird bei $suffixWord der Einer vor dem Zehner gesprochen. Ergänze danach Hunderter, Tausender und weitere Gruppen.',
              ),
              const GuidedMethodStep(
                title: 'Gesamte Zahl zuordnen',
                instruction:
                    'Setze erst am Ende alle Stellenwertgruppen zur vollständigen Zahl oder zum vollständigen Zahlwort zusammen.',
              ),
            ],
          );
        }
      }
      return const GuidedMethodGuide(
        methodKey: 'largeNumbers:numberWord',
        methodLabel: 'Zahlwort lesen',
        nudge:
            'Zerlege die Zahl gedanklich in Tausender, Hunderter, Zehner und Einer.',
        steps: [
          GuidedMethodStep(
            title: 'Stellenwertgruppen erkennen',
            instruction:
                'Lies zuerst Millionen- und Tausendergruppen, danach Hunderter, Zehner und Einer.',
          ),
          GuidedMethodStep(
            title: 'Zusammensetzen',
            instruction:
                'Verbinde die Stellenwertgruppen erst am Ende zur vollständigen Zahl.',
          ),
        ],
      );
    }

    return const GuidedMethodGuide(
      methodKey: 'largeNumbers:placeValue',
      methodLabel: 'Große Zahlen',
      nudge:
          'Lies große Zahlen von links nach rechts und orientiere dich an den Stellenwerten.',
      steps: [
        GuidedMethodStep(
          title: 'Stellenwerte ansehen',
          instruction:
              'Beginne links bei der größten Stelle und arbeite dich nach rechts vor.',
        ),
        GuidedMethodStep(
          title: 'Aufgabe beantworten',
          instruction:
              'Nutze nur die Stellenwerte, die für die konkrete Frage gebraucht werden.',
        ),
      ],
    );
  }

  static int _firstDifferentPlace(int a, int b) {
    var place = 1;
    var largest = max(a, b);
    while (largest >= 10) {
      place *= 10;
      largest ~/= 10;
    }
    while (place > 1 && (a ~/ place) % 10 == (b ~/ place) % 10) {
      place ~/= 10;
    }
    return place;
  }

  static List<String> _largePlaceChoices(int a, int b) {
    var highest = 1;
    var largest = max(a, b);
    while (largest >= 10) {
      highest *= 10;
      largest ~/= 10;
    }
    final values = <String>[];
    for (var place = highest; place >= 1; place ~/= 10) {
      values.add(_largePlaceLabel(place));
      if (place == 1) break;
    }
    return values;
  }

  static String _largePlaceLabel(int place) => switch (place) {
        1000000 => 'Millionenstelle',
        100000 => 'Hunderttausenderstelle',
        10000 => 'Zehntausenderstelle',
        1000 => 'Tausenderstelle',
        100 => 'Hunderterstelle',
        10 => 'Zehnerstelle',
        _ => 'Einerstelle',
      };
  static GuidedMethodGuide _minuteSecondConversion(String key) {
    final parts = key.split(':');
    if (!key.startsWith('time:seconds:') || parts.length < 4) {
      return const GuidedMethodGuide(
        methodKey: 'measure:minuteSecond',
        methodLabel: 'Minuten und Sekunden',
        nudge:
            'Prüfe zuerst die feste Beziehung zwischen Minuten und Sekunden.',
        steps: [
          GuidedMethodStep(
            title: 'Einheitenbeziehung erkennen',
            instruction:
                'Überlege, wie viele Sekunden zu genau einer Minute gehören.',
          ),
          GuidedMethodStep(
            title: 'Richtung beachten',
            instruction:
                'Entscheide danach, ob du mit 60 multiplizieren oder durch 60 teilen musst.',
          ),
        ],
      );
    }

    final direction = parts[2];
    final value = int.tryParse(parts.last);
    const choices = [
      '1 min = 6 s',
      '1 min = 60 s',
      '1 min = 100 s',
    ];
    final toSeconds = direction == 'min-to-sec';
    final calculationHint = value == null
        ? (toSeconds
            ? 'Von Minuten zu Sekunden wird mit 60 multipliziert.'
            : 'Von Sekunden zu Minuten wird durch 60 geteilt.')
        : (toSeconds
            ? '$value × 60 ergibt die Anzahl der Sekunden.'
            : '$value ÷ 60 ergibt die Anzahl der Minuten.');

    return GuidedMethodGuide(
      methodKey: 'measure:minuteSecond',
      methodLabel: 'Minuten und Sekunden',
      nudge:
          'Bestimme zuerst die feste Beziehung zwischen Minute und Sekunde.',
      steps: [
        const GuidedMethodStep(
          title: 'Minuten-Sekunden-Beziehung erkennen',
          instruction:
              'Denke an genau eine volle Minute und entscheide, welche Beziehung stimmt.',
          question: 'Welche Beziehung zwischen Minuten und Sekunden stimmt?',
          choices: choices,
          correctChoice: 1,
          evidenceKey: 'minuteSecondRelation',
          evidenceCompetency: MicroCompetencyId.secondsConversion,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Umrechnungsrichtung anwenden',
          instruction: calculationHint,
        ),
      ],
    );
  }

  static GuidedMethodGuide _measurementCalculationGuide(
    String taskKey,
  ) {
    final addition = taskKey.startsWith('measure:add:');
    final subtraction = taskKey.startsWith('measure:subtract:');

    if (!addition && !subtraction) {
      return const GuidedMethodGuide(
        methodKey: 'measure:calculationPlan',
        methodLabel: 'Längenaufgabe zuerst als Rechenplan lesen',
        nudge:
            'Prüfe zuerst, ob gleichartige Längen zusammengefügt werden oder ob von einer ganzen Länge ein Stück weggenommen wird.',
        steps: [
          GuidedMethodStep(
            title: 'Situation erkennen',
            instruction:
                'Gleiche Einheiten darfst du direkt miteinander verrechnen. Entscheide zuerst, was mit den Längen passiert.',
          ),
        ],
      );
    }

    final numbers = _numbers(taskKey);
    final shift = numbers.fold<int>(0, (sum, value) => sum + value) % 2;
    final rawChoices = <String>['Plus (+)', 'Minus (−)'];
    final choices = <String>[
      ...rawChoices.skip(shift),
      ...rawChoices.take(shift),
    ];
    final correct = addition ? 'Plus (+)' : 'Minus (−)';
    final calculation = numbers.length >= 2
        ? addition
            ? '${numbers[numbers.length - 2]} + ${numbers.last}'
            : '${numbers[numbers.length - 2]} − ${numbers.last}'
        : null;

    return GuidedMethodGuide(
      methodKey: 'measure:calculationPlan',
      methodLabel: 'Längenaufgabe zuerst als Rechenplan lesen',
      nudge:
          'Überlege zuerst: Werden gleichartige Längen zusammengefügt, oder wird von einer ganzen Länge ein Stück weggenommen?',
      steps: [
        GuidedMethodStep(
          title: 'Rechenart erkennen',
          instruction:
              'Entscheide vor dem Rechnen, welche Veränderung mit der Länge beschrieben wird.',
          question: 'Welche Rechenart passt zu dieser Längensituation?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'measureOperationChoice',
          evidenceCompetency: MicroCompetencyId.measurementCalculation,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Längen verrechnen',
          instruction: calculation == null
              ? 'Rechne jetzt mit den beiden Längen in derselben Einheit.'
              : 'Rechne jetzt $calculation. Die Einheit cm bleibt erhalten.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _unitConversion(String key) {
    final relation = _unitRelationForKey(key);
    if (relation == null) {
      return const GuidedMethodGuide(
        methodKey: 'measure:unitLadder',
        methodLabel: 'Einheitenleiter',
        nudge: 'Welche Einheit hast du – und zu welcher Einheit willst du?',
        steps: [
          GuidedMethodStep(
            title: 'Start markieren',
            instruction: 'Markiere die Ausgangseinheit.',
          ),
          GuidedMethodStep(
            title: 'Ziel markieren',
            instruction: 'Markiere die gesuchte Einheit.',
          ),
          GuidedMethodStep(
            title: 'Schrittweise umwandeln',
            instruction:
                'Nutze die bekannte Beziehung zwischen den beiden Einheiten.',
          ),
        ],
      );
    }

    final choices = relation.choices;
    return GuidedMethodGuide(
      methodKey: 'measure:unitLadder',
      methodLabel: 'Einheitenleiter',
      nudge:
          'Bestimme zuerst die feste Beziehung zwischen ${relation.startUnit} und ${relation.targetUnit}.',
      steps: [
        GuidedMethodStep(
          title: 'Einheitenbeziehung erkennen',
          instruction:
              'Lies Ausgangs- und Zieleinheit genau. Entscheide erst über ihre Beziehung, bevor du den Zahlenwert veränderst.',
          question: 'Welche Beziehung zwischen den Einheiten stimmt?',
          choices: choices,
          correctChoice: choices.indexOf(relation.correctRelation),
          evidenceKey: 'unitRelation',
          evidenceCompetency: MicroCompetencyId.unitConversion,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Zahlenwert passend verändern',
          instruction: relation.calculationHint,
        ),
      ],
    );
  }

  static ({
    String startUnit,
    String targetUnit,
    String correctRelation,
    List<String> choices,
    String calculationHint,
  })? _unitRelationForKey(String key) {
    final value = int.tryParse(key.split(':').last);

    final length=LengthConversionGiven.fromTaskKey(key);
    if(length!=null && key.startsWith('measure:convert:')){
      final large=length.dividing?length.to:length.from;
      final small=length.dividing?length.from:length.to;
      return (
        startUnit:length.from,targetUnit:length.to,
        correctRelation:'1 $large = ${length.factor} $small',
        choices:[
          '1 $large = ${length.factor~/10} $small',
          '1 $large = ${length.factor} $small',
          '1 $large = ${length.factor*10} $small',
        ],
        calculationHint:'${length.source} ${length.operation} ${length.factor} = ? ${length.to}',
      );
    }
    if (key.startsWith('length:m:')) {
      return (
        startUnit: 'm',
        targetUnit: 'cm',
        correctRelation: '1 m = 100 cm',
        choices: const [
          '1 m = 10 cm',
          '1 m = 100 cm',
          '1 m = 1000 cm',
        ],
        calculationHint: value == null
            ? 'Von m zu cm wird der Zahlenwert mit 100 multipliziert.'
            : '$value × 100 ergibt den Zahlenwert in cm.',
      );
    }
    if (key.startsWith('length:km:')) {
      return (
        startUnit: 'km',
        targetUnit: 'm',
        correctRelation: '1 km = 1000 m',
        choices: const [
          '1 km = 100 m',
          '1 km = 1000 m',
          '1 km = 10000 m',
        ],
        calculationHint: value == null
            ? 'Von km zu m wird der Zahlenwert mit 1000 multipliziert.'
            : '$value × 1000 ergibt den Zahlenwert in m.',
      );
    }
    if (key.startsWith('length:cm-mm:')) {
      return (
        startUnit: 'cm',
        targetUnit: 'mm',
        correctRelation: '1 cm = 10 mm',
        choices: const [
          '1 cm = 1 mm',
          '1 cm = 10 mm',
          '1 cm = 100 mm',
        ],
        calculationHint: value == null
            ? 'Von cm zu mm wird der Zahlenwert mit 10 multipliziert.'
            : '$value × 10 ergibt den Zahlenwert in mm.',
      );
    }
    final conversion=UnitConversionGiven.fromTaskKey(key);
    if(conversion!=null&&conversion is! LengthConversionGiven&&conversion.dimension!='Zeit'&&conversion.dimension!='Geld'){
      return (
        startUnit:conversion.from,targetUnit:conversion.to,
        correctRelation:'1 ${conversion.from} = ${conversion.factor} ${conversion.to}',
        choices:[
          '1 ${conversion.from} = 100 ${conversion.to}',
          '1 ${conversion.from} = 1000 ${conversion.to}',
          '1 ${conversion.from} = 10000 ${conversion.to}',
        ],
        calculationHint:'${conversion.source} × ${conversion.factor} = ? ${conversion.to}',
      );
    }
    if (key.startsWith('money:euro:')) {
      return (
        startUnit: '€',
        targetUnit: 'ct',
        correctRelation: '1 € = 100 ct',
        choices: const [
          '1 € = 10 ct',
          '1 € = 100 ct',
          '1 € = 1000 ct',
        ],
        calculationHint: value == null
            ? 'Von Euro zu Cent wird der Zahlenwert mit 100 multipliziert.'
            : '$value × 100 ergibt den Zahlenwert in Cent.',
      );
    }
    if (key.startsWith('time:min:') && !key.startsWith('time:seconds:')) {
      return (
        startUnit: 'min',
        targetUnit: 'h',
        correctRelation: '1 h = 60 min',
        choices: const [
          '1 h = 30 min',
          '1 h = 60 min',
          '1 h = 100 min',
        ],
        calculationHint: value == null
            ? 'Teile die Minuten durch 60, um die Anzahl ganzer Stunden zu erhalten.'
            : '$value ÷ 60 ergibt die Anzahl ganzer Stunden.',
      );
    }
    return null;
  }

  static GuidedMethodGuide _fraction(String key, int expected) {
    final parts = key.split(':');
    if (key == 'fraction:time') {
      return const GuidedMethodGuide(
        methodKey: 'fraction:time-quarter',
        methodLabel: 'Eine Stunde in Viertel teilen',
        nudge: 'Eine Stunde hat 60 Minuten. Teile diese 60 Minuten zuerst in 4 gleich große Viertel.',
        steps: [
          GuidedMethodStep(
            title: 'Wert eines Viertels',
            instruction: 'Teile die 60 Minuten gleichmäßig. Bestimme den Wert eines Viertels selbst.',
            question: 'In wie viele gleich große Teile wird eine Stunde geteilt?',
            choices: ['2','3','4','5'], correctChoice:2,
          ),
          GuidedMethodStep(
            title: 'Drei Viertel zusammensetzen',
            instruction: 'Multipliziere deinen Viertelwert mit drei. Prüfe deinen eigenen Minutenbetrag.',
          ),
        ],
      );
    }
    if (key == 'fraction:volume') {
      return const GuidedMethodGuide(
        methodKey: 'fraction:liter-quarter',
        methodLabel: 'Einen Liter in Viertel teilen',
        nudge: 'Ein Liter sind 1000 ml. Teile 1000 ml zuerst in 4 gleich große Viertel.',
        steps: [
          GuidedMethodStep(
            title: 'Liter in vier gleiche Teile',
            instruction: 'Teile die 1000 ml gleichmäßig.',
            question: 'In wie viele gleich große Teile wird ein Liter geteilt?',
            choices: ['2','3','4','5'],correctChoice:2,
          ),
          GuidedMethodStep(
            title: 'Ein Viertel ablesen',
            instruction: 'Bestimme den Milliliterwert eines Viertels selbst und prüfe deine Rechnung.',
          ),
        ],
      );
    }
    if (key.startsWith('fraction:parts:') && parts.length >= 5) {
      final numerator = int.tryParse(parts[2]);
      final denominator = int.tryParse(parts[3]);
      final whole = int.tryParse(parts[4]);
      if (numerator != null &&
          denominator != null &&
          whole != null &&
          denominator > 1 &&
          numerator > 0 &&
          numerator < denominator &&
          whole % denominator == 0) {
        final partSize = whole ~/ denominator;
        final choices = _numberChoices(
          partSize,
          maxValue: max(12, partSize + 4),
        );
        return GuidedMethodGuide(
          methodKey: 'fraction:equalParts',
          methodLabel: 'Gleich große Teile',
          nudge:
              'Teile $whole zuerst in $denominator wirklich gleich große Teile.',
          steps: [
            GuidedMethodStep(
              title: 'Einen gleich großen Teil bestimmen',
              instruction:
                  '$whole wird auf $denominator gleich große Teile verteilt.',
              question:
                  'Wie groß ist genau 1 von $denominator gleich großen Teilen?',
              choices: choices,
              correctChoice: choices.indexOf('$partSize'),
              evidenceKey: 'equalPartSize',
              evidenceCompetency: MicroCompetencyId.fractionEqualParts,
              evidenceWeight: 0.40,
            ),
            GuidedMethodStep(
              title: 'Gesuchte Teile zusammensetzen',
              instruction:
                  '$numerator Teile mit je $partSize ergeben $numerator × $partSize = $expected.',
            ),
          ],
        );
      }
    }

    return GuidedMethodGuide(
      methodKey: 'fraction:equalParts',
      methodLabel: 'Gleich große Teile',
      nudge: 'Wie viele gleich große Teile hat das Ganze?',
      steps: [
        const GuidedMethodStep(
          title: 'Ganzes erkennen',
          instruction: 'Bestimme zuerst die gesamte Menge.',
        ),
        const GuidedMethodStep(
          title: 'Gleichmäßig teilen',
          instruction:
              'Der Nenner sagt, in wie viele gleich große Teile das Ganze zerlegt wird.',
        ),
        GuidedMethodStep(
          title: 'Gesuchten Anteil nehmen',
          instruction: 'Bestimme anschließend den gefragten Bruchteil.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _calendarDateGuide(String key) {
    final numbers = _numbers(key);
    final addDays = numbers.isEmpty ? null : numbers.last;
    const choices = <String>[
      '3 Tage',
      '1 Woche',
      '1 Woche + 3 Tage',
      '2 Wochen',
    ];
    final correct = switch (addDays) {
      3 => '3 Tage',
      7 => '1 Woche',
      10 => '1 Woche + 3 Tage',
      14 => '2 Wochen',
      _ => null,
    };

    return GuidedMethodGuide(
      methodKey: 'calendar:week-remainder',
      methodLabel: 'Kalendersprung in Wochen und Resttage zerlegen',
      nudge:
          'Plane zuerst den Sprung: Nutze ganze Wochen und danach mögliche Resttage.',
      steps: [
        GuidedMethodStep(
          title: 'Kalendersprung zerlegen',
          instruction:
              'Zerlege die Anzahl der Tage zuerst in ganze Wochen und Resttage. Bestimme das Zieldatum noch nicht.',
          question: addDays == null
              ? null
              : 'Wie zerlegst du den Sprung um $addDays Tage sinnvoll?',
          choices: addDays == null ? const <String>[] : choices,
          correctChoice:
              correct == null ? null : choices.indexOf(correct),
          evidenceKey:
              correct == null ? null : 'calendarWeekRemainder',
          evidenceCompetency:
              correct == null ? null : MicroCompetencyId.calendarDate,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Vom Startdatum weitergehen',
          instruction:
              'Gehe anschließend die geplanten Wochen und Resttage im Kalender weiter und lies erst dann das Zieldatum ab.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _timeDuration(String key) {
    final conversion=UnitConversionGiven.fromTaskKey(key);
    if(conversion!=null&&conversion.dimension=='Zeit'){
      return GuidedMethodGuide(
        methodKey:'time:timeline',
        methodLabel:'Zeiteinheiten in gleich große Abschnitte gliedern',
        nudge:'Prüfe die feste Beziehung zwischen den Zeiteinheiten. Zeit folgt nicht einem allgemeinen Zehnersystem.',
        steps:[
          GuidedMethodStep(
            title:'Eine Referenzeinheit betrachten',
            instruction:'Prüfe, wie die Ausgangseinheit und die Zieleinheit zusammenhängen.',
          ),
          GuidedMethodStep(
            title:'Eigene Umrechnung',
            instruction:'Nutze die feste Beziehung, um die gegebene Zahl in die gesuchte Einheit umzurechnen. Bestimme das Ergebnis selbst.',
          ),
        ],
      );
    }
    final parts = key.split(':');
    if (!key.startsWith('duration:') ||
        key.startsWith('duration:weeks:') ||
        key.startsWith('duration:days:') ||
        parts.length < 3) {
      return const GuidedMethodGuide(
        methodKey: 'time:timeline',
        methodLabel: 'Zeitlinie',
        nudge: 'Markiere Start und Ende und gehe in passenden Zeit-Etappen.',
        steps: [
          GuidedMethodStep(
            title: 'Start markieren',
            instruction: 'Markiere die Startzeit.',
          ),
          GuidedMethodStep(
            title: 'Passende Etappen wählen',
            instruction:
                'Nutze volle oder halbe Stunden nur dann als Zwischenstopp, wenn sie auf dem Weg liegen.',
          ),
          GuidedMethodStep(
            title: 'Etappen addieren',
            instruction: 'Zähle die Minuten aller Etappen zusammen.',
          ),
        ],
      );
    }

    final start = int.tryParse(parts[1]);
    final duration = int.tryParse(parts[2]);
    if (start == null || duration == null) {
      return const GuidedMethodGuide(
        methodKey: 'time:timeline',
        methodLabel: 'Zeitlinie',
        nudge: 'Markiere Start und Ende und gehe in passenden Zeit-Etappen.',
        steps: [
          GuidedMethodStep(
            title: 'Start markieren',
            instruction: 'Markiere die Startzeit.',
          ),
          GuidedMethodStep(
            title: 'Ende markieren',
            instruction: 'Markiere die Endzeit.',
          ),
          GuidedMethodStep(
            title: 'Zeitstücke addieren',
            instruction: 'Addiere die Zeitstücke zwischen Start und Ende.',
          ),
        ],
      );
    }

    final end = start + duration;
    final minute = start % 60;
    final nextFullHour = ((start ~/ 60) + 1) * 60;
    final crossesFullHour = minute != 0 && nextFullHour < end;

    if (!crossesFullHour) {
      final startLabel = _clockMinutes(start);
      final endLabel = _clockMinutes(end);
      final message = minute == 0
          ? '$startLabel Uhr ist schon eine volle Stunde. Ein 0-Minuten-Zwischenschritt ist nicht nötig.'
          : end == nextFullHour
              ? 'Die Zeitspanne endet genau um $endLabel Uhr. Zähle direkt bis zur vollen Stunde.'
              : 'Start und Ende liegen vor der nächsten vollen Stunde. Zähle die Minuten direkt von $startLabel bis $endLabel.';
      return GuidedMethodGuide(
        methodKey: 'time:timeline',
        methodLabel: 'Zeitlinie',
        nudge: message,
        steps: [
          GuidedMethodStep(
            title: 'Start und Ende markieren',
            instruction: '$startLabel Uhr → $endLabel Uhr.',
          ),
          const GuidedMethodStep(
            title: 'Direkte Zeitspanne',
            instruction:
                'Hier brauchst du keinen künstlichen Zwischenstopp an einer vollen Stunde.',
          ),
          GuidedMethodStep(
            title: 'Minuten bestimmen',
            instruction: 'Die gesamte Zeitspanne beträgt $duration Minuten.',
          ),
        ],
      );
    }

    final firstPart = nextFullHour - start;
    final rest = end - nextFullHour;
    final firstChoices = _numberChoices(firstPart, maxValue: 60);

    return GuidedMethodGuide(
      methodKey: 'time:timeline',
      methodLabel: 'Zeitlinie',
      nudge:
          'Gehe zuerst von ${_clockMinutes(start)} Uhr bis ${_clockMinutes(nextFullHour)} Uhr.',
      steps: [
        GuidedMethodStep(
          title: 'Bis zur vollen Stunde',
          instruction:
              'Der erste Zeitabschnitt geht von ${_clockMinutes(start)} Uhr bis ${_clockMinutes(nextFullHour)} Uhr.',
          question:
              'Wie viele Minuten sind es bis ${_clockMinutes(nextFullHour)} Uhr?',
          choices: firstChoices,
          correctChoice: firstChoices.indexOf('$firstPart'),
          evidenceKey: 'minutesToNextHour',
          evidenceCompetency: MicroCompetencyId.timeDuration,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Von der vollen Stunde bis zum Ende',
          instruction:
              'Von ${_clockMinutes(nextFullHour)} Uhr bis ${_clockMinutes(end)} Uhr sind es noch $rest Minuten.',
        ),
        GuidedMethodStep(
          title: 'Zeitstücke addieren',
          instruction: '$firstPart + $rest = $duration Minuten.',
        ),
      ],
    );
  }

  static String _clockMinutes(int value) {
    final normalized = value % (24 * 60);
    final hour = normalized ~/ 60;
    final minute = normalized % 60;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  static GuidedMethodGuide _figureClassificationGuide(String key) {
    final numbers = _numbers(key);
    final variant = numbers.isEmpty ? null : numbers.first;
    final family = switch (variant) {
      0 || 1 => 'Viereck',
      2 || 3 => 'Dreieck',
      _ => null,
    };
    const choices = <String>['Dreieck', 'Viereck'];

    return GuidedMethodGuide(
      methodKey: 'geometry:figure-family',
      methodLabel: 'Grundfamilie erkennen, dann genauer einordnen',
      nudge:
          'Ordne die Figur zuerst nur nach der Anzahl ihrer Seiten als Dreieck oder Viereck ein.',
      steps: [
        GuidedMethodStep(
          title: 'Grundfamilie bestimmen',
          instruction:
              'Achte zuerst nur auf die Seitenzahl: Gehört die beschriebene Figur zur Familie der Dreiecke oder der Vierecke? Bestimme die genaue Unterklasse noch nicht.',
          question: family == null
              ? null
              : 'Zu welcher Grundfamilie gehört die beschriebene Figur?',
          choices: family == null ? const <String>[] : choices,
          correctChoice:
              family == null ? null : choices.indexOf(family),
          evidenceKey: family == null ? null : 'figureSideFamily',
          evidenceCompetency: family == null
              ? null
              : MicroCompetencyId.figureClassification,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Eigenschaften genauer prüfen',
          instruction:
              'Prüfe anschließend Seitenlängen und Winkel innerhalb dieser Grundfamilie und wähle erst dann die genaue Figurenklasse.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _rightAngleGuide(String key) {
    final relation = key.contains(':smaller:')
        ? 'smaller'
        : key.contains(':larger:')
            ? 'larger'
            : key.contains(':equal:') || key.contains(':right:')
                ? 'equal'
                : null;
    const choices = <String>[
      'kleiner als ein rechter Winkel',
      'genau so groß wie ein rechter Winkel',
      'größer als ein rechter Winkel',
    ];
    final correctChoice = switch (relation) {
      'smaller' => 0,
      'equal' => 1,
      'larger' => 2,
      _ => null,
    };

    return GuidedMethodGuide(
      methodKey: 'geometry:right-angle-reference',
      methodLabel: 'Mit der Rechteck-Ecke vergleichen, dann benennen',
      nudge:
          'Nutze die Ecke eines Rechtecks als Referenz. Vergleiche zuerst nur die Größe des Winkels.',
      steps: [
        GuidedMethodStep(
          title: 'Mit dem rechten Winkel vergleichen',
          instruction:
              'Entscheide zuerst, ob der Winkel kleiner, genau so groß oder größer als eine Rechteck-Ecke ist. Benenne die Winkelart noch nicht.',
          question: correctChoice == null
              ? null
              : 'Wie groß ist der Winkel im Vergleich zu einem rechten Winkel?',
          choices: correctChoice == null ? const <String>[] : choices,
          correctChoice: correctChoice,
          evidenceKey:
              correctChoice == null ? null : 'angleReferenceRelation',
          evidenceCompetency:
              correctChoice == null ? null : MicroCompetencyId.rightAngle,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Winkelart benennen',
          instruction:
              'Ordne erst jetzt zu: kleiner → spitzer Winkel, gleich → rechter Winkel, größer → stumpfer Winkel.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _cubeNetLocalFoldGuide(String key) {
    final opposite = key.contains(':local:opposite:');
    final adjacent = key.contains(':local:adjacent:');
    const choices = <String>[
      'A und C liegen sich gegenüber',
      'A und C sind Nachbarflächen',
    ];
    final correctChoice = opposite
        ? 0
        : adjacent
            ? 1
            : null;

    return GuidedMethodGuide(
      methodKey: 'cube-net:local-face-relation',
      methodLabel: 'Drei Flächen falten, dann das ganze Netz prüfen',
      nudge:
          'Betrachte zuerst nur A–B–C. Lass B liegen und klappe A und C an ihren gemeinsamen Kanten mit B hoch.',
      steps: [
        GuidedMethodStep(
          title: 'A–B–C lokal falten',
          instruction:
              'Ignoriere zunächst die drei übrigen Quadrate. B bleibt liegen. Klappe nur A und C an B hoch und entscheide, wie A und C danach zueinander liegen.',
          question: correctChoice == null
              ? null
              : 'Wie liegen A und C nach diesem lokalen Falten zueinander?',
          choices: correctChoice == null ? const <String>[] : choices,
          correctChoice: correctChoice,
          evidenceKey:
              correctChoice == null ? null : 'cubeNetLocalFaceRelation',
          evidenceCompetency: correctChoice == null
              ? null
              : MicroCompetencyId.cubeNetFoldability,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Ganzes Netz prüfen',
          instruction:
              'Prüfe erst danach auch die übrigen drei Quadrate. Beim fertigen Würfel darf keine Fläche doppelt belegt werden.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _symmetryAxisGuide(String key) {
    final numbers = _numbers(key);
    final shape = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final candidate = numbers.isNotEmpty ? numbers.last : null;
    if (shape == null ||
        candidate == null ||
        shape < 0 ||
        shape > 3 ||
        candidate < 0 ||
        candidate > 1) {
      return const GuidedMethodGuide(
        methodKey: 'symmetry:candidate-axis',
        methodLabel: 'Eine Achse prüfen, dann alle Achsen finden',
        nudge:
            'Prüfe zuerst eine vorgeschlagene Linie: Würden beim Falten zwei spiegelgleiche Hälften aufeinanderliegen?',
        steps: [
          GuidedMethodStep(
            title: 'Kandidatenachse prüfen',
            instruction:
                'Prüfe zuerst eine vorgeschlagene Linie auf Spiegelgleichheit.',
          ),
          GuidedMethodStep(
            title: 'Alle möglichen Achsen finden',
            instruction:
                'Suche anschließend systematisch alle Linien, die zwei spiegelgleiche Hälften erzeugen, und zähle erst dann die Gesamtzahl.',
          ),
        ],
      );
    }

    final shapeName = const [
      'Quadrat',
      'Rechteck',
      'gleichseitigen Dreieck',
      'gleichschenkligen Dreieck',
    ][shape];
    final lineDescription = switch (shape) {
      0 => candidate == 0
          ? 'eine Diagonale von einer Ecke zur gegenüberliegenden Ecke'
          : 'eine Linie von einer Ecke zur Mitte einer benachbarten Seite',
      1 => candidate == 0
          ? 'eine Mittellinie durch die Mittelpunkte zweier gegenüberliegender Seiten'
          : 'eine Diagonale von einer Ecke zur gegenüberliegenden Ecke',
      2 => candidate == 0
          ? 'eine Linie von einer Ecke zur Mitte der gegenüberliegenden Seite'
          : 'eine Linie parallel zu einer Seite durch das Innere',
      _ => candidate == 0
          ? 'eine Linie von der Spitze zur Mitte der Grundseite'
          : 'eine Linie von einer Basisecke zur Mitte der gegenüberliegenden gleich langen Seite',
    };
    const choices = <String>[
      'Ja, sie teilt die Figur spiegelgleich',
      'Nein, sie ist keine Symmetrieachse',
    ];

    return GuidedMethodGuide(
      methodKey: 'symmetry:candidate-axis',
      methodLabel: 'Eine Achse prüfen, dann alle Achsen finden',
      nudge:
          'Prüfe zuerst eine vorgeschlagene Linie: Würden beim Falten zwei spiegelgleiche Hälften aufeinanderliegen?',
      steps: [
        GuidedMethodStep(
          title: 'Kandidatenachse prüfen',
          instruction:
              'Prüfe beim $shapeName zuerst $lineDescription. Zähle die Symmetrieachsen noch nicht.',
          question: 'Ist diese vorgeschlagene Linie eine Symmetrieachse?',
          choices: choices,
          correctChoice: candidate == 0 ? 0 : 1,
          evidenceKey: 'candidateSymmetryAxis',
          evidenceCompetency: MicroCompetencyId.symmetryAxes,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Alle möglichen Achsen finden',
          instruction:
              'Suche anschließend systematisch alle Linien, die zwei spiegelgleiche Hälften erzeugen, und zähle erst dann die Gesamtzahl.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _planRouteGuide(String key) {
    final parts = key.split(':');
    final firstToken = parts.length >= 4 ? parts[2] : null;
    final firstLength = parts.length >= 4 ? int.tryParse(parts[3]) : null;

    String? directionLabel(String? token) => switch (token) {
          'right' => 'nach rechts',
          'up' => 'nach oben',
          'left' => 'nach links',
          'down' => 'nach unten',
          _ => null,
        };
    String? oppositeLabel(String? token) => switch (token) {
          'right' => 'nach links',
          'left' => 'nach rechts',
          'up' => 'nach unten',
          'down' => 'nach oben',
          _ => null,
        };

    final label = directionLabel(firstToken);
    final opposite = oppositeLabel(firstToken);
    final valid = label != null &&
        opposite != null &&
        firstLength != null &&
        firstLength > 0;

    if (!valid) {
      return const GuidedMethodGuide(
        methodKey: 'plan-route:first-segment',
        methodLabel: 'Pfeilroute abschnittsweise lesen',
        nudge:
            'Lies den Pfeilplan von links nach rechts und beschreibe jeden Block einzeln.',
        steps: [
          GuidedMethodStep(
            title: 'Ersten Pfeilblock lesen',
            instruction:
                'Bestimme beim ersten Block zuerst Richtung und Anzahl der Pfeile.',
          ),
          GuidedMethodStep(
            title: 'Zweiten Block ergänzen',
            instruction:
                'Lies danach den zweiten Block und setze beide Wegabschnitte in der richtigen Reihenfolge zusammen.',
          ),
        ],
      );
    }

    final correct = '$firstLength Felder $label';
    final choices = <String>[
      correct,
      '$firstLength Felder $opposite',
      '${firstLength + 1} Felder $label',
    ];

    return GuidedMethodGuide(
      methodKey: 'plan-route:first-segment',
      methodLabel: 'Pfeilroute abschnittsweise lesen',
      nudge:
          'Lies noch nicht die ganze Route. Betrachte zuerst nur den Pfeilblock links vom Trennstrich.',
      steps: [
        GuidedMethodStep(
          title: 'Ersten Pfeilblock lesen',
          instruction:
              'Bestimme nur beim ersten Pfeilblock Richtung und Anzahl. Den zweiten Block lässt du zunächst weg.',
          question: 'Wie lautet der erste Wegabschnitt?',
          choices: choices,
          correctChoice: 0,
          evidenceKey: 'firstRouteSegment',
          evidenceCompetency: MicroCompetencyId.planDirections,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Ganze Route zusammensetzen',
          instruction:
              'Lies jetzt den zweiten Pfeilblock und beschreibe anschließend beide Abschnitte in der gezeigten Reihenfolge.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _scaleGuide(String key) {
    final numbers = _numbers(key);
    final metersPerCentimeter =
        numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final planCentimeters = numbers.isNotEmpty ? numbers.last : null;
    const choices = <String>[
      'Planlänge × Meter pro Zentimeter',
      'Planlänge + Meter pro Zentimeter',
      'Meter pro Zentimeter ÷ Planlänge',
    ];
    final valid =
        metersPerCentimeter != null && planCentimeters != null;

    return GuidedMethodGuide(
      methodKey: 'scale:operation-choice',
      methodLabel: 'Zuordnung lesen, dann maßstäblich hochrechnen',
      nudge:
          'Lies zuerst die Zuordnung für 1 cm. Entscheide danach, mit welcher Rechenoperation du mehrere Zentimeter hochrechnest.',
      steps: [
        GuidedMethodStep(
          title: 'Rechenoperation wählen',
          instruction: !valid
              ? 'Entscheide zuerst, welche Rechenoperation zur Maßstabszuordnung passt.'
              : '1 cm im Plan entspricht $metersPerCentimeter m in Wirklichkeit. Für $planCentimeters cm brauchst du dieselbe Menge $planCentimeters-mal. Wähle zuerst nur die passende Rechenoperation.',
          question: valid
              ? 'Welcher Rechenweg führt von der Planlänge zur echten Strecke?'
              : null,
          choices: valid ? choices : const <String>[],
          correctChoice: valid ? 0 : null,
          evidenceKey: valid ? 'scaleOperationChoice' : null,
          evidenceCompetency:
              valid ? MicroCompetencyId.scale : null,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Echte Strecke berechnen',
          instruction: !valid
              ? 'Berechne anschließend mit der gewählten Operation die reale Strecke.'
              : 'Rechne erst jetzt: $planCentimeters × $metersPerCentimeter und gib die echte Strecke in Metern an.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _geometryRelationsGuide(String key) {
    if (key.startsWith('geomrel:lines:')) {
      final parallel = key.contains(':parallel:');
      return GuidedMethodGuide(
        methodKey: 'geometry:line-relation',
        methodLabel: 'Geraden über ihre Lage erkennen',
        nudge: parallel
            ? 'Prüfe, ob der Abstand zwischen den Geraden überall gleich bleibt.'
            : 'Prüfe, ob beim Schnitt vier rechte Winkel entstehen.',
        steps: [
          GuidedMethodStep(
            title: 'Lage prüfen',
            instruction: parallel
                ? 'Geraden mit überall gleichem Abstand schneiden sich nicht.'
                : 'Senkrechte Geraden schneiden sich in einem rechten Winkel.',
          ),
          GuidedMethodStep(
            title: 'Begriff zuordnen',
            instruction: parallel
                ? 'Diese Eigenschaft bedeutet: Die Geraden sind parallel.'
                : 'Diese Eigenschaft bedeutet: Die Geraden sind senkrecht.',
          ),
        ],
      );
    }

    if (key.startsWith('geomrel:circle:')) {
      final diameter = key.contains(':diameter:');
      return GuidedMethodGuide(
        methodKey: 'geometry:circle-parts',
        methodLabel: 'Mittelpunkt und Rand als Orientierung nutzen',
        nudge: diameter
            ? 'Verfolge die Strecke: Rand → Mittelpunkt → gegenüberliegender Rand.'
            : 'Verfolge die Strecke vom Mittelpunkt bis genau zum Rand.',
        steps: [
          GuidedMethodStep(
            title: 'Start und Ende der Strecke prüfen',
            instruction: diameter
                ? 'Die Strecke beginnt am Rand, geht durch den Mittelpunkt und endet am gegenüberliegenden Rand.'
                : 'Die Strecke beginnt im Mittelpunkt und endet am Kreisrand.',
          ),
          GuidedMethodStep(
            title: 'Kreisbegriff zuordnen',
            instruction: diameter
                ? 'Eine solche Strecke heißt Durchmesser.'
                : 'Eine solche Strecke heißt Radius.',
          ),
        ],
      );
    }

    return const GuidedMethodGuide(
      methodKey: 'geometry:relations',
      methodLabel: 'Geometrische Beziehung Schritt für Schritt prüfen',
      nudge: 'Prüfe zuerst die beschriebene Eigenschaft und ordne danach den Fachbegriff zu.',
      steps: [
        GuidedMethodStep(
          title: 'Eigenschaft herauslesen',
          instruction: 'Markiere, was über Lage, Winkel, Seiten oder Kreisstrecken gesagt wird.',
        ),
        GuidedMethodStep(
          title: 'Passenden Begriff wählen',
          instruction: 'Ordne erst danach den geometrischen Fachbegriff zu.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _geometryBodyGuide(String key) {
    if (key.startsWith('body:cube-net:')) {
      return const GuidedMethodGuide(
        methodKey: 'geometryBodies:cube-net-basics',
        methodLabel: 'Würfelnetz über die sechs Flächen prüfen',
        nudge: 'Ein Würfel hat genau sechs quadratische Flächen. Diese müssen im Netz ohne Überlappung zusammenpassen.',
        steps: [
          GuidedMethodStep(
            title: 'Flächen zählen',
            instruction: 'Prüfe zuerst, ob genau sechs Quadrate vorhanden sind.',
          ),
          GuidedMethodStep(
            title: 'Faltbarkeit prüfen',
            instruction: 'Stelle dir danach vor, wie die Quadrate an ihren Kanten hochgeklappt werden.',
          ),
        ],
      );
    }

    final parts = key.split(':');
    final body = parts.length >= 2 ? parts[1] : '';
    final property = parts.length >= 3 ? parts[2] : '';
    return GuidedMethodGuide(
      methodKey: 'geometryBodies:properties',
      methodLabel: 'Körper systematisch untersuchen',
      nudge: 'Betrachte nur die gesuchte Eigenschaft und zähle systematisch, statt alles gleichzeitig zu betrachten.',
      steps: [
        GuidedMethodStep(
          title: '$property am Körper finden',
          instruction: body.isEmpty
              ? 'Stelle dir den Körper vor und markiere gedanklich nur die gesuchte Eigenschaft.'
              : 'Stelle dir den Körper $body vor und betrachte nur seine $property.',
        ),
        GuidedMethodStep(
          title: 'Systematisch zählen',
          instruction: 'Zähle jedes Merkmal genau einmal und kontrolliere anschließend auch die hinteren Stellen.'
        ),
      ],
    );
  }

  static GuidedMethodGuide _symmetryGuide(String key) {
    final shape = key.split(':').skip(1).join(':');
    final axes = switch (shape) {
      'Quadrat' => 4,
      'Rechteck' => 2,
      'gleichseitiges Dreieck' => 3,
      'gleichschenkliges Dreieck' => 1,
      _ => null,
    };
    return GuidedMethodGuide(
      methodKey: 'symmetry:systematic-axes',
      methodLabel: 'Spiegelachsen systematisch suchen',
      nudge: 'Stelle dir vor, du faltest die Figur an einer Linie. Beide Hälften müssen genau aufeinanderliegen.',
      steps: [
        GuidedMethodStep(
          title: 'Eine mögliche Faltlinie prüfen',
          instruction: 'Prüfe nacheinander Mittellinien und – wenn passend – Diagonalen auf Spiegelgleichheit.',
        ),
        GuidedMethodStep(
          title: 'Nur gültige Achsen zählen',
          instruction: axes == null
              ? 'Zähle nur Linien, an denen beide Hälften genau deckungsgleich wären.'
              : 'Beim $shape findest du auf diese Weise $axes Symmetrieachsen.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _planPathGuide(String key) {
    final numbers = _numbers(key);
    final right = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final up = numbers.isNotEmpty ? numbers.last : null;
    final total = right == null || up == null ? null : right + up;
    return GuidedMethodGuide(
      methodKey: 'plan:path-total',
      methodLabel: 'Wegabschnitte getrennt lesen und addieren',
      nudge: 'Lies zuerst jeden Wegabschnitt für sich. Für die gesamte Weglänge werden alle gegangenen Felder zusammengezählt.',
      steps: [
        GuidedMethodStep(
          title: 'Ersten Wegabschnitt lesen',
          instruction: right == null
              ? 'Bestimme die Länge des ersten Wegabschnitts.'
              : 'Der erste Abschnitt hat $right Felder.',
        ),
        GuidedMethodStep(
          title: 'Zweiten Wegabschnitt lesen',
          instruction: up == null
              ? 'Bestimme die Länge des zweiten Wegabschnitts.'
              : 'Der zweite Abschnitt hat $up Felder.',
        ),
        GuidedMethodStep(
          title: 'Gesamtweg bilden',
          instruction: total == null
              ? 'Addiere beide Abschnittslängen.'
              : '$right + $up = $total Felder.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _probabilityGuide(String key) {
    if (key.startsWith('prob:experiment:relative:')) {
      final numbers = _numbers(key);
      final trials = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
      final hits = numbers.isNotEmpty ? numbers.last : null;
      return GuidedMethodGuide(
        methodKey: 'probability:relative-frequency',
        methodLabel: 'Beobachtete Häufigkeit auf 100 beziehen',
        nudge: 'Vergleiche die Treffer zuerst mit allen Versuchen. Übertrage diesen Anteil danach auf 100.',
        steps: [
          GuidedMethodStep(
            title: 'Anteil als Bruch lesen',
            instruction: trials == null || hits == null
                ? 'Setze Trefferzahl und Gesamtzahl der Versuche in Beziehung.'
                : '$hits von $trials Versuchen bedeutet den Anteil $hits/$trials.',
          ),
          GuidedMethodStep(
            title: 'Auf 100 übertragen',
            instruction: 'Rechne den Anteil auf 100 Versuche um. Liegt der Wert zwischen ganzen Zahlen, runde am Ende auf ganze Prozent.',
          ),
        ],
      );
    }

    return GuidedMethodGuide(
      methodKey: 'probability:sample-space',
      methodLabel: 'Mögliche Würfelergebnisse zuerst prüfen',
      nudge: 'Schreibe gedanklich zuerst alle möglichen Ergebnisse eines normalen Würfels auf: 1, 2, 3, 4, 5, 6.',
      steps: [
        const GuidedMethodStep(
          title: 'Mögliche Ergebnisse festhalten',
          instruction: 'Bei einem normalen Würfel können genau die Zahlen 1 bis 6 fallen.',
        ),
        GuidedMethodStep(
          title: 'Ereignis vergleichen',
          instruction: 'Vergleiche jede der sechs Würfelseiten mit der angegebenen Aussage. Markiere nur die passenden Ergebnisse.',
        ),
        GuidedMethodStep(
          title: 'Wahrscheinlichkeitswort wählen',
          instruction: 'Prüfe, ob alle, nur ein Teil oder keine Seiten passen. Ordne dann selbst sicher, möglich oder unmöglich zu.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _proportionalUnit(String key) {
    final numbers = _numbers(key);
    final unitValue = numbers.length >= 3 ? numbers[numbers.length - 3] : null;
    final firstAmount = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final total = unitValue == null || firstAmount == null
        ? null
        : unitValue * firstAmount;
    final choices = unitValue == null
        ? const <String>[]
        : _numberChoices(
            unitValue,
            maxValue: max(12, unitValue + 3),
          );

    return GuidedMethodGuide(
      methodKey: 'proportion:unitValue',
      methodLabel: 'Über eine Einheit zuordnen',
      nudge: 'Bestimme zuerst den Wert für genau 1 Einheit.',
      steps: [
        GuidedMethodStep(
          title: 'Wert für 1 Einheit',
          instruction: total == null || firstAmount == null
              ? 'Teile den bekannten Gesamtwert durch die bekannte Anzahl.'
              : '$firstAmount gleiche Einheiten haben zusammen den Wert $total. Teile $total durch $firstAmount.',
          question: unitValue == null
              ? null
              : 'Welchen Wert hat genau 1 Einheit?',
          choices: choices,
          correctChoice:
              unitValue == null ? null : choices.indexOf('$unitValue'),
          evidenceKey: unitValue == null ? null : 'unitValue',
          evidenceCompetency:
              unitValue == null ? null : MicroCompetencyId.proportionalUnit,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Auf die gesuchte Anzahl übertragen',
          instruction:
              'Multipliziere den Wert für 1 Einheit anschließend mit der gesuchten Anzahl.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _romanNumeralGuide(String key) {
    final numbers = _numbers(key);
    final value = numbers.isEmpty ? null : numbers.last;
    if (key.startsWith('roman:write:') && value != null) {
      final tens = (value ~/ 10) * 10;
      final ones = value % 10;
      final roman = _romanText(value);
      final tensRoman = tens == 0 ? '' : _romanText(tens);
      final onesRoman = ones == 0 ? '' : _romanText(ones);
      return GuidedMethodGuide(
        methodKey: 'roman:compose',
        methodLabel: 'Zahl zerlegen und römisch zusammensetzen',
        nudge: 'Zerlege $value zuerst in Zehner und Einer. Schreibe beide Teile danach römisch.',
        steps: [
          GuidedMethodStep(
            title: 'Zehner schreiben',
            instruction: tens == 0
                ? 'Es gibt keinen Zehnerblock.'
                : '$tens wird römisch als $tensRoman geschrieben.',
          ),
          GuidedMethodStep(
            title: 'Einer schreiben',
            instruction: ones == 0
                ? 'Es bleibt kein Einerteil übrig.'
                : '$ones wird römisch als $onesRoman geschrieben.',
          ),
          GuidedMethodStep(
            title: 'Teile zusammensetzen',
            instruction: '$value wird römisch als $roman geschrieben.',
          ),
        ],
      );
    }
    if (value == null ||
        value < 11 ||
        value > 99 ||
        value % 10 == 0) {
      return const GuidedMethodGuide(
        methodKey: 'roman:tens-block',
        methodLabel: 'Zehnerblock lesen, dann Einer ergänzen',
        nudge:
            'Teile die römische Zahl zuerst in einen Zehnerblock und den restlichen Einerteil.',
        steps: [
          GuidedMethodStep(
            title: 'Zehnerblock entschlüsseln',
            instruction: 'Bestimme zuerst den Wert des Zehnerblocks.',
          ),
          GuidedMethodStep(
            title: 'Einer ergänzen',
            instruction:
                'Lies anschließend die restlichen Zeichen und addiere ihre Werte.',
          ),
        ],
      );
    }

    final tens = (value ~/ 10) * 10;
    final ones = value % 10;
    final roman = _romanText(value);
    final tensRoman = _romanText(tens);
    final candidates = <int>{
      tens,
      max(10, tens - 10),
      min(90, tens + 10),
      tens == 40 ? 50 : 40,
    };
    var candidate = 10;
    while (candidates.length < 4) {
      candidates.add(candidate);
      candidate += 10;
    }
    final choices =
        candidates.take(4).map((number) => '$number').toList(growable: false);

    return GuidedMethodGuide(
      methodKey: 'roman:tens-block',
      methodLabel: 'Zehnerblock lesen, dann Einer ergänzen',
      nudge:
          'Teile die römische Zahl zuerst in einen Zehnerblock und den restlichen Einerteil.',
      steps: [
        GuidedMethodStep(
          title: 'Zehnerblock entschlüsseln',
          instruction:
              'In $roman ist $tensRoman der Zehnerblock. Bestimme zuerst nur seinen Wert; die Einer kommen danach.',
          question: 'Welchen Wert hat der Zehnerblock $tensRoman?',
          choices: choices,
          correctChoice: choices.indexOf('$tens'),
          evidenceKey: 'romanTensBlockValue',
          evidenceCompetency: MicroCompetencyId.romanNumeral,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Einer ergänzen',
          instruction:
              'Ergänze anschließend den Einerteil mit $ones und bestimme erst dann den Gesamtwert von $roman.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _volumeCubesGuide(String key) {
    final numbers = _numbers(key);
    final length = numbers.length >= 3 ? numbers[numbers.length - 3] : null;
    final width = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final height = numbers.isNotEmpty ? numbers.last : null;
    final layerCount =
        length == null || width == null ? null : length * width;
    final canRecord =
        layerCount != null && height != null && height > 1;

    final choices = <String>[];
    if (canRecord && length != null && width != null) {
      final layer = layerCount;
      final candidates = <int>{
        layer,
        length + width,
        max(1, layer - width),
        layer + 1,
        max(1, layer - 1),
      };
      var candidate = 1;
      while (candidates.length < 4) {
        candidates.add(candidate);
        candidate++;
      }
      choices.addAll(
        candidates.take(4).map((value) => '$value'),
      );
    }

    return GuidedMethodGuide(
      methodKey: 'volume:single-layer',
      methodLabel: 'Eine Schicht erfassen, dann Schichten vervielfachen',
      nudge:
          'Betrachte zuerst nur eine waagerechte Schicht des Quaders. Die Höhe kommt erst danach.',
      steps: [
        GuidedMethodStep(
          title: 'Würfel in einer Schicht erfassen',
          instruction: length == null || width == null
              ? 'Bestimme zuerst, wie viele Einheitswürfel in genau einer Schicht liegen.'
              : 'Eine Schicht ist $length Würfel lang und $width Würfel breit. Bestimme nur diese eine Schicht; multipliziere die Höhe noch nicht.',
          question: canRecord
              ? 'Wie viele Einheitswürfel liegen in genau einer Schicht?'
              : null,
          choices: canRecord ? choices : const <String>[],
          correctChoice:
              canRecord ? choices.indexOf('$layerCount') : null,
          evidenceKey: canRecord ? 'volumeLayerCount' : null,
          evidenceCompetency:
              canRecord ? MicroCompetencyId.volumeCubes : null,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Schichten vervielfachen',
          instruction: height == null
              ? 'Multipliziere anschließend die Würfel einer Schicht mit der Anzahl der Schichten.'
              : 'Der Quader ist $height Schichten hoch. Multipliziere erst jetzt die Würfel einer Schicht mit $height.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _combinatoricsGuide(String key) {
    final parts = key.split(':');
    final family = parts.length >= 2 ? parts[1] : '';
    final numbers = _numbers(key);
    final first = numbers.length >= 3 ? numbers[numbers.length - 3] : null;
    final second = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final third = numbers.isNotEmpty ? numbers.last : null;
    final branchCount =
        second == null || third == null ? null : second * third;

    final labels = switch (family) {
      'clothes' => (
          first: 'T-Shirt',
          second: 'Hose',
          third: 'Mütze',
        ),
      'icecream' => (
          first: 'Eissorte',
          second: 'Soße',
          third: 'Streuselart',
        ),
      'symbols' => (
          first: 'Symbol',
          second: 'Farbe',
          third: 'Rahmen',
        ),
      _ => (
          first: 'erste Möglichkeit',
          second: 'zweite Möglichkeit',
          third: 'dritte Möglichkeit',
        ),
    };

    final choices = <String>[];
    if (branchCount != null && first != null && second != null && third != null) {
      final candidates = <int>{
        branchCount,
        second,
        third,
        max(1, branchCount - 1),
        branchCount + 1,
        first,
      };
      var candidate = 1;
      while (candidates.length < 4) {
        candidates.add(candidate);
        candidate++;
      }
      choices.addAll(
        candidates.take(4).map((value) => '$value'),
      );
    }

    final extraCategory = third != null && third > 1
        ? ' und jeder ${labels.third}'
        : '';

    return GuidedMethodGuide(
      methodKey: 'combinatorics:first-branch',
      methodLabel: 'Einen Ast systematisch vollständig bilden',
      nudge:
          'Halte zuerst eine Möglichkeit der ersten Kategorie fest und vervollständige nur diesen einen Ast.',
      steps: [
        GuidedMethodStep(
          title: 'Ersten Ast vollständig bilden',
          instruction: first == null || second == null || third == null
              ? 'Halte eine erste Möglichkeit fest und erfasse nur die Varianten dieses einen Astes.'
              : 'Halte genau einen ${labels.first} fest. Kombiniere ihn mit jeder ${labels.second}$extraCategory. Bestimme nur die Zahl dieses einen Astes, noch nicht die Gesamtzahl.',
          question: branchCount == null
              ? null
              : 'Wie viele Varianten entstehen mit genau einem festgehaltenen ${labels.first}?',
          choices: choices,
          correctChoice:
              branchCount == null ? null : choices.indexOf('$branchCount'),
          evidenceKey:
              branchCount == null ? null : 'comboFirstBranchCount',
          evidenceCompetency: branchCount == null
              ? null
              : MicroCompetencyId.combinatoricsSystematic,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Ast auf alle ersten Möglichkeiten übertragen',
          instruction:
              'Wiederhole dieselbe Verzweigung für jede Möglichkeit der ersten Kategorie. Bestimme erst danach die Gesamtzahl aller Kombinationen.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _probabilityExperimentGuide(String key) {
    final numbers = _numbers(key);
    final red = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final blue = numbers.isNotEmpty ? numbers.last : null;
    final choices = red == null || blue == null
        ? const <String>[]
        : <String>[
            '$red > $blue',
            '$red < $blue',
            '$red = $blue',
          ];
    final correct = red == null || blue == null
        ? null
        : red > blue
            ? '$red > $blue'
            : red < blue
                ? '$red < $blue'
                : '$red = $blue';

    return GuidedMethodGuide(
      methodKey: 'probability:observed-frequency-relation',
      methodLabel: 'Beobachtung erst numerisch vergleichen',
      nudge:
          'Vergleiche zuerst nur die beobachteten Häufigkeiten. Formuliere die Versuchsaussage erst danach.',
      steps: [
        GuidedMethodStep(
          title: 'Häufigkeiten vergleichen',
          instruction:
              'Vergleiche zuerst die Anzahl der beobachteten roten und blauen Ergebnisse mit >, < oder =. Verwende noch keine Wahrscheinlichkeitsaussage.',
          question: red == null || blue == null
              ? null
              : 'Welche Zahlenbeziehung gilt für $red-mal Rot und $blue-mal Blau?',
          choices: choices,
          correctChoice:
              correct == null ? null : choices.indexOf(correct),
          evidenceKey:
              correct == null ? null : 'observedFrequencyRelation',
          evidenceCompetency: correct == null
              ? null
              : MicroCompetencyId.probabilityExperiment,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Beobachtung in Worte fassen',
          instruction:
              'Übertrage die Zahlenbeziehung erst jetzt in die Aussage: Rot häufiger, Blau häufiger oder beide gleich oft. Das beschreibt nur diese Versuchsreihe.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _probabilityBagGuide(String key) {
    final numbers = _numbers(key);
    final red = numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final blue = numbers.isNotEmpty ? numbers.last : null;
    final choices = red == null || blue == null
        ? const <String>[]
        : <String>[
            '$red > $blue',
            '$red < $blue',
            '$red = $blue',
          ];
    final correct = red == null || blue == null
        ? null
        : red > blue
            ? '$red > $blue'
            : red < blue
                ? '$red < $blue'
                : '$red = $blue';

    return GuidedMethodGuide(
      methodKey: 'probability:count-relation',
      methodLabel: 'Anzahlen vergleichen, dann Chance deuten',
      nudge:
          'Vergleiche zuerst nur die Anzahl der roten und blauen Elemente. Deute die Chance erst danach.',
      steps: [
        GuidedMethodStep(
          title: 'Anzahlen in Beziehung setzen',
          instruction:
              'Vergleiche zuerst nur Rot und Blau mit >, < oder =. Entscheide noch nicht mit Wahrscheinlichkeitswörtern.',
          question: choices.isEmpty
              ? null
              : 'Welche Zahlenbeziehung zwischen Rot und Blau stimmt?',
          choices: choices,
          correctChoice:
              correct == null ? null : choices.indexOf(correct),
          evidenceKey:
              correct == null ? null : 'chanceCountRelation',
          evidenceCompetency: correct == null
              ? null
              : MicroCompetencyId.probabilityReasoning,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Relation als Chance deuten',
          instruction:
              'Übertrage erst jetzt die Zahlenbeziehung: Die Farbe mit mehr gleichartigen Elementen ist wahrscheinlicher; bei gleicher Anzahl sind beide gleich wahrscheinlich.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _dataRepresentationChoiceGuide(String key) {
    final numbers = _numbers(key);
    final kind = numbers.isEmpty ? null : numbers.last;
    const choices = <String>[
      'beim laufenden Zählen direkt mitführen',
      'exakte Werte geordnet nachschlagen',
      'Größen auf einen Blick vergleichen',
    ];
    final correct = switch (kind) {
      0 => choices[0],
      1 => choices[1],
      2 => choices[2],
      _ => null,
    };

    return GuidedMethodGuide(
      methodKey: 'data:representation-purpose',
      methodLabel: 'Zweck erkennen, dann Darstellung wählen',
      nudge:
          'Frage zuerst, was die Darstellung leisten soll. Wähle die Darstellungsform erst danach.',
      steps: [
        GuidedMethodStep(
          title: 'Zweck der Darstellung erkennen',
          instruction:
              'Entscheide zuerst, ob du laufend mitzählen, exakte Werte geordnet nachschlagen oder Größen schnell vergleichen möchtest. Wähle noch keine Darstellungsform.',
          question: correct == null
              ? null
              : 'Was soll die Darstellung hier vor allem leisten?',
          choices: correct == null ? const <String>[] : choices,
          correctChoice:
              correct == null ? null : choices.indexOf(correct),
          evidenceKey:
              correct == null ? null : 'representationPurpose',
          evidenceCompetency: correct == null
              ? null
              : MicroCompetencyId.dataRepresentationChoice,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Passende Darstellung zuordnen',
          instruction:
              'Ordne danach den Zweck zu: Strichliste zum laufenden Zählen, Tabelle zum geordneten Nachschlagen, Balkendiagramm zum schnellen Vergleichen.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _dataReadingGuide(String key) {
    final numbers = _numbers(key);
    final values = numbers.length >= 4
        ? numbers.sublist(numbers.length - 4)
        : const <int>[];

    String format(List<int> data) =>
        'Rot ${data[0]} · Blau ${data[1]} · Grün ${data[2]} · Gelb ${data[3]}';

    List<int> changedAt(int index) {
      final changed = List<int>.of(values);
      changed[index] = changed[index] + 1;
      return changed;
    }

    final choices = values.length == 4
        ? <String>[
            format(values),
            format(changedAt(0)),
            format(changedAt(1)),
            format(changedAt(2)),
          ]
        : const <String>[];

    final finalInstruction = key.startsWith('data:max:')
        ? 'Vergleiche danach die vier abgelesenen Werte und wähle den größten.'
        : key.startsWith('data:sum:')
            ? 'Addiere danach die vier abgelesenen Werte.'
            : 'Bilde danach die Differenz der abgelesenen Werte von Rot und Blau.';

    return GuidedMethodGuide(
      methodKey: 'data:read-chart-values',
      methodLabel: 'Balkenwerte sicher ablesen',
      nudge:
          'Lies zuerst jeden benötigten Balkenwert an der Skala ab. Rechne erst danach weiter.',
      steps: [
        GuidedMethodStep(
          title: 'Balkenwerte ablesen',
          instruction:
              'Lies die Werte der vier Balken von Rot bis Gelb ab. Berechne Maximum, Summe oder Differenz noch nicht.',
          question: choices.isEmpty
              ? null
              : 'Welche Werte liest du von Rot bis Gelb ab?',
          choices: choices,
          correctChoice: choices.isEmpty ? null : 0,
          evidenceKey: choices.isEmpty ? null : 'chartValuesRead',
          evidenceCompetency:
              choices.isEmpty ? null : MicroCompetencyId.dataReading,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Daten auswerten',
          instruction: finalInstruction,
        ),
      ],
    );
  }

  static GuidedMethodGuide _tallyTableReadingGuide(String key) {
    final numbers = _numbers(key);
    final count = numbers.isEmpty ? null : numbers.last;
    final groups = count == null ? null : count ~/ 5;
    final rest = count == null ? null : count % 5;
    final groupChoices = <String>[];

    if (groups != null) {
      final candidates = <int>{
        groups,
        max(0, groups - 1),
        groups + 1,
        ?rest,
      };
      var candidate = 0;
      while (candidates.length < 4) {
        candidates.add(candidate);
        candidate++;
      }
      groupChoices.addAll(
        candidates.take(4).map((value) => '$value'),
      );
    }

    return GuidedMethodGuide(
      methodKey: 'data:tally-five-blocks',
      methodLabel: 'Strichliste in Fünferblöcken lesen',
      nudge:
          'Erkenne zuerst die vollständigen Fünferblöcke. Die Reststriche kommen danach.',
      steps: [
        GuidedMethodStep(
          title: 'Fünferblöcke erkennen',
          instruction:
              'Zähle zuerst nur die vollständigen Fünferblöcke. Zähle die einzelnen Reststriche noch nicht und berechne noch nicht die Gesamtzahl.',
          question: groups == null
              ? null
              : 'Wie viele vollständige Fünferblöcke enthält die Strichliste?',
          choices: groupChoices,
          correctChoice:
              groups == null ? null : groupChoices.indexOf('$groups'),
          evidenceKey: groups == null ? null : 'tallyFiveBlocks',
          evidenceCompetency:
              groups == null ? null : MicroCompetencyId.tallyTableReading,
          evidenceWeight: 0.40,
        ),
        const GuidedMethodStep(
          title: 'Reststriche ergänzen',
          instruction:
              'Multipliziere die Anzahl der Fünferblöcke mit 5 und addiere erst danach die einzelnen Reststriche.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _perimeterArea(String key) {
    final area = key.contains(':area:');
    final numbers = _numbers(key);
    final width =
        numbers.length >= 2 ? numbers[numbers.length - 2] : null;
    final height = numbers.isNotEmpty ? numbers.last : null;
    final perimeterChoices = width == null || height == null
        ? const <String>[]
        : <String>[
            '$width cm + $height cm + $width cm + $height cm',
            '$width cm + $height cm',
            '$width cm × $height cm',
            '$width cm + $width cm + $height cm',
          ];
    final areaChoices = width == null || height == null
        ? const <String>[]
        : <String>[
            '$width × $height',
            '$width + $height',
            '$width + $height + $width + $height',
            '$width ÷ $height',
          ];

    return GuidedMethodGuide(
      methodKey: area ? 'geometry:area' : 'geometry:perimeter',
      methodLabel: area ? 'Fläche = Inneres' : 'Umfang = Rand',
      nudge: area
          ? 'Gesucht ist das Innere der Figur.'
          : 'Gesucht ist die Länge des Randes.',
      steps: [
        if (area)
          GuidedMethodStep(
            title: 'Einheitsquadrate strukturieren',
            instruction:
                'Stell dir das Innere mit 1-cm²-Quadraten ausgelegt vor. Ordne sie als Zeilen und Spalten. Rechne das Produkt noch nicht aus.',
            question: areaChoices.isEmpty
                ? null
                : 'Welche Rechnung zählt alle 1-cm²-Quadrate als Zeilen × Spalten?',
            choices: areaChoices,
            correctChoice: areaChoices.isEmpty ? null : 0,
            evidenceKey: areaChoices.isEmpty
                ? null
                : 'areaUnitSquareStructure',
            evidenceCompetency:
                areaChoices.isEmpty ? null : MicroCompetencyId.area,
            evidenceWeight: 0.40,
          )
        else
          GuidedMethodStep(
            title: 'Randstrecken erfassen',
            instruction:
                'Nimm jede der vier Seiten genau einmal auf. Rechne die Summe noch nicht aus.',
            question: perimeterChoices.isEmpty
                ? null
                : 'Welche Rechnung enthält genau die vier Randstrecken?',
            choices: perimeterChoices,
            correctChoice: perimeterChoices.isEmpty ? null : 0,
            evidenceKey:
                perimeterChoices.isEmpty ? null : 'perimeterEdges',
            evidenceCompetency: perimeterChoices.isEmpty
                ? null
                : MicroCompetencyId.perimeter,
            evidenceWeight: 0.40,
          ),
        GuidedMethodStep(
          title: 'Passende Rechnung',
          instruction: area
              ? 'Länge × Breite.'
              : 'Addiere jetzt die vier Randstrecken oder fasse sie als 2 × (Länge + Breite) zusammen.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _reasoningJustificationGuide(String key) {
    final parts = key.split(':');
    final reasoningIndex = parts.indexOf('reasoning');
    final family =
        reasoningIndex >= 0 && reasoningIndex + 1 < parts.length
            ? parts[reasoningIndex + 1]
            : '';
    const compensateRelation =
        'ein Summand kleiner, der andere gleich viel größer';
    const commuteRelation = 'gleiche Faktoren, nur vertauscht';
    const distributeRelation = 'ein Faktor wird auf zwei Teile angewendet';
    const choices = <String>[
      compensateRelation,
      commuteRelation,
      distributeRelation,
    ];

    if (!['compensate', 'commute', 'distribute'].contains(family)) {
      return const GuidedMethodGuide(
        methodKey: 'reasoning:relation',
        methodLabel: 'Rechenbeziehung begründen',
        nudge:
            'Beschreibe zuerst nur, was sich zwischen den beiden Rechnungen verändert.',
        steps: [
          GuidedMethodStep(
            title: 'Beziehung erkennen',
            instruction:
                'Achte darauf, ob Zahlen ausgeglichen, nur vertauscht oder auf mehrere Teile verteilt werden.',
          ),
        ],
      );
    }

    final correct = switch (family) {
      'compensate' => compensateRelation,
      'commute' => commuteRelation,
      _ => distributeRelation,
    };
    final detail = switch (family) {
      'compensate' =>
        'Ein Summand verliert genau so viel, wie der andere gewinnt. Deshalb kann die Summe gleich bleiben.',
      'commute' =>
        'Die Faktoren selbst bleiben gleich. Nur ihre Reihenfolge wechselt, daher bleibt das Produkt gleich.',
      _ =>
        'Der gleiche Faktor gehört zu beiden Teilen der Zerlegung. Deshalb muss auch die Korrektur mit diesem Faktor gerechnet werden.',
    };

    return GuidedMethodGuide(
      methodKey: 'reasoning:relation',
      methodLabel: 'Rechenbeziehung begründen',
      nudge:
          'Erkenne zuerst die Veränderung zwischen den Rechnungen. Die vollständige Begründung kommt erst danach.',
      steps: [
        GuidedMethodStep(
          title: 'Art der Beziehung erkennen',
          instruction:
              'Entscheide nur, welche strukturelle Veränderung du siehst. Wähle noch nicht die vollständige Begründung.',
          question: 'Welche Rechenbeziehung liegt hier vor?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'reasoningRelationType',
          evidenceCompetency: MicroCompetencyId.reasoningJustification,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Warum bleibt die Rechnung gleichwertig?',
          instruction: detail,
        ),
        const GuidedMethodStep(
          title: 'Begründung auswählen',
          instruction:
              'Wähle jetzt die Aussage, die Veränderung und gleichbleibendes Ergebnis vollständig erklärt.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _arithmeticLawGuide(String key) {
    final parts = key.split(':');
    final family = parts.length >= 2 ? parts[1] : '';
    const distributeIdea =
        'mit einer glatten Zahl zerlegen und verteilen';
    const associateIdea =
        'zwei passende Summanden zuerst zusammenfassen';
    const commuteIdea = 'Faktoren vertauschen';
    const choices = <String>[
      distributeIdea,
      associateIdea,
      commuteIdea,
    ];

    if (!['distribute', 'associate', 'commute'].contains(family)) {
      return const GuidedMethodGuide(
        methodKey: 'arithmeticLaws:structure',
        methodLabel: 'Rechenvorteil erkennen',
        nudge:
            'Prüfe zuerst, welche Veränderung die Rechnung einfacher macht.',
        steps: [
          GuidedMethodStep(
            title: 'Rechenidee erkennen',
            instruction:
                'Achte darauf, ob Zahlen vertauscht, geschickt zusammengefasst oder über eine leichtere Zahl zerlegt werden.',
          ),
        ],
      );
    }

    final correct = switch (family) {
      'distribute' => distributeIdea,
      'associate' => associateIdea,
      _ => commuteIdea,
    };
    final numbers = _numbers(key);
    final detail = switch (family) {
      'distribute' when numbers.length >= 2 =>
        'Der zweite Faktor wird über eine nahe glatte Zahl zerlegt. Das ist die Verteil-Idee.',
      'associate' when numbers.length >= 3 =>
        'Suche zwei Summanden, die zusammen besonders leicht zu rechnen sind.',
      'commute' when numbers.length >= 2 =>
        'Die beiden Faktoren bleiben gleich; nur ihre Reihenfolge wird vertauscht.',
      _ => 'Nutze die erkannte Rechenidee jetzt in der Aufgabe.',
    };

    return GuidedMethodGuide(
      methodKey: 'arithmeticLaws:structure',
      methodLabel: 'Rechenvorteil erkennen',
      nudge:
          'Erkenne zuerst die Rechenidee. Die konkrete Rechnung kommt erst danach.',
      steps: [
        GuidedMethodStep(
          title: 'Rechenidee erkennen',
          instruction:
              'Entscheide nur, welche Struktur die Aufgabe leichter macht. Rechne noch nicht bis zum Ergebnis.',
          question: 'Welche Rechenidee wird hier genutzt?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'lawStructureChoice',
          evidenceCompetency: MicroCompetencyId.arithmeticLaw,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Idee auf die Zahlen anwenden',
          instruction: detail,
        ),
        const GuidedMethodStep(
          title: 'Aufgabe fertig rechnen',
          instruction:
              'Führe erst jetzt die konkrete Rechnung mit dem erkannten Rechenvorteil zu Ende.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _mentalStrategyGuide(
    String key,
    int expected,
  ) {
    final parts = key.split(':');
    if (parts.length < 4 ||
        parts[0] != 'mental' ||
        (parts[1] != '+' && parts[1] != '-')) {
      return const GuidedMethodGuide(
        methodKey: 'mental:placeChunks',
        methodLabel: 'Halbschriftlich in Stellenwertblöcken rechnen',
        nudge:
            'Zerlege den zweiten Zahl nach Stellenwerten und beginne mit dem größten Block.',
        steps: [
          GuidedMethodStep(
            title: 'Größten Block wählen',
            instruction:
                'Beginne mit dem größten Stellenwertblock der zweiten Zahl.',
          ),
        ],
      );
    }
    final a = int.tryParse(parts[2]);
    final b = int.tryParse(parts[3]);
    if (a == null || b == null || b < 10) {
      return const GuidedMethodGuide(
        methodKey: 'mental:placeChunks',
        methodLabel: 'Halbschriftlich in Stellenwertblöcken rechnen',
        nudge:
            'Zerlege den zweiten Zahl nach Stellenwerten und beginne mit dem größten Block.',
        steps: [
          GuidedMethodStep(
            title: 'Größten Block wählen',
            instruction:
                'Beginne mit dem größten Stellenwertblock des zweiten Zahl.',
          ),
        ],
      );
    }

    var place = 1;
    while (place * 10 <= b) {
      place *= 10;
    }
    final chunk = (b ~/ place) * place;
    final rest = b - chunk;
    final values = <int>{chunk, rest, b, max(1, chunk ~/ 10)};
    var filler = 1;
    while (values.length < 4) {
      if (filler != chunk) values.add(filler);
      filler += 1;
    }
    final choices = values.take(4).map((value) => '$value').toList()
      ..sort((x, y) => int.parse(x).compareTo(int.parse(y)));
    final addition = parts[1] == '+';

    return GuidedMethodGuide(
      methodKey: 'mental:placeChunks',
      methodLabel: 'Halbschriftlich in Stellenwertblöcken rechnen',
      nudge:
          'Zerlege $b nach Stellenwerten. Rechne zuerst den größten Block und danach den Rest.',
      steps: [
        GuidedMethodStep(
          title: 'Ersten Stellenwertblock wählen',
          instruction:
              'Bestimme nur den größten Stellenwertblock von $b. Das Endergebnis ist noch nicht gefragt.',
          question:
              'Welche Teilzahl von $b rechnest du beim halbschriftlichen Rechnen zuerst?',
          choices: choices,
          correctChoice: choices.indexOf('$chunk'),
          evidenceKey: 'firstMentalChunk',
          evidenceCompetency: MicroCompetencyId.mentalStrategy,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Ersten Block rechnen',
          instruction: addition
              ? '$a + $chunk = ?. Berechne den ersten Zwischenwert selbst.'
              : '$a − $chunk = ?. Berechne den ersten Zwischenwert selbst.',
        ),
        GuidedMethodStep(
          title: 'Rest weiterrechnen',
          instruction: rest > 0
              ? addition
                  ? 'Danach bleiben von $b noch $rest. Addiere die übrigen Stellenwertblöcke nacheinander zum eigenen Zwischenwert.'
                  : 'Danach bleiben von $b noch $rest. Ziehe die übrigen Stellenwertblöcke nacheinander vom eigenen Zwischenwert ab.'
              : 'Es bleibt kein weiterer Stellenwertblock übrig.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _strategyChoiceGuide(String key) {
    final parts = key.split(':');
    final strategyIndex = parts.indexOf('strategy');
    final label = strategyIndex >= 0 && strategyIndex + 1 < parts.length
        ? parts[strategyIndex + 1]
        : 'Zielzahl';
    final numbers = _numbers(key);

    if (numbers.length < 3) {
      return const GuidedMethodGuide(
        methodKey: 'process:strategyChoice',
        methodLabel: 'Günstigen Rechenweg wählen',
        nudge:
            'Suche eine runde Zwischenzahl, die das Rechnen einfacher macht.',
        steps: [
          GuidedMethodStep(
            title: 'Zielzahl erkennen',
            instruction:
                'Suche einen glatten Zehner, Hunderter oder Tausender in der Nähe.',
          ),
          GuidedMethodStep(
            title: 'Passend zerlegen',
            instruction:
                'Zerlege nur so viel vom zweiten Summanden, wie bis zur Zielzahl fehlt.',
          ),
        ],
      );
    }

    final a = numbers[numbers.length - 3];
    final b = numbers[numbers.length - 2];
    final anchor = numbers.last;
    final gap = anchor - a;
    final rest = b - gap;
    if (gap <= 0 || rest < 0) {
      return const GuidedMethodGuide(
        methodKey: 'process:strategyChoice',
        methodLabel: 'Günstigen Rechenweg wählen',
        nudge:
            'Suche eine runde Zwischenzahl, die das Rechnen einfacher macht.',
        steps: [
          GuidedMethodStep(
            title: 'Zielzahl erkennen',
            instruction:
                'Suche zuerst eine passende glatte Zwischenzahl.',
          ),
        ],
      );
    }

    final choices = _numberChoices(
      gap,
      maxValue: max(b, gap + 10),
    );

    return GuidedMethodGuide(
      methodKey: 'process:strategyChoice',
      methodLabel: 'Günstigen Rechenweg wählen',
      nudge:
          'Bestimme zuerst genau die Ergänzung von $a bis zum glatten $label $anchor.',
      steps: [
        GuidedMethodStep(
          title: 'Ergänzung zur Zielzahl bestimmen',
          instruction:
              'Bestimme zunächst nur, wie viel vom ersten Summanden bis zur glatten Zielzahl fehlt.',
          question:
              'Von $a bis zum glatten $label $anchor: Wie viel fehlt?',
          choices: choices,
          correctChoice: choices.indexOf('$gap'),
          evidenceKey: 'gapToAnchor',
          evidenceCompetency: MicroCompetencyId.strategyChoice,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Zweiten Summanden passend zerlegen',
          instruction:
              'Nutze deine gefundene Ergänzung für den Weg bis $anchor. Ziehe sie von $b ab und bestimme den Rest selbst.',
        ),
        GuidedMethodStep(
          title: 'Rechenweg fertigstellen',
          instruction:
              'Setze deinen ersten Sprung und den übrigen Rest in den Rechenweg ein. Beide Sprünge zusammen müssen $b ergeben.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _errorCheckingGuide(String key) {
    final numbers = _numbers(key);
    final parts = key.split(':');
    final placeIndex = parts.indexOf('place');
    final targeted = placeIndex >= 0 && placeIndex + 1 < parts.length;
    final shown = numbers.length >= 3 ? numbers.last : null;

    if (targeted) {
      final place = int.tryParse(parts[placeIndex + 1]) ?? 1;
      final label = switch (place) {
        1 => 'Einerstelle',
        10 => 'Zehnerstelle',
        100 => 'Hunderterstelle',
        1000 => 'Tausenderstelle',
        _ => 'betroffene Stelle',
      };
      final choices = <String>[
        'Einerstelle',
        'Zehnerstelle',
        if (place >= 100 || numbers.take(2).any((value) => value >= 100))
          'Hunderterstelle',
        if (place >= 1000 || numbers.take(2).any((value) => value >= 1000))
          'Tausenderstelle',
      ];
      if (!choices.contains(label)) choices.add(label);

      return GuidedMethodGuide(
        methodKey: 'process:errorChecking',
        methodLabel: 'Rechenfehler finden',
        nudge:
            'Prüfe die Rechnung von rechts nach links und lokalisiere zuerst die falsche Stelle.',
        steps: [
          GuidedMethodStep(
            title: 'Fehlerstelle finden',
            instruction:
                'Rechne die Spalten einzeln. Entscheide zunächst nur, an welcher Stellenwertstelle die angegebene Summe falsch wird.',
            question: 'Welche Stelle ist in der angegebenen Summe falsch?',
            choices: choices,
            correctChoice: choices.indexOf(label),
            evidenceKey: 'errorPlace',
            evidenceCompetency: MicroCompetencyId.errorChecking,
            evidenceWeight: 0.40,
          ),
          GuidedMethodStep(
            title: 'Abweichung an der Stelle prüfen',
            instruction:
                'Die $label ist betroffen. Prüfe jetzt, ob die angegebene Ziffer dort zu groß oder zu klein ist.',
          ),
          const GuidedMethodStep(
            title: 'Fehler beschreiben',
            instruction:
                'Benenne anschließend die Richtung und Größe des Fehlers.',
          ),
        ],
      );
    }

    return GuidedMethodGuide(
      methodKey: 'process:errorChecking',
      methodLabel: 'Rechenfehler finden',
      nudge: shown == null
          ? 'Prüfe zuerst die Stellen, statt die ganze Aufgabe sofort neu zu rechnen.'
          : 'Prüfe, ob $shown zu Einer- und Zehnerstelle der Aufgabe passen kann.',
      steps: const [
        GuidedMethodStep(
          title: 'Einer prüfen',
          instruction:
              'Vergleiche zuerst nur die Einerstelle mit der vorgegebenen Rechnung.',
        ),
        GuidedMethodStep(
          title: 'Zehner prüfen',
          instruction:
              'Prüfe danach Zehner und mögliche Überträge oder Entbündelungen.',
        ),
        GuidedMethodStep(
          title: 'Fehler beschreiben',
          instruction:
              'Benenne möglichst genau, ob das Ergebnis zu groß, zu klein oder korrekt ist.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _estimationGuide(String key) {
    final numbers = _numbers(key);
    if (numbers.length < 3) {
      return const GuidedMethodGuide(
        methodKey: 'estimation:roundedSummands',
        methodLabel: 'Überschlag schrittweise bilden',
        nudge:
            'Runde zuerst beide Ausgangszahlen auf dieselbe sinnvolle Stelle.',
        steps: [
          GuidedMethodStep(
            title: 'Beide Zahlen runden',
            instruction:
                'Bestimme für jeden Summanden getrennt den passenden Rundungswert.',
          ),
          GuidedMethodStep(
            title: 'Gerundete Werte addieren',
            instruction:
                'Erst danach addierst du die beiden gerundeten Werte zum Überschlag.',
          ),
        ],
      );
    }

    final a = numbers[numbers.length - 3];
    final b = numbers[numbers.length - 2];
    final place = numbers.last;
    int rounded(int value) => ((value + place ~/ 2) ~/ place) * place;
    int down(int value) => (value ~/ place) * place;
    int up(int value) => ((value + place - 1) ~/ place) * place;
    final roundedA = rounded(a);
    final roundedB = rounded(b);
    final correct = '$roundedA und $roundedB';
    final pairs = <String>{
      correct,
      '${down(a)} und $roundedB',
      '${up(a)} und $roundedB',
      '$roundedA und ${down(b)}',
      '$roundedA und ${up(b)}',
      '${down(a)} und ${down(b)}',
      '${up(a)} und ${up(b)}',
    };
    var shift = place;
    while (pairs.length < 4) {
      pairs.add('${max(0, roundedA - shift)} und ${roundedB + shift}');
      shift += place;
    }
    final choices = pairs.take(4).toList();
    final placeLabel = switch (place) {
      10 => 'Zehner',
      100 => 'Hunderter',
      1000 => 'Tausender',
      10000 => 'Zehntausender',
      100000 => 'Hunderttausender',
      _ => 'gleiche Stelle',
    };

    return GuidedMethodGuide(
      methodKey: 'estimation:roundedSummands',
      methodLabel: 'Überschlag schrittweise bilden',
      nudge:
          'Runde $a und $b zuerst getrennt auf $placeLabel. Addiere noch nicht.',
      steps: [
        GuidedMethodStep(
          title: 'Rundungswerte bestimmen',
          instruction:
              'Bestimme nur die beiden gerundeten Summanden. Der Überschlag selbst kommt erst im nächsten Schritt.',
          question:
              'Auf welche beiden Zahlen rundest du $a und $b für diesen Überschlag?',
          choices: choices,
          correctChoice: choices.indexOf(correct),
          evidenceKey: 'roundedSummands',
          evidenceCompetency: MicroCompetencyId.estimation,
          evidenceWeight: 0.40,
        ),
        GuidedMethodStep(
          title: 'Überschlag bilden',
          instruction:
              'Addiere jetzt die beiden von dir gefundenen Rundungswerte. So erhältst du eine grobe Erwartung.',
        ),
      ],
    );
  }

  static GuidedMethodGuide _plausibilityGuide(String key) {
    final numbers = _numbers(key);
    final candidate = numbers.length >= 3 ? numbers[numbers.length - 2] : null;

    if (numbers.length >= 4) {
      final a = numbers[numbers.length - 4];
      final b = numbers[numbers.length - 3];
      final place = numbers.last;
      if (place > 0) {
        int rounded(int value) =>
            ((value + place ~/ 2) ~/ place) * place;
        final roundedA = rounded(a);
        final roundedB = rounded(b);
        final estimate = roundedA + roundedB;
        final placeLabel = switch (place) {
          10 => 'Zehner',
          100 => 'Hunderter',
          1000 => 'Tausender',
          10000 => 'Zehntausender',
          100000 => 'Hunderttausender',
          _ => 'passende Stelle',
        };
        final choices = _numberChoices(
          estimate,
          maxValue: max(
            estimate + 2 * place,
            (candidate ?? estimate) + 2 * place,
          ),
        );

        return GuidedMethodGuide(
          methodKey: 'process:plausibility',
          methodLabel: 'Mit Überschlag kontrollieren',
          nudge:
              'Bilde zuerst eine grobe Referenz. Erst danach vergleichst du das vorgeschlagene Ergebnis damit.',
          steps: [
            GuidedMethodStep(
              title: 'Referenz-Überschlag bilden',
              instruction:
                  'Runde beide Ausgangszahlen auf $placeLabel und addiere nur die gerundeten Werte.',
              question:
                  'Welcher Überschlag passt zu $a + $b beim Runden auf $placeLabel?',
              choices: choices,
              correctChoice: choices.indexOf('$estimate'),
              evidenceKey: 'referenceEstimate',
              evidenceCompetency: MicroCompetencyId.plausibilityCheck,
              evidenceWeight: 0.40,
            ),
            GuidedMethodStep(
              title: 'Vorschlag vergleichen',
              instruction: candidate == null
                  ? 'Vergleiche das vorgeschlagene Ergebnis mit dem Referenz-Überschlag.'
                  : 'Vergleiche $candidate mit deinem Referenz-Überschlag.',
            ),
            const GuidedMethodStep(
              title: 'Plausibilität entscheiden',
              instruction:
                  'Erst jetzt entscheidest du, ob das vorgeschlagene Ergebnis zur erwarteten Größenordnung passt.',
            ),
          ],
        );
      }
    }

    return GuidedMethodGuide(
      methodKey: 'process:plausibility',
      methodLabel: 'Mit Überschlag kontrollieren',
      nudge: candidate == null
          ? 'Runde die Ausgangszahlen grob und vergleiche die Größenordnung.'
          : 'Passt $candidate ungefähr zu den gerundeten Ausgangszahlen?',
      steps: const [
        GuidedMethodStep(
          title: 'Ausgangszahlen runden',
          instruction:
              'Runde beide Zahlen auf eine sinnvolle Stelle, ohne exakt auszurechnen.',
        ),
        GuidedMethodStep(
          title: 'Überschlag bilden',
          instruction:
              'Rechne mit den gerundeten Zahlen eine grobe Erwartung.',
        ),
        GuidedMethodStep(
          title: 'Vergleichen',
          instruction:
              'Liegt das vorgeschlagene Ergebnis in derselben Größenordnung?',
        ),
      ],
    );
  }

  static int _firstDivisionChunk(int dividend, int divisor) {
    var chunk = 0;
    for (final codeUnit in '$dividend'.codeUnits) {
      chunk = chunk * 10 + (codeUnit - 48);
      if (chunk >= divisor) return chunk;
    }
    return dividend;
  }

  static int? _firstDirectRegroupingPlace(
    int a,
    int b, {
    required bool addition,
  }) {
    var left = a;
    var right = b;
    var place = 1;
    while (left > 0 || right > 0) {
      final needsRegrouping = addition
          ? (left % 10) + (right % 10) >= 10
          : (left % 10) < (right % 10);
      if (needsRegrouping) return place;
      left ~/= 10;
      right ~/= 10;
      place *= 10;
    }
    return null;
  }

  static String _placeLabel(int place) => switch (place) {
        1 => 'Einer-Spalte',
        10 => 'Zehner-Spalte',
        100 => 'Hunderter-Spalte',
        1000 => 'Tausender-Spalte',
        10000 => 'Zehntausender-Spalte',
        100000 => 'Hunderttausender-Spalte',
        _ => 'betroffenen Stelle',
      };

  static bool _landsOnNextTen(MathFact fact) {
    if (fact.a % 10 == 0 || fact.b <= 0) return false;
    final nextTen = ((fact.a ~/ 10) + 1) * 10;
    return fact.result == nextTen;
  }

  static bool _needsAdditionBridge(MathFact fact) =>
      needsAdditionTenBridge(fact.a, fact.b);

  static bool _needsSubtractionBridge(MathFact fact) =>
      needsSubtractionTenBridge(fact.a, fact.b);

  static String _romanText(int value) {
    const pairs = <(int, String)>[
      (100, 'C'),
      (90, 'XC'),
      (50, 'L'),
      (40, 'XL'),
      (10, 'X'),
      (9, 'IX'),
      (5, 'V'),
      (4, 'IV'),
      (1, 'I'),
    ];
    var rest = value;
    final out = StringBuffer();
    for (final pair in pairs) {
      while (rest >= pair.$1) {
        out.write(pair.$2);
        rest -= pair.$1;
      }
    }
    return out.toString();
  }

  static List<int> _numbers(String value) => RegExp(r'\d+')
      .allMatches(value)
      .map((match) => int.parse(match.group(0)!))
      .toList();

  static List<String> _numberChoices(
    int correct, {
    required int maxValue,
  }) {
    final upperBound = max(maxValue, correct);
    final targetCount = min(4, upperBound + 1);
    final values = <int>{correct};
    for (final offset in [1, -1, 2, -2, 10, -10]) {
      final candidate = correct + offset;
      if (candidate >= 0 && candidate <= upperBound) values.add(candidate);
      if (values.length >= targetCount) break;
    }
    for (var next = 0;
        next <= upperBound && values.length < targetCount;
        next += 1) {
      values.add(next);
    }
    final list = values.take(targetCount).toList()..sort();
    return list.map((value) => '$value').toList();
  }
}
