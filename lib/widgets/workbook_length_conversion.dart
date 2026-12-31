import 'package:flutter/material.dart';
import '../models/length_conversion_given.dart';

/// Open length ladder. The source number is given; intermediate and target
/// numbers are blank. Reference step factors only appear inside requested help.
class WorkbookLengthConversion extends StatelessWidget{
  const WorkbookLengthConversion({super.key,required this.given,this.reference=false});
  final LengthConversionGiven given;
  final bool reference;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    Widget station(int index)=>Container(
      key:ValueKey('workbook-length-station-$index'),
      constraints:const BoxConstraints(minHeight:60),
      decoration:BoxDecoration(
        border:Border.all(color:colors.outlineVariant),
        borderRadius:BorderRadius.circular(6),
        color:colors.surface,
      ),
      alignment:Alignment.center,
      padding:const EdgeInsets.all(6),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(index==0?'Start':index==given.units.length-1?'Ziel':'Etappe',
          textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall),
        Text('${index==0?given.source:'?'} ${given.units[index]}',
          textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w900)),
      ]),
    );
    Widget step(int index,bool vertical)=>Column(mainAxisSize:MainAxisSize.min,children:[
      Icon(vertical?Icons.arrow_downward_rounded:Icons.arrow_forward_rounded,
        size:18,color:colors.onSurface),
      if(reference)Text('${given.operation} ${given.stepFactors[index]}',
        key:ValueKey('workbook-length-reference-$index'),
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
    ]);
    return LayoutBuilder(builder:(context,constraints){
      final vertical=constraints.maxWidth<300||MediaQuery.textScalerOf(context).scale(14)>22;
      final children=<Widget>[
        for(var i=0;i<given.units.length;i++)...[
          if(vertical)station(i)else Expanded(child:station(i)),
          if(i<given.stepFactors.length)
            Padding(padding:const EdgeInsets.all(4),child:step(i,vertical)),
        ],
      ];
      return vertical?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:children)
          :Row(crossAxisAlignment:CrossAxisAlignment.center,children:children);
    });
  }
}
