// A design's skin marks on its own body: each laid where it goes by the
// body layout the blood pictures use, and measured on the figure as its
// sliders make it, so none is stretched and none breaks where two pieces
// of the picture meet. The painter (`ps2_paint.dart`) asks what they make
// of the skin at each place it paints.
import 'dart:math' as math;

import '../body_blood.dart';
import '../mesh.dart' show facetJoints;
import 'body_figure.dart';
import 'body_glb.dart' show realisticAttachPoints, realisticBind;
import 'body_spec.dart';
import 'ps2_shape.dart';
import 'skin_marks.dart';

V3 _add(V3 a, V3 b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
V3 _sub(V3 a, V3 b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
V3 _mul(V3 a, double k) => (a.$1 * k, a.$2 * k, a.$3 * k);
double _dot(V3 a, V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
V3 _cross(V3 a, V3 b) => (
  a.$2 * b.$3 - a.$3 * b.$2,
  a.$3 * b.$1 - a.$1 * b.$3,
  a.$1 * b.$2 - a.$2 * b.$1,
);
V3 _unit(V3 a) {
  final l = math.sqrt(_dot(a, a));
  return l < 1e-9 ? (0, 0, 1) : _mul(a, 1 / l);
}

/// A mark on a body: its middle, the way out of the skin there, which way
/// its picture's right and up go, and how wide it is (metres).
class PlacedMark {
  const PlacedMark(
    this.mark,
    this.at,
    this.out,
    this.right,
    this.up,
    this.across,
    this.joint,
  );
  final SkinMark mark;
  final V3 at, out, right, up;
  final double across;

  /// The joint that holds the skin there.
  final String joint;
}

/// The marks of a design on its body.
class SkinMarkPlaces {
  SkinMarkPlaces._(this.key, this.at, this.marks, this._twins);

  /// Tells one body with its marks from another (the painter keeps its
  /// pictures by it).
  final String key;

  /// Where every corner of the figure is with its sliders.
  final List<V3> at;
  final List<PlacedMark> marks;

  // Each left piece's right one.
  final Map<PSheet, PSheet> _twins;
  PSheet? twinOf(PSheet s) => _twins[s];

  /// [design]'s, on [low] (null: it has none).
  static SkinMarkPlaces? of(RealisticDesign design, Ps2Model low) {
    if (design.skinMarks.isEmpty) return null;
    final s = design.spec;
    final (at, _) = low.place(s, shape: design.shape, tweaks: design.tweaks);
    final twins = <PSheet, PSheet>{};
    for (final list in [low.sheets, ...low.handSheets.values]) {
      for (final t in list.where((t) => t.twin)) {
        for (final l in list) {
          if (!l.twin && identical(l.us, t.us) && l.rect == t.rect) {
            twins[l] = t;
          }
        }
      }
    }
    // The skin's own pieces, laid out as the blood pictures are.
    final pos = <double>[], idx = <int>[], joint = <int>[];
    for (final p in at) {
      pos.addAll([p.$1, p.$2, p.$3]);
    }
    for (final c in low.corners) {
      var best = 0;
      var most = -1.0;
      for (final e in c.weight.entries) {
        if (e.key < facetJoints.length && e.value > most) {
          (best, most) = (e.key, e.value);
        }
      }
      joint.add(best);
    }
    final neck = <int>{};
    for (final sh in low.sheets) {
      if (!const {
        'trunk', 'leg', 'arm', 'hand', 'neck', 'head', //
      }.contains(sh.name)) {
        continue;
      }
      final t = low.triangles(sh, at);
      for (var i = 0; i < t.length; i += 3) {
        if (sh.name == 'neck') neck.add(idx.length ~/ 3);
        idx.addAll([for (var k = 0; k < 3; k++) sh.ids[t[i + k]]]);
      }
    }
    final bind = realisticBind(s);
    BodyPoint? face, top;
    double? mouth, brows;
    for (final a in realisticAttachPoints(s, design.sex, design.face.outline)) {
      final j = bind[a.joint]!.at + a.offset;
      if (a.name == 'face') {
        face = (j.x, j.y, j.z);
        mouth = a.mouthBelow;
        brows = a.browAbove;
      }
      if (a.name == 'head_top') top = (j.x, j.y, j.z);
    }
    final map = BodyBloodMap(
      {
        for (final e in bind.entries)
          e.key: (e.value.at.x, e.value.at.y, e.value.at.z),
      },
      headTop: top,
      eyes: face,
      mouth: mouth,
      brows: brows,
    );
    final laid = map.lay(pos, idx, (i) => facetJoints[joint[i]]);
    final on = _On(at, idx, laid, joint, neck);
    // (A mark is as big beside a small head as beside a big one.)
    final face1 = s.head.height / 0.235, body1 = s.height / 1.7;
    return SkinMarkPlaces._(
      '${[for (final m in design.skinMarks) m.key]}'
      '${design.proportions.toJson()}${design.tweaks.toJson()}'
      '${design.shape.toJson()}${design.face.outline}',
      at,
      [
        for (final m in design.skinMarks)
          ?on.place(m, m.area.part == 'head' ? face1 : body1),
      ],
      twins,
    );
  }

  /// Whether a mark may lie on the piece of skin with these [corners].
  bool near(List<V3> corners) {
    var mid = (0.0, 0.0, 0.0);
    for (final c in corners) {
      mid = _add(mid, _mul(c, 1 / corners.length));
    }
    var r = 0.0;
    for (final c in corners) {
      final d = _sub(c, mid);
      r = math.max(r, math.sqrt(_dot(d, d)));
    }
    return marks.any((m) {
      final d = _sub(mid, m.at);
      return math.sqrt(_dot(d, d)) < r + m.across * 0.72;
    });
  }

  /// What the marks make of [skin] at [p] on the body, facing [n]: what to
  /// multiply it by (null: nothing).
  MarkRgb? on(V3 p, V3 n, MarkRgb skin) {
    var c = skin;
    var any = false;
    for (final m in marks) {
      final d = _sub(p, m.at);
      final far = m.across * 0.72;
      final dd = _dot(d, d);
      if (dd > far * far) continue;
      // (Only this side of a limb, and not the one beside it.)
      final facing = ((_dot(n, m.out) + 0.15) / 0.25).clamp(0.0, 1.0);
      if (facing <= 0) continue;
      // Round the body, not through it: as far from the middle as it is.
      final flat = _sub(d, _mul(m.out, _dot(d, m.out)));
      final fl = math.sqrt(_dot(flat, flat));
      final k = fl < 1e-7 ? 0.0 : math.sqrt(dd) / fl / m.across;
      final u = 0.5 + _dot(flat, m.right) * k;
      final v = 0.5 - _dot(flat, m.up) * k;
      if (u <= 0 || v <= 0 || u >= 1 || v >= 1) continue;
      final kind = m.mark.kind;
      final (a, by) = SkinMarkArt.sheet.at(kind, m.mark.mirror ? 1 - u : u, v);
      final cover = m.mark.cover(a) * facing;
      if (cover <= 0) continue;
      any = true;
      final to = m.mark.colour(skin);
      c = (
        c.$1 + (math.min(1, to.$1 * by.$1) - c.$1) * cover,
        c.$2 + (math.min(1, to.$2 * by.$2) - c.$2) * cover,
        c.$3 + (math.min(1, to.$3 * by.$3) - c.$3) * cover,
      );
    }
    if (!any) return null;
    return (
      c.$1 / math.max(skin.$1, 0.01),
      c.$2 / math.max(skin.$2, 0.01),
      c.$3 / math.max(skin.$3, 0.01),
    );
  }

  /// What the file says of them (`extras.skinMarks`).
  List<Map<String, Object?>> extras() {
    double r(double v) => (v * 10000).round() / 10000;
    List<double> v3(V3 v) => [r(v.$1), r(v.$2), r(v.$3)];
    return [
      for (final m in marks)
        {
          ...m.mark.toJson(),
          'label': m.mark.kind.label,
          'where': m.mark.area.label,
          'joint': m.joint,
          'at': v3(m.at),
          'normal': v3(m.out),
          'metres': r(m.across),
        },
    ];
  }
}

// A body laid out in the blood pictures, to find a place of it on the
// skin.
class _On {
  _On(this.at, this.idx, this.laid, this.joint, this.neck);
  final List<V3> at;
  final List<int> idx, joint;
  final BodyBloodMesh laid;

  /// The triangles of the neck's own piece.
  final Set<int> neck;

  late final (double lo, double hi) _neckRun = () {
    var lo = 1e9, hi = -1e9;
    for (final t in neck) {
      for (var k = 0; k < 3; k++) {
        final y = at[idx[t * 3 + k]].$2;
        lo = math.min(lo, y);
        hi = math.max(hi, y);
      }
    }
    return (lo, hi);
  }();

  PlacedMark? place(SkinMark m, double grown) {
    final a = m.area;
    // (To the right as one looks at it is back round the turn.)
    final turn = a.turn - m.x * a.wide, down = a.down - m.y * a.high;
    final (hit, normal, n) = a.part == 'neck'
        ? _onNeck(turn, down.clamp(0.05, 0.95))
        : _onPart(a.part, turn, down.clamp(0.01, 0.99));
    if (hit == null) return null;
    // Up the part, along the skin.
    final j = facetJoints[joint[n]];
    final way = a.part.startsWith('arm') || a.part.startsWith('hand')
        ? _unit(
            _sub(
              _middle('arm${a.part.substring(a.part.length - 1)}', 0.2),
              _middle('arm${a.part.substring(a.part.length - 1)}', 0.9),
            ),
          )
        : (0.0, 1.0, 0.0);
    var up = _sub(way, _mul(normal, _dot(way, normal)));
    // (On top of a head or a shoulder: toward the back.)
    if (_dot(up, up) < 0.02) {
      up = _sub((0.0, 0.0, -1.0), _mul(normal, -normal.$3));
    }
    up = _unit(up);
    final right = _cross(up, normal);
    final t = m.turn * math.pi / 180;
    final cos = math.cos(t), sin = math.sin(t);
    return PlacedMark(
      m,
      hit,
      normal,
      _sub(_mul(right, cos), _mul(up, sin)),
      _add(_mul(up, cos), _mul(right, sin)),
      m.kind.across * a.scale * m.size * grown,
      j,
    );
  }

  // The middle of a limb so far down it.
  V3 _middle(String part, double down) {
    var sum = (0.0, 0.0, 0.0);
    var n = 0;
    for (var k = 0; k < 8; k++) {
      final (p, _, _) = _onPart(part, k / 8 - 0.5, down);
      if (p == null) continue;
      sum = _add(sum, p);
      n++;
    }
    return n == 0 ? sum : _mul(sum, 1 / n);
  }

  (V3, V3) _smoothAt(List<int> c, List<double> w) {
    var p = (0.0, 0.0, 0.0), n = (0.0, 0.0, 0.0);
    for (var k = 0; k < 3; k++) {
      p = _add(p, _mul(at[c[k]], w[k]));
      n = _add(n, _mul(_normal(c[k]), w[k]));
    }
    return (p, _unit(n));
  }

  late final _normals = () {
    final out = List<V3>.filled(at.length, (0.0, 0.0, 0.0));
    for (var t = 0; t < idx.length; t += 3) {
      final a = at[idx[t]];
      final n = _cross(_sub(at[idx[t + 1]], a), _sub(at[idx[t + 2]], a));
      for (var k = 0; k < 3; k++) {
        out[idx[t + k]] = _add(out[idx[t + k]], n);
      }
    }
    return out;
  }();
  V3 _normal(int i) => _unit(_normals[i]);

  (V3?, V3, int) _onPart(String part, double turn, double down) {
    final cell = bodyBloodCells[part]!;
    final round = (turn + 0.5) % 1.0;
    final v = (cell.y + down * cell.h) / bodyBloodSize;
    var best = 1e9;
    (V3?, V3, int) hit = (null, (0.0, 0.0, 1.0), 0);
    for (final wrap in const [0, 1]) {
      final u = (cell.x + (round + wrap) * cell.around) / bodyBloodSize;
      if (u > (cell.x + cell.w) / bodyBloodSize) continue;
      for (var t = 0; t < laid.indices.length; t += 3) {
        final i = [for (var k = 0; k < 3; k++) laid.indices[t + k]];
        final x = [for (final c in i) laid.uvs[c * 2]];
        final y = [for (final c in i) laid.uvs[c * 2 + 1]];
        // (On another part's place.)
        final mx = (x[0] + x[1] + x[2]) / 3 * bodyBloodSize;
        final my = (y[0] + y[1] + y[2]) / 3 * bodyBloodSize;
        if (mx < cell.x || mx > cell.x + cell.w) continue;
        if (my < cell.y || my > cell.y + cell.h) continue;
        final d = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
        if (d.abs() < 1e-12) continue;
        var w1 = ((u - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (v - y[0])) / d;
        var w2 = ((x[1] - x[0]) * (v - y[0]) - (u - x[0]) * (y[1] - y[0])) / d;
        var w0 = 1 - w1 - w2;
        var off = 0.0;
        if (w0 < -1e-6 || w1 < -1e-6 || w2 < -1e-6) {
          // (The nearest there is, where nothing is laid just there.)
          w0 = math.max(w0, 0);
          w1 = math.max(w1, 0);
          w2 = math.max(w2, 0);
          final s = w0 + w1 + w2;
          (w0, w1, w2) = (w0 / s, w1 / s, w2 / s);
          final px = x[0] * w0 + x[1] * w1 + x[2] * w2 - u;
          final py = y[0] * w0 + y[1] * w1 + y[2] * w2 - v;
          off = math.sqrt(px * px + py * py);
        }
        if (off >= best) continue;
        best = off;
        final c = [for (final k in i) laid.from[k]];
        final (p, n) = _smoothAt(c, [w0, w1, w2]);
        hit = (
          p,
          n,
          c[w0 >= w1 && w0 >= w2
              ? 0
              : w1 >= w2
              ? 1
              : 2],
        );
        if (off == 0) return hit;
      }
    }
    return hit;
  }

  // (The layout's trunk starts at the neck's foot: the neck itself by the
  // way round it and the height.)
  (V3?, V3, int) _onNeck(double turn, double down) {
    final (lo, hi) = _neckRun;
    final y = hi + (lo - hi) * down;
    final a = turn * 2 * math.pi;
    final out = (-math.sin(a), 0.0, math.cos(a));
    var best = 1e9;
    (V3?, V3, int) hit = (null, out, 0);
    for (final t in neck) {
      final c = [for (var k = 0; k < 3; k++) idx[t * 3 + k]];
      for (final w in const [
        [0.34, 0.33, 0.33], [0.7, 0.15, 0.15], [0.15, 0.7, 0.15], //
        [0.15, 0.15, 0.7], [0.45, 0.45, 0.1], [0.45, 0.1, 0.45],
        [0.1, 0.45, 0.45],
      ]) {
        final (p, n) = _smoothAt(c, w);
        final far = (p.$2 - y).abs() - 0.08 * _dot(p, out);
        if (_dot(n, out) < 0.5 || far >= best) continue;
        best = far;
        hit = (p, n, c[0]);
      }
    }
    return hit;
  }
}
