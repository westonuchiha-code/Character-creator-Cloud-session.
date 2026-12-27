/// The guard frame and the paper load, built (work_load.dart). Their
/// pictures are painted here (paper's edges, newsprint, cardboard,
/// rope: our own, no words).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'back_fit.dart';
import 'work_load.dart';

/// The load's texture: its tiles below.
const loadTexture = 'car_paper_load';
const _page = 64.0;
const _paperSide = Tex(0, 0, 32, 16), _paperTop = Tex(0, 16, 32, 16);
const _magSide = Tex(0, 32, 32, 16), _magTop = Tex(0, 48, 32, 16);
const _carton = Tex(32, 0, 32, 32), _rope = Tex(32, 32, 32, 8);
const _cartonEdge = Tex(32, 40, 32, 8), _twine = Tex(32, 48, 32, 8);

int _rgb(int r, int g, int b) =>
    0xFF000000 | r.clamp(0, 255) << 16 | g.clamp(0, 255) << 8 | b.clamp(0, 255);

int _hash(int x, int y) {
  var h = (x * 73856093) ^ (y * 19349663);
  h = (h ^ (h >> 13)) * 1274126177;
  return (h >> 16) & 255;
}

Uint32List _paint() {
  final px = Uint32List(64 * 64);
  void fill(Tex t, int Function(int x, int y) c) {
    for (var y = 0; y < t.h; y++) {
      for (var x = 0; x < t.w; x++) {
        px[(t.y.toInt() + y) * 64 + t.x.toInt() + x] = c(x, y);
      }
    }
  }

  // Newspapers from the side: thin folded sheets, off-white to grey, a
  // darker line between copies.
  fill(_paperSide, (x, y) {
    final n = _hash(x ~/ 5, y) % 28;
    final v = 196 + n - (y.isOdd ? 22 : 0);
    return _rgb(v, v - 4, v - 14);
  });
  // ...and from above: the top copy's grey columns (no letters), a fold.
  fill(_paperTop, (x, y) {
    if (y == 8) return _rgb(168, 164, 152);
    final col = (x - 2) ~/ 7, inCol = (x - 2) % 7 < 5 && x > 1 && x < 30;
    final block = inCol && y > 1 && y < 15 && y != 7 && y != 9;
    if (block && (col + y ~/ 8).isEven && y % 8 < 3) {
      return _rgb(120, 122, 126);
    }
    final v = block ? 186 + _hash(x, y) % 10 : 214 + _hash(x, y) % 8;
    return _rgb(v, v - 3, v - 12);
  });
  // Magazines from the side: their spines' colours in thin bands.
  const spines = [
    0xFFD8483C, 0xFFF0E8D8, 0xFF3C78C8, 0xFFF0C030, 0xFFE8E0D0, //
    0xFF48A868, 0xFFE88098, 0xFFF4F0E8, 0xFF8048A8, 0xFFE87830,
  ];
  fill(_magSide, (x, y) {
    final c = spines[(y + _hash(0, y) % 3) % spines.length];
    final k = _hash(x ~/ 4, y) % 18 - 9;
    return _rgb((c >> 16 & 255) + k, (c >> 8 & 255) + k, (c & 255) + k);
  });
  // ...and a cover from above: blocks of colour, a pale band.
  fill(_magTop, (x, y) {
    if (y < 4) return _rgb(240, 236, 224);
    if (x < 14) return _rgb(216 - y * 2, 72 + y, 60);
    return (x + y) % 9 < 5 ? _rgb(60, 120, 200) : _rgb(240, 192, 48);
  });
  // Cardboard: its flutes' faint lines, a strip of tape, scuffs.
  fill(_carton, (x, y) {
    var v = 0;
    if (x % 4 == 0) v -= 6;
    v += _hash(x, y) % 9 - 4;
    if (y > 13 && y < 18) return _rgb(206 + v, 186 + v, 140 + v);
    return _rgb(178 + v, 136 + v, 86 + v);
  });
  fill(_cartonEdge, (x, y) {
    final v = y.isEven ? 0 : -26;
    return _rgb(170 + v, 128 + v, 80 + v);
  });
  // Rope: straw-coloured strands laid at a slant.
  fill(_rope, (x, y) {
    final s = (x + y * 2) % 6;
    final v = s < 3 ? 0 : -34;
    return _rgb(196 + v, 164 + v, 96 + v);
  });
  fill(_twine, (x, y) {
    final s = (x + y) % 4;
    final v = s < 2 ? 0 : -30;
    return _rgb(226 + v, 222 + v, 204 + v);
  });
  return px;
}

void _register() => roomTextures.putIfAbsent(
  loadTexture,
  () => RoomTexture.made(loadTexture, 64, 64, _paint),
);

/// A paper load in the room [r], standing on [floor]: bundles of
/// newspapers and magazines tied with twine in rows, two high at the
/// front, flattened cartons at the back, a box on top; in a bed, roped
/// down over the sides.
List<CarPiece> buildPaperLoad(BackRoom r, double floor) {
  _register();
  final f = Facets(page: _page);
  final ropes = Facets(page: _page);
  var seed = 977;
  double rnd() {
    seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
    return seed / 0x7FFFFFFF;
  }

  void bundle(
    double x,
    double y,
    double z,
    double l,
    double w,
    double h, {
    required bool mags,
    bool top = true,
  }) {
    final side = Whole(mags ? _magSide : _paperSide);
    f.box(
      Vector3(x, y, z),
      Vector3(x + l, y + h, z + w),
      side,
      covers: {'+y': Whole(mags ? _magTop : _paperTop)},
      skip: {'-y', if (!top) '+y'},
    );
    // Its twine: once round each way, a flat strand standing just off
    // the paper.
    const t = 0.004, tw = 0.012;
    const twine = Whole(_twine);
    final cx = x + l / 2, cz = z + w / 2;
    final up = Vector3(0, 1, 0);
    if (top) {
      ropes.face(
        [
          Vector3(cx - tw / 2, y + h + t, z - t),
          Vector3(cx + tw / 2, y + h + t, z - t),
          Vector3(cx + tw / 2, y + h + t, z + w + t),
          Vector3(cx - tw / 2, y + h + t, z + w + t),
        ],
        twine,
        toward: up,
      );
      // (The second over the first where they cross.)
      ropes.face(
        [
          Vector3(x - t, y + h + 1.6 * t, cz - tw / 2),
          Vector3(x + l + t, y + h + 1.6 * t, cz - tw / 2),
          Vector3(x + l + t, y + h + 1.6 * t, cz + tw / 2),
          Vector3(x - t, y + h + 1.6 * t, cz + tw / 2),
        ],
        twine,
        toward: up,
      );
    }
    for (final k in [-1.0, 1.0]) {
      final zs = k < 0 ? z - t : z + w + t;
      ropes.face(
        [
          Vector3(cx - tw / 2, y, zs),
          Vector3(cx + tw / 2, y, zs),
          Vector3(cx + tw / 2, y + h + t, zs),
          Vector3(cx - tw / 2, y + h + t, zs),
        ],
        twine,
        toward: Vector3(0, 0, k),
      );
      final xs = k < 0 ? x - t : x + l + t;
      ropes.face(
        [
          Vector3(xs, y, cz - tw / 2),
          Vector3(xs, y, cz + tw / 2),
          Vector3(xs, y + h + 1.6 * t, cz + tw / 2),
          Vector3(xs, y + h + 1.6 * t, cz - tw / 2),
        ],
        twine,
        toward: Vector3(k, 0, 0),
      );
    }
  }

  const bl = 0.3, bw = 0.23, gap = 0.014;
  final y0 = floor + 0.003;
  final length = math.min(r.length - 0.04, 1.5);
  final nx = ((length + gap) / (bl + gap)).floor().clamp(1, 5);
  final nz = ((2 * r.half - 0.04 + gap) / (bw + gap)).floor().clamp(1, 5);
  final x1 = r.front - 0.03;
  final z0 = -(nz * (bw + gap) - gap) / 2;
  var top = y0;
  // (The last row along the car: flattened cartons, when there are
  // three rows or more.)
  final flat = nx >= 3 ? 1 : 0;
  for (var i = 0; i < nx - flat; i++) {
    final x = x1 - (i + 1) * (bl + gap) + gap;
    // (How high the roof lets it stand here.)
    final room = r.bed ? 1.0 : r.headroom(x, x + bl) - 0.03;
    for (var k = 0; k < nz; k++) {
      final z = z0 + k * (bw + gap);
      final h = 0.17 + rnd() * 0.06;
      if (h > room) continue;
      final two = i < 2 && h + 0.24 < room && (i + k) % 4 != 3;
      final mags = (i * 3 + k) % 3 == 1;
      bundle(x, y0, z, bl, bw, h, mags: mags, top: !two);
      top = math.max(top, y0 + h);
      if (two) {
        final h2 = 0.13 + rnd() * 0.07;
        bundle(
          x + 0.012,
          y0 + h + 0.004,
          z + 0.01,
          bl - 0.03,
          bw - 0.02,
          h2,
          mags: !mags && k.isEven,
        );
        top = math.max(top, y0 + h + 0.004 + h2);
      }
    }
  }
  if (flat == 1) {
    // Flattened cartons: a stack of sheets, each a little askew.
    final x = x1 - nx * (bl + gap) + gap;
    final w = math.min(2 * r.half - 0.08, 0.9);
    var y = y0;
    for (var s = 0; s < 6; s++) {
      final dx = (rnd() - 0.5) * 0.03, dz = (rnd() - 0.5) * 0.05;
      f.box(
        Vector3(x + dx, y, -w / 2 + dz),
        Vector3(x + bl + dx - 0.01, y + 0.018, w / 2 + dz),
        const Whole(_cartonEdge),
        covers: {'+y': const Fitted(_carton, density: 40)},
        skip: const {'-y'},
      );
      y += 0.019;
    }
    // A box standing on them.
    if (r.bed || r.headroom(x, x + bl) > y - floor + 0.25) {
      f.box(
        Vector3(x + 0.02, y + 0.001, -0.16),
        Vector3(x + bl - 0.03, y + 0.2, 0.14),
        const Whole(_carton),
        skip: const {'-y'},
      );
    }
  }
  // Roped down over a bed's sides: two ropes across, over the load, to
  // the sides' rails.
  if (r.bed) {
    for (final x in [x1 - 0.5 * bl, x1 - (nx - flat - 0.5) * (bl + gap)]) {
      const rw = 0.02, rt = 0.008;
      final half = -z0 + 0.004;
      final yt = top + 0.004;
      ropes.box(
        Vector3(x - rw / 2, yt, -half),
        Vector3(x + rw / 2, yt + rt, half),
        const Fitted(_rope, density: 400),
        skip: const {'-y'},
      );
      for (final k in [1.0, -1.0]) {
        final p = Vector3(x, yt + rt, k * half);
        final q = Vector3(x, r.wall + 0.004, k * (r.half + 0.024));
        final out = Vector3(0, (q.z - p.z).abs(), k * (p.y - q.y).abs())
          ..normalize();
        ropes.face(
          [
            Vector3(p.x - rw / 2, p.y, p.z) + out * rt,
            Vector3(p.x + rw / 2, p.y, p.z) + out * rt,
            Vector3(q.x + rw / 2, q.y, q.z) + out * rt,
            Vector3(q.x - rw / 2, q.y, q.z) + out * rt,
          ],
          const Fitted(_rope, density: 400),
          toward: out,
        );
      }
    }
  }
  return [
    CarPiece('back.paper', f.build(), room: 'tex:$loadTexture', extra: true),
    CarPiece(
      'back.paper.ropes',
      ropes.build(),
      room: 'tex:$loadTexture',
      extra: true,
    ),
  ];
}

final _tube = Fitted(Atlas.trim);

/// The guard frame [g] in a body with [m] (its own space): `guard.cab`.
/// [roofY]: the cab roof's height (a truck's frame stands over it).
List<CarPiece> buildCabGuard(CabGuard g, CarMounts m) {
  if (g == CabGuard.none || fitCabGuard(m) != null) return const [];
  final f = Facets(page: pageTexels.toDouble());
  const t = 0.036;
  final bed = bedBack(m);
  final double x, y0, y1, half;
  if (bed != null) {
    // Behind the body's own low guard, up over the roof.
    x = (bed.guard?.$1 ?? bed.front) - 0.05;
    y0 = bed.wall - 0.02;
    final roof = m.find(MountKind.roof);
    var top = (bed.guard?.$2 ?? bed.wall + 0.6) + 0.3;
    if (roof is PanelMount) {
      top = roof.outline.map((p) => p.y).reduce(math.max) + 0.14;
    }
    y1 = top;
    half = bed.half - 0.03;
  } else {
    final r = cabinBack(m.cabin)!;
    x = r.front;
    y0 = m.cabin.floorAt(x) + 0.004;
    y1 = r.top(x) - 0.02;
    half = r.half - 0.05;
  }
  void bar(Vector3 a, Vector3 b, [double w = t]) => f.bar(a, b, w, _tube);
  for (final k in [1.0, -1.0]) {
    bar(Vector3(x, y0, k * half), Vector3(x, y1, k * half));
    // (A middle stile each side: a ladder's look; slim enough to stand
    // clear of the rails' faces.)
    bar(
      Vector3(x, y0 + (y1 - y0) * 0.45, k * half * 0.34),
      Vector3(x, y1 - t / 2, k * half * 0.34),
      t * 0.6,
    );
  }
  final n = bed != null ? 4 : 3;
  for (var i = 0; i < n; i++) {
    final y = y1 - t / 2 - (y1 - y0) * 0.55 * i / (n - 1);
    bar(
      Vector3(x, y, -half + t / 2),
      Vector3(x, y, half - t / 2),
      i == 0 ? t : t * 0.75,
    );
  }
  return [CarPiece('guard.cab', f.build(), extra: true)];
}
