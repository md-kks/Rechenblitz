import 'package:flutter/material.dart';
import '../models/story_multi_given.dart';
import '../models/basic_groups_given.dart';
import 'workbook_basic_groups.dart';

/// Chronological given quantities only; open writing lines for the two
/// self-calculated stages. Chalk boxes use the shared exact points field.
class WorkbookStoryMulti extends StatelessWidget{
 const WorkbookStoryMulti({super.key,required this.given,this.showGivens=true,this.showHelp=false});
 final StoryMultiGiven given;
 final bool showGivens,showHelp;
 @override
 Widget build(BuildContext context){
   final colors=Theme.of(context).colorScheme;
   Widget card(String label,String value,String id)=>Container(
     key:ValueKey('workbook-multi-$id'),margin:const EdgeInsets.only(bottom:4),padding:const EdgeInsets.all(6),
     decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
     child:Column(mainAxisSize:MainAxisSize.min,children:[Text(label,textAlign:TextAlign.center),Text(value,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800))]));
   return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     if(showGivens)...[
       if(given.boxes)...[
         card('Schachteln','${given.a} mit je ${given.b} Kreidestücken','start'),
         const Text('Jeder Punkt steht für ein Kreidestück.',textAlign:TextAlign.center),
         WorkbookBasicGroups(given:BasicGroupsGiven(given.a,given.b,false)),
       ]else...[
         card('Am Anfang','${given.a} Bücher','start'),
         card('Neu einsortiert','${given.b} Bücher','added'),
       ],
       card(given.boxes?'Später verbraucht':'Später ausgeliehen','${given.removed} ${given.boxes?'Kreidestücke':'Bücher'}','removed'),
     ],
     if(showHelp)...[
       card('Erste Rechnung','${given.a} ${given.boxes?'×':'+'} ${given.b} = ?','first-open'),
       card('Zweite Rechnung','? − ${given.removed} = ?','second-open'),
       const Text('Rechne erst die Zwischenmenge. Verwende dann deinen eigenen Zwischenwert.',textAlign:TextAlign.center),
     ],
   ]);
 }
}
