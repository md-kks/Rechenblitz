import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/cube_net.dart';
import 'workbook_text_layout.dart';

/// Exact connected squares, drawn identically regardless of the fold answer.
class WorkbookCubeNet extends StatelessWidget {
  const WorkbookCubeNet({super.key,required this.given});
  final CubeNetGiven given;
  @override
  Widget build(BuildContext context) {
    final occupied=given.cells.toSet();
    final cols=given.cells.map((c)=>c.x).reduce(math.max)+1;
    final rows=given.cells.map((c)=>c.y).reduce(math.max)+1;
    final color=Theme.of(context).colorScheme;
    const style=TextStyle(fontSize:18,fontWeight:FontWeight.w900);
    final glyph=workbookGlyphSize(context,'B',style);
    final minimum=math.max(32.0,math.max(glyph.width,glyph.height)+6);
    return Semantics(
      label:'Netz aus sechs Quadraten',
      child:LayoutBuilder(builder:(context,constraints){
        final available=math.min(320.0,constraints.maxWidth);
        final side=math.max(minimum,math.min(60.0,available/cols));
        return Center(child:SingleChildScrollView(scrollDirection:Axis.horizontal,
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            for(var y=0;y<rows;y++)
              Row(mainAxisSize:MainAxisSize.min,children:[
                for(var x=0;x<cols;x++)
                  SizedBox(width:side,height:side,child:occupied.contains(GridCell(x,y))
                    ? Semantics(
                        label:'Quadrat, Reihe ${y+1}, Spalte ${x+1}${given.labels[GridCell(x,y)]==null?'':', Fläche ${given.labels[GridCell(x,y)]}'}',
                        child:Container(
                          key:ValueKey('workbook-cube-cell-$x-$y'),
                          decoration:BoxDecoration(
                            color:color.primaryContainer,
                            border:Border.all(color:color.onSurface,width:1),
                          ),
                          alignment:Alignment.center,
                          child:given.labels[GridCell(x,y)]==null?null:
                            WorkbookGlyphText(given.labels[GridCell(x,y)]!,style:style),
                        ),
                      ):null),
              ]),
          ]),
        ));
      }),
    );
  }
}
