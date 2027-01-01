import 'package:flutter/material.dart';
import '../models/strategy_anchor_given.dart';

/// Both the full addend interval and the given target are neutral. Only
/// the learner's own selected first jump changes the marker and status.
class WorkbookStrategyJump extends StatelessWidget{
  const WorkbookStrategyJump({super.key,required this.given,this.selectedJump});
  final StrategyAnchorGiven given;
  final int? selectedJump;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Start: ${given.start} · Zielzahl: ${given.anchor}',textAlign:TextAlign.center,
        style:const TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:6),
      LayoutBuilder(builder:(context,constraints)=>Semantics(image:true,
        label:'Start ${given.start}; Zielzahl ${given.anchor}; gesamte Sprungweite ${given.second}.'
          + (selectedJump==null?' Erster Sprung offen.':' Eigener Sprung $selectedJump.'),
        child:CustomPaint(key:const ValueKey('workbook-strategy-proportional-line'),
          size:Size(constraints.maxWidth,70),painter:WorkbookStrategyJumpPainter(
            given,selectedJump,colors.onSurface,colors.primary)),
      )),
      Text('Gesamte Sprungweite: ${given.second}',textAlign:TextAlign.center),
      Text(selectedJump==null?'? + ? = ${given.second}':
        '${selectedJump!} + ${given.second-selectedJump!} = ${given.second}',
        key:const ValueKey('workbook-strategy-open-decomposition'),textAlign:TextAlign.center,
        style:const TextStyle(fontWeight:FontWeight.w800)),
      if(selectedJump!=null)Text(
        '${given.start} + $selectedJump = ${given.start+selectedJump!}; vom zweiten Summanden bleiben ${given.second-selectedJump!}.',
        key:const ValueKey('touch-strategy-status'),textAlign:TextAlign.center),
    ]);
  }
}

class WorkbookStrategyJumpPainter extends CustomPainter{
  const WorkbookStrategyJumpPainter(this.given,this.selectedJump,this.color,this.ownColor);
  final StrategyAnchorGiven given;
  final int? selectedJump;
  final Color color,ownColor;
  static const inset=10.0;
  double x(double width,int jump)=>inset+(width-2*inset)*jump/given.second;
  @override
  void paint(Canvas canvas,Size size){
    final y=size.height*.65;
    final line=Paint()..color=color..strokeWidth=1.5;
    final left=x(size.width,0),right=x(size.width,given.second),anchor=x(size.width,given.gap);
    canvas.drawLine(Offset(left,y),Offset(right,y),line);
    for(final p in [left,right,anchor])canvas.drawLine(Offset(p,y-7),Offset(p,y+7),line);
    // Target marker is always neutral, independent of any answer.
    final flag=Path()..moveTo(anchor,y-8)..lineTo(anchor,y-25)..lineTo(anchor+8,y-21)..lineTo(anchor,y-17);
    canvas.drawPath(flag,line..style=PaintingStyle.stroke);
    if(selectedJump!=null){
      final tx=x(size.width,selectedJump!),own=Paint()..color=ownColor..strokeWidth=2..style=PaintingStyle.stroke;
      final path=Path()..moveTo(left,y-2)..quadraticBezierTo((left+tx)/2,4,tx,y-2);
      canvas.drawPath(path,own);
      canvas.drawCircle(Offset(tx,y-2),4,Paint()..color=ownColor);
    }
  }
  @override
  bool shouldRepaint(covariant WorkbookStrategyJumpPainter old)=>given.start!=old.given.start||
    given.second!=old.given.second||given.anchor!=old.given.anchor||selectedJump!=old.selectedJump||
    color!=old.color||ownColor!=old.ownColor;
}
