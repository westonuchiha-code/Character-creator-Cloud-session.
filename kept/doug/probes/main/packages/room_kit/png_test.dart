import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:image/image.dart' as img;
void main(){test('x',(){final w=Stopwatch(); var a=0,b=0,c=0,same=true;
 for(final k in roomTextures.keys.where((k)=>k.startsWith('sp_')).toList()){final t=roomTextures[k]!; final px=t.pixels;
  w..reset()..start(); final i=img.Image(width:t.w,height:t.h,numChannels:3); for(var y=0;y<t.h;y++)for(var x=0;x<t.w;x++){final c=px[y*t.w+x];i.setPixelRgb(x,y,(c>>16)&255,(c>>8)&255,c&255);} a+=w.elapsedMicroseconds;
  w.reset(); final p=img.encodePng(i,level:9); b+=w.elapsedMicroseconds;
  w.reset(); final u=Uint8List(px.length*3); for(var q=0,o=0;q<px.length;q++){final c=px[q];u[o++]=c>>16;u[o++]=c>>8;u[o++]=c;} final j=img.Image.fromBytes(width:t.w,height:t.h,bytes:u.buffer,numChannels:3); c+=w.elapsedMicroseconds;
  final p2=img.encodePng(j,level:9); same=same&&p.length==p2.length&&[for(var q=0;q<p.length;q++)p[q]==p2[q]].every((v)=>v);}
 print('Q fill ${a~/1000} encode ${b~/1000} fastfill ${c~/1000} same $same');});}
