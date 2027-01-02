import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../../../core/grade_level.dart';
import '../../../models/active_response_timer.dart';
import '../german_answer_feedback.dart';
import '../german_choice_presentation.dart';
import '../german_competency.dart';
import '../german_plural_umlaut_evidence.dart';
import '../german_verb_person_evidence.dart';
import '../german_strong_participle_evidence.dart';
import '../german_coded_sequence_presentation.dart';
import '../german_compound_error.dart';
import '../german_basic_word_workbook.dart';
import '../german_alphabetical_workbook.dart';
import '../german_sentence_order_workbook.dart';
import '../german_sequence_workbook.dart';
import '../german_listening_order_workbook.dart';
import '../german_listening_choice_workbook.dart';
import '../german_writing_workbook.dart';
import '../german_rule_choice_workbook.dart';
import '../german_direct_speech_template.dart';
import '../german_spelling_transform.dart';
import '../german_verb_gap.dart';
import '../german_competency_catalog.dart';
import '../german_learning_domain.dart';
import '../german_mistake_kind.dart';
import '../german_round_draft.dart';
import '../german_round_feedback.dart';
import '../german_session.dart';
import '../german_support_catalog.dart';
import '../german_task.dart';
import '../widgets/german_workbook_picture.dart';

typedef GermanSpeak = Future<void> Function(String text);
typedef GermanNow = DateTime Function();
typedef GermanSessionComplete = void Function(GermanSessionResult result);
typedef GermanDraftChanged = void Function(GermanRoundDraft draft);

class GermanTrainingScreen extends StatefulWidget {
  const GermanTrainingScreen({
    super.key,
    required this.gradeLevel,
    required this.tasks,
    required this.speak,
    this.autoSpeak,
    this.readAloudEnabled = false,
    this.speakCompletion = false,
    this.sessionKind = GermanSessionKind.practice,
    this.supportEnabled = true,
    this.now = DateTime.now,
    this.draft,
    this.onDraftChanged,
    this.onComplete,
  }) : assert(tasks.length > 0);

  final GradeLevel gradeLevel;
  final List<GermanTask> tasks;
  final GermanSpeak speak;
  final GermanSpeak? autoSpeak;
  final bool readAloudEnabled;
  final bool speakCompletion;
  final GermanSessionKind sessionKind;
  final bool supportEnabled;
  final GermanNow now;
  final GermanRoundDraft? draft;
  final GermanDraftChanged? onDraftChanged;
  final GermanSessionComplete? onComplete;

  @override
  State<GermanTrainingScreen> createState() => _GermanTrainingScreenState();
}

class _GermanTrainingScreenState extends State<GermanTrainingScreen>
    with WidgetsBindingObserver {
  final TextEditingController _answerController = TextEditingController();
  final List<GermanTaskResult> _results = <GermanTaskResult>[];
  final List<String> _orderedWords = <String>[];
  Timer? _draftDebounce;

  late final DateTime _startedAt;
  late final ActiveResponseTimer _responseTimer;
  int _index = 0;
  int _incorrectAttempts = 0;
  GermanMistakeKind? _firstMistakeKind;
  GermanMistakeKind? _lastMistakeKind;
  GermanCompoundError? _lastCompoundError;
  GermanDirectSpeechError? _lastDirectSpeechError;
  GermanSpellingTransformError? _lastSpellingTransformError;
  GermanVerbGapError? _lastVerbGapError;
  GermanAlphabeticalError? _lastAlphabeticalError;
  GermanSentenceOrderError? _lastSentenceOrderError;
  GermanSequenceError? _lastSequenceError;
  GermanSentencePairError? _lastSentencePairError;
  GermanListeningChoiceError? _lastListeningChoiceError;
  GermanWritingWorkbookError? _lastWritingWorkbookError;
  String? _lastRuleChoiceAnswer;
  bool _listeningOrderPlayed = false;
  bool _listeningOrderPlaybackBusy = false;
  bool _listeningOrderPlaybackError = false;
  bool _completed = false;
  bool _usedReadAloudForCurrentTask = false;
  GermanSessionResult? _completedResult;
  String? _feedback;

  GermanTask get _task => widget.tasks[_index];

  bool get _currentTaskMeasuresReading =>
      !_task.requiresSpeech &&
      GermanCompetencyCatalog.definition(_task.competencyId).domain ==
          GermanLearningDomain.reading;

  bool get _usesStoredParts =>
      _task.interaction == GermanTaskInteraction.wordOrder ||
      _task.interaction == GermanTaskInteraction.wordBuilder ||
      _task.interaction == GermanTaskInteraction.tokenSelection;

  bool _canRestoreOrderedWords(GermanTask task, List<String> words) {
    if (words.length > task.choices.length) return false;
    final available = <String, int>{};
    for (final word in task.choices) {
      available[word] = (available[word] ?? 0) + 1;
    }
    for (final word in words) {
      final remaining = available[word] ?? 0;
      if (remaining < 1) return false;
      available[word] = remaining - 1;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialNow = widget.now();
    final draft = widget.draft;
    if (draft != null &&
        draft.gradeLevel == widget.gradeLevel &&
        draft.sessionKind == widget.sessionKind &&
        draft.taskIds.length == widget.tasks.length &&
        draft.taskIds.asMap().entries.every(
          (entry) => widget.tasks[entry.key].id == entry.value,
        ) &&
        draft.currentIndex >= 0 &&
        draft.currentIndex < widget.tasks.length &&
        draft.completedResults.length == draft.currentIndex) {
      _startedAt = draft.startedAt;
      _index = draft.currentIndex;
      _incorrectAttempts = draft.incorrectAttempts;
      _firstMistakeKind = draft.currentFirstMistakeKind;
      _lastMistakeKind = draft.currentLastMistakeKind ?? _firstMistakeKind;
      _lastCompoundError = (GermanCompoundAnalysis.appliesTo(widget.tasks[_index]) ||
          GermanBasicWordWorkbook.appliesTo(widget.tasks[_index]))
          ? draft.currentCompoundError
          : null;
      _lastDirectSpeechError = GermanDirectSpeechTemplate.forTask(widget.tasks[_index]) != null
          ? draft.currentDirectSpeechError : null;
      _lastSpellingTransformError = GermanSpellingTransform.forTask(widget.tasks[_index]) != null
          ? draft.currentSpellingTransformError : null;
      _lastVerbGapError = GermanVerbGap.forTask(widget.tasks[_index]) != null
          ? draft.currentVerbGapError : null;
      _lastAlphabeticalError = GermanAlphabeticalWorkbook.appliesTo(widget.tasks[_index])
          ? draft.currentAlphabeticalError : null;
      _lastSentenceOrderError = GermanSentenceOrderWorkbook.appliesTo(widget.tasks[_index])
          ? draft.currentSentenceOrderError : null;
      _lastSequenceError = (GermanSequenceWorkbook.appliesTo(widget.tasks[_index]) ||
          GermanListeningOrderWorkbook.appliesTo(widget.tasks[_index]))
          ? draft.currentSequenceError : null;
      _lastSentencePairError = widget.tasks[_index].usesSentencePairWorkbook
          ? draft.currentSentencePairError : null;
      _lastListeningChoiceError = GermanListeningChoiceWorkbook.appliesTo(widget.tasks[_index])
          ? draft.currentListeningChoiceError : null;
      _lastWritingWorkbookError = GermanWritingWorkbook.appliesTo(widget.tasks[_index])
          ? draft.currentWritingWorkbookError : null;
      final savedRuleChoice = draft.currentRuleChoiceAnswer;
      _lastRuleChoiceAnswer = savedRuleChoice != null &&
          GermanRuleChoiceWorkbook.classify(widget.tasks[_index], savedRuleChoice) != null
          ? savedRuleChoice : null;
      _listeningOrderPlayed = GermanListeningOrderWorkbook.requiresPlayback(widget.tasks[_index]) &&
          (draft.currentListeningOrderPlayed || draft.currentOrderedWords.isNotEmpty || draft.incorrectAttempts > 0);
      _usedReadAloudForCurrentTask = draft.currentReadAloudUsed;
      _results.addAll(draft.completedResults);
      final currentTask = widget.tasks[_index];
      if (currentTask.interaction == GermanTaskInteraction.typedText) {
        _answerController.text = draft.currentAnswer;
      } else if ((currentTask.interaction == GermanTaskInteraction.wordOrder ||
              currentTask.interaction == GermanTaskInteraction.wordBuilder ||
              currentTask.interaction ==
                  GermanTaskInteraction.tokenSelection) &&
          _canRestoreOrderedWords(currentTask, draft.currentOrderedWords)) {
        _orderedWords.addAll(draft.currentOrderedWords);
      }
      _responseTimer = ActiveResponseTimer(startedAt: initialNow);
    } else {
      _startedAt = initialNow;
      _responseTimer = ActiveResponseTimer(startedAt: initialNow);
    }
    if (widget.readAloudEnabled && _currentTaskMeasuresReading) {
      // Mark the evidence before the first interactive frame. The post-frame
      // speech callback persists the same state, but a very fast answer can
      // never slip through as independent reading evidence.
      _usedReadAloudForCurrentTask = true;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_autoReadCurrentTask());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final now = widget.now();
    if (state == AppLifecycleState.resumed) {
      _responseTimer.resume(at: now);
    } else {
      _responseTimer.pause(at: now);
      _draftDebounce?.cancel();
      _emitDraft(now);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _draftDebounce?.cancel();
    _answerController.dispose();
    super.dispose();
  }

  void _emitDraft([DateTime? now]) {
    final callback = widget.onDraftChanged;
    if (callback == null || _completed) return;
    callback(
      GermanRoundDraft(
        gradeLevel: widget.gradeLevel,
        taskIds: widget.tasks.map((task) => task.id).toList(growable: false),
        currentIndex: _index,
        startedAt: _startedAt,
        updatedAt: now ?? widget.now(),
        completedResults: List<GermanTaskResult>.unmodifiable(_results),
        incorrectAttempts: _incorrectAttempts,
        currentFirstMistakeKind: _firstMistakeKind,
        currentLastMistakeKind: _lastMistakeKind,
        currentCompoundError: _lastCompoundError,
        currentDirectSpeechError: _lastDirectSpeechError,
        currentSpellingTransformError: _lastSpellingTransformError,
        currentVerbGapError: _lastVerbGapError,
        currentAlphabeticalError: _lastAlphabeticalError,
        currentSentenceOrderError: _lastSentenceOrderError,
        currentSequenceError: _lastSequenceError,
        currentSentencePairError: _lastSentencePairError,
        currentListeningChoiceError: _lastListeningChoiceError,
        currentWritingWorkbookError: _lastWritingWorkbookError,
        currentRuleChoiceAnswer: _lastRuleChoiceAnswer,
        currentListeningOrderPlayed: _listeningOrderPlayed,
        currentAnswer: _task.interaction == GermanTaskInteraction.typedText
            ? _answerController.text
            : '',
        currentOrderedWords: _usesStoredParts
            ? List<String>.unmodifiable(_orderedWords)
            : const <String>[],
        currentReadAloudUsed: _usedReadAloudForCurrentTask,
        assignmentPayload: widget.draft?.assignmentPayload,
        sessionKind: widget.sessionKind,
      ),
    );
  }

  void _scheduleDraftSave() {
    if (widget.onDraftChanged == null || _completed) return;
    _draftDebounce?.cancel();
    _draftDebounce = Timer(
      const Duration(milliseconds: 300),
      () => _emitDraft(),
    );
  }

  Future<void> _speakWithoutTiming(String text) =>
      _speakWith(widget.speak, text);

  Future<void> _speakWith(GermanSpeak speaker, String text) async {
    final pausedAt = widget.now();
    _responseTimer.pause(at: pausedAt);
    try {
      await speaker(text);
    } finally {
      _responseTimer.resume(at: widget.now());
    }
  }

  Future<void> _readInstructionOnDemand() async {
    if (_completed || _task.requiresSpeech) return;
    await _speakWithoutTiming(_task.instruction);
  }

  Future<void> _readCurrentTaskOnDemand() async {
    if (_completed || _task.requiresSpeech) return;
    if (_currentTaskMeasuresReading) {
      if (!_usedReadAloudForCurrentTask) {
        _usedReadAloudForCurrentTask = true;
        _emitDraft();
      }
      await _speakWithoutTiming(_task.promptForSpeech);
      return;
    }
    await _speakWithoutTiming('${_task.instruction} ${_task.promptForSpeech}');
  }

  Future<void> _playListeningOrder(GermanSpeak speaker) async {
    if (_listeningOrderPlaybackBusy || _completed) return;
    final taskIndex = _index;
    final text = _task.spokenText!;
    setState(() {
      _listeningOrderPlaybackBusy = true;
      _listeningOrderPlaybackError = false;
    });
    try {
      await _speakWith(speaker, text);
      if (!mounted || _completed || _index != taskIndex) return;
      setState(() {
        _listeningOrderPlayed = true;
        _listeningOrderPlaybackBusy = false;
      });
      _emitDraft();
    } catch (_) {
      if (!mounted || _completed || _index != taskIndex) return;
      setState(() {
        _listeningOrderPlaybackBusy = false;
        _listeningOrderPlaybackError = true;
      });
    }
  }

  Future<void> _autoReadCurrentTask() async {
    final speaker = widget.autoSpeak;
    if (speaker == null || _completed) return;
    if (!_task.requiresSpeech && !widget.readAloudEnabled) return;
    if (GermanListeningOrderWorkbook.requiresPlayback(_task)) {
      await _playListeningOrder(speaker);
      return;
    }
    if (_currentTaskMeasuresReading && widget.readAloudEnabled) {
      _usedReadAloudForCurrentTask = true;
      _emitDraft();
    }
    final text = _task.requiresSpeech
        ? _task.spokenText!
        : '${_task.instruction} ${_task.promptForSpeech}';
    await _speakWith(speaker, text);
  }

  void _submit(String answer) =>
      _submitEvaluated(answer: answer, correct: _task.accepts(answer));

  void _submitSelection() => _submitEvaluated(
    answer: _orderedWords.join(' · '),
    correct: _task.acceptsSelection(_orderedWords),
  );

  void _submitEvaluated({required String answer, required bool correct}) {
    if (_completed) return;
    _draftDebounce?.cancel();
    if (!correct) {
      final mistakeKind = GermanAnswerFeedback.kindForIncorrect(_task, answer);
      final compoundError = GermanCompoundAnalysis.classify(_task, _orderedWords) ??
          GermanBasicWordWorkbook.classify(_task, _orderedWords);
      final directSpeechError = GermanDirectSpeechTemplate.forTask(_task)
          ?.classify(_task, _orderedWords);
      final spellingTransformError = GermanSpellingTransform.forTask(_task)
          ?.classify(_task, _orderedWords);
      final verbGapError = GermanVerbGap.forTask(_task)?.classify(_task, _orderedWords);
      final alphabeticalError = GermanAlphabeticalWorkbook.classify(_task, _orderedWords);
      final sentenceOrderError = GermanSentenceOrderWorkbook.classify(_task, _orderedWords);
      final sequenceError = GermanSequenceWorkbook.classify(_task, _orderedWords) ??
          GermanListeningOrderWorkbook.classify(_task, _orderedWords);
      setState(() {
        _incorrectAttempts += 1;
        _firstMistakeKind ??= mistakeKind;
        _lastMistakeKind = mistakeKind;
        _lastCompoundError = compoundError;
        _lastDirectSpeechError = directSpeechError;
        _lastSpellingTransformError = spellingTransformError;
        _lastVerbGapError = verbGapError;
        _lastAlphabeticalError = alphabeticalError;
        _lastSentenceOrderError = sentenceOrderError;
        _lastSequenceError = sequenceError;
        _lastSentencePairError = _task.sentencePairError(_orderedWords);
        _lastListeningChoiceError = GermanListeningChoiceWorkbook.classify(_task, answer);
        _lastWritingWorkbookError = GermanWritingWorkbook.classify(_task, answer);
        _lastRuleChoiceAnswer = GermanRuleChoiceWorkbook.classify(_task, answer) != null ? answer : null;
        _feedback = widget.supportEnabled
            ? switch (compoundError) {
                GermanCompoundError.incomplete =>
                  'Fast richtig. Dein Wort ist noch nicht vollständig.',
                GermanCompoundError.order =>
                  'Noch nicht. Prüfe die Reihenfolge der Bausteine.',
                GermanCompoundError.otherParts =>
                  'Noch nicht. Prüfe, welche Bausteine dazugehören.',
                null => GermanAnswerFeedback.forIncorrect(_task, answer),
              }
            : GermanAnswerFeedback.retry;
      });
      _emitDraft();
      return;
    }

    final now = widget.now();
    _results.add(
      GermanTaskResult(
        taskId: _task.id,
        competencyId: _task.competencyId,
        correctFirstTry: _incorrectAttempts == 0,
        incorrectAttempts: _incorrectAttempts,
        responseMs: _responseTimer.elapsed(at: now).inMilliseconds,
        usedReadAloud: _usedReadAloudForCurrentTask,
        firstMistakeKind: _firstMistakeKind,
      ),
    );

    if (_index == widget.tasks.length - 1) {
      final result = GermanSessionResult(
        gradeLevel: widget.gradeLevel,
        startedAt: _startedAt,
        finishedAt: now,
        taskResults: List<GermanTaskResult>.unmodifiable(_results),
        kind: widget.sessionKind,
      );
      setState(() {
        _completed = true;
        _completedResult = result;
        _feedback = null;
      });
      widget.onComplete?.call(result);
      if (widget.speakCompletion) {
        unawaited(
          widget.speak(GermanRoundFeedback.forSession(result).spokenText),
        );
      }
      return;
    }

    setState(() {
      _index += 1;
      _incorrectAttempts = 0;
      _firstMistakeKind = null;
      _lastMistakeKind = null;
      _lastCompoundError = null;
      _lastDirectSpeechError = null;
      _lastSpellingTransformError = null;
      _lastVerbGapError = null;
      _lastAlphabeticalError = null;
      _lastSentenceOrderError = null;
      _lastSequenceError = null;
      _lastSentencePairError = null;
      _lastListeningChoiceError = null;
      _lastWritingWorkbookError = null;
      _lastRuleChoiceAnswer = null;
      _listeningOrderPlayed = false;
      _listeningOrderPlaybackBusy = false;
      _listeningOrderPlaybackError = false;
      _usedReadAloudForCurrentTask = false;
      _feedback = null;
      _answerController.clear();
      _orderedWords.clear();
      _responseTimer.reset(at: now);
    });
    _emitDraft(now);
    unawaited(_autoReadCurrentTask());
  }

  String get _screenTitle => switch (widget.sessionKind) {
    GermanSessionKind.practice => 'Deutsch üben',
    GermanSessionKind.assessment => 'Deutsch-Lerncheck',
    GermanSessionKind.teacherAssignment => 'Deutsch-Schulauftrag',
  };

  String get _completionTitle => switch (widget.sessionKind) {
    GermanSessionKind.practice => 'Runde geschafft',
    GermanSessionKind.assessment => 'Lerncheck geschafft',
    GermanSessionKind.teacherAssignment => 'Schulauftrag geschafft',
  };

  @override
  Widget build(BuildContext context) {
    if (_completed) return _buildCompleted(context);
    return Scaffold(
      appBar: AppBar(title: Text(_screenTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            LinearProgressIndicator(value: (_index + 1) / widget.tasks.length),
            const SizedBox(height: 24),
            Text(
              '${_index + 1} von ${widget.tasks.length}',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _task.instruction,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            _buildWorkbookPrompt(context),
            if (!_task.requiresSpeech) ...<Widget>[
              if (_currentTaskMeasuresReading) ...<Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: <Widget>[
                    TextButton.icon(
                      key: const ValueKey('german-instruction-read-aloud'),
                      onPressed: () => unawaited(_readInstructionOnDemand()),
                      icon: const Icon(Icons.volume_up_outlined),
                      label: const Text('Arbeitsauftrag anhören'),
                    ),
                    TextButton.icon(
                      key: const ValueKey('german-task-read-aloud'),
                      onPressed: () => unawaited(_readCurrentTaskOnDemand()),
                      icon: const Icon(Icons.record_voice_over_outlined),
                      label: const Text('Inhalt vorlesen'),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Nur „Inhalt vorlesen“ zählt bei Leseaufgaben als Hilfe.',
                    key: const ValueKey('german-reading-assistance-note'),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ] else
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('german-task-read-aloud'),
                    onPressed: () => unawaited(_readCurrentTaskOnDemand()),
                    icon: const Icon(Icons.volume_up_outlined),
                    label: const Text('Aufgabe vorlesen'),
                  ),
                ),
              const SizedBox(height: 8),
            ] else if (_task.interaction !=
                GermanTaskInteraction.listeningChoice) ...<Widget>[
              FilledButton.icon(
                key: const ValueKey('german-listening-replay'),
                onPressed: GermanListeningOrderWorkbook.requiresPlayback(_task)
                    ? (_listeningOrderPlaybackBusy ? null : () => unawaited(_playListeningOrder(widget.speak)))
                    : () => unawaited(_speakWithoutTiming(_task.spokenText!)),
                icon: const Icon(Icons.volume_up_rounded),
                label: const Text('Hörtext anhören'),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),
            if (GermanListeningOrderWorkbook.requiresPlayback(_task) && _listeningOrderPlaybackError)
              const Text('Die Wiedergabe konnte nicht abgespielt werden. Prüfe den Ton und tippe erneut auf die Wiedergabetaste.', key: ValueKey('german-listening-order-playback-error')),
            _buildInteraction(context),
            if (_feedback != null) ...<Widget>[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Text(
                  _feedback!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
            if (widget.supportEnabled && _incorrectAttempts > 0) ...<Widget>[
              const SizedBox(height: 12),
              _buildSupportCard(context),
            ],
          ],
        ),
      ),
    );
  }

  // A quiet worksheet surface: continuous text has a predictable left edge,
  // while isolated letters, words and other short stimuli stay prominent.
  // Keep the prompt intact (including whitespace and accessibility labels),
  // and do not mark a correct word or syllable before the child answers.
  Widget _buildWorkbookPrompt(BuildContext context) {
    if (GermanRuleChoiceWorkbook.appliesTo(_task)) return _buildRuleChoiceSource(context);
    if (_task.interaction == GermanTaskInteraction.typedText) return _buildWritingSourceWorkbook(context);
    if (_task.usesSourceMarkingWorkbook) return _buildSourceMarkingWorkbook(context);
    if (_task.usesSentencePairWorkbook) return _buildSentencePairWorkbook(context);
    if (_task.usesInlineLetterMarking) return _buildInlineLetterMarking(context);
    if (GermanSentenceOrderWorkbook.appliesTo(_task)) return _buildSentenceOrderSheet(context);
    if (GermanAlphabeticalWorkbook.appliesTo(_task)) return _buildAlphabeticalSheet(context);
    final gap = GermanVerbGap.forTask(_task);
    if (gap != null) return _buildVerbGapField(context, gap);
    final transform = GermanSpellingTransform.forTask(_task);
    if (transform != null) return _buildSpellingTransformField(context, transform);
    if (_task.usesInlineWordClassMarking) {
      return _buildInlineGrammarMarking(context, wordClass: true);
    }
    if (_task.usesInlineGrammarMarking) {
      return _buildInlineGrammarMarking(context);
    }
    if (_task.usesInlinePassageMarking) {
      return _buildInlinePassageMarking(context);
    }
    if (_task.usesInlineSentenceMarking) {
      return _buildInlineSentenceMarking(context);
    }
    final theme = Theme.of(context);
    final continuous = _task.prompt.length > 38 || _task.prompt.contains('\n');
    final textStyle = continuous
        ? theme.textTheme.titleLarge?.copyWith(height: 1.55)
        : theme.textTheme.headlineMedium?.copyWith(height: 1.3);
    return Card(
      key: const ValueKey('german-workbook-prompt'),
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          label: _task.accessiblePrompt,
          excludeSemantics: _task.accessiblePrompt != null,
          child: Text(
            _task.prompt,
            textAlign: continuous ? TextAlign.start : TextAlign.center,
            style: textStyle,
          ),
        ),
      ),
    );
  }

  Widget _buildSentenceOrderSheet(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sentence = GermanSentenceOrderWorkbook.display(_orderedWords, _task.choices.length);
    return Card(
      key: const ValueKey('german-sentence-order-sheet'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Mein Satz', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (sentence.isEmpty)
              Text('Tippe den ersten Satzteil an.', style: theme.textTheme.bodyMedium)
            else
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: scheme.outline, width: 2)),
                ),
                child: Text(
                  sentence,
                  key: const ValueKey('german-sentence-order-result'),
                  style: theme.textTheme.titleLarge?.copyWith(height: 1.5),
                  softWrap: true,
                  overflow: TextOverflow.visible,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlphabeticalSheet(BuildContext context, {bool sequence = false, bool listening = false}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: ValueKey(listening ? 'german-listening-order-sheet' : sequence ? 'german-sequence-sheet' : 'german-alphabetical-sheet'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(listening ? 'Meine gehörte Reihenfolge' : sequence ? 'Mein Ablauf' : 'Meine Reihenfolge', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_orderedWords.isEmpty)
              Text(listening ? 'Tippe die gehörten Schritte in der richtigen Reihenfolge an.' : sequence ? 'Tippe die Schritte in der richtigen Reihenfolge an.' : 'Tippe das erste Wort an.', style: theme.textTheme.bodyMedium)
            else
              for (var index = 0; index < _orderedWords.length; index++)
                Container(
                  key: ValueKey(listening ? 'german-listening-order-row-$index' : sequence ? 'german-sequence-row-$index' : 'german-alphabetical-row-$index'),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('${index + 1}.', style: theme.textTheme.titleLarge),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _orderedWords[index],
                          style: theme.textTheme.titleLarge,
                          softWrap: true,
                          overflow: TextOverflow.visible,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerbGapField(BuildContext context, GermanVerbGap gap) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final built = _orderedWords.join();
    return Card(
      key: const ValueKey('german-verb-gap-sheet'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              gap.reference,
              key: const ValueKey('german-verb-gap-reference'),
              style: theme.textTheme.titleMedium,
              softWrap: true,
              overflow: TextOverflow.visible,
            ),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(text: gap.prefix),
                  TextSpan(
                    text: built.isEmpty ? '___' : built,
                    style: const TextStyle(
                      decoration: TextDecoration.underline,
                      decorationThickness: 2,
                    ),
                  ),
                  TextSpan(text: gap.suffix),
                ],
              ),
              key: const ValueKey('german-word-builder-result'),
              style: theme.textTheme.titleLarge?.copyWith(height: 1.5),
              softWrap: true,
              overflow: TextOverflow.visible,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpellingTransformField(
    BuildContext context,
    GermanSpellingTransform transform,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final built = _orderedWords.join();
    Widget column(String label, Widget value) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: theme.textTheme.titleSmall),
        const SizedBox(height: 6),
        value,
      ],
    );
    final source = column(
      transform.isPlural ? 'Einzahl' : 'Ausgangswort',
      Text(
        transform.source,
        key: const ValueKey('german-spelling-transform-source'),
        style: theme.textTheme.headlineSmall,
        softWrap: true,
        overflow: TextOverflow.visible,
      ),
    );
    final target = column(
      transform.targetLabel,
      Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outline, width: 2)),
        ),
        child: Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(transform.targetPrefix, style: theme.textTheme.titleLarge),
            Text(
              built.isEmpty ? '___' : built,
              key: const ValueKey('german-word-builder-result'),
              style: theme.textTheme.headlineSmall,
              softWrap: true,
              overflow: TextOverflow.visible,
            ),
          ],
        ),
      ),
    );
    return Card(
      key: const ValueKey('german-spelling-transform-sheet'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth >= 306 &&
                MediaQuery.textScalerOf(context).scale(16) <= 24;
            if (horizontal) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Expanded(child: source),
                  Icon(Icons.arrow_forward_rounded, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(child: target),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                source,
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Icon(Icons.arrow_downward_rounded, color: scheme.onSurfaceVariant),
                ),
                target,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildRuleChoiceSource(BuildContext context) {
    if(GermanRuleChoiceWorkbook.hasCodedSequence(_task))return _buildCodedSequenceSource(context);
    if(GermanRuleChoiceWorkbook.isDictionaryOrder(_task))return const SizedBox.shrink();
    if (GermanRuleChoiceWorkbook.isFoundational(_task)) return _buildFoundationalChoiceSource(context);
    final spans = _task.singleGrammarSourceSpans;
    if (spans != null) return _buildSingleGrammarSource(context, spans);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final punctuation = _task.competencyId == GermanCompetencyId.sentencePunctuation;
    final spelling = _task.competencyId == GermanCompetencyId.spellingStrategies;
    final picture = _task.competencyId == GermanCompetencyId.wordRecognition && _task.prompt.startsWith('Bild:');
    final lexical = GermanRuleChoiceWorkbook.isLexical(_task);
    final readingWorkbook = GermanRuleChoiceWorkbook.isReadingWorkbook(_task);
    final connection = _task.competencyId == GermanCompetencyId.sentenceConnections;
    final revision = _task.competencyId == GermanCompetencyId.textRevision;
    final dictionary = _task.competencyId == GermanCompetencyId.dictionarySkills;
    final dictionaryGuide = GermanRuleChoiceWorkbook.isDictionaryGuide(_task);
    final article = _task.competencyId == GermanCompetencyId.nounArticle;
    final plural = _task.competencyId == GermanCompetencyId.singularPlural;
    final inflection = _task.competencyId == GermanCompetencyId.verbInflection;
    final sourceParts = inflection ? _task.prompt.split(' · ') : [_task.prompt];
    final sourceSentence = sourceParts.first;
    final gap = (article || inflection || connection || _task.competencyId == GermanCompetencyId.verbTenses) &&
        sourceSentence.contains('___') && sourceSentence.indexOf('___') == sourceSentence.lastIndexOf('___');
    final display = punctuation ? '${_task.prompt}${_lastRuleChoiceAnswer ?? " ___"}'
        : gap && _lastRuleChoiceAnswer != null
            ? sourceSentence.replaceFirst('___', _lastRuleChoiceAnswer!) : sourceSentence;
    return Card(
      key: const ValueKey('german-rule-choice-source'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(picture ? 'Bild' : spelling ? 'Wörter prüfen' :
                article ? 'Nomen mit Artikel' : plural ? 'Einzahl' : readingWorkbook ? 'Lesetext' :
                connection ? 'Sätze verbinden' : revision ? 'Ausgangstext' : dictionary ? 'Wörterbuch' :
                lexical ? (_task.competencyId == GermanCompetencyId.wordFamilies ? 'Wortfamilie' : 'Wortbausteine') : 'Satz',
              style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              decoration: punctuation || gap
                  ? BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outline)))
                  : null,
              padding: const EdgeInsets.only(bottom: 6),
              child: picture
                  ? Semantics(
                      key: const ValueKey('german-reading-picture-semantics'),
                      container: true,
                      label: _task.accessiblePrompt,
                      excludeSemantics: _task.accessiblePrompt != null,
                      child: Center(
                        child: CustomPaint(
                          key: const ValueKey('german-reading-picture'),
                          size: const Size(144, 108),
                          painter: GermanWorkbookPicturePainter(_task.id),
                        ),
                      ),
                    )
                  : Text(display,
                      key: const ValueKey('german-rule-choice-line'),
                      textAlign: article ? TextAlign.center : TextAlign.start,
                      style: theme.textTheme.titleLarge?.copyWith(height: 1.5),
                      softWrap: true, overflow: TextOverflow.visible),
            ),
            if (dictionary) ...[
              const SizedBox(height:12),
              Text(dictionaryGuide ? 'Mein Leitwortbereich' : 'Meine Wörterbuchform',
                style:theme.textTheme.titleMedium),
              const SizedBox(height:4),
              Container(
                decoration: BoxDecoration(border:Border(bottom:BorderSide(color:scheme.outline))),
                padding: const EdgeInsets.only(bottom:6),
                child: Text(_lastRuleChoiceAnswer ?? '___',
                  key:const ValueKey('german-dictionary-choice-line'),
                  style:theme.textTheme.titleLarge?.copyWith(height:1.5),
                  softWrap:true,overflow:TextOverflow.visible),
              ),
            ],
            if (inflection && sourceParts.length > 1) ...[
              const SizedBox(height:8),
              for (final part in sourceParts.skip(1))
                Text(part, style: theme.textTheme.titleMedium,
                    softWrap:true,overflow:TextOverflow.visible),
            ],
            if (plural) ...[
              const SizedBox(height:12),
              Text('Meine Mehrzahl',style:theme.textTheme.titleMedium),
              const SizedBox(height:4),
              Container(
                decoration: BoxDecoration(border:Border(bottom:BorderSide(color:scheme.outline))),
                padding: const EdgeInsets.only(bottom:6),
                child: Text(_lastRuleChoiceAnswer ?? '___',
                  key:const ValueKey('german-morphology-plural-line'),
                  style:theme.textTheme.titleLarge?.copyWith(height:1.5),
                  softWrap:true,overflow:TextOverflow.visible),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCodedSequenceSource(BuildContext context) {
    final theme=Theme.of(context);
    final scheme=theme.colorScheme;
    final rows=GermanCodedSequencePresentation.displayRows(_task.id,_task.prompt);
    return Card(
      key:const ValueKey('german-coded-sequence-source'),
      margin:EdgeInsets.zero,
      color:scheme.surface,
      elevation:0,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8),
        side:BorderSide(color:scheme.outlineVariant)),
      child:Padding(
        padding:const EdgeInsets.all(14),
        child:Column(
          crossAxisAlignment:CrossAxisAlignment.stretch,
          children:[
            Text('Schritte mit Kennzeichen',style:theme.textTheme.titleMedium),
            const SizedBox(height:8),
            for(final row in rows)
              Padding(
                padding:const EdgeInsets.only(bottom:8),
                child:Row(
                  crossAxisAlignment:CrossAxisAlignment.start,
                  children:[
                    Container(
                      decoration:BoxDecoration(border:Border.all(color:scheme.outlineVariant),
                        borderRadius:BorderRadius.circular(4)),
                      padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),
                      child:Text(row.substring(0,row.indexOf(' ')),style:theme.textTheme.titleLarge),
                    ),
                    const SizedBox(width:8),
                    Expanded(child:Text(row.substring(row.indexOf(' ')+1),
                      style:theme.textTheme.titleLarge?.copyWith(height:1.4),
                      softWrap:true,overflow:TextOverflow.visible)),
                  ],
                ),
              ),
            const SizedBox(height:8),
            Text('Meine Reihenfolge',style:theme.textTheme.titleMedium),
            const SizedBox(height:4),
            Container(
              decoration:BoxDecoration(border:Border(bottom:BorderSide(color:scheme.outline))),
              padding:const EdgeInsets.only(bottom:6),
              child:Text(GermanCodedSequencePresentation.displayChoice(_task.id,_lastRuleChoiceAnswer??'___'),
                key:const ValueKey('german-coded-sequence-line'),
                style:theme.textTheme.titleLarge,
                softWrap:true,overflow:TextOverflow.visible),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoundationalChoiceSource(BuildContext context) {
    final theme=Theme.of(context);
    final scheme=theme.colorScheme;
    final competency=_task.competencyId;
    // The ABC prompt is just the very same three words. Present them once,
    // in the existing neutral presented-choice order, never as a duplicated
    // possibly already alphabetical source list.
    if(competency==GermanCompetencyId.alphabeticalOrder)return const SizedBox.shrink();
    final building=competency==GermanCompetencyId.wordBuilding;
    final letterCue=competency==GermanCompetencyId.letterSoundMatch;
    final syllable=competency==GermanCompetencyId.syllableSegmentation;
    final parts=widget.supportEnabled
        ? GermanRuleChoiceWorkbook.syllablesForSubmittedChoice(_task,_lastRuleChoiceAnswer) : null;
    return Card(
      key:const ValueKey('german-foundational-choice-source'),
      margin:EdgeInsets.zero,
      color:scheme.surface,
      elevation:0,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(8),
        side:BorderSide(color:scheme.outlineVariant)),
      child:Padding(
        padding:const EdgeInsets.all(14),
        child:Column(
          crossAxisAlignment:CrossAxisAlignment.stretch,
          children:[
            Text(building?'Wortbausteine':letterCue?'Kleine Buchstaben':syllable?'Sprechsilben':'Buchstaben',
              style:theme.textTheme.titleMedium),
            const SizedBox(height:8),
            if(building)
              Wrap(alignment:WrapAlignment.center,spacing:6,runSpacing:6,children:[
                for(final piece in _task.prompt.split(' · '))
                  DecoratedBox(
                    decoration:BoxDecoration(border:Border.all(color:scheme.outlineVariant),
                      borderRadius:BorderRadius.circular(4)),
                    child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
                      child:Text(piece,style:theme.textTheme.headlineSmall,
                        softWrap:true,overflow:TextOverflow.visible)),
                  ),
              ])
            else
              Text(_task.prompt,key:const ValueKey('german-foundational-cue'),
                style:letterCue?theme.textTheme.displaySmall:theme.textTheme.titleLarge?.copyWith(height:1.4),
                textAlign:letterCue?TextAlign.center:TextAlign.start,
                softWrap:true,overflow:TextOverflow.visible),
            if(building)...[
              const SizedBox(height:12),
              Text('Mein Wort',style:theme.textTheme.titleMedium),
              const SizedBox(height:4),
              Container(
                decoration:BoxDecoration(border:Border(bottom:BorderSide(color:scheme.outline))),
                padding:const EdgeInsets.only(bottom:6),
                child:Text(_lastRuleChoiceAnswer??'___',
                  key:const ValueKey('german-foundational-word-line'),
                  textAlign:TextAlign.center,style:theme.textTheme.titleLarge,
                  softWrap:true,overflow:TextOverflow.visible),
              ),
            ],
            if(parts!=null)...[
              const SizedBox(height:12),
              Text('Sprechprobe zu deiner Wahl',style:theme.textTheme.titleMedium),
              const SizedBox(height:6),
              _SyllableBowStrip(parts:parts,
                semanticsLabel:'Sprechprobe zum gewählten Wort: ${parts.join(', ')}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSingleGrammarSource(BuildContext context, List<GermanSourceMarkingSpan> spans) {
    final theme=Theme.of(context);
    final scheme=theme.colorScheme;
    final presented=_presentedChoices();
    return Card(
      key: const ValueKey('german-single-grammar-workbook'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Satz',style:theme.textTheme.titleMedium),
            const SizedBox(height:8),
            Wrap(
              crossAxisAlignment:WrapCrossAlignment.center,
              spacing:5,runSpacing:6,
              children: [
                for(final span in spans)
                  if(span.text.trim().isNotEmpty)
                    if(span.choiceIndex==null)
                      Text(span.text.trim(),style:theme.textTheme.titleLarge?.copyWith(height:1.4),
                        softWrap:true,overflow:TextOverflow.visible)
                    else
                      _singleGrammarChoice(context,span,presented),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _singleGrammarChoice(BuildContext context, GermanSourceMarkingSpan span, List<String> presented) {
    final theme=Theme.of(context);
    final scheme=theme.colorScheme;
    final value=_task.choices[span.choiceIndex!];
    final selected=_lastRuleChoiceAnswer==value;
    // Keep source order while retaining the original presented-choice keys.
    return MergeSemantics(
      child: Semantics(
        selected:selected,
        child: FilledButton.tonal(
          key:ValueKey('german-choice-${_task.id}-${presented.indexOf(value)}'),
          style:_workbookChoiceStyle(context).copyWith(
            backgroundColor:WidgetStatePropertyAll(selected ? scheme.primaryContainer:scheme.surface),
            foregroundColor:WidgetStatePropertyAll(selected ? scheme.onPrimaryContainer:scheme.onSurface),
            side:WidgetStatePropertyAll(BorderSide(
              color:selected ? scheme.onPrimaryContainer:scheme.outline,width:selected?2:1)),
            textStyle:WidgetStatePropertyAll(theme.textTheme.titleLarge?.copyWith(height:1.4)),
          ),
          onPressed:()=>_submit(value),
          child:Text(span.text,softWrap:true,overflow:TextOverflow.visible,
            style:TextStyle(decoration:selected?TextDecoration.underline:TextDecoration.none)),
        ),
      ),
    );
  }

  Widget _buildWritingSourceWorkbook(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final production = _task.competencyId == GermanCompetencyId.sentenceWriting;
    final connection = _task.competencyId == GermanCompetencyId.sentenceConnections;
    final parts = _task.prompt.split(' · ');
    final style = theme.textTheme.titleLarge?.copyWith(height: 1.5);
    return Card(
      key: const ValueKey('german-writing-source-workbook'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(production ? 'Satzbausteine' : connection ? 'Ausgangssätze' : 'Ausgangstext',
              style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (production)
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final part in parts)
                  DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: scheme.outlineVariant),
                        borderRadius: BorderRadius.circular(4)),
                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      child: Text(part, style: style, softWrap: true, overflow: TextOverflow.visible)),
                  ),
              ])
            else if (connection)
              for (final part in parts)
                Padding(padding: const EdgeInsets.only(bottom: 6),
                  child: Text(part, style: style, softWrap: true, overflow: TextOverflow.visible))
            else
              Text(_task.prompt, style: style, softWrap: true, overflow: TextOverflow.visible),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceMarkingWorkbook(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final spans = _task.sourceMarkingSpans!;
    return Card(
      key: const ValueKey('german-source-marking-workbook'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5,
          runSpacing: 6,
          children: [
            for (final span in spans)
              if (span.text.trim().isNotEmpty)
                if (span.choiceIndex == null)
                  Text(span.text.trim(),
                    style: theme.textTheme.titleLarge?.copyWith(height: 1.4),
                    softWrap: true, overflow: TextOverflow.visible)
                else
                  _multilineMarkingButton(
                    context, span.choiceIndex!, _task.choices[span.choiceIndex!],
                    span.text, _orderedWords.contains(_task.choices[span.choiceIndex!]),
                    theme.textTheme.titleLarge?.copyWith(height: 1.4),
                    underlineSelection: true,
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineSentenceMarking(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const ValueKey('german-inline-sentence-marking'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) => Wrap(
          spacing: 5,
          runSpacing: 6,
          children: _task.choices.asMap().entries.map((entry) {
            final selected = _orderedWords.contains(entry.value);
            final display = entry.key == _task.choices.length - 1
                ? '${entry.value}.'
                : entry.value;
            final labelStyle = theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700);
            if (!_fitsMarkingChip(context, display, labelStyle, constraints.maxWidth)) {
              return _multilineMarkingButton(context, entry.key, entry.value, display, selected, labelStyle);
            }
            // The sentence is shown only once and keeps its original order.
            // Every phrase is selectable and styled solely by the child's choice.
            return FilterChip(
              key: ValueKey('german-token-${_task.id}-${entry.key}'),
              label: entry.key == _task.choices.length - 1
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Flexible(child: Text(entry.value)),
                        const Text('.'),
                      ],
                    )
                  : Text(entry.value),
              selected: selected,
              backgroundColor: scheme.surface,
              selectedColor: scheme.primaryContainer,
              labelStyle: theme.textTheme.titleLarge?.copyWith(
                color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
              side: BorderSide(
                color: selected ? scheme.onPrimaryContainer : scheme.outline,
                width: selected ? 2 : 1,
              ),
              // A thick border and weight distinguish selection even
              // without color; no check mark is mistaken for correctness.
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              onSelected: (value) => _selectToken(entry.value, value),
            );
          }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildSentencePairWorkbook(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final marks = GermanTask.sentencePairMarks.where(_orderedWords.contains);
    final ownEnding = marks.isEmpty ? ' ___' : marks.join(' ');
    Widget option(String value) {
      final selected = _orderedWords.contains(value);
      final isMark = GermanTask.sentencePairMarks.contains(value);
      return MergeSemantics(
        child: Semantics(
          selected: selected,
          label: isMark ? const {'?': 'Fragezeichen', '.': 'Punkt', '!': 'Ausrufezeichen'}[value] : null,
          child: OutlinedButton(
            key: ValueKey('german-token-${_task.id}-${_task.choices.indexOf(value)}'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: selected ? scheme.primaryContainer : scheme.surface,
              foregroundColor: selected ? scheme.onPrimaryContainer : scheme.onSurface,
              side: BorderSide(color: selected ? scheme.onPrimaryContainer : scheme.outline,
                  width: selected ? 2 : 1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              textStyle: theme.textTheme.titleMedium,
            ),
            onPressed: () => _selectToken(value, !selected),
            child: Text(value, softWrap: true, overflow: TextOverflow.visible,
              style: TextStyle(decoration: selected ? TextDecoration.underline : TextDecoration.none)),
          ),
        ),
      );
    }
    return Card(
      key: const ValueKey('german-sentence-pair-workbook'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mein Satz', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: scheme.outline))),
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('${_task.prompt}$ownEnding', key: const ValueKey('german-sentence-pair-line'),
                style: theme.textTheme.titleLarge?.copyWith(height: 1.5),
                softWrap: true, overflow: TextOverflow.visible),
            ),
            const SizedBox(height: 12),
            Text('Satzzeichen', style: theme.textTheme.titleMedium),
            Wrap(spacing: 8, runSpacing: 6, children: GermanTask.sentencePairMarks.map(option).toList()),
            const SizedBox(height: 12),
            Text('Satzart', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            for (final value in GermanTask.sentencePairTypes)
              Padding(padding: const EdgeInsets.only(bottom: 6), child: option(value)),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineLetterMarking(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const ValueKey('german-inline-letter-marking'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 2,
          runSpacing: 6,
          children: _task.choices.asMap().entries.map((entry) {
            final selected = _orderedWords.contains(entry.value);
            return MergeSemantics(
              child: Semantics(
                selected: selected,
                child: OutlinedButton(
                  key: ValueKey('german-token-${_task.id}-${entry.key}'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: selected ? scheme.primaryContainer : scheme.surface,
                    foregroundColor: selected ? scheme.onPrimaryContainer : scheme.onSurface,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    side: BorderSide(
                      color: selected ? scheme.onPrimaryContainer : scheme.outline,
                      width: selected ? 2 : 1,
                    ),
                    textStyle: theme.textTheme.titleLarge,
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  onPressed: () => _selectToken(entry.value, !selected),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      decoration: selected ? TextDecoration.underline : TextDecoration.none,
                      decorationThickness: 2,
                    ),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildInlineGrammarMarking(BuildContext context, {bool wordClass = false}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: ValueKey(wordClass ? 'german-inline-word-class-marking' : 'german-inline-grammar-marking'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _task.choices.asMap().entries.map((entry) {
            final selected = _orderedWords.contains(entry.value);
            // The final period belongs to the source, not to the answer.
            final isLast = entry.key == _task.choices.length - 1;
            return MergeSemantics(
              child: Semantics(
                selected: selected,
                child: OutlinedButton(
                  key: ValueKey('german-token-${_task.id}-${entry.key}'),
                  style: OutlinedButton.styleFrom(
                    backgroundColor:
                        selected ? scheme.primaryContainer : scheme.surface,
                    foregroundColor:
                        selected ? scheme.onPrimaryContainer : scheme.onSurface,
                    textStyle: theme.textTheme.titleLarge?.copyWith(
                      height: 1.4,
                      fontWeight: FontWeight.w500,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: BorderSide(
                      color: selected ? scheme.onPrimaryContainer : scheme.outline,
                      width: selected ? 2 : 1,
                    ),
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  onPressed: () => _selectToken(entry.value, !selected),
                  child: Text.rich(
                    TextSpan(
                      children: <InlineSpan>[
                        TextSpan(
                          text: entry.value,
                          style: TextStyle(
                            decoration: selected
                                ? TextDecoration.underline
                                : TextDecoration.none,
                            decorationThickness: 2,
                          ),
                        ),
                        if (isLast) const TextSpan(text: '.'),
                      ],
                    ),
                    textAlign: TextAlign.start,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildInlinePassageMarking(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: const ValueKey('german-inline-passage-marking'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _task.choices.asMap().entries.map((entry) {
            final selected = _orderedWords.contains(entry.value);
            // The sentence itself is the touch target. Text and punctuation
            // are unchanged; only the child's chosen sentences are marked.
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: MergeSemantics(
                child: Semantics(
                  selected: selected,
                  child: OutlinedButton(
                    key: ValueKey('german-token-${_task.id}-${entry.key}'),
                    // Unlike a chip, a button permits its label to grow
                    // vertically. Keep the whole sentence in the touch target.
                    style: OutlinedButton.styleFrom(
                      backgroundColor:
                          selected ? scheme.primaryContainer : scheme.surface,
                      foregroundColor:
                          selected ? scheme.onPrimaryContainer : scheme.onSurface,
                      textStyle: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        height: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
                      side: BorderSide(
                        color: selected ? scheme.onPrimaryContainer : scheme.outline,
                        width: selected ? 2 : 1,
                      ),
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      alignment: AlignmentDirectional.centerStart,
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    onPressed: () => _selectToken(entry.value, !selected),
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.start,
                      softWrap: true,
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // A Material chip lays out its label on a single line. Measure the
  // effective scaled text before choosing that representation; use a
  // native multiline touch target when the label would otherwise fade.
  bool _fitsMarkingChip(
    BuildContext context,
    String label,
    TextStyle? style,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final fits = painter.width + 64 <= width;
    painter.dispose();
    return fits;
  }

  Widget _multilineMarkingButton(
    BuildContext context,
    int index,
    String token,
    String display,
    bool selected,
    TextStyle? style, {
    bool underlineSelection = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          key: ValueKey('german-token-${_task.id}-$index'),
          style: OutlinedButton.styleFrom(
            backgroundColor: selected ? scheme.primaryContainer : scheme.surface,
            foregroundColor: selected ? scheme.onPrimaryContainer : scheme.onSurface,
            side: BorderSide(color: scheme.outline, width: selected ? 2 : 1),
            minimumSize: const Size(48, 48),
            alignment: AlignmentDirectional.centerStart,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            textStyle: style,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          ),
          onPressed: () => _selectToken(token, !selected),
          child: Text(display, softWrap: true, overflow: TextOverflow.visible,
            style: underlineSelection && selected
                ? const TextStyle(decoration: TextDecoration.underline, decorationThickness: 2)
                : null),
        ),
      ),
    );
  }

  void _selectToken(String token, bool selected) {
    setState(() {
      if (selected) {
        _orderedWords.add(token);
      } else {
        _orderedWords.remove(token);
      }
      _feedback = null;
    });
    _emitDraft();
  }

  ButtonStyle _workbookChoiceStyle(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton.styleFrom(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      side: BorderSide(color: scheme.outline),
      minimumSize: const Size(48, 48),
      alignment: AlignmentDirectional.centerStart,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: Theme.of(context).textTheme.titleMedium,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
  }

  Widget _buildSupportCard(BuildContext context) {
    final hint = _incorrectAttempts >= 2
        ? GermanSupportCatalog.secondHintForTask(
            _task,
            mistakeKind: _lastMistakeKind,
            compoundError: _lastCompoundError,
            directSpeechError: _lastDirectSpeechError,
            spellingTransformError: _lastSpellingTransformError,
            verbGapError: _lastVerbGapError,
            alphabeticalError: _lastAlphabeticalError,
            sentenceOrderError: _lastSentenceOrderError,
            sequenceError: _lastSequenceError,
            sentencePairError: _lastSentencePairError,
            listeningChoiceError: _lastListeningChoiceError,
            writingWorkbookError: _lastWritingWorkbookError,
            ruleChoiceError: _lastRuleChoiceAnswer == null ? null : GermanRuleChoiceWorkbook.classify(_task, _lastRuleChoiceAnswer!),
          )
        : GermanSupportCatalog.firstHintForTask(
            _task,
            mistakeKind: _lastMistakeKind,
            compoundError: _lastCompoundError,
            directSpeechError: _lastDirectSpeechError,
            spellingTransformError: _lastSpellingTransformError,
            verbGapError: _lastVerbGapError,
            alphabeticalError: _lastAlphabeticalError,
            sentenceOrderError: _lastSentenceOrderError,
            sequenceError: _lastSequenceError,
            sentencePairError: _lastSentencePairError,
            listeningChoiceError: _lastListeningChoiceError,
            writingWorkbookError: _lastWritingWorkbookError,
            ruleChoiceError: _lastRuleChoiceAnswer == null ? null : GermanRuleChoiceWorkbook.classify(_task, _lastRuleChoiceAnswer!),
          );
    final foundation = _incorrectAttempts >= 3
        ? GermanSupportCatalog.foundationalHintForTask(
            _task,
            mistakeKind: _firstMistakeKind,
          )
        : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Denkhinweis', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(hint),
            if (foundation != null) ...<Widget>[
              const SizedBox(height: 10),
              const Text(
                'Grundlage prüfen',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(foundation, key: const ValueKey('german-foundation-hint')),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                if (_task.requiresSpeech)
                  TextButton.icon(
                    key: const ValueKey('german-listening-replay-hint'),
                    onPressed: GermanListeningOrderWorkbook.requiresPlayback(_task)
                        ? (_listeningOrderPlaybackBusy ? null : () => unawaited(_playListeningOrder(widget.speak)))
                        : () => unawaited(_speakWithoutTiming(_task.spokenText!)),
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Aufgabe noch einmal anhören'),
                  ),
                TextButton.icon(
                  key: const ValueKey('german-hint-speak'),
                  onPressed: () => unawaited(_speakWithoutTiming(hint)),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Hinweis anhören'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInteraction(BuildContext context) => switch (_task.interaction) {
    GermanTaskInteraction.singleChoice => _buildChoices(),
    GermanTaskInteraction.listeningChoice => _buildListening(),
    GermanTaskInteraction.tokenSelection => _buildTokenSelection(context),
    GermanTaskInteraction.wordOrder => _buildWordOrder(context),
    GermanTaskInteraction.wordBuilder => _buildWordBuilder(context),
    GermanTaskInteraction.typedText => _buildTypedAnswer(),
  };

  List<String> _presentedChoices() => GermanChoicePresentation.present(
    task: _task,
    seedMaterial: '${_startedAt.microsecondsSinceEpoch}:$_index:${_task.id}',
  );

  Widget _buildChoices() {
    if (GermanRuleChoiceWorkbook.appliesTo(_task) && _task.singleGrammarSourceSpans != null) return const SizedBox.shrink();
    final choices = _presentedChoices();
    if (GermanRuleChoiceWorkbook.appliesTo(_task)) {
      final theme = Theme.of(context);
      final scheme = theme.colorScheme;
      final punctuation = _task.competencyId == GermanCompetencyId.sentencePunctuation;
      final reading = _task.competencyId == GermanCompetencyId.wordRecognition;
      final letters = _task.competencyId == GermanCompetencyId.letterSoundMatch ||
          _task.competencyId == GermanCompetencyId.vowelConsonantRecognition;
      final article = _task.competencyId == GermanCompetencyId.nounArticle;
      Widget option(MapEntry<int,String> entry) {
        final selected = _lastRuleChoiceAnswer == entry.value;
        return MergeSemantics(
          child: Semantics(
            selected: selected,
            child: FilledButton.tonal(
              key: ValueKey('german-choice-${_task.id}-${entry.key}'),
              style: _workbookChoiceStyle(context).copyWith(
                backgroundColor: WidgetStatePropertyAll(selected ? scheme.primaryContainer : scheme.surface),
                foregroundColor: WidgetStatePropertyAll(selected ? scheme.onPrimaryContainer : scheme.onSurface),
                side: WidgetStatePropertyAll(BorderSide(
                  color: selected ? scheme.onPrimaryContainer : scheme.outline,
                  width: selected ? 2 : 1)),
                textStyle: punctuation || reading || article || letters ? WidgetStatePropertyAll(theme.textTheme.headlineSmall) : null,
              ),
              onPressed: () => _submit(entry.value),
              child: Text(GermanCodedSequencePresentation.displayChoice(_task.id,entry.value), softWrap: true, overflow: TextOverflow.visible,
                style: TextStyle(decoration: selected ? TextDecoration.underline : TextDecoration.none)),
            ),
          ),
        );
      }
      return Card(
        key: const ValueKey('german-rule-choice-workbook'),
        margin: EdgeInsets.zero,
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: scheme.outlineVariant)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_task.competencyId == GermanCompetencyId.alphabeticalOrder ? 'Wörter im ABC' : 'Meine Auswahl', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              if (punctuation || article || letters)
                Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center,
                  children: choices.asMap().entries.map(option).toList())
              else
                for (final entry in choices.asMap().entries)
                  Padding(padding: const EdgeInsets.only(bottom: 6), child: option(entry)),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: choices
          .asMap()
          .entries
          .map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FilledButton.tonal(
                key: ValueKey('german-choice-${_task.id}-${entry.key}'),
                style: _workbookChoiceStyle(context),
                onPressed: () => _submit(entry.value),
                child: Text(entry.value),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildListening() {
    final workbook = GermanListeningChoiceWorkbook.appliesTo(_task);
    final phonics = _task.competencyId == GermanCompetencyId.letterSoundMatch;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: const ValueKey('german-listening-replay'),
          onPressed: workbook
              ? (_listeningOrderPlaybackBusy ? null : () => unawaited(_playListeningOrder(widget.speak)))
              : () => unawaited(_speakWithoutTiming(_task.spokenText!)),
          icon: const Icon(Icons.volume_up_rounded),
          label: Text(phonics ? 'Wort anhören' : 'Anhören'),
        ),
        const SizedBox(height: 16),
        if (workbook && !_listeningOrderPlayed)
          Text(_listeningOrderPlaybackBusy ? 'Die Wiedergabe läuft.' : 'Höre zuerst zu.',
              key: const ValueKey('german-listening-choice-wait'))
        else if (workbook)
          Card(
            key: const ValueKey('german-listening-choice-workbook'),
            margin: EdgeInsets.zero,
            color: theme.colorScheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: theme.colorScheme.outlineVariant)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: phonics
                  ? Wrap(
                      alignment: WrapAlignment.center, spacing: 8, runSpacing: 8,
                      children: _presentedChoices().asMap().entries.map((entry) =>
                        FilledButton.tonal(
                          key: ValueKey('german-choice-${_task.id}-${entry.key}'),
                          style: _workbookChoiceStyle(context).copyWith(
                            textStyle: WidgetStatePropertyAll(theme.textTheme.headlineSmall),
                          ),
                          onPressed: () => _submit(entry.value),
                          child: Text(entry.value, softWrap: true, overflow: TextOverflow.visible),
                        )).toList(),
                    )
                  : _buildChoices(),
            ),
          )
        else
          _buildChoices(),
      ],
    );
  }

  Widget _buildTokenSelection(BuildContext context) {
    final listeningSheet = _task.usesListeningMarkingWorkbook;
    final separateWorkbook = _task.usesSeparateEvidenceWorkbook || _task.usesSeparateGrammarWorkbook;
    if (listeningSheet && !_listeningOrderPlayed) {
      return Text(
        _listeningOrderPlaybackBusy ? 'Der Hörtext wird abgespielt.' : 'Höre zuerst den Hörtext an.',
        key: const ValueKey('german-listening-marking-wait'),
      );
    }
    final choices = _presentedChoices();
    final isWordFamily = _task.competencyId == GermanCompetencyId.wordFamilies;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wordField = LayoutBuilder(
      builder: (context, constraints) => Wrap(
      spacing: isWordFamily ? 12 : 10,
      runSpacing: 10,
      children: choices.asMap().entries.map((entry) {
        final selected = _orderedWords.contains(entry.value);
        final labelStyle = isWordFamily
            ? theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)
            : theme.chipTheme.labelStyle ?? theme.textTheme.labelLarge;
        if (!_fitsMarkingChip(context, entry.value, labelStyle, constraints.maxWidth)) {
          return _multilineMarkingButton(context, entry.key, entry.value, entry.value, selected, labelStyle);
        }
        return FilterChip(
          key: ValueKey('german-token-${_task.id}-${entry.key}'),
          label: Text(entry.value),
          selected: selected,
          // A mark on the paper means only "I chose this word".
          // The correct set never influences the visual state.
          backgroundColor: isWordFamily ? scheme.surface : null,
          selectedColor: isWordFamily ? scheme.primaryContainer : null,
          labelStyle: isWordFamily
              ? theme.textTheme.titleLarge?.copyWith(
                  color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                )
              : null,
          shape: isWordFamily
              ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))
              : null,
          side: isWordFamily
              ? BorderSide(
                  color: selected ? scheme.onPrimaryContainer : scheme.outline,
                  width: selected ? 2 : 1,
                )
              : null,
          checkmarkColor: isWordFamily ? scheme.onPrimaryContainer : null,
          showCheckmark: isWordFamily ? true : null,
          materialTapTargetSize: isWordFamily ? MaterialTapTargetSize.padded : null,
          onSelected: (value) => _selectToken(entry.value, value),
        );
      }).toList(),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (listeningSheet || separateWorkbook)
          Card(
            key: ValueKey(listeningSheet ? 'german-listening-marking-sheet' : 'german-separate-marking-workbook'),
            margin: EdgeInsets.zero,
            color: scheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(listeningSheet ? 'Meine Markierungen' : 'Meine Auswahl', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final entry in choices.asMap().entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _multilineMarkingButton(
                        context, entry.key, entry.value, entry.value,
                        _orderedWords.contains(entry.value), theme.textTheme.titleMedium,
                        underlineSelection: true,
                      ),
                    ),
                ],
              ),
            ),
          )
        else if (!_task.usesInlineTokenMarking && isWordFamily)
          Card(
            key: const ValueKey('german-word-family-sheet'),
            margin: EdgeInsets.zero,
            color: scheme.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: wordField,
            ),
          )
        else if (!_task.usesInlineTokenMarking)
          wordField,
        const SizedBox(height: 14),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: _orderedWords.isEmpty
                    ? null
                    : () {
                        setState(() {
                          _orderedWords.clear();
                          _feedback = null;
                        });
                        _emitDraft();
                      },
                child: const Text('Auswahl löschen'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('german-token-submit'),
                onPressed: _orderedWords.isEmpty ? null : _submitSelection,
                child: const Text('Prüfen'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWordOrder(BuildContext context) {
    final isListeningSheet = GermanListeningOrderWorkbook.appliesTo(_task);
    if (isListeningSheet && !_listeningOrderPlayed) {
      return Text(_listeningOrderPlaybackBusy ? 'Der Hörtext wird abgespielt.' : 'Höre zuerst den Hörtext an.', key: const ValueKey('german-listening-order-wait'));
    }
    final isSequenceSheet = GermanSequenceWorkbook.appliesTo(_task);
    final isSentenceSheet = GermanSentenceOrderWorkbook.appliesTo(_task);
    final isAlphabeticalSheet = GermanAlphabeticalWorkbook.appliesTo(_task);
    final isTextSequence =
        _task.competencyId == GermanCompetencyId.textSequence;
    final isAlphabetical =
        _task.competencyId == GermanCompetencyId.alphabeticalOrder ||
        _task.competencyId == GermanCompetencyId.dictionarySkills;
    final emptyPrompt = _task.requiresSpeech
        ? 'Tippe die gehörten Schritte in der richtigen Reihenfolge an.'
        : isTextSequence
        ? 'Tippe die Schritte in der richtigen Reihenfolge an.'
        : isAlphabetical
        ? 'Tippe die Wörter in alphabetischer Reihenfolge an.'
        : 'Tippe die Satzbausteine der Reihe nach an.';
    final undoLabel = _task.requiresSpeech || isTextSequence
        ? 'Letzten Schritt zurück'
        : isAlphabetical
        ? 'Letztes Wort zurück'
        : 'Letzten Baustein zurück';
    final remainingUsed = <String, int>{};
    for (final word in _orderedWords) {
      remainingUsed[word] = (remainingUsed[word] ?? 0) + 1;
    }
    final available = <String>[];
    for (final word in isAlphabeticalSheet
        ? GermanAlphabeticalWorkbook.sourceWords(_task)
        : isSentenceSheet ? GermanSentenceOrderWorkbook.sourceWords(_task)
        : isSequenceSheet ? GermanSequenceWorkbook.sourceSteps(_task)
        : isListeningSheet ? GermanListeningOrderWorkbook.mixed(_task, _presentedChoices()) : _presentedChoices()) {
      final used = remainingUsed[word] ?? 0;
      if (used > 0) {
        remainingUsed[word] = used - 1;
      } else {
        available.add(word);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (isListeningSheet)
          _buildAlphabeticalSheet(context, listening: true)
        else if (isSequenceSheet)
          _buildAlphabeticalSheet(context, sequence: true)
        else if (!isAlphabeticalSheet && !isSentenceSheet)
        Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            _orderedWords.isEmpty ? emptyPrompt : _orderedWords.join(' '),
            style: Theme.of(context).textTheme.titleLarge,
            softWrap: true,
            overflow: TextOverflow.visible,
          ),
        ),
        if (isAlphabeticalSheet && available.isNotEmpty)
          Text('Wörter zum Ordnen', style: Theme.of(context).textTheme.titleMedium),
        if (isSentenceSheet && available.isNotEmpty)
          Text('Satzbausteine', style: Theme.of(context).textTheme.titleMedium),
        if (isSequenceSheet && available.isNotEmpty)
          Text('Arbeitsschritte', style: Theme.of(context).textTheme.titleMedium),
        if (isListeningSheet && available.isNotEmpty)
          Text('Gehörte Teile', style: Theme.of(context).textTheme.titleMedium),
        SizedBox(height: isAlphabeticalSheet || isSentenceSheet || isSequenceSheet || isListeningSheet ? 8 : 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: available
              .asMap()
              .entries
              .map(
                (entry) => FilledButton.tonal(
                  key: ValueKey('german-word-choice-${_task.id}-${entry.key}'),
                  style: _workbookChoiceStyle(context),
                  onPressed: () {
                    setState(() {
                      _orderedWords.add(entry.value);
                      _feedback = null;
                    });
                    _emitDraft();
                  },
                  child: Text(entry.value, softWrap: true, overflow: TextOverflow.visible),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('german-word-undo'),
            onPressed: _orderedWords.isEmpty
                ? null
                : () {
                    setState(() {
                      _orderedWords.removeLast();
                      _feedback = null;
                    });
                    _emitDraft();
                  },
            icon: const Icon(Icons.undo_rounded),
            label: Text(undoLabel),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: _orderedWords.isEmpty
                    ? null
                    : () {
                        setState(() {
                          _orderedWords.clear();
                          _feedback = null;
                        });
                        _emitDraft();
                      },
                child: const Text('Neu ordnen'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('german-word-order-submit'),
                onPressed: _orderedWords.length != _task.choices.length
                    ? null
                    : () => _submit(_orderedWords.join(' ')),
                child: const Text('Prüfen'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWordBuilder(BuildContext context) {
    final blankBase = _task.spellingBlankBase;
    if (blankBase != null) return _buildSpellingBlank(context, blankBase);
    final speech = GermanDirectSpeechTemplate.forTask(_task);
    final selection = speech?.selection(_orderedWords);
    if (speech != null && selection != null) {
      return _buildSpeechInsertion(context, speech, selection.first, selection.last);
    }

    final isDirectSpeech =
        _task.competencyId == GermanCompetencyId.directSpeechPunctuation;
    final emptyPrompt = isDirectSpeech
        ? 'Baue hier den richtig gesetzten Satz.'
        : 'Baue hier das Wort.';
    final partsLabel = isDirectSpeech
        ? 'Satz- und Zeichenbausteine'
        : 'Bausteine';
    final remainingUsed = <String, int>{};
    for (final chunk in _orderedWords) {
      remainingUsed[chunk] = (remainingUsed[chunk] ?? 0) + 1;
    }
    final available = <String>[];
    for (final chunk in _presentedChoices()) {
      final used = remainingUsed[chunk] ?? 0;
      if (used > 0) {
        remainingUsed[chunk] = used - 1;
      } else {
        available.add(chunk);
      }
    }
    final builtWord = _orderedWords.join();
    final isSyllableTask =
        _task.competencyId == GermanCompetencyId.syllableSegmentation;
    final isCompound = GermanCompoundAnalysis.appliesTo(_task);
    final isBasicWord = GermanBasicWordWorkbook.appliesTo(_task);
    final isTransform = GermanSpellingTransform.forTask(_task) != null;
    final isVerbGap = GermanVerbGap.forTask(_task) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (isCompound || isBasicWord)
          _buildCompoundField(context, builtWord, basic: isBasicWord)
        else if (!isTransform && !isVerbGap)
        Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: Text(
              builtWord.isEmpty ? emptyPrompt : builtWord,
              key: const ValueKey('german-word-builder-result'),
              textAlign: TextAlign.center,
              softWrap: true,
              overflow: TextOverflow.visible,
              style: isDirectSpeech
                  ? Theme.of(context).textTheme.titleLarge
                  : Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ),
        if (!isCompound && !isBasicWord && _orderedWords.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          if (isSyllableTask)
            _SyllableBowStrip(parts: _orderedWords)
          else
            Text(
              '$partsLabel: ${_orderedWords.join(' + ')}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: available
              .asMap()
              .entries
              .map(
                (entry) => FilledButton.tonal(
                  key: ValueKey(
                    'german-word-builder-choice-${_task.id}-${entry.key}',
                  ),
                  style: _workbookChoiceStyle(context),
                  onPressed: () {
                    setState(() {
                      _orderedWords.add(entry.value);
                      _feedback = null;
                    });
                    _emitDraft();
                  },
                  child: Text(
                    entry.value,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('german-word-builder-undo'),
            onPressed: _orderedWords.isEmpty
                ? null
                : () {
                    setState(() {
                      _orderedWords.removeLast();
                      _feedback = null;
                    });
                    _emitDraft();
                  },
            icon: const Icon(Icons.undo_rounded),
            label: const Text('Letzten Baustein zurück'),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: _orderedWords.isEmpty
                    ? null
                    : () {
                        setState(() {
                          _orderedWords.clear();
                          _feedback = null;
                        });
                        _emitDraft();
                      },
                child: const Text('Neu bauen'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('german-word-builder-submit'),
                onPressed: builtWord.isEmpty ? null : () => _submit(builtWord),
                child: const Text('Prüfen'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSpeechInsertion(
    BuildContext context,
    GermanDirectSpeechTemplate template,
    String? first,
    String? last,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    void change(String? opening, String? ending) {
      setState(() {
        _orderedWords
          ..clear()
          ..addAll(template.assemble(opening, ending));
        _feedback = null;
      });
      _emitDraft();
    }

    Widget markerGroup({
      required String title,
      required List<String> options,
      required String? selected,
      required bool opening,
    }) {
      // The order is the existing seeded presentation order, not the
      // answer key. A mark signifies the learner's own selection only.
      final presented = _presentedChoices().where(options.contains);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presented.map((chunk) {
              final chosen = selected == chunk;
              final label = opening ? template.openingLabel(chunk) : chunk;
              return MergeSemantics(
                child: Semantics(
                  selected: chosen,
                  child: OutlinedButton(
                    key: ValueKey('german-speech-choice-${template.beforeSpeech ? (opening ? 'start' : 'end') : 'after'}-${options.indexOf(chunk)}'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: chosen ? scheme.primaryContainer : scheme.surface,
                      foregroundColor: chosen ? scheme.onPrimaryContainer : scheme.onSurface,
                      side: BorderSide(color: scheme.outline, width: chosen ? 2 : 1),
                      minimumSize: const Size(48, 48),
                      alignment: AlignmentDirectional.centerStart,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      textStyle: theme.textTheme.titleLarge,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    ),
                    onPressed: () {
                      if (opening) {
                        change(chosen ? null : chunk, last);
                      } else {
                        change(first, chosen ? null : chunk);
                      }
                    },
                    child: Text(label, softWrap: true, overflow: TextOverflow.visible),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Card(
          key: const ValueKey('german-speech-insertion-sheet'),
          margin: EdgeInsets.zero,
          color: scheme.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text('Setze die fehlenden Zeichen ein.', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: scheme.outline, width: 2)),
                  ),
                  child: Text(
                    template.preview(first, last),
                    key: const ValueKey('german-word-builder-result'),
                    style: theme.textTheme.titleLarge?.copyWith(height: 1.4),
                    softWrap: true,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (template.beforeSpeech) ...<Widget>[
          markerGroup(
            title: '1. Vor der wörtlichen Rede',
            options: template.openingChunks,
            selected: first,
            opening: true,
          ),
          const SizedBox(height: 12),
        ],
        markerGroup(
          title: template.beforeSpeech
              ? '2. Am Ende der wörtlichen Rede'
              : 'Am Ende der Rede und beim Begleitsatz',
          options: template.closingChunks,
          selected: last,
          opening: false,
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton(
                onPressed: first == null && last == null
                    ? null
                    : () => change(null, null),
                child: const Text('Auswahl löschen'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('german-word-builder-submit'),
                onPressed: first == null && last == null
                    ? null
                    : () => _submit(_orderedWords.join()),
                child: const Text('Prüfen'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompoundField(BuildContext context, String builtWord, {bool basic = false}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      key: ValueKey(basic ? 'german-basic-word-workbook' : 'german-compound-workbook'),
      margin: EdgeInsets.zero,
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Meine Wortbausteine', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (_orderedWords.isEmpty)
              Text('Wähle die passenden Bausteine.',
                  style: theme.textTheme.bodyMedium)
            else
              Wrap(
                key: const ValueKey('german-compound-parts'),
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (var index = 0; index < _orderedWords.length; index++)
                    Container(
                      key: ValueKey('german-compound-part-$index'),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        border: Border.all(color: scheme.outline),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _orderedWords[index],
                        style: theme.textTheme.titleLarge,
                        softWrap: true,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 14),
            Text(basic ? 'Mein Wort' : 'Zusammengesetztes Wort', style: theme.textTheme.titleSmall),
            Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: scheme.outline, width: 2)),
              ),
              child: Text(
                builtWord.isEmpty ? ' ' : builtWord,
                key: const ValueKey('german-word-builder-result'),
                style: theme.textTheme.headlineSmall,
                softWrap: true,
                overflow: TextOverflow.visible,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpellingBlank(BuildContext context, String base) {
    final theme = Theme.of(context);
    final letters = _presentedChoices()
        .where((choice) => choice != base)
        .toList(growable: false);
    // Keep existing word-builder draft data and full-word evaluation.
    // Legacy partially assembled drafts simply show an empty blank.
    final selected = _orderedWords.length == 2 &&
            _orderedWords.first == base &&
            letters.contains(_orderedWords.last)
        ? _orderedWords.last
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          label: 'Wortanfang $base, letzter Buchstabe ${selected ?? 'fehlt'}',
          excludeSemantics: true,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: <Widget>[
              Text(base, style: theme.textTheme.headlineMedium),
              Container(
                constraints: const BoxConstraints(minWidth: 42),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: theme.colorScheme.onSurface, width: 2),
                  ),
                ),
                child: Text(
                  selected ?? ' ',
                  key: const ValueKey('german-spelling-blank'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            for (final letter in letters)
              FilledButton.tonal(
                key: ValueKey('german-spelling-choice-$letter'),
                style: _workbookChoiceStyle(context),
                onPressed: () {
                  setState(() {
                    _orderedWords
                      ..clear()
                      ..addAll(<String>[base, letter]);
                    _feedback = null;
                  });
                  _emitDraft();
                },
                child: Text(letter),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton(
              key: const ValueKey('german-spelling-clear'),
              onPressed: _orderedWords.isEmpty
                  ? null
                  : () {
                      setState(() {
                        _orderedWords.clear();
                        _feedback = null;
                      });
                      _emitDraft();
                    },
              child: const Text('Lücke leeren'),
            ),
            FilledButton(
              key: const ValueKey('german-word-builder-submit'),
              onPressed: selected == null
                  ? null
                  : () => _submit(_orderedWords.join()),
              child: const Text('Prüfen'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTypedAnswer() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      // InputDecorator's floating label has a single-line height even
      // at a large accessibility text size. Keep the visual label outside
      // that constrained region; the editable field still has a spoken label.
      ExcludeSemantics(
        child: Text(
          GermanStrongParticipleEvidence.isIndependent(_task) ? 'Dein Partizip' :
              GermanVerbPersonEvidence.isIndependent(_task) ? 'Deine Verbform' :
              GermanPluralUmlautEvidence.isIndependent(_task) ? 'Deine Mehrzahl' : 'Deine Antwort',
          key: const ValueKey('german-workbook-writing-label'),
          style: Theme.of(context).textTheme.titleMedium,
          softWrap: true,
          overflow: TextOverflow.visible,
        ),
      ),
      const SizedBox(height: 4),
      Semantics(
        label: GermanStrongParticipleEvidence.isIndependent(_task) ? 'Dein Partizip' :
              GermanVerbPersonEvidence.isIndependent(_task) ? 'Deine Verbform' :
              GermanPluralUmlautEvidence.isIndependent(_task) ? 'Deine Mehrzahl' : 'Deine Antwort',
        child: TextField(
          controller: _answerController,
          // The child's complete writing stays visible and expands the page.
          minLines: (GermanPluralUmlautEvidence.isIndependent(_task) || GermanVerbPersonEvidence.isIndependent(_task) || GermanStrongParticipleEvidence.isIndependent(_task)) ? 1 : 2,
          maxLines: null,
          autocorrect: !GermanPluralUmlautEvidence.isIndependent(_task) && !GermanVerbPersonEvidence.isIndependent(_task) && !GermanStrongParticipleEvidence.isIndependent(_task),
          enableSuggestions: !GermanPluralUmlautEvidence.isIndependent(_task) && !GermanVerbPersonEvidence.isIndependent(_task) && !GermanStrongParticipleEvidence.isIndependent(_task),
          textCapitalization: (GermanPluralUmlautEvidence.isIndependent(_task) || GermanVerbPersonEvidence.isIndependent(_task) || GermanStrongParticipleEvidence.isIndependent(_task))
              ? TextCapitalization.none : TextCapitalization.sentences,
          key: const ValueKey('german-workbook-writing-line'),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.5),
          decoration: InputDecoration(
            filled: false,
            border: const UnderlineInputBorder(),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            ),
          ),
          onChanged: (_) => _scheduleDraftSave(),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) _submit(value);
          },
        ),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: () {
          final value = _answerController.text;
          if (value.trim().isNotEmpty) _submit(value);
        },
        child: const Text('Prüfen'),
      ),
    ],
  );

  Widget _buildCompleted(BuildContext context) {
    final result = _completedResult!;
    final assisted = result.readAloudAssistedAttempts;
    final independent = result.independentAttempts;
    final percent = (result.independentAccuracy * 100).round();
    final evidenceSummary = assisted == 0
        ? '${result.correctFirstTry} von ${result.total} beim ersten Versuch · '
              '${(result.accuracy * 100).round()} %'
        : independent == 0
        ? '${result.correctFirstTry} von ${result.total} direkt richtig · '
              '$assisted mit Vorlesen · selbstständig noch keine Beobachtung'
        : '${result.independentCorrectFirstTry} von $independent '
              'selbstständig direkt richtig · $assisted mit Vorlesen · '
              '$percent % selbstständig';
    final feedback = GermanRoundFeedback.forSession(result);
    return Scaffold(
      appBar: AppBar(title: Text(_completionTitle)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minimumHeight = max(0.0, constraints.maxHeight - 48);
            return SingleChildScrollView(
              key: const ValueKey('german-completion-scroll'),
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minimumHeight),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.check_circle_outline_rounded, size: 72),
                      const SizedBox(height: 20),
                      Text(
                        _completionTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        evidenceSummary,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (result.incorrectAttempts > 0) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          '${result.incorrectAttempts} zusätzliche Versuche – du bist drangeblieben.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 18),
                      Text(
                        feedback.headline,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(feedback.detail, textAlign: TextAlign.center),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        key: const ValueKey('german-round-feedback-replay'),
                        onPressed: () => widget.speak(feedback.spokenText),
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('Feedback anhören'),
                      ),
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const ValueKey('german-round-done'),
                        onPressed: () =>
                            Navigator.of(context).pop(_completedResult),
                        child: const Text('Fertig'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Shows chosen chunks, or a clearly labelled post-submission probe of the
/// student's selected wrong word. Never shows the target count or solution.
class _SyllableBowStrip extends StatelessWidget {
  const _SyllableBowStrip({required this.parts, this.semanticsLabel});

  final List<String> parts;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: semanticsLabel ?? 'Deine gewählten Sprechsilben: ${parts.join(', ')}',
      excludeSemantics: true,
      child: Wrap(
        key: const ValueKey('german-syllable-bows'),
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 8,
        children: <Widget>[
          for (var index = 0; index < parts.length; index++)
            IntrinsicWidth(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      parts[index],
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      height: 15,
                      child: CustomPaint(
                        key: ValueKey('german-syllable-bow-$index'),
                        painter: _SyllableBowPainter(
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SyllableBowPainter extends CustomPainter {
  const _SyllableBowPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final bow = Path()
      ..moveTo(2, 2)
      ..quadraticBezierTo(size.width / 2, size.height - 2, size.width - 2, 2);
    canvas.drawPath(
      bow,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SyllableBowPainter oldDelegate) =>
      oldDelegate.color != color;
}
