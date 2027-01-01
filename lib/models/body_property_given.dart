/// Canonical school convention: curved surfaces and circular boundary
/// edges count as faces/edges, not the silhouette lines of a drawing.
class BodyPropertyGiven{
  const BodyPropertyGiven(this.body,this.property);
  final String body,property;
  static const counts={
    'Würfel':[8,12,6],'Quader':[8,12,6],'Kugel':[0,0,1],
    'Zylinder':[0,2,3],'Kegel':[1,1,2],'Pyramide':[5,8,5],
  };
  static const properties=['Ecken','Kanten','Flächen'];
  int get count=>counts[body]![properties.indexOf(property)];
  String get singular=>switch(property){'Ecken'=>'Ecke','Kanten'=>'Kante',_=>'Fläche'};
  String markedLabel(int n)=>'$n ${n==1?singular:property} markiert';
  String get prompt=>'Wie viele $property hat ${body=='Kugel'||body=='Pyramide'?'eine':'ein'} $body?';
  static String openPrompt(String key,String original)=>fromTaskKey(key)?.prompt??original;
  static BodyPropertyGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||p[0]!='body'||!counts.containsKey(p[1])||!properties.contains(p[2]))return null;
    return BodyPropertyGiven(p[1],p[2]);
  }
}
