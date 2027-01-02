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

class _FixedCalculation extends StructuredExerciseGenerator {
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
        'Auf einem Tisch liegen 18 Karten. 7 Karten werden weggenommen. Wie viele bleiben?',
    answer: 11,
    hint: 'Die passende Rechnung ist 18 − 7.',
    key: 'story:calc:-:18:7',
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
  testWidgets('calculation actual wrong number preview', (tester) async {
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
            exerciseGenerator: _FixedCalculation(),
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

    for (final digit in ['2', '5']) {
      await tap(find.descendant(of: find.byKey(const ValueKey('number-pad-grid')), matching: find.text(digit)));
    }
    await tap(find.byKey(const ValueKey('number-pad-submit')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    final feedback = find.textContaining('Deine Zahl passt zu einer anderen Rechenart');
    await reveal(tester, feedback, list);
    expect(feedback, findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-sachrechnung-eigene-zahl.png'),
    );
  });
  testWidgets('participle own writing and specific help preview', (
    tester,
  ) async {
    preview.screen(tester);
    final exercise = GermanTaskCatalog.byId('g4-strong-participle-write-sing')!;
    await tester.pumpWidget(
      RepaintBoundary(
        key: preview.screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: preview.theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.fourth,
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

    final field = find.byKey(const ValueKey('german-workbook-writing-line'));
    for (final answer in ['gesungt', 'sungen']) {
      await reveal(tester, field, list);
      await tester.enterText(field, answer);
      await tester.pumpAndSettle();
      await tap(find.widgetWithText(FilledButton, 'Prüfen'));
    }
    final hint = GermanSupportCatalog.secondHintForTask(
      exercise,
      mistakeKind: GermanMistakeKind.wordBuilding,
    );
    await reveal(tester, find.text(hint), list);
    expect(find.text(hint), findsOneWidget);
    expect(find.text('gesungen'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-partizip-schreibzeile.png'),
    );
  });
}
