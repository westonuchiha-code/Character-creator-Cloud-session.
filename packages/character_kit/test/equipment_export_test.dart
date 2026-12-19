// Equipment (apps/character_creator/EXPORTS.md): what a character wears
// that moves with one joint comes off as .glb files of its own, each
// piece in the frame of the attach point it goes on. Put back on those
// nodes it lands where the character's own .glb draws it, at rest and in
// a pose; the character without it has exactly those triangles fewer.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The world matrices of a glTF's nodes, by name; [pose] turns the named
/// nodes (as a move turns joints).
Map<String, Matrix4> _worlds(
  Map<String, Object?> json, [
  Map<String, Quaternion> pose = const {},
]) {
  final nodes = (json['nodes'] as List).cast<Map>();
  final out = <String, Matrix4>{};
  void walk(int i, Matrix4 parent) {
    final n = nodes[i];
    final t = (n['translation'] as List?)?.cast<num>() ?? const [0, 0, 0];
    final r = (n['rotation'] as List?)?.cast<num>() ?? const [0, 0, 0, 1];
    var q = Quaternion(
      r[0].toDouble(),
      r[1].toDouble(),
      r[2].toDouble(),
      r[3].toDouble(),
    );
    final turn = pose[n['name']];
    if (turn != null) q = turn * q;
    final world =
        parent *
        Matrix4.compose(
          Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble()),
          q,
          Vector3(1, 1, 1),
        );
    out[n['name'] as String] = world;
    for (final c in (n['children'] as List?)?.cast<int>() ?? const <int>[]) {
      walk(c, world);
    }
  }

  walk(0, Matrix4.identity());
  return out;
}

/// Where each mesh node of an equipment item's [json] is drawn, on the
/// character whose nodes are at [character]: a piece node (extras.attach)
/// on its attach node; a moving part (extras.mover, a plain node of its
/// own) under the piece it goes with, at its pivot.
Map<String, Matrix4> _placed(
  Map<String, Object?> json,
  Map<String, Matrix4> character,
) {
  final nodes = (json['nodes'] as List).cast<Map>();
  final own = _worlds(json);
  final parentOf = <int, int>{};
  for (final (i, n) in nodes.indexed) {
    for (final c in (n['children'] as List?)?.cast<int>() ?? const <int>[]) {
      parentOf[c] = i;
    }
  }
  final out = <String, Matrix4>{};
  for (final (i, n) in nodes.indexed) {
    if (n['mesh'] == null) continue;
    final extras = n['extras'] as Map;
    var piece = i;
    if (extras['attach'] == null) {
      // A moving part: a plain node under its piece.
      expect(extras['mover'], isNotNull, reason: '${n['name']}');
      piece = parentOf[i]!;
    }
    final pn = nodes[piece];
    final attach = (pn['extras'] as Map)['attach'] as String;
    expect(pn['name'], 'piece_$attach');
    out[n['name'] as String] =
        character[attach]! *
        Matrix4.inverted(own[pn['name']]!) *
        own[n['name']]!;
  }
  return out;
}

/// The bytes of accessor [i] as floats (or ints).
List<num> _read(Map<String, Object?> json, Uint8List glb, int i) {
  final acc = (json['accessors'] as List)[i] as Map;
  final view = (json['bufferViews'] as List)[acc['bufferView'] as int] as Map;
  final bd = ByteData.sublistView(glb);
  final jsonLen = bd.getUint32(12, Endian.little);
  final bin = 20 + jsonLen + 8 + (view['byteOffset'] as int);
  final n =
      (acc['count'] as int) *
      switch (acc['type']) {
        'SCALAR' => 1,
        'VEC2' => 2,
        'VEC3' => 3,
        _ => 4,
      };
  return switch (acc['componentType']) {
    5126 => [
      for (var k = 0; k < n; k++) bd.getFloat32(bin + k * 4, Endian.little),
    ],
    5123 => [
      for (var k = 0; k < n; k++) bd.getUint16(bin + k * 2, Endian.little),
    ],
    5125 => [
      for (var k = 0; k < n; k++) bd.getUint32(bin + k * 4, Endian.little),
    ],
    _ => [for (var k = 0; k < n; k++) glb[bin + k]],
  };
}

/// Every triangle corner of mesh node [node], drawn by [worlds]: a
/// skinned mesh by its joints and weights, a plain one by its node.
List<List<Vector3>> _drawn(
  Map<String, Object?> json,
  Uint8List glb,
  Map node,
  Map<String, Matrix4> worlds,
  Map<String, Vector3> bind,
) {
  final mesh = (json['meshes'] as List)[node['mesh'] as int] as Map;
  final out = <List<Vector3>>[];
  for (final p in (mesh['primitives'] as List).cast<Map>()) {
    final a = p['attributes'] as Map;
    final pos = _read(json, glb, a['POSITION'] as int);
    final idx = _read(json, glb, p['indices'] as int);
    final skinned = node['skin'] != null;
    final j = skinned ? _read(json, glb, a['JOINTS_0'] as int) : null;
    final w = skinned ? _read(json, glb, a['WEIGHTS_0'] as int) : null;
    Vector3 at(int v) {
      final local = Vector3(
        pos[v * 3].toDouble(),
        pos[v * 3 + 1].toDouble(),
        pos[v * 3 + 2].toDouble(),
      );
      if (!skinned) return worlds[node['name']]!.transformed3(local);
      var sum = Vector3.zero();
      for (var k = 0; k < 4; k++) {
        final wt = w![v * 4 + k].toDouble();
        if (wt == 0) continue;
        final ji = j![v * 4 + k].toInt();
        // (the leg bends and cloth bones after the 17: at rest here)
        if (ji >= facetJoints.length) {
          sum += local * wt;
          continue;
        }
        final joint = facetJoints[ji];
        sum += worlds[joint]!.transformed3(local - bind[joint]!) * wt;
      }
      return sum;
    }

    for (var t = 0; t < idx.length; t += 3) {
      out.add([
        at(idx[t].toInt()),
        at(idx[t + 1].toInt()),
        at(idx[t + 2].toInt()),
      ]);
    }
  }
  return out;
}

String _key(List<Vector3> tri) {
  final pts = [
    for (final v in tri)
      '${(v.x * 2000).round()},${(v.y * 2000).round()},${(v.z * 2000).round()}',
  ]..sort();
  return pts.join('|');
}

/// How far triangle [k] is from the nearest of [pool] (metres, its
/// farthest corner).
double _nearest(String k, Iterable<String> pool) {
  List<List<int>> pts(String s) => [
    for (final c in s.split('|')) c.split(',').map(int.parse).toList(),
  ];
  final mine = pts(k);
  var best = double.infinity;
  for (final other in pool) {
    if (other == k) return 0;
    final o = pts(other);
    var e = 0.0;
    for (var c = 0; c < 3; c++) {
      final dx = mine[c][0] - o[c][0];
      final dy = mine[c][1] - o[c][1];
      final dz = mine[c][2] - o[c][2];
      e = math.max(e, math.sqrt(dx * dx + dy * dy + dz * dz) / 2000);
    }
    best = math.min(best, e);
  }
  return best;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // A hat that presses the hair, glasses, a backpack, dangling earrings,
  // bracelets and rings on both sides, on each of the three base characters.
  const worn = {
    PartSlot.head: 'hat_beanie_cuff',
    PartSlot.face: 'face_round_wood',
    PartSlot.back: 'bag_mini_backpack_suede',
    PartSlot.ears: 'ear_big_hoop',
    PartSlot.wrists: 'wrist_beads',
    PartSlot.hands: 'ring_chunky',
  };
  CharacterDesign dressed(CharacterDesign d) =>
      d.copyWith(accessories: {...d.accessories, ...worn});

  test('equipment put back on its attach points lands where it was', () {
    for (final base in facetBaseDesigns) {
      final d = dressed(base);
      final spec = d.toSpec();
      final model = FacetModel.build(spec);
      final normal = exportFacetGlbInfo(model);
      final out = exportFacetWithEquipment(model, design: d.toJson());
      expect(
        {for (final i in out.items) i.slot},
        worn.keys.toSet(),
        reason: d.name,
      );
      final bare = out.character;
      final bind = model.bindJoints;
      final poses = <String, Map<String, Quaternion>>{
        'rest': const {},
        // Head turned and tipped, arms up, the whole body turned (the
        // spine and chest themselves unbent: a bag leans on both, and
        // is put on the chest).
        'posed': {
          'hips': Quaternion.axisAngle(Vector3(0, 1, 0), 0.7),
          'neck': Quaternion.axisAngle(Vector3(1, 0, 0), 0.3),
          'head': Quaternion.axisAngle(Vector3(0.2, 1, 0.3).normalized(), 0.9),
          'upperArmR': Quaternion.axisAngle(Vector3(1, 0, 0), -1.1),
          'lowerArmL': Quaternion.axisAngle(Vector3(1, 0.3, 0), -0.8),
        },
      };
      for (final MapEntry(key: label, value: pose) in poses.entries) {
        final wNormal = _worlds(normal.json, pose);
        final wBare = _worlds(bare.json, pose);
        // What the character's own .glb draws of the things worn.
        final drawn = <String>{};
        for (final n in (normal.json['nodes'] as List).cast<Map>()) {
          if (n['mesh'] == null) continue;
          // (Moving parts: each a plain node of its own, mover_<name>.)
          if (!const [
                'mesh_hat',
                'mesh_acc',
                'mesh_gear',
              ].contains(n['name']) &&
              !(n['name'] as String).startsWith('mover_')) {
            continue;
          }
          for (final t in _drawn(normal.json, normal.bytes, n, wNormal, bind)) {
            drawn.add(_key(t));
          }
        }
        for (final item in out.items) {
          if (item.slot == PartSlot.ears && label == 'posed') {
            // (Dangling earrings swing in the Creator; at rest they hang
            // where the file has them.)
            continue;
          }
          final json = item.info.json;
          var worst = 0.0;
          var count = 0;
          // Each piece on the bare character's node of that name.
          final placed = _placed(json, wBare);
          for (final n in (json['nodes'] as List).cast<Map>()) {
            if (n['mesh'] == null) continue;
            for (final t in _drawn(json, item.bytes, n, placed, bind)) {
              count++;
              // The nearest drawn triangle (its corners, in any order).
              final best = _nearest(_key(t), drawn);
              worst = math.max(worst, best);
            }
          }
          expect(count, greaterThan(0), reason: '${d.name} ${item.slot}');
          expect(
            worst,
            lessThan(0.002),
            reason: '${d.name} ${item.part.id} $label',
          );
        }
      }
      // Where each goes.
      String attachOf(PartSlot s) =>
          out.items.singleWhere((i) => i.slot == s).attach.join(',');
      expect(attachOf(PartSlot.head), 'head_top');
      expect(attachOf(PartSlot.face), 'face');
      expect(attachOf(PartSlot.back), 'back');
      expect(attachOf(PartSlot.ears), 'ear_L,ear_R');
      expect(attachOf(PartSlot.wrists), 'forearm_L,forearm_R');
      expect(attachOf(PartSlot.hands), 'hand_L,hand_R');
      final hat = out.items.singleWhere((i) => i.slot == PartSlot.head);
      final extras = hat.info.json['extras'] as Map;
      expect(extras['hair'], 'pressedUnderHat');
      expect((extras['design'] as Map)['part'], 'hat_beanie_cuff');
      final bag = out.items.singleWhere((i) => i.slot == PartSlot.back);
      expect((bag.info.json['extras'] as Map)['rigidFrom'], isNotNull);
    }
  });

  test('the character without its equipment drops exactly those', () {
    for (final base in facetBaseDesigns) {
      final d = dressed(base);
      final model = FacetModel.build(d.toSpec());
      final normal = exportFacetGlbInfo(model);
      final out = exportFacetWithEquipment(model);
      final bare = out.character;
      final bind = model.bindJoints;
      Map<String, List<String>> tris(FacetGlbInfo info) {
        final w = _worlds(info.json);
        return {
          for (final n in (info.json['nodes'] as List).cast<Map>())
            if (n['mesh'] != null)
              n['name'] as String: [
                for (final t in _drawn(info.json, info.bytes, n, w, bind))
                  _key(t),
              ],
        };
      }

      final a = tris(normal), b = tris(bare);
      // The hair as it is with no hat on comes along; nothing else new.
      expect(b.keys.toSet().difference(a.keys.toSet()), {'mesh_hairFree'});
      expect(
        (bare.json['extras'] as Map)['equipment'],
        containsPair('hairFree', 'mesh_hairFree'),
      );
      final removed = <String>[];
      for (final MapEntry(:key, :value) in a.entries) {
        final left = [...?b[key]];
        for (final t in value) {
          if (!left.remove(t)) removed.add(t);
        }
        expect(left, isEmpty, reason: '${d.name} $key: only what was there');
      }
      // What came off is what the items hold, no more and no less.
      final items = <String>[];
      final w = _worlds(bare.json);
      for (final item in out.items) {
        final placed = _placed(item.info.json, w);
        for (final n in (item.info.json['nodes'] as List).cast<Map>()) {
          if (n['mesh'] == null) continue;
          for (final t in _drawn(item.info.json, item.bytes, n, placed, bind)) {
            items.add(_key(t));
          }
        }
      }
      expect(removed.length, items.length, reason: d.name);
      for (final t in items) {
        expect(_nearest(t, removed), lessThan(0.0005), reason: d.name);
      }
      // Nothing that bends with the body moved.
      for (final key in ['mesh_body', 'mesh_face', 'mesh_hair']) {
        expect(b[key], a[key], reason: '${d.name} $key');
      }
    }
  });

  test('the plain export is as it was', () {
    final d = dressed(junoDesign);
    final model = FacetModel.build(d.toSpec());
    final json = exportFacetGlbInfo(model).json;
    final names = [
      for (final n in (json['nodes'] as List).cast<Map>()) n['name'],
    ];
    expect(names, isNot(contains('mesh_hairFree')));
    expect((json['extras'] as Map).containsKey('equipment'), isFalse);
  });
}
