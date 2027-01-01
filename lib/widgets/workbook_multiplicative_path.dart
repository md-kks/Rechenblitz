import 'package:flutter/material.dart';
import '../models/multiplicative_parts_given.dart';

/// An open table of parts and results. Only actually chosen or deliberately
/// requested reference blocks are visible; no calculated answer is supplied.
class WorkbookMultiplicativePath extends StatelessWidget{
  const WorkbookMultiplicativePath({super.key,required this.given,this.chosen=const [],
    this.results=const [],this.showChunks=false,this.showEquation=true,
    this.activeIndex,this.pendingResult,this.checkedBase});
  final MultiplicativePartsGiven given;
  final List<int> chosen,results;
  final bool showChunks,showEquation;
  final int? activeIndex,pendingResult,checkedBase;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    String block(int i)=>i<chosen.length?'${chosen[i]}':showChunks?'${given.chunks[i]}':'?';
    String result(int i)=>i<results.length?'${results[i]}':activeIndex==i&&pendingResult!=null?'$pendingResult':'?';
    Widget line(int i,String equation)=>Container(key:ValueKey('workbook-part-line-$i'),
      margin:const EdgeInsets.only(bottom:4),padding:const EdgeInsets.all(6),
      decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
      child:Text(equation,key:activeIndex==i&&pendingResult==null?const ValueKey('touch-mental-step-equation'):null,
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)));
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(showEquation)Text('${given.source} ${given.op} ${given.factor} = ?',
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      if(given.placeShift)...[
        if(checkedBase!=null)const Text('Grundaufgabe geprüft',textAlign:TextAlign.center),
        if(showChunks||chosen.isNotEmpty||checkedBase!=null)
          line(0,'${given.base} ${given.op} ${given.factor} = ${checkedBase??(results.isNotEmpty?results.first:'?')}')
        else line(0,'? ${given.op} ${given.factor} = ?'),
        const Text('Stellenwert übertragen: ?',textAlign:TextAlign.center),
      ]else ...[
        if(showChunks)Text('${given.source} = ${given.chunks.join(' + ')}',textAlign:TextAlign.center),
        for(var i=0;i<given.chunks.length;i++)line(i,'${block(i)} ${given.op} ${given.factor} = ${result(i)}'),
        Text('${List<String>.generate(given.chunks.length,result).join(' + ')} = ?',
          key:const ValueKey('workbook-part-open-total'),textAlign:TextAlign.center,
          style:const TextStyle(fontWeight:FontWeight.w800)),
      ],
    ]);
  }
}
