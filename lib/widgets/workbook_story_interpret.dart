import 'package:flutter/material.dart';
import '../models/story_interpret_given.dart';

/// The solved arithmetic is a public given, but no meaning or unit is
/// appended to the result. The child supplies those two things.
class WorkbookStoryInterpret extends StatelessWidget{
 const WorkbookStoryInterpret({super.key,required this.given,this.showGivens=true,this.showHelp=false});
 final StoryInterpretGiven given;
 final bool showGivens,showHelp;
 @override
 Widget build(BuildContext context){
   final colors=Theme.of(context).colorScheme;
   Widget card(String label,String value,String id)=>Container(key:ValueKey('workbook-interpret-$id'),
     padding:const EdgeInsets.all(6),decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
     child:Column(mainAxisSize:MainAxisSize.min,children:[Text(label,textAlign:TextAlign.center),Text(value,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800))]));
   return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     if(showGivens)...[
       card('Zu Beginn','${given.a} ${given.unit}','start'),
       const SizedBox(height:4),card(given.subtract?'Weggenommen':'Dazugekommen','${given.b} ${given.unit}','change'),
       const SizedBox(height:4),
       card('Berechnetes Ergebnis','${given.a} ${given.symbol} ${given.b} = ${given.result}','result'),
     ],
     if(showHelp)...[
       const SizedBox(height:6),
       const Text('Was beschreibt die Ergebniszahl? Welche Dinge werden gezählt?',textAlign:TextAlign.center),
       Text('${given.result}  ?  ·  Bedeutung: ?',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
     ],
   ]);
 }
}
