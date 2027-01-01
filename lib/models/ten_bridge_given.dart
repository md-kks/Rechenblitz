import 'math_fact.dart';
import 'training.dart';

/// Public operands of existing direct ten-bridge tasks through 100.
/// The learner's final result is never stored in the display model.
class TenBridgeGiven {
  const TenBridgeGiven(this.a,this.b,this.subtract);
  final int a,b;
  final bool subtract;
  String get op=>subtract?'−':'+';
  int get bridge=>subtract?(a~/10)*10:((a~/10)+1)*10;
  bool get upperRange=>subtract?a>20:result>20;
  int get localMin=>bridge-10;
  int get localMax=>bridge+10;
  List<int> get complementStops {
    final stops=<int>[b];
    final next=((b~/10)+1)*10;
    if(b%10!=0&&next<=a)stops.add(next);
    final last=(a~/10)*10;
    if(last>stops.last&&last<=a)stops.add(last);
    if(a>stops.last)stops.add(a);
    return stops;
  }
  int get result=>subtract?a-b:a+b;
  static bool supportsMode(TrainingMode mode)=>mode==TrainingMode.practice||
    mode==TrainingMode.minus||mode==TrainingMode.mixed;
  static TenBridgeGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||!(p[0]=='plus'||p[0]=='minus'))return null;
    final a=int.tryParse(p[1]),b=int.tryParse(p[2]),subtract=p[0]=='minus';
    if(a==null||b==null||b<1||b>100||a<1||a>100||(subtract&&a<b)||(!subtract&&a+b>100))return null;
    // Keep V38's specific elementary family, and include only authentic
    // higher-range crossings that the existing guide already recognizes.
    if(subtract){
      if(!needsSubtractionTenBridge(a,b))return null;
      if(a<=20&&(b>9||a<=10||a-b>=10))return null;
    }else{
      if(!needsAdditionTenBridge(a,b))return null;
      if(a+b<=20&&(b>9||a>=10||a+b<=10))return null;
    }
    return TenBridgeGiven(a,b,subtract);
  }
  String answerHint(int actual){
    if(actual==bridge)return 'Du hast $bridge gewählt. Der Zehner ist nur der Zwischenstopp. Prüfe, wie viel von der zweiten Zahl noch übrig bleibt.';
    if(actual==(subtract?a+b:a-b))return 'Du hast $actual gewählt. Prüfe die Rechenrichtung: Bei ${subtract?'Minus gehst du zurück':'Plus gehst du weiter'}.';
    if(actual==a)return 'Du hast die Startzahl $a gewählt. Rechne auch die zweite Zahl ein.';
    if((actual-result).abs()==1)return 'Du hast $actual gewählt. Zähle jeden Schritt nach dem Start genau einmal.';
    return 'Du hast $actual gewählt. Gehe zuerst bis zum Zehner und bestimme selbst den noch fehlenden Schritt.';
  }
  static String? checkpointHint(String? key,String choice,String correct){
    final actual=int.tryParse(choice),target=int.tryParse(correct);
    if(actual==null||target==null||actual==target)return null;
    if(['bridgeAmount','firstComplementJump','secondComplementJump'].contains(key)){
      return actual<target?'Du hast $actual gewählt. Der Sprung ist noch zu kurz. Prüfe die Strecke bis zum markierten Zwischenziel.':
        'Du hast $actual gewählt. Der Sprung ist zu weit. Prüfe die Strecke bis zum markierten Zwischenziel.';
    }
    if(['remainingAddend','remainingSubtrahend'].contains(key)){
      return actual<target?'Du hast $actual gewählt. Vom zweiten Rechenteil bleibt noch mehr übrig. Prüfe deine Zerlegung.':
        'Du hast $actual gewählt. Ein Teil der zweiten Zahl wurde schon gerechnet. Prüfe deine Zerlegung.';
    }
    if(key=='firstPartialSubtraction')return 'Du hast $actual gewählt. Bestimme das Ziel deines ersten Teilschritts, nicht schon das Endergebnis.';
    return null;
  }
}
