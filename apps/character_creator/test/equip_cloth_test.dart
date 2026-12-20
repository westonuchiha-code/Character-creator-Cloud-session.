// An equip set's hanging cloth (EXPORTS.md, Equip set): a long coat's,
// a skirt's and tassets' pieces carry their own cloth bones and, per clip
// of the body, a cloth-only clip of the same name. Read back from the
// exported files as a game puts them together (the piece's mesh on the
// body's skeleton by bone name, its cloth bones added under the body's
// hips, the body's clip and the piece's clip of that name played
// together), the piece's cloth is where the creator's stage has it on
// the character wearing it, in the pose the body's clip plays: every
// cloth bone, and every corner of the piece skinned on them. (The
// stage is put in the body file's pose, joint by joint: the bare body's
// clips are made for the bare body, a centimetre or two off the dressed
// character's own in places, and kneeling cloth answers that.)
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/game_pack/equip_set.dart';
import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/gear_moves.dart' show gearMove;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

/// Metres (at Juno's size) a cloth bone or a corner may be off the
/// stage's (the file's keys are single precision and thinned).
const _off = 0.004;

/// Frames sampled through each move.
const _frames = 5;

const _moves = ['kick', 'battleIdle', 'seizaBow', 'dogeza', 'kneel', 'run'];

final _wear = <String, (String, CharacterDesign Function(CharacterDesign))>{
  'long coat': (
    pieceOuter,
    (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  ),
  'open long coat': (
    pieceOuter,
    (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
  ),
  'long skirt': (pieceBottoms, (d) => d.copyWith(bottom: 'skirt_long_flowy')),
  'tassets': (pieceBottoms, (d) => d.copyWith(bottom: 'armour_tassets')),
};

Map<String, Node> _named(Node root) {
  final out = <String, Node>{};
  root.visit(Matrix4.identity(), (n, _) {
    if (n.name.isNotEmpty) out.putIfAbsent(n.name, () => n);
  });
  return out;
}

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  root.visit(Matrix4.identity(), (n, w) {
    if (n.name.isNotEmpty) out.putIfAbsent(n.name, () => w.clone());
  });
  return out;
}

/// The JSON and binary chunk of [glb].
(Map<String, Object?>, ByteData) _chunks(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final jl = bd.getUint32(12, Endian.little);
  final json =
      jsonDecode(utf8.decode(glb.sublist(20, 20 + jl))) as Map<String, Object?>;
  final bo = 20 + jl;
  final bl = bd.getUint32(bo, Endian.little);
  return (json, ByteData.sublistView(glb, bo + 8, bo + 8 + bl));
}

/// Accessor [i] of [json] as numbers (floats, or unsigned bytes/shorts).
List<double> _read(Map<String, Object?> json, ByteData bin, int i) {
  final a = (json['accessors']! as List)[i] as Map;
  final v = (json['bufferViews']! as List)[a['bufferView']! as int] as Map;
  final w = switch (a['type']) {
    'SCALAR' => 1,
    'VEC2' => 2,
    'VEC3' => 3,
    'VEC4' => 4,
    _ => 16,
  };
  final ct = a['componentType']! as int;
  final size = switch (ct) {
    5126 => 4,
    5125 => 4,
    5123 => 2,
    _ => 1,
  };
  final stride = (v['byteStride'] as int?) ?? w * size;
  final base =
      ((v['byteOffset'] as int?) ?? 0) + ((a['byteOffset'] as int?) ?? 0);
  final n = a['count']! as int;
  return [
    for (var k = 0; k < n; k++)
      for (var c = 0; c < w; c++)
        switch (ct) {
          5126 => bin.getFloat32(base + k * stride + c * 4, Endian.little),
          5125 => bin.getUint32(base + k * stride + c * 4, Endian.little) * 1.0,
          5123 => bin.getUint16(base + k * stride + c * 2, Endian.little) * 1.0,
          _ => bin.getUint8(base + k * stride + c) * 1.0,
        },
  ];
}

/// The piece's skinned corners: places (bind), joint names and weights.
({List<Vector3> at, List<List<(String, double)>> skin}) _corners(
  Uint8List glb,
) {
  final (json, bin) = _chunks(glb);
  final nodes = json['nodes']! as List;
  final skin = (json['skins']! as List).first as Map;
  final names = [
    for (final j in skin['joints']! as List) (nodes[j as int] as Map)['name'],
  ];
  final at = <Vector3>[];
  final out = <List<(String, double)>>[];
  final mesh = (json['meshes']! as List).first as Map;
  for (final p in mesh['primitives']! as List) {
    final a = (p as Map)['attributes']! as Map;
    final pos = _read(json, bin, a['POSITION']! as int);
    final jo = _read(json, bin, a['JOINTS_0']! as int);
    final we = _read(json, bin, a['WEIGHTS_0']! as int);
    for (var i = 0; i < pos.length ~/ 3; i++) {
      at.add(Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]));
      out.add([
        for (var k = 0; k < 4; k++)
          if (we[i * 4 + k] > 0)
            (names[jo[i * 4 + k].round()]! as String, we[i * 4 + k]),
      ]);
    }
  }
  return (at: at, skin: out);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the cloth solved ahead (the app\'s way) gives the same files',
    () async {
      final base = facetBaseDesigns.first;
      final job = (
        base.copyWith(outer: 'coat_long', outerOpen: false).toJson(),
        [base.copyWith(bottom: 'skirt_long_flowy', outer: null).toJson()],
        null,
        FacetLook.ps1.index,
        null,
      );
      final plain = equipSetJob(job);
      final solved = await equipSetSolvedJob(job);
      expect(solved.keys.toSet(), plain.keys.toSet());
      for (final e in plain.entries) {
        expect(solved[e.key], e.value, reason: e.key);
      }
    },
    timeout: const Timeout(Duration(minutes: 15)),
  );

  for (final base in facetBaseDesigns) {
    for (final MapEntry(key: wear, value: (slot, dress)) in _wear.entries) {
      test('${base.name}, $wear: the piece\'s cloth from the files is the '
          'stage\'s', () async {
        final player = dress(base);
        final loadout = designLoadout(player);
        final set = exportEquipSet(
          player,
          clips: (body) => [
            for (final c in glbClips(body, all: true, loadout: loadout))
              if (_moves.contains(c.name)) c,
          ],
        );
        final list = jsonDecode(utf8.decode(set.files[equipSetFile]!)) as Map;
        final item = (list['items']! as List).cast<Map>().firstWhere(
          (i) => i['slot'] == slot,
        );
        final pieceFile =
            ((item['hemEnds'] as Map?)?['over'] as Map?)?['file'] ??
            item['file'];
        final pieceGlb = set.files[pieceFile]!;
        final body = await loadGltfModel(
          set.files[(list['body']! as Map)['file']]!,
          name: 'body',
        );
        final piece = await loadGltfModel(pieceGlb, name: 'piece');
        final pieceJson = glbJson(pieceGlb)!;
        final bones =
            ((pieceJson['extras']! as Map)['clothBones'] as List?) ?? const [];
        expect(bones, isNotEmpty, reason: 'no cloth bones in $pieceFile');
        final (:at, :skin) = _corners(pieceGlb);

        // The creator's stage: the character wearing it.
        final model = FacetModel.build(player.toSpec(), FacetLook.ps1);
        final rig = ClothRig.of(model);
        final size = model.spec.hipsY / FacetCharacter.liftRef;
        final c = await instantiateFacet(model);
        final stage = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final extraOf = {
          for (final (i, n) in rig.extraNames.indexed)
            if (n.startsWith('cloth_')) equipClothBone(slot, n): i else n: i,
        };
        // (Every node of the two files at rest, to start each frame from.)
        final rest = <Node, (Vector3, Quaternion, Vector3)>{};
        for (final root in [body.node, piece.node]) {
          root.visit(Matrix4.identity(), (n, _) {
            rest[n] = (n.position.clone(), n.rotation.clone(), n.scale.clone());
          });
        }
        var worstBone = 0.0, worstCorner = 0.0, moved = 0.0;
        var where = '';
        for (final id in _moves) {
          final bodyClip = body.animations[id];
          final clothClip = piece.animations[id];
          expect(bodyClip, isNotNull, reason: '$id: not in the body');
          expect(clothClip, isNotNull, reason: '$id: no cloth clip');
          final m = gearMove(moveById(id)!, loadout: loadout);
          final keys = (m.duration * glbClipFps).ceil();
          for (var i = 0; i < _frames; i++) {
            final t =
                math.min((keys * i / (_frames - 1)).round(), keys - 1) /
                glbClipFps;
            for (final e in rest.entries) {
              e.key
                ..position = e.value.$1.clone()
                ..rotation = e.value.$2.clone()
                ..scale = e.value.$3.clone();
            }
            bodyClip!.apply(t);
            clothClip!.apply(t);
            // The stage in the body's pose: its joints as the file has
            // them, its cloth solved by the creator.
            restPose(stage);
            final fileJoints = _named(body.node);
            final stageJoints = _named(c.root);
            for (final j in facetJoints) {
              stageJoints[j]!
                ..position = fileJoints[j]!.position.clone()
                ..rotation = fileJoints[j]!.rotation.clone();
            }
            updateSkins(c.root);
            FacetSkin? fs;
            c.root.visit(Matrix4.identity(), (n, _) {
              if (fs == null && n.skin is FacetSkin) fs = n.skin as FacetSkin;
            });
            final state = fs!.cloth;
            final rootM = Matrix4.compose(
              c.root.position,
              c.root.rotation,
              c.root.scale,
            );
            final sw = _worlds(c.root);
            Matrix4 stageWorld(String n) {
              final k = extraOf[n];
              if (k != null) return rootM * state.placed[k] as Matrix4;
              return sw[n]!;
            }

            final bw = _worlds(body.node), pw = _worlds(piece.node);
            // (As on the body's skeleton: its own joints the body's; the
            // piece's cloth bones under the body's hips.)
            final toHips = Matrix4.inverted(pw['hips']!);
            Matrix4 fileWorld(String n) =>
                bw[n] ?? (bw['hips']! * (toHips * pw[n]!) as Matrix4);

            for (final b in bones) {
              final n = (b as Map)['name']! as String;
              final d =
                  (fileWorld(n).getTranslation() -
                          stageWorld(n).getTranslation())
                      .length /
                  size;
              if (d > worstBone) {
                worstBone = d;
                where = '$n, $id at ${t.toStringAsFixed(2)} s';
              }
            }
            final binds = {
              for (final n in {for (final s in skin) ...s.map((e) => e.$1)})
                n: (
                  b: _bindOf(n, model, rig, bones),
                  f: fileWorld(n),
                  s: stageWorld(n),
                ),
            };
            for (var v = 0; v < at.length; v++) {
              if (!skin[v].any((e) => e.$1.startsWith('cloth_'))) continue;
              final f = Vector3.zero(), s = Vector3.zero();
              for (final (n, w) in skin[v]) {
                final j = binds[n]!;
                final local = at[v] - j.b;
                f.add(j.f.transformed3(local) * w);
                s.add(j.s.transformed3(local) * w);
              }
              final d = (f - s).length / size;
              if (d > worstCorner) worstCorner = d;
              moved = math.max(moved, (f - at[v]).length);
            }
          }
        }
        // ignore: avoid_print
        print(
          '${base.name}, $wear: bones ${worstBone.toStringAsFixed(4)} '
          '($where), corners ${worstCorner.toStringAsFixed(4)}',
        );
        expect(worstBone, lessThan(_off), reason: where);
        expect(worstCorner, lessThan(_off));
        expect(moved, greaterThan(0.05), reason: 'the cloth never moved');
        c.dispose();
      }, timeout: const Timeout(Duration(minutes: 15)));
    }
  }
}

/// Where joint [n] is in the bind pose (each joint's inverse bind is
/// the move back from it).
Vector3 _bindOf(String n, FacetModel model, ClothRig rig, List<Object?> bones) {
  if (model.bindJoints[n] case final q?) return q;
  final i = rig.extraNames.indexOf(n);
  if (i >= 0) return rig.extraBind[i];
  // (A piece's cloth bone: its own name, the rig's bone's place.)
  for (final (k, e) in rig.extraNames.indexed) {
    if (e.startsWith('cloth_') &&
        n == 'cloth_${n.split('_')[1]}_${e.substring(6)}') {
      return rig.extraBind[k];
    }
  }
  throw StateError('no bind place for $n');
}
