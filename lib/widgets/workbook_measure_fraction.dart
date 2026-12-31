import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/measure_fraction_given.dart';

/// Hour duration wheel or uniformly calibrated litre container. The paint
/// accepts only the child's actual marked parts, never the requested numerator.
class WorkbookMeasureFraction extends StatelessWidget {
  const WorkbookMeasureFraction({super.key,required this.given,this.marked=const {},
    this.onToggle,this.diameter=140,this.showWhole=true});
  final MeasureFractionGiven given;
  final Set<int> marked;
  final ValueChanged<int>? onToggle;
  final double diameter;
  final bool showWhole;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Column(mainAxisSize:MainAxisSize.min,children:[
      if(showWhole) Text(given.wholeLabel,
        key:const ValueKey('touch-fraction-measure-whole'),
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      Center(child:LayoutBuilder(builder:(context,constraints){
        final side=math.min(diameter,constraints.maxWidth);
        final size=Size(side,side);
        final painter=MeasureFractionPainter(time:given.isTime,selected:marked,
          line:colors.onSurface,fill:colors.primaryContainer,accent:colors.primary);
        return Semantics(image:true,
          label:given.isTime?'Stundenkreis in vier gleich große Viertel geteilt':'Messbecher für einen Liter mit vier gleich großen Volumenabschnitten',
          value:'${marked.length} von 4 Abschnitten markiert',
          child:GestureDetector(
            key:const ValueKey('workbook-measure-fraction-figure'),
            onTapUp:onToggle==null?null:(event){
              final i=MeasureFractionPainter.partAt(event.localPosition,size,given.isTime);
              if(i!=null)onToggle!(i);
            },
            child:CustomPaint(size:size,painter:painter),
          ),
        );
      })),
    ]);
  }
}

class MeasureFractionPainter extends CustomPainter {
  const MeasureFractionPainter({required this.time,required this.selected,
    required this.line,required this.fill,required this.accent});
  final bool time;
  final Set<int> selected;
  final Color line,fill,accent;
  static Rect vessel(Size size)=>Rect.fromLTRB(size.width*.27,size.height*.08,size.width*.72,size.height*.92);
  static double wheelRadius(Size size)=>size.shortestSide*.42;
  static int? partAt(Offset p,Size size,bool time){
    if(time){
      final d=p-size.center(Offset.zero);
      if(d.distance> wheelRadius(size)||d.distance<3)return null;
      final angle=(math.atan2(d.dy,d.dx)+math.pi/2+2*math.pi)%(2*math.pi);
      return (angle/(math.pi/2)).floor().clamp(0,3).toInt();
    }
    final r=vessel(size);
    if(!r.contains(p))return null;
    return ((r.bottom-p.dy)/(r.height/4)).floor().clamp(0,3).toInt();
  }
  @override
  void paint(Canvas canvas,Size size){
    final outline=Paint()..color=line..strokeWidth=2..style=PaintingStyle.stroke;
    final shade=Paint()..color=fill;
    final marker=Paint()..color=accent..strokeWidth=2..style=PaintingStyle.stroke;
    if(time){
      final center=size.center(Offset.zero),radius=wheelRadius(size);
      final rect=Rect.fromCircle(center:center,radius:radius);
      for(var i=0;i<4;i++){
        final start=-math.pi/2+i*math.pi/2;
        if(selected.contains(i)){
          canvas.drawArc(rect,start,math.pi/2,true,shade);
          canvas.drawArc(rect,start,math.pi/2,true,marker);
        }
        canvas.drawLine(center,center+Offset(math.cos(start)*radius,math.sin(start)*radius),outline);
      }
      canvas.drawCircle(center,radius,outline);
      // Unnumbered minute ticks illustrate time, not a pre-computed answer.
      for(var i=0;i<60;i++){
        final a=-math.pi/2+i*math.pi/30;
        final unit=Offset(math.cos(a),math.sin(a));
        canvas.drawLine(center+unit*(radius-(i%5==0?6:3)),center+unit*radius,outline);
      }
    }else{
      final r=vessel(size),h=r.height/4;
      for(var i=0;i<4;i++){
        final band=Rect.fromLTRB(r.left,r.bottom-(i+1)*h,r.right,r.bottom-i*h);
        if(selected.contains(i)){canvas.drawRect(band,shade);canvas.drawRect(band,marker);}
        canvas.drawLine(band.topLeft,band.topRight,outline);
        canvas.drawLine(band.topRight,band.topRight+const Offset(8,0),outline);
      }
      canvas.drawRect(r,outline);
      canvas.drawLine(r.topLeft,r.topLeft+const Offset(-8,0),outline);
      canvas.drawLine(r.bottomRight,r.bottomRight+const Offset(8,0),outline);
    }
  }
  @override
  bool shouldRepaint(covariant MeasureFractionPainter old)=>time!=old.time||
    selected.length!=old.selected.length||!selected.containsAll(old.selected)||
    line!=old.line||fill!=old.fill||accent!=old.accent;
}
