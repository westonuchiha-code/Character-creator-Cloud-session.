// The Weapon Creator's guns, read back from their .glb files: the points a
// game shoots from and holds them by, the parts that move as nodes of
// their own, and that nothing is lost by taking them apart.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _moving = {
  'pistol': {'trigger', 'hammer', 'slide'},
  'revolver': {'trigger', 'hammer', 'cylinder'},
  'smallMachineGun': {'trigger', 'bolt', 'magazine'},
  'pumpShotgun': {'trigger', 'pump'},
  'sciFiRifle': {'trigger', 'magazine'},
};

Iterable<Node> _all(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _all(c);
  }
}

/// Every triangle under [root] as it stands: its corners, rounded, sorted.
List<String> _triangles(Node root) {
  final out = <String>[];
  root.visit(Matrix4.identity(), (n, w) {
    final m = n.mesh;
    if (m == null) return;
    String at(int i) {
      final v = w.transformed3(
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
      );
      return [
        for (final c in [v.x, v.y, v.z]) (c * 2000).round() + 0,
      ].join(',');
    }

    for (var t = 0; t < m.indices.length; t += 3) {
      out.add(
        ([for (var k = 0; k < 3; k++) at(m.indices[t + k])]..sort()).join(' '),
      );
    }
  });
  return out..sort();
}

Vector3 _v(Object? l) {
  final v = [for (final x in l! as List) (x as num).toDouble()];
  return Vector3(v[0], v[1], v[2]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final type in weaponTypesOf(WeaponKind.gun)) {
    test('${type.label}: its file read back', () async {
      final d = WeaponDesign(type.id);
      final bytes = exportGearGlb(d)!;
      final json = glbJson(bytes)!;
      final x = json['extras']! as Map;
      final gun = x['gun'] as Map;
      final nodes = {
        for (final n in (json['nodes']! as List).cast<Map>()) n['name']: n,
      };
      expect(x['weaponKind'], 'gun');
      expect(x['carry'], 'rightHand');
      expect(x['triangles'], inInclusiveRange(140, 330), reason: type.id);
      expect(gun['hand'], 'trigger');

      // ---- the points
      final aim = _v(gun['aim']);
      expect(aim.length, closeTo(1, 1e-3));
      expect(nodes['grip']!['extras'], {'attach': 'grip_R'});
      final muzzle = _v(nodes['muzzle']!['translation']);
      // (Nothing of the gun is ahead of its muzzle, and the muzzle is on it.)
      final model = await loadGltfModel(bytes, name: type.id);
      var front = -double.infinity;
      model.node.visit(Matrix4.identity(), (n, w) {
        final p = n.mesh?.positions;
        for (var i = 0; p != null && i < p.length; i += 3) {
          final v = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
          front = math.max(front, v.dot(aim));
        }
      });
      expect(muzzle.dot(aim), closeTo(front, 0.002), reason: type.id);
      final effects = gun['effects'] as Map;
      expect(effects['muzzle'], isNotEmpty);
      expect(effects['tracer'], isNotEmpty);
      expect(
        nodes.containsKey('eject'),
        effects.containsKey('shells'),
        reason: 'empty shells come out where the file says, or there are none',
      );
      // Its right side.
      if (nodes['eject'] case final e?) {
        expect(_v(e['translation']).x, lessThan(0));
      }
      final long = type.id == 'pumpShotgun' || type.id == 'sciFiRifle';
      if (long) {
        final second = nodes['grip_second']!;
        expect(second['extras'], {'attach': 'grip_L', 'role': 'secondHand'});
        final ahead = _v(second['translation']).dot(aim);
        expect(ahead, inInclusiveRange(0.12, 0.35), reason: type.id);
      }
      expect(nodes.containsKey('grip_second'), gun['secondHand']);

      // ---- the parts that move
      final parts = (gun['parts'] as Map).cast<String, Map>();
      expect(parts.keys.toSet(), containsAll(_moving[type.id]!));
      for (final e in parts.entries) {
        final node = nodes[e.key]!;
        expect(node['mesh'], isNotNull, reason: '${type.id} ${e.key}');
        expect((node['extras'] as Map)['role'], 'movingPart');
        expect(e.value['move'], anyOf('turn', 'slide'));
        expect(_v(e.value['axis']).length, closeTo(1, 1e-3));
      }

      // ---- one shot
      final shot = gun['shot'] as Map;
      final times = (shot['parts'] as Map).cast<String, List>();
      expect(times.keys, contains('trigger'));
      for (final e in times.entries) {
        expect(parts.keys, contains(e.key), reason: type.id);
        final at = [for (final k in e.value) ((k as List)[0] as num)];
        expect(at, [...at]..sort(), reason: '${type.id} ${e.key}');
        // All of it is over before the next shot, and it is back at rest
        // (but for a cylinder, which goes on).
        // An automatic's trigger stays pulled from shot to shot.
        if (shot['auto'] != true || e.key != 'trigger') {
          expect(
            at.last - at.first,
            lessThanOrEqualTo((shot['every'] as num) + 1e-9),
          );
        }
        expect((e.value.first as List)[1], 0);
        expect(
          (e.value.last as List)[1],
          parts[e.key]!['round'] == true ? 1 : 0,
        );
        expect(e.value.any((k) => (k as List)[1] == 1), isTrue);
      }
      final casing = shot['casing'] as Map?;
      expect(casing != null, nodes.containsKey('eject'), reason: type.id);
      if (casing != null && casing['when'] == 'shot') {
        // Out to its right, up and back, while the part that lets it out
        // is open.
        final v = _v(casing['velocity']);
        expect(v.x, lessThan(-1), reason: type.id);
        expect(v.dot(aim), lessThan(0), reason: type.id);
        final at = casing['at'] as num;
        final out = times['slide'] ?? times['bolt'] ?? times['pump']!;
        final open = [
          for (final k in out)
            if ((k as List)[1] == 1) k[0] as num,
        ];
        expect(at, inInclusiveRange(open.first - 0.02, open.last));
      }
      expect((shot['tracer'] as Map)['thickness'], inInclusiveRange(0.1, 1));
      final kick = shot['recoil'] as Map;
      expect(kick['climbDegrees'], inInclusiveRange(3, 35));
      expect(kick['up'] as num, lessThan(kick['settle'] as num));

      // ---- in one piece it is the very mesh the Creator shows
      final whole = Node(mesh: buildWeaponModel(d)!.mesh);
      expect(_triangles(model.node), _triangles(whole), reason: type.id);
    });
  }

  test('a trigger goes back when pulled, a pump and a slide go back', () async {
    for (final (id, part) in [
      for (final t in weaponTypesOf(WeaponKind.gun)) (t.id, 'trigger'),
      ('pistol', 'slide'),
      ('pumpShotgun', 'pump'),
    ]) {
      final bytes = exportGearGlb(WeaponDesign(id))!;
      final gun = (glbJson(bytes)!['extras']! as Map)['gun'] as Map;
      final aim = _v(gun['aim']);
      final how = (gun['parts'] as Map)[part] as Map;
      final node = _all((await loadGltfModel(bytes, name: id)).node)
          .firstWhere((n) => n.name == part);
      double middle() {
        var sum = 0.0, n = 0;
        node.visit(Matrix4.identity(), (x, w) {
          final p = x.mesh?.positions;
          for (var i = 0; p != null && i < p.length; i += 3) {
            sum += w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).dot(aim);
            n++;
          }
        });
        return sum / n;
      }

      final was = middle();
      if (how['move'] == 'turn') {
        node.rotation = Quaternion.axisAngle(
          _v(how['axis']),
          (how['degrees'] as num) * math.pi / 180,
        );
      } else {
        node.position += _v(how['axis']) * (how['metres'] as num).toDouble();
      }
      expect(middle(), lessThan(was - 0.002), reason: '$id $part');
    }
  });

  test(
    'spinning barrels, side drum, front handle and silencer, on every gun',
    () {
      Map gunOf(WeaponDesign d) =>
          (glbJson(exportGearGlb(d)!)!['extras']! as Map)['gun'] as Map;
      Map<Object?, Map> nodesOf(WeaponDesign d) => {
        for (final n in glbJson(exportGearGlb(d)!)!['nodes']! as List)
          (n as Map)['name']: n,
      };
      WeaponPart part(WeaponSlot s, String id) =>
          weaponPartsOf(s).firstWhere((p) => p.id == id);
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        final d = WeaponDesign(type.id);
        // The barrels turn on by one a shot, a mesh of their own.
        final spin = d.withPart(part(WeaponSlot.barrel, 'spinning'));
        final how = (gunOf(spin)['parts'] as Map)['barrels'] as Map;
        expect(how['degrees'], 60, reason: type.id);
        expect(how['round'], isTrue);
        expect(nodesOf(spin)['barrels']!['mesh'], isNotNull);
        final turns = ((gunOf(spin)['shot'] as Map)['parts'] as Map)['barrels'];
        expect((turns as List).last[1], 1);
        // The drum comes off to its left.
        final pan = d.withPart(part(WeaponSlot.magazine, 'pan'));
        expect(((gunOf(pan)['parts'] as Map)['magazine'] as Map)['axis'], [
          1, 0, 0, //
        ]);
        // The other hand has a place on the handle, ahead of the fist.
        final two = d.withPart(part(WeaponSlot.gunExtra, 'frontGrip'));
        expect(gunOf(two)['secondHand'], isTrue, reason: type.id);
        final at = _v(nodesOf(two)['grip_second']!['translation']);
        expect(at.dot(_v(gunOf(two)['aim'])), greaterThan(0.08));
        // Silenced: a mist, no flash (an energy gun keeps its own).
        final quiet = d.withPart(part(WeaponSlot.barrel, 'silencer'));
        if (type.id != 'sciFiRifle') {
          final flash = (gunOf(quiet)['shot'] as Map)['flash'] as Map;
          expect(flash['pick'], ['gun_mist'], reason: type.id);
        }
      }
    },
  );

  test('every mix of parts exports, its points with it', () {
    for (final slot in weaponSlotsOf(WeaponKind.gun)) {
      for (final part in weaponPartsOf(slot)) {
        for (final on in ['pistol', 'pumpShotgun']) {
          final d = WeaponDesign(on).withPart(part);
          final Uint8List glb = exportGearGlb(d)!;
          final names = {
            for (final n in glbJson(glb)!['nodes']! as List) (n as Map)['name'],
          };
          expect(
            names,
            containsAll(['grip', 'muzzle', 'trigger']),
            reason: '$on with ${slot.name} ${part.id}',
          );
        }
      }
    }
  });
}
