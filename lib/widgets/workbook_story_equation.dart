import 'package:flutter/material.dart';
import '../models/story_equation_given.dart';

/// Neutral source roles, no preselected operation. Shared by the native
/// builder and classic/assessment/remediation.
class WorkbookStoryEquation extends StatelessWidget{
 const WorkbookStoryEquation({super.key,required this.given,this.showGivens=true,this.showHelp=false});
 final StoryEquationGiven given;
 final bool showGivens,showHelp;
 @override
 Widget build(BuildContext context){
   final colors=Theme.of(context).colorScheme;
   Widget card(int i)=>Container(key:ValueKey('workbook-story-equation-given-$i'),
     padding:const EdgeInsets.all(6),
     decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
     child:Column(mainAxisSize:MainAxisSize.min,children:[
       Text('Angabe ${i==0?'A':'B'}',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
       Text('${given.values[i]} ${given.roles[i]}',textAlign:TextAlign.center),
     ]));
   return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     if(showGivens)...[card(0),const SizedBox(height:4),card(1)],
     if(showHelp)...[
       const SizedBox(height:4),
       const Text('Was passiert in der Geschichte? Wähle beide Angaben und das passende Zeichen.',textAlign:TextAlign.center),
       const Text('?   ?   ? = ?',textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.w800)),
     ],
   ]);
 }
}
