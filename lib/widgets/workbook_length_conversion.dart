import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/length_conversion_given.dart';

/// Open conversion ladder. The source number is given; intermediate and target
/// numbers are blank. Reference step factors only appear inside requested help.
class WorkbookUnitConversion extends StatelessWidget{
  const WorkbookUnitConversion({super.key,required this.given,this.reference=false});
  final UnitConversionGiven given;
  static Widget forGiven({Key? key,required UnitConversionGiven given,bool reference=false})=>
    given is LengthConversionGiven?WorkbookLengthConversion(key:key,given:given,reference:reference)
      :WorkbookUnitConversion(key:key,given:given,reference:reference);
  final bool reference;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    Widget station(int index)=>Container(
      key:ValueKey('workbook-length-station-$index'),
      constraints:const BoxConstraints(minHeight:60),
      decoration:BoxDecoration(
        border:Border.all(color:colors.outlineVariant),
        borderRadius:BorderRadius.circular(6),
        color:colors.surface,
      ),
      alignment:Alignment.center,
      padding:const EdgeInsets.all(6),
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(index==0?'Start':index==given.units.length-1?'Ziel':'Etappe',
          textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall),
        Text('${index==0?given.source:'?'} ${given.units[index]}',
          textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w900)),
      ]),
    );
    Widget step(int index,bool vertical)=>Column(mainAxisSize:MainAxisSize.min,children:[
      Icon(vertical?Icons.arrow_downward_rounded:Icons.arrow_forward_rounded,
        size:18,color:colors.onSurface),
      if(reference)Text('${given.operation} ${given.stepFactors[index]}',
        key:ValueKey('workbook-length-reference-$index'),
        textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700)),
    ]);
    return LayoutBuilder(builder:(context,constraints){
      final vertical=constraints.maxWidth<300||MediaQuery.textScalerOf(context).scale(14)>22;
      final children=<Widget>[
        for(var i=0;i<given.units.length;i++)...[
          if(vertical)station(i)else Expanded(child:station(i)),
          if(i<given.stepFactors.length)
            Padding(padding:const EdgeInsets.all(4),child:step(i,vertical)),
        ],
      ];
      final ladder=vertical?Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:children)
          :Row(crossAxisAlignment:CrossAxisAlignment.center,children:children);
      if(given is LengthConversionGiven)return ladder;
      return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Text(switch(given.dimension){'Masse'=>'Dieselbe Masse','Zeit'=>'Dieselbe Zeitdauer','Geld'=>'Derselbe Geldwert',_=>'Dasselbe Fassungsvermögen'},textAlign:TextAlign.center),
        const SizedBox(height:6),ladder,
        if(reference)...[
          const SizedBox(height:8),
          if(given.dimension=='Zeit')WorkbookTimeUnitReference(given:given)
          else if(given.dimension=='Geld')const WorkbookEuroReference()
          else WorkbookThousandReference(given:given),
        ],
      ]);
    });
  }
}

/// A single reference euro exchanged for ten actual 10-cent coins,
/// not a representation of the current task's full result.
class WorkbookEuroReference extends StatelessWidget {
  const WorkbookEuroReference({super.key});
  @override
  Widget build(BuildContext context) {
    final colors=Theme.of(context).colorScheme;
    return Column(key:const ValueKey('workbook-euro-reference'),
      crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('Eine Referenzmünze: 1 €',style:TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:6),
      LayoutBuilder(builder:(context,constraints){
        final largeText=MediaQuery.textScalerOf(context).scale(14)>22;
        // Two groups of five, either two horizontal rows or two vertical
        // columns when the full-size coin labels need more room.
        final columns=largeText||constraints.maxWidth<270?2:5;
        final diameter=math.min(constraints.maxWidth/columns-6,largeText?90.0:64.0);
        return Column(children:[
          for(var row=0;row<10~/columns;row++)
            Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              for(var col=0;col<columns;col++)Padding(
                padding:const EdgeInsets.all(3),child:Container(
                key:ValueKey('workbook-euro-ten-cent-${row*columns+col}'),
                width:diameter,height:diameter,alignment:Alignment.center,
                padding:const EdgeInsets.all(4),
                decoration:BoxDecoration(shape:BoxShape.circle,color:colors.tertiaryContainer,
                  border:Border.all(color:colors.outline)),
                child:const Text('10\nct',textAlign:TextAlign.center,
                  style:TextStyle(fontWeight:FontWeight.w700)),
              )),
            ]),
        ]);
      }),
      const Text('Zehn 10-Cent-Münzen haben denselben Wert wie eine 1-Euro-Münze.'),
      const Text('Nutze diese Beziehung für den gegebenen Geldbetrag. Berechne die gesuchte Zahl selbst.'),
    ]);
  }
}

/// Existing widget type retained for length previews and regression tests.
class WorkbookLengthConversion extends WorkbookUnitConversion{
  const WorkbookLengthConversion({super.key,required super.given,super.reference});
}

/// One large reference unit as ten equal packages of 100 small units.
/// This is a general relation, never the number for the current exercise.
class WorkbookThousandReference extends StatelessWidget{
  const WorkbookThousandReference({super.key,required this.given});
  final UnitConversionGiven given;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Column(key:const ValueKey('workbook-thousand-reference'),
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Beispiel für 1 ${given.from}',style:const TextStyle(fontWeight:FontWeight.w800)),
        const SizedBox(height:4),
        LayoutBuilder(builder:(context,constraints){
          // Exactly ten equal pieces, arranged in two groups of five.
          final width=constraints.maxWidth;
          final piece=width/5;
          return Column(children:[
            for(var row=0;row<2;row++)Row(children:[
              for(var col=0;col<5;col++)
                SizedBox(width:piece,height:28,child:Container(
                  key:ValueKey('workbook-thousand-piece-${row*5+col}'),
                  margin:const EdgeInsets.all(2),
                  decoration:BoxDecoration(
                    border:Border.all(color:colors.outline),
                    color:colors.secondaryContainer,
                    borderRadius:BorderRadius.circular(3),
                  ),
                  child:Icon(given.dimension=='Masse'?Icons.square_outlined:Icons.water_drop_outlined,size:16),
                )),
            ]),
          ]);
        }),
        Text('Jeder Abschnitt steht für 100 ${given.to}.',
          style:const TextStyle(fontWeight:FontWeight.w700)),
        const Text('Nutze dieses Bündelprinzip für die gegebene Anzahl großer Einheiten.'),
      ]);
  }
}

/// One reference unit only, never the number of units for the current task.
class WorkbookTimeUnitReference extends StatelessWidget{
  const WorkbookTimeUnitReference({super.key,required this.given});
  final UnitConversionGiven given;
  @override
  Widget build(BuildContext context){
    final factor=given.factor;
    final small=given.dividing?given.from:given.to;
    final large=given.dividing?given.to:given.from;
    final colors=Theme.of(context).colorScheme;
    return Column(key:const ValueKey('workbook-time-unit-reference'),
      crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('Eine Referenzeinheit: 1 ${large=='Wochen'?'Woche':large=='Tage'?'Tag':large}',
          style:const TextStyle(fontWeight:FontWeight.w800)),
        const SizedBox(height:6),
        if(factor==60) ...[
          Center(child:Semantics(image:true,label:'Kreis mit 60 gleich verteilten Strichen in zwölf Fünfergruppen.',
            child:CustomPaint(
              key:const ValueKey('workbook-time-sixty-ticks'),
              size:const Size(116,116),painter:WorkbookSixtyTickPainter(colors.onSurface),
            ),
          )),
          Text('12 Fünfergruppen. Jeder Strich steht für 1 $small.'),
        ] else ...[
          LayoutBuilder(builder:(context,constraints){
            final columns=factor==7?7:12;
            final width=constraints.maxWidth/columns;
            return Column(children:[
              for(var row=0;row<factor~/columns;row++)Row(children:[
                for(var col=0;col<columns;col++)
                  SizedBox(width:width,height:28,child:Container(
                    key:ValueKey('workbook-time-reference-cell-${row*columns+col}'),
                    margin:const EdgeInsets.all(1.5),
                    decoration:BoxDecoration(
                      color:colors.secondaryContainer,
                      border:Border.all(color:colors.outline),
                      borderRadius:BorderRadius.circular(3),
                    ),
                  )),
              ]),
            ]);
          }),
          Text(factor==7?'Sieben gleich große Tagesfelder.':'Zwei Reihen mit je zwölf Stundenfeldern.'),
        ],
        const Text('Nutze die feste Beziehung für deine eigene Umrechnung.'),
      ],
    );
  }
}

class WorkbookSixtyTickPainter extends CustomPainter{
  const WorkbookSixtyTickPainter(this.color);
  final Color color;
  static const tickCount=60;
  @override
  void paint(Canvas canvas,Size size){
    final center=size.center(Offset.zero),radius=size.shortestSide*.43;
    final circle=Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=1.5;
    canvas.drawCircle(center,radius,circle);
    final tick=Paint()..color=color..strokeWidth=1.4;
    for(var i=0;i<tickCount;i++){
      final a=-math.pi/2+i*2*math.pi/tickCount;
      final direction=Offset(math.cos(a),math.sin(a));
      canvas.drawLine(center+direction*(radius-(i%5==0?9:4)),center+direction*radius,tick);
    }
  }
  @override
  bool shouldRepaint(covariant WorkbookSixtyTickPainter old)=>old.color!=color;
}
