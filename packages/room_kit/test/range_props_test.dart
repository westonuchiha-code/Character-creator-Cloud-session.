// The shooting range's pieces (range_props.dart), read back from the
// exported .glb: every one in every colourway, the clean and the shot
// target, the parts that move and the places for a game's guns.
import 'package:character_kit/facet.dart'
    show WeaponDesign, WeaponKind, exportGearGlb, weaponTypesOf;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _room(String type, {String? way, Map<String, Object?>? state}) =>
    RoomDesign(
      name: 'Range',
      width: 10,
      depth: 10,
      objects: [
        PlacedObject(
          id: 'p',
          type: type,
          x: 3,
          z: 3,
          colourway: way,
          state: state ?? const {},
        ),
      ],
    );

/// The nodes of the exported room's piece `p`, by name.
Map<String, Map<String, Object?>> _nodes(RoomDesign d) => {
  for (final n
      in (glbJson(exportRoomGlb(d))['nodes']! as List)
          .cast<Map<String, Object?>>())
    if ('${n['name']}'.contains('p_')) '${n['name']}': n,
  for (final n
      in (glbJson(exportRoomGlb(d))['nodes']! as List)
          .cast<Map<String, Object?>>())
    if (n['name'] == 'obj_p') 'obj_p': n,
};

Map<String, Object?> _extras(Map<String, Object?>? n) =>
    (n!['extras']! as Map).cast<String, Object?>();

int _triangles(Node n) =>
    (n.mesh?.triangleCount ?? 0) +
    n.children.fold(0, (a, c) => a + _triangles(c));

void main() {
  test('each is in the catalogue, in its footprint, with colourways', () {
    expect(rangeObjects.length, 15);
    for (final t in rangeObjects) {
      expect(roomObjectType(t.id), same(t), reason: t.id);
      expect(t.group, 'Shooting range');
      expect(colourwaysOf(t).length, 5, reason: t.id);
      expect(colourSlotsOf(t), isNotEmpty, reason: t.id);
      final hangs = t.mount == RoomMount.ceiling;
      for (final p in t.shape().parts) {
        expect(p.tex == null || roomTexture(p.tex!) != null, isTrue);
        final m = p.mesh.positions;
        for (var i = 0; i < m.length; i += 3) {
          expect(m[i].abs(), lessThan(t.w * 0.25 + 0.06), reason: t.id);
          expect(m[i + 2].abs(), lessThan(t.d * 0.25 + 0.06), reason: t.id);
          expect(
            hangs ? -m[i + 1] : m[i + 1],
            inInclusiveRange(-1e-6, t.height + 0.02),
            reason: t.id,
          );
        }
      }
    }
  });

  test('each, in every colourway, goes into the .glb', () async {
    for (final t in rangeObjects) {
      for (final w in colourwaysOf(t)) {
        final root = (await loadGltfModel(
          exportRoomGlb(
            _room(t.id, way: w.id == originalColourway.id ? null : w.id),
          ),
        )).node;
        final node = root.find('obj_p');
        expect(node, isNotNull, reason: '${t.id} ${w.id}');
        expect(_triangles(node!), greaterThan(40), reason: '${t.id} ${w.id}');
      }
    }
  });

  test('a target file holds the clean and the shot paper', () {
    for (final id in ['rgRings', 'rgFigure', 'rgRail']) {
      for (final shot in [false, true]) {
        final n = _nodes(_room(id, state: {'alt': shot}));
        final looks = (_extras(n['obj_p'])['switch']! as Map)['looks']! as List;
        expect(
          [for (final l in looks) (l as Map)['name']],
          ['original', 'Shot'],
        );
        final holes = _extras(n['p_look_1']);
        expect(holes['shownWhen'], {'alt': true, 'look': 0}, reason: id);
        expect(holes['visible'] ?? true, shot, reason: '$id $shot');
      }
    }
    // (The rail's holes ride with its carrier.)
    final j = glbJson(exportRoomGlb(_room('rgRail')));
    final all = (j['nodes']! as List).cast<Map<String, Object?>>();
    final carrier = all.firstWhere((n) => n['name'] == 'p_carrier');
    expect([
      for (final c in carrier['children']! as List) all[c as int]['name'],
    ], contains('p_look_1'));
    expect(_extras(carrier)['runs'], [0, 0, -1.6]);
    expect(_extras(carrier)['slide'], [0.0, 0.0, -1.6]);
  });

  test('the plates fall one by one, the case opens, the sign has a blank', () {
    final plates = _nodes(_room('rgPlates'));
    for (var i = 1; i <= 5; i++) {
      final x = _extras(plates['p_plate$i']);
      expect(x['falls'], isTrue);
      expect(x['axis'], [1.0, 0.0, 0.0]);
      expect(x['openAngle'], -1.5);
    }
    final lid = _extras(_nodes(_room('rgCase'))['p_lid']);
    expect(lid['openAngle'], -1.8);
    final sign = _extras(_nodes(_room('rgSign'))['obj_p']);
    expect(
      [
        for (final l in (sign['switch']! as Map)['looks']! as List)
          (l as Map)['name'],
      ],
      ['original', 'Glasses', 'Blank'],
    );
  });

  test('every gun fits the case, and the rack has five places', () async {
    final case_ = _extras(_nodes(_room('rgCase'))['p_gun']);
    expect(case_['place'], 'gun');
    expect(case_['aim'], [-1, 0, 0]);
    final rack = _nodes(_room('rgRack'));
    expect(
      ((rack['p_gun1']!['translation']! as List)[1] as num).toDouble(),
      closeTo(0.462, 1e-4),
    );
    for (var i = 1; i <= 5; i++) {
      final x = _extras(rack['p_gun$i']);
      expect(x['rests'], 'butt');
      expect(x['aim'], [0, 1, 0]);
    }
    final guns = weaponTypesOf(WeaponKind.gun);
    expect(guns, isNotEmpty);
    for (final type in guns) {
      final root = (await loadGltfModel(exportGearGlb(WeaponDesign(type.id))!))
          .node;
      final lo = [9.0, 9.0, 9.0], hi = [-9.0, -9.0, -9.0];
      root.visit(Matrix4.identity(), (n, w) {
        final m = n.mesh;
        if (m == null) return;
        for (var i = 0; i < m.positions.length; i += 3) {
          final v = w.transformed3(
            Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]),
          );
          for (var a = 0; a < 3; a++) {
            if (v[a] < lo[a]) lo[a] = v[a];
            if (v[a] > hi[a]) hi[a] = v[a];
          }
        }
      });
      final size = [for (var a = 0; a < 3; a++) hi[a] - lo[a]]..sort();
      // (Inside the case's rim: 0.80 x 0.35 m.)
      expect(size[2], lessThan(0.8), reason: '${type.id} long');
      expect(size[1], lessThan(0.35), reason: '${type.id} high');
      // (A long gun's barrel comes above the rack's bar.)
      if (size[2] > 0.4) {
        expect(size[2], greaterThan(0.85 - 0.462), reason: type.id);
      }
    }
  });

  test('small things stand on the bench', () {
    final (d, _) = placeObject(
      const RoomDesign(name: 'Range', width: 10, depth: 10),
      'rgBench',
      3,
      3,
      0,
    );
    for (final id in ['rgCase', 'rgRest', 'rgKit', 'rgEars', 'rgGlasses']) {
      final (d2, problem) = placeObject(d!, id, 3, 3, 0);
      expect(problem, isNull, reason: id);
      expect(d2!.objects.last.on, d.objects.last.id, reason: id);
    }
  });
}
