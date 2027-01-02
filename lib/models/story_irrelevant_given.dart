/// The existing excursion story has three genuine quantities with roles.
class StoryIrrelevantGiven{
  const StoryIrrelevantGiven(this.children,this.adults,this.balls);
  final int children,adults,balls;
  List<String> get labels=>['$children Kinder','$adults Erwachsene','$balls Bälle'];
  List<String> get canonicalChoices=>['$children + $adults','$children + $balls','$adults + $balls','$children − $adults'];
  List<String> get roleChoices=>['$children Kinder + $adults Erwachsene','$children Kinder + $balls Bälle','$adults Erwachsene + $balls Bälle','$children Kinder − $adults Erwachsene'];
  static StoryIrrelevantGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=6||p[0]!='story'||p[1]!='transfer'||p[2]!='irrelevant')return null;
    final a=int.tryParse(p[3]),b=int.tryParse(p[4]),c=int.tryParse(p[5]);
    if(a==null||b==null||c==null||a<0||b<0||c<0)return null;
    return StoryIrrelevantGiven(a,b,c);
  }
  /// Preserve the stored choice order and answer ID. Only canonical
  /// original arrays are relabelled; unfamiliar imported arrays stay intact.
  static String choiceLabel(String key,List<String> choices,int index){
    final g=fromTaskKey(key);
    if(g!=null&&choices.length==4&&List.generate(4,(i)=>choices[i]==g.canonicalChoices[i]).every((same)=>same))return g.roleChoices[index];
    return choices[index];
  }
  String answerHint(int actual,{Set<int>? selected,List<String>? choices}){
    if(selected!=null){
      final extra=selected.contains(2),missing=!selected.contains(0)||!selected.contains(1);
      if(selected.isEmpty)return 'Du hast noch keine Angabe markiert. Lies die Frage nach Personen noch einmal.';
      if(extra&&missing)return 'Du hast Bälle markiert, aber eine Personengruppe fehlt. Prüfe jede Angabe nach ihrer Bedeutung.';
      if(extra)return 'Du hast beide Personengruppen und zusätzlich die Bälle markiert. Prüfe, welche Angaben wirklich Personen zählen.';
      if(missing)return 'Du hast noch nicht alle Personengruppen markiert. Suche im Text nach den übrigen Menschen.';
    }
    if(actual==3)return 'Du hast eine Minusrechnung gewählt. Gefragt sind alle mitfahrenden Personen, nicht der Unterschied zwischen Gruppen.';
    if(actual==1||actual==2)return 'In deiner Rechnung stehen Bälle. Prüfe, welche beiden Mengen Personen beschreiben.';
    return 'Prüfe jede Angabe: Zählt sie Personen oder Gegenstände?';
  }
}
