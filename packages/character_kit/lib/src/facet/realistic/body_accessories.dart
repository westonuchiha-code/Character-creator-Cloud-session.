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
  List<RPart> skin,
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
    // One of this style's own, made on this body's skin.
    final own = RAccessory.of(id);
    if (own != null) {
      if (own.slot == slot.name) out.addAll(own.build(RSkinOf(spec, skin)));
      continue;
    }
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

// ------------------------------------------- this style's own pieces

/// A body's skin as built: what this style's own accessories are laid
/// on, so each lies on this very body whatever its sliders.
class RSkinOf {
  RSkinOf(this.spec, this.parts);
  final FacetSpec spec;
  final List<RPart> parts;

  /// The skin's outline where a flat cut through [centre], square to
  /// [axis], meets the zones [zones]: [n] places round it in order,
  /// each with the skin's own joints there. Null if the cut misses.
  List<({V3 at, V3 out, Map<int, double> weight})>? loop(
    V3 centre,
    V3 axis,
    Set<String> zones, {
    int n = 56,
    double within = 0.014,
  }) {
    final len = math.sqrt(
      axis.$1 * axis.$1 + axis.$2 * axis.$2 + axis.$3 * axis.$3,
    );
    final a = (axis.$1 / len, axis.$2 / len, axis.$3 / len);
    // Two directions in the cut: across the body, and the third.
    var e1 = (1.0, 0.0, 0.0);
    final d1 = e1.$1 * a.$1;
    e1 = (e1.$1 - a.$1 * d1, -a.$2 * d1, -a.$3 * d1);
    final l1 = math.sqrt(e1.$1 * e1.$1 + e1.$2 * e1.$2 + e1.$3 * e1.$3);
    e1 = (e1.$1 / l1, e1.$2 / l1, e1.$3 / l1);
    final e2 = (
      a.$2 * e1.$3 - a.$3 * e1.$2,
      a.$3 * e1.$1 - a.$1 * e1.$3,
      a.$1 * e1.$2 - a.$2 * e1.$1,
    );
    final far = Float64List(n);
    final who = List<Map<int, double>?>.filled(n, null);
    for (final part in parts) {
      if (part.zone == null || !zones.contains(part.zone)) continue;
      for (var i = 0; i < part.count; i++) {
        final d = (
          part.pos[i * 3] - centre.$1,
          part.pos[i * 3 + 1] - centre.$2,
          part.pos[i * 3 + 2] - centre.$3,
        );
        final off = d.$1 * a.$1 + d.$2 * a.$2 + d.$3 * a.$3;
        if (off.abs() > within) continue;
        final x = d.$1 * e1.$1 + d.$2 * e1.$2 + d.$3 * e1.$3;
        final y = d.$1 * e2.$1 + d.$2 * e2.$2 + d.$3 * e2.$3;
        final r = math.sqrt(x * x + y * y);
        final k = ((math.atan2(y, x) / (2 * math.pi) + 1) % 1 * n).floor() % n;
        if (r > far[k]) {
          far[k] = r;
          who[k] = {
            for (var j = 0; j < 4; j++)
              if (part.weights[i * 4 + j] > 0)
                part.joints[i * 4 + j]: part.weights[i * 4 + j],
          };
        }
      }
    }
    if (who.every((w) => w == null)) return null;
    // (Places the cut found no corner in take their neighbours'.)
    for (var pass = 0; pass < n; pass++) {
      for (var k = 0; k < n; k++) {
        if (who[k] != null) continue;
        final l = (k + n - 1) % n, r = (k + 1) % n;
        final from = who[l] != null ? l : (who[r] != null ? r : -1);
        if (from < 0) continue;
        far[k] = far[from];
        who[k] = who[from];
      }
    }
    // (Evened out: the skin's corners are a coarse net.)
    var even = Float64List.fromList(far);
    for (var pass = 0; pass < 3; pass++) {
      final next = Float64List(n);
      for (var k = 0; k < n; k++) {
        next[k] = (even[(k + n - 1) % n] + 2 * even[k] + even[(k + 1) % n]) / 4;
      }
      even = next;
    }
    return [
      for (var k = 0; k < n; k++)
        () {
          final t = (k + 0.5) / n * 2 * math.pi;
          final c = math.cos(t), sn = math.sin(t);
          final out = (
            e1.$1 * c + e2.$1 * sn,
            e1.$2 * c + e2.$2 * sn,
            e1.$3 * c + e2.$3 * sn,
          );
          return (
            at: (
              centre.$1 + out.$1 * even[k],
              centre.$2 + out.$2 * even[k],
              centre.$3 + out.$3 * even[k],
            ),
            out: out,
            weight: who[k]!,
          );
        }(),
    ];
  }

  /// The skin's front at ([x], [y]) in the zones [zones]: where it
  /// is, and its joints there.
  ({V3 at, Map<int, double> weight})? front(
    double x,
    double y,
    Set<String> zones, {
    double reach = 0.02,
  }) {
    RPart? best;
    var bestI = -1, bestZ = -double.infinity;
    RPart? near;
    var nearI = -1, nearD = double.infinity;
    for (final part in parts) {
      if (part.zone == null || !zones.contains(part.zone)) continue;
      for (var i = 0; i < part.count; i++) {
        final dx = part.pos[i * 3] - x, dy = part.pos[i * 3 + 1] - y;
        final d = dx * dx + dy * dy;
        final z = part.pos[i * 3 + 2];
        if (d < reach * reach && z > bestZ) {
          bestZ = z;
          best = part;
          bestI = i;
        }
        if (z > 0 && d < nearD) {
          nearD = d;
          near = part;
          nearI = i;
        }
      }
    }
    final part = best ?? near;
    if (part == null) return null;
    final i = best != null ? bestI : nearI;
    return (
      at: (x, y, part.pos[i * 3 + 2]),
      weight: {
        for (var j = 0; j < 4; j++)
          if (part.weights[i * 4 + j] > 0)
            part.joints[i * 4 + j]: part.weights[i * 4 + j],
      },
    );
  }

  /// A flat ribbon along the closed line [line], lying on the skin
  /// ([out] points off it): [wide] across, [off] off the skin, its
  /// picture run once round it.
  RPart ribbon(
    String node,
    String slot,
    List<({V3 at, V3 out, Map<int, double> weight})> line,
    double wide,
    double off,
  ) {
    final part = RPart(node, RPage.accessory, slot: slot);
    final n = line.length;
    final run = Float64List(n + 1);
    for (var k = 0; k < n; k++) {
      final a = line[k].at, b = line[(k + 1) % n].at;
      final d = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
      run[k + 1] = run[k] + math.sqrt(d.$1 * d.$1 + d.$2 * d.$2 + d.$3 * d.$3);
    }
    for (var k = 0; k <= n; k++) {
      final r = line[k % n];
      final a = line[(k + n - 1) % n].at, b = line[(k + 1) % n].at;
      final t = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
      var side = (
        t.$2 * r.out.$3 - t.$3 * r.out.$2,
        t.$3 * r.out.$1 - t.$1 * r.out.$3,
        t.$1 * r.out.$2 - t.$2 * r.out.$1,
      );
      final l = math.sqrt(
        side.$1 * side.$1 + side.$2 * side.$2 + side.$3 * side.$3,
      );
      side = l < 1e-9
          ? (0.0, 1.0, 0.0)
          : (side.$1 / l, side.$2 / l, side.$3 / l);
      for (final (v, h) in const [(0.0, 0.5), (1.0, -0.5)]) {
        part.add(
          (
            r.at.$1 + r.out.$1 * off + side.$1 * wide * h,
            r.at.$2 + r.out.$2 * off + side.$2 * wide * h,
            r.at.$3 + r.out.$3 * off + side.$3 * wide * h,
          ),
          r.out,
          run[k] / run[n],
          v,
          r.weight,
        );
      }
      if (k > 0) {
        final i = k * 2;
        part.idx.addAll([i - 2, i - 1, i, i, i - 1, i + 1]);
      }
    }
    return part;
  }

  /// A band lying on the skin round [ring] (a [loop]): [wide] across
  /// (along [axis]), [off] off the skin, its picture run once round it.
  RPart band(
    String node,
    String slot,
    List<({V3 at, V3 out, Map<int, double> weight})> ring,
    V3 axis,
    double wide,
    double off,
  ) {
    final len = math.sqrt(
      axis.$1 * axis.$1 + axis.$2 * axis.$2 + axis.$3 * axis.$3,
    );
    final a = (axis.$1 / len, axis.$2 / len, axis.$3 / len);
    final part = RPart(node, RPage.accessory, slot: slot);
    final n = ring.length;
    for (var k = 0; k <= n; k++) {
      final r = ring[k % n];
      for (final (v, side) in const [(0.0, 0.5), (1.0, -0.5)]) {
        part.add(
          (
            r.at.$1 + r.out.$1 * off + a.$1 * wide * side,
            r.at.$2 + r.out.$2 * off + a.$2 * wide * side,
            r.at.$3 + r.out.$3 * off + a.$3 * wide * side,
          ),
          r.out,
          k / n,
          v,
          r.weight,
        );
      }
      if (k > 0) {
        final i = k * 2;
        part.idx.addAll([i - 2, i - 1, i, i, i - 1, i + 1]);
      }
    }
    return part;
  }
}

/// One of the realistic style's own accessories.
class RAccessory {
  const RAccessory(this.id, this.slot, this.label, this.build);
  final String id, slot, label;
  final List<RWornAccessory> Function(RSkinOf skin) build;

  static RAccessory? of(String id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Every one, in the order to show them.
  static const all = [
    RAccessory('r_chain_gold', 'neck', 'Gold chain', _goldChain),
    RAccessory('r_chain_silver', 'neck', 'Silver chain', _silverChain),
    RAccessory('r_watch_steel', 'wrists', 'Steel watch', _steelWatch),
    RAccessory('r_watch_leather', 'wrists', 'Leather watch', _leatherWatch),
    RAccessory('r_bracelet_gold', 'wrists', 'Gold bracelet', _goldBracelet),
  ];
}

List<RWornAccessory> _goldChain(RSkinOf s) =>
    _chain(s, 'r_chain_gold', 'Gold chain', const (0.86, 0.66, 0.24));
List<RWornAccessory> _silverChain(RSkinOf s) =>
    _chain(s, 'r_chain_silver', 'Silver chain', const (0.78, 0.79, 0.82));

// A chain: from the nape, over the shoulders' slope, down onto the
// chest; curb links painted in its metal.
List<RWornAccessory> _chain(RSkinOf s, String id, String label, V3 metal) {
  final sp = s.spec;
  // Round the back of the neck at its foot; from its sides it hangs
  // onto the chest.
  // (At the height the neck is a neck: lower, on a broad man, the
  // cut runs out over the shoulders' slope and the chain stands off.)
  List<({V3 at, V3 out, Map<int, double> weight})>? ring;
  for (var up = 0.012; up < 0.07; up += 0.006) {
    ring = s.loop((0.0, sp.neckY + up, 0.0), const (0.0, 1.0, 0.0), const {
      'neck',
    }, n: 40);
    if (ring == null) continue;
    var wide = 0.0;
    for (final r in ring) {
      wide = math.max(wide, r.at.$1.abs());
    }
    if (wide <= sp.neckR * 1.25) break;
  }
  if (ring == null) return const [];
  final back = [
    for (final r in ring)
      if (r.out.$3 < -0.05) r,
  ];
  if (back.length < 4) return const [];
  final right = back.first.at, left = back.last.at;
  final yLow = sp.chestY + (sp.shoulderY - sp.chestY) * 0.8;
  const zones = {'neck', 'chest'};
  final hang = <({V3 at, V3 out, Map<int, double> weight})>[];
  const m = 36;
  final z = Float64List(m + 1);
  final found = <({V3 at, Map<int, double> weight})>[];
  for (var k = 0; k <= m; k++) {
    final t = k / m * 2 - 1; // (from the left side round to the right)
    final x = (t < 0 ? -left.$1 : right.$1) * t;
    final y = yLow + ((t < 0 ? left.$2 : right.$2) - yLow) * t * t;
    final p = s.front(x, y, zones);
    if (p == null) return const [];
    found.add(p);
    z[k] = p.at.$3;
  }
  z[0] = left.$3;
  z[m] = right.$3;
  for (var pass = 0; pass < 2; pass++) {
    for (var k = 1; k < m; k++) {
      z[k] = math.max(z[k], (z[k - 1] + 2 * z[k] + z[k + 1]) / 4);
    }
  }
  for (var k = 1; k < m; k++) {
    final p = found[k];
    // (Off the skin: mostly forwards, a little out to the side.)
    final side = (p.at.$1 / 0.2).clamp(-0.6, 0.6);
    hang.add((
      at: (p.at.$1, p.at.$2, z[k]),
      out: (side, 0.25, math.sqrt(1 - side * side - 0.0625)),
      weight: p.weight,
    ));
  }
  final line = [...back, ...hang];
  final part = s.ribbon('wear_neck', 'neck', line, 0.011, 0.004);
  const w = 1024, h = 16;
  final px = _links(metal, 110, w, h);
  return [RWornAccessory('neck', id, label, part, px, w, h)];
}

// Curb links in a metal, run along a picture [w] by [h].
Uint8List _links(V3 metal, int links, int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      // Curb links: ovals leaning one way, each over the next.
      final u = x / w * links, f = u - u.floor() - 0.5;
      final v = (y + 0.5) / h - 0.5;
      final lean = v * 0.5;
      final ex = (f + lean) / 0.56, ey = v / 0.46;
      final r = math.sqrt(ex * ex + ey * ey);
      if (r > 1) continue;
      // (Round wire: bright along its top, dark at its edge and in
      // the link's eye.)
      final eye = math.sqrt(ex * ex / 0.2 + ey * ey / 0.16);
      var lit = 0.55 + 0.6 * (1 - (r - 0.62).abs() / 0.38).clamp(0.0, 1.0);
      if (eye < 1) lit = 0.32 + 0.2 * eye;
      lit *= 0.82 + 0.3 * (0.5 - v);
      final o = (y * w + x) * 4;
      px[o] = (metal.$1 * lit * 255).round().clamp(0, 255);
      px[o + 1] = (metal.$2 * lit * 255).round().clamp(0, 255);
      px[o + 2] = (metal.$3 * lit * 255).round().clamp(0, 255);
      px[o + 3] = 255;
    }
  }
  return px;
}

List<RWornAccessory> _steelWatch(RSkinOf s) => _watch(
  s,
  'r_watch_steel',
  'Steel watch',
  const (0.72, 0.74, 0.77),
  const (0.07, 0.09, 0.13),
  steel: true,
);
List<RWornAccessory> _leatherWatch(RSkinOf s) => _watch(
  s,
  'r_watch_leather',
  'Leather watch',
  const (0.36, 0.2, 0.1),
  const (0.92, 0.9, 0.84),
  steel: false,
);
List<RWornAccessory> _goldBracelet(RSkinOf s) {
  final w = _wrist(s, -1, 0.012);
  if (w == null) return const [];
  final part = s.ribbon('wear_wrists', 'wrists', w.ring, 0.009, 0.003);
  return [
    RWornAccessory(
      'wrists',
      'r_bracelet_gold',
      'Gold bracelet',
      part,
      _links(const (0.86, 0.66, 0.24), 30, 512, 16),
      512,
      16,
    ),
  ];
}

// A wrist ([side] 1 the left, -1 the right): the skin's outline round
// the forearm [up] above its end, and the forearm's line there.
({List<({V3 at, V3 out, Map<int, double> weight})> ring, V3 axis})? _wrist(
  RSkinOf s,
  int side,
  double up,
) {
  final zone = 'foreArm${side > 0 ? 'L' : 'R'}';
  RPart? arm;
  for (final p in s.parts) {
    if (p.zone == zone) arm = p;
  }
  if (arm == null || arm.count < 8) return null;
  // The forearm's line: from its upper end's middle to its lower's.
  var top = -double.infinity, low = double.infinity;
  for (var i = 0; i < arm.count; i++) {
    top = math.max(top, arm.pos[i * 3 + 1]);
    low = math.min(low, arm.pos[i * 3 + 1]);
  }
  V3 middle(bool Function(double y) of) {
    var x = 0.0, y = 0.0, z = 0.0, n = 0;
    for (var i = 0; i < arm!.count; i++) {
      if (!of(arm.pos[i * 3 + 1])) continue;
      x += arm.pos[i * 3];
      y += arm.pos[i * 3 + 1];
      z += arm.pos[i * 3 + 2];
      n++;
    }
    return (x / n, y / n, z / n);
  }

  final third = (top - low) / 3;
  final a = middle((y) => y > top - third), b = middle((y) => y < low + third);
  var axis = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
  final len = math.sqrt(
    axis.$1 * axis.$1 + axis.$2 * axis.$2 + axis.$3 * axis.$3,
  );
  axis = (axis.$1 / len, axis.$2 / len, axis.$3 / len);
  // Its end: the furthest along it.
  var end = -double.infinity;
  for (var i = 0; i < arm.count; i++) {
    end = math.max(
      end,
      (arm.pos[i * 3] - a.$1) * axis.$1 +
          (arm.pos[i * 3 + 1] - a.$2) * axis.$2 +
          (arm.pos[i * 3 + 2] - a.$3) * axis.$3,
    );
  }
  final at = end - up;
  final centre = (
    a.$1 + axis.$1 * at,
    a.$2 + axis.$2 * at,
    a.$3 + axis.$3 * at,
  );
  final ring = s.loop(centre, axis, {zone}, n: 28, within: 0.035);
  return ring == null ? null : (ring: ring, axis: axis);
}

// A watch on the left wrist: a strap round it and a round case on the
// back of the wrist, the dial painted.
List<RWornAccessory> _watch(
  RSkinOf s,
  String id,
  String label,
  V3 strap,
  V3 dial, {
  required bool steel,
}) {
  final w = _wrist(s, 1, 0.022);
  if (w == null) return const [];
  final ring = w.ring, a = w.axis, n = ring.length;
  final part = RPart('wear_wrists', RPage.accessory, slot: 'wrists');
  const wide = 0.019, off = 0.0028;
  for (var k = 0; k <= n; k++) {
    final r = ring[k % n];
    for (final (v, h) in const [(0.0, 0.5), (0.48, -0.5)]) {
      part.add(
        (
          r.at.$1 + r.out.$1 * off + a.$1 * wide * h,
          r.at.$2 + r.out.$2 * off + a.$2 * wide * h,
          r.at.$3 + r.out.$3 * off + a.$3 * wide * h,
        ),
        r.out,
        k / n * 0.74,
        v,
        r.weight,
      );
    }
    if (k > 0) {
      final i = k * 2;
      part.idx.addAll([i - 2, i - 1, i, i, i - 1, i + 1]);
    }
  }
  // The case: on the back of the wrist (the side turned out and up).
  var best = ring.first, most = -double.infinity;
  for (final r in ring) {
    final d = r.out.$1 + 0.15 * r.out.$2;
    if (d > most) {
      most = d;
      best = r;
    }
  }
  final o = best.out;
  final t = (
    a.$2 * o.$3 - a.$3 * o.$2,
    a.$3 * o.$1 - a.$1 * o.$3,
    a.$1 * o.$2 - a.$2 * o.$1,
  );
  const rad = 0.0185, high = 0.0075;
  final first = part.count;
  V3 on(double u, double v, double h) => (
    best.at.$1 + o.$1 * h + a.$1 * u + t.$1 * v,
    best.at.$2 + o.$2 * h + a.$2 * u + t.$2 * v,
    best.at.$3 + o.$3 * h + a.$3 * u + t.$3 * v,
  );
  // (Its picture: the right quarter of the page, a circle.)
  (double, double) uv(double c, double sn, double k) =>
      (0.875 + 0.115 * c * k, 0.5 + 0.46 * sn * k);
  part.add(on(0, 0, high), o, 0.875, 0.5, best.weight);
  const m = 14;
  for (var k = 0; k < m; k++) {
    final ang = k / m * 2 * math.pi, c = math.cos(ang), sn = math.sin(ang);
    final (u1, v1) = uv(c, sn, 0.9);
    part.add(on(rad * c, rad * sn, high), o, u1, v1, best.weight);
    final (u2, v2) = uv(c, sn, 1);
    part.add(on(rad * c, rad * sn, off), o, u2, v2, best.weight);
  }
  for (var k = 0; k < m; k++) {
    final i = first + 1 + k * 2, j = first + 1 + (k + 1) % m * 2;
    part.idx.addAll([first, i, j, i, i + 1, j, j, i + 1, j + 1]);
  }
  const pw = 512, ph = 128;
  final px = Uint8List(pw * ph * 4);
  void put(int x, int y, V3 c, double lit) {
    final i = (y * pw + x) * 4;
    px[i] = (c.$1 * lit * 255).round().clamp(0, 255);
    px[i + 1] = (c.$2 * lit * 255).round().clamp(0, 255);
    px[i + 2] = (c.$3 * lit * 255).round().clamp(0, 255);
    px[i + 3] = 255;
  }

  final rnd = math.Random(7);
  // The strap: the page's top half, three quarters of its width.
  for (var y = 0; y < ph ~/ 2; y++) {
    for (var x = 0; x < pw * 3 ~/ 4 + 2; x++) {
      final v = (y + 0.5) / (ph / 2) - 0.5;
      var lit = 0.9 + 0.25 * (0.3 - v.abs());
      if (steel) {
        // Links: bars across, a darker line between; brushed.
        final f = (x / 12) % 1;
        lit *= f < 0.12 ? 0.45 : 0.85 + 0.25 * math.sin(f * math.pi);
        if ((v.abs() - 0.2).abs() < 0.025) lit *= 0.6;
        lit *= 0.96 + 0.08 * rnd.nextDouble();
      } else {
        // Leather: a grain, a stitch line near each edge.
        lit *= 0.9 + 0.2 * rnd.nextDouble();
        if ((v.abs() - 0.38).abs() < 0.03) lit *= (x ~/ 5).isEven ? 1.7 : 0.75;
        if (v.abs() > 0.46) lit *= 0.6;
      }
      put(x, y, strap, lit);
    }
  }
  // The case and dial: a circle in the right quarter.
  const steelC = (0.74, 0.76, 0.79);
  for (var y = 0; y < ph; y++) {
    for (var x = pw * 3 ~/ 4 + 4; x < pw; x++) {
      final dx = (x + 0.5 - pw * 0.875) / (pw * 0.115);
      final dy = (y + 0.5 - ph * 0.5) / (ph * 0.46);
      final r = math.sqrt(dx * dx + dy * dy);
      if (r > 1) continue;
      if (r > 0.9) {
        put(x, y, steelC, 0.5 + 0.3 * (1 - dy)); // (the case's side)
      } else if (r > 0.7) {
        // The bezel: bright towards the light, a dark inner edge.
        put(x, y, steelC, r < 0.74 ? 0.45 : 0.75 + 0.35 * (-dx - dy) / 1.4);
      } else {
        final q = r / 0.7, ang = math.atan2(dy, dx);
        var c = dial, lit = 1.0 + 0.25 * (0.5 - q) - 0.2 * dy;
        final light = dial.$1 > 0.5;
        final mark = light ? const (0.12, 0.1, 0.08) : const (0.9, 0.9, 0.86);
        // Hour marks, and the hands at ten past ten.
        final hour = (ang / (math.pi / 6)) % 1;
        if (q > 0.74 && q < 0.92 && (hour < 0.09 || hour > 0.91)) {
          c = mark;
          lit = 1;
        }
        double near(double to, double long, double thick) {
          final ex = math.cos(to), ey = math.sin(to);
          final al = dx / 0.7 * ex + dy / 0.7 * ey;
          final ac = (dx / 0.7 * ey - dy / 0.7 * ex).abs();
          return al > -0.08 && al < long && ac < thick ? 1 : 0;
        }

        if (near(-2.62, 0.5, 0.06) + near(-0.52, 0.72, 0.045) > 0 || q < 0.07) {
          c = mark;
          lit = 1;
        }
        // (The glass: a soft shine across the top left.)
        final g = (dx + dy + 0.55) / 0.22;
        lit += 0.18 * math.exp(-g * g);
        put(x, y, c, lit);
      }
    }
  }
  return [RWornAccessory('wrists', id, label, part, px, pw, ph)];
}
