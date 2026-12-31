import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/experiment_comparison_given.dart';

/// Aggregate observations by category, not an invented chronological sequence.
/// Equal-sized left-aligned groups use the same tally scale in both rows.
class WorkbookExperimentTally extends StatelessWidget{
  const WorkbookExperimentTally({super.key,required this.given});
  final ExperimentComparisonGiven given;
  @override
  Widget build(BuildContext context){
    final dark=Theme.of(context).brightness==Brightness.dark;
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text('Strichliste: ${given.trials} Versuche',textAlign:TextAlign.center,
        style:const TextStyle(fontWeight:FontWeight.w800)),
      const SizedBox(height:6),
      LayoutBuilder(builder:(context,constraints){
        final side=math.min(30.0,constraints.maxWidth/((given.trials+4)~/5));
        Widget row(String name,int count,Color color){
          final groups=ExperimentComparisonGiven.tallyGroups(count);
          return Semantics(label:'$name: $count beobachtete Ergebnisse',child:Column(mainAxisSize:MainAxisSize.min,
            crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('$name: $count',style:const TextStyle(fontWeight:FontWeight.w700)),
            Row(children:[
              for(var i=0;i<groups.length;i++)CustomPaint(
                key:ValueKey('workbook-experiment-${name.toLowerCase()}-group-$i'),
                size:Size(side,32),painter:WorkbookTallyGroupPainter(groups[i],color)),
              if(count==0)const Text('Keine Striche'),
            ]),
          ]));
        }
        return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          row('Rot',given.red,dark?const Color(0xffff9a9f):const Color(0xff9d2130)),
          const Divider(height:10),
          row('Blau',given.blue,dark?const Color(0xff9bc5ff):const Color(0xff22569b)),
        ]);
      }),
      const SizedBox(height:4),
      const Text('5 Striche = 1 Gruppe. Nur diese Versuche.',
        textAlign:TextAlign.center),
    ]);
  }
}

class WorkbookTallyGroupPainter extends CustomPainter{
  const WorkbookTallyGroupPainter(this.count,this.color);
  final int count;
  final Color color;
  int get verticalStrokes=>math.min(count,4);
  bool get crossingStroke=>count==5;
  @override
  void paint(Canvas canvas,Size size){
    final paint=Paint()..color=color..strokeWidth=1.6..strokeCap=StrokeCap.round;
    final usable=size.width-6;
    for(var i=0;i<verticalStrokes;i++){
      final x=3+usable*(i+1)/5;
      canvas.drawLine(Offset(x,5),Offset(x,size.height-5),paint);
    }
    if(crossingStroke)canvas.drawLine(Offset(3,size.height-8),Offset(size.width-3,8),paint);
  }
  @override
  bool shouldRepaint(covariant WorkbookTallyGroupPainter old)=>count!=old.count||color!=old.color;
}
