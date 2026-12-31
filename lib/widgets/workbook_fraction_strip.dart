import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Equal contiguous pieces of one bar. Every individual piece is 1/n;
/// only the child's chosen pieces are marked.
class WorkbookFractionStrip extends StatelessWidget {
  const WorkbookFractionStrip({
    super.key,
    required this.denominator,
    this.selected = const <int>{},
    this.onSelect,
    this.locked = false,
    this.keyPrefix = 'workbook-fraction-piece',
  }) : assert(denominator > 1);

  final int denominator;
  final Set<int> selected;
  final ValueChanged<int>? onSelect;
  final bool locked;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final interactive = onSelect != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(builder: (context, constraints) {
          final width = math.max(
            constraints.maxWidth,
            denominator * (interactive ? 48.0 : 32.0),
          );
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: width,
              child: Row(
                children: [
                  for (var index = 0; index < denominator; index++)
                    Expanded(
                      child: Semantics(
                        button: interactive,
                        enabled: interactive ? !locked : null,
                        selected: interactive ? selected.contains(index) : null,
                        label: 'Abschnitt ${index + 1} von $denominator, Bruchteil 1/$denominator',
                        onTap: interactive && !locked ? () => onSelect!(index) : null,
                        excludeSemantics: true,
                        child: Material(
                          color: selected.contains(index)
                              ? colors.primaryContainer : colors.surface,
                          child: InkWell(
                            key: ValueKey('$keyPrefix-$index'),
                            onTap: interactive && !locked ? () => onSelect!(index) : null,
                            child: Container(
                              key: ValueKey('$keyPrefix-cell-$index'),
                              height: 58,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: colors.outline),
                                  bottom: BorderSide(color: colors.outline),
                                  left: BorderSide(color: colors.outline),
                                  right: index == denominator - 1
                                      ? BorderSide(color: colors.outline)
                                      : BorderSide.none,
                                ),
                              ),
                              child: selected.contains(index)
                                  ? Icon(Icons.check_rounded, color: colors.onPrimaryContainer)
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 6),
        Text(
          'Jeder Abschnitt: 1/$denominator des Balkens',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}
