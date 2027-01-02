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
import 'package:rechenblitz/subjects/german/german_listening_order_workbook.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dot_workbook_preview_test.dart' as preview;
import 'dot_workbook_v43_preview_test.dart' show reveal;

class _FixedLibrary extends StructuredExerciseGenerator {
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
        'In der Schulbibliothek stehen 42 Bücher. 13 neue Bücher werden einsortiert. Später werden 9 Bücher ausgeliehen. Wie viele stehen danach im Regal?',
    answer: 46,
    hint: 'Rechne in zwei Schritten.',
    key: 'story:multi:library:42:13:9',
    maxAnswerValue: 100,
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
  testWidgets('multi-step actual omitted second change preview', (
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
            exerciseGenerator: _FixedLibrary(),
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

    for (final digit in ['5', '5']) {
      await tap(
        find.descendant(
          of: find.byKey(const ValueKey('number-pad-grid')),
          matching: find.text(digit),
        ),
      );
    }
    await tap(find.byKey(const ValueKey('number-pad-submit')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    await reveal(
      tester,
      find.textContaining('Das passt zur Menge nach dem ersten Schritt'),
      list,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-buecher-zwei-schritte.png'),
    );
  });
  testWidgets('audio chronology correct beginning wrong later order preview', (
    tester,
  ) async {
    preview.screen(tester);
    final exercise = GermanTaskCatalog.byId('g2-retell-order-card')!;
    final canonical = GermanListeningOrderWorkbook.canonical(exercise)!;
    final spoken = <String>[];
    await tester.pumpWidget(
      RepaintBoundary(
        key: preview.screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: preview.theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.second,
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

    Future<void> put(List<String> values) async {
      for (final value in values) {
        await tap(find.widgetWithText(FilledButton, value));
      }
      await tap(find.byKey(const ValueKey('german-word-order-submit')));
    }

    await tap(find.byKey(const ValueKey('german-listening-replay')));
    await put([canonical[1], canonical[0], canonical[2]]);
    expect(
      find.text(
        'Noch nicht. Das gewählte erste Ereignis passt nicht zum Anfang der Geschichte.',
      ),
      findsOneWidget,
    );
    await tap(find.byKey(const ValueKey('german-listening-replay')));
    await tap(find.widgetWithText(OutlinedButton, 'Neu ordnen'));
    await put([canonical[0], canonical[2], canonical[1]]);
    final feedback = find.text(
      'Der Anfang passt. Prüfe, welches Ereignis danach und welches zuletzt geschieht.',
    );
    await reveal(tester, feedback, list);
    expect(spoken, [exercise.spokenText, exercise.spokenText]);
    expect(find.text(exercise.spokenText!), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-chronologie-hoeren.png'),
    );
  });
}
