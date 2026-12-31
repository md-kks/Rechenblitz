/// The inverse exercise asks for the original start, not a copied number.
class FactFamilyGiven{
  const FactFamilyGiven(this.operand,this.result,this.multiply);
  final int operand,result;
  final bool multiply;
  String get forward=>multiply?'×$operand':'+$operand';
  String get inverse=>multiply?'÷$operand':'−$operand';
  String get prompt=>'? ${multiply?'×':'+'} $operand = $result. Welche Zahl fehlt?';
  static FactFamilyGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=4||p.first!='family'||!(p[1]=='+'||p[1]=='x'))return null;
    final a=int.tryParse(p[2]),b=int.tryParse(p[3]);
    if(a==null||b==null||a<0||b<0||(p[1]=='x'&&b==0))return null;
    return FactFamilyGiven(b,p[1]=='x'?a*b:a+b,p[1]=='x');
  }
  static String openPrompt(String key,String original)=>fromTaskKey(key)?.prompt??original;
}
