/// Original aggregate observations, not the next trial or a forecast.
class ExperimentComparisonGiven {
  const ExperimentComparisonGiven(this.trials,this.red,this.blue);
  final int trials,red,blue;
  static const choices=['Rot kam häufiger vor','Blau kam häufiger vor','beide gleich oft'];
  static ExperimentComparisonGiven? fromTaskKey(String key){
    final p=key.split(':');final i=p.indexOf('prob');
    if(i<0||p.length!=i+6||p[i+1]!='experiment'||p[i+2]!='compare')return null;
    final n=int.tryParse(p[i+3]),r=int.tryParse(p[i+4]),b=int.tryParse(p[i+5]);
    if(n==null||r==null||b==null||n<1||n>40||r<0||b<0||r+b!=n)return null;
    return ExperimentComparisonGiven(n,r,b);
  }
  static List<int> tallyGroups(int count)=>[
    for(var i=0;i<count;i+=5)count-i>=5?5:count-i,
  ];
}
