import 'dart:math' as math;

import 'package:flutter/material.dart';

/// An original workbook-style number wall. Only visible values are rendered;
/// the hidden value is never used for sizing, text, or accessibility.
class WorkbookNumberWall extends StatelessWidget {
  const WorkbookNumberWall({
    super.key,
    required this.values,
    required this.hiddenIndex,
    this.highlighted = const <int>{},
    this.stoneKeyPrefix = 'workbook-wall-stone',
    this.onAccept,
    this.locked = false,
  }) : assert(hiddenIndex >= 0 && hiddenIndex < 6);

  final List<int> values;
  final int hiddenIndex;
  final Set<int> highlighted;
  final String stoneKeyPrefix;
  final ValueChanged<int>? onAccept;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.titleLarge!.copyWith(
      // A consistent 20 logical pixel workbook face, honoring the full
      // system text scaler on every stone (including at 200%).
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );
    final scaler = MediaQuery.textScalerOf(context);
    var minWidth = 56.0;
    var height = 50.0;
    for (var index = 0; index < 6; index++) {
      final painter = TextPainter(
        text: TextSpan(
          text: index == hiddenIndex ? '?' : '${values[index]}',
          style: style,
        ),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      // Four logical pixels of horizontal breathing room per side suffice
      // for centered digits. Keep the larger vertical padding/touch target.
      minWidth = math.max(minWidth, painter.width + 8);
      height = math.max(height, painter.height + 16);
      painter.dispose();
    }
    const gap = 4.0;
    return LayoutBuilder(builder: (context, constraints) {
      final width = math.max(
        minWidth,
        math.min(100.0, (constraints.maxWidth - 2 * gap) / 3),
      );
      Widget brick(int index) {
        final missing = index == hiddenIndex;
        final label = missing ? '?' : '${values[index]}';
        Widget box(bool candidate) => Container(
          key: ValueKey('$stoneKeyPrefix-$index'),
          width: width,
          height: height,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: missing || candidate
                ? colors.primaryContainer
                : colors.surface,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: missing || highlighted.contains(index) || candidate
                  ? colors.primary
                  : colors.outline,
              width: missing || highlighted.contains(index) || candidate ? 2 : 1,
            ),
          ),
          child: Text(label, style: style),
        );
        final child = missing && onAccept != null
            ? DragTarget<int>(
                key: const ValueKey('touch-drop-target'),
                onWillAcceptWithDetails: (_) => !locked,
                onAcceptWithDetails: (details) => onAccept!(details.data),
                builder: (context, candidates, rejected) =>
                    box(candidates.isNotEmpty),
              )
            : box(false);
        return Semantics(
          label: '${index == 5 ? "Oben" : index >= 3 ? "Mitte" : "Unten"}, '
              '${index == 0 || index == 3 ? "links, " : index == 2 || index == 4 ? "rechts, " : ""}'
              '${missing ? "fehlender Stein" : label}'
              '${highlighted.contains(index) ? ", passender Rechenstein" : ""}',
          excludeSemantics: true,
          child: child,
        );
      }
      Widget row(List<int> indexes) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < indexes.length; i++) ...[
            if (i > 0) const SizedBox(width: gap),
            brick(indexes[i]),
          ],
        ],
      );
      final wall = SizedBox(
        width: width * 3 + gap * 2,
        child: Column(
          children: [
            row([5]),
            const SizedBox(height: gap),
            row([3, 4]),
            const SizedBox(height: gap),
            row([0, 1, 2]),
          ],
        ),
      );
      return Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Semantics(
            container: true,
            label: onAccept == null
                ? 'Zahlenmauer mit einem fehlenden Stein'
                : 'Interaktive Zahlenmauer. Fehlender Stein.',
            child: wall,
          ),
        ),
      );
    });
  }
}
