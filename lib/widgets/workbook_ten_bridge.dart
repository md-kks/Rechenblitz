import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ten_bridge_given.dart';
import 'workbook_text_layout.dart';

/// A proportional primary-school 0–20 number line. The only marked
/// number is the given start (and the given other endpoint in an
/// explicitly requested complement reference). No target is painted.
class WorkbookTenBridge extends StatelessWidget{
  const WorkbookTenBridge({super.key,required this.given,this.showHelp=false,this.complement=false,this.showLine=true});
  final TenBridgeGiven given;
  final bool showHelp,complement,showLine;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final start=complement&&showHelp?given.b:given.a;
    final endpoint=complement&&showHelp?given.a:null;
    const labelStyle=TextStyle(fontSize:14,fontWeight:FontWeight.w700);
    final glyph=workbookGlyphSize(context,'20',labelStyle);
    final inset=math.max(18.0,glyph.width/2+4);
    Widget open(String s)=>Text(s,textAlign:TextAlign.center,
      style:const TextStyle(fontWeight:FontWeight.w700));
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(showLine)...[
      Text(endpoint==null?'Start: $start':'Ergänze von $start bis $endpoint',textAlign:TextAlign.center),
      Semantics(label:'Zahlenstrahl von 0 bis 20. Start bei $start${endpoint==null?'':', bekanntes Ziel $endpoint'}.',
        child:LayoutBuilder(builder:(context,c)=>Column(children:[
          SizedBox(height:44,width:double.infinity,child:CustomPaint(
            key:const ValueKey('workbook-ten-bridge-ticks'),
            painter:TenBridgeTicksPainter(start:start,endpoint:endpoint,inset:inset,
              color:colors.onSurface,accent:colors.primary))),
          SizedBox(height:glyph.height+4,child:Stack(children:[
            for(final n in [0,5,10,15,20])
              if(n%10==0||c.maxWidth-2*inset>=5*glyph.width+20)
                Positioned(left:inset+(c.maxWidth-2*inset)*n/20-glyph.width/2,
                  width:glyph.width+2,top:0,
                  child:Center(child:WorkbookGlyphText('$n',style:labelStyle))),
          ])),
        ]))),
      ],
      if(showHelp)...[
        const SizedBox(height:6),
        if(complement)...[
          open('${given.b} + ? = 10'),open('10 + ? = ${given.a}'),open('? + ? = ?'),
        ]else...[
          open('${given.a} ${given.op} ? = 10'),open('? + ? = ${given.b}'),open('10 ${given.op} ? = ?'),
        ],
      ],
    ]);
  }
}

/// One unit per tick with exactly the same spacing; no answer dependent
/// range, highlight or extra tick.
class TenBridgeTicksPainter extends CustomPainter{
  const TenBridgeTicksPainter({required this.start,required this.endpoint,required this.inset,required this.color,required this.accent});
  final int start;
  final int? endpoint;
  final double inset;
  final Color color,accent;
  List<double> tickPositions(double width){
    final span=math.max(0.0,width-2*inset);
    return List.generate(21,(n)=>inset+span*n/20,growable:false);
  }
  @override
  void paint(Canvas canvas,Size size){
    final positions=tickPositions(size.width),y=size.height*.65;
    double x(int n)=>positions[n];
    final pen=Paint()..color=color..strokeWidth=1.5;
    canvas.drawLine(Offset(x(0),y),Offset(x(20),y),pen);
    for(var n=0;n<=20;n++){
      final major=n%5==0;
      canvas.drawLine(Offset(x(n),y-(major?9:5)),Offset(x(n),y+(major?9:5)),pen);
    }
    canvas.drawCircle(Offset(x(start),y-13),5,Paint()..color=accent);
    if(endpoint!=null){
      canvas.drawCircle(Offset(x(endpoint!),y-13),5,Paint()..color=accent..style=PaintingStyle.stroke..strokeWidth=2);
    }
  }
  @override
  bool shouldRepaint(covariant TenBridgeTicksPainter old)=>old.start!=start||old.endpoint!=endpoint||old.inset!=inset||old.color!=color||old.accent!=accent;
}
