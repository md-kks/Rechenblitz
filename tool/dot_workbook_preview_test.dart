import 'dart:io';
import 'package:rechenblitz/models/body_property_given.dart';
import 'package:rechenblitz/widgets/workbook_body_property.dart';
import 'package:rechenblitz/subjects/german/german_practice_planner.dart';
import 'package:rechenblitz/subjects/german/german_task.dart';
import 'package:rechenblitz/subjects/german/german_session.dart';
import 'package:rechenblitz/subjects/german/german_mistake_kind.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/widgets/german_workbook_picture.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/core/accessibility_preferences.dart';
import 'package:rechenblitz/core/learning_app_theme.dart';
import 'package:rechenblitz/core/learning_subject.dart';
import 'package:rechenblitz/models/math_fact.dart';
import 'package:rechenblitz/models/curriculum_exercise.dart';
import 'package:rechenblitz/models/cube_net.dart';
import 'package:rechenblitz/models/micro_competency.dart';
import 'package:rechenblitz/models/training.dart';
import 'package:rechenblitz/screens/training_screen.dart';
import 'package:rechenblitz/screens/curriculum_training_screen.dart';
import 'package:rechenblitz/models/structured_exercise.dart';
import 'package:rechenblitz/screens/structured_training_screen.dart';
import 'package:rechenblitz/services/adaptive_engine.dart';
import 'package:rechenblitz/services/app_controller.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_reading_evidence_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_reading_diversity_task_catalog.dart';
import 'package:rechenblitz/subjects/german/german_vocabulary_touch_task_catalog.dart';
import 'package:rechenblitz/subjects/german/screens/german_training_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const screenshotKey = ValueKey('dot-workbook-preview');
final fonts =
    '${Platform.environment['FLUTTER_ROOT'] ?? (throw StateError('Set FLUTTER_ROOT to the installed Flutter SDK.'))}/bin/cache/artifacts/material_fonts';

Future<void> loadFont(String family, List<String> names) async {
  final loader = FontLoader(family);
  for (final name in names) {
    loader.addFont(
      Future.value(
        ByteData.sublistView(File('$fonts/$name').readAsBytesSync()),
      ),
    );
  }
  await loader.load();
}

ThemeData theme(LearningSubject subject) {
  final base = LearningAppTheme.build(
    subject: subject,
    accessibility: const AccessibilityPreferences(),
  );
  ButtonStyle? fontStyle(ButtonStyle? style) => style?.copyWith(
    textStyle: WidgetStatePropertyAll(
      (style.textStyle?.resolve({}) ?? const TextStyle()).copyWith(
        fontFamily: 'Roboto',
      ),
    ),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: 'Roboto'),
    filledButtonTheme: FilledButtonThemeData(
      style: fontStyle(base.filledButtonTheme.style),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: fontStyle(base.elevatedButtonTheme.style),
    ),
  );
}

void screen(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> tapVisible(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await loadFont('Roboto', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
    await loadFont('Ahem', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
    await loadFont('MaterialIcons', ['MaterialIcons-Regular.otf']);
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('full math screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    controller.facts = <MathFact>[
      MathFact(a: 6, b: 4, operation: MathOperation.plus),
    ];
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: TrainingScreen(
            controller: controller,
            mode: TrainingMode.numberFriends,
            targetTasks: 1,
            targetCompetency: MicroCompetencyId.numberDecomposition,
            reviewEmphasis: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('10 = 6 + ?'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('touch-number-bond-add')),
      );
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-rechenblitz.png'),
    );
  });

  testWidgets('full word screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-syllable-build-ananas-depth',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'A'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'na'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('german-syllable-bows')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wortblitz.png'),
    );
  });

  testWidgets('full place value screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.million;
    const exercise = StructuredExercise(
      mode: TrainingMode.largeNumbers,
      key: 'large:place:58341:1000',
      prompt: 'Welche Ziffer steht bei 58 341 an der Tausenderstelle?',
      answer: 8,
      hint: 'Schau in die Spalte T.',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: TrainingMode.largeNumbers,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('touch-large-place-1000')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-stellenwert.png'),
    );
  });

  testWidgets('full final-letter gap screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-spell-hand-build',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('german-spelling-blank')))
          .data,
      ' ',
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-auslaut.png'),
    );
  });
  testWidgets('full number line screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.sequences,
      key: 'sequence:+:2:5',
      prompt: '2, 7, 12, ?',
      answer: 17,
      hint: 'Vergleiche zwei Nachbarzahlen.',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: TrainingMode.sequences,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('workbook-number-line-ticks')),
      findsOneWidget,
    );
    final slider = find.byKey(const ValueKey('touch-number-line-slider'));
    tester.widget<Slider>(slider).onChanged!(15);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zahlenstrahl.png'),
    );
  });

  testWidgets('full word family screen preview', (tester) async {
    screen(tester);
    final task = GermanVocabularyTouchTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-family-mark-play',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilterChip, 'Spiegel'));
    await tapVisible(tester, find.widgetWithText(FilterChip, 'Spieler'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-word-family-sheet')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wortfamilie.png'),
    );
  });
  testWidgets('full number wall screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.numberWall,
      key: 'wall:2-3-4-5-7-12:0',
      prompt: 'Welche Zahl fehlt in der Zahlenmauer?',
      answer: 2,
      hint: 'Rechne mit den Nachbarsteinen.',
      wallValues: [2, 3, 4, 5, 7, 12],
      hiddenWallIndex: 0,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: TrainingMode.numberWall,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('touch-drop-target')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zahlenmauer.png'),
    );
  });
  testWidgets('full inline reading screen preview', (tester) async {
    screen(tester);
    final task = GermanReadingEvidenceTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-evidence-dog-basket',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilterChip, 'Der Hund'));
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-inline-sentence-marking')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-lesemarkierung.png'),
    );
  });
  testWidgets('full reading passage screen preview', (tester) async {
    screen(tester);
    final task = GermanReadingDiversityTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-read-main-breakfast',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.widgetWithText(
        OutlinedButton,
        'Ein ausgewogenes Frühstück liefert dem Körper Energie.',
      ),
    );
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-lesetext.png'),
    );
  });
  testWidgets('full perimeter screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.hundred;
    const exercise = CurriculumExercise(
      mode: TrainingMode.perimeterArea,
      prompt: 'Rechteck: 7 cm lang und 3 cm breit. Wie groß ist der Umfang?',
      answer: 20,
      answerSuffix: 'cm',
      key: 'rect:perimeter:rechteck:7:3',
      hint: 'Addiere die Randseiten.',
      maxAnswerValue: 2000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.perimeterArea,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-perimeter-edge-0')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-perimeter-edge-1')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Markierte Kanten zusammen: 10 cm'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-umfang.png'),
    );
  });
  testWidgets('full grammar marking screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-subpred-prepare-separable',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final choice in ['bereitet', 'die Klasse']) {
      final index = task.choices.indexOf(choice);
      expect(index, greaterThanOrEqualTo(0));
      await tapVisible(
        tester,
        find.byKey(ValueKey('german-token-${task.id}-$index')),
      );
    }
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-satzglieder.png'),
    );
  });
  testWidgets('full length ruler screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.measures,
      prompt:
          'Ein Band ist 7 cm lang. Ein zweites Stück ist 5 cm lang. Wie lang sind beide zusammen?',
      answer: 12,
      hint: 'Beide Stücke kommen zusammen.',
      key: 'measure:add:ribbon:7:5',
      answerSuffix: 'cm',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: TrainingMode.measures,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final slider = find.byKey(const ValueKey('touch-length-ruler-slider'));
    expect(tester.widget<Slider>(slider).max, 30);
    tester.widget<Slider>(slider).onChanged!(9);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-lineal.png'),
    );
  });
  testWidgets('full compound word workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-compound-build-garden-tap',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Schul'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'garten'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wortbausteine.png'),
    );
  });
  testWidgets('full data bar chart screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.hundred;
    const exercise = CurriculumExercise(
      mode: TrainingMode.dataCharts,
      prompt: 'Um wie viele Stimmen unterscheiden sich Rot und Blau?',
      answer: 4,
      hint: 'Vergleiche Rot und Blau.',
      key: 'data:diff:7-3-5-2',
      maxAnswerValue: 100,
      bars: [
        CurriculumBar('Rot', 7),
        CurriculumBar('Blau', 3),
        CurriculumBar('Grün', 5),
        CurriculumBar('Gelb', 2),
      ],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.dataCharts,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const ValueKey('touch-data-bar-0')));
    await tapVisible(tester, find.byKey(const ValueKey('touch-data-bar-1')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-balkendiagramm.png'),
    );
  });
  testWidgets('full direct speech workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-direct-build-mia-after-question',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.widgetWithText(OutlinedButton, '?“ fragt Mia.'),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-woertliche-rede.png'),
    );
  });
  testWidgets('full fraction strip screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.hundred;
    const exercise = CurriculumExercise(
      mode: TrainingMode.fractions,
      prompt: 'Wie viel sind 3/4 von 20?',
      key: 'fraction:parts:3:4:20',
      answer: 15,
      maxAnswerValue: 20,
      hint: 'Teile zuerst das Ganze.',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.fractions,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final slider = find.byKey(const ValueKey('touch-fraction-part-slider'));
    tester.widget<Slider>(slider).onChanged!(5);
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-fraction-piece-0')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-fraction-piece-1')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-bruchstreifen.png'),
    );
  });
  testWidgets('full spelling transformation workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-spell-tree-build',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Beu'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'me'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Beume'), findsOneWidget);
    expect(find.text('Bäume'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-rechtschreibstrategie.png'),
    );
  });
  testWidgets('full clock workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.clock,
      prompt: 'Welche Uhrzeit zeigt die Uhr?',
      answer: 0,
      hint: 'Lies beide Zeiger.',
      key: 'clock:7:30',
      choices: ['7:30 Uhr', '12:00 Uhr', '6:30 Uhr', '9:00 Uhr'],
      clockHour: 7,
      clockMinute: 30,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: TrainingMode.clock,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await tapVisible(tester, find.byKey(const ValueKey('touch-clock-back')));
    }
    expect(find.text('7:00 Uhr'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('touch-clock-submit')));
    expect(find.textContaining('kurze Zeiger stimmt'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-uhrzeit.png'),
    );
  });
  testWidgets('full verb gap workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-tense-go-perfect-build',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'ge'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'gang'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 't'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Mia ist nach Hause gegangt.'), findsOneWidget);
    expect(find.text('Mia ist nach Hause gegangen.'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-verbformen.png'),
    );
  });
  testWidgets('full duration workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.hundred;
    const exercise = CurriculumExercise(
      mode: TrainingMode.timeDurations,
      prompt:
          'Beginn: 07:45 Uhr\nEnde: 09:15 Uhr\nWie viele Minuten dauert es?',
      answer: 90,
      hint: 'Teile die Zeit in Etappen.',
      key: 'duration:465:90',
      answerSuffix: 'min',
      maxAnswerValue: 240,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.timeDurations,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-duration-step-15')),
    );
    expect(find.text('Gezählte Dauer: 15 min'), findsOneWidget);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-duration-submit')),
    );
    expect(find.textContaining('nächsten vollen Stunde'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zeitspanne.png'),
    );
  });
  testWidgets('full written procedure workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.writtenAddSub,
      prompt: 'Rechne schriftlich:\n347\n+ 185',
      answer: 532,
      hint: 'Rechne von rechts nach links.',
      key: 'written:+:347:185',
      maxAnswerValue: 1000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.writtenAddSub,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var attempt = 0; attempt < 2; attempt++) {
      if (find.byKey(const ValueKey('number-pad-grid')).evaluate().isEmpty) {
        await tapVisible(
          tester,
          find.byKey(const ValueKey('touch-switch-keypad')),
        );
      }
      for (final digit in '522'.split('')) {
        await tapVisible(
          tester,
          find.descendant(
            of: find.byKey(const ValueKey('number-pad-grid')),
            matching: find.text(digit),
          ),
        );
      }
      await tapVisible(tester, find.byKey(const ValueKey('number-pad-submit')));
    }
    await tapVisible(tester, find.byKey(const ValueKey('help-show-visual')));
    expect(find.byKey(const ValueKey('written-open-result')), findsOneWidget);
    expect(find.text('532'), findsNothing);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 800));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-schriftlich.png'),
    );
  });
  testWidgets('full singular plural workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-plural-balls-build',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Bal'));
    await tapVisible(tester, find.widgetWithText(FilledButton, 'le'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Balle'), findsOneWidget);
    expect(find.text('Bälle'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-ein-mehrzahl.png'),
    );
  });
  testWidgets('full money workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.money,
      prompt:
          'Ein Heft kostet 7 € und ein Buch 5 €. Wie viel kosten beide zusammen?',
      answer: 12,
      hint: 'Lege beide Beträge zusammen.',
      key: 'money:add:school:7:5',
      answerSuffix: '€',
      moneyPartsCents: [1000, 200],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: TrainingMode.money,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final value in [5, 2]) {
      await tapVisible(tester, find.byKey(ValueKey('touch-money-add-$value')));
    }
    await tapVisible(tester, find.byKey(const ValueKey('touch-money-submit')));
    expect(find.textContaining('einzelnen Betrag'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('touch-money-submit')));
    await tapVisible(tester, find.byKey(const ValueKey('help-show-visual')));
    expect(find.text('zusammen: ? €'), findsOneWidget);
    expect(find.text('12 €'), findsNothing);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-geld.png'),
    );
  });
  testWidgets('full alphabetical workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-dictionary-order-band',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final word in ['Bart', 'Bank', 'Band']) {
      await tapVisible(tester, find.widgetWithText(FilledButton, word));
    }
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-order-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-alphabetical-row-0')),
      findsOneWidget,
    );
    expect(find.text('Band Bank Bart'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-alphabet.png'),
    );
  });
  testWidgets('full cube net workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const key = 'body:cube-net:fold:no:local:adjacent:0,0;1,0;2,0;0,1;1,1;2,1';
    final given = CubeNetGiven.fromTaskKey(
      key,
      labels: {
        const GridCell(0, 1): 'A',
        const GridCell(0, 0): 'B',
        const GridCell(1, 0): 'C',
      },
    )!;
    final exercise = CurriculumExercise(
      mode: TrainingMode.geometryBodies,
      prompt:
          'Kann dieses Netz aus sechs Quadraten ohne Überlappung zu einem Würfel gefaltet werden?',
      answer: 1,
      hint: 'Prüfe alle Flächen.',
      key: key,
      choices: const [
        'Ja, es lässt sich falten',
        'Nein, es lässt sich nicht falten',
      ],
      cubeNetCells: given.cells,
      cubeNetLabels: given.labels,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.geometryBodies,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const ValueKey('touch-cube-net-yes')));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-cube-net-submit')),
    );
    expect(find.textContaining('Sechs Quadrate allein'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wuerfelnetz.png'),
    );
  });
  testWidgets('full sentence order workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-order-room-separable',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final word in ['Morgen', 'räumt', 'Ben', 'auf', 'sein Zimmer']) {
      await tapVisible(tester, find.widgetWithText(FilledButton, word));
    }
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-order-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(find.text('Morgen räumt Ben auf sein Zimmer.'), findsOneWidget);
    expect(find.text('Morgen räumt Ben sein Zimmer auf.'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-satzbau.png'),
    );
  });
  testWidgets('full geometry relation workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.geometryRelations,
      prompt:
          'Wie heißt die Strecke, die von einem Randpunkt durch den Mittelpunkt zum gegenüberliegenden Randpunkt führt?',
      answer: 1,
      hint: 'Prüfe Anfang und Ende.',
      key: 'geomrel:circle:diameter:third',
      choices: ['Radius', 'Durchmesser', 'Mittelpunkt'],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.geometryRelations,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-geometry-option-2')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-geometry-submit')),
    );
    expect(find.textContaining('einzelnen Punkt'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 700));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-geometriebeziehungen.png'),
    );
  });
  testWidgets('full written sequence workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-sequence-tea-order',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final step in [
      'Wasser erhitzen.',
      'Tee ziehen lassen.',
      'Teebeutel in die Tasse legen.',
      'Heißes Wasser eingießen.',
    ]) {
      await tapVisible(tester, find.widgetWithText(FilledButton, step));
    }
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-order-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('german-sequence-sheet')), findsOneWidget);
    expect(find.text('Tee ziehen lassen.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-textreihenfolge.png'),
    );
  });
  testWidgets('full measure fraction workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.fractions,
      prompt: 'Wie lange sind 3/4 Stunde?',
      answer: 2,
      hint: 'Teile die Stunde.',
      key: 'fraction:time',
      choices: ['15 min', '30 min', '45 min', '60 min'],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.fractions,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-fraction-measure-part-0')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-fraction-measure-choice-2')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-fraction-measure-submit')),
    );
    expect(find.textContaining('zu wenige Viertel'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-stundenbruch.png'),
    );
  });

  testWidgets('full basic word workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-build-touch-haus',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Hau'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'ß'));
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-builder-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(find.text('Hauß'), findsOneWidget);
    expect(find.text('Haus'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wortbausteine-grundlage.png'),
    );
  });
  testWidgets('full relative frequency workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.probability,
      prompt:
          'Bei 40 Versuchen trat Rot 11-mal auf. Welcher Prozentwert passt am besten?',
      answer: 0,
      hint: 'Übertrage auf 100.',
      key: 'prob:experiment:relative:40:11',
      choices: ['28 %', '33 %', '23 %', '48 %'],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.probability,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-relative-cell-10')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-relative-submit')),
    );
    expect(find.textContaining('Trefferanzahl'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-relative-haeufigkeit.png'),
    );
  });
  testWidgets('full listening order workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-retell-order-card',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-listening-replay')),
    );
    for (final step in [task.choices[1], task.choices[0], task.choices[2]]) {
      await tapVisible(tester, find.widgetWithText(FilledButton, step));
    }
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-word-order-submit')),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-listening-order-sheet')),
      findsOneWidget,
    );
    expect(find.text(task.spokenText!), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-hoerreihenfolge.png'),
    );
  });
  testWidgets('full probability bag workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.probability,
      prompt: 'Im Beutel liegen 7 rote und 4 blaue Kugeln. Was stimmt?',
      answer: 0,
      hint: 'Vergleiche die Anzahlen.',
      key: 'prob:bag:kugeln:7:4',
      choices: [
        'Rot wahrscheinlicher',
        'Blau wahrscheinlicher',
        'gleich wahrscheinlich',
      ],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.probability,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const ValueKey('touch-bag-target-2')));
    expect(find.textContaining('Gleichstand gewählt'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wahrscheinlichkeitsbeutel.png'),
    );
  });
  testWidgets('full word-class workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-mark-nouns-teacher-window',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(
        ValueKey(
          'german-token-${task.id}-${task.choices.indexOf("Die Lehrerin")}',
        ),
      ),
    );
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-inline-word-class-marking')),
      findsOneWidget,
    );
    expect(find.text(task.prompt), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wortarten.png'),
    );
  });

  testWidgets('full length conversion workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.measures,
      prompt: '3 m sind wie viele cm?',
      answer: 300,
      hint: '1 m = 100 cm.',
      key: 'measure:convert:m-cm:3',
      answerSuffix: 'cm',
      maxAnswerValue: 300,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-conversion-choice-0')),
    );
    final grid = find.byKey(const ValueKey('number-pad-grid'));
    for (final digit in ['3', '0', '0']) {
      await tapVisible(
        tester,
        find.descendant(of: grid, matching: find.text(digit)),
      );
    }
    await tapVisible(tester, find.byKey(const ValueKey('number-pad-submit')));
    expect(
      find.textContaining('Rechenrichtung passt noch nicht'),
      findsOneWidget,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 1000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-laengenumrechnung.png'),
    );
  });
  testWidgets('full letter workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-mark-vowels-maus',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-token-g1-mark-vowels-maus-1')),
    );
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-inline-letter-marking')),
      findsOneWidget,
    );
    expect(find.text('Maus'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-selbstlautbuchstaben.png'),
    );
  });

  testWidgets('full mass conversion workbook help preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.advancedMeasures,
      prompt: '3 kg sind wie viele g?',
      answer: 3000,
      hint: '1 kg = 1000 g.',
      key: 'mass:kg:3',
      answerSuffix: 'g',
      maxAnswerValue: 20000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var attempt = 0; attempt < 2; attempt++) {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('touch-conversion-choice-0')),
      );
      final grid = find.byKey(const ValueKey('number-pad-grid'));
      for (final digit in ['3', '0', '0']) {
        await tapVisible(
          tester,
          find.descendant(of: grid, matching: find.text(digit)),
        );
      }
      await tapVisible(tester, find.byKey(const ValueKey('number-pad-submit')));
      if (attempt == 0) {
        expect(find.textContaining('Rechenrichtung stimmt'), findsOneWidget);
      }
    }
    await tapVisible(tester, find.byKey(const ValueKey('help-show-visual')));
    final aid = find.byKey(const ValueKey('help-unit-conversion'));
    await tester.ensureVisible(aid);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('workbook-thousand-reference')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: aid, matching: find.text('3000 g')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-masse-umrechnung.png'),
    );
  });
  testWidgets('full sentence pair workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-punctuation-pair-heft',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final choice in ['Aussagesatz', '?']) {
      await tapVisible(
        tester,
        find.byKey(
          ValueKey('german-token-${task.id}-${task.choices.indexOf(choice)}'),
        ),
      );
    }
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(find.text('Wo ist dein Heft?'), findsOneWidget);
    expect(
      find.text('Das Satzzeichen passt. Prüfe noch die Satzart.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-satzart-satzzeichen.png'),
    );
  });

  testWidgets('full time conversion workbook help preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.advancedMeasures,
      prompt: '4 min sind wie viele Sekunden?',
      answer: 240,
      hint: '1 Minute = 60 Sekunden.',
      key: 'time:seconds:min-to-sec:4',
      answerSuffix: 's',
      maxAnswerValue: 900,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var attempt = 0; attempt < 2; attempt++) {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('touch-conversion-choice-0')),
      );
      final grid = find.byKey(const ValueKey('number-pad-grid'));
      for (final digit in ['4', '0']) {
        await tapVisible(
          tester,
          find.descendant(of: grid, matching: find.text(digit)),
        );
      }
      await tapVisible(tester, find.byKey(const ValueKey('number-pad-submit')));
      if (attempt == 0)
        expect(find.textContaining('Rechenrichtung stimmt'), findsOneWidget);
    }
    await tapVisible(tester, find.byKey(const ValueKey('help-show-visual')));
    final aid = find.byKey(const ValueKey('help-unit-conversion'));
    await tester.ensureVisible(aid);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('workbook-time-sixty-ticks')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: aid, matching: find.text('240 s')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zeitumrechnung.png'),
    );
  });
  testWidgets('full hearing evidence workbook screen preview', (tester) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-listen-mark-park',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-listening-replay')),
    );
    await tapVisible(tester, find.widgetWithText(OutlinedButton, 'roter Ball'));
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-listening-marking-sheet')),
      findsOneWidget,
    );
    expect(find.text(task.spokenText!), findsNothing);
    expect(find.text('Eine gesuchte Information fehlt noch.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-hoermarkierung.png'),
    );
  });

  testWidgets('full euro conversion workbook help preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.advancedMeasures,
      prompt: '4 € sind wie viele Cent?',
      answer: 400,
      hint: '1 € = 100 ct.',
      key: 'money:euro:4',
      answerSuffix: 'ct',
      maxAnswerValue: 5000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var attempt = 0; attempt < 2; attempt++) {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('touch-conversion-choice-1')),
      );
      final grid = find.byKey(const ValueKey('number-pad-grid'));
      for (final digit in ['4', '0']) {
        await tapVisible(
          tester,
          find.descendant(of: grid, matching: find.text(digit)),
        );
      }
      await tapVisible(tester, find.byKey(const ValueKey('number-pad-submit')));
      if (attempt == 0)
        expect(
          find.textContaining('wie viele Cent zu einem ganzen Euro gehören'),
          findsOneWidget,
        );
    }
    await tapVisible(tester, find.byKey(const ValueKey('help-show-visual')));
    final aid = find.byKey(const ValueKey('help-unit-conversion'));
    await tester.ensureVisible(aid);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('workbook-euro-reference')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: aid, matching: find.text('400 ct')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-euro-cent.png'),
    );
  });
  testWidgets('full sentence constituent workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-constituents-when-means-school',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(
        ValueKey(
          'german-token-${task.id}-${task.choices.indexOf("Am Morgen")}',
        ),
      ),
    );
    await tapVisible(tester, find.byKey(const ValueKey('german-token-submit')));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-source-marking-workbook')),
      findsOneWidget,
    );
    expect(find.text('fährt'), findsOneWidget);
    expect(
      find.text('Eine Antwort auf die Satzgliedfragen fehlt noch.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-satzglieder-quelltext.png'),
    );
  });

  testWidgets('full dice outcomes workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.probability,
      prompt: 'Normaler Würfel: Es fällt eine 4.',
      answer: 1,
      hint: 'Prüfe alle sechs Würfelseiten.',
      key: 'prob:possible:face:4',
      choices: ['sicher', 'möglich', 'unmöglich'],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-probability-face-2')),
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-probability-submit')),
    );
    expect(
      find.textContaining('Einige passende Seiten fehlen'),
      findsOneWidget,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-wuerfel-ergebnisse.png'),
    );
  });
  testWidgets('full phonics listening choice workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-phonics-listen-ball',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.byKey(const ValueKey('german-listening-replay')),
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'P'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('german-listening-choice-workbook')),
      findsOneWidget,
    );
    expect(find.text(task.spokenText!), findsNothing);
    expect(
      find.text(
        'Noch nicht. Diese beiden Laute klingen ähnlich. Achte auf den Luftstoß.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-hoerwahl-anlaut.png'),
    );
  });
  testWidgets('full cuboid workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.volumeCubes,
      prompt:
          'Quader aus Einheitswürfeln: 3 lang, 2 breit, 4 hoch. Wie viele Würfel sind es?',
      answer: 24,
      hint: 'Eine Schicht hat Länge × Breite Würfel.',
      key: 'volume:3:2:4',
      maxAnswerValue: 300,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final plus = find.byKey(const ValueKey('touch-volume-layer-plus'));
    for (var i = 0; i < 3; i++) {
      await tapVisible(tester, plus);
    }
    await tapVisible(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey('number-pad-grid')),
        matching: find.text('6'),
      ),
    );
    await tapVisible(tester, find.byKey(const ValueKey('number-pad-submit')));
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('einer einzelnen Schicht'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('touch-volume-base-grid')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-quader-schichten.png'),
    );
  });
  testWidgets('full connected sentence workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-connect-sick-write',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find.byType(Scrollable).first;
    final field = find.byKey(const ValueKey('german-workbook-writing-line'));
    await tester.scrollUntilVisible(field, 150, scrollable: list);
    await tester.enterText(field, 'Ben bleibt heute zu Hause. Ben ist krank.');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Prüfen'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      find.text('Noch nicht. Das geforderte Verbindungswort fehlt noch.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Lies den Arbeitsauftrag. Welches Wort soll die beiden Aussagen verbinden?',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(field).controller!.text,
      'Ben bleibt heute zu Hause. Ben ist krank.',
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-satzverbindung-schreiben.png'),
    );
  });
  testWidgets('full experiment tally workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.probability,
      prompt:
          '30 Versuche: Rot 18-mal, Blau 12-mal. Was beschreibt die Beobachtung richtig?',
      answer: 0,
      hint: 'Vergleiche die beobachteten Häufigkeiten.',
      key: 'prob:experiment:compare:30:18:12',
      choices: [
        'Rot kam häufiger vor',
        'Blau kam häufiger vor',
        'beide gleich oft',
      ],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-experiment-target-2')),
    );
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('gleiche Häufigkeit gewählt'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('workbook-experiment-rot-group-0')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zufallsversuch-strichliste.png'),
    );
  });
  testWidgets('full sentence ending rule workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-punctuation-sun',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, '?'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('${task.prompt}?'), findsOneWidget);
    expect(
      find.text(
        'Noch nicht. Prüfe, ob hier wirklich eine Antwort erwartet wird.',
      ),
      findsOneWidget,
    );
    expect(find.text('${task.prompt}.'), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-satzzeichen-eigene-wahl.png'),
    );
  });
  testWidgets('full doubling group workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.doublesHalves,
      prompt: 'Was ist das Doppelte von 4?',
      answer: 8,
      hint: 'Doppelt bedeutet zweimal gleich viel.',
      key: 'double:4',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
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
    for (var i = 0; i < 3; i++) {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('touch-equal-group-0-add')),
      );
    }
    for (var i = 0; i < 5; i++) {
      await tapVisible(
        tester,
        find.byKey(const ValueKey('touch-equal-group-1-add')),
      );
    }
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-equal-groups-submit')),
    );
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Gruppen sind unterschiedlich groß'),
      findsOneWidget,
    );
    expect(find.text('Teil 1: 3'), findsOneWidget);
    expect(find.text('Teil 2: 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-verdoppeln-punktmengen.png'),
    );
  });
  testWidgets('full lexical picture reading workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-read-word-sonne',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Tonne'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Denkhinweis'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('german-rule-choice-workbook')),
      findsOneWidget,
    );
    expect(find.text('Tonne'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-worterkennung-bild.png'),
    );
  });
  testWidgets('all 24 workbook picture motifs preview', (tester) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tasks = GermanTaskCatalog.tasks
        .where(
          (task) => GermanWorkbookPicturePainter.supportedIds.contains(task.id),
        )
        .toList();
    expect(tasks, hasLength(24));
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    '24 eigene Lesebilder',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 4,
                      childAspectRatio: 1.18,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      children: [
                        for (final task in tasks)
                          Card(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CustomPaint(
                                  size: const Size(144, 108),
                                  painter: GermanWorkbookPicturePainter(
                                    task.id,
                                  ),
                                ),
                                Text(
                                  task.acceptedAnswers.first,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is GermanWorkbookPicturePainter,
      ),
      findsNWidgets(24),
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-lesebilder-uebersicht.png'),
    );
  });
  testWidgets('full inverse fact family workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = StructuredExercise(
      mode: TrainingMode.factFamilies,
      prompt:
          'Wenn 7 + 5 = 12: Mit der passenden Umkehroperation kommst du zurück zu welcher Zahl?',
      answer: 7,
      hint: 'Suche die Gegenrechenart.',
      key: 'family:+:7:5',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: StructuredTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedExercise(exercise),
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
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-family-operation-0')),
    );
    await tapVisible(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey('number-pad-grid')),
        matching: find.text('7'),
      ),
    );
    await tapVisible(tester, find.byKey(const ValueKey('number-pad-submit')));
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('in die Vorwärtsrichtung'), findsOneWidget);
    expect(find.text(exercise.prompt), findsNothing);
    expect(
      find.byKey(const ValueKey('workbook-family-missing')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-rechenfamilie-umkehrung.png'),
    );
  });
  testWidgets('full direct grammar choice workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g3-constituent-when',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Lea'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Noch nicht. Deine Wahl bezeichnet, wer oder was im Satz handelt.',
      ),
      findsOneWidget,
    );
    expect(find.text('Denkhinweis'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('german-single-grammar-workbook')),
      findsOneWidget,
    );
    expect(find.text('fährt'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-satzglied-wann-markierung.png'),
    );
  });
  testWidgets('full rounding midpoint workbook screen preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.rounding,
      prompt: 'Runde 350 auf Hunderter.',
      answer: 400,
      hint: 'Vergleiche die Rundungsstelle.',
      key: 'round:350:100',
      maxAnswerValue: 1000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 1,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tapVisible(
      tester,
      find.byKey(const ValueKey('touch-rounding-lower')),
    );
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('genau auf der Mitte'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('touch-rounding-position')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-runden-mittelpunkt.png'),
    );
  });
  testWidgets('full verb inflection choice workbook screen preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-verb-inflect-go',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(FilledButton, 'gehe'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Du gehe nach Hause.'), findsOneWidget);
    expect(
      find.text('Noch nicht. Diese Verbform passt zur Person „ich“.'),
      findsOneWidget,
    );
    expect(find.text('Du gehst nach Hause.'), findsNothing);
    expect(find.text('Grundform: gehen'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-verb-person-luecke.png'),
    );
  });
  testWidgets('full estimation workbook individual rounding feedback preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.estimation,
      prompt: 'Welcher Überschlag passt am besten zu 147 + 262?',
      answer: 1,
      hint: 'Runde beide Zahlen zuerst sinnvoll.',
      key: 'estimate:147:262:100',
      choices: ['300', '400', '500', '600'],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final id in [
      'touch-estimate-a-200',
      'touch-estimate-b-300',
      'touch-estimate-result-1',
    ]) {
      final target = find.byKey(ValueKey(id));
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 150, scrollable: list);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('Beim ersten Summanden'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('workbook-estimation-marker-a')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-ueberschlag-summanden.png'),
    );
  });
  testWidgets('full syllable choice with actual wrong-word bows preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g1-syllables-hase',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2026, 12, 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('german-syllable-bows')), findsNothing);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Ball'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Noch nicht. Dein gewähltes Wort hat weniger Sprechsilben als gesucht.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('german-syllable-bow-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('german-syllable-bow-1')), findsNothing);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-sprechsilben-fehlwahl.png'),
    );
  });
  testWidgets('full plausibility workbook wrong judgment preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.estimation,
      prompt: '462 + 337 soll 1200 ergeben. Ist das plausibel?',
      answer: 1,
      hint: 'Runde beide Zahlen grob.',
      key: 'process:plausibility:462:337:1200:100',
      choices: ['plausibel', 'nicht plausibel'],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final id in [
      'touch-estimate-a-500',
      'touch-estimate-b-300',
      'touch-estimate-result-0',
    ]) {
      final target = find.byKey(ValueKey(id));
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 150, scrollable: list);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('Vorschlag akzeptiert'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('workbook-estimation-marker-a')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-plausibilitaet-urteil.png'),
    );
  });
  testWidgets('full reading detail own later-event choice preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-text-info-zoo',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2027, 1, 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(task.prompt), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'die Pinguine'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      find.text('Noch nicht. Diese Angabe steht im Text, kommt aber später.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-lesetext-reihenfolge-fehler.png'),
    );
  });
  testWidgets('full mental calculation own intermediate error preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.mentalStrategies,
      prompt: '347 + 26 = ?',
      answer: 373,
      hint: 'Zerlege den zweiten Summanden.',
      key: 'mental:+:347:26',
      maxAnswerValue: 1000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final id in ['touch-mental-chunk-20', 'touch-mental-step-369']) {
      final target = find.byKey(ValueKey(id));
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 150, scrollable: list);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Der Block 20 stimmt. Prüfe die Zwischenrechnung'),
      findsOneWidget,
    );
    expect(find.text('347 + 20 = ?'), findsWidgets);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-kopfrechnen-zwischenrechnung.png'),
    );
  });

  testWidgets('full dictionary workbook wrong guide interval preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g4-dictionary-guide-schraubenzieher',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2027, 1, 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(
      tester,
      find.widgetWithText(FilledButton, 'Schlange – Schrank'),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Noch nicht. Der gewählte Leitwortbereich endet alphabetisch zu früh.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('german-dictionary-choice-line')),
          )
          .data,
      'Schlange – Schrank',
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-woerterbuch-leitwort.png'),
    );
  });
  testWidgets(
    'planned inference clue practice after two observed errors preview',
    (tester) async {
      screen(tester);
      final now = DateTime(2027, 1, 1, 12);
      final history = <GermanSessionResult>[];
      for (final (id, daysAgo) in [
        ('g3-inference-raincoat', 2),
        ('g3-inference-lunchbox', 1),
      ]) {
        final time = now.subtract(Duration(days: daysAgo));
        history.add(
          GermanSessionResult(
            gradeLevel: GradeLevel.third,
            startedAt: time.subtract(const Duration(minutes: 1)),
            finishedAt: time,
            taskResults: [
              GermanTaskResult(
                taskId: id,
                competencyId: GermanCompetencyId.readingInference,
                correctFirstTry: false,
                incorrectAttempts: 1,
                responseMs: 1000,
                usedReadAloud: false,
                firstMistakeKind: GermanMistakeKind.readingInferenceEvidence,
              ),
            ],
          ),
        );
      }
      final tasks = GermanPracticePlanner.buildCompetencyRound(
        gradeLevel: GradeLevel.third,
        competencyId: GermanCompetencyId.readingInference,
        history: history,
        taskCount: 4,
        now: now,
      );
      final selected = tasks.first;
      expect(selected.interaction, GermanTaskInteraction.tokenSelection);
      expect([
        'g3-inference-raincoat',
        'g3-inference-lunchbox',
      ], isNot(contains(selected.id)));
      debugPrint('DOT_INFERENCE_PREVIEW_TASK ${selected.id}');
      await tester.pumpWidget(
        RepaintBoundary(
          key: screenshotKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme(LearningSubject.german),
            home: GermanTrainingScreen(
              gradeLevel: GradeLevel.third,
              tasks: [selected],
              speak: (_) async {},
              now: () => now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(selected.instruction), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(screenshotKey),
        matchesGoldenFile('goldens/dot-inferenz-foerderaufgabe.png'),
      );
    },
  );
  testWidgets('full body corner workbook partial selection preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.geometryBodies,
      prompt: 'Wie viele Ecken hat ein Würfel?',
      answer: 8,
      hint: 'Zähle systematisch.',
      key: 'body:Würfel:Ecken',
      maxAnswerValue: 20,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final id in ['touch-body-feature-0', 'touch-body-submit']) {
      final target = find.byKey(ValueKey(id));
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 150, scrollable: list);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('erst einen Teil'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-koerper-ecken-fehler.png'),
    );
  });

  testWidgets('six actual detached body surface models visual review', (
    tester,
  ) async {
    screen(tester);
    const bodies = [
      'Würfel',
      'Quader',
      'Zylinder',
      'Kegel',
      'Pyramide',
      'Kugel',
    ];
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: Scaffold(
            appBar: AppBar(title: const Text('Körper – Flächenmodelle')),
            body: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var index = 0; index < bodies.length; index += 2)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final body in bodies.skip(index).take(2))
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: WorkbookBodyProperty(
                                given: BodyPropertyGiven.fromTaskKey(
                                  'body:$body:Flächen',
                                )!,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(WorkbookBodyProperty), findsNWidgets(6));
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-koerper-flaechen-uebersicht.png'),
    );
  });
  testWidgets('full proportional strategy jump own undershoot preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.fourth;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.mentalStrategies,
      prompt: '196 + 9. Welcher Rechenweg erreicht zuerst 200?',
      answer: 0,
      hint: 'Ergänze zur Zielzahl.',
      key: 'process:strategy:Hunderter:196:9:200',
      choices: ['196 + 4 + 5', '196 + 3 + 6', '196 + 5 + 4', '196 + 9'],
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: exercise.mode,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final id in ['touch-strategy-jump-3', 'touch-strategy-submit']) {
      final target = find.byKey(ValueKey(id));
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 150, scrollable: list);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('landet noch vor'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('workbook-strategy-proportional-line')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-strategie-zwischenzahl.png'),
    );
  });
  testWidgets('planned literal detail practice on a fresh passage preview', (
    tester,
  ) async {
    screen(tester);
    final now = DateTime(2027, 1, 1, 12);
    final history = <GermanSessionResult>[];
    for (final (id, daysAgo) in [
      ('g2-text-info-zoo', 2),
      ('g2-text-info-school', 1),
    ]) {
      final time = now.subtract(Duration(days: daysAgo));
      history.add(
        GermanSessionResult(
          gradeLevel: GradeLevel.second,
          startedAt: time.subtract(const Duration(minutes: 1)),
          finishedAt: time,
          taskResults: [
            GermanTaskResult(
              taskId: id,
              competencyId: GermanCompetencyId.textInformation,
              correctFirstTry: false,
              incorrectAttempts: 1,
              responseMs: 1000,
              usedReadAloud: false,
              firstMistakeKind: GermanMistakeKind.readingDetailEvidence,
            ),
          ],
        ),
      );
    }
    final tasks = GermanPracticePlanner.buildCompetencyRound(
      gradeLevel: GradeLevel.second,
      competencyId: GermanCompetencyId.textInformation,
      history: history,
      taskCount: 4,
      now: now,
    );
    final selected = tasks.first;
    expect(selected.interaction, GermanTaskInteraction.tokenSelection);
    for (final id in ['g2-text-info-zoo', 'g2-text-info-school']) {
      expect(selected.prompt, isNot(GermanTaskCatalog.byId(id)!.prompt));
    }
    debugPrint('DOT_DETAIL_PREVIEW_TASK ${selected.id}');
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.second,
            tasks: [selected],
            speak: (_) async {},
            now: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(selected.instruction), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-textdetail-foerderaufgabe.png'),
    );
  });
  testWidgets('full multiplication own wrong place value preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.multiply,
      prompt: '47 × 6 = ?',
      answer: 282,
      hint: 'Berechne die Teilprodukte.',
      key: 'multiply:47:6',
      maxAnswerValue: 1000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.mixed,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final id in [
      'touch-mental-chunk-40',
      'touch-mental-step-240',
      'touch-mental-product-place-1',
    ]) {
      final target = find.byKey(ValueKey(id));
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 150, scrollable: list);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Das Teilprodukt stimmt. Du hast'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-malrechnung-stellenwert.png'),
    );
  });

  testWidgets('new original reading transfer detail wrong event preview', (
    tester,
  ) async {
    screen(tester);
    final task = GermanTaskCatalog.tasks.firstWhere(
      (task) => task.id == 'g2-transfer-parcel',
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: task.recommendedFromGrade,
            tasks: [task],
            speak: (_) async {},
            now: () => DateTime(2027, 1, 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(task.prompt), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'um drei Uhr'));
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Noch nicht. Diese Zeit gehört zu einem anderen Ereignis im Text.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-neuer-lesetext-paket.png'),
    );
  });
  testWidgets(
    'fresh inference transfer selected after old scenario pool preview',
    (tester) async {
      screen(tester);
      final at = DateTime(2027, 1, 1, 9);
      final now = at.add(const Duration(days: 5));
      final old =
          GermanTaskCatalog.forCompetency(GermanCompetencyId.readingInference)
              .where(
                (task) =>
                    task.interaction == GermanTaskInteraction.singleChoice &&
                    task.recommendedFromGrade.index <= GradeLevel.third.index &&
                    !task.id.contains('-transfer-'),
              )
              .toList();
      expect(old, hasLength(6));
      final history = <GermanSessionResult>[
        for (final task in old)
          GermanSessionResult(
            gradeLevel: GradeLevel.third,
            startedAt: at.subtract(const Duration(minutes: 1)),
            finishedAt: at,
            taskResults: [
              GermanTaskResult(
                taskId: task.id,
                competencyId: task.competencyId,
                correctFirstTry: false,
                incorrectAttempts: 1,
                responseMs: 1000,
                usedReadAloud: false,
                firstMistakeKind: GermanMistakeKind.readingInferenceEvidence,
              ),
            ],
          ),
        GermanSessionResult(
          gradeLevel: GradeLevel.third,
          startedAt: at
              .add(const Duration(days: 1))
              .subtract(const Duration(minutes: 1)),
          finishedAt: at.add(const Duration(days: 1)),
          taskResults: [
            GermanTaskResult(
              taskId: 'g3-transfer-mark-inference-mending',
              competencyId: GermanCompetencyId.readingInference,
              correctFirstTry: true,
              incorrectAttempts: 0,
              responseMs: 1000,
              usedReadAloud: false,
            ),
          ],
        ),
      ];
      final selected = GermanPracticePlanner.buildCompetencyRound(
        gradeLevel: GradeLevel.third,
        competencyId: GermanCompetencyId.readingInference,
        history: history,
        taskCount: 4,
        now: now,
      ).first;
      expect(selected.interaction, GermanTaskInteraction.singleChoice);
      expect(selected.id, contains('-transfer-'));
      debugPrint('DOT_FRESH_INFERENCE_PREVIEW_TASK ${selected.id}');
      await tester.pumpWidget(
        RepaintBoundary(
          key: screenshotKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme(LearningSubject.german),
            home: GermanTrainingScreen(
              gradeLevel: GradeLevel.third,
              tasks: [selected],
              speak: (_) async {},
              now: () => now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(selected.instruction), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(screenshotKey),
        matchesGoldenFile('goldens/dot-inferenz-neue-quelle.png'),
      );
    },
  );
  testWidgets('full direct addition observed bundling error preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.practice,
      prompt: '347 + 286 = ?',
      answer: 633,
      hint: 'Bündele bei Bedarf.',
      key: 'plus:347:286',
      maxAnswerValue: 1000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.mixed,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final id in [
      'touch-written-digit-3',
      'touch-written-regroup-0',
      'touch-written-column-submit',
    ]) {
      final target = find.byKey(ValueKey(id));
      tester.state<ScrollableState>(list).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 150, scrollable: list);
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Du hast „nicht bündeln“ gewählt'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workbook-regroup-top-dot-6')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workbook-regroup-bottom-dot-5')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-direkte-addition-buendeln.png'),
    );
  });
  testWidgets('open additive path actual wrong block preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.third;
    controller.numberRange = NumberRangeLevel.thousand;
    const exercise = CurriculumExercise(
      mode: TrainingMode.practice,
      prompt: '123 + 234 = ?',
      answer: 357,
      hint: 'Rechne in Schritten.',
      key: 'plus:123:234',
      maxAnswerValue: 1000,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.mixed,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    final wrong = find.byKey(const ValueKey('touch-mental-chunk-30'));
    await tester.scrollUntilVisible(wrong, 150, scrollable: list);
    await tester.ensureVisible(wrong);
    await tester.pumpAndSettle();
    expect(wrong.hitTestable(), findsOneWidget);
    await tester.tap(wrong);
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('Du hast 30 gewählt'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-direkte-addition-offene-rechenwege.png'),
    );
  });
  testWidgets(
    'productive sentence connection transfer chosen by planner preview',
    (tester) async {
      screen(tester);
      final at = DateTime(2027, 1, 1, 9);
      final now = at.add(const Duration(days: 5));
      GermanSessionResult evidence(
        String id,
        DateTime moment, {
        bool correct = false,
      }) {
        final task = GermanTaskCatalog.tasks.firstWhere((t) => t.id == id);
        return GermanSessionResult(
          gradeLevel: GradeLevel.fourth,
          startedAt: moment.subtract(const Duration(minutes: 1)),
          finishedAt: moment,
          taskResults: [
            GermanTaskResult(
              taskId: id,
              competencyId: task.competencyId,
              correctFirstTry: correct,
              incorrectAttempts: correct ? 0 : 1,
              responseMs: 1000,
              usedReadAloud: false,
              firstMistakeKind: correct
                  ? null
                  : GermanMistakeKind.sentenceConnection,
            ),
          ],
        );
      }

      final history = [
        evidence('g4-connect-rain', at),
        evidence('g4-connect-sick', at.add(const Duration(days: 1))),
        evidence(
          'g4-connect-reason',
          at.add(const Duration(days: 2)),
          correct: true,
        ),
        evidence(
          'g4-connect-sequence',
          at.add(const Duration(days: 2, hours: 1)),
          correct: true,
        ),
      ];
      final selected = GermanPracticePlanner.buildCompetencyRound(
        gradeLevel: GradeLevel.fourth,
        competencyId: GermanCompetencyId.sentenceConnections,
        history: history,
        taskCount: 4,
        now: now,
      ).first;
      debugPrint('DOT_PRODUCTIVE_CONNECTION_PREVIEW_TASK ${selected.id}');
      expect(selected.interaction, GermanTaskInteraction.typedText);
      await tester.pumpWidget(
        RepaintBoundary(
          key: screenshotKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme(LearningSubject.german),
            home: GermanTrainingScreen(
              gradeLevel: GradeLevel.fourth,
              tasks: [selected],
              speak: (_) async {},
              now: () => now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(selected.instruction), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(screenshotKey),
        matchesGoldenFile(
          'goldens/dot-satzverbindung-eigene-schreibaufgabe.png',
        ),
      );
    },
  );
  testWidgets('small ten bridge actual stopped at ten preview', (tester) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.first;
    controller.numberRange = NumberRangeLevel.twenty;
    const exercise = CurriculumExercise(
      mode: TrainingMode.practice,
      prompt: '8 + 7 = ?',
      answer: 15,
      hint: 'Nutze den Zehner.',
      key: 'plus:8:7',
      maxAnswerValue: 20,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.mixed,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final target in [
      for (final digit in ['1', '0'])
        find.descendant(
          of: find.byKey(const ValueKey('number-pad-grid')),
          matching: find.text(digit),
        ),
      find.byKey(const ValueKey('number-pad-submit')),
    ]) {
      if (target.evaluate().isEmpty) {
        tester.state<ScrollableState>(list).position.jumpTo(0);
        await tester.pumpAndSettle();
        if (target.evaluate().isEmpty)
          await tester.scrollUntilVisible(target, 150, scrollable: list);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Der Zehner ist nur der Zwischenstopp'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workbook-ten-bridge-ticks')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zehnerbruecke-zwischenstopp.png'),
    );
  });

  testWidgets('independent chronology full order chosen by planner preview', (
    tester,
  ) async {
    screen(tester);
    final at = DateTime(2027, 1, 1, 9);
    final now = at.add(const Duration(days: 5));
    GermanSessionResult evidence(
      String id,
      DateTime moment, {
      bool correct = false,
    }) {
      final task = GermanTaskCatalog.tasks.firstWhere((t) => t.id == id);
      return GermanSessionResult(
        gradeLevel: GradeLevel.fourth,
        startedAt: moment.subtract(const Duration(minutes: 1)),
        finishedAt: moment,
        taskResults: [
          GermanTaskResult(
            taskId: id,
            competencyId: task.competencyId,
            correctFirstTry: correct,
            incorrectAttempts: correct ? 0 : 1,
            responseMs: 1000,
            usedReadAloud: false,
            firstMistakeKind: correct ? null : GermanMistakeKind.textSequence,
          ),
        ],
      );
    }

    final history = [
      evidence('g3-sequence-bike', at),
      evidence('g3-sequence-cocoa', at.add(const Duration(days: 1))),
      evidence(
        'g3-sequence-homework',
        at.add(const Duration(days: 2)),
        correct: true,
      ),
      evidence(
        'g3-sequence-library',
        at.add(const Duration(days: 2, hours: 1)),
        correct: true,
      ),
    ];
    final selected = GermanPracticePlanner.buildCompetencyRound(
      gradeLevel: GradeLevel.fourth,
      competencyId: GermanCompetencyId.textSequence,
      history: history,
      taskCount: 4,
      now: now,
    ).first;
    debugPrint('DOT_CHRONOLOGY_PREVIEW_TASK ${selected.id}');
    expect(selected.interaction, GermanTaskInteraction.wordOrder);
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.fourth,
            tasks: [selected],
            speak: (_) async {},
            now: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(selected.instruction), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile(
        'goldens/dot-chronologie-eigene-schrittreihenfolge.png',
      ),
    );
  });
  testWidgets(
    'short phone all keypad controls and accessible ten bridge help preview',
    (tester) async {
      screen(tester);
      tester.view.physicalSize = const Size(320, 568);
      final controller = AppController();
      await controller.load();
      controller.gradeLevel = GradeLevel.first;
      controller.numberRange = NumberRangeLevel.twenty;
      controller.facts = [MathFact(a: 8, b: 7, operation: MathOperation.plus)];
      await tester.pumpWidget(
        RepaintBoundary(
          key: screenshotKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme(LearningSubject.mathematics),
            home: TrainingScreen(
              controller: controller,
              mode: TrainingMode.practice,
              targetTasks: 1,
              reviewEmphasis: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final submit = find.byKey(const ValueKey('number-pad-submit'));
      expect(submit.hitTestable(), findsOneWidget);
      expect(tester.getRect(submit).bottom, lessThanOrEqualTo(568));
      expect(find.byTooltip('Ich brauche Hilfe'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(screenshotKey),
        matchesGoldenFile('goldens/dot-zehnerbruecke-kleines-display.png'),
      );
    },
  );
  testWidgets('upper ten bridge actual stopped at intermediate ten preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.hundred;
    const exercise = CurriculumExercise(
      mode: TrainingMode.practice,
      prompt: '47 + 38 = ?',
      answer: 85,
      hint: 'Nutze den nächsten Zehner.',
      key: 'plus:47:38',
      maxAnswerValue: 100,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.mixed,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final target in [
      for (final digit in ['5', '0'])
        find.descendant(
          of: find.byKey(const ValueKey('number-pad-grid')),
          matching: find.text(digit),
        ),
      find.byKey(const ValueKey('number-pad-submit')),
    ]) {
      if (target.evaluate().isEmpty) {
        tester.state<ScrollableState>(list).position.jumpTo(0);
        await tester.pumpAndSettle();
        if (target.evaluate().isEmpty)
          await tester.scrollUntilVisible(target, 150, scrollable: list);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Der Zehner ist nur der Zwischenstopp'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workbook-ten-bridge-ticks')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zehnerbruecke-grosser-zahlenraum.png'),
    );
  });
  testWidgets(
    'independent precise wording revision chosen by planner preview',
    (tester) async {
      screen(tester);
      final at = DateTime(2027, 1, 1, 9);
      final now = at.add(const Duration(days: 5));
      GermanSessionResult evidence(
        String id,
        DateTime moment, {
        bool correct = false,
      }) {
        final task = GermanTaskCatalog.tasks.firstWhere((t) => t.id == id);
        return GermanSessionResult(
          gradeLevel: GradeLevel.fourth,
          startedAt: moment.subtract(const Duration(minutes: 1)),
          finishedAt: moment,
          taskResults: [
            GermanTaskResult(
              taskId: id,
              competencyId: task.competencyId,
              correctFirstTry: correct,
              incorrectAttempts: correct ? 0 : 1,
              responseMs: 1000,
              usedReadAloud: false,
              firstMistakeKind: correct ? null : GermanMistakeKind.textRevision,
            ),
          ],
        );
      }

      final history = [
        evidence('g4-revision-precise', at),
        evidence('g4-revision-dog-ran', at.add(const Duration(days: 1))),
        evidence(
          'g4-revision-specific-verb',
          at.add(const Duration(days: 2)),
          correct: true,
        ),
      ];
      final selected = GermanPracticePlanner.buildCompetencyRound(
        gradeLevel: GradeLevel.fourth,
        competencyId: GermanCompetencyId.textRevision,
        history: history,
        taskCount: 4,
        now: now,
      ).first;
      debugPrint('DOT_PRECISE_REVISION_PREVIEW_TASK ${selected.id}');
      expect(selected.interaction, GermanTaskInteraction.typedText);
      await tester.pumpWidget(
        RepaintBoundary(
          key: screenshotKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: theme(LearningSubject.german),
            home: GermanTrainingScreen(
              gradeLevel: GradeLevel.fourth,
              tasks: [selected],
              speak: (_) async {},
              now: () => now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(selected.instruction), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(screenshotKey),
        matchesGoldenFile(
          'goldens/dot-genaue-wortwahl-eigene-ueberarbeitung.png',
        ),
      );
    },
  );
  testWidgets('upper bridge compact ordinary keypad preview', (tester) async {
    screen(tester);
    tester.view.physicalSize = const Size(320, 568);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.hundred;
    controller.facts = [MathFact(a: 47, b: 38, operation: MathOperation.plus)];
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: TrainingScreen(
            controller: controller,
            mode: TrainingMode.practice,
            targetTasks: 1,
            reviewEmphasis: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('number-pad-submit'));
    expect(submit.hitTestable(), findsOneWidget);
    expect(tester.getRect(submit).bottom, lessThanOrEqualTo(568));
    expect(find.byTooltip('Ich brauche Hilfe'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zehnerbruecke-100-kompakt.png'),
    );
  });
  testWidgets('remaining direct hundred actual only tens error preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.hundred;
    const exercise = CurriculumExercise(
      mode: TrainingMode.practice,
      prompt: '42 + 35 = ?',
      answer: 77,
      hint: 'Rechne Zehner und Einer.',
      key: 'plus:42:35',
      maxAnswerValue: 100,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.mixed,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final target in [
      for (final digit in ['7', '2'])
        find.descendant(
          of: find.byKey(const ValueKey('number-pad-grid')),
          matching: find.text(digit),
        ),
      find.byKey(const ValueKey('number-pad-submit')),
    ]) {
      if (target.evaluate().isEmpty) {
        tester.state<ScrollableState>(list).position.jumpTo(0);
        await tester.pumpAndSettle();
        if (target.evaluate().isEmpty)
          await tester.scrollUntilVisible(target, 150, scrollable: list);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.textContaining('Das passt nur zu den Zehnern'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('workbook-direct-first-10')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-stellenwert-nur-zehner.png'),
    );
  });
  testWidgets('independent pronoun revision chosen by planner preview', (
    tester,
  ) async {
    screen(tester);
    final at = DateTime(2027, 1, 1, 9);
    final now = at.add(const Duration(days: 5));
    GermanSessionResult evidence(
      String id,
      DateTime moment, {
      bool correct = false,
    }) {
      final task = GermanTaskCatalog.tasks.firstWhere((t) => t.id == id);
      return GermanSessionResult(
        gradeLevel: GradeLevel.fourth,
        startedAt: moment.subtract(const Duration(minutes: 1)),
        finishedAt: moment,
        taskResults: [
          GermanTaskResult(
            taskId: id,
            competencyId: task.competencyId,
            correctFirstTry: correct,
            incorrectAttempts: correct ? 0 : 1,
            responseMs: 1000,
            usedReadAloud: false,
            firstMistakeKind: correct ? null : GermanMistakeKind.textRevision,
          ),
        ],
      );
    }

    final history = [
      evidence('g4-revision-repetition', at),
      evidence('g4-revision-bird-pronoun', at.add(const Duration(days: 1))),
      evidence(
        'g4-revision-repeat-boat',
        at.add(const Duration(days: 2)),
        correct: true,
      ),
      evidence(
        'g4-revision-repeat-gardener',
        at.add(const Duration(days: 2, hours: 1)),
        correct: true,
      ),
    ];
    final selected = GermanPracticePlanner.buildCompetencyRound(
      gradeLevel: GradeLevel.fourth,
      competencyId: GermanCompetencyId.textRevision,
      history: history,
      taskCount: 4,
      now: now,
    ).first;
    debugPrint('DOT_PRONOUN_REVISION_PREVIEW_TASK ${selected.id}');
    expect(selected.interaction, GermanTaskInteraction.typedText);
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.fourth,
            tasks: [selected],
            speak: (_) async {},
            now: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(selected.instruction), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-fuerwort-eigene-ueberarbeitung.png'),
    );
  });
  testWidgets('small multiplication actual added factors preview', (
    tester,
  ) async {
    screen(tester);
    final controller = AppController();
    await controller.load();
    controller.gradeLevel = GradeLevel.second;
    controller.numberRange = NumberRangeLevel.hundred;
    const exercise = CurriculumExercise(
      mode: TrainingMode.multiply,
      prompt: '4 × 6 = ?',
      answer: 24,
      hint: 'Nutze das Punktefeld.',
      key: 'multiply:4:6',
      maxAnswerValue: 100,
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.mathematics),
          home: CurriculumTrainingScreen(
            controller: controller,
            mode: TrainingMode.mixed,
            targetTasks: 2,
            exerciseGenerator: _FixedCurriculumExercise(exercise),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byKey(const ValueKey('curriculum-training-scroll')),
          matching: find.byType(Scrollable),
        )
        .first;
    for (final target in [
      for (final digit in ['1', '0'])
        find.descendant(
          of: find.byKey(const ValueKey('number-pad-grid')),
          matching: find.text(digit),
        ),
      find.byKey(const ValueKey('number-pad-submit')),
    ]) {
      if (target.evaluate().isEmpty) {
        tester.state<ScrollableState>(list).position.jumpTo(0);
        await tester.pumpAndSettle();
        if (target.evaluate().isEmpty)
          await tester.scrollUntilVisible(target, 150, scrollable: list);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pumpAndSettle();
    final feedback = find.textContaining(
      'Das passt zum Addieren der beiden Faktoren',
    );
    if (feedback.evaluate().isEmpty)
      await tester.scrollUntilVisible(feedback, -150, scrollable: list);
    await tester.ensureVisible(feedback);
    await tester.pumpAndSettle();
    expect(feedback.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-einmaleins-punktefeld-fehler.png'),
    );
  });
  testWidgets('new sequence revision independent writing planner preview', (
    tester,
  ) async {
    screen(tester);
    final at = DateTime(2027, 1, 1, 9);
    final now = at.add(const Duration(days: 6));
    GermanSessionResult evidence(
      String id,
      DateTime moment, {
      bool correct = false,
    }) {
      final task = GermanTaskCatalog.tasks.firstWhere((t) => t.id == id);
      return GermanSessionResult(
        gradeLevel: GradeLevel.fourth,
        startedAt: moment.subtract(const Duration(minutes: 1)),
        finishedAt: moment,
        taskResults: [
          GermanTaskResult(
            taskId: id,
            competencyId: task.competencyId,
            correctFirstTry: correct,
            incorrectAttempts: correct ? 0 : 1,
            responseMs: 1000,
            usedReadAloud: false,
            firstMistakeKind: correct ? null : GermanMistakeKind.textRevision,
          ),
        ],
      );
    }

    final history = [
      evidence('g4-revision-order', at),
      evidence('g4-revision-time-lamp', at.add(const Duration(days: 1))),
      evidence(
        'g4-revision-time-photo',
        at.add(const Duration(days: 2)),
        correct: true,
      ),
    ];
    final selected = GermanPracticePlanner.buildCompetencyRound(
      gradeLevel: GradeLevel.fourth,
      competencyId: GermanCompetencyId.textRevision,
      history: history,
      taskCount: 4,
      now: now,
    ).first;
    debugPrint('DOT_SEQUENCE_REVISION_PREVIEW_TASK ${selected.id}');
    expect(selected.interaction, GermanTaskInteraction.typedText);
    await tester.pumpWidget(
      RepaintBoundary(
        key: screenshotKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: theme(LearningSubject.german),
          home: GermanTrainingScreen(
            gradeLevel: GradeLevel.fourth,
            tasks: [selected],
            speak: (_) async {},
            now: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(selected.instruction), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byKey(screenshotKey),
      matchesGoldenFile('goldens/dot-zeitfolge-eigene-ueberarbeitung.png'),
    );
  });
}

class _FixedCurriculumExercise extends CurriculumExerciseGenerator {
  _FixedCurriculumExercise(this.exercise);
  final CurriculumExercise exercise;
  @override
  CurriculumExercise generate({
    required TrainingMode mode,
    required GradeLevel gradeLevel,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
  }) => exercise;
}

class _FixedExercise extends StructuredExerciseGenerator {
  _FixedExercise(this.exercise);
  final StructuredExercise exercise;
  @override
  StructuredExercise generate({
    required TrainingMode mode,
    required int maxValue,
    Iterable<String> recentKeys = const <String>[],
    MicroCompetencyId? targetCompetency,
    GradeLevel gradeLevel = GradeLevel.second,
    bool transferEmphasis = false,
  }) => exercise;
}
