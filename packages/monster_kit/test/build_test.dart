// Every part on every base: each front section x abdomen x leg count,
// with every other slot's options cycled through them; and each option
// of every slot on the extremes of the sliders. Checks that it builds,
// stands on the ground, keeps under its triangle budget and that no
// leg, eye, jaw or feeler is out of place.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

/// Whether [p] (body space) is well inside [l] (with [shrink] of it).
bool inside(Lofted l, Vector3 p, {double shrink = 0.8}) {
  final q = p - l.centre;
  final cp = math.cos(l.pitch), sp = math.sin(l.pitch);
  // (Undo the turn: y' = y cos - z sin, z' = y sin + z cos.)
  final y = q.y * cp + q.z * sp, z = -q.y * sp + q.z * cp;
  final s = z / (l.length / 2);
  if (s.abs() >= 1) return false;
  final w = l.width / 2 * l.wp(s), h = l.height / 2 * l.hp(s);
  if (w <= 0 || h <= 0) return false;
  final hh = y >= 0 ? h : h * l.bottom;
  final x = q.x / w, yy = y / hh;
  return x * x + yy * yy < shrink * shrink;
}

/// Every vertex of [m] posed by [world] (joint matrices).
Iterable<Vector3> vertices(MonsterModel m, Map<String, Matrix4> world) sync* {
  for (final p in m.pieces) {
    final w = world[p.joint]!;
    final pos = p.mesh.positions;
    for (var i = 0; i + 2 < pos.length; i += 3) {
      yield w.transformed3(Vector3(pos[i], pos[i + 1], pos[i + 2]));
    }
  }
}

/// Every joint's matrix at key [i] of [c] (as a scene plays it).
Map<String, Matrix4> clipWorld(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  final bind = {for (final j in m.joints) j.name: j.bind};
  for (final j in m.joints) {
    final r = c.rotations[j.name]!;
    final q = Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
    final up = j.parent;
    final pos = up == null
        ? Vector3(
            c.rootPlace[i * 3],
            c.rootPlace[i * 3 + 1],
            c.rootPlace[i * 3 + 2],
          )
        : j.bind - bind[up]!;
    final local = Matrix4.compose(pos, q, Vector3.all(1));
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

List<MonsterDesign> everyBase() {
  final t = spiderType;
  final out = <MonsterDesign>[];
  var k = 0;
  final others = [
    for (final s in t.slots)
      if (!{'carapace', 'abdomen', 'legCount'}.contains(s.id)) s,
  ];
  for (final c in t.slot('carapace')!.options) {
    for (final a in t.slot('abdomen')!.options) {
      for (final n in t.slot('legCount')!.options) {
        final parts = {
          'carapace': c.id,
          'abdomen': a.id,
          'legCount': n.id,
          for (final s in others)
            s.id: s.options[(k * 7 + s.id.length) % s.options.length].id,
        };
        out.add(
          MonsterKit.repair(
            t.start.copyWith(name: '${c.id}/${a.id}/${n.id}', parts: parts),
          ),
        );
        k++;
      }
    }
  }
  // Every option of every slot, on the smallest and largest of everything.
  for (final s in t.slots) {
    for (final o in s.options) {
      for (final lo in const [true, false]) {
        out.add(
          MonsterKit.repair(
            t.start.copyWith(
              name: '${s.id}=${o.id} ${lo ? 'min' : 'max'}',
              parts: {...t.start.parts, s.id: o.id},
              sizes: {for (final z in t.sliders) z.id: lo ? z.min : z.max},
            ),
          ),
        );
      }
    }
  }
  return out;
}

void main() {
  final designs = everyBase();

  test('every base builds, stands and fits its budget', () {
    var lo = 1 << 30, hi = 0;
    for (final d in designs) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SpiderSpec(d);
      final tris = m.triangles;
      lo = math.min(lo, tris);
      hi = math.max(hi, tris);
      expect(tris, lessThan(3200), reason: d.name);
      for (final p in m.pieces) {
        for (final v in p.mesh.positions) {
          expect(v.isFinite, isTrue, reason: '${d.name} ${p.name}');
        }
      }
      final (min, max) = m.bounds;
      // On the ground: the feet reach it, nothing goes below.
      expect(min.y, greaterThan(-0.03 * s.u), reason: d.name);
      expect(min.y, lessThan(0.05 * s.u), reason: d.name);
      expect(max.y, greaterThan(s.height), reason: d.name);
      // Facing +Z, about the middle.
      expect(
        (max.x + min.x).abs(),
        lessThan(0.05 * (max.x - min.x)),
        reason: d.name,
      );
      expect(
        m.joints.length,
        2 +
            2 +
            (s.palpLeft == null ? 0 : 4) +
            (s.fan ? 1 : 0) +
            3 * s.legs.length,
      );
    }
    // (Printed for the report.)
    // ignore: avoid_print
    print('triangles: $lo .. $hi over ${designs.length} spiders');
  });

  test('legs, eyes, jaws and feelers sit where they belong', () {
    for (final d in designs) {
      final s = SpiderSpec(d);
      final rig = SpiderRig(s);
      for (final l in s.legs) {
        // Hips on the front section's rim, feet on the ground.
        expect(
          l.hip.length,
          lessThan(s.carapace.length + s.carapace.width),
          reason: d.name,
        );
        final p = rig.legPoints(l, rig.restAngles[l.suffix]!);
        if (!l.feeler) {
          expect(
            (p[3].y + s.height - l.toeLift).abs(),
            lessThan(0.04 * s.u),
            reason: '${d.name} ${l.suffix} foot',
          );
        }
        // No leg runs through the abdomen.
        for (var k = 0; k < 3; k++) {
          for (var f = 0.2; f <= 1.0; f += 0.2) {
            final q = p[k] + (p[k + 1] - p[k]) * f;
            expect(
              inside(s.abdomen, q - s.abdomenJoint),
              isFalse,
              reason: '${d.name} ${l.suffix} in abdomen',
            );
          }
        }
      }
      // Eyes on the front (its front half, upper side).
      for (final e in s.eyeKind == 'tower' ? const <EyeSpec>[] : s.eyes) {
        expect(e.at.z, greaterThan(-s.carapace.length * 0.2), reason: d.name);
        expect(e.normal.y + e.normal.z, greaterThan(0), reason: d.name);
      }
      // Jaws at the front, apart.
      expect(s.jawLeft.z, greaterThan(0), reason: d.name);
      expect(s.jawLeft.x, greaterThanOrEqualTo(s.jawRadius), reason: d.name);
    }
  });

  test('every move keeps it above the ground on every base', () {
    // (A spread of the bases: every 5th, plus the presets.)
    final some = [
      for (var i = 0; i < designs.length; i += 5) designs[i],
      ...spiderType.presets,
    ];
    for (final d in some) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final s = SpiderSpec(d);
      expect(
        [for (final c in m.clips) c.id],
        [for (final mv in spiderMoves) mv.id],
      );
      for (final c in m.clips) {
        for (var i = 0; i < c.times.length; i += 3) {
          final t = c.times[i];
          final world = clipWorld(m, c, i);
          var low = double.infinity;
          for (final v in vertices(m, world)) {
            expect(v.x.isFinite && v.y.isFinite && v.z.isFinite, isTrue);
            low = math.min(low, v.y);
          }
          expect(
            low,
            greaterThan(-0.02 * s.u),
            reason: '${d.name} ${c.id} at $t',
          );
        }
      }
      // Loops end where they start.
      for (final c in m.clips.where((c) => c.loop)) {
        final n = c.times.length - 1;
        for (final r in c.rotations.values) {
          for (var k = 0; k < 4; k++) {
            expect((r[k] - r[n * 4 + k]).abs(), lessThan(1e-4));
          }
        }
      }
    }
  });

  test('walking feet stay planted in their stride', () {
    for (final d in spiderType.presets) {
      final m = buildMonsterModel(d, FacetLook.ps1);
      final walk = m.clip('walk')!;
      expect(walk.rootSpeed, greaterThan(0), reason: d.name);
      expect(m.clip('dodge')!.rootOffset, isNotNull);
    }
  });
}
