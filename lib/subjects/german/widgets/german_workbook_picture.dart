import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Original, font-independent workbook pictograms. They never paint text;
/// the existing task description is supplied by the surrounding Semantics.
class GermanWorkbookPicturePainter extends CustomPainter {
  const GermanWorkbookPicturePainter(this.taskId);
  final String taskId;

  static const supportedIds = <String>{
    'g1-read-word-sonne', 'g1-read-word-blume', 'g1-read-word-regen',
    'g1-read-word-tiger', 'g1-read-word-wolke', 'g1-read-word-hase',
    'g1-read-word-ball', 'g1-read-word-brot', 'g1-read-word-mond',
    'g1-read-word-fisch', 'g1-read-word-katze', 'g1-read-word-hund',
    'g1-read-word-maus', 'g1-read-word-auto', 'g1-read-word-apfel',
    'g1-read-word-baum', 'g1-read-word-buch', 'g1-read-word-hand',
    'g1-read-word-nase', 'g1-read-word-hose', 'g1-read-word-tasse',
    'g1-read-word-pinsel', 'g1-read-word-stern', 'g1-read-word-tuer',
  };

  static const _ink=Color(0xff3f4753);
  static const _paper=Color(0xfffbf4dd);
  static const _yellow=Color(0xffffce64);
  static const _orange=Color(0xffed9747);
  static const _blue=Color(0xff83c4de);
  static const _darkBlue=Color(0xff387ea6);
  static const _green=Color(0xff78b873);
  static const _darkGreen=Color(0xff447b59);
  static const _red=Color(0xffdf7771);
  static const _brown=Color(0xffad7955);
  static const _cream=Color(0xffefcf9b);
  static const _grey=Color(0xffb3bdc7);
  static const _pink=Color(0xffe6a3a8);
  static const _skin=Color(0xffe9bd99);
  static const _white=Color(0xfffffcf3);

  @override
  void paint(Canvas canvas, Size size) {
    final scale=math.min(size.width/120,size.height/90);
    canvas.save();
    canvas.translate((size.width-120*scale)/2,(size.height-90*scale)/2);
    canvas.scale(scale);
    Paint fill(Color color)=>Paint()..color=color..style=PaintingStyle.fill;
    Paint outline([Color color=_ink,double width=2.2])=>Paint()
      ..color=color..style=PaintingStyle.stroke..strokeWidth=width
      ..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    void shape(Path path,Color color,{Color border=_ink,double width=2.2}){
      canvas.drawPath(path,fill(color));canvas.drawPath(path,outline(border,width));
    }
    void oval(double x,double y,double w,double h,Color color,{Color border=_ink,double width=2.2}){
      final r=Rect.fromCenter(center:Offset(x,y),width:w,height:h);
      canvas.drawOval(r,fill(color));canvas.drawOval(r,outline(border,width));
    }
    void dot(double x,double y,double radius,[Color color=_ink])=>canvas.drawCircle(Offset(x,y),radius,fill(color));
    void line(double x,double y,double xx,double yy,[Color color=_ink,double width=2.2])=>
        canvas.drawLine(Offset(x,y),Offset(xx,yy),outline(color,width));
    void curve(Path path,[Color color=_ink,double width=2.2])=>canvas.drawPath(path,outline(color,width));
    void box(double x,double y,double w,double h,double radius,Color color){
      final r=RRect.fromRectAndRadius(Rect.fromLTWH(x,y,w,h),Radius.circular(radius));
      canvas.drawRRect(r,fill(color));canvas.drawRRect(r,outline());
    }
    Path poly(List<Offset> points)=>Path()..addPolygon(points,true);
    void star(double x,double y,double outer,double inner,Color color){
      final points=<Offset>[];
      for(var i=0;i<10;i++){
        final a=-math.pi/2+i*math.pi/5;final r=i.isEven?outer:inner;
        points.add(Offset(x+math.cos(a)*r,y+math.sin(a)*r));
      }
      shape(poly(points),color);
    }
    void cloud(double x,double y,double k,Color color){
      final p=Path()..moveTo(x-32*k,y+12*k)
          ..cubicTo(x-47*k,y+10*k,x-47*k,y-12*k,x-28*k,y-14*k)
          ..cubicTo(x-27*k,y-32*k,x-5*k,y-39*k,x+7*k,y-23*k)
          ..cubicTo(x+20*k,y-31*k,x+37*k,y-16*k,x+33*k,y-5*k)
          ..cubicTo(x+49*k,y-3*k,x+48*k,y+12*k,x+31*k,y+14*k)
          ..close();
      shape(p,color);
    }
    void eyes(double y,{double left=48,double right=72}){
      dot(left,y,2.7);dot(right,y,2.7);
      dot(left-.7,y-.9,.7,_white);dot(right-.7,y-.9,.7,_white);
    }
    void muzzle(double y,Color color){
      oval(60,y,31,20,color,width:1.6);
      shape(poly([Offset(55,y-5),Offset(65,y-5),Offset(60,y)]),_ink,width:1);
      curve(Path()..moveTo(60,y)..quadraticBezierTo(55,y+7,49,y+4));
      curve(Path()..moveTo(60,y)..quadraticBezierTo(65,y+7,71,y+4));
    }
    void whiskers(double y){
      line(43,y,24,y-5,_ink,1.3);line(42,y+4,23,y+5,_ink,1.3);
      line(77,y,96,y-5,_ink,1.3);line(78,y+4,97,y+5,_ink,1.3);
    }

    switch(taskId){
      case 'g1-read-word-sonne':
        for(var i=0;i<12;i++){
          final a=i*math.pi/6;
          line(60+math.cos(a)*27,45+math.sin(a)*27,
            60+math.cos(a)*37,45+math.sin(a)*37,_orange,4);
        }
        oval(60,45,43,43,_yellow,border:_brown);
        break;
      case 'g1-read-word-blume':
        line(60,42,60,81,_darkGreen,4);
        shape(Path()..moveTo(60,69)..quadraticBezierTo(42,46,29,60)
          ..quadraticBezierTo(40,78,60,69)..close(),_green);
        shape(Path()..moveTo(61,62)..quadraticBezierTo(77,44,89,52)
          ..quadraticBezierTo(79,72,61,62)..close(),_green);
        for(var i=0;i<8;i++){
          final a=i*math.pi/4;
          oval(60+math.cos(a)*19,32+math.sin(a)*19,23,23,_pink,width:1.7);
        }
        oval(60,32,25,25,_yellow);
        dot(56,29,1.5,_brown);dot(64,29,1.5,_brown);dot(60,35,1.5,_brown);
        break;
      case 'g1-read-word-regen':
        cloud(60,35,.95,_grey);
        for(var i=0;i<5;i++){
          final x=30.0+i*15; final y=57.0+(i.isOdd?10:0);
          line(x,y,x-5,y+11,_darkBlue,4);
        }
        break;
      case 'g1-read-word-wolke':
        cloud(60,48,1.04,_white);
        curve(Path()..moveTo(30,53)..quadraticBezierTo(48,63,69,55),_blue,1.8);
        break;
      case 'g1-read-word-tiger':
        oval(30,27,24,24,_orange);oval(90,27,24,24,_orange);
        oval(30,27,13,13,_cream,width:1);oval(90,27,13,13,_cream,width:1);
        oval(60,49,74,60,_orange);
        for(final x in [45.0,60.0,75.0]){
          shape(poly([Offset(x-5,21),Offset(x+5,21),Offset(x,34)]),_ink,width:1);
        }
        shape(poly([const Offset(24,37),const Offset(41,43),const Offset(25,46)]),_ink,width:1);
        shape(poly([const Offset(96,37),const Offset(79,43),const Offset(95,46)]),_ink,width:1);
        eyes(45);muzzle(59,_white);whiskers(60);break;
      case 'g1-read-word-hase':
        oval(46,27,17,48,_grey);oval(74,27,17,48,_grey);
        oval(46,27,7,32,_pink,width:1);oval(74,27,7,32,_pink,width:1);
        oval(60,58,65,43,_grey);
        eyes(53);muzzle(65,_white);whiskers(67);
        box(56,72,8,7,1,_white);break;
      case 'g1-read-word-ball':
        oval(60,45,70,70,_white);
        final center=poly([const Offset(60,30),const Offset(74,40),const Offset(69,57),
          const Offset(51,57),const Offset(46,40)]);
        shape(center,_ink,width:1);
        line(60,30,60,12);line(74,40,92,34);line(69,57,79,72);
        line(51,57,41,72);line(46,40,28,34);
        shape(poly([const Offset(53,11),const Offset(67,11),const Offset(60,17)]),_ink,width:1);
        shape(poly([const Offset(90,29),const Offset(95,39),const Offset(88,45)]),_ink,width:1);
        shape(poly([const Offset(30,29),const Offset(25,39),const Offset(32,45)]),_ink,width:1);
        break;
      case 'g1-read-word-brot':
        shape(Path()..moveTo(17,58)..cubicTo(5,44,20,19,44,17)
          ..cubicTo(72,10,99,22,102,45)
          ..lineTo(102,65)..quadraticBezierTo(94,77,76,77)
          ..lineTo(31,77)..quadraticBezierTo(16,75,17,58)..close(),_brown);
        shape(Path()..moveTo(67,35)..cubicTo(71,20,96,24,102,43)
          ..lineTo(102,65)..quadraticBezierTo(92,75,69,72)
          ..close(),_cream);
        for(var i=0;i<3;i++){curve(Path()..moveTo(30.0+i*13,28)..quadraticBezierTo(35.0+i*13,34,32.0+i*13,40),_cream,4);}
        dot(80,48,1.8,_brown);dot(91,58,1.5,_brown);dot(78,62,1.5,_brown);break;
      case 'g1-read-word-mond':
        shape(Path()..moveTo(72,9)..cubicTo(24,8,20,75,68,80)
          ..quadraticBezierTo(86,78,96,63)..cubicTo(62,72,45,30,72,9)..close(),_yellow);
        star(91,24,7,3,_yellow);break;
      case 'g1-read-word-fisch':
        shape(poly([const Offset(84,45),const Offset(110,25),const Offset(109,65)]),_orange);
        oval(55,45,71,43,_blue);
        shape(Path()..moveTo(50,27)..quadraticBezierTo(60,8,74,27)..close(),_darkBlue);
        shape(Path()..moveTo(54,44)..quadraticBezierTo(72,40,69,55)..close(),_darkBlue,width:1.5);
        dot(32,40,3.8);curve(Path()..moveTo(24,51)..quadraticBezierTo(30,54,34,50));
        curve(Path()..moveTo(43,32)..quadraticBezierTo(53,44,43,57),_darkBlue,1.8);break;
      case 'g1-read-word-katze':
        shape(poly([const Offset(27,42),const Offset(24,10),const Offset(50,30)]),_grey);
        shape(poly([const Offset(93,42),const Offset(96,10),const Offset(70,30)]),_grey);
        shape(poly([const Offset(30,27),const Offset(29,17),const Offset(41,28)]),_pink,width:1);
        shape(poly([const Offset(90,27),const Offset(91,17),const Offset(79,28)]),_pink,width:1);
        oval(60,52,75,54,_grey);eyes(45);muzzle(60,_white);whiskers(60);break;
      case 'g1-read-word-hund':
        shape(Path()..moveTo(33,24)..cubicTo(9,11,8,38,19,63)
          ..quadraticBezierTo(30,70,38,44)..close(),_brown);
        shape(Path()..moveTo(87,24)..cubicTo(111,11,112,38,101,63)
          ..quadraticBezierTo(90,70,82,44)..close(),_brown);
        oval(60,48,62,61,_cream);
        oval(44,40,20,25,_brown,border:_brown,width:1);
        eyes(42);muzzle(59,_white);break;
      case 'g1-read-word-maus':
        oval(34,26,32,36,_grey);oval(86,26,32,36,_grey);
        oval(34,26,19,23,_pink,width:1);oval(86,26,19,23,_pink,width:1);
        shape(Path()..moveTo(30,53)..cubicTo(29,19,91,19,90,53)
          ..quadraticBezierTo(86,74,60,81)..quadraticBezierTo(34,74,30,53)..close(),_grey);
        eyes(47);dot(60,70,5,_pink);whiskers(66);break;
      case 'g1-read-word-auto':
        shape(Path()..moveTo(13,57)..lineTo(16,43)..lineTo(30,39)
          ..lineTo(42,20)..lineTo(79,20)..lineTo(96,39)
          ..lineTo(105,43)..lineTo(108,64)..lineTo(13,64)..close(),_red);
        shape(poly([const Offset(36,38),const Offset(45,24),const Offset(58,24),const Offset(58,38)]),_blue,width:1.5);
        shape(poly([const Offset(64,24),const Offset(77,24),const Offset(90,38),const Offset(64,38)]),_blue,width:1.5);
        oval(33,65,21,21,_ink);oval(88,65,21,21,_ink);
        oval(33,65,9,9,_grey,width:1);oval(88,65,9,9,_grey,width:1);
        box(15,46,9,8,2,_yellow);box(99,47,7,7,2,_yellow);break;
      case 'g1-read-word-apfel':
        shape(Path()..moveTo(60,28)..cubicTo(35,10,13,32,22,58)
          ..cubicTo(28,78,48,86,60,75)..cubicTo(72,86,92,78,98,58)
          ..cubicTo(107,32,85,10,60,28)..close(),_red);
        curve(Path()..moveTo(60,27)..quadraticBezierTo(56,13,64,7),_brown,4);
        shape(Path()..moveTo(62,20)..quadraticBezierTo(75,3,95,11)
          ..quadraticBezierTo(87,27,62,20)..close(),_green);
        curve(Path()..moveTo(34,37)..quadraticBezierTo(29,44,32,52),_white,3);break;
      case 'g1-read-word-baum':
        shape(poly([const Offset(53,78),const Offset(57,42),const Offset(66,42),const Offset(70,78)]),_brown);
        line(61,59,45,44,_brown,5);line(65,59,80,40,_brown,5);
        oval(36,35,39,39,_green);oval(60,24,43,43,_green);
        oval(83,36,39,39,_green);oval(60,43,52,37,_green);
        break;
      case 'g1-read-word-buch':
        shape(Path()..moveTo(12,21)..quadraticBezierTo(37,13,60,29)
          ..quadraticBezierTo(83,13,108,21)..lineTo(108,70)
          ..quadraticBezierTo(84,63,60,78)..quadraticBezierTo(36,63,12,70)..close(),_darkBlue);
        shape(Path()..moveTo(16,18)..quadraticBezierTo(40,10,60,26)
          ..lineTo(60,72)..quadraticBezierTo(39,57,16,64)..close(),_white);
        shape(Path()..moveTo(60,26)..quadraticBezierTo(80,10,104,18)
          ..lineTo(104,64)..quadraticBezierTo(81,57,60,72)..close(),_white);
        for(var i=0;i<3;i++){
          final y=32.0+i*10;
          curve(Path()..moveTo(25,y-3)..quadraticBezierTo(40,y-5,52,y+4),_grey,1.5);
          curve(Path()..moveTo(68,y+4)..quadraticBezierTo(80,y-5,95,y-3),_grey,1.5);
        }break;
      case 'g1-read-word-hand':
        shape(Path()..moveTo(45,81)..lineTo(45,69)..quadraticBezierTo(34,61,24,47)
          ..quadraticBezierTo(18,38,25,34)..quadraticBezierTo(31,31,40,42)
          ..lineTo(40,17)..quadraticBezierTo(40,8,47,9)..quadraticBezierTo(52,9,52,17)
          ..lineTo(52,34)..lineTo(54,10)..quadraticBezierTo(55,3,61,5)..quadraticBezierTo(66,6,66,13)
          ..lineTo(66,33)..lineTo(70,15)..quadraticBezierTo(72,8,78,11)..quadraticBezierTo(83,13,81,20)
          ..lineTo(79,39)..lineTo(86,26)..quadraticBezierTo(90,20,95,25)..quadraticBezierTo(99,29,94,38)
          ..lineTo(86,62)..quadraticBezierTo(82,71,76,73)..lineTo(76,81)..close(),_skin);
        curve(Path()..moveTo(43,50)..quadraticBezierTo(57,45,65,56),_brown,1.5);
        break;
      case 'g1-read-word-nase':
        // Recognizable profile of a nose, not a generic face icon.
        shape(Path()..moveTo(42,12)..quadraticBezierTo(58,10,64,27)
          ..quadraticBezierTo(69,40,80,49)..quadraticBezierTo(86,60,74,63)
          ..lineTo(66,63)..quadraticBezierTo(58,77,45,67)
          ..quadraticBezierTo(35,65,36,55)..quadraticBezierTo(44,43,42,12)..close(),_skin);
        curve(Path()..moveTo(47,59)..quadraticBezierTo(51,51,59,58),_brown,2.5);
        curve(Path()..moveTo(67,58)..quadraticBezierTo(73,54,77,57),_brown,2.5);
        break;
      case 'g1-read-word-hose':
        shape(poly([const Offset(34,12),const Offset(86,12),const Offset(95,79),
          const Offset(66,79),const Offset(60,43),const Offset(54,79),
          const Offset(25,79)]),_darkBlue);
        line(34,23,86,23,_ink,2);line(60,24,60,41,_ink,2);
        dot(60,17,2,_cream);
        curve(Path()..moveTo(38,25)..quadraticBezierTo(40,35,50,37),_blue,2);
        curve(Path()..moveTo(82,25)..quadraticBezierTo(80,35,70,37),_blue,2);break;
      case 'g1-read-word-tasse':
        // Handle before cup so their join is clean.
        oval(89,44,35,39,_blue);oval(92,44,19,24,_white,width:1.6);
        shape(Path()..moveTo(20,25)..lineTo(85,25)..lineTo(82,65)
          ..quadraticBezierTo(77,78,52,78)..quadraticBezierTo(27,78,23,65)..close(),_blue);
        oval(52,25,65,18,_white);oval(52,25,52,10,_brown,width:1);
        break;
      case 'g1-read-word-pinsel':
        shape(Path()..moveTo(30,73)..lineTo(73,25)..quadraticBezierTo(78,19,82,23)
          ..quadraticBezierTo(86,27,81,32)..lineTo(38,80)..quadraticBezierTo(30,84,29,78)..close(),_brown);
        shape(poly([const Offset(68,29),const Offset(78,40),const Offset(91,26),const Offset(81,16)]),_grey);
        shape(Path()..moveTo(81,16)..quadraticBezierTo(95,1,106,5)
          ..quadraticBezierTo(110,18,91,26)..close(),_orange);
        curve(Path()..moveTo(90,10)..quadraticBezierTo(98,7,103,7),_brown,1.5);break;
      case 'g1-read-word-stern':
        star(60,45,36,16,_yellow);break;
      case 'g1-read-word-tuer':
        box(32,8,56,74,2,_brown);
        shape(poly([const Offset(40,15),const Offset(77,20),const Offset(77,72),const Offset(40,78)]),_cream);
        line(40,15,40,78,_brown,2);
        box(46,26,24,21,2,_paper);dot(71,53,3.2,_ink);
        break;
      default:
        // Neutral fallback; never guess a picture from the answer string.
        oval(60,45,55,55,_paper,border:_grey);
        curve(Path()..moveTo(49,33)..cubicTo(50,21,73,21,73,34)
          ..quadraticBezierTo(73,43,62,46)..lineTo(62,53),_ink,4);
        dot(62,63,2.6);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GermanWorkbookPicturePainter oldDelegate) => oldDelegate.taskId!=taskId;
}
