import 'math_fact.dart';
import 'arithmetic_strategy.dart';

/// Public add/subtract calculation; no intermediate or final result stored.
class MentalChunksGiven{
  const MentalChunksGiven(this.start,this.operand,this.subtract);
  final int start,operand;
  final bool subtract;
  String get op=>subtract?'−':'+';
  List<int> get chunks{
    final result=<int>[];
    var remaining=operand,place=1;
    while(place*10<=remaining)place*=10;
    while(place>=1){
      final digit=remaining~/place;
      if(digit>0){final chunk=digit*place;result.add(chunk);remaining-=chunk;}
      place~/=10;
    }
    return result;
  }
  static MentalChunksGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=4||p[0]!='mental'||(p[1]!='+'&&p[1]!='-'))return null;
    final a=int.tryParse(p[2]),b=int.tryParse(p[3]);
    if(a==null||b==null||a<0||b<0||(p[1]=='-'&&b>a))return null;
    return MentalChunksGiven(a,b,p[1]=='-');
  }
  /// Direct large addition/subtraction without regrouping. Keep separate
  /// from mental: tasks because their independent probe checks a block,
  /// while a direct arithmetic probe checks a calculated intermediate.
  static MentalChunksGiven? fromDirectTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||!(p[0]=='plus'||p[0]=='minus'))return null;
    final a=int.tryParse(p[1]),b=int.tryParse(p[2]),subtract=p[0]=='minus';
    if(a==null||b==null||a<0||b<=0||(subtract&&b>a))return null;
    final fact=MathFact(a:a,b:b,operation:subtract?MathOperation.minus:MathOperation.plus);
    if(!ArithmeticStrategy.usesPlaceValueStrategy(fact))return null;
    final regroup=subtract?ArithmeticStrategy.subtractionBorrowPlaces(fact):ArithmeticStrategy.additionCarryPlaces(fact);
    return regroup.isEmpty?MentalChunksGiven(a,b,subtract):null;
  }
}
