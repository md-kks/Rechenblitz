/// Two-step library and chalk-box stories from the existing generator.
/// The intermediate/result are never stored as presentation values.
class StoryMultiGiven{
  const StoryMultiGiven(this.a,this.b,this.removed,this.boxes);
  final int a,b,removed;
  final bool boxes;
  /// Keep the exercise's original cap if it covers both given changes.
  /// For legacy or wrong-direction responses, extend only to a round
  /// public hundred, never to the hidden intermediate or final result.
  static int? inputMax(String key,int? base){
    final g=fromTaskKey(key);if(g==null)return null;
    final upper=(g.boxes?g.a*g.b:g.a+g.b)+g.removed;
    final original=base??100;
    if(upper<=original)return original;
    return ((upper+99)~/100)*100;
  }
  static StoryMultiGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=6||p[0]!='story'||p[1]!='multi'||!(p[2]=='library'||p[2]=='boxes'))return null;
    final a=int.tryParse(p[3]),b=int.tryParse(p[4]),c=int.tryParse(p[5]),boxes=p[2]=='boxes';
    if(a==null||b==null||c==null||a<0||b<=0||c<0)return null;
    if(boxes){if(a<1||a>8||b>10||c>a*b)return null;}
    else if(a>250||b>60||c>a+b)return null;
    return StoryMultiGiven(a,b,c,boxes);
  }
  String answerHint(int actual){
    final intermediate=boxes?a*b:a+b;
    if(actual==intermediate)return 'Du hast $actual gewählt. Das passt zur Menge nach dem ersten Schritt. Beachte auch die spätere Entnahme.';
    if(actual==intermediate+removed)return 'Du hast $actual gewählt. Prüfe die zweite Veränderung: Die ${boxes?'verbrauchten Kreidestücke':'ausgeliehenen Bücher'} werden weniger, nicht mehr.';
    if(boxes&&actual==a+b-removed)return 'Du hast $actual gewählt. Prüfe zuerst die gleich großen Schachteln: Rechne ihre Inhalte zusammen, nicht Schachtelzahl plus Inhalt.';
    if(!boxes&&actual==a-removed)return 'Du hast $actual gewählt. Beachte auch die neu einsortierten Bücher vor dem Ausleihen.';
    return 'Du hast $actual gewählt. Bestimme zuerst die Zwischenmenge und rechne danach die Entnahme selbst.';
  }
}
