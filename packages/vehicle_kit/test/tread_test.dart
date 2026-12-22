// The tyres' treads (skid_kit's maps): every tread choice has a map, the
// older choices' painter matches theirs groove for groove (so their skid
// marks are their own tread), the newer ones are painted from theirs, and
// the .glb and the sidecar say each wheel's tread.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:skid_kit/skid_kit.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

int _lum(int c) =>
    (((c >> 16) & 0xFF) * 3 + ((c >> 8) & 0xFF) * 6 + (c & 0xFF)) ~/ 10;

Map<String, Object?> _glbJson(Uint8List bytes) {
  final b = ByteData.sublistView(bytes);
  final len = b.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(bytes.sublist(20, 20 + len)).trim())
      as Map<String, Object?>;
}

void main() {
  final treads = VehicleKit.slots.firstWhere((s) => s.id == 'tread').options;
  final base = vehiclePresets.firstWhere((p) => p.chassis == 'monster');

  test('every tread choice has its map', () {
    for (final o in treads) {
      expect(treadOfVehicleTread(o.id).vehicleTreads, contains(o.id));
    }
  });

  test('each tread is painted as its map, groove for groove', () {
    for (final o in treads) {
      final d = base.copyWith(parts: {...base.parts, 'tread': o.id});
      final m = buildVehicleModel(d, FacetLook.ps1);
      final map = treadOfVehicleTread(o.id);
      // (The tread tile: 64 texels round the whole wheel, 16 across.)
      const x0 = 128, y0 = 48;
      int at(int x, int y) => _lum(m.page[(y0 + y) * m.pageSize + x0 + x]);
      // (Grooves are the tyre's colour at 0.4, sipes at 0.62, rubber the
      // colour or lighter.)
      final tyre = _lum(VehicleKit.channel('tyre')!.valueIn(d) | 0xFF000000);
      for (var y = 0; y < 16; y++) {
        // (The edges are painted a shade darker.)
        final edge = y == 0 || y == 15 ? 0.85 : 1.0;
        for (var x = 0; x < 64; x++) {
          final groove = at(x, y) <= 0.5 * tyre * edge;
          expect(
            groove,
            map.at(x, y) == TreadCell.groove,
            reason: '${o.id} texel $x, $y',
          );
        }
      }
    }
  });

  test('the .glb and the sidecar name the tread', () {
    for (final o in treads) {
      final d = base.copyWith(parts: {...base.parts, 'tread': o.id});
      final m = buildVehicleModel(d, FacetLook.ps1);
      final id = treadOfVehicleTread(o.id).id;
      final json = _glbJson(exportVehicleGlb(m));
      final wheels = [
        for (final n in (json['nodes']! as List).cast<Map>())
          if ((n['extras'] as Map?)?['wheel'] == true) n['extras'] as Map,
      ];
      expect(wheels, hasLength(4));
      for (final w in wheels) {
        expect(w['tread'], id, reason: o.id);
      }
      final side = jsonDecode(vehicleSidecar(m)) as Map;
      for (final w in (side['wheels'] as List).cast<Map>()) {
        expect(w['tread'], id, reason: o.id);
      }
    }
  });
}
