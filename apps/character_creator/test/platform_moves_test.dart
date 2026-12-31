// The platformer moves (moves_platform.dart) on every base: listed on the
// Moves page and in a game export with what a game needs to use them;
// each starts and ends in the pose of the clip it follows and the one a
// game plays next; the loops join up; the hands and feet on a wall or the
// floor stay on it, going back under the body at the root's own speed; and
// a character's .glb carries them all.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/glb_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves_picker.dart' show moveGroups;
import 'package:character_creator/src/render.dart' show facetGlbJob;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases, onExtremeBody;

Map<String, Object?> _glbJson(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Map<String, Matrix4> _pose(Character rig, AnimationClip clip, double t) {
  restPose(rig);
  clip.apply(t);
  final out = <String, Matrix4>{};
  for (final child in rig.root.children) {
    child.visit(Matrix4.identity(), (n, w) {
      if (n.name.isNotEmpty) out[n.name] = w.clone();
    });
  }
  return out;
}

/// The joint furthest from where it is in [a], in [b], both measured from
/// the hips (a game moves the root, and turns it by [turned] degrees as
/// the clip ends).
(double, String) _apart(
  Map<String, Matrix4> a,
  Map<String, Matrix4> b, [
  double turned = 0,
]) {
  final ha = a['hips']!.getTranslation(), hb = b['hips']!.getTranslation();
  final back = Matrix4.rotationY(-turned * math.pi / 180);
  var far = 0.0, what = '';
  for (final j in facetJoints) {
    if (a[j] == null || b[j] == null) continue;
    final d =
        (back.transformed3(a[j]!.getTranslation() - ha) -
                (b[j]!.getTranslation() - hb))
            .length;
    if (d > far) (far, what) = (d, j);
  }
  return (far, what);
}

/// How far the braced foot goes into the wall at [wallX] (metres), as
/// [clip] begins: whatever is drawn below the knees.
double _footPast(Character rig, AnimationClip clip, double wallX) {
  restPose(rig);
  clip.apply(0);
  final side = wallX.sign;
  final worlds = <Node, Matrix4>{};
  rig.root.visit(Matrix4.identity(), (n, w) => worlds[n] = w.clone());
  var past = double.negativeInfinity;
  for (final MapEntry(key: n, value: w) in worlds.entries.toList()) {
    final mesh = n.mesh;
    if (mesh == null) continue;
    n.skin?.update(mesh, w, worlds);
    final p = mesh.positions;
    for (var v = 0; v + 2 < p.length; v += 3) {
      final at = w.transformed3(Vector3(p[v], p[v + 1], p[v + 2]));
      if (at.y > 0.6 * rig.hipsY) continue;
      past = math.max(past, (at.x - wallX) * side);
    }
  }
  expect(past.isFinite, isTrue);
  return past;
}

void main() {
  for (final (name, design) in equipBases) {
    test('platformer moves on $name', () {
      final model = FacetModel.build(design.toSpec(), FacetLook.ps1);
      final rig = facetRig(model);
      final scale = rig.hipsY / 0.865;
      final clips = <String, AnimationClip>{};
      AnimationClip clip(String id) =>
          clips[id] ??= buildClip(moveById(id)!, rig);
      final wrong = <String>[];
      for (final id in platformIds) {
        final m = moveById(id)!;
        final c = clip(id);
        final n = (m.duration * 30).round();
        for (var k = 0; k <= n; k++) {
          final w = _pose(rig, c, math.min(k / 30, m.duration - 1e-6));
          expect(
            w.values.every((e) => e.storage.every((v) => v.isFinite)),
            isTrue,
            reason: '$id $k',
          );
        }
        final first = _pose(rig, c, 0);
        final last = _pose(rig, c, m.duration - 1e-6);
        void near(
          String what,
          Map<String, Matrix4> a,
          Map<String, Matrix4> b, [
          double turned = 0,
        ]) {
          final (d, j) = _apart(a, b, turned);
          if (d > 0.05 * scale) {
            wrong.add('$id $what: $j ${(d * 100).toStringAsFixed(1)} cm');
          }
        }

        if (m.loop) near('loop', first, last);
        final join = platformJoins[id];
        // (a loop gone into from anywhere is faded to, EXPORTS.md)
        final faded = id.startsWith('wallSlide') || id == 'crouchWalk';
        if (join?.from case (final from, final at)? when !faded) {
          near('from $from', first, _pose(rig, clip(from), at));
        }
        if (join?.next case (final next, final at)?) {
          final turn = platformExtras(id, c, rig)?['rootTurnDegrees'] as num?;
          near(
            'to $next',
            last,
            _pose(rig, clip(next), at),
            id == 'runTurn' ? 180 : (turn ?? 0).toDouble(),
          );
        }
        // Onto a ledge: the hands on its edge till they let go, the legs
        // never in it, and at the end she stands on it where the file says.
        if (id.startsWith('ledge')) {
          final edge = climbGripOf(c)!;
          for (var k = 0; k < n; k++) {
            final t = k / 30;
            final w = _pose(rig, c, t);
            for (final e in edge.targets(t).entries) {
              final (at, on) = e.value;
              if (on < 0.999) continue;
              final m = w[e.key]!.clone()..setTranslation(Vector3.zero());
              // (without the closed fist's own size)
              for (var q = 0; q < 3; q++) {
                m.setColumn(q, m.getColumn(q)..normalize());
              }
              final held =
                  w[e.key]!.getTranslation() +
                  m.transformed3(edge.contact[e.key]!);
              final off = (held - at).length;
              if (off > 0.012 * math.max(1, scale)) {
                wrong.add('$id ${e.key} off at $t: $off');
              }
            }
            for (final j in ['footL', 'footR', 'lowerLegL', 'lowerLegR']) {
              final p = w[j]!.getTranslation();
              final deep = math.min(edge.at.y - p.y, p.z - edge.at.z);
              if (deep > 0.02 * scale) wrong.add('$id $j in it at $t: $deep');
            }
          }
          final x = climbExtras(id, c, rig.hipsY)!;
          final to = _pose(
            rig,
            clip(join!.next!.$1),
            join.next!.$2,
          )['hips']!.getTranslation();
          final off =
              last['hips']!.getTranslation() -
              to -
              Vector3(
                0,
                x['rootRise']! as double,
                (x['rootOffset']! as List)[1] as double,
              );
          if (off.length > 0.03 * scale) wrong.add('$id ends off by $off');
        }
        // What is on the wall or the floor stays there.
        final grip = platformGripOf(c);
        if (grip == null) continue;
        for (var k = 0; k < n; k++) {
          final t = k / 30;
          final w = _pose(rig, c, t);
          for (final e in grip.targets(t).entries) {
            final (at, on) = e.value;
            if (on < 0.999) continue;
            final off =
                (w[e.key]!.transformed3(grip.contact[e.key]!) - at).length;
            if (off > 0.04 * scale) {
              wrong.add('$id ${e.key} off its hold ${off * 100} cm at $t');
              break;
            }
          }
        }
      }
      expect(wrong, isEmpty, reason: wrong.join('\n'));
    });
  }

  test('the foot braced on a wall is on it, not in it', () {
    final wrong = <String>[];
    for (final (name, design) in equipBases) {
      if (onExtremeBody(name)) continue;
      final rig = facetRig(
        FacetModel.build(design.toSpec(), FacetLook.ps1),
        skinned: true,
      );
      for (final id in ['wallSlideLeft', 'wallSlideRight']) {
        final clip = buildClip(moveById(id)!, rig);
        final wall = platformGripOf(clip)!.wallX;
        final past = _footPast(rig, clip, wall) * 100;
        // (the Mini frame's short shin lies along the wall)
        if (past.abs() > (name.startsWith('Mini') ? 2.5 : 0.5)) {
          wrong.add('$name, $id: $past cm');
        }
      }
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  });

  test('listed on the Moves page and in a game export', () {
    final group = moveGroups.firstWhere((g) => g.$1 == 'Platformer');
    expect(group.$2.map((m) => m.id), platformIds);
    for (final id in platformIds) {
      expect(gameClips[id]?.scene, 'field', reason: id);
    }
  });

  // What a game needs with the clips: [e] a clip's extras.
  void checkExtras(String name, Map Function(String id) e) {
    for (final id in platformIds) {
      expect(e(id)['loop'], moveById(id)!.loop, reason: '$name: $id');
      final join = platformJoins[id];
      expect((e(id)['from'] as Map?)?['clip'], join?.from?.$1, reason: id);
      expect((e(id)['next'] as Map?)?['clip'], join?.next?.$1, reason: id);
    }
    for (final id in ['crouchWalk', 'crawl', 'swimForward', 'swimUnder']) {
      expect(e(id)['rootSpeed'], greaterThan(0.1), reason: '$name: $id');
    }
    expect(e('longJump')['jump'], isA<Map>());
    for (final (side, x) in [('Left', 1), ('Right', -1)]) {
      final slide = e('wallSlide$side'), kick = e('wallKick$side');
      final grip = slide['grip'] as Map;
      expect(grip['kind'], 'sideWall');
      expect(grip['side'], side.toLowerCase());
      expect(((grip['at'] as List)[0] as num) * x, greaterThan(0.05));
      expect(slide['rootClimb'], lessThan(0));
      expect(kick['kickAt'], greaterThan(0));
      expect(kick['rootTurnDegrees'], -90 * x);
    }
    expect(e('runTurn')['rootTurnDegrees'], 180);
    expect((e('teeterFront')['edge'] as Map)['way'], [0, 0, 1]);
    expect((e('teeterBack')['edge'] as Map)['way'], [0, 0, -1]);
    // One water level through all the swimming.
    final water = {
      for (final id in platformIds)
        if (id.startsWith('swim')) e(id)['waterline'],
    };
    expect(water, hasLength(1));
    expect(water.single, greaterThan(0.3));
    expect(e('swimOut')['rootRise'], greaterThan(water.single as num));
    expect((e('glideHang')['grip'] as Map)['kind'], 'bar');
    for (final id in platformIds.where((id) => id.startsWith('ledge'))) {
      final x = e(id);
      expect((x['grip'] as Map)['kind'], 'ledge', reason: id);
      expect(x['rootRise'], ((x['grip'] as Map)['at'] as List)[1]);
      expect((x['rootOffset'] as List)[1], greaterThan(0.2), reason: id);
      expect(x['catchAt'] != null, id.startsWith('ledgeJump'), reason: id);
      expect(x['duration'], lessThan(0.65), reason: id);
    }
    for (final id in [
      'doubleJump', 'secondHop', 'wallSlideLeft', 'wallKickRight', //
      'glideHang', 'groundPoundStart', 'groundPoundFall',
    ]) {
      expect(e(id)['airborne'], isTrue, reason: id);
    }
  }

  test('what a game needs with the clips, on every base', () {
    for (final (name, base) in equipBases) {
      final rig = facetRig(FacetModel.build(base.toSpec(), FacetLook.ps1));
      final baked = {
        for (final id in platformIds)
          id: bakeGlbClip(id, rig, use: gameClips[id]).extras,
      };
      checkExtras(name, (id) => baked[id]!);
    }
  });

  // (the whole file, on each frame: about a minute each)
  for (final frame in ['Small frame', 'Large frame', 'Mini frame']) {
    test('exported on $frame: the clips read back from the .glb', () {
      final base = equipBases.firstWhere((b) => b.$1 == frame).$2;
      final json = _glbJson(facetGlbJob((base.toJson(), FacetLook.ps1.index)));
      final nodes = json['nodes'] as List;
      final clips = (json['extras'] as Map)['clips'] as Map;
      final anims = {
        for (final a in json['animations'] as List)
          (a as Map)['name'] as String: a,
      };
      for (final id in platformIds) {
        expect(anims[id], isNotNull, reason: '$frame: $id');
        final keyed = <String>{
          for (final c in anims[id]!['channels'] as List)
            (nodes[(c as Map)['target']['node'] as int] as Map)['name']
                as String,
        };
        expect(keyed, containsAll(facetJoints), reason: '$frame: $id');
      }
      checkExtras(frame, (id) => clips[id] as Map);
    }, timeout: const Timeout(Duration(minutes: 6)));
  }
}
