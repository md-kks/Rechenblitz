import '../models/story_interpret_given.dart';
import 'workbook_story_interpret.dart';
import '../models/story_equation_given.dart';
import '../models/story_operation_given.dart';
import '../models/story_calculation_given.dart';
import 'workbook_story_equation.dart';
import 'workbook_story_operation.dart';
import 'workbook_story_calculation.dart';
import '../models/story_multi_given.dart';
import 'workbook_story_multi.dart';
import '../models/length_conversion_given.dart';
import '../models/multiplicative_parts_given.dart';
import '../models/direct_regroup_given.dart';
import 'workbook_written_procedure.dart';
import 'workbook_multiplicative_path.dart';
import '../models/strategy_anchor_given.dart';
import 'workbook_strategy_jump.dart';
import '../models/body_property_given.dart';
import 'workbook_body_property.dart';
import '../models/mental_chunks_given.dart';
import '../models/ten_bridge_given.dart';
import '../models/direct_hundred_given.dart';
import '../models/basic_groups_given.dart';
import '../models/story_difference_given.dart';
import '../models/story_reverse_given.dart';
import '../models/story_irrelevant_given.dart';
import 'workbook_story_facts.dart';
import 'workbook_story_reverse.dart';
import 'workbook_story_difference.dart';
import 'workbook_basic_groups.dart';
import 'workbook_direct_hundred.dart';
import '../models/training.dart';
import 'workbook_ten_bridge.dart';
import 'workbook_mental_path.dart';
import '../models/estimation_given.dart';
import 'workbook_estimation_sheet.dart';
import '../models/rounding_given.dart';
import 'workbook_rounding_line.dart';
import '../models/fact_family_given.dart';
import 'workbook_fact_family.dart';
import '../models/double_half_given.dart';
import 'workbook_double_half.dart';
import '../models/experiment_comparison_given.dart';
import 'workbook_experiment_tally.dart';
import '../models/volume_cuboid_given.dart';
import 'workbook_volume_cuboid.dart';
import '../models/dice_event_given.dart';
import 'workbook_dice_outcomes.dart';
import 'workbook_length_conversion.dart';
import '../models/probability_bag_given.dart';
import 'workbook_probability_bag.dart';
import '../models/relative_frequency_given.dart';
import 'workbook_frequency.dart';
import '../models/measure_fraction_given.dart';
import 'workbook_measure_fraction.dart';
import '../models/cube_net.dart';
import 'workbook_cube_net.dart';
import '../models/money_given.dart';
import 'workbook_money.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/clock_reading.dart';
import '../models/fraction_quantity.dart';
import '../models/structured_exercise.dart';
import '../models/touch_interaction.dart';
import 'workbook_bar_chart.dart';
import 'workbook_clock_face.dart';
import 'workbook_fraction_strip.dart';
import 'workbook_number_wall.dart';
import 'workbook_rectangle.dart';

/// Neutral given figures for routes that store the exercise key/arguments
/// rather than the complete practice exercise. Never takes an expected answer,
/// help level or selection. Do not duplicate a figure already in touch input.
class WorkbookTaskStimulus {
  static Widget? forTask({
    required String taskKey,
    List<int>? wallValues,
    int? hiddenWallIndex,
    int? clockHour,
    int? clockMinute,
    TouchInteractionKind? activeTouch,
    bool retainedFieldsOnly = false,
    TrainingMode? arithmeticMode,
    CubeNetGiven? cubeNetGiven,
  }) {
    final clock = clockHour != null && clockMinute != null
        ? ClockReading(clockHour == 0 ? 12 : ((clockHour - 1) % 12) + 1, clockMinute)
        : retainedFieldsOnly ? null : ClockReading.fromTaskKey(taskKey);
    if (clock != null) {
      return WorkbookClockFace(
        key: const ValueKey('workbook-given-clock'),
        hour: clock.hour, minute: clock.minute, preferredDiameter: 190,
      );
    }
    if (wallValues != null && wallValues.length == 6 &&
        hiddenWallIndex != null && hiddenWallIndex >= 0 && hiddenWallIndex < 6 &&
        activeTouch != TouchInteractionKind.dragNumberToTarget) {
      return WorkbookNumberWall(
        key: const ValueKey('workbook-given-wall'),
        values: wallValues, hiddenIndex: hiddenWallIndex,
      );
    }
    final bridge=arithmeticMode!=null&&TenBridgeGiven.supportsMode(arithmeticMode)?TenBridgeGiven.fromTaskKey(taskKey):null;
    if(bridge!=null)return WorkbookTenBridge(key:const ValueKey('workbook-given-ten-bridge'),given:bridge);
    final plain=arithmeticMode!=null&&DirectHundredGiven.supportsMode(arithmeticMode)?DirectHundredGiven.fromTaskKey(taskKey):null;
    if(plain!=null)return WorkbookDirectHundred(key:const ValueKey('workbook-given-direct-hundred'),given:plain);
    final basic=arithmeticMode!=null&&BasicGroupsGiven.supportsMode(arithmeticMode)?BasicGroupsGiven.fromTaskKey(taskKey):null;
    if(basic!=null&&activeTouch!=TouchInteractionKind.equalGroupsBuilder&&activeTouch!=TouchInteractionKind.divisionGroupsBuilder)return WorkbookBasicGroups(key:const ValueKey('workbook-given-basic-groups'),given:basic);
    final comparison=StoryDifferenceGiven.fromTaskKey(taskKey);
    if(comparison!=null&&activeTouch!=TouchInteractionKind.storyDifferenceGap)return WorkbookStoryDifference(key:const ValueKey('workbook-given-story-difference'),given:comparison);
    final reverse=StoryReverseGiven.fromTaskKey(taskKey);
    if(reverse!=null&&activeTouch!=TouchInteractionKind.inverseFamilyMachine)return WorkbookStoryReverse(key:const ValueKey('workbook-given-story-reverse'),given:reverse);
    final relevant=StoryIrrelevantGiven.fromTaskKey(taskKey);
    if(relevant!=null&&activeTouch!=TouchInteractionKind.storyRelevantFacts)return WorkbookStoryFacts(key:const ValueKey('workbook-given-story-facts'),given:relevant);
    final multi=StoryMultiGiven.fromTaskKey(taskKey);
    if(multi!=null)return WorkbookStoryMulti(key:const ValueKey('workbook-given-story-multi'),given:multi);
    final equation=StoryEquationGiven.fromTaskKey(taskKey);
    if(equation!=null&&activeTouch!=TouchInteractionKind.storyEquationBuilder)return WorkbookStoryEquation(key:const ValueKey('workbook-given-story-equation'),given:equation);
    final calculation=StoryCalculationGiven.fromTaskKey(taskKey);
    if(calculation!=null)return WorkbookStoryCalculation(key:const ValueKey('workbook-given-story-calculation'),given:calculation);
    final operation=StoryOperationGiven.fromTaskKey(taskKey);
    if(operation!=null&&activeTouch!=TouchInteractionKind.storyOperationRelation)return WorkbookStoryOperation(key:const ValueKey('workbook-given-story-operation'),given:operation);
    final interpretation=StoryInterpretGiven.fromTaskKey(taskKey);
    if(interpretation!=null&&activeTouch!=TouchInteractionKind.storyInterpretationBuilder)return WorkbookStoryInterpret(key:const ValueKey('workbook-given-story-interpret'),given:interpretation);
    if (retainedFieldsOnly) return null;
    final cuboid=VolumeCuboidGiven.fromTaskKey(taskKey);
    if(cuboid!=null&&activeTouch!=TouchInteractionKind.volumeLayerBuilder){
      return WorkbookVolumeCuboid(key:const ValueKey('workbook-given-volume-cuboid'),given:cuboid);
    }
    final pair=DoubleHalfGiven.fromTaskKey(taskKey);
    if(pair!=null&&activeTouch!=TouchInteractionKind.equalGroupsBuilder&&activeTouch!=TouchInteractionKind.divisionGroupsBuilder){
      return WorkbookDoubleHalf(key:const ValueKey('workbook-given-double-half'),given:pair);
    }
    final family=FactFamilyGiven.fromTaskKey(taskKey);
    if(family!=null&&activeTouch!=TouchInteractionKind.inverseFamilyMachine){
      return WorkbookFactFamily(key:const ValueKey('workbook-given-fact-family'),given:family);
    }
    final rounding=RoundingGiven.fromTaskKey(taskKey);
    if(rounding!=null&&activeTouch!=TouchInteractionKind.roundingNumberLine){
      return WorkbookRoundingLine(key:const ValueKey('workbook-given-rounding'),given:rounding);
    }
    final estimation=EstimationGiven.forRoundingTask(taskKey);
    if(estimation!=null&&activeTouch!=TouchInteractionKind.estimationRounding){
      return WorkbookEstimationSheet(key:const ValueKey('workbook-given-estimation'),given:estimation,proposal:PlausibilityGiven.fromTaskKey(taskKey)?.candidate);
    }
    final mental=MentalChunksGiven.fromTaskKey(taskKey)??MentalChunksGiven.fromDirectTaskKey(taskKey);
    if(mental!=null&&activeTouch!=TouchInteractionKind.mentalChunkPath){
      return WorkbookMentalPath(key:const ValueKey('workbook-given-mental-path'),given:mental,showEquation:false);
    }
    final body=BodyPropertyGiven.fromTaskKey(taskKey);
    if(body!=null&&activeTouch!=TouchInteractionKind.bodyPropertySelector){
      return WorkbookBodyProperty(key:const ValueKey('workbook-given-body-property'),given:body);
    }
    final strategy=StrategyAnchorGiven.fromTaskKey(taskKey);
    if(strategy!=null&&activeTouch!=TouchInteractionKind.strategyAnchorJump){
      return WorkbookStrategyJump(key:const ValueKey('workbook-given-strategy'),given:strategy);
    }
    final regroup=DirectRegroupGiven.fromTaskKey(taskKey);
    if(regroup!=null&&activeTouch!=TouchInteractionKind.writtenColumnProcedure){
      return WorkbookWrittenProcedure(key:const ValueKey('workbook-given-regroup'),operation:regroup.op,a:regroup.a,b:regroup.b);
    }
    final multiplicativeParts=MultiplicativePartsGiven.fromTaskKey(taskKey);
    if(multiplicativeParts!=null&&activeTouch!=TouchInteractionKind.mentalChunkPath){
      return WorkbookMultiplicativePath(key:const ValueKey('workbook-given-multiplicative-parts'),given:multiplicativeParts,showEquation:false);
    }
    final length=UnitConversionGiven.fromTaskKey(taskKey);
    if(length!=null&&activeTouch!=TouchInteractionKind.unitConversionMachine){
      return WorkbookUnitConversion.forGiven(key:ValueKey(length is LengthConversionGiven?'workbook-given-length-conversion':'workbook-given-unit-conversion'),given:length);
    }
    if(DiceEventGiven.fromTaskKey(taskKey)!=null&&activeTouch!=TouchInteractionKind.probabilityOutcomes){
      return const WorkbookDiceOutcomes(key:ValueKey('workbook-given-dice-outcomes'));
    }
    final experiment=ExperimentComparisonGiven.fromTaskKey(taskKey);
    if(experiment!=null&&activeTouch!=TouchInteractionKind.probabilityExperimentComparison){
      return WorkbookExperimentTally(key:const ValueKey('workbook-given-experiment-tally'),given:experiment);
    }
    final bag=ProbabilityBagGiven.fromTaskKey(taskKey);
    if(bag!=null&&activeTouch!=TouchInteractionKind.probabilityBagComparison){
      return WorkbookProbabilityBag(key:const ValueKey('workbook-given-probability-bag'),given:bag);
    }
    final frequency=RelativeFrequencyGiven.fromTaskKey(taskKey);
    if(frequency!=null&&activeTouch!=TouchInteractionKind.probabilityRelativeHundredGrid){
      return WorkbookObservedFrequency(key:const ValueKey('workbook-given-relative-frequency'),given:frequency);
    }
    final measure=MeasureFractionGiven.fromTaskKey(taskKey);
    if(measure!=null && activeTouch!=TouchInteractionKind.fractionMeasure){
      return WorkbookMeasureFraction(key:const ValueKey('workbook-given-measure-fraction'),given:measure);
    }
    final net = CubeNetGiven.fromTaskKey(taskKey,labels:cubeNetGiven?.labels);
    if(net != null && activeTouch != TouchInteractionKind.cubeNetFoldChoice) {
      return WorkbookCubeNet(key:const ValueKey('workbook-given-cube-net'),given:net);
    }
    final money = MoneyGiven.fromTaskKey(taskKey);
    if (money != null) return WorkbookMoneyGivens(givens: money);
    final parts = taskKey.split(':');
    if (parts.length == 3 && parts.first == 'geometry') {
      final shape = ExerciseShape.values.where((shape) => shape.name == parts.last).firstOrNull;
      if (shape != null &&
          (parts[1] == 'name' ||
              (activeTouch != TouchInteractionKind.shapeCorners &&
                  activeTouch != TouchInteractionKind.shapeSides))) {
        return WorkbookShapeVisual(shape: shape);
      }
    }
    if (parts.length == 3 && parts.first == 'data' &&
        const ['max', 'sum', 'diff'].contains(parts[1]) &&
        activeTouch != TouchInteractionKind.dataChartSelection) {
      final values = parts.last.split('-').map(int.tryParse).toList();
      if (values.length == 4 && values.every((value) => value != null && value >= 0)) {
        return WorkbookBarChart(
          key: const ValueKey('workbook-given-chart'),
          labels: const ['Rot','Blau','Grün','Gelb'],
          values: values.cast<int>(),
        );
      }
    }
    if (parts.length == 5 && parts.first == 'rect' &&
        activeTouch != TouchInteractionKind.rectanglePerimeterEdges &&
        activeTouch != TouchInteractionKind.rectangleAreaBuilder) {
      final width = int.tryParse(parts[3]);
      final height = int.tryParse(parts[4]);
      if (width != null && height != null && width > 0 && height > 0) {
        return WorkbookRectangle(
          widthCm: width, heightCm: height,
          previewKey: const ValueKey('workbook-given-rectangle'),
        );
      }
    }
    final fraction = FractionQuantity.fromTaskKey(taskKey);
    if (fraction != null && activeTouch != TouchInteractionKind.fractionBuilder) {
      return WorkbookFractionStrip(
        key: const ValueKey('workbook-given-fraction'),
        denominator: fraction.denominator,
      );
    }
    return null;
  }
}

/// One faithful figure for reading/counting the basic geometric shapes.
class WorkbookShapeVisual extends StatelessWidget {
  const WorkbookShapeVisual({
    super.key,
    required this.shape,
    this.width = 180,
    this.height = 145,
  });

  final ExerciseShape shape;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        key: const ValueKey('workbook-given-shape'),
        painter: _WorkbookShapePainter(
          shape: shape,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ),
  );
}

class _WorkbookShapePainter extends CustomPainter {
  const _WorkbookShapePainter({required this.shape, required this.color});
  final ExerciseShape shape;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    final rect = Rect.fromLTWH(12, 12, size.width - 24, size.height - 24);
    final side = math.min(rect.width, rect.height);
    switch (shape) {
      case ExerciseShape.triangle:
        final path = Path()
          ..moveTo(size.width / 2, 12)
          ..lineTo(size.width - 12, size.height - 12)
          ..lineTo(12, size.height - 12)
          ..close();
        canvas.drawPath(path, paint);
      case ExerciseShape.square:
        canvas.drawRect(Rect.fromCenter(center: rect.center,width: side,height: side),paint);
      case ExerciseShape.rectangle:
        canvas.drawRect(rect, paint);
      case ExerciseShape.circle:
        canvas.drawCircle(rect.center, side / 2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WorkbookShapePainter oldDelegate) =>
      shape != oldDelegate.shape || color != oldDelegate.color;
}
