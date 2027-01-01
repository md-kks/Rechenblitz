import 'rounding_given.dart';

/// Both source addends and the requested decimal rounding place.
class EstimationGiven{
  const EstimationGiven(this.a,this.b,this.place);
  final int a,b,place;
  RoundingGiven get first=>RoundingGiven(a,place);
  RoundingGiven get second=>RoundingGiven(b,place);
  String get placeLabel=>switch(place){
    10=>'Zehner',100=>'Hunderter',1000=>'Tausender',
    10000=>'Zehntausender',100000=>'Hunderttausender',_=>'gleiche Stelle',
  };
  static String format(int n)=>n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'),(_)=>'.');
  String get prompt=>'Runde beide Summanden auf $placeLabel. Welcher Überschlag passt zu ${format(a)} + ${format(b)}?';
  int rounded(int n)=>((n+place~/2)~/place)*place;
  static EstimationGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=4||p.first!='estimate')return null;
    final a=int.tryParse(p[1]),b=int.tryParse(p[2]),place=int.tryParse(p[3]);
    if(a==null||b==null||a<0||b<0||place==null||![10,100,1000,10000,100000].contains(place))return null;
    return EstimationGiven(a,b,place);
  }
  static String openPrompt(String key,String original)=>fromTaskKey(key)?.prompt??PlausibilityGiven.fromTaskKey(key)?.prompt??original;
  static EstimationGiven? forRoundingTask(String key)=>fromTaskKey(key)??PlausibilityGiven.fromTaskKey(key)?.summands;
}

/// Given proposal, not a calculated reference or final judgment.
class PlausibilityGiven{
  const PlausibilityGiven(this.summands,this.candidate);
  final EstimationGiven summands;
  final int candidate;
  String get prompt=>'${EstimationGiven.format(summands.a)} + ${EstimationGiven.format(summands.b)} soll ${EstimationGiven.format(candidate)} ergeben. Runde beide Summanden auf ${summands.placeLabel}. Ist der Vorschlag plausibel?';
  static PlausibilityGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=6||p[0]!='process'||p[1]!='plausibility')return null;
    final a=int.tryParse(p[2]),b=int.tryParse(p[3]),candidate=int.tryParse(p[4]),place=int.tryParse(p[5]);
    if(a==null||b==null||candidate==null||a<0||b<0||candidate<0||place==null||![10,100,1000,10000,100000].contains(place))return null;
    return PlausibilityGiven(EstimationGiven(a,b,place),candidate);
  }
}
