// Legs never come out through hanging cloth (docs/cloth_design.md): a
// long skirt, a long coat's skirts and tassets, on every base, in the
// moves that lift or bend a leg most (kicks, jumps, runs, sits,
// crouches, climbs). A leg may come out from under the hem; it may not
// pass through the cloth: no leg point lies outside a piece of cloth that
// is between it and its own bone.
//
// The stage's character is checked; the exported file plays the same
// cloth bones (cloth_moves_test checks that they match).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

/// The moves (and how many moments of each are checked).
const _moves = [
  'idle',
  'kick',
  'jumpBig',
  'jump',
  'run',
  'fleeRun',
  'sit',
  'crouch',
  'squatLow',
  'ropeClimb',
  'wallClimb',
  'ledgeHang',
  'ledgeGrab',
];
const _moments = 12;
const _dbg = String.fromEnvironment('DBG');

/// How far out (cm) a leg may be today, per look and move, on the worst
/// base (docs/cloth_design.md, Weak spots: the goal is none at all; these
/// are what the solver reaches on 2026-12-24, a little over, so nothing
/// gets worse. Lowered that day, when the knee check began to count the
/// hem's opening and a high kick stopped lifting the whole skirt).
const _most = <String, Map<String, double>>{
  'long skirt': {
    'idle': 1, 'kick': 7, 'jumpBig': 5, 'jump': 5, 'run': 6, //
    'fleeRun': 10, 'sit': 7, 'crouch': 5, 'squatLow': 15, 'ropeClimb': 10,
    'wallClimb': 28, 'ledgeHang': 1, 'ledgeGrab': 1,
  },
  'long coat': {
    'idle': 1, 'kick': 13, 'jumpBig': 4, 'jump': 3, 'run': 6, //
    'fleeRun': 5, 'sit': 12, 'crouch': 5, 'squatLow': 18, 'ropeClimb': 15,
    'wallClimb': 18, 'ledgeHang': 2, 'ledgeGrab': 2,
  },
  'tassets': {
    'idle': 1, 'kick': 4, 'jumpBig': 3, 'jump': 1, 'run': 3, //
    'fleeRun': 4, 'sit': 9, 'crouch': 1, 'squatLow': 12, 'ropeClimb': 10,
    'wallClimb': 9, 'ledgeHang': 1, 'ledgeGrab': 1,
  },
};

final _looks = <String, CharacterDesign Function(CharacterDesign)>{
  'long skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'long coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
};

/// The legs' bones: (joint, the joint it runs to).
const _bones = [
  ('upperLegL', 'lowerLegL'),
  ('lowerLegL', 'footL'),
  ('upperLegR', 'lowerLegR'),
  ('lowerLegR', 'footR'),
];

/// Where segment [p]-[q] passes through triangle [a] [b] [c] (0-1 along
/// it), or null.
double? _cross(Vector3 p, Vector3 q, Vector3 a, Vector3 b, Vector3 c) {
  final d = q - p, e1 = b - a, e2 = c - a;
  final h = d.cross(e2);
  final det = e1.dot(h);
  if (det.abs() < 1e-12) return null;
  final f = 1 / det, s = p - a;
  final u = f * s.dot(h);
  if (u < 0 || u > 1) return null;
  final qv = s.cross(e1);
  final v = f * d.dot(qv);
  if (v < 0 || u + v > 1) return null;
  final t = f * e2.dot(qv);
  return t >= 0 && t <= 1 ? t : null;
}

void main() {
  for (final (name, base) in equipBases) {
    for (final MapEntry(key: look, value: dress) in _looks.entries) {
      test('$name, $look: the legs stay under the cloth', () async {
        final model = FacetModel.build(dress(base).toSpec(), FacetLook.ps1);
        final c = await instantiateFacet(model);
        final rig = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final size = model.spec.hipsY / FacetCharacter.liftRef;
        // The cloth's triangles and the legs' points, part by part.
        final cloth = <(Node, List<int>)>[];
        final legs = <(Node, List<(int, int)>)>[];
        for (final n in c.root.children) {
          final skin = n.skin;
          if (skin == null || !n.name.startsWith('skin:')) continue;
          final part = n.name.substring('skin:'.length);
          if (part == 'shade') continue;
          final count = n.mesh!.vertexCount;
          final marks = model.parts[part]?.hangs;
          final hangs = Uint8List(count);
          for (var v = 0; v < count; v++) {
            if (part == 'skirt' ||
                part == 'clear:bottom' ||
                (marks != null && marks[v] == 1)) {
              hangs[v] = 1;
            }
          }
          final ix = n.mesh!.indices, tris = <int>[];
          for (var t = 0; t + 2 < ix.length; t += 3) {
            if (hangs[ix[t]] == 1 &&
                hangs[ix[t + 1]] == 1 &&
                hangs[ix[t + 2]] == 1) {
              tris.addAll([ix[t], ix[t + 1], ix[t + 2]]);
            }
          }
          if (tris.isNotEmpty) cloth.add((n, tris));
          if (part != 'body' && part != 'under' && part != 'hem') continue;
          final pts = <(int, int)>[];
          for (var v = 0; v < count; v++) {
            if (hangs[v] == 1) continue;
            var best = 0;
            for (var k = 1; k < 4; k++) {
              if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) {
                best = k;
              }
            }
            final j = skin.joints[skin.jointIndices[v * 4 + best]].name;
            for (final (i, (from, _)) in _bones.indexed) {
              if (j == from || j.startsWith('bend_$from')) pts.add((v, i));
            }
          }
          if (pts.isNotEmpty) legs.add((n, pts));
        }
        // (how far the cloth hangs from the hips: its longest chain)
        var reach = 0.0;
        final grids = ClothRig.of(model).grids;
        for (final g in grids) {
          for (final chain in g.down) {
            reach = math.max(reach, chain.fold(0.0, (a, b) => a + b));
          }
        }
        expect(cloth, isNotEmpty);
        expect(legs, isNotEmpty);
        final report = StringBuffer();
        final bad = <String>[];
        String cm(double v) => (v * 100).toStringAsFixed(1);
        for (final id in _moves) {
          final m = moveById(id);
          if (m == null) continue;
          final clip = buildClip(m, rig);
          var worst = 0.0;
          var worstAt = 0.0;
          for (var k = 0; k < _moments; k++) {
            final t = m.duration * (k + 0.5) / _moments;
            restPose(rig);
            clip.apply(t);
            updateSkins(rig.root);
            final at = <String, Vector3>{};
            rig.root.visit(Matrix4.identity(), (n, w) {
              at[n.name] = w.getTranslation();
            });
            final tris = <(Vector3, Vector3, Vector3)>[];
            for (final (n, ix) in cloth) {
              final p = n.mesh!.positions;
              Vector3 v(int i) => Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
              for (var i = 0; i < ix.length; i += 3) {
                tris.add((v(ix[i]), v(ix[i + 1]), v(ix[i + 2])));
              }
            }
            bool hit(Vector3 a, Vector3 b) {
              for (final (t0, t1, t2) in tris) {
                if (_cross(a, b, t0, t1, t2) != null) return true;
              }
              return false;
            }

            void worse(double out, String what) {
              if (out <= worst) return;
              worst = out;
              worstAt = t;
              if (id == _dbg) {
                // ignore: avoid_print
                print('OUT $what t=$t ${(out * 100).toStringAsFixed(1)} cm');
              }
            }

            // (the opening at the hem of each piece, filled in: a leg
            // that comes out through it comes out from under the cloth)
            final caps = <(Vector3, Vector3, Vector3)>[];
            final state = (cloth.first.$1.skin! as FacetSkin).cloth;
            final bone = <String, Vector3>{
              for (final (i, n) in state.extras.indexed)
                n.name: state.placed[i].getTranslation(),
            };
            for (final g in grids) {
              final hem = [
                for (var ch = 0; ch < g.chains; ch++)
                  bone[g.boneName(ch, g.rows - 1)]!,
              ];
              final mid =
                  hem.fold(Vector3.zero(), (a, b) => a + b) /
                  hem.length.toDouble();
              for (var ch = 0; ch < hem.length; ch++) {
                caps.add((mid, hem[ch], hem[(ch + 1) % hem.length]));
              }
            }
            // 1. The knees and thighs inside the cloth, within its reach
            // of the hips: inside, each way out level passes once through
            // the cloth or the opening at its hem (a hem lifted on one
            // side leaves a leg on the other side as much inside as
            // before). Out, the leg must have come out under the hem.
            final hips = at['hips']!;
            for (final side in const ['L', 'R']) {
              final hip = at['upperLeg$side']!, knee = at['lowerLeg$side']!;
              for (final (what, q) in [
                ('knee', knee),
                ('thigh', (hip + knee) / 2),
              ]) {
                if ((q - hips).length > 0.8 * reach) continue;
                var odd = 0;
                for (var k = 0; k < 8; k++) {
                  final a = k * math.pi / 4;
                  final far = q + Vector3(math.cos(a), 0, math.sin(a));
                  var n = 0;
                  for (final (t0, t1, t2) in tris) {
                    if (_cross(q, far, t0, t1, t2) != null) n++;
                  }
                  for (final (t0, t1, t2) in caps) {
                    if (_cross(q, far, t0, t1, t2) != null) n++;
                  }
                  if (n.isOdd) odd++;
                }
                if (odd >= 5) continue;
                if (caps.any((t) => _cross(hip, q, t.$1, t.$2, t.$3) != null)) {
                  continue;
                }
                var near = double.infinity;
                for (final (t0, t1, t2) in tris) {
                  near = math.min(near, (q - (t0 + t1 + t2) / 3).length);
                }
                worse(near, '$side $what');
              }
            }
            // 2. No leg point out past cloth that lies between it and its
            // bone, with nothing over it.
            for (final (n, pts) in legs) {
              final p = n.mesh!.positions;
              for (final (v, i) in pts) {
                final (from, to) = _bones[i];
                final a = at[from]!, b = at[to]!;
                final q = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
                final ab = b - a;
                final s = ab.length2 < 1e-12
                    ? 0.0
                    : ((q - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
                final on = a + ab * s;
                final way = q - on;
                if (way.length2 < 1e-12) continue;
                var cut = -1.0;
                for (final (t0, t1, t2) in tris) {
                  final u = _cross(on, q, t0, t1, t2);
                  if (u != null) cut = math.max(cut, u);
                }
                if (cut < 0) continue;
                if (hit(q, q + way.normalized() * 0.3)) continue;
                worse(way.length * (1 - cut), 'point $v $from');
              }
            }
          }
          report.writeln(
            '$id: ${cm(worst)} cm out at ${worstAt.toStringAsFixed(2)} s',
          );
          final most = math.max(0.006 * size, _most[look]![id]! / 100);
          if (worst > most) bad.add('$id ${cm(worst)} cm');
        }
        // ignore: avoid_print
        print('$name, $look\n$report');
        c.dispose();
        expect(bad, isEmpty, reason: '$name, $look:\n$report');
      });
    }
  }
}
