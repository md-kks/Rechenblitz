import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/learning_subject.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/widgets/touch_answer_interaction.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_support_catalog.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dot_workbook_preview_test.dart' as preview;
import 'dot_workbook_v43_preview_test.dart' show reveal;

class _FixedInterpret extends StructuredExerciseGenerator {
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
        'Mara hat 12 Sticker und bekommt 5 dazu. Die Rechnung 12 + 5 = 17 ist schon gelöst. Welche Antwort passt zur Situation?',
    answer: 2,
    hint: 'Prüfe die Bedeutung.',
    key: 'story:interpret:+:12:5:17',
    choices: ['Mara hat 17 Sticker abgegeben.', 'Im Raum sind 17 Kinder.', 'Mara hat jetzt 17 Sticker.', 'Es kommen noch 17 Sticker dazu.'],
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
  testWidgets('interpretation actual wrong meaning preview', (tester) async {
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
            exerciseGenerator: _FixedInterpret(),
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

    final plan = tester.widget<TouchAnswerInteraction>(find.byType(TouchAnswerInteraction)).plan;
    await tap(find.byKey(ValueKey('touch-story-interpretation-meaning-${(plan.correctSelectionIndexes[0]+1)%plan.dataLabels.length}')));
    await tap(find.byKey(ValueKey('touch-story-interpretation-unit-${plan.correctSelectionIndexes[1]}')));
    await tap(find.byKey(const ValueKey('touch-story-interpretation-submit')));
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    final feedback = find.textContaining('Deine Einheit passt');
    await reveal(tester, feedback, list);
    expect(feedback, findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-sachrechnung-deutung.png'),
    );
  });
  testWidgets('plural own written form and specific help preview', (
    tester,
  ) async {
    preview.screen(tester);
    final exercise = GermanTaskCatalog.byId('g2-plural-write-hut')!;
    await tester.pumpWidget(
      RepaintBoundary(
        key: preview.screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: preview.theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.second,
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
    for (final answer in ['Hute', 'Hüten']) {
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
    expect(find.text('Hüte'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-mehrzahl-schreibzeile.png'),
    );
  });
}
