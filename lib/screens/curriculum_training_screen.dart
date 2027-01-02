import '../models/story_interpret_given.dart';
import '../widgets/workbook_story_interpret.dart';
import '../models/story_equation_given.dart';
import '../models/story_operation_given.dart';
import '../models/story_calculation_given.dart';
import '../widgets/workbook_story_equation.dart';
import '../widgets/workbook_story_operation.dart';
import '../widgets/workbook_story_calculation.dart';
import '../widgets/workbook_story_multi.dart';
import '../models/story_multi_given.dart';
import '../widgets/workbook_story_facts.dart';
import '../models/story_irrelevant_given.dart';
import '../models/story_reverse_given.dart';
import '../widgets/workbook_story_reverse.dart';
import '../models/story_difference_given.dart';
import '../widgets/workbook_story_difference.dart';
import '../models/length_conversion_given.dart';
import '../models/multiplicative_parts_given.dart';
import '../models/direct_regroup_given.dart';
import '../widgets/workbook_multiplicative_path.dart';
import '../models/strategy_anchor_given.dart';
import '../widgets/workbook_strategy_jump.dart';
import '../models/body_property_given.dart';
import '../widgets/workbook_body_property.dart';
import '../models/mental_chunks_given.dart';
import '../models/ten_bridge_given.dart';
import '../models/direct_hundred_given.dart';
import '../models/basic_groups_given.dart';
import '../widgets/workbook_basic_groups.dart';
import '../widgets/workbook_direct_hundred.dart';
import '../widgets/workbook_ten_bridge.dart';
import '../widgets/workbook_mental_path.dart';
import '../models/estimation_given.dart';
import '../widgets/workbook_estimation_sheet.dart';
import '../models/rounding_given.dart';
import '../widgets/workbook_rounding_line.dart';
import '../models/experiment_comparison_given.dart';
import '../widgets/workbook_experiment_tally.dart';
import '../models/volume_cuboid_given.dart';
import '../widgets/workbook_volume_cuboid.dart';
import '../models/dice_event_given.dart';
import '../widgets/workbook_dice_outcomes.dart';
import '../widgets/workbook_length_conversion.dart';
import '../models/probability_bag_given.dart';
import '../widgets/workbook_probability_bag.dart';
import '../models/relative_frequency_given.dart';
import '../widgets/workbook_frequency.dart';
import '../models/measure_fraction_given.dart';
import '../widgets/workbook_measure_fraction.dart';
import '../models/geometry_candidate.dart';
import '../widgets/workbook_geometry.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/cube_net.dart';
import '../widgets/workbook_cube_net.dart';
import '../models/curriculum_exercise.dart';
import '../models/active_response_timer.dart';
import '../models/adaptive_segment.dart';
import '../models/arithmetic_strategy.dart';
import '../models/error_diagnosis.dart';
import '../models/guided_method.dart';
import '../models/help_preferences.dart';
import '../models/math_fact.dart';
import '../models/micro_competency.dart';
import '../models/training.dart';
import '../models/training_session_progress.dart';
import '../models/touch_interaction.dart';
import '../services/app_controller.dart';
import '../widgets/geometry_relation_visual.dart';
import '../widgets/guided_method_panel.dart';
import '../widgets/independent_step_card.dart';
import '../widgets/number_answer_pad.dart';
import '../widgets/round_completion_dialog.dart';
import '../widgets/touch_answer_interaction.dart';
import '../widgets/workbook_task_panel.dart';
import '../widgets/workbook_text_layout.dart';
import '../widgets/workbook_written_procedure.dart';
import '../widgets/workbook_rectangle.dart';
import '../widgets/workbook_bar_chart.dart';
import '../widgets/workbook_fraction_strip.dart';
import '../widgets/workbook_task_prompt.dart';

class CurriculumTrainingScreen extends StatefulWidget {
  const CurriculumTrainingScreen({
    super.key,
    required this.controller,
    required this.mode,
    this.targetTasks = 10,
    this.targetCompetency,
    this.reviewEmphasis = false,
    this.transferEmphasis = false,
    this.fluencyEmphasis = false,
    this.scaffoldFading = false,
    this.adaptiveLength = false,
    this.announceCompletion = true,
    this.timeLimit,
    this.numberRangeOverride,
    this.arithmeticMode,
    this.exerciseGenerator,
  });

  final AppController controller;
  final TrainingMode mode;
  final int targetTasks;
  final MicroCompetencyId? targetCompetency;
  final bool reviewEmphasis;
  final bool transferEmphasis;
  final bool fluencyEmphasis;
  final bool scaffoldFading;
  final bool adaptiveLength;
  final bool announceCompletion;
  final Duration? timeLimit;
  final NumberRangeLevel? numberRangeOverride;
  final TrainingMode? arithmeticMode;
  final CurriculumExerciseGenerator? exerciseGenerator;

  @override
  State<CurriculumTrainingScreen> createState() =>
      _CurriculumTrainingScreenState();
}

class _CurriculumTrainingScreenState extends State<CurriculumTrainingScreen>
    with WidgetsBindingObserver {
  HelpPreferences get _helpPreferences => widget.controller.helpPreferences;
  HelpLevel? get _manualHelpLevel => _helpPreferences.manualStartLevel;
  bool get _helpAvailable => _helpPreferences.enabled;
  bool get _manualHelpAvailable =>
      _helpAvailable &&
      widget.mode != TrainingMode.speed &&
      widget.mode != TrainingMode.tempo;
  NumberRangeLevel get _sessionNumberRange =>
      widget.numberRangeOverride ?? widget.controller.effectiveNumberRange;
  TrainingMode get _generationMode => widget.arithmeticMode ?? widget.mode;
  TouchInteractionPlan? get _touchInteraction {
    final targetedFamily = widget.targetCompetency == null
        ? null
        : MicroCompetencyCatalog.arithmeticFamilyForCompetency(
            widget.targetCompetency!,
          );
    return TouchInteractionPlan.forTask(
      mode: _generationMode,
      taskKey: current.key,
      answer: current.answer,
      maxValue: StoryMultiGiven.inputMax(current.key,current.maxAnswerValue)??(VolumeCuboidGiven.fromTaskKey(current.key)!=null?VolumeCuboidGiven.publicMax:null)??UnitConversionGiven.fromTaskKey(current.key)?.publicMax??current.maxAnswerValue ?? _sessionNumberRange.maxValue,
      choices: current.choices,
      answerSuffix: current.answerSuffix,
      targetCompetency: widget.targetCompetency,
      skipFirstArithmeticStep: targetedFamily != null && checkpointIndex > 0,
      cubeNetGiven:CubeNetGiven.fromTaskKey(current.key,labels:current.cubeNetLabels),
    );
  }

  MicroEvidenceSource get _evidenceSource => widget.transferEmphasis
      ? MicroEvidenceSource.transfer
      : widget.reviewEmphasis
          ? MicroEvidenceSource.review
          : MicroEvidenceSource.practice;

  late final CurriculumExerciseGenerator generator;
  late CurriculumExercise current;
  late DateTime startedAt;
  late ActiveResponseTimer responseTimer;
  int completed = 0;
  int correctFirstTry = 0;
  int incorrectAttempts = 0;
  int wrongOnCurrent = 0;
  bool locked = false;
  bool finishing = false;
  bool segmentUsedHelp = false;
  bool taskFirstAttemptRecorded = false;
  bool resumedFromDraft = false;
  bool resumeResolvedTask = false;
  bool showHint = false;
  bool useTouchInput = true;
  int helpLevel = 0;
  String? activeMethodKey;
  String feedback = '';
  ErrorPattern? currentErrorPattern;
  final List<int> responseTimes = [];
  int taskIndex = 0;
  int checkpointIndex = 0;
  final Set<int> checkpointAttempted = <int>{};
  final Map<int, int> checkpointWrongAttempts = <int, int>{};
  bool checkpointLocked = false;
  bool hadCheckpointError = false;
  Future<void>? taskRememberFuture;
  String checkpointFeedback = '';
  Timer? timer;
  Duration elapsed = Duration.zero;
  Duration activeElapsedBase = Duration.zero;
  late DateTime activeClockStartedAt;
  bool activeClockRunning = true;
  int plusTotal = 0;
  int plusCorrect = 0;
  int minusTotal = 0;
  int minusCorrect = 0;
  int multiplyTotal = 0;
  int multiplyCorrect = 0;
  int divideTotal = 0;
  int divideCorrect = 0;

  bool get _adaptiveTargetStable {
    final id = widget.targetCompetency;
    if (id == null) return false;
    final progress = widget.controller.microCompetencyProgress(id);
    final confidence = widget.controller.microEvidenceConfidence(id);
    return (progress.state == MicroCompetencyState.secure ||
            progress.state == MicroCompetencyState.mastered) &&
        confidence.level == MicroEvidenceConfidenceLevel.current;
  }

  AdaptiveSegmentDecision _adaptiveSegmentDecision() =>
      AdaptiveSegmentPolicy.evaluate(
        enabled: widget.adaptiveLength,
        mode: widget.mode,
        plannedTasks: widget.targetTasks,
        completed: completed,
        correctFirstTry: correctFirstTry,
        incorrectAttempts: incorrectAttempts,
        usedHelp: segmentUsedHelp,
        targetStable: _adaptiveTargetStable,
        reviewEmphasis: widget.reviewEmphasis,
        transferEmphasis: widget.transferEmphasis,
        fluencyEmphasis: widget.fluencyEmphasis,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    generator = widget.exerciseGenerator ?? CurriculumExerciseGenerator();
    final saved = widget.exerciseGenerator == null
        ? widget.controller.resumableCoreTrainingSession(
      kind: CoreTrainingKind.curriculum,
      mode: widget.mode,
      targetTasks: widget.targetTasks,
      targetCompetency: widget.targetCompetency,
      reviewEmphasis: widget.reviewEmphasis,
      transferEmphasis: widget.transferEmphasis,
      fluencyEmphasis: widget.fluencyEmphasis,
      scaffoldFading: widget.scaffoldFading,
      adaptiveLength: widget.adaptiveLength,
            timeLimit: widget.timeLimit,
            numberRangeOverride: widget.numberRangeOverride,
            arithmeticMode: widget.arithmeticMode,
          )
        : null;
    final now = DateTime.now();
    activeClockStartedAt = now;
    if (saved != null) {
      startedAt = saved.startedAt;
      activeElapsedBase = Duration(milliseconds: saved.elapsedActiveMs);
      elapsed = activeElapsedBase;
      current = decodeCurriculumExercise(saved.currentTask);
      completed = saved.completed;
      correctFirstTry = saved.correctFirstTry;
      incorrectAttempts = saved.incorrectAttempts;
      wrongOnCurrent = saved.wrongOnCurrent;
      segmentUsedHelp = saved.segmentUsedHelp;
      showHint = saved.assistanceVisible;
      useTouchInput = saved.useTouchInput;
      helpLevel = saved.helpLevel;
      activeMethodKey = saved.activeMethodKey;
      currentErrorPattern = saved.currentErrorPattern;
      checkpointIndex = saved.checkpointIndex;
      checkpointAttempted.addAll(saved.checkpointAttempted);
      checkpointWrongAttempts.addAll(saved.checkpointWrongAttempts);
      hadCheckpointError = saved.hadCheckpointError;
      taskFirstAttemptRecorded = saved.taskFirstAttemptRecorded;
      responseTimes.addAll(saved.responseTimes);
      plusTotal = saved.plusTotal;
      plusCorrect = saved.plusCorrect;
      minusTotal = saved.minusTotal;
      minusCorrect = saved.minusCorrect;
      multiplyTotal = saved.multiplyTotal;
      multiplyCorrect = saved.multiplyCorrect;
      divideTotal = saved.divideTotal;
      divideCorrect = saved.divideCorrect;
      responseTimer = ActiveResponseTimer(startedAt: now);
      resumedFromDraft = true;
      resumeResolvedTask = saved.taskResolved;
      locked = resumeResolvedTask;
    } else {
      startedAt = now;
      current = _next();
      _prepareHelpForCurrent();
      responseTimer = ActiveResponseTimer(startedAt: now);
      unawaited(_persistSession());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (resumeResolvedTask) {
        unawaited(_continueResolvedSession());
      } else {
        unawaited(widget.controller.speak(BodyPropertyGiven.openPrompt(current.key,EstimationGiven.openPrompt(current.key,StrategyAnchorGiven.openPrompt(current.key,current.prompt)))));
      }
    });
    if (widget.timeLimit != null) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !activeClockRunning) return;
        setState(() => elapsed = _activeElapsed());
        if (elapsed >= widget.timeLimit!) {
          unawaited(_finish());
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final now = DateTime.now();
      responseTimer.resume(at: now);
      if (!activeClockRunning) {
        activeClockStartedAt = now;
        activeClockRunning = true;
      }
      return;
    }
    responseTimer.pause();
    if (activeClockRunning) {
      activeElapsedBase = _activeElapsed();
      elapsed = activeElapsedBase;
      activeClockRunning = false;
    }
    unawaited(_persistSession());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    super.dispose();
  }

  Duration _activeElapsed() => activeElapsedBase +
      (activeClockRunning
          ? DateTime.now().difference(activeClockStartedAt)
          : Duration.zero);

  CoreTrainingSessionProgress _sessionSnapshot({
    bool? taskResolvedOverride,
  }) =>
      CoreTrainingSessionProgress(
        kind: CoreTrainingKind.curriculum,
        mode: widget.mode,
        targetTasks: widget.targetTasks,
        targetCompetency: widget.targetCompetency,
        reviewEmphasis: widget.reviewEmphasis,
        transferEmphasis: widget.transferEmphasis,
        fluencyEmphasis: widget.fluencyEmphasis,
        scaffoldFading: widget.scaffoldFading,
        adaptiveLength: widget.adaptiveLength,
        gradeLevel: widget.controller.effectiveGradeLevel,
        numberRange: _sessionNumberRange,
        teacherAssignmentActive: widget.controller.hasTeacherAssignment,
        arithmeticMode: widget.arithmeticMode,
        timeLimitMs: widget.timeLimit?.inMilliseconds,
        startedAt: startedAt,
        updatedAt: DateTime.now(),
        currentTask: encodeCurriculumExercise(current),
        elapsedActiveMs: _activeElapsed().inMilliseconds,
        completed: completed,
        incorrectAttempts: incorrectAttempts,
        correctFirstTry: correctFirstTry,
        wrongOnCurrent: wrongOnCurrent,
        segmentUsedHelp: segmentUsedHelp,
        assistanceVisible: showHint,
        useTouchInput: useTouchInput,
        helpLevel: helpLevel,
        activeMethodKey: activeMethodKey,
        currentErrorPattern: currentErrorPattern,
        checkpointIndex: checkpointIndex,
        checkpointAttempted: checkpointAttempted.toList()..sort(),
        checkpointWrongAttempts:
            Map<int, int>.from(checkpointWrongAttempts),
        hadCheckpointError: hadCheckpointError,
        taskFirstAttemptRecorded: taskFirstAttemptRecorded,
        responseTimes: List<int>.from(responseTimes),
        plusTotal: plusTotal,
        plusCorrect: plusCorrect,
        minusTotal: minusTotal,
        minusCorrect: minusCorrect,
        multiplyTotal: multiplyTotal,
        multiplyCorrect: multiplyCorrect,
        divideTotal: divideTotal,
        divideCorrect: divideCorrect,
        taskResolved: taskResolvedOverride ?? false,
      );

  Future<void> _persistSession({bool? taskResolvedOverride}) {
    if (widget.exerciseGenerator != null) return Future<void>.value();
    return widget.controller.saveCoreTrainingSession(
      _sessionSnapshot(taskResolvedOverride: taskResolvedOverride),
    );
  }

  Future<void> _continueResolvedSession() async {
    final adaptiveDecision = _adaptiveSegmentDecision();
    if (adaptiveDecision.shouldStop || completed >= widget.targetTasks) {
      await _finish(
        adaptiveStopReason:
            adaptiveDecision.shouldStop ? adaptiveDecision.message : null,
      );
      return;
    }
    resumeResolvedTask = false;
    setState(() {
      current = _next();
      responseTimer.reset();
      wrongOnCurrent = 0;
      locked = false;
      _prepareHelpForCurrent();
      currentErrorPattern = null;
      feedback = '';
    });
    await _persistSession();
    unawaited(widget.controller.speak(BodyPropertyGiven.openPrompt(current.key,EstimationGiven.openPrompt(current.key,StrategyAnchorGiven.openPrompt(current.key,current.prompt)))));
  }

  void _showManualHelp() {
    final starter = _manualHelpLevel;
    if (starter == null) return;
    setState(() {
      showHint = true;
      helpLevel = starter.value;
      activeMethodKey = _guide.methodKey;
    });
    unawaited(_persistSession());
  }

  void _prepareHelpForCurrent() {
    taskIndex = completed;
    checkpointIndex = 0;
    checkpointAttempted.clear();
    checkpointWrongAttempts.clear();
    checkpointLocked = false;
    hadCheckpointError = false;
    taskRememberFuture = null;
    taskFirstAttemptRecorded = false;
    checkpointFeedback = '';
    useTouchInput = true;

    final fadingLevel = ScaffoldFadingPolicy.initialLevelForTask(
      completed,
      enabled: widget.scaffoldFading,
    );
    final allowedFadingLevel =
        fadingLevel == null
            ? null
            : _helpPreferences.automaticStartLevel(fadingLevel);
    showHint = allowedFadingLevel != null;
    helpLevel = allowedFadingLevel?.value ?? HelpLevel.none.value;
    activeMethodKey = allowedFadingLevel == null ? null : _guide.methodKey;
  }

  int get _directArithmeticStage {
    if (widget.arithmeticMode == null || widget.targetTasks <= 1) return 1;
    return (completed * 3 ~/ widget.targetTasks).clamp(0, 2).toInt();
  }

  CurriculumExercise _next() {
    final commonRecent = widget.controller.recentTaskKeys(_generationMode);
    if (widget.exerciseGenerator == null && widget.arithmeticMode != null) {
      return generator.generateDirectArithmetic(
        mode: _generationMode,
        gradeLevel: widget.controller.effectiveGradeLevel,
        maxValue: _sessionNumberRange.maxValue,
        recentKeys: commonRecent,
        targetCompetency: widget.targetCompetency,
        directArithmeticStage: _directArithmeticStage,
      );
    }
    return generator.generate(
      mode: _generationMode,
      gradeLevel: widget.controller.effectiveGradeLevel,
      maxValue: _sessionNumberRange.maxValue,
      recentKeys: commonRecent,
      targetCompetency: widget.targetCompetency,
    );
  }

  ErrorPattern get _helpPattern =>
      currentErrorPattern ??
      ErrorClassifier.classify(
        mode: _generationMode,
        taskKey: current.key,
        expected: current.answer,
        actual: current.answer,
        fact: _currentArithmeticFact(),
      ) ??
      ErrorPattern.unknown;

  bool get _hasUnlabeledCubeNet => current.key.startsWith('body:cube-net:fold:') &&
      (CubeNetGiven.fromTaskKey(current.key,labels:current.cubeNetLabels)?.labels.isEmpty ?? true);

  GuidedMethodGuide get _guide => GuidedMethodFactory.forTask(
        mode: _generationMode,
        taskKey: _hasUnlabeledCubeNet ? 'body:cube-net:fold' : current.key,
        expected: current.answer,
        preferences: widget.controller.effectiveMethodPreferences,
        targetCompetency: widget.targetCompetency,
        fact: _currentArithmeticFact(),
      );

  List<GuidedMethodGuide> get _guideAlternatives {
    if (widget.controller.hasTeacherAssignment) {
      return const <GuidedMethodGuide>[];
    }
    return GuidedMethodFactory.alternativesForTask(
      mode: _generationMode,
      taskKey: _hasUnlabeledCubeNet ? 'body:cube-net:fold' : current.key,
      expected: current.answer,
      preferences: widget.controller.effectiveMethodPreferences,
      targetCompetency: widget.targetCompetency,
      fact: _currentArithmeticFact(),
    );
  }

  List<GuidedMethodStep> get _independentWrittenSteps {
    if (_hasUnlabeledCubeNet || widget.reviewEmphasis ||
        widget.transferEmphasis ||
        !IndependentArithmeticStepPolicy.shouldProbeTask(
          taskIndex,
          scaffoldFading: widget.scaffoldFading,
        )) {
      return const <GuidedMethodStep>[];
    }
    return GuidedMethodFactory.independentWrittenStepsForTask(
      mode: _generationMode,
      taskKey: _hasUnlabeledCubeNet ? 'body:cube-net:fold' : current.key,
      expected: current.answer,
      preferences: widget.controller.effectiveMethodPreferences,
      targetCompetency: widget.targetCompetency,
    );
  }

  bool get _checkpointsComplete =>
      checkpointIndex >= _independentWrittenSteps.length;

  Future<void> _rememberCurrentTaskOnce() {
    final existing = taskRememberFuture;
    if (existing != null) return existing;
    final future = widget.controller.rememberPresentedTask(
      _generationMode,
      current.key,
    );
    taskRememberFuture = future;
    return future;
  }

  MathFact? _currentArithmeticFact() {
    final parts = current.key.split(':');
    if (parts.length != 3) return null;
    final a = int.tryParse(parts[1]);
    final b = int.tryParse(parts[2]);
    if (a == null || b == null) return null;
    final operation = switch (parts[0]) {
      'plus' => MathOperation.plus,
      'minus' => MathOperation.minus,
      'multiply' => MathOperation.multiply,
      'divide' => MathOperation.divide,
      _ => null,
    };
    return operation == null ? null : MathFact(a: a, b: b, operation: operation);
  }

  MicroCompetencyId? get _arithmeticProcessCompetency {
    if(MentalChunksGiven.fromTaskKey(current.key)!=null)return MicroCompetencyId.mentalStrategy;
    final targeted = widget.targetCompetency;
    if (targeted != null &&
        MicroCompetencyCatalog.arithmeticFamilyForCompetency(targeted) !=
            null) {
      return targeted;
    }
    final fact = _currentArithmeticFact();
    if (fact == null || !ArithmeticStrategy.usesPlaceValueStrategy(fact)) {
      return null;
    }
    return MicroCompetencyCatalog.competencyForArithmeticFamily(
      ArithmeticStrategy.familyFor(fact),
    );
  }

  void _recordTouchProcessStep(TouchProcessStepAttempt attempt) {
    final competencyId = _arithmeticProcessCompetency;
    if (competencyId == null) return;
    if (!attempt.correct) {
      hadCheckpointError = true;
      if(MentalChunksGiven.fromDirectTaskKey(current.key)!=null||DirectRegroupGiven.fromTaskKey(current.key)!=null||MentalChunksGiven.fromTaskKey(current.key)!=null||MultiplicativePartsGiven.fromTaskKey(current.key)!=null)unawaited(_persistSession());
    }
    unawaited(
      widget.controller.recordIndependentStepAttempt(
        mode: _generationMode,
        taskKey: '${current.key}:process:${attempt.detailKey}',
        stepKey: attempt.stepKey,
        competencyId: competencyId,
        correct: attempt.correct,
        usedHelp: showHint || helpLevel > 0,
        helpLevel: helpLevel,
        methodKey: activeMethodKey,
        evidenceWeight: attempt.evidenceWeight,
        numberRangeOverride: widget.numberRangeOverride,
      ),
    );
  }

  void _recordOperationOutcome(bool firstTryCorrect) {
    final fact = _currentArithmeticFact();
    if (fact == null) return;
    switch (fact.operation) {
      case MathOperation.plus:
        plusTotal += 1;
        if (firstTryCorrect) plusCorrect += 1;
        break;
      case MathOperation.minus:
        minusTotal += 1;
        if (firstTryCorrect) minusCorrect += 1;
        break;
      case MathOperation.multiply:
        multiplyTotal += 1;
        if (firstTryCorrect) multiplyCorrect += 1;
        break;
      case MathOperation.divide:
        divideTotal += 1;
        if (firstTryCorrect) divideCorrect += 1;
        break;
    }
  }

  Future<void> _answerCheckpoint(int choice) async {
    if (locked ||
        finishing ||
        checkpointLocked ||
        _checkpointsComplete) {
      return;
    }

    final steps = _independentWrittenSteps;
    final index = checkpointIndex;
    final step = steps[index];
    final correct = choice == step.correctChoice;
    final firstAttempt = checkpointAttempted.add(index);

    if (firstAttempt) {
      await _persistSession();
      await _rememberCurrentTaskOnce();
      await widget.controller.recordIndependentStepAttempt(
        mode: _generationMode,
        taskKey: current.key,
        stepKey: step.evidenceKey!,
        competencyId: step.evidenceCompetency!,
        correct: correct,
        usedHelp: showHint,
        helpLevel: helpLevel,
        methodKey: activeMethodKey,
        evidenceWeight: step.evidenceWeight,
        numberRangeOverride: widget.numberRangeOverride,
      );
    }

    if (!correct) {
      hadCheckpointError = true;
      final attempts = (checkpointWrongAttempts[index] ?? 0) + 1;
      checkpointWrongAttempts[index] = attempts;
      final retryHelp = _manualHelpLevel;
      setState(() {
        checkpointFeedback = attempts >= 2 && retryHelp != null
            ? 'Schau dir die Hilfe an und probier den Schritt noch einmal.'
            : (TenBridgeGiven.supportsMode(_generationMode)&&TenBridgeGiven.fromTaskKey(current.key)!=null
                ? TenBridgeGiven.checkpointHint(step.evidenceKey,step.choices[choice],step.choices[step.correctChoice!]):null)
                ?? 'Noch nicht. Probier den Schritt noch einmal.';
        if (attempts >= 2 && retryHelp != null) {
          showHint = true;
          if (helpLevel < retryHelp.value) {
            helpLevel = retryHelp.value;
          }
          activeMethodKey ??= _guide.methodKey;
        }
      });
      await _persistSession();
      return;
    }

    setState(() {
      checkpointLocked = true;
      checkpointFeedback = 'Genau!';
    });
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted ||
        finishing ||
        checkpointIndex != index ||
        _independentWrittenSteps.length <= index) {
      return;
    }
    setState(() {
      checkpointIndex += 1;
      checkpointLocked = false;
      checkpointFeedback = '';
    });
    await _persistSession();
  }

  Future<void> _answer(int answer, {int? fractionPartSize, int? fractionMarkedCount,int? measureChoice,int? measureMarkedCount,int? relativePercent,Set<int>? diceIndexes,bool? diceNone,Set<int>? bodyIndexes,bool? bodyNone,int? strategyJump,int? volumeLayers,int? volumeNumber,String? lengthRelation,int? lengthNumber,int? estimationA,int? estimationB,int? estimationChoice,bool? familyOperationCorrect,int? familyNumber,Set<int>? storyFacts,int? storyLeft,int? storyRight,String? storyOperation,String? storyMeaning,String? storyUnit}) async {
    if (locked || finishing || !_checkpointsComplete) return;
    final response = responseTimer.elapsed();
    final diagnosedPattern = answer == current.answer
        ? null
        : ErrorClassifier.classify(
            mode: _generationMode,
            taskKey: current.key,
            expected: current.answer,
            actual: answer,
            fact: _currentArithmeticFact(),
          );
    if (!taskFirstAttemptRecorded) {
      taskFirstAttemptRecorded = true;
      await _persistSession();
      await _rememberCurrentTaskOnce();
      await widget.controller.recordDiagnosticAttempt(
        mode: _generationMode,
        taskKey: current.key,
        expected: current.answer,
        actual: answer,
        fact: _currentArithmeticFact(),
        usedHelp: showHint,
        helpLevel: helpLevel,
        methodKey: activeMethodKey,
        source: _evidenceSource,
        responseTime: response,
        numberRangeOverride: widget.numberRangeOverride,
      );
    }
    if (answer != current.answer) {
      incorrectAttempts += 1;
      wrongOnCurrent += 1;
      final retryHelp = _manualHelpLevel;
      setState(() {
        currentErrorPattern ??= diagnosedPattern;
        feedback = wrongOnCurrent >= 2 && retryHelp != null
            ? 'Schau dir die Hilfe an und probier noch einmal.'
            : _helpAvailable
                ? ErrorClassifier.firstResponseHintForAttempt(
                    mode: _generationMode,
                    taskKey: current.key,
                    expected: current.answer,
                    actual: answer,
                    pattern: diagnosedPattern,
                    fact: _currentArithmeticFact(),
                    fractionPartSize: fractionPartSize,
                    fractionMarkedCount: fractionMarkedCount,
                    geometryChoices:current.choices,
                    measureFractionChoices:current.choices,
                    observedMeasureChoice:measureChoice,
                    observedMeasureMarkedCount:measureMarkedCount,
                    observedRelativePercent:relativePercent,
                    observedDiceIndexes:diceIndexes,observedDiceNone:diceNone,
                    observedBodyIndexes:bodyIndexes,observedBodyNone:bodyNone,
                    observedStrategyJump:strategyJump,strategyChoices:current.choices,
                    observedFamilyOperationCorrect:familyOperationCorrect,observedFamilyNumber:familyNumber,
                    observedStoryFacts:storyFacts,
                    observedStoryLeft:storyLeft,observedStoryRight:storyRight,observedStoryOperation:storyOperation,storyChoices:current.choices,
                    observedStoryMeaning:storyMeaning,observedStoryUnit:storyUnit,
                    observedVolumeLayers:volumeLayers,observedVolumeNumber:volumeNumber,
                    relativeFrequencyChoices:current.choices,
                    probabilityBagChoices:current.choices,
                    probabilityExperimentChoices:current.choices,
                    observedEstimationA:estimationA,observedEstimationB:estimationB,observedEstimationChoice:estimationChoice,
                    estimationChoices:current.choices,
                    observedLengthRelation:lengthRelation,observedLengthNumber:lengthNumber,
                  ) ?? 'Probier es noch einmal.'
                : 'Probier es noch einmal.';
        if (wrongOnCurrent >= 2 && retryHelp != null) {
          showHint = true;
          if (helpLevel < retryHelp.value) {
            helpLevel = retryHelp.value;
          }
          activeMethodKey ??= _guide.methodKey;
        }
      });
      await _persistSession();
      return;
    }

    if (wrongOnCurrent > 0 && helpLevel > 0) {
      await widget.controller.recordMicroSupportResolution(
        mode: _generationMode,
        taskKey: current.key,
        fact: _currentArithmeticFact(),
        helpLevel: helpLevel,
        methodKey: activeMethodKey,
        source: _evidenceSource,
        numberRangeOverride: widget.numberRangeOverride,
      );
      if (!mounted || finishing) return;
    }

    locked = true;
    completed += 1;
    segmentUsedHelp = segmentUsedHelp || showHint || helpLevel > 0;
    responseTimes.add(response.inMilliseconds.clamp(0, 30000).toInt());
    final firstTry = wrongOnCurrent == 0 && !hadCheckpointError;
    if (firstTry) correctFirstTry += 1;
    _recordOperationOutcome(firstTry);
    if (widget.controller.hapticEnabled) HapticFeedback.lightImpact();
    if (widget.controller.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() {
      feedback = [
        'Richtig!',
        'Genau!',
        'Stimmt!',
        'Gut gelöst!',
      ][completed % 4];
    });
    final adaptiveDecision = _adaptiveSegmentDecision();
    await _persistSession(taskResolvedOverride: true);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted || finishing) return;
    if (adaptiveDecision.shouldStop) {
      await _finish(adaptiveStopReason: adaptiveDecision.message);
      return;
    }
    if (completed >= widget.targetTasks) {
      await _finish();
      return;
    }
    setState(() {
      current = _next();
      responseTimer.reset();
      wrongOnCurrent = 0;
      locked = false;
      _prepareHelpForCurrent();
      currentErrorPattern = null;
      feedback = '';
    });
    await _persistSession();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.controller.speak(BodyPropertyGiven.openPrompt(current.key,EstimationGiven.openPrompt(current.key,StrategyAnchorGiven.openPrompt(current.key,current.prompt)))),
    );
  }

  Future<void> _finish({String? adaptiveStopReason}) async {
    if (finishing) return;
    finishing = true;
    activeElapsedBase = _activeElapsed();
    elapsed = activeElapsedBase;
    activeClockRunning = false;
    timer?.cancel();
    locked = true;
    final avg = responseTimes.isEmpty
        ? 0.0
        : responseTimes.reduce((a, b) => a + b) / responseTimes.length;
    var result = TrainingSessionResult(
      mode: widget.mode,
      startedAt: startedAt,
      finishedAt: DateTime.now(),
      total: completed,
      correctFirstTry: correctFirstTry,
      incorrectAttempts: incorrectAttempts,
      plusCorrect: plusCorrect,
      plusTotal: plusTotal,
      minusCorrect: minusCorrect,
      minusTotal: minusTotal,
      multiplyCorrect: multiplyCorrect,
      multiplyTotal: multiplyTotal,
      divideCorrect: divideCorrect,
      divideTotal: divideTotal,
      averageResponseMs: avg,
      numberRange: _sessionNumberRange,
      gradeLevel: widget.controller.effectiveGradeLevel,
      starsEarned: 0,
      plannedTotal: widget.targetTasks,
      adaptiveStopReason: adaptiveStopReason,
      activeDurationMs: activeElapsedBase.inMilliseconds,
      arithmeticMode: widget.arithmeticMode ?? widget.mode,
    );
    final reason = widget.controller.rewardReasonForSession(result);
    result = result.copyWith(
      starsEarned: widget.controller.rewardStarsForSession(result),
    );
    final alreadyRecorded = widget.controller.history.any(
      (entry) =>
          entry.mode == widget.mode &&
          entry.startedAt == startedAt &&
          entry.plannedTotal == widget.targetTasks,
    );
    if (completed > 0 && !alreadyRecorded) {
      await widget.controller.addSession(result);
    }
    await widget.controller.clearCoreTrainingSession();
    final newBadges = widget.controller.lastSessionNewBadges;
    final learningInsight = completed == 0
        ? null
        : widget.controller.learningCompletionInsight(
            targetCompetency: widget.targetCompetency,
            reviewEmphasis: widget.reviewEmphasis,
            transferEmphasis: widget.transferEmphasis,
            fluencyEmphasis: widget.fluencyEmphasis,
          );
    final spokenFeedback = completed == 0 || !widget.announceCompletion
        ? null
        : widget.controller.roundSpokenFeedback(
            result: result,
            targetCompetency: widget.targetCompetency,
            reviewEmphasis: widget.reviewEmphasis,
            transferEmphasis: widget.transferEmphasis,
            fluencyEmphasis: widget.fluencyEmphasis,
          );
    final spokenFeedbackEnabled = spokenFeedback != null &&
        widget.controller.accessibilityPreferences.spokenRoundFeedback;
    if (!mounted) return;
    final timedRound =
        widget.mode == TrainingMode.speed || widget.mode == TrainingMode.tempo;
    await showRoundCompletionDialog(
      context,
      completed: completed,
      correctFirstTry: correctFirstTry,
      starsEarned: result.starsEarned,
      rewardReason: reason,
      adaptiveNote: adaptiveStopReason,
      learningInsight: learningInsight,
      spokenFeedback: spokenFeedback,
      autoSpeakSpokenFeedback: spokenFeedbackEnabled,
      onSpeakSpokenFeedback: spokenFeedbackEnabled
          ? () => widget.controller.speakRoundFeedback(spokenFeedback)
          : null,
      newBadges: newBadges,
      averageSeconds: timedRound ? avg / 1000 : null,
      timedSummary:
          timedRound ? widget.controller.timedRoundSummary(result) : null,
      timedComparison:
          timedRound ? widget.controller.timedRoundComparisonText(result) : null,
      operationInsight:
          timedRound ? widget.controller.timedOperationInsight(result) : null,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final compactHeight =
        (screenSize.height < 720 && screenSize.width < 600) ||
            screenSize.width < 480;
    final pagePadding = EdgeInsets.symmetric(
      horizontal: compactHeight ? 16 : 20,
      vertical: compactHeight ? 8 : 20,
    );
    final topGap = compactHeight ? 10.0 : 20.0;
    final visualGap = compactHeight ? 12.0 : 22.0;
    final sectionGap = compactHeight ? 6.0 : 18.0;
    final promptFontSize = compactHeight ? 27.0 : 31.0;
    final remainingSeconds = widget.timeLimit == null
        ? null
        : (widget.timeLimit!.inSeconds - elapsed.inSeconds)
            .clamp(0, widget.timeLimit!.inSeconds)
            .toInt();

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: workbookToolbarHeight(context, widget.mode.title,
          reservedActions: (widget.timeLimit != null ? workbookGlyphSize(context,
                  '${remainingSeconds! ~/ 60}:${(remainingSeconds % 60).toString().padLeft(2, '0')}',
                  const TextStyle(fontSize: 18,fontWeight: FontWeight.w800)).width + 18 : 0) +
              (compactHeight && _manualHelpAvailable && !showHint ? 48 : 0),
        ),
        title: Text(widget.mode.title, maxLines: 4, softWrap: true, overflow: TextOverflow.visible),
        actions: [
          if (widget.timeLimit != null)
            Padding(
              key: const ValueKey('curriculum-training-countdown'),
              padding: const EdgeInsets.only(right: 18),
              child: Center(
                child: Text(
                  '${remainingSeconds! ~/ 60}:${(remainingSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          if (compactHeight && _manualHelpAvailable && !showHint)
            IconButton(
              key: const ValueKey('curriculum-compact-help'),
              tooltip: 'Ich brauche Hilfe',
              onPressed: _showManualHelp,
              icon: const Icon(Icons.lightbulb_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: KeyedSubtree(
          key: ValueKey('curriculum-training-task:$completed:${current.key}'),
          child: ListView(
            key: const ValueKey('curriculum-training-scroll'),
          padding: pagePadding,
          children: [
            LinearProgressIndicator(
              value: widget.targetTasks == 0
                  ? 0
                  : completed / widget.targetTasks,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
            ),
            const SizedBox(height: 6),
            Text(
              'Aufgabe ${completed < widget.targetTasks ? completed + 1 : widget.targetTasks} von ${widget.targetTasks}${resumedFromDraft ? ' · fortgesetzt' : ''}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (widget.numberRangeOverride != null) ...[
              const SizedBox(height: 4),
              Text(
                'Zahlenraum: ${_sessionNumberRange.label}',
                key: const ValueKey('curriculum-training-number-range'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
            if (widget.arithmeticMode != null && current.method != null) ...[
              const SizedBox(height: 3),
              Text(
                'Rechenidee: ${current.method}',
                key: const ValueKey('curriculum-training-arithmetic-family'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            SizedBox(height: topGap),
            WorkbookTaskPanel(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: WorkbookTaskPrompt(
                        prompt: GeometryCandidate.clarifyPrompt(current.key,BodyPropertyGiven.openPrompt(current.key,EstimationGiven.openPrompt(current.key,StrategyAnchorGiven.openPrompt(current.key,current.prompt)))),
                        shortStyle: TextStyle(
                          fontSize: promptFontSize,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Aufgabe vorlesen',
                      onPressed: () =>
                          widget.controller.speakOnDemand(BodyPropertyGiven.openPrompt(current.key,EstimationGiven.openPrompt(current.key,StrategyAnchorGiven.openPrompt(current.key,current.prompt)))),
                      icon: const Icon(Icons.volume_up_outlined),
                    ),
                  ],
                ),
                if ((!useTouchInput || !_checkpointsComplete) &&
                    _touchInteraction?.kind ==
                        TouchInteractionKind.rectanglePerimeterEdges) ...[
                  SizedBox(height: visualGap),
                  WorkbookRectangle(
                    widthCm: _touchInteraction!.rectangleWidth!,
                    heightCm: _touchInteraction!.rectangleHeight!,
                    previewKey: const ValueKey('workbook-perimeter-preview'),
                  ),
                ],
                if ((!useTouchInput || !_checkpointsComplete) &&
                    _touchInteraction?.kind == TouchInteractionKind.fractionBuilder) ...[
                  SizedBox(height: visualGap),
                  WorkbookFractionStrip(
                    denominator: _touchInteraction!.fractionDenominator!,
                  ),
                ],
                if (current.key.startsWith('geomrel:') &&
                    !(useTouchInput &&
                        _touchInteraction?.kind ==
                            TouchInteractionKind.geometryRelationChoice)) ...[
                  SizedBox(height: visualGap),
                  GeometryRelationVisual(taskKey: current.key),
                ],
                if (MeasureFractionGiven.fromTaskKey(current.key) case final measure?)
                  if (!(_checkpointsComplete && useTouchInput && _touchInteraction?.kind==TouchInteractionKind.fractionMeasure)) ...[
                    SizedBox(height:visualGap),
                    WorkbookMeasureFraction(given:measure),
                  ],
                if (RelativeFrequencyGiven.fromTaskKey(current.key) case final frequency?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.probabilityRelativeHundredGrid)) ...[
                    SizedBox(height:visualGap),WorkbookObservedFrequency(given:frequency),
                  ],
                if (ExperimentComparisonGiven.fromTaskKey(current.key) case final experiment?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.probabilityExperimentComparison)) ...[
                    SizedBox(height:visualGap),WorkbookExperimentTally(given:experiment),
                  ],
                if (ProbabilityBagGiven.fromTaskKey(current.key) case final bag?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.probabilityBagComparison)) ...[
                    SizedBox(height:visualGap),WorkbookProbabilityBag(given:bag),
                  ],
                if (VolumeCuboidGiven.fromTaskKey(current.key) case final cuboid?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.volumeLayerBuilder)) ...[
                    SizedBox(height:visualGap),WorkbookVolumeCuboid(given:cuboid),
                  ],
                if (DiceEventGiven.fromTaskKey(current.key)!=null)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.probabilityOutcomes)) ...[
                    SizedBox(height:visualGap),const WorkbookDiceOutcomes(),
                  ],
                if (RoundingGiven.fromTaskKey(current.key) case final rounding?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.roundingNumberLine)) ...[
                    SizedBox(height:visualGap),WorkbookRoundingLine(given:rounding),
                  ],
                if (EstimationGiven.forRoundingTask(current.key) case final estimation?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.estimationRounding)) ...[
                    SizedBox(height:visualGap),WorkbookEstimationSheet(given:estimation,proposal:PlausibilityGiven.fromTaskKey(current.key)?.candidate),
                  ],
                  if(StoryCalculationGiven.fromTaskKey(current.key) case final calculation?) ...[
                    SizedBox(height:visualGap),WorkbookStoryCalculation(key:const ValueKey('workbook-given-story-calculation'),given:calculation),
                  ],
                  if(StoryOperationGiven.fromTaskKey(current.key) case final operation?)
                    if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.storyOperationRelation)) ...[
                      SizedBox(height:visualGap),WorkbookStoryOperation(key:const ValueKey('workbook-given-story-operation'),given:operation),
                    ],
                  if(StoryInterpretGiven.fromTaskKey(current.key) case final interpretation?)
                    if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.storyInterpretationBuilder)) ...[
                      SizedBox(height:visualGap),WorkbookStoryInterpret(key:const ValueKey('workbook-given-story-interpret'),given:interpretation),
                    ],
                  if(StoryEquationGiven.fromTaskKey(current.key) case final equation?)
                    if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.storyEquationBuilder)) ...[
                      SizedBox(height:visualGap),WorkbookStoryEquation(key:const ValueKey('workbook-given-story-equation'),given:equation),
                    ],
                  if(StoryMultiGiven.fromTaskKey(current.key) case final multi?) ...[
                    SizedBox(height:visualGap),WorkbookStoryMulti(key:const ValueKey('workbook-given-story-multi'),given:multi),
                  ],
                  if(StoryIrrelevantGiven.fromTaskKey(current.key) case final relevant?)
                    if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.storyRelevantFacts)) ...[
                      SizedBox(height:visualGap),WorkbookStoryFacts(key:const ValueKey('workbook-given-story-facts'),given:relevant),
                    ],
                  if(StoryReverseGiven.fromTaskKey(current.key) case final reverse?)
                    if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.inverseFamilyMachine)) ...[
                      SizedBox(height:visualGap),WorkbookStoryReverse(key:const ValueKey('workbook-given-story-reverse'),given:reverse),
                    ],
                if(StoryDifferenceGiven.fromTaskKey(current.key) case final comparison?)
                  if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.storyDifferenceGap)) ...[
                  SizedBox(height:visualGap),WorkbookStoryDifference(key:const ValueKey('workbook-given-story-difference'),given:comparison),
                ],
                if(BasicGroupsGiven.supportsMode(_generationMode))
                  if(BasicGroupsGiven.fromTaskKey(current.key) case final basic?)
                    if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.equalGroupsBuilder)) ...[
                      SizedBox(height:visualGap),WorkbookBasicGroups(key:const ValueKey('workbook-given-basic-groups'),given:basic),
                    ],
                if(DirectHundredGiven.supportsMode(_generationMode))
                  if(DirectHundredGiven.fromTaskKey(current.key) case final plain?) ...[
                    SizedBox(height:visualGap),WorkbookDirectHundred(key:const ValueKey('workbook-given-direct-hundred'),given:plain),
                  ],
                if(TenBridgeGiven.supportsMode(_generationMode))
                  if(TenBridgeGiven.fromTaskKey(current.key) case final bridge?) ...[
                    SizedBox(height:visualGap),WorkbookTenBridge(key:const ValueKey('workbook-given-ten-bridge'),given:bridge),
                  ],
                if ((MentalChunksGiven.fromTaskKey(current.key)??MentalChunksGiven.fromDirectTaskKey(current.key)) case final mental?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.mentalChunkPath)) ...[
                    SizedBox(height:visualGap),WorkbookMentalPath(given:mental,showEquation:false),
                  ],
                if (BodyPropertyGiven.fromTaskKey(current.key) case final body?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.bodyPropertySelector)) ...[
                    SizedBox(height:visualGap),WorkbookBodyProperty(given:body),
                  ],
                if (StrategyAnchorGiven.fromTaskKey(current.key) case final strategy?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.strategyAnchorJump)) ...[
                    SizedBox(height:visualGap),WorkbookStrategyJump(given:strategy),
                  ],
                if (DirectRegroupGiven.fromTaskKey(current.key) case final regroup?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.writtenColumnProcedure)) ...[
                    SizedBox(height:visualGap),WorkbookWrittenProcedure(key:const ValueKey('workbook-given-regroup'),operation:regroup.op,a:regroup.a,b:regroup.b),
                  ],
                if (MultiplicativePartsGiven.fromTaskKey(current.key) case final parts?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.mentalChunkPath)) ...[
                    SizedBox(height:visualGap),WorkbookMultiplicativePath(given:parts,showEquation:false),
                  ],
                if (UnitConversionGiven.fromTaskKey(current.key) case final length?)
                  if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.unitConversionMachine)) ...[
                    SizedBox(height:visualGap),WorkbookUnitConversion.forGiven(given:length),
                  ],
                if (current.hasBars &&
                    !(useTouchInput && _checkpointsComplete &&
                        _touchInteraction?.kind ==
                            TouchInteractionKind.dataChartSelection)) ...[
                  SizedBox(height: visualGap),
                  WorkbookBarChart(
                    labels: current.bars!.map((bar) => bar.label).toList(),
                    values: current.bars!.map((bar) => bar.value).toList(),
                  ),
                ],
                if (CubeNetGiven.fromTaskKey(current.key,labels:current.cubeNetLabels) != null &&
                    !(_checkpointsComplete && useTouchInput &&
                        _touchInteraction?.kind == TouchInteractionKind.cubeNetFoldChoice)) ...[
                  SizedBox(height: visualGap),
                  WorkbookCubeNet(given:CubeNetGiven.fromTaskKey(current.key,labels:current.cubeNetLabels)!),
                ],
              ],
            ),
            SizedBox(height: sectionGap),
            if (!_checkpointsComplete) ...[
              IndependentStepCard(
                question:
                    _independentWrittenSteps[checkpointIndex].question!,
                choices:
                    _independentWrittenSteps[checkpointIndex].choices,
                index: checkpointIndex,
                total: _independentWrittenSteps.length,
                feedback: checkpointFeedback,
                locked: checkpointLocked,
                onChoice: _answerCheckpoint,
                compactChoices: compactHeight && widget.arithmeticMode != null,
              ),
              SizedBox(height: compactHeight ? 6 : 10),
            ],
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                feedback,
                key: ValueKey(feedback),
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (showHint) ...[
              SizedBox(height: compactHeight ? 8 : 12),
              GuidedMethodPanel(
                key: ValueKey('guide:${current.key}:$completed'),
                guide: _guide,
                alternativeGuides: _guideAlternatives,
                pattern: _helpPattern,
                initialLevel: HelpLevel.values[helpLevel],
                maxLevel: _helpPreferences.maxLevel ?? HelpLevel.nudge,
                taskKey: current.key,
                expected: current.answer,
                  bagGivensVisible:ProbabilityBagGiven.fromTaskKey(current.key)!=null,
                  experimentGivensVisible:ExperimentComparisonGiven.fromTaskKey(current.key)!=null,
                  estimationGivensVisible:EstimationGiven.forRoundingTask(current.key)!=null,
                  tenBridgeGivenVisible:StoryCalculationGiven.fromTaskKey(current.key)!=null||StoryOperationGiven.fromTaskKey(current.key)!=null||StoryInterpretGiven.fromTaskKey(current.key)!=null||StoryEquationGiven.fromTaskKey(current.key)!=null||StoryMultiGiven.fromTaskKey(current.key)!=null||StoryIrrelevantGiven.fromTaskKey(current.key)!=null||StoryReverseGiven.fromTaskKey(current.key)!=null||StoryDifferenceGiven.fromTaskKey(current.key)!=null||(TenBridgeGiven.supportsMode(_generationMode)&&(TenBridgeGiven.fromTaskKey(current.key)!=null||DirectHundredGiven.fromTaskKey(current.key)!=null))||(BasicGroupsGiven.supportsMode(_generationMode)&&BasicGroupsGiven.fromTaskKey(current.key)!=null&&_touchInteraction?.kind!=TouchInteractionKind.equalGroupsBuilder),
                onStepAttempt: (step, correct) {
                  return widget.controller.recordGuidedStepAttempt(
                    mode: _generationMode,
                    taskKey: current.key,
                    methodKey: activeMethodKey ?? _guide.methodKey,
                    stepKey: step.evidenceKey!,
                    competencyId: step.evidenceCompetency!,
                    correct: correct,
                    evidenceWeight: step.evidenceWeight,
                    numberRangeOverride: widget.numberRangeOverride,
                  );
                },
                onHelpLevelChanged: (level) {
                  if (!mounted) return;
                  setState(() {
                    helpLevel = level.value;
                    activeMethodKey ??= _guide.methodKey;
                  });
                  unawaited(_persistSession());
                },
                onGuideChanged: (guide) {
                  if (!mounted) return;
                  setState(() {
                    activeMethodKey = guide.methodKey;
                  });
                  unawaited(_persistSession());
                },
                onSpeak: widget.controller.speakOnDemand,
              ),
            ] else if (_manualHelpAvailable && !compactHeight) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _showManualHelp,
                icon: const Icon(Icons.lightbulb_outline_rounded),
                label: const Text('Ich brauche Hilfe'),
              ),
            ],
            SizedBox(height: _checkpointsComplete ? sectionGap : 0),
            if (_checkpointsComplete)
              if (current.usesChoices &&
                  useTouchInput &&
                  _touchInteraction != null) ...[
                TouchAnswerInteraction(
                  key: ValueKey('touch:${current.key}:$completed'),
                  plan: _touchInteraction!,
                  locked: locked,
                  onAnswer: _answer,
                  onProcessStepAttempt: _recordTouchProcessStep,
                  onFractionAnswer: (answer, size, count) => _answer(
                    answer, fractionPartSize: size, fractionMarkedCount: count,
                  ),
                  onFractionMeasureAnswer:(answer,count,choice)=>_answer(answer,
                    measureMarkedCount:count,measureChoice:choice),
                  onRelativeFrequencyAnswer:(answer,percent)=>_answer(answer,relativePercent:percent),
                  onDiceOutcomeAnswer:(answer,indexes,none)=>_answer(answer,diceIndexes:indexes,diceNone:none),
                  onBodyPropertyAnswer:(answer,indexes,none)=>_answer(answer,bodyIndexes:indexes,bodyNone:none),
                  onStrategyJumpAnswer:(answer,jump)=>_answer(answer,strategyJump:jump),
                  onVolumeAnswer:(answer,layers,number)=>_answer(answer,volumeLayers:layers,volumeNumber:number),
                  onLengthConversionAnswer:(answer,relation,number)=>_answer(answer,lengthRelation:relation,lengthNumber:number),
                  onStoryInterpretationAnswer:(answer,meaning,unit)=>_answer(answer,storyMeaning:meaning,storyUnit:unit),
                  onStoryOperationAnswer:(answer,operation)=>_answer(answer,storyOperation:operation),
                  onStoryEquationAnswer:(answer,left,right,operation)=>_answer(answer,storyLeft:left,storyRight:right,storyOperation:operation),
                  onStoryFactsAnswer:(answer,selected)=>_answer(answer,storyFacts:selected),
                  onFactFamilyAnswer:StoryReverseGiven.fromTaskKey(current.key)!=null?(answer,operationCorrect,number)=>_answer(answer,familyOperationCorrect:operationCorrect,familyNumber:number):null,
                  onEstimationAnswer:(answer,a,b,choice)=>_answer(answer,estimationA:a,estimationB:b,estimationChoice:choice),
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  key: const ValueKey('touch-switch-choices'),
                  onPressed: locked
                      ? null
                      : () {
                          setState(() => useTouchInput = false);
                          unawaited(_persistSession());
                        },
                  icon: const Icon(Icons.list_alt_rounded),
                  label: const Text('Lieber auswählen'),
                ),
              ] else if (current.usesChoices) ...[
                ...List.generate(
                  current.choices!.length,
                  (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FilledButton.tonal(
                      onPressed: locked ? null : () => _answer(index),
                      child: WorkbookGeometryChoiceContent(taskKey:current.key,label:StoryIrrelevantGiven.choiceLabel(current.key,current.choices!,index)),
                    ),
                  ),
                ),
                if (_touchInteraction != null)
                  TextButton.icon(
                    key: const ValueKey('touch-switch-interaction'),
                    onPressed: locked
                        ? null
                        : () {
                          setState(() => useTouchInput = true);
                          unawaited(_persistSession());
                        },
                    icon: const Icon(Icons.touch_app_rounded),
                    label: const Text('Mit Finger lösen'),
                  ),
              ] else ...[
                if (current.answerSuffix != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Antwort in ${current.answerSuffix}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                if (useTouchInput && _touchInteraction != null) ...[
                  TouchAnswerInteraction(
                    key: ValueKey('touch:${current.key}:$completed'),
                    plan: _touchInteraction!,
                    locked: locked,
                    onAnswer: _answer,
                    onProcessStepAttempt: _recordTouchProcessStep,
                  onFractionAnswer: (answer, size, count) => _answer(
                    answer, fractionPartSize: size, fractionMarkedCount: count,
                  ),
                  onFractionMeasureAnswer:(answer,count,choice)=>_answer(answer,
                    measureMarkedCount:count,measureChoice:choice),
                  onRelativeFrequencyAnswer:(answer,percent)=>_answer(answer,relativePercent:percent),
                  onDiceOutcomeAnswer:(answer,indexes,none)=>_answer(answer,diceIndexes:indexes,diceNone:none),
                  onBodyPropertyAnswer:(answer,indexes,none)=>_answer(answer,bodyIndexes:indexes,bodyNone:none),
                  onStrategyJumpAnswer:(answer,jump)=>_answer(answer,strategyJump:jump),
                  onVolumeAnswer:(answer,layers,number)=>_answer(answer,volumeLayers:layers,volumeNumber:number),
                  onLengthConversionAnswer:(answer,relation,number)=>_answer(answer,lengthRelation:relation,lengthNumber:number),
                  onStoryInterpretationAnswer:(answer,meaning,unit)=>_answer(answer,storyMeaning:meaning,storyUnit:unit),
                  onStoryOperationAnswer:(answer,operation)=>_answer(answer,storyOperation:operation),
                  onStoryEquationAnswer:(answer,left,right,operation)=>_answer(answer,storyLeft:left,storyRight:right,storyOperation:operation),
                  onStoryFactsAnswer:(answer,selected)=>_answer(answer,storyFacts:selected),
                  onFactFamilyAnswer:StoryReverseGiven.fromTaskKey(current.key)!=null?(answer,operationCorrect,number)=>_answer(answer,familyOperationCorrect:operationCorrect,familyNumber:number):null,
                  onEstimationAnswer:(answer,a,b,choice)=>_answer(answer,estimationA:a,estimationB:b,estimationChoice:choice),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    key: const ValueKey('touch-switch-keypad'),
                    onPressed: locked
                        ? null
                        : () {
                          setState(() => useTouchInput = false);
                          unawaited(_persistSession());
                        },
                    icon: const Icon(Icons.dialpad_rounded),
                    label: const Text('Lieber eintippen'),
                  ),
                ] else ...[
                  NumberAnswerPad(
                    key: ValueKey('${current.key}:$completed'),
                    maxValue: StoryMultiGiven.inputMax(current.key,current.maxAnswerValue)??(VolumeCuboidGiven.fromTaskKey(current.key)!=null?VolumeCuboidGiven.publicMax:null)??UnitConversionGiven.fromTaskKey(current.key)?.publicMax??current.maxAnswerValue ??
                        widget.controller.effectiveMaxValue,
                    onAnswer: _answer,
                  ),
                  if (_touchInteraction != null)
                    TextButton.icon(
                      key: const ValueKey('touch-switch-interaction'),
                      onPressed: locked
                          ? null
                          : () {
                          setState(() => useTouchInput = true);
                          unawaited(_persistSession());
                        },
                      icon: const Icon(Icons.touch_app_rounded),
                      label: const Text('Mit Finger lösen'),
                    ),
                ],
              ],
          ],
        ),
      ),
    ),
    );
  }
}
