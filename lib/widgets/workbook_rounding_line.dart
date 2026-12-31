import 'package:flutter/material.dart';
import '../models/rounding_given.dart';

/// Exact decimal interval, with a neutral marker for the given number and
/// an emphasized (but not selected) midpoint tick. No rounded result.
class WorkbookRoundingLine extends StatelessWidget{
  const WorkbookRoundingLine({super.key,required this.given,this.markerKey,this.showNumberLabel=true});
  final RoundingGiven given;
  final Key? markerKey;
  final bool showNumberLabel;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final style=DefaultTextStyle.of(context).style;
    final scaler=MediaQuery.textScalerOf(context);
    double labelWidth(int v){
      final p=TextPainter(text:TextSpan(text:'$v',style:style),
        textDirection:TextDirection.ltr,textScaler:scaler)..layout();
      final w=p.width;p.dispose();return w;
    }
    return LayoutBuilder(builder:(context,constraints){
      final stagger=labelWidth(given.lower)+labelWidth(given.upper)+16>constraints.maxWidth;
      final lower=Text('${given.lower}',key:const ValueKey('workbook-rounding-label-lower'));
      final upper=Text('${given.upper}',key:const ValueKey('workbook-rounding-label-upper'));
      return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(showNumberLabel)Text('Zahl: ${given.number}',textAlign:TextAlign.center,
          style:const TextStyle(fontWeight:FontWeight.w800)),
        const SizedBox(height:4),
        Semantics(image:true,label:'Zahlenlinie von ${given.lower} bis ${given.upper}; Mitte ${given.midpoint}; '
          'Markierung der gegebenen Zahl ${given.number}.',
          child:CustomPaint(key:markerKey??const ValueKey('workbook-rounding-position'),
            size:Size(constraints.maxWidth,44),painter:WorkbookRoundingPainter(given,colors.onSurface))),
        if(stagger)...[
          Align(alignment:Alignment.centerLeft,child:lower),
          Align(alignment:Alignment.centerRight,child:upper),
        ]else Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[lower,upper]),
        Text('Mitte ${given.midpoint}',key:const ValueKey('workbook-rounding-label-midpoint'),
          textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
      ]);
    });
  }
}

class WorkbookRoundingPainter extends CustomPainter{
  const WorkbookRoundingPainter(this.given,this.color);
  final RoundingGiven given;
  final Color color;
  static const inset=9.0;
  static const tickCount=11;
  double position(double width,double fraction)=>inset+(width-2*inset)*fraction;
  double markerX(double width)=>position(width,given.fraction);
  @override
  void paint(Canvas canvas,Size size){
    final y=size.height*.60;
    final paint=Paint()..color=color..strokeWidth=1.5;
    canvas.drawLine(Offset(position(size.width,0),y),Offset(position(size.width,1),y),paint);
    for(var i=0;i<tickCount;i++){
      final major=i==0||i==5||i==10;
      final x=position(size.width,i/10);
      canvas.drawLine(Offset(x,y-(major?9:4)),Offset(x,y+(major?9:4)),paint);
    }
    final x=markerX(size.width);
    final mark=Paint()..color=color..strokeWidth=2;
    canvas.drawLine(Offset(x,y-18),Offset(x,y-5),mark);
    canvas.drawCircle(Offset(x,y-18),4,Paint()..color=color);
  }
  @override
  bool shouldRepaint(covariant WorkbookRoundingPainter old)=>given.number!=old.given.number||
    given.place!=old.given.place||color!=old.color;
}
