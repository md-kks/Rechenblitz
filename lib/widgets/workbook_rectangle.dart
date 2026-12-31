import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Scaled rectangle with side lengths in centimetres. The selected edges
/// describe the child's current work, not the target answer.
class WorkbookRectangle extends StatelessWidget {
  const WorkbookRectangle({
    super.key,
    required this.widthCm,
    required this.heightCm,
    this.selectedEdges = const <int>{},
    this.onEdgeTap,
    this.shadeInterior = false,
    this.previewKey,
  }) : assert(widthCm > 0),
       assert(heightCm > 0);

  final int widthCm;
  final int heightCm;
  final Set<int> selectedEdges;
  final ValueChanged<int>? onEdgeTap;
  final bool shadeInterior;
  final Key? previewKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.bodyLarge!;
    final sideLabel = '$heightCm cm';
    double measureLabel(String label) {
      final measure = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final width = measure.width;
      measure.dispose();
      return width;
    }
    final topWidth = measureLabel('$widthCm cm');
    final sideWidth = measureLabel(sideLabel);
    return LayoutBuilder(builder: (context, constraints) {
      // At enlarged text sizes, move dimension labels to separate rows
      // rather than squeezing/clipping text or distorting the rectangle.
      final beside = topWidth + sideWidth + 8 <= constraints.maxWidth &&
          constraints.maxWidth - sideWidth - 16 >= 100;
      final usableWidth = math.max(
        1.0,
        math.min(232.0, constraints.maxWidth - (beside ? sideWidth + 16 : 8)),
      );
      final scale = math.min(usableWidth / widthCm, 144.0 / heightCm);
      final w = widthCm * scale;
      final h = heightCm * scale;
      final figureSize = Size(w + 8, h + 8);
      final canvas = CustomPaint(
        key: previewKey,
        size: figureSize,
        painter: _RectanglePainter(
          selectedEdges: selectedEdges,
          shadeInterior: shadeInterior,
          outline: scheme.onSurface,
          accent: scheme.primary,
          fill: scheme.primaryContainer,
        ),
      );
      void tap(TapUpDetails details) {
        final x = details.localPosition.dx;
        final y = details.localPosition.dy;
        final distances = [
          (y - 4).abs(),
          (x - (w + 4)).abs(),
          (y - (h + 4)).abs(),
          (x - 4).abs(),
        ];
        var nearest = 0;
        for (var edge = 1; edge < 4; edge++) {
          if (distances[edge] < distances[nearest]) nearest = edge;
        }
        // Do not select an edge when tapping well inside the figure.
        if (distances[nearest] <= 24) onEdgeTap?.call(nearest);
      }
      final figure = SizedBox(
        width: figureSize.width,
        height: figureSize.height,
        child: onEdgeTap == null
            ? canvas
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: tap,
                child: canvas,
              ),
      );
      return Semantics(
        label: 'Rechteck: $widthCm Zentimeter lang, $heightCm Zentimeter breit',
        child: Center(
          child: beside
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$widthCm cm', style: labelStyle),
                        const SizedBox(height: 4),
                        figure,
                      ],
                    ),
                    const SizedBox(width: 8),
                    Text(sideLabel, style: labelStyle),
                  ],
                )
              : Column(
                  children: [
                    Text('Länge: $widthCm cm',
                        style: labelStyle, textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    figure,
                    const SizedBox(height: 4),
                    Text('Breite: $heightCm cm',
                        style: labelStyle, textAlign: TextAlign.center),
                  ],
                ),
        ),
      );
    });
  }
}

class _RectanglePainter extends CustomPainter {
  const _RectanglePainter({
    required this.selectedEdges,
    required this.shadeInterior,
    required this.outline,
    required this.accent,
    required this.fill,
  });

  final Set<int> selectedEdges;
  final bool shadeInterior;
  final Color outline;
  final Color accent;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(4, 4, size.width - 8, size.height - 8);
    if (shadeInterior) {
      canvas.drawRect(rect, Paint()..color = fill);
    }
    canvas.drawRect(
      rect,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final selected = Paint()
      ..color = accent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final sides = [
      (rect.topLeft, rect.topRight),
      (rect.topRight, rect.bottomRight),
      (rect.bottomRight, rect.bottomLeft),
      (rect.bottomLeft, rect.topLeft),
    ];
    for (final index in selectedEdges) {
      if (index >= 0 && index < 4) {
        final (from, to) = sides[index];
        canvas.drawLine(from, to, selected);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RectanglePainter oldDelegate) =>
      selectedEdges != oldDelegate.selectedEdges ||
      shadeInterior != oldDelegate.shadeInterior ||
      outline != oldDelegate.outline ||
      accent != oldDelegate.accent ||
      fill != oldDelegate.fill;
}
