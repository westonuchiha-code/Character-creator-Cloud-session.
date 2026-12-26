// What a realistic body wears in its accessory slots: the base set's own
// accessory parts (hats, glasses, earrings, necklaces, wrists...), built
// on the body's spec as they are for any character, then moved from the
// head they were made for onto the realistic head.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'body_figure.dart' show V3, realisticBindArm;
import 'face_paint.dart';
import '../body.dart' show facetBindJoints;
import '../character.dart';
import '../mesh.dart';
import '../parts.dart';
import '../spec.dart';
import '../wardrobe/fabric.dart' show clothAt, metalLike;
import '../wardrobe/material_tiles.g.dart';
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
    this.height, {
    this.covers = const [],
  });

  /// The skin zones it hides (shoes: the feet).
  final List<String> covers;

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
    final build = own?.build;
    if (own != null && build != null) {
      if (own.slot == slot.name) {
        out.addAll(build(RSkinOf(spec, skin, model)));
      }
      continue;
    }
    // One kept from the base set: its part, fitted to this head.
    final from = own?.from ?? id;
    final wear = realisticWearSpec(spec, {slot.name: from});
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
      final before = out.where((w) => w.slot == slot.name).length;
      out.add(
        _piece(
          slot.name,
          id,
          own?.label ?? a.label,
          before == 0 ? 'wear_${slot.name}' : 'wear_${slot.name}_$name',
          mesh,
          page,
          size,
          made,
          real,
          headJoint,
          a.hatLine != null,
          own?.tint,
        ),
      );
    }
  }
  // Shoes and clothes: this style's own, in the same map under
  // 'shoes', 'bottom' and 'top'.
  // (Hair too, under 'hair': pressed flat on the skull while a hat is
  // worn over it, so the hat fits.)
  for (final slot in const ['shoes', 'bottom', 'top', 'hair']) {
    final worn = RAccessory.of(design.accessories[slot] ?? '');
    // (A garment of the base set's own wardrobe: cut and painted by the
    // base set for this body's measurements.)
    if (worn == null && (slot == 'top' || slot == 'bottom')) {
      final kept = _carried(slot, design.accessories[slot] ?? '', spec);
      if (kept != null) out.add(kept);
      continue;
    }
    final make = worn?.build;
    if (worn != null && worn.slot == slot && make != null) {
      out.addAll(
        make(
          RSkinOf(
            spec,
            skin,
            model,
          )..underHat = RAccessory.of(design.accessories['head'] ?? '') != null,
        ),
      );
    }
  }
  return out;
}

// A top or a bottom of the base set's wardrobe ([id]) on the body
// [spec]: the base set builds the body wearing it and the same body
// bare; what it painted differently is the garment's cloth, and the
// triangles drawn with it are the garment. Its picture is see-through
// where there is no cloth.
RWornAccessory? _carried(String slot, String id, FacetSpec spec) {
  final top = slot == 'top';
  final FacetPart? of = top ? FacetParts.top(id) : FacetParts.bottom(id);
  if (of == null) return null;
  final label = of.label;
  // (Its first colourway; and the same garment in another colour, to
  // tell its cloth from the skin: only the cloth changes.)
  final channel = top ? ColorChannel.top : ColorChannel.bottom;
  final colour = of.colorways.isEmpty
      ? (top ? 0xFFE4E2DE : 0xFF7C9CC2)
      : of.colorways.first.colors[channel] ?? 0xFFE4E2DE;
  FacetSpec? dressed(int c) => realisticClothesSpec(
    spec,
    top: top ? id : null,
    bottom: top ? null : id,
    topColor: top ? c : null,
    bottomColor: top ? null : c,
  );
  final worn = dressed(colour), other = dressed(colour ^ 0x00808080);
  if (worn == null || other == null) return null;
  final m = FacetModel.build(worn, FacetLook.r1080);
  final size = m.pageSize, page = m.bodyPage;
  final skin = FacetModel.build(other, FacetLook.r1080).bodyPage;
  if (skin.length != page.length) return null;
  // (Its thread, buttons and prints keep their colours: cloth is also
  // whatever lies within two texels of cloth.)
  final isCloth = Uint8List(size * size);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      if (page[y * size + x] == skin[y * size + x]) continue;
      for (var dy = -2; dy <= 2; dy++) {
        for (var dx = -2; dx <= 2; dx++) {
          final yy = y + dy, xx = x + dx;
          if (yy >= 0 && yy < size && xx >= 0 && xx < size) {
            isCloth[yy * size + xx] = 1;
          }
        }
      }
    }
  }
  bool cloth(double u, double v) {
    final x = (u * size).floor().clamp(0, size - 1);
    final y = (v * size).floor().clamp(0, size - 1);
    return isCloth[y * size + x] == 1;
  }

  final part = RPart('wear_$slot', RPage.accessory, slot: slot);
  final bind = facetBindJoints(worn);
  final corners = <(double, double)>[];
  var u0 = 1.0, v0 = 1.0, u1 = 0.0, v1 = 0.0;
  for (final name in const ['body', 'under', 'tail', 'skirt', 'hem']) {
    final fm = m.parts[name];
    if (fm == null) continue;
    final mesh = fm.mesh;
    final p = mesh.positions, nr = mesh.normals, uv = mesh.uvs;
    final made = <int, int>{};
    final idx = mesh.indices;
    for (var t = 0; t + 2 < idx.length; t += 3) {
      final a = idx[t], b = idx[t + 1], c = idx[t + 2];
      final mu = (uv[a * 2] + uv[b * 2] + uv[c * 2]) / 3;
      final mv = (uv[a * 2 + 1] + uv[b * 2 + 1] + uv[c * 2 + 1]) / 3;
      var on = cloth(mu, mv) ? 1 : 0;
      for (final k in [a, b, c]) {
        if (cloth(
          mu + (uv[k * 2] - mu) * 0.7,
          mv + (uv[k * 2 + 1] - mv) * 0.7,
        )) {
          on++;
        }
      }
      if (on < 2) continue;
      for (final k in [a, b, c]) {
        part.idx.add(
          made.putIfAbsent(k, () {
            final weight = <int, double>{};
            for (var j = 0; j < 4; j++) {
              final wk = fm.weights[k * 4 + j];
              if (wk > 0) {
                weight.update(
                  fm.joints[k * 4 + j],
                  (v) => v + wk,
                  ifAbsent: () => wk,
                );
              }
            }
            final u = uv[k * 2], v = uv[k * 2 + 1];
            u0 = math.min(u0, u);
            u1 = math.max(u1, u);
            v0 = math.min(v0, v);
            v1 = math.max(v1, v);
            corners.add((u, v));
            // (The base set builds a body with its arms straight down;
            // this skin is bound with them out in an A: a sleeve is
            // swung out with its arm, about the shoulder.)
            var at = (p[k * 3], p[k * 3 + 1], p[k * 3 + 2]);
            var facing = (nr[k * 3], nr[k * 3 + 1], nr[k * 3 + 2]);
            for (final (side, joint) in const [(1.0, 'L'), (-1.0, 'R')]) {
              var on = 0.0;
              weight.forEach((j, w) {
                final name = facetJoints[j];
                if (name.endsWith(joint) &&
                    (name.contains('Arm') || name.startsWith('hand'))) {
                  on += w;
                }
              });
              if (on <= 0) continue;
              final about = bind['upperArm$joint']!;
              final turn = side * realisticBindArm * math.pi / 180 * on;
              final c = math.cos(turn), sn = math.sin(turn);
              final dx = at.$1 - about.x, dy = at.$2 - about.y;
              at = (
                about.x + dx * c - dy * sn,
                about.y + dx * sn + dy * c,
                at.$3,
              );
              facing = (
                facing.$1 * c - facing.$2 * sn,
                facing.$1 * sn + facing.$2 * c,
                facing.$3,
              );
            }
            return part.add(at, facing, u, v, weight);
          }),
        );
      }
    }
  }
  if (part.count == 0) return null;
  final x0 = (u0 * size).floor().clamp(0, size - 1);
  final y0 = (v0 * size).floor().clamp(0, size - 1);
  final x1 = (u1 * size).ceil().clamp(x0 + 1, size);
  final y1 = (v1 * size).ceil().clamp(y0 + 1, size);
  final w = x1 - x0, h = y1 - y0;
  final rgba = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y0 + y) * size + x0 + x, o = (y * w + x) * 4;
      final c = page[i];
      rgba[o] = (c >> 16) & 255;
      rgba[o + 1] = (c >> 8) & 255;
      rgba[o + 2] = c & 255;
      rgba[o + 3] = isCloth[i] == 1 ? 255 : 0;
    }
  }
  for (final (k, (u, v)) in corners.indexed) {
    part.uv[k * 2] = (u * size - x0) / w;
    part.uv[k * 2 + 1] = (v * size - y0) / h;
  }
  return RWornAccessory(
    slot,
    id,
    label,
    part,
    rgba,
    w,
    h,
    covers: top
        ? const [
            'chest',
            'belly',
            'upperArmTopL',
            'upperArmTopR',
            'upperArmBottomL',
            'upperArmBottomR',
          ]
        : const [
            'hips',
            'thighL',
            'thighR',
            'shinTopL',
            'shinTopR',
            'shinBottomL',
            'shinBottomR',
          ],
  );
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
  V3? tint,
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
  if (tint != null) _recolour(rgba, tint);
  return RWornAccessory(slot, id, label, part, rgba, w, h);
}

// ------------------------------------------- this style's own pieces

/// A body's skin as built: what this style's own accessories are laid
/// on, so each lies on this very body whatever its sliders.
class RSkinOf {
  RSkinOf(this.spec, this.parts, this.model);

  /// Whether a hat is worn (hair lies flat under it).
  bool underHat = false;
  final RModel model;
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

// A kept piece's picture in the realistic look: its cloth in [tint]
// (duller, darker than the base set's flat colour), its shading and
// its own neutral parts (white labels, dark trim) kept.
void _recolour(Uint8List rgba, V3 tint) {
  var sum = 0.0, n = 0;
  for (var i = 0; i < rgba.length; i += 4) {
    if (rgba[i + 3] == 0) continue;
    sum += 0.3 * rgba[i] + 0.59 * rgba[i + 1] + 0.11 * rgba[i + 2];
    n++;
  }
  if (n == 0) return;
  final mean = sum / n;
  for (var i = 0; i < rgba.length; i += 4) {
    if (rgba[i + 3] == 0) continue;
    final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
    final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
    // (How coloured it is: only the coloured cloth takes the tint.)
    final sat = hi == 0 ? 0.0 : ((hi - lo) / hi / 0.3).clamp(0.0, 1.0);
    final lum = (0.3 * r + 0.59 * g + 0.11 * b) / mean;
    for (final (k, t) in [(0, tint.$1), (1, tint.$2), (2, tint.$3)]) {
      final to = t * lum * 255;
      rgba[i + k] = (rgba[i + k] + (to - rgba[i + k]) * sat).round().clamp(
        0,
        255,
      );
    }
  }
}

/// One of the realistic style's accessories: its own ([build]: made on
/// the body's skin), or one kept from the base set ([from]: that part's
/// id, fitted to this head and its cloth recoloured to [tint]).
class RAccessory {
  const RAccessory(this.id, this.slot, this.label, this.build)
    : from = null,
      tint = null;
  const RAccessory.kept(this.id, this.slot, this.label, this.from, [this.tint])
    : build = null;
  final String id, slot, label;
  final List<RWornAccessory> Function(RSkinOf skin)? build;
  final String? from;
  final V3? tint;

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
    RAccessory('r_beanie_charcoal', 'head', 'Knit beanie', _beanieCharcoal),
    RAccessory('r_beanie_rust', 'head', 'Rust beanie', _beanieRust),
    RAccessory('r_cap_black', 'head', 'Black cap', _capBlack),
    RAccessory('r_cap_olive', 'head', 'Olive cap', _capOlive),
    RAccessory('r_shades_black', 'face', 'Sunglasses', _shades),
    RAccessory('r_studs_diamond', 'ears', 'Diamond studs', _studsDiamond),
    RAccessory('r_studs_gold', 'ears', 'Gold studs', _studsGold),
    RAccessory('r_watch_steel', 'wrists', 'Steel watch', _steelWatch),
    RAccessory('r_watch_leather', 'wrists', 'Leather watch', _leatherWatch),
    RAccessory('r_bracelet_gold', 'wrists', 'Gold bracelet', _goldBracelet),
    RAccessory('r_hair_buzz_black', 'hair', 'Buzz cut, black', _hairBuzzBlack),
    RAccessory('r_hair_buzz_brown', 'hair', 'Buzz cut, brown', _hairBuzzBrown),
    RAccessory(
      'r_hair_crop_black',
      'hair',
      'Short crop, black',
      _hairCropBlack,
    ),
    RAccessory(
      'r_hair_crop_brown',
      'hair',
      'Short crop, brown',
      _hairCropBrown,
    ),
    RAccessory(
      'r_hair_crop_blonde',
      'hair',
      'Short crop, blonde',
      _hairCropBlonde,
    ),
    RAccessory('r_hair_afro_black', 'hair', 'Afro, black', _hairAfroBlack),
    RAccessory('r_hair_afro_brown', 'hair', 'Afro, brown', _hairAfroBrown),
    RAccessory('r_hair_bob_black', 'hair', 'Bob, black', _hairBobBlack),
    RAccessory('r_hair_bob_brown', 'hair', 'Bob, brown', _hairBobBrown),
    RAccessory('r_hair_bob_blonde', 'hair', 'Bob, blonde', _hairBobBlonde),
    RAccessory('r_hair_long_black', 'hair', 'Long, black', _hairLongBlack),
    RAccessory('r_hair_long_brown', 'hair', 'Long, brown', _hairLongBrown),
    RAccessory('r_hair_long_blonde', 'hair', 'Long, blonde', _hairLongBlonde),
    RAccessory('r_tee_white', 'top', 'White T-shirt', _teeWhite),
    RAccessory('r_tee_black', 'top', 'Black T-shirt', _teeBlack),
    RAccessory('r_longsleeve_navy', 'top', 'Navy long-sleeve', _longNavy),
    RAccessory('r_hoodie_grey', 'top', 'Grey hoodie', _hoodieGrey),
    RAccessory('r_hoodie_red', 'top', 'Red hoodie', _hoodieRed),
    RAccessory('r_jeans_blue', 'bottom', 'Blue jeans', _jeansBlue),
    RAccessory('r_jeans_black', 'bottom', 'Black jeans', _jeansBlack),
    RAccessory('r_sweats_grey', 'bottom', 'Grey sweatpants', _sweatsGrey),
    RAccessory('r_shorts_denim', 'bottom', 'Denim shorts', _shortsDenim),
    RAccessory('r_shorts_khaki', 'bottom', 'Khaki shorts', _shortsKhaki),
    RAccessory('r_skirt_denim', 'bottom', 'Denim skirt', _skirtDenim),
    RAccessory('r_skirt_black', 'bottom', 'Black pleated skirt', _skirtBlack),
    RAccessory('r_sneaker_white', 'shoes', 'White sneakers', _sneakerWhite),
    RAccessory('r_hightop_black', 'shoes', 'Black high-tops', _hightopBlack),
    RAccessory('r_skate_navy', 'shoes', 'Navy skate shoes', _skateNavy),
    RAccessory('r_boot_tan', 'shoes', 'Tan work boots', _bootTan),
    // Kept from the base set, after this style's own.
    RAccessory.kept(
      'k_snapback_navy',
      'head',
      'Snapback',
      'hat_snapback_flat',
      (0.12, 0.15, 0.24),
    ),
    RAccessory.kept('k_bucket_khaki', 'head', 'Bucket hat', 'hat_bucket_soft', (
      0.5,
      0.45,
      0.33,
    )),
    RAccessory.kept('k_fedora_brown', 'head', 'Fedora', 'hat_fedora_band', (
      0.24,
      0.17,
      0.12,
    )),
    RAccessory.kept(
      'k_glasses_round',
      'face',
      'Round glasses',
      'face_round_wood',
    ),
    RAccessory.kept(
      'k_glasses_square',
      'face',
      'Square glasses',
      'face_thick_rectangle',
    ),
    RAccessory.kept('k_hoops', 'ears', 'Hoops', 'ear_big_hoop'),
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
      // (The Metal Lab's own gold or silver, lit as the link is.)
      final c = _metal(metal, x, y);
      px[o] = (c.$1 * lit * 255).round().clamp(0, 255);
      px[o + 1] = (c.$2 * lit * 255).round().clamp(0, 255);
      px[o + 2] = (c.$3 * lit * 255).round().clamp(0, 255);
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
        put(x, y, _metal(strap, x, y), lit);
        continue;
      } else {
        // Leather: a grain, a stitch line near each edge.
        lit *= 1 + 0.3 * _grain('leather', x, y);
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
        put(
          x,
          y,
          _metal(steelC, x, y),
          0.5 + 0.3 * (1 - dy),
        ); // (the case's side)
      } else if (r > 0.7) {
        // The bezel: bright towards the light, a dark inner edge.
        put(
          x,
          y,
          _metal(steelC, x, y),
          r < 0.74 ? 0.45 : 0.75 + 0.35 * (-dx - dy) / 1.4,
        );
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

// ------------------------------------------------------ on the head

List<RWornAccessory> _shades(RSkinOf s) {
  final frame = RealisticBody.glassesFrame(s.model, s.spec);
  final part = RPart('wear_face', RPage.accessory, slot: 'face');
  for (var i = 0; i < frame.count; i++) {
    part.add(
      (frame.pos[i * 3], frame.pos[i * 3 + 1], frame.pos[i * 3 + 2]),
      (frame.nor[i * 3], frame.nor[i * 3 + 1], frame.nor[i * 3 + 2]),
      frame.uv[i * 2],
      frame.uv[i * 2 + 1],
      {
        for (var k = 0; k < 4; k++)
          if (frame.weights[i * 4 + k] > 0)
            frame.joints[i * 4 + k]: frame.weights[i * 4 + k],
      },
    );
  }
  part.idx.addAll(frame.idx);
  // The glasses' own picture, the frame black and thicker, the lenses
  // dark: what the wire closes in (not reached from the picture's edge).
  const n = RFacePainter.glassesSize;
  final src = RFacePainter.glassesPicture;
  final wire = Uint8List(n * n);
  for (var i = 0; i < n * n; i++) {
    if (src[i * 4 + 3] > 90) wire[i] = 1;
  }
  final outside = Uint8List(n * n);
  final todo = <int>[];
  void seed(int x, int y) {
    final i = y * n + x;
    if (wire[i] == 0 && outside[i] == 0) {
      outside[i] = 1;
      todo.add(i);
    }
  }

  for (var k = 0; k < n; k++) {
    seed(k, 0);
    seed(k, n - 1);
    seed(0, k);
    seed(n - 1, k);
  }
  while (todo.isNotEmpty) {
    final i = todo.removeLast();
    final x = i % n, y = i ~/ n;
    if (x > 0) seed(x - 1, y);
    if (x < n - 1) seed(x + 1, y);
    if (y > 0) seed(x, y - 1);
    if (y < n - 1) seed(x, y + 1);
  }
  final px = Uint8List(n * n * 4);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x, o = i * 4;
      // (The frame: the wire and a few texels round it.)
      var frameHere = false;
      for (var dy = -3; dy <= 3 && !frameHere; dy++) {
        for (var dx = -3; dx <= 3; dx++) {
          final xx = x + dx, yy = y + dy;
          if (xx < 0 || yy < 0 || xx >= n || yy >= n) continue;
          if (wire[yy * n + xx] == 1) {
            frameHere = true;
            break;
          }
        }
      }
      if (frameHere) {
        final lit = (22 + 14 * (1 - y / n) + 9 * _grain('acrylic', x, y))
            .round()
            .clamp(0, 255);
        px[o] = lit;
        px[o + 1] = lit;
        px[o + 2] = lit + 2;
        px[o + 3] = 255;
      } else if (outside[i] == 0) {
        // The lens: near black, the sky's light across its top.
        final v = y / n, g = (x / n * 6 + v * 4) % 1;
        final shine = (26 * math.max(0.0, 0.5 - v) * 2).round();
        final streak = g < 0.07 ? 14 : 0;
        px[o] = 14 + shine + streak;
        px[o + 1] = 17 + shine + streak;
        px[o + 2] = 22 + shine + streak;
        px[o + 3] = 255;
      }
    }
  }
  return [
    RWornAccessory('face', 'r_shades_black', 'Sunglasses', part, px, n, n),
  ];
}

List<RWornAccessory> _studsDiamond(RSkinOf s) => _studs(
  s,
  'r_studs_diamond',
  'Diamond studs',
  const (0.86, 0.93, 1.0),
  const (0.8, 0.8, 0.84),
);
List<RWornAccessory> _studsGold(RSkinOf s) => _studs(
  s,
  'r_studs_gold',
  'Gold studs',
  const (0.9, 0.7, 0.26),
  const (0.75, 0.55, 0.18),
);

// A stud in each ear lobe: the lowest of the ear, the furthest out of
// the head's side.
List<RWornAccessory> _studs(
  RSkinOf s,
  String id,
  String label,
  V3 stone,
  V3 setting,
) {
  final part = RPart('wear_ears', RPage.accessory, slot: 'ears');
  // (Only the head above the jaw: a thick neck is wider than the ears.)
  var top = -double.infinity, chin = double.infinity;
  for (final p in s.parts) {
    if (p.zone != 'head' && p.zone != 'face') continue;
    for (var i = 0; i < p.count; i++) {
      top = math.max(top, p.pos[i * 3 + 1]);
      if (p.zone == 'face') chin = math.min(chin, p.pos[i * 3 + 1]);
    }
  }
  if (!top.isFinite || !chin.isFinite) return const [];
  final floor = chin + (top - chin) * 0.3;
  for (final side in const [1, -1]) {
    var far = 0.0;
    for (final p in s.parts) {
      if (p.zone != 'head') continue;
      for (var i = 0; i < p.count; i++) {
        if (p.pos[i * 3 + 1] < floor) continue;
        far = math.max(far, p.pos[i * 3] * side);
      }
    }
    RPart? of;
    var at = -1, low = double.infinity;
    for (final p in s.parts) {
      if (p.zone != 'head') continue;
      for (var i = 0; i < p.count; i++) {
        if (p.pos[i * 3 + 1] < floor) continue;
        if (p.pos[i * 3] * side < far - 0.014) continue;
        if (p.pos[i * 3 + 1] < low) {
          low = p.pos[i * 3 + 1];
          of = p;
          at = i;
        }
      }
    }
    if (of == null) continue;
    final c = (
      of.pos[at * 3] + side * 0.0025,
      of.pos[at * 3 + 1] + 0.006,
      of.pos[at * 3 + 2],
    );
    final w = {
      for (var k = 0; k < 4; k++)
        if (of.weights[at * 4 + k] > 0)
          of.joints[at * 4 + k]: of.weights[at * 4 + k],
    };
    final n = (side.toDouble(), 0.0, 0.0);
    final first = part.add((c.$1 + side * 0.002, c.$2, c.$3), n, 0.5, 0.5, w);
    const m = 8, rad = 0.0048;
    for (var k = 0; k < m; k++) {
      final a = k / m * 2 * math.pi;
      part.add(
        (c.$1, c.$2 + rad * math.sin(a), c.$3 + rad * math.cos(a)),
        n,
        0.5 + 0.48 * math.cos(a),
        0.5 + 0.48 * math.sin(a),
        w,
      );
    }
    for (var k = 0; k < m; k++) {
      part.idx.addAll([first, first + 1 + k, first + 1 + (k + 1) % m]);
    }
  }
  if (part.count == 0) return const [];
  const z = 32;
  final px = Uint8List(z * z * 4);
  for (var y = 0; y < z; y++) {
    for (var x = 0; x < z; x++) {
      final dx = (x + 0.5) / z * 2 - 1, dy = (y + 0.5) / z * 2 - 1;
      final r = math.sqrt(dx * dx + dy * dy);
      if (r > 0.96) continue;
      // A cut stone in its setting: facets by the angle, a bright table.
      var c = _metal(setting, x, y), lit = 0.8 + 0.3 * (-dy);
      if (r < 0.74) {
        c = stone;
        final f = ((math.atan2(dy, dx) / (math.pi / 4)) % 1 - 0.5).abs();
        lit = r < 0.36 ? 1.08 : 0.72 + 0.5 * f - 0.12 * dy;
      }
      final o = (y * z + x) * 4;
      px[o] = (c.$1 * lit * 255).round().clamp(0, 255);
      px[o + 1] = (c.$2 * lit * 255).round().clamp(0, 255);
      px[o + 2] = (c.$3 * lit * 255).round().clamp(0, 255);
      px[o + 3] = 255;
    }
  }
  return [RWornAccessory('ears', id, label, part, px, z, z)];
}

List<RWornAccessory> _beanieCharcoal(RSkinOf s) => _hat(
  s,
  'r_beanie_charcoal',
  'Knit beanie',
  const (0.2, 0.21, 0.23),
  cap: false,
);
List<RWornAccessory> _beanieRust(RSkinOf s) => _hat(
  s,
  'r_beanie_rust',
  'Rust beanie',
  const (0.55, 0.24, 0.12),
  cap: false,
);
List<RWornAccessory> _capBlack(RSkinOf s) =>
    _hat(s, 'r_cap_black', 'Black cap', const (0.1, 0.1, 0.11), cap: true);
List<RWornAccessory> _capOlive(RSkinOf s) =>
    _hat(s, 'r_cap_olive', 'Olive cap', const (0.33, 0.36, 0.2), cap: true);

// A hat made on this head's own skin: rings round the skull from its
// edge (above the brows in front, lower behind) to the crown, stood off
// the skin by the cloth's thickness. A beanie: knit, a turned-up cuff.
// A cap: six panels and a button, and a peak before it.
List<RWornAccessory> _hat(
  RSkinOf s,
  String id,
  String label,
  V3 cloth, {
  required bool cap,
}) {
  var top = -double.infinity, chin = double.infinity;
  var zLo = double.infinity, zHi = -double.infinity;
  for (final p in s.parts) {
    if (p.zone != 'head' && p.zone != 'face') continue;
    for (var i = 0; i < p.count; i++) {
      top = math.max(top, p.pos[i * 3 + 1]);
      if (p.zone == 'face') chin = math.min(chin, p.pos[i * 3 + 1]);
      zLo = math.min(zLo, p.pos[i * 3 + 2]);
      zHi = math.max(zHi, p.pos[i * 3 + 2]);
    }
  }
  if (!top.isFinite || !chin.isFinite) return const [];
  final high = top - chin;
  // The edge: a tilted plane, by where it meets the brow and the nape.
  final yFront = chin + high * (cap ? 0.8 : 0.77);
  final yBack = chin + high * (cap ? 0.56 : 0.48);
  final rise = math.atan2(yFront - yBack, zHi - zLo);
  final axis = (0.0, math.cos(rise), -math.sin(rise));
  final zMid = (zLo + zHi) / 2;
  final base = (0.0, (yFront + yBack) / 2, zMid);
  const zones = {'head', 'face'};
  var reach = 0.0;
  for (final p in s.parts) {
    if (!zones.contains(p.zone)) continue;
    for (var i = 0; i < p.count; i++) {
      reach = math.max(
        reach,
        (p.pos[i * 3] - base.$1) * axis.$1 +
            (p.pos[i * 3 + 1] - base.$2) * axis.$2 +
            (p.pos[i * 3 + 2] - base.$3) * axis.$3,
      );
    }
  }
  const n = 32, rows = 7;
  final part = RPart('wear_head', RPage.accessory, slot: 'head');
  final thick = cap ? 0.007 : 0.011;
  Map<int, double>? head;
  final rim = <({V3 at, V3 out, Map<int, double> weight})>[];
  // (A cap's own page: the crown on the left three quarters; a
  // beanie's is all crown.)
  final uWide = cap ? 0.75 : 1.0;
  for (var row = 0; row < rows; row++) {
    final t = row / rows;
    final up = reach * (1 - math.pow(1 - t, 1.6)) * 0.985;
    final centre = (
      base.$1 + axis.$1 * up,
      base.$2 + axis.$2 * up,
      base.$3 + axis.$3 * up,
    );
    final ring = s.loop(centre, axis, zones, n: n, within: 0.02);
    if (ring == null) return const [];
    head ??= ring.first.weight;
    // (A beanie's cuff is twice the knit; it ends at the second ring.)
    final off = thick + (!cap && row < 2 ? 0.006 : 0.0);
    for (var k = 0; k <= n; k++) {
      final r = ring[k % n];
      final at = (
        r.at.$1 + r.out.$1 * off,
        r.at.$2 + r.out.$2 * off,
        r.at.$3 + r.out.$3 * off,
      );
      if (row == 0 && k < n) rim.add((at: at, out: r.out, weight: r.weight));
      part.add(at, r.out, k / n * uWide, t, r.weight);
    }
  }
  final apex = (
    base.$1 + axis.$1 * (reach + thick),
    base.$2 + axis.$2 * (reach + thick),
    base.$3 + axis.$3 * (reach + thick),
  );
  for (var k = 0; k <= n; k++) {
    part.add(apex, axis, k / n * uWide, 1, head!);
  }
  for (var row = 0; row < rows; row++) {
    for (var k = 0; k < n; k++) {
      final a = row * (n + 1) + k, b = a + n + 1;
      part.idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
    }
  }
  if (cap) {
    // The peak: out from the rim's front, a little down, round ended.
    final front = [
      for (final r in rim)
        if (r.out.$3 > 0.42) r,
    ]..sort((a, b) => a.at.$1.compareTo(b.at.$1));
    if (front.length >= 3) {
      const long = 0.075, steps = 3;
      final m = front.length;
      final firstV = part.count;
      for (var j = 0; j <= steps; j++) {
        final f = j / steps;
        for (var k = 0; k < m; k++) {
          final r = front[k];
          final e = k / (m - 1) * 2 - 1; // (-1 .. 1 across)
          final far = long * f * math.sqrt(math.max(0.0, 1 - 0.55 * e * e));
          part.add(
            (
              r.at.$1 * (1 + 0.12 * f),
              r.at.$2 - 0.012 * f - 0.004 * f * e * e,
              r.at.$3 + far,
            ),
            (0, 1, 0.15),
            0.76 + 0.23 * (k / (m - 1)),
            0.03 + 0.94 * f,
            r.weight,
          );
        }
      }
      for (var j = 0; j < steps; j++) {
        for (var k = 0; k + 1 < m; k++) {
          final a = firstV + j * m + k, b = a + m;
          part.idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
        }
      }
    }
  }
  // Its picture.
  const pw = 512, ph = 256;
  final px = Uint8List(pw * ph * 4);
  for (var y = 0; y < ph; y++) {
    for (var x = 0; x < pw; x++) {
      final u = (x + 0.5) / pw, v = (y + 0.5) / ph;
      var lit = 1.0;
      var brass = false;
      if (!cap) {
        // Knit: ribs up it, each a round of stitches; the cuff's ribs
        // wider, a shadow under its edge.
        const cuff = 2 / 7;
        final ribs = v < cuff ? 40 : 64;
        final f = (u * ribs) % 1;
        lit = 0.62 + 0.5 * math.sin(f * math.pi);
        final st = (v * (v < cuff ? 46 : 60) + (f < 0.5 ? 0 : 0.5)) % 1;
        lit *= 0.9 + 0.16 * math.sin(st * math.pi);
        if (v > cuff && v < cuff + 0.035) lit *= 0.62;
        if (v < 0.015) lit *= 0.7;
        lit *= 1.05 - 0.2 * v;
      } else if (u < 0.752) {
        // Six panels: a stitched seam between each, eyelets, the
        // sweatband's stitch line, a button on top; cloth weave.
        final f = (u / 0.75 * 6 + 0.5) % 1;
        final seam = (f - 0.5).abs() > 0.5 - 0.012 ? 1 : 0;
        lit = 1.0;
        if ((f - 0.5).abs() > 0.5 - 0.03) lit *= 0.8;
        if (seam == 1) lit *= (y ~/ 3).isEven ? 1.25 : 0.7;
        if ((v - 0.05).abs() < 0.006) lit *= (x ~/ 4).isEven ? 1.3 : 0.8;
        final ex = (f - 0.5) * 0.125 * pw, ey = (v - 0.62) * ph;
        // (A brass eyelet in each panel, its hole dark.)
        if (ex * ex + ey * ey < 9) brass = true;
        if (ex * ex + ey * ey < 2.5) {
          brass = false;
          lit *= 0.35;
        }
        if (v > 0.965) lit *= 1.25;
        lit *= 1.08 - 0.22 * v;
      } else {
        // The peak: rows of stitching round it.
        final e = (u - 0.76) / 0.23 * 2 - 1;
        lit = 1.0;
        final ring = (v + 0.25 * e * e) * 7 % 1;
        if (v > 0.2 && ring < 0.08) {
          lit *= (x ~/ 3 + y ~/ 3).isEven ? 1.3 : 0.75;
        }
        lit *= 0.95 - 0.12 * v;
      }
      // (The owner's own cloth over it: rib knit, or a cap's weave.)
      lit *= 1 + 0.28 * _weave(cap ? 'taffeta_smooth' : 'rib_navy', x, y);
      final c = brass ? _metal(_brass, x, y) : cloth;
      if (brass) lit = 1.05;
      final o = (y * pw + x) * 4;
      px[o] = (c.$1 * lit * 255).round().clamp(0, 255);
      px[o + 1] = (c.$2 * lit * 255).round().clamp(0, 255);
      px[o + 2] = (c.$3 * lit * 255).round().clamp(0, 255);
      px[o + 3] = 255;
    }
  }
  return [RWornAccessory('head', id, label, part, px, pw, ph)];
}

// ------------------------------------------------------------- shoes

// A shoe's cut and colours.
class _Shoe {
  const _Shoe({
    required this.collar,
    required this.sole,
    required this.upper,
    required this.soleColour,
    required this.trim,
    this.pad = 0.004,
    this.upperOf = 'leather',
    this.toeCap = false,
    this.stripe = false,
    this.lug = false,
  });

  /// How high it stands on the leg, and its sole's thickness (metres).
  final double collar, sole;

  /// The room round the foot.
  final double pad;

  /// What the upper is made of: 'leather' (the material tile) or one
  /// of the Fabric Lab's cloths (canvas, suede).
  final String upperOf;
  final V3 upper, soleColour, trim;

  /// A rubber toe cap (a canvas shoe); a stripe on its side; a boot's
  /// lugged sole.
  final bool toeCap, stripe, lug;
}

List<RWornAccessory> _sneakerWhite(RSkinOf s) => _shoes(
  s,
  'r_sneaker_white',
  'White sneakers',
  const _Shoe(
    collar: 0.082,
    sole: 0.024,
    upper: (0.9, 0.9, 0.88),
    soleColour: (0.93, 0.93, 0.9),
    trim: (0.45, 0.47, 0.5),
    stripe: true,
  ),
);
List<RWornAccessory> _hightopBlack(RSkinOf s) => _shoes(
  s,
  'r_hightop_black',
  'Black high-tops',
  const _Shoe(
    collar: 0.135,
    sole: 0.022,
    upper: (0.1, 0.1, 0.11),
    soleColour: (0.92, 0.91, 0.86),
    trim: (0.92, 0.91, 0.86),
    toeCap: true,
    upperOf: 'denim_black',
  ),
);
List<RWornAccessory> _skateNavy(RSkinOf s) => _shoes(
  s,
  'r_skate_navy',
  'Navy skate shoes',
  const _Shoe(
    collar: 0.085,
    sole: 0.026,
    pad: 0.006,
    upper: (0.13, 0.17, 0.3),
    soleColour: (0.62, 0.44, 0.24),
    trim: (0.88, 0.88, 0.85),
    stripe: true,
    upperOf: 'jersey_brushed_brown',
  ),
);
List<RWornAccessory> _bootTan(RSkinOf s) => _shoes(
  s,
  'r_boot_tan',
  'Tan work boots',
  const _Shoe(
    collar: 0.17,
    sole: 0.032,
    pad: 0.006,
    upper: (0.66, 0.47, 0.24),
    soleColour: (0.16, 0.14, 0.12),
    trim: (0.3, 0.2, 0.1),
    lug: true,
  ),
);

// A pair of shoes made round this body's own feet: rings from behind
// the heel to before the toes, each a flat sole, its wall, and the
// upper over the foot; round the ankle it stands as high as its collar
// and the leg comes out of its top (painted as the dark opening).
List<RWornAccessory> _shoes(RSkinOf s, String id, String label, _Shoe cut) {
  final part = RPart('wear_shoes', RPage.accessory, slot: 'shoes');
  const rings = 20, around = 12, stations = 12;
  var laceFrom = 0.3, laceTo = 0.72, openAt = 0.3, openOver = 0.2;
  var made = 0;
  for (final side in const ['L', 'R']) {
    RPart? foot, shin;
    for (final p in s.parts) {
      if (p.zone == 'foot$side') foot = p;
      if (p.zone == 'shinBottom$side') shin = p;
    }
    if (foot == null || shin == null || foot.count < 8) continue;
    var zH = double.infinity, zT = -double.infinity;
    for (var i = 0; i < foot.count; i++) {
      zH = math.min(zH, foot.pos[i * 3 + 2]);
      zT = math.max(zT, foot.pos[i * 3 + 2]);
    }
    final long = zT - zH;
    // The foot at stations along it: how far in and out it reaches and
    // how high its top is.
    final xin = Float64List(stations + 1),
        xout = Float64List(stations + 1),
        top = Float64List(stations + 1);
    for (var k = 0; k <= stations; k++) {
      final z = zH + long * k / stations;
      var lo = double.infinity, hi = -double.infinity, up = 0.0;
      for (var reach = 0.02; reach < 0.08 && !lo.isFinite; reach += 0.015) {
        for (var i = 0; i < foot.count; i++) {
          if ((foot.pos[i * 3 + 2] - z).abs() > reach) continue;
          lo = math.min(lo, foot.pos[i * 3]);
          hi = math.max(hi, foot.pos[i * 3]);
          up = math.max(up, foot.pos[i * 3 + 1]);
        }
      }
      xin[k] = lo;
      xout[k] = hi;
      top[k] = up;
    }
    // (The toe box is as wide as the foot's ball: the toes' own line
    // narrows to the big toe, and the others would come through.)
    final ball = (stations * 0.7).round();
    for (var k = ball + 1; k <= stations; k++) {
      xin[k] = math.min(xin[k], xin[ball]);
      xout[k] = math.max(xout[k], xout[ball]);
      top[k] = math.max(top[k], top[ball] * 0.8);
    }
    double at(Float64List a, double t) {
      final f = t.clamp(0.0, 1.0) * stations;
      final i = f.floor().clamp(0, stations - 1);
      return a[i] + (a[i + 1] - a[i]) * (f - i);
    }

    // The leg where the collar ends.
    var lx0 = double.infinity, lx1 = -double.infinity;
    var lz0 = double.infinity, lz1 = -double.infinity;
    for (var i = 0; i < shin.count; i++) {
      if ((shin.pos[i * 3 + 1] - cut.collar).abs() > 0.035) continue;
      lx0 = math.min(lx0, shin.pos[i * 3]);
      lx1 = math.max(lx1, shin.pos[i * 3]);
      lz0 = math.min(lz0, shin.pos[i * 3 + 2]);
      lz1 = math.max(lz1, shin.pos[i * 3 + 2]);
    }
    if (!lx0.isFinite) continue;
    final z0 = math.min(zH, lz0) - cut.pad - 0.004;
    final z1 = zT + cut.pad + 0.012;
    final legFront = lz1 + 0.012;
    final weight = {
      for (var j = 0; j < 4; j++)
        if (foot.weights[j] > 0) foot.joints[j]: foot.weights[j],
    };
    openAt = (legFront - 0.02 - z0) / (z1 - z0);
    openOver = 0.05 / (z1 - z0);
    laceFrom = (legFront + 0.012 - z0) / (z1 - z0);
    laceTo = (zH + long * 0.74 - z0) / (z1 - z0);
    final first = part.count;
    for (var r = 0; r <= rings; r++) {
      // (Closer together at its ends, where it rounds.)
      final sAt = 0.5 - 0.5 * math.cos(math.pi * r / rings);
      final z = z0 + (z1 - z0) * sAt;
      final t = (z - zH) / long;
      // (Where the leg comes out of it.)
      final q = ((z - (legFront - 0.02)) / 0.05).clamp(0.0, 1.0);
      final o = 1 - q * q * (3 - 2 * q);
      // (Rounded off at the heel and the toes.)
      double round(double far) {
        final q = (1 - far).clamp(0.0, 1.0);
        return math.sqrt(1 - q * q);
      }

      final e = math.min(round(sAt / 0.16), round((1 - sAt) / 0.2));
      final lo = at(xin, t) - cut.pad, hi = at(xout, t) + cut.pad;
      final xc = (lo + hi) / 2;
      // (A shoe narrows from the foot's ball to its toe, more than the
      // spread toes do: not a duck's foot.)
      final toe = ((t - 0.62) / 0.38).clamp(0.0, 1.0);
      final wide = (0.06 + 0.94 * e) * (1 - 0.12 * toe * toe);
      final a = (hi - xc) * wide, b = (xc - lo) * wide;
      // (Up it, round the ankle, it comes in to the leg.)
      final aLeg = math.min(a, (lx1 + 0.011 - xc) * wide);
      final bLeg = math.min(b, (xc - lx0 + 0.011) * wide);
      final aTop = a + (aLeg - a) * o, bTop = b + (bLeg - b) * o;
      // (Its nose comes down to a round end; its heel stands.)
      final eToe = round((1 - sAt) / 0.2);
      // (A shoe is not one height: from the tongue, high on the instep
      // at the ankle's front, its top slopes down to a low toe.)
      final fore = ((z - legFront) / (z1 - legFront)).clamp(0.0, 1.0);
      final tongue = math.min(cut.collar + 0.012, 0.108);
      final slope = tongue - (tongue - 0.044) * math.pow(fore, 0.75);
      final low = math.max(at(top, t) + 0.012, slope) * (0.5 + 0.5 * eToe);
      // (The collar: a little lower behind the heel's cord than at its
      // sides, so its back is not a box's.)
      final dip = 1 - 0.1 * (1 - e) * (sAt < 0.5 ? 1 : 0);
      final high = low + (cut.collar * dip - low) * o;
      // (The sole is thicker under the heel than under the toes.)
      final hs = cut.sole * (0.85 + 0.15 * e) * (1.2 - 0.45 * sAt);
      // (The upper stands in from the sole's edge over the forefoot, the
      // sole's ledge showing; at the heel it is as wide as the foot.)
      final inset = 1 - 0.06 * fore, waist = 1.0 - 0.13 * fore;
      const flare = 0.0;
      // (Domed over the toes and the instep.)
      final sh = 0.46 + 0.38 * o, shY = 0.88 + 0.12 * o;
      final ring = <(double, double)>[
        (0, 0),
        (a + flare, 0),
        (a + flare, hs),
        (a * inset, hs),
        ((a + aTop) / 2 * waist, hs + (high - hs) * 0.55),
        (aTop * sh, hs + (high - hs) * shY),
        (0, high),
        (-bTop * sh, hs + (high - hs) * shY),
        (-(b + bTop) / 2 * waist, hs + (high - hs) * 0.55),
        (-b * inset, hs),
        (-b - flare, hs),
        (-b - flare, 0),
        (0, 0),
      ];
      // (Out from its middle, and off its ends.)
      final endZ = sAt < 0.1 ? -(1 - e) : (sAt > 0.8 ? 1 - e : 0.0);
      for (var k = 0; k <= around; k++) {
        final (dx, y) = ring[k];
        var n = (dx, y - high * 0.45, endZ * 0.08);
        final l = math.sqrt(n.$1 * n.$1 + n.$2 * n.$2 + n.$3 * n.$3);
        n = l < 1e-9 ? (0.0, -1.0, 0.0) : (n.$1 / l, n.$2 / l, n.$3 / l);
        part.add((xc + dx, y, z), n, sAt, k / around, weight);
      }
    }
    for (var r = 0; r < rings; r++) {
      for (var k = 0; k < around; k++) {
        final i = first + r * (around + 1) + k, j = i + around + 1;
        part.idx.addAll([i, i + 1, j, j, i + 1, j + 1]);
      }
    }
    // (Its ends, closed round a middle of their own: corners of their
    // own too, the sole's rubber below and the upper above.)
    for (final r in const [0, rings]) {
      final ring0 = first + r * (around + 1);
      final hs = part.pos[(ring0 + 2) * 3 + 1];
      double strip(double y) => (y <= hs + 1e-6 ? 1.5 : 4.2) / around;
      var cx = 0.0, cy = 0.0;
      for (var k = 0; k < around; k++) {
        cx += part.pos[(ring0 + k) * 3];
        cy += part.pos[(ring0 + k) * 3 + 1];
      }
      final z = part.pos[ring0 * 3 + 2];
      final end = (0.0, 0.0, r == 0 ? -1.0 : 1.0);
      final u = r == 0 ? 0.0 : 1.0;
      final mid = part.add(
        (cx / around, cy / around, z + (r == 0 ? -0.003 : 0.003)),
        end,
        u,
        strip(cy / around),
        weight,
      );
      for (var k = 0; k <= around; k++) {
        final i = ring0 + k;
        final y = part.pos[i * 3 + 1];
        part.add((part.pos[i * 3], y, z), end, u, strip(y), weight);
      }
      for (var k = 0; k < around; k++) {
        part.idx.addAll([mid, mid + 1 + k, mid + 2 + k]);
      }
    }
    made++;
  }
  if (made == 0) return const [];
  // Its picture: along it by its length, round it by the ring (twelve
  // strips: under, the sole's wall, its ledge, the side, the shoulder,
  // the top, and back down the other side).
  const pw = 320, ph = 192;
  final px = Uint8List(pw * ph * 4);
  for (var y = 0; y < ph; y++) {
    for (var x = 0; x < pw; x++) {
      final u = (x + 0.5) / pw, k = (y + 0.5) / ph * around;
      // (The strip, mirrored: 0 under .. 6 the top's middle.)
      final m = k <= 6 ? k : 12 - k;
      final oq = ((u - openAt) / openOver).clamp(0.0, 1.0);
      final o = 1 - oq * oq * (3 - 2 * oq);
      var c = cut.upper, lit = 1.0;
      // (Rubber under and round it; the upper's own leather or cloth.)
      var grain = 0.25 * _grain('rubber', x, y);
      if (m < 1) {
        c = cut.soleColour;
        lit = 0.55;
      } else if (m < 2) {
        // The sole's wall: a line along it; a boot's lugs.
        c = cut.soleColour;
        final v = m - 1;
        lit = 0.86 + 0.16 * v;
        if ((v - 0.55).abs() < 0.05) lit *= 0.8;
        if (cut.lug && v < 0.5 && (u * 26) % 1 < 0.3) lit *= 0.55;
        if (!cut.lug && u > 0.8 && (u * 60) % 1 < 0.4) lit *= 0.9;
      } else if (m < 3) {
        c = cut.soleColour;
        lit = 0.7;
      } else {
        // The upper: its cloth or leather, then what is sewn on it.
        grain = switch (cut.upperOf) {
          'leather' => 0.13 * _grain('leather', x, y),
          final cloth => 0.3 * _weave(cloth, x, y),
        };
        lit = 0.92 + 0.14 * ((m - 3) / 3);
        final v = (m - 3) / 3; // (0 at the sole, 1 at the top's middle)
        bool stitch(double d) => d.abs() < 0.012 && (x ~/ 3 + y ~/ 3).isEven;
        // The heel's counter and the toe.
        if (u < 0.2 && v < 0.75) {
          lit *= 0.86;
          if (stitch(u - 0.2) || stitch(v - 0.75)) c = cut.trim;
        }
        if (u > 0.8) {
          if (cut.toeCap) {
            c = cut.soleColour;
            lit = 0.95 - 0.1 * v;
            grain = 0.25 * _grain('rubber', x, y);
          } else if (stitch((u - 0.8) * 2)) {
            c = cut.trim;
          }
        }
        if (cut.stripe && v > 0.12 && v < 0.62) {
          final d = (u - 0.42 - 0.2 * v).abs();
          if (d < 0.035) c = cut.trim;
        }
        // The laces over the tongue, between the eyelets' rows.
        if (u > laceFrom && u < laceTo && v > 0.62) {
          lit *= 0.9;
          final step = ((u - laceFrom) / (laceTo - laceFrom) * 6) % 1;
          if ((step - 0.5).abs() < 0.17) {
            c = cut.trim;
            lit = 1.0;
          } else if (v < 0.72) {
            // (An eyelet: the Metal Lab's steel.)
            c = _metal(_steel, x, y);
            lit = 1.0;
            grain = 0;
          }
        }
        // Where the leg comes out: dark inside, its padded rim.
        if (o > 0.5 && v > 0.78) {
          c = const (0.06, 0.06, 0.07);
          lit = 1;
          grain = 0;
        } else if (o > 0.35 && v > 0.66) {
          lit *= 0.8;
        }
      }
      lit *= 1 + grain;
      final i = (y * pw + x) * 4;
      px[i] = (c.$1 * lit * 255).round().clamp(0, 255);
      px[i + 1] = (c.$2 * lit * 255).round().clamp(0, 255);
      px[i + 2] = (c.$3 * lit * 255).round().clamp(0, 255);
      px[i + 3] = 255;
    }
  }
  return [
    RWornAccessory(
      'shoes',
      id,
      label,
      part,
      px,
      pw,
      ph,
      covers: const ['footL', 'footR'],
    ),
  ];
}

// ------------------------------------------- the owner's own textures

// Everything worn is painted with the texture library made from the
// owner's photos, recoloured: cloth from the Fabric Lab's tiles
// (clothAt: denim, jersey, rib, taffeta, mesh), leather, rubber and
// plastic from the material tiles, metal from the Metal Lab's.

final _weaves = <String, Float64List>{};

// The cloth [material]'s threads at a texel of a big picture: -1 .. 1.
// The Fabric Lab's tiles are small (made for small pictures), and laid
// edge to edge over a big one their lighter and darker patches come
// round again and again as a pattern of their own. So only the tile's
// fine thread is kept (its patches taken out), and each tile-sized
// place takes its piece from somewhere else in the tile, two such
// layers half a tile apart faded into each other so no edge shows:
// the cloth's own thread, never the same patch twice in a row.
double _weave(String material, int x0, int y0) {
  const size = 64;
  // (A big picture's texel is a couple of millimetres of cloth: the
  // thread is taken twice as fine as the tile has it, or a weave reads
  // as lumps.)
  final x = x0 * 2, y = y0 * 2;
  final t = _weaves[material] ??= () {
    final raw = Float64List(size * size);
    for (var j = 0; j < size; j++) {
      for (var i = 0; i < size; i++) {
        raw[j * size + i] = clothAt(material, i, j) ?? 0;
      }
    }
    final out = Float64List(size * size);
    var dev = 0.0;
    for (var j = 0; j < size; j++) {
      for (var i = 0; i < size; i++) {
        var sum = 0.0;
        for (var b = -3; b <= 3; b++) {
          for (var a = -3; a <= 3; a++) {
            sum += raw[((j + b) % size) * size + (i + a) % size];
          }
        }
        final v = raw[j * size + i] - sum / 49;
        out[j * size + i] = v;
        dev += v * v;
      }
    }
    final scale = 0.55 / math.max(1e-6, math.sqrt(dev / (size * size)));
    for (var i = 0; i < out.length; i++) {
      out[i] = (out[i] * scale).clamp(-1.0, 1.0);
    }
    return out;
  }();
  double layer(int px, int py) {
    final cx = px >> 5, cy = py >> 5;
    var h = (cx * 73856093) ^ (cy * 19349663) ^ material.hashCode;
    h = (h ^ (h >> 13)) * 1274126177;
    final ox = (h >> 4) & 63, oy = (h >> 12) & 63;
    return t[((py + oy) & 63) * size + ((px + ox) & 63)];
  }

  double window(int p) {
    final f = ((p & 31) + 0.5) / 32;
    return math.sin(math.pi * f);
  }

  final wa = window(x) * window(y);
  final wb = window(x + 16) * window(y + 16);
  final wc = window(x + 16) * window(y);
  final wd = window(x) * window(y + 16);
  final v =
      layer(x, y) * wa +
      layer(x + 16, y + 16 + 4096) * wb +
      layer(x + 16 + 8192, y) * wc +
      layer(x, y + 16 + 12288) * wd;
  return (v / math.sqrt(wa * wa + wb * wb + wc * wc + wd * wd)).clamp(
    -1.0,
    1.0,
  );
}

final _grains = <String, (Uint8List, int)>{};

// The grain of the material tile [id] ('leather', 'rubber', 'plastic',
// 'acrylic', 'enamel') at a texel, repeating: -1 (dark) .. 1 (light).
double _grain(String id, int x, int y) {
  final t = _grains[id] ??= () {
    final d = base64Decode(materialTileData[id]!.$2);
    return (d, math.sqrt(d.length).round());
  }();
  final n = t.$2;
  return ((t.$1[(y % n) * n + x % n] - 128) / 48).clamp(-1.0, 1.0);
}

// The Metal Lab's photo of the metal nearest [like] (gold, brass,
// silver, gunmetal) at a texel, repeating.
V3 _metal(V3 like, int x, int y) {
  int b(double v) => (v * 255).round().clamp(0, 255);
  final c = metalLike(
    0xFF000000 | b(like.$1) << 16 | b(like.$2) << 8 | b(like.$3),
  ).photo(x, y);
  return (((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255);
}

const V3 _brass = (0.8, 0.62, 0.28);
const V3 _steel = (0.74, 0.76, 0.79);

// ----------------------------------------------------------- clothes

typedef _Ring = List<({V3 at, V3 out, Map<int, double> weight})>;

// How far out of its middle each place of a ring is.
// (Cloth lies over the skin's high places and bridges its hollows: each
// place takes the furthest of itself and its neighbours, then the ring
// is smoothed, so no corner of the skin comes through between two.)
Float64List _radii(_Ring ring, V3 centre) {
  final n = ring.length;
  final raw = Float64List.fromList([
    for (final r in ring)
      (r.at.$1 - centre.$1) * r.out.$1 +
          (r.at.$2 - centre.$2) * r.out.$2 +
          (r.at.$3 - centre.$3) * r.out.$3,
  ]);
  final high = Float64List(n);
  for (var k = 0; k < n; k++) {
    high[k] = math.max(
      raw[k],
      math.max(raw[(k + 1) % n], raw[(k + n - 1) % n]) * 0.97,
    );
  }
  final out = Float64List(n);
  for (var k = 0; k < n; k++) {
    out[k] = math.max(
      high[k],
      (high[(k + n - 1) % n] + 2 * high[k] + high[(k + 1) % n]) / 4,
    );
  }
  return out;
}

// Cloth is one piece: each place follows the joints of the places round
// it, up and down and to both sides, so that where one of the skin's
// corners follows the hips and the next the thigh, it neither tears nor
// lets the skin through as the body moves.
void _soften(List<(_Ring, V3, Float64List)> rings, {int passes = 2}) {
  for (var pass = 0; pass < passes; pass++) {
    final was = [
      for (final r in rings) [for (final p in r.$1) p.weight],
    ];
    for (var i = 0; i < rings.length; i++) {
      final n = rings[i].$1.length;
      final next = <({V3 at, V3 out, Map<int, double> weight})>[];
      for (var k = 0; k < n; k++) {
        final sum = <int, double>{};
        void take(Map<int, double> w, double share) {
          w.forEach((j, v) => sum[j] = (sum[j] ?? 0) + v * share);
        }

        take(was[i][k], 4);
        take(was[i][(k + 1) % n], 1);
        take(was[i][(k + n - 1) % n], 1);
        if (i > 0 && was[i - 1].length == n) take(was[i - 1][k], 2);
        if (i + 1 < rings.length && was[i + 1].length == n) {
          take(was[i + 1][k], 2);
        }
        // (A corner holds four joints at most: the strongest four.)
        final top = sum.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final keep = top.take(4).toList();
        final total = keep.fold(0.0, (t, e) => t + e.value);
        final p = rings[i].$1[k];
        next.add((
          at: p.at,
          out: p.out,
          weight: {for (final e in keep) e.key: e.value / total},
        ));
      }
      rings[i] = (next, rings[i].$2, rings[i].$3);
    }
  }
}

// A tube of cloth through [rings] (each its middle and how far out each
// place is), its picture's piece from ([u0], [v0]) to ([u1], [v1]).
void _tube(
  RPart part,
  List<(_Ring, V3, Float64List)> rings,
  double u0,
  double v0,
  double u1,
  double v1,
) {
  final first = part.count;
  final n = rings.first.$1.length;
  for (final (row, (ring, centre, far)) in rings.indexed) {
    for (var k = 0; k <= n; k++) {
      final r = ring[k % n];
      part.add(
        (
          centre.$1 + r.out.$1 * far[k % n],
          centre.$2 + r.out.$2 * far[k % n],
          centre.$3 + r.out.$3 * far[k % n],
        ),
        r.out,
        u0 + (u1 - u0) * k / n,
        v0 + (v1 - v0) * row / (rings.length - 1),
        r.weight,
      );
    }
  }
  for (var row = 0; row + 1 < rings.length; row++) {
    for (var k = 0; k < n; k++) {
      final a = first + row * (n + 1) + k, b = a + n + 1;
      part.idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
    }
  }
}

// Soft uneven patches (-1 .. 1): a painter's hand is never even.
double _cloud(double x, double y) {
  double h(int i, int j) {
    var n = (i * 374761393 + j * 668265263) & 0x7fffffff;
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
    return ((n ^ (n >> 16)) & 0xffff) / 32768.0 - 1;
  }

  final xi = x.floor(), yi = y.floor();
  final fx = x - xi, fy = y - yi;
  final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  final a = h(xi, yi) + (h(xi + 1, yi) - h(xi, yi)) * sx;
  final b = h(xi, yi + 1) + (h(xi + 1, yi + 1) - h(xi, yi + 1)) * sx;
  return a + (b - a) * sy;
}

// A fold painted on cloth, as one stroke of the brush from ([a0], [b0])
// to ([a1], [b1]) (round the piece and down it, each 0 .. 1): a lit
// ridge with its shadow beside it, thin at both ends, a little unsteady.
class _Fold {
  const _Fold(this.a0, this.b0, this.a1, this.b1, this.wide, this.strong);
  final double a0, b0, a1, b1;
  // (How wide, in metres; how strong: below 0 the shadow is on the
  // other side.)
  final double wide, strong;
}

// What [folds] add to the light at ([a], [b]) on a piece [round] metres
// round and [long] metres long.
double _folded(
  List<_Fold> folds,
  double a,
  double b,
  double round,
  double long,
) {
  var sum = 0.0;
  for (final f in folds) {
    var da = a - f.a0;
    da -= (da - (f.a1 - f.a0) / 2).roundToDouble();
    final px = da * round, py = (b - f.b0) * long;
    final lx = (f.a1 - f.a0) * round, ly = (f.b1 - f.b0) * long;
    final len2 = lx * lx + ly * ly;
    final t = (px * lx + py * ly) / len2;
    if (t < 0 || t > 1) continue;
    final ends = math.sin(math.pi * t);
    final w = f.wide * (0.4 + 0.6 * ends);
    final d =
        (px * ly - py * lx) / math.sqrt(len2) +
        f.wide * 0.6 * math.sin(t * 8 + f.a0 * 40 + f.b0 * 17);
    final q = d / w * (f.strong < 0 ? -1 : 1);
    if (q.abs() > 3.5) continue;
    sum +=
        f.strong.abs() *
        ends *
        (math.exp(-q * q) - 0.95 * math.exp(-(q - 1.4) * (q - 1.4)));
  }
  return sum;
}

double _bell(double d, double wide) => math.exp(-(d / wide) * (d / wide));

// The T-shirt's painted light. Its body ([sleeve] false): [a] round it
// (the front's middle three quarters round, the back's a quarter), [b]
// from the collar down to the hem. A sleeve: [a] round the arm (under
// it at a half), [b] out to its hem.
double _teeLight(double a, double b, {required bool sleeve}) {
  double ease(double from, double to, double x) {
    final t = ((x - from) / (to - from)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  if (sleeve) {
    // (In shade under the arm and in under its hem; no creases.)
    var lit = 1.0 - 0.16 * _bell(a - 0.5, 0.2);
    lit *= 1 + 0.025 * _cloud(a * 4, b * 3 + 9);
    return lit * (1 - 0.08 * _bell(b - 0.86, 0.08));
  }
  final side = math.sin(2 * math.pi * (a - 0.75)); // (0 front and back)
  final front = math.cos(2 * math.pi * (a - 0.75)); // (1 front, -1 back)
  // Soft light from above and in front, with no creases: the chest and
  // shoulders lit, the sides in shade from under the arm down, a
  // little shade under the chest and to the hem.
  var lit = 1.0 - 0.15 * side * side * ease(0.25, 0.5, b);
  lit *= 1 - 0.06 * ease(0.35, 0.7, b);
  if (front > 0) {
    lit *= 1 - 0.05 * front * _bell(b - 0.46, 0.09);
  } else {
    lit *= 1 + 0.04 * front * _bell(a - 0.25, 0.03) * ease(0.2, 0.5, b);
  }
  lit *= 1 - 0.08 * ease(0.9, 1.0, b);
  // (Uneven, as painted: big soft patches.)
  return lit * (1 + 0.03 * _cloud(a * 4, b * 2.5));
}

// Jeans' painted light. The seat ([leg] false): [a] round it (the fly
// three quarters round), [b] from the waistband down. A leg: [a] round
// it (its front three quarters round, the outside seam a half, the
// inseam 0), [b] down it: the knee near a quarter, the stack on the
// shoe from 0.64 to 0.8.
const _seatFolds = [
  // (Whiskers: creases fanning from the fly out to each hip.)
  _Fold(0.72, 0.8, 0.6, 0.42, 0.007, 0.16),
  _Fold(0.715, 0.9, 0.585, 0.62, 0.007, 0.16),
  _Fold(0.71, 0.98, 0.59, 0.82, 0.007, 0.14),
  _Fold(0.78, 0.8, 0.9, 0.42, 0.007, -0.16),
  _Fold(0.785, 0.9, 0.915, 0.62, 0.007, -0.16),
  _Fold(0.79, 0.98, 0.91, 0.82, 0.007, -0.14),
  // (Behind: pulled up under each side of the seat.)
  _Fold(0.07, 0.95, 0.22, 0.86, 0.009, 0.12),
  _Fold(0.43, 0.95, 0.28, 0.86, 0.009, -0.12),
];
const _legFolds = [
  // (Dragged from the inseam across the thigh.)
  _Fold(0.97, 0.02, 0.78, 0.09, 0.009, 0.13),
  _Fold(0.94, 0.08, 0.72, 0.15, 0.009, 0.1),
  // (Creased across the knee, and in a honeycomb behind it.)
  _Fold(0.64, 0.215, 0.86, 0.235, 0.008, 0.13),
  _Fold(0.66, 0.3, 0.85, 0.28, 0.008, 0.12),
  _Fold(0.14, 0.2, 0.34, 0.235, 0.007, 0.15),
  _Fold(0.36, 0.25, 0.15, 0.275, 0.007, 0.15),
  _Fold(0.14, 0.3, 0.34, 0.33, 0.007, 0.13),
  // (Hanging off the knee down the shin, and off the calf.)
  _Fold(0.7, 0.34, 0.84, 0.58, 0.012, 0.1),
  _Fold(0.62, 0.42, 0.56, 0.62, 0.011, -0.08),
  _Fold(0.3, 0.4, 0.2, 0.6, 0.012, 0.09),
  // (The stack: rings of cloth piled on the shoe.)
  _Fold(0.52, 0.655, 1.0, 0.68, 0.009, 0.17),
  _Fold(0.02, 0.71, 0.5, 0.69, 0.009, 0.16),
  _Fold(0.45, 0.745, 0.98, 0.77, 0.009, 0.18),
  _Fold(0.0, 0.8, 0.55, 0.785, 0.008, 0.15),
  _Fold(0.5, 0.85, 0.95, 0.84, 0.008, 0.12),
];
double _jeansLight(double a, double b, {required bool leg}) {
  final front = math.cos(2 * math.pi * (a - 0.75));
  if (!leg) {
    final side = math.sin(2 * math.pi * (a - 0.75));
    var lit = 1.02 - 0.12 * side * side;
    // (In shade in the fork and under the seat behind.)
    lit *= 1 - 0.2 * _bell(a - 0.75, 0.035) * _bell(b - 1.0, 0.25);
    if (front < 0) {
      lit *=
          1 + 0.12 * _bell((a - 0.25).abs() - 0.1, 0.06) * _bell(b - 0.6, 0.25);
      lit *= 1 - 0.16 * _bell(a - 0.25, 0.025) * math.min(1.0, b * 1.4);
      lit *= 1 - 0.14 * _bell(b - 1.0, 0.1);
    }
    lit *= 1 + 0.06 * _cloud(a * 7, b * 3 + 5) + 0.03 * _cloud(a * 23, b * 9);
    return lit * (1 + 0.6 * _folded(_seatFolds, a, b, 1.0, 0.26));
  }
  final inner = math.cos(2 * math.pi * a); // (1 at the inseam)
  // A round leg, lit from in front and above: dark to the inseam and
  // behind, darker down to the shoe.
  var lit = 0.97 + 0.07 * front;
  lit *= 1 - 0.2 * math.max(0.0, inner) * math.max(0.0, inner);
  lit *= 1 - 0.1 * math.min(1.0, b * 1.2);
  // (Worn pale on the thigh and the knee; faded on the seat's fold
  // behind the knee; dirty at the hem.)
  final onFront = _bell(a - 0.75, 0.12);
  lit *= 1 + 0.3 * onFront * _bell(b - 0.1, 0.13);
  lit *= 1 + 0.26 * onFront * _bell(b - 0.255, 0.045);
  lit *= 1 + 0.1 * _bell(a - 0.25, 0.1) * _bell(b - 0.42, 0.09);
  lit *= 1 - 0.12 * _bell(b - 0.93, 0.05);
  lit *= 1 + 0.07 * _cloud(a * 5 + 2, b * 9) + 0.04 * _cloud(a * 15, b * 31);
  return lit * (1 + 0.5 * _folded(_legFolds, a, b, 0.5, 0.85));
}

// Cloth that is the body's own surface: the skin of [zones], cut off
// where [keep] falls below 0, pushed out along the skin's own facing by
// [out], so its shape is the body's and its detail is all in its
// picture. [place] gives each corner's place in the picture: how far
// round (0 .. 1, joined up) and how far along (the picture's v); the
// round is laid from [u0] over [uWide] with a margin for the join.
void _skinCloth(
  RSkinOf s,
  RPart part,
  Set<String> zones, {
  required double Function(V3 p) keep,
  required double Function(V3 p) out,
  required (double, double) Function(V3 p) place,
  double u0 = 0,
  double uWide = 1,
}) {
  for (final p in s.parts) {
    if (!zones.contains(p.zone)) continue;
    V3 at(int k) => (p.pos[k * 3], p.pos[k * 3 + 1], p.pos[k * 3 + 2]);
    V3 facing(int k) => (p.nor[k * 3], p.nor[k * 3 + 1], p.nor[k * 3 + 2]);
    Map<int, double> held(int k) {
      final w = <int, double>{};
      for (var j = 0; j < 4; j++) {
        final share = p.weights[k * 4 + j];
        if (share > 0) {
          final joint = p.joints[k * 4 + j];
          w[joint] = (w[joint] ?? 0) + share;
        }
      }
      return w;
    }

    for (var t = 0; t < p.idx.length; t += 3) {
      // (The triangle's corners, cut where the cloth ends.)
      var corners = <(V3, V3, Map<int, double>, double)>[
        for (var j = 0; j < 3; j++)
          () {
            final k = p.idx[t + j];
            return (at(k), facing(k), held(k), keep(at(k)));
          }(),
      ];
      if (corners.every((c) => c.$4 < 0)) continue;
      if (corners.any((c) => c.$4 < 0)) {
        final cut = <(V3, V3, Map<int, double>, double)>[];
        for (var j = 0; j < corners.length; j++) {
          final a = corners[j], b = corners[(j + 1) % corners.length];
          if (a.$4 >= 0) cut.add(a);
          if ((a.$4 >= 0) != (b.$4 >= 0)) {
            final f = a.$4 / (a.$4 - b.$4);
            V3 mix(V3 x, V3 y) => (
              x.$1 + (y.$1 - x.$1) * f,
              x.$2 + (y.$2 - x.$2) * f,
              x.$3 + (y.$3 - x.$3) * f,
            );
            final w = <int, double>{};
            a.$3.forEach((k, v) => w[k] = (w[k] ?? 0) + v * (1 - f));
            b.$3.forEach((k, v) => w[k] = (w[k] ?? 0) + v * f);
            cut.add((mix(a.$1, b.$1), mix(a.$2, b.$2), w, 0.0));
          }
        }
        corners = cut;
      }
      final places = [for (final c in corners) place(c.$1)];
      var low = 1.0, high = 0.0;
      for (final q in places) {
        low = math.min(low, q.$1);
        high = math.max(high, q.$1);
      }
      final joined = high - low > 0.5;
      final made = <int>[];
      for (final (j, c) in corners.indexed) {
        final n = c.$2;
        final len = math.sqrt(n.$1 * n.$1 + n.$2 * n.$2 + n.$3 * n.$3);
        final o = len < 1e-9
            ? (0.0, 0.0, 0.0)
            : (n.$1 / len, n.$2 / len, n.$3 / len);
        final far = out(c.$1);
        var round = places[j].$1;
        if (joined && round < 0.5) round += 1;
        made.add(
          part.add(
            (c.$1.$1 + o.$1 * far, c.$1.$2 + o.$2 * far, c.$1.$3 + o.$3 * far),
            o,
            u0 + uWide * (0.05 + 0.9 * round),
            places[j].$2,
            c.$3,
          ),
        );
      }
      for (var j = 1; j + 1 < made.length; j++) {
        part.idx.addAll([made[0], made[j], made[j + 1]]);
      }
    }
  }
}

// A cotton or denim picture: [paint] gives each place's shade and
// whether it takes [trim].
RWornAccessory _clothPicture(
  String slot,
  String id,
  String label,
  RPart part,
  V3 cloth,
  V3 trim,
  List<String> covers,
  (double, bool) Function(double u, double v, int x, int y) paint, {
  // The cloth it is made of and, if its trim is cloth too (a rib), the
  // trim's: the Fabric Lab's tiles, their threads laid over the
  // picture one texel to a texel.
  required String material,
  String? trimMaterial,
  // Its metal: a button, rivets, eyelets, a drawstring's tips (the
  // metal to paint a place with, or null).
  V3? Function(double u, double v)? metal,
  // Painted by hand (its folds and shading in [paint]): the cloth's
  // thread only a faint grain under the paint, shadows a little cool,
  // lights and worn places paler.
  bool painted = false,
}) {
  const w = 512, h = 512;
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final u = (x + 0.5) / w, v = (y + 0.5) / h;
      var (lit, isTrim) = paint(u, v, x, y);
      final of = isTrim ? trimMaterial : material;
      if (of != null) lit *= 1 + (painted ? 0.08 : 0.16) * _weave(of, x, y);
      var c = isTrim ? trim : cloth;
      if (painted && !isTrim) {
        final grey = (c.$1 + c.$2 + c.$3) / 3;
        if (lit > 1) {
          // (Paler, not brighter of the same dye.)
          final t = math.min(0.75, (lit - 1) * 1.3);
          c = (
            c.$1 + (grey - c.$1) * t,
            c.$2 + (grey - c.$2) * t,
            c.$3 + (grey - c.$3) * t,
          );
          final up = (lit - 1) * 0.6;
          c = (
            c.$1 + (1 - c.$1) * up,
            c.$2 + (1 - c.$2) * up,
            c.$3 + (1 - c.$3) * up,
          );
          lit = 1;
        } else {
          // (Shade: deeper, and cooler.)
          final t = 1 - lit;
          c = (
            c.$1 * (1 - 0.34 * t),
            c.$2 * (1 - 0.16 * t),
            c.$3 * (1 + 0.06 * t),
          );
        }
      }
      final m = metal?.call(u, v);
      if (m != null) {
        c = _metal(m, x, y);
        lit = 1.05;
      }
      final i = (y * w + x) * 4;
      px[i] = (c.$1 * lit * 255).round().clamp(0, 255);
      px[i + 1] = (c.$2 * lit * 255).round().clamp(0, 255);
      px[i + 2] = (c.$3 * lit * 255).round().clamp(0, 255);
      px[i + 3] = 255;
    }
  }
  return RWornAccessory(slot, id, label, part, px, w, h, covers: covers);
}

List<RWornAccessory> _teeWhite(RSkinOf s) => _tee(
  s,
  'r_tee_white',
  'White T-shirt',
  const (0.9, 0.9, 0.88),
  const (0.8, 0.8, 0.78),
);
List<RWornAccessory> _teeBlack(RSkinOf s) => _tee(
  s,
  'r_tee_black',
  'Black T-shirt',
  const (0.11, 0.11, 0.12),
  const (0.17, 0.17, 0.18),
);
List<RWornAccessory> _longNavy(RSkinOf s) => _tee(
  s,
  'r_longsleeve_navy',
  'Navy long-sleeve',
  const (0.13, 0.17, 0.3),
  const (0.2, 0.24, 0.38),
  long: true,
);
List<RWornAccessory> _hoodieGrey(RSkinOf s) => _tee(
  s,
  'r_hoodie_grey',
  'Grey hoodie',
  const (0.56, 0.57, 0.6),
  const (0.44, 0.45, 0.48),
  long: true,
  hood: true,
);
List<RWornAccessory> _hoodieRed(RSkinOf s) => _tee(
  s,
  'r_hoodie_red',
  'Red hoodie',
  const (0.62, 0.12, 0.13),
  const (0.48, 0.09, 0.1),
  long: true,
  hood: true,
);

// A T-shirt: a tube from its hem at the hips to the shoulders, hanging
// from the chest (not drawn in at the waist), closed over the shoulders
// to a ribbed collar; a short sleeve round each upper arm.
List<RWornAccessory> _tee(
  RSkinOf s,
  String id,
  String label,
  V3 cloth,
  V3 trim, {
  // Sleeves to the wrists, with a cuff.
  bool long = false,
  // A hoodie: thicker and looser, its hood lying on the back of the
  // neck, a pouch pocket, ribbed hem and cuffs.
  bool hood = false,
}) {
  final sp = s.spec;
  final thick = hood ? 0.012 : 0.0;
  final part = RPart('wear_top', RPage.accessory, slot: 'top');
  const n = 36;
  const trunk = {'hips', 'belly', 'chest'};
  const all = {'hips', 'belly', 'chest', 'neck'};
  // (A T-shirt is the body's own shape, a thin skin over it; its seams
  // and shading are in its picture.)
  final cut = !hood && !long;
  final hem = sp.hipsY - (cut ? 0.095 : 0.075), topY = sp.shoulderY - 0.045;
  const rows = 9;
  const low = {'hips', 'belly', 'chest', 'thighL', 'thighR'};
  final rings = <(_Ring, V3, Float64List)>[];
  for (var r = 0; r <= rows; r++) {
    final y = hem + (topY - hem) * r / rows;
    final centre = (0.0, y, 0.0);
    final ring = s.loop(
      centre,
      const (0.0, 1.0, 0.0),
      cut && y < sp.hipsY ? low : trunk,
      n: n,
      within: 0.03,
    );
    if (ring == null) return const [];
    final far = _radii(ring, centre);
    // (Looser to its hem, where it lies over a waistband.)
    // (Enough that a waistband, shorts' or a skirt's, stays under it.)
    final loose = cut
        ? 0.007 + thick + 0.017 * (1 - r / rows) * (1 - r / rows)
        : 0.02 + thick + 0.017 * (1 - r / rows);
    for (var k = 0; k < n; k++) {
      far[k] += loose;
    }
    rings.add((ring, centre, far));
  }
  // (Cloth spans from one high place to the next: each place is at
  // least as far out as the rows just over and under it, less a little,
  // so a point of the body between two rows stays under it.)
  final was = [for (final r in rings) Float64List.fromList(r.$3)];
  for (var r = 0; r <= rows; r++) {
    for (var k = 0; k < n; k++) {
      for (final o in [r - 1, r + 1]) {
        if (o < 0 || o > rows) continue;
        for (final j in [k - 1, k, k + 1]) {
          rings[r].$3[k] = math.max(
            rings[r].$3[k],
            was[o][j % n] - (cut && r >= rows - 1 && o < r ? 0.03 : 0.004),
          );
        }
      }
    }
  }
  // (It hangs: below the chest no narrower than just above.)
  for (var r = rows - 3; r >= 0; r--) {
    for (var k = 0; k < n; k++) {
      rings[r].$3[k] = math.max(
        rings[r].$3[k],
        rings[r + 1].$3[k] * (cut ? 0.88 : 0.985),
      );
    }
  }
  // Over the shoulders, on the skin, to the collar: where the neck has
  // come in to its own width.
  double wide(_Ring ring) {
    var w = 0.0;
    for (final r in ring) {
      w = math.max(w, r.at.$1.abs());
    }
    return w;
  }

  var collarY = sp.neckY;
  for (; collarY < sp.neckY + 0.06; collarY += 0.004) {
    final ring = s.loop(
      (0.0, collarY, 0.0),
      const (0.0, 1.0, 0.0),
      const {'neck'},
      n: n,
      within: 0.012,
    );
    if (ring != null && wide(ring) < sp.neckR * 1.5) break;
  }
  const over = 6;
  for (var r = 1; r <= over; r++) {
    final y = topY + (collarY - topY) * r / over;
    final centre = (0.0, y, 0.0);
    final ring = s.loop(
      centre,
      const (0.0, 1.0, 0.0),
      all,
      n: n,
      within: 0.014,
    );
    if (ring == null) continue;
    final far = _radii(ring, centre);
    for (var k = 0; k < n; k++) {
      far[k] += (cut ? 0.008 : 0.02) + thick - 0.008 * r / over;
      // (Never wider than the row under it: a shoulder slopes in.)
      far[k] = math.min(far[k], rings.last.$3[k]);
    }
    rings.add((ring, centre, far));
  }
  // (The collar's rib, turned in at its top.)
  final rib = Float64List.fromList([for (final f in rings.last.$3) f - 0.008]);
  // (A hoodie's neck is a soft, thick edge; its hood is a piece of its
  // own, below.)
  rings.add((
    rings.last.$1,
    (0.0, collarY + 0.007, 0.0),
    hood ? Float64List.fromList([for (final f in rib) f + 0.008]) : rib,
  ));
  _soften(rings);
  _tube(part, rings, 0, 1, 1, 0.3);
  if (hood) {
    // The hood, down: a bag of cloth hanging behind the neck, between
    // the shoulder blades, thick at its top and rounding to its bottom.
    // It lies on the back's own shape, each row found on the skin.
    const down = 7;
    final first = part.count;
    var wide = 0;
    // (The same places round the back in every row.)
    List<int>? places;
    for (var j = 0; j <= down; j++) {
      final f = j / down;
      final y = collarY + 0.012 - 0.15 * f;
      final centre = (0.0, y, 0.0);
      final ring = s.loop(
        centre,
        const (0.0, 1.0, 0.0),
        all,
        n: n,
        within: 0.02,
      );
      if (ring == null) break;
      final far = _radii(ring, centre);
      // (Its width: the neck's and a little more at the top, drawn in
      // to its end.)
      final reach = 62 * math.sqrt(math.max(0.02, 1 - f * f)) * math.pi / 180;
      final swell = 0.05 + 0.04 * math.sin(math.pi * math.min(1.0, f * 1.2));
      places ??= [
        for (var k = 0; k < n; k++)
          if (math.atan2(ring[k].out.$1.abs(), -ring[k].out.$3) <
              80 * math.pi / 180)
            k,
      ];
      final row = <int>[];
      for (final k in places) {
        final o = ring[k].out;
        final at = math.atan2(o.$1.abs(), -o.$3);
        final w = at >= reach ? 0.0 : math.cos(math.pi / 2 * at / reach);
        // (Closed at its end, lying on the back.)
        final out = far[k] + 0.021 + thick + swell * math.sqrt(w);
        row.add(
          part.add(
            (centre.$1 + o.$1 * out, y, centre.$3 + o.$3 * out),
            o,
            k / n,
            0.307 + 0.133 * f,
            ring[k].weight,
          ),
        );
      }
      if (j == 0) wide = row.length;
      if (row.length != wide) break;
    }
    final made = (part.count - first) ~/ math.max(1, wide);
    for (var j = 0; j + 1 < made; j++) {
      for (var k = 0; k + 1 < wide; k++) {
        final a = first + j * wide + k, b = a + wide;
        part.idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
      }
    }
  }
  // The sleeves.
  for (final (i, side) in const ['L', 'R'].indexed) {
    final zones = {
      'upperArmTop$side',
      'upperArmBottom$side',
      if (long) 'foreArm$side',
    };
    var top = -double.infinity, low = double.infinity;
    final all = <V3>[];
    for (final p in s.parts) {
      if (!zones.contains(p.zone)) continue;
      for (var k = 0; k < p.count; k++) {
        final v = (p.pos[k * 3], p.pos[k * 3 + 1], p.pos[k * 3 + 2]);
        all.add(v);
        top = math.max(top, v.$2);
        low = math.min(low, v.$2);
      }
    }
    if (all.length < 8) continue;
    V3 middle(bool Function(double y) of) {
      var x = 0.0, y = 0.0, z = 0.0, m = 0;
      for (final v in all) {
        if (!of(v.$2)) continue;
        x += v.$1;
        y += v.$2;
        z += v.$3;
        m++;
      }
      return (x / m, y / m, z / m);
    }

    final span = top - low;
    final a = middle((y) => y > top - span * 0.25);
    final b = middle((y) => y < low + span * 0.25);
    final axis = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
    final sleeve = <(_Ring, V3, Float64List)>[];
    final steps = long ? 11 : 5;
    for (var r = 0; r <= steps; r++) {
      // (From the shoulder to above the elbow's half; a long one to
      // the wrist.)
      final t = long ? -0.1 + 1.24 * r / steps : -0.05 + 0.6 * r / steps;
      final centre = (
        a.$1 + axis.$1 * t,
        a.$2 + axis.$2 * t,
        a.$3 + axis.$3 * t,
      );
      final ring = s.loop(centre, axis, zones, n: 16, within: 0.04);
      if (ring == null) continue;
      final far = _radii(ring, centre);
      for (var k = 0; k < far.length; k++) {
        // (Close on the shoulder's round, looser to its hem.)
        far[k] += long
            // (Room at the elbow; drawn in at the cuff.)
            ? (r >= steps - 1
                  ? 0.006
                  : (r < 2 ? 0.007 + 0.004 * r : 0.014) + thick * 0.6)
            // (A sleeve's head lies flat on the shoulder, not puffed.)
            : (cut ? 0.008 : 0.009 + 0.011 * r / steps);
      }
      sleeve.add((ring, centre, far));
    }
    if (sleeve.length < 2) continue;
    _tube(part, sleeve, i * 0.5, 0, i * 0.5 + 0.5, 0.28);
  }
  if (cut) {
    // A T-shirt is the body's own surface (the rows above only found
    // its collar): the trunk's skin from the collar to the hem, and
    // each upper arm's to its sleeve's end, a few millimetres out, and
    // more over the hips, where it lies over a waistband.
    part.pos.clear();
    part.nor.clear();
    part.uv.clear();
    part.joints.clear();
    part.weights.clear();
    part.idx.clear();
    // (A round neck, lower in front.)
    final collar = collarY - 0.004;
    _skinCloth(
      s,
      part,
      const {'neck', 'chest', 'belly', 'hips'},
      keep: (p) =>
          math.min(p.$2 - hem, collar - 0.4 * math.max(0.0, p.$3) - p.$2),
      out: (p) {
        final t = ((sp.hipsY + 0.1 - p.$2) / 0.05).clamp(0.0, 1.0);
        return 0.006 + 0.006 * t * t * (3 - 2 * t);
      },
      place: (p) => (
        0.5 + math.atan2(p.$1, p.$3) / (2 * math.pi),
        () {
          // (Down from the collar; out on the shoulders it is past the
          // collar's rib, which is a ring round the neck.)
          final down = ((collar - p.$2) / (collar - hem)).clamp(0.0, 1.0);
          final from =
              math.sqrt(p.$1 * p.$1 + p.$3 * p.$3) - sp.neckR * 1.5 - 0.012;
          return 0.3 +
              0.7 * math.max(down, (from / 0.02).clamp(0.0, 1.0) * 0.09);
        }(),
      ),
    );
    for (final (i, side) in const ['L', 'R'].indexed) {
      final zones = {'upperArmTop$side', 'upperArmBottom$side'};
      var top = -double.infinity, low = double.infinity;
      final all = <V3>[];
      for (final p in s.parts) {
        if (!zones.contains(p.zone)) continue;
        for (var k = 0; k < p.count; k++) {
          final v = (p.pos[k * 3], p.pos[k * 3 + 1], p.pos[k * 3 + 2]);
          all.add(v);
          top = math.max(top, v.$2);
          low = math.min(low, v.$2);
        }
      }
      if (all.length < 8) continue;
      V3 middle(bool Function(double y) of) {
        var x = 0.0, y = 0.0, z = 0.0, m = 0;
        for (final v in all) {
          if (!of(v.$2)) continue;
          x += v.$1;
          y += v.$2;
          z += v.$3;
          m++;
        }
        return (x / m, y / m, z / m);
      }

      final span = top - low;
      final a = middle((y) => y > top - span * 0.25);
      final b = middle((y) => y < low + span * 0.25);
      final axis = (b.$1 - a.$1, b.$2 - a.$2, b.$3 - a.$3);
      final len2 = axis.$1 * axis.$1 + axis.$2 * axis.$2 + axis.$3 * axis.$3;
      final len = math.sqrt(len2);
      final ax = (axis.$1 / len, axis.$2 / len, axis.$3 / len);
      // (Round the arm from under it: towards the body, and the third.)
      final inX = a.$1 > 0 ? -1.0 : 1.0;
      final d = inX * ax.$1;
      var e1 = (inX - ax.$1 * d, -ax.$2 * d, -ax.$3 * d);
      final l1 = math.sqrt(e1.$1 * e1.$1 + e1.$2 * e1.$2 + e1.$3 * e1.$3);
      e1 = (e1.$1 / l1, e1.$2 / l1, e1.$3 / l1);
      final e2 = (
        ax.$2 * e1.$3 - ax.$3 * e1.$2,
        ax.$3 * e1.$1 - ax.$1 * e1.$3,
        ax.$1 * e1.$2 - ax.$2 * e1.$1,
      );
      const end = 0.52;
      double along(V3 p) =>
          ((p.$1 - a.$1) * axis.$1 +
              (p.$2 - a.$2) * axis.$2 +
              (p.$3 - a.$3) * axis.$3) /
          len2;
      _skinCloth(
        s,
        part,
        zones,
        keep: (p) => end - along(p),
        out: (p) => 0.006,
        place: (p) {
          final q = (p.$1 - a.$1, p.$2 - a.$2, p.$3 - a.$3);
          final x = q.$1 * e1.$1 + q.$2 * e1.$2 + q.$3 * e1.$3;
          final y = q.$1 * e2.$1 + q.$2 * e2.$2 + q.$3 * e2.$3;
          return (
            0.5 + math.atan2(y, x) / (2 * math.pi),
            0.28 * (along(p) / end).clamp(0.0, 1.0),
          );
        },
        u0: i * 0.5,
        uWide: 0.5,
      );
    }
  }
  final rnd = math.Random(3);
  return [
    _clothPicture(
      'top',
      id,
      label,
      part,
      cloth,
      trim,
      [
        'chest',
        'belly',
        'upperArmTopL',
        'upperArmTopR',
        if (long) ...[
          'upperArmBottomL',
          'upperArmBottomR',
          'foreArmL',
          'foreArmR',
        ],
      ],
      (u, v, x, y) {
        var lit = 0.97 + 0.03 * rnd.nextDouble();
        if (cut) {
          // (Laid round with a margin: see _skinCloth.)
          lit *= v > 0.3
              ? _teeLight(
                  ((u - 0.05) / 0.9 + 0.25) % 1,
                  (v - 0.3) / 0.7,
                  sleeve: false,
                )
              : _teeLight(
                  ((u * 2 % 1 - 0.05) / 0.9) % 1,
                  v / 0.28,
                  sleeve: true,
                );
        }
        if (v > 0.3) {
          // The body: the hem's two rows of stitching, the collar's rib.
          // (No painted folds: evenly spaced bands down the cloth read
          // as grey stripes, not as folds.)
          final down = (v - 0.3) / 0.7; // (0 the collar, 1 the hem)
          if (down > 0.955 && down < 0.965 || down > 0.975 && down < 0.983) {
            lit *= 0.82;
          }
          if (hood) {
            // Its hood's roll, a ribbed hem, the pouch pocket and the
            // two drawstrings in front (three quarters round).
            final f = u - 0.75;
            if (down > 0.92) {
              return (lit * ((x ~/ 3).isEven ? 1.0 : 0.84), true);
            }
            // (Its hood, lying on the back: lit on its thick top, in
            // shade to its end, a seam down its middle, a dark edge.)
            final back = (u - 0.25).abs();
            final g = down / 0.2, bx = back / 0.172;
            // (Round at its end, like a bag.)
            final r2 = bx * bx + g * g;
            if (r2 < 1) {
              lit *= 1.08 - 0.3 * g;
              if (back < 0.0025) lit *= 0.74;
              if (r2 > 0.8) lit *= 0.62;
            }
            final pouch = f.abs() < 0.11 && down > 0.78 && down < 0.91;
            if (pouch) lit *= 0.96;
            if ((f.abs() - 0.11).abs() < 0.002 && down > 0.78 && down < 0.91 ||
                (down - 0.78).abs() < 0.004 && f.abs() < 0.11) {
              lit *= 0.72;
            }
            if ((f.abs() - 0.022).abs() < 0.003 && down > 0.3 && down < 0.5) {
              return (1.15, true);
            }
            return (lit, false);
          }
          if (down < 0.07) {
            return (lit * ((x ~/ 3).isEven ? 1.0 : 0.86), true);
          }
          if (down < 0.085) lit *= 0.8;
        } else {
          // A sleeve: its hem, or a long one's cuff.
          final out = v / 0.28;
          if (long) {
            if (out > 0.9) {
              return (lit * ((x ~/ 3).isEven ? 1.0 : 0.85), true);
            }
          } else if (cut) {
            // (Two rows of thread at the hem.)
            if ((out - 0.9).abs() < 0.008 || (out - 0.95).abs() < 0.008) {
              lit *= 0.84;
            }
          } else if (out > 0.86 && out < 0.9) {
            lit *= 0.8;
          }
        }
        return (lit, false);
      },
      material: hood ? 'jersey_brushed_brown' : 'jersey_dark_b',
      painted: cut,
      trimMaterial: 'rib_navy',
      // (A hoodie: an eyelet where each drawstring comes out, and its
      // tip.)
      metal: !hood
          ? null
          : (u, v) {
              final down = (v - 0.3) / 0.7, f = (u - 0.75).abs() - 0.022;
              final dx = f / 0.006, eye = (down - 0.3) / 0.008;
              if (dx * dx + eye * eye < 1) return _steel;
              if (f.abs() < 0.004 && down > 0.48 && down < 0.5) return _steel;
              return null;
            },
    ),
  ];
}

List<RWornAccessory> _jeansBlue(RSkinOf s) => _jeans(
  s,
  'r_jeans_blue',
  'Blue jeans',
  const (0.2, 0.3, 0.47),
  const (0.78, 0.6, 0.3),
);
List<RWornAccessory> _jeansBlack(RSkinOf s) => _jeans(
  s,
  'r_jeans_black',
  'Black jeans',
  const (0.11, 0.11, 0.13),
  const (0.3, 0.3, 0.32),
);
List<RWornAccessory> _sweatsGrey(RSkinOf s) => _jeans(
  s,
  'r_sweats_grey',
  'Grey sweatpants',
  const (0.55, 0.56, 0.59),
  const (0.43, 0.44, 0.47),
  soft: true,
);
List<RWornAccessory> _shortsDenim(RSkinOf s) => _jeans(
  s,
  'r_shorts_denim',
  'Denim shorts',
  const (0.27, 0.38, 0.55),
  const (0.8, 0.62, 0.32),
  short: true,
);
List<RWornAccessory> _shortsKhaki(RSkinOf s) => _jeans(
  s,
  'r_shorts_khaki',
  'Khaki shorts',
  const (0.62, 0.55, 0.4),
  const (0.5, 0.44, 0.31),
  short: true,
  soft: true,
);
List<RWornAccessory> _skirtDenim(RSkinOf s) => _skirt(
  s,
  'r_skirt_denim',
  'Denim skirt',
  const (0.24, 0.34, 0.52),
  const (0.8, 0.62, 0.32),
  pleats: false,
);
List<RWornAccessory> _skirtBlack(RSkinOf s) => _skirt(
  s,
  'r_skirt_black',
  'Black pleated skirt',
  const (0.1, 0.1, 0.12),
  const (0.2, 0.2, 0.23),
  pleats: true,
);

// A skirt: one tube from the waist round the hips and on down round
// both legs, hanging from the hips' widest and flaring a little, to
// over the knee (a pleated one) or to the thighs' middle.
List<RWornAccessory> _skirt(
  RSkinOf s,
  String id,
  String label,
  V3 cloth,
  V3 trim, {
  required bool pleats,
}) {
  final sp = s.spec;
  final part = RPart('wear_bottom', RPage.accessory, slot: 'bottom');
  const n = 32;
  const zones = {'hips', 'belly', 'thighL', 'thighR'};
  final waist = sp.hipsY + 0.04;
  final hem = pleats
      ? sp.kneeY + 0.07
      : sp.kneeY + (sp.legTopY - sp.kneeY) * 0.45;
  const rows = 10;
  final rings = <(_Ring, V3, Float64List)>[];
  for (var r = 0; r <= rows; r++) {
    final y = waist + (hem - waist) * r / rows;
    final centre = (0.0, y, 0.0);
    final ring = s.loop(
      centre,
      const (0.0, 1.0, 0.0),
      zones,
      n: n,
      within: 0.03,
    );
    if (ring == null) {
      // (Between two rows of the skin's corners: as the row above.)
      if (rings.isEmpty) return const [];
      rings.add((rings.last.$1, centre, Float64List.fromList(rings.last.$3)));
      continue;
    }
    final far = _radii(ring, centre);
    for (var k = 0; k < n; k++) {
      far[k] += 0.014;
    }
    rings.add((ring, centre, far));
  }
  // (It hangs from the widest of the hips, and stands a little further
  // out each row down: a pleated one more.)
  final flare = pleats ? 0.006 : 0.0015;
  for (var r = 1; r <= rows; r++) {
    if (rings[r].$2.$2 > sp.hipsY - 0.03) continue;
    for (var k = 0; k < n; k++) {
      var above = rings[r - 1].$3[k];
      above = math.max(above, rings[r - 1].$3[(k + 1) % n] * 0.99);
      above = math.max(above, rings[r - 1].$3[(k + n - 1) % n] * 0.99);
      rings[r].$3[k] = math.max(rings[r].$3[k], above + flare);
    }
  }
  _soften(rings, passes: 3);
  _tube(part, rings, 0, 0, 1, 1);
  final rnd = math.Random(11);
  return [
    _clothPicture(
      'bottom',
      id,
      label,
      part,
      cloth,
      trim,
      const ['hips'],
      (u, v, x, y) {
        var lit = 0.96 + 0.04 * rnd.nextDouble();
        bool stitch(double d, double wide) =>
            d.abs() < wide && (x ~/ 3 + y ~/ 3).isEven;
        if (v < 0.07) {
          // The waistband.
          lit *= 0.9;
          if (!pleats &&
              (stitch(v - 0.065, 0.004) || stitch(v - 0.008, 0.004))) {
            return (1.0, true);
          }
          return (lit, pleats);
        }
        if (pleats) {
          // Knife pleats all round: each lit on one side, dark in its
          // fold, wider to the hem.
          final fold = (u * 22) % 1;
          lit *= 0.74 + 0.34 * fold;
          if (fold < 0.06) lit *= 0.7;
          if (v > 0.975) lit *= 0.85;
        } else {
          // Denim: the weave, the fly and a pocket's mouth each side in
          // front, the side seams, the hem's stitching.
          final f = u - 0.75;
          if (stitch(f, 0.003) && v < 0.5) return (1.0, true);
          final pocket = (f.abs() - 0.13) / 0.06;
          if (pocket.abs() < 1 &&
              stitch(v - 0.1 - 0.16 * (1 - pocket * pocket), 0.006)) {
            return (1.0, true);
          }
          if (stitch(u - 0.02, 0.003) || stitch(u - 0.5, 0.003)) {
            return (1.0, true);
          }
          if (v > 0.94 && v < 0.955) return (1.0, true);
          if (v > 0.93) lit *= 0.9;
        }
        return (lit, false);
      },
      material: pleats ? 'taffeta_smooth' : 'denim_blue',
      trimMaterial: pleats ? 'taffeta_smooth' : null,
      // (A denim one: its waistband's button and a rivet at each end of
      // the pockets' mouths.)
      metal: pleats
          ? null
          : (u, v) {
              final f = u - 0.75;
              final bx = (f - 0.012) / 0.011, by = (v - 0.035) / 0.011;
              if (bx * bx + by * by < 1) return _brass;
              for (final at in const [0.07, 0.19]) {
                final rx = (f.abs() - at) / 0.005, ry = (v - 0.1) / 0.005;
                if (rx * rx + ry * ry < 1) return _brass;
              }
              return null;
            },
    ),
  ];
}

// Jeans: a seat round the hips from the waist to under the crotch, and
// a leg down each leg to the ankle, straight from the knee (not drawn
// in to the calf).
List<RWornAccessory> _jeans(
  RSkinOf s,
  String id,
  String label,
  V3 cloth,
  V3 trim, {
  // Cut off over the knee.
  bool short = false,
  // Soft cloth, not denim: looser, with a drawstring waist (sweatpants
  // have a cuff at the ankle).
  bool soft = false,
}) {
  final sp = s.spec;
  final part = RPart('wear_bottom', RPage.accessory, slot: 'bottom');
  const n = 32;
  const up = (0.0, 1.0, 0.0);
  final baggy = soft ? 0.008 : 0.0;
  // (Long denim jeans: the leg's own shape; their wear, creases and
  // seams are in their picture.)
  final cut = !soft && !short;
  // The seat.
  const seat = {'hips', 'belly', 'thighL', 'thighR'};
  // (Down to under the trunk, between the legs' tops.)
  final waist = sp.hipsY + 0.035, under = sp.legTopY - 0.088;
  final rings = <(_Ring, V3, Float64List)>[];
  const rows = 6;
  for (var r = 0; r <= rows; r++) {
    final y = under + (waist - under) * r / rows;
    final centre = (0.0, y, 0.0);
    final ring = s.loop(centre, up, seat, n: n, within: 0.03);
    if (ring == null) return const [];
    final far = _radii(ring, centre);
    // (Roomier round the legs' tops, where the thighs move under it.)
    final room = (cut ? 0.009 : 0.016 + baggy) + 0.004 * (1 - r / rows);
    for (var k = 0; k < n; k++) {
      far[k] += room;
    }
    rings.add((ring, centre, far));
  }
  // (The seat hangs from the hips' widest: under it no narrower, so the
  // legs' tops are inside it all round.)
  for (var r = 2; r >= 0; r--) {
    for (var k = 0; k < n; k++) {
      rings[r].$3[k] = math.max(rings[r].$3[k], rings[r + 1].$3[k]);
    }
  }
  _soften(rings);
  _tube(part, rings, 0, 0.3, 1, 0);
  // (Closed under the crotch.)
  final ring0 = rings.first;
  final lid = part.add(
    (0.0, under, 0.0),
    (0, -1, 0),
    0.5,
    0.31,
    ring0.$1.first.weight,
  );
  for (var k = 0; k < n; k++) {
    part.idx.addAll([lid, k, k + 1]);
  }
  // The legs.
  for (final (i, side) in const ['L', 'R'].indexed) {
    final zones = {'thigh$side', 'shinTop$side', 'shinBottom$side'};
    final verts = <V3>[];
    for (final p in s.parts) {
      if (!zones.contains(p.zone)) continue;
      for (var k = 0; k < p.count; k++) {
        verts.add((p.pos[k * 3], p.pos[k * 3 + 1], p.pos[k * 3 + 2]));
      }
    }
    if (verts.length < 8) continue;
    final leg = <(_Ring, V3, Float64List)>[];
    final steps = short ? 5 : 11;
    final from = sp.legTopY - 0.085;
    final to = short ? sp.kneeY + 0.05 : 0.085;
    for (var r = 0; r <= steps; r++) {
      final y = from + (to - from) * r / steps;
      var x = 0.0, z = 0.0, m = 0;
      for (final v in verts) {
        if ((v.$2 - y).abs() > 0.04) continue;
        x += v.$1;
        z += v.$3;
        m++;
      }
      if (m == 0) continue;
      final centre = (x / m, y, z / m);
      final ring = s.loop(centre, up, zones, n: 16, within: 0.04);
      if (ring == null) continue;
      final far = _radii(ring, centre);
      // (Room where it bends: under the seat and round the knee.)
      final knee = math.exp(-math.pow((y - sp.kneeY) / 0.09, 2));
      var room =
          0.012 + baggy + 0.008 * math.max(0.0, 1 - r / 4) + 0.007 * knee;
      // (Shorts stand open at the hem; sweatpants draw in to a cuff.)
      if (short) room += 0.008 * r / steps;
      if (soft && !short && r == steps) room = 0.006;
      for (var k = 0; k < far.length; k++) {
        far[k] += room;
      }
      leg.add((ring, centre, far));
    }
    if (leg.length < 3) continue;
    // (Straight from the knee down.)
    for (var r = 1; r < leg.length; r++) {
      if (leg[r].$2.$2 > sp.kneeY + 0.02) continue;
      if (soft && !short && r == leg.length - 1) continue;
      for (var k = 0; k < 16; k++) {
        leg[r].$3[k] = math.max(leg[r].$3[k], leg[r - 1].$3[k] * 0.975);
      }
    }
    _soften(leg);
    _tube(part, leg, i * 0.5, 0.32, i * 0.5 + 0.5, 1);
  }
  final rnd = math.Random(9);
  // (How far down the leg's picture the knee is.)
  var kneeAt = ((sp.legTopY - 0.085 - sp.kneeY) / (sp.legTopY - 0.17)).clamp(
    0.2,
    0.7,
  );
  if (cut) {
    // Jeans are the body's own surface (see _skinCloth): the hips'
    // skin from the waistband down, and each leg's to the ankle, a few
    // millimetres out, a little more down the shin so the leg falls
    // straight.
    part.pos.clear();
    part.nor.clear();
    part.uv.clear();
    part.joints.clear();
    part.weights.clear();
    part.idx.clear();
    var fork = double.infinity;
    for (final p in s.parts) {
      if (p.zone != 'hips') continue;
      for (var k = 0; k < p.count; k++) {
        fork = math.min(fork, p.pos[k * 3 + 1]);
      }
    }
    _skinCloth(
      s,
      part,
      const {'belly', 'hips'},
      keep: (p) => waist - p.$2,
      out: (p) => 0.005,
      place: (p) => (
        0.5 + math.atan2(p.$1, p.$3) / (2 * math.pi),
        0.3 * ((waist - p.$2) / (waist - fork)).clamp(0.0, 1.0),
      ),
    );
    const end = 0.085;
    for (final (i, side) in const ['L', 'R'].indexed) {
      final zones = {'thigh$side', 'shinTop$side', 'shinBottom$side'};
      var top = -double.infinity;
      var tx = 0.0, tz = 0.0, tn = 0, bx = 0.0, bz = 0.0, bn = 0;
      for (final p in s.parts) {
        if (!zones.contains(p.zone)) continue;
        for (var k = 0; k < p.count; k++) {
          top = math.max(top, p.pos[k * 3 + 1]);
        }
      }
      if (top.isInfinite) continue;
      for (final p in s.parts) {
        if (!zones.contains(p.zone)) continue;
        for (var k = 0; k < p.count; k++) {
          final y = p.pos[k * 3 + 1];
          if (y > top - 0.08) {
            tx += p.pos[k * 3];
            tz += p.pos[k * 3 + 2];
            tn++;
          } else if (y < end + 0.08 && y > end) {
            bx += p.pos[k * 3];
            bz += p.pos[k * 3 + 2];
            bn++;
          }
        }
      }
      if (tn == 0 || bn == 0) continue;
      tx /= tn;
      tz /= tn;
      bx /= bn;
      bz /= bn;
      final outX = tx > 0 ? 1.0 : -1.0;
      final high = top;
      kneeAt = ((high - sp.kneeY) / (high - end)).clamp(0.2, 0.7);
      _skinCloth(
        s,
        part,
        zones,
        keep: (p) => p.$2 - end,
        out: (p) {
          final t = ((sp.kneeY - p.$2) / (sp.kneeY - end)).clamp(0.0, 1.0);
          return 0.005 + 0.016 * t * t * (3 - 2 * t);
        },
        place: (p) {
          final f = ((high - p.$2) / (high - end)).clamp(0.0, 1.0);
          final x = (p.$1 - (tx + (bx - tx) * f)) * outX;
          final z = p.$3 - (tz + (bz - tz) * f);
          return (0.5 + math.atan2(z, x) / (2 * math.pi), 0.32 + 0.68 * f);
        },
        u0: i * 0.5,
        uWide: 0.5,
      );
    }
  }
  return [
    _clothPicture(
      'bottom',
      id,
      label,
      part,
      cloth,
      trim,
      [
        'hips',
        if (!short) ...[
          'thighL',
          'thighR',
          'shinTopL',
          'shinTopR',
          'shinBottomL',
          'shinBottomR',
        ],
      ],
      (u, v, x, y) {
        if (soft) {
          // Soft cotton: an even knit, a ribbed waistband with its
          // drawstring, the side seams, a hem (or sweatpants' cuff).
          var lit = 0.97 + 0.03 * rnd.nextDouble();
          if (v < 0.3) {
            final down = v / 0.3;
            final f = u - 0.75;
            if (down < 0.14) {
              if ((f.abs() - 0.02).abs() < 0.004) return (1.2, true);
              return (lit * ((x ~/ 3).isEven ? 1.0 : 0.85), true);
            }
            if ((f.abs() - 0.02).abs() < 0.003 && down < 0.5) {
              return (1.2, true);
            }
            if (short && (f.abs() - 0.17).abs() < 0.04 && down > 0.55) {
              // (Khaki shorts' side pockets' flaps.)
              if ((down - 0.6).abs() < 0.012) lit *= 0.75;
            }
          } else {
            final down = (v - 0.32) / 0.68;
            final round = (u * 2) % 1;
            if ((round - 0.02).abs() < 0.004 || (round - 0.5).abs() < 0.004) {
              lit *= 0.85;
            }
            if (!short && down > 0.93) {
              return (lit * ((x ~/ 3).isEven ? 1.0 : 0.85), true);
            }
            if (short && down > 0.9 && down < 0.92) lit *= 0.8;
          }
          return (lit, false);
        }
        // Denim: a slanting weave, worn paler down the thighs' fronts.
        var lit = 0.96 + 0.04 * rnd.nextDouble();
        if (cut) {
          // (Laid round with a margin: see _skinCloth.)
          u = v < 0.3
              ? ((u - 0.05) / 0.9 + 0.25) % 1
              : ((u < 0.5 ? 0 : 1) + ((u * 2 % 1 - 0.05) / 0.9) % 1) / 2;
        }
        if (cut) {
          lit *= v < 0.3
              ? _jeansLight(u, v / 0.3, leg: false)
              : _jeansLight(
                  u * 2 % 1,
                  // (The picture's knee is a quarter of the way down.)
                  () {
                    final b = (v - 0.32) / 0.68;
                    return b < kneeAt
                        ? b / kneeAt * 0.255
                        : 0.255 + (b - kneeAt) / (1 - kneeAt) * 0.745;
                  }(),
                  leg: true,
                );
        }
        bool stitch(double d, double wide) =>
            d.abs() < wide && (x ~/ 3 + y ~/ 3).isEven;
        if (v < 0.3) {
          // The seat: the waistband, the fly, a pocket's mouth each
          // side in front (the front's middle is three quarters round).
          final down = v / 0.3;
          final f = u - 0.75;
          final b = u - 0.25; // (round from the back's middle)
          if (cut) {
            // (Worn pale in front, as the thighs under it are: no line
            // where the legs begin.)
            lit *=
                1 +
                0.3 *
                    _bell(f.abs() - 0.125, 0.06) *
                    math.max(0.0, (down - 0.5) / 0.5);
          }
          if (down < 0.16) {
            lit *= 0.9;
            if (stitch(down - 0.15, 0.012) || stitch(down - 0.02, 0.012)) {
              return (1.0, true);
            }
            // (Belt loops: two in front, one each side, one behind.)
            for (final at in const [0.69, 0.81, 0.5, 0.0, 1.0, 0.25]) {
              final d = (u - at).abs();
              if (d < 0.008) lit *= d > 0.006 ? 0.6 : 1.12;
            }
          } else if (b.abs() < 0.2) {
            // Behind: the yoke's seam, a V under the waistband, and a
            // patch pocket on each side with a pointed end.
            if (stitch(down - 0.24 - 0.5 * (0.2 - b.abs()), 0.012)) {
              return (1.0, true);
            }
            final q = (b.abs() - 0.095) / 0.062; // (-1 .. 1 across one)
            if (q.abs() < 1.08) {
              final end = 0.9 - 0.07 * q.abs();
              if (down > 0.5 && down < end) {
                lit *= 1.04;
                if (q.abs() > 0.9 || down < 0.53 || down > end - 0.03) {
                  if (stitch(0, 1)) return (1.0, true);
                  lit *= 0.9;
                }
              }
            }
          } else {
            if (stitch(f, 0.003) || stitch(f - 0.025, 0.003) && down < 0.7) {
              return (1.0, true);
            }
            final pocket = (f.abs() - 0.13) / 0.06;
            if (pocket.abs() < 1 &&
                stitch(down - 0.2 - 0.25 * (1 - pocket * pocket), 0.012)) {
              return (1.0, true);
            }
          }
        } else {
          final down = (v - 0.32) / 0.68;
          final round = (u * 2) % 1; // (round one leg)
          if (!cut) {
            // The side seams, the wear on the thigh, the hem.
            if (stitch(round - 0.02, 0.006) || stitch(round - 0.5, 0.006)) {
              return (1.0, true);
            }
            final front = math.exp(-math.pow((round - 0.75) / 0.14, 2));
            lit *=
                1 + 0.22 * front * math.exp(-math.pow((down - 0.25) / 0.2, 2));
            if (down > 0.955 && down < 0.972) return (1.0, true);
            if (down > 0.94) lit *= 0.9;
            return (lit, false);
          }
          // Its rows (of fourteen): the knee at 3 to 4, the stack's
          // folds at 9 (out), 10 (in) and 11 (out), the hem at 13,
          // turned in under at 14.

          // The outside seam's two rows of thread; the inseam, plain.
          if (stitch(round - 0.493, 0.004) || stitch(round - 0.507, 0.004)) {
            return (1.0, true);
          }
          if ((round - 0.02).abs() < 0.005 || (round - 0.98).abs() < 0.005) {
            lit *= 0.82;
          }
          // The hem's row of thread.
          if (stitch(down - 0.955, 0.005)) return (1.0, true);
          if (down > 0.955) lit *= 0.92;
        }
        return (lit, false);
      },
      material: soft
          ? (short ? 'taffeta_smooth' : 'jersey_brushed_brown')
          : (id.contains('black') ? 'denim_black' : 'denim_blue'),
      trimMaterial: soft ? 'rib_navy' : null,
      painted: cut,
      // (Denim: the waistband's button and a rivet at each end of the
      // pockets' mouths. Soft ones: the drawstring's tips.)
      metal: (u, v) {
        if (v > 0.3) return null;
        final down = v / 0.3, f = u - 0.75;
        if (soft) {
          return ((f.abs() - 0.02).abs() < 0.004 && down > 0.46 && down < 0.5)
              ? _steel
              : null;
        }
        final bx = (f - 0.012) / 0.011, by = (down - 0.085) / 0.037;
        if (bx * bx + by * by < 1) return _brass;
        for (final at in const [0.07, 0.19]) {
          final rx = (f.abs() - at) / 0.005, ry = (down - 0.2) / 0.017;
          if (rx * rx + ry * ry < 1) return _brass;
        }
        return null;
      },
    ),
  ];
}

// -------------------------------------------------------------- hair

const V3 _black = (0.085, 0.075, 0.075);
const V3 _brown = (0.26, 0.165, 0.11);
const V3 _blonde = (0.74, 0.6, 0.38);

// A cut: how thick it lies at its edge and on the crown, how far it
// stands out round the head's widest (an afro), and how far it hangs
// (0 none, 1 to the chin, 2 over the shoulders).
class _Cut {
  const _Cut(
    this.edge,
    this.top, {
    this.round = 0,
    this.hang = 0,
    this.curl = false,
  });
  final double edge, top, round;
  final int hang;
  final bool curl;
}

const _buzz = _Cut(0.006, 0.007);
const _crop = _Cut(0.007, 0.02);
const _afro = _Cut(0.03, 0.05, round: 0.02, curl: true);
const _bob = _Cut(0.012, 0.02, hang: 1);
const _longCut = _Cut(0.012, 0.018, hang: 2);

List<RWornAccessory> _hairBuzzBlack(RSkinOf s) =>
    _hair(s, 'r_hair_buzz_black', 'Buzz cut, black', _black, _buzz);
List<RWornAccessory> _hairBuzzBrown(RSkinOf s) =>
    _hair(s, 'r_hair_buzz_brown', 'Buzz cut, brown', _brown, _buzz);
List<RWornAccessory> _hairCropBlack(RSkinOf s) =>
    _hair(s, 'r_hair_crop_black', 'Short crop, black', _black, _crop);
List<RWornAccessory> _hairCropBrown(RSkinOf s) =>
    _hair(s, 'r_hair_crop_brown', 'Short crop, brown', _brown, _crop);
List<RWornAccessory> _hairCropBlonde(RSkinOf s) =>
    _hair(s, 'r_hair_crop_blonde', 'Short crop, blonde', _blonde, _crop);
List<RWornAccessory> _hairAfroBlack(RSkinOf s) =>
    _hair(s, 'r_hair_afro_black', 'Afro, black', _black, _afro);
List<RWornAccessory> _hairAfroBrown(RSkinOf s) =>
    _hair(s, 'r_hair_afro_brown', 'Afro, brown', _brown, _afro);
List<RWornAccessory> _hairBobBlack(RSkinOf s) =>
    _hair(s, 'r_hair_bob_black', 'Bob, black', _black, _bob);
List<RWornAccessory> _hairBobBrown(RSkinOf s) =>
    _hair(s, 'r_hair_bob_brown', 'Bob, brown', _brown, _bob);
List<RWornAccessory> _hairBobBlonde(RSkinOf s) =>
    _hair(s, 'r_hair_bob_blonde', 'Bob, blonde', _blonde, _bob);
List<RWornAccessory> _hairLongBlack(RSkinOf s) =>
    _hair(s, 'r_hair_long_black', 'Long, black', _black, _longCut);
List<RWornAccessory> _hairLongBrown(RSkinOf s) =>
    _hair(s, 'r_hair_long_brown', 'Long, brown', _brown, _longCut);
List<RWornAccessory> _hairLongBlonde(RSkinOf s) =>
    _hair(s, 'r_hair_long_blonde', 'Long, blonde', _blonde, _longCut);

// Hair: a shell on the skull from the hairline (over the brow in front,
// at the nape behind) to the crown, as thick as its cut; a hanging cut
// goes on down from its sides and back as a curtain, to the chin or
// over the shoulders. It follows the head. Under a hat it lies flat.
List<RWornAccessory> _hair(
  RSkinOf s,
  String id,
  String label,
  V3 colour,
  _Cut cut,
) {
  var top = -double.infinity, chin = double.infinity;
  var zLo = double.infinity, zHi = -double.infinity;
  for (final p in s.parts) {
    if (p.zone != 'head' && p.zone != 'face') continue;
    for (var i = 0; i < p.count; i++) {
      top = math.max(top, p.pos[i * 3 + 1]);
      if (p.zone == 'face') chin = math.min(chin, p.pos[i * 3 + 1]);
      zLo = math.min(zLo, p.pos[i * 3 + 2]);
      zHi = math.max(zHi, p.pos[i * 3 + 2]);
    }
  }
  if (!top.isFinite || !chin.isFinite) return const [];
  final high = top - chin;
  final flat = s.underHat;
  final edge = flat ? 0.003 : cut.edge;
  // (Under a hat its top lies right on the scalp: the hat hides it.)
  final crown = flat ? 0.0005 : cut.top;
  final round = flat ? 0.0 : cut.round;
  // The hairline: a tilted plane, high on the brow, low at the nape.
  final yFront = chin + high * 0.84;
  final yBack = chin + high * 0.3;
  final rise = math.atan2(yFront - yBack, zHi - zLo);
  final axis = (0.0, math.cos(rise), -math.sin(rise));
  final base = (0.0, (yFront + yBack) / 2, (zLo + zHi) / 2);
  const zones = {'head', 'face'};
  var reach = 0.0;
  for (final p in s.parts) {
    if (!zones.contains(p.zone)) continue;
    for (var i = 0; i < p.count; i++) {
      reach = math.max(
        reach,
        (p.pos[i * 3] - base.$1) * axis.$1 +
            (p.pos[i * 3 + 1] - base.$2) * axis.$2 +
            (p.pos[i * 3 + 2] - base.$3) * axis.$3,
      );
    }
  }
  const n = 32, rows = 11;
  final part = RPart('wear_hair', RPage.accessory, slot: 'hair');
  // (An afro is a ball round the skull's middle, not a shell that
  // follows the skull: its points are pushed out to the ball.)
  final ball = cut.curl && !flat;
  final mid = (
    base.$1 + axis.$1 * reach * 0.3,
    base.$2 + axis.$2 * reach * 0.3,
    base.$3 + axis.$3 * reach * 0.3,
  );
  var far = 0.0;
  if (ball) {
    for (final p in s.parts) {
      if (!zones.contains(p.zone)) continue;
      for (var i = 0; i < p.count; i++) {
        final d = (
          p.pos[i * 3] - mid.$1,
          p.pos[i * 3 + 1] - mid.$2,
          p.pos[i * 3 + 2] - mid.$3,
        );
        if (d.$1 * axis.$1 + d.$2 * axis.$2 + d.$3 * axis.$3 < 0) {
          continue;
        }
        far = math.max(far, math.sqrt(d.$1 * d.$1 + d.$2 * d.$2 + d.$3 * d.$3));
      }
    }
  }
  // (From its place on the hairline [from], a point [t] of the way up
  // the ball to its top: evenly round the ball, so it is round.)
  V3 puff(V3 from, double t) {
    final d = (from.$1 - mid.$1, from.$2 - mid.$2, from.$3 - mid.$3);
    final l = math.sqrt(d.$1 * d.$1 + d.$2 * d.$2 + d.$3 * d.$3);
    final c = (d.$1 * axis.$1 + d.$2 * axis.$2 + d.$3 * axis.$3) / l;
    final a0 = math.acos(c.clamp(-1.0, 1.0));
    var px = d.$1 / l - axis.$1 * c,
        py = d.$2 / l - axis.$2 * c,
        pz = d.$3 / l - axis.$3 * c;
    final pl = math.max(1e-9, math.sqrt(px * px + py * py + pz * pz));
    px /= pl;
    py /= pl;
    pz /= pl;
    final a = a0 * (1 - t);
    final q = math.min(1.0, t * 2.2);
    final to = l + (far + cut.top * 0.5 - l) * math.sin(q * math.pi / 2);
    final ca = math.cos(a) * to, sa = math.sin(a) * to;
    return (
      mid.$1 + axis.$1 * ca + px * sa,
      mid.$2 + axis.$2 * ca + py * sa,
      mid.$3 + axis.$3 * ca + pz * sa,
    );
  }

  final low = <V3>[];

  Map<int, double>? head;
  final rim = <({V3 at, V3 out, Map<int, double> weight})>[];
  for (var row = 0; row < rows; row++) {
    final t = row / rows;
    final up = reach * (1 - math.pow(1 - t, 1.25)) * 0.96;
    final centre = (
      base.$1 + axis.$1 * up,
      base.$2 + axis.$2 * up,
      base.$3 + axis.$3 * up,
    );
    final ring = s.loop(centre, axis, zones, n: n, within: 0.02);
    if (ring == null) return const [];
    head ??= ring.first.weight;
    final off = edge + (crown - edge) * t + round * math.sin(math.pi * t);
    for (var k = 0; k <= n; k++) {
      final r = ring[k % n];
      final on = (
        r.at.$1 + r.out.$1 * off,
        r.at.$2 + r.out.$2 * off,
        r.at.$3 + r.out.$3 * off,
      );
      if (row == 0) low.add(on);
      final at = ball ? puff(low[k], t) : on;
      if (row == 0 && k < n) rim.add((at: at, out: r.out, weight: head));
      // (All of it follows the head.)
      part.add(at, r.out, k / n, t * 0.5, head);
    }
  }
  final apex = ball
      ? (
          mid.$1 + axis.$1 * (far + cut.top * 0.5),
          mid.$2 + axis.$2 * (far + cut.top * 0.5),
          mid.$3 + axis.$3 * (far + cut.top * 0.5),
        )
      : (
          base.$1 + axis.$1 * (reach + crown),
          base.$2 + axis.$2 * (reach + crown),
          base.$3 + axis.$3 * (reach + crown),
        );
  for (var k = 0; k <= n; k++) {
    part.add(apex, axis, k / n, 0.5, head!);
  }
  for (var row = 0; row < rows; row++) {
    for (var k = 0; k < n; k++) {
      final a = row * (n + 1) + k, b = a + n + 1;
      part.idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
    }
  }
  // The hairline is not a cap's straight edge: below the shell's rim a
  // strip comes down the skin by its own amount at each place, a little
  // on the brow, none at the temples' corners, a sideburn before the
  // ear, little over the ear, and down the nape.
  final under = s.loop(
    (
      base.$1 - axis.$1 * 0.034,
      base.$2 - axis.$2 * 0.034,
      base.$3 - axis.$3 * 0.034,
    ),
    axis,
    zones,
    n: n,
    within: 0.02,
  );
  if (under != null && rim.length == n) {
    const marks = [
      (0.0, 0.25),
      (30.0, 0.0),
      (62.0, 0.95),
      (80.0, 0.8),
      (100.0, 0.08),
      (135.0, 0.25),
      (180.0, 0.45),
    ];
    final first = part.count;
    for (var k = 0; k <= n; k++) {
      final r = rim[k % n], u = under[k % n];
      final a = math.atan2(r.out.$1.abs(), r.out.$3) * 180 / math.pi;
      var w = marks.last.$2;
      for (var j = 0; j + 1 < marks.length; j++) {
        if (a <= marks[j + 1].$1) {
          final f = (a - marks[j].$1) / (marks[j + 1].$1 - marks[j].$1);
          final e = f * f * (3 - 2 * f);
          w = marks[j].$2 + (marks[j + 1].$2 - marks[j].$2) * e;
          break;
        }
      }
      // (Thin at its edge, lying on the skin.)
      final to = (
        u.at.$1 + u.out.$1 * 0.002,
        u.at.$2 + u.out.$2 * 0.002,
        u.at.$3 + u.out.$3 * 0.002,
      );
      part.add(
        (
          r.at.$1 + (to.$1 - r.at.$1) * w,
          r.at.$2 + (to.$2 - r.at.$2) * w,
          r.at.$3 + (to.$3 - r.at.$3) * w,
        ),
        r.out,
        k / n,
        0.0,
        head!,
      );
    }
    for (var k = 0; k < n; k++) {
      final a = first + k, b = k;
      part.idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
    }
  }
  if (cut.hang > 0) {
    // The curtain: from the hairline's sides and back (not the brow),
    // in order round the head.
    var start = 0;
    for (var k = 0; k < n; k++) {
      if (rim[k].out.$3 > 0.3 && rim[(k + 1) % n].out.$3 <= 0.3) start = k + 1;
    }
    final arc = [
      for (var j = 0; j < n; j++)
        if (rim[(start + j) % n].out.$3 <= 0.3) rim[(start + j) % n],
    ];
    final yEnd = cut.hang == 1 ? chin + high * 0.04 : s.spec.shoulderY - 0.16;
    const steps = 6;
    final m = arc.length;
    if (m >= 3) {
      final first = part.count;
      for (var j = 0; j <= steps; j++) {
        final f = j / steps;
        for (var k = 0; k < m; k++) {
          final r = arc[k];
          // (It falls straight, a little out from the head at first; a
          // long one's sides go back behind the shoulders, and its ends
          // turn in.)
          final out = 0.012 * math.sin(math.pi * f) * (cut.hang == 2 ? 0.6 : 1);
          final side = math.max(0.0, r.out.$3 + 0.5);
          final back = cut.hang == 2 ? 0.05 * f * side : 0.0;
          final x = r.at.$1 + r.out.$1 * out,
              z = r.at.$3 + r.out.$3 * out - back;
          part.add(
            (x * (1 - 0.06 * f * f), r.at.$2 + (yEnd - r.at.$2) * f, z),
            (r.out.$1, 0.0, r.out.$3),
            k / (m - 1),
            0.5 + 0.5 * f,
            r.weight,
          );
        }
      }
      for (var j = 0; j < steps; j++) {
        for (var k = 0; k + 1 < m; k++) {
          final a = first + j * m + k, b = a + m;
          part.idx.addAll([a, a + 1, b, b, a + 1, b + 1]);
        }
      }
    }
  }
  // Its picture: the shell in the top half (hairline at the top edge,
  // crown at the middle), the curtain in the bottom half.
  const pw = 512, ph = 512;
  final px = Uint8List(pw * ph * 4);
  final rnd = math.Random(17);
  // (Strands: each column its own shade, neighbours alike.)
  final strand = Float64List(pw);
  var run = 0.5;
  for (var x = 0; x < pw; x++) {
    run = (run * 0.6 + rnd.nextDouble() * 0.4);
    strand[x] = run;
  }
  for (var y = 0; y < ph; y++) {
    for (var x = 0; x < pw; x++) {
      final v = (y + 0.5) / ph;
      double lit;
      if (cut.curl) {
        // Tight curls: small round tufts, lit on top.
        final cx = (x / 9).floor(), cy = (y / 9).floor();
        final h = ((cx * 73856093) ^ (cy * 19349663)) & 0xff;
        final dx = (x % 9 - 4.0 + (h % 3 - 1)) / 4.5;
        final dy = (y % 9 - 4.0 + (h ~/ 3 % 3 - 1)) / 4.5;
        lit = 0.55 + 0.75 * math.max(0.0, 1 - dx * dx - dy * dy) + 0.002 * h;
      } else {
        lit = 0.62 + 0.7 * strand[(x + (y * 0.035).round()) % pw];
        lit *= 0.92 + 0.16 * rnd.nextDouble();
        // (Its shine: a soft band round the crown's side, and one down
        // the curtain.)
        final t = v < 0.5 ? v / 0.5 : (v - 0.5) / 0.5;
        final band = v < 0.5 ? 0.6 : 0.3;
        lit *= 1 + 0.5 * math.exp(-math.pow((t - band) / 0.12, 2));
        // (Darker at the hairline's edge and at the ends.)
        if (v < 0.5) lit *= 0.8 + 0.2 * (t * 6).clamp(0.0, 1.0);
        if (v > 0.5) lit *= 1 - 0.25 * t * t;
      }
      final o = (y * pw + x) * 4;
      px[o] = (colour.$1 * lit * 255).round().clamp(0, 255);
      px[o + 1] = (colour.$2 * lit * 255).round().clamp(0, 255);
      px[o + 2] = (colour.$3 * lit * 255).round().clamp(0, 255);
      px[o + 3] = 255;
    }
  }
  return [RWornAccessory('hair', id, label, part, px, pw, ph)];
}
