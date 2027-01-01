/// Given start, second addend and glatte Zwischenzahl. The requested
/// decomposition remains open until the learner selects a jump.
class StrategyAnchorGiven{
  const StrategyAnchorGiven(this.start,this.second,this.anchor,this.label);
  final int start,second,anchor;
  final String label;
  int get gap=>anchor-start;
  int get rest=>second-gap;
  String get prompt=>'$start + $second. Zerlege die zweite Zahl in zwei Sprünge. Erreiche zuerst den glatten $label $anchor. Der zweite Sprung darf 0 sein.';
  static StrategyAnchorGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=6||p[0]!='process'||p[1]!='strategy')return null;
    final a=int.tryParse(p[3]),b=int.tryParse(p[4]),c=int.tryParse(p[5]);
    if(a==null||b==null||c==null||a<0||b<=0||c<=a||c-a>b)return null;
    return StrategyAnchorGiven(a,b,c,p[2]);
  }
  static String openPrompt(String key,String original)=>fromTaskKey(key)?.prompt??original;
}
