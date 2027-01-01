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

class _FixedStory extends StructuredExerciseGenerator {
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
        'Eine Klasse sammelt 42 Kastanien, eine andere 26. Um wie viele Kastanien hat die erste Klasse mehr gesammelt?',
    answer: 16,
    hint: 'Vergleiche beide Mengen.',
    key: 'story:transfer:difference:42:26',
    maxAnswerValue: 100,
  );
}

Future<void> reveal(WidgetTester tester, Finder finder, Finder scroll) async {
  if (finder.evaluate().isEmpty) {
    tester.state<ScrollableState>(scroll).position.jumpTo(0);
    await tester.pumpAndSettle();
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: scroll,
        maxScrolls: 100,
      );
    }
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  expect(finder.hitTestable(), findsOneWidget);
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
  testWidgets('comparison known quantity error native preview', (tester) async {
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
            exerciseGenerator: _FixedStory(),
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
    final slider = find.byKey(const ValueKey('touch-story-difference-slider'));
    await reveal(tester, slider, list);
    final r = tester.getRect(slider);
    final initial = tester.widget<Slider>(slider);
    const n = 42;
    double x =
        r.left +
        20 +
        (r.width - 40) * (n - initial.min) / (initial.max - initial.min);
    for (var i = 0; i < 8; i++) {
      await tester.tapAt(
        Offset(x.clamp(r.left + 1, r.right - 1).toDouble(), r.center.dy),
      );
      await tester.pumpAndSettle();
      final current = tester.widget<Slider>(slider).value;
      if (current.round() == n) break;
      x += (n - current) * (r.width - 40) / (initial.max - initial.min);
    }
    expect(tester.widget<Slider>(slider).value, n);
    final submit = find.byKey(const ValueKey('touch-story-difference-submit'));
    await reveal(tester, submit, list);
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    final feedback = find.textContaining('Das ist eine gegebene Menge');
    await reveal(tester, feedback, list);
    expect(
      find.byKey(const ValueKey('touch-story-difference-bars')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-kastanien-vergleich.png'),
    );
  });
  testWidgets('plant sequence actual first dependency preview', (tester) async {
    preview.screen(tester);
    final plant = GermanTaskCatalog.tasks.firstWhere(
      (t) => t.id == 'g4-sequence-plant',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: preview.screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: preview.theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.fourth,
            tasks: [plant],
            speak: (_) async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).first;
    final wrong = find.widgetWithText(FilledButton, 'D – C – B – A');
    await reveal(tester, wrong, list);
    await tester.tap(wrong);
    await tester.pumpAndSettle();
    final line = find.byKey(const ValueKey('german-coded-sequence-line'));
    await reveal(tester, line, list);
    expect(tester.widget<Text>(line).data, 'D – C – B – A');
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(preview.screenshotKey),
      matchesGoldenFile('goldens/dot-pflanzen-kennzeichen.png'),
    );
  });
}
