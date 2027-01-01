import 'package:flutter/material.dart';
import '../models/estimation_given.dart';
import '../models/rounding_given.dart';
import 'workbook_rounding_line.dart';

/// Each given summand has its own exact local number line. The two rounded
/// numbers are open until the learner has actually chosen them.
class WorkbookEstimationSheet extends StatelessWidget{
  const WorkbookEstimationSheet({super.key,required this.given,this.selectedA,this.selectedB,
    this.onA,this.onB,this.interactive=false,this.proposal});
  final EstimationGiven given;
  final int? selectedA,selectedB;
  final ValueChanged<int>? onA,onB;
  final bool interactive;
  /// Explicitly proposed value, never a judgment or computed answer.
  final int? proposal;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    Widget row(RoundingGiven rounding,String id,int? selected,ValueChanged<int>? onSelect){
      final first=id=='a';
      return Container(key:ValueKey('workbook-estimation-row-$id'),
        padding:const EdgeInsets.all(6),
        decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
          borderRadius:BorderRadius.circular(6)),
        child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text('${first?1:2}. Summand: ${rounding.number}',style:const TextStyle(fontWeight:FontWeight.w800)),
          WorkbookRoundingLine(given:rounding,showNumberLabel:false,markerKey:ValueKey('workbook-estimation-marker-$id')),
          if(interactive)Wrap(spacing:6,runSpacing:4,children:[
            for(final n in [rounding.lower,rounding.upper])Semantics(selected:selected==n,
              child:OutlinedButton(key:ValueKey('touch-estimate-$id-$n'),
                style:OutlinedButton.styleFrom(backgroundColor:selected==n?colors.secondaryContainer:null,
                  side:BorderSide(color:selected==n?colors.primary:colors.outline,width:selected==n?2:1)),
                onPressed:onSelect==null?null:()=>onSelect(n),child:Text('$n'))),
          ]),
          Text('Gerundet: ${selected??'?'}',key:ValueKey('workbook-estimation-rounded-$id'),
            textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
        ]));
    }
    return LayoutBuilder(builder:(context,constraints){
      final a=row(given.first,'a',selectedA,onA),b=row(given.second,'b',selectedB,onB);
      final wide=constraints.maxWidth>=620&&MediaQuery.textScalerOf(context).scale(14)<=22;
      return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(wide)Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:a),const SizedBox(width:8),Expanded(child:b),
        ])else ...[a,const SizedBox(height:8),b],
        const SizedBox(height:6),
        Text('${selectedA??'?'} + ${selectedB??'?'} = ?',key:const ValueKey('workbook-estimation-open-sum'),
          textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
        if(proposal!=null)Text('Vorschlag: ${EstimationGiven.format(proposal!)}',
          key:const ValueKey('workbook-plausibility-proposal'),textAlign:TextAlign.center,
          style:const TextStyle(fontWeight:FontWeight.w700)),
      ]);
    });
  }
}
