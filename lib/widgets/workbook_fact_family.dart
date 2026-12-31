import 'package:flutter/material.dart';
import '../models/fact_family_given.dart';

/// Sum/parts or product/factors. The missing start is always a question
/// mark, including the independent checkpoint and the classic fallback.
class WorkbookFactFamily extends StatelessWidget{
  const WorkbookFactFamily({super.key,required this.given});
  final FactFamilyGiven given;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    Widget station(String title,String value,String id)=>Container(
      key:ValueKey('workbook-family-$id'),
      constraints:const BoxConstraints(minHeight:48),
      padding:const EdgeInsets.all(4),alignment:Alignment.center,
      decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
        borderRadius:BorderRadius.circular(6),color:colors.surface),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(title,textAlign:TextAlign.center),
        Text(value,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w900)),
      ]),
    );
    return LayoutBuilder(builder:(context,constraints){
      final scaled=MediaQuery.textScalerOf(context).scale(14);
      final wide=constraints.maxWidth>=2*(given.operand.toString().length*scaled+16)&&constraints.maxWidth>=180;
      final total=station(given.multiply?'Produkt':'Summe','${given.result}','total');
      final unknown=station(given.multiply?'Faktor 1':'Teil 1','?','missing');
      final known=station(given.multiply?'Faktor 2':'Teil 2','${given.operand}','known');
      return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        total,
        SizedBox(height:14,child:CustomPaint(painter:_FamilyBranchPainter(colors.outline,wide))),
        if(wide)Row(children:[Expanded(child:unknown),const SizedBox(width:8),Expanded(child:known)])
        else ...[unknown,const SizedBox(height:4),known],
        const SizedBox(height:4),
        Text('? ${given.multiply?'×':'+'} ${given.operand} = ${given.result}',
          textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      ]);
    });
  }
}
class _FamilyBranchPainter extends CustomPainter{
  const _FamilyBranchPainter(this.color,this.fork);
  final Color color;
  final bool fork;
  @override
  void paint(Canvas canvas,Size size){
    final paint=Paint()..color=color..strokeWidth=1.5;
    final center=Offset(size.width/2,0);
    if(fork){
      canvas.drawLine(center,Offset(size.width/4,size.height),paint);
      canvas.drawLine(center,Offset(size.width*3/4,size.height),paint);
    }else canvas.drawLine(center,Offset(size.width/2,size.height),paint);
  }
  @override
  bool shouldRepaint(covariant _FamilyBranchPainter old)=>color!=old.color||fork!=old.fork;
}
