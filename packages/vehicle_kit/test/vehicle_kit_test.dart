import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_kit/vehicle_kit.dart';

Map<String, Object?> _glbJson(Uint8List bytes) {
  final b = ByteData.sublistView(bytes);
  expect(b.getUint32(0, Endian.little), 0x46546C67);
  expect(b.getUint32(8, Endian.little), bytes.length);
  final len = b.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(bytes.sublist(20, 20 + len)).trim())
      as Map<String, Object?>;
}

void main() {
  test('every slot and colour has a start; the presets are valid', () {
    for (final s in VehicleKit.slots) {
      expect(s.options, isNotEmpty, reason: s.id);
      expect(s.options.map((o) => o.id).toSet().length, s.options.length);
    }
    for (final d in vehiclePresets) {
      expect(VehicleKit.validate(d), isEmpty, reason: d.name);
    }
    expect(VehicleKit.validate(VehicleKit.start), isEmpty);
  });

  test('validate finds what is wrong; repair fixes it', () {
    final d = VehicleDesign(
      parts: const {'chassis': 'hovercraft', 'wings': 'big'},
      colors: const {'body': 0x00FF0000, 'glow': 0xFFFFFFFF},
    );
    expect(VehicleKit.validate(d), hasLength(4));
    final r = VehicleKit.repair(d);
    expect(VehicleKit.validate(r), isEmpty);
    expect(r.chassis, 'kart');
    expect(r.parts.keys.toSet(), {for (final s in VehicleKit.slots) s.id});
  });

  test('designs go to JSON and back', () {
    for (final d in vehiclePresets) {
      final back = VehicleDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()));
    }
    expect(
      () => VehicleDesign.fromJson({'kind': 'ride'}),
      throwsFormatException,
    );
  });

  test('shuffle is steady for a seed, keeps other areas, stays valid', () {
    final d = VehicleKit.start;
    expect(
      jsonEncode(VehicleKit.shuffle(d, null, 7).toJson()),
      jsonEncode(VehicleKit.shuffle(d, null, 7).toJson()),
    );
    final seen = <String>{};
    for (var seed = 0; seed < 60; seed++) {
      final s = VehicleKit.shuffle(d, null, seed);
      expect(VehicleKit.validate(s), isEmpty);
      seen.add('${s.chassis}+${s.body}');
      final front = VehicleKit.shuffle(d, 'front', seed);
      expect(front.chassis, d.chassis);
      expect(front.body, d.body);
    }
    expect(seen.length, greaterThan(15), reason: 'mixes bodies and chassis');
  });

  test('every chassis with every body builds, with sane game data', () {
    for (final c in chassisIds) {
      for (final b in bodyIds) {
        final d = VehicleKit.repair(
          VehicleDesign(parts: {'chassis': c, 'body': b, 'motor': 'outboard'}),
        );
        final m = buildVehicleModel(d);
        final i = m.info;
        final where = '$c+$b';
        expect(m.triangleCount, inInclusiveRange(300, 3000), reason: where);
        if (c == 'boat') {
          expect(i.wheels, isEmpty, reason: where);
          expect(i.waterline, 0, reason: where);
          expect(i.prop, isNotNull, reason: where);
          expect(i.prop!.y, lessThan(0), reason: 'the prop is in the water');
        } else {
          expect(i.wheels, hasLength(4), reason: where);
          expect(i.wheels.where((w) => w.steer), hasLength(2));
          for (final w in i.wheels) {
            expect(w.hub.y, closeTo(w.radius, 1e-9), reason: 'on the ground');
            expect(
              w.hub.z.abs() - w.width / 2,
              greaterThan(m.shape.mount.halfW),
              reason: '$where: wheels outside the body',
            );
          }
          expect(i.waterline, isNull);
        }
        expect(i.bounds.min.y, lessThanOrEqualTo(c == 'boat' ? -0.15 : 0.001));
        expect(i.lights.where((l) => l.kind == 'head'), isNotEmpty);
        expect(i.lights.where((l) => l.kind == 'tail'), isNotEmpty);
        expect(i.collision, isNotEmpty);
        expect(i.mass, greaterThan(100));
      }
    }
  });

  test('a monster truck can wear a boat body; a boat a car body', () {
    for (final (c, b) in [
      ('monster', 'speedboat'),
      ('boat', 'sports'),
      ('boat', 'van'),
    ]) {
      final d = VehicleKit.repair(
        VehicleDesign(parts: {'chassis': c, 'body': b}),
      );
      expect(VehicleKit.validate(d), isEmpty);
      final m = buildVehicleModel(d);
      expect(m.info.chassis, c);
      expect(m.info.body, b);
    }
  });

  test('the .glb and the sidecar carry the game data', () {
    final d = vehiclePresets.firstWhere((p) => p.chassis == 'boat');
    final m = buildVehicleModel(d, FacetLook.clean);
    final glb = exportVehicleGlb(m);
    final j = _glbJson(glb);
    final extras = j['extras']! as Map;
    for (final k in [
      'seats', 'pedals', 'steeringWheel', 'wheels', 'suspensionTravel', //
      'massKg', 'size', 'collision', 'lights', 'waterline', 'prop', 'design',
    ]) {
      expect(extras.containsKey(k), isTrue, reason: k);
    }
    final names = [for (final n in j['nodes']! as List) (n as Map)['name']];
    expect(names, containsAll(['seat_0', 'prop', 'body', 'hull']));
    final side = jsonDecode(vehicleSidecar(m)) as Map;
    expect(side['kind'], 'vehicle.game');
    expect(VehicleDesign.fromJson(side['design']).name, d.name);

    final car = buildVehicleModel(vehiclePresets.first);
    final cj = _glbJson(exportVehicleGlb(car));
    final wheels = [
      for (final n in cj['nodes']! as List)
        if ((n as Map)['extras'] case {'wheel': true}) n,
    ];
    expect(wheels, hasLength(4));
  });
}
