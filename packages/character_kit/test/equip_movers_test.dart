// Moving parts and see-through things in the equip set and in equipment
// .glbs (EXPORTS.md, Equip set; Moving parts; See-through parts). A
// propeller cap's propeller and dangling earrings are nodes of their own
// at their pivots (as in the character's own .glb), not frozen into the
// piece: each spinning part has a looping animation, swinging ones are
// swaying chains, and the piece keeps none of their triangles twice.
// What is see-through has the creator's look in extras.clear and the
// picture the creator shows through it. Every base.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bare_body_test.dart' show bareBases;

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// Each node's place in the bind pose (its parents' added), by name.
Map<String, Vector3> _places(Map<String, Object?> json) {
  final nodes = (json['nodes']! as List).cast<Map>();
  final out = <String, Vector3>{};
  void walk(int i, Vector3 at) {
    final n = nodes[i];
    final t = (n['translation'] as List?)?.cast<num>() ?? const [0, 0, 0];
    final here =
        at + Vector3(t[0].toDouble(), t[1].toDouble(), t[2].toDouble());
    out[n['name']! as String] = here;
    for (final c in (n['children'] as List?)?.cast<int>() ?? const <int>[]) {
      walk(c, here);
    }
  }

  walk(0, Vector3.zero());
  return out;
}

/// The triangles of mesh [i].
int _tris(Map<String, Object?> json, int i) {
  final mesh = (json['meshes']! as List)[i] as Map;
  final accessors = (json['accessors']! as List).cast<Map>();
  return [
    for (final p in (mesh['primitives']! as List).cast<Map>())
      (accessors[p['indices'] as int]['count'] as int) ~/ 3,
  ].fold(0, (a, b) => a + b);
}

CharacterDesign _wearing(CharacterDesign d) => d.copyWith(
  accessories: {
    ...d.accessories,
    PartSlot.head: 'hat_propeller_beanie',
    PartSlot.ears: 'ear_big_hoop',
    PartSlot.face: 'face_round_wood',
    PartSlot.wrists: 'wrist_beads',
  },
  clear: {
    'ears': 'plastic.green',
    'face': 'glass.ruby',
    'wrists': 'glass.clear',
  },
);

void main() {
  for (final (base, d) in bareBases()) {
    test('$base: moving parts and see-through things in the equip set and '
        'equipment', () async {
      final player = _wearing(d);
      final model = FacetModel.build(player.toSpec());
      final set = exportEquipSet(player);
      final files = set.files;
      final body = _json(files[(set.index['body']! as Map)['file']]!);
      final bodyAt = _places(body);
      final items = (set.index['items']! as List).cast<Map>();
      Map<String, Object?> item(String slot) =>
          _json(files[items.firstWhere((i) => i['slot'] == slot)['file']]!);

      // ---- moving parts: the propeller, the earrings.
      for (final slot in [PartSlot.head, PartSlot.ears]) {
        final why = '$base ${slot.name}';
        final json = item(slot.name);
        final piece = equipPiece(player, slot.name)!;
        final own = [
          for (final (i, (m, fm)) in model.movers.indexed)
            if (model.moverSlots[i] == slot.name) (m, fm),
        ];
        expect(own, isNotEmpty, reason: why);
        expect(piece.movers.length, own.length, reason: why);
        final nodes = (json['nodes']! as List).cast<Map>();
        final movers = [
          for (final n in nodes)
            if ((n['extras'] as Map?)?['mover'] != null) n,
        ];
        expect(movers.length, own.length, reason: why);
        final places = _places(json);
        final extras = json['extras']! as Map;
        final keyedNames = <String>[];
        var moverTris = 0;
        for (final (k, n) in movers.indexed) {
          final (m, fm) = own[k];
          final x = n['extras'] as Map;
          expect(x['mover'], m.kind.name, reason: why);
          expect(n['mesh'], isNotNull, reason: why);
          expect(n['skin'], isNull, reason: why);
          // At its pivot, on the body as the piece goes on it.
          final parent = nodes.firstWhere(
            (p) => ((p['children'] as List?) ?? const []).contains(
              nodes.indexOf(n),
            ),
          );
          final attach = (parent['extras'] as Map)['attach'] as String;
          final at =
              bodyAt[attach]! + places[n['name']]! - places[parent['name']]!;
          expect(at.distanceTo(m.pivot), lessThan(1e-4), reason: why);
          // Its triangles, as the stage builds the part.
          final t = _tris(json, n['mesh'] as int);
          expect(t, fm.mesh.triangleCount, reason: why);
          moverTris += t;
          // In its slot's see-through tint if it has one (the earrings).
          final mesh = (json['meshes']! as List)[n['mesh'] as int] as Map;
          final mat =
              (json['materials']! as List)[((mesh['primitives']! as List).first
                          as Map)['material']
                      as int]
                  as Map;
          expect(
            mat['alphaMode'] == 'BLEND',
            player.clear[slot.name] != null,
            reason: why,
          );
          if (m.kind == MoverKind.spin || m.kind == MoverKind.bob) {
            keyedNames.add(n['name'] as String);
          }
        }
        // Not frozen into the piece too.
        var pieceTris = 0;
        for (final n in nodes) {
          if (n['mesh'] == null || movers.contains(n)) continue;
          pieceTris += _tris(json, n['mesh'] as int);
        }
        expect(
          pieceTris + moverTris,
          piece.mesh.mesh.triangleCount,
          reason: why,
        );
        expect(extras['triangles'], piece.mesh.mesh.triangleCount);
        // What each does, and a loop for each that spins or bobs.
        expect((extras['movers'] as Map)['joints'], [
          for (final n in movers) n['name'],
        ], reason: why);
        final anims = [
          for (final a in (json['animations'] as List? ?? const []).cast<Map>())
            a['name'],
        ];
        expect(anims, keyedNames, reason: why);
        if (movers.length > keyedNames.length) {
          expect(extras['swayChains'], isNotEmpty, reason: why);
        }
        // engine3d reads it, with the loop.
        final loaded = await loadGltfModel(
          files[items.firstWhere((i) => i['slot'] == slot.name)['file']]!,
          name: 'x',
        );
        expect(loaded.animations.keys.toList(), keyedNames, reason: why);
      }

      // ---- see-through: the creator's look, over its picture or plain.
      Map clearOf(Map<String, Object?> json) => (json['materials']! as List)
          .cast<Map>()
          .firstWhere((m) => m['alphaMode'] == 'BLEND');
      for (final (slot, tint, textured) in [
        ('ears', 'plastic.green', true),
        ('face', 'glass.ruby', false),
        ('wrists', 'glass.clear', true),
      ]) {
        final why = '$base $slot';
        final t = clearTint(tint)!;
        final look = facetClearLook(slot, t);
        for (final (what, json) in [
          ('equip set', item(slot)),
          (
            'equipment',
            exportFacetWithEquipment(model).items
                .firstWhere((i) => i.slot.name == slot)
                .info
                .json,
          ),
        ]) {
          final mat = clearOf(json);
          // (Drawn with it: some triangles are in it.)
          final index = (json['materials']! as List).indexOf(mat);
          expect(
            [
              for (final m in (json['meshes']! as List).cast<Map>())
                for (final p in (m['primitives']! as List).cast<Map>())
                  p['material'],
            ],
            contains(index),
            reason: '$why $what: its see-through triangles use it',
          );
          final c = (mat['extras'] as Map?)?['clear'] as Map?;
          expect(c, isNotNull, reason: '$why $what');
          expect(c!['tintId'], tint, reason: '$why $what');
          expect(c['kind'], t.kind.name, reason: '$why $what');
          expect(
            [c['tint'], c['cover'], c['edge'], c['shine']],
            [look.tint, look.cover, look.edge, look.shine],
            reason: '$why $what',
          );
          final tex = (mat['pbrMetallicRoughness'] as Map)['baseColorTexture'];
          expect(tex != null, textured, reason: '$why $what');
          expect(c['page'] != null, textured, reason: '$why $what');
        }
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
