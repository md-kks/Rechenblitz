/// Public conversion givens. No expected answer is stored here, and keypad
/// ranges are fixed for the public task families.
class UnitConversionGiven {
  const UnitConversionGiven(this.source,this.units,this.stepFactors,this.publicMax,{this.dimension='Länge'});
  final int source;
  final List<String> units;
  final List<int> stepFactors;
  final int publicMax;
  final String dimension;
  bool get dividing=>units.first=='cm'&&units.last=='m';
  int get factor=>stepFactors.fold(1,(a,b)=>a*b);
  String get operation=>dividing?'÷':'×';
  String get from=>units.first;
  String get to=>units.last;

  static UnitConversionGiven? fromTaskKey(String key){
    final length=LengthConversionGiven.fromTaskKey(key);
    if(length!=null)return length;
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final parts=key.split(':');
    if(parts.length!=3)return null;
    final value=int.tryParse(parts.last);
    if(value==null||value<0)return null;
    return switch(parts.take(2).join(':')){
      'mass:kg'=>UnitConversionGiven(value,const ['kg','g'],const [1000],100000,dimension:'Masse'),
      'mass:t-kg'=>UnitConversionGiven(value,const ['t','kg'],const [1000],100000,dimension:'Masse'),
      'volume:l'=>UnitConversionGiven(value,const ['l','ml'],const [1000],100000,dimension:'Fassungsvermögen'),
      _=>null,
    };
  }
}

/// Compatibility type for the existing seven length families.
class LengthConversionGiven extends UnitConversionGiven {
  const LengthConversionGiven(super.source,super.units,super.stepFactors,super.publicMax);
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
