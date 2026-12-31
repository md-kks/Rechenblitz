import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/clock_reading.dart';

/// Real numbered clock dial shared by the task, the child's setting, and
/// an empty reference in visual help. Hours and minutes are geometric:
/// the short hand advances continuously through its hour.
class WorkbookClockFace extends StatelessWidget {
  const WorkbookClockFace({
    super.key,
    this.hour,
    this.minute,
    this.preferredDiameter = 220,
    this.activeMinuteHand,
    this.onPosition,
    this.dragKey,
    this.paintKey,
    this.numberKeyPrefix = 'workbook-clock-number',
    this.semanticLabel,
    this.semanticValue,
    this.semanticHint,
  });

  final int? hour;
  final int? minute;
  final double preferredDiameter;
  final bool? activeMinuteHand;
  final void Function(Offset, Size)? onPosition;
  final Key? dragKey;
  final Key? paintKey;
  final String numberKeyPrefix;
  final String? semanticLabel;
  final String? semanticValue;
  final String? semanticHint;

  static double minuteAngle(int minute) => minute * math.pi / 30 - math.pi / 2;
  static double hourAngle(int hour, int minute) =>
      ((hour % 12) + minute / 60) * math.pi / 6 - math.pi / 2;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = DefaultTextStyle.of(context).style.merge(
      Theme.of(context).textTheme.bodySmall!.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
    final scaler = MediaQuery.textScalerOf(context);
    final sizes = <Size>[];
    for (var number = 1; number <= 12; number++) {
      final painter = TextPainter(
        text: TextSpan(text: '$number', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      // Selection/glyph bounds can exceed the nominal paragraph advance
      // by a fraction of a logical pixel (e.g. trailing letter spacing).
      // Reserve measured overflow symmetrically plus a real one-pixel
      // margin, then give Text that exact width. Never shrink glyphs.
      var horizontalOverflow = 0.0;
      var verticalOverflow = 0.0;
      for (final box in painter.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: '$number'.length))) {
        horizontalOverflow = math.max(horizontalOverflow,
            math.max(-box.left, box.right - painter.width));
        verticalOverflow = math.max(verticalOverflow,
            math.max(-box.top, box.bottom - painter.height));
      }
      sizes.add(Size(
        (painter.width + 2 * horizontalOverflow + 2).ceilToDouble(),
        (painter.height + 2 * verticalOverflow + 2).ceilToDouble(),
      ));
      painter.dispose();
    }
    final maxExtent = sizes.fold<double>(
      0, (extent, size) => math.max(extent, math.max(size.width, size.height)),
    );

    List<Rect> numberRects(double diameter) {
      final center = Offset(diameter / 2, diameter / 2);
      final radius = diameter / 2 - 9 - maxExtent / 2;
      return [
        for (var number = 1; number <= 12; number++)
          Rect.fromCenter(
            center: center + Offset(math.cos(hourAngle(number, 0)),
                math.sin(hourAngle(number, 0))) * radius,
            width: sizes[number - 1].width,
            height: sizes[number - 1].height,
          ),
      ];
    }

    bool fits(List<Rect> rects, double diameter) {
      for (var i = 0; i < rects.length; i++) {
        if (rects[i].left < 0 || rects[i].top < 0 ||
            rects[i].right > diameter || rects[i].bottom > diameter) return false;
        for (var j = 0; j < i; j++) {
          if (rects[i].inflate(1).overlaps(rects[j])) return false;
        }
      }
      return true;
    }

    return LayoutBuilder(builder: (context, constraints) {
      // Preserve actual enlarged glyphs. Grow the dial only as far as
      // needed; a genuinely too narrow viewport may scroll rather than clip.
      var diameter = math.max(140.0, math.min(preferredDiameter, constraints.maxWidth));
      var rects = numberRects(diameter);
      while (!fits(rects, diameter)) {
        diameter += 4;
        rects = numberRects(diameter);
      }
      final size = Size.square(diameter);
      final stack = SizedBox(
        width: diameter,
        height: diameter,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                key: paintKey,
                painter: _WorkbookClockPainter(
                  hour: hour,
                  minute: minute,
                  activeMinuteHand: activeMinuteHand,
                  color: colors.onSurface,
                  accent: colors.primary,
                  paper: colors.surface,
                ),
              ),
            ),
            for (var number = 1; number <= 12; number++)
              Positioned(
                left: rects[number - 1].left,
                top: rects[number - 1].top,
                width: rects[number - 1].width,
                height: rects[number - 1].height,
                child: Text(
                  '$number',
                  key: ValueKey('$numberKeyPrefix-$number'),
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: style,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
          ],
        ),
      );
      final reading = hour != null && minute != null
          ? ClockReading(hour!, minute!) : null;
      final face = Semantics(
        label: semanticLabel ?? (reading == null
            ? 'Leeres Zifferblatt mit 12 Stundenzahlen und 60 Minutenstrichen'
            : reading.handDescription),
        value: semanticValue,
        hint: semanticHint,
        excludeSemantics: true,
        child: dragKey == null && onPosition == null ? stack : GestureDetector(
          key: dragKey,
          behavior: HitTestBehavior.opaque,
          onPanStart: onPosition == null ? null : (details) => onPosition!(details.localPosition, size),
          onPanUpdate: onPosition == null ? null : (details) => onPosition!(details.localPosition, size),
          onTapDown: onPosition == null ? null : (details) => onPosition!(details.localPosition, size),
          child: stack,
        ),
      );
      if (diameter > constraints.maxWidth) {
        return SingleChildScrollView(scrollDirection: Axis.horizontal, child: face);
      }
      return Center(child: face);
    });
  }
}

class _WorkbookClockPainter extends CustomPainter {
  const _WorkbookClockPainter({
    required this.hour,
    required this.minute,
    required this.activeMinuteHand,
    required this.color,
    required this.accent,
    required this.paper,
  });

  final int? hour;
  final int? minute;
  final bool? activeMinuteHand;
  final Color color;
  final Color accent;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 3;
    canvas.drawCircle(center, radius, Paint()..color = paper);
    canvas.drawCircle(center, radius, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8);
    for (var index = 0; index < 60; index++) {
      final angle = WorkbookClockFace.minuteAngle(index);
      final direction = Offset(math.cos(angle), math.sin(angle));
      final major = index % 5 == 0;
      canvas.drawLine(
        center + direction * (radius - (major ? 8 : 4)),
        center + direction * (radius - 1),
        Paint()
          ..color = color
          ..strokeWidth = (major ? 1.6 : 0.8),
      );
    }
    if (hour == null || minute == null) return;
    final shortAngle = WorkbookClockFace.hourAngle(hour!, minute!);
    final longAngle = WorkbookClockFace.minuteAngle(minute!);
    final shortEnd = center + Offset(math.cos(shortAngle), math.sin(shortAngle)) * radius * .49;
    final longEnd = center + Offset(math.cos(longAngle), math.sin(longAngle)) * radius * .78;
    final hourPaint = Paint()
      ..color = activeMinuteHand == false ? accent : color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    final minutePaint = Paint()
      ..color = activeMinuteHand == false ? color : accent
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, shortEnd, hourPaint);
    canvas.drawLine(center, longEnd, minutePaint);
    if (activeMinuteHand != null) {
      canvas.drawCircle(activeMinuteHand! ? longEnd : shortEnd, 7, Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    canvas.drawCircle(center, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _WorkbookClockPainter oldDelegate) =>
      hour != oldDelegate.hour || minute != oldDelegate.minute ||
      activeMinuteHand != oldDelegate.activeMinuteHand ||
      color != oldDelegate.color || accent != oldDelegate.accent || paper != oldDelegate.paper;
}
