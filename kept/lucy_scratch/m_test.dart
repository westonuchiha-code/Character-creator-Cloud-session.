import 'dart:convert'; import 'dart:io'; import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart'; import 'package:room_kit/room_kit.dart';
import 'track_areas.dart'; import 'world_files.dart';
void main() { for (final (n, d) in [('switch', switchbackTrack()), ('ridge', ridgeTrack())]) test(n, () {
  final c = Stopwatch()..start(); final w = WorldFiles(d, merge: true); final s = c.elapsed.inSeconds;
  var pics = 0, bytes = 0, open = 0, glb = 0, all = 0, draws = 0, most = 0, tris = 0;
  for (final e in w.files.entries) { all += e.value.length; if (e.key.startsWith('pictures/')) { pics++; bytes += e.value.length; final b = ByteData.sublistView(e.value); open += b.getUint32(16) * b.getUint32(20) * 4; } }
  for (final t in w.tiles) { final g = w.glb(t['id']! as String); glb += g.length; final j = jsonOf(g); var k = 0; for (final m in j['meshes']! as List) { for (final p in (m as Map)['primitives'] as List) { k++; tris += ((j['accessors']! as List)[(p as Map)['indices'] as int] as Map)['count'] as int; } } draws += k; if (k > most) most = k; }
  print('MEAS $n ${s}s pics $pics ${(bytes/1e6).toStringAsFixed(1)}MB open ${(open/1048576).round()}MB tiles ${(glb/1e6).toStringAsFixed(1)}MB draws $draws most $most tris ${tris~/3} all ${(all/1e6).toStringAsFixed(1)}MB'); }, timeout: const Timeout(Duration(minutes: 20))); }
