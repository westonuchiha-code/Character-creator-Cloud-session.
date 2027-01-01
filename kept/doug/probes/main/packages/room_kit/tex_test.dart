import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main(){test('x',(){for(final t in scrapObjects){final s={for(final p in t.shape().parts)p.tex};print('X ${t.id} ${[for(final x in s)'$x:${roomTextures.containsKey(x)}']}');}
print('X ${[for(final k in roomTextures.keys)if(k.toLowerCase().contains('dirt')||k.toLowerCase().contains('earth')||k.contains('rock'))k]}');});}
