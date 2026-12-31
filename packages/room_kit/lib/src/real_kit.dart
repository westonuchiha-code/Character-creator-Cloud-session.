/// What the realistic style's things ([ObjectStyle.realistic]) are built
/// with: blocks with worn edges, skins through rounded outlines, turned
/// and bent pieces, stuffed ones and drawn pictures, each in a colour and
/// a stuff ([RealStuff]: the realistic look's photo textures, in either
/// look of a room).
///
/// Everything is in the object's space: metres, standing on y = 0, its
/// front to +z. Where a solid piece runs into another, what is hidden is
/// cut away ([RealKit.done]); a layer over a surface stands 2 mm or more
/// off it (docs/MODEL_RULES.md).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'real_carve.dart';
import 'realistic_look.dart' show RealStuff, realNoise;
import 'round_normals.dart';

/// Outlines never cut coarser or finer than their maker asks; big flat
/// faces are cut to pieces of about this (metres), so they sort well and
/// take the shade where things meet.
const _cell = 0.42;

class _Soup {
  final p = <double>[], uv = <double>[];

  /// Of each triangle.
  final piece = <CarvePiece>[];
}

/// Collects a thing's pieces and hands them to a [ShapeKit] ([done]).
class RealKit {
  RealKit(this.k);
  final ShapeKit k;
  final _soups = <(String, int, String, String, bool), _Soup>{};

  /// The group what follows is part of (`body`, `glow`, `clear` or a
  /// moving part's name), whether it glows, and the states it is there
  /// in (null: every one).
  String group = 'body';
  bool lit = false;
  Set<String>? states;

  /// What [make] builds, as part of [group].
  void as(
    String group,
    void Function() make, {
    bool lit = false,
    Set<String>? states,
  }) {
    final was = (this.group, this.lit, this.states);
    this
      ..group = group
      ..lit = lit
      ..states = states;
    make();
    this
      ..group = was.$1
      ..lit = was.$2
      ..states = was.$3;
  }

  final _states = <String, Set<String>?>{};

  /// What is being built now, null between pieces; and whether its own
  /// faces are its hull.
  CarvePiece? _piece;
  var _hull = false;

  /// What [make] builds is one piece, [solid] or not (see-through things
  /// and shades never are: what is in them shows).
  void _one(bool solid, void Function() make) {
    if (_piece != null) return make();
    _piece = CarvePiece(_goes)..welded = _welded;
    _hull = solid && group != 'clear';
    make();
    _piece = null;
    _hull = false;
  }

  /// What [make] builds face by face is one solid piece, closed all
  /// round (or as good as: a leaf).
  void solid(void Function() make) => _one(true, make);

  /// What [make] builds are wires welded to each other ([CarvePiece]).
  void welded(void Function() make) {
    final was = _welded;
    _welded = true;
    make();
    _welded = was;
  }

  var _welded = false;

  /// What is always seen together with what is built now: the whole
  /// still thing, or a moving part; and in which states.
  (String, String) get _goes => (
    const {'body', 'glow', 'clear'}.contains(group) ? 'body' : group,
    states == null ? '' : ([...states!]..sort()).join('+'),
  );

  /// A triangle, counter-clockwise from outside, its picture's
  /// coordinates [ua], [ub], [uc].
  void tri(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    int colour,
    String tex, [
    (double, double)? ua,
    (double, double)? ub,
    (double, double)? uc,
  ]) {
    final n = (b - a).cross(c - a);
    if (n.length < 1e-9) return;
    final key = states == null ? '' : ([...states!]..sort()).join('+');
    _states[key] = states;
    final s = _soups[(group, colour, tex, key, lit)] ??= _Soup();
    final piece = _piece ?? CarvePiece(_goes);
    s.piece.add(piece);
    if (_hull) piece.hull.add([a, b, c]);
    final ax = n.x.abs(), ay = n.y.abs(), az = n.z.abs();
    final m = _metres[tex] ?? 1;
    (double, double) flat(Vector3 v) => ay >= ax && ay >= az
        ? (v.x / m, v.z / m)
        : (ax >= az ? (v.z / m, -v.y / m) : (v.x / m, -v.y / m));
    for (final (v, u) in [(a, ua), (b, ub), (c, uc)]) {
      s.p.addAll([v.x, v.y, v.z]);
      final (x, y) = u ?? flat(v);
      s.uv.addAll([x, y]);
    }
  }

  static final _metres = {
    for (final s in RealStuff.values) s.texture: s.metres,
    're_sweets': 0.16,
  };

  /// A four-sided face, counter-clockwise from outside.
  void quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d, int colour, String t) {
    // (Along the shorter diagonal.)
    if ((a - c).length2 <= (b - d).length2) {
      tri(a, b, c, colour, t);
      tri(a, c, d, colour, t);
    } else {
      tri(a, b, d, colour, t);
      tri(b, c, d, colour, t);
    }
  }

  /// Drawn picture [tex] on the flat face from [a] (its bottom left) to
  /// [b] (bottom right), [c] (top right) and [d]; [part]: how much of it
  /// (left, top, right, bottom, 0..1).
  void picture(
    String tex,
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d, {
    int colour = 0xFFFFFFFF,
    (double, double, double, double) part = (0, 0, 1, 1),
    int cut = 1,
  }) {
    final (l, t, r, bo) = part;
    Vector3 at(double u, double v) =>
        (a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v;
    (double, double) uv(double u, double v) =>
        (l + (r - l) * u, bo + (t - bo) * v);
    for (var i = 0; i < cut; i++) {
      for (var j = 0; j < cut; j++) {
        final u0 = i / cut,
            u1 = (i + 1) / cut,
            v0 = j / cut,
            v1 = (j + 1) / cut;
        tri(
          at(u0, v0),
          at(u1, v0),
          at(u1, v1),
          colour,
          tex,
          uv(u0, v0),
          uv(u1, v0),
          uv(u1, v1),
        );
        tri(
          at(u0, v0),
          at(u1, v1),
          at(u0, v1),
          colour,
          tex,
          uv(u0, v0),
          uv(u1, v1),
          uv(u0, v1),
        );
      }
    }
  }

  /// Picture [tex] facing +z from ([x0], [y0]) to ([x1], [y1]).
  void pictureZ(
    String tex,
    double x0,
    double y0,
    double x1,
    double y1,
    double z, {
    int colour = 0xFFFFFFFF,
    (double, double, double, double) part = (0, 0, 1, 1),
  }) => picture(
    tex,
    Vector3(x0, y0, z),
    Vector3(x1, y0, z),
    Vector3(x1, y1, z),
    Vector3(x0, y1, z),
    colour: colour,
    part: part,
  );

  /// A skin through [loops], each a closed outline of as many points,
  /// counter-clockwise seen from where they lead; [first] and [last]
  /// close its ends.
  void loft(
    List<List<Vector3>> loops,
    int colour,
    String tex, {
    bool first = false,
    bool last = false,
    bool? solid,
  }) => _one(solid ?? (first || last), () {
    // (An end left open is in something: closed for its hull.)
    if (_hull) {
      for (final l in [
        if (!first) loops.first.reversed.toList(),
        if (!last) loops.last,
      ]) {
        final c = l.fold(Vector3.zero(), (s, v) => s + v) * (1 / l.length);
        for (var j = 0; j < l.length; j++) {
          _piece!.hull.add([c, l[j], l[(j + 1) % l.length]]);
        }
      }
    }
    final n = loops.first.length;
    for (var i = 0; i + 1 < loops.length; i++) {
      final a = loops[i], b = loops[i + 1];
      for (var j = 0; j < n; j++) {
        final j1 = (j + 1) % n;
        quad(a[j], a[j1], b[j1], b[j], colour, tex);
      }
    }
    void cap(List<Vector3> l) {
      final c = l.fold(Vector3.zero(), (s, v) => s + v) * (1 / l.length);
      // (A big one has a ring inside it: the shade at its edge stays
      // there.)
      if ((l.first - c).length > 0.25) {
        final inner = [for (final v in l) c + (v - c) * 0.72];
        for (var j = 0; j < l.length; j++) {
          final j1 = (j + 1) % l.length;
          quad(l[j], l[j1], inner[j1], inner[j], colour, tex);
        }
        l = inner;
      }
      for (var j = 0; j < l.length; j++) {
        tri(c, l[j], l[(j + 1) % l.length], colour, tex);
      }
    }

    if (first) cap(loops.first.reversed.toList());
    if (last) cap(loops.last);
  });

  /// A block from ([x0], [y0], [z0]) to ([x1], [y1], [z1]) with its edges
  /// worn [r] metres off; [but]: the faces left out (`x-`, `x+`, `y-`,
  /// `y+`, `z-`, `z+`: hidden ones, or where something is set in).
  void block(
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
    int colour,
    String tex, {
    double r = 0.006,
    Set<String> but = const {},
    double cell = _cell,
  }) => _one(but.isEmpty, () {
    // (A face left out is set into something: closed for its hull. One
    // open in front only is a cabinet, seen into.)
    if (but.isNotEmpty &&
        group != 'clear' &&
        !(but.contains('z+') && !but.contains('z-'))) {
      double e(int a, String to) =>
          but.contains('${'xyz'[a]}$to') ? 0 : math.min(r * 0.3, 0.002);
      _box(
        _piece!.hull,
        Vector3(x0 + e(0, '-'), y0 + e(1, '-'), z0 + e(2, '-')),
        Vector3(x1 - e(0, '+'), y1 - e(1, '+'), z1 - e(2, '+')),
      );
    }
    r = math.min(r, math.min(x1 - x0, math.min(y1 - y0, z1 - z0)) * 0.45);
    final lo = [x0, y0, z0], hi = [x1, y1, z1];
    // (Where each way is cut, inside its worn edges. Beside a face left
    // out it runs to the very end.)
    final cuts = <List<double>>[];
    for (var a = 0; a < 3; a++) {
      final s = lo[a] + (but.contains('${'xyz'[a]}-') ? 0 : r);
      final e = hi[a] - (but.contains('${'xyz'[a]}+') ? 0 : r);
      final n = math.max(1, ((e - s) / cell).ceil());
      cuts.add([for (var i = 0; i <= n; i++) s + (e - s) * i / n]);
    }
    Vector3 v(int a, double p, int b, double q, int c, double s) {
      final o = [0.0, 0.0, 0.0];
      o[a] = p;
      o[b] = q;
      o[c] = s;
      return Vector3(o[0], o[1], o[2]);
    }

    void face(List<Vector3> q, Vector3 out) {
      final n = (q[1] - q[0]).cross(q[2] - q[0]);
      final f = n.dot(out) < 0 ? q.reversed.toList() : q;
      f.length == 3
          ? tri(f[0], f[1], f[2], colour, tex)
          : quad(f[0], f[1], f[2], f[3], colour, tex);
    }

    bool there(int a, bool up) => !but.contains('${'xyz'[a]}${up ? '+' : '-'}');
    double end(int a, bool up) => up ? hi[a] : lo[a];
    double inner(int a, bool up) => up ? cuts[a].last : cuts[a].first;
    for (var a = 0; a < 3; a++) {
      final b = (a + 1) % 3, c = (a + 2) % 3;
      for (final up in [false, true]) {
        if (!there(a, up)) continue;
        final p = end(a, up), out = v(a, up ? 1 : -1, b, 0, c, 0);
        for (var i = 0; i + 1 < cuts[b].length; i++) {
          for (var j = 0; j + 1 < cuts[c].length; j++) {
            face([
              v(a, p, b, cuts[b][i], c, cuts[c][j]),
              v(a, p, b, cuts[b][i + 1], c, cuts[c][j]),
              v(a, p, b, cuts[b][i + 1], c, cuts[c][j + 1]),
              v(a, p, b, cuts[b][i], c, cuts[c][j + 1]),
            ], out);
          }
        }
        // (The worn edge to the next way's faces, along [c].)
        for (final up2 in [false, true]) {
          if (r <= 0 || !there(b, up2)) continue;
          for (var j = 0; j + 1 < cuts[c].length; j++) {
            face([
              v(a, p, b, inner(b, up2), c, cuts[c][j]),
              v(a, p, b, inner(b, up2), c, cuts[c][j + 1]),
              v(a, inner(a, up), b, end(b, up2), c, cuts[c][j + 1]),
              v(a, inner(a, up), b, end(b, up2), c, cuts[c][j]),
            ], v(a, up ? 1 : -1, b, up2 ? 1 : -1, c, 0));
          }
        }
      }
    }
    for (final x in [false, true]) {
      for (final y in [false, true]) {
        for (final z in [false, true]) {
          if (r <= 0 || !there(0, x) || !there(1, y) || !there(2, z)) continue;
          face([
            Vector3(end(0, x), inner(1, y), inner(2, z)),
            Vector3(inner(0, x), end(1, y), inner(2, z)),
            Vector3(inner(0, x), inner(1, y), end(2, z)),
          ], Vector3(x ? 1 : -1, y ? 1 : -1, z ? 1 : -1));
        }
      }
    }
  });

  /// The inside of a box open to the front: its back, floor, top and
  /// sides, seen from within.
  void hollow(
    double x0,
    double y0,
    double z0,
    double x1,
    double y1,
    double z1,
    int colour,
    String tex,
  ) {
    void wall(Vector3 o, Vector3 u, Vector3 v) {
      final nu = math.max(1, (u.length / _cell).ceil());
      final nv = math.max(1, (v.length / _cell).ceil());
      Vector3 at(int i, int j) => o + u * (i / nu) + v * (j / nv);
      for (var i = 0; i < nu; i++) {
        for (var j = 0; j < nv; j++) {
          quad(
            at(i, j),
            at(i + 1, j),
            at(i + 1, j + 1),
            at(i, j + 1),
            colour,
            tex,
          );
        }
      }
    }

    final x = Vector3(x1 - x0, 0, 0),
        y = Vector3(0, y1 - y0, 0),
        z = Vector3(0, 0, z1 - z0);
    wall(Vector3(x0, y0, z0), x, y);
    wall(Vector3(x0, y0, z0), z, x);
    wall(Vector3(x0, y1, z0), x, z);
    wall(Vector3(x0, y0, z0), y, z);
    wall(Vector3(x1, y0, z0), z, y);
  }

  /// A piece turned on a lathe: [rings] (how far along [axis] from [at],
  /// how wide), [sides] round, its ends closed where asked.
  void turned(
    Vector3 at,
    Vector3 axis,
    List<(double, double)> rings,
    int colour,
    String tex, {
    int sides = 12,
    bool first = true,
    bool last = true,
  }) => loft(
    [for (final (h, r) in rings) ring(at + axis * h, axis, r, sides)],
    colour,
    tex,
    first: first,
    last: last,
  );

  /// A pipe along [path], [r] thick, [sides] round.
  void pipe(
    List<Vector3> path,
    double r,
    int colour,
    String tex, {
    int sides = 6,
    bool ends = true,
  }) {
    final loops = <List<Vector3>>[];
    Vector3? side;
    for (var i = 0; i < path.length; i++) {
      final before = i == 0 ? path[1] - path[0] : path[i] - path[i - 1];
      final after = i + 1 == path.length ? before : path[i + 1] - path[i];
      final d = (before.normalized() + after.normalized()).normalized();
      side ??= (d.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(1, 0, 0)).cross(d);
      // (Carried along, so it never twists.)
      side = (side - d * side.dot(d)).normalized();
      final up = d.cross(side);
      // (Wider where it bends, so the pipe is as thick there.)
      final wide = 1 / math.max(0.5, d.dot(after.normalized()));
      loops.add([
        for (var j = 0; j < sides; j++)
          () {
            final a = (j + 0.5) * 2 * math.pi / sides;
            return path[i] +
                (side! * math.cos(a) + up * math.sin(a)) * (r * wide);
          }(),
      ]);
    }
    loft(loops, colour, tex, first: ends, last: ends, solid: true);
  }

  /// A stuffed block (a pillow, a cushion, a mattress) round ([x], [y],
  /// [z]), [w] x [h] x [d]: its edges rounded [r], its faces swollen
  /// [puff] in the middle and dented by [dent] (across, along: -1..1 of
  /// the top; how far down).
  void stuffed(
    double x,
    double y,
    double z,
    double w,
    double h,
    double d,
    int colour,
    String tex, {
    double r = 0.05,
    double puff = 0.02,
    int cut = 2,
    double Function(double u, double v)? dent,
    Matrix4? turn,
  }) => _one(true, () {
    final half = [w / 2, h / 2, d / 2];
    r = math.min(r, h * 0.49);
    List<double> steps(double e) => [
      -e,
      -e + r,
      for (var i = 1; i < cut; i++) (-1 + 2 * i / cut) * (e - r),
      e - r,
      e,
    ];
    Vector3 out(Vector3 q) {
      final a = [q.x, q.y, q.z];
      final inner = [
        for (var i = 0; i < 3; i++)
          a[i].clamp(-(half[i] - r), half[i] - r).toDouble(),
      ];
      final to = Vector3(a[0] - inner[0], a[1] - inner[1], a[2] - inner[2]);
      final n = to.length < 1e-9 ? to : to.normalized();
      final u = q.x / half[0], v = q.y / half[1], t = q.z / half[2];
      double swell(double p, double s) => (1 - p * p) * (1 - s * s);
      var py = inner[1] + n.y * r + n.y * puff * swell(u, t);
      if (q.y > 0 && dent != null) {
        py -= dent(u, t) * ((v - 0.2) / 0.8).clamp(0, 1);
      }
      final p = Vector3(
        inner[0] + n.x * r + n.x * puff * swell(v, t),
        py,
        inner[2] + n.z * r + n.z * puff * swell(u, v),
      );
      return Vector3(x, y, z) + (turn == null ? p : turn.rotated3(p));
    }

    for (var a = 0; a < 3; a++) {
      final b = (a + 1) % 3, c = (a + 2) % 3;
      final bs = steps(half[b]), cs = steps(half[c]);
      for (final s in [-1.0, 1.0]) {
        Vector3 at(double p, double q) {
          final o = [0.0, 0.0, 0.0];
          o[a] = half[a] * s;
          o[b] = p;
          o[c] = q;
          return out(Vector3(o[0], o[1], o[2]));
        }

        for (var i = 0; i + 1 < bs.length; i++) {
          for (var j = 0; j + 1 < cs.length; j++) {
            final q = [
              at(bs[i], cs[j]),
              at(bs[i + 1], cs[j]),
              at(bs[i + 1], cs[j + 1]),
              at(bs[i], cs[j + 1]),
            ];
            final f = s > 0 ? q : q.reversed.toList();
            quad(f[0], f[1], f[2], f[3], colour, tex);
          }
        }
      }
    }
  });

  /// Cloth: a sheet of points [at] (across 0..[nu], along 0..[nv]) seen
  /// from its front, its picture [across] x [along] repeats.
  void sheet(
    int nu,
    int nv,
    Vector3 Function(int i, int j) at,
    int colour,
    String tex, {
    double across = 1,
    double along = 1,
  }) {
    (double, double) uv(int i, int j) => (i / nu * across, j / nv * along);
    for (var i = 0; i < nu; i++) {
      for (var j = 0; j < nv; j++) {
        final a = at(i, j), b = at(i + 1, j);
        final c = at(i + 1, j + 1), d = at(i, j + 1);
        tri(a, b, c, colour, tex, uv(i, j), uv(i + 1, j), uv(i + 1, j + 1));
        tri(a, c, d, colour, tex, uv(i, j), uv(i + 1, j + 1), uv(i, j + 1));
      }
    }
  }

  /// What [other] was given, moved by [at], as part of this.
  void put(RealKit other, Matrix4 at) {
    final moved = <CarvePiece, CarvePiece>{};
    _states.addAll(other._states);
    for (final MapEntry(:key, value: from) in other._soups.entries) {
      final to = _soups[key] ??= _Soup();
      for (var i = 0; i < from.p.length; i += 3) {
        to.p.addAll(
          at
              .transformed3(Vector3(from.p[i], from.p[i + 1], from.p[i + 2]))
              .storage,
        );
      }
      to.uv.addAll(from.uv);
      for (final p in from.piece) {
        to.piece.add(
          moved[p] ??= CarvePiece(p.group)
            ..welded = p.welded
            ..hull.addAll([
              for (final t in p.hull) [for (final v in t) at.transformed3(v)],
            ]),
        );
      }
    }
  }

  /// Hands every piece to the kit, round ones lit round, what is hidden
  /// in another cut away.
  void done() {
    final faces = <CarveFace>[];
    final soups = [..._soups.entries];
    for (final (index, e) in soups.indexed) {
      final s = e.value, n = s.p.length ~/ 3;
      final positions = Float32List.fromList(s.p);
      final indices = Uint32List.fromList([for (var i = 0; i < n; i++) i]);
      final flat = Float32List(n * 3);
      for (var t = 0; t < n; t += 3) {
        Vector3 v(int i) => Vector3(
          positions[(t + i) * 3],
          positions[(t + i) * 3 + 1],
          positions[(t + i) * 3 + 2],
        );
        final f = (v(1) - v(0)).cross(v(2) - v(0))..normalize();
        for (var i = 0; i < 3; i++) {
          flat.setAll((t + i) * 3, [f.x, f.y, f.z]);
        }
      }
      // (Lit as the whole pieces are: a cut never shows.)
      final round = roundNormals(
        Mesh(
          positions: positions,
          normals: flat,
          uvs: Float32List.fromList(s.uv),
          indices: indices,
        ),
      );
      for (var t = 0; t < n; t += 3) {
        faces.add(
          CarveFace(
            [
              for (var i = t; i < t + 3; i++)
                [
                  ...s.p.getRange(i * 3, i * 3 + 3),
                  ...round.getRange(i * 3, i * 3 + 3),
                  ...s.uv.getRange(i * 2, i * 2 + 2),
                ],
            ],
            s.piece[t ~/ 3],
            index,
          ),
        );
      }
    }
    assert(() {
      for (final s in {for (final f in faces) f.piece}) {
        if (s.insideOut) {
          throw StateError('Inside out: a piece at ${s.hull.first.first}');
        }
      }
      return true;
    }());
    final cut = [for (final _ in soups) <CarveFace>[]];
    for (final f in carve(faces)) {
      cut[f.soup].add(f);
    }
    for (final (index, e) in soups.indexed) {
      final (group, colour, tex, key, lit) = e.key;
      final at = [for (final f in cut[index]) ...f.corners];
      // (Nothing is built to be wholly out of sight: a hollow thing was
      // taken for a solid one.)
      assert(at.isNotEmpty, 'all of $group, $tex is hidden');
      if (at.isEmpty) continue;
      List<double> part(int from, int to) => [
        for (final c in at) ...c.getRange(from, to),
      ];
      k.parts.add(
        ShapePart(
          group,
          Mesh(
            positions: Float32List.fromList(part(0, 3)),
            normals: Float32List.fromList(part(3, 6)),
            uvs: Float32List.fromList(part(6, 8)),
            indices: Uint32List.fromList([
              for (var i = 0; i < at.length; i++) i,
            ]),
          ),
          colour,
          Matrix4.identity(),
          tex: tex,
          map: const TexMap.mesh(),
          lit: lit,
          inStates: _states[key],
        ),
      );
    }
    _soups.clear();
  }
}

/// A plain box's faces from [a] to [b], added to [hull].
void _box(List<List<Vector3>> hull, Vector3 a, Vector3 b) {
  for (var k = 0; k < 3; k++) {
    for (final up in [false, true]) {
      Vector3 at(bool p, bool q) {
        final o = Vector3.zero();
        o[k] = up ? b[k] : a[k];
        final i = (k + 1) % 3, j = (k + 2) % 3;
        o[i] = p ? b[i] : a[i];
        o[j] = q ? b[j] : a[j];
        return o;
      }

      final q = [at(false, false), at(up, !up), at(true, true), at(!up, up)];
      hull
        ..add([q[0], q[1], q[2]])
        ..add([q[0], q[2], q[3]]);
    }
  }
}

/// [sides] points round [at] across [axis], [r] from it, counter-clockwise
/// seen from where [axis] leads.
List<Vector3> ring(Vector3 at, Vector3 axis, double r, int sides) {
  final side = (axis.y.abs() < 0.9 ? Vector3(0, 1, 0) : Vector3(0, 0, 1))
      .cross(axis)
      .normalized();
  final up = axis.cross(side);
  return [
    for (var j = 0; j < sides; j++)
      () {
        final a = (j + 0.5) * 2 * math.pi / sides;
        return at + (side * math.cos(a) + up * math.sin(a)) * r;
      }(),
  ];
}

/// An outline facing +z round ([x], [y]) at [z]: [w] x [h], its corners
/// rounded [r] in [cut] steps, counter-clockwise from the front.
List<Vector3> roundedZ(
  double x,
  double y,
  double z,
  double w,
  double h,
  double r, {
  int cut = 3,
}) => [
  for (final (i, (sx, sy)) in const [
    (1.0, -1.0),
    (1.0, 1.0),
    (-1.0, 1.0),
    (-1.0, -1.0),
  ].indexed)
    for (var j = 0; j <= cut; j++)
      () {
        final a = (i - 1 + j / cut) * math.pi / 2;
        return Vector3(
          x + sx * (w / 2 - r) + math.cos(a) * r,
          y + sy * (h / 2 - r) + math.sin(a) * r,
          z,
        );
      }(),
];

/// The same outline lying flat at height [y] round ([x], [z]), [w] x
/// [d], counter-clockwise from above.
List<Vector3> roundedY(
  double x,
  double y,
  double z,
  double w,
  double d,
  double r, {
  int cut = 3,
}) => [
  for (final p in roundedZ(0, 0, 0, w, d, r, cut: cut))
    Vector3(x + p.x, y, z - p.y),
];

/// Smooth noise, -1..1, for wrinkles: [x], [y] in wrinkles.
double wrinkle(double x, double y, int seed) =>
    realNoise(x + 40, y + 40, 80, seed) * 2 - 1;

/// Shape maker for a [RoomObjectType]: [make] with a kit, then done.
void Function(ShapeKit k) realShape(void Function(RealKit r) make) => (k) {
  final r = RealKit(k);
  make(r);
  r.done();
};
