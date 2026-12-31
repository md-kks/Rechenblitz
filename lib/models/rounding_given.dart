/// Public number and requested decimal place; no rounded answer stored.
class RoundingGiven{
  const RoundingGiven(this.number,this.place);
  final int number,place;
  int get lower=>(number~/place)*place;
  int get upper=>lower+place;
  int get midpoint=>lower+place~/2;
  double get fraction=>(number-lower)/place;
  static RoundingGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=3||p.first!='round')return null;
    final n=int.tryParse(p[1]),place=int.tryParse(p[2]);
    if(n==null||n<0||place==null||![10,100,1000,10000,100000].contains(place))return null;
    return RoundingGiven(n,place);
  }
}
