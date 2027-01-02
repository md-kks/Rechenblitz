/// A story asks for the operation, not a computed result. Keep the two
/// exact source quantities and their roles, without showing an operator.
class StoryOperationGiven {
  const StoryOperationGiven(this.a,this.b,this.operation);
  final int a,b;
  final String operation;
  List<String> get roles=>switch(operation){
    '+'=>['Bausteine in der Kiste','Bausteine kommen dazu'],
    '-'=>['Äpfel im Korb','Äpfel werden herausgenommen'],
    'x'=>['Tüten','Murmeln je Tüte'],
    _=>['Karten insgesamt','Kinder'],
  };
  String get question=>switch(operation){
    '+'=>'Wie viele Bausteine sind es danach?',
    '-'=>'Wie viele Äpfel bleiben?',
    'x'=>'Wie viele Murmeln sind es insgesamt?',
    _=>'Wie viele Karten erhält jedes Kind?',
  };
  static StoryOperationGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=5||p[0]!='story'||p[1]!='operation'||!['+','-','x','divide'].contains(p[2]))return null;
    final a=int.tryParse(p[3]),b=int.tryParse(p[4]);
    if(a==null||b==null||a<0||b<=0)return null;
    return StoryOperationGiven(a,b,p[2]);
  }
  static String? operationForChoice(String? choice)=>switch(choice){
    'Plus (+)'=>'+','Minus (−)'=>'-','Mal (×)'=>'x','Geteilt (÷)'=>'divide',_=>null,
  };
  String answerHint({String? selected,String? choice}){
    final actual=selected??operationForChoice(choice);
    return switch(actual){
      '+'=>'Du hast Plus gewählt. Prüfe, ob zwei Mengen zusammenkommen oder ob eine Gruppe wiederholt beziehungsweise verteilt wird.',
      '-'=>'Du hast Minus gewählt. Prüfe, ob tatsächlich etwas weggenommen wird oder ob die Frage nach einer anderen Beziehung fragt.',
      'x'=>'Du hast Mal gewählt. Suche gleich große Gruppen und prüfe, ob wirklich die Gesamtmenge gesucht ist.',
      'divide'=>'Du hast Geteilt gewählt. Prüfe, ob eine bekannte Gesamtmenge auf gleich große Gruppen verteilt wird.',
      _=>'Prüfe, welche Mengen bekannt sind, was passiert und was gesucht wird.',
    };
  }
}
