/// The realistic look's pictures: a drawn label, sign or cover as clean
/// print (its texels' stairs smoothed, its inks a little faded:
/// [printedPicture]), a sticker as that sticker on worn vinyl
/// ([vinylPicture]), what is painted on a thing as paint on what the
/// thing is made of ([paintedPicture]), landscapes on the cartoon posters
/// ([posterPrint]), and what an Item Creator item or a car standing in
/// the room gets: its page's colours ([realisticPage]) and the light
/// in its corners smoothed round ([softLight]).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh;

import 'realistic_look.dart';

int _rgb(num r, num g, num b) =>
    0xFF000000 |
    r.round().clamp(0, 255) << 16 |
    g.round().clamp(0, 255) << 8 |
    b.round().clamp(0, 255);

int _mix(int a, int b, double k) => _rgb(
  (a >> 16 & 255) * (1 - k) + (b >> 16 & 255) * k,
  (a >> 8 & 255) * (1 - k) + (b >> 8 & 255) * k,
  (a & 255) * (1 - k) + (b & 255) * k,
);

/// The longest side of a drawn picture that is still made finer.
const _finerUpTo = 128;

/// [px] ([w] x [h]) twice as fine, every slanted edge cut straight
/// instead of in stairs.
Uint32List _twice(Uint32List px, int w, int h) {
  final out = Uint32List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = px[y * w + x];
      final a = px[math.max(0, y - 1) * w + x];
      final d = px[math.min(h - 1, y + 1) * w + x];
      final c = px[y * w + math.max(0, x - 1)];
      final b = px[y * w + math.min(w - 1, x + 1)];
      final at = y * 2 * w * 2 + x * 2;
      out[at] = c == a && c != d && a != b ? a : p;
      out[at + 1] = a == b && a != c && b != d ? b : p;
      out[at + w * 2] = d == c && d != b && c != a ? c : p;
      out[at + w * 2 + 1] = b == d && b != a && d != c ? d : p;
    }
  }
  return out;
}

/// [px] with every texel a little of its neighbours' colour.
Uint32List _softened(Uint32List px, int w, int h) {
  final out = Uint32List(px.length);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var r = 0, g = 0, b = 0;
      for (var j = -1; j <= 1; j++) {
        for (var i = -1; i <= 1; i++) {
          final c = px[(y + j).clamp(0, h - 1) * w + (x + i).clamp(0, w - 1)];
          final k = (2 - i.abs()) * (2 - j.abs());
          r += (c >> 16 & 255) * k;
          g += (c >> 8 & 255) * k;
          b += (c & 255) * k;
        }
      }
      out[y * w + x] = _rgb(r / 16, g / 16, b / 16);
    }
  }
  return out;
}

/// The size [printedPicture] makes a picture of [w] x [h].
(int, int) printedSize(int w, int h) =>
    math.max(w, h) > _finerUpTo ? (w, h) : (w * 2, h * 2);

/// Drawn picture [px] ([w] x [h], [clear]: 1 where it is cut out) as
/// clean print, each colour as [ink] makes it: its size, texels and
/// cut-outs.
(int, int, Uint32List, Uint8List) printedPicture(
  Uint32List px,
  Uint8List clear,
  int w,
  int h,
  int Function(int c) ink,
) {
  final memo = <int, int>{};
  var out = Uint32List.fromList([for (final c in px) memo[c] ??= ink(c)]);
  if (math.max(w, h) > _finerUpTo) return (w, h, out, clear);
  out = _softened(_twice(out, w, h), w * 2, h * 2);
  return (
    w * 2,
    h * 2,
    out,
    Uint8List.fromList([
      for (var y = 0; y < h * 2; y++)
        for (var x = 0; x < w * 2; x++) clear[(y ~/ 2) * w + x ~/ 2],
    ]),
  );
}

// ------------------------------------------ stickers and painted things

/// How many times finer a sticker or a painted picture of [w] x [h] is:
/// at least twice, until its longest side has [realTextureSize].
int drawnTimes(int w, int h) {
  var k = 2;
  while (math.max(w, h) * k < realTextureSize) {
    k *= 2;
  }
  return k;
}

/// [px] ([w] x [h]) [drawnTimes] as fine, its stairs cut straight: each
/// new texel the colour there is most of round it, so points and edges
/// stay where they were drawn.
Uint32List _finer(Uint32List px, int w, int h) {
  final k = drawnTimes(w, h) ~/ 2, tw = w * 2, th = h * 2;
  final two = _twice(px, w, h);
  if (k == 1) return two;
  final out = Uint32List(tw * k * th * k);
  final share = <int, double>{};
  for (var y = 0; y < th * k; y++) {
    for (var x = 0; x < tw * k; x++) {
      final sx = (x + 0.5) / k - 0.5, sy = (y + 0.5) / k - 0.5;
      share.clear();
      for (var j = sy.round() - 2; j <= sy.round() + 2; j++) {
        for (var i = sx.round() - 2; i <= sx.round() + 2; i++) {
          final c = two[j.clamp(0, th - 1) * tw + i.clamp(0, tw - 1)];
          final d = (i - sx) * (i - sx) + (j - sy) * (j - sy);
          share[c] = (share[c] ?? 0) + math.exp(-d / 1.7);
        }
      }
      var most = 0.0;
      for (final MapEntry(key: c, value: n) in share.entries) {
        if (n > most) {
          most = n;
          out[y * tw * k + x] = c;
        }
      }
    }
  }
  return out;
}

Uint8List _finerCut(Uint8List clear, int w, int h) {
  final k = drawnTimes(w, h);
  return Uint8List.fromList([
    for (var y = 0; y < h * k; y++)
      for (var x = 0; x < w * k; x++) clear[(y ~/ k) * w + x ~/ k],
  ]);
}

/// Sticker [px] ([w] x [h], [clear]: 1 where it is cut out) as the same
/// sticker on real vinyl: its own drawing, each colour as [ink] has it,
/// the ink thin in places, its edge scuffed, a soft sheen across it.
(Uint32List, Uint8List) vinylPicture(
  Uint32List px,
  Uint8List clear,
  int w,
  int h,
  int Function(int c) ink,
) {
  final k = drawnTimes(w, h), tw = w * k, th = h * k;
  final memo = <int, int>{};
  final cut = _finerCut(clear, w, h);
  final out = _softened(
    Uint32List.fromList([for (final c in _finer(px, w, h)) memo[c] ??= ink(c)]),
    tw,
    th,
  );
  // (How far each texel is from the edge it was cut to, in texels.)
  final rim = math.max(2, math.min(tw, th) ~/ 24);
  double inside(int x, int y) {
    var near = rim + 1.0;
    for (var j = -rim - 1; j <= rim + 1; j++) {
      for (var i = -rim - 1; i <= rim + 1; i++) {
        final a = x + i, b = y + j;
        if (a >= 0 && b >= 0 && a < tw && b < th && cut[b * tw + a] == 0) {
          continue;
        }
        near = math.min(near, math.sqrt(i * i + j * j));
      }
    }
    return near;
  }

  final most = math.max(tw, th);
  for (var y = 0; y < th; y++) {
    for (var x = 0; x < tw; x++) {
      if (cut[y * tw + x] == 1) continue;
      final u = x / most, v = y / most;
      final worn = realNoise(u * 6, v * 6, 6, 31);
      final fine = realNoise(u * 30, v * 30, 30, 32);
      // (Where sun and hands get at it the ink is thinner.)
      var c = _mix(out[y * tw + x], 0xFFCFC8B8, 0.03 + worn * 0.11);
      final edge = 1 - (inside(x, y) - 1).clamp(0.0, rim) / rim;
      c = _mix(c, 0xFF8F8675, edge * (0.12 + 0.5 * fine));
      final scratch = ((fine * 0.6 + worn * 0.4 - 0.74) * 9).clamp(0.0, 1.0);
      c = _mix(c, 0xFFD8D2C4, scratch * 0.5);
      final sheen = math.max(0.0, 1 - ((u + v * 0.55 - 0.5) / 0.2).abs());
      c = _mix(c, 0xFFFFFFFF, sheen * sheen * 0.13);
      out[y * tw + x] = realTimes(c, 0.95 + fine * 0.07);
    }
  }
  return (out, cut);
}

/// Picture [px] painted on a thing (a flame on a locker, a star on a
/// door), as paint on what the thing is made of: its ground in the
/// colours [ground] gives (null: not the ground, part of the drawing),
/// the drawing in [ink], both under the grain, stains and bare spots of
/// [stuff] (that stuff's own texture), [across] texels of [px] to one
/// repeat of it.
(Uint32List, Uint8List) paintedPicture(
  Uint32List px,
  Uint8List clear,
  int w,
  int h, {
  required int? Function(int c) ground,
  required int Function(int c) ink,
  required Uint32List stuff,
  required double across,
}) {
  final k = drawnTimes(w, h), tw = w * k, th = h * k;
  final memo = <int, (int, int)>{};
  final colour = _finer(px, w, h), drawn = Uint32List(tw * th);
  for (var i = 0; i < colour.length; i++) {
    final c = colour[i];
    final (to, on) = memo[c] ??= switch (ground(c)) {
      final g? => (g, 0xFF000000),
      null => (ink(c), 0xFFFFFFFF),
    };
    colour[i] = to;
    drawn[i] = on;
  }
  final soft = _softened(colour, tw, th), on = _softened(drawn, tw, th);
  const n = realTextureSize;
  // (Between the middles of the stuff's texels.)
  int at(double x, double y) {
    final xi = (x - 0.5).floor(), yi = (y - 0.5).floor();
    final fx = x - 0.5 - xi, fy = y - 0.5 - yi;
    int one(int a, int b) => stuff[b % n * n + a % n];
    return _mix(
      _mix(one(xi, yi), one(xi + 1, yi), fx),
      _mix(one(xi, yi + 1), one(xi + 1, yi + 1), fx),
      fy,
    );
  }

  final out = Uint32List(tw * th);
  for (var y = 0; y < th; y++) {
    for (var x = 0; x < tw; x++) {
      final i = y * tw + x;
      final s = at((x + 0.5) / k / across * n, (y + 0.5) / k / across * n);
      final under = _rgb(
        (soft[i] >> 16 & 255) * (s >> 16 & 255) / 255,
        (soft[i] >> 8 & 255) * (s >> 8 & 255) / 255,
        (soft[i] & 255) * (s & 255) / 255,
      );
      // (The drawing went on last: less worn than the ground.)
      out[i] = _mix(under, soft[i], (on[i] & 255) / 255 * 0.5);
    }
  }
  return (out, _finerCut(clear, w, h));
}

// ------------------------------------------------------------- posters

/// What a poster shows: far hills, dunes, a wood in mist, a town at
/// night, the sea, or stars over a ridge; its sky's two colours, its
/// ground's far and near ones, and where its sun or moon is (null: none).
typedef _View = ({
  String kind,
  int top,
  int low,
  int far,
  int near,
  (double, double, double)? disc,
});

const _views = <String, _View>{
  'poster_skater': (
    kind: 'hills',
    top: 0xFF5E7186,
    low: 0xFFD8A878,
    far: 0xFF8A8486,
    near: 0xFF2E3638,
    disc: (0.66, 0.4, 0.09),
  ),
  'poster_flame': (
    kind: 'dunes',
    top: 0xFF9AA6A2,
    low: 0xFFE4CC9C,
    far: 0xFFC89A62,
    near: 0xFF7E4E30,
    disc: (0.3, 0.26, 0.07),
  ),
  'poster_cat': (
    kind: 'wood',
    top: 0xFFB9C2B8,
    low: 0xFFD9D9CA,
    far: 0xFF96A598,
    near: 0xFF26352C,
    disc: null,
  ),
  'poster_bridge': (
    kind: 'town',
    top: 0xFF28344A,
    low: 0xFFB67C5C,
    far: 0xFF5A5562,
    near: 0xFF1C2029,
    disc: null,
  ),
  'poster_bolt': (
    kind: 'sea',
    top: 0xFF56626C,
    low: 0xFFC2C4BA,
    far: 0xFF6F8A90,
    near: 0xFF22383F,
    disc: null,
  ),
  'poster_star': (
    kind: 'stars',
    top: 0xFF141A28,
    low: 0xFF46546A,
    far: 0xFF2A3440,
    near: 0xFF11161B,
    disc: (0.7, 0.24, 0.05),
  ),
};

/// The landscape on cartoon poster [id] in the realistic look ([w] x [h]
/// texels); null: [id] is none.
Uint32List Function(int w, int h)? posterPrint(String id) =>
    switch (_views[id]) {
      final v? => (w, h) => _poster(v, w, h),
      null => null,
    };

Uint32List _poster(_View v, int w, int h) {
  final out = Uint32List(w * h);
  final seed = v.kind.length * 7 + v.kind.codeUnitAt(0);
  // (Each row of hills: how high its top is at [x], 0 the bottom.)
  double ridge(double x, int row) {
    final rough = switch (v.kind) {
      'hills' || 'stars' => 1.0,
      'dunes' => 0.35,
      _ => 0.3,
    };
    final n =
        realNoise(x * 3 + row * 5, row * 3.0, 64, seed) * 0.6 +
        realNoise(x * 8 + row * 9, row * 7.0, 64, seed + 1) * 0.28 * rough +
        realNoise(x * 22, row * 11.0, 64, seed + 2) * 0.12 * rough;
    return 0.44 - row * 0.11 + (n - 0.5) * 0.3;
  }

  double top(double x, int row) {
    final base = ridge(x, row);
    switch (v.kind) {
      case 'wood':
        // (Fir trees: narrow points standing on the hill.)
        final n = 9 + row * 3.0;
        final t = x * n + row * 0.4, i = t.floor();
        final tall = 0.12 + realNoise(i + 0.5, row * 2.0, 64, seed + 3) * 0.14;
        return base + tall * (1 - ((t - i) * 2 - 1).abs());
      case 'town':
        final n = 8 + row * 3.0;
        final i = (x * n + row * 0.3).floor();
        return 0.3 -
            row * 0.05 +
            realNoise(i * 1.7 + 0.5, row * 2.0, 64, seed + 3) * 0.34;
      default:
        return base;
    }
  }

  final rows = v.kind == 'sea' ? 0 : 4;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final u = (x + 0.5) / w, t = (y + 0.5) / h;
      // (A white margin, as prints have.)
      final edge = math.min(
        math.min(u, 1 - u) * w / math.min(w, h),
        math.min(t, 1 - t) * h / math.min(w, h),
      );
      final up = 1 - t;
      var c = _mix(v.top, v.low, ((t - 0.05) / 0.6).clamp(0.0, 1.0));
      final cloud = realNoise(u * 3, t * 11, 64, seed + 5);
      c = _mix(c, v.low, (cloud - 0.55).clamp(0.0, 0.4) * 0.9);
      if (v.kind == 'stars' && realNoise(u * 60, t * 80, 97, seed + 6) > 0.93) {
        c = _mix(c, 0xFFE8E6DA, 0.8);
      }
      if (v.disc case (final dx, final dy, final r)) {
        final far = math.sqrt(
          math.pow(u - dx, 2) + math.pow((t - dy) * h / w, 2),
        );
        c = _mix(c, 0xFFF3E6CC, ((r - far) * w * 0.5 + 0.5).clamp(0.0, 1.0));
        c = _mix(c, 0xFFF3E6CC, (0.25 - (far - r)).clamp(0.0, 0.25) * 0.8);
      }
      if (v.kind == 'sea' && up < 0.46) {
        final deep = (0.46 - up) / 0.46;
        final swell = realNoise(u * (9 - deep * 5), deep * deep * 26, 64, seed);
        c = _mix(v.far, v.near, (deep * 0.75 + swell * 0.4).clamp(0.0, 1.0));
        if (swell > 0.74) c = _mix(c, 0xFFD6D8D0, (swell - 0.74) * 2.4);
      }
      for (var row = 0; row < rows; row++) {
        final over = top(u, row) - up;
        if (over <= 0) continue;
        var g = _mix(v.far, v.near, row / 3);
        // (Mist lies in the valleys.)
        g = _mix(g, v.low, (over * 1.5).clamp(0.0, 0.35) * (1 - row / 3));
        if (v.kind == 'town') {
          final n = 8 + row * 3.0, cell = u * n * 5;
          final lit = realNoise(
            cell.floorToDouble(),
            (t * 46).floorToDouble(),
            97,
            seed + row,
          );
          if (cell % 1 > 0.35 && (t * 46) % 1 > 0.4 && lit > 0.68) {
            g = _mix(g, 0xFFE6BE78, 0.75);
          }
        }
        c = _mix(c, g, (over * h * 0.7).clamp(0.0, 1.0));
      }
      if (edge < 0.05) c = 0xFFE0D9C8;
      // (Old paper: a little yellow, its folds just showing.)
      final fold = math.min((u - 0.5).abs() * w, (t - 0.5).abs() * h);
      c = _mix(c, 0xFFB9A684, 0.1);
      if (fold < 0.8) c = _mix(c, 0xFFEAE2D0, 0.05);
      out[y * w + x] = realTimes(
        c,
        0.97 + realNoise(u * 40, t * 40, 40, 9) * 0.06,
      );
    }
  }
  return out;
}

// ----------------------------------------------------- items and cars

/// An item's or a car's page [px] (square, premultiplied, as they keep
/// them) in the realistic look: every colour as [agedColour] has it,
/// faintly stained, how see-through each texel is kept.
Uint32List realisticPage(Uint32List px) => _pages[px] ??= () {
  final n = math.sqrt(px.length).round();
  final memo = <int, int>{};
  final out = Uint32List(px.length);
  for (var i = 0; i < px.length; i++) {
    final c = px[i], a = c >>> 24;
    if (a == 0) continue;
    final real = memo[c] ??= () {
      int un(int s) => math.min(255, ((c >> s & 255) * 255 / a).round());
      return agedColour(0xFF000000 | un(16) << 16 | un(8) << 8 | un(0));
    }();
    final x = i % n / n, y = (i ~/ n) / n;
    final stain =
        realNoise(x * 14, y * 14, 14, 41) * 0.6 +
        realNoise(x * 45, y * 45, 45, 42) * 0.4;
    final k = 0.9 + stain * 0.2;
    int pre(int s) =>
        math.min(a, ((real >> s & 255) * k * a / 255).round()) << s;
    out[i] = a << 24 | pre(16) | pre(8) | pre(0);
  }
  return out;
}();
final _pages = Expando<Uint32List>('a page in the realistic look');

final _softCos = math.cos(50 * math.pi / 180);

/// [m] with the light in its corners' colours smooth across faces that
/// meet flatter than a crease (its shape, corners and pictures as they
/// are): a can or a wing is round, not cut in flats.
Mesh softLight(Mesh m) => _soft[m] ??= () {
  final col = m.colors;
  if (col == null) return m;
  final n = m.normals, p = m.positions;
  final at = <(int, int, int), List<int>>{};
  for (var i = 0; i < m.vertexCount; i++) {
    int r(int k) => (p[i * 3 + k] * 5000).round();
    (at[(r(0), r(1), r(2))] ??= []).add(i);
  }
  final out = Uint32List.fromList(col);
  for (final same in at.values) {
    if (same.length < 2) continue;
    for (final i in same) {
      var r = 0, g = 0, b = 0, k = 0;
      for (final j in same) {
        if (n[i * 3] * n[j * 3] +
                n[i * 3 + 1] * n[j * 3 + 1] +
                n[i * 3 + 2] * n[j * 3 + 2] <
            _softCos) {
          continue;
        }
        r += col[j] >> 16 & 255;
        g += col[j] >> 8 & 255;
        b += col[j] & 255;
        k++;
      }
      if (k == 0) continue;
      out[i] = (col[i] & 0xFF000000) | (_rgb(r / k, g / k, b / k) & 0xFFFFFF);
    }
  }
  return Mesh(
    positions: p,
    normals: n,
    uvs: m.uvs,
    indices: m.indices,
    colors: out,
    sortOffsets: m.sortOffsets,
  );
}();
final _soft = Expando<Mesh>('a mesh with its light smoothed');

/// [m]'s corners darker towards the ground and underneath, lighter where
/// they face the sky: a car's body, its mesh [up] metres over the ground
/// and [high] metres tall in all.
Mesh groundShade(Mesh m, double up, double high) {
  final col = m.colors;
  if (col == null) return m;
  final out = Uint32List(col.length);
  for (var i = 0; i < col.length; i++) {
    final ny = m.normals[i * 3 + 1];
    final y = ((m.positions[i * 3 + 1] + up) / high).clamp(0.0, 1.0);
    out[i] = realTimes(
      col[i],
      (0.7 + 0.3 * math.min(1, y * 2.2)) * (0.96 + 0.1 * ny),
    );
  }
  return Mesh(
    positions: m.positions,
    normals: m.normals,
    uvs: m.uvs,
    indices: m.indices,
    colors: out,
    sortOffsets: m.sortOffsets,
  );
}
