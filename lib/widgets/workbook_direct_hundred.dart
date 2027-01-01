import 'package:flutter/material.dart';
import '../models/direct_hundred_given.dart';

/// Only known place values; the result is never displayed in the table.
class WorkbookDirectHundred extends StatelessWidget{
  const WorkbookDirectHundred({super.key,required this.given,this.showGivens=true,this.showHelp=false,this.complement=false});
  final DirectHundredGiven given;
  final bool showGivens,showHelp,complement;
  @override
  Widget build(BuildContext context){
    final places=[if(given.a==100||given.b==100)100,10,1];
    final colors=Theme.of(context).colorScheme;
    Widget row(int? value,String sign,String prefix)=>Row(children:[
      SizedBox(width:32,child:Text(sign,textAlign:TextAlign.center)),
      for(final p in places)Expanded(child:Container(key:ValueKey('$prefix-$p'),
        padding:const EdgeInsets.symmetric(vertical:6),
        decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant)),
        child:Text(value==null?'?':'${(value~/p)%10}',textAlign:TextAlign.center,
          style:const TextStyle(fontWeight:FontWeight.w800)))),
    ]);
    Widget open(String s)=>Text(s,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700));
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(showGivens)...[
        Row(children:[const SizedBox(width:32),for(final p in places)Expanded(child:Text(p==100?'H':p==10?'Z':'E',textAlign:TextAlign.center))]),
        row(given.a,'','workbook-direct-first'),
        row(given.b,given.op,'workbook-direct-second'),
      ],
      if(showHelp)...[
        const SizedBox(height:6),
        if(complement)...[
          open('${given.b} + ? = ${given.a}'),
          const Text('Ergänze in eigenen passenden Schritten.',textAlign:TextAlign.center),
        ]else if(given.tens>0&&given.ones>0)...[
          open('${given.b} = ${given.tens} + ${given.ones}'),
          open('${given.a} ${given.op} ${given.tens} = ?'),
          open('? ${given.op} ${given.ones} = ?'),
        ]else open('${given.a} ${given.op} ${given.b} = ?'),
        if(given.subtract&&given.a%10<given.ones&&!complement)
          const Text('Wenn Einer fehlen, tausche ein Zehnerbündel gegen zehn Einer.',textAlign:TextAlign.center),
      ],
    ]);
  }
}
