/// Actual observations preserved in the existing task key. The helper
/// supplies only public quantities, not a percent answer or selected option.
class RelativeFrequencyGiven {
  const RelativeFrequencyGiven(this.trials,this.hits);
  final int trials,hits;
  static RelativeFrequencyGiven? fromTaskKey(String taskKey){
    final p=taskKey.split(':');final i=p.indexOf('prob');
    if(i<0||p.length!=i+5||p[i+1]!='experiment'||p[i+2]!='relative')return null;
    final trials=int.tryParse(p[i+3]),hits=int.tryParse(p[i+4]);
    if(trials==null||hits==null||trials<=0||trials>100||hits<0||hits>trials)return null;
    return RelativeFrequencyGiven(trials,hits);
  }
  String get observation=>'$hits von $trials Versuchen waren Rot.';
  String get relation=>'$hits / $trials   ${hits*100%trials==0?'=':'≈'}   ? / 100';
}
