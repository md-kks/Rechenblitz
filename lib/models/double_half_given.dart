/// Original public quantity, never derived from the expected answer.
class DoubleHalfGiven{
  const DoubleHalfGiven(this.source,this.doubling);
  final int source;
  final bool doubling;
  static DoubleHalfGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=2||!(p.first=='double'||p.first=='half'))return null;
    final n=int.tryParse(p.last);
    if(n==null||n<0||(p.first=='half'&&n.isOdd))return null;
    return DoubleHalfGiven(n,p.first=='double');
  }
  static const publicGroupMax=24;
  bool get touchSupported=>source>0&&(doubling?source<=12:source<=24);
}
