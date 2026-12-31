import 'german_competency.dart';
import 'german_task.dart';

enum GermanDirectSpeechError { incomplete, opening, closing, transition, both }

/// A projection of existing choices. It never uses the accepted answer to
/// select which punctuation is displayed or to order the available variants.
class GermanDirectSpeechTemplate {
  const GermanDirectSpeechTemplate._({
    required this.beforeSpeech,
    required this.speaker,
    required this.speech,
    required this.openingChunks,
    required this.closingChunks,
  });

  final bool beforeSpeech;
  final String speaker;
  final String speech;
  final List<String> openingChunks;
  final List<String> closingChunks;

  static GermanDirectSpeechTemplate? forTask(GermanTask task) {
    if (task.competencyId != GermanCompetencyId.directSpeechPunctuation ||
        task.interaction != GermanTaskInteraction.wordBuilder ||
        task.acceptedAnswers.isEmpty ||
        task.choices.toSet().length != task.choices.length ||
        task.requiresSpeech ||
        task.accessiblePrompt != null) {
      return null;
    }
    final opening = RegExp(r'^(.+?)([:,] „)$');
    final closing = RegExp(r'^[.!?“,]+$');
    final following = RegExp(r'^([.!?“ ,]+)([A-Za-zÄÖÜäöüß].*?)([.!?])$');
    final starts = task.choices.where(opening.hasMatch).toList();
    final ends = task.choices.where(closing.hasMatch).toList();
    if (starts.length == 2 && ends.length >= 2 &&
        starts.length + ends.length + 1 == task.choices.length) {
      final speaker = opening.firstMatch(starts.first)!.group(1)!;
      if (starts.every((s) => opening.firstMatch(s)!.group(1) == speaker)) {
        final spoken = task.choices.singleWhere(
          (s) => !starts.contains(s) && !ends.contains(s),
        );
        if (spoken.isNotEmpty && !RegExp(r'[„“.!?]').hasMatch(spoken)) {
          final template = GermanDirectSpeechTemplate._(
            beforeSpeech: true, speaker: speaker, speech: spoken,
            openingChunks: starts, closingChunks: ends,
          );
          if (template._containsAnswers(task)) return template;
        }
      }
    }

    final leadingSpeech = task.choices.where((s) => s.startsWith('„')).toList();
    final followingChunks = task.choices.where(following.hasMatch)
        .where((s) => !s.startsWith('„')).toList();
    if (leadingSpeech.length == 1 && followingChunks.length >= 2 &&
        followingChunks.length + 1 == task.choices.length) {
      final speaker = following.firstMatch(followingChunks.first)!.group(2)!;
      if (followingChunks.every(
        (s) => following.firstMatch(s)!.group(2) == speaker,
      )) {
        final template = GermanDirectSpeechTemplate._(
          beforeSpeech: false, speaker: speaker, speech: leadingSpeech.single,
          openingChunks: const <String>[], closingChunks: followingChunks,
        );
        if (template._containsAnswers(task)) return template;
      }
    }
    return null;
  }

  bool _containsAnswers(GermanTask task) {
    final possible = <String>[
      if (beforeSpeech)
        for (final a in openingChunks)
          for (final b in closingChunks) assemble(a, b).join()
      else
        for (final b in closingChunks) assemble(null, b).join(),
    ];
    return task.acceptedAnswers.every(possible.contains);
  }

  List<String> assemble(String? first, String? last) {
    if (first == null && last == null) return <String>[];
    return <String>[
      if (beforeSpeech && first != null) first,
      speech,
      if (last != null) last,
    ];
  }

  /// Legacy arbitrary word-builder drafts remain usable through the old
  /// interaction; only exactly representable selections are projected.
  ({String? first, String? last})? selection(List<String> stored) {
    String? first;
    String? last;
    for (final part in stored) {
      if (openingChunks.contains(part)) {
        if (first != null) return null;
        first = part;
      } else if (closingChunks.contains(part)) {
        if (last != null) return null;
        last = part;
      } else if (part != speech) {
        return null;
      }
    }
    final canonical = assemble(first, last);
    if (canonical.length != stored.length) return null;
    for (var index = 0; index < canonical.length; index++) {
      if (canonical[index] != stored[index]) return null;
    }
    return (first: first, last: last);
  }

  String openingLabel(String chunk) => chunk.substring(speaker.length);

  String preview(String? first, String? last) {
    if (beforeSpeech) {
      final opening = first == null ? ' ___ ' : openingLabel(first);
      return '$speaker$opening$speech${last ?? ' ___'}';
    }
    return '$speech${last ?? ' ___ $speaker ___'}';
  }

  GermanDirectSpeechError? classify(
    GermanTask task,
    List<String> stored,
  ) {
    final given = selection(stored);
    if (given == null || task.accepts(stored.join())) return null;
    if (given.last == null || (beforeSpeech && given.first == null)) {
      return GermanDirectSpeechError.incomplete;
    }
    if (!beforeSpeech) {
      if (task.acceptedAnswers.length != 1) return null;
      final expected = task.acceptedAnswers.single;
      final expectedEnding = expected.substring(speech.length);
      // Exact comparison: only the separating comma was omitted.
      if (expectedEnding.contains('“,') &&
          given.last == expectedEnding.replaceFirst('“,', '“')) {
        return GermanDirectSpeechError.transition;
      }
      return GermanDirectSpeechError.closing;
    }
    // Infer only which of the observed slots differs, not the cause.
    if (task.acceptedAnswers.length != 1) return null;
    final expected = task.acceptedAnswers.single;
    final firstMatches = expected.startsWith(given.first!);
    final lastMatches = expected.endsWith(given.last!);
    if (!firstMatches && !lastMatches) return GermanDirectSpeechError.both;
    if (!firstMatches) return GermanDirectSpeechError.opening;
    if (!lastMatches) return GermanDirectSpeechError.closing;
    return null;
  }
}
