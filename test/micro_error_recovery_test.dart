import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/micro_error_recovery.dart';
import 'package:rechenblitz/models/training.dart';

MicroCompetencyObservation item(
  String task,
  DateTime at, {
  bool correct = true,
  bool help = false,
  int helpLevel = 0,
  int responseMs = 1200,
  TrainingMode mode = TrainingMode.practice,
  GradeLevel grade = GradeLevel.second,
}) => MicroCompetencyObservation(
  id: MicroCompetencyId.additionTenBridge,
  occurredAt: at,
  correct: correct,
  evidenceWeight: 1,
  source: MicroEvidenceSource.practice,
  usedHelp: help,
  helpLevel: helpLevel,
  mode: mode,
  gradeLevel: grade,
  numberRange: NumberRangeLevel.hundred,
  taskKey: task,
  responseMs: responseMs,
);

void main() {
  test(
    'math recovery counts only comparable consecutive independent attempts',
    () {
      final t = DateTime(2026, 12, 1, 10);
      final observations = <MicroCompetencyObservation>[
        item('a', t, correct: false, responseMs: 1200),
        item('b', t.add(const Duration(minutes: 2)), responseMs: 1500),
        item('c', t.add(const Duration(minutes: 4)), correct: false),
        item(
          'd',
          t.add(const Duration(minutes: 6)),
          correct: true,
          help: true,
          helpLevel: 1,
        ),
        item(
          'e',
          t.add(const Duration(hours: 2)),
          correct: false,
          responseMs: 900,
        ),
        item('f', t.add(const Duration(hours: 2, minutes: 2)), responseMs: 800),
        item('g', t.add(const Duration(hours: 2, minutes: 5)), correct: false),
        item('g', t.add(const Duration(hours: 2, minutes: 6))),
      ];

      final summary = MicroErrorRecoverySummary.analyze(
        observations: observations.reversed,
        competency: MicroCompetencyId.additionTenBridge,
        gradeLevel: GradeLevel.second,
        numberRange: NumberRangeLevel.hundred,
      );
      expect(summary.transitions, 2);
      expect(summary.nextCorrect, 2);
      expect(summary.nextSlower, 1);
    },
  );

  test('math recovery ignores unsupported time and grade comparisons', () {
    final t = DateTime(2026, 12, 1, 10);
    final summary = MicroErrorRecoverySummary.analyze(
      observations: [
        item('a', t, correct: false),
        item('b', t.add(const Duration(minutes: 31))),
        item('c', t.add(const Duration(hours: 1)), correct: false),
        item(
          'd',
          t.add(const Duration(hours: 1, minutes: 1)),
          grade: GradeLevel.third,
        ),
        item('e', t.add(const Duration(hours: 2)), correct: false),
        item(
          'f',
          t.add(const Duration(hours: 2, minutes: 1)),
          mode: TrainingMode.minus,
        ),
      ],
      competency: MicroCompetencyId.additionTenBridge,
      gradeLevel: GradeLevel.second,
      numberRange: NumberRangeLevel.hundred,
    );
    expect(summary.transitions, 0);
  });

  test('historical help-level data cannot become independent evidence', () {
    final raw = item('guided', DateTime(2026, 12, 1)).toJson()
      ..['helpLevel'] = 2
      ..['usedHelp'] = false;
    final restored = MicroCompetencyObservation.fromJson(raw);
    expect(restored.usedHelp, isTrue);
    expect(restored.helpLevel, 2);
  });
}
