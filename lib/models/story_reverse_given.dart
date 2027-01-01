/// Public known quantities of the original reverse-sticker story.
/// The hidden start is never part of the presentation model.
class StoryReverseGiven{
  const StoryReverseGiven(this.rest,this.removed);
  final int rest,removed;
  static StoryReverseGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=5||p[0]!='story'||p[1]!='transfer'||p[2]!='reverse')return null;
    final rest=int.tryParse(p[3]),removed=int.tryParse(p[4]);
    if(rest==null||removed==null||rest<0||removed<=0)return null;
    return StoryReverseGiven(rest,removed);
  }
  String answerHint(int actual,{bool? operationCorrect}){
    if(operationCorrect==false)return 'Du hast rückwärts erneut Minus gewählt. Das Weggeben muss rückgängig gemacht werden, auch wenn deine Zahl passen könnte.';
    if(actual==rest-removed)return 'Du hast $actual gewählt. Damit gibst du vom Rest nochmals Sticker weg. Gesucht ist die Menge davor.';
    if(actual==rest)return 'Du hast den bekannten Rest $rest gewählt. Gesucht sind die Sticker vor dem Verschenken.';
    if(actual==removed)return 'Du hast die verschenkten $removed Sticker gewählt. Vergleiche beide bekannten Teile.';
    return 'Du hast $actual gewählt. Prüfe, ob deine Anfangsmenge nach dem Verschenken wieder den bekannten Rest ergibt.';
  }
}
