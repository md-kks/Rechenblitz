import 'package:flutter/material.dart';
import '../models/story_reverse_given.dart';

/// Part-whole sheet, not a scale drawing: the prior whole stays blank.
class WorkbookStoryReverse extends StatelessWidget{
  const WorkbookStoryReverse({super.key,required this.given,this.showGivens=true,this.showHelp=false});
  final StoryReverseGiven given;
  final bool showGivens,showHelp;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    Widget card(String label,String value,String id)=>Container(
      key:ValueKey('workbook-reverse-$id'),padding:const EdgeInsets.all(6),
      decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(label,textAlign:TextAlign.center),Text(value,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      ]));
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(showGivens)...[
        card('Vor dem Verschenken','?','before'),
        const SizedBox(height:8),
        if(MediaQuery.textScalerOf(context).scale(14)>22)...[
          card('Verschenkt','${given.removed}','removed'),
          const SizedBox(height:4),card('Noch da','${given.rest}','rest'),
        ]else Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:card('Verschenkt','${given.removed}','removed')),
          const SizedBox(width:8),
          Expanded(child:card('Noch da','${given.rest}','rest')),
        ]),
        const SizedBox(height:4),
        Text('? − ${given.removed} = ${given.rest}',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      ],
      if(showHelp)...[
        const SizedBox(height:4),
        const Text('Mache das Weggeben rückgängig. Welche Rechenart passt?',textAlign:TextAlign.center),
        Text('${given.rest} ? ${given.removed} = ?',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      ],
    ]);
  }
}
