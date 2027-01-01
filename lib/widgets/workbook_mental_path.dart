import 'package:flutter/material.dart';
import '../models/mental_chunks_given.dart';

/// Open arithmetic ledger. Completed entries are exclusively the child's
/// accepted calculations, never synthesized from a known target.
class WorkbookMentalPath extends StatelessWidget{
  const WorkbookMentalPath({super.key,required this.given,
    this.chosen=const [],this.results=const [],this.showChunks=false,this.firstChunkChecked=false});
  final MentalChunksGiven given;
  final List<int> chosen,results;
  final bool showChunks,firstChunkChecked;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final chunks=given.chunks;
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('${given.start} ${given.op} ${given.operand} = ?',
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      if(showChunks)Text('${given.operand} = ${chunks.isEmpty?'0':chunks.join(' + ')}',
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
      if(firstChunkChecked)const Text('Erster Block gewählt und geprüft. Rechne ihn jetzt selbst.',
        textAlign:TextAlign.center),
      const SizedBox(height:6),
      for(var i=0;i<chunks.length;i++)Container(
        key:ValueKey('workbook-mental-line-$i'),margin:const EdgeInsets.only(bottom:4),
        padding:const EdgeInsets.all(6),
        decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
          borderRadius:BorderRadius.circular(4)),
        child:Text(
          '${i==0?given.start:(i-1<results.length?results[i-1]:'?')} ${given.op} '
          '${i<chosen.length?chosen[i]:showChunks?chunks[i]:'?'} = ${i<results.length?results[i]:'?'}',
          textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
      ),
      if(chunks.isEmpty)Text('${given.start} ${given.op} 0 = ?',textAlign:TextAlign.center),
    ]);
  }
}
