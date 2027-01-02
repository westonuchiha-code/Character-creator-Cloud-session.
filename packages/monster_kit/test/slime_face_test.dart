// What the older slimes' faces are held to: an eye clear of the mouth, and a
// mouth that opens on its skin, in every move.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

/// The eyeballs of an eyes piece: each one's corners, its pupil first.
List<List<int>> ballsOf(MonsterPiece eyes) {
  final uv = eyes.mesh.uvs, idx = eyes.mesh.indices, p = eyes.mesh.positions;
  bool ball(int i) => uv[i * 2] * 128 > 63.9 && uv[i * 2 + 1] * 128 < 16;
  (int, int, int) at(int i) => (
    (p[i * 3] * 1e5).round(),
    (p[i * 3 + 1] * 1e5).round(),
    (p[i * 3 + 2] * 1e5).round(),
  );
  final balls = <(List<int>, Set<(int, int, int)>)>[];
  for (var i = 0; i + 2 < idx.length; i += 3) {
    final t = [for (var q = 0; q < 3; q++) idx[i + q]];
    if (!t.every(ball)) continue;
    final on = balls.where((b) => t.any((c) => b.$2.contains(at(c)))).toList();
    final into = on.firstOrNull ?? (<int>[], <(int, int, int)>{});
    if (on.isEmpty) balls.add(into);
    for (final b in on.skip(1)) {
      into.$1.addAll(b.$1);
      into.$2.addAll(b.$2);
      balls.remove(b);
    }
    for (final c in t) {
      if (!into.$1.contains(c)) into.$1.add(c);
      into.$2.add(at(c));
    }
  }
  // (Its pupil's middle is its picture's.)
  double out(int i) {
    final u = uv[i * 2] * 128 % 16 - 8, v = uv[i * 2 + 1] * 128 - 8;
    return u * u + v * v;
  }

  return [
    for (final b in balls) b.$1..sort((a, b) => out(a).compareTo(out(b))),
  ];
}

/// How far into an eye (a share of its half width) the mouth comes, seen along
/// the eye's own way out.
double overlap(
  MonsterPiece eyes,
  List<Vector3> eyeAt,
  MonsterPiece mouth,
  List<Vector3> mouthAt, {
  List<List<Vector3>>? body,
}) {
  var worst = 0.0;
  for (final b in ballsOf(eyes)) {
    final mid = eyeAt[b.first];
    final rim = [for (final i in b) (eyeAt[i] - mid).length].reduce(math.max);
    final out = Vector3.zero();
    final far = [
      for (final i in b)
        if ((eyeAt[i] - mid).length > 0.8 * rim) i,
    ];
    final c =
        far.fold(Vector3.zero(), (s, i) => s + eyeAt[i]) /
        far.length.toDouble();
    out.setFrom((mid - c).normalized());
    final r = [for (final i in far) (eyeAt[i] - c).length].reduce(math.max);
    final idx = mouth.mesh.indices;
    Vector3 flat(Vector3 p) => p - c - out * (p - c).dot(out);
    for (var i = 0; i + 2 < idx.length; i += 3) {
      final t = [for (var q = 0; q < 3; q++) mouthAt[idx[i + q]]];
      if (t.every((p) => ((p - c).dot(out)).abs() > r)) continue;
      if (body == null && t.every((p) => (p - c).dot(out) < -0.6 * r)) continue;
      final d = _far(Vector3.zero(), [for (final p in t) flat(p)]);
      final v = math.max(0.0, 1 - d / r);
      // (A big mouth's throat runs on in the body, behind it.)
      if (v > worst &&
          body != null &&
          _within(body, (t[0] + t[1] + t[2]) / 3) &&
          !_over(c, out, r, idx, mouthAt)) {
        continue;
      }
      worst = math.max(worst, v);
    }
  }
  return worst;
}

/// Whether an eye at [c] is over an open mouth: nearly all it looks away from
/// is the mouth.
bool _over(Vector3 c, Vector3 out, double r, List<int> idx, List<Vector3> at) {
  for (var i = 0; i + 2 < idx.length; i += 3) {
    final t = [for (var q = 0; q < 3; q++) at[idx[i + q]] - c];
    final n = (t[1] - t[0]).cross(t[2] - t[0]);
    // (Seen from it, straight in, facing it.)
    if (n.dot(out) <= 0) continue;
    final k = t[0].dot(n) / out.dot(n);
    if (k > 0.3 * r || k < -2 * r) continue;
    final p = out * k;
    var on = true;
    for (var q = 0; q < 3 && on; q++) {
      on = (t[(q + 1) % 3] - t[q]).cross(p - t[q]).dot(n) >= 0;
    }
    if (on) return true;
  }
  return false;
}

/// Whether [p] is inside the closed skin [faces]: how much of the way round it
/// they take up.
bool _within(List<List<Vector3>> faces, Vector3 p) {
  var sum = 0.0;
  for (final f in faces) {
    final a = f[0] - p, b = f[1] - p, c = f[2] - p;
    final la = a.length, lb = b.length, lc = c.length;
    sum += math.atan2(
      a.dot(b.cross(c)),
      la * lb * lc + a.dot(b) * lc + b.dot(c) * la + c.dot(a) * lb,
    );
  }
  return sum.abs() > math.pi;
}

/// How far [p] is from the face [t].
double _far(Vector3 p, List<Vector3> t) {
  final n = (t[1] - t[0]).cross(t[2] - t[0]);
  if (n.length > 1e-12) {
    var on = true;
    for (var q = 0; q < 3 && on; q++) {
      final a = t[q], b = t[(q + 1) % 3];
      on = (b - a).cross(p - a).dot(n) >= 0;
    }
    if (on) return (p - t[0]).dot(n).abs() / n.length;
  }
  var d = double.infinity;
  for (var q = 0; q < 3; q++) {
    final a = t[q], way = t[(q + 1) % 3] - a;
    final k = way.length2 < 1e-16
        ? 0.0
        : ((p - a).dot(way) / way.length2).clamp(0.0, 1.0);
    d = math.min(d, (p - a - way * k).length);
  }
  return d;
}

Map<String, Matrix4> _world(MonsterModel m, MonsterClip c, int i) {
  final out = <String, Matrix4>{};
  Vector3 three(Float32List f) => Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]);
  for (final j in m.joints) {
    final r = c.rotations[j.name]!, up = j.parent;
    final moved = c.places[j.name], size = c.scales[j.name];
    final local = Matrix4.compose(
      up == null
          ? three(c.rootPlace)
          : (moved != null ? three(moved) : j.bind - m.joint(up).bind),
      Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]),
      size == null ? Vector3.all(1) : three(size),
    );
    out[j.name] = up == null ? local : out[up]! * local;
  }
  return out;
}

List<Vector3> _posed(
  MonsterModel m,
  Map<String, Matrix4> world,
  MonsterPiece p,
) {
  final pos = p.mesh.positions, skin = p.skin!;
  final at = m.joint(p.joint).bind;
  return [
    for (var i = 0; i + 2 < pos.length; i += 3)
      [
        for (var q = 0; q < 4; q++)
          if (skin.weight[i ~/ 3 * 4 + q] > 0)
            world[skin.joints[skin.index[i ~/ 3 * 4 + q]]]!.transformed3(
                  Vector3(pos[i], pos[i + 1], pos[i + 2]) +
                      at -
                      m.joint(skin.joints[skin.index[i ~/ 3 * 4 + q]]).bind,
                ) *
                skin.weight[i ~/ 3 * 4 + q],
      ].reduce((a, b) => a + b),
  ];
}

final _type = MonsterKit.of('slime')!;
const _ends = [null, 0.0, 1.0];

/// (SHAPE=puddle: only that one.)
const _only = String.fromEnvironment('SHAPE');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final shapes = [for (final o in _type.slot('shape')!.options) o.id];

  MonsterModel slime(Map<String, String> parts, double? end) {
    final d = _type.start;
    return buildMonsterModel(
      MonsterKit.repair(
        d.copyWith(
          parts: {...d.parts, 'finish': 'solid', ...parts},
          sizes: {
            ...d.sizes,
            if (end != null)
              for (final z in _type.sliders)
                z.id: z.min + (z.max - z.min) * end,
          },
        ),
      ),
      FacetLook.ps1,
    );
  }

  MonsterPiece piece(MonsterModel m, String name) =>
      m.pieces.firstWhere((p) => p.name == name);

  test('no eye is where the mouth comes, in any move', () {
    var n = 0;
    final met = <String, String>{};
    for (final shape in shapes) {
      for (final eyes in const ['many', 'round', 'cyclops']) {
        for (final mouth in const ['fanged', 'gape', 'smile', 'maw']) {
          final end = _ends[(n++ + n ~/ 3) % 3];
          final m = slime({'shape': shape, 'mouth': mouth, 'eyes': eyes}, end);
          final e = piece(m, 'eyes'), l = piece(m, 'mouth');
          final b = piece(m, 'body');
          final why = '$shape $eyes $mouth $end';
          expect(
            ballsOf(e).length,
            // (As many as have room on it.)
            eyes == 'many'
                ? inInclusiveRange(4, 11)
                : const {'round': 2, 'cyclops': 1}[eyes],
            reason: why,
          );
          for (final c in m.clips) {
            for (var f = 0; f < 6; f++) {
              final w = _world(m, c, (c.times.length - 1) * f ~/ 5);
              final at = mouth == 'maw' ? _posed(m, w, b) : null;
              final o = overlap(
                e,
                _posed(m, w, e),
                l,
                _posed(m, w, l),
                body: at == null
                    ? null
                    : [
                        for (var i = 0; i < b.mesh.indices.length; i += 3)
                          [
                            for (var q = 0; q < 3; q++)
                              at[b.mesh.indices[i + q]],
                          ],
                      ],
              );
              if (o >= 0.02) {
                met[why] =
                    '${met[why] ?? ''} ${c.id} $f ${o.toStringAsFixed(2)}';
              }
            }
          }
        }
      }
    }
    expect(met, isEmpty);
  });

  test('an open mouth is on its skin in every move: none of the skin comes '
      'over it, and its jaw never goes past the body or the floor', () {
    final met = <String>[];
    var n = 0;
    for (final shape in shapes) {
      for (final mouth in const ['fanged', 'gape', 'small']) {
        final end = _ends[(n++ + n ~/ 3) % 3];
        if (_only.isNotEmpty && _only != shape) continue;
        final m = slime({'shape': shape, 'mouth': mouth, 'eyes': 'round'}, end);
        final b = piece(m, 'body'), l = piece(m, 'mouth');
        final why = '$shape $mouth $end';
        final p0 = b.mesh.positions, q0 = l.mesh.positions;
        List<List<Vector3>> faces(List<Vector3> at) => [
          for (var i = 0; i < b.mesh.indices.length; i += 3)
            [for (var q = 0; q < 3; q++) at[b.mesh.indices[i + q]]],
        ];
        Vector3 at(List<double> p, int i) =>
            Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
        final rest = faces([
          for (var i = 0; i < p0.length ~/ 3; i++) at(p0, i),
        ]);
        // (All but the hollow behind it: that alone lies under the skin's true
        // round, which the skin's flat faces cut across.)
        final sp = SlimeSpec(m.design);
        bool under0(int i) {
          final p = at(q0, i), t = p.y / sp.height;
          final c = sp.centre(t), x = p.x - c.x, z = p.z - c.z;
          return math.sqrt(x * x + z * z) < sp.radiusAt(t, math.atan2(x, z));
        }

        final own = <List<int>>[], hollow = <List<int>>[];
        for (var i = 0; i < l.mesh.indices.length; i += 3) {
          final t = [for (var q = 0; q < 3; q++) l.mesh.indices[i + q]];
          (t.every(under0) ? hollow : own).add(t);
        }
        expect(hollow.length, 18, reason: '$why: its one back wall');
        final wide = [for (var i = 0; i < q0.length; i += 3) q0[i]];
        final size = wide.reduce(math.max) - wide.reduce(math.min);
        // (Its lips, where they lie on the skin: a little over it, as it is
        // painted on.)
        final lie = {
          for (final i in {for (final t in own) ...t})
            i: rest.map((f) => _far(at(q0, i), f)).reduce(math.min),
        };
        final over = lie.values.reduce(math.min);
        final edge = [
          for (final e in lie.entries)
            if (e.value < over + 0.1 * size) e.key,
        ];
        expect(edge.length, greaterThan(8), reason: why);
        for (final c in m.clips) {
          for (var f = 0; f < 6; f++) {
            final w = _world(m, c, (c.times.length - 1) * f ~/ 5);
            final skin = faces(_posed(m, w, b)), lips = _posed(m, w, l);
            var under = 0.0, off = 0.0;
            final low = lips.map((p) => p.y).reduce(math.min);
            for (final t in own) {
              final p = (lips[t[0]] + lips[t[1]] + lips[t[2]]) / 3;
              final d = skin.map((f) => _far(p, f)).reduce(math.min) / size;
              if (_within(skin, p)) under = math.max(under, d);
            }
            for (final i in edge) {
              if (_within(skin, lips[i])) continue;
              off = math.max(
                off,
                (skin.map((f) => _far(lips[i], f)).reduce(math.min) - over) /
                    size,
              );
            }
            final when = '$why ${c.id} $f';
            // (A puddle thrown out flat in a lash dips there.)
            if (under >= (shape == 'puddle' ? 0.12 : 0.03)) {
              met.add('$when: skin over it ${under.toStringAsFixed(3)}');
            }
            if (off >= 0.35) {
              met.add('$when: off the skin ${off.toStringAsFixed(3)}');
            }
            if (low <= 0) {
              met.add('$when: in the floor ${low.toStringAsFixed(3)}');
            }
          }
        }
      }
    }
    expect(met, isEmpty);
  });
}
