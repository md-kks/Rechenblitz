import 'package:flutter/material.dart';
import '../models/double_half_given.dart';

/// Exact dots in aligned groups of five; large public quantities are kept
/// readable with explicit ten-bundle multiplicity and remaining single dots.
class WorkbookQuantityDots extends StatelessWidget{
  const WorkbookQuantityDots({super.key,required this.amount,required this.prefix});
  final int amount;
  final String prefix;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final single=amount<=24?amount:amount%10;
    return Semantics(label:'$amount Punkte',child:Column(mainAxisSize:MainAxisSize.min,
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(amount>24)Text('${amount~/10} × 10',key:ValueKey('$prefix-tens'),
          style:const TextStyle(fontWeight:FontWeight.w800)),
        if(amount==0)const Text('0 Punkte'),
        for(var start=0;start<single;start+=5)
          Row(mainAxisSize:MainAxisSize.min,children:[
            for(var i=start;i<single&&i<start+5;i++)Container(
              key:ValueKey('$prefix-dot-$i'),width:12,height:12,margin:const EdgeInsets.all(2),
              decoration:BoxDecoration(shape:BoxShape.circle,color:colors.primary),
            ),
          ]),
      ]));
  }
}

/// One genuine source quantity, followed by two empty fields or the
/// child's own allocations. The unknown total/half is never prefilled.
class WorkbookDoubleHalf extends StatelessWidget{
  const WorkbookDoubleHalf({super.key,required this.given,this.counts,
    this.onAdd,this.onRemove,this.showFields=true});
  final DoubleHalfGiven given;
  final List<int>? counts;
  final ValueChanged<int>? onAdd,onRemove;
  final bool showFields;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final own=counts;
    final int available=given.doubling||own==null?given.source:given.source-own.fold<int>(0,(a,b)=>a+b);
    final prefix=given.doubling?'touch-equal-group':'touch-sharing-group';
    Widget field(int index){
      final count=own?[index];
      return Container(key:ValueKey(own==null?'workbook-pair-open-$index':'$prefix-$index'),
        margin:const EdgeInsets.only(top:6),padding:const EdgeInsets.all(6),
        decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
          borderRadius:BorderRadius.circular(6)),
        child:Row(children:[
          Expanded(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(count==null?'Teil ${index+1}: ?':'Teil ${index+1}: $count',
              style:const TextStyle(fontWeight:FontWeight.w700)),
            if(count!=null)WorkbookQuantityDots(amount:count,prefix:'workbook-pair-part-$index'),
          ])),
          if(count!=null)...[
            IconButton(key:ValueKey('$prefix-$index-remove'),tooltip:'Einen Punkt entfernen',
              onPressed:onRemove==null||count==0?null:()=>onRemove!(index),icon:const Icon(Icons.remove_circle_outline)),
            IconButton(key:ValueKey('$prefix-$index-add'),tooltip:'Einen Punkt hinzufügen',
              onPressed:onAdd==null||(given.doubling?count>=DoubleHalfGiven.publicGroupMax:available==0)
                  ?null:()=>onAdd!(index),icon:const Icon(Icons.add_circle_outline)),
          ],
        ]));
    }
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(given.doubling?'Gegeben: ${given.source}':
        own==null?'Ganzes: ${given.source}':'Noch zu verteilen: $available von ${given.source}',
        key:given.doubling?const ValueKey('workbook-double-source-label'):
          own==null?const ValueKey('help-half-whole'):const ValueKey('touch-sharing-remaining'),
        style:const TextStyle(fontWeight:FontWeight.w800)),
      WorkbookQuantityDots(amount:available,prefix:'workbook-pair-source'),
      if(showFields)...[field(0),field(1)],
    ]);
  }
}
