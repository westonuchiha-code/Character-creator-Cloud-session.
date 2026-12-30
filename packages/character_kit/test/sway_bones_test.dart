// Swaying bones in the .glb: long hair and a hanging top's tail get
// chains of extra joints after the 17, which change nothing at rest or
// under clips that leave them unposed.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// The BIN chunk of a .glb.
ByteData _bin(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final jsonLength = bd.getUint32(12, Endian.little);
  final at = 20 + jsonLength;
  final binLength = bd.getUint32(at, Endian.little);
  return ByteData.sublistView(glb, at + 8, at + 8 + binLength);
}

/// The numbers of accessor [i] (floats or unsigned bytes), flat.
List<double> _read(Map<String, Object?> json, ByteData bin, int i) {
  final a = (json['accessors'] as List)[i] as Map;
  final v = (json['bufferViews'] as List)[a['bufferView'] as int] as Map;
  final per = switch (a['type']) {
    'SCALAR' => 1,
    'VEC2' => 2,
    'VEC3' => 3,
    'VEC4' => 4,
    _ => 16,
  };
  final n = (a['count'] as int) * per;
  final o = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
  return [
    for (var k = 0; k < n; k++)
      a['componentType'] == 5126
          ? bin.getFloat32(o + k * 4, Endian.little)
          : bin.getUint8(o + k).toDouble(),
  ];
}

/// A rigid transform: 3x3 rotation (row-major) and a translation.
typedef _Xf = (List<double>, List<double>);

List<double> _apply(_Xf t, List<double> p) => [
  for (var r = 0; r < 3; r++)
    t.$1[r * 3] * p[0] +
        t.$1[r * 3 + 1] * p[1] +
        t.$1[r * 3 + 2] * p[2] +
        t.$2[r],
];

_Xf _then(_Xf a, _Xf b) => (
  [
    for (var r = 0; r < 3; r++)
      for (var c = 0; c < 3; c++)
        a.$1[r * 3] * b.$1[c] +
            a.$1[r * 3 + 1] * b.$1[3 + c] +
            a.$1[r * 3 + 2] * b.$1[6 + c],
  ],
  _apply(a, b.$2),
);

/// Every skinned vertex of [glb] with [turn] (joint name -> angle about
/// x, radians) applied to the named joints, part by part.
Map<String, List<double>> _skinned(
  Uint8List glb,
  Map<String, Object?> json, [
  Map<String, double> turn = const {},
]) {
  final bin = _bin(glb);
  final nodes = (json['nodes'] as List).cast<Map>();
  final world = <int, _Xf>{};
  void walk(int i, _Xf up) {
    final n = nodes[i];
    final t = ((n['translation'] as List?) ?? [0, 0, 0])
        .map((e) => (e as num).toDouble())
        .toList();
    final a = turn[n['name']] ?? 0;
    final rot = [
      1.0, 0.0, 0.0, //
      0.0, math.cos(a), -math.sin(a),
      0.0, math.sin(a), math.cos(a),
    ];
    final me = _then(up, (rot, t));
    world[i] = me;
    for (final c in (n['children'] as List? ?? const [])) {
      walk(c as int, me);
    }
  }

  walk(0, ([1, 0, 0, 0, 1, 0, 0, 0, 1], [0, 0, 0]));
  final skin = (json['skins'] as List).first as Map;
  final joints = (skin['joints'] as List).cast<int>();
  final ibm = _read(json, bin, skin['inverseBindMatrices'] as int);
  final mats = [
    for (final (k, j) in joints.indexed)
      _then(world[j]!, (
        [1.0, 0, 0, 0, 1, 0, 0, 0, 1],
        [ibm[k * 16 + 12], ibm[k * 16 + 13], ibm[k * 16 + 14]],
      )),
  ];
  final out = <String, List<double>>{};
  for (final m in (glbJsonWithoutShadow(json)['meshes'] as List).cast<Map>()) {
    final attrs = ((m['primitives'] as List).first as Map)['attributes'] as Map;
    final pos = _read(json, bin, attrs['POSITION'] as int);
    final js = _read(json, bin, attrs['JOINTS_0'] as int);
    final ws = _read(json, bin, attrs['WEIGHTS_0'] as int);
    final done = <double>[];
    for (var i = 0; i < pos.length ~/ 3; i++) {
      final p = [pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]];
      final s = [0.0, 0.0, 0.0];
      for (var k = 0; k < 4; k++) {
        final w = ws[i * 4 + k];
        if (w == 0) continue;
        final q = _apply(mats[js[i * 4 + k].toInt()], p);
        for (var a = 0; a < 3; a++) {
          s[a] += w * q[a];
        }
      }
      done.addAll(s);
    }
    out[m['name'] as String] = done;
  }
  return out;
}

void _same(Map<String, List<double>> a, Map<String, List<double>> b) {
  expect(a.keys, b.keys);
  for (final k in a.keys) {
    final x = a[k]!, y = b[k]!;
    expect(x.length, y.length, reason: k);
    var worst = 0.0;
    for (var i = 0; i < x.length; i++) {
      worst = math.max(worst, (x[i] - y[i]).abs());
    }
    expect(worst, lessThan(1e-5), reason: k);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final swaying = junoDesign.copyWith(
    hair: 'highPonytail',
    top: 'jersey_hockey',
  );

  test('a ponytail swaying, a long hanging tail on cloth bones', () {
    final model = FacetModel.build(swaying.toSpec());
    final rig = ClothRig.of(model);
    final info = exportFacetGlbInfo(model);
    final json = info.json;
    final chains = ((json['extras'] as Map)['swayChains'] as List).cast<Map>();
    final names = [for (final c in chains) c['name']];
    expect(names, contains('hair_back'));
    // (the tail hangs on cloth bones, keyed in the clips: not swayed)
    expect(names.where((n) => '$n'.startsWith('coat_')), isEmpty);
    final panels = ((json['extras'] as Map)['cloth'] as Map)['panels'] as List;
    expect([for (final p in panels) (p as Map)['name']], contains('tail'));
    final nodes = (json['nodes'] as List).cast<Map>();
    final skin = ((json['skins'] as List).first as Map)['joints'] as List;
    // The 17 first, in their order, the leg bends and cloth bones, then
    // the chains' joints.
    final fixed = 17 + rig.extraCount;
    expect(
      [for (final j in skin.take(fixed)) nodes[j as int]['name']],
      [...facetJoints, ...rig.extraNames],
    );
    final extra = [for (final j in skin.skip(fixed)) nodes[j as int]];
    expect(extra.length, chains.length * 3);
    for (final n in extra) {
      expect((n['extras'] as Map)['sway'], true);
    }
    for (final c in chains) {
      final js = (c['joints'] as List).cast<String>();
      expect(js, [for (var k = 0; k < 3; k++) '${c['name']}_$k']);
      expect(c['stiffness'], isA<num>());
      expect(c['damping'], isA<num>());
      expect(c['gravity'], isA<num>());
      // Each hangs from its parent, joint under joint, going down.
      final parent = nodes.indexWhere((n) => n['name'] == c['parent']);
      var up = parent;
      for (final j in js) {
        final i = nodes.indexWhere((n) => n['name'] == j);
        expect((nodes[up]['children'] as List), contains(i));
        expect(
          (nodes[i]['translation'] as List)[1] as num,
          lessThanOrEqualTo(0),
        );
        up = i;
      }
    }
    final hair = chains.firstWhere((c) => c['name'] == 'hair_back');
    expect(hair['parent'], 'head');
    // Some vertices really follow the chains' tips.
    final bin = _bin(info.bytes);
    var onTip = 0;
    for (final m
        in (glbJsonWithoutShadow(json)['meshes'] as List).cast<Map>()) {
      final attrs =
          ((m['primitives'] as List).first as Map)['attributes'] as Map;
      final js = _read(json, bin, attrs['JOINTS_0'] as int);
      final ws = _read(json, bin, attrs['WEIGHTS_0'] as int);
      for (var i = 0; i < js.length; i++) {
        if (js[i] >= fixed && ws[i] > 0.5) onTip++;
      }
    }
    expect(onTip, greaterThan(10));
  });

  test('at rest and under clips the chains change nothing', () {
    final model = FacetModel.build(swaying.toSpec());
    final withSway = exportFacetGlbInfo(model);
    final without = exportFacetGlbInfo(model, swayBones: false);
    expect(
      ((without.json['skins'] as List).first as Map)['joints'] as List,
      hasLength(17 + ClothRig.of(model).extraCount),
    );
    _same(
      _skinned(withSway.bytes, withSway.json),
      _skinned(without.bytes, without.json),
    );
    // Rest = the positions as written.
    final rest = _skinned(withSway.bytes, withSway.json);
    final bin = _bin(withSway.bytes);
    final json = withSway.json;
    for (final m
        in (glbJsonWithoutShadow(json)['meshes'] as List).cast<Map>()) {
      final attrs =
          ((m['primitives'] as List).first as Map)['attributes'] as Map;
      final pos = _read(json, bin, attrs['POSITION'] as int);
      _same({'p': rest[m['name']]!}, {'p': pos});
    }
    // A head nod and a bent hips/spine pose with the chains unposed.
    const pose = {'head': 0.5, 'spine': -0.3, 'hips': 0.2, 'upperLegL': 0.7};
    _same(
      _skinned(withSway.bytes, withSway.json, pose),
      _skinned(without.bytes, without.json, pose),
    );
    // Posing a chain does move the hair.
    final swung = _skinned(withSway.bytes, withSway.json, {
      ...pose,
      'hair_back_0': 0.6,
    });
    final still = _skinned(withSway.bytes, withSway.json, pose);
    var moved = 0.0;
    for (final k in swung.keys) {
      for (var i = 0; i < swung[k]!.length; i++) {
        moved = math.max(moved, (swung[k]![i] - still[k]![i]).abs());
      }
    }
    expect(moved, greaterThan(0.02));
  });

  test('nothing hanging, no chains', () {
    for (final d in [
      junoDesign.copyWith(hair: 'buzzCut'),
      junoDesign.copyWith(hair: 'afro'),
    ]) {
      final model = FacetModel.build(d.toSpec());
      final json = exportFacetGlbInfo(model).json;
      expect((json['extras'] as Map).containsKey('swayChains'), isFalse);
      expect(
        ((json['skins'] as List).first as Map)['joints'] as List,
        hasLength(17 + ClothRig.of(model).extraCount),
      );
      expect(
        [for (final n in (json['nodes'] as List).cast<Map>()) n['extras']]
            .whereType<Map>()
            .where((e) => e['sway'] == true),
        isEmpty,
      );
    }
  });

  test('engine3d loads it, chains under their parents', () async {
    final info = exportFacetGlbInfo(FacetModel.build(swaying.toSpec()));
    final m = await loadGltfModel(info.bytes, name: 'x');
    Node? find(Node n, String name) {
      if (n.name == name) return n;
      for (final c in n.children) {
        final f = find(c, name);
        if (f != null) return f;
      }
      return null;
    }

    final head = find(m.node, 'head')!;
    expect(find(head, 'hair_back_2'), isNotNull);
    final hips = find(m.node, 'hips')!;
    expect(find(hips, 'cloth_tail_0_0'), isNotNull);
    expect(jsonEncode(info.json['extras']), contains('swayChains'));
  });
}
