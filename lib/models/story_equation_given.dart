/// Two genuine source quantities of the existing equation-story tasks.
/// A and B distinguish equal-valued but different roles without choosing
/// an operation for the learner.
class StoryEquationGiven{
  const StoryEquationGiven(this.a,this.b,this.operation);
  final int a,b;
  final String operation;
  List<String> get roles=>switch(operation){
    '+'=>['Kinder spielen','Kinder kommen dazu'],
    '-'=>['Karten in der Schachtel','Karten weggenommen'],
    'x'=>['Reihen','Stühle je Reihe'],
    _=>['Stifte insgesamt','Schachteln'],
  };
  List<int> get values=>[a,b];
  String get symbol=>switch(operation){'+'=>'+','-'=>'−','x'=>'×',_=>'÷'};
  static StoryEquationGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=5||p[0]!='story'||p[1]!='equation'||!['+','-','x','divide'].contains(p[2]))return null;
    final a=int.tryParse(p[3]),b=int.tryParse(p[4]);
    if(a==null||b==null||a<0||b<=0)return null;
    return StoryEquationGiven(a,b,p[2]);
  }
  String answerHint({int? left,int? right,String? chosenOperation,String? choice}){
    if(chosenOperation!=null&&chosenOperation!=operation)return 'Dein Rechenzeichen passt noch nicht zur Handlung. Lies, was mit den Mengen passiert.';
    if(left!=null&&right!=null){
      if(left==right)return 'Du hast dieselbe Angabe zweimal gewählt. Nutze beide gegebenen Mengen mit ihren unterschiedlichen Rollen.';
      if((operation=='-'||operation=='divide')&&left==1&&right==0)return 'Du hast die Angaben vertauscht. Prüfe, von welcher Menge aus gerechnet wird.';
    }
    if(choice!=null){
      final match=RegExp(r'^(\d+)\s*([+−×÷])\s*(\d+)$').firstMatch(choice);
      if(match!=null){
        final l=int.parse(match[1]!),r=int.parse(match[3]!);
        if(match[2]!=symbol)return 'Dein Rechenzeichen passt noch nicht zur Handlung. Lies, was mit den Mengen passiert.';
        if((operation=='-'||operation=='divide')&&l==b&&r==a&&a!=b)return 'Du hast die Angaben vertauscht. Prüfe, von welcher Menge aus gerechnet wird.';
        if(!((l==a&&r==b)||((operation=='+'||operation=='x')&&l==b&&r==a)))return 'Deine Rechnung verwendet nicht beide gegebenen Zahlen. Vergleiche die Angaben noch einmal mit dem Text.';
      }
    }
    return 'Prüfe beide Angaben, ihren Platz und das Rechenzeichen anhand der Geschichte.';
  }
}
