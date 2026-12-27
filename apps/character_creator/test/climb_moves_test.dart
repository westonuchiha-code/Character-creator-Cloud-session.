// The climbing and ledge moves (moves_climb.dart) on every base (the
// three frames at three sizes and both extreme sliders): played through
// at 30 frames a second, no joint goes NaN, each hand that holds is on
// its hold (the fists on the ledge's edge, round the rope's one line, on
// the wall; the feet on the wall or round the rope), the loops join up,
// the hanging moves hang off straight arms below the edge, a shimmy's
// root goes sideways and a climb's goes up. They are listed on the Moves
// page and in a game export.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_creator/src/moves_picker.dart' show moveGroups;
import 'package:character_creator/src/render.dart' show facetGlbJob;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// A .glb's JSON chunk.
Map<String, Object?> _glbJson(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Map<String, Matrix4> _worlds(Node root) {
  final out = <String, Matrix4>{};
  for (final child in root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

/// [m]'s turn, its axes made unit (a fist's hand is scaled).
Quaternion _turn(Matrix4 m) {
  final r = m.getRotation();
  for (var c = 0; c < 3; c++) {
    final col = Vector3(r.entry(0, c), r.entry(1, c), r.entry(2, c))
      ..normalize();
    r.setColumn(c, col);
  }
  return Quaternion.fromRotation(r)..normalize();
}

void main() {
  for (final (name, design) in equipBases) {
    test('climbing moves on $name', () {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model);
      final scale = model.spec.hipsY / 0.865;
      for (final id in climbIds) {
        final m = moveById(id)!;
        final clip = buildClip(m, rig);
        final grip = climbGripOf(clip);
        expect(grip, isNotNull, reason: id);
        var worst = 0.0, worstAt = '';
        Map<String, Matrix4>? first;
        // (grabbing, the hands are in the air until they catch the edge)
        final caught = id == 'ledgeGrab'
            ? bakeGlbClip(id, rig, use: gameClips[id]).extras['catchAt']
                  as double
            : 0.0;
        final n = (m.duration * 30).round();
        for (var k = 0; k <= n; k++) {
          final t = math.min(k / 30, m.duration - 1e-6);
          restPose(rig);
          clip.apply(t);
          final w = _worlds(rig.root);
          for (final e in w.entries) {
            final s = e.value.storage;
            expect(s.every((v) => v.isFinite), isTrue, reason: '$id $t');
          }
          first ??= w;
          // The holding hands and feet on their holds (at a key; between
          // keys the joints turn smoothly from one to the next).
          for (final h
              in t < caught
                  ? const <MapEntry<String, (Vector3, double)>>[]
                  : grip!.targets(t).entries) {
            final (want, weight) = h.value;
            if (weight < 0.999) continue;
            final jw = w[h.key]!;
            final at =
                jw.getTranslation() +
                _turn(jw)
                    .asRotationMatrix()
                    .transform(grip!.contact[h.key]!.clone());
            final off = (at - want).length;
            if (off > worst) {
              worst = off;
              worstAt = '${h.key} at ${t.toStringAsFixed(2)}';
            }
          }
          // Both fists on one ledge or one rope line.
          final tg = grip!.targets(t);
          if (grip.kind == 'rope') {
            for (final h in ['handL', 'handR']) {
              final (p, wt) = tg[h]!;
              if (wt < 0.999) continue;
              final jw = w[h]!;
              final at =
                  jw.getTranslation() +
                  _turn(jw)
                      .asRotationMatrix()
                      .transform(grip.contact[h]!.clone());
              // (a moving hand goes round the other: off the line by
              // up to 6 cm times its size mid-way)
              expect(at.z, lessThanOrEqualTo(grip.at.z + 0.01), reason: id);
              expect(p.x.abs(), lessThan(0.06 * grip.scale + 0.001));
            }
          }
        }
        expect(
          worst,
          // (the extreme tall figure's arms are short for its height: at
          // the top of a rope pull the hand is 2 cm short of the line)
          lessThan((id == 'ropeClimb' ? 0.022 : 0.012) * math.max(1, scale)),
          reason: '$id: a hold is $worst m off ($worstAt)',
        );
        // A loop joins up: its end is its start.
        if (m.loop) {
          restPose(rig);
          clip.apply(m.duration - 1e-4);
          final end = _worlds(rig.root);
          for (final j in ['handL', 'handR', 'footL', 'footR', 'head']) {
            final d =
                (end[j]!.getTranslation() - first![j]!.getTranslation()).length;
            expect(d, lessThan(0.02 * scale), reason: '$id $j loop $d');
          }
        }
      }
    });
  }

  test('hanging is off straight arms, the body under the edge', () {
    for (final (name, design) in equipBases) {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model);
      for (final id in ['ledgeHang', 'ledgeShimmyLeft', 'ledgeShimmyRight']) {
        final clip = buildClip(moveById(id)!, rig);
        final grip = climbGripOf(clip)!;
        for (var t = 0.0; t < clip.duration; t += 0.1) {
          restPose(rig);
          clip.apply(t);
          final w = _worlds(rig.root);
          for (final s in ['L', 'R']) {
            final a = w['upperArm$s']!.getTranslation();
            final e = w['lowerArm$s']!.getTranslation();
            final h = w['hand$s']!.getTranslation();
            final bend = math.acos(
              ((e - a).normalized().dot((h - e).normalized())).clamp(-1.0, 1.0),
            );
            // (hanging, the sway to the wall bends them up to 10 degrees;
            // shimmying, the hand closing in pulls up to about 48)
            expect(
              bend * 180 / math.pi,
              lessThan(id == 'ledgeHang' ? 12 : 50),
              reason: '$name $id $s $t',
            );
          }
          final head = w['head']!.getTranslation();
          expect(head.y, lessThan(grip.at.y), reason: '$name $id $t');
          final hips = w['hips']!.getTranslation();
          expect(hips.z, lessThan(grip.at.z), reason: '$name $id $t');
        }
      }
    }
  });

  test('the root moves as the extras say', () {
    final model = FacetModel.build(equipBases.first.$2.toSpec(), FacetLook.ps1);
    final rig = facetRig(model);
    Map<String, Object?> extras(String id) =>
        bakeGlbClip(id, rig, use: gameClips[id]).extras;
    final left = extras('ledgeShimmyLeft'), right = extras('ledgeShimmyRight');
    expect(left['rootDir'], [1, 0]);
    expect(right['rootDir'], [-1, 0]);
    expect(left['rootSpeed'] as double, greaterThan(0.15));
    for (final id in ['ropeClimb', 'wallClimb']) {
      expect(extras(id)['rootClimb'] as double, greaterThan(0.08), reason: id);
    }
    final drop = extras('ledgeDrop');
    expect(drop['rootRise'] as double, lessThan(-0.2));
    for (final id in climbIds) {
      final g = extras(id)['grip'] as Map;
      expect(['ledge', 'rope', 'wall'], contains(g['kind']));
      expect(g['at'], hasLength(3));
    }
    // A shimmy's held hand goes back along the edge at the root's speed.
    final clip = buildClip(moveById('ledgeShimmyLeft')!, rig);
    final grip = climbGripOf(clip)!;
    final a = grip.targets(0.6)['handL']!.$1,
        b = grip.targets(0.7)['handL']!.$1;
    expect((a.x - b.x) / 0.1, closeTo(left['rootSpeed'] as double, 0.01));
  });

  test('listed on the Moves page and in a game export', () {
    final listed = {
      for (final (_, list) in moveGroups)
        for (final m in list) m.id,
    };
    for (final id in climbIds) {
      expect(listed, contains(id));
      expect(gameClips[id]?.scene, 'field');
    }
    final group = moveGroups.firstWhere((g) => g.$1.contains('limb'));
    expect(group.$2.map((m) => m.id), climbIds);
  });

  test('exported: a character on every base (one in a long skirt) carries the climbing '
      'moves in its .glb', () {
    for (final (i, (name, base)) in equipBases.indexed) {
      final design = i == 1 ? base.copyWith(bottom: 'skirt_long_flowy') : base;
      final json = _glbJson(
        facetGlbJob((design.toJson(), FacetLook.ps1.index)),
      );
      final nodes = json['nodes'] as List;
      final clips = (json['extras'] as Map)['clips'] as Map;
      final anims = {
        for (final a in json['animations'] as List)
          (a as Map)['name'] as String: a,
      };
      for (final id in climbIds) {
        final a = anims[id];
        expect(a, isNotNull, reason: '$name: $id');
        // Every joint keyed, the hold and the root's way in its extras.
        final keyed = <String>{
          for (final c in a!['channels'] as List)
            (nodes[(c as Map)['target']['node'] as int] as Map)['name']
                as String,
        };
        expect(keyed, containsAll(facetJoints), reason: '$name: $id');
        final e = clips[id] as Map;
        expect(e['scene'], 'field', reason: '$name: $id');
        expect((e['grip'] as Map)['kind'], isIn(['ledge', 'rope', 'wall']));
      }
    }
  });
}
