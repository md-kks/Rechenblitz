/// Public given quantities, not a stored answer. Both existing size-fraction
/// families use four equal parts; the old task keys remain unchanged.
class MeasureFractionGiven {
  const MeasureFractionGiven(this.numerator,this.denominator,this.whole,this.unit);
  final int numerator,denominator,whole;
  final String unit;
  bool get isTime => unit=='min';
  String get wholeLabel=>isTime?'1 Stunde = $whole min':'1 Liter = $whole ml';
  String get openPart=>'$whole ÷ $denominator = ? $unit';
  String get openTotal=>'$numerator × ? = ? $unit';
  static MeasureFractionGiven? fromTaskKey(String key){
    if(key=='fraction:time'||key.endsWith(':fraction:time'))return const MeasureFractionGiven(3,4,60,'min');
    if(key=='fraction:volume'||key.endsWith(':fraction:volume'))return const MeasureFractionGiven(1,4,1000,'ml');
    return null;
  }
}
