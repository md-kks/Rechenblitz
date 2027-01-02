/// Original story calculation contexts. No solved value is needed to draw
/// the given quantities. Numeric observations remain actual keypad values.
class StoryCalculationGiven {
 const StoryCalculationGiven(this.a,this.b,this.operation);
 final int a,b;
 final String operation;
 List<String> get roles=>switch(operation){
   '+'=>['Sticker vorher','Sticker dazu'],
   '-'=>['Karten vorher','Karten weggenommen'],
   'x'=>['Schachteln','Stifte je Schachtel'],
   _=>['Bonbons insgesamt','Tüten'],
 };
 String get target=>switch(operation){
   '+'=>'Sticker danach',
   '-'=>'Karten übrig',
   'x'=>'Stifte insgesamt',
   _=>'Bonbons je Tüte',
 };
 int get result=>switch(operation){'+'=>a+b,'-'=>a-b,'x'=>a*b,_=>a~/b};
 static StoryCalculationGiven? fromTaskKey(String key){
   if(key.startsWith('remediation:')){
     final i=key.indexOf(':',key.indexOf(':')+1);
     if(i>=0)key=key.substring(i+1);
   }
   final p=key.split(':');
   if(p.length!=5||p[0]!='story'||p[1]!='calc'||!['+','-','x','divide'].contains(p[2]))return null;
   final a=int.tryParse(p[3]),b=int.tryParse(p[4]);
   if(a==null||b==null||a<0||b<=0||(p[2]=='-'&&a<b)||(p[2]=='divide'&&a%b!=0))return null;
   return StoryCalculationGiven(a,b,p[2]);
 }
 String answerHint(int actual){
   if(actual==a||actual==b)return 'Du hast eine gegebene Zahl eingetragen. Prüfe, welche Menge wirklich gesucht wird, und rechne mit beiden Angaben.';
   final alternatives=<String,int>{'+':a+b,'-':a-b,'x':a*b,if(a%b==0)'divide':a~/b};
   final possible=alternatives.entries.where((e)=>e.key!=operation&&e.value==actual).length;
   if(possible>0)return 'Deine Zahl passt zu einer anderen Rechenart. Prüfe die Handlung und die gesuchte Menge, bevor du erneut rechnest.';
   if((actual-result).abs()==1)return 'Deine Zahl liegt nahe am Ergebnis. Prüfe, ob beim Zählen oder Rechnen ein Schritt zu viel oder zu wenig war.';
   return 'Prüfe die Rechnung mit beiden Angaben. Kontrolliere danach, ob dein Ergebnis zur gesuchten Menge passt.';
 }
}
