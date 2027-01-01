import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/story_difference_given.dart';

/// Two exact proportional bars beginning at the same origin. No solved
/// difference or target number is marked. The requested help is open.
class WorkbookStoryDifference extends StatelessWidget{
  const WorkbookStoryDifference({super.key,required this.given,this.showGivens=true,this.showHelp=false});
  final StoryDifferenceGiven given;
  final bool showGivens,showHelp;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final scale=math.max(1,given.first);
    Widget bar(String label,int n,String id)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('$label: $n Kastanien',style:const TextStyle(fontWeight:FontWeight.w700)),
      const SizedBox(height:4),
      LayoutBuilder(builder:(context,c)=>Semantics(label:'$label, $n Kastanien',child:Stack(children:[
        Container(width:c.maxWidth,height:24,decoration:BoxDecoration(
          border:Border(left:BorderSide(color:colors.onSurface,width:2),bottom:BorderSide(color:colors.outlineVariant)))),
        Container(key:ValueKey('workbook-story-bar-$id'),width:c.maxWidth*n/scale,height:22,
          decoration:BoxDecoration(color:id=='first'?colors.primaryContainer:colors.secondaryContainer,
            border:n==0?null:Border.all(color:colors.outline))),
      ]))),
      const SizedBox(height:8),
    ]);
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(showGivens)...[
        bar('Erste Klasse',given.first,'first'),
        bar('Andere Klasse',given.second,'second'),
      ],
      if(showHelp)...[
        const Text('Wie viel fehlt der kürzeren Menge bis zur längeren?',textAlign:TextAlign.center),
        Text('${given.second} + ? = ${given.first}',textAlign:TextAlign.center,
          style:const TextStyle(fontWeight:FontWeight.w800)),
      ],
    ]);
  }
}
