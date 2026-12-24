// What a realistic body wears in its accessory slots: the base set's own
// accessory parts (hats, glasses, earrings, necklaces, wrists...), built
// on the body's spec as they are for any character, then moved from the
// head they were made for onto the realistic head.
import 'dart:math' as math;
import 'dart:typed_data';

import 'body_figure.dart' show V3;
import '../character.dart';
import '../mesh.dart';
import '../parts.dart';
import '../spec.dart';
import 'body_shape.dart';
import 'body_spec.dart';

/// One accessory a realistic body wears: a mesh of its own in the file
/// (`wear_<slot>`), with its own picture.
class RWornAccessory {
  RWornAccessory(
    this.slot,
    this.id,
    this.label,
    this.part,
    this.picture,
    this.width,
    this.height,
  );

  /// The accessory slot's name (`head`, `face`, `ears`, `neck`...) and
  /// the accessory's id and name.
  final String slot, id, label;
  final RPart part;

  /// Its picture (RGBA, [width] by [height]; see-through where it is).
  final Uint8List picture;
  final int width, height;
}

// A head's outline by height (0 the chin, 1 the top): half its width,
// how far forward and how far back it reaches.
class _Outline {
  _Outline(this.chin, this.top);
  static const n = 16;
  final double chin, top;
  final wide = Float64List(n + 1);
  final front = Float64List(n + 1);
  final back = Float64List(n + 1);

  double _at(Float64List of, double h) {
    // (Above the crown and under the chin an outline closes to nothing:
    // the rule there is the nearest height with a real width.)
    final x = h.clamp(0.12, 0.86) * n;
    final i = x.floor().clamp(0, n - 1);
    return of[i] + (of[i + 1] - of[i]) * (x - i);
  }
}

/// The accessories of [design] on its body, each made by its own part of
/// the base set for the body's [spec] and fitted to the head of [model].
List<RWornAccessory> buildRealisticAccessories(
  RealisticDesign design,
  RModel model,
  FacetSpec spec,
) {
  if (design.accessories.isEmpty) return const [];
  final fit = RFit(model.f, realisticBase(model.sex), spec);
  final headJoint = facetJoints.indexOf('head');
  // The realistic head's outline (its skin, without the ears).
  final real = _Outline(spec.chinY, spec.height);
  V3 on(double deg, double h) => fit.place(
    RCorner(model.form.headPoint(deg, h).$1, {headJoint: 1.0})..head = 1,
  );
  for (var k = 0; k <= _Outline.n; k++) {
    final h = k / _Outline.n;
    real.wide[k] = on(90, h).$1.abs();
    real.front[k] = on(0, h).$3;
    real.back[k] = on(180, h).$3;
  }
  final out = <RWornAccessory>[];
  _Outline? made;
  for (final slot in PartSlot.accessories) {
    final id = design.accessories[slot.name];
    if (id == null) continue;
    final wear = realisticWearSpec(spec, {slot.name: id});
    final a = FacetParts.accessoryOf(wear, slot);
    if (a == null) continue;
    final m = FacetModel.build(wear, FacetLook.r1080);
    made ??= _outlineOf(m, spec);
    for (final (name, mesh, page, size) in [
      ('hat', m.parts['hat'], m.bodyPage, m.pageSize),
      ('acc', m.parts['acc'], m.bodyPage, m.pageSize),
      ('gear', m.parts['gear'], m.gearPage, m.gearSize),
      ('movers', m.moversAtRest, m.bodyPage, m.pageSize),
      ('gearMovers', m.gearMoversAtRest, m.gearPage, m.gearSize),
    ]) {
      if (mesh == null || page == null) continue;
      final own = out.where((w) => w.slot == slot.name).length;
      out.add(
        _piece(
          slot.name,
          id,
          a.label,
          own == 0 ? 'wear_${slot.name}' : 'wear_${slot.name}_$name',
          mesh,
          page,
          size,
          made,
          real,
          headJoint,
          a.hatLine != null,
        ),
      );
    }
  }
  return out;
}

// The outline of the head the base set builds for [spec]: its 'head'
// (and 'skull') triangles, sampled across each.
_Outline _outlineOf(FacetModel m, FacetSpec spec) {
  var top = spec.chinY + spec.head.height;
  final pts = <double>[];
  for (final name in const ['head', 'skull']) {
    final mesh = m.parts[name]?.mesh;
    if (mesh == null) continue;
    final p = mesh.positions, ix = mesh.indices;
    for (var t = 0; t + 2 < ix.length; t += 3) {
      final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
      const g = 6;
      for (var i = 0; i <= g; i++) {
        for (var j = 0; i + j <= g; j++) {
          final u = i / g, v = j / g, w = 1 - u - v;
          for (var k = 0; k < 3; k++) {
            pts.add(p[a + k] * u + p[b + k] * v + p[c + k] * w);
          }
        }
      }
    }
  }
  for (var i = 1; i < pts.length; i += 3) {
    if (pts[i] > top) top = pts[i];
  }
  final o = _Outline(spec.chinY, top);
  for (var i = 0; i < pts.length; i += 3) {
    final h = (pts[i + 1] - o.chin) / (o.top - o.chin) * _Outline.n;
    for (final k in {h.floor(), h.ceil()}) {
      if (k < 0 || k > _Outline.n) continue;
      if (pts[i].abs() > o.wide[k]) o.wide[k] = pts[i].abs();
      if (pts[i + 2] > o.front[k]) o.front[k] = pts[i + 2];
      if (pts[i + 2] < o.back[k]) o.back[k] = pts[i + 2];
    }
  }
  return o;
}

RWornAccessory _piece(
  String slot,
  String id,
  String label,
  String node,
  FacetMesh fm,
  Uint32List page,
  int size,
  _Outline made,
  _Outline real,
  int headJoint,
  bool hat,
) {
  final mesh = fm.mesh;
  final p = mesh.positions, nr = mesh.normals, uv = mesh.uvs;
  final n = p.length ~/ 3;
  // The part of the page it is painted on.
  var u0 = 1.0, v0 = 1.0, u1 = 0.0, v1 = 0.0;
  for (var i = 0; i < n; i++) {
    u0 = math.min(u0, uv[i * 2]);
    u1 = math.max(u1, uv[i * 2]);
    v0 = math.min(v0, uv[i * 2 + 1]);
    v1 = math.max(v1, uv[i * 2 + 1]);
  }
  final x0 = (u0 * size).floor().clamp(0, size - 1);
  final y0 = (v0 * size).floor().clamp(0, size - 1);
  final x1 = (u1 * size).ceil().clamp(x0 + 1, size);
  final y1 = (v1 * size).ceil().clamp(y0 + 1, size);
  final w = x1 - x0, h = y1 - y0;
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = page[(y0 + y) * size + x0 + x], o = (y * w + x) * 4;
      rgba[o] = (c >> 16) & 255;
      rgba[o + 1] = (c >> 8) & 255;
      rgba[o + 2] = c & 255;
      rgba[o + 3] = (c >> 24) & 255;
    }
  }
  final part = RPart(node, RPage.accessory, slot: slot);
  // From the head it was made on to this one, as one piece (its shape
  // kept): by the two heads' outlines at the height it is worn at. A
  // hat is worn at its rim, and was made to sit over hair, high on a
  // tall forehead: on this head it comes down to above the brows.
  var low = double.infinity, high = -double.infinity, sum = 0.0, count = 0;
  for (var i = 0; i < n; i++) {
    var on = 0.0;
    for (var k = 0; k < 4; k++) {
      if (fm.joints[i * 4 + k] == headJoint) on += fm.weights[i * 4 + k];
    }
    if (on < 0.5) continue;
    low = math.min(low, p[i * 3 + 1]);
    high = math.max(high, p[i * 3 + 1]);
    sum += p[i * 3 + 1];
    count++;
  }
  final yFrom = count == 0 ? made.chin : (hat ? low + 0.012 : sum / count);
  final t = (yFrom - made.chin) / (made.top - made.chin);
  final to = hat ? t - 0.06 : t;
  final yTo = real.chin + to * (real.top - real.chin);
  double ratio(Float64List a, Float64List b) {
    final was = made._at(a, t);
    // (A hat stands a little off the scalp, so the skin never shows
    // through it.)
    final k = was.abs() < 1e-6 ? 1.0 : (real._at(b, to) / was).clamp(0.5, 1.6);
    return hat ? k * 1.05 : k;
  }

  final kx = ratio(made.wide, real.wide);
  final kFront = ratio(made.front, real.front);
  final kBack = ratio(made.back, real.back);
  // (A hat is worn tipped back: level it sat like a plate on this
  // head, the back of the skull bare under it. Its rim's front stays.)
  final tilt = hat ? 0.16 : 0.0;
  final zRim = real._at(real.front, to);
  // (A hat's crown stays tall enough to clear the top of this head.)
  final ky = hat && high > yFrom + 0.02
      ? math.max(kx, (real.top + 0.02 + tilt * zRim - yTo) / (high - yFrom))
      : kx;
  for (var i = 0; i < n; i++) {
    final weight = <int, double>{};
    for (var k = 0; k < 4; k++) {
      final wk = fm.weights[i * 4 + k];
      if (wk > 0) {
        weight.update(fm.joints[i * 4 + k], (v) => v + wk, ifAbsent: () => wk);
      }
    }
    var at = (p[i * 3], p[i * 3 + 1], p[i * 3 + 2]);
    final onHead = weight[headJoint] ?? 0;
    if (onHead > 0) {
      final z = at.$3 >= 0 ? at.$3 * kFront : at.$3 * kBack;
      final moved = (
        at.$1 * kx,
        yTo +
            (at.$2 - yFrom) * (at.$2 > yFrom ? ky : kx) -
            tilt * (zRim - z).clamp(0.0, 1.0),
        z,
      );
      at = (
        at.$1 + (moved.$1 - at.$1) * onHead,
        at.$2 + (moved.$2 - at.$2) * onHead,
        at.$3 + (moved.$3 - at.$3) * onHead,
      );
    }
    part.add(
      at,
      (nr[i * 3], nr[i * 3 + 1], nr[i * 3 + 2]),
      (uv[i * 2] * size - x0) / w,
      (uv[i * 2 + 1] * size - y0) / h,
      weight,
    );
  }
  part.idx.addAll(mesh.indices);
  return RWornAccessory(slot, id, label, part, rgba, w, h);
}
