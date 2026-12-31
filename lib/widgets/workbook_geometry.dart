import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/geometry_candidate.dart';

/// All candidate geometries use the same normalized model in every route.
class WorkbookGeometryDiagram extends StatelessWidget {
  const WorkbookGeometryDiagram({super.key,required this.candidate,this.width=134,this.height=100,this.describe=true});
  final GeometryCandidate candidate;
  final double width,height;
  final bool describe;
  @override
  Widget build(BuildContext context) {
    final colors=Theme.of(context).colorScheme;
    final drawing=SizedBox(width:width,height:height,child:CustomPaint(
      painter:WorkbookGeometryPainter(candidate,colors.onSurface,colors.primary),
    ));
    return describe?Semantics(image:true,label:candidate.description,child:drawing):drawing;
  }
}

/// Explicit normalized points make side equality and angle size testable.
class WorkbookGeometryPainter extends CustomPainter {
  const WorkbookGeometryPainter(this.candidate,this.lineColor,this.accentColor);
  final GeometryCandidate candidate;
  final Color lineColor,accentColor;

  static List<Offset> vertices(GeometryCandidate candidate)=>switch(candidate){
    GeometryCandidate.square=>const [Offset(-30,-30),Offset(30,-30),Offset(30,30),Offset(-30,30)],
    GeometryCandidate.rectangle=>const [Offset(-43,-25),Offset(43,-25),Offset(43,25),Offset(-43,25)],
    GeometryCandidate.equilateralTriangle=>[
      Offset(0,-36*math.sqrt(3)/2),Offset(-36,36*math.sqrt(3)/2),Offset(36,36*math.sqrt(3)/2)],
    GeometryCandidate.isoscelesTriangle=>const [Offset(0,-34),Offset(-26,30),Offset(26,30)],
    _=>const [],
  };

  static double? angle(GeometryCandidate candidate)=>switch(candidate){
    GeometryCandidate.rightAngle=>90,
    GeometryCandidate.acuteAngle=>45,
    GeometryCandidate.obtuseAngle=>125,
    _=>null,
  };

  @override
  void paint(Canvas canvas,Size size){
    final scale=math.min(size.width/112,size.height/94);
    canvas.save();canvas.translate(size.width/2,size.height/2);canvas.scale(scale);
    final line=Paint()..color=lineColor..strokeWidth=2.6..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    final accent=Paint()..color=accentColor..strokeWidth=2.5..style=PaintingStyle.stroke..strokeCap=StrokeCap.round;
    final points=vertices(candidate);
    if(points.isNotEmpty){
      final path=Path()..moveTo(points.first.dx,points.first.dy);
      for(final p in points.skip(1))path.lineTo(p.dx,p.dy);
      path.close();canvas.drawPath(path,line);
      // The vertices of the equilateral triangle are exactly equidistant;
      // the marked isosceles sides are exactly equal with a different base.
      for(var i=0;i<points.length;i++){
        if(candidate==GeometryCandidate.isoscelesTriangle && i==1)continue;
        final a=points[i],b=points[(i+1)%points.length];
        final delta=b-a,mid=(a+b)/2;
        final normal=Offset(-delta.dy,delta.dx)/delta.distance*4;
        canvas.drawLine(mid-normal,mid+normal,accent);
        if(candidate==GeometryCandidate.rectangle&&i.isEven){
          final tangent=delta/delta.distance*5;
          canvas.drawLine(mid-normal+tangent,mid+normal+tangent,accent);
        }
      }
    }else if(angle(candidate) case final deg?){
      final vertex=const Offset(-5,25);
      final radians=deg*math.pi/180;
      canvas.drawLine(vertex,vertex+const Offset(45,0),line);
      canvas.drawLine(vertex,vertex+Offset(math.cos(radians)*45,-math.sin(radians)*45),line);
      canvas.drawArc(Rect.fromCircle(center:vertex,radius:14),-radians,radians,false,accent);
    }else{
      switch(candidate){
        case GeometryCandidate.parallel:
          for(final y in [-16.0,16.0])canvas.drawLine(Offset(-45,y),Offset(45,y),line);
        case GeometryCandidate.perpendicular:
          canvas.drawLine(const Offset(-45,0),const Offset(45,0),line);
          canvas.drawLine(const Offset(0,-39),const Offset(0,39),line);
          canvas.drawPath(Path()..moveTo(0,-11)..lineTo(11,-11)..lineTo(11,0),accent);
        case GeometryCandidate.oblique:
          canvas.drawLine(const Offset(-45,26),const Offset(45,-26),line);
          canvas.drawLine(const Offset(-45,-20),const Offset(45,20),line);
        case GeometryCandidate.radius:
        case GeometryCandidate.diameter:
        case GeometryCandidate.center:
          canvas.drawCircle(Offset.zero,36,line);
          canvas.drawCircle(Offset.zero,candidate==GeometryCandidate.center?4.5:2.5,Paint()..color=accentColor);
          if(candidate!=GeometryCandidate.center){
            canvas.drawLine(candidate==GeometryCandidate.radius?Offset.zero:const Offset(-36,0),const Offset(36,0),accent);
          }
        default:break;
      }
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant WorkbookGeometryPainter old)=>candidate!=old.candidate||lineColor!=old.lineColor||accentColor!=old.accentColor;
}

/// Alternative response route: keep native choice text and show the exact
/// same picture beside it when the task has a known visual candidate.
class WorkbookGeometryChoiceContent extends StatelessWidget {
  const WorkbookGeometryChoiceContent({super.key,required this.taskKey,required this.label});
  final String taskKey,label;
  @override
  Widget build(BuildContext context){
    final family=GeometryCandidate.familyFromKey(taskKey);
    final candidate=family==null?null:GeometryCandidate.fromChoice(family,label);
    if(candidate==null)return Text(label,textAlign:TextAlign.center);
    return Column(mainAxisSize:MainAxisSize.min,children:[
      WorkbookGeometryDiagram(candidate:candidate,width:112,height:84,describe:false),
      Text(label,textAlign:TextAlign.center),
    ]);
  }
}
