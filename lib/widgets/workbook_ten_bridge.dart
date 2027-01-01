import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/ten_bridge_given.dart';
import 'workbook_text_layout.dart';

/// The elementary 0–20 line and a precisely scaled local decade window
/// for higher-range bridge tasks. A wider overview is used only when a
/// different requested method needs it. Never marks a hidden target.
class WorkbookTenBridge extends StatelessWidget{
  const WorkbookTenBridge({super.key,required this.given,this.showHelp=false,this.complement=false,this.takeAway=false,this.showLine=true});
  final TenBridgeGiven given;
  final bool showHelp,complement,takeAway,showLine;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final start=complement&&showHelp?given.b:given.a;
    final endpoint=complement&&showHelp?given.a:null;
    final overview=given.upperRange&&showHelp&&(complement||(takeAway&&given.b>=10));
    final lower=given.upperRange&&!overview?given.localMin:0;
    final upper=overview?100:given.upperRange?given.localMax:20;
    final tickStep=overview?10:1;
    const labelStyle=TextStyle(fontSize:14,fontWeight:FontWeight.w700);
    final glyph=workbookGlyphSize(context,'$upper',labelStyle);
    final inset=math.max(18.0,glyph.width/2+4);
    Widget open(String s)=>Text(s,textAlign:TextAlign.center,
      style:const TextStyle(fontWeight:FontWeight.w700));
    final stops=given.complementStops;
    final wholeTens=(given.b~/10)*10;
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(showLine)...[
      Text(endpoint==null?(given.upperRange&&!overview?'Ausschnitt am Start: $start':'Start: $start'):'Ergänze von $start bis $endpoint',textAlign:TextAlign.center),
      if(overview)const Text('Übersicht in Zehnerschritten',textAlign:TextAlign.center),
      Semantics(label:'Zahlenstrahl von $lower bis $upper${overview?' in Zehnerschritten':''}. Start bei $start${endpoint==null?'':', bekanntes Ziel $endpoint'}.',
        child:LayoutBuilder(builder:(context,c){
          final usable=math.max(0.0,c.maxWidth-2*inset);
          final span=upper-lower;
          final labelStep=overview?(usable/5>=glyph.width+8?20:usable/2>=glyph.width+6?50:100)
              :(usable/4>=glyph.width+8?5:usable/2>=glyph.width+6?10:20);
          return Column(children:[
            SizedBox(height:44,width:double.infinity,child:CustomPaint(
              key:const ValueKey('workbook-ten-bridge-ticks'),
              painter:TenBridgeTicksPainter(start:start,endpoint:endpoint,inset:inset,
                lower:lower,upper:upper,tickStep:tickStep,color:colors.onSurface,accent:colors.primary))),
            SizedBox(height:glyph.height+4,child:Stack(children:[
              for(var n=lower;n<=upper;n+=labelStep)
                Positioned(left:inset+usable*(n-lower)/span-glyph.width/2,
                  width:glyph.width+2,top:0,
                  child:Center(child:WorkbookGlyphText('$n',style:labelStyle))),
            ])),
          ]);
        })),
      ],
      if(showHelp)...[
        const SizedBox(height:6),
        if(complement)...[
          for(var i=1;i<stops.length;i++)open('${stops[i-1]} + ? = ${stops[i]}'),
          open('${List.filled(stops.length-1,'?').join(' + ')} = ?'),
        ]else if(takeAway&&given.upperRange&&wholeTens>0)...[
          open('${given.b} = $wholeTens + ?'),
          open('${given.a} − $wholeTens = ?'),
          const Text('Gehe von deinem Zwischenwert bis zum Zehner.',textAlign:TextAlign.center),
          open('? − ? = ?'),
          const Text('Ziehe den noch offenen Teil ab.',textAlign:TextAlign.center),
          open('? − ? = ?'),
        ]else...[
          open('${given.a} ${given.op} ? = ${given.bridge}'),open('? + ? = ${given.b}'),open('${given.bridge} ${given.op} ? = ?'),
        ],
      ],
    ]);
  }
}

/// Equally spaced ticks over a public axis. The first-hop local window
/// has one tick per unit; a wider overview has one per ten.
class TenBridgeTicksPainter extends CustomPainter{
  const TenBridgeTicksPainter({required this.start,required this.endpoint,required this.inset,required this.color,required this.accent,
    this.lower=0,this.upper=20,this.tickStep=1});
  final int start,lower,upper,tickStep;
  final int? endpoint;
  final double inset;
  final Color color,accent;
  double xForValue(int value,double width)=>inset+math.max(0.0,width-2*inset)*(value-lower)/(upper-lower);
  List<double> tickPositions(double width)=>List.generate((upper-lower)~/tickStep+1,(n)=>xForValue(lower+n*tickStep,width),growable:false);
  @override
  void paint(Canvas canvas,Size size){
    final y=size.height*.65;
    double x(int n)=>xForValue(n,size.width);
    final pen=Paint()..color=color..strokeWidth=1.5;
    canvas.drawLine(Offset(x(lower),y),Offset(x(upper),y),pen);
    for(var n=lower;n<=upper;n+=tickStep){
      final major=tickStep==10?n%50==0:n%5==0;
      canvas.drawLine(Offset(x(n),y-(major?9:5)),Offset(x(n),y+(major?9:5)),pen);
    }
    canvas.drawCircle(Offset(x(start),y-13),5,Paint()..color=accent);
    if(endpoint!=null){
      canvas.drawCircle(Offset(x(endpoint!),y-13),5,Paint()..color=accent..style=PaintingStyle.stroke..strokeWidth=2);
    }
  }
  @override
  bool shouldRepaint(covariant TenBridgeTicksPainter old)=>old.start!=start||old.endpoint!=endpoint||old.inset!=inset||old.color!=color||old.accent!=accent||
    old.lower!=lower||old.upper!=upper||old.tickStep!=tickStep;
}
