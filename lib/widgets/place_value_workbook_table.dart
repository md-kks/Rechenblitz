import 'package:flutter/material.dart';

class PlaceValueWorkbookColumn {
  const PlaceValueWorkbookColumn({
    required this.place,
    required this.content,
    this.interactionKey,
    this.onTap,
    this.selected = false,
  });

  final int place;
  final Widget content;
  final Key? interactionKey;
  final VoidCallback? onTap;
  final bool selected;
}

/// A single, ordered place-value table. Columns never wrap into a second row:
/// a small screen scrolls the complete table instead. Callers provide only the
/// actual visible digits or controls, never a hidden answer for styling.
class PlaceValueWorkbookTable extends StatelessWidget {
  const PlaceValueWorkbookTable({
    super.key,
    required this.columns,
    this.columnWidth = 72,
    this.minColumnWidth = 48,
  });

  final List<PlaceValueWorkbookColumn> columns;
  final double columnWidth;
  final double minColumnWidth;

  static String abbreviation(int place) => switch (place) {
    1000000 => 'M',
    100000 => 'HT',
    10000 => 'ZT',
    1000 => 'T',
    100 => 'H',
    10 => 'Z',
    _ => 'E',
  };

  static String fullName(int place) => switch (place) {
    1000000 => 'Millionen',
    100000 => 'Hunderttausender',
    10000 => 'Zehntausender',
    1000 => 'Tausender',
    100 => 'Hunderter',
    10 => 'Zehner',
    _ => 'Einer',
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (columns.isEmpty) return const SizedBox.shrink();
      final scaledMin = MediaQuery.textScalerOf(context).scale(32);
      final minimum = scaledMin > minColumnWidth ? scaledMin : minColumnWidth;
      final preferred = columnWidth > minimum ? columnWidth : minimum;
      final availablePerColumn = constraints.maxWidth.isFinite
          ? constraints.maxWidth / columns.length
          : preferred;
      final effectiveWidth =
          availablePerColumn.clamp(minimum, preferred).toDouble();
      final width = effectiveWidth * columns.length;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : width,
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var index = 0; index < columns.length; index++)
                  _buildColumn(context, columns[index], index, effectiveWidth),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _buildColumn(
    BuildContext context,
    PlaceValueWorkbookColumn column,
    int index,
    double effectiveWidth,
  ) {
    final colors = Theme.of(context).colorScheme;
    final ordinary = BorderSide(color: colors.outline);
    // Thousands and millions retain their normal three-place group boundary.
    final groupBoundary =
        column.place == 1000 || column.place == 1000000;
    final separator = groupBoundary && index < columns.length - 1
        ? BorderSide(color: colors.onSurface, width: 2)
        : ordinary;
    final boxed = Container(
      key: ValueKey('workbook-place-column-${column.place}'),
      width: effectiveWidth,
      foregroundDecoration: column.selected
          ? BoxDecoration(border: Border.all(color: colors.primary, width: 3))
          : null,
      decoration: BoxDecoration(
        border: Border(
          top: ordinary,
          bottom: ordinary,
          left: index == 0 ? ordinary : BorderSide.none,
          right: separator,
        ),
        color: column.selected ? colors.primaryContainer : colors.surface,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 36),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: column.selected
                  ? colors.primaryContainer
                  : colors.surfaceContainerHighest,
              border: Border(bottom: ordinary),
            ),
            child: Tooltip(
              message: fullName(column.place),
              child: Text(
                abbreviation(column.place),
                key: ValueKey('workbook-place-heading-${column.place}'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: column.selected
                      ? colors.onPrimaryContainer
                      : colors.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: column.content,
          ),
        ],
      ),
    );
    if (column.interactionKey == null && column.onTap == null) return boxed;
    return Semantics(
      selected: column.selected,
      button: true,
      enabled: column.onTap != null,
      child: InkWell(
        key: column.interactionKey,
        onTap: column.onTap,
        child: boxed,
      ),
    );
  }
}
