// Every export faces +Z (EXPORTS.md, "Forward"). A vehicle is built nose
// +X; its .glb and sidecar must have the nose at +Z. Read back from the
// file, on every chassis with every body: the steering wheel and pedals
// are ahead of the driver's hips, headlights ahead of taillights and
// shine +Z, steered wheels ahead of driven ones, and the file's triangles
// are the model's turned a quarter turn (+X to +Z, +Z to -X).
import 'dart:convert';

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

List<double> _v(Object? v) => [
  for (final e in v as List) (e as num).toDouble(),
];

void main() {
  test('every chassis with every body faces +Z in its files', () {
    for (final c in chassisIds) {
      for (final b in bodyIds) {
        final why = '$c+$b';
        final d = VehicleKit.repair(
          VehicleDesign(parts: {'chassis': c, 'body': b, 'motor': 'outboard'}),
        );
        final m = buildVehicleModel(d);
        final glb = exportVehicleGlb(m);
        final json = glbJson(glb)!;
        final extras = json['extras'] as Map;
        final side = jsonDecode(vehicleSidecar(m)) as Map;
        for (final j in [extras, side]) {
          expect(j['forward'], '+Z', reason: why);
          // The driver sits behind the wheel, feet ahead on the pedals.
          final seats = (j['seats'] as List).cast<Map>();
          final driver = seats.firstWhere((s) => s['driver'] == true);
          final hip = _v(driver['hip']);
          expect(_v(j['steeringWheel'])[2], greaterThan(hip[2]), reason: why);
          final pedals = j['pedals'] as Map;
          expect(_v(pedals['max'])[2], greaterThan(hip[2]), reason: why);
          expect(
            _v(pedals['min'])[0],
            lessThanOrEqualTo(_v(pedals['max'])[0]),
            reason: why,
          );
          // Lamps: heads ahead of tails, each shining its own way.
          final lights = (j['lights'] as List).cast<Map>();
          final heads = [
            for (final l in lights)
              if (l['kind'] == 'head') l,
          ];
          final tails = [
            for (final l in lights)
              if (l['kind'] == 'tail') l,
          ];
          for (final h in heads) {
            expect(_v(h['direction'])[2], greaterThan(0.5), reason: why);
            for (final t in tails) {
              expect(
                _v(h['position'])[2],
                greaterThan(_v(t['position'])[2]),
                reason: why,
              );
            }
          }
          for (final t in tails) {
            expect(_v(t['direction'])[2], lessThan(-0.5), reason: why);
          }
          // Wheels: steered ahead of driven; axles along X.
          final wheels = (j['wheels'] as List).cast<Map>();
          for (final f in wheels.where((w) => w['steer'] == true)) {
            for (final r in wheels.where((w) => w['steer'] != true)) {
              expect(
                _v(f['hub'])[2],
                greaterThan(_v(r['hub'])[2]),
                reason: why,
              );
            }
          }
          // A prop (boat or outboard) at the back.
          if (j['prop'] != null) {
            expect(_v(j['prop'])[2], lessThan(hip[2]), reason: why);
          }
          // Collision boxes still boxes (min below max), long along Z.
          final boxes = ((j['collision'] as Map)['boxes'] as List).cast<Map>();
          for (final bx in boxes) {
            final lo = _v(bx['min']), hi = _v(bx['max']);
            for (var a = 0; a < 3; a++) {
              expect(lo[a], lessThanOrEqualTo(hi[a]), reason: why);
            }
          }
        }

        // Wheel nodes in the file: axle along X.
        for (final n in (json['nodes'] as List).cast<Map>()) {
          if (n['extras'] case {'wheel': true} && final e) {
            expect(e['axis'], 'X', reason: why);
          }
        }

        // The triangles really lie that way: long along Z, and the
        // model's box turned (its nose, +X, is the file's +Z).
        final real = glbMeshBox(glb);
        expect(real.size[2], greaterThan(real.size[0]), reason: why);
        final model = ExportBox();
        for (final p in m.pieces) {
          if (p.mesh.vertexCount == 0 || p.mesh.indices.isEmpty) continue;
          model.addPositions(p.mesh.positions, p.position);
        }
        expect(real.max[2], closeTo(model.max[0], 1e-4), reason: why);
        expect(real.min[2], closeTo(model.min[0], 1e-4), reason: why);
        expect(real.max[0], closeTo(-model.min[2], 1e-4), reason: why);
        expect(real.min[0], closeTo(-model.max[2], 1e-4), reason: why);
        expect(real.min[1], closeTo(model.min[1], 1e-4), reason: why);
      }
    }
  });
}
