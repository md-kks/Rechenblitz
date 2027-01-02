import 'package:flutter/material.dart';
import '../models/story_irrelevant_given.dart';

/// Exact source roles. Selection colors only reflect the child's own taps;
/// all neutral/source rows use the same style.
class WorkbookStoryFacts extends StatelessWidget{
 const WorkbookStoryFacts({super.key,required this.given,this.selected,this.onToggle,this.showGivens=true,this.showHelp=false});
 final StoryIrrelevantGiven given;
 final Set<int>? selected;
 final ValueChanged<int>? onToggle;
 final bool showGivens,showHelp;
 @override
 Widget build(BuildContext context){
   final colors=Theme.of(context).colorScheme;
   final labels=given.labels;
   return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
     if(showGivens)
       for(var i=0;i<labels.length;i++)Padding(padding:const EdgeInsets.only(bottom:4),
         child:selected==null?Container(key:ValueKey('workbook-story-fact-$i'),
           decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
           padding:const EdgeInsets.all(8),child:Text(labels[i],textAlign:TextAlign.center)):
           Semantics(selected:selected!.contains(i),child:OutlinedButton(key:ValueKey('touch-story-fact-$i'),
             style:OutlinedButton.styleFrom(minimumSize:const Size(48,48),backgroundColor:selected!.contains(i)?colors.secondaryContainer:null),
             onPressed:onToggle==null?null:()=>onToggle!(i),child:Text(labels[i],textAlign:TextAlign.center)))),
     if(showHelp)const Text('Welche Angaben zählen Menschen? Prüfe jede Angabe einzeln. Lass Gegenstände aus der Rechnung heraus.',textAlign:TextAlign.center),
   ]);
 }
}
