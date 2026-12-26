// The vehicle's fit markers: a roof rack chosen on any body, on any
// chassis, is either drawn or the files say why it is not.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

Map _extras(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  return json['extras'] as Map;
}

int _triangles(VehicleModel m) =>
    m.pieces.fold(0, (n, p) => n + p.mesh.indices.length ~/ 3);

void main() {
  test('a rack is drawn, or marked as needing a flat roof', () {
    final marked = <String>{};
    for (final c in VehicleKit.slot('chassis')!.options) {
      for (final b in VehicleKit.slot('body')!.options) {
        final base = VehicleKit.repair(
          VehicleKit.start.copyWith(
            parts: {
              ...VehicleKit.start.parts,
              'chassis': c.id,
              'body': b.id,
              'rack': 'none',
            },
          ),
        );
        final bare = buildVehicleModel(base, FacetLook.ps1);
        expect(vehicleGameJson(bare)['markers'], isEmpty);
        for (final o in VehicleKit.slot('rack')!.options) {
          if (o.id == 'none') continue;
          final d = base.copyWith(parts: {...base.parts, 'rack': o.id});
          final m = buildVehicleModel(d, FacetLook.ps1);
          // (An open body's rack is put right away: none is chosen.)
          if (m.design.part('rack') == 'none') continue;
          final drawn = _triangles(m) != _triangles(bare);
          final why = '${c.id} ${b.id} ${o.id}';
          final glb = _extras(exportVehicleGlb(m))['markers'] as List;
          final side = (jsonDecode(vehicleSidecar(m)) as Map)['markers'];
          expect(side, glb, reason: why);
          expect(glb, hasLength(drawn ? 0 : 1), reason: why);
          if (drawn) continue;
          marked.add(b.id);
          final say = glb.single as Map;
          expect(say['code'], 'rackNeedsFlatRoof');
          expect(say['option'], o.id);
          expect(say['text'], contains('flat roof'));
        }
      }
    }
    expect(marked, containsAll(['bug', 'pod']));
  });
}
