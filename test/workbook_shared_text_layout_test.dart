import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/widgets/number_answer_pad.dart';
import 'package:rechenblitz/widgets/workbook_text_layout.dart';

void main() {
  testWidgets('Keypad keeps actual enlarged digit glyphs and submits', (tester) async {
    tester.view.physicalSize=const Size(320,640);
    tester.view.devicePixelRatio=1;
    tester.platformDispatcher.textScaleFactorTestValue=2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final answers=<int>[];
    await tester.pumpWidget(MaterialApp(home:Scaffold(
      body:SingleChildScrollView(child:Padding(
        padding:const EdgeInsets.all(16),
        child:NumberAnswerPad(maxValue:100,onAnswer:answers.add),
      )),
    )));
    for(var digit=0;digit<10;digit++){
      final finder=find.text('$digit');
      final paragraph=tester.renderObject<RenderParagraph>(finder);
      final boxes=paragraph.getBoxesForSelection(const TextSelection(baseOffset:0,extentOffset:1));
      expect(boxes,isNotEmpty);
      for(final box in boxes){
        expect(box.left,greaterThanOrEqualTo(-.001));
        expect(box.right,lessThanOrEqualTo(paragraph.size.width+.001));
        expect(box.top,greaterThanOrEqualTo(-.001));
        expect(box.bottom,lessThanOrEqualTo(paragraph.size.height+.001));
      }
      final text=tester.widget<Text>(finder);
      expect(MediaQuery.textScalerOf(tester.element(finder)).scale(text.style!.fontSize!),46);
    }
    await tester.ensureVisible(find.text('8'));await tester.pumpAndSettle();
    await tester.tap(find.text('8'));await tester.pumpAndSettle();
    final submit=find.byKey(const ValueKey('number-pad-submit'));
    await tester.ensureVisible(submit);await tester.pumpAndSettle();
    expect(submit.hitTestable(),findsOneWidget);
    await tester.tap(submit);
    expect(answers,[8]);
    expect(tester.takeException(),isNull);
  });

  for(final (size,scale) in [(const Size(412,915),1.0),(const Size(320,640),2.0)]){
    testWidgets('Long selected choice wraps at ${size.width}/${scale*100}',(tester)async{
      tester.view.physicalSize=size;
      tester.view.devicePixelRatio=1;
      tester.platformDispatcher.textScaleFactorTestValue=scale;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const label='Ausgleichen: eine Zahl kleiner, die andere gleich viel größer';
      var selected=false;
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:Padding(
        padding:const EdgeInsets.all(16),
        child:StatefulBuilder(builder:(context,setState)=>WorkbookChoiceTile(
          label:label,selected:selected,onPressed:()=>setState(()=>selected=!selected),
        )),
      ))));
      final finder=find.text(label);
      final paragraph=tester.renderObject<RenderParagraph>(finder);
      for(final match in RegExp(r'\S+').allMatches(label)){
        final boxes=paragraph.getBoxesForSelection(TextSelection(baseOffset:match.start,extentOffset:match.end));
        expect(boxes,isNotEmpty);
        for(final box in boxes)expect(box.right,lessThanOrEqualTo(paragraph.size.width+1));
      }
      await tester.tap(find.byType(OutlinedButton));
      await tester.pumpAndSettle();
      expect(selected,isTrue);
      expect(tester.takeException(),isNull);
    });
  }
}
