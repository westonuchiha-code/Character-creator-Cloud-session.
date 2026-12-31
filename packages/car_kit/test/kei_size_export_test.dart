// Every body at kei size, read back from its exported .glb: the car
// (but its wheels, mirrors and exhaust) as long, wide and high as the body says, every small body full
// kei size (3.395 by 1.475, no higher than 2 m), and a grown-up 1.85 m
// tall driving each, sat from the two files alone (seatGlbCharacter):
// the head and hair under the roof lining, the hands on the wheel; with
// a hat too tall for the roof, the hat taken off (the file says so) and
// put on the empty front seat, under the roof too.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/car_cache.dart';

/// The Kei body [h] metres tall (its height slider).
CharacterDesign _kei(double h) {
  var k = h / keiDesign.toSpec().height;
  for (var i = 0; i < 4; i++) {
    k *=
        h /
        keiDesign.copyWith(proportions: Proportions(height: k)).toSpec().height;
  }
  return keiDesign.copyWith(proportions: Proportions(height: k));
}

/// The bounds of every node under [root] (as drawn, skinned meshes as
/// posed) whose name passes [take]: min x y z, max x y z.
List<double> _bounds(Node root, bool Function(Node) take) {
  final b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
  updateSkins(root);
  root.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh;
    if (mesh == null || !n.visible || !take(n)) return;
    final p = mesh.positions;
    for (var i = 0; i + 2 < p.length; i += 3) {
      final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
      for (var k = 0; k < 3; k++) {
        b[k] = math.min(b[k], v[k]);
        b[k + 3] = math.max(b[k + 3], v[k]);
      }
    }
  });
  return b;
}

/// How far anything under [who] comes over the car file's roof lining
/// (its `cabin.lining`: [z, y] along the car), the worst (metres).
double _overLining(Node car, Uint8List glb, Set<Node> who) {
  final cabin = (glbJson(glb)!['extras']! as Map)['cabin']! as Map;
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

  updateSkins(car);
  var worst = -1.0;
  car.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh;
    if (mesh == null || !n.visible || !who.contains(n)) return;
    final p = mesh.positions;
    for (var i = 0; i + 2 < p.length; i += 3) {
      final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
      worst = math.max(worst, v.y - roof(v.z));
    }
  });
  return worst;
}

Set<Node> _under(Node n) {
  final out = <Node>{};
  void walk(Node x) {
    out.add(x);
    x.children.forEach(walk);
  }

  walk(n);
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'every body\'s file is its size; the small ones full kei size',
    () async {
      for (final b in carBodies) {
        final m = sharedCarModel(
          CarKit.repair(CarDesign(parts: {'body': b.id})),
        );
        final car = await loadGltfModel(sharedCarGlbOf(m), name: b.id);
        // (The car itself: not the wheels, the mirrors standing out or the
        // exhaust's tip.)
        final box = _bounds(
          car.node,
          (n) => ![
            'wheel.',
            'mirror.',
            'exhaust',
            'chassis.',
          ].any(n.name.startsWith),
        );
        expect(
          box[5] - box[2],
          closeTo(b.length, 0.03),
          reason: '${b.id} length',
        );
        expect(
          box[3] - box[0],
          closeTo(b.width, 0.03),
          reason: '${b.id} width',
        );
        expect(box[4], closeTo(b.height, 0.03), reason: '${b.id} height');
        expect(b.length, 3.395, reason: b.id);
        expect(b.width, 1.475, reason: b.id);
        expect(b.height, lessThanOrEqualTo(2.0), reason: b.id);
      }
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test('a 1.85 m grown-up drives each, from the files', () async {
    final tall = _kei(1.85);
    final people = {
      'hair': tall.copyWith(
        hair: 'sweptUpSpikes',
        accessories: {...tall.accessories}..remove(PartSlot.head),
      ),
      'cone': tall.copyWith(
        accessories: {...tall.accessories, PartSlot.head: 'hat_traffic_cone'},
      ),
    };
    expect(tall.toSpec().height, closeTo(1.85, 0.005));
    final cars = plainCars;
    final glbs = <String, Uint8List>{};
    for (final e in people.entries) {
      final model = FacetModel.holding(
        e.value.toSpec(),
        FacetLook.ps1,
        left: true,
        right: true,
      );
      final parts = seatedGlbParts(model, cars: cars, driverMoves: false);
      glbs[e.key] = exportFacetGlb(
        model,
        clips: parts.clips,
        extras: parts.extras,
        hairVariants: parts.hairVariants,
      );
    }
    var hatsOff = 0;
    for (final m in cars) {
      final seat = m.seats.firstWhere((s) => s.driver);
      for (final e in glbs.entries) {
        final why = '${m.body.id} ${e.key}';
        final carGlb = sharedCarGlbOf(m);
        final car = (await loadGltfModel(carGlb, name: m.body.id)).node;
        final who = await loadGltfModel(e.value, name: 'driver');
        final entry = seatGlbCharacter(
          carGlb: carGlb,
          car: car,
          characterGlb: e.value,
          character: who,
          seat: seat.id,
        )!;
        expect(entry['grips'], isTrue, reason: '$why: hands on the wheel');
        expect(
          _overLining(car, carGlb, _under(who.node)),
          lessThan(0.003),
          reason: '$why: under the roof',
        );
        final off = entry['hatOff'] as Map?;
        if (e.key == 'hair') {
          expect(off, isNull, reason: why);
          continue;
        }
        if (off == null) continue;
        hatsOff++;
        // The hat is on the empty front seat beside the driver, under
        // the roof, and not on the head.
        final beside = m.seats.firstWhere((s) => s.row == 0 && !s.driver);
        expect(off['seat'], beside.id, reason: why);
        final hat = car.children.where((n) => n.name.startsWith('hatOff'));
        expect(hat, hasLength(1), reason: why);
        expect(
          _overLining(car, carGlb, _under(hat.first)),
          lessThan(0),
          reason: why,
        );
        final at = (off['at']! as List).cast<num>();
        final hatBox = _bounds(hat.first, (_) => true);
        expect(hatBox[1], closeTo(at[1], 1e-3), reason: '$why: on the seat');
        expect(
          at[0] * beside.hip.z.sign,
          lessThan(0),
          reason: '$why: its side',
        );
        var onHead = false;
        who.node.visit(Matrix4.identity(), (n, _) {
          if (n.name == 'mesh_hat' && n.mesh != null && n.visible) {
            onHead = true;
          }
        });
        expect(onHead, isFalse, reason: why);
      }
    }
    // (The traffic cone is taller than the low roofs.)
    expect(hatsOff, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
