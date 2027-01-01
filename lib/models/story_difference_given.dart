/// Two genuinely given quantities of the existing Kastanien comparison
/// family. The unknown difference is not stored in the display model.
class StoryDifferenceGiven{
  const StoryDifferenceGiven(this.first,this.second);
  final int first,second;
  static StoryDifferenceGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=5||p[0]!='story'||p[1]!='transfer'||p[2]!='difference')return null;
    final a=int.tryParse(p[3]),b=int.tryParse(p[4]);
    if(a==null||b==null||a<0||b<0||a<b)return null;
    return StoryDifferenceGiven(a,b);
  }
  String answerHint(int actual){
    if(actual==first+second)return 'Du hast $actual gewählt. Das ist die gemeinsame Menge beider Klassen. Gesucht ist nur der Unterschied.';
    if(actual==first||actual==second)return 'Du hast $actual gewählt. Das ist eine gegebene Menge. Vergleiche beide Mengen und bestimme den Unterschied.';
    if((actual-(first-second)).abs()==1)return 'Du hast $actual gewählt. Prüfe den Abstand noch einmal: Zähle jeden Schritt genau einmal.';
    return 'Du hast $actual gewählt. Vergleiche die beiden Mengen am gemeinsamen Start. Wie viel fehlt der kürzeren bis zur längeren?';
  }
}
