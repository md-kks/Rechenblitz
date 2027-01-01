import 'ten_bridge_given.dart';
import 'training.dart';

/// Public operands of remaining direct arithmetic up to 100. Actual
/// ten-bridge families remain in their separately audited model.
class DirectHundredGiven {
  const DirectHundredGiven(this.a,this.b,this.subtract);
  final int a,b;
  final bool subtract;
  String get op=>subtract?'−':'+';
  int get result=>subtract?a-b:a+b;
  int get tens=>b~/10*10;
  int get ones=>b%10;
  static bool supportsMode(TrainingMode mode)=>TenBridgeGiven.supportsMode(mode);
  static DirectHundredGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||!(p[0]=='plus'||p[0]=='minus')||TenBridgeGiven.fromTaskKey(key)!=null)return null;
    final a=int.tryParse(p[1]),b=int.tryParse(p[2]),subtract=p[0]=='minus';
    if(a==null||b==null||a<0||b<0||a>100||b>100||(subtract&&a<b)||(!subtract&&a+b>100))return null;
    return DirectHundredGiven(a,b,subtract);
  }
  String answerHint(int actual){
    if(tens>0&&ones>0&&actual==(subtract?a-tens:a+tens))return 'Du hast $actual gewählt. Das passt nur zu den Zehnern der zweiten Zahl. Prüfe auch ihre Einer.';
    if(tens>0&&ones>0&&actual==(subtract?a-ones:a+ones))return 'Du hast $actual gewählt. Das passt nur zu den Einern der zweiten Zahl. Prüfe auch ihre Zehner.';
    if(actual==(subtract?a+b:a-b))return 'Du hast $actual gewählt. Prüfe die Rechenrichtung: Bei ${subtract?'Minus gehst du zurück':'Plus gehst du weiter'}.';
    if(actual==a)return 'Du hast die Startzahl $a gewählt. Rechne auch die zweite Zahl ein.';
    return 'Du hast $actual gewählt. Prüfe Zehner und Einer getrennt und setze deine Rechnung wieder zusammen.';
  }
}
