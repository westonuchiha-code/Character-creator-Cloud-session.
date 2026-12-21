// Every export faces +Z (EXPORTS.md, "Forward"). A ride is built nose
// +X; its .glb must have the nose at +Z. Read back from the file: the
// front foot (over the front truck) is ahead of the back foot and the
// tail foot in +Z, the ride is long along Z, and the file's triangles
// are the model's turned a quarter turn (+X to +Z, +Z to -X).
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ride_kit/ride_kit.dart';

/// The floats of accessor [index] in [glb].
Float32List _floats(Uint8List glb, Map json, int index) {
  final bd = ByteData.sublistView(glb);
  final binStart = 20 + bd.getUint32(12, Endian.little) + 8;
  final a = (json['accessors'] as List)[index] as Map;
  final v = (json['bufferViews'] as List)[a['bufferView'] as int] as Map;
  final n = (a['count'] as int) * 3;
  final off = binStart + ((v['byteOffset'] as int?) ?? 0);
  return Float32List.fromList([
    for (var i = 0; i < n; i++) bd.getFloat32(off + i * 4, Endian.little),
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every ride preset faces +Z in its .glb', () {
    for (final type in RideKit.types.values) {
      for (final d in type.presets) {
        final why = '${type.id} ${d.name}';
        final m = buildRideModel(d, FacetLook.r480);
        final glb = exportRideGlb(m);
        final json = glbJson(glb)!;
        final extras = json['extras'] as Map;
        expect(extras['forward'], '+Z', reason: why);

        // The feet, as the file states them: front ahead of back, the
        // tail foot behind both, all on the middle line (x about 0).
        List<double> p(String k) => [
          for (final v in extras[k] as List) (v as num).toDouble(),
        ];
        final front = p('frontFoot'),
            back = p('backFoot'),
            tail = p('tailFoot');
        expect(front[2], greaterThan(back[2] + 0.1), reason: why);
        // (A snowboard's tail foot is its back foot: no tail to step on.)
        final snow = extras['snowboard'] != null;
        if (snow) {
          expect(tail, back, reason: why);
        } else {
          expect(tail[2], lessThan(back[2]), reason: why);
        }
        for (final f in [front, back, tail]) {
          expect(f[0].abs(), lessThan(0.02), reason: why);
        }

        // The triangles really lie that way: long along Z, and the
        // model's box turned (its nose, +X, is the file's +Z).
        final real = glbMeshBox(glb);
        expect(real.size[2], greaterThan(real.size[0] * 2), reason: why);
        final model = ExportBox();
        for (final pc in m.pieces) {
          if (pc.mesh.vertexCount == 0 || pc.mesh.indices.isEmpty) continue;
          model.addPositions(pc.mesh.positions, pc.position);
        }
        expect(real.max[2], closeTo(model.max[0], 1e-4), reason: why);
        expect(real.min[2], closeTo(model.min[0], 1e-4), reason: why);
        expect(real.max[0], closeTo(-model.min[2], 1e-4), reason: why);
        expect(real.min[0], closeTo(-model.max[2], 1e-4), reason: why);
        expect(real.min[1], closeTo(model.min[1], 1e-4), reason: why);

        // Wheels: their axles along the file's X, front pair ahead.
        final nodes = (json['nodes'] as List).cast<Map>();
        final wheels = [
          for (final n in nodes)
            if (n['extras'] case {'wheel': true}) n,
        ];
        expect(wheels, snow ? isEmpty : isNotEmpty, reason: why);
        for (final w in wheels) {
          expect((w['extras'] as Map)['axis'], 'X', reason: why);
        }
        final wz = [
          for (final w in wheels) ((w['translation'] as List)[2] as num),
        ];
        expect(
          wz.where((z) => z > 0).length,
          wz.where((z) => z < 0).length,
          reason: '$why: two wheels ahead, two behind',
        );

        // Positions and normals both turned (so light and facing hold).
        final meshes = (json['meshes'] as List).cast<Map>();
        final pc = m.pieces.firstWhere((q) => q.mesh.vertexCount > 0);
        final prim = ((meshes.first['primitives'] as List).first as Map);
        final attrs = prim['attributes'] as Map;
        final pos = _floats(glb, json, attrs['POSITION'] as int);
        final nor = _floats(glb, json, attrs['NORMAL'] as int);
        expect(pos, turnNoseXToZList(pc.mesh.positions), reason: why);
        expect(nor, turnNoseXToZList(pc.mesh.normals), reason: why);
      }
    }
  });
}
