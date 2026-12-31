import 'dart:math';

import 'arithmetic_strategy.dart';
import 'curriculum_exercise.dart';
import 'cube_net.dart';
import 'german_number_words.dart';
import 'error_diagnosis.dart';
import 'learning_methods.dart';
import 'math_fact.dart';
import 'micro_competency.dart';
import 'structured_exercise.dart';
import 'training.dart';

enum RemediationStage { guided, supported, transfer, check }

extension RemediationStageX on RemediationStage {
  String get label => switch (this) {
        RemediationStage.guided => 'Mit Hilfe',
        RemediationStage.supported => 'Weniger Hilfe',
        RemediationStage.transfer => 'Selbst anwenden',
        RemediationStage.check => 'Kontrolle',
      };

  String get description => switch (this) {
        RemediationStage.guided =>
          'Der Rechenweg wird sichtbar und Schritt für Schritt begleitet.',
        RemediationStage.supported =>
          'Nur noch ein kurzer Hinweis hilft beim richtigen Einstieg.',
        RemediationStage.transfer =>
          'Der Rechenweg wird in einer etwas anderen Aufgabe selbst angewendet.',
        RemediationStage.check =>
          'Zum Schluss wird ohne Starthilfe geprüft, ob der Weg schon sicherer ist.',
      };
}

enum RemediationStatus { recurring, inProgress, improved, stable }

extension RemediationStatusX on RemediationStatus {
  String get label => switch (this) {
        RemediationStatus.recurring => 'wiederkehrend',
        RemediationStatus.inProgress => 'wird gefördert',
        RemediationStatus.improved => 'verbessert',
        RemediationStatus.stable => 'stabil',
      };
}

class RemediationProgress {
  const RemediationProgress({
    required this.pattern,
    required this.gradeLevel,
    required this.numberRange,
    required this.status,
    required this.startedAt,
    this.completedAt,
    this.nextReviewAt,
    this.checkCorrect = 0,
    this.checkTotal = 0,
    this.stabilityCorrect = 0,
  });

  final ErrorPattern pattern;
  final GradeLevel gradeLevel;
  final NumberRangeLevel numberRange;
  final RemediationStatus status;
  final DateTime startedAt;
  final DateTime? completedAt;
  final DateTime? nextReviewAt;
  final int checkCorrect;
  final int checkTotal;
  final int stabilityCorrect;

  double get checkAccuracy =>
      checkTotal == 0 ? 0 : checkCorrect / checkTotal;

  RemediationProgress copyWith({
    RemediationStatus? status,
    DateTime? completedAt,
    DateTime? nextReviewAt,
    int? checkCorrect,
    int? checkTotal,
    int? stabilityCorrect,
  }) =>
      RemediationProgress(
        pattern: pattern,
        gradeLevel: gradeLevel,
        numberRange: numberRange,
        status: status ?? this.status,
        startedAt: startedAt,
        completedAt: completedAt ?? this.completedAt,
        nextReviewAt: nextReviewAt ?? this.nextReviewAt,
        checkCorrect: checkCorrect ?? this.checkCorrect,
        checkTotal: checkTotal ?? this.checkTotal,
        stabilityCorrect: stabilityCorrect ?? this.stabilityCorrect,
      );

  Map<String, dynamic> toJson() => {
        'pattern': pattern.name,
        'gradeLevel': gradeLevel.name,
        'numberRange': numberRange.name,
        'status': status.name,
        'startedAt': startedAt.toIso8601String(),
        'completedAt': completedAt?.toIso8601String(),
        'nextReviewAt': nextReviewAt?.toIso8601String(),
        'checkCorrect': checkCorrect,
        'checkTotal': checkTotal,
        'stabilityCorrect': stabilityCorrect,
      };

  factory RemediationProgress.fromJson(Map<String, dynamic> json) =>
      RemediationProgress(
        pattern: ErrorPattern.values.byName(json['pattern'] as String),
        gradeLevel:
            GradeLevel.values.byName(json['gradeLevel'] as String),
        numberRange:
            NumberRangeLevel.values.byName(json['numberRange'] as String),
        status:
            RemediationStatus.values.byName(json['status'] as String),
        startedAt: DateTime.parse(json['startedAt'] as String),
        completedAt: DateTime.tryParse(json['completedAt'] as String? ?? ''),
        nextReviewAt: DateTime.tryParse(json['nextReviewAt'] as String? ?? ''),
        checkCorrect: json['checkCorrect'] as int? ?? 0,
        checkTotal: json['checkTotal'] as int? ?? 0,
        stabilityCorrect: json['stabilityCorrect'] as int? ?? 0,
      );
}

class RemediationTask {
  const RemediationTask({
    required this.stage,
    required this.mode,
    required this.taskKey,
    required this.prompt,
    required this.answer,
    required this.maxAnswerValue,
    required this.hint,
    this.choices,
    this.answerSuffix,
    this.wallValues,
    this.hiddenWallIndex,
    this.clockHour,
    this.clockMinute,
    this.targetCompetency,
    this.cubeNetGiven,
  });

  final RemediationStage stage;
  final TrainingMode mode;
  final String taskKey;
  final String prompt;
  final int answer;
  final int maxAnswerValue;
  final String hint;
  final List<String>? choices;
  final String? answerSuffix;
  final List<int>? wallValues;
  final int? hiddenWallIndex;
  final int? clockHour;
  final int? clockMinute;
  final MicroCompetencyId? targetCompetency;
  final CubeNetGiven? cubeNetGiven;

  MicroCompetencyId? get effectiveTargetCompetency {
    if (targetCompetency != null) return targetCompetency;
    final tags = MicroCompetencyCatalog.tagsForTask(
      mode: mode,
      taskKey: sourceTaskKey,
    );
    if (tags.isEmpty) return null;
    var strongest = tags.first;
    for (final tag in tags.skip(1)) {
      if (tag.weight > strongest.weight) strongest = tag;
    }
    return strongest.id;
  }

  bool get usesChoices => choices != null && choices!.isNotEmpty;

  String get sourceTaskKey {
    if (!taskKey.startsWith('remediation:')) return taskKey;
    final first = taskKey.indexOf(':');
    final second = taskKey.indexOf(':', first + 1);
    return second < 0 || second + 1 >= taskKey.length
        ? taskKey
        : taskKey.substring(second + 1);
  }
}

class RemediationPlan {
  const RemediationPlan({
    required this.pattern,
    required this.mode,
    required this.tasks,
  });

  final ErrorPattern pattern;
  final TrainingMode mode;
  final List<RemediationTask> tasks;

  String get title => '${pattern.label} gezielt üben';
}

class IndependentStepRecoveryFocus {
  const IndependentStepRecoveryFocus({
    required this.competencyId,
    required this.stepKey,
    required this.label,
    required this.mode,
    required this.lastSeen,
    required this.sourceTaskKey,
    this.reason = StepRecoveryReason.repair,
  });

  final MicroCompetencyId competencyId;
  final String stepKey;
  final String label;
  final TrainingMode mode;
  final DateTime lastSeen;
  final String sourceTaskKey;
  final StepRecoveryReason reason;

  bool get isSpacingReview => reason == StepRecoveryReason.spacingReview;
}

enum StepRecoveryReason { repair, spacingReview }

class StepRecoveryPlan {
  const StepRecoveryPlan({
    required this.focus,
    required this.tasks,
  });

  final IndependentStepRecoveryFocus focus;
  final List<RemediationTask> tasks;

  String get title => focus.isSpacingReview
      ? '${focus.label} nach Abstand prüfen'
      : '${focus.label} kurz festigen';
}

class StepRecoveryGenerator {
  StepRecoveryGenerator({Random? random}) : _random = random ?? Random();

  static const supportedStepKeys = <String>{
    'onesDigit',
    'groupCount',
    'itemsPerGroup',
    'partialGroups',
    'bridgeAmount',
    'remainingAddend',
    'remainingSubtrahend',
    'firstPartialSubtraction',
    'firstComplementJump',
    'secondComplementJump',
    'onesAlignment',
    'regroupDecision',
    'carryDecision',
    'firstPartialProduct',
    'secondPartialProduct',
    'anchorFact',
    'multiplicationCarry',
    'nextMultiplierDigit',
    'firstQuotientDigit',
    'firstDivisionRemainder',
    'storyInfo',
    'storyOperation',
    'storyEquation',
    'storyCalculation',
    'storyInterpretation',
    'divisionTargetQuantity',
    'matchingMultiplicationFact',
    'inverseOperationChoice',
    'wallOperationChoice',
    'moneyOperationChoice',
    'measureOperationChoice',
    'doubleHalfMeaning',
    'unitValue',
    'minutesToNextHour',
    'equalPartSize',
    'decidingPlace',
    'smallestOrderedNumber',
    'numberWordTensOnes',
    'placeValueContribution',
    'gapToAnchor',
    'firstMentalChunk',
    'firstPlaceValueAddition',
    'firstPlaceValueSubtraction',
    'firstPlaceValueProduct',
    'firstPlaceValueQuotient',
    'placeValueChunkOrder',
    'additionRegroupAction',
    'subtractionUnbundleAction',
    'subtractionAcrossZeroUnbundle',
    'partialProductPlacement',
    'partialQuotientRemainder',
    'nextPlaceValueAddition',
    'finalPlaceValueAddition',
    'nextPlaceValueSubtraction',
    'finalPlaceValueSubtraction',
    'nextPlaceValueProduct',
    'combinePlaceValueProducts',
    'placeValueMultiplicationBaseFact',
    'placeValueMultiplicationResult',
    'nextPlaceValueQuotient',
    'combinePlaceValueQuotients',
    'placeValueDivisionBaseFact',
    'placeValueDivisionResult',
    'lawStructureChoice',
    'reasoningRelationType',
    'referenceEstimate',
    'roundedSummands',
    'errorPlace',
    'unitRelation',
    'minuteSecondRelation',
    'roundingDecisionDigit',
    'minuteHandMinutes',
    'sequenceStepSize',
    'perimeterEdges',
    'areaUnitSquareStructure',
    'tallyFiveBlocks',
    'chartValuesRead',
    'chanceCountRelation',
    'comboFirstBranchCount',
    'calendarWeekRemainder',
    'representationPurpose',
    'volumeLayerCount',
    'romanTensBlockValue',
    'observedFrequencyRelation',
    'scaleOperationChoice',
    'angleReferenceRelation',
    'figureSideFamily',
    'candidateSymmetryAxis',
    'cubeNetLocalFaceRelation',
    'firstRouteSegment',
  };

  static bool supports(String stepKey) => supportedStepKeys.contains(stepKey);

  final Random _random;

  StepRecoveryPlan generate({
    required IndependentStepRecoveryFocus focus,
    required NumberRangeLevel range,
  }) {
    if (!supports(focus.stepKey)) {
      throw ArgumentError.value(
        focus.stepKey,
        'focus.stepKey',
        'Für diesen Teilschritt gibt es noch keinen gezielten Recovery-Pfad.',
      );
    }
    final stages = focus.isSpacingReview
        ? const <RemediationStage>[
            RemediationStage.check,
            RemediationStage.check,
            RemediationStage.check,
          ]
        : const <RemediationStage>[
            RemediationStage.supported,
            RemediationStage.transfer,
            RemediationStage.check,
          ];
    final tasks = <RemediationTask>[];
    final usedKeys = <String>{};
    for (final stage in stages) {
      RemediationTask? selected;
      for (var attempt = 0; attempt < 24; attempt++) {
        final candidate = _task(focus, stage, range);
        selected ??= candidate;
        if (usedKeys.add(candidate.taskKey)) {
          selected = candidate;
          break;
        }
      }
      tasks.add(selected!);
    }
    return StepRecoveryPlan(focus: focus, tasks: tasks);
  }

  RemediationTask _task(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) =>
      switch (focus.stepKey) {
        'onesDigit' => _onesDigit(focus, stage, range),
        'groupCount' =>
          _groups(focus, stage, range, askForGroups: true),
        'itemsPerGroup' =>
          _groups(focus, stage, range, askForGroups: false),
        'partialGroups' => _partialGroupsStep(focus, stage, range),
        'bridgeAmount' => _bridgeAmount(focus, stage, range),
        'remainingAddend' => _remainingAddend(focus, stage, range),
        'remainingSubtrahend' =>
          _remainingSubtrahend(focus, stage, range),
        'firstPartialSubtraction' =>
          _firstPartialSubtractionStep(focus, stage, range),
        'firstComplementJump' =>
          _complementJumpStep(focus, stage, range, second: false),
        'secondComplementJump' =>
          _complementJumpStep(focus, stage, range, second: true),
        'onesAlignment' => _onesAlignment(focus, stage, range),
        'regroupDecision' =>
          _regroupDecision(focus, stage, range, complement: false),
        'carryDecision' => _carryDecision(focus, stage, range),
        'firstPartialProduct' =>
          focus.competencyId == MicroCompetencyId.multiplicationFacts
              ? _multiplicationFactPartialProduct(
                  focus,
                  stage,
                  range,
                  second: false,
                )
              : _firstPartialProduct(focus, stage, range),
        'secondPartialProduct' => _multiplicationFactPartialProduct(
            focus,
            stage,
            range,
            second: true,
          ),
        'anchorFact' => _multiplicationFactAnchor(
            focus,
            stage,
            range,
          ),
        'multiplicationCarry' =>
          _multiplicationCarry(focus, stage, range),
        'nextMultiplierDigit' =>
          _nextMultiplierDigit(focus, stage, range),
        'firstQuotientDigit' => _divisionStep(
            focus,
            stage,
            range,
            askForRemainder: false,
          ),
        'firstDivisionRemainder' => _divisionStep(
            focus,
            stage,
            range,
            askForRemainder: true,
          ),
        'storyInfo' => _storyInfoStep(focus, stage, range),
        'storyOperation' => _storyOperationStep(focus, stage, range),
        'storyEquation' => _storyEquationStep(focus, stage, range),
        'storyCalculation' => _storyCalculationStep(focus, stage, range),
        'storyInterpretation' =>
          _storyInterpretationStep(focus, stage, range),
        'divisionTargetQuantity' =>
          _divisionTargetQuantityStep(focus, stage, range),
        'matchingMultiplicationFact' =>
          _matchingMultiplicationFactStep(focus, stage, range),
        'inverseOperationChoice' =>
          _inverseOperationChoiceStep(focus, stage, range),
        'wallOperationChoice' =>
          _wallOperationChoiceStep(focus, stage, range),
        'moneyOperationChoice' =>
          _moneyOperationChoiceStep(focus, stage, range),
        'measureOperationChoice' =>
          _measureOperationChoiceStep(focus, stage, range),
        'doubleHalfMeaning' =>
          _doubleHalfMeaningStep(focus, stage, range),
        'unitValue' => _proportionalUnitValueStep(focus, stage, range),
        'minutesToNextHour' => _timeDurationFirstJump(focus, stage),
        'equalPartSize' => _fractionEqualPartSizeStep(focus, stage, range),
        'decidingPlace' => _largeNumberDecidingPlaceStep(focus, stage, range),
        'smallestOrderedNumber' =>
          _largeNumberSmallestStep(focus, stage, range),
        'numberWordTensOnes' =>
          _numberWordTensOnesStep(focus, stage),
        'placeValueContribution' =>
          _placeValueContributionStep(focus, stage, range),
        'gapToAnchor' => _strategyGapToAnchorStep(focus, stage, range),
        'firstMentalChunk' =>
          _firstMentalChunkStep(focus, stage, range),
        'firstPlaceValueAddition' ||
        'firstPlaceValueSubtraction' ||
        'firstPlaceValueProduct' ||
        'firstPlaceValueQuotient' ||
        'placeValueChunkOrder' ||
        'additionRegroupAction' ||
        'subtractionUnbundleAction' ||
        'subtractionAcrossZeroUnbundle' ||
        'partialProductPlacement' ||
        'partialQuotientRemainder' ||
        'nextPlaceValueAddition' ||
        'finalPlaceValueAddition' ||
        'nextPlaceValueSubtraction' ||
        'finalPlaceValueSubtraction' ||
        'nextPlaceValueProduct' ||
        'combinePlaceValueProducts' ||
        'placeValueMultiplicationBaseFact' ||
        'placeValueMultiplicationResult' ||
        'nextPlaceValueQuotient' ||
        'combinePlaceValueQuotients' ||
        'placeValueDivisionBaseFact' ||
        'placeValueDivisionResult' => _firstPlaceValueArithmeticStep(
          focus,
          stage,
          range,
        ),
        'lawStructureChoice' =>
          _arithmeticLawStructureStep(focus, stage),
        'reasoningRelationType' =>
          _reasoningRelationTypeStep(focus, stage),
        'referenceEstimate' =>
          _plausibilityReferenceEstimateStep(focus, stage, range),
        'roundedSummands' =>
          _estimationRoundedSummandsStep(focus, stage, range),
        'errorPlace' => _errorPlaceStep(focus, stage, range),
        'unitRelation' => _unitRelationStep(focus, stage, range),
        'minuteSecondRelation' => _minuteSecondRelationStep(focus, stage),
        'roundingDecisionDigit' =>
          _roundingDecisionDigitStep(focus, stage, range),
        'minuteHandMinutes' => _minuteHandMinutesStep(focus, stage, range),
        'sequenceStepSize' => _sequenceStepSizeStep(focus, stage, range),
        'chartValuesRead' => _chartValuesReadStep(focus, stage),
        'chanceCountRelation' => _chanceCountRelationStep(focus, stage),
        'comboFirstBranchCount' => _comboFirstBranchCountStep(focus, stage),
        'calendarWeekRemainder' => _calendarWeekRemainderStep(focus, stage),
        'representationPurpose' => _representationPurposeStep(focus, stage),
        'volumeLayerCount' => _volumeLayerCountStep(focus, stage),
        'romanTensBlockValue' => _romanTensBlockValueStep(focus, stage),
        'observedFrequencyRelation' =>
          _observedFrequencyRelationStep(focus, stage),
        'scaleOperationChoice' => _scaleOperationChoiceStep(focus, stage),
        'angleReferenceRelation' => _angleReferenceRelationStep(focus, stage),
        'figureSideFamily' => _figureSideFamilyStep(focus, stage),
        'candidateSymmetryAxis' => _candidateSymmetryAxisStep(focus, stage),
        'cubeNetLocalFaceRelation' =>
          _cubeNetLocalFaceRelationStep(focus, stage),
        'firstRouteSegment' => _firstRouteSegmentStep(focus, stage),
        'tallyFiveBlocks' => _tallyFiveBlocksStep(focus, stage),
        'perimeterEdges' => _perimeterEdgesStep(focus, stage, range),
        'areaUnitSquareStructure' =>
          _areaUnitSquareStructureStep(focus, stage, range),
        _ => throw StateError('Nicht unterstützter Teilschritt: ${focus.stepKey}'),
      };

  RemediationTask _firstPartialSubtractionStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    final tensOptions = max(1, min(4, (limit - 10) ~/ 10));
    final firstPart = (1 + _random.nextInt(tensOptions)) * 10;
    final rest = _between(1, 9);
    final subtrahend = firstPart + rest;
    final minimumStart = subtrahend + 1;
    final start = _between(
      minimumStart,
      max(minimumStart, min(limit, minimumStart + 30)),
    );
    final afterFirst = start - firstPart;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'first-partial-subtraction:$start:$subtrahend:$firstPart',
      prompt:
          '$start − $subtrahend: Zerlege $subtrahend in $firstPart + $rest. Rechne nur den ersten Schritt $start − $firstPart. Wo landest du?',
      answer: afterFirst,
      max: limit,
      hint:
          'Nimm zuerst nur den gut rechenbaren ersten Teil weg. Der Rest $rest kommt erst danach.',
    );
  }

  RemediationTask _complementJumpStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range, {
    required bool second,
  }) {
    final limit = max(20, min(range.maxValue, 100));
    if (!second) {
      final decade = _between(1, max(1, min(8, limit ~/ 10 - 1))) * 10;
      final ones = _between(1, 9);
      final from = min(decade + ones, limit - 1);
      final target = min(((from ~/ 10) + 1) * 10, limit);
      final jump = target - from;
      return _numeric(
        focus: focus,
        stage: stage,
        key: 'first-complement-jump:$from:$target',
        prompt: 'Ergänze von $from bis zum nächsten vollen Zehner $target. Wie groß ist der erste Sprung?',
        answer: jump,
        max: max(10, limit),
        hint: 'Ergänze nur die Einer bis zum nächsten Zehner. Noch nicht bis zum Endwert springen.',
      );
    }

    final fromDecade = _between(1, max(1, min(7, limit ~/ 10 - 1))) * 10;
    final maxSteps = max(1, min(4, (limit - fromDecade) ~/ 10));
    final steps = _between(1, maxSteps);
    final target = fromDecade + steps * 10;
    final jump = target - fromDecade;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'second-complement-jump:$fromDecade:$target',
      prompt:
          'Der erste Ergänzungssprung ist geschafft und du bist bei $fromDecade. Wie groß ist der nächste Sprung bis $target?',
      answer: jump,
      max: max(10, limit),
      hint: 'Jetzt springst du zwischen vollen Zehnern. Zähle die Zehnerschritte und fasse sie zusammen.',
    );
  }

  RemediationTask _partialGroupsStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    final each = _between(2, min(9, max(2, limit ~/ 3)));
    final maxGroups = max(3, min(8, limit ~/ each));
    final groups = _between(3, maxGroups);
    final partial = 2 * each;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'partial-groups:$groups:$each',
      prompt:
          '$groups gleich große Gruppen enthalten je $each Dinge. Fasse zuerst nur 2 Gruppen zusammen. Wie viele Dinge sind das?',
      answer: partial,
      max: limit,
      hint: 'Für diesen Zwischenschritt zählt nur 2 × $each. Die übrigen Gruppen kommen später dazu.',
    );
  }

  RemediationTask _cubeNetLocalFaceRelationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceRelation = focus.sourceTaskKey.contains(':local:opposite:')
        ? 'opposite'
        : focus.sourceTaskKey.contains(':local:adjacent:')
            ? 'adjacent'
            : null;

    var relation =
        stage == RemediationStage.supported && sourceRelation != null
            ? sourceRelation
            : (_random.nextBool() ? 'opposite' : 'adjacent');
    if (stage == RemediationStage.transfer && sourceRelation != null) {
      relation = sourceRelation == 'opposite' ? 'adjacent' : 'opposite';
    }

    const choices = <String>[
      'A und C liegen sich gegenüber',
      'A und C sind Nachbarflächen',
    ];
    final straight = relation == 'opposite';
    return _choice(
      focus: focus,
      stage: stage,
      key: 'cube-net-local-face:$relation',
      prompt: straight
          ? 'Drei Quadrate A–B–C liegen in einer geraden Reihe. B bleibt liegen, A und C werden an B hochgefaltet. Wie liegen A und C danach zueinander?'
          : 'A liegt links von B, C liegt oberhalb von B. B bleibt liegen, A und C werden an B hochgefaltet. Wie liegen A und C danach zueinander?',
      choices: choices,
      answer: straight ? 0 : 1,
      hint:
          'Falte nur diese drei Flächen. In einer geraden A–B–C-Reihe zeigen A und C nach dem Hochklappen auf gegenüberliegende Seiten; bei der L-Form treffen sie sich als Nachbarflächen. Ob ein ganzes Würfelnetz funktioniert, ist hier noch nicht gefragt.',
    );
  }

  RemediationTask _firstRouteSegmentStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    const tokens = <String>['right', 'up', 'left', 'down'];
    final sourceMatch = RegExp(
      r'plan:route:(right|up|left|down):(\d+):',
    ).firstMatch(focus.sourceTaskKey);
    final sourceToken = sourceMatch?.group(1);
    final sourceLength = int.tryParse(sourceMatch?.group(2) ?? '');

    String token = tokens[_random.nextInt(tokens.length)];
    var length = _between(2, 6);

    if (stage == RemediationStage.supported &&
        sourceToken != null &&
        sourceLength != null) {
      token = sourceToken;
      length = sourceLength;
    } else if (stage == RemediationStage.transfer && sourceToken != null) {
      final sourceIndex = tokens.indexOf(sourceToken);
      token = tokens[(sourceIndex + 1 + _random.nextInt(3)) % tokens.length];
      if (sourceLength != null) {
        length = sourceLength == 6 ? 5 : sourceLength + 1;
      }
    }

    String label(String value) => switch (value) {
          'right' => 'nach rechts',
          'up' => 'nach oben',
          'left' => 'nach links',
          _ => 'nach unten',
        };
    String opposite(String value) => switch (value) {
          'right' => 'left',
          'left' => 'right',
          'up' => 'down',
          _ => 'up',
        };
    String arrow(String value) => switch (value) {
          'right' => '→',
          'up' => '↑',
          'left' => '←',
          _ => '↓',
        };

    final correct = '$length Felder ${label(token)}';
    final choices = <String>[
      correct,
      '$length Felder ${label(opposite(token))}',
      '${length + 1} Felder ${label(token)}',
    ];
    final arrows = List.filled(length, arrow(token)).join(' ');

    return _choice(
      focus: focus,
      stage: stage,
      key: 'route-first-segment:$token:$length',
      prompt:
          'Lies nur diesen ersten Pfeilblock: $arrows\nWie lautet der Wegabschnitt?',
      choices: choices,
      answer: 0,
      hint:
          'Bestimme Richtung und Anzahl der Pfeile gemeinsam. Die restliche Route ist für diesen Teilschritt noch nicht wichtig.',
    );
  }

  RemediationTask _candidateSymmetryAxisStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final sourceShape = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2]
        : null;
    final sourceCandidate =
        sourceNumbers.isNotEmpty ? sourceNumbers.last : null;

    var shape = _random.nextInt(4);
    var candidate = _random.nextInt(2);

    if (stage == RemediationStage.supported &&
        sourceShape != null &&
        sourceCandidate != null &&
        sourceShape >= 0 &&
        sourceShape <= 3 &&
        sourceCandidate >= 0 &&
        sourceCandidate <= 1) {
      shape = sourceShape;
      candidate = sourceCandidate;
    }

    if (stage == RemediationStage.transfer &&
        sourceShape != null &&
        sourceCandidate != null &&
        sourceShape >= 0 &&
        sourceShape <= 3 &&
        sourceCandidate >= 0 &&
        sourceCandidate <= 1) {
      shape = sourceShape;
      candidate = 1 - sourceCandidate;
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

    return _choice(
      focus: focus,
      stage: stage,
      key: 'candidate-symmetry-axis:$shape:$candidate',
      prompt:
          'Prüfe beim $shapeName $lineDescription. Ist diese Linie eine Symmetrieachse?',
      choices: choices,
      answer: candidate == 0 ? 0 : 1,
      hint:
          'Denke an Falten oder Spiegeln: Eine echte Symmetrieachse legt beide Hälften deckungsgleich aufeinander. Die Gesamtzahl aller Achsen brauchst du hier noch nicht.',
    );
  }

  RemediationTask _figureSideFamilyStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final rawSource = sourceNumbers.isEmpty ? null : sourceNumbers.last;
    final sourceVariant =
        rawSource != null && rawSource >= 0 && rawSource <= 3
            ? rawSource
            : null;

    var variant = stage == RemediationStage.supported &&
            sourceVariant != null
        ? sourceVariant
        : _random.nextInt(4);
    if (stage == RemediationStage.transfer && sourceVariant != null) {
      variant = switch (sourceVariant) {
        0 => 2,
        1 => 3,
        2 => 0,
        _ => 1,
      };
    }

    final prompt = switch (variant) {
      0 =>
        'Eine Figur hat vier gleich lange Seiten und vier rechte Winkel. Zu welcher Grundfamilie gehört sie?',
      1 =>
        'Eine Figur hat vier Seiten und vier rechte Winkel. Zu welcher Grundfamilie gehört sie?',
      2 =>
        'Eine Figur hat drei gleich lange Seiten. Zu welcher Grundfamilie gehört sie?',
      _ =>
        'Eine Figur hat drei Seiten, davon mindestens zwei gleich lang. Zu welcher Grundfamilie gehört sie?',
    };
    const choices = <String>['Dreieck', 'Viereck'];
    final answer = variant <= 1 ? 1 : 0;

    return _choice(
      focus: focus,
      stage: stage,
      key: 'figure-side-family:$variant',
      prompt: prompt,
      choices: choices,
      answer: answer,
      hint:
          'Entscheide nur nach der Seitenzahl zwischen Dreieck und Viereck. Quadrat, Rechteck oder Dreiecksart kommen erst im nächsten Schritt.',
    );
  }

  RemediationTask _angleReferenceRelationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    const relations = <String>['smaller', 'equal', 'larger'];
    final sourceRelation = focus.sourceTaskKey.contains(':smaller:')
        ? 'smaller'
        : focus.sourceTaskKey.contains(':larger:')
            ? 'larger'
            : focus.sourceTaskKey.contains(':equal:') ||
                    focus.sourceTaskKey.contains(':right:')
                ? 'equal'
                : null;

    var relation = stage == RemediationStage.supported &&
            sourceRelation != null
        ? sourceRelation
        : relations[_random.nextInt(relations.length)];
    if (stage == RemediationStage.transfer && sourceRelation != null) {
      relation =
          relations[(relations.indexOf(sourceRelation) + 1) % relations.length];
    }

    const choices = <String>[
      'kleiner als ein rechter Winkel',
      'genau so groß wie ein rechter Winkel',
      'größer als ein rechter Winkel',
    ];
    final answer = relations.indexOf(relation);
    final description = switch (relation) {
      'smaller' => 'enger als eine Rechteck-Ecke',
      'equal' => 'genau wie eine Rechteck-Ecke',
      _ => 'weiter geöffnet als eine Rechteck-Ecke',
    };

    return _choice(
      focus: focus,
      stage: stage,
      key: 'angle-reference-relation:$relation',
      prompt:
          'Ein Winkel ist $description. Wie groß ist er im Vergleich zu einem rechten Winkel?',
      choices: choices,
      answer: answer,
      hint:
          'Die Ecke eines rechteckigen Blattes ist deine Referenz für einen rechten Winkel. Vergleiche nur kleiner, gleich oder größer; benenne die Winkelart noch nicht.',
    );
  }

  RemediationTask _scaleOperationChoiceStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final sourceScale = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2]
        : null;
    final sourceCm = sourceNumbers.isNotEmpty ? sourceNumbers.last : null;
    const scales = <int>[10, 100, 1000];

    var scale = stage == RemediationStage.supported &&
            sourceScale != null &&
            scales.contains(sourceScale)
        ? sourceScale
        : scales[_random.nextInt(scales.length)];
    var cm = stage == RemediationStage.supported &&
            sourceCm != null &&
            sourceCm >= 2 &&
            sourceCm <= 8
        ? sourceCm
        : _between(2, 8);

    if (stage == RemediationStage.transfer &&
        sourceScale != null &&
        sourceCm != null) {
      final scaleIndex = scales.contains(sourceScale)
          ? scales.indexOf(sourceScale)
          : 0;
      scale = scales[(scaleIndex + 1) % scales.length];
      cm = sourceCm >= 8 ? 7 : max(2, sourceCm + 1);
    }

    const choices = <String>[
      'Planlänge × Meter pro Zentimeter',
      'Planlänge + Meter pro Zentimeter',
      'Meter pro Zentimeter ÷ Planlänge',
    ];

    return _choice(
      focus: focus,
      stage: stage,
      key: 'scale-operation-choice:$scale:$cm',
      prompt:
          'Im Plan entsprechen 1 cm genau $scale m. Die Planstrecke ist $cm cm lang. Welche Rechenoperation brauchst du, um die echte Strecke zu bestimmen?',
      choices: choices,
      answer: 0,
      hint:
          'Jeder Zentimeter im Plan steht für dieselbe reale Strecke. Mehrere Zentimeter bedeuten dieselbe Zuordnung mehrfach: Die eigentliche Zahl rechnest du erst danach aus.',
    );
  }

  RemediationTask _observedFrequencyRelationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final sourceTrials = sourceNumbers.length >= 3
        ? sourceNumbers[sourceNumbers.length - 3]
        : null;
    final sourceRed = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2]
        : null;
    final sourceBlue = sourceNumbers.isNotEmpty
        ? sourceNumbers.last
        : null;

    var trials = stage == RemediationStage.supported &&
            sourceTrials != null &&
            sourceRed != null &&
            sourceBlue != null &&
            sourceRed + sourceBlue == sourceTrials
        ? sourceTrials
        : [20, 30, 40][_random.nextInt(3)];
    var red = stage == RemediationStage.supported &&
            sourceTrials != null &&
            sourceRed != null &&
            sourceBlue != null &&
            sourceRed + sourceBlue == sourceTrials
        ? sourceRed
        : _between(4, trials - 4);
    var blue = trials - red;

    if (stage == RemediationStage.transfer &&
        sourceTrials != null &&
        sourceRed != null &&
        sourceBlue != null &&
        sourceRed + sourceBlue == sourceTrials) {
      trials = sourceTrials;
      if (sourceRed != sourceBlue) {
        red = sourceBlue;
        blue = sourceRed;
      } else {
        red = min(trials - 4, sourceRed + 1);
        blue = trials - red;
      }
    }

    final relation = red > blue
        ? '$red > $blue'
        : red < blue
            ? '$red < $blue'
            : '$red = $blue';
    final choices = <String>[
      '$red > $blue',
      '$red < $blue',
      '$red = $blue',
    ];

    return _choice(
      focus: focus,
      stage: stage,
      key: 'observed-frequency-relation:$trials:$red:$blue',
      prompt:
          'Ein Zufallsexperiment wurde $trials-mal wiederholt: Rot trat $red-mal auf, Blau $blue-mal. Welche Zahlenbeziehung beschreibt zuerst nur die beobachteten Häufigkeiten?',
      choices: choices,
      answer: choices.indexOf(relation),
      hint:
          'Vergleiche nur die beiden beobachteten Anzahlen mit >, < oder =. Eine Aussage über „häufiger“ kommt erst danach.',
    );
  }

  RemediationTask _romanTensBlockValueStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final rawSource = sourceNumbers.isEmpty ? null : sourceNumbers.last;
    final sourceValue = rawSource != null &&
            rawSource >= 11 &&
            rawSource <= 99 &&
            rawSource % 10 != 0
        ? rawSource
        : null;
    final compact = sourceValue != null && sourceValue < 50;
    final maxTens = compact ? 40 : 90;

    var value = stage == RemediationStage.supported && sourceValue != null
        ? sourceValue
        : _romanRecoveryValue(maxTens);
    if (stage == RemediationStage.transfer && sourceValue != null) {
      final sourceTens = (sourceValue ~/ 10) * 10;
      final sourceOnes = sourceValue % 10;
      final nextTens =
          sourceTens >= maxTens ? max(10, sourceTens - 10) : sourceTens + 10;
      final nextOnes = sourceOnes == 9 ? 1 : sourceOnes + 1;
      value = nextTens + nextOnes;
    }

    final tens = (value ~/ 10) * 10;
    final roman = _romanRecoveryText(value);
    final tensRoman = _romanRecoveryText(tens);

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'roman-tens-block:$value',
      prompt:
          'Die römische Zahl $roman beginnt mit dem Zehnerblock $tensRoman. Welchen Wert hat nur dieser Zehnerblock?',
      answer: tens,
      max: 90,
      hint:
          'Lies zuerst nur den Zehnerblock. Die restlichen Einerzeichen werden erst im nächsten Schritt ergänzt.',
    );
  }

  int _romanRecoveryValue(int maxTens) {
    final tens = 10 * _between(1, maxTens ~/ 10);
    final ones = _between(1, 9);
    return tens + ones;
  }

  String _romanRecoveryText(int value) {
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

  RemediationTask _volumeLayerCountStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final sourceLength = sourceNumbers.length >= 3
        ? sourceNumbers[sourceNumbers.length - 3]
        : null;
    final sourceWidth = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2]
        : null;
    final sourceHeight = sourceNumbers.isNotEmpty
        ? sourceNumbers.last
        : null;
    final compactSource = sourceLength != null &&
        sourceWidth != null &&
        sourceHeight != null &&
        sourceLength >= 2 &&
        sourceLength <= 4 &&
        sourceWidth >= 2 &&
        sourceWidth <= 4 &&
        sourceHeight >= 2 &&
        sourceHeight <= 3;
    final maxLength = compactSource ? 4 : 8;
    final maxWidth = compactSource ? 4 : 6;
    final maxHeight = compactSource ? 3 : 5;

    var length =
        stage == RemediationStage.supported && sourceLength != null
            ? sourceLength.clamp(2, maxLength).toInt()
            : _between(2, maxLength);
    var width =
        stage == RemediationStage.supported && sourceWidth != null
            ? sourceWidth.clamp(2, maxWidth).toInt()
            : _between(2, maxWidth);
    var height =
        stage == RemediationStage.supported && sourceHeight != null
            ? sourceHeight.clamp(2, maxHeight).toInt()
            : _between(2, maxHeight);

    if (stage == RemediationStage.transfer &&
        sourceLength != null &&
        sourceWidth != null &&
        sourceHeight != null) {
      length = sourceLength >= maxLength ? max(2, sourceLength - 1) : sourceLength + 1;
      width = sourceWidth.clamp(2, maxWidth).toInt();
      height = sourceHeight >= maxHeight ? max(2, sourceHeight - 1) : sourceHeight + 1;
    }

    final layerCount = length * width;

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'volume-layer-count:$length:$width:$height',
      prompt:
          'Ein Quader ist $length Würfel lang, $width Würfel breit und $height Schichten hoch. Wie viele Einheitswürfel liegen in genau einer Schicht?',
      answer: layerCount,
      max: 48,
      hint:
          'Betrachte nur eine Schicht: Länge × Breite. Die Höhe wird in diesem Zwischenschritt noch nicht mitmultipliziert.',
    );
  }

  RemediationTask _representationPurposeStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    const choices = <String>[
      'beim laufenden Zählen direkt mitführen',
      'exakte Werte geordnet nachschlagen',
      'Größen auf einen Blick vergleichen',
    ];
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final rawSource = sourceNumbers.isEmpty ? null : sourceNumbers.last;
    final sourceKind =
        rawSource != null && rawSource >= 0 && rawSource <= 2 ? rawSource : null;

    var kind = stage == RemediationStage.supported && sourceKind != null
        ? sourceKind
        : _random.nextInt(3);
    if (stage == RemediationStage.transfer && sourceKind != null) {
      kind = (sourceKind + 1) % 3;
    }

    final prompt = switch (kind) {
      0 =>
        'Bei einer Klassenbefragung möchtest du jede neue Stimme sofort erfassen. Was soll deine Datendarstellung vor allem leisten?',
      1 =>
        'Du möchtest die genauen Besucherzahlen von Montag bis Freitag später schnell nachschlagen. Was soll deine Datendarstellung vor allem leisten?',
      _ =>
        'Du möchtest sofort erkennen, welche von mehreren Gruppen am größten ist. Was soll deine Datendarstellung vor allem leisten?',
    };

    return _choice(
      focus: focus,
      stage: stage,
      key: 'representation-purpose:$kind',
      prompt: prompt,
      choices: choices,
      answer: kind,
      hint:
          'Achte nur auf den Zweck: laufend mitzählen, geordnet nachschlagen oder schnell vergleichen. Die konkrete Darstellungsform kommt erst danach.',
    );
  }

  RemediationTask _calendarWeekRemainderStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    const dayOptions = <int>[3, 7, 10, 14];
    const choices = <String>[
      '3 Tage',
      '1 Woche',
      '1 Woche + 3 Tage',
      '2 Wochen',
    ];
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final rawSource = sourceNumbers.isEmpty ? null : sourceNumbers.last;
    final sourceDays =
        rawSource != null && dayOptions.contains(rawSource) ? rawSource : null;

    var addDays = stage == RemediationStage.supported && sourceDays != null
        ? sourceDays
        : dayOptions[_random.nextInt(dayOptions.length)];
    if (stage == RemediationStage.transfer && sourceDays != null) {
      final sourceIndex = dayOptions.indexOf(sourceDays);
      addDays = dayOptions[(sourceIndex + 1) % dayOptions.length];
    }

    final correct = switch (addDays) {
      3 => '3 Tage',
      7 => '1 Woche',
      10 => '1 Woche + 3 Tage',
      _ => '2 Wochen',
    };

    return _choice(
      focus: focus,
      stage: stage,
      key: 'calendar-week-remainder:$addDays',
      prompt:
          'Du willst im Kalender $addDays Tage weitergehen. Welche Zerlegung in Wochen und Resttage passt?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Eine Woche hat 7 Tage. Plane erst ganze Wochen und dann mögliche Resttage; das Zieldatum brauchst du hier noch nicht.',
    );
  }

  RemediationTask _comboFirstBranchCountStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final sourceFirst = sourceNumbers.length >= 3
        ? sourceNumbers[sourceNumbers.length - 3].clamp(2, 6).toInt()
        : null;
    final sourceSecond = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2].clamp(2, 5).toInt()
        : null;
    final sourceThird = sourceNumbers.isNotEmpty
        ? sourceNumbers.last.clamp(1, 3).toInt()
        : null;
    final sourceFamily = focus.sourceTaskKey.contains(':combo:clothes:')
        ? 'clothes'
        : focus.sourceTaskKey.contains(':combo:icecream:')
            ? 'icecream'
            : focus.sourceTaskKey.contains(':combo:symbols:')
                ? 'symbols'
                : null;
    const families = ['clothes', 'icecream', 'symbols'];

    var family = stage == RemediationStage.supported && sourceFamily != null
        ? sourceFamily
        : families[_random.nextInt(families.length)];
    var first = stage == RemediationStage.supported && sourceFirst != null
        ? sourceFirst
        : _between(2, 6);
    var second = stage == RemediationStage.supported && sourceSecond != null
        ? sourceSecond
        : _between(2, 5);
    var third = stage == RemediationStage.supported && sourceThird != null
        ? sourceThird
        : (_random.nextBool() ? 1 : _between(2, 3));

    if (stage == RemediationStage.transfer &&
        sourceFirst != null &&
        sourceSecond != null &&
        sourceThird != null) {
      first = sourceFirst == 6 ? 5 : sourceFirst + 1;
      second = sourceSecond == 5 ? 4 : sourceSecond + 1;
      third = sourceThird;
      if (sourceFamily != null) {
        family = families[(families.indexOf(sourceFamily) + 1) % families.length];
      }
    }

    final branchCount = second * third;
    final context = switch (family) {
      'clothes' => third > 1
          ? '$first T-Shirts, $second Hosen und $third Mützen'
          : '$first T-Shirts und $second Hosen',
      'icecream' => third > 1
          ? '$first Eissorten, $second Soßen und $third Streuselarten'
          : '$first Eissorten und $second Soßen',
      _ => third > 1
          ? '$first Symbole, $second Farben und $third Rahmen'
          : '$first Symbole und $second Farben',
    };
    final fixed = switch (family) {
      'clothes' => 'T-Shirt',
      'icecream' => 'Eissorte',
      _ => 'Symbol',
    };

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'combo-first-branch:$family:$first:$second:$third',
      prompt:
          '$context. Halte genau einen $fixed fest. Wie viele Kombinationen entstehen mit diesem einen $fixed?',
      answer: branchCount,
      max: 15,
      hint:
          'Bearbeite nur einen Ast: Halte die erste Auswahl fest und kombiniere darunter alle Möglichkeiten der übrigen Kategorien. Die Gesamtzahl kommt erst danach.',
    );
  }

  RemediationTask _chanceCountRelationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final sourceRed = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2].clamp(1, 9).toInt()
        : null;
    final sourceBlue = sourceNumbers.isNotEmpty
        ? sourceNumbers.last.clamp(1, 9).toInt()
        : null;

    var red = stage == RemediationStage.supported && sourceRed != null
        ? sourceRed
        : _between(1, 9);
    var blue = stage == RemediationStage.supported && sourceBlue != null
        ? sourceBlue
        : _between(1, 9);

    if (stage == RemediationStage.transfer &&
        sourceRed != null &&
        sourceBlue != null) {
      if (sourceRed != sourceBlue) {
        red = sourceBlue;
        blue = sourceRed;
      } else {
        red = sourceRed == 9 ? 8 : sourceRed + 1;
        blue = sourceBlue;
      }
    }

    final correct = red > blue
        ? '$red > $blue'
        : red < blue
            ? '$red < $blue'
            : '$red = $blue';
    final choices = <String>[
      '$red > $blue',
      '$red < $blue',
      '$red = $blue',
    ]..shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key: 'chance-count-relation:$red:$blue',
      prompt:
          'Im Beutel liegen $red rote und $blue blaue Kugeln. Welche Zahlenbeziehung vergleicht die beiden Anzahlen korrekt?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Vergleiche zuerst nur die beiden Anzahlen mit >, < oder =. Die Wahrscheinlichkeitsaussage kommt erst danach.',
    );
  }

  RemediationTask _chartValuesReadStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceValues = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList(growable: false);
    final source = sourceValues.length >= 4
        ? sourceValues
            .sublist(sourceValues.length - 4)
            .map((value) => value.clamp(2, 12).toInt())
            .toList(growable: false)
        : null;

    var values = stage == RemediationStage.supported && source != null
        ? List<int>.of(source)
        : List<int>.generate(4, (_) => _between(2, 12));

    if (stage == RemediationStage.transfer &&
        source != null &&
        _sameIntList(values, source)) {
      values = List<int>.of(values);
      values[0] = values[0] == 12 ? 11 : values[0] + 1;
    }

    String format(List<int> data) => data.join(' · ');

    List<int> changedAt(int index) {
      final changed = List<int>.of(values);
      changed[index] = changed[index] == 12
          ? changed[index] - 1
          : changed[index] + 1;
      return changed;
    }

    final correct = format(values);
    final choices = <String>[
      correct,
      format(changedAt(0)),
      format(changedAt(1)),
      format(changedAt(2)),
    ]..shuffle(_random);
    final labels = ['Rot', 'Blau', 'Grün', 'Gelb'];
    final chart = List<String>.generate(
      4,
      (index) =>
          '${labels[index]}: ${List<String>.filled(values[index], '■').join()}',
    ).join('\n');

    return _choice(
      focus: focus,
      stage: stage,
      key: 'chart-values:${values.join('-')}',
      prompt:
          'Balkendiagramm (1 Kästchen = 1):\n$chart\nWelche Werte liest du in der Reihenfolge Rot, Blau, Grün, Gelb ab?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Lies jeden Balken an derselben Skala ab. Werte erst aus, wenn die Einzelwerte feststehen.',
    );
  }

  bool _sameIntList(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  RemediationTask _tallyFiveBlocksStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = focus.sourceTaskKey
        .split(':')
        .map(int.tryParse)
        .whereType<int>()
        .toList(growable: false);
    final sourceCount =
        sourceNumbers.isEmpty ? null : sourceNumbers.last.clamp(6, 40).toInt();
    final limit = sourceCount != null && sourceCount > 24 ? 40 : 24;

    var count = stage == RemediationStage.supported && sourceCount != null
        ? sourceCount
        : _between(6, limit);

    if (stage == RemediationStage.transfer &&
        sourceCount != null &&
        count ~/ 5 == sourceCount ~/ 5) {
      final sourceGroups = sourceCount ~/ 5;
      count = sourceGroups < limit ~/ 5
          ? min(limit, (sourceGroups + 1) * 5 + 1)
          : max(6, (sourceGroups - 1) * 5 + 1);
    }

    final groups = count ~/ 5;
    final rest = count % 5;
    final tally = [
      ...List<String>.filled(groups, '||||/'),
      if (rest > 0) List<String>.filled(rest, '|').join(),
    ].join(' ');

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'tally-five-blocks:$count',
      prompt:
          'Strichliste: $tally\nWie viele vollständige Fünferblöcke siehst du?',
      answer: groups,
      max: 8,
      hint:
          'Zähle zuerst nur die vollständigen Fünferblöcke. Die einzelnen Reststriche gehören noch nicht zu diesem Schritt.',
    );
  }

  RemediationTask _areaUnitSquareStructureStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final sourceNumbers = focus.sourceTaskKey
        .split(':')
        .map(int.tryParse)
        .whereType<int>()
        .toList(growable: false);
    final sourceWidth = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2]
        : null;
    final sourceHeight =
        sourceNumbers.isNotEmpty ? sourceNumbers.last : null;
    final limit = max(6, min(25, range.maxValue));

    var width = stage == RemediationStage.supported && sourceWidth != null
        ? sourceWidth.clamp(2, limit).toInt()
        : _between(2, limit);
    final height =
        stage == RemediationStage.supported && sourceHeight != null
            ? sourceHeight.clamp(2, limit).toInt()
            : _between(2, limit);

    if (stage == RemediationStage.transfer &&
        sourceWidth != null &&
        sourceHeight != null &&
        width == sourceWidth &&
        height == sourceHeight) {
      width = width < limit ? width + 1 : max(2, width - 1);
    }

    final correct = '$width × $height';
    final choices = <String>[
      correct,
      '$width + $height',
      '$width + $height + $width + $height',
      '$width ÷ $height',
    ]..shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key: 'area-unit-squares:$width:$height',
      prompt:
          'Ein Rechteck ist $width cm lang und $height cm breit. Stell dir das Innere mit 1-cm²-Quadraten ausgelegt vor. Welche Rechnung zählt alle Quadrate als Zeilen × Spalten?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Für die Fläche ordnest du die Einheitsquadrate in Zeilen und Spalten. Multipliziere deren Anzahlen, ohne das Produkt schon auszurechnen.',
    );
  }

  RemediationTask _perimeterEdgesStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final sourceNumbers = focus.sourceTaskKey
        .split(':')
        .map(int.tryParse)
        .whereType<int>()
        .toList(growable: false);
    final sourceWidth = sourceNumbers.length >= 2
        ? sourceNumbers[sourceNumbers.length - 2]
        : null;
    final sourceHeight =
        sourceNumbers.isNotEmpty ? sourceNumbers.last : null;
    final limit = max(6, min(25, range.maxValue));

    var width = stage == RemediationStage.supported && sourceWidth != null
        ? sourceWidth.clamp(2, limit).toInt()
        : _between(2, limit);
    final height = stage == RemediationStage.supported && sourceHeight != null
        ? sourceHeight.clamp(2, limit).toInt()
        : _between(2, limit);

    if (stage == RemediationStage.transfer &&
        sourceWidth != null &&
        sourceHeight != null &&
        width == sourceWidth &&
        height == sourceHeight) {
      width = width < limit ? width + 1 : max(2, width - 1);
    }

    final correct =
        '$width cm + $height cm + $width cm + $height cm';
    final choices = <String>[
      correct,
      '$width cm + $height cm',
      '$width cm × $height cm',
      '$width cm + $width cm + $height cm',
    ]..shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key: 'perimeter-edges:$width:$height',
      prompt:
          'Ein Rechteck ist $width cm lang und $height cm breit. Welche Rechnung enthält genau die vier Randstrecken?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Der Rand hat vier Seiten: zwei mit der Länge und zwei mit der Breite.',
    );
  }

  RemediationTask _onesDigit(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 1000));
    final number = _between(10, limit);
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'place:$number',
      prompt: 'Welche Ziffer steht bei $number an der Einerstelle?',
      answer: number % 10,
      max: 9,
      hint: 'Die Einerstelle ist immer ganz rechts.',
    );
  }

  RemediationTask _groups(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range, {
    required bool askForGroups,
  }) {
    final limit = max(10, min(range.maxValue, 100));
    var groups = _between(2, min(6, limit ~/ 2));
    var each = _between(2, min(6, max(2, limit ~/ groups)));
    for (var attempt = 0;
        attempt < 20 && groups * each > limit;
        attempt++) {
      groups = _between(2, min(6, limit ~/ 2));
      each = _between(2, min(6, max(2, limit ~/ groups)));
    }
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'groups:$groups:$each',
      prompt: askForGroups
          ? '$groups gleich große Gruppen mit je $each Punkten: Wie viele Gruppen sind es?'
          : '$groups gleich große Gruppen mit je $each Punkten: Wie viele Punkte liegen in jeder Gruppe?',
      answer: askForGroups ? groups : each,
      max: 8,
      hint: askForGroups
          ? 'Zähle nur die Gruppen, noch nicht alle Punkte.'
          : 'Schau nur auf eine einzelne Gruppe.',
    );
  }

  RemediationTask _bridgeAmount(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    final decade = _between(1, max(1, limit ~/ 10 - 1));
    final ones = _between(1, 9);
    final a = decade * 10 + ones;
    final nextTen = (decade + 1) * 10;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'bridge:$a:$nextTen',
      prompt: 'Wie viel fehlt von $a bis $nextTen?',
      answer: nextTen - a,
      max: 10,
      hint: 'Ergänze nur bis zum nächsten vollen Zehner.',
    );
  }

  RemediationTask _remainingAddend(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    final decade = _between(1, max(1, limit ~/ 10 - 1));
    final ones = _between(2, 9);
    final a = decade * 10 + ones;
    final toTen = 10 - ones;
    final b = _between(toTen + 1, 9);
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'add-rest:$a:$b',
      prompt:
          'Bei $a + $b werden zuerst $toTen bis zum nächsten Zehner genutzt. Wie viel von $b bleibt danach übrig?',
      answer: b - toTen,
      max: 9,
      hint: 'Ziehe den schon verwendeten Teil $toTen von $b ab.',
    );
  }

  RemediationTask _remainingSubtrahend(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    var a = _between(11, limit);
    for (var attempt = 0;
        attempt < 20 && (a % 10 == 0 || a % 10 == 9);
        attempt++) {
      a = _between(11, limit);
    }
    if (a % 10 == 0 || a % 10 == 9) {
      a = min(limit, 18);
    }
    final ones = a % 10;
    final maxB = min(a - 1, 30);
    final b = _between(ones + 1, max(ones + 1, maxB));
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'sub-rest:$a:$b',
      prompt:
          'Bei $a − $b werden zuerst $ones bis zum vollen Zehner weggenommen. Wie viel vom Subtrahenden $b bleibt danach?',
      answer: b - ones,
      max: max(10, b),
      hint: 'Ziehe vom Subtrahenden nur den bereits verwendeten Teil $ones ab.',
    );
  }

  RemediationTask _onesAlignment(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 1000));
    final minus = focus.sourceTaskKey.contains(':-:');
    final b = _between(1, max(1, limit - 1));
    final a = minus
        ? _between(max(10, b), limit)
        : _between(1, max(1, limit - b));
    final symbol = minus ? '−' : '+';
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'align:${minus ? '-' : '+'}:$a:$b',
      prompt:
          'Bei $a $symbol $b schriftlich: Welche Ziffer von $b steht unten in der Einer-Spalte?',
      answer: b % 10,
      max: 9,
      hint: 'Einer stehen unter Einern – nimm die ganz rechte Ziffer von $b.',
    );
  }

  RemediationTask _regroupDecision(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range, {
    required bool complement,
  }) {
    final limit = max(20, min(range.maxValue, 100));
    final needsRegrouping = _random.nextBool();
    var a = _between(10, limit);
    var b = _between(1, max(1, a - 1));
    for (var attempt = 0;
        attempt < 40 && ((a % 10) < (b % 10)) != needsRegrouping;
        attempt++) {
      a = _between(10, limit);
      b = _between(1, max(1, a - 1));
    }
    if (((a % 10) < (b % 10)) != needsRegrouping) {
      if (needsRegrouping) {
        a = min(limit, 12);
        b = 5;
      } else {
        a = min(limit, 18);
        b = 5;
      }
    }
    final topOnes = a % 10;
    final bottomOnes = b % 10;
    return _choice(
      focus: focus,
      stage: stage,
      key: 'regroup:$a:$b',
      prompt: complement
          ? 'Bei $a − $b: Musst du in der Einer-Spalte über 10 ergänzen und einen Übertrag beachten?'
          : 'Bei $a − $b: Musst du in der Einer-Spalte einen Zehner entbündeln?',
      choices: const ['Ja', 'Nein'],
      answer: needsRegrouping ? 0 : 1,
      hint:
          'Vergleiche nur die beiden Einerziffern: $topOnes und $bottomOnes.',
    );
  }

  RemediationTask _carryDecision(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    if (focus.sourceTaskKey.contains(':-:')) {
      return _regroupDecision(
        focus,
        stage,
        range,
        complement: true,
      );
    }

    final limit = max(20, min(range.maxValue, 100));
    final needsCarry = _random.nextBool();
    var a = _between(10, max(10, limit - 1));
    var b = _between(1, max(1, limit - a));
    for (var attempt = 0;
        attempt < 40 &&
            (((a % 10) + (b % 10) >= 10) != needsCarry);
        attempt++) {
      a = _between(10, max(10, limit - 1));
      b = _between(1, max(1, limit - a));
    }
    if ((((a % 10) + (b % 10) >= 10) != needsCarry)) {
      if (needsCarry) {
        a = min(limit - 8, 12);
        b = 8;
      } else {
        a = min(limit - 3, 13);
        b = 3;
      }
    }
    final aOnes = a % 10;
    final bOnes = b % 10;
    return _choice(
      focus: focus,
      stage: stage,
      key: 'carry:$a:$b',
      prompt:
          'Bei $a + $b: Entsteht in der Einer-Spalte ein Übertrag?',
      choices: const ['Ja', 'Nein'],
      answer: needsCarry ? 0 : 1,
      hint:
          'Addiere nur die Einer $aOnes + $bOnes. Ab 10 entsteht ein Übertrag.',
    );
  }

  RemediationTask _multiplicationFactPartialProduct(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range, {
    required bool second,
  }) {
    final limit = max(20, min(range.maxValue, 100));
    final maxA = min(9, max(2, limit ~/ 4));
    final a = _between(2, maxA);
    final maxB = min(10, max(4, limit ~/ a));
    final b = _between(4, maxB);
    final left = b ~/ 2;
    final right = b - left;
    final factor = second ? right : left;
    final product = a * factor;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'fact-partial:$a:$b:${second ? 'second' : 'first'}',
      prompt:
          'Zerlege $b in $left und $right. Wie viel ist $a × $factor?',
      answer: product,
      max: max(20, min(limit, product + 8)),
      hint:
          'Berechne nur dieses Teilprodukt. Danach kannst du beide Teilprodukte zusammenfügen.',
    );
  }

  RemediationTask _multiplicationFactAnchor(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    final maxA = min(9, max(2, limit ~/ 6));
    final a = _between(2, maxA);
    final maxB = min(10, max(6, limit ~/ a));
    final b = _between(6, maxB);
    final anchorProduct = a * 5;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'fact-anchor:$a:$b',
      prompt:
          'Für $a × $b nutzt du die bekannte Ankeraufgabe $a × 5. Wie groß ist das Ankerprodukt?',
      answer: anchorProduct,
      max: max(20, min(limit, anchorProduct + 8)),
      hint:
          'Rechne zuerst sicher mit ×5. Von dort gehst du zur Zielaufgabe weiter.',
    );
  }

  RemediationTask _firstPartialProduct(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    final ones = _between(2, min(9, max(2, limit ~/ 2)));
    final multiplier =
        _between(2, min(9, max(2, limit ~/ ones)));
    final a = min(limit, 10 + ones);
    final product = ones * multiplier;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'partial-product:$a:$multiplier',
      prompt:
          'Bei $a × $multiplier schriftlich: Was ergibt zuerst die Einer-Spalte $ones × $multiplier?',
      answer: product,
      max: max(20, min(limit, product + 5)),
      hint:
          'Rechne zunächst nur die beiden Ziffern der Einer-Spalte.',
    );
  }

  RemediationTask _multiplicationCarry(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 100));
    final ones = _between(5, min(9, max(5, limit ~/ 2)));
    final minMultiplier = max(2, (10 + ones - 1) ~/ ones);
    final maxMultiplier = min(9, max(minMultiplier, limit ~/ ones));
    final multiplier = _between(minMultiplier, maxMultiplier);
    final product = ones * multiplier;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'mul-carry:$ones:$multiplier',
      prompt:
          'In der Einer-Spalte rechnest du $ones × $multiplier = $product. Welchen Übertrag schreibst du zur nächsten Stelle?',
      answer: product ~/ 10,
      max: 9,
      hint:
          'Die Einerziffer bleibt unten. Die Zehner des Teilprodukts werden übertragen.',
    );
  }

  RemediationTask _nextMultiplierDigit(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, min(range.maxValue, 99));
    final multiplier = _between(11, limit);
    final tens = (multiplier ~/ 10) % 10;
    final ones = multiplier % 10;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'next-multiplier:$multiplier',
      prompt:
          'Beim Faktor $multiplier hast du schon mit der Einerziffer $ones gerechnet. Mit welcher Ziffer rechnest du als Nächstes?',
      answer: tens,
      max: 9,
      hint:
          'Nach den Einern folgt die Zehnerziffer des zweiten Faktors.',
    );
  }

  RemediationTask _divisionStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range, {
    required bool askForRemainder,
  }) {
    final limit = max(20, min(range.maxValue, 100));
    var divisor = _between(2, min(9, max(2, limit ~/ 2)));
    var quotientDigit = _between(2, 9);
    var remainder = _between(0, divisor - 1);
    var chunk = divisor * quotientDigit + remainder;
    for (var attempt = 0;
        attempt < 40 && (chunk < 10 || chunk > limit);
        attempt++) {
      divisor = _between(2, min(9, max(2, limit ~/ 2)));
      quotientDigit = _between(2, 9);
      remainder = _between(0, divisor - 1);
      chunk = divisor * quotientDigit + remainder;
    }
    if (chunk < 10 || chunk > limit) {
      divisor = 3;
      quotientDigit = 4;
      remainder = min(2, divisor - 1);
      chunk = divisor * quotientDigit + remainder;
    }
    final dividend = chunk;
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'division:$dividend:$divisor:$chunk',
      prompt: askForRemainder
          ? 'Beim ersten Schritt von $dividend ÷ $divisor rechnest du mit $chunk. Welcher Rest bleibt nach $quotientDigit × $divisor?'
          : 'Beim ersten Schritt von $dividend ÷ $divisor: Wie oft passt $divisor in $chunk?',
      answer: askForRemainder ? remainder : quotientDigit,
      max: 9,
      hint: askForRemainder
          ? 'Rechne $chunk − ($quotientDigit × $divisor).'
          : 'Suche die größte Malaufgabe mit $divisor, die $chunk nicht überschreitet.',
    );
  }

  RemediationTask _wallOperationChoiceStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(4, min(range.maxValue, 100));
    final sourceAddition =
        _wallSourceNeedsAddition(focus.sourceTaskKey) ?? true;
    final addition = switch (stage) {
      RemediationStage.supported => sourceAddition,
      RemediationStage.transfer => !sourceAddition,
      RemediationStage.check => _random.nextBool(),
      _ => sourceAddition,
    };

    final choices = <String>['Plus (+)', 'Minus (−)']..shuffle(_random);
    final correct = addition ? 'Plus (+)' : 'Minus (−)';

    if (addition) {
      final first = _between(1, max(1, limit ~/ 2));
      final second = _between(1, max(1, limit - first));
      return _choice(
        focus: focus,
        stage: stage,
        key: 'wall-direction:up:$first:$second',
        prompt:
            'In einer Zahlenmauer stehen $first und $second direkt nebeneinander. Der Stein direkt darüber fehlt. Welche Rechenart brauchst du?',
        choices: choices,
        answer: choices.indexOf(correct),
        hint:
            'Nach oben gilt die Zahlenmauer-Regel: Die beiden unteren Nachbarsteine werden zusammengezählt.',
      );
    }

    final upper = _between(2, limit);
    final knownLower = _between(1, upper - 1);
    return _choice(
      focus: focus,
      stage: stage,
      key: 'wall-direction:down:$upper:$knownLower',
      prompt:
          'In einer Zahlenmauer steht im oberen Stein $upper. Darunter ist ein Nachbarstein $knownLower bekannt, der andere fehlt. Welche Rechenart brauchst du?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Wenn ein unterer Stein fehlt, rechnest du von der Summe rückwärts: oberer Stein minus bekannter unterer Stein.',
    );
  }

  bool? _wallSourceNeedsAddition(String sourceTaskKey) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('wall');
    if (index < 0 || index + 2 >= parts.length) return null;
    final hidden = int.tryParse(parts[index + 2]);
    if (hidden == null || hidden < 0 || hidden > 5) return null;
    return hidden >= 3;
  }

  RemediationTask _doubleHalfMeaningStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final sourceDouble = focus.sourceTaskKey.contains('double:');
    final useDouble = switch (stage) {
      RemediationStage.supported => sourceDouble,
      RemediationStage.transfer => !sourceDouble,
      RemediationStage.check => _random.nextBool(),
      _ => sourceDouble,
    };
    final maxHalf = max(1, min(range.maxValue, 100) ~/ 2);
    final base = _between(1, maxHalf);
    final shown = useDouble ? base : base * 2;
    final choices = <String>[
      'zweimal dieselbe Menge zusammen',
      'in zwei gleich große Teile teilen',
    ]..shuffle(_random);
    final correct = useDouble
        ? 'zweimal dieselbe Menge zusammen'
        : 'in zwei gleich große Teile teilen';

    return _choice(
      focus: focus,
      stage: stage,
      key: 'double-half-meaning:${useDouble ? 'double' : 'half'}:$shown',
      prompt: useDouble
          ? 'Bei „das Doppelte von $shown“: Was bedeutet „doppelt“?'
          : 'Bei „die Hälfte von $shown“: Was bedeutet „Hälfte“?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint: useDouble
          ? 'Denke an zwei gleich große Mengen mit derselben Anzahl.'
          : 'Denke an zwei gleich große Teile, die zusammen wieder das Ganze ergeben.',
    );
  }

  RemediationTask _measureOperationChoiceStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(2, min(range.maxValue, 100));
    final source = _measurementCalculationSource(focus.sourceTaskKey);
    final sourceAddition = source?.addition ?? true;
    final addition = switch (stage) {
      RemediationStage.supported => sourceAddition,
      RemediationStage.transfer => !sourceAddition,
      RemediationStage.check => _random.nextBool(),
      _ => sourceAddition,
    };

    var first = addition
        ? _between(1, max(1, limit - 1))
        : _between(2, limit);
    var second = addition
        ? _between(1, max(1, limit - first))
        : _between(1, first - 1);

    if (source != null &&
        source.addition == addition &&
        source.first == first &&
        source.second == second) {
      if (addition) {
        if (second < limit - first) {
          second += 1;
        } else if (first > 1) {
          first -= 1;
        }
      } else if (second < first - 1) {
        second += 1;
      } else if (first < limit) {
        first += 1;
      }
    }

    final choices = <String>['Plus (+)', 'Minus (−)']..shuffle(_random);
    final correct = addition ? 'Plus (+)' : 'Minus (−)';

    return _choice(
      focus: focus,
      stage: stage,
      key:
          'measurement-plan:${addition ? 'add' : 'subtract'}:$first:$second',
      prompt: addition
          ? 'Ein Band ist $first cm lang, ein zweites $second cm. Welche Rechenart brauchst du für die Gesamtlänge?'
          : 'Ein Seil ist $first cm lang. $second cm werden abgeschnitten. Welche Rechenart brauchst du für die Restlänge?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Prüfe, ob gleichartige Längen zusammenkommen oder ob von einer ganzen Länge ein Stück weggenommen wird.',
    );
  }

  ({bool addition, int first, int second})? _measurementCalculationSource(
    String sourceTaskKey,
  ) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('measure');
    if (index < 0 || index + 2 >= parts.length) return null;
    final family = parts[index + 1];
    if (family != 'add' && family != 'subtract') return null;
    final first = int.tryParse(parts[parts.length - 2]);
    final second = int.tryParse(parts.last);
    if (first == null || second == null) return null;
    return (
      addition: family == 'add',
      first: first,
      second: second,
    );
  }

  RemediationTask _moneyOperationChoiceStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(2, min(range.maxValue, 100));
    final source = _moneyCalculationSource(focus.sourceTaskKey);
    final sourceAddition = source?.addition ?? false;
    final addition = switch (stage) {
      RemediationStage.supported => sourceAddition,
      RemediationStage.transfer => !sourceAddition,
      RemediationStage.check => _random.nextBool(),
      _ => sourceAddition,
    };

    var first = addition
        ? _between(1, max(1, limit - 1))
        : _between(2, limit);
    var second = addition
        ? _between(1, max(1, limit - first))
        : _between(1, first - 1);

    if (source != null &&
        source.addition == addition &&
        source.first == first &&
        source.second == second) {
      if (addition) {
        if (second < limit - first) {
          second += 1;
        } else if (first > 1) {
          first -= 1;
        }
      } else if (second < first - 1) {
        second += 1;
      } else if (first < limit) {
        first += 1;
      }
    }

    final choices = <String>['Plus (+)', 'Minus (−)']..shuffle(_random);
    final correct = addition ? 'Plus (+)' : 'Minus (−)';

    return _choice(
      focus: focus,
      stage: stage,
      key:
          'money-plan:${addition ? 'add' : 'change'}:$first:$second',
      prompt: addition
          ? 'Ein Heft kostet $first € und ein Stift $second €. Welche Rechenart brauchst du für den Gesamtpreis?'
          : 'Du hast $first € und gibst $second € aus. Welche Rechenart brauchst du für das Restgeld?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Prüfe zuerst, ob Geldbeträge zusammenkommen oder ob ein Betrag von einem vorhandenen Betrag weggeht.',
    );
  }

  ({bool addition, int first, int second})? _moneyCalculationSource(
    String sourceTaskKey,
  ) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('money');
    if (index < 0 || index + 2 >= parts.length) return null;
    final family = parts[index + 1];
    if (family != 'add' && family != 'change' && family != 'missing') {
      return null;
    }
    final first = int.tryParse(parts[parts.length - 2]);
    final second = int.tryParse(parts.last);
    if (first == null || second == null) return null;
    return (
      addition: family == 'add',
      first: first,
      second: second,
    );
  }

  RemediationTask _inverseOperationChoiceStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final source = _inverseRelationshipSource(focus.sourceTaskKey);
    final multiplicative = source?.operation == 'x';
    final sourceAmount = source?.amount ??
        _between(1, max(1, min(10, range.maxValue ~/ 2)));
    final amount = stage == RemediationStage.check
        ? _differentValue(
            sourceAmount,
            1,
            max(1, min(10, range.maxValue ~/ 2)),
          )
        : sourceAmount;

    final sourceDirection = multiplicative ? 'x' : '+';
    final reverseDirection = multiplicative ? 'divide' : '-';
    final direction = switch (stage) {
      RemediationStage.supported => sourceDirection,
      RemediationStage.transfer => reverseDirection,
      RemediationStage.check =>
        _random.nextBool() ? sourceDirection : reverseDirection,
      _ => sourceDirection,
    };

    final shown = switch (direction) {
      '+' => '+$amount',
      '-' => '−$amount',
      'x' => '×$amount',
      _ => '÷$amount',
    };
    final correct = switch (direction) {
      '+' => '−$amount',
      '-' => '+$amount',
      'x' => '÷$amount',
      _ => '×$amount',
    };
    final choices = multiplicative
        ? <String>['×$amount', '÷$amount']
        : <String>['+$amount', '−$amount'];
    choices.shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key:
          'inverse-operation:${multiplicative ? 'multiply-divide' : 'plus-minus'}:$direction:$amount',
      prompt:
          'Welche Rechenoperation macht $shown wieder rückgängig?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint: multiplicative
          ? 'Mal und Teilen sind Gegenrechenarten.'
          : 'Plus und Minus sind Gegenrechenarten.',
    );
  }

  ({String operation, int amount})? _inverseRelationshipSource(
    String sourceTaskKey,
  ) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('family');
    if (index < 0 || index + 3 >= parts.length) return null;
    final operation = parts[index + 1];
    if (operation != '+' && operation != 'x') return null;
    final amount = int.tryParse(parts[index + 3]);
    if (amount == null || amount <= 0) return null;
    return (operation: operation, amount: amount);
  }

  int _differentValue(int source, int low, int high) {
    if (high <= low) return low;
    final candidates = [
      for (var value = low; value <= high; value++)
        if (value != source) value,
    ];
    if (candidates.isEmpty) return source;
    return candidates[_random.nextInt(candidates.length)];
  }

  RemediationTask _matchingMultiplicationFactStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(10, min(range.maxValue, 100));
    final maxDivisor = min(10, max(2, limit ~/ 2));
    final source = _divisionFactFromSource(focus.sourceTaskKey);
    final baseDivisor = source != null &&
            source.divisor >= 2 &&
            source.divisor <= maxDivisor
        ? source.divisor
        : min(5, maxDivisor);

    final divisor = switch (stage) {
      RemediationStage.supported => baseDivisor,
      RemediationStage.transfer => [
          for (var value = 2; value <= maxDivisor; value++)
            if (value != baseDivisor) value,
        ][_random.nextInt(maxDivisor - 2)],
      RemediationStage.check => _between(2, maxDivisor),
      _ => baseDivisor,
    };

    final maxQuotient = min(10, max(2, limit ~/ divisor));
    final sourceQuotient = source == null || source.divisor == 0
        ? null
        : source.dividend ~/ source.divisor;
    var quotientCandidates = [
      for (var value = 2; value <= maxQuotient; value++)
        if (!(stage == RemediationStage.supported &&
            divisor == source?.divisor &&
            value == sourceQuotient))
          value,
    ];
    if (quotientCandidates.isEmpty) {
      quotientCandidates = [
        for (var value = 2; value <= maxQuotient; value++) value,
      ];
    }
    final quotient =
        quotientCandidates[_random.nextInt(quotientCandidates.length)];
    final dividend = divisor * quotient;
    final correct = '$divisor × ? = $dividend';
    final choices = <String>[
      correct,
      '$dividend × ? = $divisor',
      '$divisor + ? = $dividend',
      '$dividend − ? = $divisor',
    ]..shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key: 'division-inverse:$dividend:$divisor',
      prompt:
          'Welche Mal-Umkehraufgabe passt zu $dividend ÷ $divisor?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Der Teiler wird zum bekannten Faktor: Teiler × ? = Gesamtzahl.',
    );
  }

  ({int dividend, int divisor})? _divisionFactFromSource(
    String sourceTaskKey,
  ) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('divide');
    if (index < 0 || index + 2 >= parts.length) return null;
    final dividend = int.tryParse(parts[index + 1]);
    final divisor = int.tryParse(parts[index + 2]);
    if (dividend == null || divisor == null || divisor <= 0) return null;
    return (dividend: dividend, divisor: divisor);
  }

  RemediationTask _divisionTargetQuantityStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(10, min(range.maxValue, 100));
    final sourceSharing = focus.sourceTaskKey.contains(':story:sharing:');
    final sharing = switch (stage) {
      RemediationStage.supported => sourceSharing,
      RemediationStage.transfer => !sourceSharing,
      RemediationStage.check => _random.nextBool(),
      _ => sourceSharing,
    };
    final groups = _between(2, min(8, max(2, limit ~/ 2)));
    final maxEach = max(2, min(10, limit ~/ groups));
    final each = _between(2, maxEach);
    final total = groups * each;
    const choices = [
      'Anzahl der Gruppen',
      'Menge in jeder Gruppe',
      'Gesamtmenge',
    ];

    return _choice(
      focus: focus,
      stage: stage,
      key:
          'division-target:${sharing ? 'sharing' : 'grouping'}:$total:${sharing ? groups : each}',
      prompt: sharing
          ? '$total Plättchen werden gleichmäßig auf $groups Kinder verteilt. Welche Größe musst du herausfinden?'
          : '$total Plättchen werden in Gruppen zu je $each Plättchen gelegt. Welche Größe musst du herausfinden?',
      choices: choices,
      answer: sharing ? 1 : 0,
      hint: sharing
          ? 'Die Anzahl der Gruppen ist bekannt. Gesucht ist, wie viel jede Gruppe bekommt.'
          : 'Die Gruppengröße ist bekannt. Gesucht ist, wie viele Gruppen entstehen.',
    );
  }

  RemediationTask _sequenceStepSizeStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(4, range.maxValue);
    var allowedSteps =
        [1, 2, 5, 10].where((step) => step * 3 <= limit).toList();
    if (allowedSteps.isEmpty) allowedSteps = [1];

    final parts = focus.sourceTaskKey.split(':');
    final sequenceIndex = parts.indexOf('sequence');
    final sourceDirection =
        sequenceIndex >= 0 && sequenceIndex + 1 < parts.length
            ? parts[sequenceIndex + 1]
            : '+';
    final parsedStep =
        sequenceIndex >= 0 && sequenceIndex + 3 < parts.length
            ? int.tryParse(parts[sequenceIndex + 3])
            : null;
    final sourceStep =
        parsedStep != null && allowedSteps.contains(parsedStep)
            ? parsedStep
            : allowedSteps.first;

    final backwards = switch (stage) {
      RemediationStage.supported => sourceDirection == '-',
      RemediationStage.transfer => sourceDirection != '-',
      RemediationStage.check => _random.nextBool(),
      _ => sourceDirection == '-',
    };
    final step = stage == RemediationStage.check
        ? allowedSteps[_random.nextInt(allowedSteps.length)]
        : sourceStep;

    final start = backwards
        ? _between(step * 2, limit)
        : _between(0, max(0, limit - step * 2));
    final second = backwards ? start - step : start + step;
    final third = backwards ? start - step * 2 : start + step * 2;
    final alternative = allowedSteps.firstWhere(
      (value) => value != step,
      orElse: () => step + 1,
    );
    final choices = <String>[
      'immer +$step',
      'immer −$step',
      'immer +$alternative',
      'immer −$alternative',
    ]..shuffle(_random);
    final correct = backwards ? 'immer −$step' : 'immer +$step';

    return _choice(
      focus: focus,
      stage: stage,
      key: 'sequence-rule:${backwards ? '-' : '+'}:$start:$step',
      prompt:
          '$start, $second, $third: Welche Regel beschreibt die Schrittweite?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Vergleiche zwei Nachbarzahlen. Prüfe zuerst, ob die Folge größer oder kleiner wird, und dann um wie viel.',
    );
  }

  RemediationTask _minuteHandMinutesStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final allowedMinutes =
        range.maxValue >= 100 ? <int>[0, 15, 30, 45] : <int>[0, 30];
    final parts = focus.sourceTaskKey.split(':');
    final clockIndex = parts.indexOf('clock');
    final sourceMinute = clockIndex >= 0 && clockIndex + 2 < parts.length
        ? int.tryParse(parts[clockIndex + 2])
        : null;
    final supportedMinute =
        sourceMinute != null && allowedMinutes.contains(sourceMinute)
            ? sourceMinute
            : allowedMinutes.last;
    final transferMinutes = allowedMinutes
        .where((minute) => minute != supportedMinute)
        .toList();
    final minute = switch (stage) {
      RemediationStage.supported => supportedMinute,
      RemediationStage.transfer => transferMinutes.isEmpty
          ? supportedMinute
          : transferMinutes[_random.nextInt(transferMinutes.length)],
      RemediationStage.check =>
        allowedMinutes[_random.nextInt(allowedMinutes.length)],
      _ => supportedMinute,
    };
    final clockNumber = switch (minute) {
      0 => 12,
      15 => 3,
      30 => 6,
      45 => 9,
      _ => 12,
    };
    final choices =
        allowedMinutes.map((value) => '$value Minuten').toList();

    return _choice(
      focus: focus,
      stage: stage,
      key: 'minute-hand:$clockNumber:$minute',
      prompt:
          'Der lange Zeiger zeigt auf die $clockNumber. Wie viele Minuten sind das?',
      choices: choices,
      answer: choices.indexOf('$minute Minuten'),
      hint: allowedMinutes.length == 2
          ? 'Beim langen Zeiger bedeutet die 12: 0 Minuten. Die 6 bedeutet: 30 Minuten.'
          : 'Beim langen Zeiger entsprechen die Zahlen 12, 3, 6 und 9 den Minuten 0, 15, 30 und 45.',
    );
  }

  RemediationTask _roundingDecisionDigitStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final availablePlaces = [10, 100, 1000, 10000, 100000]
        .where((place) => place < max(20, range.maxValue))
        .toList();
    final parts = focus.sourceTaskKey.split(':');
    final roundIndex = parts.indexOf('round');
    final sourcePlace = roundIndex >= 0 && roundIndex + 2 < parts.length
        ? int.tryParse(parts[roundIndex + 2])
        : null;
    final supportedPlace = sourcePlace != null &&
            availablePlaces.contains(sourcePlace)
        ? sourcePlace
        : availablePlaces.first;
    final transferPlaces = availablePlaces
        .where((place) => place != supportedPlace)
        .toList();
    final place = switch (stage) {
      RemediationStage.supported => supportedPlace,
      RemediationStage.transfer => transferPlaces.isEmpty
          ? supportedPlace
          : transferPlaces[_random.nextInt(transferPlaces.length)],
      RemediationStage.check =>
        availablePlaces[_random.nextInt(availablePlaces.length)],
      _ => supportedPlace,
    };

    final limit = max(place + 1, range.maxValue);
    final decisionPlace = place ~/ 10;
    final decisionDigit = _between(1, 9);
    final suffix = decisionPlace == 1
        ? 0
        : _between(0, decisionPlace - 1);
    final maxMultiplier = max(
      1,
      (limit - 9 * decisionPlace - suffix) ~/ place,
    );
    final multiplier = _between(1, maxMultiplier);
    final number = multiplier * place +
        decisionDigit * decisionPlace +
        suffix;

    final placeLabel = switch (place) {
      10 => 'Zehner',
      100 => 'Hunderter',
      1000 => 'Tausender',
      10000 => 'Zehntausender',
      100000 => 'Hunderttausender',
      _ => 'Stelle',
    };
    final actualDecisionDigit = (number ~/ decisionPlace) % 10;

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'rounding-decision:$number:$place',
      prompt:
          'Du rundest $number auf $placeLabel. Welche Ziffer entscheidet?',
      answer: actualDecisionDigit,
      max: 9,
      hint:
          'Suche die Rundungsstelle und gehe genau eine Stelle nach rechts.',
    );
  }

  RemediationTask _minuteSecondRelationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceToSeconds =
        focus.sourceTaskKey.contains(':min-to-sec:');
    final toSeconds = switch (stage) {
      RemediationStage.supported => sourceToSeconds,
      RemediationStage.transfer => !sourceToSeconds,
      RemediationStage.check => _random.nextBool(),
      _ => sourceToSeconds,
    };
    final choices = <String>[
      '1 min = 6 s',
      '1 min = 60 s',
      '1 min = 100 s',
    ]..shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key:
          'minute-second-relation:${toSeconds ? 'min-to-sec' : 'sec-to-min'}',
      prompt: toSeconds
          ? 'Du willst Minuten in Sekunden umwandeln. Welche Beziehung brauchst du?'
          : 'Du willst Sekunden in Minuten umwandeln. Welche Beziehung brauchst du?',
      choices: choices,
      answer: choices.indexOf('1 min = 60 s'),
      hint:
          'Denke an genau eine volle Minute auf der Uhr. Wie viele Sekunden vergehen in dieser Zeit?',
    );
  }

  RemediationTask _unitRelationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final relations = <({
      String id,
      String start,
      String target,
      String correct,
      List<String> choices,
    })>[
      (
        id: 'm-cm',
        start: 'm',
        target: 'cm',
        correct: '1 m = 100 cm',
        choices: const [
          '1 m = 10 cm',
          '1 m = 100 cm',
          '1 m = 1000 cm',
        ],
      ),
      (
        id: 'km-m',
        start: 'km',
        target: 'm',
        correct: '1 km = 1000 m',
        choices: const [
          '1 km = 100 m',
          '1 km = 1000 m',
          '1 km = 10000 m',
        ],
      ),
      (
        id: 'cm-mm',
        start: 'cm',
        target: 'mm',
        correct: '1 cm = 10 mm',
        choices: const [
          '1 cm = 1 mm',
          '1 cm = 10 mm',
          '1 cm = 100 mm',
        ],
      ),
      (
        id: 'kg-g',
        start: 'kg',
        target: 'g',
        correct: '1 kg = 1000 g',
        choices: const [
          '1 kg = 100 g',
          '1 kg = 1000 g',
          '1 kg = 10000 g',
        ],
      ),
      (
        id: 'l-ml',
        start: 'l',
        target: 'ml',
        correct: '1 l = 1000 ml',
        choices: const [
          '1 l = 100 ml',
          '1 l = 1000 ml',
          '1 l = 10000 ml',
        ],
      ),
      (
        id: 'euro-ct',
        start: '€',
        target: 'ct',
        correct: '1 € = 100 ct',
        choices: const [
          '1 € = 10 ct',
          '1 € = 100 ct',
          '1 € = 1000 ct',
        ],
      ),
      if (range.maxValue >= 1000000) ...[
        (
          id: 't-kg',
          start: 't',
          target: 'kg',
          correct: '1 t = 1000 kg',
          choices: const [
            '1 t = 100 kg',
            '1 t = 1000 kg',
            '1 t = 10000 kg',
          ],
        ),
        (
          id: 'min-h',
          start: 'min',
          target: 'h',
          correct: '1 h = 60 min',
          choices: const [
            '1 h = 30 min',
            '1 h = 60 min',
            '1 h = 100 min',
          ],
        ),
      ],
    ];

    String sourceId() {
      final key = focus.sourceTaskKey;
      if (key.contains(':length:m:')) return 'm-cm';
      if (key.contains(':length:km:')) return 'km-m';
      if (key.contains(':length:cm-mm:')) return 'cm-mm';
      if (key.contains(':mass:kg:')) return 'kg-g';
      if (key.contains(':mass:t-kg:')) return 't-kg';
      if (key.contains(':volume:l:')) return 'l-ml';
      if (key.contains(':money:euro:')) return 'euro-ct';
      if (key.contains(':time:min:')) return 'min-h';
      return relations.first.id;
    }

    final source = relations.firstWhere(
      (relation) => relation.id == sourceId(),
      orElse: () => relations.first,
    );
    final transfer = relations
        .where((relation) => relation.id != source.id)
        .toList();
    final selected = switch (stage) {
      RemediationStage.supported => source,
      RemediationStage.transfer =>
        transfer[_random.nextInt(transfer.length)],
      RemediationStage.check =>
        relations[_random.nextInt(relations.length)],
      _ => source,
    };
    final choices = selected.choices;

    return _choice(
      focus: focus,
      stage: stage,
      key: 'unit-relation:${selected.id}',
      prompt:
          'Welche Beziehung brauchst du, um von ${selected.start} in ${selected.target} umzuwandeln?',
      choices: choices,
      answer: choices.indexOf(selected.correct),
      hint:
          'Merke dir zuerst die feste Beziehung zwischen den beiden Einheiten. Rechne den Zahlenwert erst danach um.',
    );
  }

  RemediationTask _errorPlaceStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(100, min(range.maxValue, 999999));
    final places = <int>[
      1,
      10,
      if (limit >= 100) 100,
      if (limit >= 10000) 1000,
    ];
    final sourceParts = focus.sourceTaskKey.split(':');
    final placeIndex = sourceParts.indexOf('place');
    final sourcePlace = placeIndex >= 0 && placeIndex + 1 < sourceParts.length
        ? int.tryParse(sourceParts[placeIndex + 1])
        : null;
    final supportedPlace =
        sourcePlace != null && places.contains(sourcePlace)
            ? sourcePlace
            : places.first;
    final transferPlaces =
        places.where((place) => place != supportedPlace).toList();
    final place = switch (stage) {
      RemediationStage.supported => supportedPlace,
      RemediationStage.transfer => transferPlaces.isEmpty
          ? supportedPlace
          : transferPlaces[_random.nextInt(transferPlaces.length)],
      RemediationStage.check => places[_random.nextInt(places.length)],
      _ => supportedPlace,
    };

    final minimumCorrect = max(50, place);
    var correct = _between(minimumCorrect, limit);
    var digit = (correct ~/ place) % 10;
    var canGrow = digit < 9 && correct + place <= limit;
    var canShrink = digit > 0 && correct - place >= 50;
    for (var attempt = 0;
        attempt < 50 && !canGrow && !canShrink;
        attempt++) {
      correct = _between(minimumCorrect, limit);
      digit = (correct ~/ place) % 10;
      canGrow = digit < 9 && correct + place <= limit;
      canShrink = digit > 0 && correct - place >= 50;
    }
    if (!canGrow && !canShrink) {
      correct = max(minimumCorrect, limit - place);
      digit = (correct ~/ place) % 10;
      canGrow = digit < 9 && correct + place <= limit;
      canShrink = digit > 0 && correct - place >= 50;
    }
    final grow = canGrow && (!canShrink || _random.nextBool());
    final wrong = grow ? correct + place : correct - place;
    final a = _between(40, max(40, correct - 10));
    final b = correct - a;

    final choices = <String>[
      'Einerstelle',
      'Zehnerstelle',
      if (place >= 100 || correct >= 100) 'Hunderterstelle',
      if (place >= 1000 || correct >= 1000) 'Tausenderstelle',
    ];
    final correctLabel = switch (place) {
      1 => 'Einerstelle',
      10 => 'Zehnerstelle',
      100 => 'Hunderterstelle',
      1000 => 'Tausenderstelle',
      _ => 'Einerstelle',
    };

    return _choice(
      focus: focus,
      stage: stage,
      key: 'error-place:$place:$a:$b:$wrong',
      prompt:
          'Prüfe die Rechnung: $a + $b = $wrong. Welche Stelle ist in der angegebenen Summe falsch?',
      choices: choices,
      answer: choices.indexOf(correctLabel),
      hint:
          'Prüfe die schriftliche Addition von rechts nach links und suche zuerst die fehlerhafte Stellenwertstelle.',
    );
  }

  RemediationTask _estimationRoundedSummandsStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(100, min(range.maxValue, 1000000));
    final sourcePlace = _estimationSourcePlace(focus.sourceTaskKey);
    final availablePlaces = <int>[
      10,
      if (limit >= 500) 100,
      if (limit >= 5000) 1000,
    ];
    final validSource =
        sourcePlace != null && availablePlaces.contains(sourcePlace)
            ? sourcePlace
            : null;
    final transferPlaces =
        availablePlaces.where((place) => place != validSource).toList();
    final place = switch (stage) {
      RemediationStage.supported => validSource ?? availablePlaces.first,
      RemediationStage.transfer => transferPlaces.isEmpty
          ? (validSource ?? availablePlaces.first)
          : transferPlaces[_random.nextInt(transferPlaces.length)],
      RemediationStage.check =>
        availablePlaces[_random.nextInt(availablePlaces.length)],
      _ => validSource ?? availablePlaces.first,
    };

    final minimum = max(1, place ~/ 2);
    var a = _between(minimum, max(minimum, limit ~/ 2));
    var b = _between(minimum, max(minimum, limit - a));
    for (var attempt = 0;
        attempt < 40 && (a % place == 0 || b % place == 0);
        attempt++) {
      a = _between(minimum, max(minimum, limit ~/ 2));
      b = _between(minimum, max(minimum, limit - a));
    }

    int rounded(int value) => ((value + place ~/ 2) ~/ place) * place;
    int down(int value) => (value ~/ place) * place;
    int up(int value) => ((value + place - 1) ~/ place) * place;
    final roundedA = rounded(a);
    final roundedB = rounded(b);
    final correct = '$roundedA und $roundedB';
    final values = <String>{
      correct,
      '${down(a)} und $roundedB',
      '${up(a)} und $roundedB',
      '$roundedA und ${down(b)}',
      '$roundedA und ${up(b)}',
      '${down(a)} und ${down(b)}',
      '${up(a)} und ${up(b)}',
    };
    var shift = place;
    while (values.length < 4) {
      values.add('${max(0, roundedA - shift)} und ${roundedB + shift}');
      shift += place;
    }
    final choices = values.take(4).toList()..shuffle(_random);
    final label = switch (place) {
      10 => 'Zehner',
      100 => 'Hunderter',
      _ => 'Tausender',
    };

    return _choice(
      focus: focus,
      stage: stage,
      key: 'estimation-rounded:$place:$a:$b',
      prompt:
          'Du willst $a + $b überschlagen und rundest auf $label. Auf welche beiden Zahlen rundest du zuerst?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Runde jeden Summanden für sich auf dieselbe Stelle. Addiere die gerundeten Werte noch nicht.',
    );
  }

  int? _estimationSourcePlace(String sourceTaskKey) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('estimate');
    if (index < 0 || index + 3 >= parts.length) return null;
    return int.tryParse(parts[index + 3]);
  }

  RemediationTask _plausibilityReferenceEstimateStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(100, min(range.maxValue, 1000000));
    final sourcePlace = _plausibilitySourcePlace(focus.sourceTaskKey);
    final availablePlaces = <int>[
      10,
      if (limit >= 400) 100,
      if (limit >= 4000) 1000,
    ];
    final validSource = sourcePlace != null &&
            availablePlaces.contains(sourcePlace)
        ? sourcePlace
        : null;
    final transferPlaces =
        availablePlaces.where((place) => place != validSource).toList();
    final place = switch (stage) {
      RemediationStage.supported => validSource ?? availablePlaces.first,
      RemediationStage.transfer => transferPlaces.isEmpty
          ? (validSource ?? availablePlaces.first)
          : transferPlaces[_random.nextInt(transferPlaces.length)],
      RemediationStage.check =>
        availablePlaces[_random.nextInt(availablePlaces.length)],
      _ => validSource ?? availablePlaces.first,
    };

    var a = _between(place, max(place, limit ~/ 2));
    var b = _between(place, max(place, limit - a));
    for (var attempt = 0;
        attempt < 30 && a % place == 0 && b % place == 0;
        attempt++) {
      a = _between(place, max(place, limit ~/ 2));
      b = _between(place, max(place, limit - a));
    }

    int rounded(int value) =>
        ((value + place ~/ 2) ~/ place) * place;
    final estimate = rounded(a) + rounded(b);
    final values = <int>{
      estimate,
      max(0, estimate - place),
      estimate + place,
      estimate + 2 * place,
    }.toList()
      ..shuffle(_random);
    final choices =
        values.map((value) => _formatLargeNumber(value)).toList();
    final placeLabel = switch (place) {
      10 => 'Zehner',
      100 => 'Hunderter',
      _ => 'Tausender',
    };

    return _choice(
      focus: focus,
      stage: stage,
      key: 'plausibility-estimate:$place:$a:$b',
      prompt:
          'Welcher Überschlag entsteht bei $a + $b, wenn du beide Zahlen auf $placeLabel rundest?',
      choices: choices,
      answer: values.indexOf(estimate),
      hint:
          'Runde beide Ausgangszahlen zuerst auf dieselbe Stelle und addiere erst dann die gerundeten Werte.',
    );
  }

  int? _plausibilitySourcePlace(String sourceTaskKey) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('plausibility');
    if (index < 0 || index + 4 >= parts.length) return null;
    return int.tryParse(parts[index + 4]);
  }

  RemediationTask _reasoningRelationTypeStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    const families = ['compensate', 'commute', 'distribute'];
    final parts = focus.sourceTaskKey.split(':');
    final reasoningIndex = parts.indexOf('reasoning');
    final sourceFamily =
        reasoningIndex >= 0 && reasoningIndex + 1 < parts.length
            ? parts[reasoningIndex + 1]
            : 'compensate';
    final supportedFamily = families.contains(sourceFamily)
        ? sourceFamily
        : families.first;
    final transferFamilies =
        families.where((family) => family != supportedFamily).toList();
    final family = switch (stage) {
      RemediationStage.supported => supportedFamily,
      RemediationStage.transfer =>
        transferFamilies[_random.nextInt(transferFamilies.length)],
      RemediationStage.check =>
        families[_random.nextInt(families.length)],
      _ => supportedFamily,
    };

    const compensateRelation =
        'ein Summand kleiner, der andere gleich viel größer';
    const commuteRelation = 'gleiche Faktoren, nur vertauscht';
    const distributeRelation = 'ein Faktor wird auf zwei Teile angewendet';
    final choices = <String>[
      compensateRelation,
      commuteRelation,
      distributeRelation,
    ]..shuffle(_random);
    final correct = switch (family) {
      'compensate' => compensateRelation,
      'commute' => commuteRelation,
      _ => distributeRelation,
    };

    late final String prompt;
    late final String key;
    if (family == 'compensate') {
      final a = _between(12, 60);
      final b = _between(12, 60);
      final shift = _between(1, min(4, a - 1));
      final changedA = a - shift;
      final changedB = b + shift;
      prompt =
          '$a + $b = $changedA + $changedB. Welche Rechenbeziehung siehst du?';
      key = 'reasoning-relation:compensate:$a:$b:$shift';
    } else if (family == 'commute') {
      final a = _between(2, 12);
      final b = _between(2, 12);
      prompt =
          '$a × $b = $b × $a. Welche Rechenbeziehung siehst du?';
      key = 'reasoning-relation:commute:$a:$b';
    } else {
      final factor = _between(2, 9);
      final rounded = _between(2, 8) * 10;
      final difference = _between(1, 9);
      final value = rounded - difference;
      final correction = factor * difference;
      prompt =
          '$factor × $value = $factor × $rounded − $correction. Welche Rechenbeziehung siehst du?';
      key =
          'reasoning-relation:distribute:$factor:$value:$rounded:$difference';
    }

    return _choice(
      focus: focus,
      stage: stage,
      key: key,
      prompt: prompt,
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Beschreibe zuerst nur die Veränderung: ausgleichen, vertauschen oder einen Faktor auf zwei Teile anwenden.',
    );
  }

  RemediationTask _arithmeticLawStructureStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    const families = ['distribute', 'associate', 'commute'];
    final parts = focus.sourceTaskKey.split(':');
    final lawIndex = parts.indexOf('law');
    final sourceFamily =
        lawIndex >= 0 && lawIndex + 1 < parts.length
            ? parts[lawIndex + 1]
            : 'distribute';
    final supportedFamily = families.contains(sourceFamily)
        ? sourceFamily
        : families.first;
    final transferFamilies =
        families.where((family) => family != supportedFamily).toList();
    final family = switch (stage) {
      RemediationStage.supported => supportedFamily,
      RemediationStage.transfer =>
        transferFamilies[_random.nextInt(transferFamilies.length)],
      RemediationStage.check =>
        families[_random.nextInt(families.length)],
      _ => supportedFamily,
    };

    const distributeIdea =
        'mit einer glatten Zahl zerlegen und verteilen';
    const associateIdea =
        'zwei passende Summanden zuerst zusammenfassen';
    const commuteIdea = 'Faktoren vertauschen';
    final choices = <String>[
      distributeIdea,
      associateIdea,
      commuteIdea,
    ]..shuffle(_random);
    final correct = switch (family) {
      'distribute' => distributeIdea,
      'associate' => associateIdea,
      _ => commuteIdea,
    };

    late final String prompt;
    late final String key;
    if (family == 'distribute') {
      final factor = _between(2, 9);
      final value = _between(21, 49);
      final rounded = ((value + 9) ~/ 10) * 10;
      prompt =
          '$factor × $value wird über das leichtere Produkt $factor × $rounded gedacht. Welche Rechenidee wird genutzt?';
      key = 'law-structure:distribute:$factor:$value';
    } else if (family == 'associate') {
      final first = _between(10, 90);
      final third = 100 - first;
      final second = _between(10, 90);
      prompt =
          '$first + $second + $third: Welche Rechenidee macht die Aufgabe besonders leicht?';
      key = 'law-structure:associate:$first:$second:$third';
    } else {
      final first = _between(2, 20);
      final second = _between(2, 20);
      prompt =
          '$first × $second und $second × $first: Welche Rechenidee wird genutzt?';
      key = 'law-structure:commute:$first:$second';
    }

    return _choice(
      focus: focus,
      stage: stage,
      key: key,
      prompt: prompt,
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Prüfe, ob Zahlen vertauscht, passende Summanden zuerst verbunden oder eine Zahl über eine glatte Zahl zerlegt wird.',
    );
  }

  RemediationTask _firstPlaceValueArithmeticStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final family = MicroCompetencyCatalog.arithmeticFamilyForCompetency(
      focus.competencyId,
    );
    if (family == null || family == ArithmeticTaskFamily.basic) {
      return _firstMentalChunkStep(focus, stage, range);
    }

    MathFact? parseFact(String key) {
      final match = RegExp(
        r'(plus|minus|multiply|divide):(\d+):(\d+)',
      ).firstMatch(key);
      if (match == null) return null;
      final a = int.tryParse(match.group(2)!);
      final b = int.tryParse(match.group(3)!);
      if (a == null || b == null) return null;
      final operation = switch (match.group(1)) {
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

    final source = parseFact(focus.sourceTaskKey);
    final useSource =
        stage == RemediationStage.supported &&
        source != null &&
        ArithmeticStrategy.matchesFamily(source, family);
    late final MathFact fact;
    if (useSource) {
      fact = source;
    } else {
      MathFact? generated;
      for (var attempt = 0; attempt < 120; attempt++) {
        final exercise = CurriculumExerciseGenerator(random: _random)
            .generateDirectArithmetic(
              mode: focus.mode,
              gradeLevel: GradeLevel.third,
              maxValue: max(1000, range.maxValue),
              directArithmeticStage: 2,
              targetCompetency: focus.competencyId,
            );
        final candidate = parseFact(exercise.key);
        if (candidate == null) continue;
        if (focus.stepKey == 'subtractionAcrossZeroUnbundle' &&
            !ArithmeticStrategy.hasBorrowAcrossZero(candidate)) {
          continue;
        }
        generated = candidate;
        break;
      }
      fact = generated ?? source!;
    }

    String placeName(int place) => switch (place) {
      1 => 'Einer',
      10 => 'Zehner',
      100 => 'Hunderter',
      1000 => 'Tausender',
      10000 => 'Zehntausender',
      100000 => 'Hunderttausender',
      _ => '$place',
    };

    int sourcePlaceScale(int value) {
      var place = 1;
      while (place * 10 <= value.abs()) {
        place *= 10;
      }
      return place;
    }

    int withoutTrailingZeros(int value) {
      var reduced = value;
      while (reduced >= 10 && reduced % 10 == 0) {
        reduced ~/= 10;
      }
      return reduced;
    }

    late final int expected;
    late final String prompt;
    late final String hint;
    switch (fact.operation) {
      case MathOperation.plus:
        final chunks = ArithmeticStrategy.placeValueChunks(fact.b);
        if (focus.stepKey == 'additionRegroupAction') {
          final carryPlaces = ArithmeticStrategy.additionCarryPlaces(fact);
          final carryPlace = carryPlaces.isEmpty ? 10 : carryPlaces.first;
          final fromPlace = max(1, carryPlace ~/ 10);
          final correct =
              '10 ${placeName(fromPlace)} → 1 ${placeName(carryPlace)}';
          final choices = <String>{
            correct,
            'nicht bündeln',
            '10 ${placeName(carryPlace)} → 1 ${placeName(carryPlace * 10)}',
            '1 ${placeName(carryPlace)} → 10 ${placeName(fromPlace)}',
          }.toList()..shuffle(_random);
          return _choice(
            focus: focus,
            stage: stage,
            key: 'large-arithmetic:${focus.stepKey}:${family.name}:${fact.key}',
            prompt:
                '${fact.a} + ${fact.b}: Welche Bündelung ist am ersten Übergang richtig?',
            choices: choices,
            answer: choices.indexOf(correct),
            hint:
                '10 gleiche ${placeName(fromPlace)} werden zu 1 ${placeName(carryPlace)}.',
          );
        }
        if (focus.stepKey == 'placeValueChunkOrder') {
          expected = chunks.first;
          prompt =
              '${fact.a} + ${fact.b}: Welchen Stellenwertblock von ${fact.b} rechnest du zuerst?';
          hint = 'Beginne beim größten noch offenen Stellenwertblock.';
        } else {
          final index = focus.stepKey == 'finalPlaceValueAddition'
              ? chunks.length - 1
              : focus.stepKey == 'nextPlaceValueAddition'
              ? min(1, chunks.length - 1)
              : 0;
          var current = fact.a;
          for (var i = 0; i < index; i++) {
            current += chunks[i];
          }
          final chunk = chunks[index];
          expected = current + chunk;
          prompt =
              '$current + $chunk: Wo landest du nach genau diesem Stellenwertschritt?';
          hint = index == chunks.length - 1
              ? 'Rechne nur den letzten noch offenen Block.'
              : 'Verrechne nur diesen Block und lasse spätere Stellenwerte noch unangetastet.';
        }
      case MathOperation.minus:
        final chunks = ArithmeticStrategy.placeValueChunks(fact.b);
        if (focus.stepKey == 'subtractionUnbundleAction' ||
            focus.stepKey == 'subtractionAcrossZeroUnbundle') {
          final borrows = ArithmeticStrategy.subtractionBorrowPlaces(fact);
          final borrowPlace = borrows.isEmpty ? 10 : borrows.first;
          final targetPlace = max(1, borrowPlace ~/ 10);
          final sourcePlace =
              ArithmeticStrategy.subtractionBorrowSourcePlace(fact, targetPlace) ??
              borrowPlace;
          final correct = sourcePlace > targetPlace * 10
              ? 'von ${placeName(sourcePlace)} bis ${placeName(targetPlace)} schrittweise entbündeln'
              : '1 ${placeName(sourcePlace)} → 10 ${placeName(targetPlace)}';
          final choices = <String>{
            correct,
            'nicht entbündeln',
            '1 ${placeName(targetPlace)} → 10 ${placeName(sourcePlace)}',
            'nur die kleinere Ziffer von der größeren abziehen',
          }.toList()..shuffle(_random);
          return _choice(
            focus: focus,
            stage: stage,
            key: 'large-arithmetic:${focus.stepKey}:${family.name}:${fact.key}',
            prompt:
                '${fact.a} − ${fact.b}: Welche Entbündelung ist für den ersten schwierigen Stellenwert richtig?',
            choices: choices,
            answer: choices.indexOf(correct),
            hint: sourcePlace > targetPlace * 10
                ? 'Zwischen Quelle und Ziel liegt eine leere Stelle. Entbündele deshalb Stufe für Stufe.'
                : 'Ein höherer Stellenwert wird in 10 Einheiten des direkt kleineren Stellenwerts zerlegt.',
          );
        }
        if (focus.stepKey == 'placeValueChunkOrder') {
          expected = chunks.first;
          prompt =
              '${fact.a} − ${fact.b}: Welchen Stellenwertblock von ${fact.b} ziehst du zuerst ab?';
          hint = 'Beginne beim größten noch offenen Stellenwertblock.';
        } else {
          final index = focus.stepKey == 'finalPlaceValueSubtraction'
              ? chunks.length - 1
              : focus.stepKey == 'nextPlaceValueSubtraction'
              ? min(1, chunks.length - 1)
              : 0;
          var current = fact.a;
          for (var i = 0; i < index; i++) {
            current -= chunks[i];
          }
          final chunk = chunks[index];
          expected = current - chunk;
          prompt =
              '$current − $chunk: Wo landest du nach genau diesem Stellenwertschritt?';
          hint = index == chunks.length - 1
              ? 'Ziehe nur den letzten noch offenen Block ab.'
              : 'Ziehe nur diesen Block ab und lasse spätere Stellenwerte noch unangetastet.';
        }
      case MathOperation.multiply:
        final parts = ArithmeticStrategy.multiplicationParts(fact);
        final chunks = ArithmeticStrategy.multiplicationOperandChunks(fact);
        final partials = ArithmeticStrategy.multiplicationPartialProducts(fact);
        if (focus.stepKey == 'placeValueChunkOrder') {
          expected = chunks.first;
          prompt =
              '${parts.$1} × ${parts.$2}: Welchen Stellenwertblock von ${parts.$1} bearbeitest du zuerst?';
          hint = 'Beginne beim größten Stellenwertblock.';
        } else if (focus.stepKey == 'partialProductPlacement') {
          final index = min(1, chunks.length - 1);
          final chunk = chunks[index];
          final partial = partials[index];
          final correct = '${placeName(sourcePlaceScale(chunk))}-Stelle';
          final choices = <String>{
            correct,
            '${placeName(max(1, sourcePlaceScale(chunk) ~/ 10))}-Stelle',
            '${placeName(sourcePlaceScale(chunk) * 10)}-Stelle',
            'ohne Stellenwert ausrichten',
          }.toList()..shuffle(_random);
          return _choice(
            focus: focus,
            stage: stage,
            key: 'large-arithmetic:${focus.stepKey}:${family.name}:${fact.key}',
            prompt:
                '$chunk × ${parts.$2} = $partial. An welcher Stelle beginnt dieses Teilprodukt?',
            choices: choices,
            answer: choices.indexOf(correct),
            hint:
                'Das Teilprodukt bleibt am Stellenwert seines Ausgangsblocks $chunk ausgerichtet.',
          );
        } else if (focus.stepKey == 'placeValueMultiplicationBaseFact') {
          final base = withoutTrailingZeros(chunks.first);
          expected = base * parts.$2;
          prompt =
              '${chunks.first} × ${parts.$2}: Wie lautet zuerst die kleine Grundaufgabe $base × ${parts.$2}?';
          hint = 'Rechne noch ohne die Stellenwertnullen.';
        } else if (focus.stepKey == 'placeValueMultiplicationResult') {
          expected = fact.result;
          prompt =
              'Die Grundaufgabe ist geschafft. Welches Ergebnis entsteht nach der Stellenwertübertragung bei ${parts.$1} × ${parts.$2}?';
          hint =
              'Übertrage nur den Stellenwert; die Grundaufgabe musst du nicht neu rechnen.';
        } else if (focus.stepKey == 'combinePlaceValueProducts') {
          expected = fact.result;
          prompt =
              'Die Teilprodukte ${partials.join(' + ')} sind richtig. Wie groß ist ihre Summe?';
          hint = 'Füge alle Teilprodukte genau einmal zusammen.';
        } else {
          final index = focus.stepKey == 'nextPlaceValueProduct'
              ? min(1, chunks.length - 1)
              : 0;
          expected = partials[index];
          prompt =
              '${parts.$1} × ${parts.$2}: Wie groß ist das Teilprodukt ${chunks[index]} × ${parts.$2}?';
          hint =
              'Berechne nur dieses Teilprodukt. Die anderen Blöcke kommen separat.';
        }
      case MathOperation.divide:
        final dividendChunks = ArithmeticStrategy.divisionDividendChunks(fact);
        final quotientChunks = ArithmeticStrategy.divisionQuotientChunks(fact);
        if (focus.stepKey == 'placeValueChunkOrder') {
          expected = dividendChunks.first;
          prompt =
              '${fact.a} ÷ ${fact.b}: Welchen gut teilbaren Stellenwertblock bearbeitest du zuerst?';
          hint = 'Beginne beim größten gut teilbaren Block.';
        } else if (focus.stepKey == 'partialQuotientRemainder') {
          final index = min(1, dividendChunks.length - 1);
          final consumed = dividendChunks
              .take(index + 1)
              .fold<int>(0, (sum, value) => sum + value);
          expected = max(0, fact.a - consumed);
          prompt =
              'Nach ${dividendChunks.take(index + 1).join(' + ')} bearbeiteten Dividend-Blöcken: Wie viel von ${fact.a} ist noch offen?';
          hint =
              'Ziehe nur die bereits bearbeiteten Dividend-Blöcke von ${fact.a} ab.';
        } else if (focus.stepKey == 'placeValueDivisionBaseFact') {
          var base = dividendChunks.first;
          while (base >= 10 && base % 10 == 0 && (base ~/ 10) % fact.b == 0) {
            base ~/= 10;
          }
          expected = base ~/ fact.b;
          prompt =
              '${dividendChunks.first} ÷ ${fact.b}: Wie lautet zuerst die kleine Grundaufgabe $base ÷ ${fact.b}?';
          hint = 'Rechne zunächst ohne die übertragbaren Stellenwertnullen.';
        } else if (focus.stepKey == 'placeValueDivisionResult') {
          expected = fact.result;
          prompt =
              'Die Grundaufgabe ist geschafft. Welcher Quotient entsteht nach der Stellenwertübertragung bei ${fact.a} ÷ ${fact.b}?';
          hint =
              'Übertrage nur den Stellenwert; die Grundaufgabe musst du nicht neu rechnen.';
        } else if (focus.stepKey == 'combinePlaceValueQuotients') {
          expected = fact.result;
          prompt =
              'Die Teilquotienten ${quotientChunks.join(' + ')} sind richtig. Wie groß ist ihre Summe?';
          hint = 'Füge alle Teilquotienten genau einmal zusammen.';
        } else {
          final index = focus.stepKey == 'nextPlaceValueQuotient'
              ? min(1, quotientChunks.length - 1)
              : 0;
          expected = quotientChunks[index];
          prompt =
              '${fact.a} ÷ ${fact.b}: Wie groß ist der Teilquotient ${dividendChunks[index]} ÷ ${fact.b}?';
          hint = 'Teile nur diesen Block. Die anderen Blöcke kommen separat.';
        }
    }

    final values = <int>{expected};
    final placeScale = expected >= 100
        ? 100
        : expected >= 10
        ? 10
        : 1;
    for (final delta in <int>[placeScale, -placeScale, 1, -1, 10, -10]) {
      final candidate = expected + delta;
      if (candidate >= 0) values.add(candidate);
      if (values.length >= 4) break;
    }
    var filler = 0;
    while (values.length < 4) {
      values.add(filler);
      filler += max(1, placeScale);
    }
    final choices = values.take(4).map((value) => '$value').toList()
      ..shuffle(_random);
    return _choice(
      focus: focus,
      stage: stage,
      key: 'large-arithmetic:${focus.stepKey}:${family.name}:${fact.key}',
      prompt: prompt,
      choices: choices,
      answer: choices.indexOf('$expected'),
      hint: hint,
    );
  }

  RemediationTask _firstMentalChunkStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(100, min(range.maxValue, 1000000));
    final parts = focus.sourceTaskKey.split(':');
    final mentalIndex = parts.indexOf('mental');
    final sourceOperation =
        mentalIndex >= 0 && mentalIndex + 1 < parts.length
            ? parts[mentalIndex + 1]
            : '+';
    final sourceB = mentalIndex >= 0 && mentalIndex + 3 < parts.length
        ? int.tryParse(parts[mentalIndex + 3])
        : null;

    int leadingPlace(int value) {
      var place = 1;
      while (place * 10 <= value) {
        place *= 10;
      }
      return place;
    }

    final operandCap = min(limit - 1, limit >= 10000 ? 49999 : 999);
    final availablePlaces = [10, 100, 1000, 10000]
        .where((place) => place + 1 <= operandCap)
        .toList();
    final sourcePlace =
        sourceB != null && sourceB >= 10 ? leadingPlace(sourceB) : null;
    final supportedPlace =
        sourcePlace != null && availablePlaces.contains(sourcePlace)
            ? sourcePlace
            : availablePlaces.first;
    final transferPlaces =
        availablePlaces.where((place) => place != supportedPlace).toList();
    final place = switch (stage) {
      RemediationStage.supported => supportedPlace,
      RemediationStage.transfer => transferPlaces.isEmpty
          ? supportedPlace
          : transferPlaces[_random.nextInt(transferPlaces.length)],
      RemediationStage.check =>
        availablePlaces[_random.nextInt(availablePlaces.length)],
      _ => supportedPlace,
    };

    final maxDigit = min(9, (operandCap - 1) ~/ place);
    final digit = _between(1, maxDigit);
    final chunk = digit * place;
    final remainder =
        _between(1, min(place - 1, operandCap - chunk));
    final b = chunk + remainder;
    final operation = stage == RemediationStage.check
        ? (_random.nextBool() ? '+' : '-')
        : sourceOperation;
    final a = operation == '+'
        ? _between(1, max(1, limit - b))
        : _between(b, limit);

    final values = <int>{chunk, remainder, b, max(1, chunk ~/ 10)};
    var filler = 1;
    while (values.length < 4) {
      values.add(filler);
      filler += 1;
    }
    final choices = values.take(4).map((value) => '$value').toList()
      ..shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key: 'mental-chunk:$operation:$a:$b:$place',
      prompt:
          '$a $operation $b: Welche Teilzahl von $b rechnest du beim halbschriftlichen Rechnen zuerst?',
      choices: choices,
      answer: choices.indexOf('$chunk'),
      hint:
          'Zerlege den zweiten Operanden nach Stellenwerten. Beginne mit seinem größten Stellenwertblock.',
    );
  }

  RemediationTask _strategyGapToAnchorStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(100, min(range.maxValue, 1000000));
    final source = _strategyGapSource(focus.sourceTaskKey);
    final defaultStep = limit <= 100
        ? 10
        : limit >= 10000
            ? 1000
            : 100;
    final sourceStep = source?.step;
    final step = sourceStep != null && sourceStep * 2 <= limit
        ? sourceStep
        : defaultStep;
    final label = switch (step) {
      10 => 'Zehner',
      100 => 'Hunderter',
      _ => 'Tausender',
    };
    final maxGap = step == 10
        ? 9
        : step == 100
            ? 49
            : 499;

    int differentGap(int avoid) {
      var candidate = _between(2, maxGap);
      if (candidate == avoid) {
        candidate = candidate == maxGap ? 2 : candidate + 1;
      }
      return candidate;
    }

    final sourceGap =
        source != null && source.gap >= 2 && source.gap <= maxGap
            ? source.gap
            : null;
    final gap = switch (stage) {
      RemediationStage.supported => sourceGap ?? _between(2, maxGap),
      RemediationStage.transfer =>
        differentGap(sourceGap ?? _between(2, maxGap)),
      RemediationStage.check => _between(2, maxGap),
      _ => sourceGap ?? _between(2, maxGap),
    };

    final maxAnchorIndex =
        max(2, max(step * 2, limit - step) ~/ step);
    final anchor = _between(2, maxAnchorIndex) * step;
    final a = anchor - gap;
    final restMax = max(1, min(step, limit - anchor));
    final rest = _between(1, restMax);
    final b = gap + rest;

    final values = <int>{gap};
    for (final offset in [1, -1, 2, -2, 5, -5]) {
      final candidate = gap + offset;
      if (candidate >= 1 && candidate <= maxGap) values.add(candidate);
      if (values.length >= 4) break;
    }
    var filler = 1;
    while (values.length < 4) {
      if (filler <= maxGap) values.add(filler);
      filler += 1;
    }
    final choices = values.take(4).map((value) => '$value').toList()
      ..shuffle(_random);

    final prompt = stage == RemediationStage.transfer
        ? '$a + $b soll zuerst den glatten $label $anchor erreichen. Wie viel vom zweiten Summanden brauchst du für diesen ersten Schritt?'
        : 'Von $a bis zum glatten $label $anchor: Wie viel fehlt?';

    return _choice(
      focus: focus,
      stage: stage,
      key: 'strategy-gap:$label:$a:$b:$anchor',
      prompt: prompt,
      choices: choices,
      answer: choices.indexOf('$gap'),
      hint:
          'Ergänze nur vom ersten Summanden bis zur glatten Zielzahl. Den Rest des zweiten Summanden brauchst du erst danach.',
    );
  }

  ({int step, int gap})? _strategyGapSource(String sourceTaskKey) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('strategy');
    if (index < 0 || index + 4 >= parts.length) return null;
    final label = parts[index + 1];
    final a = int.tryParse(parts[index + 2]);
    final anchor = int.tryParse(parts[index + 4]);
    if (a == null || anchor == null || anchor <= a) return null;
    final step = switch (label) {
      'Zehner' => 10,
      'Hunderter' => 100,
      'Tausender' => 1000,
      _ => 0,
    };
    if (step == 0) return null;
    return (step: step, gap: anchor - a);
  }

  RemediationTask _placeValueContributionStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final upper = max(999, min(range.maxValue, 999999));
    final sourcePlace = _placeValueContributionSourcePlace(
      focus.sourceTaskKey,
    );
    final places = <int>[];
    for (var place = 10; place * 10 <= upper; place *= 10) {
      places.add(place);
    }
    if (places.isEmpty) places.add(10);

    final validSource =
        sourcePlace != null && places.contains(sourcePlace) ? sourcePlace : null;
    final place = switch (stage) {
      RemediationStage.supported => validSource ?? places.first,
      RemediationStage.transfer =>
        places.firstWhere(
          (value) => value != validSource,
          orElse: () => places.last,
        ),
      RemediationStage.check => places[_random.nextInt(places.length)],
      _ => validSource ?? places.first,
    };

    final digit = _between(2, 9);
    final suffix = _between(1, max(1, place - 1));
    final number = digit * place + suffix;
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
    final label = _largePlaceLabelForRecovery(place);

    return _choice(
      focus: focus,
      stage: stage,
      key: 'place-value-contribution:$place:$number',
      prompt:
          'In ${_formatLargeNumber(number)} steht die Ziffer $digit an der $label. Welchen Wert trägt sie zur Zahl bei?',
      choices: choices,
      answer: choices.indexOf('$contribution'),
      hint:
          'Die Ziffer allein reicht nicht. Multipliziere sie gedanklich mit dem Wert ihrer Stelle.',
    );
  }

  int? _placeValueContributionSourcePlace(String sourceTaskKey) {
    final parts = sourceTaskKey.split(':');
    final index = parts.indexOf('decompose');
    if (index < 0 || index + 2 >= parts.length) return null;
    return int.tryParse(parts[index + 2]);
  }

  RemediationTask _numberWordTensOnesStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey)
        .map((match) => int.parse(match.group(0)!))
        .toList();
    final sourceNumber =
        sourceNumbers.isEmpty ? null : sourceNumbers.last;
    final sourceSuffix = sourceNumber == null ? null : sourceNumber % 100;
    final sourceTens = sourceSuffix == null ? null : sourceSuffix ~/ 10;
    final sourceOnes = sourceSuffix == null ? null : sourceSuffix % 10;
    final validSource = sourceTens != null &&
            sourceOnes != null &&
            sourceTens >= 2 &&
            sourceOnes > 0 &&
            sourceTens != sourceOnes
        ? sourceSuffix
        : null;

    int freshSuffix({int? avoid}) {
      var tens = _between(2, 9);
      var ones = _between(1, 9);
      var suffix = tens * 10 + ones;
      for (var attempt = 0;
          attempt < 30 && (suffix == avoid || tens == ones);
          attempt++) {
        tens = _between(2, 9);
        ones = _between(1, 9);
        suffix = tens * 10 + ones;
      }
      if (tens == ones) {
        ones = ones == 9 ? 1 : ones + 1;
        suffix = tens * 10 + ones;
      }
      return suffix;
    }

    final suffix = switch (stage) {
      RemediationStage.supported => validSource ?? freshSuffix(),
      RemediationStage.transfer => freshSuffix(avoid: validSource),
      RemediationStage.check => freshSuffix(),
      _ => validSource ?? freshSuffix(),
    };
    final tens = suffix ~/ 10;
    final ones = suffix % 10;
    final word = GermanNumberWords.spell(suffix);
    final correct = '$tens Zehner und $ones Einer';
    final choices = <String>{
      correct,
      '$ones Zehner und $tens Einer',
      '$tens Zehner und $tens Einer',
      '$ones Zehner und $ones Einer',
    }.toList()
      ..shuffle(_random);

    return _choice(
      focus: focus,
      stage: stage,
      key: 'number-word-tens-ones:$suffix',
      prompt:
          'Im Wortteil „$word“: Welche Zuordnung zu Zehnern und Einern ist richtig?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Bei deutschen Zahlwörtern wie „siebenundvierzig“ wird der Einer vor dem Zehner gesprochen.',
    );
  }

  RemediationTask _largeNumberSmallestStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    var upper = max(99, min(range.maxValue, 999999));
    if (_isLargePowerOfTen(upper)) upper -= 1;

    var highestPlace = 1;
    while (highestPlace * 10 <= upper) {
      highestPlace *= 10;
    }
    final availablePlaces = <int>[];
    for (var place = highestPlace ~/ 10; place >= 1; place ~/= 10) {
      availablePlaces.add(place);
      if (place == 1) break;
    }

    final sourceNumbers = RegExp(r'\d+')
        .allMatches(focus.sourceTaskKey.split('order:').last)
        .map((match) => int.parse(match.group(0)!))
        .toList()
      ..sort();
    final sourcePlace = sourceNumbers.length >= 2
        ? _firstDifferentLargePlace(sourceNumbers[0], sourceNumbers[1])
        : availablePlaces.first;
    final supportedPlace = availablePlaces.contains(sourcePlace)
        ? sourcePlace
        : availablePlaces.first;
    final transferPlaces =
        availablePlaces.where((place) => place != supportedPlace).toList();
    final decidingPlace = switch (stage) {
      RemediationStage.supported => supportedPlace,
      RemediationStage.transfer => transferPlaces.isEmpty
          ? supportedPlace
          : transferPlaces[_random.nextInt(transferPlaces.length)],
      RemediationStage.check =>
        availablePlaces[_random.nextInt(availablePlaces.length)],
      _ => supportedPlace,
    };

    var pair = _largeComparisonPair(
      decidingPlace: decidingPlace,
      highestPlace: highestPlace,
      upper: upper,
    );
    var orderedPair = <int>[pair.$1, pair.$2]..sort();
    for (var attempt = 0;
        attempt < 30 && orderedPair.first >= upper - 1;
        attempt++) {
      pair = _largeComparisonPair(
        decidingPlace: decidingPlace,
        highestPlace: highestPlace,
        upper: upper,
      );
      orderedPair = <int>[pair.$1, pair.$2]..sort();
    }

    var third = _between(
      min(upper, orderedPair.first + 1),
      upper,
    );
    for (var attempt = 0;
        attempt < 30 &&
            (third == orderedPair.first || third == orderedPair.last);
        attempt++) {
      third = _between(
        min(upper, orderedPair.first + 1),
        upper,
      );
    }
    if (third == orderedPair.first || third == orderedPair.last) {
      third = orderedPair.first > 1
          ? orderedPair.first - 1
          : min(upper, orderedPair.last + 1);
    }

    final values = <int>{
      orderedPair.first,
      orderedPair.last,
      third,
    }.toList();
    if (values.length < 3) {
      var candidate = 1;
      while (values.length < 3 && candidate <= upper) {
        if (!values.contains(candidate)) values.add(candidate);
        candidate += 1;
      }
    }
    values.shuffle(_random);
    final smallest = values.reduce(min);
    final choices = values.map((value) => _formatLargeNumber(value)).toList();

    return _choice(
      focus: focus,
      stage: stage,
      key:
          'large-smallest:$decidingPlace:${values.join('-')}',
      prompt:
          'Welche dieser drei Zahlen ist die kleinste?',
      choices: choices,
      answer: values.indexOf(smallest),
      hint:
          'Vergleiche von links nach rechts. Suche nur die kleinste Zahl; die vollständige Reihenfolge kommt erst danach.',
    );
  }

  RemediationTask _largeNumberDecidingPlaceStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    var upper = max(99, min(range.maxValue, 999999));
    if (_isLargePowerOfTen(upper)) upper -= 1;

    var highestPlace = 1;
    while (highestPlace * 10 <= upper) {
      highestPlace *= 10;
    }
    final availablePlaces = <int>[];
    for (var place = highestPlace ~/ 10; place >= 1; place ~/= 10) {
      availablePlaces.add(place);
      if (place == 1) break;
    }

    final parts = focus.sourceTaskKey.split(':');
    final largeIndex = parts.indexOf('large');
    final sourceA = largeIndex >= 0 && largeIndex + 3 < parts.length
        ? int.tryParse(parts[largeIndex + 2])
        : null;
    final sourceB = largeIndex >= 0 && largeIndex + 3 < parts.length
        ? int.tryParse(parts[largeIndex + 3])
        : null;
    final sourcePlace = sourceA == null || sourceB == null
        ? availablePlaces.first
        : _firstDifferentLargePlace(sourceA, sourceB);
    final supportedPlace = availablePlaces.contains(sourcePlace)
        ? sourcePlace
        : availablePlaces.first;
    final transferPlaces =
        availablePlaces.where((place) => place != supportedPlace).toList();
    final decidingPlace = switch (stage) {
      RemediationStage.supported => supportedPlace,
      RemediationStage.transfer => transferPlaces.isEmpty
          ? supportedPlace
          : transferPlaces[_random.nextInt(transferPlaces.length)],
      RemediationStage.check =>
        availablePlaces[_random.nextInt(availablePlaces.length)],
      _ => supportedPlace,
    };

    final pair = _largeComparisonPair(
      decidingPlace: decidingPlace,
      highestPlace: highestPlace,
      upper: upper,
    );
    final choices = _largePlaceChoicesForRecovery(highestPlace);
    final label = _largePlaceLabelForRecovery(decidingPlace);

    return _choice(
      focus: focus,
      stage: stage,
      key:
          'large-deciding-place:$decidingPlace:${pair.$1}:${pair.$2}',
      prompt:
          '${_formatLargeNumber(pair.$1)} und ${_formatLargeNumber(pair.$2)}: Welche Stelle entscheidet beim Vergleich zuerst?',
      choices: choices,
      answer: choices.indexOf(label),
      hint:
          'Vergleiche von links nach rechts. Gleiche Ziffern überspringst du, bis sich zwei Ziffern unterscheiden.',
    );
  }

  (int, int) _largeComparisonPair({
    required int decidingPlace,
    required int highestPlace,
    required int upper,
  }) {
    final block = decidingPlace * 10;
    final minPrefix = max(1, highestPlace ~/ block);
    final maxPrefix = upper ~/ block;
    final prefix = _between(minPrefix, max(minPrefix, maxPrefix));
    final firstDigit = _between(0, 9);
    var secondDigit = _between(0, 8);
    if (secondDigit >= firstDigit) secondDigit += 1;
    final suffixA =
        decidingPlace == 1 ? 0 : _between(0, decidingPlace - 1);
    final suffixB =
        decidingPlace == 1 ? 0 : _between(0, decidingPlace - 1);
    return (
      prefix * block + firstDigit * decidingPlace + suffixA,
      prefix * block + secondDigit * decidingPlace + suffixB,
    );
  }

  int _firstDifferentLargePlace(int a, int b) {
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

  List<String> _largePlaceChoicesForRecovery(int highestPlace) {
    final choices = <String>[];
    for (var place = highestPlace; place >= 1; place ~/= 10) {
      choices.add(_largePlaceLabelForRecovery(place));
      if (place == 1) break;
    }
    return choices;
  }

  String _largePlaceLabelForRecovery(int place) => switch (place) {
        100000 => 'Hunderttausenderstelle',
        10000 => 'Zehntausenderstelle',
        1000 => 'Tausenderstelle',
        100 => 'Hunderterstelle',
        10 => 'Zehnerstelle',
        _ => 'Einerstelle',
      };

  bool _isLargePowerOfTen(int value) {
    if (value < 10) return false;
    var current = value;
    while (current % 10 == 0) {
      current ~/= 10;
    }
    return current == 1;
  }

  String _formatLargeNumber(int value) {
    final raw = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) buffer.write('.');
      buffer.write(raw[i]);
    }
    return buffer.toString();
  }

  RemediationTask _fractionEqualPartSizeStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    const denominators = [2, 4];
    final parts = focus.sourceTaskKey.split(':');
    final fractionIndex = parts.indexOf('fraction');
    final sourceDenominator = fractionIndex >= 0 &&
            fractionIndex + 3 < parts.length &&
            parts[fractionIndex + 1] == 'parts'
        ? int.tryParse(parts[fractionIndex + 3])
        : null;
    final validSourceDenominator =
        denominators.contains(sourceDenominator) ? sourceDenominator! : 4;
    final transferDenominators = denominators
        .where((value) => value != validSourceDenominator)
        .toList();
    final denominator = switch (stage) {
      RemediationStage.supported => validSourceDenominator,
      RemediationStage.transfer =>
        transferDenominators[_random.nextInt(transferDenominators.length)],
      RemediationStage.check =>
        denominators[_random.nextInt(denominators.length)],
      _ => validSourceDenominator,
    };
    final limit = max(20, min(range.maxValue, 100));
    final maxPart = max(2, min(20, limit ~/ denominator));
    final partSize = _between(2, maxPart);
    final whole = partSize * denominator;
    final family = switch (stage) {
      RemediationStage.supported => 'plaettchen',
      RemediationStage.transfer => 'band',
      RemediationStage.check => _random.nextBool() ? 'wuerfel' : 'plaettchen',
      _ => 'plaettchen',
    };
    final prompt = switch (family) {
      'band' =>
        'Ein $whole cm langes Band wird in $denominator gleich lange Teile geteilt. Wie lang ist genau 1 Teil?',
      'wuerfel' =>
        '$whole Würfel werden in $denominator gleich große Mengen aufgeteilt. Wie viele Würfel gehören zu genau 1 Teil?',
      _ =>
        'Ein Ganzes aus $whole Plättchen wird in $denominator gleich große Teile geteilt. Wie viele Plättchen gehören zu genau 1 Teil?',
    };

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'equal-part:$family:$denominator:$whole',
      prompt: prompt,
      answer: partSize,
      max: maxPart,
      hint:
          'Alle Teile müssen gleich groß sein. Teile das Ganze $whole durch $denominator.',
    );
  }

  RemediationTask _timeDurationFirstJump(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
  ) {
    const minuteOptions = [10, 15, 20, 25, 30, 35, 40, 45, 50];
    final parts = focus.sourceTaskKey.split(':');
    final durationIndex = parts.indexOf('duration');
    final sourceStart = durationIndex >= 0 &&
            durationIndex + 1 < parts.length
        ? int.tryParse(parts[durationIndex + 1])
        : null;
    final sourceMinute = sourceStart == null ? null : sourceStart % 60;
    final validSourceMinute =
        sourceMinute != null && sourceMinute > 0 && sourceMinute < 60
            ? sourceMinute
            : 30;
    final transferMinutes = minuteOptions
        .where((value) => value != validSourceMinute)
        .toList();
    final minute = switch (stage) {
      RemediationStage.supported => validSourceMinute,
      RemediationStage.transfer =>
        transferMinutes[_random.nextInt(transferMinutes.length)],
      RemediationStage.check =>
        minuteOptions[_random.nextInt(minuteOptions.length)],
      _ => validSourceMinute,
    };
    final hour = _between(8, 16);
    final start = hour * 60 + minute;
    final nextFullHour = (hour + 1) * 60;
    final answer = 60 - minute;

    String clock(int value) {
      final h = (value ~/ 60) % 24;
      final m = value % 60;
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'time-first-jump:$start:$nextFullHour',
      prompt:
          'Beginn: ${clock(start)} Uhr. Wie viele Minuten sind es bis ${clock(nextFullHour)} Uhr?',
      answer: answer,
      max: 60,
      hint:
          'Zähle nur den ersten Zeitabschnitt bis zur nächsten vollen Stunde.',
    );
  }

  RemediationTask _proportionalUnitValueStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    const families = ['notebooks', 'tickets', 'packs', 'ribbon'];
    final parts = focus.sourceTaskKey.split(':');
    final proportionIndex = parts.indexOf('proportion');
    final sourceFamily =
        proportionIndex >= 0 && proportionIndex + 1 < parts.length
            ? parts[proportionIndex + 1]
            : 'notebooks';
    final alternatives =
        families.where((family) => family != sourceFamily).toList();
    final family = switch (stage) {
      RemediationStage.supported =>
        families.contains(sourceFamily) ? sourceFamily : 'notebooks',
      RemediationStage.transfer =>
        alternatives[_random.nextInt(alternatives.length)],
      RemediationStage.check => families[_random.nextInt(families.length)],
      _ => families.contains(sourceFamily) ? sourceFamily : 'notebooks',
    };
    final limit = max(12, min(range.maxValue, 100));
    final unitValue = _between(2, min(12, limit));
    final firstAmount = _between(2, 5);
    final total = unitValue * firstAmount;
    final subject = switch (family) {
      'tickets' => '$firstAmount Eintrittskarten kosten zusammen $total €.',
      'packs' => '$firstAmount gleiche Packungen kosten zusammen $total €.',
      'ribbon' => '$firstAmount Meter Band kosten zusammen $total €.',
      _ => '$firstAmount Hefte kosten zusammen $total €.',
    };

    return _numeric(
      focus: focus,
      stage: stage,
      key: 'unit-value:$family:$unitValue:$firstAmount',
      prompt: '$subject Was kostet genau 1 Einheit?',
      answer: unitValue,
      max: 12,
      hint:
          'Teile den Gesamtpreis $total durch die bekannte Anzahl $firstAmount.',
    );
  }

  RemediationTask _storyInfoStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(10, min(range.maxValue, 100));
    final first = _between(2, min(8, max(2, limit - 2)));
    final second = _between(1, min(6, max(1, limit - first)));
    final distractor = _between(1, min(9, limit));
    final correct = '$first und $second Kinder';
    final choices = <String>[
      correct,
      '$first Kinder und $distractor Seiten',
      '$second Kinder und $distractor Seiten',
      'Nur die $distractor Seiten',
    ]..shuffle(_random);
    return _choice(
      focus: focus,
      stage: stage,
      key: 'story-info:$first:$second:$distractor',
      prompt:
          'In zwei Gruppen spielen $first und $second Kinder. Ein Buch daneben hat $distractor Seiten. Welche Angaben brauchst du, um zu bestimmen, wie viele Kinder zusammen spielen?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Prüfe jede Zahl daran, ob sie zur Frage nach den Kindern gehört.',
    );
  }

  RemediationTask _storyOperationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final operation = _storyOperationFromSource(focus.sourceTaskKey);
    final limit = max(10, min(range.maxValue, 100));
    final a = _between(2, min(9, limit));
    final b = _between(1, min(6, max(1, limit - a)));
    final groups = _between(2, min(5, max(2, limit ~/ 2)));
    final each = _between(2, min(6, max(2, limit ~/ groups)));
    final total = groups * each;
    final (prompt, correct, rawChoices) = switch (operation) {
      'x' => (
          '$groups Schachteln enthalten jeweils $each Stifte. Welche Rechenart passt für die Gesamtzahl?',
          'Mal (×)',
          <String>['Plus (+)', 'Minus (−)', 'Mal (×)', 'Geteilt (÷)'],
        ),
      'divide' => (
          '$total Karten werden gleichmäßig auf $groups Kinder verteilt. Welche Rechenart passt für den Anteil pro Kind?',
          'Geteilt (÷)',
          <String>['Plus (+)', 'Minus (−)', 'Mal (×)', 'Geteilt (÷)'],
        ),
      '-' => (
          'In einer Kiste liegen $a Bausteine. $b werden herausgenommen. Welche Rechenart passt?',
          'Minus (−)',
          <String>['Plus (+)', 'Minus (−)'],
        ),
      _ => (
          'In einer Kiste liegen $a Bausteine. $b kommen dazu. Welche Rechenart passt?',
          'Plus (+)',
          <String>['Plus (+)', 'Minus (−)'],
        ),
    };
    final choices = [...rawChoices]..shuffle(_random);
    return _choice(
      focus: focus,
      stage: stage,
      key: 'story-operation:$operation:$a:$b:$groups:$each',
      prompt: prompt,
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Entscheide nach der Handlung: mehr, weniger, gleich große Gruppen oder gleichmäßig verteilen.',
    );
  }

  RemediationTask _storyEquationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final operation = _storyOperationFromSource(focus.sourceTaskKey);
    final limit = max(10, min(range.maxValue, 100));
    final a = _between(2, min(9, limit));
    final b = _between(1, min(6, max(1, limit - a)));
    final groups = _between(2, min(5, max(2, limit ~/ 2)));
    final each = _between(2, min(6, max(2, limit ~/ groups)));
    final total = groups * each;
    final (prompt, correct, rawChoices) = switch (operation) {
      'x' => (
          '$groups Reihen haben jeweils $each Stühle. Welche Rechnung beschreibt die Gesamtzahl?',
          '$groups × $each',
          <String>[
            '$groups × $each',
            '$groups + $each',
            '$groups − $each',
            '$each ÷ $groups',
          ],
        ),
      'divide' => (
          '$total Stifte werden gleichmäßig auf $groups Schachteln verteilt. Welche Rechnung beschreibt die Anzahl pro Schachtel?',
          '$total ÷ $groups',
          <String>[
            '$total ÷ $groups',
            '$total − $groups',
            '$total + $groups',
            '$groups ÷ $total',
          ],
        ),
      '-' => (
          'In einer Schachtel sind $a Karten. $b werden weggenommen. Welche Rechnung beschreibt die Situation?',
          '$a − $b',
          <String>[
            '$a − $b',
            '$a + $b',
            '$b − $a',
            '$a × $b',
          ],
        ),
      _ => (
          'Auf dem Schulhof spielen $a Kinder. $b kommen dazu. Welche Rechnung beschreibt die Situation?',
          '$a + $b',
          <String>[
            '$a + $b',
            '$a − $b',
            '$a × $b',
            '$b − $a',
          ],
        ),
    };
    final choices = [...rawChoices]..shuffle(_random);
    return _choice(
      focus: focus,
      stage: stage,
      key: 'story-equation:$operation:$a:$b:$groups:$each',
      prompt: prompt,
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Ordne die wichtigen Zahlen so an, dass die Rechnung genau zur Handlung passt.',
    );
  }

  RemediationTask _storyCalculationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final operation = _storyOperationFromSource(focus.sourceTaskKey);
    final limit = max(10, min(range.maxValue, 100));
    if (operation == 'x' || operation == 'divide') {
      final groups = _between(2, min(5, max(2, limit ~/ 2)));
      final each = _between(2, min(6, max(2, limit ~/ groups)));
      final total = groups * each;
      return _numeric(
        focus: focus,
        stage: stage,
        key: 'story-calc:$operation:$groups:$each',
        prompt: operation == 'x'
            ? 'Die passende Rechnung ist $groups × $each. Wie lautet das Ergebnis?'
            : 'Die passende Rechnung ist $total ÷ $groups. Wie lautet das Ergebnis?',
        answer: operation == 'x' ? total : each,
        max: limit,
        hint:
            'Die Sachlage ist schon modelliert. Rechne jetzt nur die angegebene Rechnung aus.',
      );
    }

    final a = operation == '-'
        ? _between(2, min(12, limit))
        : _between(1, max(1, min(12, limit - 1)));
    final b = operation == '-'
        ? _between(1, max(1, a - 1))
        : _between(1, max(1, min(9, limit - a)));
    return _numeric(
      focus: focus,
      stage: stage,
      key: 'story-calc:$operation:$a:$b',
      prompt: operation == '-'
          ? 'Die passende Rechnung ist $a − $b. Wie lautet das Ergebnis?'
          : 'Die passende Rechnung ist $a + $b. Wie lautet das Ergebnis?',
      answer: operation == '-' ? a - b : a + b,
      max: limit,
      hint:
          'Die Sachlage ist schon modelliert. Rechne jetzt nur die angegebene Rechnung aus.',
    );
  }

  RemediationTask _storyInterpretationStep(
    IndependentStepRecoveryFocus focus,
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final subtract = _storyOperationFromSource(focus.sourceTaskKey) == '-';
    final limit = max(10, min(range.maxValue, 100));
    final a = subtract
        ? _between(2, min(12, limit))
        : _between(1, max(1, min(12, limit - 1)));
    final b = subtract
        ? _between(1, max(1, a - 1))
        : _between(1, max(1, min(9, limit - a)));
    final result = subtract ? a - b : a + b;
    final correct = subtract
        ? 'Es bleiben $result Karten übrig.'
        : 'Mara hat jetzt $result Sticker.';
    final choices = subtract
        ? <String>[
            correct,
            'Es wurden $result Karten weggenommen.',
            'Am Anfang lagen $result Karten dort.',
            'Es kommen $result Karten dazu.',
          ]
        : <String>[
            correct,
            'Mara hat $result Sticker abgegeben.',
            'Es kommen noch $result Sticker dazu.',
            'Im Raum sind $result Kinder.',
          ];
    choices.shuffle(_random);
    return _choice(
      focus: focus,
      stage: stage,
      key: 'story-interpret:${subtract ? '-' : '+'}:$a:$b:$result',
      prompt: subtract
          ? 'Auf dem Tisch liegen $a Karten. $b werden weggenommen. $a − $b = $result. Welche Antwort passt zur Situation?'
          : 'Mara hat $a Sticker und bekommt $b dazu. $a + $b = $result. Welche Antwort passt zur Situation?',
      choices: choices,
      answer: choices.indexOf(correct),
      hint:
          'Verbinde die Ergebniszahl wieder mit der Frage und dem Gegenstand der Geschichte.',
    );
  }

  String _storyOperationFromSource(String sourceTaskKey) {
    if (sourceTaskKey.contains(':divide:')) return 'divide';
    if (sourceTaskKey.contains(':x:')) return 'x';
    if (sourceTaskKey.contains(':-:')) return '-';
    return '+';
  }

  RemediationTask _numeric({
    required IndependentStepRecoveryFocus focus,
    required RemediationStage stage,
    required String key,
    required String prompt,
    required int answer,
    required int max,
    required String hint,
  }) =>
      RemediationTask(
        stage: stage,
        mode: focus.mode,
        taskKey: 'step-recovery:${focus.stepKey}:$key',
        prompt: prompt,
        answer: answer,
        maxAnswerValue: max,
        hint: hint,
      );

  RemediationTask _choice({
    required IndependentStepRecoveryFocus focus,
    required RemediationStage stage,
    required String key,
    required String prompt,
    required List<String> choices,
    required int answer,
    required String hint,
  }) =>
      RemediationTask(
        stage: stage,
        mode: focus.mode,
        taskKey: 'step-recovery:${focus.stepKey}:$key',
        prompt: prompt,
        answer: answer,
        maxAnswerValue: choices.length - 1,
        hint: hint,
        choices: choices,
      );

  int _between(int low, int high) =>
      high <= low ? low : low + _random.nextInt(high - low + 1);
}

class RemediationGenerator {
  RemediationGenerator({Random? random})
      : _random = random ?? Random(),
        _structured = StructuredExerciseGenerator(
          random: random == null ? Random() : Random(random.nextInt(1 << 31)),
        ),
        _curriculum = CurriculumExerciseGenerator(
          random: random == null ? Random() : Random(random.nextInt(1 << 31)),
        );

  final Random _random;
  final StructuredExerciseGenerator _structured;
  final CurriculumExerciseGenerator _curriculum;

  RemediationPlan generate({
    required ErrorPattern pattern,
    required TrainingMode preferredMode,
    required GradeLevel grade,
    required NumberRangeLevel range,
    required MethodPreferences methods,
    bool reviewOnly = false,
  }) {
    final tasks = <RemediationTask>[];
    final usedKeys = <String>{};
    final stages = reviewOnly
        ? const [RemediationStage.check]
        : RemediationStage.values;
    for (final stage in stages) {
      for (var i = 0; i < 2; i++) {
        RemediationTask? chosen;
        for (var attempt = 0; attempt < 24; attempt++) {
          final candidate = _task(
            pattern: pattern,
            stage: stage,
            preferredMode: preferredMode,
            grade: grade,
            range: range,
            methods: methods,
          );
          chosen ??= candidate;
          if (usedKeys.add(candidate.taskKey)) {
            chosen = candidate;
            break;
          }
        }
        tasks.add(chosen!);
      }
    }
    return RemediationPlan(
      pattern: pattern,
      mode: preferredMode,
      tasks: tasks,
    );
  }

  RemediationTask _task({
    required ErrorPattern pattern,
    required RemediationStage stage,
    required TrainingMode preferredMode,
    required GradeLevel grade,
    required NumberRangeLevel range,
    required MethodPreferences methods,
  }) =>
      switch (pattern) {
        ErrorPattern.tenBridge ||
        ErrorPattern.carryOmitted ||
        ErrorPattern.borrowAvoided =>
          _tenBridge(
            stage,
            preferredMode,
            range,
            methods,
            pattern,
          ),
        ErrorPattern.partialOperand =>
          _partialOperand(stage, preferredMode, range),
        ErrorPattern.numberBond => _numberBond(stage, range),
        ErrorPattern.countingStep => _countingStep(stage, range),
        ErrorPattern.operationChoice =>
          _operationChoice(stage, range, grade),
        ErrorPattern.placeValue => _placeValue(stage, range),
        ErrorPattern.multiplicationFact ||
        ErrorPattern.multiplicationAsAddition =>
          _multiplication(stage, methods.multiplication, pattern),
        ErrorPattern.divisionFact ||
        ErrorPattern.divisionAsSubtraction =>
          _division(stage, pattern),
        ErrorPattern.inverseOperation => _inverse(stage, range),
        ErrorPattern.numberRelations => _targetedStructuredRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.numberWall,
            competency: MicroCompetencyId.numberRelations,
            grade: grade,
            range: range,
          ),
        ErrorPattern.patternRule => _targetedStructuredRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.sequences,
            competency: MicroCompetencyId.numberPatterns,
            grade: grade,
            range: range,
          ),
        ErrorPattern.wordProblem => _wordProblem(stage, grade, range),
        ErrorPattern.wordProblemRelevantInformation =>
          _targetedWordProblem(
            stage,
            grade,
            range,
            pattern,
            MicroCompetencyId.wordProblemRelevantInformation,
          ),
        ErrorPattern.wordProblemModel =>
          _targetedWordProblem(
            stage,
            grade,
            range,
            pattern,
            MicroCompetencyId.wordProblemModel,
          ),
        ErrorPattern.wordProblemInterpretation =>
          _targetedWordProblem(
            stage,
            grade,
            range,
            pattern,
            MicroCompetencyId.wordProblemInterpretation,
          ),
        ErrorPattern.representationTranslation =>
          _targetedWordProblem(
            stage,
            grade,
            range,
            pattern,
            MicroCompetencyId.representationTranslation,
          ),
        ErrorPattern.moneyCalculation => _targetedStructuredRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.money,
            competency: MicroCompetencyId.moneyCalculation,
            grade: grade,
            range: range,
          ),
        ErrorPattern.clockReading => _targetedStructuredRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.clock,
            competency: MicroCompetencyId.clockReading,
            grade: grade,
            range: range,
          ),
        ErrorPattern.geometryProperty => _geometryRemediation(
            stage: stage,
            pattern: pattern,
            preferredMode: preferredMode,
            grade: grade,
            range: range,
          ),
        ErrorPattern.unitConversion => _unitConversion(stage, grade),
        ErrorPattern.roundingPlace => _rounding(stage, range),
        ErrorPattern.mentalStrategy => _targetedCurriculumRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.mentalStrategies,
            competency: MicroCompetencyId.mentalStrategy,
            grade: grade,
            range: range,
          ),
        ErrorPattern.writtenRegrouping =>
          _writtenRegrouping(stage, range, methods.writtenSubtraction),
        ErrorPattern.writtenProcedure => _writtenProcedureRemediation(
            stage: stage,
            pattern: pattern,
            preferredMode: preferredMode,
            grade: grade,
            range: range,
          ),
        ErrorPattern.estimation => _targetedCurriculumRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.estimation,
            competency: MicroCompetencyId.estimation,
            grade: grade,
            range: range,
          ),
        ErrorPattern.arithmeticLaw => _arithmeticLawRemediation(
            stage: stage,
            pattern: pattern,
            grade: grade,
            range: range,
          ),
        ErrorPattern.romanNumeral => _targetedCurriculumRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.romanNumerals,
            competency: MicroCompetencyId.romanNumeral,
            grade: grade,
            range: range,
          ),
        ErrorPattern.fractionPart => _fraction(stage),
        ErrorPattern.timeDuration => _timeDuration(stage),
        ErrorPattern.dataReading => _dataRemediation(
            stage: stage,
            pattern: pattern,
            grade: grade,
            range: range,
          ),
        ErrorPattern.probabilityReasoning => _probabilityRemediation(
            stage: stage,
            pattern: pattern,
            grade: grade,
            range: range,
          ),
        ErrorPattern.combinatorics => _targetedCurriculumRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.combinatorics,
            competency: MicroCompetencyId.combinatoricsSystematic,
            grade: grade,
            range: range,
          ),
        ErrorPattern.proportionalReasoning => _targetedCurriculumRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.proportionality,
            competency: MicroCompetencyId.proportionalUnit,
            grade: grade,
            range: range,
          ),
        ErrorPattern.perimeterArea => _perimeterArea(stage),
        ErrorPattern.spatialReasoning => _spatialRemediation(
            stage: stage,
            pattern: pattern,
            grade: grade,
            range: range,
          ),
        ErrorPattern.symmetry => _targetedCurriculumRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.symmetry,
            competency: MicroCompetencyId.symmetryAxes,
            grade: grade,
            range: range,
          ),
        ErrorPattern.planScale => _planRemediation(
            stage: stage,
            pattern: pattern,
            grade: grade,
            range: range,
          ),
        ErrorPattern.volume => _targetedCurriculumRemediation(
            stage: stage,
            pattern: pattern,
            mode: TrainingMode.volumeCubes,
            competency: MicroCompetencyId.volumeCubes,
            grade: grade,
            range: range,
          ),
        _ => _fallback(
            pattern: pattern,
            stage: stage,
            preferredMode: preferredMode,
            grade: grade,
            range: range,
          ),
      };

  RemediationTask _tenBridge(
    RemediationStage stage,
    TrainingMode preferredMode,
    NumberRangeLevel range,
    MethodPreferences methods,
    ErrorPattern pattern,
  ) {
    final limit = min(range.maxValue, 100);
    if (limit <= 10) {
      return _numberBond(stage, range);
    }

    final subtraction = pattern == ErrorPattern.borrowAvoided ||
        (pattern != ErrorPattern.carryOmitted &&
            (preferredMode == TrainingMode.minus ||
                (preferredMode == TrainingMode.practice &&
                    _random.nextBool())));

    if (subtraction) {
      final decade = _between(1, max(1, limit ~/ 10 - 1)) * 10;
      final ones = _between(1, min(8, max(1, limit - decade)));
      final a = decade + ones;
      final b = _between(ones + 1, min(a, ones + 9));
      final answer = a - b;
      final bridge = a - ones;
      final rest = b - ones;
      final methodHint = switch (methods.subtraction) {
        SubtractionStrategy.bridgeToTen =>
          '$a − $ones = $bridge, dann $bridge − $rest = $answer.',
        SubtractionStrategy.takeAway =>
          'Zerlege $b in $ones und $rest und nimm beide Teile nacheinander weg.',
        SubtractionStrategy.complement =>
          'Starte bei $b und ergänze in passenden Schritten bis $a.',
      };
      return _numeric(
        stage: stage,
        mode: TrainingMode.minus,
        key: 'remediation:${pattern.name}:-:$a:$b',
        prompt: '$a − $b = ?',
        answer: answer,
        max: limit,
        hint: '${methods.subtraction.label}: $methodHint',
      );
    }

    var a = 2;
    var needed = 8;
    for (var attempt = 0; attempt < 40; attempt++) {
      final candidate = _between(2, min(49, max(2, limit - 1)));
      final candidateNeeded = 10 - (candidate % 10);
      if (candidate % 10 == 0 ||
          candidateNeeded > 9 ||
          candidate + candidateNeeded > limit) {
        continue;
      }
      a = candidate;
      needed = candidateNeeded;
      break;
    }
    final b = _between(needed, min(9, limit - a));
    return _numeric(
      stage: stage,
      mode: TrainingMode.practice,
      key: 'remediation:${pattern.name}:+:$a:$b',
      prompt: '$a + $b = ?',
      answer: a + b,
      max: limit,
      hint:
          'Ergänze zuerst bis zum nächsten Zehner und rechne danach den Rest weiter.',
    );
  }

  RemediationTask _partialOperand(
    RemediationStage stage,
    TrainingMode preferredMode,
    NumberRangeLevel range,
  ) {
    if (range.maxValue > 100) {
      final limit = range.maxValue;
      if (preferredMode == TrainingMode.multiply) {
        final factor = _between(2, 9);
        final maxOther = max(21, min(limit ~/ factor, 9999));
        var other = _between(21, maxOther);
        for (var attempt = 0;
            attempt < 20 &&
                ArithmeticStrategy.placeValueChunks(other).length < 2;
            attempt++) {
          other = _between(21, maxOther);
        }
        if (ArithmeticStrategy.placeValueChunks(other).length < 2) {
          other = min(maxOther, 21);
        }
        final fact = MathFact(
          a: other,
          b: factor,
          operation: MathOperation.multiply,
        );
        final chunks = ArithmeticStrategy.multiplicationOperandChunks(fact);
        final partials = ArithmeticStrategy.multiplicationPartialProducts(fact);
        return _numeric(
          stage: stage,
          mode: TrainingMode.multiply,
          key: 'remediation:partialOperand:multiply:$other:$factor',
          prompt: '$other × $factor = ?',
          answer: fact.result,
          max: limit,
          hint:
              'Zerlege $other in ${chunks.join(' + ')}. Rechne die Teilprodukte ${partials.join(', ')} und füge wirklich alle zusammen.',
        );
      }

      if (preferredMode == TrainingMode.divide) {
        final divisor = _between(2, 9);
        final maxQuotient = max(21, min(limit ~/ divisor, 9999));
        var quotient = _between(21, maxQuotient);
        for (var attempt = 0;
            attempt < 20 &&
                ArithmeticStrategy.placeValueChunks(quotient).length < 2;
            attempt++) {
          quotient = _between(21, maxQuotient);
        }
        if (ArithmeticStrategy.placeValueChunks(quotient).length < 2) {
          quotient = min(maxQuotient, 21);
        }
        final dividend = quotient * divisor;
        final fact = MathFact(
          a: dividend,
          b: divisor,
          operation: MathOperation.divide,
        );
        final chunks = ArithmeticStrategy.divisionDividendChunks(fact);
        return _numeric(
          stage: stage,
          mode: TrainingMode.divide,
          key: 'remediation:partialOperand:divide:$dividend:$divisor',
          prompt: '$dividend ÷ $divisor = ?',
          answer: quotient,
          max: max(quotient, 20),
          hint:
              'Zerlege $dividend in die gut teilbaren Blöcke ${chunks.join(' + ')}. Teile jeden Block durch $divisor und füge alle Teilquotienten zusammen.',
        );
      }

      final subtraction = preferredMode == TrainingMode.minus;
      final minSecond = limit >= 1000 ? 101 : 21;
      final maxSecond = max(minSecond, min(limit ~/ 2, 99999));
      var b = _between(minSecond, maxSecond);
      for (var attempt = 0;
          attempt < 20 && ArithmeticStrategy.placeValueChunks(b).length < 2;
          attempt++) {
        b = _between(minSecond, maxSecond);
      }
      if (ArithmeticStrategy.placeValueChunks(b).length < 2) {
        b = min(maxSecond, minSecond + 1);
      }
      final chunks = ArithmeticStrategy.placeValueChunks(b);
      if (subtraction) {
        final a = _between(b, limit);
        return _numeric(
          stage: stage,
          mode: TrainingMode.minus,
          key: 'remediation:partialOperand:minus:$a:$b',
          prompt: '$a − $b = ?',
          answer: a - b,
          max: limit,
          hint:
              'Zerlege $b in ${chunks.join(' + ')}. Ziehe jeden Stellenwertblock nacheinander ab und lass keinen Teil aus.',
        );
      }

      final a = _between(1, max(1, limit - b));
      return _numeric(
        stage: stage,
        mode: TrainingMode.practice,
        key: 'remediation:partialOperand:plus:$a:$b',
        prompt: '$a + $b = ?',
        answer: a + b,
        max: limit,
        hint:
            'Zerlege $b in ${chunks.join(' + ')}. Addiere jeden Stellenwertblock nacheinander und lass keinen Teil aus.',
      );
    }

    final limit = min(range.maxValue, 100);
    if (limit < 20) {
      return _numberBond(stage, range);
    }
    final subtraction = preferredMode == TrainingMode.minus ||
        (preferredMode != TrainingMode.practice && _random.nextBool());
    final tens = _between(1, max(1, limit ~/ 10 - 1)) * 10;
    final ones = _between(1, 9);
    final b = tens + ones;

    if (subtraction) {
      final a = _between(b, limit);
      return _numeric(
        stage: stage,
        mode: TrainingMode.minus,
        key: 'remediation:partialOperand:-:$a:$b',
        prompt: '$a − $b = ?',
        answer: a - b,
        max: limit,
        hint:
            'Zerlege $b in $tens und $ones. Ziehe beide Teile nacheinander ab.',
      );
    }

    final maxA = max(1, limit - b);
    final a = _between(1, maxA);
    return _numeric(
      stage: stage,
      mode: TrainingMode.practice,
      key: 'remediation:partialOperand:+:$a:$b',
      prompt: '$a + $b = ?',
      answer: a + b,
      max: limit,
      hint:
          'Zerlege $b in $tens und $ones. Addiere beide Teile nacheinander.',
    );
  }

  RemediationTask _numberBond(
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final target = range.maxValue <= 10 ? 10 : 20;
    final a = _between(0, target);
    return _numeric(
      stage: stage,
      mode: TrainingMode.numberFriends,
      key: 'remediation:numberBond:plus:$a:${target - a}',
      prompt: '$a + ? = $target',
      answer: target - a,
      max: target,
      hint: 'Stelle dir $target als Ganzes vor. Welcher Teil fehlt noch?',
    );
  }

  RemediationTask _countingStep(
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(10, min(range.maxValue, 1000));
    final value = _between(2, limit - 2);
    final forward = _random.nextBool();
    return _numeric(
      stage: stage,
      mode: TrainingMode.neighbors,
      key: 'remediation:countingStep:neighbor:$value:${forward ? 'after' : 'before'}',
      prompt: forward
          ? 'Welche Zahl kommt direkt nach $value?'
          : 'Welche Zahl kommt direkt vor $value?',
      answer: forward ? value + 1 : value - 1,
      max: limit,
      hint: forward
          ? 'Gehe genau einen Schritt weiter.'
          : 'Gehe genau einen Schritt zurück.',
    );
  }

  RemediationTask _operationChoice(
    RemediationStage stage,
    NumberRangeLevel range,
    GradeLevel grade,
  ) {
    final limit = min(range.maxValue, 100);
    final a = _between(5, max(5, limit ~/ 2));
    final b = _between(1, min(a - 1, 9));
    final plus = _random.nextBool();
    final choices = grade == GradeLevel.first
        ? const ['Plus (+)', 'Minus (−)']
        : const ['Plus (+)', 'Minus (−)', 'Mal (×)', 'Geteilt (÷)'];
    return RemediationTask(
      stage: stage,
      mode: TrainingMode.wordProblems,
      taskKey: 'remediation:operationChoice:story:operation:${plus ? '+' : '-'}:$a:$b',
      prompt: plus
          ? 'Eine Menge von $a wird um $b größer. Welche Rechenart passt?'
          : 'Von $a werden $b weggenommen. Welche Rechenart passt?',
      answer: plus ? 0 : 1,
      maxAnswerValue: choices.length - 1,
      choices: choices,
      hint:
          'Achte zuerst auf die Handlung: größer/dazukommen oder kleiner/wegnehmen.',
    );
  }

  RemediationTask _placeValue(
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, range.maxValue);
    final number = _between(limit >= 100 ? 100 : 10, limit);
    final places = [1, 10, 100, 1000, 10000, 100000]
        .where((value) => value <= limit)
        .toList();
    final place = places[_random.nextInt(places.length)];
    final digit = (number ~/ place) % 10;
    final label = switch (place) {
      1 => 'Einerstelle',
      10 => 'Zehnerstelle',
      100 => 'Hunderterstelle',
      1000 => 'Tausenderstelle',
      10000 => 'Zehntausenderstelle',
      _ => 'Hunderttausenderstelle',
    };
    return _numeric(
      stage: stage,
      mode: TrainingMode.placeValue,
      key: 'remediation:placeValue:place-digit:$number:$place',
      prompt: 'Welche Ziffer steht bei $number an der $label?',
      answer: digit,
      max: 9,
      hint:
          'Ordne die Zahl von rechts nach links in Einer, Zehner, Hunderter usw.',
    );
  }

  RemediationTask _multiplication(
    RemediationStage stage,
    MultiplicationStrategy strategy,
    ErrorPattern pattern,
  ) {
    final a = _between(2, 10);
    final b = _between(2, 10);
    final answer = a * b;
    final hint = switch (strategy) {
      MultiplicationStrategy.groups =>
        '$a Gruppen mit je $b ergeben zusammen $answer.',
      MultiplicationStrategy.decompose =>
        'Zerlege einen Faktor in zwei leichte Teile und addiere die Teilprodukte.',
      MultiplicationStrategy.neighborFacts =>
        'Nutze eine bekannte ×5- oder ×10-Aufgabe und gehe zur Nachbaraufgabe.',
    };
    return _numeric(
      stage: stage,
      mode: TrainingMode.multiply,
      key: 'remediation:${pattern.name}:x:$a:$b',
      prompt: '$a × $b = ?',
      answer: answer,
      max: 100,
      hint: '${strategy.label}: $hint',
    );
  }

  RemediationTask _division(
    RemediationStage stage,
    ErrorPattern pattern,
  ) {
    final divisor = _between(2, 10);
    final quotient = _between(2, 10);
    final dividend = divisor * quotient;
    return _numeric(
      stage: stage,
      mode: TrainingMode.divide,
      key: 'remediation:${pattern.name}:divide:$dividend:$divisor',
      prompt: '$dividend ÷ $divisor = ?',
      answer: quotient,
      max: 10,
      hint: 'Nutze die Umkehraufgabe: $divisor × ? = $dividend.',
    );
  }

  RemediationTask _inverse(
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = min(range.maxValue, 100);
    final answer = _between(1, max(1, limit ~/ 2));
    final add = _between(1, max(1, limit - answer));
    return _numeric(
      stage: stage,
      mode: TrainingMode.missingNumber,
      key: 'remediation:inverseOperation:gap:+:$answer:$add:a',
      prompt: '? + $add = ${answer + add}',
      answer: answer,
      max: limit,
      hint:
          'Markiere die gesuchte Zahl und nutze die passende Umkehraufgabe.',
    );
  }

  RemediationTask _wordProblem(
    RemediationStage stage,
    GradeLevel grade,
    NumberRangeLevel range,
  ) {
    final limit = min(range.maxValue, grade.index < 2 ? 100 : 1000);
    if (stage == RemediationStage.transfer &&
        grade.index >= GradeLevel.third.index) {
      final exercise = _structured.generate(
        mode: TrainingMode.wordProblems,
        maxValue: limit,
        gradeLevel: grade,
        transferEmphasis: true,
      );
      return RemediationTask(
        stage: stage,
        mode: TrainingMode.wordProblems,
        taskKey: 'remediation:wordProblem:${exercise.key}',
        prompt: exercise.prompt,
        answer: exercise.answer,
        maxAnswerValue: exercise.maxAnswerValue ?? limit,
        choices: exercise.choices,
        answerSuffix: exercise.answerSuffix,
        hint: '${ErrorPattern.wordProblem.firstResponseHint} ${exercise.hint}',
      );
    }
    final a = _between(5, max(5, min(200, limit ~/ 2)));
    final b = _between(2, max(2, min(a - 1, 50)));
    final minus = _random.nextBool();
    return _numeric(
      stage: stage,
      mode: TrainingMode.wordProblems,
      key: 'remediation:wordProblem:story:${minus ? '-' : '+'}:$a:$b',
      prompt: minus
          ? 'In einer Kiste liegen $a Bausteine. $b werden herausgenommen. Wie viele bleiben?'
          : 'In einer Kiste liegen $a Bausteine. $b kommen dazu. Wie viele sind es jetzt?',
      answer: minus ? a - b : a + b,
      max: limit,
      hint:
          'Sage zuerst: Wird die Menge größer oder kleiner? Wähle erst danach die Rechenart.',
    );
  }

  RemediationTask _targetedWordProblem(
    RemediationStage stage,
    GradeLevel grade,
    NumberRangeLevel range,
    ErrorPattern pattern,
    MicroCompetencyId competency,
  ) {
    final exerciseMaxValue =
        competency == MicroCompetencyId.representationTranslation
            ? range.maxValue
            : min(range.maxValue, 100);
    final exercise = _structured.generate(
      mode: TrainingMode.wordProblems,
      maxValue: exerciseMaxValue,
      gradeLevel: grade,
      targetCompetency: competency,
      transferEmphasis: stage == RemediationStage.transfer,
    );
    return RemediationTask(
      stage: stage,
      mode: TrainingMode.wordProblems,
      taskKey: 'remediation:${pattern.name}:${exercise.key}',
      prompt: exercise.prompt,
      answer: exercise.answer,
      maxAnswerValue:
          exercise.maxAnswerValue ?? exerciseMaxValue,
      choices: exercise.choices,
      answerSuffix: exercise.answerSuffix,
      hint: '${pattern.firstResponseHint} ${exercise.hint}',
      targetCompetency: competency,
    );
  }

  RemediationTask _unitConversion(
    RemediationStage stage,
    GradeLevel grade,
  ) {
    final kind = _random.nextInt(grade.index >= 2 ? 4 : 2);
    if (kind == 0) {
      final value = _between(1, 9);
      return _numeric(
        stage: stage,
        mode: TrainingMode.measures,
        key: 'remediation:unitConversion:measure:convert:m-cm:$value',
        prompt: '$value m sind wie viele cm?',
        answer: value * 100,
        max: 900,
        suffix: 'cm',
        hint: '1 m = 100 cm. Multipliziere mit 100.',
      );
    }
    if (kind == 1) {
      final value = _between(1, 9);
      return _numeric(
        stage: stage,
        mode: TrainingMode.measures,
        key: 'remediation:unitConversion:measure:convert:cm-mm:$value',
        prompt: '$value cm sind wie viele mm?',
        answer: value * 10,
        max: 90,
        suffix: 'mm',
        hint: '1 cm = 10 mm.',
      );
    }
    if (kind == 2) {
      final value = _between(1, 8);
      return _numeric(
        stage: stage,
        mode: TrainingMode.advancedMeasures,
        key: 'remediation:unitConversion:mass:kg:$value',
        prompt: '$value kg sind wie viele g?',
        answer: value * 1000,
        max: 8000,
        suffix: 'g',
        hint: '1 kg = 1000 g.',
      );
    }
    final value = _between(1, 8);
    return _numeric(
      stage: stage,
      mode: TrainingMode.advancedMeasures,
      key: 'remediation:unitConversion:volume:l:$value',
      prompt: '$value l sind wie viele ml?',
      answer: value * 1000,
      max: 8000,
      suffix: 'ml',
      hint: '1 l = 1000 ml.',
    );
  }

  RemediationTask _rounding(
    RemediationStage stage,
    NumberRangeLevel range,
  ) {
    final limit = max(20, range.maxValue);
    final place = limit >= 1000 && _random.nextBool() ? 100 : 10;
    final number = _between(place, limit);
    final answer = ((number + place ~/ 2) ~/ place) * place;
    return _numeric(
      stage: stage,
      mode: TrainingMode.rounding,
      key: 'remediation:roundingPlace:round:$number:$place',
      prompt:
          'Runde $number auf den nächsten ${place == 10 ? 'Zehner' : 'Hunderter'}.',
      answer: answer,
      max: max(limit, answer),
      hint:
          'Markiere die Rundungsstelle. Die Ziffer direkt rechts entscheidet: 0–4 ab, 5–9 auf.',
    );
  }

  RemediationTask _writtenRegrouping(
    RemediationStage stage,
    NumberRangeLevel range,
    WrittenSubtractionStrategy strategy,
  ) {
    final limit = max(20, range.maxValue);
    if (limit < 100) {
      final ones = _between(0, 4);
      final a = _between(10 + ones, limit);
      final bOnes = _between(ones + 1, min(9, a - 1));
      return _numeric(
        stage: stage,
        mode: TrainingMode.writtenAddSub,
        key: 'remediation:writtenRegrouping:written:-:$a:$bOnes',
        prompt: 'Rechne schriftlich:\n$a\n− $bOnes',
        answer: a - bOnes,
        max: limit,
        hint: '${strategy.label}: ${strategy.description}',
      );
    }
    final hundreds = _between(2, max(2, min(9, limit ~/ 100)));
    final ones = _between(0, 4);
    final a = min(limit, hundreds * 100 + _between(0, 4) * 10 + ones);
    final bOnes = _between(ones + 1, 9);
    final b = min(
      a,
      _between(0, min(9, max(0, (a - bOnes) ~/ 10))) * 10 + bOnes,
    );
    return _numeric(
      stage: stage,
      mode: TrainingMode.writtenAddSub,
      key: 'remediation:writtenRegrouping:written:-:$a:$b',
      prompt: 'Rechne schriftlich:\n$a\n− $b',
      answer: a - b,
      max: limit,
      hint: '${strategy.label}: ${strategy.description}',
    );
  }

  RemediationTask _fraction(RemediationStage stage) {
    final denominator = _random.nextBool() ? 2 : 4;
    final part = _between(2, 20);
    final whole = part * denominator;
    return _numeric(
      stage: stage,
      mode: TrainingMode.fractions,
      key: 'remediation:fractionPart:fraction:parts:1:$denominator:$whole',
      prompt: 'Wie viel ist 1/$denominator von $whole?',
      answer: part,
      max: whole,
      hint:
          'Teile die ganze Menge zuerst in $denominator gleich große Teile.',
    );
  }

  RemediationTask _timeDuration(RemediationStage stage) {
    final start = _between(8, 15);
    final duration = [30, 45, 60, 90][_random.nextInt(4)];
    final endMinutes = start * 60 + duration;
    final endHour = endMinutes ~/ 60;
    final endMinute = endMinutes % 60;
    return _numeric(
      stage: stage,
      mode: TrainingMode.timeDurations,
      key: 'remediation:timeDuration:duration:$start:$duration',
      prompt:
          'Beginn: $start:00 Uhr\nEnde: $endHour:${endMinute.toString().padLeft(2, '0')} Uhr\nWie viele Minuten dauert es?',
      answer: duration,
      max: 120,
      suffix: 'min',
      hint:
          'Markiere Start und Ende auf einer Zeitlinie und rechne die Strecke in Etappen.',
    );
  }

  RemediationTask _perimeterArea(RemediationStage stage) {
    final width = _between(2, 12);
    final height = _between(2, 12);
    final area = _random.nextBool();
    return _numeric(
      stage: stage,
      mode: TrainingMode.perimeterArea,
      key: 'remediation:perimeterArea:rect:${area ? 'area' : 'perimeter'}:rectangle:$width:$height',
      prompt: area
          ? 'Rechteck: $width cm lang und $height cm breit. Wie groß ist die Fläche?'
          : 'Rechteck: $width cm lang und $height cm breit. Wie groß ist der Umfang?',
      answer: area ? width * height : 2 * (width + height),
      max: 500,
      suffix: area ? 'cm²' : 'cm',
      hint: area
          ? 'Fläche ist das Innere: Länge × Breite.'
          : 'Umfang ist der Rand: alle vier Seiten addieren.',
    );
  }

  RemediationTask _targetedStructuredRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required TrainingMode mode,
    required MicroCompetencyId competency,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    final exercise = _structured.generate(
      mode: mode,
      maxValue: range.maxValue,
      gradeLevel: grade,
      targetCompetency: competency,
      transferEmphasis: stage == RemediationStage.transfer,
    );
    return RemediationTask(
      stage: stage,
      mode: mode,
      taskKey: 'remediation:${pattern.name}:${exercise.key}',
      prompt: exercise.prompt,
      answer: exercise.answer,
      maxAnswerValue: exercise.maxAnswerValue ?? range.maxValue,
      choices: exercise.choices,
      answerSuffix: exercise.answerSuffix,
      wallValues: exercise.wallValues,
      hiddenWallIndex: exercise.hiddenWallIndex,
      clockHour: exercise.clockHour,
      clockMinute: exercise.clockMinute,
      hint: '${pattern.firstResponseHint} ${exercise.hint}',
      targetCompetency: competency,
    );
  }

  RemediationTask _targetedCurriculumRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required TrainingMode mode,
    required MicroCompetencyId competency,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    final exercise = _curriculum.generate(
      mode: mode,
      gradeLevel: grade,
      maxValue: range.maxValue,
      targetCompetency: competency,
    );
    return RemediationTask(
      stage: stage,
      mode: mode,
      taskKey: 'remediation:${pattern.name}:${exercise.key}',
      prompt: exercise.prompt,
      answer: exercise.answer,
      maxAnswerValue: exercise.maxAnswerValue ?? range.maxValue,
      choices: exercise.choices,
      answerSuffix: exercise.answerSuffix,
      cubeNetGiven: CubeNetGiven.fromTaskKey(exercise.key,labels:exercise.cubeNetLabels),
      hint: '${pattern.firstResponseHint} ${exercise.hint}',
      targetCompetency: competency,
    );
  }

  RemediationTask _geometryRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required TrainingMode preferredMode,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    if (preferredMode == TrainingMode.geometry) {
      return _targetedStructuredRemediation(
        stage: stage,
        pattern: pattern,
        mode: TrainingMode.geometry,
        competency: MicroCompetencyId.shapeProperties,
        grade: grade,
        range: range,
      );
    }
    const targets = <MicroCompetencyId>[
      MicroCompetencyId.lineRelations,
      MicroCompetencyId.rightAngle,
      MicroCompetencyId.figureClassification,
      MicroCompetencyId.circleParts,
    ];
    return _targetedCurriculumRemediation(
      stage: stage,
      pattern: pattern,
      mode: TrainingMode.geometryRelations,
      competency: targets[_random.nextInt(targets.length)],
      grade: grade,
      range: range,
    );
  }

  RemediationTask _writtenProcedureRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required TrainingMode preferredMode,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    final mode = switch (preferredMode) {
      TrainingMode.writtenMultiply => TrainingMode.writtenMultiply,
      TrainingMode.writtenDivide => TrainingMode.writtenDivide,
      _ => TrainingMode.writtenAddSub,
    };
    final competency = switch (mode) {
      TrainingMode.writtenMultiply => MicroCompetencyId.writtenMultiplyProcedure,
      TrainingMode.writtenDivide => MicroCompetencyId.writtenDivideProcedure,
      _ => MicroCompetencyId.writtenAlignment,
    };
    return _targetedCurriculumRemediation(
      stage: stage,
      pattern: pattern,
      mode: mode,
      competency: competency,
      grade: grade,
      range: range,
    );
  }

  RemediationTask _arithmeticLawRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    final competency = _random.nextBool()
        ? MicroCompetencyId.arithmeticLaw
        : MicroCompetencyId.reasoningJustification;
    return _targetedCurriculumRemediation(
      stage: stage,
      pattern: pattern,
      mode: TrainingMode.arithmeticLaws,
      competency: competency,
      grade: grade,
      range: range,
    );
  }

  RemediationTask _dataRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    const targets = <MicroCompetencyId>[
      MicroCompetencyId.dataReading,
      MicroCompetencyId.tallyTableReading,
      MicroCompetencyId.dataRepresentationChoice,
    ];
    return _targetedCurriculumRemediation(
      stage: stage,
      pattern: pattern,
      mode: TrainingMode.dataCharts,
      competency: targets[_random.nextInt(targets.length)],
      grade: grade,
      range: range,
    );
  }

  RemediationTask _probabilityRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    final competency = grade.index >= GradeLevel.fourth.index && _random.nextBool()
        ? MicroCompetencyId.probabilityExperiment
        : MicroCompetencyId.probabilityReasoning;
    return _targetedCurriculumRemediation(
      stage: stage,
      pattern: pattern,
      mode: TrainingMode.probability,
      competency: competency,
      grade: grade,
      range: range,
    );
  }

  RemediationTask _spatialRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    final competency = _random.nextBool()
        ? MicroCompetencyId.geometryBodies
        : MicroCompetencyId.cubeNetFoldability;
    return _targetedCurriculumRemediation(
      stage: stage,
      pattern: pattern,
      mode: TrainingMode.geometryBodies,
      competency: competency,
      grade: grade,
      range: range,
    );
  }

  RemediationTask _planRemediation({
    required RemediationStage stage,
    required ErrorPattern pattern,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    final competency = grade.index >= GradeLevel.fourth.index && _random.nextBool()
        ? MicroCompetencyId.scale
        : MicroCompetencyId.planDirections;
    return _targetedCurriculumRemediation(
      stage: stage,
      pattern: pattern,
      mode: TrainingMode.plansAndOrientation,
      competency: competency,
      grade: grade,
      range: range,
    );
  }

  RemediationTask _fallback({
    required ErrorPattern pattern,
    required RemediationStage stage,
    required TrainingMode preferredMode,
    required GradeLevel grade,
    required NumberRangeLevel range,
  }) {
    if (preferredMode.isStructured) {
      final exercise = _structured.generate(
        mode: preferredMode,
        maxValue: min(range.maxValue, 100),
        gradeLevel: grade,
        transferEmphasis: stage == RemediationStage.transfer,
      );
      return RemediationTask(
        stage: stage,
        mode: preferredMode,
        taskKey: 'remediation:${pattern.name}:${exercise.key}',
        prompt: exercise.prompt,
        answer: exercise.answer,
        maxAnswerValue:
            exercise.maxAnswerValue ?? min(range.maxValue, 100),
        choices: exercise.choices,
        answerSuffix: exercise.answerSuffix,
        wallValues: exercise.wallValues,
        hiddenWallIndex: exercise.hiddenWallIndex,
        clockHour: exercise.clockHour,
        clockMinute: exercise.clockMinute,
        hint: '${pattern.action} ${exercise.hint}',
      );
    }
    if (preferredMode.isUpperPrimary) {
      final exercise = _curriculum.generate(
        mode: preferredMode,
        gradeLevel: grade,
        maxValue: range.maxValue,
      );
      return RemediationTask(
        stage: stage,
        mode: preferredMode,
        taskKey: 'remediation:${pattern.name}:${exercise.key}',
        prompt: exercise.prompt,
        answer: exercise.answer,
        maxAnswerValue: exercise.maxAnswerValue ?? range.maxValue,
        choices: exercise.choices,
        answerSuffix: exercise.answerSuffix,
      cubeNetGiven: CubeNetGiven.fromTaskKey(exercise.key,labels:exercise.cubeNetLabels),
        hint: '${pattern.action} ${exercise.hint}',
      );
    }
    final a = _between(2, 10);
    final b = _between(1, a);
    return _numeric(
      stage: stage,
      mode: preferredMode,
      key: 'remediation:${pattern.name}:basic:$a:$b',
      prompt: '$a + $b = ?',
      answer: a + b,
      max: 20,
      hint: pattern.action,
    );
  }

  RemediationTask _numeric({
    required RemediationStage stage,
    required TrainingMode mode,
    required String key,
    required String prompt,
    required int answer,
    required int max,
    required String hint,
    String? suffix,
  }) =>
      RemediationTask(
        stage: stage,
        mode: mode,
        taskKey: key,
        prompt: prompt,
        answer: answer,
        maxAnswerValue: max,
        hint: hint,
        answerSuffix: suffix,
      );

  int _between(int low, int high) =>
      high <= low ? low : low + _random.nextInt(high - low + 1);
}
