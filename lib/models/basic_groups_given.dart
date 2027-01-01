import 'training.dart';

/// Public operands of existing direct basic Mal-/Teilaufgaben.
class BasicGroupsGiven {
  const BasicGroupsGiven(this.a,this.b,this.divide);
  final int a,b;
  final bool divide;
  int get result=>divide?a~/b:a*b;
  static bool supportsMode(TrainingMode mode)=>mode==TrainingMode.multiply||mode==TrainingMode.divide||mode==TrainingMode.mixed;
  static BasicGroupsGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||!(p[0]=='multiply'||p[0]=='divide'))return null;
    final a=int.tryParse(p[1]),b=int.tryParse(p[2]),divide=p[0]=='divide';
    if(a==null||b==null||a<0||b<0||(!divide&&(a>10||b>10))||(divide&&(b==0||b>10||a>100||a%b!=0||a~/b>10)))return null;
    return BasicGroupsGiven(a,b,divide);
  }
  String answerHint(int actual){
    if(!divide&&actual==a+b)return 'Du hast $actual gewählt. Das passt zum Addieren der beiden Faktoren. Zähle stattdessen alle gleich großen Gruppen.';
    if(divide&&actual==a-b)return 'Du hast $actual gewählt. Das passt zum einmaligen Wegnehmen. Teile die gesamte Menge in gleich große Gruppen.';
    if(actual==b||actual==a)return 'Du hast $actual gewählt. Das ist eine gegebene Zahl. Gesucht ist ${divide?'die Anzahl je Gruppe':'die gesamte Punktmenge'}.';
    return 'Du hast $actual gewählt. Prüfe ${divide?'die gleichmäßige Verteilung und die Mal-Umkehraufgabe':'die Anzahl der Reihen und die Punkte in jeder Reihe getrennt'}.';
  }
}
