/// Public dimensions from the existing cuboid key, independently of scoring.
class VolumeCuboidGiven{
  const VolumeCuboidGiven(this.length,this.width,this.height);
  final int length,width,height;
  static VolumeCuboidGiven? fromTaskKey(String key){
    if(key.startsWith('remediation:')){
      final i=key.indexOf(':',key.indexOf(':')+1);
      if(i>=0)key=key.substring(i+1);
    }
    final p=key.split(':');
    if(p.length!=4||p.first!='volume')return null;
    final l=int.tryParse(p[1]),w=int.tryParse(p[2]),h=int.tryParse(p[3]);
    if(l==null||w==null||h==null||l<1||w<1||h<1||l*w>48||h>6)return null;
    return VolumeCuboidGiven(l,w,h);
  }
  static const publicMax=300;
  static const maxLayers=6;
}
