import 'math_fact.dart';
import 'arithmetic_strategy.dart';

/// Existing direct place-value multiplication/division exercise.
/// No expected total is stored in this presentation model.
class MultiplicativePartsGiven{
  const MultiplicativePartsGiven(this.source,this.factor,this.divide,this.chunks);
  final int source,factor;
  final bool divide;
  final List<int> chunks;
  String get op=>divide?'÷':'×';
  bool get placeShift=>chunks.length==1;
  int get base{
    var n=chunks.first;
    while(n>=10&&n%10==0&&(!divide||(n~/10)%factor==0))n~/=10;
    return n;
  }
  static MultiplicativePartsGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||!(p[0]=='multiply'||p[0]=='divide'))return null;
    final a=int.tryParse(p[1]),b=int.tryParse(p[2]),divide=p[0]=='divide';
    if(a==null||b==null||a<=0||b<=0||(divide&&a%b!=0))return null;
    final fact=MathFact(a:a,b:b,operation:divide?MathOperation.divide:MathOperation.multiply);
    if(!ArithmeticStrategy.usesPlaceValueStrategy(fact))return null;
    final chunks=divide?ArithmeticStrategy.divisionDividendChunks(fact):ArithmeticStrategy.multiplicationOperandChunks(fact);
    if(chunks.isEmpty)return null;
    final parts=ArithmeticStrategy.multiplicationParts(fact);
    return MultiplicativePartsGiven(divide?a:parts.$1,divide?b:parts.$2,divide,chunks);
  }
}
