import '../../core/grade_level.dart';
import 'german_compound_error.dart';
import 'german_alphabetical_workbook.dart';
import 'german_sentence_order_workbook.dart';
import 'german_sequence_workbook.dart';
import 'german_direct_speech_template.dart';
import 'german_spelling_transform.dart';
import 'german_verb_gap.dart';
import 'german_mistake_kind.dart';
import 'german_session.dart';
import 'german_task.dart';
import 'german_writing_workbook.dart';
import 'german_listening_choice_workbook.dart';
import 'german_task_catalog.dart';

class GermanRoundDraft {
  const GermanRoundDraft({
    required this.gradeLevel,
    required this.taskIds,
    required this.currentIndex,
    required this.startedAt,
    required this.updatedAt,
    required this.completedResults,
    this.incorrectAttempts = 0,
    this.currentFirstMistakeKind,
    this.currentLastMistakeKind,
    this.currentCompoundError,
    this.currentDirectSpeechError,
    this.currentSpellingTransformError,
    this.currentVerbGapError,
    this.currentAlphabeticalError,
    this.currentSentenceOrderError,
    this.currentSequenceError,
    this.currentSentencePairError,
    this.currentListeningChoiceError,
    this.currentWritingWorkbookError,
    this.currentRuleChoiceAnswer,
    this.currentListeningOrderPlayed = false,
    this.currentAnswer = '',
    this.currentOrderedWords = const <String>[],
    this.currentReadAloudUsed = false,
    this.assignmentPayload,
    this.sessionKind = GermanSessionKind.practice,
  });

  static const maxAge = Duration(days: 7);

  final GradeLevel gradeLevel;
  final List<String> taskIds;
  final int currentIndex;
  final DateTime startedAt;
  final DateTime updatedAt;
  final List<GermanTaskResult> completedResults;
  final int incorrectAttempts;
  final GermanMistakeKind? currentFirstMistakeKind;
  final GermanMistakeKind? currentLastMistakeKind;
  final GermanCompoundError? currentCompoundError;
  final GermanDirectSpeechError? currentDirectSpeechError;
  final GermanSpellingTransformError? currentSpellingTransformError;
  final GermanVerbGapError? currentVerbGapError;
  final GermanAlphabeticalError? currentAlphabeticalError;
  final GermanSentenceOrderError? currentSentenceOrderError;
  final GermanSequenceError? currentSequenceError;
  final GermanSentencePairError? currentSentencePairError;
  final GermanListeningChoiceError? currentListeningChoiceError;
  final GermanWritingWorkbookError? currentWritingWorkbookError;
  final String? currentRuleChoiceAnswer;
  final bool currentListeningOrderPlayed;
  final String currentAnswer;
  final List<String> currentOrderedWords;
  final bool currentReadAloudUsed;
  final String? assignmentPayload;
  final GermanSessionKind sessionKind;

  int get totalTasks => taskIds.length;
  int get nextTaskNumber => currentIndex + 1;

  bool isResumableFor(GradeLevel grade, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    if (gradeLevel != grade || taskIds.isEmpty) return false;
    if (currentIndex < 0 || currentIndex >= taskIds.length) return false;
    if (completedResults.length != currentIndex) return false;
    if (incorrectAttempts < 0) return false;
    if (reference.difference(updatedAt) > maxAge) return false;
    return resolveTasks() != null;
  }

  List<GermanTask>? resolveTasks() {
    final resolved = <GermanTask>[];
    for (final id in taskIds) {
      final task = GermanTaskCatalog.byId(id);
      if (task == null || task.recommendedFromGrade.index > gradeLevel.index) {
        return null;
      }
      resolved.add(task);
    }
    return resolved;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'v': 1,
    'gradeLevel': gradeLevel.name,
    'taskIds': taskIds,
    'currentIndex': currentIndex,
    'startedAt': startedAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'completedResults': completedResults
        .map((value) => value.toJson())
        .toList(),
    'incorrectAttempts': incorrectAttempts,
    if (currentFirstMistakeKind != null)
      'currentFirstMistakeKind': currentFirstMistakeKind!.name,
    if (currentLastMistakeKind != null)
      'currentLastMistakeKind': currentLastMistakeKind!.name,
    if (currentCompoundError != null)
      'currentCompoundError': currentCompoundError!.name,
    if (currentDirectSpeechError != null)
      'currentDirectSpeechError': currentDirectSpeechError!.name,
    if (currentSpellingTransformError != null)
      'currentSpellingTransformError': currentSpellingTransformError!.name,
    if (currentVerbGapError != null)
      'currentVerbGapError': currentVerbGapError!.name,
    if (currentAlphabeticalError != null)
      'currentAlphabeticalError': currentAlphabeticalError!.name,
    if (currentSentenceOrderError != null)
      'currentSentenceOrderError': currentSentenceOrderError!.name,
    if (currentSequenceError != null)
      'currentSequenceError': currentSequenceError!.name,
    if (currentSentencePairError != null)
      'currentSentencePairError': currentSentencePairError!.name,
    if (currentListeningChoiceError != null)
      'currentListeningChoiceError': currentListeningChoiceError!.name,
    if (currentWritingWorkbookError != null)
      'currentWritingWorkbookError': currentWritingWorkbookError!.name,
    if (currentRuleChoiceAnswer != null)
      'currentRuleChoiceAnswer': currentRuleChoiceAnswer,
    if (currentListeningOrderPlayed) 'currentListeningOrderPlayed': true,
    'currentAnswer': currentAnswer,
    'currentOrderedWords': currentOrderedWords,
    'currentReadAloudUsed': currentReadAloudUsed,
    'assignmentPayload': assignmentPayload,
    'sessionKind': sessionKind.name,
  };

  factory GermanRoundDraft.fromJson(Map<String, dynamic> json) {
    if (json['v'] != 1) throw const FormatException('unsupported draft');
    final rawIds = json['taskIds'];
    final rawResults = json['completedResults'];
    final rawOrderedWords = json['currentOrderedWords'];
    if (rawIds is! List<dynamic> || rawResults is! List<dynamic>) {
      throw const FormatException('draft content missing');
    }
    return GermanRoundDraft(
      gradeLevel: GradeLevel.values.byName(json['gradeLevel'] as String),
      taskIds: rawIds.cast<String>().toList(growable: false),
      currentIndex: (json['currentIndex'] as num).toInt(),
      startedAt: DateTime.parse(json['startedAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      completedResults: rawResults
          .map(
            (value) => GermanTaskResult.fromJson(value as Map<String, dynamic>),
          )
          .toList(growable: false),
      incorrectAttempts: (json['incorrectAttempts'] as num?)?.toInt() ?? 0,
      currentFirstMistakeKind: _parseMistakeKind(
        json['currentFirstMistakeKind'],
      ),
      currentLastMistakeKind: _parseMistakeKind(
        json['currentLastMistakeKind'],
      ),
      currentCompoundError: _parseCompoundError(json['currentCompoundError']),
      currentDirectSpeechError: _parseDirectSpeechError(json['currentDirectSpeechError']),
      currentSpellingTransformError: _parseSpellingTransformError(json['currentSpellingTransformError']),
      currentVerbGapError: _parseVerbGapError(json['currentVerbGapError']),
      currentAlphabeticalError: _parseAlphabeticalError(json['currentAlphabeticalError']),
      currentSentenceOrderError: _parseSentenceOrderError(json['currentSentenceOrderError']),
      currentSequenceError: _parseSequenceError(json['currentSequenceError']),
      currentSentencePairError: _parseSentencePairError(json['currentSentencePairError']),
      currentListeningChoiceError: _parseListeningChoiceError(json['currentListeningChoiceError']),
      currentWritingWorkbookError: _parseWritingWorkbookError(json['currentWritingWorkbookError']),
      currentRuleChoiceAnswer: json['currentRuleChoiceAnswer'] is String ? json['currentRuleChoiceAnswer'] as String : null,
      currentListeningOrderPlayed: json['currentListeningOrderPlayed'] == true,
      currentAnswer: json['currentAnswer'] as String? ?? '',
      currentOrderedWords: rawOrderedWords is List<dynamic>
          ? rawOrderedWords.whereType<String>().toList(growable: false)
          : const <String>[],
      currentReadAloudUsed: json['currentReadAloudUsed'] as bool? ?? false,
      assignmentPayload: json['assignmentPayload'] as String?,
      sessionKind: _parseSessionKind(json['sessionKind']),
    );
  }

  static GermanWritingWorkbookError? _parseWritingWorkbookError(Object? raw) {
    for (final value in GermanWritingWorkbookError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanListeningChoiceError? _parseListeningChoiceError(Object? raw) {
    for (final value in GermanListeningChoiceError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanSentencePairError? _parseSentencePairError(Object? raw) {
    for (final value in GermanSentencePairError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanSequenceError? _parseSequenceError(Object? raw) {
    for (final value in GermanSequenceError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanSentenceOrderError? _parseSentenceOrderError(Object? raw) {
    for (final value in GermanSentenceOrderError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanAlphabeticalError? _parseAlphabeticalError(Object? raw) {
    for (final value in GermanAlphabeticalError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanVerbGapError? _parseVerbGapError(Object? raw) {
    for (final value in GermanVerbGapError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanSpellingTransformError? _parseSpellingTransformError(Object? raw) {
    for (final value in GermanSpellingTransformError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanDirectSpeechError? _parseDirectSpeechError(Object? raw) {
    for (final value in GermanDirectSpeechError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanCompoundError? _parseCompoundError(Object? raw) {
    for (final value in GermanCompoundError.values) {
      if (value.name == raw) return value;
    }
    return null;
  }

  static GermanMistakeKind? _parseMistakeKind(Object? raw) {
    if (raw is String) {
      for (final value in GermanMistakeKind.values) {
        if (value.name == raw) return value;
      }
    }
    return null;
  }

  static GermanSessionKind _parseSessionKind(Object? raw) {
    if (raw is String) {
      for (final value in GermanSessionKind.values) {
        if (value.name == raw) return value;
      }
    }
    return GermanSessionKind.practice;
  }
}
