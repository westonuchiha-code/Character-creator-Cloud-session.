// Moving parts of what is worn in the .glb (EXPORTS.md, Moving parts): a
// propeller spins, a halo bobs, antennae and dangling earrings spring,
// loose locs hang. A game reading the file finds each as a joint of its
// own on its pivot holding its mesh, and extras saying
// what it does; spin and bob are keyed in every clip, and played back
// they put every corner where the Creator's stage draws it at that time
// (FacetCharacter.animate); springs and hangs are one-joint swaying
// chains that rest where the stage builds them. Every base. Equipment
// .glbs carry the same parts as nodes under their pieces, with one
// looping turn (or bob) each.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every body at small, its own and big size, and one with every slider
/// at either end (the bases the Creator's fit checks use).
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

/// What is worn, and the kinds of moving parts it has.
final _wearing =
    <(String, CharacterDesign Function(CharacterDesign), MoverKind)>[
      (
        'propeller',
        (d) => d.copyWith(accessories: {PartSlot.head: 'hat_propeller_beanie'}),
        MoverKind.spin,
      ),
      (
        'halo',
        (d) => d.copyWith(accessories: {PartSlot.head: 'hat_halo'}),
        MoverKind.bob,
      ),
      (
        'antennae',
        (d) => d.copyWith(accessories: {PartSlot.head: 'hat_antennae'}),
        MoverKind.spring,
      ),
      (
        'earrings',
        (d) => d.copyWith(
          accessories: {
            PartSlot.ears: earringParts.firstWhere((p) => p.movers != null).id,
          },
        ),
        MoverKind.spring,
      ),
      ('locs', (d) => d.copyWith(hair: 'locsLong'), MoverKind.hang),
    ];

/// A clip holding the head turned [turn] radians (about +Y) for
/// [seconds], looping or not.
FacetClip _clip(
  FacetModel model,
  String name,
  double seconds, {
  required bool loop,
  double turn = 0,
}) {
  final q = Quaternion.axisAngle(Vector3(0, 1, 0), turn);
  final hips = model.bindJoints['hips']!;
  return FacetClip(
    name: name,
    times: Float32List.fromList([0, seconds]),
    rotations: {
      for (final j in facetJoints)
        j: Float32List.fromList(
          j == 'head'
              ? [q.x, q.y, q.z, q.w, q.x, q.y, q.z, q.w]
              : [0, 0, 0, 1, 0, 0, 0, 1],
        ),
    },
    hips: Float32List.fromList([
      hips.x,
      hips.y,
      hips.z,
      hips.x,
      hips.y,
      hips.z,
    ]),
    extras: {'loop': loop},
  );
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

Map<Node, Matrix4> _worlds(Node root) {
  final w = <Node, Matrix4>{};
  root.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
  return w;
}

/// The corners of the file's moving part [name] as a game draws them:
/// its node's mesh (not skinned) in the scene.
List<Vector3> _fileCorners(Node root, String name) {
  // (engine3d hangs a node's mesh on a child of its own.)
  final node = _find(root, name)!.children.firstWhere((c) => c.mesh != null);
  expect(node.skin, isNull);
  final w = _worlds(root)[node]!;
  final p = node.mesh!.positions;
  return [
    for (var i = 0; i < p.length; i += 3)
      w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])),
  ];
}

/// The corners of the stage's mover node `move:<name>` in the scene.
List<Vector3> _stageCorners(FacetCharacter c, String name) {
  final node = _find(c.root, 'move:$name')!;
  final w = _worlds(c.root)[node]!;
  final p = node.mesh!.positions;
  return [
    for (var i = 0; i < p.length; i += 3)
      w.transformed3(Vector3(p[i], p[i + 1], p[i + 2])),
  ];
}

double _worst(List<Vector3> a, List<Vector3> b) {
  expect(a.length, b.length);
  var worst = 0.0;
  for (var i = 0; i < a.length; i++) {
    worst = math.max(worst, (a[i] - b[i]).length);
  }
  return worst;
}

void main() {
  for (final (base, d) in _bases()) {
    for (final (what, wear, kind) in _wearing) {
      test(
        '$base, $what: each moving part its own joint, as on the stage',
        () async {
          final model = FacetModel.build(wear(d).toSpec());
          final movers = [
            for (final (m, _) in model.movers)
              if (m.kind == kind) m,
          ];
          expect(movers, isNotEmpty, reason: what);
          final names = facetMoverNodes(model);
          final once = _clip(model, 'once', 0.9, loop: false, turn: 0.5);
          final loop = _clip(model, 'loop', 1.3, loop: true);
          final info = exportFacetGlbInfo(model, clips: [once, loop]);
          final json = info.json;
          final extras = json['extras']! as Map;
          final nodes = (json['nodes']! as List).cast<Map>();
          int nodeOf(String n) => nodes.indexWhere((x) => x['name'] == n);
          final skinJoints =
              ((json['skins']! as List).first as Map)['joints'] as List;
          final at = model.bindJoints;
          // Nothing frozen into the hair or the gear any more.
          expect(nodes.any((n) => n['name'] == 'mesh_movers'), isFalse);
          expect(nodes.any((n) => n['name'] == 'mesh_gearMovers'), isFalse);
          expect((extras['movers']! as Map)['joints'], names);
          for (final (i, (m, fm)) in model.movers.indexed) {
            final name = names[i];
            final j = nodeOf(name);
            expect(j, isNonNegative, reason: name);
            // (A node of its own, not a skin joint: the skin stays small.)
            expect(skinJoints, isNot(contains(j)));
            expect(nodes[j]['mesh'], isNotNull);
            final node = nodes[j];
            // On its pivot, under the joint it rides on.
            final parent = nodes[nodeOf(facetJoints[m.joint])];
            expect(parent['children'] as List, contains(j));
            final t = (node['translation']! as List).cast<num>();
            final want = m.pivot - at[facetJoints[m.joint]]!;
            expect(t[0], closeTo(want.x, 1e-5));
            expect(t[1], closeTo(want.y, 1e-5));
            expect(t[2], closeTo(want.z, 1e-5));
            final e = node['extras']! as Map;
            expect(e['mover'], m.kind.name);
            expect(e['joint'], facetJoints[m.joint]);
            expect(e['rate'], m.rate);
            expect(e['phase'], m.phase);
            expect((e['length'] as num).toDouble(), closeTo(m.length, 1e-4));
            final axis = (e['axis']! as List).cast<num>();
            expect(axis[0], closeTo(m.axis.x, 1e-4));
            expect(axis[1], closeTo(m.axis.y, 1e-4));
            expect(axis[2], closeTo(m.axis.z, 1e-4));
            final keyed = m.kind == MoverKind.spin || m.kind == MoverKind.bob;
            final chains = ((extras['swayChains'] as List?) ?? const [])
                .cast<Map>()
                .where((c) => c['name'] == name);
            // Springs and hangs: a one-joint chain with the stage's spring.
            expect(chains.length, keyed ? 0 : 1, reason: name);
            if (!keyed) {
              final c = chains.single;
              expect(c['joints'], [name]);
              expect(c['parent'], facetJoints[m.joint]);
              expect(c['part'], 'mover');
              final spring = c['spring']! as Map;
              expect(spring['frequency'], m.rate);
              expect(spring['dampingRatio'], moverDampingRatio);
              expect(
                spring['bodyUpright'],
                m.kind == MoverKind.hang ? hangBodyShare : 0,
              );
            }
            // Its mesh, at rest, where the model builds it.
            expect(fm.mesh.triangleCount, greaterThan(0));
          }
          // Played back by a game (engine3d reads the file), against the
          // stage at the same moment.
          final loaded = await loadGltfModel(info.bytes, name: 'x');
          final c = await instantiateFacet(model);
          try {
            // At rest every moving part is where the model built it.
            for (final (i, (_, fm)) in model.movers.indexed) {
              final file = _fileCorners(loaded.node, names[i]);
              final p = fm.mesh.positions;
              final built = [
                for (var k = 0; k < p.length; k += 3)
                  Vector3(p[k], p[k + 1], p[k + 2]),
              ];
              expect(_worst(file, built), lessThan(1e-5), reason: names[i]);
            }
            if (kind != MoverKind.spin && kind != MoverKind.bob) {
              // (Clips leave springs and hangs at rest: no keys on them.)
              for (final a in (json['animations']! as List).cast<Map>()) {
                for (final ch in (a['channels']! as List).cast<Map>()) {
                  final n = nodes[(ch['target']! as Map)['node'] as int];
                  expect(names, isNot(contains(n['name'])));
                }
              }
              return;
            }
            final once = loaded.animations['once']!..loop = false;
            for (final t in [0.0, 0.13, 0.37, 0.61, 0.88]) {
              once.apply(t);
              c.restPose();
              c.joints['head']!.rotation = Quaternion.axisAngle(
                Vector3(0, 1, 0),
                0.5,
              );
              c.animate(t);
              for (final (i, (m, _)) in model.movers.indexed) {
                final off = _worst(
                  _fileCorners(loaded.node, names[i]),
                  _stageCorners(c, m.name),
                );
                expect(off, lessThan(0.001), reason: '${names[i]} at $t s');
              }
            }
            // A looping clip: a whole number of turns or bobs, at about its
            // own rate, so its end meets its start.
            final looped = loaded.animations['loop']!;
            for (final (i, (m, _)) in model.movers.indexed) {
              final rate = moverClipRate(m, 1.3, loop: true);
              expect((rate * 1.3 - (rate * 1.3).round()).abs(), lessThan(1e-9));
              expect(
                (rate - m.rate).abs(),
                lessThanOrEqualTo(0.5 / 1.3 + 1e-9),
              );
              looped.apply(0);
              final start = _fileCorners(loaded.node, names[i]);
              looped.apply(1.3 - 1e-6);
              final end = _fileCorners(loaded.node, names[i]);
              expect(_worst(start, end), lessThan(0.0005), reason: names[i]);
            }
          } finally {
            c.dispose();
          }
        },
      );
    }
  }

  test('equipment: moving parts under their pieces, each one loop', () {
    for (final (what, wear, kind) in _wearing) {
      if (what == 'locs') continue;
      final model = FacetModel.build(wear(junoDesign).toSpec());
      final slot = what == 'earrings' ? PartSlot.ears : PartSlot.head;
      final info = exportEquipmentGlbInfo(model, slot)!;
      final json = info.json;
      final extras = json['extras']! as Map;
      expect(extras.containsKey('moversAtRest'), isFalse);
      final nodes = (json['nodes']! as List).cast<Map>();
      final names = facetMoverNodes(model);
      final points = {for (final p in facetAttachPoints(model.spec)) p.name: p};
      final anims = ((json['animations'] as List?) ?? const []).cast<Map>();
      for (final (i, (m, fm)) in model.movers.indexed) {
        final j = nodes.indexWhere((n) => n['name'] == names[i]);
        expect(j, isNonNegative, reason: names[i]);
        final piece = nodes.firstWhere(
          (n) => (n['children'] as List?)?.contains(j) ?? false,
        );
        final attach = (piece['extras']! as Map)['attach'] as String;
        expect(piece['name'], 'piece_$attach');
        final p = points[attach]!;
        final origin = model.bindJoints[p.joint]! + p.offset;
        final t = (nodes[j]['translation']! as List).cast<num>();
        final want = m.pivot - origin;
        expect(t[0], closeTo(want.x, 1e-5));
        expect(t[1], closeTo(want.y, 1e-5));
        expect(t[2], closeTo(want.z, 1e-5));
        expect((nodes[j]['extras']! as Map)['mover'], m.kind.name);
        // Its mesh, in its own frame, sits where the model builds it.
        final mesh = (json['meshes']! as List)[nodes[j]['mesh'] as int] as Map;
        final prim = (mesh['primitives']! as List).first as Map;
        final pos =
            (json['accessors']!
                    as List)[(prim['attributes']! as Map)['POSITION'] as int]
                as Map;
        expect(pos['count'], fm.mesh.vertexCount);
        final lo = (pos['min']! as List).cast<num>();
        var low = double.infinity;
        for (var k = 1; k < fm.mesh.positions.length; k += 3) {
          low = math.min(low, fm.mesh.positions[k] - m.pivot.y);
        }
        expect(lo[1], closeTo(low, 1e-5));
        final loops = anims.where((a) => a['name'] == names[i]).toList();
        if (kind == MoverKind.spin || kind == MoverKind.bob) {
          expect(loops.length, 1, reason: names[i]);
          expect((loops.single['extras']! as Map)['loop'], isTrue);
        } else {
          expect(loops, isEmpty);
          final chains = (extras['swayChains']! as List).cast<Map>();
          expect(chains.where((c) => c['name'] == names[i]).length, 1);
        }
      }
      expect(jsonEncode(extras['movers']), contains('looping animation'));
    }
  });

  test('equipment: a propeller\'s loop is one turn at its own rate', () async {
    final model = FacetModel.build(_wearing.first.$2(junoDesign).toSpec());
    final info = exportEquipmentGlbInfo(model, PartSlot.head)!;
    final loaded = await loadGltfModel(info.bytes, name: 'x');
    final (m, _) = model.movers.single;
    final clip = loaded.animations['mover_propeller']!;
    expect(clip.duration, closeTo(1 / m.rate, 1e-6));
    final node = _find(loaded.node, 'mover_propeller')!;
    for (final t in [0.0, 0.1, 0.25, 0.4]) {
      clip.apply(t);
      final q = moverSpinAt(m, t, m.rate);
      final r = node.rotation;
      final dot = (q.x * r.x + q.y * r.y + q.z * r.z + q.w * r.w).abs();
      expect(dot, closeTo(1, 1e-4), reason: '$t');
    }
  });
}
