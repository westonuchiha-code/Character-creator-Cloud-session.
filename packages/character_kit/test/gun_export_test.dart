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

  group('put together as a gun works', () {
    WeaponPart part(WeaponSlot s, String id) =>
        weaponPartsOf(s).firstWhere((p) => p.id == id);
    Map gunOf(WeaponDesign d) =>
        (glbJson(exportGearGlb(d)!)!['extras']! as Map)['gun'] as Map;

    /// How far along the barrel node [name] of [d]'s file goes: its
    /// hindmost and foremost points (null: all that does not move).
    Future<(double, double)> along(WeaponDesign d, String? name) async {
      final aim = _v(gunOf(d)['aim']);
      final root = (await loadGltfModel(exportGearGlb(d)!, name: 'gun')).node;
      var a = double.infinity, b = -double.infinity;
      final moving = (gunOf(d)['parts'] as Map).keys.toSet();
      final of = {
        for (final n in _all(root))
          if (name == null ? moving.contains(n.name) : n.name == name)
            ..._all(n),
      };
      root.visit(Matrix4.identity(), (n, w) {
        final p = n.mesh?.positions;
        if (of.contains(n) == (name == null) || p == null) return;
        for (var i = 0; i < p.length; i += 3) {
          final u = w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).dot(aim);
          a = math.min(a, u);
          b = math.max(b, u);
        }
      });
      return (a, b);
    }

    test('a pistol: its barrel in its slide, or on the frame ahead of a '
        'short one', () async {
      const pistol = WeaponDesign('pistol');
      final (_, whole) = await along(pistol, 'slide');
      final travel =
          ((gunOf(pistol)['parts'] as Map)['slide'] as Map)['metres'] as num;
      for (final barrel in weaponPartsOf(WeaponSlot.barrel)) {
        if (const {'short', 'silencer'}.contains(barrel.id)) continue;
        final d = pistol.withPart(barrel);
        final (_, end) = await along(d, 'slide');
        expect(end, lessThan(whole - travel), reason: barrel.id);
        final muzzle = _v(
          (glbJson(exportGearGlb(d)!)!['nodes']! as List)
              .cast<Map>()
              .firstWhere((n) => n['name'] == 'muzzle')['translation'],
        ).dot(_v(gunOf(d)['aim']));
        expect(muzzle, greaterThan(end + 0.03), reason: barrel.id);
      }
      // Fed from its side: the slide works behind the chamber.
      for (final id in ['pan', 'bar', 'belt', 'hopper']) {
        final d = pistol.withPart(part(WeaponSlot.magazine, id));
        final (_, end) = await along(d, 'slide');
        final (from, _) = await along(d, 'magazine');
        expect(end, lessThan(whole - 0.1), reason: id);
        if (id == 'bar') expect(end, lessThan(from), reason: id);
      }
    });

    test('a revolver: its cylinder, or another magazine in its place', () {
      for (final m in weaponPartsOf(WeaponSlot.magazine)) {
        final d = const WeaponDesign('revolver').withPart(m);
        final parts = gunOf(d)['parts'] as Map;
        expect(
          parts.containsKey('cylinder'),
          const {'none', 'belt'}.contains(m.id),
          reason: m.id,
        );
        expect(parts.containsKey('magazine'), m.id != 'none', reason: m.id);
      }
    });

    test('whatever throws its cases out has a part that opens it', () {
      for (final body in weaponPartsOf(WeaponSlot.gunBody)) {
        if (body.id == 'revolver') continue;
        for (final barrel in weaponPartsOf(WeaponSlot.barrel)) {
          for (final sight in ['post', 'scope']) {
            final d = const WeaponDesign('pistol')
                .withPart(body)
                .withPart(barrel)
                .withPart(part(WeaponSlot.sights, sight));
            final shot = gunOf(d)['shot'] as Map;
            if (shot['casing'] == null) continue;
            // (Kept until it is loaded: tipped open by hand.)
            if ((shot['casing'] as Map)['when'] == 'reload') {
              expect(gunOf(d)['parts'], contains('tipping'));
              continue;
            }
            expect(
              (shot['parts'] as Map).keys.toSet().intersection({
                'slide',
                'bolt',
                'pump',
              }),
              isNotEmpty,
              reason: '${body.id} ${barrel.id} $sight',
            );
          }
        }
      }
    });

    for (final id in ['rocket', 'rockets'])
      test('$id: what it fires a piece of its own that leaves with the '
          'shot and goes in again, on every gun', () async {
        for (final type in weaponTypesOf(WeaponKind.gun)) {
          for (final m in weaponPartsOf(WeaponSlot.magazine)) {
            final d = WeaponDesign(type.id)
                .withPart(m)
                .withPart(part(WeaponSlot.barrel, id));
            final gun = gunOf(d), shot = gun['shot'] as Map;
            final why = '${type.id} ${m.id}';
            expect(shot['ammo'], 'rocket', reason: why);
            expect(shot['leaves'], 'rocket', reason: why);
            expect(shot['pellets'], id == 'rockets' ? 4 : 1, reason: why);
            expect(shot['auto'], isNot(true), reason: why);
            expect(shot['casing'], isNull, reason: why);
            expect((gun['parts'] as Map).keys, contains('rocket'), reason: why);
            expect((gun['reload'] as Map)['node'], 'rocket', reason: why);
            expect((gun['reload'] as Map)['kind'], 'shells', reason: why);
            expect(gun['secondHand'], isTrue, reason: why);
            // (Nothing works by itself: only the trigger and a hammer.)
            expect(
              (shot['parts'] as Map).keys.toSet().difference({
                'trigger',
                'hammer',
              }),
              isEmpty,
              reason: why,
            );
            expect(gunPictureFits(d), isTrue, reason: why);
          }
          // Its head is ahead of the tube, its motor in it.
          final d = WeaponDesign(type.id).withPart(part(WeaponSlot.barrel, id));
          final muzzle = _v(
            (glbJson(exportGearGlb(d)!)!['nodes']! as List)
                .cast<Map>()
                .firstWhere((n) => n['name'] == 'muzzle')['translation'],
          ).dot(_v(gunOf(d)['aim']));
          final (from, to) = await along(d, 'rocket');
          expect(from, lessThan(muzzle - 0.045), reason: type.id);
          expect(to, greaterThan(muzzle + 0.05), reason: type.id);
        }
      });

    test('two barrels side by side: they tip open with their front sight, '
        'and two shells go in at once, on every gun', () async {
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        for (final m in weaponPartsOf(WeaponSlot.magazine)) {
          final d = WeaponDesign(type.id)
              .withPart(m)
              .withPart(part(WeaponSlot.barrel, 'twin'));
          final gun = gunOf(d), shot = gun['shot'] as Map;
          final reload = gun['reload'] as Map, parts = gun['parts'] as Map;
          final why = '${type.id} ${m.id}';
          expect(shot['ammo'], 'shell', reason: why);
          expect(shot['pellets'], 9, reason: why);
          expect((shot['casing'] as Map)['when'], 'reload', reason: why);
          expect((shot['parts'] as Map).keys, isNot(contains('slide')));
          expect(reload['kind'], 'shells', reason: why);
          expect(reload['item'], 'shell', reason: why);
          expect(reload['rounds'], 2, reason: why);
          expect(reload['rack'], isNull, reason: why);
          expect((parts['tipping'] as Map)['move'], 'turn', reason: why);
          expect(gun['secondHand'], isTrue, reason: why);
          expect(gunPictureFits(d), isTrue, reason: why);
        }
        // (The front sight is on them: nothing left standing ahead.)
        final (_, stays) = await along(
          WeaponDesign(type.id).withPart(part(WeaponSlot.barrel, 'twin')),
          null,
        );
        final (_, tips) = await along(
          WeaponDesign(type.id).withPart(part(WeaponSlot.barrel, 'twin')),
          'tipping',
        );
        expect(stays, lessThan(tips - 0.08), reason: type.id);
        // They go down in front as they open, and up behind.
        final info = gunInfo(
          WeaponDesign(type.id).withPart(part(WeaponSlot.barrel, 'twin')),
        )!;
        final open = gunTip(info.pivots['tipping']!, 1);
        final up = info.aim.cross(Vector3(1, 0, 0));
        expect(
          (open.transformed3(info.muzzle) - info.muzzle).dot(up),
          lessThan(-0.05),
          reason: type.id,
        );
        // (The shells come from behind, where the barrels are open.)
        expect(info.reload.out.dot(info.aim), lessThan(0), reason: type.id);
        expect(info.reload.home.dot(up), greaterThan(info.muzzle.dot(up)));
      }
    });

    test('a long thin barrel with a brake: a hand under it, its flash out at '
        'the sides, with a long scope over any body', () {
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        for (final body in weaponPartsOf(WeaponSlot.gunBody)) {
          final d = WeaponDesign(type.id)
              .withPart(body)
              .withPart(part(WeaponSlot.barrel, 'brake'))
              .withPart(part(WeaponSlot.sights, 'longScope'));
          final gun = gunOf(d), shot = gun['shot'] as Map;
          final why = '${type.id} ${body.id}';
          expect(gun['secondHand'], isTrue, reason: why);
          expect(gunPictureFits(d), isTrue, reason: why);
          if (shot['ammo'] == 'cell') continue;
          expect(
            (shot['flash'] as Map)['pick'],
            contains('gun_flash_split'),
            reason: why,
          );
        }
      }
    });

    test('a heavy machine gun: a ribbed barrel, fed from a belt, goes on by '
        'itself; the barrel on any body has a hand under it', () {
      final barrel = part(WeaponSlot.barrel, 'ribbed');
      for (final body in weaponPartsOf(WeaponSlot.gunBody)) {
        final d = const WeaponDesign('smallMachineGun')
            .withPart(body)
            .withPart(barrel);
        expect(gunOf(d)['secondHand'], isTrue, reason: body.id);
        expect(gunPictureFits(d), isTrue, reason: body.id);
      }
      final shot =
          gunOf(
                const WeaponDesign('smallMachineGun')
                    .withPart(part(WeaponSlot.gunBody, 'receiver'))
                    .withPart(part(WeaponSlot.magazine, 'belt'))
                    .withPart(barrel),
              )['shot']
              as Map;
      expect(shot['ammo'], 'rifle');
      expect(shot['auto'], isTrue);
    });

    test('four barrels go off together, a belt goes on by itself', () {
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        final d = WeaponDesign(type.id);
        for (final id in ['fan', 'four']) {
          final shot =
              gunOf(d.withPart(part(WeaponSlot.barrel, id)))['shot'] as Map;
          expect(shot['pellets'], 4, reason: '${type.id} $id');
        }
        if (const {'revolver', 'pumpShotgun', 'sciFiRifle'}.contains(type.id)) {
          continue;
        }
        final fed =
            gunOf(d.withPart(part(WeaponSlot.magazine, 'belt')))['shot'] as Map;
        expect(fed['auto'], isTrue, reason: type.id);
      }
    });

    test("a vape's cartridge: every shape, whole and in its own glass, on "
        'every gun', () {
      final cell = part(WeaponSlot.magazine, 'cartridge');
      final shape = cell.option('shape')!, glass = cell.option('glass')!;
      expect(shape.choices, [
        for (final c in weaponPartsOf(WeaponSlot.cart)) c.label,
      ]);
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        for (var k = 0; k < shape.choices!.length; k++) {
          final d = WeaponDesign(type.id)
              .withPart(cell)
              .withOption(WeaponSlot.magazine, shape, k * 1.0)
              .withOption(WeaponSlot.magazine, glass, k % 12.0);
          final why = '${type.id} ${shape.choices![k]}';
          final json = glbJson(exportGearGlb(d)!)!;
          final materials = json['materials']! as List;
          // (Its glass see-through, and out with it.)
          final mesh = (json['meshes']! as List).cast<Map>().firstWhere(
            (m) => m['name'] == 'mesh_magazine',
          );
          expect(
            [
              for (final p in (mesh['primitives']! as List).cast<Map>())
                (materials[p['material'] as int] as Map)['alphaMode'],
            ],
            contains('BLEND'),
            reason: why,
          );
          final gun = gunOf(d);
          expect((gun['parts'] as Map).keys, contains('magazine'), reason: why);
          expect(
            (gun['parts'] as Map).keys,
            isNot(contains('cylinder')),
            reason: why,
          );
          expect((gun['shot'] as Map)['ammo'], 'cell', reason: why);
          expect(gunPictureFits(d), isTrue, reason: why);
        }
      }
    });

    test('a jar of energy balls: glass, balls in it, out to the left, on '
        'every gun', () {
      final jar = part(WeaponSlot.magazine, 'hopper');
      final fill = jar.option('fill')!, glass = jar.option('glass')!;
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        int? before;
        for (final (k, full) in [0.05, 0.6, 1.0].indexed) {
          final d = WeaponDesign(type.id)
              .withPart(jar)
              .withOption(WeaponSlot.magazine, fill, full)
              .withOption(WeaponSlot.magazine, glass, k * 4.0);
          final why = '${type.id} $full';
          final json = glbJson(exportGearGlb(d)!)!;
          final materials = json['materials']! as List;
          final accessors = json['accessors']! as List;
          final mesh = (json['meshes']! as List).cast<Map>().firstWhere(
            (m) => m['name'] == 'mesh_magazine',
          );
          final pieces = (mesh['primitives']! as List).cast<Map>();
          expect(
            [
              for (final p in pieces)
                (materials[p['material'] as int] as Map)['alphaMode'],
            ],
            contains('BLEND'),
            reason: why,
          );
          // (The fuller, the more balls.)
          final size = pieces.fold<int>(
            0,
            (n, p) =>
                n + ((accessors[p['indices'] as int] as Map)['count'] as int),
          );
          if (before != null) expect(size, greaterThan(before), reason: why);
          before = size;
          final gun = gunOf(d);
          expect((gun['shot'] as Map)['ammo'], 'cell', reason: why);
          expect(((gun['parts'] as Map)['magazine'] as Map)['axis'], [1, 0, 0]);
          expect(gunPictureFits(d), isTrue, reason: why);
        }
      }
    });

    test("every part's picture has room beside the others'", () {
      for (final type in weaponTypesOf(WeaponKind.gun)) {
        for (final s in weaponSlotsOf(WeaponKind.gun)) {
          for (final p in weaponPartsOf(s)) {
            expect(
              gunPictureFits(WeaponDesign(type.id).withPart(p)),
              isTrue,
              reason: '${type.id} ${p.id}',
            );
          }
        }
      }
    });
  });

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
