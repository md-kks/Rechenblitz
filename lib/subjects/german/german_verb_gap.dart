import 'german_competency.dart';
import 'german_task.dart';

enum GermanVerbGapKind { present, pastRegular, pastStrong, perfectRegular, perfectStrong }
enum GermanVerbGapError { incomplete, sequence, wrongPart }

/// Projection of a single, literal authored gap; never creates a new answer.
class GermanVerbGap {
  const GermanVerbGap._({
    required this.reference,
    required this.prefix,
    required this.suffix,
    required this.kind,
    required this.targetParts,
  });

  final String reference;
  final String prefix;
  final String suffix;
  final GermanVerbGapKind kind;
  final List<String> targetParts;

  static GermanVerbGap? forTask(GermanTask task) {
    if ((task.competencyId != GermanCompetencyId.verbInflection &&
            task.competencyId != GermanCompetencyId.verbTenses) ||
        task.interaction != GermanTaskInteraction.wordBuilder ||
        task.requiresSpeech ||
        task.accessiblePrompt != null ||
        task.acceptedAnswers.length != 1 ||
        task.choices.toSet().length != task.choices.length ||
        task.choices.length > 8) {
      return null;
    }
    final original = task.prompt;
    if ('___'.allMatches(original).length != 1) return null;
    late final String reference;
    late final String sentence;
    final source = original.split(' · Grundform: ');
    if (source.length == 2 && source[1].trim().isNotEmpty) {
      reference = 'Grundform: ${source[1]}';
      sentence = source.first;
    } else if (source.length == 1) {
      final yesterday = original.indexOf(' Gestern ');
      if (!original.startsWith('Heute ') || yesterday < 0) return null;
      reference = original.substring(0, yesterday);
      sentence = original.substring(yesterday + 1);
    } else {
      return null;
    }
    final fields = sentence.split('___');
    if (fields.length != 2 || fields.first.isEmpty || fields.last.isEmpty) return null;
    final accepted = task.acceptedAnswers.single;
    final solutions = <List<String>>[];
    void search(String suffix, List<String> available, List<String> parts) {
      if (solutions.length > 1) return;
      if (suffix.isEmpty) {
        solutions.add(parts);
        return;
      }
      for (var i = 0; i < available.length; i++) {
        final part = available[i];
        if (part.isNotEmpty && suffix.startsWith(part)) {
          search(suffix.substring(part.length),
              <String>[...available]..removeAt(i), <String>[...parts, part]);
        }
      }
    }
    search(accepted, task.choices, const <String>[]);
    if (solutions.length != 1) return null;
    final target = solutions.single;
    final GermanVerbGapKind kind;
    if (task.competencyId == GermanCompetencyId.verbInflection) {
      kind = GermanVerbGapKind.present;
    } else if (sentence.startsWith('Gestern ')) {
      kind = target.last == 'te' ? GermanVerbGapKind.pastRegular : GermanVerbGapKind.pastStrong;
    } else {
      if (!task.instruction.contains('Perfekt') || target.first != 'ge') return null;
      if (target.last == 't') {
        kind = GermanVerbGapKind.perfectRegular;
      } else if (target.last == 'en') {
        kind = GermanVerbGapKind.perfectStrong;
      } else {
        return null;
      }
    }
    return GermanVerbGap._(
      reference: reference, prefix: fields.first, suffix: fields.last,
      kind: kind, targetParts: target,
    );
  }

  String preview(String word) => '$prefix${word.isEmpty ? '___' : word}$suffix';

  GermanVerbGapError? classify(GermanTask task, List<String> selected) {
    if (selected.isEmpty || task.accepts(selected.join()) ||
        selected.toSet().length != selected.length ||
        selected.any((part) => !task.choices.contains(part))) return null;
    if (selected.any((part) => !targetParts.contains(part))) return GermanVerbGapError.wrongPart;
    var current = 0;
    for (final part in targetParts) {
      if (current < selected.length && selected[current] == part) current++;
    }
    if (current == selected.length && selected.length < targetParts.length) {
      return GermanVerbGapError.incomplete;
    }
    return GermanVerbGapError.sequence;
  }
}
