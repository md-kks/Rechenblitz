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
import '../widgets/workbook_story_reverse.dart';
import '../widgets/workbook_story_difference.dart';
import '../models/length_conversion_given.dart';
import '../models/multiplicative_parts_given.dart';
import '../models/direct_regroup_given.dart';
import '../models/math_fact.dart';
import '../models/arithmetic_strategy.dart';
import '../models/strategy_anchor_given.dart';
import '../models/body_property_given.dart';
import '../models/mental_chunks_given.dart';
import '../widgets/workbook_ten_bridge.dart';
import '../widgets/workbook_direct_hundred.dart';
import '../widgets/workbook_basic_groups.dart';
import '../models/estimation_given.dart';
import '../widgets/workbook_estimation_sheet.dart';
import '../models/fact_family_given.dart';
import '../models/experiment_comparison_given.dart';
import '../widgets/workbook_experiment_tally.dart';
import '../models/volume_cuboid_given.dart';
import '../models/probability_bag_given.dart';
import '../widgets/workbook_probability_bag.dart';
import '../models/measure_fraction_given.dart';
import '../models/geometry_candidate.dart';
import '../widgets/workbook_geometry.dart';
import '../widgets/workbook_money.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/error_diagnosis.dart';
import '../models/guided_method.dart';
import '../models/micro_competency.dart';
import '../models/remediation_path.dart';
import '../models/support_session_progress.dart';
import '../models/training.dart';
import '../models/touch_interaction.dart';
import '../services/app_controller.dart';
import '../widgets/learning_visual_aid.dart';
import '../widgets/number_answer_pad.dart';
import '../widgets/touch_answer_interaction.dart';
import '../widgets/workbook_task_panel.dart';
import '../widgets/workbook_task_prompt.dart';
import '../widgets/workbook_task_stimulus.dart';

class RemediationScreen extends StatefulWidget {
  const RemediationScreen({
    super.key,
    required this.controller,
    required this.pattern,
    required this.preferredMode,
  });

  final AppController controller;
  final ErrorPattern pattern;
  final TrainingMode preferredMode;

  @override
  State<RemediationScreen> createState() => _RemediationScreenState();
}

class _RemediationScreenState extends State<RemediationScreen> {
  final ScrollController _scrollController = ScrollController();
  late final bool reviewOnly;
  late final RemediationPlan plan;
  int index = 0;
  int wrongOnCurrent = 0;
  int checkCorrect = 0;
  int checkTotal = 0;
  bool locked = false;
  bool submitting = false;
  bool firstAttemptRecorded = false;
  bool resumedFromDraft = false;
  bool finishing = false;
  bool showHint = false;
  bool useTouchInput = true;
  String feedback = '';

  RemediationTask get current => plan.tasks[index];

  TouchInteractionPlan? get _touchInteraction => TouchInteractionPlan.forTask(
    mode: current.mode,
    taskKey: current.sourceTaskKey,
    answer: current.answer,
    maxValue: StoryMultiGiven.inputMax(current.sourceTaskKey,current.maxAnswerValue)??(VolumeCuboidGiven.fromTaskKey(current.sourceTaskKey)!=null?VolumeCuboidGiven.publicMax:null)??UnitConversionGiven.fromTaskKey(current.sourceTaskKey)?.publicMax??current.maxAnswerValue,
    wallValues: current.wallValues,
    hiddenWallIndex: current.hiddenWallIndex,
    choices: current.choices,
    clockHour: current.clockHour,
    clockMinute: current.clockMinute,
    answerSuffix: current.answerSuffix,
        cubeNetGiven:current.cubeNetGiven,
    // This screen has no independent inverse-operation checkpoint for a
    // numerical family task. Never pretend that the operation was checked.
    targetCompetency: FactFamilyGiven.fromTaskKey(current.sourceTaskKey)!=null||PlausibilityGiven.fromTaskKey(current.sourceTaskKey)!=null||MentalChunksGiven.fromTaskKey(current.sourceTaskKey)!=null
      ? null : current.effectiveTargetCompetency,
  );

  GuidedMethodGuide get _guide => GuidedMethodFactory.forTask(
    mode: current.mode,
    taskKey: current.sourceTaskKey,
    expected: current.answer,
    preferences: widget.controller.effectiveMethodPreferences,
    targetCompetency: current.effectiveTargetCompetency,
  );

  int get _currentHelpLevel => switch (current.stage) {
    RemediationStage.guided => HelpLevel.guided.value,
    RemediationStage.supported => HelpLevel.visual.value,
    RemediationStage.transfer || RemediationStage.check =>
      showHint ? HelpLevel.nudge.value : HelpLevel.none.value,
  };

  @override
  void initState() {
    super.initState();
    reviewOnly = widget.controller.remediationReviewOnly(widget.pattern);
    final saved = widget.controller.resumableRemediationSession(
      pattern: widget.pattern,
      mode: widget.preferredMode,
      reviewOnly: reviewOnly,
    );
    final pendingFinish = saved != null && saved.index >= saved.tasks.length;
    if (saved != null) {
      plan = RemediationPlan(
        pattern: widget.pattern,
        mode: widget.preferredMode,
        tasks: saved.tasks,
      );
      index = pendingFinish ? saved.tasks.length - 1 : saved.index;
      wrongOnCurrent = saved.wrongOnCurrent;
      firstAttemptRecorded = saved.firstAttemptRecorded;
      checkCorrect = saved.checkCorrect;
      checkTotal = saved.checkTotal;
      showHint = saved.showHint;
      resumedFromDraft = true;
      locked = pendingFinish;
    } else {
      plan = RemediationGenerator().generate(
        pattern: widget.pattern,
        preferredMode: widget.preferredMode,
        grade: widget.controller.gradeLevel,
        range: widget.controller.numberRange,
        methods: widget.controller.effectiveMethodPreferences,
        reviewOnly: reviewOnly,
      );
      unawaited(_persistSession());
    }
    _scheduleCurrentTask();
    if (saved == null) {
      unawaited(
        widget.controller.startRemediation(
          widget.pattern,
          reviewOnly: reviewOnly,
        ),
      );
    }
    if (pendingFinish) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_finish());
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleCurrentTask({bool resetViewport = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (resetViewport) _resetViewportToStart();
      unawaited(widget.controller.speak(FactFamilyGiven.openPrompt(current.sourceTaskKey,BodyPropertyGiven.openPrompt(current.sourceTaskKey,EstimationGiven.openPrompt(current.sourceTaskKey,StrategyAnchorGiven.openPrompt(current.sourceTaskKey,current.prompt))))));
    });
  }

  void _resetViewportToStart() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(_scrollController.position.minScrollExtent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.minScrollExtent);
    });
  }

  RemediationSessionProgress _sessionSnapshot({
    int? indexOverride,
    int? wrongOnCurrentOverride,
    bool? firstAttemptRecordedOverride,
    bool? showHintOverride,
  }) => RemediationSessionProgress(
    pattern: widget.pattern,
    mode: widget.preferredMode,
    gradeLevel: widget.controller.gradeLevel,
    numberRange: widget.controller.numberRange,
    reviewOnly: reviewOnly,
    tasks: plan.tasks,
    index: indexOverride ?? index,
    wrongOnCurrent: wrongOnCurrentOverride ?? wrongOnCurrent,
    firstAttemptRecorded: firstAttemptRecordedOverride ?? firstAttemptRecorded,
    checkCorrect: checkCorrect,
    checkTotal: checkTotal,
    showHint: showHintOverride ?? showHint,
    updatedAt: DateTime.now(),
  );

  Future<void> _persistSession({
    int? indexOverride,
    int? wrongOnCurrentOverride,
    bool? firstAttemptRecordedOverride,
    bool? showHintOverride,
  }) => widget.controller.saveRemediationSession(
    _sessionSnapshot(
      indexOverride: indexOverride,
      wrongOnCurrentOverride: wrongOnCurrentOverride,
      firstAttemptRecordedOverride: firstAttemptRecordedOverride,
      showHintOverride: showHintOverride,
    ),
  );

  void _revealHint() {
    if (showHint) return;
    setState(() => showHint = true);
    unawaited(_persistSession());
  }

  void _recordMultiplicativeStep(TouchProcessStepAttempt attempt){
    final parts=MultiplicativePartsGiven.fromTaskKey(current.sourceTaskKey);
    final regroup=DirectRegroupGiven.fromTaskKey(current.sourceTaskKey);
    final direct=MentalChunksGiven.fromDirectTaskKey(current.sourceTaskKey);
    if(parts==null&&regroup==null&&direct==null)return;
    final fact=regroup?.fact??(direct!=null?MathFact(a:direct.start,b:direct.operand,operation:direct.subtract?MathOperation.minus:MathOperation.plus):MathFact(a:parts!.source,b:parts.factor,operation:parts.divide?MathOperation.divide:MathOperation.multiply));
    final competency=MicroCompetencyCatalog.competencyForArithmeticFamily(ArithmeticStrategy.familyFor(fact));
    if(competency==null)return;
    if(!attempt.correct){wrongOnCurrent++;unawaited(_persistSession());}
    unawaited(widget.controller.recordIndependentStepAttempt(mode:current.mode,
      taskKey:'${current.taskKey}:process:${attempt.detailKey}',stepKey:attempt.stepKey,competencyId:competency,
      correct:attempt.correct,usedHelp:_currentHelpLevel>0,helpLevel:_currentHelpLevel,methodKey:_guide.methodKey,
      evidenceWeight:attempt.evidenceWeight));
  }

  Future<void> _answer(int answer, {int? clockHour, int? clockMinute, int? partSize, int? markedCount,int? measureChoice,int? measureMarkedCount,int? relativePercent,Set<int>? diceIndexes,bool? diceNone,Set<int>? bodyIndexes,bool? bodyNone,int? strategyJump,int? volumeLayers,int? volumeNumber,List<int>? doubleHalfGroups,bool? familyOperationCorrect,int? familyNumber,Set<int>? storyFacts,int? storyLeft,int? storyRight,String? storyOperation,String? storyMeaning,String? storyUnit,String? lengthRelation,int? lengthNumber,int? estimationA,int? estimationB,int? estimationChoice}) async {
    if (locked || submitting || finishing) return;
    final answeredIndex = index;
    final answeredTask = current;
    setState(() => submitting = true);

    try {
      if (!firstAttemptRecorded) {
        firstAttemptRecorded = true;
        await _persistSession();
        await widget.controller.recordDiagnosticAttempt(
          mode: answeredTask.mode,
          taskKey: answeredTask.taskKey,
          expected: answeredTask.answer,
          actual: answer,
          usedHelp: _currentHelpLevel > 0,
          helpLevel: _currentHelpLevel,
          methodKey: _guide.methodKey,
          source: MicroEvidenceSource.remediation,
        );
      }
    } catch (_) {
      if (mounted && index == answeredIndex) {
        setState(() => submitting = false);
      }
      rethrow;
    }

    if (!mounted || finishing || index != answeredIndex) return;

    if (answer != answeredTask.answer) {
      wrongOnCurrent += 1;
      setState(() {
        submitting = false;
        feedback = wrongOnCurrent == 1
            ? ErrorClassifier.firstResponseHintForAttempt(
                mode: answeredTask.mode,
                taskKey: answeredTask.sourceTaskKey,
                expected: answeredTask.answer,
                actual: answer,
                pattern: widget.pattern,
                observedClockHour: clockHour,
                observedClockMinute: clockMinute,
                clockChoices: answeredTask.clockHour != null ? answeredTask.choices : null,
                geometryChoices:answeredTask.choices,
                fractionPartSize: partSize,
                fractionMarkedCount: markedCount,
                measureFractionChoices:answeredTask.choices,
                observedMeasureChoice:measureChoice,
                observedMeasureMarkedCount:measureMarkedCount,
                observedRelativePercent:relativePercent,
                    observedDiceIndexes:diceIndexes,observedDiceNone:diceNone,
                    observedBodyIndexes:bodyIndexes,observedBodyNone:bodyNone,
                    observedStrategyJump:strategyJump,strategyChoices:answeredTask.choices,
                    observedVolumeLayers:volumeLayers,observedVolumeNumber:volumeNumber,
                    observedDoubleHalfGroups:doubleHalfGroups,
                    observedFamilyOperationCorrect:familyOperationCorrect,observedFamilyNumber:familyNumber,
                    observedStoryFacts:storyFacts,
                    observedStoryLeft:storyLeft,observedStoryRight:storyRight,observedStoryOperation:storyOperation,storyChoices:current.choices,
                    observedStoryMeaning:storyMeaning,observedStoryUnit:storyUnit,
                relativeFrequencyChoices:answeredTask.choices,
                probabilityBagChoices:answeredTask.choices,
                 probabilityExperimentChoices:answeredTask.choices,
                 observedEstimationA:estimationA,observedEstimationB:estimationB,observedEstimationChoice:estimationChoice,
                 estimationChoices:answeredTask.choices,
                observedLengthRelation:lengthRelation,observedLengthNumber:lengthNumber,
              ) ?? widget.pattern.firstResponseHint
            : 'Nutze den Hinweis und probiere es noch einmal.';
        showHint = true;
      });
      await _persistSession();
      return;
    }

    locked = true;
    if (current.stage == RemediationStage.check) {
      checkTotal += 1;
      if (wrongOnCurrent == 0) checkCorrect += 1;
    }

    if (widget.controller.hapticEnabled) HapticFeedback.lightImpact();
    if (widget.controller.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }

    setState(() {
      submitting = false;
      feedback = wrongOnCurrent == 0
          ? 'Richtig – der Rechenweg sitzt.'
          : 'Geschafft. Der richtige Weg ist jetzt klar.';
    });

    final nextIndex = index + 1;
    await _persistSession(
      indexOverride: nextIndex,
      wrongOnCurrentOverride: 0,
      firstAttemptRecordedOverride: false,
      showHintOverride: false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted || finishing) return;

    if (nextIndex >= plan.tasks.length) {
      await _finish();
      return;
    }

    setState(() {
      index = nextIndex;
      wrongOnCurrent = 0;
      firstAttemptRecorded = false;
      locked = false;
      showHint = false;
      useTouchInput = true;
      feedback = '';
    });
    _scheduleCurrentTask(resetViewport: true);
  }

  Future<void> _finish() async {
    if (finishing) return;
    finishing = true;
    final progress = await widget.controller.completeRemediation(
      widget.pattern,
      checkCorrect: checkCorrect,
      checkTotal: checkTotal,
      reviewOnly: reviewOnly,
    );
    await widget.controller.clearRemediationSession();

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
          progress.status == RemediationStatus.stable
              ? 'Geschafft!'
              : progress.status == RemediationStatus.improved
              ? 'Das wird sicherer'
              : 'Wir üben weiter',
        ),
        content: Text(
          '$checkCorrect von $checkTotal Aufgaben direkt richtig.\n\n'
          '${switch (progress.status) {
            RemediationStatus.stable => 'Das klappt jetzt sicher. Wir üben später wieder ganz normal weiter.',
            RemediationStatus.improved => 'Das hat schon besser geklappt. Wir schauen später noch einmal kurz danach.',
            RemediationStatus.recurring => 'Dieser Schritt braucht noch etwas Übung. Rechenblitz zeigt ihn dir später wieder.',
            RemediationStatus.inProgress => 'Wir machen beim nächsten Mal hier weiter.',
          }}',
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text('Fertig'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = current.stage;
    final progress = (index + 1) / plan.tasks.length;
    final stimulus = WorkbookTaskStimulus.forTask(
      arithmeticMode:current.mode,
      taskKey: current.sourceTaskKey,
      clockHour: current.clockHour,
      clockMinute: current.clockMinute,
      wallValues: current.wallValues,
      hiddenWallIndex: current.hiddenWallIndex,
      cubeNetGiven:current.cubeNetGiven,
      activeTouch: useTouchInput ? _touchInteraction?.kind : null,
    );
    final autoHint =
        stage == RemediationStage.guided || stage == RemediationStage.supported;

    return Scaffold(
      appBar: AppBar(
        title: Text(reviewOnly ? 'Kurze Kontrolle' : 'Knacknuss üben'),
      ),
      body: SafeArea(
        child: ListView(
          key: const ValueKey('remediation-scroll'),
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(99),
            ),
            const SizedBox(height: 8),
            Text(
              resumedFromDraft
                  ? 'Aufgabe ${index + 1} von ${plan.tasks.length} · fortgesetzt'
                  : 'Aufgabe ${index + 1} von ${plan.tasks.length}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Text(
              _stageTitle(stage),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Heute üben wir: ${widget.pattern.label}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            WorkbookTaskPanel(
              children: [
                WorkbookTaskPrompt(
                  prompt: FactFamilyGiven.openPrompt(current.sourceTaskKey,GeometryCandidate.clarifyPrompt(current.sourceTaskKey,BodyPropertyGiven.openPrompt(current.sourceTaskKey,EstimationGiven.openPrompt(current.sourceTaskKey,StrategyAnchorGiven.openPrompt(current.sourceTaskKey,current.prompt))))),
                  shortStyle: const TextStyle(fontSize: 30, height: 1.3, fontWeight: FontWeight.w800),
                ),
                if (stimulus != null) ...[
                  const SizedBox(height: 12),
                  stimulus,
                ],
              ],
            ),
            if (current.answerSuffix != null) ...[
              const SizedBox(height: 8),
              Text(
                'Antwort in ${current.answerSuffix}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 12),
            if (autoHint || showHint) ...[
              LearningVisualAid(
                pattern: widget.pattern,
                taskKey: current.sourceTaskKey,
                expected: current.answer,
                methodKey: _guide.methodKey,
                moneyGivensVisible: stimulus is WorkbookMoneyGivens,
                tenBridgeGivenVisible:stimulus is WorkbookTenBridge||stimulus is WorkbookDirectHundred||stimulus is WorkbookBasicGroups||stimulus is WorkbookStoryDifference||stimulus is WorkbookStoryReverse||stimulus is WorkbookStoryFacts||stimulus is WorkbookStoryMulti||stimulus is WorkbookStoryEquation||stimulus is WorkbookStoryInterpret||stimulus is WorkbookStoryOperation||stimulus is WorkbookStoryCalculation||(useTouchInput&&(_touchInteraction?.kind==TouchInteractionKind.storyDifferenceGap||(_touchInteraction?.kind==TouchInteractionKind.storyOperationRelation&&StoryOperationGiven.fromTaskKey(current.sourceTaskKey)!=null)||(_touchInteraction?.kind==TouchInteractionKind.storyInterpretationBuilder&&StoryInterpretGiven.fromTaskKey(current.sourceTaskKey)!=null)||(_touchInteraction?.kind==TouchInteractionKind.storyEquationBuilder&&StoryEquationGiven.fromTaskKey(current.sourceTaskKey)!=null)||(_touchInteraction?.kind==TouchInteractionKind.storyRelevantFacts&&StoryIrrelevantGiven.fromTaskKey(current.sourceTaskKey)!=null)||(_touchInteraction?.kind==TouchInteractionKind.inverseFamilyMachine&&current.sourceTaskKey.startsWith('story:transfer:reverse:')))),
                estimationGivensVisible:EstimationGiven.forRoundingTask(current.sourceTaskKey)!=null &&
                  (stimulus is WorkbookEstimationSheet||(useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.estimationRounding)),
                experimentGivensVisible:ExperimentComparisonGiven.fromTaskKey(current.sourceTaskKey)!=null &&
                  (stimulus is WorkbookExperimentTally || (useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.probabilityExperimentComparison)),
                bagGivensVisible: ProbabilityBagGiven.fromTaskKey(current.sourceTaskKey)!=null &&
                    (stimulus is WorkbookProbabilityBag || (useTouchInput&&_touchInteraction?.kind==TouchInteractionKind.probabilityBagComparison)),
              ),
              const SizedBox(height: 10),
              _HintCard(text: StoryOperationGiven.fromTaskKey(current.sourceTaskKey)!=null ? 'Prüfe, was bekannt ist, was mit den Mengen geschieht und was gesucht wird. Wähle das Zeichen selbst.' : UnitConversionGiven.fromTaskKey(current.sourceTaskKey)!=null ? 'Verfolge die Einheitenstufen und berechne jede offene Zahl selbst.' : MeasureFractionGiven.fromTaskKey(current.sourceTaskKey)==null ? current.hint : 'Teile die ganze Größe in vier gleich große Viertel. Bestimme den Wert eines Viertels und nimm den gefragten Anteil.'),
            ],
            if (!autoHint && !showHint && stage != RemediationStage.check)
              TextButton.icon(
                onPressed: _revealHint,
                icon: const Icon(Icons.lightbulb_outline_rounded),
                label: const Text('Hinweis anzeigen'),
              ),
            if (stage == RemediationStage.check && !showHint)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.visibility_outlined),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('Probier diese Aufgabe zuerst ohne Hilfe.'),
                      ),
                    ],
                  ),
                ),
              ),
            if (feedback.isNotEmpty) ...[
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Text(
                  feedback,
                  key: ValueKey(feedback),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 10),
            ] else
              const SizedBox(height: 6),
            if (useTouchInput && _touchInteraction != null) ...[
              TouchAnswerInteraction(
                key: ValueKey('remediation-touch:$index:${current.taskKey}'),
                plan: _touchInteraction!,
                locked: locked || submitting,
                onAnswer: _answer,
                onProcessStepAttempt:_recordMultiplicativeStep,
                onClockAnswer: (answer, hour, minute) => _answer(answer, clockHour: hour, clockMinute: minute),
                onFractionAnswer: (answer, size, count) => _answer(answer, partSize: size, markedCount: count),
                onFractionMeasureAnswer:(answer,count,choice)=>_answer(answer,measureMarkedCount:count,measureChoice:choice),
                onRelativeFrequencyAnswer:(answer,percent)=>_answer(answer,relativePercent:percent),
                  onDiceOutcomeAnswer:(answer,indexes,none)=>_answer(answer,diceIndexes:indexes,diceNone:none),
                  onBodyPropertyAnswer:(answer,indexes,none)=>_answer(answer,bodyIndexes:indexes,bodyNone:none),
                  onStrategyJumpAnswer:(answer,jump)=>_answer(answer,strategyJump:jump),
                  onVolumeAnswer:(answer,layers,number)=>_answer(answer,volumeLayers:layers,volumeNumber:number),
                  onDoubleHalfAnswer:(answer,groups)=>_answer(answer,doubleHalfGroups:groups),
                  onStoryInterpretationAnswer:(answer,meaning,unit)=>_answer(answer,storyMeaning:meaning,storyUnit:unit),
                  onStoryOperationAnswer:(answer,operation)=>_answer(answer,storyOperation:operation),
                  onStoryEquationAnswer:(answer,left,right,operation)=>_answer(answer,storyLeft:left,storyRight:right,storyOperation:operation),
                  onStoryFactsAnswer:(answer,selected)=>_answer(answer,storyFacts:selected),
                  onFactFamilyAnswer:(answer,operationCorrect,number)=>_answer(answer,familyOperationCorrect:operationCorrect,familyNumber:number),
                onLengthConversionAnswer:(answer,relation,number)=>_answer(answer,lengthRelation:relation,lengthNumber:number),
                  onEstimationAnswer:(answer,a,b,choice)=>_answer(answer,estimationA:a,estimationB:b,estimationChoice:choice),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                key: const ValueKey('remediation-touch-switch-classic'),
                onPressed: locked || submitting
                    ? null
                    : () => setState(() => useTouchInput = false),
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
                (choiceIndex) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FilledButton.tonal(
                    onPressed: locked || submitting
                        ? null
                        : () => _answer(choiceIndex),
                    child: WorkbookGeometryChoiceContent(taskKey:current.sourceTaskKey,label:StoryIrrelevantGiven.choiceLabel(current.sourceTaskKey,current.choices!,choiceIndex)),
                  ),
                ),
              ),
              if (_touchInteraction != null)
                TextButton.icon(
                  key: const ValueKey('remediation-touch-switch-interaction'),
                  onPressed: locked || submitting
                      ? null
                      : () => setState(() => useTouchInput = true),
                  icon: const Icon(Icons.touch_app_rounded),
                  label: const Text('Mit Finger lösen'),
                ),
            ] else ...[
              NumberAnswerPad(
                key: ValueKey('remediation:$index:${current.taskKey}'),
                maxValue: StoryMultiGiven.inputMax(current.sourceTaskKey,current.maxAnswerValue)??(VolumeCuboidGiven.fromTaskKey(current.sourceTaskKey)!=null?VolumeCuboidGiven.publicMax:null)??UnitConversionGiven.fromTaskKey(current.sourceTaskKey)?.publicMax??current.maxAnswerValue,
                onAnswer: _answer,
              ),
              if (_touchInteraction != null)
                TextButton.icon(
                  key: const ValueKey('remediation-touch-switch-interaction'),
                  onPressed: locked || submitting
                      ? null
                      : () => setState(() => useTouchInput = true),
                  icon: const Icon(Icons.touch_app_rounded),
                  label: const Text('Mit Finger lösen'),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _stageTitle(RemediationStage stage) => switch (stage) {
    RemediationStage.guided => 'Wir lösen das zusammen',
    RemediationStage.supported => 'Ein Hinweis hilft dir',
    RemediationStage.transfer => 'Jetzt probierst du es selbst',
    RemediationStage.check => 'Ohne Hilfe probieren',
  };
}

class _HintCard extends StatelessWidget {
  const _HintCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.route_rounded),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    ),
  );
}
