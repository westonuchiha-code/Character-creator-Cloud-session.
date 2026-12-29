// Cars as scenery in rooms and areas (room_car.dart, room_kit's
// room_cars.dart): a car at the wrecked stage is placed as an object in
// an area with its real footprint, on every body; it is saved and read
// back with its design, kept by the room's repair, takes its cells and
// blocks walking; the area's .glb has its node saying which file the
// car is in, and that file, read back as a game reads it, is the whole
// car with its wrecked stage shown. On screen the car stands on its
// node inside its footprint.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> glbJson(Uint8List glb) {
  final b = ByteData.sublistView(glb);
  expect(b.getUint32(0, Endian.little), 0x46546C67);
  final len = b.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final area = RoomDesign(
    name: 'Scrap Corner',
    outdoor: true,
    width: 40,
    depth: 40,
  );

  test('every body stands in an area as a wreck, its own size', () {
    final seen = <String>{};
    for (final body in carBodies) {
      final design = CarKit.repair(
        CarKit.presets.first.withPart('body', body.id),
      );
      final json = sceneryCar(design, stage: DamageStage.wrecked);
      final back = roomCarDesign(json)!;
      expect(back.damage.values.toSet(), {'wrecked'}, reason: body.id);
      expect(back.damage.keys.toSet(), {
        for (final p in damagePartsFor(back)) p.id,
      });
      final type = carTypeFor(json)!;
      seen.add(type);
      final t = roomObjectType(type)!;
      // (Its footprint is the car's real box, in whole cells.)
      final b = roomCarModel(json)!.bounds;
      expect(t.w * RoomDesign.cell, greaterThanOrEqualTo(b[5] - b[2] - 0.011));
      expect(t.w * RoomDesign.cell, lessThan(b[5] - b[2] + RoomDesign.cell));
      expect(t.d * RoomDesign.cell, greaterThanOrEqualTo(b[3] - b[0] - 0.011));
      expect(t.d * RoomDesign.cell, lessThan(b[3] - b[0] + RoomDesign.cell));
      expect(t.height, closeTo(b[4] - b[1], 0.011));
      for (var turn = 0; turn < 4; turn++) {
        final (next, why) = placeObject(
          area,
          type,
          10,
          10,
          turn,
          from: PlacedObject(id: '', type: type, x: 10, z: 10, car: json),
        );
        expect(next, isNotNull, reason: '${body.id} turn $turn: $why');
        expect(next!.objects.single.car, json);
        expect(repairRoom(next), next, reason: body.id);
      }
    }
    expect(seen.length, greaterThan(1), reason: 'the bodies differ in size');
  });

  test('saved, read back, in the way, and in the exported files', () {
    final json = sceneryCar(CarKit.presets.first, stage: DamageStage.wrecked);
    final type = carTypeFor(json)!;
    final (placed, _) = placeObject(
      area,
      type,
      12,
      14,
      1,
      from: PlacedObject(id: '', type: type, x: 12, z: 14, car: json),
    );
    var d = placed!;
    final car = d.objects.single;
    expect(isCarType(car.type), isTrue);
    expect(roomCars(d), [car]);
    // Saved and read back, the design in it.
    final read = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())))!;
    expect(read, d);
    expect(jsonEncode(read.objects.single.car), jsonEncode(json));
    // A car with no design is not kept; an old room has none.
    final lost = d.copyWith(objects: [car.copyWith(car: () => null)]);
    expect(repairRoom(lost).objects, isEmpty);
    expect(const PlacedObject(id: 'a', type: 'crate', x: 0, z: 0).car, isNull);
    // Nothing else goes on its cells, and nobody walks through it.
    final cells = objectCells(car);
    final t = roomObjectType(car.type)!;
    final (fw, fd) = t.footprint(car.turn);
    expect(cells.length, fw * fd);
    final (on, why) = placeObject(d, 'crate', car.x + 1, car.z + 1, 0);
    expect(on, isNull, reason: why);
    final walk = WalkMap(d);
    final (cx, cz) = d.cellCentre(car.x + fw ~/ 2, car.z + fd ~/ 2);
    expect(walk.surfaces(cx, cz), isEmpty);
    final (ox, oz) = d.cellCentre(car.x - 3, car.z - 3);
    expect(walk.surfaces(ox, oz), isNotEmpty);

    // A crate beside it too: other objects are as before.
    d = placeObject(d, 'crate', 30, 30, 0).$1!;

    // The area's .glb: its node says which car and where its file is.
    final j = glbJson(exportRoomGlb(d));
    final nodes = (j['nodes'] as List).cast<Map>();
    final node = nodes.firstWhere((n) => n['name'] == 'obj_${car.id}');
    final extras = node['extras'] as Map;
    expect(extras['object'], car.type);
    expect(extras['turn'], 1);
    final said = extras['car'] as Map;
    expect(said['suffix'], roomCarSuffix(car.id));
    expect(said['suffix'], '.car_${car.id}.glb');
    expect(jsonEncode(said['design']), jsonEncode(json));
    expect(node['mesh'], isNull, reason: 'the car is in its own file');
    final crate = nodes.firstWhere(
      (n) => (n['extras'] as Map?)?['object'] == 'crate',
    );
    expect((crate['extras'] as Map).containsKey('car'), isFalse);

    // Its file beside the room's: the whole car, wrecked shown, every
    // stage there to switch.
    final files = roomCarCompanions(d.toJson());
    expect(files.keys, [said['suffix']]);
    final cj = glbJson(files.values.single);
    final cx2 = cj['extras'] as Map;
    // (It faces +z as its node does, and its box says where its middle
    // is: all a game needs to stand it on the node.)
    expect(cx2['forward'], '+Z');
    final box = cx2['bounds'] as Map;
    final lo = (box['min'] as List).cast<num>();
    final hi = (box['max'] as List).cast<num>();
    final (fw2, fd2) = t.footprint(0);
    expect(hi[0] - lo[0], lessThanOrEqualTo(fw2 * RoomDesign.cell + 0.4));
    expect(hi[2] - lo[2], lessThanOrEqualTo(fd2 * RoomDesign.cell + 0.02));
    expect(hi[2] - lo[2], greaterThan(hi[0] - lo[0]));
    final damage = cx2['damage'] as Map;
    expect(damage['stages'], contains('wrecked'));
    final shown = <String>{}, hidden = <String>{};
    for (final n in (cj['nodes'] as List).cast<Map>()) {
      final e = n['extras'] as Map?;
      final stage = e?['damageStage'];
      if (stage is! String) continue;
      (e?['visible'] == false ? hidden : shown).add(stage);
    }
    expect(shown, contains('wrecked'));
    expect(shown, isNot(contains('good')));
    expect(hidden, contains('good'));
    // (No cars: no files.)
    expect(roomCarCompanions(area.toJson()), isEmpty);
  });

  test('outdoors a placed car has the shadow it stands in, in the .glb '
      'too', () {
    final d = junkyardSample;
    final model = buildRoomModel(d);
    final nodes = {
      for (final n in (glbJson(exportRoomGlb(d))['nodes'] as List).cast<Map>())
        n['name'],
    };
    for (final o in roomCars(d)) {
      final s = model.root.all.firstWhere((p) => p.name == '${o.id}_shadow');
      final t = roomObjectType(o.type)!;
      var x = 0.0, z = 0.0;
      for (var i = 0; i + 2 < s.mesh!.positions.length; i += 3) {
        x = x > s.mesh!.positions[i] ? x : s.mesh!.positions[i];
        z = z > s.mesh!.positions[i + 2] ? z : s.mesh!.positions[i + 2];
      }
      // (Wider than the car all round, longest along it.)
      expect(x, greaterThan(t.w * RoomDesign.cell / 2), reason: o.id);
      expect(z, greaterThan(t.d * RoomDesign.cell / 2), reason: o.id);
      expect(nodes, contains('${o.id}_shadow'));
    }
  });

  test('the ready-made scrapyard: its six wrecks are today\'s cars, each '
      'with its file', () {
    final cars = roomCars(junkyardSample);
    expect(cars, hasLength(6));
    expect({
      for (final o in cars) (o.car!['parts'] as Map)['body'],
    }, hasLength(6));
    for (final o in cars) {
      // (As tool/yard_wrecks_test.dart writes them: run it again when a
      // car's size or damage changes.)
      expect(o.type, carTypeFor(o.car), reason: o.id);
      expect(sceneryCar(roomCarDesign(o.car)!), o.car, reason: o.id);
    }
    final files = roomCarCompanions(junkyardSample.toJson());
    expect(files.keys, [for (final o in cars) roomCarSuffix(o.id)]);
    for (final f in files.values) {
      expect(f.length, greaterThan(10000));
    }
  });

  testWidgets('on screen the car stands on its node, in its footprint', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final json = sceneryCar(CarKit.presets.first, stage: DamageStage.wrecked);
      final type = carTypeFor(json)!;
      for (var turn = 0; turn < 4; turn++) {
        final d = placeObject(
          area,
          type,
          8,
          20,
          turn,
          from: PlacedObject(id: '', type: type, x: 8, z: 20, car: json),
        ).$1!;
        final o = d.objects.single;
        final view = await instantiateRoom(buildRoomModel(d));
        final cars = await attachRoomCars(view, d);
        expect(cars.count, 1);
        final holder = view.root.find('car_${o.id}')!;
        expect(view.root.find('obj_${o.id}')!.children, contains(holder));
        // Every point of the car lies over the object's cells.
        final (fw, fd) = roomObjectType(type)!.footprint(turn);
        const c = RoomDesign.cell;
        final x0 = o.x * c - d.widthM / 2, z0 = o.z * c - d.depthM / 2;
        var lowest = double.infinity, n = 0;
        Matrix4? at;
        view.root.visit(Matrix4.identity(), (node, world) {
          if (node == holder) at = world;
        });
        for (final child in holder.children) {
          child.visit(at!, (node, world) {
            if (node.mesh == null) return;
            final p = node.mesh!.positions;
            for (var i = 0; i + 2 < p.length; i += 3) {
              final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
              expect(v.x, inInclusiveRange(x0 - 0.2, x0 + fw * c + 0.2));
              expect(v.z, inInclusiveRange(z0 - 0.2, z0 + fd * c + 0.2));
              lowest = lowest < v.y ? lowest : v.y;
              n++;
            }
          });
        }
        expect(n, greaterThan(500));
        expect(lowest, closeTo(0, 0.08), reason: 'it stands on the ground');
        cars.dispose();
        view.dispose();
      }
    });
  });

  for (final body in [carBodies.first, carBodies.last]) {
    test('${body.id} in a realistic room: its file is in that look', () {
      final json = sceneryCar(
        CarKit.repair(CarKit.presets.first.withPart('body', body.id)),
      );
      final (placed, _) = placeObject(
        area,
        carTypeFor(json)!,
        12,
        14,
        0,
        from: PlacedObject(
          id: '',
          type: carTypeFor(json)!,
          x: 12,
          z: 14,
          car: json,
        ),
      );
      final d = placed!;
      final plain = roomCarCompanions(d.toJson()).values.single;
      final real = roomCarCompanions(
        d.copyWith(style: RoomStyle.realistic).toJson(),
      ).values.single;
      // (A normal room's car is what it was, after the other too.)
      expect(exportCarGlb(roomCarModel(json)!), plain);
      final a = glbJson(plain), b = glbJson(real);
      expect((a['extras']! as Map).containsKey('style'), isFalse);
      expect((b['extras']! as Map)['style'], 'realistic');
      expect((b['extras']! as Map)['textureFilter'], 'linear');
      // (The same car: its parts, stages, triangles; only its pictures
      // and colours are others.)
      List<Object?> names(Map<String, Object?> j) => [
        for (final n in j['nodes']! as List) (n as Map)['name'],
      ];
      expect(names(b), names(a));
      expect(
        (b['extras']! as Map)['triangles'],
        (a['extras']! as Map)['triangles'],
      );
      expect((b['images']! as List).length, (a['images']! as List).length);
      expect(real, isNot(plain));
      // ignore: avoid_print
      print('${body.id}: ${plain.length ~/ 1024} -> ${real.length ~/ 1024} KB');
      expect(real.length, lessThan(plain.length * 1.6));
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
