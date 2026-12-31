import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Reserve actual scaled glyph bounds, not only the font's nominal advance.
/// Strictly for compact, single-line symbols/digits with room in their parent.
Size workbookGlyphSize(BuildContext context, String value, TextStyle style) {
  final resolved = DefaultTextStyle.of(context).style.merge(style);
  final painter = TextPainter(
    text: TextSpan(text: value, style: resolved),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  var horizontal = 0.0;
  var vertical = 0.0;
  for (final box in painter.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: value.length))) {
    horizontal = math.max(horizontal, math.max(-box.left, box.right - painter.width));
    vertical = math.max(vertical, math.max(-box.top, box.bottom - painter.height));
  }
  final size = Size(
    (painter.width + horizontal * 2 + 2).ceilToDouble(),
    (painter.height + vertical * 2 + 2).ceilToDouble(),
  );
  painter.dispose();
  return size;
}

class WorkbookGlyphText extends StatelessWidget {
  const WorkbookGlyphText(this.value, {super.key, required this.style});
  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final resolved = DefaultTextStyle.of(context).style.merge(style);
    final size = workbookGlyphSize(context, value, resolved);
    return SizedBox(
      width: size.width,
      height: size.height,
      child: Text(value, style: resolved, textAlign: TextAlign.center, softWrap: false),
    );
  }
}

/// Selectable workbook option with no fixed chip height. Native button
/// semantics plus selected state, full-size natural multiline wrapping.
class WorkbookChoiceTile extends StatelessWidget {
  const WorkbookChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          backgroundColor: selected ? colors.primaryContainer : colors.surface,
          foregroundColor: selected ? colors.onPrimaryContainer : colors.onSurface,
          side: BorderSide(color: selected ? colors.primary : colors.outline,
              width: selected ? 2 : 1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
        child: Row(
          children: [
            ExcludeSemantics(child: Icon(
              selected ? Icons.check_circle_outline_rounded : Icons.radio_button_unchecked,
              size: 19,
            )),
            const SizedBox(width: 8),
            Expanded(child: Text(label, textAlign: TextAlign.start)),
          ],
        ),
      ),
    );
  }
}

/// Preserve multiline title text at the selected system scale even when
/// a countdown and/or help button occupy the horizontal app-bar space.
double workbookToolbarHeight(BuildContext context, String title,
    {double reservedActions = 0}) {
  final theme = Theme.of(context);
  final style = theme.textTheme.titleLarge!.merge(theme.appBarTheme.titleTextStyle);
  final width = math.max(80.0, MediaQuery.sizeOf(context).width - 72 - reservedActions);
  final painter = TextPainter(
    text: TextSpan(text: title, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout(maxWidth: width);
  final height = math.max(kToolbarHeight, painter.height + 16);
  painter.dispose();
  return height;
}
