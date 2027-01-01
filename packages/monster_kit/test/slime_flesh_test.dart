// A slime's flesh (raw meat, a brain's folds, bare wet flesh), its raised
// veins and its maw, on every shape: within budget however much else it
// carries, its folds cut into it, no gap round the mouth, its teeth meeting at
// rest and its jaw opening, biting and staying off the ground, its veins
// beating, and all of it in the .glb.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:monster_kit/src/slime/flesh.dart';
import 'package:monster_kit/src/slime/veins.dart';

final _type = MonsterKit.of('slime')!;
final _shapes = [for (final o in _type.slot('shape')!.options) o.id];

MonsterDesign _slime(Map<String, String> parts, {double? end, String? like}) {
  final d = like == null
      ? _type.start
      : _type.presets.firstWhere((d) => d.name == like);
  return MonsterKit.repair(
    d.copyWith(
      parts: {...d.parts, ...parts},
      sizes: {
        ...d.sizes,
        if (end != null)
          for (final z in _type.sliders) z.id: z.min + (z.max - z.min) * end,
      },
    ),
  );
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

MonsterPiece _piece(MonsterModel m, String name) =>
    m.pieces.firstWhere((p) => p.name == name);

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

/// The corners of [p] on an edge only one face has (its rim).
Set<int> _rim(MonsterPiece p) {
  final pos = p.mesh.positions, idx = p.mesh.indices;
  final at = <(int, int, int), int>{};
  int place(int i) => at.putIfAbsent((
    (pos[i * 3] * 1e5).round(),
    (pos[i * 3 + 1] * 1e5).round(),
    (pos[i * 3 + 2] * 1e5).round(),
  ), () => i);
  final edges = <(int, int), int>{};
  for (var t = 0; t + 2 < idx.length; t += 3) {
    for (var c = 0; c < 3; c++) {
      final a = place(idx[t + c]), b = place(idx[t + (c + 1) % 3]);
      if (a == b) continue;
      edges.update(
        (math.min(a, b), math.max(a, b)),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
    }
  }
  return {
    for (final e in edges.entries)
      if (e.value == 1) ...[e.key.$1, e.key.$2],
  };
}

/// How far [p] stands out over the nearest of [mesh]'s faces (under 0: in it).
double _over(Mesh mesh, Vector3 p) {
  final pos = mesh.positions, idx = mesh.indices;
  Vector3 at(int i) => Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]);
  var near = 1e9, out = 0.0;
  for (var t = 0; t + 2 < idx.length; t += 3) {
    final a = at(idx[t]), b = at(idx[t + 1]), c = at(idx[t + 2]);
    final n = (b - a).cross(c - a);
    if (n.length < 1e-12) continue;
    n.normalize();
    final high = (p - a).dot(n);
    // (The place on it nearest: held inside its edges.)
    final on = p - n * high;
    var d = high.abs();
    for (final (x, y) in [(a, b), (b, c), (c, a)]) {
      final side = n.cross(y - x)..normalize();
      d = math.max(d, -(on - x).dot(side));
    }
    if (d < near) {
      near = d;
      out = high;
    }
  }
  return out;
}

/// How far the lower lip's middle is under the upper's, in the mouth's own
/// width, at key [i] of [c].
double _gape(MonsterModel m, SlimeSpec s, MonsterClip c, int i) {
  final world = _world(m, c, i), body = _piece(m, 'body');
  final pos = body.mesh.positions, got = _posed(m, world, body);
  final (_, hy) = s.mawHalf;
  int near(double y) {
    final (t, a) = s.mawAt(0, y);
    final p = s.point(t, a);
    var best = 0, d = 1e9;
    for (var q = 0; q < got.length; q++) {
      final far =
          (Vector3(pos[q * 3], pos[q * 3 + 1], pos[q * 3 + 2]) - p).length;
      if (far < d) {
        d = far;
        best = q;
      }
    }
    return best;
  }

  final top = near(hy), low = near(-hy);
  if (!s.mawLies) return (got[top].y - got[low].y) / s.mouthWidth;
  // (One that lies open opens along its back as much as up.)
  Vector3 rest(int q) => Vector3(pos[q * 3], pos[q * 3 + 1], pos[q * 3 + 2]);
  final way = (rest(top) - rest(low)).normalized();
  return (got[top] - got[low]).dot(way) / s.mawSize;
}

/// (SHAPE=tower: only that one.)
const _only = String.fromEnvironment('SHAPE');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const skins = ['meat', 'brain', 'raw'];

  test('on every shape, at every size, with everything else it can carry: '
      'within its budget', () {
    var n = 0;
    for (final shape in _shapes) {
      for (final skin in skins) {
        for (final end in const [null, 0.0, 1.0]) {
          // (Every other one loaded with all there is.)
          final full = n++ % 2 == 1;
          final d = _slime({
            'shape': shape,
            'surface': skin,
            'mouth': 'maw',
            'veins': 'raised',
            'eyes': const ['none', 'bloodshot', 'many', 'round'][n % 4],
            if (full) ...{
              'tendrils': 'many',
              'top': 'horns',
              'inside': 'meal',
              'digest': 'mixed',
              'base': const ['droplets', 'wetPool', 'pool'][n % 3],
              'elementParts': 'electricLights',
            },
          }, end: end);
          final m = buildMonsterModel(d, FacetLook.ps1);
          final why = '$shape $skin $end ${full ? 'full' : ''}';
          expect(m.triangles, lessThan(3200), reason: why);
          expect(m.bounds.$1.y, greaterThanOrEqualTo(-1e-6), reason: why);
          expect(_piece(m, 'mouth').mesh.triangleCount, greaterThan(300));
          expect(_piece(m, 'veins').mesh.triangleCount, greaterThan(20));
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 9)));

  test('a brain is folded, not painted so: grooves cut in all round it, a '
      'deep split down its middle', () {
    for (final shape in _shapes) {
      final s = SlimeSpec(
        _slime({
          'shape': shape,
          'surface': 'brain',
          'eyes': 'none',
          'mouth': 'none',
        }),
      );
      var deep = 0, out = 0;
      for (var i = 0; i < 400; i++) {
        final t = 0.15 + 0.7 * (i % 20) / 19, a = (i ~/ 20) * math.pi / 10;
        final b = s.bump(t, a);
        expect(b, inInclusiveRange(-s.fleshDeep - 1e-9, 1e-9));
        if (b < -0.5 * s.fleshDeep) deep++;
        if (b > -0.15 * s.fleshDeep) out++;
      }
      expect(deep, greaterThan(40), reason: shape);
      expect(out, greaterThan(120), reason: shape);
      expect(s.bump(0.5, 0), closeTo(-s.fleshDeep, 1e-6), reason: shape);
      expect(brainFold(Vector3(0, 0.6, 0.9)), 0);
    }
  });

  test('a maw is set in its skin with no gap, its lips one with it in every '
      'move', () {
    for (final shape in _shapes) {
      for (final skin in const ['smooth', 'raw']) {
        final m = buildMonsterModel(
          _slime({
            'shape': shape,
            'surface': skin,
            'mouth': 'maw',
            'eyes': 'none',
            'finish': 'solid',
          }),
          FacetLook.ps1,
        );
        final body = _piece(m, 'body'), mouth = _piece(m, 'mouth');
        final hole = _rim(body);
        // (Its hole is its only edge.)
        expect(hole.length, greaterThanOrEqualTo(16), reason: shape);
        for (final (id, key) in const [
          ('idle', 0),
          ('threat', 20),
          ('attack', 12),
          ('ko', 30),
        ]) {
          final c = m.clip(id)!;
          final world = _world(m, c, math.min(key, c.times.length - 1));
          final skinAt = _posed(m, world, body);
          final lips = _posed(m, world, mouth);
          for (final i in hole) {
            final near = [for (final p in lips) (p - skinAt[i]).length]
                .reduce(math.min);
            expect(
              near,
              lessThan(1e-4),
              reason: '$shape $skin $id: a gap of $near',
            );
          }
        }
      }
    }
  });

  test('no see-through hole in the skin of one with a maw: every edge shared, '
      'every face turned out; its mouth inside it and over the ground, in '
      'every move', () {
    for (final shape in _shapes) {
      if (_only.isNotEmpty && _only != shape) continue;
      for (final (skin, end) in const [
        ('raw', null),
        ('raw', 0.0),
        ('raw', 1.0),
        ('smooth', null),
      ]) {
        final m = buildMonsterModel(
          _slime({
            'shape': shape,
            'surface': skin,
            'mouth': 'maw',
            'eyes': 'round',
            'finish': 'solid',
          }, end: end),
          FacetLook.ps1,
        );
        final why = '$shape $skin $end';
        final body = _piece(m, 'body'), mouth = _piece(m, 'mouth');
        // Which corners are one place, over both pieces.
        final all = <Vector3>[
          for (final p in [body, mouth])
            for (var i = 0; i < p.mesh.positions.length; i += 3)
              Vector3(
                    p.mesh.positions[i],
                    p.mesh.positions[i + 1],
                    p.mesh.positions[i + 2],
                  ) +
                  m.joint(p.joint).bind,
        ];
        final count = body.mesh.positions.length ~/ 3;
        final cells = <(int, int, int), List<int>>{};
        final same = List.generate(all.length, (i) => i);
        for (var i = 0; i < all.length; i++) {
          final p = all[i];
          final x = (p.x * 1e3).floor(),
              y = (p.y * 1e3).floor(),
              z = (p.z * 1e3).floor();
          search:
          for (var a = x - 1; a <= x + 1; a++) {
            for (var b = y - 1; b <= y + 1; b++) {
              for (var c = z - 1; c <= z + 1; c++) {
                for (final j in cells[(a, b, c)] ?? const <int>[]) {
                  if ((p - all[j]).length < 2e-5) {
                    same[i] = j;
                    break search;
                  }
                }
              }
            }
          }
          if (same[i] == i) (cells[(x, y, z)] ??= []).add(i);
        }
        // Each edge, the way its face goes along it.
        Set<(int, int)> edges(Mesh mesh, int from) => {
          for (var i = 0; i < mesh.indices.length; i += 3)
            for (var q = 0; q < 3; q++)
              (
                same[from + mesh.indices[i + q]],
                same[from + mesh.indices[i + (q + 1) % 3]],
              ),
        }..removeWhere((e) => e.$1 == e.$2);
        // (Two faces going the same way along one edge: one is inside out.)
        final went = <(int, int)>{};
        for (final (mesh, from) in [(body.mesh, 0), (mouth.mesh, count)]) {
          for (var i = 0; i < mesh.indices.length; i += 3) {
            final t = [
              for (var q = 0; q < 3; q++) same[from + mesh.indices[i + q]],
            ];
            if (t.toSet().length < 3) continue;
            for (var q = 0; q < 3; q++) {
              expect(
                went.add((t[q], t[(q + 1) % 3])),
                isTrue,
                reason: '$why: inside out at ${all[t[q]]}',
              );
            }
          }
        }
        final skinEdges = edges(body.mesh, 0);
        final lips = edges(mouth.mesh, count);
        final lid = <(int, int)>[];
        for (final (a, b) in skinEdges) {
          if (skinEdges.contains((b, a))) continue;
          // (The next face turned the other way would leave it alone too.)
          expect(lips, contains((b, a)), reason: '$why: a hole at ${all[a]}');
          lid.add((b, a));
        }
        expect(lid.length, greaterThanOrEqualTo(16), reason: why);
        final corners = [
          for (var i = count; i < all.length; i++)
            if (same[i] == i) i,
        ];
        final wide = SlimeSpec(m.design).mouthWidth;
        for (final c in m.clips) {
          for (var f = 0; f < 5; f++) {
            final world = _world(m, c, (c.times.length - 1) * f ~/ 4);
            final at = [..._posed(m, world, body), ..._posed(m, world, mouth)];
            final when = '$why ${c.id} $f';
            // What is one place at rest is one place in every move.
            var apart = 0.0, low = 0.0;
            for (var i = 0; i < at.length; i++) {
              low = math.min(low, at[i].y);
              // (A tooth only touching the gum may leave it.)
              if (same[i] == i || i >= count && same[i] >= count) continue;
              apart = math.max(apart, (at[i] - at[same[i]]).length);
            }
            expect(apart, lessThan(2e-4), reason: when);
            expect(low, greaterThan(-0.004), reason: '$when: in the ground');
            // The skin, its mouth shut by a lid: what is out of it?
            final mid =
                lid.fold(Vector3.zero(), (v, e) => v + at[e.$1]) /
                lid.length.toDouble();
            final skinAt = <List<Vector3>>[
              for (var i = 0; i < body.mesh.indices.length; i += 3)
                [for (var q = 0; q < 3; q++) at[body.mesh.indices[i + q]]],
              for (final (a, b) in lid) [at[a], at[b], mid],
            ];
            final own = body.mesh.indices.length ~/ 3;
            var out = 0.0, stands = 0.0;
            for (final i in corners) {
              if (_within(skinAt, at[i])) continue;
              double near(Iterable<List<Vector3>> of) =>
                  of.map((t) => _far(at[i], t)).reduce(math.min);
              final skin = near(skinAt.take(own));
              final open = near(skinAt.skip(own));
              // (Out in front of the open mouth is not out through the skin.)
              open < skin
                  ? stands = math.max(stands, open)
                  : out = math.max(out, skin);
            }
            // (Or a millimetre, on the very smallest, a few centimetres across.)
            expect(
              out,
              lessThan(math.max(0.05 * wide, 0.0012)),
              reason: '$when: out of it',
            );
            expect(stands, lessThan(0.2 * wide), reason: '$when: sticks out');
          }
        }
      }
    }
  });

  test('its eyes stay round and whole in every move: no fold of its skin '
      'cuts one, and its lid goes down into the skin all round', () {
    var n = 0;
    for (final shape in _shapes) {
      for (final (kind, skin) in const [
        ('round', 'brain'),
        ('cyclops', 'meat'),
        ('many', 'raw'),
        ('many', 'brain'),
      ]) {
        final m = buildMonsterModel(
          _slime({
            'shape': shape,
            'surface': skin,
            'mouth': 'none',
            'eyes': kind,
            'finish': 'solid',
          }, end: const [null, 0.0, 1.0][n++ % 3]),
          FacetLook.ps1,
        );
        final why = '$shape $kind $skin';
        final body = _piece(m, 'body'), eyes = _piece(m, 'eyes');
        final uv = eyes.mesh.uvs, idx = eyes.mesh.indices;
        // Each eye: the corners its picture is on, its pupil first.
        bool ball(int i) {
          return uv[i * 2] * 128 > 63.9 && uv[i * 2 + 1] * 128 < 16;
        }

        final balls = <List<int>>[];
        for (var i = 0; i + 2 < idx.length; i += 3) {
          final t = [for (var q = 0; q < 3; q++) idx[i + q]];
          if (!t.every(ball)) continue;
          final on = balls.where((b) => t.any(b.contains)).toList();
          if (on.isEmpty) {
            balls.add(t.toList());
          } else {
            on.first.addAll(t.where((c) => !on.first.contains(c)));
          }
        }
        expect(balls, isNotEmpty, reason: why);
        for (final c in m.clips) {
          for (var f = 0; f < 5; f++) {
            final world = _world(m, c, (c.times.length - 1) * f ~/ 4);
            final skinAt = _posed(m, world, body);
            final at = _posed(m, world, eyes);
            final faces = [
              for (var i = 0; i < body.mesh.indices.length; i += 3)
                [for (var q = 0; q < 3; q++) skinAt[body.mesh.indices[i + q]]],
            ];
            expect(
              at.map((p) => p.y).reduce(math.min),
              greaterThan(0),
              reason: '$why ${c.id} $f',
            );
            for (final b in balls) {
              final mid = at[b.first];
              final far = [for (final i in b) (at[i] - mid).length];
              final r = far.reduce(math.max);
              var cut = 0.0;
              for (final i in b) {
                if (!_within(faces, at[i])) continue;
                cut = math.max(
                  cut,
                  faces.map((t) => _far(at[i], t)).reduce(math.min) / r,
                );
              }
              final rim = [
                for (final d in far)
                  if (d > 0.8 * r) d / r,
              ];
              final when = '$why ${c.id} $f';
              // (As deep as its lid stands over it.)
              expect(cut, lessThan(0.12), reason: when);
              expect(rim.reduce(math.min), greaterThan(0.98), reason: when);
            }
          }
        }
      }
    }
  });

  test('its mouth opens wide in a threat, and bites: wide before the blow, '
      'shut on it', () {
    for (final shape in _shapes) {
      final d = _slime({'shape': shape, 'mouth': 'maw', 'eyes': 'none'});
      final m = buildMonsterModel(d, FacetLook.ps1), s = SlimeSpec(d);
      final rest = _gape(m, s, m.clip('idle')!, 0);
      double at(String id, double share) {
        final c = m.clip(id)!;
        return _gape(m, s, c, (share * (c.times.length - 1)).round());
      }

      final wide = at('threat', 0.5);
      // (Each in its own proportion: a puddle's mouth lies on a slope.)
      expect(wide, greaterThan(rest * 1.3), reason: shape);
      expect(at('threat', 0), lessThan(wide - 0.1), reason: shape);
      final hit = m.clip('attack')!.events.single;
      expect((hit.$2, hit.$3), ('hit', 'mouth'));
      final blow = hit.$1 / m.clip('attack')!.duration;
      expect(at('attack', 0.33), greaterThan(rest * 1.3), reason: shape);
      expect(at('attack', blow), lessThan(rest - 0.2), reason: shape);
      expect(at('attack', 1), closeTo(rest, 0.05), reason: shape);
    }
  });

  test('its veins lie half in the skin as it is cut, and run on over its top '
      'edge', () {
    for (final shape in _shapes) {
      for (final skin in const ['meat', 'brain', 'smooth']) {
        final d = _slime({
          'shape': shape,
          'surface': skin,
          'veins': 'raised',
          'eyes': 'none',
          'mouth': 'none',
          'finish': 'solid',
        });
        final m = buildMonsterModel(d, FacetLook.ps1), s = SlimeSpec(d);
        final body = _piece(m, 'body').mesh, veins = _piece(m, 'veins').mesh;
        final thick = s.veinList
            .expand((v) => v.radii)
            .reduce((a, b) => math.max(a, b));
        // How far each corner stands out of the skin it is over.
        var out = 0.0, over = 0, under = 0;
        for (var i = 0; i < veins.positions.length; i += 3) {
          final p = Vector3(
            veins.positions[i],
            veins.positions[i + 1],
            veins.positions[i + 2],
          );
          final high = _over(body, p);
          out = math.max(out, high);
          high > 0.1 * thick ? over++ : 0;
          high < 0.02 * thick ? under++ : 0;
        }
        final why = '$shape $skin $out of $thick';
        expect(out, lessThan(1.9 * thick), reason: why);
        expect(out, greaterThan(0.3 * thick), reason: why);
        expect(over, greaterThan(20), reason: why);
        expect(under, greaterThan(20), reason: why);
        // (And so they do melted flat: no further out of it than standing.)
        if (skin == 'meat') {
          final ko = m.clip('ko')!;
          final world = _world(m, ko, ko.times.length - 1);
          final flat = _posed(m, world, _piece(m, 'body'));
          final down = Mesh(
            positions: Float32List.fromList([
              for (final p in flat) ...[p.x, p.y, p.z],
            ]),
            normals: body.normals,
            uvs: body.uvs,
            indices: body.indices,
          );
          for (final p in _posed(m, world, _piece(m, 'veins'))) {
            expect(_over(down, p).abs(), lessThan(2.2 * thick), reason: why);
          }
        }
        // (Up over the edge: some reach in across its top.)
        final tops = [for (final v in s.veinList) s.skinV(v.places.last.$1)];
        expect(tops.reduce(math.min), lessThan(0.2), reason: why);
      }
    }
  });

  test('no seam of fat lies on meat as a wide bare patch, on any shape', () {
    for (final shape in _shapes) {
      for (final end in const [null, 0.0, 1.0]) {
        final s = SlimeSpec(
          _slime({'shape': shape, 'surface': 'meat'}, end: end),
        );
        // (By the skin's own size: a disc of fat, half as wide again as the
        // widest seam.)
        const wide = 0.16;
        for (var i = 0; i < 1600; i++) {
          final v = 0.03 + 0.94 * (i % 40) / 39;
          final t = s.skinT(v), a = (i ~/ 40) / 40 * 2 * math.pi - math.pi;
          final p = s.fleshAt(t, a);
          final (e1, e2) = s.skinWays(t, a);
          if (muscleOn(p, e1, e2).gap > 0.05) continue;
          var fat = 0;
          for (var q = 0; q < 12; q++) {
            final g = q * math.pi / 6;
            final at =
                p + e1 * (wide * math.cos(g)) + e2 * (wide * math.sin(g));
            if (muscleOn(at, e1, e2).gap < 0.09) fat++;
          }
          expect(fat, lessThan(10), reason: '$shape $end at $t $a');
        }
      }
    }
  });

  test('a thick wet pool: thick by the slime, nothing at its rim, lying on '
      'the ground; the plain one is as it was', () {
    for (final shape in _shapes) {
      final d = _slime({'shape': shape, 'base': 'wetPool'});
      final m = buildMonsterModel(d, FacetLook.ps1), s = SlimeSpec(d);
      final pos = _piece(m, 'body').mesh.positions;
      var rim = 0, high = 0.0;
      for (var i = 0; i < pos.length; i += 3) {
        final a = math.atan2(pos[i], pos[i + 2] - s.centre(0).z);
        final r = math.sqrt(
          pos[i] * pos[i] + math.pow(pos[i + 2] - s.centre(0).z, 2),
        );
        final foot = s.radiusAt(0, a);
        if (pos[i + 1] > 0.05 * s.u || r < foot * 1.02) continue;
        high = math.max(high, pos[i + 1]);
        if (pos[i + 1] < 0.002 * s.u && r > foot * 1.03) rim++;
      }
      expect(rim, greaterThanOrEqualTo(8), reason: shape);
      expect(
        high,
        greaterThan(0.005 * math.min(s.u, 2 * s.radius)),
        reason: shape,
      );
    }
  });

  test('its veins beat in every move: each swells and settles, one after '
      'another, and a loop closes', () {
    for (final shape in _shapes) {
      final d = _slime({
        'shape': shape,
        'veins': 'raised',
        'eyes': 'none',
        'mouth': 'none',
      });
      final s = SlimeSpec(d), m = buildMonsterModel(d, FacetLook.ps1);
      final joints = beatJoints(s);
      expect(joints.length, greaterThanOrEqualTo(4), reason: shape);
      expect(m.facts['veinJoints'], joints);
      for (final c in m.clips) {
        final most = <int>[];
        for (final j in joints) {
          final z = c.scales[j]!;
          var hi = 0.0, lo = 9.0, at = 0;
          for (var i = 0; i < c.times.length; i++) {
            if (z[i * 3] > hi) {
              hi = z[i * 3];
              at = i;
            }
            lo = math.min(lo, z[i * 3]);
          }
          most.add(at);
          expect(hi, inInclusiveRange(1.3, 1.7), reason: '$shape ${c.id} $j');
          expect(lo, inInclusiveRange(0.999, 1.1), reason: '${c.id} $j');
          if (c.loop) {
            expect(z.last, closeTo(z[2], 1e-5), reason: '$shape ${c.id}');
          }
        }
        expect(most.toSet().length, greaterThan(1), reason: c.id);
      }
      // (None on a slime without.)
      expect(
        buildMonsterModel(
          _slime({'shape': shape}),
          FacetLook.ps1,
        ).joints.where((j) => j.name.startsWith('pulse')),
        isEmpty,
      );
    }
  });

  test('.glb: the jaw and the veins move in it, all its triangles and colours '
      'there', () async {
    for (final (name, parts) in const [
      ('Meat Cube', <String, String>{}),
      ('Brain Cube', <String, String>{}),
      ('Mouth Cube', <String, String>{}),
      ('Mouth Cube', {'surface': 'meat', 'veins': 'raised', 'shape': 'tower'}),
    ]) {
      final d = _slime(parts, like: name);
      final m = buildMonsterModel(d, FacetLook.ps1);
      final glb = exportMonsterGlb(m), json = glbJson(glb)!;
      final names = [for (final n in json['nodes'] as List) (n as Map)['name']];
      final moving = <String, Set<(Object?, Object?)>>{
        for (final a in (json['animations'] as List).cast<Map>())
          a['name'] as String: {
            for (final c in (a['channels'] as List).cast<Map>())
              (
                names[(c['target'] as Map)['node'] as int],
                (c['target'] as Map)['path'],
              ),
          },
      };
      final s = SlimeSpec(d);
      for (final e in moving.entries) {
        for (final j in beatJoints(s)) {
          expect(e.value, contains((j, 'scale')), reason: '$name ${e.key}');
          expect(e.value, contains((j, 'translation')), reason: e.key);
        }
        if (s.maw) {
          expect(e.value, contains(('jaw', 'translation')), reason: e.key);
          expect(e.value, contains(('jaw', 'scale')), reason: e.key);
        }
      }
      final g = await loadGltfModel(glb, name: name);
      expect(g.animations.keys.toSet(), {for (final c in m.clips) c.id});
      var tris = 0;
      void count(Node n) {
        if (!n.visible) return;
        tris += n.mesh?.triangleCount ?? 0;
        n.children.forEach(count);
      }

      count(g.node);
      expect(tris, m.triangles, reason: name);
      final extras = json['extras'] as Map, game = extras['game'] as Map?;
      expect('${game ?? extras}', contains(s.surface), reason: name);
      if (s.maw) expect(m.facts['maw'], isTrue);
    }
  });
}
