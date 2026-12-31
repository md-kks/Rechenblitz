/// The public contents of the given bag. No probability result is stored.
class ProbabilityBagGiven {
  const ProbabilityBagGiven(this.red,this.blue,this.kind);
  final int red,blue;
  final String kind;
  bool get circles=>kind=='kugeln';
  static const choices=['Rot wahrscheinlicher','Blau wahrscheinlicher','gleich wahrscheinlich'];
  static ProbabilityBagGiven? fromTaskKey(String key){
    final p=key.split(':');final i=p.indexOf('prob');
    if(i<0||p.length!=i+5||p[i+1]!='bag'||!['kugeln','spielsteine'].contains(p[i+2]))return null;
    final red=int.tryParse(p[i+3]),blue=int.tryParse(p[i+4]);
    if(red==null||blue==null||red<1||blue<1||red>12||blue>12)return null;
    return ProbabilityBagGiven(red,blue,p[i+2]);
  }
}
