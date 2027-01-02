import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/learning_subject.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dot_workbook_preview_test.dart' as preview;
import 'dot_workbook_v43_preview_test.dart' show reveal;

class _FixedTrip extends StructuredExerciseGenerator {
  @override
  StructuredExercise generate({
    required TrainingMode mode,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
    GradeLevel gradeLevel = GradeLevel.second,
    bool transferEmphasis = false,
  }) => const StructuredExercise(
    mode: TrainingMode.wordProblems,
    prompt:
        'Zu einem Ausflug fahren 20 Kinder und 5 Erwachsene mit. Außerdem werden 5 Bälle eingepackt. Wie viele Personen fahren mit? Welche Rechnung passt?',
    answer: 0,
    hint: 'Prüfe jede Angabe.',
    key: 'story:transfer:irrelevant:20:5:5',
    choices: ['20 + 5', '20 + 5', '5 + 5', '20 − 5'],
    maxAnswerValue: 25,
  );
}

void main() {
  setUpAll(() async {
    await preview.loadFont('Roboto', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
    await preview.loadFont('Ahem', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
    await preview.loadFont('MaterialIcons', ['MaterialIcons-Regular.otf']);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('trip actual extra irrelevant fact with equal number', (
    tester,
  ) async {
    preview.screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.hundred;
    await tester.pumpWidget(
      RepaintBoundary(
        key: preview.screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: preview.theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: TrainingMode.wordProblems,
            targetTasks: 2,
            exerciseGenerator: _FixedTrip(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('structured-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    Future<void> tap(Finder f) async {
      await reveal(tester, f, list);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    for (final n in [0, 1, 2]) {
      await tap(find.byKey(ValueKey('touch-story-fact-$n')));
    }
    await tap(find.byKey(const ValueKey('touch-story-facts-submit')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    await reveal(tester, find.textContaining('zusätzlich die Bälle'), list);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-ausflug-relevante-angaben.png'),
    );
  });

  testWidgets('main idea actual peripheral spoken detail preview', (
    tester,
  ) async {
    preview.screen(tester);
    final exercise = GermanTaskCatalog.byId('g4-listen-main-mark-paper')!;
    final spoken = <String>[];
    await tester.pumpWidget(
      RepaintBoundary(
        key: preview.screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: preview.theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.fourth,
            tasks: [exercise],
            speak: (value) async {
              spoken.add(value);
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).first;
    Future<void> tap(Finder f) async {
      await reveal(tester, f, list);
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byKey(const ValueKey('german-listening-replay')));
    expect(spoken, [exercise.spokenText]);
    for (final value in [...exercise.acceptedAnswers, 'Die Kiste ist blau.']) {
      await tap(find.widgetWithText(OutlinedButton, value));
    }
    await tap(find.byKey(const ValueKey('german-token-submit')));
    final feedback = find.text(
      'Eine markierte Nebenangabe wurde wirklich gesagt, gehört aber nicht zu den Hauptaussagen.',
    );
    await reveal(tester, feedback, list);
    expect(find.text(exercise.spokenText!), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-hoerhauptaussage.png'),
    );
  });
}
