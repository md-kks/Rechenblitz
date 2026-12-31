import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'workbook_number_line.dart';

/// An original centimetre ruler. Both given lengths start at zero on separate
/// tracks. The second piece is not pre-positioned at the sought endpoint.
/// No target answer enters this widget; the only marker is the child's choice.
class WorkbookLengthRuler extends StatelessWidget {
  const WorkbookLengthRuler({
    super.key,
    required this.firstLength,
    required this.secondLength,
    this.maxValue = 30,
    this.selectedValue,
    this.onChanged,
  });

  final int firstLength;
  final int secondLength;
  final int maxValue;
  final int? selectedValue;
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = DefaultTextStyle.of(context).style.merge(
      Theme.of(context).textTheme.bodySmall,
    );
    final scaler = MediaQuery.textScalerOf(context);
    double labelWidth(int value) {
      final painter = TextPainter(
        text: TextSpan(text: '$value', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final result = painter.width;
      painter.dispose();
      return result;
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final widest = math.max(labelWidth(0), labelWidth(maxValue));
      final inset = math.min(width * .35, math.max(24.0, widest / 2 + 5));
      final trackWidth = math.max(0.0, width - 2 * inset);
      final pixelsPerCm = trackWidth / maxValue;
      final labels = WorkbookNumberLine.axisLabels(
        0, maxValue, trackWidth, widest + 10,
      );
      final labelPainter = TextPainter(
        text: TextSpan(text: '$maxValue', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final labelHeight = labelPainter.height + 5;
      labelPainter.dispose();
      double x(int value) => inset + value * pixelsPerCm;
      double left(int value) => (x(value) - labelWidth(value) / 2)
          .clamp(0.0, math.max(0.0, width - labelWidth(value)))
          .toDouble();
      final stagger = left(0) + labelWidth(0) + 10 > left(maxValue);
      final visibleLabels = stagger ? [0, maxValue] : labels;
      Widget segment(int number, int length) => Semantics(
        label: 'Strecke $number, $length Zentimeter, ab null',
        child: SizedBox(
          height: math.max(24.0, labelHeight),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned(
                left: 0,
                child: Text('$number', style: style),
              ),
              Positioned(
                left: inset,
                child: Container(
                  key: ValueKey('workbook-length-bar-$number'),
                  width: math.max(0.0, length * pixelsPerCm),
                  height: number == 1 ? 10 : 8,
                  decoration: BoxDecoration(
                    color: number == 1 ? colors.primary : colors.secondaryContainer,
                    border: Border.all(
                      color: number == 1 ? colors.primary : colors.onSecondaryContainer,
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            segment(1, firstLength),
            segment(2, secondLength),
            const SizedBox(height: 4),
            SizedBox(
              height: 48,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ExcludeSemantics(
                    child: CustomPaint(
                      key: const ValueKey('workbook-length-ruler-ticks'),
                      painter: _CentimeterRulerPainter(
                        maxValue: maxValue,
                        inset: inset,
                        ink: colors.onSurface,
                        paper: colors.surfaceContainerHigh,
                      ),
                    ),
                  ),
                  if (selectedValue != null)
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 2,
                        trackShape: _LengthTrackShape(inset),
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
                        activeTrackColor: Colors.transparent,
                        inactiveTrackColor: Colors.transparent,
                        disabledActiveTrackColor: Colors.transparent,
                        disabledInactiveTrackColor: Colors.transparent,
                        activeTickMarkColor: Colors.transparent,
                        inactiveTickMarkColor: Colors.transparent,
                        disabledActiveTickMarkColor: Colors.transparent,
                        disabledInactiveTickMarkColor: Colors.transparent,
                      ),
                      child: Slider(
                        key: const ValueKey('touch-length-ruler-slider'),
                        padding: EdgeInsets.zero,
                        value: selectedValue!.toDouble(),
                        min: 0,
                        max: maxValue.toDouble(),
                        divisions: maxValue,
                        label: '$selectedValue cm',
                        onChanged: onChanged,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: labelHeight * (stagger ? 2 : 1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final value in visibleLabels)
                    Positioned(
                      key: ValueKey('workbook-length-ruler-label-$value'),
                      left: left(value),
                      top: stagger && value == maxValue ? labelHeight : 0,
                      child: Text('$value', style: style),
                    ),
                ],
              ),
            ),
            Text('cm', textAlign: TextAlign.end, style: style),
          ],
        ),
      );
    });
  }
}

class _LengthTrackShape extends RectangularSliderTrackShape {
  const _LengthTrackShape(this.inset);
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

class _CentimeterRulerPainter extends CustomPainter {
  const _CentimeterRulerPainter({
    required this.maxValue,
    required this.inset,
    required this.ink,
    required this.paper,
  });

  final int maxValue;
  final double inset;
  final Color ink;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final span = math.max(0.0, size.width - 2 * inset);
    final cm = span / maxValue;
    final baseline = size.height / 2;
    final rect = Rect.fromLTRB(
      inset - 5, baseline - 15, size.width - inset + 5, baseline + 20,
    );
    canvas.drawRect(rect, Paint()..color = paper);
    canvas.drawRect(rect, Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);
    // Exact centimetre marks. At generous widths also show the real
    // millimetre subdivisions; never squeeze them into unreadable marks.
    if (cm >= 40) {
      final fine = Paint()..color = ink..strokeWidth = 0.6;
      for (var i = 1; i < maxValue * 10; i++) {
        if (i % 10 == 0) continue;
        final x = inset + i * cm / 10;
        canvas.drawLine(Offset(x, baseline + (i % 5 == 0 ? 8 : 13)),
            Offset(x, baseline + 19), fine);
      }
    }
    for (var value = 0; value <= maxValue; value++) {
      final x = inset + value * cm;
      final major = value % 5 == 0 || value == maxValue;
      canvas.drawLine(
        Offset(x, baseline - (major ? 11 : 3)),
        Offset(x, baseline + 19),
        Paint()..color = ink..strokeWidth = major ? 1.5 : 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CentimeterRulerPainter oldDelegate) =>
      maxValue != oldDelegate.maxValue ||
      inset != oldDelegate.inset ||
      ink != oldDelegate.ink ||
      paper != oldDelegate.paper;
}
