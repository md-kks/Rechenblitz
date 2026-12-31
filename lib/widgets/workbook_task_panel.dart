import 'package:flutter/material.dart';

/// Quiet, textbook-like sheet for a single task. The mathematical content and
/// its controls keep their own semantics; the paper/grid is only decoration.
class WorkbookTaskPanel extends StatelessWidget {
  const WorkbookTaskPanel({
    super.key,
    required this.children,
    this.squared = false,
  });

  final List<Widget> children;
  final bool squared;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < 400 || size.height < 720;
    final highContrast = colors.onSurface == Colors.black;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: colors.outline),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Material(
          key: const ValueKey('workbook-task-paper'),
          color: colors.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: CustomPaint(
            painter: squared && !highContrast
                ? _WorkbookGridPainter(colors.primary.withValues(alpha: .065))
                : null,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 0 : 12,
                vertical: compact ? 0 : 12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkbookGridPainter extends CustomPainter {
  const _WorkbookGridPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = .7;
    const spacing = 20.0;
    for (double x = spacing; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = spacing; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WorkbookGridPainter oldDelegate) =>
      color != oldDelegate.color;
}
