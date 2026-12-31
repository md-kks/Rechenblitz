import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/probability_bag_given.dart';

/// Equal physical pieces, paired by common column positions. Both rows use
/// identical spacing; neither row is styled as a correct answer.
class WorkbookProbabilityBag extends StatelessWidget{
  const WorkbookProbabilityBag({super.key,required this.given});
  final ProbabilityBagGiven given;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('Alle Stücke sind gleich groß. Es wird blind gezogen.',
        textAlign:TextAlign.center,style:TextStyle(fontWeight:FontWeight.w700)),
      const SizedBox(height:8),
      LayoutBuilder(builder:(context,constraints){
        final columns=math.max(given.red,given.blue);
        final width=math.min(360.0,constraints.maxWidth);
        final side=math.max(22.0,math.min(32.0,width/columns));
        Widget row(bool red,int count)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Wrap(spacing:8,runSpacing:4,children:[
            Text(red?'Rot':'Blau',style:const TextStyle(fontWeight:FontWeight.w800)),
            Text('$count Stück'),
          ]),
          const SizedBox(height:4),
          Row(mainAxisSize:MainAxisSize.min,children:[
            for(var i=0;i<columns;i++)
              SizedBox(width:side,height:side,child:i<count?Semantics(
                label:'${red?'Rotes':'Blaues'} Stück ${i+1}',
                child:Container(
                  key:ValueKey('workbook-bag-${red?'red':'blue'}-$i'),
                  margin:const EdgeInsets.all(2),
                  decoration:BoxDecoration(
                    borderRadius:BorderRadius.circular(given.circles?side:3),
                    border:Border.all(color:colors.onSurface,width:1),
                    color:red?const Color(0xffad2633):const Color(0xff2366a8),
                  ),
                  alignment:Alignment.center,
                  child:Icon(red?Icons.remove:Icons.circle,size:10,color:Colors.white),
                ),
              ):null),
          ]),
        ]);
        // Keep both rows together on the same origin even in a narrow pane.
        return SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(
          width:math.max(width,side*columns),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            row(true,given.red),
            const SizedBox(height:8),
            row(false,given.blue),
          ]),
        ));
      }),
    ]);
  }
}
