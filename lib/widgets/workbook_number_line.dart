import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

/// The ordinary slider remains the accessible input control; the underlying
/// ruler and its captions use the same coordinate system as its thumb.
class WorkbookNumberLine extends StatelessWidget {
  const WorkbookNumberLine({
    super.key,
    required this.minValue,
    required this.maxValue,
    required this.selectedValue,
    required this.onChanged,
  });

  final int minValue;
  final int maxValue;
  final int selectedValue;
  final ValueChanged<double>? onChanged;

  static int _stepForSpacing(double pixelsPerUnit, double minimumPixels) {
    if (pixelsPerUnit <= 0) return 1;
    var magnitude = 1;
    while (true) {
      for (final factor in [1, 2, 5]) {
        final step = magnitude * factor;
        if (step * pixelsPerUnit >= minimumPixels) return step;
      }
      magnitude *= 10;
    }
  }

  /// Labels are drawn only from the public axis range and available space,
  /// never from an answer, current correctness, or expected task result.
  static List<int> axisLabels(int minValue, int maxValue, double trackWidth,
      double labelSpacing) {
    final span = maxValue - minValue;
    if (span <= 0) return [minValue];
    if (trackWidth <= 0) return [minValue, maxValue];
    final pixelsPerUnit = trackWidth / span;
    final step = _stepForSpacing(pixelsPerUnit, labelSpacing);
    final labels = <int>[minValue];
    // Align interior labels to regular multiples of the selected scale.
    final first = ((minValue ~/ step) + 1) * step;
    for (var value = first; value < maxValue; value += step) {
      if ((value - labels.last) * pixelsPerUnit >= labelSpacing &&
          (maxValue - value) * pixelsPerUnit >= labelSpacing) {
        labels.add(value);
      }
    }
    labels.add(maxValue);
    return labels;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyle = DefaultTextStyle.of(context).style.merge(
      Theme.of(context).textTheme.bodySmall,
    );
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double labelWidth(int value) {
      final painter = TextPainter(
        text: TextSpan(text: '$value', style: textStyle),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final widest = math.max(labelWidth(minValue), labelWidth(maxValue));
      final inset = math.min(width * .40, math.max(20.0, widest / 2 + 5));
      final trackWidth = math.max(0.0, width - 2 * inset);
      final span = maxValue - minValue;
      final pixelsPerUnit = span > 0 ? trackWidth / span : 0.0;
      final tickStep = _stepForSpacing(pixelsPerUnit, 4);
      final labelPainter = TextPainter(
        text: TextSpan(text: '$maxValue', style: textStyle),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final labelHeight = labelPainter.height + 5;
      labelPainter.dispose();
      double x(int value) => inset + (value - minValue) * pixelsPerUnit;
      double labelLeft(int value) => (x(value) - labelWidth(value) / 2)
          .clamp(0.0, math.max(0.0, width - labelWidth(value)))
          .toDouble();
      // At large accessibility text sizes two long endpoint numbers may
      // physically exceed the available width. Preserve their font size,
      // use separate rows instead of overlapping, and omit interior labels.
      final staggerEndpoints = span > 0 &&
          labelLeft(minValue) + labelWidth(minValue) + 10 >
              labelLeft(maxValue);
      final labels = staggerEndpoints
          ? [minValue, maxValue]
          : axisLabels(minValue, maxValue, trackWidth, widest + 10);

      // German mathematics uses increasing values from left to right.
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    child: CustomPaint(
                      key: const ValueKey('workbook-number-line-ticks'),
                      painter: _RulerTicksPainter(
                        minValue: minValue,
                        maxValue: maxValue,
                        inset: inset,
                        tickStep: tickStep,
                        labels: labels,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 2,
                      trackShape: _WorkbookTrackShape(inset),
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
                      activeTrackColor: colors.onSurface,
                      inactiveTrackColor: colors.onSurface,
                      disabledActiveTrackColor: colors.outline,
                      disabledInactiveTrackColor: colors.outline,
                      activeTickMarkColor: Colors.transparent,
                      inactiveTickMarkColor: Colors.transparent,
                      disabledActiveTickMarkColor: Colors.transparent,
                      disabledInactiveTickMarkColor: Colors.transparent,
                    ),
                    child: Slider(
                      key: const ValueKey('touch-number-line-slider'),
                      padding: EdgeInsets.zero,
                      value: selectedValue.toDouble(),
                      min: minValue.toDouble(),
                      max: maxValue.toDouble(),
                      divisions: span > 0 ? span : null,
                      label: '$selectedValue',
                      onChanged: onChanged,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: labelHeight * (staggerEndpoints ? 2 : 1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final value in labels)
                    Positioned(
                      key: ValueKey('workbook-number-line-label-$value'),
                      left: labelLeft(value),
                      top: staggerEndpoints && value == maxValue
                          ? labelHeight
                          : 0,
                      child: Text('$value', style: textStyle),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _WorkbookTrackShape extends RectangularSliderTrackShape {
  const _WorkbookTrackShape(this.inset);
  final double inset;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final height = sliderTheme.trackHeight ?? 2;
    return Rect.fromLTWH(
      offset.dx + inset,
      offset.dy + (parentBox.size.height - height) / 2,
      math.max(0.0, parentBox.size.width - 2 * inset),
      height,
    );
  }
}

class _RulerTicksPainter extends CustomPainter {
  const _RulerTicksPainter({
    required this.minValue,
    required this.maxValue,
    required this.inset,
    required this.tickStep,
    required this.labels,
    required this.color,
  });

  final int minValue;
  final int maxValue;
  final double inset;
  final int tickStep;
  final List<int> labels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final span = maxValue - minValue;
    final width = math.max(0.0, size.width - 2 * inset);
    final y = size.height / 2;
    final ticks = <int>{
      minValue,
      maxValue,
      ...labels,
      for (var value = ((minValue ~/ tickStep) + 1) * tickStep;
          value < maxValue; value += tickStep)
        value,
    };
    for (final value in ticks) {
      final major = labels.contains(value);
      final x = inset + (span > 0 ? (value - minValue) * width / span : 0);
      final paint = Paint()
        ..color = color
        ..strokeWidth = major ? 1.8 : 1;
      canvas.drawLine(Offset(x, y - (major ? 7 : 4)),
          Offset(x, y + (major ? 11 : 6)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RulerTicksPainter oldDelegate) =>
      minValue != oldDelegate.minValue ||
      maxValue != oldDelegate.maxValue ||
      inset != oldDelegate.inset ||
      tickStep != oldDelegate.tickStep ||
      color != oldDelegate.color ||
      !listEquals(labels, oldDelegate.labels);
}
