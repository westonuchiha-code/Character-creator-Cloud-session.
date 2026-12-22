// The dark shade under a hem (character_kit layer.dart, buildHemShade) is
// one-sided and faces down: seen from the standard views (the sheets' and
// the creator's: round the figure, a little above its middle) it never
// faces the camera while the figure stands, walks or turns, in every outfit
// with long clothes, on every base: where one faces the camera, the rest
// of the figure is in front of it (a ray from it to the camera meets the
// cloth or the body).
import 'dart:math' as math;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

const _yaws = [0.0, 1.15, -1.15, math.pi / 2, -math.pi / 2, math.pi];
const _pitch = -0.12;
// (running, a knee lifts a long skirt's front and its inside shows
// between the shins, as a real one's does: not checked)
const _moves = ['idle', 'battleIdle', 'walk', 'walkBack', 'turnAround'];
const _frames = 4;

/// How much shade may show: of the figure's height squared (a sliver at
/// an edge, never a patch).
const _most = 0.002;

final _wear = <String, CharacterDesign Function(CharacterDesign)>{
  'plain': (d) => d,
  'long coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'open long coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
  'long skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
};

/// The figure's triangles: (corners, whether it is shade).
List<(Vector3, Vector3, Vector3, bool)> _triangles(Node root) {
  final out = <(Vector3, Vector3, Vector3, bool)>[];
  root.visit(Matrix4.identity(), (n, _) {
    final s = n.skin, m = n.mesh;
    if (s is! FacetSkin || m == null || !n.visible) return;
    final p = m.positions, ix = m.indices;
    Vector3 at(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
    for (var t = 0; t + 2 < ix.length; t += 3) {
      out.add((at(ix[t]), at(ix[t + 1]), at(ix[t + 2]), s.part == 'shade'));
    }
  });
  return out;
}

/// Whether the ray from [o] towards [d] (unit) meets triangle [a][b][c]
/// before [far].
bool _hits(Vector3 o, Vector3 d, double far, Vector3 a, Vector3 b, Vector3 c) {
  final e1 = b - a, e2 = c - a;
  final h = d.cross(e2);
  final det = e1.dot(h);
  if (det.abs() < 1e-12) return false;
  final f = 1 / det, s = o - a;
  final u = f * s.dot(h);
  if (u < 0 || u > 1) return false;
  final q = s.cross(e1);
  final v = f * d.dot(q);
  if (v < 0 || u + v > 1) return false;
  final t = f * e2.dot(q);
  return t > 1e-4 && t < far;
}

/// The shade triangles facing the camera at [eye] (front: counter-
/// clockwise from it, as the renderer draws them) with nothing of the
/// figure in front of them (their area as the camera sees it: square
/// metres, at the distance of the figure's middle [mid]), how many face
/// it, and how many shade triangles there are.
(double, int, int) _facing(Node root, Vector3 eye, [Vector3? mid0]) {
  final tris = _triangles(root);
  var seen = 0.0;
  var facing = 0, all = 0;
  for (final (a, b, c, shade) in tris) {
    if (!shade) continue;
    final normal = (b - a).cross(c - a);
    if (normal.length2 < 1e-14) continue;
    all++;
    final mid = (a + b + c) / 3.0;
    final to = eye - mid;
    final far = to.length;
    final d = to / far;
    final cos = normal.normalized().dot(d);
    if (cos <= 0.05) continue;
    facing++;
    final o = mid + d * 0.002;
    var hidden = false;
    for (final (a2, b2, c2, s2) in tris) {
      if (s2) continue;
      if (_hits(o, d, far, a2, b2, c2)) {
        hidden = true;
        break;
      }
    }
    if (!hidden) {
      final at = mid0 == null ? 1.0 : (eye - mid0).length / far;
      seen += normal.length / 2 * cos * at * at;
    }
  }
  return (seen, facing, all);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a hem shade faces down at rest', () async {
    final model = buildModelJob((junoDesign.toJson(), FacetLook.ps1.index));
    final c = await instantiateFacet(model);
    updateSkins(c.root);
    // (seen from straight below, every one faces the camera)
    final (_, facing, all) = _facing(c.root, Vector3(0, -5, 0.01));
    expect(all, greaterThan(0));
    expect(facing, all);
    c.dispose();
  });

  for (final (name, base) in equipBases) {
    for (final MapEntry(key: wear, value: dress) in _wear.entries) {
      test('$name, $wear: no hem shade faces the standard views', () async {
        final model = buildModelJob((
          dress(base).toJson(),
          FacetLook.ps1.index,
        ));
        final c = await instantiateFacet(model);
        final rig = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final h = model.spec.height;
        final bad = <String>[];
        var worst = 0.0;
        var worstAt = '';
        for (final id in _moves) {
          final m = moveById(id)!;
          final clip = buildClip(m, rig);
          for (var i = 0; i < _frames; i++) {
            restPose(rig);
            clip.apply(m.duration * i / _frames);
            c.animate(0);
            updateSkins(c.root);
            final mid = c.root.position + Vector3(0, h / 2, 0);
            for (final yaw in _yaws) {
              final cam = Camera(yaw: yaw, pitch: _pitch, fov: 26);
              final eye = mid - cam.forward * (h * 3);
              final (seen, _, _) = _facing(c.root, eye, mid);
              final part = seen / (h * h);
              if (part > worst) {
                worst = part;
                worstAt = '$id frame $i, turn $yaw';
              }
              if (part > _most) {
                bad.add(
                  '$id frame $i, turn $yaw: '
                  '${(part * 1e4).toStringAsFixed(1)} parts in 10000',
                );
              }
            }
          }
        }
        c.dispose();
        // ignore: avoid_print
        print(
          '$name, $wear: ${(worst * 1e4).toStringAsFixed(2)} in 10000 '
          '($worstAt)',
        );
        expect(bad, isEmpty);
      });
    }
  }
}
