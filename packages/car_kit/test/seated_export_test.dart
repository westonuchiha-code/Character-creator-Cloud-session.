// People sat in cars from the exported files alone: every body's car
// .glb (its seat nodes and cabin) and a character .glb with its car seats
// (the seated clips and the flattened hair), both read back with
// engine3d, sat with seatGlbCharacter. The hair shown stays under the
// car file's own roof lining, and sits where the creator sits it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)))
      as Map<String, Object?>;
}

/// Every corner of the shown hair, in the car's file space.
List<Vector3> _hair(Node car) {
  updateSkins(car);
  final out = <Vector3>[];
  car.visit(Matrix4.identity(), (n, world) {
    if (!n.name.startsWith('mesh_hair') || n.mesh == null) return;
    final p = n.mesh!.positions;
    for (var i = 0; i + 2 < p.length; i += 3) {
      out.add(world.transformed3(Vector3(p[i], p[i + 1], p[i + 2])));
    }
  });
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sat from the exported files: hair under the roof lining', () async {
    // Every body's car file, read back.
    final cars = <(Uint8List, GltfModel, Map<String, Object?>)>[];
    for (final m in plainCars) {
      final glb = exportCarGlb(m);
      final extras = _json(glb)['extras']! as Map<String, Object?>;
      cars.add((glb, await loadGltfModel(glb, name: m.body.id), extras));
    }
    var sat = 0, flattened = 0, turned = 0;
    for (final (n, d) in [
      ('Juno', junoDesign),
      ('Kei', keiDesign),
      ('Bo', boDesign),
    ]) {
      for (final k in [Proportions.min, 1.0, Proportions.max]) {
        for (final hair in ['heroSpikes', 'mohawk', 'afro', 'buzzCut']) {
          final who = '$n x$k $hair';
          final spec = d
              .copyWith(
                hair: hair,
                proportions: Proportions(height: k, legs: k),
              )
              .toSpec();
          final model = FacetModel.holding(
            spec,
            FacetLook.ps1,
            left: true,
            right: true,
          );
          final parts = seatedGlbParts(model);
          final glb = exportFacetGlb(
            model,
            clips: parts.clips,
            extras: parts.extras,
            hairVariants: parts.hairVariants,
            faces: false,
          );
          final character = await loadGltfModel(glb, name: who);
          for (final (carGlb, car, extras) in cars) {
            final cabin = extras['cabin']! as Map<String, Object?>;
            final lining = [
              for (final e in (cabin['lining']! as List).cast<List>())
                ((e[0] as num).toDouble(), (e[1] as num).toDouble()),
            ];
            double roof(double z) {
              if (z <= lining.first.$1) return lining.first.$2;
              for (var i = 1; i < lining.length; i++) {
                final (z0, y0) = lining[i - 1];
                final (z1, y1) = lining[i];
                if (z <= z1) return y0 + (y1 - y0) * (z - z0) / (z1 - z0);
              }
              return lining.last.$2;
            }

            for (final seat in (extras['seats']! as List).cast<String>()) {
              final id = seat.substring('seat.'.length);
              final e = seatGlbCharacter(
                carGlb: carGlb,
                car: car.node,
                characterGlb: glb,
                character: character,
                seat: id,
              );
              final why = '${extras['body']} $id, $who';
              expect(e, isNotNull, reason: why);
              if (e!['flattensHair'] == true) flattened++;
              if (e['fits'] != true) {
                turned++;
                expect(e['why'], isNotNull, reason: why);
              } else {
                sat++;
                var worst = -1.0;
                final hairNow = _hair(car.node);
                expect(hairNow, isNotEmpty, reason: why);
                for (final p in hairNow) {
                  worst = worst > p.y - roof(p.z) ? worst : p.y - roof(p.z);
                }
                expect(
                  worst,
                  lessThan(0.002),
                  reason: '$why: ${(worst * 1000).round()} mm over the lining',
                );
              }
              car.node.children.remove(character.node);
            }
          }
        }
      }
    }
    // ignore: avoid_print
    print('sat $sat (hair flattened $flattened), turned down $turned');
    expect(flattened, greaterThan(0));
    expect(sat, greaterThan(turned));
    // (Each file carries its driver moves too: EXPORTS.md, Driver moves.)
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('sat from the files as the creator sits them', () async {
    for (final (body, d) in [
      ('roadster', keiDesign.copyWith(hair: 'sweptUpSpikes')),
      ('keiTruck', junoDesign.copyWith(hair: 'heroSpikes')),
      ('hotHatch', boDesign.copyWith(hair: 'mohawk')),
    ]) {
      final m = plainCars.firstWhere((c) => c.body.id == body);
      final carGlb = exportCarGlb(m);
      final car = await loadGltfModel(carGlb, name: body);
      final model = FacetModel.holding(
        d.toSpec(),
        FacetLook.ps1,
        left: true,
        right: true,
      );
      final parts = seatedGlbParts(model, cars: [m]);
      final glb = exportFacetGlb(
        model,
        clips: parts.clips,
        extras: parts.extras,
        hairVariants: parts.hairVariants,
        faces: false,
      );
      final character = await loadGltfModel(glb, name: d.name);
      // The creator's: the character in the car, the car's root turned
      // to the file's axes (nose +Z).
      final live = await instantiateCar(m);
      final who = await instantiateFacet(model);
      final turn = Node(
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), -1.5707963267948966),
      );
      for (final seat in m.seats) {
        final why = '$body ${seat.id}, ${d.name}';
        final e = seatGlbCharacter(
          carGlb: carGlb,
          car: car.node,
          characterGlb: glb,
          character: character,
          seat: seat.id,
        )!;
        final fromFile = _hair(car.node);
        seatCharacter(who, live, seat);
        turn.children.clear();
        turn.add(live.root);
        final inCreator = _creatorHair(turn);
        expect(fromFile.length, inCreator.length, reason: why);
        var most = 0.0;
        for (var i = 0; i < fromFile.length; i++) {
          final dd = (fromFile[i] - inCreator[i]).length;
          if (dd > most) most = dd;
        }
        expect(
          most,
          lessThan(0.002),
          reason: '$why: ${(most * 1000).round()} mm apart',
        );
        // The driver holds the wheel (the clip's fists) where the hands
        // reach it, the others not.
        if (!seat.driver) expect(e['grips'], isFalse, reason: why);
        if (e['fits'] == true) expect(e['grips'], seat.driver, reason: why);
        for (final h in ['handL', 'handR']) {
          final hand = _find(character.node, h)!;
          final (fx, fy, fz) = e['grips'] == true ? seatFist : (1.0, 1.0, 1.0);
          expect(
            [hand.scale.x, hand.scale.y, hand.scale.z],
            [closeTo(fx, 1e-4), closeTo(fy, 1e-4), closeTo(fz, 1e-4)],
            reason: '$why $h',
          );
        }
        // The seat set as the creator sets it: its cushion where the
        // creator's is (the file's axes).
        final cushion =
            (glbJson(carGlb)!['nodes'] as List).cast<Map>().firstWhere(
                  (n) => n['name'] == 'seat_${seat.id}',
                )['extras']
                as Map;
        if (cushion['cushion'] case final String c) {
          final p = _find(live.root, c)!.position;
          final want = turnNoseXToZ(p.x, p.y, p.z);
          final got = _find(car.node, c)!.position;
          for (var k = 0; k < 3; k++) {
            expect(got[k], closeTo(want[k], 1e-3), reason: '$why cushion');
          }
        }
        car.node.children.remove(character.node);
      }
      who.dispose();
      live.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

/// The creator's character's hair corners (skin:hair), in [root]'s space.
List<Vector3> _creatorHair(Node root) {
  updateSkins(root);
  final out = <Vector3>[];
  root.visit(Matrix4.identity(), (n, world) {
    if (n.name != 'skin:hair' || n.mesh == null) return;
    final p = n.mesh!.positions;
    for (var i = 0; i + 2 < p.length; i += 3) {
      out.add(world.transformed3(Vector3(p[i], p[i + 1], p[i + 2])));
    }
  });
  return out;
}

/// The first node named [name] under [n] (hidden ones too).
Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}
