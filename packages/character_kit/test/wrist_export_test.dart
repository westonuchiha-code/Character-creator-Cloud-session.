// The balls at the wrists in the .glb (EXPORTS.md, Wrist balls): the
// stage fills the bend between the fore arm and the hand with a small
// ball on the fore arm, so a bent wrist shows no hard kink. The file
// carries the same ball on each side, `mesh_wrist_<L|R>`, skinned to the
// fore arm alone, in the look of the part it wears: where a game bends
// the wrist, it is where the stage draws it. Every base, bare-armed and
// in sleeves.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

List<(String, CharacterDesign)> _bases() => [
  for (final d in facetBaseDesigns)
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      (size.isEmpty ? d.body : '${d.body}, $size', d.copyWith(proportions: p)),
  (
    'extreme, tall',
    keiDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.max,
        head: Proportions.min,
        legs: Proportions.max,
        shoulders: Proportions.max,
        build: Proportions.min,
      ),
    ),
  ),
  (
    'extreme, short',
    boDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.min,
        head: Proportions.max,
        legs: Proportions.min,
        shoulders: Proportions.min,
        build: Proportions.max,
      ),
    ),
  ),
];

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

/// [accessor]'s numbers ([json] and [bin]: the file's chunks).
Float32List _floats(Map json, Uint8List bin, int accessor) {
  final a = (json['accessors'] as List)[accessor] as Map;
  final v = (json['bufferViews'] as List)[a['bufferView'] as int] as Map;
  final per = switch (a['type']) {
    'VEC2' => 2,
    'VEC3' => 3,
    'VEC4' => 4,
    _ => 1,
  };
  final off = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
  return Float32List.fromList(
    bin.buffer.asFloat32List(
      bin.offsetInBytes + off,
      (a['count'] as int) * per,
    ),
  );
}

Map<Node, Matrix4> _worlds(Node root) {
  final w = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
  return w;
}

Uint8List _bin(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  final jsonLen = d.getUint32(12, Endian.little);
  final at = 20 + jsonLen;
  final binLen = d.getUint32(at, Endian.little);
  return Uint8List.fromList(glb.sublist(at + 8, at + 8 + binLen));
}

void main() {
  for (final (base, d) in _bases()) {
    // Bare arms (the base's own), and every outfit's sleeves.
    for (final (what, design) in [
      ('own', d),
      for (final o in [
        wardrobeOutfits.first,
        ...wardrobeOutfits.where((o) => o.outer != null).take(2),
      ])
        (o.id, o.on(d)),
    ]) {
      test('$base, $what: the wrist balls in the file', () async {
        final model = FacetModel.build(design.toSpec());
        final why = '$base, $what';
        final balls = model.wristBalls;
        expect(balls.map((w) => w.side), ['L', 'R'], reason: why);
        final info = exportFacetGlbInfo(model, faces: false);
        final json = info.json;
        final bin = _bin(info.bytes);
        final nodes = (json['nodes']! as List).cast<Map>();
        final meshes = (json['meshes']! as List).cast<Map>();
        final materials = (json['materials']! as List).cast<Map>();
        final at = model.bindJoints;
        for (final w in balls) {
          final s = w.side;
          final node = nodes.firstWhere(
            (n) => n['name'] == 'mesh_wrist_$s',
            orElse: () => fail('$why: no mesh_wrist_$s'),
          );
          // Drawn, on the character's own skin.
          expect(node['skin'], 0, reason: why);
          expect(node['extensions'], isNull, reason: why);
          final mesh = meshes[node['mesh'] as int];
          expect(mesh['extras'], {
            'part': 'wrist',
            'wrist': s,
            'wears': w.part,
          });
          final prim = (mesh['primitives'] as List).first as Map;
          final attrs = prim['attributes'] as Map;
          // In the look of the part it wears.
          expect(
            materials[prim['material'] as int]['name'],
            facetMaterialOf[w.part],
            reason: why,
          );
          // Where the stage hangs it: about the wrist, corner for corner.
          final pos = _floats(json, bin, attrs['POSITION'] as int);
          final own = w.mesh.positions;
          expect(pos.length, own.length, reason: why);
          final c = at['hand$s']!;
          for (var i = 0; i < pos.length; i += 3) {
            expect(pos[i], closeTo(own[i] + c.x, 1e-6), reason: why);
            expect(pos[i + 1], closeTo(own[i + 1] + c.y, 1e-6), reason: why);
            expect(pos[i + 2], closeTo(own[i + 2] + c.z, 1e-6), reason: why);
          }
          // On the fore arm alone, as the stage's node is.
          final wts = _floats(json, bin, attrs['WEIGHTS_0'] as int);
          final ja =
              ((json['accessors'] as List)[attrs['JOINTS_0'] as int] as Map);
          final jv =
              (json['bufferViews'] as List)[ja['bufferView'] as int] as Map;
          final jo = jv['byteOffset'] as int? ?? 0;
          final arm = facetJoints.indexOf('lowerArm$s');
          for (var v = 0; v < pos.length ~/ 3; v++) {
            expect(bin[jo + v * 4], arm, reason: why);
            expect(wts[v * 4], closeTo(1, 1e-6), reason: why);
          }
        }

        // A game's reader, wrist bent hard: the ball is where the stage
        // draws it.
        final loaded = await loadGltfModel(info.bytes, name: 'x');
        final stage = await instantiateFacet(model);
        try {
          final pose = {
            'upperArmL': Quaternion.axisAngle(Vector3(0, 0, 1), 1.1),
            'lowerArmL': Quaternion.axisAngle(Vector3(1, 0, 0), -1.3),
            'handL': Quaternion.axisAngle(Vector3(0, 0, 1), 1.2),
            'upperArmR': Quaternion.axisAngle(Vector3(0, 0, 1), -0.7),
            'lowerArmR': Quaternion.axisAngle(Vector3(0, 1, 0), 1.0),
            'handR': Quaternion.axisAngle(Vector3(1, 0, 0), -1.1),
          };
          for (final e in pose.entries) {
            stage.joints[e.key]!.rotation = e.value;
            _find(loaded.node, e.key)!.rotation = e.value;
          }
          updateSkins(stage.root);
          updateSkins(loaded.node);
          final sw = _worlds(stage.root), lw = _worlds(loaded.node);
          for (final w in balls) {
            final s = w.side;
            final onStage = _find(stage.root, 'wrist$s')!;
            final sm = sw[onStage]!;
            final file = _find(
              loaded.node,
              'mesh_wrist_$s',
            )!.children.firstWhere((c) => c.mesh != null);
            final fp = file.mesh!.positions;
            final fm = lw[file]!;
            final sp = onStage.mesh!.positions;
            for (var i = 0; i < sp.length; i += 3) {
              final a = sm.transformed3(Vector3(sp[i], sp[i + 1], sp[i + 2]));
              final b = fm.transformed3(Vector3(fp[i], fp[i + 1], fp[i + 2]));
              expect(
                a.distanceTo(b),
                lessThan(1e-3),
                reason: '$why $s corner ${i ~/ 3}',
              );
            }
          }
        } finally {
          stage.dispose();
        }
      });
    }
  }
}
