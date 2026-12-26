/// The truck bed parts (bed_gear.dart), built: from the bed as the body's
/// mounts give it, or, on a car with no bed, from its boot or tail deck
/// or its roof's back half as really built (probed from above), so one
/// builder serves every body. Separate solids never meet: each stands a
/// shut line ([flushGap]) off what it rests on, and faces nobody can see
/// are left out.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../bodies/shell_lines.dart';
import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'bed_gear.dart';
import 'extras_build.dart' show ShellProbe;
import 'kit.dart' show lampLidsId;
import 'kit_build.dart' show KitSkin;

/// The texture of what is not the car's own paint (the .glb's image
/// `room:car_bed_gear`): tread plate, a cover's grained
/// black, powder-coated tube, latches, a vent, the box's dark inside.
/// Our own, no words.
const bedGearTexture = 'car_bed_gear';
const _page = 64.0;
const _tread = Tex(0, 0, 32, 32);
const _grain = Tex(32, 0, 32, 16), _powder = Tex(32, 16, 16, 8);
const _rubber = Tex(48, 16, 8, 8), _latch = Tex(56, 16, 8, 8);
const _vent = Tex(32, 24, 16, 8), _dark = Tex(48, 24, 16, 8);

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

  // Tread plate: bright aluminium, raised bars in a diamond pattern, each
  // cell's bar turned the other way, lit on one edge.
  fill(_tread, (x, y) {
    final cx = x ~/ 4, cy = y ~/ 4;
    final lx = x % 4, ly = y % 4;
    final turn = (cx + cy).isEven;
    final onBar = turn ? (lx - ly).abs() <= 0 : (lx + ly - 3).abs() <= 0;
    final n = _hash(x, y) % 10 - 5;
    if (onBar && lx != 0 && lx != 3) {
      return _rgb(236 + n, 238 + n, 240 + n);
    }
    final shade = ly == 3 ? -18 : 0;
    return _rgb(170 + n + shade, 174 + n + shade, 180 + n + shade);
  });
  // A hard cover's black: fine grain.
  fill(_grain, (x, y) {
    final n = _hash(x, y) % 12 - 6;
    return _rgb(34 + n, 35 + n, 38 + n);
  });
  // Powder-coated tube: satin black.
  fill(_powder, (x, y) {
    final n = _hash(x, y) % 6;
    return _rgb(28 + n, 29 + n, 31 + n);
  });
  fill(_rubber, (x, y) => _rgb(18 + _hash(x, y) % 6, 18, 20));
  // A latch: chrome, a dark slot across.
  fill(_latch, (x, y) {
    if (y == 3 || y == 4) return _rgb(40, 42, 46);
    final n = _hash(x, y) % 10;
    return _rgb(214 + n, 218 + n, 224 + n);
  });
  // A vent: dark slots in a black frame.
  fill(_vent, (x, y) {
    if (x == 0 || x == 15 || y == 0 || y == 7) return _rgb(22, 22, 24);
    return y.isEven ? _rgb(70, 72, 76) : _rgb(8, 8, 10);
  });
  // The box's inside: dark grey, a little texture.
  fill(_dark, (x, y) {
    final n = _hash(x, y) % 8;
    return _rgb(48 + n, 50 + n, 52 + n);
  });
  return px;
}

void _register() => roomTextures.putIfAbsent(
  bedGearTexture,
  () => RoomTexture.made(bedGearTexture, 64, 64, _paint),
);

final _up = Vector3(0, 1, 0);

/// Where the parts stand: along the car from [xr] (the back) to [xf];
/// out to [half] each side; on [surf] (the skin's top, or a bed's
/// rails). [mover]: the lid it rides on (null: the body).
class _Seat {
  _Seat({
    required this.place,
    required this.xr,
    required this.xf,
    required this.half,
    required this.surf,
    this.mover,
    this.railIn = 0,
    this.railOut = 0,
    this.floor = 0,
    this.roofTop = 0,
    this.tail = 0,
  });
  final BedPlace place;
  final double xr, xf, half;
  final double Function(double x, double z) surf;
  final String? mover;

  /// A bed's: its sides' inner and outer faces, its floor, the cab's
  /// roof, the tailgate's back face.
  final double railIn, railOut, floor, roofTop, tail;

  double get len => xf - xr;
  bool get bed => place == BedPlace.bed;

  /// The highest of what it stands on under the span.
  double over(double x0, double x1, double z0, double z1) {
    var best = -double.infinity;
    for (var i = 0; i <= 5; i++) {
      for (var j = 0; j <= 5; j++) {
        best = math.max(
          best,
          surf(x0 + (x1 - x0) * i / 5, z0 + (z1 - z0) * j / 5),
        );
      }
    }
    return best;
  }
}

/// The bed part [t] on a body with the mounts [m] and the shell [shell]
/// as built ([lids]: each lid's reach along the car, by its part's id;
/// [movers]: the parts that open). Its pieces and the parts of it that
/// open.
(List<CarPiece>, List<CarMover>) buildBedTop(
  BedTop t,
  CarMounts m,
  KitSkin skin, {
  required List<CarPiece> shell,
  Set<String> movers = const {},
  Map<String, (double, double)> lids = const {},
}) {
  if (t == BedTop.none) return (const [], const []);
  final seat = _seatOf(m, shell, movers, lids);
  if (seat == null) return (const [], const []);
  final b = _Bed(seat, skin);
  switch (t) {
    case BedTop.none:
      break;
    case BedTop.toolBoxes:
      b.toolBoxes();
    case BedTop.bedRack:
      b.rack();
    case BedTop.hardCover:
      b.cover();
    case BedTop.workBox:
      b.workBox();
  }
  return (b.finish(), b.movers);
}

/// [movers] with each lid that carries a bed part [load] opening only as
/// far as what is on it clears the cabin's back glass on the body with
/// the lines [L] (a work box on a short boot lid that opens from the
/// glass would swing into the cabin; a real lid stops on its load). A
/// lid that carries nothing, or whose load clears, opens as before.
List<CarMover> clearLoadedLids(
  List<CarMover> movers,
  List<CarPiece> load,
  ShellLines? L,
) {
  if (L == null || load.isEmpty) return movers;
  return [
    for (final mv in movers)
      switch ([
        for (final p in load)
          if (p.mover == mv.id) ...p.mesh.points(p.position),
      ]) {
        final pts when pts.isEmpty || mv.slide != null => mv,
        final pts => () {
          bool clear(double a) => pts.every((q) {
            final r = _turned(q, mv.pivot, mv.axis, a);
            if (r.y < L.rearFootY) return true;
            final y = math.min(r.y, L.roofEdgeY);
            return r.x <= L.backX(y) - _glassRoom;
          });
          if (clear(mv.angle)) return mv;
          // (The most it can open with its load clear of the glass.)
          var lo = 0.0, hi = 1.0;
          for (var i = 0; i < 30; i++) {
            final t = (lo + hi) / 2;
            if (clear(mv.angle * t)) {
              lo = t;
            } else {
              hi = t;
            }
          }
          return CarMover(
            mv.id,
            mv.pivot,
            mv.axis,
            mv.angle * lo,
            on: mv.on,
            sill: mv.sill,
            opensWith: mv.opensWith,
          );
        }(),
      },
  ];
}

/// How far a lid's load keeps off the back glass, open (metres).
const _glassRoom = 0.03;

/// [q] turned [a] radians about [axis] (unit) through [pivot].
Vector3 _turned(Vector3 q, Vector3 pivot, Vector3 axis, double a) {
  final v = q - pivot;
  final c = math.cos(a), s = math.sin(a);
  return pivot + v * c + axis.cross(v) * s + axis * (axis.dot(v) * (1 - c));
}

extension on Mesh {
  /// Its corners moved by [at].
  List<Vector3> points(Vector3 at) => [
    for (var i = 0; i + 2 < positions.length; i += 3)
      Vector3(positions[i], positions[i + 1], positions[i + 2]) + at,
  ];
}

/// The lid a part on [m]'s deck rides on (null: the body).
String? _deckMover(
  CarMounts m,
  PanelMount deck,
  Set<String> movers,
  Map<String, (double, double)> lids,
) {
  final d0 = deck.outline.map((p) => p.x).reduce(math.min);
  final d1 = deck.outline.map((p) => p.x).reduce(math.max);
  String? mover;
  for (final MapEntry(key: id, value: (l0, l1)) in lids.entries) {
    if (id == lampLidsId || id.startsWith('window')) continue;
    final shared = math.min(d1, l1) - math.max(d0, l0);
    if (shared >= (d1 - d0) * 0.5 - 1e-6) mover = id;
  }
  if (mover != null && movers.contains(mover)) return mover;
  return null;
}

_Seat? _seatOf(
  CarMounts m,
  List<CarPiece> shell,
  Set<String> movers,
  Map<String, (double, double)> lids,
) {
  final place = bedPlaceOf(m);
  final roof = m.find(MountKind.roof);
  var roofTop = 0.0;
  if (roof is PanelMount) {
    roofTop = roof.outline.map((p) => p.y).reduce(math.max) + roof.crownAt(0);
  }
  if (place == BedPlace.bed) {
    final b = m.find(MountKind.cargo)! as BoxMount;
    final rail = b.railHeight ?? b.max.y;
    var out = b.max.z + 0.03;
    for (final p in b.tieDowns) {
      out = math.max(out, p.z.abs());
    }
    final wall = out - b.max.z;
    return _Seat(
      place: place,
      xr: b.min.x,
      // (Clear of a guard frame's posts on the bed's front wall.)
      xf: b.max.x - 0.035,
      half: out,
      surf: (_, _) => rail,
      railIn: b.max.z,
      railOut: out,
      floor: b.min.y,
      roofTop: roofTop,
      tail: b.min.x - wall,
    );
  }
  final probe = ShellProbe(shell, 1, 1, glass: false);
  if (place == BedPlace.deck) {
    final deck = m.find(MountKind.deck)! as PanelMount;
    final xs = deck.outline.map((p) => p.x);
    final x0 = xs.reduce(math.min), x1 = xs.reduce(math.max);
    final half = deck.outline.map((p) => p.z.abs()).reduce(math.max) - 0.02;
    final y0 = deck.outline.map((p) => p.y).reduce(math.min);
    final y1 = deck.outline.map((p) => p.y).reduce(math.max);
    double plane(double x) => x1 - x0 < 1e-6
        ? y1
        : y0 + (y1 - y0) * ((x - x0) / (x1 - x0)).clamp(0.0, 1.0);
    return _Seat(
      place: place,
      xr: x0 + 0.012,
      xf: x1 - 0.012,
      half: half,
      surf: (x, z) {
        final y = probe.at(
          x.clamp(x0, x1).toDouble(),
          z.clamp(-half, half).toDouble(),
        );
        return y ?? plane(x);
      },
      mover: _deckMover(m, deck, movers, lids),
      roofTop: roofTop,
    );
  }
  if (roof is! PanelMount) return null;
  final edge = [
    for (final p in roof.outline)
      if (p.z > 0) p,
  ]..sort((p, q) => q.x.compareTo(p.x));
  if (edge.length < 2) return null;
  final rf = edge.first.x, rr = edge.last.x;
  double halfAt(double x) {
    if (x >= rf) return edge.first.z;
    if (x <= rr) return edge.last.z;
    for (var i = 0; i + 1 < edge.length; i++) {
      final a = edge[i], b = edge[i + 1];
      if (x <= a.x && x >= b.x) {
        final t = (a.x - b.x).abs() < 1e-9 ? 0.0 : (a.x - x) / (a.x - b.x);
        return a.z + (b.z - a.z) * t;
      }
    }
    return edge.last.z;
  }

  final xr = rr + 0.05;
  final xf = xr + ((rf - rr) * 0.5).clamp(0.5, 0.9);
  var half = double.infinity;
  for (var i = 0; i <= 8; i++) {
    half = math.min(half, halfAt(xr + (xf - xr) * i / 8));
  }
  half -= 0.04;
  final edgeY = edge.map((p) => p.y).reduce(math.min);
  return _Seat(
    place: place,
    xr: xr,
    xf: xf,
    half: half,
    surf: (x, z) {
      final y = probe.at(x, z.clamp(-half, half).toDouble());
      return y ?? edgeY + roof.crownAt(z);
    },
    roofTop: roofTop,
  );
}

class _Bed {
  _Bed(this.s, this.skin);
  final _Seat s;
  final KitSkin skin;
  final movers = <CarMover>[];
  final _room = <String, Facets>{}, _paint = <String, Facets>{};
  final _moverOf = <String, String>{};
  final _pivot = <String, Vector3>{};

  /// A piece in the bed parts' own texture.
  Facets room(String name, {String? mover}) {
    if (mover != null) _moverOf[name] = mover;
    return _room[name] ??= Facets(page: _page);
  }

  /// A piece in the body's paint.
  Facets paint(String name, {String? mover}) {
    if (mover != null) _moverOf[name] = mover;
    return _paint[name] ??= Facets(page: pageTexels.toDouble())
      ..byNormal = skin.byNormal;
  }

  List<CarPiece> finish() {
    final out = <CarPiece>[];
    Mesh built(String name, Facets f) {
      final mesh = f.build();
      final p = _pivot[_moverOf[name]];
      if (p == null) return mesh;
      final v = mesh.positions;
      for (var i = 0; i < v.length; i += 3) {
        v[i] -= p.x;
        v[i + 1] -= p.y;
        v[i + 2] -= p.z;
      }
      return mesh;
    }

    for (final e in _paint.entries) {
      if (e.value.isEmpty) continue;
      out.add(
        CarPiece(
          e.key,
          built(e.key, e.value),
          position: _pivot[_moverOf[e.key]]?.clone(),
          extra: true,
          paint: true,
          mover: _moverOf[e.key] ?? s.mover,
        ),
      );
    }
    if (_room.values.any((f) => !f.isEmpty)) _register();
    for (final e in _room.entries) {
      if (e.value.isEmpty) continue;
      out.add(
        CarPiece(
          e.key,
          built(e.key, e.value),
          position: _pivot[_moverOf[e.key]]?.clone(),
          room: 'tex:$bedGearTexture',
          extra: true,
          mover: _moverOf[e.key] ?? s.mover,
        ),
      );
    }
    return out;
  }

  /// A solid from [x0] to [x1] and [z0] to [z1]: flat on top at [top],
  /// its foot following what it stands on, a shut line over it. [skip]:
  /// its faces nobody sees ('top', 'bottom', '-x', '+x', '-z', '+z').
  void block(
    Facets f,
    double x0,
    double x1,
    double z0,
    double z1,
    double top,
    Cover? cover, {
    Cover? topCover,
    Set<String> skip = const {},
    double? foot,
  }) {
    final nx = math.max(1, ((x1 - x0) / 0.16).ceil());
    final nz = math.max(1, ((z1 - z0) / 0.16).ceil());
    double y(double x, double z) => foot ?? s.surf(x, z) + flushGap;
    double xa(int i) => x0 + (x1 - x0) * i / nx;
    double za(int j) => z0 + (z1 - z0) * j / nz;
    if (!skip.contains('top')) {
      f.quad(
        Vector3(x0, top, z0),
        Vector3(x1, top, z0),
        Vector3(x1, top, z1),
        Vector3(x0, top, z1),
        topCover ?? cover,
        toward: _up,
      );
    }
    for (final (z, k, id) in [(z0, -1.0, '-z'), (z1, 1.0, '+z')]) {
      if (skip.contains(id)) continue;
      for (var i = 0; i < nx; i++) {
        f.face(
          [
            Vector3(xa(i), y(xa(i), z), z),
            Vector3(xa(i + 1), y(xa(i + 1), z), z),
            Vector3(xa(i + 1), top, z),
            Vector3(xa(i), top, z),
          ],
          cover,
          toward: Vector3(0, 0, k),
        );
      }
    }
    for (final (x, k, id) in [(x0, -1.0, '-x'), (x1, 1.0, '+x')]) {
      if (skip.contains(id)) continue;
      for (var j = 0; j < nz; j++) {
        f.face(
          [
            Vector3(x, y(x, za(j)), za(j)),
            Vector3(x, y(x, za(j + 1)), za(j + 1)),
            Vector3(x, top, za(j + 1)),
            Vector3(x, top, za(j)),
          ],
          cover,
          toward: Vector3(k, 0, 0),
        );
      }
    }
    if (!skip.contains('bottom')) {
      for (var i = 0; i < nx; i++) {
        for (var j = 0; j < nz; j++) {
          f.face(
            [
              Vector3(xa(i), y(xa(i), za(j)), za(j)),
              Vector3(xa(i + 1), y(xa(i + 1), za(j)), za(j)),
              Vector3(xa(i + 1), y(xa(i + 1), za(j + 1)), za(j + 1)),
              Vector3(xa(i), y(xa(i), za(j + 1)), za(j + 1)),
            ],
            cover,
            toward: -_up,
          );
        }
      }
    }
  }

  // --- Side tool boxes ------------------------------------------------------

  /// Long low chests along both sides: on a bed's sides (a little out
  /// over them, most of the box over the bed), on a car with no bed
  /// along the edges of its boot or roof. A lid a little bigger than the
  /// box on each, two latches on its outer face.
  void toolBoxes() {
    final box = room('bedTop.boxes'), lid = room('bedTop.boxes.lid');
    final latch = room('bedTop.boxes.latches');
    final bed = s.bed;
    final width = bed ? 0.24 : math.min(0.24, math.max(0.14, s.half * 0.32));
    final height = bed ? 0.22 : (s.place == BedPlace.roof ? 0.15 : 0.13);
    const lidT = 0.016, lap = 0.008;
    final x0 = s.xr + (bed ? 0.03 : lap + 0.01);
    final x1 = s.xf - (bed ? 0.0 : lap + 0.01);
    for (final k in [1.0, -1.0]) {
      final zo = bed ? s.railOut + 0.006 : s.half - lap;
      final zi = zo - width;
      final (za, zb) = k > 0 ? (zi, zo) : (-zo, -zi);
      final top = s.over(x0, x1, za, zb) + flushGap + height;
      block(
        box,
        x0,
        x1,
        za,
        zb,
        top,
        const Fitted(_tread, density: 90),
        skip: {'top', if (!bed) 'bottom'},
        foot: bed ? s.surf(0, 0) + flushGap : null,
      );
      // The lid: over the box, a shut line off its top.
      lid.box(
        Vector3(x0 - lap, top + flushGap, za - lap),
        Vector3(x1 + lap, top + flushGap + lidT, zb + lap),
        const Fitted(_tread, density: 90),
      );
      // Two latches on the outer face, under the lid.
      final face = k > 0 ? zb : za;
      for (final t in [0.25, 0.75]) {
        final x = x0 + (x1 - x0) * t;
        final yl = top - 0.05;
        latch.box(
          Vector3(x - 0.03, yl, face + k * flushGap),
          Vector3(x + 0.03, yl + 0.035, face + k * (flushGap + 0.012)),
          const Fitted(_latch),
        );
      }
    }
  }

  // --- Bed rack -------------------------------------------------------------

  /// A frame of square tube: posts on the bed's sides (feet on a car's
  /// skin) up to a frame along both sides, bars across between them. On
  /// a bed as high as the cab's roof; on a car, low over its back.
  void rack() {
    final r = room('bedTop.rack');
    const t = 0.036, feet = 0.014;
    const cover = Fitted(_powder);
    final bed = s.bed;
    final z = bed ? (s.railIn + s.railOut) / 2 : s.half - 0.04;
    final x0 = s.xr + (bed ? 0.05 : 0.04), x1 = s.xf - 0.03;
    final n = (x1 - x0) > 1.1 ? 3 : 2;
    final xs = [for (var i = 0; i < n; i++) x0 + (x1 - x0) * i / (n - 1)];
    final base = s.over(x0, x1, -z, z);
    final rise = bed ? 0.0 : (s.place == BedPlace.roof ? 0.11 : 0.09);
    final top = bed
        ? math.max(s.roofTop + 0.03, base + 0.5)
        : base + flushGap + feet + rise;
    for (final x in xs) {
      for (final k in [1.0, -1.0]) {
        final zz = k * z;
        // A foot plate on what it stands on, the post on it.
        final fy = s.over(x - 0.04, x + 0.04, zz - 0.03, zz + 0.03);
        r.box(
          Vector3(x - 0.04, fy + flushGap, zz - 0.03),
          Vector3(x + 0.04, fy + flushGap + feet, zz + 0.03),
          cover,
        );
        r.bar(
          Vector3(x, fy + flushGap + feet + flushGap, zz),
          Vector3(x, top - t / 2 - flushGap, zz),
          t,
          cover,
          open: 'both',
        );
      }
    }
    // Along each side, at the top.
    for (final k in [1.0, -1.0]) {
      r.box(
        Vector3(x0 - t / 2 - 0.02, top - t / 2, k * z - t / 2),
        Vector3(x1 + t / 2 + 0.02, top + t / 2, k * z + t / 2),
        cover,
      );
    }
    // Bars across between them: one at each post and between.
    final across = <double>[
      for (var i = 0; i < xs.length; i++) ...[
        xs[i],
        if (i + 1 < xs.length) (xs[i] + xs[i + 1]) / 2,
      ],
    ];
    for (final x in across) {
      r.box(
        Vector3(x - t * 0.4, top - t * 0.4, -z + t / 2 + flushGap),
        Vector3(x + t * 0.4, top + t * 0.4, z - t / 2 - flushGap),
        cover,
        skip: const {'-z', '+z'},
      );
    }
  }

  // --- Hard bed cover -------------------------------------------------------

  /// A hard black cover: on a bed, flat over it on its sides from the
  /// tailgate's top to its front wall; on a car, a shell over its boot
  /// or roof's back, following it. A raised middle on it, a vent at the
  /// raised middle's front.
  void cover() {
    final c = room('bedTop.cover');
    const grain = Fitted(_grain, density: 50);
    const t = 0.03;
    final bed = s.bed;
    final x0 = bed ? s.tail + 0.004 : s.xr;
    final x1 = s.xf;
    final z = bed ? s.railOut + 0.006 : s.half;
    // The cover's top at (x, z).
    late final double Function(double x, double z) coverTop;
    if (bed) {
      final top = s.surf(0, 0) + flushGap + t;
      coverTop = (_, _) => top;
      block(c, x0, x1, -z, z, top, grain, foot: s.surf(0, 0) + flushGap);
    } else {
      // (Following the skin: its top a cover's thickness over it.)
      final nx = math.max(2, ((x1 - x0) / 0.14).ceil());
      final nz = math.max(2, (2 * z / 0.14).ceil());
      double xa(int i) => x0 + (x1 - x0) * i / nx;
      double za(int j) => -z + 2 * z * j / nz;
      double hi(double x, double zz) =>
          s.over(x - 0.03, x + 0.03, zz - 0.03, zz + 0.03) + flushGap + t;
      coverTop = hi;
      double lo(double x, double zz) => s.surf(x, zz) + flushGap;
      Vector3 tp(int i, int j) => Vector3(xa(i), hi(xa(i), za(j)), za(j));
      Vector3 bt(int i, int j) => Vector3(xa(i), lo(xa(i), za(j)), za(j));
      for (var i = 0; i < nx; i++) {
        for (var j = 0; j < nz; j++) {
          c.bent(
            tp(i, j),
            tp(i + 1, j),
            tp(i + 1, j + 1),
            tp(i, j + 1),
            grain,
            toward: _up,
          );
        }
      }
      for (var i = 0; i < nx; i++) {
        for (final (j, k) in [(0, -1.0), (nz, 1.0)]) {
          c.face(
            [bt(i, j), bt(i + 1, j), tp(i + 1, j), tp(i, j)],
            grain,
            toward: Vector3(0, 0, k),
          );
        }
      }
      for (var j = 0; j < nz; j++) {
        for (final (i, k) in [(0, -1.0), (nx, 1.0)]) {
          c.face(
            [bt(i, j), bt(i, j + 1), tp(i, j + 1), tp(i, j)],
            grain,
            toward: Vector3(k, 0, 0),
          );
        }
      }
    }
    // The raised middle: a long low block, its front sloping down, a
    // vent in the slope; its foot on the cover.
    final hump = room('bedTop.cover.hump');
    final hz = z * 0.42, hh = bed ? 0.04 : 0.03;
    final h0 = x0 + (x1 - x0) * 0.12, h1 = x1 - (x1 - x0) * 0.14;
    final slope = math.min(0.12, (h1 - h0) * 0.2);
    var y1 = -double.infinity;
    for (var i = 0; i <= 6; i++) {
      for (var j = 0; j <= 4; j++) {
        y1 = math.max(
          y1,
          coverTop(h0 + (h1 - h0) * i / 6, -hz + 2 * hz * j / 4),
        );
      }
    }
    y1 += flushGap + hh;
    Vector3 foot(double x, double zz) =>
        Vector3(x, coverTop(x, zz) + flushGap, zz);
    final front = [
      foot(h1, -hz),
      foot(h1, hz),
      Vector3(h1 - slope, y1, hz * 0.9),
      Vector3(h1 - slope, y1, -hz * 0.9),
    ];
    final back = [
      foot(h0, -hz),
      foot(h0, hz),
      Vector3(h0 + slope * 0.5, y1, hz * 0.9),
      Vector3(h0 + slope * 0.5, y1, -hz * 0.9),
    ];
    hump.face(front, const Fitted(_vent), toward: Vector3(1, 1, 0));
    hump.face(back, grain, toward: Vector3(-1, 1, 0));
    hump.face([back[3], back[2], front[2], front[3]], grain, toward: _up);
    // (Each side down to the cover, following it along the car.)
    for (final (b, k) in [(3, -1.0), (2, 1.0)]) {
      final zz = k * hz;
      final run = [
        for (var i = 0; i <= 4; i++) foot(h0 + (h1 - h0) * i / 4, zz),
      ];
      hump.face([...run, front[b], back[b]], grain, toward: Vector3(0, 0.3, k));
    }
  }

  // --- Gull-wing work box ---------------------------------------------------

  /// A tall box in the body's colour: a roof, a front and a back wall,
  /// a sill along each side and, over each sill, the side itself as a
  /// part that lifts out about its top edge. Dark inside. On a bed it
  /// stands on the sides over the whole bed (its floor is the bed's); on
  /// a car, a smaller one on the boot or the roof's back, on a skirt
  /// that follows the skin.
  void workBox() {
    final bed = s.bed;
    final box = paint('bedTop.box');
    // (Plain paint: not the body's page, whose windows and lamps would
    // land on its walls.)
    final plain = skin.plain;
    final inside = room('bedTop.box.inside');
    const dark = Fitted(_dark);
    const w = 0.025, sill = 0.055;
    final x0 = bed ? s.tail : s.xr, x1 = s.xf;
    final half = bed ? s.railOut + 0.012 : s.half;
    // Its foot: a bed's sides, or level over the skin on a skirt.
    final base = bed
        ? s.surf(0, 0) + flushGap
        : s.over(x0, x1, -half, half) + flushGap + 0.02;
    if (!bed) {
      block(
        box,
        x0,
        x1,
        -half,
        half,
        base,
        plain,
        skip: const {'top', 'bottom'},
      );
      // Its floor inside.
      inside.face(
        [
          Vector3(x0 + w, base + flushGap, -half + w),
          Vector3(x1 - w, base + flushGap, -half + w),
          Vector3(x1 - w, base + flushGap, half - w),
          Vector3(x0 + w, base + flushGap, half - w),
        ],
        dark,
        toward: _up,
      );
    }
    final top = bed
        ? math.max(s.roofTop + 0.06, base + 0.6)
        : base + (s.place == BedPlace.roof ? 0.34 : 0.3);
    // The roof.
    box.box(
      Vector3(x0, top - w, -half),
      Vector3(x1, top, half),
      plain,
      skip: const {'-y'},
    );
    inside.face(
      [
        Vector3(x0 + w, top - w - flushGap, -half + w),
        Vector3(x1 - w, top - w - flushGap, -half + w),
        Vector3(x1 - w, top - w - flushGap, half - w),
        Vector3(x0 + w, top - w - flushGap, half - w),
      ],
      dark,
      toward: -_up,
    );
    final under = top - w - flushGap;
    // The front and back walls, their insides dark.
    for (final (xa, xb, k) in [(x1 - w, x1, 1.0), (x0, x0 + w, -1.0)]) {
      box.box(
        Vector3(xa, base, -half),
        Vector3(xb, under, half),
        plain,
        skip: {'+y', if (k > 0) '-x' else '+x'},
      );
      final xi = k > 0 ? xa - flushGap : xb + flushGap;
      inside.face(
        [
          Vector3(xi, base, -half + w),
          Vector3(xi, base, half - w),
          Vector3(xi, under, half - w),
          Vector3(xi, under, -half + w),
        ],
        dark,
        toward: Vector3(-k, 0, 0),
      );
    }
    // The sills and the sides that lift.
    final sx0 = x0 + w + flushGap, sx1 = x1 - w - flushGap;
    for (final (k, id) in [(1.0, workBoxRight), (-1.0, workBoxLeft)]) {
      final zo = k * half, zi = k * (half - w);
      box.box(
        Vector3(sx0, base, math.min(zo, zi)),
        Vector3(sx1, base + sill, math.max(zo, zi)),
        plain,
        skip: const {'-x', '+x'},
      );
      final pivot = Vector3((sx0 + sx1) / 2, under, k * (half - 0.004));
      _pivot[id] = pivot;
      movers.add(
        CarMover(
          id,
          pivot.clone(),
          Vector3(-k, 0, 0),
          workBoxOpen,
          on: s.mover,
        ),
      );
      final wing = paint(id, mover: id);
      final wingIn = room('$id.inside', mover: id);
      final y0 = base + sill + flushGap, y1 = under - flushGap;
      final zw0 = k * (half - 0.004), zw1 = k * (half - 0.004 - 0.02);
      wing.box(
        Vector3(sx0 + 0.004, y0, math.min(zw0, zw1)),
        Vector3(sx1 - 0.004, y1, math.max(zw0, zw1)),
        plain,
        skip: {if (k > 0) '-z' else '+z'},
      );
      wingIn.face(
        [
          Vector3(sx0 + 0.006, y0 + 0.002, zw1 - k * flushGap),
          Vector3(sx1 - 0.006, y0 + 0.002, zw1 - k * flushGap),
          Vector3(sx1 - 0.006, y1 - 0.002, zw1 - k * flushGap),
          Vector3(sx0 + 0.006, y1 - 0.002, zw1 - k * flushGap),
        ],
        dark,
        toward: Vector3(0, 0, -k),
      );
      // Two latches at the side's foot.
      final latch = room('$id.latches', mover: id);
      for (final t in [0.2, 0.8]) {
        final x = sx0 + (sx1 - sx0) * t;
        latch.box(
          Vector3(x - 0.025, y0 + 0.02, zw0 + k * flushGap),
          Vector3(x + 0.025, y0 + 0.05, zw0 + k * (flushGap + 0.01)),
          const Fitted(_latch),
        );
      }
    }
    // (A rubber seal along the roof's edge over the sides.)
    final seal = room('bedTop.box.seal');
    for (final k in [1.0, -1.0]) {
      final z = k * half;
      seal.box(
        Vector3(x0 + 0.01, top + flushGap, z - k * 0.012),
        Vector3(x1 - 0.01, top + flushGap + 0.008, z),
        const Fitted(_rubber),
      );
    }
  }
}
