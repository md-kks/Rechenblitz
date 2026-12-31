/// The existing seven length-conversion key forms carry all public givens.
/// No expected answer is stored here. The keypad range is fixed per family,
/// not computed from the current solution.
class LengthConversionGiven {
  const LengthConversionGiven(this.source,this.units,this.stepFactors,this.publicMax);
  final int source;
  final List<String> units;
  final List<int> stepFactors;
  final int publicMax;
  bool get dividing=>units.first=='cm'&&units.last=='m';
  int get factor=>stepFactors.fold(1,(a,b)=>a*b);
  String get operation=>dividing?'÷':'×';
  String get from=>units.first;
  String get to=>units.last;
  static LengthConversionGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final parts=key.split(':');
    if(parts.length<3)return null;
    final value=int.tryParse(parts.last);
    if(value==null||value<0)return null;
    final family=parts.take(parts.length-1).join(':');
    return switch(family){
      'measure:convert:dm-cm'=>LengthConversionGiven(value,const ['dm','cm'],const [10],1000),
      'measure:convert:m-cm'||'length:m'=>LengthConversionGiven(value,const ['m','dm','cm'],const [10,10],10000),
      'measure:convert:cm-mm'||'length:cm-mm'=>LengthConversionGiven(value,const ['cm','mm'],const [10],1000),
      'measure:convert:cm-m'=>LengthConversionGiven(value,const ['cm','dm','m'],const [10,10],100),
      'length:km'=>LengthConversionGiven(value,const ['km','m'],const [1000],100000),
      _=>null,
    };
  }
}
