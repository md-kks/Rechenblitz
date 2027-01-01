import '../../core/grade_level.dart';
import 'german_session.dart';

class GermanHistoryScope {
  const GermanHistoryScope._();

  static List<GermanSessionResult> unique(
    Iterable<GermanSessionResult> history,
  ) {
    final seen = <String>{};
    final values = <GermanSessionResult>[];
    for (final session in history) {
      if (seen.add(session.evidenceIdentity)) values.add(session);
    }
    return values;
  }

  /// Canonical analytics-only order. Keep [unique] in insertion order for
  /// storage and UI consumers; equal-time sessions have a stable tie break.
  static List<GermanSessionResult> chronological(
    Iterable<GermanSessionResult> sessions,
  ) {
    final ordered = sessions.toList();
    ordered.sort((a, b) {
      final finish = a.finishedAt.compareTo(b.finishedAt);
      if (finish != 0) return finish;
      final start = a.startedAt.compareTo(b.startedAt);
      if (start != 0) return start;
      return a.evidenceIdentity.compareTo(b.evidenceIdentity);
    });
    return ordered;
  }

  static List<GermanSessionResult> throughGrade(
    Iterable<GermanSessionResult> history,
    GradeLevel gradeLevel,
  ) => unique(
    history.where((session) => session.gradeLevel.index <= gradeLevel.index),
  );
}
