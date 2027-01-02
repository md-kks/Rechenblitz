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
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dot_workbook_preview_test.dart' as preview;
import 'dot_workbook_v43_preview_test.dart' show reveal;

class _FixedEquation extends StructuredExerciseGenerator {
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
        'In einer Schachtel sind 18 Karten. 7 Karten werden weggenommen. Welche Rechnung passt?',
    answer: 0,
    hint: 'Prüfe die Handlung.',
    key: 'story:equation:-:18:7',
    choices: ['18 − 7', '18 + 7', '7 − 18', '18 − 6'],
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
  testWidgets('equation actual swapped source roles preview', (tester) async {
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
            exerciseGenerator: _FixedEquation(),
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

    await tap(find.byKey(const ValueKey('touch-story-equation-left-1')));
    await tap(find.byKey(const ValueKey('touch-story-equation-right-0')));
    await tap(find.byKey(const ValueKey('touch-story-equation-op-1')));
    await tap(find.byKey(const ValueKey('touch-story-equation-submit')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    final feedback = find.textContaining('Du hast die Angaben vertauscht');
    await reveal(tester, feedback, list);
    expect(feedback, findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-sachrechnung-quellen.png'),
    );
  });
  testWidgets('final consonant actual error and own checking word preview', (
    tester,
  ) async {
    preview.screen(tester);
    final exercise = GermanTaskCatalog.byId('g3-final-consonant-sieb')!;
    await tester.pumpWidget(
      RepaintBoundary(
        key: preview.screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: preview.theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.third,
            tasks: [exercise],
            speak: (_) async {},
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

    for (var attempt = 0; attempt < 2; attempt++) {
      await tap(find.byKey(const ValueKey('german-spelling-choice-p')));
      await tap(find.byKey(const ValueKey('german-word-builder-submit')));
    }
    final hint = GermanSupportCatalog.secondHintForTask(
      exercise,
      mistakeKind: GermanMistakeKind.spelling,
    );
    await reveal(tester, find.text(hint), list);
    expect(find.text(hint), findsOneWidget);
    expect(find.text('Siebe'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-endkonsonant-pruefwort.png'),
    );
  });
}
