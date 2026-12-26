// No part of the junkyard cat cuts into another while it moves: in every
// move of each ready-made one, no edge of a part goes more than 3 cm
// through a face of another, nor 4 cm as it stands. Parts on the same
// body joint never move against each other, so only parts on different
// ones are looked at; the dark frame, tyres and shock absorbers meet in
// the joints by design, so pairs of those are left out; its death is
// looked at until the first part lets go (falling scrap may cross; how
// it lies is checked in junk_cat_test.dart).
//
//   flutter test test/junk_cat_clash_test.dart [--dart-define=MOVES=idle]
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _moves = String.fromEnvironment('MOVES');
const _top = int.fromEnvironment('TOP', defaultValue: 12);
const _step = int.fromEnvironment('STEP', defaultValue: 2);

Map<String, Matrix4> _world(MonsterModel m, MonsterClip? c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c?.rotations[j.name];
    final q = r == null
        ? Quaternion.identity()
        : Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
    final up = j.parent;
    final moved = c?.places[j.name];
    final pos = up == null
        ? (c == null
              ? j.bind
              : Vector3(
                  c.rootPlace[i * 3],
                  c.rootPlace[i * 3 + 1],
                  c.rootPlace[i * 3 + 2],
                ))
        : moved != null
        ? Vector3(moved[i * 3], moved[i * 3 + 1], moved[i * 3 + 2])
        : j.bind - bind[up]!;
    final local = Matrix4.compose(pos, q, Vector3.all(1));
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

double _poke(Vector3 a, Vector3 b, Vector3 t0, Vector3 t1, Vector3 t2) {
  final n = (t1 - t0).cross(t2 - t0);
  final len = n.length;
  if (len < 1e-9) return 0;
  n.scale(1 / len);
  final da = (a - t0).dot(n), db = (b - t0).dot(n);
  if (da * db >= 0) return 0;
  final hit = a + (b - a) * (da / (da - db));
  for (final (p, q) in [(t0, t1), (t1, t2), (t2, t0)]) {
    if ((q - p).cross(hit - p).dot(n) < 0) return 0;
  }
  return math.min(da.abs(), db.abs());
}

typedef _Posed = ({List<Vector3> p, Vector3 lo, Vector3 hi});

void main() {
  for (final d in junkCatType.presets) {
    test('${d.name}: no part cuts into another in its moves', () {
      final m = buildMonsterModel(MonsterKit.repair(d));
      final parent = {for (final j in m.joints) j.name: j.parent};
      String body(MonsterPiece p) => parent[p.joint]!;
      final pieces = [
        for (final p in m.pieces)
          if (!p.clear) p,
      ];
      List<_Posed> pose(Map<String, Matrix4> world) => [
        for (final p in pieces)
          () {
            final w = world[p.joint]!;
            final pos = p.mesh.positions;
            final pts = <Vector3>[];
            final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
            for (final i in p.mesh.indices) {
              final v = w.transformed3(
                Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]),
              );
              pts.add(v);
              Vector3.min(lo, v, lo);
              Vector3.max(hi, v, hi);
            }
            return (p: pts, lo: lo, hi: hi);
          }(),
      ];
      double depth(_Posed a, _Posed b) {
        if (a.lo.x > b.hi.x ||
            b.lo.x > a.hi.x ||
            a.lo.y > b.hi.y ||
            b.lo.y > a.hi.y ||
            a.lo.z > b.hi.z ||
            b.lo.z > a.hi.z) {
          return 0;
        }
        var worst = 0.0;
        for (final (e, t) in [(a.p, b.p), (b.p, a.p)]) {
          for (var x = 0; x < e.length; x += 3) {
            for (var y = 0; y < t.length; y += 3) {
              for (var k = 0; k < 3; k++) {
                worst = math.max(
                  worst,
                  _poke(e[x + k], e[x + (k + 1) % 3], t[y], t[y + 1], t[y + 2]),
                );
              }
            }
          }
        }
        return worst;
      }

      // (The frame, the tyres and the shock absorbers meet at the joints by
      // design: pairs of those are left out.)
      bool dark(MonsterPiece p) =>
          const [
            'frame',
            'neck_',
            'skull',
            'muzzle',
            'upper_arm',
            'thigh',
            'foot_bar',
            'jaw_bar',
            'fore_shock',
            'shin_shock',
            'tail_',
            'paw_FL',
            'paw_FR',
            'paw_HL',
            'paw_HR',
          ].any(p.name.startsWith) ||
          p.name.contains('_tyre_') ||
          p.name.startsWith('hock_wheel');
      final pairs = <(int, int)>[
        for (var i = 0; i < pieces.length; i++)
          for (var j = i + 1; j < pieces.length; j++)
            if (body(pieces[i]) != body(pieces[j]) &&
                !(dark(pieces[i]) && dark(pieces[j])))
              (i, j),
      ];
      final rest = pose(_world(m, null, 0));
      final atRest = {
        for (final (i, j) in pairs) (i, j): depth(rest[i], rest[j]),
      };
      final want = _moves.isEmpty ? null : _moves.split(',');
      var total = 0;
      for (final c in m.clips) {
        if (want != null && !want.contains(c.id)) continue;
        final worst = <(int, int), (double, double)>{};
        for (var k = 0; k < c.times.length; k += _step) {
          if (c.id == 'ko' && c.times[k] > 0.5) break;
          final posed = pose(_world(m, c, k));
          for (final (i, j) in pairs) {
            final d = depth(posed[i], posed[j]);
            if (d > 0.03 && d > atRest[(i, j)]! + 0.03) {
              if (d > (worst[(i, j)]?.$1 ?? 0)) worst[(i, j)] = (d, c.times[k]);
            }
          }
        }
        final lines = worst.entries.toList()
          ..sort((a, b) => b.value.$1.compareTo(a.value.$1));
        total += lines.length;
        // ignore: avoid_print
        if (lines.isNotEmpty) print('CLIP ${c.id}: ${lines.length} pairs');
        for (final e in lines.take(_top)) {
          // ignore: avoid_print
          print(
            'CLIP   ${(e.value.$1 * 100).round()} cm at '
            '${e.value.$2.toStringAsFixed(2)} s  '
            '${pieces[e.key.$1].name} x ${pieces[e.key.$2].name}',
          );
        }
      }
      expect([
        for (final e in atRest.entries)
          if (e.value > 0.04)
            '${pieces[e.key.$1].name} x ${pieces[e.key.$2].name}',
      ], isEmpty);
      expect(total, 0);
    }, timeout: const Timeout(Duration(minutes: 30)));
  }
}
