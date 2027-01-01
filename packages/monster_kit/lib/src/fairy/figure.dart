/// The fairy's figure: the Character Creator's own low-poly realistic
/// woman (character_kit builds and paints her; nothing of hers is changed
/// there), with fewer triangles and joined into one skin, so a tiny
/// monster with wings, clothes and horns stays as light as the others.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';

/// What [kept] has for [key], or [make]s it; the [most] last asked for
/// are kept.
T keepLast<T>(
  Map<String, T> kept,
  String key,
  T Function() make, {
  int most = 10,
}) {
  final v = kept.remove(key) ?? make();
  kept[key] = v;
  while (kept.length > most) {
    kept.remove(kept.keys.first);
  }
  return v;
}

/// One skinned mesh of the figure: corners with their places on the
/// picture (0-1 of [FairyFigure]'s own), as character_kit has them.
class FigureMesh {
  FigureMesh(this.pos, this.nor, this.uv, this.joints, this.weights, this.idx);
  final List<double> pos, nor, uv;

  /// Four a corner: numbers into `facetJoints`, and their shares.
  final List<int> joints;
  final List<double> weights;
  final List<int> idx;

  int get count => pos.length ~/ 3;
  int get triangles => idx.length ~/ 3;
  Vector3 at(int i) => Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]);
  Vector3 normal(int i) =>
      Vector3(nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2]).normalized();

  static FigureMesh joined(Iterable<RPart> parts) {
    final out = FigureMesh([], [], [], [], [], []);
    for (final p in parts) {
      final first = out.count;
      out.pos.addAll(p.pos);
      out.nor.addAll(p.nor);
      out.uv.addAll(p.uv);
      out.joints.addAll(p.joints);
      out.weights.addAll(p.weights);
      out.idx.addAll([for (final i in p.idx) i + first]);
    }
    return out;
  }
}

/// The figure standing with her arms out in an A, metres, as big as the
/// characters (the builder makes her tiny).
class FairyFigure {
  FairyFigure._(this.spec, this.bind, this.body, this.full, this.hair, this._b);
  final FacetSpec spec;

  /// Where each joint is.
  final Map<String, Vector3> bind;

  /// Her skin, thinned; and as it was, for the painter.
  final FigureMesh body, full;

  /// Her hair, a piece on its own picture (null: none of its own).
  final FigureMesh? hair;
  final RealisticBody _b;

  /// The top of her head, and how far back her back is at height [y] (by
  /// her middle).
  late final double top = [
    for (var i = 0; i < full.count; i++) full.pos[i * 3 + 1],
  ].reduce(math.max);
  double backAt(double y) {
    var back = 0.0;
    for (var t = 0; t < full.idx.length; t += 3) {
      final p = [for (var k = 0; k < 3; k++) full.at(full.idx[t + k])];
      for (var k = 0; k < 3; k++) {
        final a = p[k], b = p[(k + 1) % 3];
        if (a.x.abs() > 0.05 || b.x.abs() > 0.05) continue;
        if ((a.y - y) * (b.y - y) > 0 || (a.y - b.y).abs() < 1e-9) continue;
        back = math.min(back, a.z + (b.z - a.z) * (y - a.y) / (b.y - a.y));
      }
    }
    return back;
  }

  static RealisticDesign _design(
    int head,
    String hair,
    Proportions p, [
    RIris? iris,
  ]) => RealisticDesign(
    sex: RealisticSex.female,
    outfit: ROutfit.cropTank,
    face: RFaceLook(head: head, iris: iris),
    proportions: p,
    clothes: {
      'top': 'low_leotard',
      'bottom': 'none',
      'shoes': 'low_shoe_barefoot',
      'wrists': 'none',
      'hair': hair,
    },
    // (The leotard near her own tone, so none of it shows over her
    // clothes' edge.)
    colors: const {ColorChannel.hair: 0xFF909090, ColorChannel.top: 0xFFA57A62},
  );

  static final _thin = <String, (List<int>, List<int>?)>{};
  static final _built = <String, FairyFigure>{};

  /// [head]: which of the women's faces; [hair]: a low-poly hair's id;
  /// [hand]: the shape both hands keep; [triangles]: what her skin is
  /// thinned to. The last few are kept: most
  /// choices leave her figure as it was.
  static FairyFigure build({
    required int head,
    required String hair,
    required String hand,
    int triangles = 1560,
    Proportions proportions = const Proportions(),
  }) {
    final p = proportions;
    return keepLast(
      _built,
      '$head $hair $hand $triangles ${p.head} ${p.legs} ${p.build}',
      () => _build(
        head: head,
        hair: hair,
        hand: hand,
        proportions: p,
        bodyTriangles: triangles,
      ),
      most: 6,
    );
  }

  static FairyFigure _build({
    required int head,
    required String hair,
    required String hand,
    Proportions proportions = const Proportions(),
    int bodyTriangles = 1560,
    int hairTriangles = 400,
  }) {
    (RealisticBody, FigureMesh, FigureMesh?) at(Proportions p) {
      final b = RealisticBody.build(_design(head, hair, p));
      final low = b.ps2!;
      final skin = low.part(b.spec, hands: false);
      final hands = low
          .handParts(b.spec)
          .where((h) => h.shape.name == hand)
          .map((h) => h.part);
      final own = [
        for (final h in b.headgear)
          if (h.page == RPage.hair) h,
      ];
      return (
        b,
        _noEars(FigureMesh.joined([skin, ...hands])),
        own.isEmpty ? null : FigureMesh.joined(own),
      );
    }

    // (Which corners go is worked out once, on the figure as it comes, so
    // the same ones go however her sliders stand.)
    final (body, hairIdx) = _thin.putIfAbsent(
      '$head $hair $hand $bodyTriangles',
      () {
        final (_, b, h) = at(const Proportions());
        return (
          thinned(b, bodyTriangles, cost: _bodyCost),
          h == null ? null : thinned(h, hairTriangles),
        );
      },
    );
    final (b, full, h) = at(proportions);
    FigureMesh cut(FigureMesh m, List<int> idx) =>
        FigureMesh(m.pos, m.nor, m.uv, m.joints, m.weights, idx);
    return FairyFigure._(
      b.spec,
      {for (final e in realisticBind(b.spec).entries) e.key: e.value.at},
      cut(full, body),
      full,
      h == null ? null : cut(h, hairIdx!),
      b,
    );
  }

  // Her own round ears go: every fairy's are pieces of the kind's own.
  static FigureMesh _noEars(FigureMesh m) {
    const s = PAtlas.size, e = PAtlas.ear;
    bool ear(int i) {
      final u = m.uv[i * 2] * s, v = m.uv[i * 2 + 1] * s;
      return u >= e.x && u <= e.x + e.w && v >= e.y && v <= e.y + e.h;
    }

    return FigureMesh(m.pos, m.nor, m.uv, m.joints, m.weights, [
      for (var t = 0; t < m.idx.length; t += 3)
        if (!(ear(m.idx[t]) && ear(m.idx[t + 1]) && ear(m.idx[t + 2])))
          for (var k = 0; k < 3; k++) m.idx[t + k],
    ]);
  }

  // What must keep its shape: the face, the hands and feet; and the rings
  // round the joints that bend.
  static double _bodyCost(FigureMesh m, int i) {
    final y = m.pos[i * 3 + 1], z = m.pos[i * 3 + 2];
    final u = m.uv[i * 2] * PAtlas.size, v = m.uv[i * 2 + 1] * PAtlas.size;
    bool inside(PRect r) =>
        u >= r.x && u <= r.x + r.w && v >= r.y && v <= r.y + r.h;
    if (inside(PAtlas.head)) return z > 0.04 ? 14 : 3;
    if (inside(PAtlas.cap)) return 1.5;
    if (y < 0.09) return 1.6;
    var most = 0.0;
    for (var k = 0; k < 4; k++) {
      most = math.max(most, m.weights[i * 4 + k]);
    }
    return most < 0.95 ? 3 : 1.5;
  }

  static final _skins = <String, Uint8List>{};
  static final _hairs = <String, Uint8List>{};

  /// Her skin's picture (RGBA, [size] a side): the leotard on it is the
  /// builder's to paint over.
  Uint8List skin(int size) => keepLast(
    _skins,
    '${_b.design.face.key} ${_b.design.clothes['hair']} $size',
    () => Ps2Picture.of(_b.ps2!, _b.design.face, size: size).rgba,
    // (Every one she can have, each slow to paint: four heads, with hair
    // or without, in both sizes. About 10 MB.)
    most: 16,
  );

  Uint8List? hairPicture(int size) => hair == null
      ? null
      : keepLast(
          _hairs,
          '${_b.design.clothes['hair']} $size',
          () => LowHeadPicture.of(_b.ps2!, RPage.hair, _b.design.face).at(size),
        );

  /// Where her irises are on the skin's picture (0-1: across, down, how
  /// far out), the one further left first. Kept here for the faces she
  /// has, as [findEyes] finds them: that takes seconds.
  List<(double, double, double)> eyes() =>
      _eyes[_b.design.face.head] ?? findEyes();

  static const _eyeOut = 5.6 / PAtlas.size;
  static const _eyes = <int, List<(double, double, double)>>{
    14: [(0.72117, 0.18644, _eyeOut), (0.77733, 0.18508, _eyeOut)],
    3: [(0.72045, 0.18664, _eyeOut), (0.77652, 0.18606, _eyeOut)],
    6: [(0.72125, 0.18454, _eyeOut), (0.77551, 0.18370, _eyeOut)],
    13: [(0.72425, 0.18696, _eyeOut), (0.77337, 0.18590, _eyeOut)],
  };

  /// Looks for them by painting her with other ones.
  List<(double, double, double)> findEyes() {
    Uint8List face(RIris? iris) {
      final look = RFaceLook(head: _b.design.face.head, iris: iris);
      final by = Ps2FacePictures.of(_b.ps2!, look, size: 512);
      return Uint8List.fromList(
        by.picture(
          RFacePainter.of(look, RealisticSex.female).picture(RFaceParts.rest),
        ),
      );
    }

    final a = face(null), b = face(RIris.glowing);
    const n = 128;
    final out = <(double, double, double)>[];
    for (final (from, to) in const [(0, 64), (64, 128)]) {
      var sum = 0.0, x = 0.0, y = 0.0;
      for (var j = 0; j < n; j++) {
        for (var i = from; i < to; i++) {
          final p = (j * n + i) * 4;
          final d =
              ((a[p] - b[p]).abs() +
                      (a[p + 1] - b[p + 1]).abs() +
                      (a[p + 2] - b[p + 2]).abs())
                  .toDouble();
          if (d < 60) continue;
          sum += d;
          x += d * i;
          y += d * j;
        }
      }
      const box = Ps2Model.faceBox;
      out.add((
        (box.x + x / sum + 0.5) / PAtlas.size,
        (box.y + y / sum + 0.5) / PAtlas.size,
        _eyeOut,
      ));
    }
    return out;
  }
}

/// [m]'s triangles brought down to [target] by drawing corners into their
/// neighbours, the ones that change its shape the least first ([cost]:
/// how dear a corner is). No corner is moved and none is made: the
/// picture's seams stay shut and each corner keeps its own weights.
/// Always the same for the same mesh.
List<int> thinned(
  FigureMesh m,
  int target, {
  double Function(FigureMesh m, int corner)? cost,
}) {
  // Corners at one place are one point.
  final point = Int32List(m.count);
  final at = <(int, int, int), int>{};
  final place = <Vector3>[];
  final dear = <double>[];
  final joint = <Map<int, double>>[];
  for (var i = 0; i < m.count; i++) {
    final p = m.at(i);
    final key = ((p.x * 1e5).round(), (p.y * 1e5).round(), (p.z * 1e5).round());
    point[i] = at.putIfAbsent(key, () {
      place.add(p);
      dear.add(cost?.call(m, i) ?? 1);
      joint.add({
        for (var k = 0; k < 4; k++)
          if (m.weights[i * 4 + k] > 0)
            m.joints[i * 4 + k]: m.weights[i * 4 + k],
      });
      return place.length - 1;
    });
    dear[point[i]] = math.max(dear[point[i]], cost?.call(m, i) ?? 1);
  }
  final n = place.length;
  final tri = [
    for (var t = 0; t < m.idx.length; t += 3)
      if (point[m.idx[t]] != point[m.idx[t + 1]] &&
          point[m.idx[t + 1]] != point[m.idx[t + 2]] &&
          point[m.idx[t]] != point[m.idx[t + 2]])
        [m.idx[t], m.idx[t + 1], m.idx[t + 2]],
  ];
  final live = List.filled(tri.length, true);
  final of = List.generate(n, (_) => <int>{});
  final q = List.generate(n, (_) => Float64List(10));
  void plane(int p, Vector3 nn, double d, double w) {
    final v = [nn.x, nn.y, nn.z, d];
    var k = 0;
    for (var a = 0; a < 4; a++) {
      for (var b = a; b < 4; b++) {
        q[p][k++] += w * v[a] * v[b];
      }
    }
  }

  double err(Float64List a, Float64List b, Vector3 p) {
    double s(int i) => a[i] + b[i];
    return s(0) * p.x * p.x +
        2 * s(1) * p.x * p.y +
        2 * s(2) * p.x * p.z +
        2 * s(3) * p.x +
        s(4) * p.y * p.y +
        2 * s(5) * p.y * p.z +
        2 * s(6) * p.y +
        s(7) * p.z * p.z +
        2 * s(8) * p.z +
        s(9);
  }

  final edges = <(int, int), List<(int, int, int)>>{};
  for (var t = 0; t < tri.length; t++) {
    final c = tri[t];
    final a = place[point[c[0]]],
        b = place[point[c[1]]],
        d = place[point[c[2]]];
    final x = (b - a).cross(d - a);
    final area = x.length;
    if (area > 1e-12) {
      x.scale(1 / area);
      for (final i in c) {
        plane(point[i], x, -x.dot(a), area);
      }
    }
    for (final i in c) {
      of[point[i]].add(t);
    }
    for (var k = 0; k < 3; k++) {
      final i = c[k], j = c[(k + 1) % 3];
      final (p, r) = (point[i], point[j]);
      (edges[p < r ? (p, r) : (r, p)] ??= []).add(
        p < r ? (t, i, j) : (t, j, i),
      );
    }
  }
  // An open edge, or one the picture is cut along, stays where it is.
  final rim = List.filled(n, false);
  edges.forEach((e, uses) {
    final open = uses.length != 2;
    final cut = !open && (uses[0].$2 != uses[1].$2 || uses[0].$3 != uses[1].$3);
    if (!open && !cut) return;
    final a = place[e.$1], b = place[e.$2];
    final along = b - a;
    for (final (t, _, _) in uses) {
      final c = tri[t];
      final f = (place[point[c[1]]] - place[point[c[0]]]).cross(
        place[point[c[2]]] - place[point[c[0]]],
      );
      final x = along.cross(f);
      if (x.length < 1e-14) continue;
      x.normalize();
      final w = along.length2 * (open ? 12 : 2);
      plane(e.$1, x, -x.dot(a), w);
      plane(e.$2, x, -x.dot(a), w);
    }
    if (open) rim[e.$1] = rim[e.$2] = true;
  });

  var left = tri.length;
  Set<int> round(int p) => {
    for (final t in of[p])
      if (live[t])
        for (final i in tri[t])
          if (point[i] != p) point[i],
  };

  /// Where each of [u]'s corners goes if it is drawn into [v] (null: it
  /// cannot be).
  Map<int, int>? moves(int u, int v) {
    final to = <int, int>{};
    for (final t in of[u]) {
      if (!live[t]) continue;
      final c = tri[t];
      final cu = c.firstWhere((i) => point[i] == u);
      for (final i in c) {
        if (point[i] != v) continue;
        if (to[cu] != null && to[cu] != i) return null;
        to[cu] = i;
      }
    }
    var shared = 0;
    for (final t in of[u]) {
      if (!live[t]) continue;
      final c = tri[t];
      if (!to.containsKey(c.firstWhere((i) => point[i] == u))) return null;
      if (c.any((i) => point[i] == v)) {
        shared++;
        continue;
      }
      // It must not turn over, nor go thin.
      final a = [for (final i in c) place[point[i]]];
      final b = [for (final i in c) point[i] == u ? place[v] : place[point[i]]];
      final x = (a[1] - a[0]).cross(a[2] - a[0]);
      final y = (b[1] - b[0]).cross(b[2] - b[0]);
      if (y.length < 1e-10 || x.length < 1e-14) return null;
      if (x.dot(y) < 0.55 * x.length * y.length) return null;
      final longest = math.max(
        (b[1] - b[0]).length2,
        math.max((b[2] - b[1]).length2, (b[0] - b[2]).length2),
      );
      if (y.length < 0.06 * longest) return null;
    }
    if (shared == 0) return null;
    final common = round(u).intersection(round(v)).length;
    if (common != shared) return null;
    if (rim[u] && !(rim[v] && shared == 1)) return null;
    return to;
  }

  double price(int u, int v) {
    var w = 0.0;
    for (final j in {...joint[u].keys, ...joint[v].keys}) {
      w += ((joint[u][j] ?? 0) - (joint[v][j] ?? 0)).abs();
    }
    final l = (place[u] - place[v]).length2;
    return (math.max(0, err(q[u], q[v], place[v])) + l * l * (0.02 + 0.3 * w)) *
        dear[u] *
        dear[u];
  }

  // The best way for each point, looked over again when its neighbours
  // change.
  final best = List<(double, int)>.filled(n, (double.infinity, -1));
  void look(int u) {
    var b = (double.infinity, -1);
    final near = round(u).toList()..sort();
    for (final v in near) {
      final p = price(u, v);
      if (p < b.$1 && moves(u, v) != null) b = (p, v);
    }
    best[u] = b;
  }

  for (var u = 0; u < n; u++) {
    look(u);
  }
  while (left > target) {
    var u = -1;
    for (var i = 0; i < n; i++) {
      if (best[i].$2 >= 0 && (u < 0 || best[i].$1 < best[u].$1)) u = i;
    }
    if (u < 0) break;
    final v = best[u].$2;
    final to = moves(u, v);
    if (to == null) {
      look(u);
      continue;
    }
    final near = round(u);
    for (final t in of[u].toList()) {
      if (!live[t]) continue;
      if (tri[t].any((i) => point[i] == v)) {
        live[t] = false;
        left--;
        continue;
      }
      tri[t] = [for (final i in tri[t]) point[i] == u ? to[i]! : i];
      of[v].add(t);
    }
    for (var k = 0; k < 10; k++) {
      q[v][k] += q[u][k];
    }
    of[u].clear();
    best[u] = (double.infinity, -1);
    near.forEach(look);
  }
  return [
    for (var t = 0; t < tri.length; t++)
      if (live[t]) ...tri[t],
  ];
}
