/// Public givens encoded in the structured money task key. The answer
/// and legacy moneyPartsCents are deliberately not needed.
class MoneyGiven {
  const MoneyGiven(this.label,this.euros,{this.singleCoins=false});
  final String label;
  final int euros;
  final bool singleCoins;

  List<(int,int)> get denominations {
    if (singleCoins) return [(1,euros)];
    var left=euros;
    final result=<(int,int)>[];
    for(final value in [500,200,100,50,20,10,5,2,1]){
      final count=left~/value;
      if(count>0) result.add((value,count));
      left%=value;
    }
    return result;
  }

  static List<MoneyGiven>? fromTaskKey(String taskKey) {
    final parts=taskKey.split(':');
    final i=parts.indexOf('money');
    if(i<0||parts.length<i+4) return null;
    final family=parts[i+1];
    if(parts.length==i+4){
      final value=int.tryParse(parts[i+3]);
      if(value==null||value<0)return null;
      if(family=='coins'&&parts[i+2]=='one'&&value<=20) {
        return [MoneyGiven('Ein-Euro-Münzen',value,singleCoins:true)];
      }
      if(family=='convert'&&parts[i+2]=='euro-cent'){
        return [MoneyGiven('Gegebener Betrag',value)];
      }
    }
    if(parts.length!=i+5)return null;
    final a=int.tryParse(parts[i+3]),b=int.tryParse(parts[i+4]);
    if(a==null||b==null||a<0||b<0)return null;
    return switch(family){
      'add'=>[MoneyGiven('Betrag A',a),MoneyGiven('Betrag B',b)],
      'change'=>[MoneyGiven('bezahlt',a),MoneyGiven('Preis',b)],
      'missing'=>[MoneyGiven('Gesamt',a),MoneyGiven('bekannt',b)],
      _=>null,
    };
  }
}
