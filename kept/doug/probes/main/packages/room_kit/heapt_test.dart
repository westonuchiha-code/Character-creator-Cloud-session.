import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
void main() => test('t', () { for (final id in ['spHeapBig','spHeap']) for (var i = 0; i < 1; i++) { final w = Stopwatch()..start(); final k = roomObjectType(id)!.shape(); print('T $id ${w.elapsedMilliseconds}ms ${k.parts.fold(0, (a, p) => a + p.mesh.triangleCount)}'); } });
