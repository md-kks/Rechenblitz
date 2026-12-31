/// A fraction of a whole-number quantity, as used in the existing exercises.
/// No answer is stored here; the relation identifies the public task givens.
class FractionQuantity {
  const FractionQuantity(this.numerator, this.denominator, this.whole);

  final int numerator;
  final int denominator;
  final int whole;

  static FractionQuantity? fromTaskKey(String taskKey) {
    final parts = taskKey.split(':');
    final start = parts.indexOf('fraction');
    if (start < 0 || parts.length <= start + 2) return null;
    final family = parts[start + 1];
    final numerator = family == 'parts' && parts.length > start + 4
        ? int.tryParse(parts[start + 2])
        : family == 'half' || family == 'quarter' ? 1 : null;
    final denominator = family == 'parts' && parts.length > start + 4
        ? int.tryParse(parts[start + 3])
        : family == 'half' ? 2 : family == 'quarter' ? 4 : null;
    final whole = int.tryParse(parts.last);
    if (numerator == null || denominator == null || whole == null ||
        numerator < 1 || denominator < 2 || numerator > denominator ||
        whole <= 0 || whole % denominator != 0) {
      return null;
    }
    return FractionQuantity(numerator, denominator, whole);
  }
}
