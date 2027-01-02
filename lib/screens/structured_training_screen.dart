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
import '../models/fact_family_given.dart';
import '../widgets/workbook_fact_family.dart';
import '../models/double_half_given.dart';
import '../widgets/workbook_double_half.dart';
import '../widgets/workbook_length_conversion.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/active_response_timer.dart';
import '../models/adaptive_segment.dart';
import '../models/error_diagnosis.dart';
import '../models/guided_method.dart';
import '../models/help_preferences.dart';
import '../models/micro_competency.dart';
import '../models/structured_exercise.dart';
import '../models/training.dart';
import '../models/training_session_progress.dart';
import '../models/touch_interaction.dart';
import '../services/app_controller.dart';
import '../widgets/guided_method_panel.dart';
import '../widgets/independent_step_card.dart';
import '../widgets/number_answer_pad.dart';
import '../widgets/place_value_workbook_table.dart';
import '../widgets/round_completion_dialog.dart';
import '../widgets/touch_answer_interaction.dart';
import '../widgets/workbook_task_panel.dart';
import '../widgets/workbook_text_layout.dart';
import '../widgets/workbook_number_wall.dart';
import '../widgets/workbook_clock_face.dart';
import '../widgets/workbook_task_prompt.dart';
import '../widgets/workbook_money.dart';
import '../models/money_given.dart';
import '../widgets/workbook_task_stimulus.dart';

class StructuredTrainingScreen extends StatefulWidget {
  const StructuredTrainingScreen({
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
  final StructuredExerciseGenerator? exerciseGenerator;

  @override
  State<StructuredTrainingScreen> createState() =>
      _StructuredTrainingScreenState();
}

class _StructuredTrainingScreenState extends State<StructuredTrainingScreen>
    with WidgetsBindingObserver {
  HelpPreferences get _helpPreferences => widget.controller.helpPreferences;
  HelpLevel? get _manualHelpLevel => _helpPreferences.manualStartLevel;
  bool get _helpAvailable => _helpPreferences.enabled;
  TouchInteractionPlan? get _touchInteraction => TouchInteractionPlan.forTask(
        mode: widget.mode,
        taskKey: current.key,
        answer: current.answer,
        maxValue: StoryMultiGiven.inputMax(current.key,current.maxAnswerValue)??UnitConversionGiven.fromTaskKey(current.key)?.publicMax??current.maxAnswerValue ?? widget.controller.effectiveMaxValue,
        wallValues: current.wallValues,
        hiddenWallIndex: current.hiddenWallIndex,
        choices: current.choices,
        clockHour: current.clockHour,
        clockMinute: current.clockMinute,
        answerSuffix: current.answerSuffix,
        targetCompetency: widget.targetCompetency,
      );

  MicroEvidenceSource get _evidenceSource => widget.transferEmphasis
      ? MicroEvidenceSource.transfer
      : widget.reviewEmphasis
          ? MicroEvidenceSource.review
          : MicroEvidenceSource.practice;

  late final StructuredExerciseGenerator generator;
  late StructuredExercise current;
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
  int checkpointIndex = 0;
  final Set<int> checkpointAttempted = <int>{};
  final Map<int, int> checkpointWrongAttempts = <int, int>{};
  bool checkpointLocked = false;
  bool hadCheckpointError = false;
  Future<void>? taskRememberFuture;
  String checkpointFeedback = '';

  bool get _checkpointsComplete =>
      checkpointIndex >= current.checkpoints.length;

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
    generator = widget.exerciseGenerator ?? StructuredExerciseGenerator();
    final saved = widget.exerciseGenerator == null
        ? widget.controller.resumableCoreTrainingSession(
      kind: CoreTrainingKind.structured,
      mode: widget.mode,
      targetTasks: widget.targetTasks,
      targetCompetency: widget.targetCompetency,
      reviewEmphasis: widget.reviewEmphasis,
      transferEmphasis: widget.transferEmphasis,
      fluencyEmphasis: widget.fluencyEmphasis,
      scaffoldFading: widget.scaffoldFading,
      adaptiveLength: widget.adaptiveLength,
            timeLimit: null,
          )
        : null;
    final now = DateTime.now();
    if (saved != null) {
      startedAt = saved.startedAt;
      current = decodeStructuredExercise(saved.currentTask);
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
        unawaited(widget.controller.speak(FactFamilyGiven.openPrompt(current.key,current.prompt)));
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      responseTimer.resume();
      return;
    }
    responseTimer.pause();
    unawaited(_persistSession());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  CoreTrainingSessionProgress _sessionSnapshot({
    bool? taskResolvedOverride,
  }) =>
      CoreTrainingSessionProgress(
        kind: CoreTrainingKind.structured,
        mode: widget.mode,
        targetTasks: widget.targetTasks,
        targetCompetency: widget.targetCompetency,
        reviewEmphasis: widget.reviewEmphasis,
        transferEmphasis: widget.transferEmphasis,
        fluencyEmphasis: widget.fluencyEmphasis,
        scaffoldFading: widget.scaffoldFading,
        adaptiveLength: widget.adaptiveLength,
        gradeLevel: widget.controller.effectiveGradeLevel,
        numberRange: widget.controller.effectiveNumberRange,
        teacherAssignmentActive: widget.controller.hasTeacherAssignment,
        startedAt: startedAt,
        updatedAt: DateTime.now(),
        currentTask: encodeStructuredExercise(current),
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
    unawaited(widget.controller.speak(FactFamilyGiven.openPrompt(current.key,current.prompt)));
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

  StructuredExercise _next() => generator.generate(
        mode: widget.mode,
        maxValue: widget.controller.effectiveMaxValue,
        recentKeys: widget.controller.recentTaskKeys(widget.mode),
        targetCompetency: widget.targetCompetency,
        gradeLevel: widget.controller.effectiveGradeLevel,
        transferEmphasis: widget.transferEmphasis,
      );

  ErrorPattern get _helpPattern =>
      currentErrorPattern ??
      ErrorClassifier.classify(
        mode: widget.mode,
        taskKey: current.key,
        expected: current.answer,
        actual: current.answer,
      ) ??
      ErrorPattern.unknown;

  GuidedMethodGuide get _guide => GuidedMethodFactory.forTask(
        mode: widget.mode,
        taskKey: current.key,
        expected: current.answer,
        preferences: widget.controller.effectiveMethodPreferences,
        targetCompetency: widget.targetCompetency,
      );



  List<GuidedMethodGuide> get _guideAlternatives {
    if (widget.controller.hasTeacherAssignment) {
      return const <GuidedMethodGuide>[];
    }
    return GuidedMethodFactory.alternativesForTask(
      mode: widget.mode,
      taskKey: current.key,
      expected: current.answer,
      preferences: widget.controller.effectiveMethodPreferences,
      targetCompetency: widget.targetCompetency,
    );
  }

  Future<void> _rememberCurrentTaskOnce() {
    final existing = taskRememberFuture;
    if (existing != null) return existing;
    final future = widget.controller.rememberPresentedTask(
      widget.mode,
      current.key,
    );
    taskRememberFuture = future;
    return future;
  }

  Future<void> _answerCheckpoint(int choice) async {
    if (locked ||
        finishing ||
        checkpointLocked ||
        _checkpointsComplete) {
      return;
    }

    final index = checkpointIndex;
    final checkpoint = current.checkpoints[index];
    final correct = choice == checkpoint.correctChoice;
    final firstAttempt = checkpointAttempted.add(index);

    if (firstAttempt) {
      await _persistSession();
      await _rememberCurrentTaskOnce();
      await widget.controller.recordIndependentStepAttempt(
        mode: widget.mode,
        taskKey: current.key,
        stepKey: checkpoint.key,
        competencyId: checkpoint.competencyId,
        correct: correct,
        usedHelp: showHint,
        helpLevel: helpLevel,
        methodKey: activeMethodKey,
        evidenceWeight: checkpoint.evidenceWeight,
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
            : 'Noch nicht. Probier den Schritt noch einmal.';
        if (attempts >= 2 && retryHelp != null) {
          showHint = true;
          if (helpLevel < retryHelp.value) {
            helpLevel = retryHelp.value;
            activeMethodKey = _guide.methodKey;
          }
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
        current.checkpoints.length <= index) {
      return;
    }
    setState(() {
      checkpointIndex += 1;
      checkpointLocked = false;
      checkpointFeedback = '';
    });
    await _persistSession();
  }

  Future<void> _answer(int answer, {int? clockHour, int? clockMinute,String? lengthRelation,int? lengthNumber,List<int>? doubleHalfGroups,bool? familyOperationCorrect,int? familyNumber,Set<int>? storyFacts,int? storyLeft,int? storyRight,String? storyOperation,String? storyMeaning,String? storyUnit}) async {
    if (locked || finishing || !_checkpointsComplete) return;
    final response = responseTimer.elapsed();
    final diagnosedPattern = answer == current.answer
        ? null
        : ErrorClassifier.classify(
            mode: widget.mode,
            taskKey: current.key,
            expected: current.answer,
            actual: answer,
          );
    if (!taskFirstAttemptRecorded) {
      taskFirstAttemptRecorded = true;
      await _persistSession();
      await _rememberCurrentTaskOnce();
      if (!mounted || finishing) return;
      final directStepKey = current.directIndependentStepKey;
      final directStepCompetency = current.directIndependentStepCompetency;
      if (directStepKey != null && directStepCompetency != null) {
        unawaited(
          widget.controller.recordIndependentStepAttempt(
            mode: widget.mode,
            taskKey: current.key,
            stepKey: directStepKey,
            competencyId: directStepCompetency,
            correct: answer == current.answer,
            usedHelp: showHint,
            helpLevel: helpLevel,
            methodKey: activeMethodKey,
            evidenceWeight: 0.35,
          ),
        );
      }
      await widget.controller.recordDiagnosticAttempt(
        mode: widget.mode,
        taskKey: current.key,
        expected: current.answer,
        actual: answer,
        usedHelp: showHint,
        helpLevel: helpLevel,
        methodKey: activeMethodKey,
        source: _evidenceSource,
        responseTime: response,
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
                    mode: widget.mode,
                    taskKey: current.key,
                    expected: current.answer,
                    actual: answer,
                    pattern: diagnosedPattern,
                    observedClockHour: clockHour,
                    observedClockMinute: clockMinute,
                    observedLengthRelation:lengthRelation,observedLengthNumber:lengthNumber,
                    observedDoubleHalfGroups:doubleHalfGroups,
                    observedFamilyOperationCorrect:familyOperationCorrect,observedFamilyNumber:familyNumber,
                    observedStoryFacts:storyFacts,
                    observedStoryLeft:storyLeft,observedStoryRight:storyRight,observedStoryOperation:storyOperation,storyChoices:current.choices,
                    observedStoryMeaning:storyMeaning,observedStoryUnit:storyUnit,
                    clockChoices: current.hasClock ? current.choices : null,
                  ) ?? 'Probier es noch einmal.'
                : 'Probier es noch einmal.';
        showHint = wrongOnCurrent >= 2 && retryHelp != null;
        if (showHint && helpLevel < retryHelp!.value) {
          helpLevel = retryHelp.value;
          activeMethodKey = _guide.methodKey;
        }
      });
      await _persistSession();
      return;
    }

    if (wrongOnCurrent > 0 && helpLevel > 0) {
      await widget.controller.recordMicroSupportResolution(
        mode: widget.mode,
        taskKey: current.key,
        helpLevel: helpLevel,
        methodKey: activeMethodKey,
        source: _evidenceSource,
      );
      if (!mounted || finishing) return;
    }

    locked = true;
    completed += 1;
    segmentUsedHelp = segmentUsedHelp || showHint || helpLevel > 0;
    responseTimes.add(response.inMilliseconds.clamp(0, 30000).toInt());
    if (wrongOnCurrent == 0 && !hadCheckpointError) {
      correctFirstTry += 1;
    }
    if (widget.controller.hapticEnabled) HapticFeedback.lightImpact();
    if (widget.controller.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    setState(() => feedback =
        ['Richtig!', 'Genau!', 'Stimmt!', 'Gut gelöst!'][completed % 4]);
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
      (_) => widget.controller.speak(FactFamilyGiven.openPrompt(current.key,current.prompt)),
    );
  }

  Future<void> _finish({String? adaptiveStopReason}) async {
    if (finishing) return;
    finishing = true;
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
      plusCorrect: 0,
      plusTotal: 0,
      minusCorrect: 0,
      minusTotal: 0,
      averageResponseMs: avg,
      numberRange: widget.controller.effectiveNumberRange,
      gradeLevel: widget.controller.effectiveGradeLevel,
      starsEarned: 0,
      plannedTotal: widget.targetTasks,
      adaptiveStopReason: adaptiveStopReason,
    );
    final rewardReason = widget.controller.rewardReasonForSession(result);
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
    await showRoundCompletionDialog(
      context,
      completed: completed,
      correctFirstTry: correctFirstTry,
      starsEarned: result.starsEarned,
      rewardReason: rewardReason,
      adaptiveNote: adaptiveStopReason,
      learningInsight: learningInsight,
      spokenFeedback: spokenFeedback,
      autoSpeakSpokenFeedback: spokenFeedbackEnabled,
      onSpeakSpokenFeedback: spokenFeedbackEnabled
          ? () => widget.controller.speakRoundFeedback(spokenFeedback)
          : null,
      newBadges: newBadges,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final compactHeight = screenSize.height < 720 && screenSize.width < 600;
    final pagePadding = EdgeInsets.symmetric(
      horizontal: compactHeight ? 16 : 20,
      vertical: compactHeight ? 10 : 20,
    );
    final topGap = compactHeight ? 10.0 : 20.0;
    final visualGap = compactHeight ? 12.0 : 22.0;
    final sectionGap = compactHeight ? 10.0 : 18.0;
    final promptFontSize = widget.mode == TrainingMode.wordProblems
        ? (compactHeight ? 22.0 : 25.0)
        : (compactHeight ? 30.0 : 34.0);
    final clockSize = compactHeight ? 150.0 : 190.0;
    final shapeWidth = compactHeight ? 150.0 : 180.0;
    final shapeHeight = compactHeight ? 120.0 : 145.0;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: workbookToolbarHeight(context, widget.mode.title,
          reservedActions: compactHeight && _helpAvailable && !showHint ? 48 : 0,
        ),
        title: Text(widget.mode.title, maxLines: 4, softWrap: true, overflow: TextOverflow.visible),
        actions: [
          if (compactHeight && _helpAvailable && !showHint)
            IconButton(
              key: const ValueKey('structured-compact-help'),
              tooltip: 'Ich brauche Hilfe',
              onPressed: _showManualHelp,
              icon: const Icon(Icons.lightbulb_outline_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: KeyedSubtree(
          key: ValueKey('structured-training-task:$completed:${current.key}'),
          child: ListView(
            key: const ValueKey('structured-training-scroll'),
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
              SizedBox(height: topGap),
              WorkbookTaskPanel(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: WorkbookTaskPrompt(
                          prompt: FactFamilyGiven.openPrompt(current.key,current.prompt),
                          shortStyle: TextStyle(
                            fontSize: promptFontSize,
                            height: 1.25,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Aufgabe vorlesen',
                        onPressed: () =>
                            widget.controller.speakOnDemand(FactFamilyGiven.openPrompt(current.key,current.prompt)),
                        icon: const Icon(Icons.volume_up_outlined),
                      ),
                    ],
                  ),
                  if (current.hasRepresentationVisual) ...[
                    SizedBox(height: visualGap),
                    _RepresentationVisual(exercise: current),
                  ],
                  if (current.isNumberWall &&
                      (!_checkpointsComplete ||
                          !useTouchInput ||
                          _touchInteraction == null)) ...[
                    SizedBox(height: visualGap),
                    WorkbookNumberWall(
                      values: current.wallValues!,
                      hiddenIndex: current.hiddenWallIndex!,
                    ),
                  ],
                  if (current.hasClock) ...[
                    SizedBox(height: visualGap),
                    WorkbookClockFace(
                      hour: current.clockHour,
                      minute: current.clockMinute,
                      preferredDiameter: clockSize,
                    ),
                  ],
                  if (current.shape != null) ...[
                    SizedBox(height: visualGap),
                    WorkbookShapeVisual(
                      shape: current.shape!,
                      width: shapeWidth,
                      height: shapeHeight,
                    ),
                  ],
                  if (DoubleHalfGiven.fromTaskKey(current.key) case final pair?)
                    if (!(_checkpointsComplete&&useTouchInput&&(_touchInteraction?.kind==TouchInteractionKind.equalGroupsBuilder||_touchInteraction?.kind==TouchInteractionKind.divisionGroupsBuilder))) ...[
                      SizedBox(height:visualGap),WorkbookDoubleHalf(given:pair,showFields:_checkpointsComplete),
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
                  if (StoryDifferenceGiven.fromTaskKey(current.key) case final comparison?)
                    if(!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.storyDifferenceGap)) ...[
                    SizedBox(height:visualGap),WorkbookStoryDifference(key:const ValueKey('workbook-given-story-difference'),given:comparison),
                  ],
                  if (FactFamilyGiven.fromTaskKey(current.key) case final family?)
                    if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.inverseFamilyMachine)) ...[
                      SizedBox(height:visualGap),WorkbookFactFamily(given:family),
                    ],
                  if (UnitConversionGiven.fromTaskKey(current.key) case final length?)
                    if (!(_checkpointsComplete&&useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.unitConversionMachine)) ...[
                      SizedBox(height:visualGap),WorkbookUnitConversion.forGiven(given:length),
                    ],
                  if (MoneyGiven.fromTaskKey(current.key) case final givens?) ...[
                    SizedBox(height: sectionGap),
                    WorkbookMoneyGivens(givens: givens),
                  ] else if (current.hasMoneyVisual && current.mode != TrainingMode.money) ...[
                    SizedBox(height: sectionGap),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: current.moneyPartsCents!
                          .map((value) => WorkbookMoneyPiece(
                            value: value >= 100 && value % 100 == 0 ? value ~/ 100 : value,
                            unit: value >= 100 && value % 100 == 0 ? '€' : 'ct',
                          )).toList(),
                    ),
                  ],
                ],
              ),
              if (current.hasCheckpoints && !_checkpointsComplete) ...[
                SizedBox(height: sectionGap),
                IndependentStepCard(
                  question: current.checkpoints[checkpointIndex].question,
                  choices: current.checkpoints[checkpointIndex].choices,
                  index: checkpointIndex,
                  total: current.checkpoints.length,
                  feedback: checkpointFeedback,
                  locked: checkpointLocked,
                  onChoice: _answerCheckpoint,
                ),
              ],
              SizedBox(height: sectionGap),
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
                  moneyGivensVisible: MoneyGiven.fromTaskKey(current.key) != null,
                  tenBridgeGivenVisible:StoryCalculationGiven.fromTaskKey(current.key)!=null||StoryOperationGiven.fromTaskKey(current.key)!=null||StoryInterpretGiven.fromTaskKey(current.key)!=null||StoryEquationGiven.fromTaskKey(current.key)!=null||StoryMultiGiven.fromTaskKey(current.key)!=null||StoryIrrelevantGiven.fromTaskKey(current.key)!=null||StoryReverseGiven.fromTaskKey(current.key)!=null||StoryDifferenceGiven.fromTaskKey(current.key)!=null,
                  onStepAttempt: (step, correct) =>
                      widget.controller.recordGuidedStepAttempt(
                        mode: widget.mode,
                        taskKey: current.key,
                        methodKey: activeMethodKey ?? _guide.methodKey,
                        stepKey: step.evidenceKey!,
                        competencyId: step.evidenceCompetency!,
                        correct: correct,
                        evidenceWeight: step.evidenceWeight,
                      ),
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
              ] else if (_helpAvailable && !compactHeight) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _showManualHelp,
                  icon: const Icon(Icons.lightbulb_outline_rounded),
                  label: const Text('Ich brauche Hilfe'),
                ),
              ],
              SizedBox(height: sectionGap),
              if (!_checkpointsComplete)
                const SizedBox.shrink()
              else if (useTouchInput && _touchInteraction != null) ...[
                if (current.answerSuffix != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Antwort in ${current.answerSuffix}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                TouchAnswerInteraction(
                  key: ValueKey('touch:${current.key}:$completed'),
                  plan: _touchInteraction!,
                  locked: locked,
                  onAnswer: _answer,
                  onClockAnswer: (answer, hour, minute) => _answer(
                    answer, clockHour: hour, clockMinute: minute,
                  ),
                  onLengthConversionAnswer:(answer,relation,number)=>_answer(answer,lengthRelation:relation,lengthNumber:number),
                  onDoubleHalfAnswer:(answer,groups)=>_answer(answer,doubleHalfGroups:groups),
                  onStoryInterpretationAnswer:(answer,meaning,unit)=>_answer(answer,storyMeaning:meaning,storyUnit:unit),
                  onStoryOperationAnswer:(answer,operation)=>_answer(answer,storyOperation:operation),
                  onStoryEquationAnswer:(answer,left,right,operation)=>_answer(answer,storyLeft:left,storyRight:right,storyOperation:operation),
                  onStoryFactsAnswer:(answer,selected)=>_answer(answer,storyFacts:selected),
                  onFactFamilyAnswer:(answer,operationCorrect,number)=>_answer(answer,familyOperationCorrect:operationCorrect,familyNumber:number),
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
                  icon: Icon(
                    current.usesChoices
                        ? Icons.checklist_rounded
                        : Icons.dialpad_rounded,
                  ),
                  label: Text(
                    current.usesChoices ? 'Lieber auswählen' : 'Lieber eintippen',
                  ),
                ),
              ] else if (current.usesChoices) ...[
                ...List.generate(
                  current.choices!.length,
                  (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: FilledButton.tonal(
                      onPressed: locked ? null : () => _answer(index),
                      child: Text(StoryIrrelevantGiven.choiceLabel(current.key,current.choices!,index)),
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
                NumberAnswerPad(
                  key: ValueKey('${current.key}:$completed'),
                  maxValue: StoryMultiGiven.inputMax(current.key,current.maxAnswerValue)??UnitConversionGiven.fromTaskKey(current.key)?.publicMax??current.maxAnswerValue ??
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
          ),
        ),
      ),
    );
  }
}

class _RepresentationVisual extends StatelessWidget {
  const _RepresentationVisual({required this.exercise});

  final StructuredExercise exercise;

  @override
  Widget build(BuildContext context) => switch (exercise.representation!) {
        ExerciseRepresentation.placeValue => _PlaceValueVisual(
            number: exercise.representationA!,
          ),
        ExerciseRepresentation.equalGroups => _EqualGroupsVisual(
            groups: exercise.representationA!,
            each: exercise.representationB!,
          ),
      };
}

class _PlaceValueVisual extends StatelessWidget {
  const _PlaceValueVisual({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final places = <int>[1];
    while (places.last * 10 <= number) {
      places.add(places.last * 10);
    }

    return Semantics(
      label: 'Stellenwertdarstellung für eine Zahl',
      child: PlaceValueWorkbookTable(
        key: const ValueKey('structured-place-value-table'),
        minColumnWidth: 44,
        columns: [
          for (final place in places.reversed)
            PlaceValueWorkbookColumn(
              place: place,
              content: Text(
                '${(number ~/ place) % 10}',
                key: ValueKey('structured-place-value-digit-$place'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EqualGroupsVisual extends StatelessWidget {
  const _EqualGroupsVisual({
    required this.groups,
    required this.each,
  });

  final int groups;
  final int each;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$groups gleich große Gruppen mit je $each Punkten',
        child: Center(
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: List.generate(
              groups,
              (_) => Container(
                width: 76,
                constraints: const BoxConstraints(minHeight: 62),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  color:
                      Theme.of(context).colorScheme.secondaryContainer,
                ),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 5,
                  runSpacing: 5,
                  children: List.generate(
                    each,
                    (_) => Icon(
                      Icons.circle,
                      size: 13,
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
