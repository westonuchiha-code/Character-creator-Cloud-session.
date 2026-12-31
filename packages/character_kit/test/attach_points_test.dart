// Attach points (apps/character_creator/EXPORTS.md): empty nodes on the
// joints of a character's .glb. A weapon .glb's `grip` put on `grip_R`
// (and a shield's `strap` on `shield_L`), scaled by the node's
// `gearScale`, lands where the Creator draws it.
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
    final s = (n['scale'] as List?)?.cast<num>() ?? const [1, 1, 1];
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
          Vector3(s[0].toDouble(), s[1].toDouble(), s[2].toDouble()),
        );
    out[n['name'] as String] = world;
    for (final c in (n['children'] as List?)?.cast<int>() ?? const <int>[]) {
      walk(c, world);
    }
  }

  walk(0, Matrix4.identity());
  return out;
}

Map<String, Map> _attachNodes(Map<String, Object?> json) => {
  for (final n in (json['nodes'] as List).cast<Map>())
    if ((n['extras'] as Map?)?['attach'] != null) n['name'] as String: n,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a character .glb has its attach points on the joints', () {
    for (final spec in facetBaseSet) {
      final model = FacetModel.build(spec);
      final json = _json(exportFacetGlb(model));
      final nodes = (json['nodes'] as List).cast<Map>();
      final attach = _attachNodes(json);
      expect(attach.keys, facetAttachNames, reason: spec.name);
      expect((json['extras'] as Map)['attachPoints'], facetAttachNames);
      const parents = {
        'grip_R': 'handR',
        'grip_L': 'handL',
        'back': 'chest',
        'hip_R': 'hips',
        'hip_L': 'hips',
        'head_top': 'head',
        'shield_L': 'lowerArmL',
        'face': 'head',
        'ear_L': 'head',
        'ear_R': 'head',
        'shoulder_L': 'upperArmL',
        'shoulder_R': 'upperArmR',
        'forearm_L': 'lowerArmL',
        'forearm_R': 'lowerArmR',
        'hand_L': 'handL',
        'hand_R': 'handR',
        'mouth': 'head',
        'waist': 'hips',
      };
      expect(parents, facetAttachJoint);
      for (final MapEntry(key: name, value: joint) in parents.entries) {
        final parent = nodes.singleWhere(
          (n) => ((n['children'] as List?) ?? const []).contains(
            nodes.indexOf(attach[name]!),
          ),
        );
        expect(parent['name'], joint, reason: '${spec.name} $name');
        expect(attach[name]!['mesh'], isNull);
      }
      // Where they are, at rest (the figure faces +Z, its left is +X).
      final w = _worlds(json);
      Vector3 at(String n) => w[n]!.getTranslation();
      final height = (json['extras'] as Map)['height'] as num;
      expect(at('grip_R').x, lessThan(0), reason: spec.name);
      expect(at('grip_L').x, greaterThan(0), reason: spec.name);
      expect(at('back').z, lessThan(-0.03), reason: '${spec.name} back');
      expect(at('back').y, greaterThan(at('hip_R').y), reason: spec.name);
      expect(at('hip_R').x, lessThan(-0.05), reason: spec.name);
      expect(at('hip_L').x, greaterThan(0.05), reason: spec.name);
      expect(at('head_top').y, closeTo(height, 0.15), reason: spec.name);
      expect(at('shield_L').x, greaterThan(at('grip_L').x - 0.02));
      // The equipment points: the face in front, the ears either side,
      // left things on the left, the waist in front of the hips.
      expect(at('face').z, greaterThan(at('head_top').z), reason: spec.name);
      expect(at('ear_L').x, greaterThan(0.03), reason: spec.name);
      expect(at('ear_R').x, lessThan(-0.03), reason: spec.name);
      expect(at('shoulder_L').x, greaterThan(0), reason: spec.name);
      expect(at('forearm_R').x, lessThan(0), reason: spec.name);
      expect(at('forearm_L').y, lessThan(at('shoulder_L').y));
      expect(at('waist').z, greaterThan(at('hip_L').z), reason: spec.name);
      // A held blade points forward from the fist (+Z), leaning down.
      final blade = w['grip_R']!.getRotation().transform(Vector3(0, 0, 1));
      expect(blade.z, greaterThan(0.9), reason: spec.name);
      expect(blade.y, lessThan(0), reason: spec.name);
    }
  });

  test('the attach points leave the model as it was', () {
    final model = FacetModel.build(junoDesign.toSpec());
    final json = exportFacetGlbInfo(model).json;
    final nodes = (json['nodes'] as List).cast<Map>();
    // The root, the joints, the meshes, the attach points, then the leg
    // bends and cloth bones (cloth.dart) and any swaying bones.
    final names = [for (final n in nodes) n['name']];
    final first = names.indexOf(facetAttachNames.first);
    expect(
      names.sublist(first, first + facetAttachNames.length),
      facetAttachNames,
    );
    expect(
      names
          .sublist(first + facetAttachNames.length)
          .take(ClothRig.of(model).extraCount),
      ClothRig.of(model).extraNames,
    );
    for (final n in nodes.sublist(1, 1 + facetJoints.length)) {
      expect(n['rotation'], isNull, reason: '${n['name']}: no turn at rest');
    }
  });

  test(
    'gear on grip_R and shield_L lands where the Creator draws it',
    () async {
      for (final d in facetBaseDesigns) {
        final s = d.toSpec();
        final json = _json(exportFacetGlb(FacetModel.build(s)));
        final attach = _attachNodes(json);
        final c = await instantiateFacet(FacetModel.holding(s, FacetLook.ps1));
        for (final id in ['longSword', 'shortSword', 'roundShield', 'pavise']) {
          final design = WeaponDesign(id);
          final model = buildWeaponModel(design)!;
          final sword = model.type.kind == WeaponKind.sword;
          // The gear .glb: its hold node at its origin, the mesh unmoved.
          final gear = _json(exportGearGlb(design)!);
          final gearNodes = (gear['nodes'] as List).cast<Map>();
          expect(gearNodes.any((n) => n['translation'] != null), isFalse);
          expect(gearNodes.any((n) => n['rotation'] != null), isFalse);
          final node = sword ? 'grip_R' : 'shield_L';
          final k = (attach[node]!['extras'] as Map)['gearScale'] as num;

          final w = await instantiateWeapon(model);
          attachWeapon(c, w);
          // At rest, and (a sword) in a pose: the arm raised and bent.
          final poses = <Map<String, Quaternion>>[
            const {},
            if (sword) ...[
              {
                'upperArmR': Quaternion.axisAngle(Vector3(1, 0, 0), -1.1),
                'lowerArmR': Quaternion.axisAngle(Vector3(1, 0.3, 0), -0.8),
                'handR': Quaternion.axisAngle(Vector3(0, 0, 1), 0.4),
              },
            ],
          ];
          for (final pose in poses) {
            for (final j in c.joints.values) {
              j.rotation = Quaternion.identity();
            }
            for (final MapEntry(:key, :value) in pose.entries) {
              c.joints[key]!.rotation = value.normalized();
            }
            c.animate(0);
            final drawn = <Node, Matrix4>{};
            c.root.visit(Matrix4.identity(), (n, m) => drawn[n] = m.clone());
            final placed =
                _worlds(json, {
                  for (final e in pose.entries) e.key: e.value.normalized(),
                })[node]! *
                Matrix4.diagonal3Values(
                  k.toDouble(),
                  k.toDouble(),
                  k.toDouble(),
                );
            final p = model.mesh.positions;
            var worst = 0.0;
            for (var i = 0; i < p.length; i += 3 * 7) {
              final v = Vector3(p[i], p[i + 1], p[i + 2]);
              final a = drawn[w.node]!.transformed3(v);
              final b = placed.transformed3(v);
              worst = math.max(worst, (a - b).length);
            }
            expect(
              worst,
              lessThan(0.002),
              reason: '${d.name} $id ${pose.isEmpty ? 'rest' : 'posed'}',
            );
          }
          w.dispose();
        }
        c.dispose();
      }
    },
  );
}
