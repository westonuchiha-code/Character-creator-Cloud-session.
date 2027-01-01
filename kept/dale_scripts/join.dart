import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:character_kit/facet.dart' show FacetLook;
import 'package:test_track/src/exports/glb.dart';
void main() {
  test('joins', timeout: const Timeout(Duration(minutes: 4)), () {
    for (final n in Platform.environment['ONLY']!.split(',')) {
      final out = StringBuffer();
      final j = jsonDecode(File('../../packages/room_kit/samples/$n.room.json').readAsStringSync());
      final d = RoomDesign.fromJson(j)!;
      final t = Stopwatch()..start();
      final b = exportRoomGlb(d, look: FacetLook.clean);
      final x = GlbFile.parse(b).extras;
      final te = x['terrain'] as Map?;
      out.writeln('== $n "${d.name}" ${d.width}x${d.depth}; ${(b.length/1e6).toStringAsFixed(1)} MB ${t.elapsed.inSeconds}s tris ${x['triangles']} land ${te?['lowest']}..${te?['highest']} streets ${d.streets.length} tracks ${d.tracks.length}');
      for (final r in (x['roads'] as List? ?? const [])) {
        r as Map;
        for (final e in (r['ends'] as List? ?? const [])) {
          e as Map;
          final p = [for (final v in e['position'] as List) (v as num).toStringAsFixed(1)].join(',');
          out.writeln('   ${e['open'] == true ? 'OPEN' : 'joins'} ${r['id']} ${e['end']} at $p yaw ${(e['yaw'] as num).round()} ${jsonEncode(e['lanes'])} walk ${r['walk']} ${r['speedClass']} ${r['length']}m');
        }
      }
      final tod = x['timeOfDay'] as Map?;
      out.writeln('   times ${(tod?['looks'] is Map) ? (tod!['looks'] as Map).keys.toList() : tod?.keys.toList()}');
      File('${Platform.environment['OUTD']}/join_$n.txt').writeAsStringSync(out.toString());
    }
  });
}
