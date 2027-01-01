import 'math_fact.dart';
import 'arithmetic_strategy.dart';

/// Public operands of existing direct, large additive regrouping tasks.
/// The result is not part of the presentation model.
class DirectRegroupGiven {
  const DirectRegroupGiven(this.a,this.b,this.addition);
  final int a,b;
  final bool addition;
  String get op=>addition?'+':'-';
  MathFact get fact=>MathFact(a:a,b:b,operation:addition?MathOperation.plus:MathOperation.minus);
  static DirectRegroupGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||!(p[0]=='plus'||p[0]=='minus'))return null;
    final a=int.tryParse(p[1]),b=int.tryParse(p[2]),addition=p[0]=='plus';
    if(a==null||b==null||a<0||b<=0||(!addition&&a<b))return null;
    final given=DirectRegroupGiven(a,b,addition);
    if(!ArithmeticStrategy.usesPlaceValueStrategy(given.fact))return null;
    final regroup=addition?ArithmeticStrategy.additionCarryPlaces(given.fact):ArithmeticStrategy.subtractionBorrowPlaces(given.fact);
    return regroup.isEmpty?null:given;
  }
}
