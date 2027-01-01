import 'dart:io'; import 'package:font_kit/font_kit.dart';
void main(List<String> a){ final buf=PixelBuffer(900,8*70); buf.fillRect(0,0,900,560,0xFF1A0A30); var y=4;
 for(final f in allFonts){final font=buildFontById(f.id)!; final st=PixelTextStyle(scale:2,color:0xFFFFFFFF); final t='${f.id} ${font.cellHeight} Pick a car: Gullwing Coupe 4x4 (stand-in)'; font.drawLayout(buf,font.layout(t,style:st),4,y); y+=70;}
 File(a[0]).writeAsBytesSync(buf.toPng());}
