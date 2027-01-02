/// The arithmetic result is an explicit given in the original interpretation
/// task. Its meaning and unit are the unanswered questions.
class StoryInterpretGiven{
  const StoryInterpretGiven(this.a,this.b,this.result,this.subtract);
  final int a,b,result;
  final bool subtract;
  String get symbol=>subtract?'−':'+';
  String get unit=>subtract?'Karten':'Sticker';
  String get meaning=>subtract?'Restbestand – so viele bleiben übrig':'Endbestand – so viele sind jetzt da';
  static StoryInterpretGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=6||p[0]!='story'||p[1]!='interpret'||!(p[2]=='+'||p[2]=='-'))return null;
    final a=int.tryParse(p[3]),b=int.tryParse(p[4]),r=int.tryParse(p[5]),subtract=p[2]=='-';
    if(a==null||b==null||r==null||a<0||b<0||r<0||r!=(subtract?a-b:a+b))return null;
    return StoryInterpretGiven(a,b,r,subtract);
  }
  String answerHint({String? selectedMeaning,String? selectedUnit,String? choice}){
    if(selectedMeaning!=null&&selectedUnit!=null){
      final roleWrong=selectedMeaning!=meaning,unitWrong=selectedUnit!=unit;
      if(roleWrong&&unitWrong)return 'Deine gewählte Bedeutung und Einheit passen noch nicht. Prüfe getrennt, was sich verändert hat und welche Dinge gezählt werden.';
      if(unitWrong)return 'Deine Bedeutung passt. Du hast $selectedUnit gewählt. Prüfe, welche Dinge in der Geschichte gezählt werden.';
      if(roleWrong)return 'Deine Einheit passt. Du hast „$selectedMeaning“ gewählt. Prüfe, welche Menge die bereits gelöste Rechnung beschreibt.';
    }
    if(choice!=null){
      if(choice.contains('Kinder'))return 'Deine Antwort nennt Kinder. Prüfe, welche Dinge in der Geschichte gezählt werden.';
      if(choice.contains('abgegeben')||choice.contains('weggenommen'))return 'Deine Antwort beschreibt die Abgabe. Prüfe, welche Menge die Ergebniszahl tatsächlich bezeichnet.';
      if(choice.contains('Am Anfang'))return 'Deine Antwort beschreibt die Anfangsmenge. Prüfe, worauf sich die Ergebniszahl bezieht.';
      if(choice.contains('kommen'))return 'Deine Antwort beschreibt den Zuwachs. Prüfe, worauf sich die Ergebniszahl bezieht.';
    }
    return 'Prüfe die Bedeutung der Ergebniszahl und ihre Einheit getrennt.';
  }
}
