import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../models/money_given.dart';
import 'workbook_text_layout.dart';

/// Schematic classroom money, not a replica of banknote artwork.
class WorkbookMoneyPiece extends StatelessWidget {
  const WorkbookMoneyPiece({super.key,required this.value,this.unit='€'});
  final int value;
  final String unit;
  @override
  Widget build(BuildContext context) {
    final coin=unit=='€'&&value<=2;
    final label='$value $unit';
    const style=TextStyle(fontSize:14,fontWeight:FontWeight.w900);
    final glyph=workbookGlyphSize(context,label,style);
    final height=math.max(48.0,glyph.height+12);
    final width=math.max(coin?height:64.0,glyph.width+16);
    final colors=Theme.of(context).colorScheme;
    return Container(
      width:width,height:coin?width:height,alignment:Alignment.center,
      decoration:BoxDecoration(
        borderRadius:BorderRadius.circular(coin?width/2:5),
        color:coin?colors.secondaryContainer:colors.surfaceContainerHighest,
        border:Border.all(color:colors.outline,width:coin?2:1.5),
      ),
      child:WorkbookGlyphText(label,style:style),
    );
  }
}

class WorkbookMoneyGivens extends StatelessWidget {
  const WorkbookMoneyGivens({super.key,required this.givens});
  final List<MoneyGiven> givens;
  @override
  Widget build(BuildContext context)=>Column(
    key:const ValueKey('workbook-money-givens'),
    crossAxisAlignment:CrossAxisAlignment.stretch,
    children:[
      for(var index=0;index<givens.length;index++)
        Padding(
          padding:const EdgeInsets.only(bottom:8),
          child:_GivenMoneyCard(key:ValueKey('workbook-money-given-$index'),given:givens[index]),
        ),
    ],
  );
}

class _GivenMoneyCard extends StatelessWidget {
  const _GivenMoneyCard({super.key,required this.given});
  final MoneyGiven given;
  @override
  Widget build(BuildContext context) {
    final colors=Theme.of(context).colorScheme;
    return Container(
      padding:const EdgeInsets.all(8),
      decoration:BoxDecoration(
        border:Border.all(color:colors.outlineVariant),
        borderRadius:BorderRadius.circular(8),
        color:colors.surface,
      ),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(given.label,style:const TextStyle(fontWeight:FontWeight.w700)),
        // A count of individual one-euro coins must not announce their sum.
        if(!given.singleCoins) Text('${given.euros} €',style:const TextStyle(fontWeight:FontWeight.w900)),
        const SizedBox(height:6),
        if(given.euros==0)const Text('Kein Geldstück'),
        if(given.singleCoins)
          Wrap(spacing:4,runSpacing:4,children:[
            for(var i=0;i<given.euros;i++)
              WorkbookMoneyPiece(key:ValueKey('workbook-one-euro-$i'),value:1),
          ])
        else
          Wrap(spacing:8,runSpacing:8,crossAxisAlignment:WrapCrossAlignment.center,children:[
            for(final (value,count) in given.denominations)
              if(count==1) WorkbookMoneyPiece(value:value)
              else Column(mainAxisSize:MainAxisSize.min,children:[
                Text('$count ×',style:const TextStyle(fontWeight:FontWeight.w700)),
                WorkbookMoneyPiece(value:value),
              ]),
          ]),
      ]),
    );
  }
}
