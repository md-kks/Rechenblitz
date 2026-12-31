import 'package:flutter/material.dart';

/// Shared workbook typography. Preserve short symbolic problem typography;
/// read longer prose as prose, with natural wrapping and system text scaling.
class WorkbookTaskPrompt extends StatelessWidget {
  const WorkbookTaskPrompt({
    super.key,
    required this.prompt,
    required this.shortStyle,
  });

  final String prompt;
  final TextStyle shortStyle;

  static bool isProse(String prompt) =>
      prompt.length >= 55 &&
      RegExp(r'[A-Za-zÄÖÜäöüß]').allMatches(prompt).length >= 24;

  @override
  Widget build(BuildContext context) {
    final prose = isProse(prompt);
    final compact = MediaQuery.sizeOf(context).height < 720 ||
        MediaQuery.sizeOf(context).width < 400;
    return Text(
      prompt,
      textAlign: prose ? TextAlign.start : TextAlign.center,
      style: prose
          ? const TextStyle(fontWeight: FontWeight.w500, height: 1.35)
              .copyWith(fontSize: compact ? 22 : 24)
          : shortStyle,
    );
  }
}
