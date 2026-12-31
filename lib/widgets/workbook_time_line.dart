import 'dart:math' as math;

import 'package:flutter/material.dart';

String workbookClockLabel(int minutes) {
  final time = minutes % (24 * 60);
  return '${(time ~/ 60).toString().padLeft(2, '0')}:${(time % 60).toString().padLeft(2, '0')}';
}

/// Chronological axis in real minute coordinates. The goal is a given time,
/// not a progress meter normalized to its hidden duration. The only counted
/// path is the child's own elapsed minutes.
class WorkbookTimeLine extends StatelessWidget {
  const WorkbookTimeLine({
    super.key,
    required this.start,
    required this.end,
    this.current,
  });

  final int start;
  final int end;
  final int? current;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final origin = (start ~/ 60) * 60;
    // At least four real hours. Extend only to accommodate a supplied
    // endpoint or the child's overshoot; never normalize to the solution.
    final farthest = math.max(end, current ?? start);
    final span = math.max(240, ((farthest - origin + 59) ~/ 60) * 60);
    final style = DefaultTextStyle.of(context).style.merge(Theme.of(context).textTheme.bodySmall).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: '00:00', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    var overhang = 0.0;
    for (final box in painter.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 5))) {
      overhang = math.max(overhang, math.max(-box.left, box.right - painter.width));
    }
    final labelWidth = (painter.width + 2 * overhang + 2).ceilToDouble();
    final labelHeight = painter.height + 5;
    painter.dispose();
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final inset = math.min(width * .32, labelWidth / 2 + 5);
      final track = math.max(1.0, width - inset * 2);
      double x(int value) => inset + (value-origin)*track/span;
      final labels = <int>[origin];
      for (var value = origin+60; value < origin+span; value += 60) {
        if (x(value)-x(labels.last) >= labelWidth+8 &&
            x(origin+span)-x(value) >= labelWidth+8) labels.add(value);
      }
      labels.add(origin+span);
      final stagger = track < labelWidth+8;
      return Semantics(
        label: 'Zeitlinie mit Beginn ${workbookClockLabel(start)}, Ende ${workbookClockLabel(end)}'
            '${current == null ? "" : ", eigene Position ${workbookClockLabel(current!)}"}',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 66,
              child: CustomPaint(
                key: const ValueKey('workbook-time-line-axis'),
                painter: _TimeLinePainter(
                  origin: origin, span: span, start: start, end: end,
                  current: current, inset: inset, ink: colors.onSurface,
                  accent: colors.primary, grid: colors.outlineVariant,
                ),
              ),
            ),
            SizedBox(
              height: labelHeight*(stagger ? 2 : 1),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final value in labels)
                    Positioned(
                      key: ValueKey('workbook-time-line-label-$value'),
                      left: (x(value)-labelWidth/2).clamp(0.0, math.max(0.0,width-labelWidth)).toDouble(),
                      top: stagger && value == origin+span ? labelHeight : 0,
                      width: labelWidth,
                      child: Text(workbookClockLabel(value), style: style,
                          textAlign: TextAlign.center, softWrap: false),
                    ),
                ],
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12, runSpacing: 4,
              children: [
                _TimeLineLegend(
                  icon: Icons.radio_button_unchecked, color: colors.onSurface,
                  label: 'Beginn: ${workbookClockLabel(start)}',
                ),
                _TimeLineLegend(
                  icon: Icons.flag_outlined, color: colors.onSurface,
                  label: 'Ende: ${workbookClockLabel(end)}',
                ),
                if (current != null)
                  _TimeLineLegend(
                    icon: Icons.circle, color: colors.primary,
                    label: 'Jetzt: ${workbookClockLabel(current!)}',
                  ),
              ],
            ),
          ],
        ),
      );
    });
  }
}

class _TimeLineLegend extends StatelessWidget {
  const _TimeLineLegend({
    required this.icon, required this.color, required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(child: Icon(icon, size: 18, color: color)),
      const SizedBox(width: 4),
      Flexible(child: Text(label)),
    ],
  );
}

class _TimeLinePainter extends CustomPainter {
  const _TimeLinePainter({
    required this.origin, required this.span, required this.start,
    required this.end, required this.current, required this.inset,
    required this.ink, required this.accent, required this.grid,
  });
  final int origin, span, start, end;
  final int? current;
  final double inset;
  final Color ink, accent, grid;
  @override
  void paint(Canvas canvas, Size size) {
    final track = math.max(1.0,size.width-2*inset);
    double x(int value) => inset+(value-origin)*track/span;
    const y = 42.0;
    final line = Paint()..color = ink..strokeWidth = 2;
    canvas.drawLine(Offset(x(origin),y),Offset(x(origin+span),y),line);
    for (var value = origin; value <= origin+span; value += 15) {
      final hour = value % 60 == 0;
      canvas.drawLine(Offset(x(value),y-(hour?9:4)),
          Offset(x(value),y+9),Paint()
            ..color = (hour ? ink : grid)..strokeWidth = hour?1.5:1);
    }
    // Known endpoints and current work occupy separate tracks, including
    // exact coincidence, without a change of success colour.
    canvas.drawLine(Offset(x(start),y-23),Offset(x(start),y),line);
    canvas.drawCircle(Offset(x(start),y-23),4,Paint()
      ..color = ink..style = PaintingStyle.stroke..strokeWidth = 1.5);
    canvas.drawLine(Offset(x(end),y-30),Offset(x(end),y),line);
    final flag = Path()
      ..moveTo(x(end),y-30)..lineTo(x(end)+8,y-26)
      ..lineTo(x(end),y-22)..close();
    canvas.drawPath(flag,Paint()..color=ink);
    if (current != null) {
      final own = Paint()..color=accent..strokeWidth=3..strokeCap=StrokeCap.round;
      canvas.drawLine(Offset(x(start),y+16),Offset(x(current!),y+16),own);
      canvas.drawCircle(Offset(x(current!),y+16),4,Paint()..color=accent);
    }
  }
  @override
  bool shouldRepaint(covariant _TimeLinePainter oldDelegate) =>
      origin != oldDelegate.origin || span != oldDelegate.span ||
      start != oldDelegate.start || end != oldDelegate.end ||
      current != oldDelegate.current || inset != oldDelegate.inset ||
      ink != oldDelegate.ink || accent != oldDelegate.accent || grid != oldDelegate.grid;
}
