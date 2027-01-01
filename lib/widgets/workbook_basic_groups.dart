import 'package:flutter/material.dart';
import '../models/basic_groups_given.dart';

/// Exact rectangle for multiplication. Division shows the given
/// dividend in neutral rows of ten, not a pre-computed equal partition.
class WorkbookBasicGroups extends StatelessWidget{
  const WorkbookBasicGroups({super.key,required this.given,this.showHelp=false,this.showGivens=true});
  final BasicGroupsGiven given;
  final bool showHelp,showGivens;
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final rows=given.divide?(given.a+9)~/10:given.a;
    final columns=given.divide?10:given.b;
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(showGivens)...[
        Text(given.divide?'${given.a} Punkte auf ${given.b} Gruppen verteilen':'${given.a} Reihen mit je ${given.b} Punkten',textAlign:TextAlign.center),
        const SizedBox(height:4),
        if(rows==0||columns==0)const Text('Keine Punkte',textAlign:TextAlign.center)
        else Center(child:Semantics(label:given.divide?'Gegebene Menge: ${given.a} Punkte':'${given.a} Reihen mit je ${given.b} Punkten',
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            for(var r=0;r<rows;r++)Row(key:ValueKey('workbook-basic-row-$r'),mainAxisSize:MainAxisSize.min,children:[
              for(var c=0;c<columns;c++)
                if(!given.divide||r*10+c<given.a)
                  Container(key:ValueKey('workbook-basic-dot-$r-$c'),width:12,height:12,margin:EdgeInsets.only(left:c==5?5:1,right:1,top:r==5?5:1,bottom:1),
                    decoration:BoxDecoration(shape:BoxShape.circle,color:colors.primary)),
            ]),
          ]))),
      ],
      if(showHelp)...[
        const SizedBox(height:8),
        Text(given.divide?'${given.b} × ? = ${given.a}':'${given.a} × ${given.b} = ?',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w800)),
      ],
    ]);
  }
}
