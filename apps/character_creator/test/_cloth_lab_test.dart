// Scratch lab: cloth metrics per base / wear / move, stage only.
// ignore_for_file: avoid_print
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'equip_fit_common.dart' show equipBases;

const _bones = [
  ('upperLegL', 'lowerLegL'),
  ('lowerLegL', 'footL'),
  ('upperLegR', 'lowerLegR'),
  ('lowerLegR', 'footR'),
];
final _looks = <String, CharacterDesign Function(CharacterDesign)>{
  'skirt': (d) => d.copyWith(bottom: 'skirt_long_flowy'),
  'coat': (d) => d.copyWith(outer: 'coat_long', outerOpen: false),
  'coatOpen': (d) => d.copyWith(outer: 'coat_long', outerOpen: true),
  'tassets': (d) => d.copyWith(bottom: 'armour_tassets'),
  'mini': (d) => d.copyWith(bottom: 'skirt_mini'),
};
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


String _env(String k, String d) => Platform.environment[k] ?? d;

void main() {
  final bases = _env('BASES', '1,3,7').split(',').map(int.parse).toList();
  final looks = _env('WEAR', 'skirt').split(',');
  final moves = _env('MOVES', 'idle,walk,run,kick,squatLow,sit,wallClimb,ropeClimb,kneel,seizaBow').split(',');
  final moments = int.parse(_env('MOMENTS', '12'));
  final dump = _env('DUMP', '');
  test('lab', () async {
    for (final b in bases) {
      final (name, base) = equipBases[b];
      for (final look in looks) {
        final model = FacetModel.build(_looks[look]!(base).toSpec(), FacetLook.ps1);
        final c = await instantiateFacet(model);
        final rig = Character('human', c.root, c.joints, c.rest, c.hipsY,
            liftRef: FacetCharacter.liftRef);
        final cr = ClothRig.of(model);
        final grids = cr.grids;
        final cloth = <(Node, List<int>)>[];
        final legs = <(Node, List<(int, int)>)>[];
        final edgesOf = <(Node, List<(int, int, double)>)>[];
        for (final n in c.root.children) {
          final skin = n.skin;
          if (skin == null || !n.name.startsWith('skin:')) continue;
          final part = n.name.substring('skin:'.length);
          if (part == 'shade') continue;
          final count = n.mesh!.vertexCount;
          final marks = model.parts[part]?.hangs;
          final hangs = Uint8List(count);
          for (var v = 0; v < count; v++) {
            if (part == 'skirt' || part == 'clear:bottom' || (marks != null && marks[v] == 1)) hangs[v] = 1;
          }
          final ix = n.mesh!.indices, tris = <int>[];
          for (var t = 0; t + 2 < ix.length; t += 3) {
            if (hangs[ix[t]] == 1 && hangs[ix[t + 1]] == 1 && hangs[ix[t + 2]] == 1) {
              tris.addAll([ix[t], ix[t + 1], ix[t + 2]]);
            }
          }
          if (tris.isNotEmpty) cloth.add((n, tris));
          if (skin is FacetSkin) {
            final bp = skin.bindPositions;
            final edges = <(int, int, double)>[];
            final seen = <int>{};
            for (var t = 0; t + 2 < ix.length; t += 3) {
              for (var e = 0; e < 3; e++) {
                final a = ix[t + e], bb = ix[t + (e + 1) % 3];
                if (!skin.onCloth(a) || !skin.onCloth(bb)) continue;
                final key = math.min<int>(a, bb) * 1000003 + math.max<int>(a, bb);
                if (!seen.add(key)) continue;
                final l = Vector3(bp[a * 3] - bp[bb * 3], bp[a * 3 + 1] - bp[bb * 3 + 1], bp[a * 3 + 2] - bp[bb * 3 + 2]).length;
                if (l > 0.004) edges.add((a, bb, l));
              }
            }
            if (edges.isNotEmpty) edgesOf.add((n, edges));
          }
          if (part != 'body' && part != 'under' && part != 'hem') continue;
          final pts = <(int, int)>[];
          for (var v = 0; v < count; v++) {
            if (hangs[v] == 1) continue;
            var best = 0;
            for (var k = 1; k < 4; k++) {
              if (skin.weights[v * 4 + k] > skin.weights[v * 4 + best]) best = k;
            }
            final j = skin.joints[skin.jointIndices[v * 4 + best]].name;
            for (final (i, (from, _)) in _bones.indexed) {
              if (j == from || j.startsWith('bend_$from')) pts.add((v, i));
            }
          }
          if (pts.isNotEmpty) legs.add((n, pts));
        }
        var reach = 0.0;
        for (final g in grids) {
          for (final chain in g.down) {
            reach = math.max(reach, chain.fold(0.0, (a, b) => a + b));
          }
        }
        final size = model.spec.hipsY / FacetCharacter.liftRef;
        if (dump.isNotEmpty) {
          for (final g in grids) {
            var hem = 0.0;
            for (final a in g.across) { hem += a.last; }
            print('GRID $name $look ${g.panel.name} chains ${g.chains} rows ${g.rows} hemRound ${hem.toStringAsFixed(2)} reach ${reach.toStringAsFixed(2)} hipsY ${model.spec.hipsY.toStringAsFixed(2)}');
          }
        }
        for (final spec in moves) {
          final id = spec.split('@').first;
          final only = spec.contains('@') ? double.parse(spec.split('@').last) : null;
          final m = moveById(id);
          if (m == null) { print('LAB no move $id'); continue; }
          final clip = buildClip(m, rig);
          var wOut = 0.0, wLift = 0.0, wAcross = 0.0, wStretch = 0.0, wLeg = 0.0, wDown = 0.0;
          var tOut = 0.0, tLift = 0.0;
          for (var k = 0; k < (only == null ? moments : 1); k++) {
            final t = only != null ? only * m.duration : m.duration * (k + 0.5) / moments;
            restPose(rig);
            clip.apply(t);
            updateSkins(rig.root);
            final at = <String, Vector3>{};
            rig.root.visit(Matrix4.identity(), (n, w) { at[n.name] = w.getTranslation(); });
            if (dump == 'ang') {
              String ang(String s) { final d = (at['lowerLeg$s']! - at['upperLeg$s']!).normalized(); final e = (at['foot$s']! - at['lowerLeg$s']!).normalized(); return 'thighY ${d.y.toStringAsFixed(2)} z ${d.z.toStringAsFixed(2)} shinY ${e.y.toStringAsFixed(2)} z ${e.z.toStringAsFixed(2)}'; }
              print('ANG $name $spec t=${(t / m.duration).toStringAsFixed(2)} L ${ang('L')} | R ${ang('R')}');
            }
            final state = (cloth.first.$1.skin! as FacetSkin).cloth;
            final joints = state.lastJoints;
            final pts = cr.lastPoints;
            // grid stretch + lift
            for (final (gi, g) in grids.indexed) {
              final p = pts[gi];
              final n = g.cut.loop ? g.chains : g.chains - 1;
              for (var ch = 0; ch < n; ch++) {
                for (var r = 1; r <= g.rows; r++) {
                  final l = (p[(ch + 1) % g.chains][r] - p[ch][r]).length / g.across[ch][r];
                  if (l > wAcross) wAcross = l;
                }
              }
              for (var ch = 0; ch < g.chains; ch++) {
                for (var r = 1; r <= g.rows; r++) {
                  final l = (p[ch][r] - p[ch][r - 1]).length / g.down[ch][r - 1];
                  if (l > wDown) wDown = l;
                }
              }
              // standing legs: a hem behind/beside a leg that stands keeps its drop.
              final hipsM = joints[0];
              final toHips = Matrix4.inverted(hipsM);
              final hb = cr.bindJoints['hips']!;
              for (final (hip, knee, foot, sx) in const [(11, 12, 13, 1), (14, 15, 16, -1)]) {
                final a = joints[hip].getTranslation(), kn = joints[knee].getTranslation(), f = joints[foot].getTranslation();
                final th = (kn - a).normalized(), sh = (f - kn).normalized();
                if (th.y > -0.93 || sh.y > -0.93) continue;
                final side = (cr.bindJoints[facetJoints[hip]]!.x - hb.x).sign;
                for (var ch = 0; ch < g.chains; ch++) {
                  final bq = g.bind[ch][g.rows];
                  // (the hem behind this leg's middle, on its side)
                  if ((bq.x - hb.x) * side < 0.02 || bq.z - hb.z > 0.0) continue;
                  final bindDrop = g.bind[ch][0].y - bq.y;
                  final drop = p[ch][0].y - p[ch][g.rows].y;
                  // (cannot hang below the floor)
                  final can = math.min(bindDrop, p[ch][0].y - state.floorY - 0.01);
                  final lift = (can - drop) / size;
                  if (lift > wLift) { wLift = lift; tLift = t; }
                }
              }
            }
            // mesh stretch / in leg
            for (final (n, edges) in edgesOf) {
              final p = n.mesh!.positions;
              final skin = n.skin! as FacetSkin;
              for (final (a, bb, l) in edges) {
                final now = Vector3(p[a * 3] - p[bb * 3], p[a * 3 + 1] - p[bb * 3 + 1], p[a * 3 + 2] - p[bb * 3 + 2]).length;
                if (now / l > wStretch) wStretch = now / l;
              }
              for (var v = 0; v < n.mesh!.vertexCount; v++) {
                if (!skin.onCloth(v)) continue;
                final d = cr.legDepth(joints, Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]), floorY: state.floorY) / size;
                if (d > wLeg) wLeg = d;
              }
            }
            // legs out (skirt_legs_test's measure)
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
            void worse(double out) { if (out > wOut) { wOut = out; tOut = t; } }
            final caps = <(Vector3, Vector3, Vector3)>[];
            final bone = <String, Vector3>{
              for (final (i, n) in state.extras.indexed) n.name: state.placed[i].getTranslation(),
            };
            for (final g in grids) {
              final hem = [for (var ch = 0; ch < g.chains; ch++) bone[g.boneName(ch, g.rows - 1)]!];
              final mid = hem.fold(Vector3.zero(), (a, b) => a + b) / hem.length.toDouble();
              for (var ch = 0; ch < hem.length; ch++) {
                caps.add((mid, hem[ch], hem[(ch + 1) % hem.length]));
              }
            }
            final hips = at['hips']!;
            for (final side in const ['L', 'R']) {
              final hip = at['upperLeg$side']!, knee = at['lowerLeg$side']!;
              for (final q in [knee, (hip + knee) / 2]) {
                if ((q - hips).length > 0.8 * reach) continue;
                var odd = 0;
                for (var k = 0; k < 8; k++) {
                  final a = k * math.pi / 4;
                  final far = q + Vector3(math.cos(a), 0, math.sin(a));
                  var n = 0;
                  for (final (t0, t1, t2) in tris) {
                    if (_cross(q, far, t0, t1, t2) != null) n++;
                  }
                  if (n.isOdd) odd++;
                }
                if (odd >= 5) continue;
                if (caps.any((t) => _cross(hip, q, t.$1, t.$2, t.$3) != null)) continue;
                var near = double.infinity;
                for (final (t0, t1, t2) in tris) {
                  near = math.min(near, (q - (t0 + t1 + t2) / 3).length);
                }
                worse(near);
              }
            }
            for (final (n, lp) in legs) {
              final p = n.mesh!.positions;
              for (final (v, i) in lp) {
                final (from, to) = _bones[i];
                final a = at[from]!, b = at[to]!;
                final q = Vector3(p[v * 3], p[v * 3 + 1], p[v * 3 + 2]);
                final ab = b - a;
                final s = ab.length2 < 1e-12 ? 0.0 : ((q - a).dot(ab) / ab.length2).clamp(0.0, 1.0);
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
                if (dump == 'pt' && way.length * (1 - cut) > 0.01) {
                  final w = way.normalized();
                  print('PT $from s=${s.toStringAsFixed(2)} out=${(way.length * (1 - cut) * 100).toStringAsFixed(1)} dir(${w.x.toStringAsFixed(2)},${w.y.toStringAsFixed(2)},${w.z.toStringAsFixed(2)}) q(${(q.x*100).round()},${(q.y*100).round()},${(q.z*100).round()})');
                }
                worse(way.length * (1 - cut));
              }
            }
            if (dump == spec) {
              for (final (gi, g) in grids.indexed) {
                for (var ch = 0; ch < g.chains; ch++) {
                  print('PTS $name ${g.panel.name} c$ch ' + [for (final q in pts[gi][ch]) '(${(q.x*100).toStringAsFixed(0)},${(q.y*100).toStringAsFixed(0)},${(q.z*100).toStringAsFixed(0)})'].join(' '));
                }
              }
              print('JNT hips ${at['hips']} kneeL ${at['lowerLegL']} footL ${at['footL']} kneeR ${at['lowerLegR']} footR ${at['footR']}');
            }
          }
          String cm(double v) => (v * 100).toStringAsFixed(1);
          print('LAB $name|$look|$spec out=${cm(wOut)}@${tOut.toStringAsFixed(2)} lift=${cm(wLift)}@${tLift.toStringAsFixed(2)} across=${wAcross.toStringAsFixed(2)} down=${wDown.toStringAsFixed(2)} stretch=${wStretch.toStringAsFixed(2)} leg=${cm(wLeg)}');
        }
        c.dispose();
      }
    }
  }, timeout: Timeout.none);
}
