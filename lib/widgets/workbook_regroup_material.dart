import 'package:flutter/material.dart';
import 'workbook_double_half.dart';

/// Exact separate quantities of the active place. Gives the learner the
/// material to count, but never prints the computed total or result digit.
class WorkbookRegroupMaterial extends StatelessWidget{
  const WorkbookRegroupMaterial({super.key,required this.addition,required this.top,
    required this.bottom,required this.carry,required this.placeLabel});
  final bool addition;
  final int top,bottom,carry;
  final String placeLabel;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    Widget row(String title,int n,String prefix)=>Container(
      key:ValueKey(prefix),margin:const EdgeInsets.only(top:4),padding:const EdgeInsets.all(4),
      decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(4)),
      child:Row(children:[Expanded(child:Text(title)),WorkbookQuantityDots(amount:n,prefix:prefix)]));
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('$placeLabel: Ergebnisziffer und Stellenwert-Handlung',textAlign:TextAlign.center,
        style:const TextStyle(fontWeight:FontWeight.w700)),
      row(addition?'Erste Zahl':'Vorhanden',top,'workbook-regroup-top'),
      row(addition?'Zweite Zahl':'Wegnehmen',bottom,'workbook-regroup-bottom'),
      if(addition&&carry>0)row('Eigenes Bündel',carry,'workbook-regroup-carry'),
    ]);
  }
}
