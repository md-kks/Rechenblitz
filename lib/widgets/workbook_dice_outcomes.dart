import 'package:flutter/material.dart';
import '../models/dice_event_given.dart';

/// Six actual die faces in fixed order; only the learner's own marks are shown.
class WorkbookDiceOutcomes extends StatelessWidget {
  const WorkbookDiceOutcomes({super.key,this.selected=const {},this.onToggle,this.interactive=false});
  final Set<int> selected;
  final ValueChanged<int>? onToggle;
  final bool interactive;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    Widget tile(int index){
      final face=index+1,marked=selected.contains(index);
      final content=Row(mainAxisSize:MainAxisSize.min,children:[
        CustomPaint(key:ValueKey('workbook-dice-pips-$face'),
          size:const Size(36,36),painter:WorkbookDicePipPainter(face,colors.onSurface)),
        const SizedBox(width:4),
        Text('$face',style:const TextStyle(fontWeight:FontWeight.w800)),
      ]);
      if(!interactive)return Container(
        key:ValueKey('workbook-dice-face-$face'),
        alignment:Alignment.center,padding:const EdgeInsets.all(4),
        decoration:BoxDecoration(border:Border.all(color:colors.outlineVariant),
          borderRadius:BorderRadius.circular(6)),child:content);
      return Semantics(selected:marked,child:OutlinedButton(
        key:ValueKey('touch-probability-face-$index'),
        onPressed:onToggle==null?null:()=>onToggle!(index),
        style:OutlinedButton.styleFrom(
          minimumSize:const Size(0,48),padding:const EdgeInsets.all(4),
          backgroundColor:marked?colors.secondaryContainer:null,
          side:BorderSide(color:marked?colors.primary:colors.outline,width:marked?2:1),
          shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(6))),
        child:content));
    }
    return LayoutBuilder(builder:(context,constraints){
      final columns=constraints.maxWidth>=520?6:constraints.maxWidth>=245?3:2;
      return Column(children:[
        for(var row=0;row<DiceEventGiven.faces.length~/columns;row++)Padding(
          padding:EdgeInsets.only(bottom:row+1<DiceEventGiven.faces.length~/columns?4:0),
          child:Row(children:[
            for(var col=0;col<columns;col++)...[
              if(col>0)const SizedBox(width:4),
              Expanded(child:tile(row*columns+col)),
            ],
          ])),
      ]);
    });
  }
}

/// Authentic pip positions: opposite corners, horizontal middle pairs and
/// center. No target-dependent orientation, color or highlighting.
class WorkbookDicePipPainter extends CustomPainter {
  const WorkbookDicePipPainter(this.face,this.color);
  final int face;
  final Color color;
  static List<Offset> positions(int face)=>[
    if(face>=2)...[const Offset(.25,.25),const Offset(.75,.75)],
    if(face>=4)...[const Offset(.75,.25),const Offset(.25,.75)],
    if(face==6)...[const Offset(.25,.5),const Offset(.75,.5)],
    if(face.isOdd)const Offset(.5,.5),
  ];
  @override
  void paint(Canvas canvas,Size size){
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero&size,const Radius.circular(5)),
      Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=1.2);
    final paint=Paint()..color=color;
    for(final position in positions(face)){
      canvas.drawCircle(Offset(position.dx*size.width,position.dy*size.height),
        size.shortestSide*.075,paint);
    }
  }
  @override
  bool shouldRepaint(covariant WorkbookDicePipPainter old)=>face!=old.face||color!=old.color;
}
