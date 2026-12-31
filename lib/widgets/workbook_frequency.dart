import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/relative_frequency_given.dart';

/// A real ten-column field. In the 100-cell representation the ten rows
/// are fixed and the filled prefix is exclusively the child's own entry.
class WorkbookFrequencyGrid extends StatelessWidget {
  const WorkbookFrequencyGrid({super.key,required this.cellCount,required this.filledCount,
    this.onSelect,this.cellKeyPrefix='frequency-cell',this.maximumWidth=240,this.observed=false});
  final int cellCount,filledCount;
  final ValueChanged<int>? onSelect;
  final String cellKeyPrefix;
  final double maximumWidth;
  final bool observed;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Center(child:LayoutBuilder(builder:(context,constraints){
      final width=math.min(maximumWidth,constraints.maxWidth);
      final side=width/10;
      return SizedBox(width:width,child:Semantics(
        label:observed?'$cellCount beobachtete Versuche, $filledCount rot':
          'Zehn mal zehn Hunderterfeld, $filledCount von 100 Feldern markiert',
        child:Column(mainAxisSize:MainAxisSize.min,children:[
          for(var row=0;row<(cellCount+9)~/10;row++)
            Row(mainAxisSize:MainAxisSize.min,children:[
              for(var col=0;col<10;col++)
                SizedBox(width:side,height:side,child:row*10+col>=cellCount?null:
                  _FrequencyCell(key:ValueKey('$cellKeyPrefix-${row*10+col}'),
                    index:row*10+col,filled:row*10+col<filledCount,
                    markedColor:observed?const Color(0xffad2633):colors.primaryContainer,
                    border:colors.outline,
                    observed:observed,onSelect:onSelect),
                ),
            ]),
        ]),
      ));
    }));
  }
}
class _FrequencyCell extends StatelessWidget {
  const _FrequencyCell({super.key,required this.index,required this.filled,
    required this.markedColor,required this.border,required this.observed,this.onSelect});
  final int index;final bool filled,observed;
  final Color markedColor,border;
  final ValueChanged<int>? onSelect;
  @override
  Widget build(BuildContext context){
    final child=Container(
      margin:const EdgeInsets.all(1),
      decoration:BoxDecoration(
        color:filled?markedColor:Theme.of(context).colorScheme.surface,
        border:Border.all(color:border,width:1),
      ),
      child:observed&&filled?const Center(child:Icon(Icons.circle,size:7,color:Colors.white)):null,
    );
    return onSelect==null?child:Semantics(button:true,
      label:'Bis Feld ${index+1} markieren',selected:filled,
      child:InkWell(onTap:()=>onSelect!(index+1),child:child));
  }
}

class WorkbookObservedFrequency extends StatelessWidget{
  const WorkbookObservedFrequency({super.key,required this.given});
  final RelativeFrequencyGiven given;
  @override
  Widget build(BuildContext context)=>Column(mainAxisSize:MainAxisSize.min,children:[
    Text(given.observation,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
    const SizedBox(height:6),
    WorkbookFrequencyGrid(key:const ValueKey('touch-relative-source-share'),
      cellCount:given.trials,filledCount:given.hits,maximumWidth:220,
      cellKeyPrefix:'workbook-observed-cell',observed:true),
    const SizedBox(height:4),
    const Wrap(spacing:10,runSpacing:4,alignment:WrapAlignment.center,children:[
      Text('Punkt = Rot'),Text('leer = übrige Versuche'),
    ]),
  ]);
}
