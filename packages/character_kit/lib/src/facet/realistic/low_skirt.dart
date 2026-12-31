// A skirt on the low-poly figures. Their other clothes are their skin
// (`ps2_garments.dart`); a skirt hangs free of it, so it is a piece of its
// own on a small picture of its own: a ring of cloth round the hips cut
// to the very body it is worn on (whatever its sliders say), with a dark
// lining. Under it are the bare legs and the underwear.
//
// It hangs on the cloth bones every character's skirt does (`cloth.dart`),
// solved for every key of a clip, and a fast turn carries it out
// ([skirtClothKeys]).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Matrix4, Mesh, Quaternion, Vector3;

import '../body.dart' show TailHinge;
import '../character.dart' show FacetModel;
import '../cloth.dart';
import '../gltf_export.dart' show FacetClip, clothExtras;
import '../mesh.dart';
import '../spec.dart';
import 'body_bends.dart' show realisticBentSkin;
import 'body_shape.dart' show RPage, RPart;
import 'low_parts.dart' show LowPart;
import 'body_figure.dart' show rSmooth;

/// How a skirt is cut (metres on a figure of the usual height).
class LowSkirt {
  const LowSkirt({
    this.rise = 0.05,
    this.length = 0.3,
    this.ease = 0.006,
    this.flare = 0.3,
    this.hug = 0.04,
    this.wave = 0.0,
    this.soft = 0.0,
    this.tiers = const [],
    this.ruffle = 0.02,
    this.dip = 0,
    this.fan = 1,
    this.knee,
    this.open = false,
  });

  /// How high its waist is over low jeans', and how far down from there
  /// its hem is.
  final double rise, length;

  /// How far off the body it lies, how much further out it goes a metre
  /// down (below [hug] from its waist, where it lies on the hips).
  final double ease, flare, hug;

  /// How far its pleats stand out and in at the hem, sharp; and how much
  /// it falls in a few round folds.
  final double wave, soft;

  /// Where each tier of a ruffled one starts (0 the waist, 1 the hem), and
  /// how far a tier stands out at its own hem. Three at most: the seams
  /// are the cloth's own rows.
  final List<double> tiers;
  final double ruffle;

  /// How much lower its hem hangs on her left than on her right.
  final double dip;

  /// How far a turn carries it out: 1 loose cloth, 0 a tight one.
  final double fan;

  /// Where its hem is instead of [length]: this far from the hips (0) to
  /// the knees (1), however long the legs are.
  final double? knee;

  /// A coat's tails: open down the middle of the front, its two edges
  /// meeting there, over all else that is worn.
  final bool open;

  /// Whether it goes on down over the knees.
  bool get long => length > 0.55;

  /// How far down it (0-1) its cloth row [r] is: even, or on a long one
  /// close together over the hips, one at the knees.
  /// ([hung]: from in under a top's hem, one just below that.)
  double at(int r, {bool hung = false}) => !long
      ? r / LowSkirtBody.rows
      : hung
      ? const [0.0, 0.1, 0.33, 0.69, 1.0][r]
      : const [0.0, 0.11, 0.31, 0.71, 1.0][r];
}

/// A row of a skirt's corners: the cloth row it hangs by, how far down the
/// skirt it is along the cloth (metres), and its corners.
class SkirtRow {
  SkirtRow(this.row, this.down, this.at, {this.own = true});
  final int row;
  final double down;
  final List<Vector3> at;
  final bool own;
}

/// A skirt as built on one body.
class LowSkirtBody {
  LowSkirtBody._(
    this.part,
    this.cut,
    this.mesh,
    this.rig,
    this.strips,
    this.belt,
    this.hem,
    this.hidden,
    this._seat,
  );

  /// The garment, its cut, its mesh and the bones it hangs on.
  final LowPart part;
  final LowSkirt cut;
  final RPart mesh;
  final ClothRig rig;

  /// Its rows of corners, a strip to each tier, and how far round it is at
  /// its waist and its hem.
  final List<List<SkirtRow>> strips;
  final double belt, hem;

  /// How much of it is up out of sight under the top's hem (metres): not
  /// built, so the picture starts that far down it.
  final double hidden;
  final _Seat _seat;

  /// Columns of corners round it, the first at the back's middle; rows of
  /// cloth down it.
  static const cols = 24, rows = 4;

  /// How many triangles it is, its lining whole.
  static const most = cols * 2 * (2 * rows - 1);

  /// The parts of its picture the outside and the lining have (texels of
  /// [pictureW] by [pictureH]).
  static const pictureW = 512, pictureH = 256;
  static const outside = (top: 0.0, height: 192.0, pad: 2.0);
  static const lining = (top: 192.0, height: 64.0, pad: 2.0);

  /// How long the cloth is down to each strip's end, for the picture.
  double get deep => strips.last.last.down;

  /// Where a place [down] the cloth is in the picture's outside (0-1 of the
  /// whole). The tiers' tucked tops have texels of their own.
  static double _v(double t, ({double top, double height, double pad}) r) =>
      (r.top + r.pad + t.clamp(0.0, 1.0) * (r.height - 2 * r.pad)) / pictureH;

  /// The skirt [part] on [body]: the figure's own skin (its arms out of
  /// the way), [hipsY] and [size] the figure's; [under]: the top's hem it
  /// goes up under, if there is one; [painted]: it is in a picture painted
  /// elsewhere, where a tier ends on the line the next begins on; [thin]:
  /// its lining, only seen from below, has a row less; [over]: a skirt it
  /// goes over too. (A coat's tails start on the hem they hang from, not
  /// in under it.)
  static LowSkirtBody build(
    LowPart part,
    LowSkirt k,
    RPart body,
    FacetSpec spec,
    Map<String, Vector3> bind, {
    required double size,
    double? under,
    bool painted = false,
    bool thin = false,
    RPart? over,
  }) {
    // (Open, its columns start in front: an edge at each end.)
    final from = k.open ? cols ~/ 2 : 0;
    final slices = _Slices(body, over);
    final waist = spec.hipsY - 0.004 + k.rise * size;
    var top = waist;
    if (under != null) {
      top = math.min(top, under + (k.open ? 0.016 * size : 0.008));
    }
    final hemY = switch (k.knee) {
      final far? => spec.hipsY + (spec.kneeY - spec.hipsY) * far,
      _ => spec.hipsY - 0.004 + (k.rise - k.length) * size,
    };
    // (A long one falls straight from in under the hem, not out from it.)
    final cut = under == null
        ? double.infinity
        : under - (k.long ? 0.055 * size : 0.006);
    final zMid = slices.middle(math.min(spec.hipsY, cut));

    double down(int r) => k.at(r, hung: under != null);

    // How far out the cloth is each way, every centimetre down: on the
    // body, and out from there as it is cut.
    const n = 48;
    final step = (top - hemY) / n;
    // (A coat's: all the way round the hem it hangs from, a little over it.)
    final lap = k.open ? slices.outline(top - 0.003, zMid, cols) : null;
    final out = <List<double>>[];
    for (var i = 0; i <= n; i++) {
      final y = top - step * i;
      // (Between two columns the cloth is flat: out over the body's own
      // corners there too.)
      final all = slices.reach(math.min(y, cut), zMid, cols * 3);
      // (Its waist goes in with the hollow of the back; under it the cloth
      // is stretched over from hip to hip.)
      final over = under != null
          ? 1.0
          : rSmooth(0, k.hug + 0.02, step * i / size);
      if (over < 1) {
        final own = slices.outline(math.min(y, cut), zMid, cols * 3);
        for (var c = 0; c < all.length; c++) {
          if (own[c] > 0) all[c] = own[c] + (all[c] - own[c]) * over;
        }
      }
      final hull = [
        for (var c = 0; c < cols; c++)
          [
            for (var j = -2; j <= 2; j++)
              all[(c * 3 + j + cols * 3) % (cols * 3)] *
                  (j.abs() == 2 ? 0.997 : 1.003),
          ].reduce(math.max),
      ];
      if (over < 1) {
        for (var c = 0; c < cols; c++) {
          hull[c] = all[c * 3] + (hull[c] - all[c * 3]) * over;
        }
      }
      final far = (step * i) / size;
      // (Its waist lies on the hips as trousers' does.)
      final off = under != null
          ? k.ease
          : 0.003 + (k.ease - 0.003) * rSmooth(0, k.hug + 0.02, far);
      final f = k.flare * rSmooth(k.hug - 0.02, k.hug + 0.03, far);
      out.add([
        for (var c = 0; c < cols; c++)
          math.max(
            hull[c] + off * size,
            i == 0
                ? (lap == null ? 0.0 : lap[c] + 0.004 * size)
                : out[i - 1][c] + (f > 0 || far > k.hug ? f : -9.0) * step,
          ),
      ]);
    }
    // (Its top edge is flat from corner to corner: out over the skin between
    // them too. Where the body has a corner of its own between two, the
    // nearer one is moved round onto it, or both would stand off there.)
    const split = 12, fine = cols * split;
    final turned = [for (var c = 0; c <= cols; c++) c * split];
    if (under == null) {
      final own = slices.outline(top, zMid, fine);
      double short(int c, int j) {
        final d = (c + 1) % cols;
        final a = out[0][c], b = out[0][d];
        const one = 2 * math.pi / fine;
        final turn = (turned[c + 1] - turned[c]) * one, t = j * one;
        final flat =
            a * b * math.sin(turn) / (a * math.sin(t) + b * math.sin(turn - t));
        return own[(turned[c] + j) % fine] + 0.0015 * size - flat;
      }

      // (From the back round each side to the front.)
      for (final right in const [false, true]) {
        for (var h = 1; h < cols ~/ 2; h++) {
          final c = right ? cols - 1 - h : h;
          var most = 0.0025 * size, at = 0;
          for (var j = 1; j < split; j++) {
            final wide = turned[c + 1] - turned[c];
            final more = short(c, right ? wide - j : j);
            if (more > most) (most, at) = (more, j);
          }
          if (at == 0) continue;
          final near = at <= split ~/ 2 ? h : h + 1;
          final to = right ? cols - near : near;
          if (near == cols ~/ 2 || turned[to] != to * split) continue;
          // (How far round from its own place.)
          final by = right
              ? to * split - (turned[c + 1] - at)
              : turned[c] + at - to * split;
          turned[to] += right ? -by : by;
          // (Not away from one that went the other way, too wide between
          // them: as far from it as any two are, and the next one out there.)
          final last = turned[right ? to + 1 : to - 1];
          final wide = (turned[to] - last).abs() > 1.7 * split;
          if (wide) turned[to] = last + (right ? -split : split);
          out[0][to] = own[turned[to]] + 0.003 * size;
          h += wide ? near - h - 1 : near - h;
        }
      }
      for (var pass = 0; pass < 6; pass++) {
        for (var c = 0; c < cols; c++) {
          final d = (c + 1) % cols, wide = turned[c + 1] - turned[c];
          for (var j = 1; j < wide; j++) {
            final more = short(c, j);
            if (more <= 0) continue;
            // (The nearer corner goes out the most, no more than it takes.)
            final k = j / wide, all = k * k + (1 - k) * (1 - k);
            out[0][c] += more * (1 - k) / all;
            out[0][d] += more * k / all;
          }
        }
      }
    }
    // (The cloth is flat from row to row and from column to column: out as
    // far as the roundest of the body between them needs.)
    for (var c = 0; c < cols; c++) {
      for (var pass = 0; pass < 3; pass++) {
        for (var r = 0; r < rows; r++) {
          final a = (down(r) * n).floor(), b = (down(r + 1) * n).floor();
          var more = 0.0;
          for (var i = a + 1; i < b; i++) {
            final f = (i - a) / (b - a);
            more = math.max(
              more,
              out[i][c] - out[a][c] * (1 - f) - out[b][c] * f,
            );
          }
          // (A coat's first row stays on its hem: the next goes out for both.)
          if (r > 0) out[a][c] += more;
          out[b][c] += r == 0 && k.open ? 2 * more : more;
        }
      }
    }
    // (Its waist is out of sight in under the top's hem.)
    if (under != null && !k.open) {
      final hem = slices.reach(under + 0.004, zMid, cols);
      for (var c = 0; c < cols; c++) {
        out[0][c] = math.min(
          out[0][c],
          // (a top dips in between the cheeks)
          hem[c] - 0.004 - (c < 3 || c > cols - 3 ? 0.02 * size : 0),
        );
      }
    }
    double way(int c) => -math.pi + 2 * math.pi * c / cols;
    Vector3 place(int c, double t, [double more = 0, double drop = 0]) {
      final x = t.clamp(0.0, 1.0) * n;
      final i = math.min(x.floor(), n - 1), f = x - i;
      final r = out[i][c] * (1 - f) + out[i + 1][c] * f + more;
      final a = t > 0 ? way(c) : -math.pi + 2 * math.pi * turned[c] / fine;
      return Vector3(
        math.sin(a) * r,
        top -
            (top - hemY) * t -
            drop -
            k.dip * size * t * t * rSmooth(-0.4, 1, math.sin(a)),
        zMid + math.cos(a) * r,
      );
    }

    final len = top - hemY;
    // (Only ever out from the body.)
    double fold(int c, double t) {
      final on = rSmooth(k.hug, 0.32, t * len / size);
      return size *
          on *
          (k.wave * (c.isEven ? 1 : 0) +
              k.soft * (0.5 + 0.5 * math.sin(way(c) * 6 + 0.6)));
    }

    final strips = <List<SkirtRow>>[];
    if (k.tiers.isEmpty) {
      strips.add([
        for (var r = 0; r <= rows; r++)
          SkirtRow(r, len * down(r), [
            for (var c = 0; c < cols; c++) place(c, down(r), fold(c, down(r))),
          ]),
      ]);
    } else {
      // The yoke, then each tier: gathered in at its top under the hem of
      // the one over it, standing out in ripples at its own hem.
      final at = [0.0, ...k.tiers, 1.0];
      final first = rows - k.tiers.length;
      for (var i = 0; i + 1 < at.length; i++) {
        final yoke = i == 0;
        final r0 = yoke ? 0 : first + i - 1, r1 = yoke ? first : first + i;
        final from = yoke ? 0.0 : at[i] - 0.03;
        final till = i + 2 < at.length && !yoke ? at[i + 1] + 0.035 : at[i + 1];
        strips.add([
          for (var r = r0; r <= r1; r++)
            () {
              final f = (r - r0) / (r1 - r0), t = from + (till - from) * f;
              final up = c2(i);
              return SkirtRow(r, len * t, own: r == r1 || yoke, [
                for (var c = 0; c < cols; c++)
                  yoke
                      ? place(c, t)
                      : place(
                          c,
                          t,
                          f *
                              size *
                              (k.ruffle +
                                  0.4 * k.ruffle * ((c + up).isEven ? 1 : -1)),
                          f * size * 0.006 * ((c + up) % 4 < 2 ? 1 : -1),
                        ),
              ]);
            }(),
        ]);
      }
    }

    // The mesh: the outside, then the lining a little inside it, facing in.
    final mesh = RPart('wear_${part.id}', RPage.skirt, slot: part.slot.name);
    final tags = <int>[];
    // (The waist goes with the skin it lies on, part of the way with a
    // bending back.)
    final bend = ((top - spec.hipsY) / (spec.spineY - spec.hipsY)).clamp(
      0.0,
      1.0,
    );
    final deep = strips.last.last.down;
    void grid(
      List<SkirtRow> strip,
      double inside,
      ({double top, double height, double pad}) box,
      bool lining,
    ) {
      final base = mesh.count;
      final tier = lining ? 0 : strips.indexOf(strip);
      double along(SkirtRow row) {
        if (!painted || tier == 0) return row.down / deep;
        final at = [0.0, ...k.tiers, 1.0];
        final f =
            (row.row - strip.first.row) / (strip.last.row - strip.first.row);
        return at[tier] + (at[tier + 1] - at[tier]) * f;
      }

      for (final row in strip) {
        for (var i = 0; i <= cols; i++) {
          final c = (i + from) % cols;
          var p = row.at[c];
          var a = way(c);
          if (k.open && i % cols == 0) {
            // (Each front goes on past the middle, her left one on top.)
            final by = i == 0 ? -lowCoatLapped : lowCoatLapped;
            final r = p.z - zMid + (i == 0 ? 0.005 * size : 0);
            a += by;
            p = Vector3(math.sin(by) * r, p.y, zMid + math.cos(by) * r);
          }
          final q = p - Vector3(math.sin(a), 0, math.cos(a)) * inside;
          final w = row.row > 0
              ? _follow(row.row / rows, math.sin(a))
              : under == null
              ? slices.bones(p)
              : {FJ.hips: 1 - bend, FJ.spine: bend};
          mesh.add(
            (q.x, q.y, q.z),
            (0, 0, 0),
            i / cols * (pictureW - 4) / pictureW + 2 / pictureW,
            _v(along(row), box),
            w,
          );
          tags.addAll([
            (k.open ? ClothPanel.coat : ClothPanel.skirt).index,
            k.open ? i : i % cols,
            row.row,
            row.own && !lining && (k.open || i < cols) ? 1 : 0,
          ]);
        }
      }
      // (Up at the waist the lining is against the body, never seen.)
      // (A thin one goes straight to its hem from two rows over it; its
      // corners there are still what [_Seat] keeps clear of the skin.)
      final skip = lining && thin;
      for (var i = lining ? 1 : 0; i + 1 < strip.length; i++) {
        if (skip && i == rows - 1) continue;
        final on = skip && i == rows - 2 ? 2 : 1;
        for (var c = 0; c < cols; c++) {
          final a = base + i * (cols + 1) + c, b = a + on * (cols + 1);
          // (cut across the same way on both sides)
          final q = c < cols ~/ 2
              ? [a, b, b + 1, a, b + 1, a + 1]
              : [a, b, a + 1, a + 1, b, b + 1];
          mesh.idx.addAll(lining ? q.reversed : q);
        }
      }
    }

    for (final s in strips) {
      grid(s, 0, outside, false);
    }
    // (One lining for all the tiers: along their tops.)
    final inner = <SkirtRow>[
      for (var r = 0; r <= rows; r++)
        () {
          final all = [
            for (final s in strips)
              for (final x in s)
                if (x.row == r) x,
          ];
          final x = all.reduce(
            (a, b) => a.at[0].z.abs() <= b.at[0].z.abs() ? a : b,
          );
          return SkirtRow(r, x.down, x.at, own: false);
        }(),
    ];
    grid(inner, 0.004 * size, lining, true);
    _normals(mesh);

    final fm = FacetMesh(
      Mesh(
        positions: Float32List.fromList(mesh.pos),
        normals: Float32List.fromList(mesh.nor),
        uvs: Float32List.fromList(mesh.uv),
        indices: Uint32List.fromList(mesh.idx),
      ),
      Uint16List.fromList(mesh.joints),
      Float32List.fromList(mesh.weights),
      cloth: Int16List.fromList(tags),
    );
    final rig = ClothRig.of(_SkirtModel(spec, bind, {'skirt': fm}));
    final (joints, weights) = rig.weightsFor('skirt', fm);
    mesh.joints.clear();
    mesh.weights.clear();
    for (var v = 0; v < joints.length; v += 4) {
      final w = <(int, double)>[
        for (var k = v; k < v + 4; k++)
          if (weights[k] > 0)
            // (what hangs from the waist hangs from where it goes)
            if (joints[k] == FJ.hips && bend > 0) ...[
              (FJ.hips, weights[k] * (1 - bend)),
              (FJ.spine, weights[k] * bend),
            ] else if (joints[k] != FJ.spine)
              (joints[k], weights[k] + 0.0),
      ]..sort((a, b) => b.$2.compareTo(a.$2));
      if (tags[v + 2] == 0) {
        w
          ..clear()
          ..addAll([(FJ.hips, 1 - bend), (FJ.spine, bend)]);
      }
      final use = w.take(4).toList();
      final sum = use.fold(0.0, (a, e) => a + e.$2);
      for (var k = 0; k < 4; k++) {
        mesh.joints.add(k < use.length ? use[k].$1 : 0);
        mesh.weights.add(k < use.length ? use[k].$2 / sum : 0);
      }
    }
    double round(List<Vector3> p) {
      var sum = 0.0;
      for (var c = 0; c < cols; c++) {
        sum += (p[(c + 1) % cols] - p[c]).length;
      }
      return sum;
    }

    return LowSkirtBody._(
      part,
      k,
      mesh,
      rig,
      strips,
      round(strips.first.first.at),
      round(strips.last.last.at),
      waist - top,
      _Seat.of(body, spec, zMid, top, hemY)
        ..long = k.long
        ..from = from
        ..room = k.open ? 0.02 : 0.009
        .._lay(rig, mesh, slices, zMid, size),
    );
  }

  // (Which way round a tier's ripples start.)
  static int c2(int i) => i;

  // The joints a corner would follow with no cloth bones: the hips, more
  // of the thigh on its side further down (as every skirt, legwear.dart).
  static Map<int, double> _follow(double f, double side) {
    final w = 0.4 * f * f * side.abs();
    return w < 0.01
        ? {FJ.hips: 1}
        : {
            FJ.hips: 1 - w,
            side > 0 ? FJ.upperLegL : FJ.mirror(FJ.upperLegL): w,
          };
  }

  static void _normals(RPart m) {
    final sum = <String, Vector3>{};
    Vector3 at(int i) =>
        Vector3(m.pos[i * 3], m.pos[i * 3 + 1], m.pos[i * 3 + 2]);
    String key(int i) =>
        '${(m.pos[i * 3] * 1e5).round()} ${(m.pos[i * 3 + 1] * 1e5).round()} '
        '${(m.pos[i * 3 + 2] * 1e5).round()}';
    for (var t = 0; t < m.idx.length; t += 3) {
      final a = at(m.idx[t]), b = at(m.idx[t + 1]), c = at(m.idx[t + 2]);
      final n = (b - a).cross(c - a);
      for (var k = 0; k < 3; k++) {
        (sum[key(m.idx[t + k])] ??= Vector3.zero()).add(n);
      }
    }
    for (var i = 0; i < m.count; i++) {
      final n = (sum[key(i)] ?? Vector3(0, 1, 0)).normalized();
      m.nor.setAll(i * 3, [n.x, n.y, n.z]);
    }
  }

  /// What the file says of [all] that hangs on a figure: of one, its own
  /// [extras]; of more, the panels of each, `fan` the first's, each panel
  /// with how far a turn carries it (`fan`).
  static Map<String, Object?> allExtras(List<LowSkirtBody> all) {
    final first = all.first.extras;
    if (all.length == 1) return first;
    return {
      ...first,
      'panels': [
        for (final h in all)
          for (final p in h.extras['panels']! as List)
            {...p as Map<String, Object?>, 'fan': h.cut.fan},
      ],
    };
  }

  /// What the file says of it: its chains and what they keep out of
  /// (`clothExtras`), and how a turn carries it out.
  Map<String, Object?> get extras {
    final all = clothExtras(rig)['cloth'] as Map<String, Object?>?;
    return {
      ...?all,
      'fan': {
        'amount': cut.fan,
        'rise': _rise,
        'settle': _settle,
        'how':
            'Turning at w radians a second, each bone\'s link hangs along '
            '(its own way at rest) + (straight out from the hips) x amount x '
            'w * w * r / 9.8, r the link\'s distance from the hips\' upright '
            'line; it takes about `rise` seconds to go out and `settle` to '
            'fall. Baked in every clip that turns: for turns a game makes '
            'itself.',
      },
    };
  }
}

// A skirt as the cloth's rig reads a figure: it, its body and its joints.
class _SkirtModel implements FacetModel {
  _SkirtModel(this.spec, this.bindJoints, this.parts);
  @override
  final FacetSpec spec;
  @override
  final Map<String, Vector3> bindJoints;
  @override
  final Map<String, FacetMesh> parts;
  @override
  TailHinge? get tailHinge => null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _P {
  const _P(this.x, this.y);
  final double x, y;
}

// How far the body reaches each way, height by height: all of it in one
// ring, as cloth round it lies (across from thigh to thigh).
class _Slices {
  _Slices(this.body, [RPart? over]) : pos = body.pos {
    const arms = {5, 6, 7, 8, 9, 10};
    bool arm(int v) {
      for (var k = v * 4; k < v * 4 + 4; k++) {
        if (body.weights[k] > 0 && arms.contains(body.joints[k])) return true;
      }
      return false;
    }

    for (var t = 0; t < body.idx.length; t += 3) {
      final i = body.idx.sublist(t, t + 3);
      if (!i.any(arm)) _tris.add(i);
    }
    if (over == null) return;
    final first = body.count;
    pos = [...body.pos, ...over.pos];
    for (var t = 0; t < over.idx.length; t += 3) {
      _tris.add([for (var k = t; k < t + 3; k++) over.idx[k] + first]);
    }
  }
  final RPart body;

  /// The corners' places: the body's, then what is over it.
  List<double> pos;
  final _tris = <List<int>>[];

  List<_P> _cut(double y) {
    final out = <_P>[];
    final p = pos;
    for (final t in _tris) {
      for (var e = 0; e < 3; e++) {
        final a = t[e] * 3, b = t[(e + 1) % 3] * 3;
        final d = p[b + 1] - p[a + 1];
        if (d.abs() < 1e-9) continue;
        final f = (y - p[a + 1]) / d;
        if (f < 0 || f > 1) continue;
        out.add(
          _P(p[a] + (p[b] - p[a]) * f, p[a + 2] + (p[b + 2] - p[a + 2]) * f),
        );
      }
    }
    return out;
  }

  /// The bones the skin nearest [q] goes with, and how much.
  Map<int, double> bones(Vector3 q) {
    final p = body.pos;
    var best = double.infinity;
    var by = const <int, double>{};
    for (final t in _tris) {
      if ((p[t[0] * 3 + 1] - q.y).abs() > 0.12) continue;
      final [a, b, c] = [
        for (final i in t) Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]),
      ];
      final ab = b - a, ac = c - a, aq = q - a;
      final d00 = ab.dot(ab), d01 = ab.dot(ac), d11 = ac.dot(ac);
      final d20 = aq.dot(ab), d21 = aq.dot(ac);
      final det = d00 * d11 - d01 * d01;
      if (det.abs() < 1e-14) continue;
      var v = math.max(0.0, (d11 * d20 - d01 * d21) / det);
      var w = math.max(0.0, (d00 * d21 - d01 * d20) / det);
      if (v + w > 1) (v, w) = (v / (v + w), w / (v + w));
      final off = (a + ab * v + ac * w - q).length;
      if (off >= best) continue;
      best = off;
      final to = <int, double>{};
      for (final (i, share) in [(t[0], 1 - v - w), (t[1], v), (t[2], w)]) {
        for (var k = i * 4; k < i * 4 + 4; k++) {
          final part = body.weights[k] * share;
          if (part > 0) to[body.joints[k]] = (to[body.joints[k]] ?? 0) + part;
        }
      }
      by = to;
    }
    // (Four at most, wholly.)
    final most = by.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final kept = most.take(4).toList();
    final all = kept.fold(0.0, (s, e) => s + e.value);
    return {for (final e in kept) e.key: e.value / all};
  }

  /// How far the body itself is from (0, [z]) at height [y], [n] ways
  /// round as [reach] (0 where nothing is).
  List<double> outline(double y, double z, int n) {
    final far = List.filled(n, 0.0);
    final p = pos;
    for (final t in _tris) {
      final cut = <_P>[
        for (var e = 0; e < 3; e++)
          if ((p[t[e] * 3 + 1] > y) != (p[t[(e + 1) % 3] * 3 + 1] > y))
            () {
              final a = t[e] * 3, b = t[(e + 1) % 3] * 3;
              final f = (y - p[a + 1]) / (p[b + 1] - p[a + 1]);
              return _P(
                p[a] + (p[b] - p[a]) * f,
                p[a + 2] + (p[b + 2] - p[a + 2]) * f - z,
              );
            }(),
      ];
      if (cut.length < 2) continue;
      final a = cut[0], b = cut[1], ex = b.x - a.x, ez = b.y - a.y;
      for (var c = 0; c < n; c++) {
        final way = -math.pi + 2 * math.pi * c / n;
        final dx = math.sin(way), dz = math.cos(way);
        final det = dx * ez - dz * ex;
        if (det.abs() < 1e-12) continue;
        final s = (a.x * dz - a.y * dx) / det;
        if (s < -1e-6 || s > 1 + 1e-6) continue;
        far[c] = math.max(far[c], (a.x * ez - a.y * ex) / det);
      }
    }
    return far;
  }

  double middle(double y) {
    final z = [for (final p in _cut(y)) p.y];
    return (z.reduce(math.min) + z.reduce(math.max)) / 2;
  }

  /// How far the ring round it all is from (0, [z]) at height [y], [n]
  /// ways round, the first straight behind.
  List<double> reach(double y, double z, int n) {
    final pts = _cut(y)
      ..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    double side(_P o, _P a, _P b) =>
        (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);
    List<_P> half(Iterable<_P> of) {
      final h = <_P>[];
      for (final p in of) {
        while (h.length > 1 && side(h[h.length - 2], h.last, p) <= 0) {
          h.removeLast();
        }
        h.add(p);
      }
      return h..removeLast();
    }

    final hull = [...half(pts), ...half(pts.reversed)];
    return [
      for (var c = 0; c < n; c++)
        () {
          final a = -math.pi + 2 * math.pi * c / n;
          final dx = math.sin(a), dz = math.cos(a);
          var far = 0.0;
          for (var i = 0; i < hull.length; i++) {
            final p = hull[i], q = hull[(i + 1) % hull.length];
            final ex = q.x - p.x, ez = q.y - p.y;
            final det = dx * ez - dz * ex;
            if (det.abs() < 1e-12) continue;
            final px = p.x, pz = p.y - z;
            final r = (px * ez - pz * ex) / det;
            final s = (px * dz - pz * dx) / det;
            if (s >= -1e-6 && s <= 1 + 1e-6) far = math.max(far, r);
          }
          return far;
        }(),
    ];
  }
}

// The seat under a skirt: the figure's own skin behind, which its thighs
// push out as they swing back or it sits down. The cloth's rig keeps the
// cloth out of the legs only; this keeps it over the seat.
class _Seat {
  _Seat(this.at, this.joints, this.weights, this.behind, this.edges);
  final List<Vector3> at;

  /// Which of [at] are behind.
  final List<bool> behind;

  /// The skin's own edges, as pairs of [at].
  final List<(int, int)> edges;
  final Uint16List joints;
  final Float32List weights;

  factory _Seat.of(
    RPart body,
    FacetSpec spec,
    double zMid,
    double top,
    double hem,
  ) {
    final bent = realisticBentSkin(body.joints, body.weights);
    const arms = {5, 6, 7, 8, 9, 10};
    final at = <Vector3>[], ji = <int>[], jw = <double>[];
    final behind = <bool>[];
    final index = <int, int>{};
    for (var v = 0; v < body.count; v++) {
      final p = Vector3(
        body.pos[v * 3],
        body.pos[v * 3 + 1],
        body.pos[v * 3 + 2],
      );
      if (p.y > top || p.y < hem - 0.05) continue;
      if ([
        for (var k = v * 4; k < v * 4 + 4; k++)
          if (body.weights[k] > 0) body.joints[k],
      ].any(arms.contains)) {
        continue;
      }
      index[v] = at.length;
      at.add(p);
      behind.add(p.z <= zMid && p.y >= hem);
      ji.addAll(bent.joints.sublist(v * 4, v * 4 + 4));
      jw.addAll(bent.weights.sublist(v * 4, v * 4 + 4));
    }
    return _Seat(
      at,
      Uint16List.fromList(ji),
      Float32List.fromList(jw),
      behind,
      {
        for (var t = 0; t < body.idx.length; t += 3)
          for (var e = 0; e < 3; e++)
            if (index[body.idx[t + e]] case final a?)
              if (index[body.idx[t + (e + 1) % 3]] case final b?)
                (math.min(a, b), math.max(a, b)),
      }.toList(),
    );
  }

  // What carries the skin in [pose] (and the leg bends in [worlds]): a
  // matrix a joint, seen from [from].
  static List<Matrix4> _skin(
    ClothRig rig,
    List<Matrix4> pose,
    List<Matrix4> worlds,
    Matrix4 from,
  ) => [
    for (var j = 0; j < pose.length; j++)
      from * pose[j] * Matrix4.translation(-rig.bindJoints[facetJoints[j]]!)
          as Matrix4,
    for (var b = 0; b < legBends.length; b++)
      from * worlds[b] * Matrix4.translation(-rig.extraBind[b]) as Matrix4,
  ];

  /// Where each of the cloth's points lies on the body when it is sat on
  /// (drawn in to it, a little of its flare left at the sides), and the
  /// skin it goes with there. By chain and row.
  late final List<List<(Vector3, Map<int, double>)>> _laid;

  // Places on the skin (two of [at], halfway between them) and the four
  // corners of the lining's panel over each, with how much each counts.
  // Last, which way is out there.
  final _under = <(int, int, List<(int, double)>, Vector3)>[];

  // Whether it goes on down over the knees (`LowSkirt.long`).
  bool long = false;

  // The column its lining starts in, and how far it keeps off the skin.
  int from = 0;
  double room = 0.009;

  // How far in front each chain is (0 to 1).
  late final List<double> _front;

  // The lining's corners: where each is and what carries it.
  late final List<(Vector3, List<(int, double)>)> _lining;

  void _lay(
    ClothRig rig,
    RPart mesh,
    _Slices slices,
    double zMid,
    double size,
  ) {
    final g = rig.grids.single;
    const cols = LowSkirtBody.cols, rows = LowSkirtBody.rows;
    const count = (rows + 1) * (cols + 1);
    _lining = [
      for (var v = mesh.count - count; v < mesh.count; v++)
        (
          Vector3(mesh.pos[v * 3], mesh.pos[v * 3 + 1], mesh.pos[v * 3 + 2]),
          [
            for (var k = v * 4; k < v * 4 + 4; k++)
              if (mesh.weights[k] > 0) (mesh.joints[k], mesh.weights[k] + 0.0),
          ],
        ),
    ];
    _front = [
      for (var c = 0; c < g.chains; c++)
        () {
          final b = g.bind[c][1];
          return rSmooth(0.1, 0.6, math.cos(math.atan2(b.x, b.z - zMid)));
        }(),
    ];
    const n = 360;
    final reach = <int, List<double>>{};
    for (final (a, b) in [
      for (var v = 0; v < at.length; v++) (v, v),
      ...edges,
    ]) {
      final q = (at[a] + at[b]) * 0.5;
      // (Not the inside of a thigh: no cloth lies on that.)
      final all = reach[(q.y * 200).round()] ??= slices.reach(q.y, zMid, n);
      final way = (math.atan2(q.x, q.z - zMid) + math.pi) / (2 * math.pi);
      final far = math.sqrt(q.x * q.x + (q.z - zMid) * (q.z - zMid));
      if (far < all[(way * n).round() % n] - (from > 0 ? 0.07 : 0.03) * size) {
        continue;
      }
      final c = math.min((way * cols).floor(), cols - 1);
      // (Which panel it is under, and how far across that: where a coat's
      // two fronts lie over each other, both.)
      final panels = <(int, double)>[];
      const wide = 2 * math.pi / cols, past = lowCoatLapped;
      final a0 = (way * 2 - 1) * math.pi;
      if (from > 0 && a0 > -math.max(wide, past) && a0 < wide) {
        if (a0 > -past) panels.add((0, (a0 + past) / (wide + past)));
        if (a0 < past) panels.add((cols - 1, (a0 + wide) / (wide + past)));
      } else {
        panels.add(((c - from + cols) % cols, way * cols - c));
      }
      for (final (i, u) in panels) {
        double row(int r) =>
            _lining[r * (cols + 1) + i].$1.y * (1 - u) +
            _lining[r * (cols + 1) + i + 1].$1.y * u;
        for (var r = 0; r < rows; r++) {
          if (q.y > row(r) || q.y <= row(r + 1)) continue;
          final v = (row(r) - q.y) / (row(r) - row(r + 1));
          final o = r * (cols + 1) + i;
          _under.add((
            a,
            b,
            [
              (o, (1 - u) * (1 - v)),
              (o + 1, u * (1 - v)),
              (o + cols + 1, (1 - u) * v),
              (o + cols + 2, u * v),
            ],
            Vector3(q.x / far, 0, (q.z - zMid) / far),
          ));
        }
      }
    }
    _laid = [
      for (var c = 0; c < g.chains; c++)
        [
          for (final b in g.bind[c])
            () {
              final a = math.atan2(b.x, b.z - zMid);
              final far = math.sqrt(b.x * b.x + (b.z - zMid) * (b.z - zMid));
              final way = ((a + math.pi) / (2 * math.pi) * n).round() % n;
              final snug = slices.reach(b.y, zMid, n)[way] + 0.01 * size;
              final r =
                  snug +
                  math.max(0.0, far - snug) * 0.3 * math.pow(math.sin(a), 2);
              final spot = Vector3(
                math.sin(a) * r,
                b.y,
                zMid + math.cos(a) * r,
              );
              final near = [
                for (var v = 0; v < at.length; v++) ((at[v] - spot).length2, v),
              ]..sort((a, b) => a.$1.compareTo(b.$1));
              final w = <int, double>{};
              var sum = 0.0;
              for (final (d, v) in near.take(10)) {
                final share = 1 / (d + 1e-4);
                sum += share;
                for (var k = v * 4; k < v * 4 + 4; k++) {
                  if (weights[k] > 0) {
                    w.update(
                      joints[k],
                      (x) => x + weights[k] * share,
                      ifAbsent: () => weights[k] * share,
                    );
                  }
                }
              }
              return (spot, {for (final e in w.entries) e.key: e.value / sum});
            }(),
        ],
    ];
  }

  /// Sat down (both thighs up in front), the cloth goes with the skin it
  /// lies on, all the way round: in under the seat and the thighs behind,
  /// as anyone smooths a skirt under them, and no further along them on
  /// top than beneath, so its hem stays level. (`cloth.dart` tucks a skirt
  /// in for a figure sat on its heels; this is for every other seat.)
  void sit(
    ClothRig rig,
    ClothGrid g,
    List<Matrix4> pose,
    List<Matrix4> worlds,
    double floorY,
  ) {
    final bind = rig.bindJoints;
    // (How far up each thigh is, from how the hips sit: 1 hanging, 0 level.)
    final hang = [
      for (final (a, b) in const [
        ('upperLegL', 'lowerLegL'),
        ('upperLegR', 'lowerLegR'),
      ])
        () {
          final bone = (bind[b]! - bind[a]!).normalized();
          return pose[FJ.hips]
              .rotated3(bone.clone())
              .dot(pose[facetJoints.indexOf(a)].rotated3(bone.clone()));
        }(),
    ].reduce(math.max);
    final sat = rSmooth(0.88, 0.62, hang);
    if (sat <= 0) return;
    final skin = _skin(rig, pose, worlds, Matrix4.identity());
    final turns = [
      for (final m in skin)
        Quaternion.fromRotation(m.getRotation())..normalize(),
    ];
    final p = rig.lastPoints[rig.grids.indexOf(g)];
    final lies = [
      for (final chain in p) [for (final q in chain) q.clone()],
    ];
    final ways = [
      for (final _ in p) <Quaternion>[Quaternion.identity()],
    ];
    for (var c = 0; c < g.chains; c++) {
      for (var k = 1; k <= g.rows; k++) {
        final (spot, w) = _laid[c][k];
        final to = Vector3.zero();
        Quaternion? way;
        var sum = 0.0;
        for (final e in w.entries) {
          to.add(skin[e.key].transformed3(spot.clone()) * e.value);
          sum += e.value;
          way = way == null
              ? turns[e.key]
              : _between(way, turns[e.key], e.value / sum);
        }
        lies[c][k] = to;
        ways[c].add(way!);
      }
    }
    final along = <int, Vector3>{};
    // (Its hem as far along the thighs as it is down them standing, over
    // and under: level.)
    for (var c = 0; c < g.chains; c++) {
      final b = g.bind[c].last;
      final left = rSmooth(-0.1, 0.1, b.x);
      if (long) {
        // (Below the knees it hangs with the shins.)
        final way = Vector3.zero();
        for (final (a, own) in [('lowerLegL', left), ('lowerLegR', 1 - left)]) {
          way.add(pose[facetJoints.indexOf(a)].rotated3(Vector3(0, -own, 0)));
        }
        along[pose.length + g.bone(c, g.rows - 1)] = way.normalized();
        continue;
      }
      var by = Vector3.zero(), leg = Vector3.zero();
      for (final (a, e, own) in [
        ('upperLegL', 'lowerLegL', left),
        ('upperLegR', 'lowerLegR', 1 - left),
      ]) {
        final m = pose[facetJoints.indexOf(a)];
        final bone = bind[e]! - bind[a]!, len = bone.length;
        final way = m.rotated3(bone / len);
        final want = (b - bind[a]!).dot(bone / len);
        final have = (lies[c][g.rows] - m.getTranslation()).dot(way);
        by += way * ((want - have) * own);
        leg += way * own;
      }
      along[pose.length + g.bone(c, g.rows - 1)] = leg.normalized();
      for (var k = 1; k <= g.rows; k++) {
        lies[c][k] += by * math.pow(k / g.rows, 1.5).toDouble();
      }
    }
    // (In front the lap folds: cloth goes straight over that, from the
    // waist to where its hem lies on the thighs.)
    for (var c = 0; c < g.chains; c++) {
      final front = _front[c];
      if (front <= 0) continue;
      // (A long one's: to over the knees, and down from there.)
      final end = long ? g.rows - 1 : g.rows;
      if (long) {
        final size = 0.18 * (bind['lowerLegL']! - bind['upperLegL']!).length;
        final x = g.bind[c][end].x, left = rSmooth(-0.1, 0.1, x);
        final knee = Vector3.zero(), out = Vector3.zero();
        for (final (hip, joint, own) in [
          ('upperLegL', 'lowerLegL', left),
          ('upperLegR', 'lowerLegR', 1 - left),
        ]) {
          final thigh = pose[facetJoints.indexOf(hip)];
          final shin = pose[facetJoints.indexOf(joint)];
          final side = Vector3(x - bind[joint]!.x, 0, 0);
          knee.add((shin.getTranslation() + thigh.rotated3(side)) * own);
          // (Out at the bend: on from the thigh, back from the shin.)
          out
            ..add(thigh.rotated3(Vector3(0, -own, 0)))
            ..add(shin.rotated3(Vector3(0, own, 0)));
        }
        if (out.length > 0.2) {
          final to = knee + out.normalized() * size;
          lies[c][end] += (to - lies[c][end]) * front;
          // (The hem falls from the bend, in toward the shins.)
          lies[c][g.rows] -= out.normalized() * (0.17 * size * front);
        }
      }
      for (var k = 1; k < end; k++) {
        final f = long
            ? (g.bind[c][0] - g.bind[c][k]).length /
                  (g.bind[c][0] - g.bind[c][end]).length
            : k / end;
        final to = lies[c][0] * (1 - f) + lies[c][end] * f;
        lies[c][k] += (to - lies[c][k]) * front;
      }
    }
    for (var c = 0; c < g.chains; c++) {
      for (var k = 1; k <= g.rows; k++) {
        final to = lies[c][k];
        to.y = math.max(to.y, floorY + 0.004);
        final m = worlds[g.bone(c, k - 1)];
        final now = Quaternion.fromRotation(m.getRotation())..normalize();
        final by = (to - p[c][k]) * sat;
        p[c][k].add(by);
        m.setFrom(
          Matrix4.compose(
            m.getTranslation() + by,
            _between(now, ways[c][k], sat),
            Vector3.all(1),
          ),
        );
      }
    }
    _clear(rig, g, p, pose, worlds, skin, sat, along);
  }

  /// A coat's tails, over whatever is on the legs: out till they are clear
  /// of it, however they hang. (The cloth's rig keeps them out of the bare
  /// legs only.)
  void over(
    ClothRig rig,
    ClothGrid g,
    List<Matrix4> pose,
    List<Matrix4> worlds,
  ) => _clear(
    rig,
    g,
    rig.lastPoints[rig.grids.indexOf(g)],
    pose,
    worlds,
    _skin(rig, pose, worlds, Matrix4.identity()),
    1,
    const {},
    deep: 0.2,
  );

  // Moves the cloth's bones out till each panel of the lining is clear of
  // the skin under it.
  void _clear(
    ClothRig rig,
    ClothGrid g,
    List<List<Vector3>> p,
    List<Matrix4> pose,
    List<Matrix4> worlds,
    List<Matrix4> skin,
    double sat,
    Map<int, Vector3> along, {
    double deep = 0.1,
  }) {
    final most = deep + 0.03;
    const slip = 0.05;
    final body = [
      for (var v = 0; v < at.length; v++)
        () {
          final q = Vector3.zero();
          for (var k = v * 4; k < v * 4 + 4; k++) {
            if (weights[k] > 0) {
              q.add(skin[joints[k]].transformed3(at[v].clone()) * weights[k]);
            }
          }
          return q;
        }(),
    ];
    // (Its cloth bones' places among the joints, and how far each is moved.)
    final moved = <int, Vector3>{
      for (var c = 0; c < g.chains; c++)
        for (var k = 0; k < g.rows; k++)
          pose.length + g.bone(c, k): Vector3.zero(),
    };
    final carry = [
      ...skin.take(pose.length),
      for (var b = 0; b < worlds.length; b++)
        worlds[b] * Matrix4.translation(-rig.extraBind[b]) as Matrix4,
    ];
    final still = [
      for (final (at, w) in _lining)
        () {
          final q = Vector3.zero();
          for (final (j, x) in w) {
            q.add(carry[j].transformed3(at.clone()) * x);
          }
          return q;
        }(),
    ];
    final ways = [
      for (final (a, _, _, way) in _under)
        () {
          final q = Vector3.zero();
          for (var k = a * 4; k < a * 4 + 4; k++) {
            if (weights[k] > 0) {
              q.add(skin[joints[k]].rotated3(way.clone()) * weights[k]);
            }
          }
          return q..normalize();
        }(),
    ];
    Vector3 now(int i) {
      final q = still[i].clone();
      for (final (j, x) in _lining[i].$2) {
        if (moved[j] case final m?) q.add(m * x);
      }
      return q;
    }

    for (var pass = 0; pass < 24; pass++) {
      for (final (i, (a, b, corners, _)) in _under.indexed) {
        final q = [for (final (i, _) in corners) now(i)];
        final on = Vector3.zero();
        for (var i = 0; i < 4; i++) {
          on.add(q[i] * corners[i].$2);
        }
        // (Out of the cloth: across it, from her right to her left in front,
        // by up it.)
        final n = (q[1] + q[3] - q[0] - q[2]).cross(q[0] + q[1] - q[2] - q[3]);
        if (n.length2 < 1e-12) continue;
        n.normalize();
        // (A panel folded over on itself says nothing of which way out is:
        // the skin's own does.)
        if (n.dot(ways[i]) < 0.3) n.setFrom(ways[i]);
        final need = ((body[a] + body[b]) * 0.5 - on).dot(n) + room;
        if (need <= 0 || need > deep) continue;
        final share = <int, double>{};
        for (final (i, x) in corners) {
          for (final (j, y) in _lining[i].$2) {
            if (moved.containsKey(j)) {
              share[j] = (share[j] ?? 0) + x * y;
            }
          }
        }
        final sum = share.values.fold(0.0, (s, x) => s + x * x);
        if (sum < 0.05) continue;
        for (final e in share.entries) {
          final m = moved[e.key]!
            ..add(n * math.min(0.02, need * e.value / sum));
          // (The hem only a little along the leg, so it stays level; and no
          // part far, whatever is asked of it: the cloth never sticks out
          // where no body is.)
          if (along[e.key] case final leg?) {
            final d = m.dot(leg);
            m.add(leg * (d.clamp(-slip, slip) - d));
          }
          if (m.length > most) m.scale(most / m.length);
        }
      }
    }
    for (var c = 0; c < g.chains; c++) {
      for (var k = 0; k < g.rows; k++) {
        final b = g.bone(c, k), by = moved[pose.length + b]! * sat;
        worlds[b].setTranslation(worlds[b].getTranslation() + by);
        p[c][k + 1].add(by);
      }
    }
  }

  // Part of the way ([t]) from one turn to another.
  static Quaternion _between(Quaternion a, Quaternion b, double t) {
    final s = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w < 0 ? -t : t;
    final u = 1 - t;
    return Quaternion(
      a.x * u + b.x * s,
      a.y * u + b.y * s,
      a.z * u + b.z * s,
      a.w * u + b.w * s,
    )..normalize();
  }

  /// Moves [g]'s points (and its bones in [worlds]) out over it.
  void push(
    ClothRig rig,
    ClothGrid g,
    List<Matrix4> pose,
    List<Matrix4> worlds,
  ) {
    final toHips = Matrix4.inverted(pose[FJ.hips]);
    final skin = _skin(rig, pose, worlds, toHips);
    // (each as: which way it is, how far out, how high)
    final seat = <(double, double, double)>[];
    for (var v = 0; v < at.length; v++) {
      if (!behind[v]) continue;
      final q = Vector3.zero();
      for (var k = v * 4; k < v * 4 + 4; k++) {
        if (weights[k] > 0) {
          q.add(skin[joints[k]].transformed3(at[v].clone()) * weights[k]);
        }
      }
      seat.add((math.atan2(q.x, q.z), math.sqrt(q.x * q.x + q.z * q.z), q.y));
    }
    final p = rig.lastPoints[rig.grids.indexOf(g)];
    for (var c = 0; c < g.chains; c++) {
      final h = [for (final v in p[c]) toHips.transformed3(v.clone())];
      final more = List.filled(h.length, 0.0);
      for (var k = 1; k < h.length; k++) {
        final a = h[k - 1], b = h[k];
        // (Only cloth that hangs down behind.)
        if (a.z > 0.02 || a.y - b.y < 0.02) continue;
        final way = math.atan2(a.x, a.z);
        final ra = math.sqrt(a.x * a.x + a.z * a.z) + more[k - 1];
        final rb = math.sqrt(b.x * b.x + b.z * b.z);
        for (final (w, r, y) in seat) {
          var d = (w - way).abs();
          if (d > math.pi) d = 2 * math.pi - d;
          if (d > 0.42 || y > a.y || y < b.y - 0.06) continue;
          final f = ((a.y - y) / (a.y - b.y)).clamp(0.0, 1.0);
          final need = r + 0.01 - (ra + (rb - ra) * f);
          if (need <= 0) continue;
          final by = need * rSmooth(0.42, 0.22, d);
          more[k] = math.max(more[k], by);
          if (k > 1) more[k - 1] = math.max(more[k - 1], by * (1 - f));
        }
      }
      for (var k = 1; k < h.length; k++) {
        if (more[k] == 0) continue;
        final r = math.sqrt(h[k].x * h[k].x + h[k].z * h[k].z);
        final out = pose[FJ.hips].rotated3(
          Vector3(h[k].x / r * more[k], 0, h[k].z / r * more[k]),
        );
        p[c][k].add(out);
        final m = worlds[g.bone(c, k - 1)];
        m.setTranslation(m.getTranslation() + out);
      }
    }
  }
}

// How far past the middle each front of a coat goes (radians round it).
const lowCoatLapped = 0.14;

// How long (seconds) a skirt takes to go out with a turn, and to fall.
const _rise = 0.08, _settle = 0.17;

/// Every cloth bone's keys (rotations, places) for clip [c]: the cloth
/// solved for the pose at each key, as on every character, then carried
/// out by how fast the hips are turning.
(List<Float32List>, List<Float32List>) skirtClothKeys(
  LowSkirtBody skirt,
  FacetClip c,
) {
  final rig = skirt.rig, bind = rig.bindJoints;
  final n = c.times.length, first = legBends.length;
  final count = rig.extraNames.length - first;
  final rot = [for (var i = 0; i < count; i++) Float32List(n * 4)];
  final pos = [for (var i = 0; i < count; i++) Float32List(n * 3)];
  final poses = [
    for (var k = 0; k < n; k++)
      facetJointWorlds(bind, {
        for (final j in facetJoints)
          j: Quaternion(
            c.rotations[j]![k * 4],
            c.rotations[j]![k * 4 + 1],
            c.rotations[j]![k * 4 + 2],
            c.rotations[j]![k * 4 + 3],
          ),
      }, Vector3(c.hips[k * 3], c.hips[k * 3 + 1], c.hips[k * 3 + 2])),
  ];
  final turn = _turning(c, poses);
  final g = rig.grids.single;
  for (var k = 0; k < n; k++) {
    final joints = poses[k];
    final worlds = rig.solve(joints, floorY: c.clothFloor);
    skirt._seat.push(rig, g, joints, worlds);
    skirt._seat.sit(rig, g, joints, worlds, c.clothFloor);
    if (skirt.cut.open) skirt._seat.over(rig, g, joints, worlds);
    final w = turn[k];
    if (skirt.cut.fan > 0 && w.abs() > 0.5) {
      _carry(rig, g, joints[FJ.hips], worlds, w, skirt.cut.fan);
    }
    final keys = rig.localKeys(joints, worlds);
    for (var i = 0; i < count; i++) {
      final (t, q) = keys[first + i];
      if (k > 0) {
        final o = (k - 1) * 4, r = rot[i];
        if (r[o] * q.x + r[o + 1] * q.y + r[o + 2] * q.z + r[o + 3] * q.w < 0) {
          q.setValues(-q.x, -q.y, -q.z, -q.w);
        }
      }
      rot[i].setAll(k * 4, [q.x, q.y, q.z, q.w]);
      pos[i].setAll(k * 3, [t.x, t.y, t.z]);
    }
  }
  return (rot, pos);
}

// How fast the cloth goes round at each key (radians a second), catching up
// with the hips and falling after them.
List<double> _turning(FacetClip c, List<List<Matrix4>> poses) {
  final n = poses.length;
  final fast = List.filled(n, 0.0);
  for (var k = 1; k < n; k++) {
    final a = poses[k - 1][FJ.hips], b = poses[k][FJ.hips];
    final dt = c.times[k] - c.times[k - 1];
    // (Upright: lying or tumbling, nothing hangs out round it.)
    if (dt < 1e-6 || a.entry(1, 1) < 0.6 || b.entry(1, 1) < 0.6) continue;
    var d =
        math.atan2(b.entry(0, 2), b.entry(2, 2)) -
        math.atan2(a.entry(0, 2), a.entry(2, 2));
    while (d > math.pi) {
      d -= 2 * math.pi;
    }
    while (d < -math.pi) {
      d += 2 * math.pi;
    }
    fast[k] = d / dt;
  }
  final out = List.filled(n, 0.0);
  final loop = c.extras['loop'] == true;
  var w = 0.0;
  for (var pass = 0; pass < (loop ? 2 : 1); pass++) {
    for (var k = 1; k < n; k++) {
      final dt = c.times[k] - c.times[k - 1];
      final t = fast[k].abs() > w.abs() ? _rise : _settle;
      w += (fast[k] - w) * (1 - math.exp(-dt / t));
      out[k] = w;
    }
    out[0] = loop ? w : 0;
  }
  return out;
}

// The bones of [g] in [worlds] carried out by a turn at [w] radians a second.
void _carry(
  ClothRig rig,
  ClothGrid g,
  Matrix4 hips,
  List<Matrix4> worlds,
  double w,
  double fan,
) {
  final p = rig.lastPoints[rig.grids.indexOf(g)];
  final mid = hips.getTranslation();
  // (The cloth trails the turn a little.)
  final trail = -w.sign * math.min(0.3, 0.025 * w.abs());
  for (var c = 0; c < g.chains; c++) {
    var at = p[c][0].clone();
    for (var k = 0; k < g.rows; k++) {
      final link = p[c][k + 1] - p[c][k];
      final len = link.length;
      final out = Vector3(at.x - mid.x, 0, at.z - mid.z);
      final r = out.length;
      if (r < 1e-6 || len < 1e-6) break;
      out.scale(1 / r);
      final t = trail * (k + 1) / g.rows;
      final a = Vector3(
        out.x * math.cos(t) + out.z * math.sin(t),
        0,
        out.z * math.cos(t) - out.x * math.sin(t),
      );
      final pull = math.min(
        0.4 + 1.5 * fan + 0.5 * k,
        fan * w * w * (r + len / 2) / 9.8,
      );
      final next = at + ((link / len) + a * pull).normalized() * len;
      final m = worlds[g.bone(c, k)];
      m.setTranslation(m.getTranslation() + (next - p[c][k + 1]));
      at = next;
    }
  }
}
