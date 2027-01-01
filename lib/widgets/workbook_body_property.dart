import 'dart:math' as math;
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import '../models/body_property_given.dart';
class WorkbookBodyGeometry {
  static List<Offset> cornerPoints(String body, Size size) {
    switch (body) {
      case 'Würfel':
        return _boxCorners(size, square: true);
      case 'Quader':
        return _boxCorners(size, square: false);
      case 'Pyramide':
        final base = _pyramidBase(size);
        return <Offset>[_pyramidApex(size), ...base];
      case 'Kegel':
        return <Offset>[Offset(size.width * .50, size.height * .12)];
      default:
        return const <Offset>[];
    }
  }

  static List<Offset> edgeTargets(String body, Size size) {
    if (body == 'Würfel' || body == 'Quader') {
      return _boxEdges(size, square: body == 'Würfel')
          .map((edge) => _mid(edge.$1, edge.$2))
          .toList(growable: false);
    }
    if (body == 'Pyramide') {
      return _pyramidEdges(size)
          .map((edge) => _mid(edge.$1, edge.$2))
          .toList(growable: false);
    }
    if (body == 'Zylinder') {
      final rings = _cylinderRings(size);
      return rings
          .map((ring) => Offset(ring.right - 3, ring.center.dy))
          .toList(growable: false);
    }
    if (body == 'Kegel') {
      final ring = _coneBase(size);
      return <Offset>[Offset(ring.right - 3, ring.center.dy)];
    }
    return const <Offset>[];
  }

  static List<Offset> faceCenters(String body, Size size) =>
      WorkbookBodyFaceGeometry.forBody(body, size)
          .map((face) => face.center)
          .toList(growable: false);

  static List<Offset> _boxCorners(Size size, {required bool square}) {
    final side=size.shortestSide*.55;
    final w = square ? side : size.width * .58;
    final h = square ? side : size.height * .42;
    final front = Rect.fromCenter(
      center: Offset(size.width * .50, size.height * .60),
      width: w,
      height: h,
    );
    final back = front.shift(Offset(size.width * .14, -size.height * .16));
    return <Offset>[
      front.topLeft,
      front.topRight,
      front.bottomRight,
      front.bottomLeft,
      back.topLeft,
      back.topRight,
      back.bottomRight,
      back.bottomLeft,
    ];
  }

  static List<(Offset, Offset, bool)> _boxEdges(
    Size size, {
    required bool square,
  }) {
    final points = _boxCorners(size, square: square);
    final f = points.sublist(0, 4);
    final b = points.sublist(4, 8);
    return <(Offset, Offset, bool)>[
      for (var i = 0; i < 4; i++) (f[i], f[(i + 1) % 4], false),
      for (var i = 0; i < 4; i++) (b[i], b[(i + 1) % 4], i==2||i==3),
      for (var i = 0; i < 4; i++) (f[i], b[i], i==3),
    ];
  }

  static Offset _pyramidApex(Size size) =>
      Offset(size.width * .48, size.height * .12);

  static List<Offset> _pyramidBase(Size size) => <Offset>[
        Offset(size.width * .18, size.height * .68),
        Offset(size.width * .72, size.height * .68),
        Offset(size.width * .86, size.height * .86),
        Offset(size.width * .32, size.height * .86),
      ];

  static List<(Offset, Offset, bool)> _pyramidEdges(Size size) {
    final apex = _pyramidApex(size);
    final base = _pyramidBase(size);
    return <(Offset, Offset, bool)>[
      for (var i = 0; i < 4; i++)
        (base[i], base[(i + 1) % 4], i == 0),
      for (var i = 0; i < 4; i++) (apex, base[i], i == 1),
    ];
  }

  static List<Rect> _cylinderRings(Size size) {
    final top = Rect.fromLTWH(
      size.width * .20,
      size.height * .14,
      size.width * .60,
      size.height * .25,
    );
    return <Rect>[top, top.shift(Offset(0, size.height * .48))];
  }

  static Rect _coneBase(Size size) => Rect.fromLTWH(
        size.width * .18,
        size.height * .66,
        size.width * .64,
        size.height * .24,
      );

  static Offset _mid(Offset a, Offset b) =>
      Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
}

class WorkbookBodyFaceShape {
  const WorkbookBodyFaceShape(this.path, this.center);
  final Path path;
  final Offset center;
}

class WorkbookBodyFaceGeometry {
  static List<WorkbookBodyFaceShape> forBody(String body, Size size) {
    switch (body) {
      case 'Würfel':
        return _boxNet(size, rectangle: false);
      case 'Quader':
        return _boxNet(size, rectangle: true);
      case 'Pyramide':
        return _pyramidNet(size);
      case 'Zylinder':
        return _cylinderNet(size);
      case 'Kegel':
        return _coneNet(size);
      case 'Kugel':
        final center = Offset(size.width / 2, size.height / 2);
        final radius = size.shortestSide * .36;
        return <WorkbookBodyFaceShape>[
          WorkbookBodyFaceShape(
            Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
            center,
          ),
        ];
      default:
        return const <WorkbookBodyFaceShape>[];
    }
  }

  // Detached surfaces rather than ambiguous or dimensionally invalid nets.
  // Three columns/two rows preserve all separate tap targets, even on phones.
  static Offset _center(Size size,int index)=>Offset(
    size.width*(index%3+.5)/3,size.height*(index~/3+.5)/2);
  static WorkbookBodyFaceShape _rect(Size size,int index,double w,double h){
    final c=_center(size,index);
    return WorkbookBodyFaceShape(Path()..addRect(Rect.fromCenter(center:c,width:w,height:h)),c);
  }
  static WorkbookBodyFaceShape _circle(Size size,int index,double r){
    final c=_center(size,index);
    return WorkbookBodyFaceShape(Path()..addOval(Rect.fromCircle(center:c,radius:r)),c);
  }
  static List<WorkbookBodyFaceShape> _boxNet(Size size,{required bool rectangle}){
    final unit=size.width/250;
    return [for(var i=0;i<6;i++)_rect(size,i,
      (rectangle?[52.0,52.0,52.0,52.0,38.0,38.0][i]:48)*unit,
      (rectangle?[38.0,38.0,26.0,26.0,26.0,26.0][i]:48)*unit)];
  }
  static List<WorkbookBodyFaceShape> _pyramidNet(Size size){
    final u=size.width/250;
    return [_rect(size,0,45*u,45*u),for(var i=1;i<5;i++)
      (() {
        final c=_center(size,i);
        return WorkbookBodyFaceShape(Path()..moveTo(c.dx,c.dy-29*u)
          ..lineTo(c.dx-22.5*u,c.dy+24*u)..lineTo(c.dx+22.5*u,c.dy+24*u)..close(),c);
      })()];
  }
  static List<WorkbookBodyFaceShape> _cylinderNet(Size size){
    final u=size.width/250,r=9*u;
    return [_rect(size,0,2*math.pi*r,40*u),_circle(size,1,r),_circle(size,2,r)];
  }
  static List<WorkbookBodyFaceShape> _coneNet(Size size){
    final u=size.width/250,slant=26*u,r=12*u;
    final c=_center(size,0);
    // Exact arc length 2πr; this sector folds into the circular mantle.
    final sector=Path()..moveTo(c.dx,c.dy)
      ..arcTo(Rect.fromCircle(center:c,radius:slant),-math.pi/2,2*math.pi*r/slant,false)..close();
    return [WorkbookBodyFaceShape(sector,Offset(c.dx+slant*.35,c.dy)),_circle(size,1,r)];
  }

}

class WorkbookBodyDiagramPainter extends CustomPainter {
  const WorkbookBodyDiagramPainter({
    required this.body,
    required this.property,
    required this.selectedFeatures,
    required this.lineColor,
    required this.accentColor,
  });

  final String body;
  final String property;
  final Set<int> selectedFeatures;
  final Color lineColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final rear = Paint()
      ..color = lineColor.withValues(alpha: .38)
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final accent = Paint()
      ..color = accentColor
      ..strokeWidth = 4.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (body == 'Würfel' || body == 'Quader') {
      final edges = WorkbookBodyGeometry._boxEdges(
        size,
        square: body == 'Würfel',
      );
      for (var index = 0; index < edges.length; index++) {
        final edge = edges[index];
        final marked=property=='Kanten'&&selectedFeatures.contains(index);
        if(edge.$3&&!marked){
          final delta=edge.$2-edge.$1,d=delta.distance;
          for(double off=0;off<d;off+=8)canvas.drawLine(edge.$1+delta*(off/d),edge.$1+delta*(math.min(off+4,d)/d),rear);
        }else canvas.drawLine(edge.$1,edge.$2,marked?accent:line);
      }
      _paintSelectedCorners(canvas, size);
      return;
    }

    if (body == 'Pyramide') {
      final edges = WorkbookBodyGeometry._pyramidEdges(size);
      for (var index = 0; index < edges.length; index++) {
        final edge = edges[index];
        canvas.drawLine(
          edge.$1,
          edge.$2,
          property=='Kanten'&&selectedFeatures.contains(index) ? accent : (edge.$3 ? rear : line),
        );
      }
      _paintSelectedCorners(canvas, size);
      return;
    }

    if (body == 'Zylinder') {
      final rings = WorkbookBodyGeometry._cylinderRings(size);
      for (var index = 0; index < rings.length; index++) {
        canvas.drawOval(
          rings[index],
          property == 'Kanten' && selectedFeatures.contains(index)
              ? accent
              : line,
        );
      }
      canvas.drawLine(
        Offset(rings.first.left, rings.first.center.dy),
        Offset(rings.last.left, rings.last.center.dy),
        line,
      );
      canvas.drawLine(
        Offset(rings.first.right, rings.first.center.dy),
        Offset(rings.last.right, rings.last.center.dy),
        line,
      );
      return;
    }

    if (body == 'Kegel') {
      final apex = Offset(size.width * .50, size.height * .12);
      final base = WorkbookBodyGeometry._coneBase(size);
      canvas.drawLine(apex, Offset(base.left, base.center.dy), line);
      canvas.drawLine(apex, Offset(base.right, base.center.dy), line);
      canvas.drawOval(
        base,
        property == 'Kanten' && selectedFeatures.contains(0) ? accent : line,
      );
      _paintSelectedCorners(canvas, size);
      return;
    }

    if (body == 'Kugel') {
      final center = Offset(size.width / 2, size.height / 2);
      final radius = size.shortestSide * .36;
      final bounds=Rect.fromCircle(center:center,radius:radius);
      final shading=Paint()..shader=RadialGradient(
        center:const Alignment(-.35,-.35),radius:1.0,
        colors:[lineColor.withValues(alpha:.02),lineColor.withValues(alpha:.23)],
      ).createShader(bounds);
      canvas.drawCircle(center,radius,shading);
      canvas.drawCircle(center,radius,line);
      return;
    }
  }

  void _paintSelectedCorners(Canvas canvas, Size size) {
    if (property != 'Ecken') return;
    final points = WorkbookBodyGeometry.cornerPoints(body, size);
    for (var index = 0; index < points.length; index++) {
      if (!selectedFeatures.contains(index)) continue;
      canvas.drawCircle(points[index], 6, Paint()..color = accentColor);
    }
  }

  @override
  bool shouldRepaint(covariant WorkbookBodyDiagramPainter oldDelegate) =>
      body != oldDelegate.body ||
      property != oldDelegate.property ||
      !setEquals(selectedFeatures, oldDelegate.selectedFeatures) ||
      lineColor != oldDelegate.lineColor ||
      accentColor != oldDelegate.accentColor;
}

class WorkbookBodySurfacePainter extends CustomPainter {
  const WorkbookBodySurfacePainter({
    required this.body,
    required this.selectedFeatures,
    required this.lineColor,
    required this.accentColor,
  });

  final String body;
  final Set<int> selectedFeatures;
  final Color lineColor;
  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    final baseFill = Paint()
      ..color = accentColor.withValues(alpha: .08)
      ..style = PaintingStyle.fill;
    final selectedFill = Paint()
      ..color = accentColor.withValues(alpha: .34)
      ..style = PaintingStyle.fill;
    final faces = WorkbookBodyFaceGeometry.forBody(body, size);
    for (var index = 0; index < faces.length; index++) {
      final face = faces[index];
      canvas.drawPath(
        face.path,
        selectedFeatures.contains(index) ? selectedFill : baseFill,
      );
      canvas.drawPath(face.path, line);
      if(body=='Kugel'){
        final bounds=face.path.getBounds();
        final shading=Paint()..shader=RadialGradient(
          center:const Alignment(-.35,-.35),radius:1.0,
          colors:[lineColor.withValues(alpha:.02),lineColor.withValues(alpha:.23)],
        ).createShader(bounds);
        canvas.drawPath(face.path,shading);canvas.drawPath(face.path,line);
      }
    }
  }

  @override
  bool shouldRepaint(covariant WorkbookBodySurfacePainter oldDelegate) =>
      body != oldDelegate.body ||
      !setEquals(selectedFeatures, oldDelegate.selectedFeatures) ||
      lineColor != oldDelegate.lineColor ||
      accentColor != oldDelegate.accentColor;
}


/// Shared, neutral figure for input, assessment, remediation and help.
/// A broad pointer uses nearest-feature picking; individual native hit
/// regions never overlap and remain independently accessible.
class WorkbookBodyProperty extends StatelessWidget{
  const WorkbookBodyProperty({super.key,required this.given,this.selected=const {},
    this.onToggle,this.interactive=false});
  final BodyPropertyGiven given;
  final Set<int> selected;
  final ValueChanged<int>? onToggle;
  final bool interactive;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('${given.body} · ${given.property=='Flächen'?'getrennte Oberflächen':given.property}',
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:6),
      LayoutBuilder(builder:(context,constraints){
        final width=math.min(250.0,constraints.maxWidth),size=Size(width,width*190/250);
        final positions=given.property=='Flächen'?WorkbookBodyGeometry.faceCenters(given.body,size)
          :given.property=='Ecken'?WorkbookBodyGeometry.cornerPoints(given.body,size)
          :WorkbookBodyGeometry.edgeTargets(given.body,size);
        double diameter(int i){
          var nearest=44.0;
          for(var j=0;j<positions.length;j++)if(i!=j){
            final delta=positions[i]-positions[j];
            nearest=math.min(nearest,math.max(delta.dx.abs(),delta.dy.abs())-2);
          }
          return math.max(12.0,nearest);
        }
        void nearestTap(TapUpDetails event){
          if(onToggle==null||positions.isEmpty)return;
          var best=0;
          for(var i=1;i<positions.length;i++)if((positions[i]-event.localPosition).distance<(positions[best]-event.localPosition).distance)best=i;
          if((positions[best]-event.localPosition).distance<=27)onToggle!(best);
        }
        return Center(child:SizedBox(width:size.width,height:size.height,child:GestureDetector(
          onTapUp:interactive&&onToggle!=null?nearestTap:null,
          behavior:HitTestBehavior.opaque,
          child:Stack(clipBehavior:Clip.none,children:[
            Positioned.fill(child:CustomPaint(key:const ValueKey('touch-body-preview'),
              painter:given.property=='Flächen'?WorkbookBodySurfacePainter(body:given.body,
                selectedFeatures:selected,lineColor:colors.onSurface,accentColor:colors.primary)
              :WorkbookBodyDiagramPainter(body:given.body,property:given.property,
                selectedFeatures:selected,lineColor:colors.onSurface,accentColor:colors.primary))),
            if(interactive)for(var i=0;i<positions.length;i++)Positioned(
              left:positions[i].dx-diameter(i)/2,top:positions[i].dy-diameter(i)/2,
              width:diameter(i),height:diameter(i),
              child:Semantics(button:true,selected:selected.contains(i),
                label:'${given.singular} ${i+1}',child:GestureDetector(
                  key:ValueKey('touch-body-feature-$i'),behavior:HitTestBehavior.opaque,
                  onTap:onToggle==null?null:()=>onToggle!(i),child:const SizedBox.expand()))),
          ]),
        )));
      }),
      if(given.property=='Flächen'&&given.body=='Kugel')
        const Text('Gekrümmte Oberfläche der Kugel',textAlign:TextAlign.center)
      else if(given.property=='Flächen')
        const Text('Flächen getrennt dargestellt, nicht als Netz.',textAlign:TextAlign.center),
    ]);
  }
}
