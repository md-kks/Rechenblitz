import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/volume_cuboid_given.dart';

/// The dashed frame is the given outer cuboid. Solid cubes exist only in
/// actually constructed layers; an empty footprint never pretends to be a cube.
class WorkbookVolumeCuboid extends StatelessWidget{
  const WorkbookVolumeCuboid({super.key,required this.given,this.builtLayers=0});
  final VolumeCuboidGiven given;
  final int builtLayers;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Länge: ${given.length} · Breite: ${given.width} · Höhe: ${given.height}',
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
      const SizedBox(height:4),
      LayoutBuilder(builder:(context,constraints)=>Center(child:Semantics(image:true,
        label:'Quaderrahmen, Länge ${given.length}, Breite ${given.width}, Höhe ${given.height}. '
          + (builtLayers==0?'Nur Grundfläche, keine gelegte Schicht.':'${builtLayers} gelegte Schichten.'),
        child:CustomPaint(key:const ValueKey('touch-volume-base-grid'),
          size:Size(math.min(300.0,constraints.maxWidth),160),
          painter:WorkbookVolumePainter(given,builtLayers,colors),
        ),
      ))),
      const Text('Gestrichelt: gegebener Quaderrahmen',textAlign:TextAlign.center),
    ]);
  }
}

/// Oblique projection. Each cell has the same unit dimensions; only the
/// front, right and upper surfaces are visible. Hidden cubes are not invented
/// as visible cells, and the empty part of the frame has no cell subdivisions.
class WorkbookVolumePainter extends CustomPainter{
  const WorkbookVolumePainter(this.given,this.builtLayers,this.colors);
  final VolumeCuboidGiven given;
  final int builtLayers;
  final ColorScheme colors;
  int get topCells=>given.length*given.width;
  int get frontCells=>given.length*builtLayers;
  int get rightCells=>given.width*builtLayers;
  @override
  void paint(Canvas canvas,Size size){
    final l=given.length,w=given.width,h=given.height;
    final unit=math.min((size.width-12)/(l+.55*w),
      (size.height-12)/(VolumeCuboidGiven.maxLayers+.40*w));
    final left=(size.width-unit*(l+.55*w))/2;
    final bottom=size.height-6;
    Offset p(num x,num y,num z)=>Offset(left+(x+.55*y)*unit,bottom-(z+.40*y)*unit);
    final stroke=Paint()..color=colors.outline..style=PaintingStyle.stroke..strokeWidth=1;
    void cell(List<Offset> points,Color color){
      final path=Path()..addPolygon(points,true);
      canvas.drawPath(path,Paint()..color=color);
      canvas.drawPath(path,stroke);
    }
    for(var z=0;z<builtLayers;z++){
      for(var x=0;x<l;x++)cell([p(x,0,z),p(x+1,0,z),p(x+1,0,z+1),p(x,0,z+1)],colors.primaryContainer);
      for(var y=0;y<w;y++)cell([p(l,y,z),p(l,y+1,z),p(l,y+1,z+1),p(l,y,z+1)],colors.secondaryContainer);
    }
    for(var y=0;y<w;y++){
      for(var x=0;x<l;x++)cell([p(x,y,builtLayers),p(x+1,y,builtLayers),
        p(x+1,y+1,builtLayers),p(x,y+1,builtLayers)],
        builtLayers==0?colors.surface:colors.tertiaryContainer);
    }
    final dash=Paint()..color=colors.onSurface..strokeWidth=1.5;
    void dashed(Offset a,Offset b){
      final delta=b-a,distance=delta.distance;
      if(distance==0)return;
      for(double d=0;d<distance;d+=8){
        canvas.drawLine(a+delta*(d/distance),a+delta*(math.min(d+4,distance)/distance),dash);
      }
    }
    final top=[p(0,0,h),p(l,0,h),p(l,w,h),p(0,w,h)];
    for(var i=0;i<4;i++)dashed(top[i],top[(i+1)%4]);
    // Do not subdivide unbuilt height or the target plane.
    for(final corner in [(0,0),(l,0),(l,w)])dashed(p(corner.$1,corner.$2,0),p(corner.$1,corner.$2,h));
  }
  @override
  bool shouldRepaint(covariant WorkbookVolumePainter old)=>
    old.given.length!=given.length||old.given.width!=given.width||old.given.height!=given.height||
    old.builtLayers!=builtLayers||old.colors!=colors;
}
