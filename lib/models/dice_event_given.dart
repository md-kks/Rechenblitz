/// A normal die has six immutable outcomes. Match only the event encoded
/// in an existing public key, not the stored answer.
class DiceEventGiven {
  const DiceEventGiven({required this.value,required this.below});
  final int value;
  final bool below;
  static const faces=[1,2,3,4,5,6];
  Set<int> get matchingIndexes=>{for(final face in faces)
    if(below?face<value:face==value)face-1};
  static DiceEventGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=4||p.first!='prob')return null;
    final value=int.tryParse(p.last);
    if(value==null||value<1||value>12)return null;
    if(p[1]=='sure'&&p[2]=='below')return DiceEventGiven(value:value,below:true);
    if((p[1]=='possible'||p[1]=='impossible')&&p[2]=='face')
      return DiceEventGiven(value:value,below:false);
    return null;
  }
}
