import 'package:flutter/material.dart';
import '../models/story_operation_given.dart';

/// Equal source cards and open operator field; the given story determines
/// the roles, never the appearance of a selected answer.
class WorkbookStoryOperation extends StatelessWidget {
 const WorkbookStoryOperation({super.key,required this.given,this.showGivens=true,this.showHelp=false});
 final StoryOperationGiven given;
 final bool showGivens,showHelp;
 @override
 Widget build(BuildContext context){
   final colors=Theme.of(context).colorScheme;
   Widget card(int i)=>Container(key:ValueKey('workbook-story-operation-given-$i'),
     padding:const EdgeInsets.all(6),
     decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
     child:Text('${i==0?given.a:given.b} ${given.roles[i]}',textAlign:TextAlign.center));
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
     if(showGivens)...[card(0),const SizedBox(height:4),card(1),const SizedBox(height:4),Text(given.question,textAlign:TextAlign.center)],
     if(showHelp)...[
       const SizedBox(height:4),
       const Text('Was ist bekannt? Was passiert? Was ist gesucht?',textAlign:TextAlign.center),
       const Text('Rechenzeichen: ?',key:ValueKey('workbook-story-operation-open'),textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.w800)),
     ],
   ]);
 }
}
