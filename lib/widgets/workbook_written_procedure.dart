import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'workbook_text_layout.dart';

/// Given operands and open written-work cells. There is deliberately no
/// expected-answer parameter. Only the error-inspection task has a given
/// (possibly incorrect) result, which is itself part of the exercise.
class WorkbookWrittenProcedure extends StatelessWidget {
  const WorkbookWrittenProcedure({
    super.key,
    required this.operation,
    required this.a,
    required this.b,
    this.givenResult,
  });

  final String operation;
  final int a, b;
  final int? givenResult;

  @override
  Widget build(BuildContext context) {
    final divide = operation.startsWith('divide');
    final multiply = operation == 'x';
    final symbol = switch (operation) {'-' => '−', 'x' => '×', _ => '+'};
    final colors = Theme.of(context).colorScheme;
    const digitStyle = TextStyle(fontSize: 20, fontWeight: FontWeight.w800);
    final glyph = workbookGlyphSize(context, '8', digitStyle);
    final size = math.max(35.0, math.max(glyph.width, glyph.height) + 8);
    final digits = math.max(a.toString().length, b.toString().length);
    final columns = givenResult != null
        ? math.max(digits, givenResult.toString().length)
        : multiply ? a.toString().length + b.toString().length
        : operation == '+' ? digits + 1 : digits;
    Widget row(String value, String sign, String key, {bool blank = false}) {
      final padded = value.padLeft(columns);
      return Row(
        key: ValueKey(key), mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: size, height: size,
            child: Center(child: WorkbookGlyphText(sign, style: digitStyle))),
          for (var i = 0; i < columns; i++)
            Container(
              width: size, height: size,
              decoration: BoxDecoration(border: Border.all(color: colors.outlineVariant)),
              alignment: Alignment.center,
              child: blank ? null : WorkbookGlyphText(padded[i], style: digitStyle),
            ),
        ],
      );
    }
    final divisionTitle = 'Schriftlich teilen';
    return Column(
      key: const ValueKey('help-written-workbook'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(givenResult != null ? 'Vorgegebene Rechnung prüfen'
            : divide ? divisionTitle : multiply ? 'Schriftlich multiplizieren'
            : 'Schriftlich untereinander',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        const SizedBox(height: 8),
        if (divide) ...[
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final item in ['$a', ':', '$b', '=', '?'])
                Text(item, style: digitStyle),
              if (operation == 'divide-rest') const Text('Rest ?'),
            ]),
          const SizedBox(height: 8),
          const Text('Teilen, multiplizieren, abziehen, nächste Ziffer herunterholen. Notiere jede eigene Quotientenziffer.'),
          const SizedBox(height: 8),
          const Text('Probe: Quotient × Divisor + Rest = Dividend'),
        ] else ...[
          Text(givenResult != null
              ? 'Prüfe die vorgegebene Ergebniszeile Stelle für Stelle.'
              : multiply
                  ? 'Beginne rechts. Notiere Überträge und richte Teilprodukte stellenrichtig aus.'
                  : 'Einer unter Einer, Zehner unter Zehner. Beginne rechts und prüfe Überträge.'),
          const SizedBox(height: 10),
          SingleChildScrollView(scrollDirection: Axis.horizontal,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              row('$a', ' ', 'written-given-a'),
              row('$b', symbol, 'written-given-b'),
              const SizedBox(height: 3),
              if (multiply && b >= 10) ...[
                row('', ' ', 'written-partial-ones', blank: true),
                row('', ' ', 'written-partial-tens', blank: true),
                const SizedBox(height: 3),
              ],
              row(givenResult?.toString() ?? '', ' ', 'written-open-result',
                  blank: givenResult == null),
            ])),
          if (givenResult == null)
            const Text('Ergebnis selbst eintragen.', key: ValueKey('written-result-prompt')),
        ],
      ],
    );
  }
}
