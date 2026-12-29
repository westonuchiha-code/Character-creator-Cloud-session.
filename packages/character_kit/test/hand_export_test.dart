import 'dart:math' as math;

// Hands a game can switch between (EXPORTS.md, Hands): a character's
// .glb carries every hand shape (HandShape: the standard set, then the
// optional gesture hands, marked so) on each side as a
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

import 'hand_bases.dart';

/// The hands a character is built with, as the Creator builds them.
const _holds = [
  (HandShape.open, HandShape.open),
  (HandShape.open, HandShape.fist),
  (HandShape.open, HandShape.cup),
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
  for (final (base, d) in handBases()) {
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
        expect(hands['shapes'], [
          'open', 'fist', 'cup', 'relaxed', 'flat', 'grip', 'pinch', //
          'grab', 'clasped', 'chop',
        ]);
        expect(hands['optional'], [
          'point',
          'peace',
          'fingerGun',
          'thumbsUp',
          'middle',
          'trigger',
        ]);
        expect(hands['oldNames'], {'claw': 'cup'});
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
          // The cup by its old name: a hidden node of its own, the same
          // mesh, so what asks for the claw still finds it.
          expect((hands[side]! as Map)['claw'], 'mesh_hand_${side}_claw');
          Map called(String name) => nodes.firstWhere((x) => x['name'] == name);
          final old = called('mesh_hand_${side}_claw');
          expect(old['mesh'], called('mesh_hand_${side}_cup')['mesh']);
          expect(old['skin'], 1);
          expect((old['extras'] as Map)['oldNameOf'], 'cup');
          expect(
            ((old['extensions'] as Map)['KHR_node_visibility']
                as Map)['visible'],
            isFalse,
          );
          for (final shape in facetHandShapes) {
            final name = (hands[side]! as Map)[shape.name] as String;
            expect(name, 'mesh_hand_${side}_${shape.name}');
            final n = nodes.firstWhere((x) => x['name'] == name);
            final shown = shape == mine;
            // A gesture hand says it is optional; no other does.
            final said = meshes[n['mesh'] as int]['extras']! as Map;
            expect(said['handShape'], shape.name);
            expect(said['hand'], side);
            expect(said['optional'], shape.optional ? isTrue : isNull);
            if (!shown) {
              expect(
                (n['extras']! as Map)['optional'],
                shape.optional ? isTrue : isNull,
              );
            }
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

    test('$base: every shape plays from the file as on the stage', () async {
      final model = FacetModel.build(d.toSpec(), FacetLook.ps1);
      final c = await instantiateFacet(model);
      final loaded = await loadGltfModel(exportFacetGlb(model), name: 'x');
      try {
        // The arms raised and the wrists bent, on both.
        for (final (joint, axis, angle) in [
          ('upperArmL', Vector3(0, 0, 1), 1.1),
          ('upperArmR', Vector3(1, 0, 0), -1.3),
          ('lowerArmL', Vector3(1, 0, 0), -0.7),
          ('lowerArmR', Vector3(0, 1, 0), 0.6),
          ('handL', Vector3(0, 0, 1), 0.5),
          ('handR', Vector3(1, 0, 0), 0.6),
        ]) {
          c.joints[joint]!.rotation = Quaternion.axisAngle(axis, angle);
          _find(loaded.node, joint)!.rotation = Quaternion.axisAngle(
            axis,
            angle,
          );
        }
        Node inFile(String name) => _find(
          loaded.node,
          name,
        )!.children.firstWhere((n) => n.mesh != null);
        final skin0 = inFile('mesh_body').skin!;
        for (final side in const ['L', 'R']) {
          for (final shape in facetHandShapes) {
            // As a game shows it: visible, and on skin 0.
            _find(loaded.node, 'mesh_hand_${side}_${shape.name}')!.visible =
                true;
            final skin = inFile('mesh_hand_${side}_${shape.name}').skin!;
            skin.joints.setAll(0, skin0.joints);
            skin.inverseBind.setAll(0, skin0.inverseBind);
          }
        }
        updateSkins(loaded.node);
        for (final side in const ['L', 'R']) {
          for (final shape in facetHandShapes) {
            c.setHandShape(side, shape);
            updateSkins(c.root);
            final staged = c.root.children
                .firstWhere((n) => n.name == 'skin:hand${side}_${shape.name}')
                .mesh!;
            final played = inFile('mesh_hand_${side}_${shape.name}').mesh!;
            expect(played.triangleCount, staged.triangleCount);
            var off = 0.0, uvOff = 0.0;
            for (var t = 0; t < staged.indices.length; t++) {
              final i = staged.indices[t], j = played.indices[t];
              for (var a = 0; a < 3; a++) {
                off = math.max(
                  off,
                  (staged.positions[i * 3 + a] - played.positions[j * 3 + a])
                      .abs(),
                );
              }
              for (var a = 0; a < 2; a++) {
                uvOff = math.max(
                  uvOff,
                  (staged.uvs[i * 2 + a] - played.uvs[j * 2 + a]).abs(),
                );
              }
            }
            expect(off, lessThan(2e-4), reason: '$base $side ${shape.name}');
            expect(uvOff, lessThan(1e-3), reason: '$base $side ${shape.name}');
          }
        }
      } finally {
        c.dispose();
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
        expect(c.setHandShape('R', HandShape.cup), isTrue);
        expect(c.handShape('R'), HandShape.cup);
        final cup = hand('R', HandShape.cup)!;
        expect(hand('R', HandShape.fist), isNull);
        expect(handsOn(), 2);
        final rest = cup.skin!.bindPositions, now = cup.mesh!.positions;
        var moved = 0.0;
        for (var i = 0; i < rest.length; i++) {
          moved = math.max(moved, (now[i] - rest[i]).abs());
        }
        expect(moved, greaterThan(0.05));
        expect(c.setHandShape('R', HandShape.cup), isTrue);
        expect(handsOn(), 2);
        expect(c.setHandShape('L', HandShape.fist), isTrue);
        expect(hand('L', HandShape.fist), isNotNull);
        expect(hand('L', HandShape.open), isNull);
        // Every shape of the set, one after another, one hand a side.
        for (final s in facetHandShapes) {
          expect(c.setHandShape('L', s), isTrue, reason: s.name);
          expect(hand('L', s), isNotNull, reason: s.name);
          expect(handsOn(), 2);
        }
      } finally {
        c.dispose();
      }
    });
  }
}
