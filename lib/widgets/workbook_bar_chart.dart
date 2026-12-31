import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'workbook_number_line.dart';

/// One scaled horizontal chart for the exercise, numeric alternative, and
/// visual help. All bars start at zero; their endpoints are not printed as
/// answers. Accessible labels expose each raw datum equally.
class WorkbookBarChart extends StatelessWidget {
  const WorkbookBarChart({
    super.key,
    required this.labels,
    required this.values,
    this.selected = const <int>{},
    this.onSelect,
    this.locked = false,
    this.barKeyPrefix = 'workbook-data-bar',
  });

  final List<String> labels;
  final List<int> values;
  final Set<int> selected;
  final ValueChanged<int>? onSelect;
  final bool locked;
  final String barKeyPrefix;

  /// Use a conventional fixed range that contains the data, not a scale
  /// whose upper endpoint is always the observed maximum.
  static int scaleFor(List<int> values) {
    final largest = values.fold<int>(0, math.max);
    if (largest <= 12) return 12;
    if (largest <= 20) return 20;
    if (largest <= 40) return 40;
    return ((largest + 9) ~/ 10) * 10;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.bodyMedium!.copyWith(
      fontWeight: FontWeight.w600,
    );
    final tickStyle = Theme.of(context).textTheme.bodySmall!;
    final scaler = MediaQuery.textScalerOf(context);
    final selectable = onSelect != null;
    final scale = scaleFor(values);
    double measure(String text, TextStyle style, {bool height = false}) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      final result = height ? painter.height : painter.width;
      painter.dispose();
      return result;
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final widestCategory = labels.fold<double>(
        0, (maxWidth, label) => math.max(maxWidth, measure(label, labelStyle)),
      );
      final categoryWidth = widestCategory + 8;
      final checkWidth = selectable ? 32.0 : 0.0;
      final sideLabels = width - categoryWidth - checkWidth >= 180;
      final chartWidth = sideLabels ? width - categoryWidth - checkWidth : width;
      final tickWidth = math.max(
        measure('0', tickStyle), measure('$scale', tickStyle),
      );
      final inset = math.min(chartWidth * .30, tickWidth / 2 + 5);
      final trackWidth = math.max(0.0, chartWidth - 2 * inset);
      final axisLabels = WorkbookNumberLine.axisLabels(
        0, scale, trackWidth, tickWidth + 8,
      );
      final labelHeight = measure('$scale', tickStyle, height: true) + 4;
      double x(int value) => inset + value * trackWidth / scale;
      double left(int value) => (x(value) - measure('$value', tickStyle) / 2)
          .clamp(0.0, math.max(0.0, chartWidth - measure('$value', tickStyle)))
          .toDouble();
      final stagger = left(0) + measure('0', tickStyle) + 8 > left(scale);
      final displayedTicks = stagger ? [0, scale] : axisLabels;

      Widget track(int index) => SizedBox(
        width: chartWidth,
        height: 32,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _BarGridPainter(
                  scale: scale,
                  inset: inset,
                  grid: colors.outlineVariant,
                  axis: colors.onSurface,
                ),
              ),
            ),
            Positioned(
              left: inset,
              top: 6,
              bottom: 6,
              child: Container(
                key: ValueKey('$barKeyPrefix-fill-$index'),
                width: values[index] * trackWidth / scale,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  border: Border.all(
                    color: selected.contains(index) ? colors.primary : colors.onSurface,
                    width: selected.contains(index) ? 2 : 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
      Widget selection(int index) => SizedBox(
        width: checkWidth,
        child: selectable
            ? Icon(
                selected.contains(index) ? Icons.check_circle : Icons.radio_button_unchecked,
                color: selected.contains(index) ? colors.primary : colors.outline,
                size: 22,
              )
            : null,
      );
      Widget row(int index) {
        final label = labels[index];
        final content = ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: sideLabels
              ? Row(
                  children: [
                    SizedBox(width: categoryWidth, child: Text(label, style: labelStyle)),
                    track(index),
                    selection(index),
                  ],
                )
              : Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(label, style: labelStyle)),
                        selection(index),
                      ],
                    ),
                    track(index),
                  ],
                ),
        );
        final child = selectable
            ? InkWell(
                key: ValueKey('$barKeyPrefix-$index'),
                onTap: locked ? null : () => onSelect!(index),
                child: content,
              )
            : KeyedSubtree(key: ValueKey('$barKeyPrefix-$index'), child: content);
        return Semantics(
          label: '$label: ${values[index]} Stimmen',
          button: selectable,
          selected: selectable ? selected.contains(index) : null,
          enabled: selectable ? !locked : null,
          onTap: selectable && !locked ? () => onSelect!(index) : null,
          excludeSemantics: true,
          child: child,
        );
      }
      final axis = SizedBox(
        width: chartWidth,
        height: labelHeight * (stagger ? 2 : 1),
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final value in displayedTicks)
              Positioned(
                key: ValueKey('$barKeyPrefix-axis-$value'),
                left: left(value),
                top: stagger && value == scale ? labelHeight : 0,
                child: Text('$value', style: tickStyle),
              ),
          ],
        ),
      );
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < values.length; index++) row(index),
            Row(
              children: [
                if (sideLabels) SizedBox(width: categoryWidth),
                axis,
                if (sideLabels) SizedBox(width: checkWidth),
              ],
            ),
            Text('Anzahl der Stimmen', style: tickStyle, textAlign: TextAlign.end),
          ],
        ),
      );
    });
  }
}

class _BarGridPainter extends CustomPainter {
  const _BarGridPainter({
    required this.scale,
    required this.inset,
    required this.grid,
    required this.axis,
  });

  final int scale;
  final double inset;
  final Color grid;
  final Color axis;

  @override
  void paint(Canvas canvas, Size size) {
    final span = math.max(0.0, size.width - 2 * inset);
    final step = span / scale >= 3 ? 1 : 5;
    for (var value = 0; value <= scale; value += step) {
      final x = inset + value * span / scale;
      final major = value == 0 || value % 5 == 0;
      canvas.drawLine(
        Offset(x, 0), Offset(x, size.height),
        Paint()
          ..color = (value == 0 ? axis : grid)
          ..strokeWidth = (major ? 1.4 : 0.8),
      );
    }
    canvas.drawLine(
      Offset(inset, size.height - 1), Offset(size.width - inset, size.height - 1),
      Paint()..color = grid..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _BarGridPainter oldDelegate) =>
      scale != oldDelegate.scale ||
      inset != oldDelegate.inset ||
      grid != oldDelegate.grid ||
      axis != oldDelegate.axis;
}
