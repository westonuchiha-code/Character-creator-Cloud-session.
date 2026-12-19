import 'dart:math' as math;

// Hands a game can switch between (EXPORTS.md, Hands): a character's
// .glb carries every hand shape (open, fist, claw) on each side as a
// mesh of its own, skinned as the body's hand is; its own shapes show,
// the others are hidden twice over (KHR_node_visibility, and a second
// skin that shrinks them to the wrist, for viewers that ignore it). The
// body has lost exactly its own hands, the skins stay under 128 joints,
// and the Creator's stage switches the same shapes with no rebuild
// (FacetCharacter.setHandShape). Every base.
import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/body.dart' show buildHand;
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

/// The hands a character is built with, as the Creator builds them.
const _holds = [
  (HandShape.open, HandShape.open),
  (HandShape.open, HandShape.fist),
  (HandShape.open, HandShape.claw),
  (HandShape.fist, HandShape.fist),
];

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

void main() {
  for (final (base, d) in _bases()) {
    test('$base: every hand shape in the file, its own shown', () async {
      for (final (l, r) in _holds) {
        final model = FacetModel.holding(
          d.toSpec(),
          FacetLook.ps1,
          leftHand: l,
          rightHand: r,
        );
        expect((model.handL, model.handR), (l, r));
        final info = exportFacetGlbInfo(model);
        final json = info.json;
        final why = '$base ${l.name}/${r.name}';
        final hands = (json['extras']! as Map)['hands']! as Map;
        expect(hands['default'], {'L': l.name, 'R': r.name}, reason: why);
        expect(hands['shapes'], ['open', 'fist', 'claw']);
        final nodes = (json['nodes']! as List).cast<Map>();
        final skins = (json['skins']! as List).cast<Map>();
        expect(skins.length, 2);
        for (final s in skins) {
          expect((s['joints']! as List).length, lessThan(128));
          expect(
            (s['joints']! as List).length,
            (skins.first['joints']! as List).length,
          );
        }
        // What a viewer draws (no hidden node): exactly the model.
        var drawn = 0;
        final meshes = (json['meshes']! as List).cast<Map>();
        final accessors = (json['accessors']! as List).cast<Map>();
        for (final n in nodes) {
          if (n['mesh'] == null) continue;
          final shown =
              ((n['extensions'] as Map?)?['KHR_node_visibility']
                  as Map?)?['visible'] !=
              false;
          final prim = (meshes[n['mesh'] as int]['primitives']! as List)
              .cast<Map>()
              .first;
          final tris = (accessors[prim['indices'] as int]['count'] as int) ~/ 3;
          if (shown) drawn += tris;
        }
        expect(drawn, model.triangleCount + model.wristTriangles, reason: why);
        for (final side in const ['L', 'R']) {
          final mine = side == 'L' ? l : r;
          for (final shape in facetHandShapes) {
            final name = (hands[side]! as Map)[shape.name] as String;
            expect(name, 'mesh_hand_${side}_${shape.name}');
            final n = nodes.firstWhere((x) => x['name'] == name);
            final shown = shape == mine;
            expect(n['skin'], shown ? 0 : 1, reason: '$why $name');
            expect(
              ((n['extensions'] as Map?)?['KHR_node_visibility']
                  as Map?)?['visible'],
              shown ? isNull : isFalse,
            );
          }
        }
        // A game's reader: each hand's joints as it draws them.
        final loaded = await loadGltfModel(info.bytes, name: 'x');
        for (final side in const ['L', 'R']) {
          for (final shape in facetHandShapes) {
            final node = _find(
              loaded.node,
              'mesh_hand_${side}_${shape.name}',
            )!.children.firstWhere((c) => c.mesh != null);
            final skin = node.skin!;
            final per = skin.jointIndices.length ~/ node.mesh!.vertexCount;
            final used = <String>{};
            for (var v = 0; v < node.mesh!.vertexCount; v++) {
              for (var k = 0; k < per; k++) {
                if (skin.weights[v * per + k] <= 0) continue;
                used.add(skin.joints[skin.jointIndices[v * per + k]].name);
              }
            }
            final shown = shape == (side == 'L' ? l : r);
            // Shown: on the hand and fore arm. Hidden: on the nodes at
            // scale 0 (it shrinks to the wrist where visibility is not
            // read); given skin 0 it is on the hand and fore arm.
            expect(
              used,
              shown
                  ? {'hand$side', 'lowerArm$side'}
                  : {'hand${side}_hidden', 'lowerArm${side}_hidden'},
              reason: '$why $side ${shape.name}',
            );
            if (!shown) {
              for (final j in used) {
                expect(_find(loaded.node, j)!.scale.length, 0);
              }
            }
            // The mesh: the hand as the stage builds it.
            final b = FacetBuilder(Tex.page.toDouble());
            buildHand(b, model.spec, side == 'L' ? 1 : -1, shape: shape);
            expect(node.mesh!.triangleCount, b.build().mesh.triangleCount);
          }
        }
      }
    });

    test('$base: the stage switches hands with no rebuild', () async {
      final model = FacetModel.holding(
        d.toSpec(),
        FacetLook.ps1,
        rightHand: HandShape.fist,
      );
      final c = await instantiateFacet(model);
      try {
        // The shown hand is on the figure; the other shapes wait off it.
        Node? hand(String side, HandShape s) => c.root.children
            .where((n) => n.name == 'skin:hand${side}_${s.name}')
            .firstOrNull;
        int handsOn() =>
            c.root.children.where((n) => n.name.startsWith('skin:hand')).length;
        expect(c.handShape('R'), HandShape.fist);
        expect(c.handShape('L'), HandShape.open);
        expect(hand('R', HandShape.fist), isNotNull);
        expect(hand('R', HandShape.open), isNull);
        expect(handsOn(), 2);
        // The body no longer has hands of its own.
        final body = c.root.children.firstWhere((n) => n.name == 'skin:body');
        final handTris = [
          for (final side in const ['L', 'R'])
            hand(
              side,
              side == 'R' ? HandShape.fist : HandShape.open,
            )!.mesh!.triangleCount,
        ].reduce((a, b) => a + b);
        expect(
          body.mesh!.triangleCount + handTris,
          model.parts['body']!.mesh.triangleCount,
        );
        // Switched with the arm raised: the new hand is there at once,
        // where the arm has taken it.
        c.joints['upperArmR']!.rotation = Quaternion.axisAngle(
          Vector3(0, 0, 1),
          -1.2,
        );
        updateSkins(c.root);
        expect(c.setHandShape('R', HandShape.claw), isTrue);
        expect(c.handShape('R'), HandShape.claw);
        final claw = hand('R', HandShape.claw)!;
        expect(hand('R', HandShape.fist), isNull);
        expect(handsOn(), 2);
        final rest = claw.skin!.bindPositions, now = claw.mesh!.positions;
        var moved = 0.0;
        for (var i = 0; i < rest.length; i++) {
          moved = math.max(moved, (now[i] - rest[i]).abs());
        }
        expect(moved, greaterThan(0.05));
        expect(c.setHandShape('R', HandShape.claw), isTrue);
        expect(handsOn(), 2);
        expect(c.setHandShape('L', HandShape.fist), isTrue);
        expect(hand('L', HandShape.fist), isNotNull);
        expect(hand('L', HandShape.open), isNull);
        expect(c.setHandShape('L', HandShape.wave), isFalse);
      } finally {
        c.dispose();
      }
    });
  }
}
