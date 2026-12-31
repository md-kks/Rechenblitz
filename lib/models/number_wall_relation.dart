/// The adjacent, known stones needed to determine one hidden stone.
/// The answer itself is never part of [equation].
class NumberWallRelation {
  const NumberWallRelation(this.values, this.hidden);

  final List<int> values;
  final int hidden;

  static NumberWallRelation? fromTaskKey(String taskKey) {
    final parts = taskKey.split(':');
    final start = parts.indexOf('wall');
    if (start < 0 || parts.length <= start + 2) return null;
    final values = parts[start + 1].split('-').map(int.tryParse).toList();
    final hidden = int.tryParse(parts[start + 2]);
    if (values.length != 6 ||
        values.any((value) => value == null) ||
        hidden == null ||
        hidden < 0 ||
        hidden > 5) {
      return null;
    }
    return NumberWallRelation(values.cast<int>(), hidden);
  }

  bool get adds => hidden >= 3;

  (int, int) get operands => switch (hidden) {
    0 => (3, 1),
    1 => (3, 0),
    2 => (4, 1),
    3 => (0, 1),
    4 => (1, 2),
    _ => (3, 4),
  };

  String get equation {
    final (first, second) = operands;
    return '${values[first]} ${adds ? '+' : '−'} ${values[second]} = ?';
  }

  String feedback(int actual) {
    final (first, second) = operands;
    final a = values[first];
    final b = values[second];
    if (actual == (adds ? (a - b).abs() : a + b)) {
      return adds
          ? 'Prüfe die Rechenrichtung: Nach oben werden zwei Nachbarsteine addiert, nicht voneinander abgezogen.'
          : 'Prüfe die Rechenrichtung: Du suchst einen Teil unter dem Summenstein. Rechne rückwärts mit Minus.';
    }
    if (actual == a || actual == b) {
      return 'Diese Zahl steht bereits in einem passenden Stein. Nutze beide bekannten Nachbarsteine für den fehlenden Stein.';
    }
    return adds
        ? 'Prüfe, welche zwei Steine direkt unter dem freien Stein liegen. Addiere genau diese beiden.'
        : 'Prüfe, welcher Summenstein und welcher bekannte Teil zusammengehören. Ergänze den fehlenden Teil.';
  }
}
