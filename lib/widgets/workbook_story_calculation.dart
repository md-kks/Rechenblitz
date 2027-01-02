import 'package:flutter/material.dart';
import '../models/story_calculation_given.dart';

/// The role cards are part of the task, not the aid: no operator or result
/// is selected before the child asks for help.
class WorkbookStoryCalculation extends StatelessWidget {
 const WorkbookStoryCalculation({super.key,required this.given});
 final StoryCalculationGiven given;
 @override
 Widget build(BuildContext context){
   final colors=Theme.of(context).colorScheme;
   Widget card(int i)=>Container(key:ValueKey('workbook-story-calculation-given-$i'),
     padding:const EdgeInsets.all(6),
     decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
     child:Text('${i==0?given.a:given.b} ${given.roles[i]}',textAlign:TextAlign.center));
   return Column(crossAxisAlignment:CrossAxisAlignment.stretch,mainAxisSize:MainAxisSize.min,children:[
     card(0),const SizedBox(height:4),card(1),const SizedBox(height:4),
     Text('Gesucht: ${given.target}',key:const ValueKey('workbook-story-calculation-target'),textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
   ]);
 }
}
