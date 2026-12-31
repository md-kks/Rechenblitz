/// The actual hands, separate from the randomized answer-choice index.
class ClockReading {
  const ClockReading(this.hour, this.minute);

  final int hour;
  final int minute;

  static ClockReading? fromTaskKey(String taskKey) {
    final parts = taskKey.split(':');
    final start = parts.indexOf('clock');
    if (start < 0 || parts.length <= start + 2) return null;
    return _validated(int.tryParse(parts[start + 1]), int.tryParse(parts[start + 2]));
  }

  static ClockReading? fromLabel(String label) {
    final match = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*Uhr\s*$').firstMatch(label);
    if (match == null) return null;
    return _validated(int.tryParse(match.group(1)!), int.tryParse(match.group(2)!));
  }

  static ClockReading? _validated(int? hour, int? minute) =>
      hour != null && minute != null &&
          hour >= 1 && hour <= 12 && minute >= 0 && minute < 60
      ? ClockReading(hour, minute)
      : null;

  int get nextHour => hour == 12 ? 1 : hour + 1;

  String get label => '$hour:${minute.toString().padLeft(2, '0')} Uhr';

  /// Equivalent raw dial information for a screen reader, not the solved
  /// digital time. Each hand is described using its position on the dial.
  String get handDescription {
    final short = minute == 0
        ? 'Kurzer Zeiger zeigt auf die $hour.'
        : 'Kurzer Zeiger steht zwischen $hour und $nextHour.';
    final number = minute ~/ 5 == 0 ? 12 : minute ~/ 5;
    final rest = minute % 5;
    final long = rest == 0
        ? 'Langer Zeiger zeigt auf die $number.'
        : 'Langer Zeiger steht $rest kleine Striche hinter der $number.';
    return '$short $long';
  }

  String feedback(ClockReading observed) {
    if (observed.hour == hour && observed.minute != minute) {
      return 'Der kurze Zeiger stimmt. Prüfe nur den langen Zeiger: Zähle die Minutenstriche ab der 12.';
    }
    if (observed.minute == minute && observed.hour != hour) {
      if (minute > 0 && observed.hour == nextHour) {
        return 'Die Minuten stimmen. Der kurze Zeiger steht schon zwischen zwei Zahlen. Lies die begonnene Stunde, nicht die nächste.';
      }
      return 'Die Minuten stimmen. Schau nur noch auf den kurzen Zeiger und prüfe die Stunde.';
    }
    return 'Lies die Zeiger getrennt: zuerst die Minuten am langen Zeiger, danach die begonnene Stunde am kurzen Zeiger.';
  }
}
