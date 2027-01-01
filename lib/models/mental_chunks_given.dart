/// Public add/subtract calculation; no intermediate or final result stored.
class MentalChunksGiven{
  const MentalChunksGiven(this.start,this.operand,this.subtract);
  final int start,operand;
  final bool subtract;
  String get op=>subtract?'−':'+';
  List<int> get chunks{
    final result=<int>[];
    var remaining=operand,place=1;
    while(place*10<=remaining)place*=10;
    while(place>=1){
      final digit=remaining~/place;
      if(digit>0){final chunk=digit*place;result.add(chunk);remaining-=chunk;}
      place~/=10;
    }
    return result;
  }
  static MentalChunksGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=4||p[0]!='mental'||(p[1]!='+'&&p[1]!='-'))return null;
    final a=int.tryParse(p[2]),b=int.tryParse(p[3]);
    if(a==null||b==null||a<0||b<0||(p[1]=='-'&&b>a))return null;
    return MentalChunksGiven(a,b,p[1]=='-');
  }
}
