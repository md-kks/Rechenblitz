import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'workbook_text_layout.dart';

class NumberAnswerPad extends StatefulWidget {
  const NumberAnswerPad({
    super.key,
    required this.maxValue,
    required this.onAnswer,
  });

  final int maxValue;
  final ValueChanged<int> onAnswer;

  @override
  State<NumberAnswerPad> createState() => _NumberAnswerPadState();
}

class _NumberAnswerPadState extends State<NumberAnswerPad> {
  String input = '';

  void _addDigit(int digit) {
    final next = '$input$digit';
    final parsed = int.tryParse(next);
    if (parsed == null || parsed > widget.maxValue) return;
    setState(() => input = next);
  }

  void _backspace() {
    if (input.isEmpty) return;
    setState(() => input = input.substring(0, input.length - 1));
  }

  void _submit() {
    final value = int.tryParse(input);
    if (value == null) return;
    widget.onAnswer(value);
    setState(() => input = '');
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final compact = screenHeight < 720;
    final maxPadWidth = compact ? 420.0 : 520.0;
    final digitStyle = Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: compact ? 23 : 26, fontWeight: FontWeight.w800);
    final smallDigitStyle = Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: compact ? 24 : 28, fontWeight: FontWeight.w800);
    final digitSize = workbookGlyphSize(context, '8', digitStyle);
    final smallDigitSize = workbookGlyphSize(context, '10', smallDigitStyle);
    final keyHeight = math.max(compact ? 44.0 : 58.0, digitSize.height + 8);
    final smallKeyHeight = math.max(compact ? 48.0 : 64.0, smallDigitSize.height + 8);
    final gap = compact ? 5.0 : 10.0;
    final inputHeight = compact ? 48.0 : 64.0;

    if (widget.maxValue <= 10) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxPadWidth),
          child: LayoutBuilder(builder: (context, constraints) {
            final columns = math.max(2, math.min(4, ((constraints.maxWidth + gap) / (smallDigitSize.width + gap + 4)).floor()));
            return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              mainAxisExtent: smallKeyHeight,
            ),
            itemCount: widget.maxValue + 1,
            itemBuilder: (_, i) => FilledButton.tonal(
              onPressed: () => widget.onAnswer(i),
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                textStyle: TextStyle(
                  fontSize: compact ? 24 : 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: WorkbookGlyphText('$i', style: smallDigitStyle),
            ),
          );}),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxPadWidth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: const ValueKey('number-pad-input'),
              width: double.infinity,
              constraints: BoxConstraints(minHeight: inputHeight),
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 14 : 18,
                vertical: compact ? 6 : 10,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
                color: Theme.of(context).colorScheme.surface,
              ),
              child: Text(
                input.isEmpty ? 'Antwort eingeben' : input,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontSize: compact ? 24 : null,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: input.isEmpty
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            SizedBox(height: compact ? 7 : 12),
            GridView.count(
              key: const ValueKey('number-pad-grid'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              mainAxisExtent: keyHeight,
              children: [
                for (final digit in [1, 2, 3, 4, 5, 6, 7, 8, 9])
                  FilledButton.tonal(
                    onPressed: () => _addDigit(digit),
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
                    child: WorkbookGlyphText('$digit', style: digitStyle),
                  ),
                FilledButton.tonal(
                  onPressed: _backspace,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.all(4)),
                  child: const _PadActionLabel(
                    icon: Icons.backspace_outlined,
                    label: 'Löschen',
                  ),
                ),
                FilledButton.tonal(
                  onPressed: () => _addDigit(0),
                  style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2)),
                  child: WorkbookGlyphText('0', style: digitStyle),
                ),
                FilledButton(
                  key: const ValueKey('number-pad-submit'),
                  onPressed: input.isEmpty ? null : _submit,
                  style: FilledButton.styleFrom(padding: const EdgeInsets.all(4)),
                  child: const _PadActionLabel(
                    icon: Icons.check_rounded,
                    label: 'OK',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PadActionLabel extends StatelessWidget {
  const _PadActionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final style = DefaultTextStyle.of(context).style;
      final size = workbookGlyphSize(context, label, style);
      if (size.width + 30 <= constraints.maxWidth &&
          size.height <= constraints.maxHeight) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon), const SizedBox(width: 6),
            WorkbookGlyphText(label, style: style),
          ],
        );
      }
      if (size.width <= constraints.maxWidth && size.height <= constraints.maxHeight) {
        return WorkbookGlyphText(label, style: style);
      }
      // A standard action icon with its full accessible name, rather than
      // scaling a long action label down into an unreadable keypad cell.
      return Tooltip(message: label, child: Icon(icon, semanticLabel: label));
    },
  );
}
