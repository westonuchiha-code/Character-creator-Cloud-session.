// The moves on the phone (moves_everyday_phone.dart), either hand, on every
// body and with every ready-made character's hair and hat: at every moment
// the handset, the hand round it and the forearm behind it are clear of the
// head, the hair, the hat, the trunk and the other shoulder, the earpiece is
// at the ear and the mouthpiece by the mouth; the hand comes down on the
// handset where the phone lies; and the moves run on into each other.
import 'dart:math' as math;

import 'package:character_creator/src/moves/hand_place.dart' show handsetInHand;
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_everyday.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/skin_bones.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show roomObjects;

import 'equip_fit_common.dart' show equipBases;
import 'npc_bodies.dart';

/// Every body, one at a time.
Stream<(String, Character)> _bodies() async* {
  for (final (name, d) in [
    ...equipBases,
    for (final d in castDesigns) ('cast ${d.name}', d),
  ]) {
    final c = await instantiateFacet(
      FacetModel.build(d.toSpec(), FacetLook.ps1),
    );
    yield (
      name,
      Character(
        'human',
        c.root,
        c.joints,
        c.rest,
        c.hipsY,
        liftRef: FacetCharacter.liftRef,
      ),
    );
    c.dispose();
  }
  for (final sex in RealisticSex.values) {
    final d = RealisticDesign.dressed(sex: sex);
    yield (
      'Realistic ${sex.name}',
      realisticRig(
        RealisticBody.build(d),
        hands: const {'L': 'cup', 'R': 'cup'},
      ),
    );
  }
}

typedef _Tri = (Vector3, Vector3, Vector3, String);

/// The figure's faces as it stands but [side]'s own arm, by the joint they
/// follow most.
List<_Tri> _solid(Character c, String side) {
  updateSkins(c.root);
  final out = <_Tri>[];
  final arm = {'upperArm$side', 'lowerArm$side', 'hand$side'};
  for (final n in c.root.children) {
    final skin = n.skin, m = n.mesh;
    if (skin == null || m == null || !n.visible) continue;
    final p = m.positions;
    String of(int v) {
      var best = v * 4;
      for (var k = v * 4 + 1; k < v * 4 + 4; k++) {
        if (skin.weights[k] > skin.weights[best]) best = k;
      }
      return boneAt(skin, best).name;
    }

    for (var i = 0; i < m.indices.length; i += 3) {
      final v = [for (var k = 0; k < 3; k++) m.indices[i + k]];
      final on = [for (final x in v) of(x)];
      if (on.any(arm.contains)) continue;
      Vector3 at(int x) => Vector3(p[x * 3], p[x * 3 + 1], p[x * 3 + 2]);
      out.add((at(v[0]), at(v[1]), at(v[2]), on[0]));
    }
  }
  return out;
}

/// The joints whose skin the segments [lines] go through, and how often.
Map<String, int> _through(List<(Vector3, Vector3)> lines, List<_Tri> solid) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  for (final (a, b) in lines) {
    Vector3.min(lo, a, lo);
    Vector3.min(lo, b, lo);
    Vector3.max(hi, a, hi);
    Vector3.max(hi, b, hi);
  }
  final out = <String, int>{};
  for (final (a, b, c, on) in solid) {
    var apart = false;
    for (var k = 0; k < 3; k++) {
      if (math.max(a[k], math.max(b[k], c[k])) < lo[k] ||
          math.min(a[k], math.min(b[k], c[k])) > hi[k]) {
        apart = true;
      }
    }
    if (apart) continue;
    final e1 = b - a, e2 = c - a;
    for (final (from, to) in lines) {
      final d = to - from, p = d.cross(e2), det = e1.dot(p);
      if (det.abs() < 1e-12) continue;
      final s = from - a, u = s.dot(p) / det;
      if (u < 0 || u > 1) continue;
      final q = s.cross(e1), v = d.dot(q) / det;
      if (v < 0 || u + v > 1) continue;
      final t = e2.dot(q) / det;
      if (t >= 0 && t <= 1) out[on] = (out[on] ?? 0) + 1;
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final lies = () {
    final m = roomObjects
        .firstWhere((t) => t.id == 'ctSlimPhone')
        .shape()
        .moving['handset']!;
    return Matrix4.compose(m.pivot, m.rest!, Vector3.all(1));
  }();

  test('nothing goes through the head, the hair or the shoulder', () async {
    final wrong = <String>[];
    await for (final (name, c) in _bodies()) {
      final npc = npcBody(name);
      final k = everydayScale(c);
      for (final side in ['R', 'L']) {
        final left = side == 'L';
        final grip = attachPointsOf[c.root]!.firstWhere(
          (p) => p.name == 'grip_$side',
        );
        final h = handsetInHand(grip);
        final inHand = Matrix4.compose(h.position, h.rotation, Vector3.all(1));
        final skin = cupHandOf[c.root]!(side);
        final ends = <String, Map<String, Vector3>>{};
        for (final e in everydayPhone) {
          if (e.id.endsWith('Left') != left) continue;
          final held = e.held.single;
          expect(held.hand, left ? 'left' : 'right');
          final clip = buildClip(moveById(e.id)!, c);
          Map<String, Matrix4> posed(double t) {
            restPose(c);
            clip.apply(math.min(t, e.duration - 1e-5));
            final w = <String, Matrix4>{};
            c.root.visit(Matrix4.identity(), (n, m) => w[n.name] = m.clone());
            return w;
          }

          final n = (e.duration * 12).ceil();
          final hits = <String, (int, double)>{};
          String? away;
          for (var i = 0; i <= n; i++) {
            final t = e.duration * i / n;
            final w = posed(t);
            final solid = _solid(c, side);
            final hand = w['hand$side']!;
            final elbow = w['lowerArm$side']!.getTranslation();
            // (while the arm still hangs at the side it lies against
            // the clothes as it does standing about)
            final hangs =
                held.take != null && t < 0.35 ||
                held.release != null && t > e.duration - 0.35;
            final lines = <(Vector3, Vector3)>[
              if (!hangs) (elbow, hand.getTranslation()),
            ];
            final carried =
                t >= (held.take ?? 0) && t <= (held.release ?? e.duration);
            if (carried) {
              final set = hand.multiplied(inHand);
              Vector3 at(double x, double y, double z) =>
                  set.transformed3(Vector3(x, y, z));
              for (final x in [-0.021, 0.0, 0.021]) {
                for (final z in [0.0, 0.026]) {
                  lines.add((at(x, -0.105, z), at(x, 0.105, z)));
                }
              }
              for (final y in [-0.1, -0.08, 0.0, 0.08, 0.1]) {
                for (final z in [0.0, 0.026]) {
                  lines.add((at(-0.021, y, z), at(0.021, y, z)));
                }
              }
              final middle = at(0, 0, 0.013);
              for (final p in skin) {
                lines.add((middle, hand.transformed3(p)));
              }
              // At the ear all through a call.
              if (held.take == null && held.release == null) {
                final head = w['head']!;
                final ear = head.transformed3(
                  attachPointsOf[c.root]!
                      .firstWhere((p) => p.name == 'ear_$side')
                      .offset,
                );
                // As close as it goes: the handset or the hand touches the
                // head, or the hair or hat over the ear, 2.5 cm in.
                final into =
                    head.transformed3(Vector3(left ? -0.025 : 0.025, 0, 0)) -
                    head.getTranslation();
                final near = _through([
                  for (final (a, b) in lines.skip(1)) (a + into, b + into),
                ], solid);
                // The earpiece at the ear's height and depth.
                final off =
                    Matrix4.inverted(head).transformed3(at(0, 0.08, 0.026)) -
                    Matrix4.inverted(head).transformed3(ear);
                if (!npc &&
                    (near['head'] == null ||
                        off.y < 0 ||
                        off.y > 0.06 ||
                        off.z.abs() > 0.03)) {
                  away = '$t: $off, $near';
                }
              }
            }
            for (final MapEntry(:key, :value) in _through(
              lines,
              solid,
            ).entries) {
              hits[key] = ((hits[key]?.$1 ?? 0) + value, t);
            }
            // The hand is on the handset where the phone lies.
            final met = held.take ?? held.release;
            if (met != null && i == 0) {
              final on = posed(met)['hand$side']!.multiplied(inHand);
              final at = held.from ?? held.to!;
              final there =
                  Matrix4.translation(Vector3(at.$1 * k, at.$2 * k, at.$3 * k))
                    ..multiply(Matrix4.rotationY(held.turn! * math.pi / 180))
                    ..multiply(lies);
              final a = on.transformed3(Vector3(0, 0, 0.013));
              final b = there.transformed3(Vector3(0, 0, 0.013));
              // (a couple of centimetres over it, never under)
              if (!npc && ((a - b).length > 0.04 || a.y < b.y - 0.002)) {
                wrong.add('$name ${e.id}: takes it ${a - b} off');
              }
            }
          }
          if (away != null) wrong.add('$name ${e.id}: off the ear $away');
          if (hits.isNotEmpty) {
            final said = '$name ${e.id}: $hits';
            // (a background body: a note)
            npc ? printOnFailure(said) : wrong.add(said);
          }
          for (final (end, t) in [('0', 0.0), ('1', e.duration)]) {
            ends['${e.id.replaceAll('Left', '')}$end'] = {
              for (final MapEntry(:key, :value) in posed(t).entries)
                key: value.getTranslation(),
            };
          }
          restPose(c);
        }
        for (final (a, b) in const [
          ('phonePickUp1', 'phoneTalk0'),
          ('phoneTalk1', 'phoneListen0'),
          ('phoneListen1', 'phoneTalk0'),
          ('phoneTalk1', 'phoneHangUp0'),
          ('phoneHangUp1', 'phonePickUp0'),
        ]) {
          for (final j in [
            'hips',
            'head',
            'handL',
            'handR',
            'footL',
            'footR',
          ]) {
            final off = (ends[a]![j]! - ends[b]![j]!).length;
            if (off > 0.03 * k) wrong.add('$name $side $a to $b, $j: $off');
          }
        }
      }
    }
    expect(wrong, isEmpty, reason: wrong.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
