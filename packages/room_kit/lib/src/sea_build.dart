part of 'build.dart';

// The sea past an area's edge (water.dart's WaterKind.sea): from the
// area's own water on to the horizon.
//
//   area_sea        the water going on from the edge, in the sea's own
//                   material and shade, so the edge does not show
//   area_sea_shore  where the land at the edge stands over the sea: it
//                   slopes down into it in the shore's ground
//   area_sea_foam   surf along that shore (RoomWater.foam)
//   area_sea_far    the far sea out to the horizon, the land of the other
//                   sides running down to it, and what stands far off
//                   (SeaShape): unlit, its haze in its colours
//
// The far sea and the far land meet in a coast that sets off from where
// the area's shoreline reaches its edge. The rows of a backdrop
// (area_backdrop_build.dart) stand on the land's side of it.

/// How far past the area's edge the sea is drawn in its own ripples, and
/// how far past it the far sea goes (metres).
(double, double) areaSeaReach(RoomDesign d) {
  final span = math.max(d.widthM, d.depthM);
  final near = (span * 0.5).clamp(140.0, 700.0);
  return (near, near + math.max(900.0, span * 1.2));
}

/// How far from its middle [d]'s sea is drawn (metres; 0: no sea): a view
/// that draws this far shows its horizon.
double areaSeaRadius(RoomDesign d) {
  if (seaOf(d) == null) return 0;
  return math.sqrt(d.widthM * d.widthM + d.depthM * d.depthM) / 2 +
      areaSeaReach(d).$2;
}

/// A place on the area's edge and the way out of the area from it.
class _RimPoint {
  _RimPoint(this.x, this.z, this.dx, this.dz, this.at);
  final double x, z, dx, dz;

  /// Where it is round the edge: metres along the sides from the back
  /// left corner, a metre more for every corner turned.
  final double at;
}

/// A stretch round the area where its outside is sea: from [from] to
/// [to] round its edge ([_RimPoint.at]); [whole]: all the way round.
class _SeaRun {
  _SeaRun(this.from, this.to, {this.whole = false});
  final double from, to;
  final bool whole;
}

/// Which way the sea lies round [d], worked out from its sides and from
/// where its water reaches the edge.
class _SeaRim {
  _SeaRim(this.d, this.shape)
    : hw = d.widthM / 2,
      hd = d.depthM / 2,
      fine = fineLandOf(d);
  final RoomDesign d;
  final WaterShape shape;
  final double hw, hd;
  final FineLand fine;
  double get level => shape.levels.first;

  static final _rims = Expando<_SeaRim>();
  static _SeaRim? of(RoomDesign d) {
    final s = seaOf(d);
    return s == null ? null : _rims[s] ??= _SeaRim(d, s);
  }

  // (The sides in order round the area, each its way out.)
  static const _sides = [
    RoomWall.back,
    RoomWall.right,
    RoomWall.front,
    RoomWall.left,
  ];
  static const _out = [(0.0, -1.0), (1.0, 0.0), (0.0, 1.0), (-1.0, 0.0)];
  double _long(int k) => k.isEven ? hw * 2 : hd * 2;

  /// Where side [k] starts (its corner turned already), and how far it is
  /// all the way round.
  double _start(int k) {
    var s = 0.0;
    for (var i = 0; i < k % 4; i++) {
      s += _long(i) + 1;
    }
    return s + (k ~/ 4) * round;
  }

  double get round => (hw + hd) * 4 + 4;

  /// The place at [at] round the edge.
  _RimPoint point(double at) {
    var s = at % round;
    for (var k = 0; k < 4; k++) {
      final l = _long(k);
      final t = math.min(s, l);
      final (x, z) = switch (k) {
        0 => (-hw + t, -hd),
        1 => (hw, -hd + t),
        2 => (hw - t, hd),
        _ => (-hw, hd - t),
      };
      final (ax, az) = _out[k];
      if (s <= l) return _RimPoint(x, z, ax, az, at);
      s -= l;
      if (s < 1) {
        // (Turning the corner.)
        final (bx, bz) = _out[(k + 1) % 4];
        final a = s * math.pi / 2, c = math.cos(a), n = math.sin(a);
        return _RimPoint(x, z, ax * c + bx * n, az * c + bz * n, at);
      }
      s -= 1;
    }
    return point(0);
  }

  /// The land drawn at ([x], [z]) on the edge.
  double land(double x, double z) => fine.heightAt(x, z);

  /// Whether water (the sea's, a lake's or a river's) reaches the edge
  /// there.
  bool wet(_RimPoint p) =>
      land(p.x, p.z) < level - 0.01 &&
      waterSurfaceAt(d, p.x - p.dx * 0.02, p.z - p.dz * 0.02) != null;

  late final List<_SeaRun> runs = () {
    final sea = [for (final s in _sides) shape.water.sides.containsKey(s)];
    // (How far past a corner the coast of a dry one sets off, of the
    // quarter turn: nearly along the side it closes.)
    const turn = 0.8;
    for (;;) {
      if (sea.every((s) => s)) return [_SeaRun(0, round, whole: true)];
      final out = <_SeaRun>[];
      var joined = false;
      for (var k = 0; k < 4 && !joined; k++) {
        if (!sea[k] || sea[(k + 3) % 4]) continue;
        var n = 1;
        while (sea[(k + n) % 4]) {
          n++;
        }
        // (On past its corners while water still reaches the edge, up to
        // the next side that is sea: the coast sets off from where the
        // shoreline does.)
        double on(double from, int side, int way) {
          var free = 0.0;
          for (var i = side; !sea[(i + 8) % 4]; i += way) {
            free += _long((i + 8) % 4) + 1;
          }
          bool wetAt(double o) => wet(point(from + way * (1 + o) + round));
          var o = 0.0;
          while (o < free && wetAt(o)) {
            o += 0.5;
          }
          if (o == 0) return turn;
          if (o >= free) {
            // (Wet all the way to it: one sea.)
            for (var i = side; !sea[(i + 8) % 4]; i += way) {
              sea[(i + 8) % 4] = true;
            }
            joined = true;
            return 0;
          }
          // (Just where the shoreline crosses the edge.)
          var a = o - 0.5, b = o;
          for (var i = 0; i < 6; i++) {
            final m = (a + b) / 2;
            if (wetAt(m)) {
              a = m;
            } else {
              b = m;
            }
          }
          return 1 + b;
        }

        final a = _start(k), b = _start(k + n - 1) + _long((k + n - 1) % 4);
        final back = on(a, k - 1, -1);
        if (joined) break;
        final ahead = on(b, k + n, 1);
        out.add(_SeaRun(a - back + round, b + ahead + round));
      }
      if (!joined) return out;
    }
  }();

  /// How far (metres) ([x], [z]), outside the area, is inland of the
  /// nearest coast (below 0: out at sea).
  double inland(double x, double z) {
    if (runs.any((r) => r.whole)) return -1e9;
    // (Where round the edge it lies out from.)
    double at;
    final ix = x.clamp(-hw, hw), iz = z.clamp(-hd, hd);
    if (x > hw && z < -hd) {
      at = _start(1) - 1 + math.atan2(x - hw, -hd - z) / (math.pi / 2);
    } else if (x > hw && z > hd) {
      at = _start(2) - 1 + math.atan2(z - hd, x - hw) / (math.pi / 2);
    } else if (x < -hw && z > hd) {
      at = _start(3) - 1 + math.atan2(-hw - x, z - hd) / (math.pi / 2);
    } else if (x < -hw && z < -hd) {
      at = round - 1 + math.atan2(-hd - z, -hw - x) / (math.pi / 2);
    } else if (z <= -hd) {
      at = ix + hw;
    } else if (x >= hw) {
      at = _start(1) + iz + hd;
    } else if (z >= hd) {
      at = _start(2) + hw - ix;
    } else {
      at = _start(3) + hd - iz;
    }
    var near = double.infinity;
    var sea = false;
    for (final r in runs) {
      final on = (at - r.from) % round;
      if (on <= r.to - r.from) sea = true;
      for (final e in [r.from, r.to]) {
        final p = point(e);
        final vx = x - p.x, vz = z - p.z;
        final ahead = math.max(0.0, vx * p.dx + vz * p.dz);
        final ox = vx - p.dx * ahead, oz = vz - p.dz * ahead;
        near = math.min(near, math.sqrt(ox * ox + oz * oz));
      }
    }
    return sea ? -near : near;
  }

  /// ([x], [z]) past the edge as the coasts wander: each coast, and less
  /// and less what lies beside it (so nothing ever folds over), moved to
  /// its side by how far out it is, the same each time.
  (double, double) wander(double x, double z) {
    if (runs.first.whole) return (x, z);
    const beside = 160.0;
    var ox = 0.0, oz = 0.0;
    for (final r in runs) {
      for (final e in [r.from, r.to]) {
        final p = point(e);
        final vx = x - p.x, vz = z - p.z;
        final t = vx * p.dx + vz * p.dz;
        final off = (vx * p.dz - vz * p.dx).abs();
        if (t <= 0 || off >= beside) continue;
        // (Straight on from the area's own shoreline first.)
        final a = (e % round) * 0.37;
        final side =
            math.min(t * t / (t + 60) * 0.12, 40) *
            (0.6 * math.sin(t / 47 + a) + 0.4 * math.sin(t / 17 + a * 2.1)) *
            (1 - off / beside);
        ox -= p.dz * side;
        oz += p.dx * side;
      }
    }
    return (x + ox, z + oz);
  }

  /// The land over the sea far off on the sides without it (metres).
  static const farLand = 0.5;
}

/// What the light makes of a lit colour facing up in [d] (as the engine
/// lights it: the ambient and the sun's share), its shade [k].
int _litUp(RoomDesign d, int c, [double shade = 1]) {
  final (ambient, sun) = outdoorLight(d);
  final k = -roomSunDirection.normalized().y;
  int ch(int s) =>
      ((c >> s & 255) *
              math.min(
                1.0,
                shade * ((ambient >> s & 255) + (sun >> s & 255) * k) / 255,
              ))
          .round()
          .clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

int _average(Uint32List px) {
  var r = 0, g = 0, b = 0;
  for (final c in px) {
    r += c >> 16 & 255;
    g += c >> 8 & 255;
    b += c & 255;
  }
  final n = px.length;
  return 0xFF000000 | (r ~/ n) << 16 | (g ~/ n) << 8 | b ~/ n;
}

/// The colours of the far land round [d] from its edge out: as a
/// backdrop's skirt has them.
(int, int) _farLandColours(RoomDesign d, AreaBackdrop kind) {
  final sky = d.skyFade?.horizon ?? d.sky;
  int luma(int c) =>
      ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) ~/ 10;
  final dark = (luma(sky) / luma(RoomDesign.defaultSky)).clamp(0.3, 1.0);
  int shade(int c, double k) => _bdMix(0xFF000000, c, k * dark);
  final own = roomFinish(d.floor, FinishUse.floor).colour | 0xFF000000;
  final base = kind == AreaBackdrop.mesas ? _bdMix(own, 0xFFF0A468, 0.55) : own;
  final land = d.snow > 0.25 ? _bdMix(base, 0xFFE6ECF4, 0.78) : base;
  return (
    shade(_bdMix(land, sky, 0.12), 0.8),
    _bdMix(shade(land, 0.75), sky, 0.6),
  );
}

/// [d]'s sea past its edge (see the top of this file).
List<RoomPart> _seaParts(
  RoomDesign d,
  Map<String, (RoomFinish, Uint32List)> textures,
) {
  final rim = _SeaRim.of(d);
  if (rim == null) return const [];
  final w = rim.shape.water, level = rim.level;
  final f = w.frozen ? iceFinish(w.colour) : waterFinish(w.colour);
  final name = w.frozen ? 'water:${f.id}' : 'water:${f.id.substring(6)}';
  final pixels = f.pixels();
  textures[name] = (f, pixels);
  final (nearTo, farTo) = areaSeaReach(d);
  final span = math.max(d.widthM, d.depthM);

  // (How far out each row across the water stands.)
  final near = [
    for (final k in const [0.0, 0.03, 0.09, 0.22, 0.48, 1.0]) k * nearTo,
  ];
  final far = [
    for (final k in const [0.0, 0.05, 0.14, 0.32, 0.6, 1.0])
      nearTo + k * (farTo - nearTo),
  ];

  // ---- The places round the edge the water goes out from.
  // (How dark the water is by how deep it is, as in the area.)
  double shade(_RimPoint p) =>
      1.0 - (level - rim.land(p.x, p.z)).clamp(0.0, 3.0) * 0.12;
  const deepest = 0.64;
  List<_RimPoint> places(double from, double to) {
    final all = <double>[from];
    // (Every terrain square or so along the sides, and round each
    // corner in five.)
    var k = 0;
    while (rim._start(k) <= to) {
      final a = rim._start(k), l = rim._long(k % 4);
      final n = math.max(1, l.ceil());
      for (var i = 0; i <= n; i++) {
        all.add(a + l * i / n);
      }
      for (var i = 1; i < 5; i++) {
        all.add(a + l + i / 5);
      }
      k++;
    }
    all.add(to);
    all.sort();
    final pts = [
      for (final (i, s) in all.indexed)
        if (s >= from && s <= to && (i == 0 || s - all[i - 1] > 1e-6))
          rim.point(s),
    ];
    // (Only those the edge's land or its water's shade bend at, and none
    // farther apart than a few dozen round the area would be.)
    final cap = math.max(12.0, span / 16);
    final keep = <_RimPoint>[pts.first];
    double top(_RimPoint p) => math.max(level, rim.land(p.x, p.z));
    var i = 0;
    while (i < pts.length - 1) {
      var j = i + 1;
      while (j + 1 < pts.length) {
        final a = pts[i], b = pts[j + 1];
        if (b.at - a.at > cap ||
            rim.wet(a) != rim.wet(b) ||
            (pts[j].dx - b.dx).abs() + (pts[j].dz - b.dz).abs() > 1e-9 ||
            (a.dx - b.dx).abs() + (a.dz - b.dz).abs() > 1e-9) {
          break;
        }
        var bends = false;
        for (var m = i + 1; m <= j && !bends; m++) {
          final p = pts[m], t = (p.at - a.at) / (b.at - a.at);
          bends =
              rim.wet(p) != rim.wet(a) ||
              (top(p) - top(a) - (top(b) - top(a)) * t).abs() > 0.15 ||
              (shade(p) - shade(a) - (shade(b) - shade(a)) * t).abs() > 0.04;
        }
        if (bends) break;
        j++;
      }
      keep.add(pts[j]);
      i = j;
    }
    return keep;
  }

  // (How far out a dry edge's land slopes down to the water.)
  double slope(_RimPoint p) {
    if (rim.wet(p)) return 0;
    final h = math.max(0.0, rim.land(p.x, p.z) - level);
    return math.min(h, 3) * 2.2 + math.max(0, h - 3) * 0.7 + 0.4;
  }

  // (The place [t] metres out from [p], as the coasts wander.)
  (double, double) out(_RimPoint p, double t) =>
      rim.wander(p.x + p.dx * t, p.z + p.dz * t);

  // (At a corner of the area, or a coast's own place.)
  bool corner(_RimPoint p) =>
      (p.x.abs() - rim.hw).abs() < 1e-6 && (p.z.abs() - rim.hd).abs() < 1e-6;

  final m = _TerrainMesh();
  void strip(
    _TerrainMesh to,
    List<List<(double, double, double, int)>> cols, {
    double metres = 0,
  }) {
    // (Columns one after another round the area, the same rows in each;
    // facing up.)
    final rows = cols.first.length;
    final first = to._n;
    for (final c in cols) {
      for (final (x, y, z, colour) in c) {
        to._vert(
          x,
          y,
          z,
          0,
          1,
          0,
          metres > 0 ? x / metres : 0,
          metres > 0 ? z / metres : 0,
          colour,
        );
      }
    }
    for (var i = 0; i + 1 < cols.length; i++) {
      for (var j = 0; j + 1 < rows; j++) {
        final a = first + i * rows + j, b = a + rows;
        to
          .._tri(a, b, a + 1)
          .._tri(b, b + 1, a + 1);
      }
    }
  }

  int grey(double k) {
    final v = (255 * k).round();
    return 0xFF000000 | v << 16 | v << 8 | v;
  }

  // ---- The water going on from the edge, and the shore of a dry one.
  final shoreId = w.shore.isEmpty ? d.floor : w.shore;
  final shoreMat = groundMaterial(d, shoreId);
  final shoreFinish = _groundOr(d, shoreId);
  final shore = _TerrainMesh();
  final surf = <List<(double, double, double, double)>>[];
  final runs = [for (final r in rim.runs) (r, places(r.from, r.to))];
  for (final (r, pts) in runs) {
    strip(m, [
      for (final p in pts)
        () {
          final s = slope(p), k0 = rim.wet(p) ? shade(p) : 0.96;
          return [
            for (final (i, t) in near.indexed)
              () {
                // (A little in under the area's own water, or under the
                // shore's foot: no hairline between.)
                final at = i == 0
                    ? (s > 0
                          ? s - 0.15
                          : p.dx * p.dz == 0 && !corner(p)
                          ? -0.25
                          : 0.0)
                    : math.max(t, s + i * 0.5);
                final (x, z) = out(p, at);
                final k = (math.max(0.0, at - s) / 22).clamp(0.0, 1.0);
                return (
                  x,
                  level - (i == 0 ? 0.012 : 0.0),
                  z,
                  grey(k0 + (deepest - k0) * k),
                );
              }(),
          ];
        }(),
    ], metres: f.metres);
    // (The same water again just under the join with the area's own, so
    // the PS1 look's snapped corners open no speck of sky along it.)
    const tuck = 2.5;
    bool open(_RimPoint p) =>
        rim.wet(p) &&
        rim.land(p.x - p.dx * tuck, p.z - p.dz * tuck) < level - 0.15;
    for (var i = 0; i + 1 < pts.length; i++) {
      final p = pts[i], q = pts[i + 1];
      if ((p.dx - q.dx).abs() + (p.dz - q.dz).abs() > 1e-9) continue;
      if (!open(p) || !open(q)) continue;
      strip(m, [
        for (final a in [p, q])
          [
            for (final t in const [-tuck, tuck])
              (a.x + a.dx * t, level - 0.03, a.z + a.dz * t, grey(shade(a))),
          ],
      ], metres: f.metres);
    }
    var line = <(double, double, double, double)>[];
    for (var i = 0; i < pts.length; i++) {
      final p = pts[i], s = slope(p);
      if (i + 1 < pts.length) {
        final q = pts[i + 1], e = slope(q);
        if (s > 0 || e > 0) {
          final n = shore._n;
          for (final (a, l) in [(p, s), (q, e)]) {
            final h = math.max(level, rim.land(a.x, a.z));
            final up = Vector3(
              a.dx * (h - level),
              math.max(l, 0.01),
              a.dz * (h - level),
            )..normalize();
            for (final (t, y) in [
              (0.0, h),
              (l * 0.45, level + (h - level) * 0.42),
              (l, level - 0.03),
            ]) {
              final (x, z) = out(a, t);
              shore._vert(
                x,
                y,
                z,
                up.x,
                up.y,
                up.z,
                x / shoreFinish.metres,
                z / shoreFinish.metres,
                0xFFFFFFFF,
              );
            }
          }
          for (var j = 0; j < 2; j++) {
            shore
              .._tri(n + j, n + 3 + j, n + 1 + j)
              .._tri(n + 3 + j, n + 4 + j, n + 1 + j);
          }
        }
      }
      if (s > 0) {
        final (x, z) = out(p, s - 0.1);
        line.add((x, z, p.dx, p.dz));
      } else if (line.isNotEmpty) {
        surf.add(line);
        line = [];
      }
    }
    if (line.isNotEmpty) surf.add(line);
    // (And on along the coast from where the area's own surf ends.)
    if (r.whole) continue;
    for (final (p, sea) in [(pts.first, 1.0), (pts.last, -1.0)]) {
      final s = slope(p);
      surf.add([
        for (final (i, t) in near.take(5).indexed)
          () {
            final (x, z) = out(p, math.max(t, s + i * 0.5));
            return (x, z, -p.dz * sea, p.dx * sea);
          }(),
      ]);
    }
  }

  // ---- The far sea: its colour where the water's ripples end, going
  // into the far air; a low sun or the moon in it.
  final sky = d.skyFade?.horizon ?? d.sky;
  final air = _bdMix(sky, d.sky, 0.45);
  final deep = _litUp(d, _average(pixels), deepest);
  final look = SkyLook.of(d);
  final glow = d.skyFade?.glow;
  final glowWay = glow == null ? null : d.skyFade!.glowDirection;
  final moonWay = skyDirection(look.moonTurn, 0);
  int seaAt(double x, double z, double t) {
    // (A clear line where it meets the sky: never all the way to it.)
    final k = ((t - nearTo) / (farTo - nearTo)).clamp(0.0, 1.0);
    var c = _bdMix(deep, _bdMix(air, 0xFF10304A, 0.12), 0.62 * math.sqrt(k));
    final l = math.max(1e-6, math.sqrt(x * x + z * z));
    double toward(Vector3 v) => math.max(
      0.0,
      (x * v.x + z * v.z) / l / math.sqrt(v.x * v.x + v.z * v.z),
    );
    if (glow != null && glowWay != null) {
      final a = math.pow(toward(glowWay), 10) * k * (glow >> 24) / 255;
      c = _bdMix(c, glow | 0xFF000000, 0.55 * a);
    }
    final m = math.pow(toward(moonWay), 60) * k * look.stars;
    return _bdMix(c, look.moon, 0.3 * m);
  }

  final fm = _TerrainMesh();
  for (final (_, pts) in runs) {
    // (Every place where it turns; along a side only every so far, as
    // nothing of the edge shows out here.)
    final few = <_RimPoint>[];
    for (final (i, p) in pts.indexed) {
      if (i > 0 && i < pts.length - 1) {
        final a = few.last, b = pts[i + 1];
        bool same(_RimPoint q) =>
            (q.dx - p.dx).abs() + (q.dz - p.dz).abs() < 1e-9;
        if (same(a) && same(b) && b.at - a.at < span * 0.6) continue;
      }
      few.add(p);
    }
    strip(fm, [
      for (final p in few)
        [
          // (Well in under the near water first: no speck between.)
          for (final at in [nearTo * 0.85, ...far])
            () {
              final (x, z) = out(p, at);
              return (x, level - 0.02, z, seaAt(x, z, at));
            }(),
        ],
    ]);
  }

  // ---- The land of the other sides, down to the coast.
  final (landNear, landFar) = _farLandColours(d, d.backdrop);
  final own = _litUp(d, _average(_groundOr(d, d.floor).pixels()));
  final sand = _litUp(d, _average(shoreFinish.pixels()));
  if (!rim.runs.first.whole) {
    final ts = [0.0, ...near, ...far.skip(1)];
    for (var i = 0; i < runs.length; i++) {
      final from = runs[i].$1.to;
      var to = runs[(i + 1) % runs.length].$1.from;
      while (to <= from) {
        to += rim.round;
      }
      var cols = <List<(double, double, double, int)>>[];
      // ([up]: how far up it is from the coast, 0..1; [lean]: how far
      // round it leans away from it, radians.)
      void col(_RimPoint p, double up, double lean, {bool coast = false}) {
        final c = math.cos(lean), n = math.sin(lean);
        final q = _RimPoint(
          p.x,
          p.z,
          p.dx * c - p.dz * n,
          p.dx * n + p.dz * c,
          p.at,
        );
        final s = coast ? slope(p) : 0.0;
        final edge = rim.land(p.x, p.z) - 0.06;
        final top = level + _SeaRim.farLand;
        cols.add([
          for (final (j, t) in ts.indexed)
            () {
              final at = !coast
                  ? t
                  : j == 0
                  ? 0.0
                  : j == 1
                  ? math.max(0.0, s - 0.15)
                  : j < near.length + 1
                  ? math.max(t, s + (j - 1) * 0.5)
                  : t;
              final (x, z) = out(q, at);
              // (From just under the area's land out to its own height.)
              final rise = (t / (near[2])).clamp(0.0, 1.0);
              final y = up == 0
                  ? (j == 0 && s > 0 ? math.min(edge, top) : level - 0.02)
                  : (() {
                      final own = level + (top - level) * up;
                      final low = math.min(edge, own);
                      return low + (own - low) * rise;
                    })();
              final k = math.sqrt((at / farTo).clamp(0.0, 1.0));
              // (The area's own ground at its edge, going into the far
              // land's colour.)
              final land = _bdMix(
                _bdMix(own, landNear, (at / 40).clamp(0.0, 1.0)),
                landFar,
                math.min(1, k * 1.8),
              );
              final beach = _bdMix(sand, landFar, math.min(0.9, k * 1.1));
              return (x, y, z, up < 1 ? beach : land);
            }(),
        ]);
      }

      final a = rim.point(from), b = rim.point(to);
      final wide = math.min(6.0, (to - from) / 4);
      // (The beach at each end in every row the sea has; the land
      // between in a few.)
      col(a, 0, 0, coast: true);
      col(rim.point(from + wide * 0.6), 0.6, 0.012);
      col(rim.point(from + wide), 1, 0.03);
      strip(fm, cols);
      final first = cols.last;
      cols = [];
      col(rim.point(to - wide), 1, -0.03);
      col(rim.point(to - wide * 0.6), 0.6, -0.012);
      col(b, 0, 0, coast: true);
      strip(fm, cols);
      final last = cols.first;
      cols = [];
      for (final p in places(from + wide * 1.5, to - wide * 1.5)) {
        col(p, 1, 0);
      }
      final rows = [0, 3, 5, near.length, near.length + 3, ts.length - 1];
      strip(fm, [
        for (final c in cols) [for (final k in rows) c[k]],
      ]);
      // (A coast's column has every row, the land's a few: each stretch
      // of the land's fans out to all the coast has there, no cracks.)
      void stitch(
        List<(double, double, double, int)> all,
        List<(double, double, double, int)> some, {
        required bool before,
      }) {
        final n = fm._n;
        for (final (x, y, z, c) in [...all, for (final k in rows) some[k]]) {
          fm._vert(x, y, z, 0, 1, 0, 0, 0, c);
        }
        for (var r = 0; r + 1 < rows.length; r++) {
          final c = n + all.length + r;
          for (var j = n + rows[r]; j < n + rows[r + 1]; j++) {
            before ? fm._tri(j, c, j + 1) : fm._tri(j, j + 1, c + 1);
          }
          before
              ? fm._tri(c, c + 1, n + rows[r + 1])
              : fm._tri(c, n + rows[r], c + 1);
        }
      }

      stitch(first, cols.first, before: true);
      stitch(last, cols.last, before: false);
    }
  }

  _farSeaThings(d, rim, w, runs, fm, nearTo, farTo, air, seaAt);

  final extras = {'area': 'sea', 'of': 'water_${w.id}'};
  return [
    RoomPart(
      'area_sea',
      mesh: m.build(sortBack: terrainSortBack),
      material: name,
      layer: -2,
      extras: extras,
    ),
    if (shore._i.isNotEmpty)
      RoomPart(
        'area_sea_shore',
        mesh: shore.build(sortBack: terrainSortBack * 0.5),
        material: () {
          if (shoreMat != 'floor') {
            textures[shoreMat] = (shoreFinish, shoreFinish.pixels());
          }
          return shoreMat;
        }(),
        extras: extras,
      ),
    if (w.foam && !w.frozen && surf.isNotEmpty)
      ?_seaSurf(w, level, surf, textures, extras),
    RoomPart(
      'area_sea_far',
      mesh: fm.build(),
      material: 'backdrop',
      layer: -3,
      extras: {
        ...extras,
        if (w.far.isNotEmpty) 'far': [for (final s in w.far) s.name],
      },
    ),
  ];
}

/// The surf along the outside shore's [lines] (x, z and the way out to
/// sea), as a water's own foam lies ([_foamPart]).
RoomPart? _seaSurf(
  RoomWater w,
  double level,
  List<List<(double, double, double, double)>> lines,
  Map<String, (RoomFinish, Uint32List)> textures,
  Map<String, Object?> extras,
) {
  final f = foamFinish(w.colour);
  final name = 'foam:${f.id.substring(5)}';
  textures[name] = (f, f.pixels());
  final m = _TerrainMesh();
  for (final line in lines) {
    var along = 0.0;
    for (final (i, (x, z, dx, dz)) in line.indexed) {
      if (i > 0) {
        final (px, pz, _, _) = line[i - 1];
        along += math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
      }
      m
        .._vert(
          x - dx * 0.3,
          level + 0.02,
          z - dz * 0.3,
          0,
          1,
          0,
          along / f.metres,
          0.03,
          0xFFFFFFFF,
        )
        .._vert(
          x + dx * RoomWater.foamWidth,
          level + 0.02,
          z + dz * RoomWater.foamWidth,
          0,
          1,
          0,
          along / f.metres,
          0.97,
          0xFFFFFFFF,
        );
      if (i > 0) {
        // (Facing up, whichever way round the area it runs.)
        final a = m._n - 4;
        final (px, pz, _, _) = line[i - 1];
        if ((x - px) * dz - (z - pz) * dx <= 0) {
          m
            .._tri(a, a + 2, a + 1)
            .._tri(a + 2, a + 3, a + 1);
        } else {
          m
            .._tri(a, a + 1, a + 2)
            .._tri(a + 2, a + 1, a + 3);
        }
      }
    }
  }
  if (m._i.isEmpty) return null;
  return RoomPart(
    'area_sea_foam',
    mesh: m.build(sortBack: terrainSortBack * 0.5),
    material: name,
    layer: -2,
    extras: extras,
  );
}

/// What stands far off on the sea ([RoomWater.far]), into [m]: solid
/// shapes in the far air's colours, the same mesh at every time of day,
/// the lamps on them lit at night.
void _farSeaThings(
  RoomDesign d,
  _SeaRim rim,
  RoomWater w,
  List<(_SeaRun, List<_RimPoint>)> runs,
  _TerrainMesh m,
  double nearTo,
  double farTo,
  int air,
  int Function(double x, double z, double t) seaAt,
) {
  if (w.far.isEmpty) return;
  final level = rim.level;
  final sky = d.skyFade?.horizon ?? d.sky;
  int luma(int c) =>
      ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) ~/ 10;
  final dark = (luma(sky) / luma(RoomDesign.defaultSky)).clamp(0.3, 1.0);
  final night = dark < 0.62;
  int far(int c, double haze) => _bdMix(_bdMix(0xFF000000, c, dark), air, haze);
  int snowy(int c) => d.snow > 0.25 ? _bdMix(c, 0xFFE6ECF4, 0.78) : c;
  double chance(int i, int salt) =>
      (((i + 1) * 2654435761 + salt * 40503) >> 6 & 1023) / 1023;
  // (Things keep their size against the sky however big the area: [size]
  // is 1 at 400 m off.)
  void tri(Vector3 a, Vector3 b, Vector3 c, int ca, int cb, int cc) {
    final n = m._n;
    for (final (p, col) in [(a, ca), (b, cb), (c, cc)]) {
      m._vert(p.x, p.y, p.z, 0, 1, 0, 0, 0, col);
    }
    m._tri(n, n + 1, n + 2);
  }

  // (The biggest stretch of sea; [u] of the way along it, [t] out.)
  final (run, pts) = runs.reduce(
    (a, b) => a.$1.to - a.$1.from >= b.$1.to - b.$1.from ? a : b,
  );
  // (Along its outer line, so they stand evenly against the horizon.)
  final line = [0.0];
  (double, double) at(_RimPoint p, double t) =>
      (p.x + p.dx * t, p.z + p.dz * t);
  for (var i = 1; i < pts.length; i++) {
    final (ax, az) = at(pts[i - 1], farTo);
    final (bx, bz) = at(pts[i], farTo);
    line.add(
      line.last + math.sqrt(math.pow(ax - bx, 2) + math.pow(az - bz, 2)),
    );
  }
  (double, double) place(double u, double t) {
    final s = u * line.last;
    var i = 1;
    while (i < line.length - 1 && line[i] < s) {
      i++;
    }
    final k = line[i] == line[i - 1]
        ? 0.0
        : (s - line[i - 1]) / (line[i] - line[i - 1]);
    final (ax, az) = at(pts[i - 1], t);
    final (bx, bz) = at(pts[i], t);
    return (ax + (bx - ax) * k, az + (bz - az) * k);
  }

  final sun = -roomSunDirection.normalized();
  // (A rocky island or a stretch of headland: a ring of rock at the
  // water, a green shoulder over it, a top; each face as the light
  // falls on it.)
  void island(
    double x,
    double z,
    double long,
    double wide,
    double tall,
    double turn,
    double haze,
    int salt,
  ) {
    const n = 7;
    final rock = snowy(0xFF7A6C62), green = snowy(0xFF5C8A50);
    final c = math.cos(turn), s = math.sin(turn);
    Vector3 ring(int i, double k, double y) {
      final j = i % n, a = j / n * 2 * math.pi;
      final r = k * (0.82 + 0.36 * chance(j, salt + (k * 10).round()));
      final ex = math.cos(a) * long * r, ez = math.sin(a) * wide * r;
      return Vector3(x + ex * c - ez * s, level + y, z + ex * s + ez * c);
    }

    void face(Vector3 a, Vector3 b, Vector3 e, int own) {
      final v = (b - a).cross(e - a);
      if (v.length2 < 1e-9) return;
      v.normalize();
      if (v.y < 0) v.negate();
      final lit = v.dot(sun);
      final col = far(
        _bdMix(
          own,
          lit > 0.55 ? 0xFFFFFFFF : 0xFF1A2038,
          (lit - 0.55).abs() * 0.5,
        ),
        haze,
      );
      tri(a, b, e, col, col, col);
    }

    double mid(int i) => tall * (0.38 + 0.24 * chance(i % n, salt + 3));
    final top = Vector3(
      x + long * 0.18 * (chance(1, salt) - 0.5),
      level + tall,
      z + wide * 0.2 * (chance(2, salt) - 0.5),
    );
    for (var i = 0; i < n; i++) {
      final a = ring(i, 1, -0.02), b = ring(i + 1, 1, -0.02);
      final e = ring(i, 0.74, mid(i)), g = ring(i + 1, 0.74, mid(i + 1));
      face(a, b, e, rock);
      face(b, g, e, rock);
      face(e, g, top, green);
    }
    // (White water round its foot.)
    final foam = far(0xFFF4FAF6, haze + 0.12);
    final sea = seaAt(x, z, nearTo + (farTo - nearTo) * 0.3);
    for (var i = 0; i < n; i++) {
      final a = ring(i, 1, 0), b = ring(i + 1, 1, 0);
      final o = ring(i, 1.09, 0), q = ring(i + 1, 1.09, 0);
      tri(a, b, o, foam, foam, sea);
      tri(b, q, o, foam, sea, sea);
    }
  }

  // (A flat-sided block standing on ([x], [z]): its corners [hx] and [hz]
  // out, narrowing to [k] at the top.)
  void block(
    double x,
    double z,
    double turn,
    double x0,
    double x1,
    double hz,
    double y0,
    double y1,
    int col, {
    double k = 1,
    double rake = 0,
  }) {
    final c = math.cos(turn), s = math.sin(turn);
    final mx = (x0 + x1) / 2, hx = (x1 - x0) / 2;
    Vector3 p(double sx, double sz, bool up) {
      final e = mx + sx * (up ? hx * k + rake : hx);
      final g = sz * hz * (up ? k : 1);
      return Vector3(
        x + e * c - g * s,
        level + (up ? y1 : y0),
        z + e * s + g * c,
      );
    }

    final side = _bdMix(col, 0xFF101830, 0.22);
    for (final (ax, az, bx, bz, own) in [
      (-1.0, -1.0, 1.0, -1.0, col),
      (1.0, 1.0, -1.0, 1.0, col),
      (1.0, -1.0, 1.0, 1.0, side),
      (-1.0, 1.0, -1.0, -1.0, side),
    ]) {
      final a = p(ax, az, false), b = p(bx, bz, false);
      final e = p(ax, az, true), g = p(bx, bz, true);
      tri(a, b, e, own, own, own);
      tri(b, g, e, own, own, own);
    }
    final t = _bdMix(col, 0xFFFFFFFF, 0.12);
    tri(p(-1, -1, true), p(1, -1, true), p(-1, 1, true), t, t, t);
    tri(p(1, -1, true), p(1, 1, true), p(-1, 1, true), t, t, t);
  }

  final deep = farTo - nearTo;
  double size(double x, double z) => math.sqrt(x * x + z * z) / 400;
  double facing(double x, double z) => math.atan2(z, x) + math.pi / 2;

  if (w.far.contains(SeaShape.headland)) {
    // (From the coast its stretch starts at, out across the sea, lower
    // toward its end.)
    // (Each hill of it running into the next.)
    const n = 7;
    var u = 0.02;
    for (var i = 0; i < n; i++) {
      final (x, z) = place(u, nearTo + deep * (0.42 + 0.012 * i));
      final k = size(x, z);
      island(
        x,
        z,
        k * 26,
        k * 13,
        k * (24 - i * 2.6 + 6 * chance(i, 91)),
        facing(x, z),
        0.42,
        100 + i * 7,
      );
      u += k * 26 * 0.98 * (farTo / (nearTo + deep * 0.45)) / line.last;
      if (i == n - 1) {
        // (The lighthouse on its end: red bands, its lamp lit at night.)
        final foot = k * 6.0, h = k * 17;
        final white = far(0xFFF2F0EA, 0.24), red = far(0xFFC8463C, 0.24);
        final a = facing(x, z), lx = x * 0.955, lz = z * 0.955;
        island(lx, lz, k * 11, k * 8, foot * 1.15, a, 0.38, 140);
        for (var b = 0; b < 4; b++) {
          final r = k * (2.1 - b * 0.22);
          block(
            lx,
            lz,
            a,
            -r,
            r,
            r,
            foot * 0.95 + h * b / 4,
            foot * 0.95 + h * (b + 1) / 4,
            b.isEven ? white : red,
            k: 0.9,
          );
        }
        final lamp = night ? 0xFFFFF0B0 : far(0xFF9AB4C0, 0.2);
        final y = foot * 0.95 + h;
        block(lx, lz, a, -k * 1.5, k * 1.5, k * 1.5, y, y + k * 2.4, lamp);
        block(
          lx,
          lz,
          a,
          -k * 1.8,
          k * 1.8,
          k * 1.8,
          y + k * 2.4,
          y + k * 4,
          red,
          k: 0.15,
        );
      }
    }
  }
  if (w.far.contains(SeaShape.islets)) {
    for (final (i, (u, t, s)) in const [
      (0.36, 0.30, 1.0),
      (0.405, 0.42, 0.6),
      (0.63, 0.55, 1.5),
      (0.68, 0.36, 0.45),
      (0.86, 0.45, 1.1),
    ].indexed) {
      final (x, z) = place(u + 0.03 * (chance(i, 5) - 0.5), nearTo + deep * t);
      final k = size(x, z) * s;
      island(
        x,
        z,
        k * (17 + 10 * chance(i, 6)),
        k * 11,
        k * (13 + 9 * chance(i, 8)),
        facing(x, z) + 0.6 * (chance(i, 9) - 0.5),
        0.26 + 0.3 * t,
        i * 11 + 20,
      );
    }
  }
  if (w.far.contains(SeaShape.ships)) {
    final lit = night ? 0xFFFFE0A0 : far(0xFFD8E4EA, 0.2);
    for (final (i, (u, t)) in const [(0.52, 0.34), (0.79, 0.5)].indexed) {
      // (A cargo ship: hull, boxes, the house and funnel aft.)
      final (x, z) = place(u, nearTo + deep * t);
      final k = size(x, z), a = facing(x, z) + (i == 0 ? 0.25 : 2.9);
      final hull = far(i == 0 ? 0xFF8A3A3A : 0xFF2E4A78, 0.24);
      block(x, z, a, -k * 15, k * 15, k * 2.2, -0.02, k * 3, hull, k: 1.03);
      for (var b = 0; b < 4; b++) {
        block(
          x,
          z,
          a,
          k * (-5.5 + b * 4.6),
          k * (-1.3 + b * 4.6),
          k * 1.8,
          k * 3,
          k * (4.6 + 1.5 * chance(b, 60 + i)),
          far(const [0xFFE8742A, 0xFF2E8C8A, 0xFFE8C43C, 0xFF7A5AA8][b], 0.24),
        );
      }
      block(
        x,
        z,
        a,
        -k * 12.5,
        -k * 7.5,
        k * 1.7,
        k * 3,
        k * 7.4,
        far(0xFFE8E8F0, 0.24),
      );
      block(x, z, a, -k * 12.4, -k * 7.6, k * 1.78, k * 5.7, k * 6.5, lit);
      block(x, z, a, -k * 11, -k * 9, k * 0.8, k * 7.4, k * 9.8, hull);
    }
    for (final (i, (u, t)) in const [(0.46, 0.12), (0.57, 0.2)].indexed) {
      // (A sailing boat: two sails over a low hull.)
      final (x, z) = place(u, nearTo + deep * t);
      final k = size(x, z), a = facing(x, z) + 0.4 - i * 0.9;
      final c = math.cos(a), s = math.sin(a);
      block(
        x,
        z,
        a,
        -k * 2.6,
        k * 2.6,
        k * 0.7,
        -0.02,
        k * 0.8,
        far(0xFFF2F0EA, 0.12),
        k: 1.1,
      );
      Vector3 p(double e, double y) => Vector3(x + e * c, level + y, z + e * s);
      final sail = far(i == 0 ? 0xFFFFF4E0 : 0xFFF2786A, 0.12);
      final dim = _bdMix(sail, air, 0.25);
      tri(
        p(-k * 2.3, k * 1.2),
        p(k * 0.3, k * 1.2),
        p(k * 0.3, k * 8.4),
        sail,
        dim,
        sail,
      );
      tri(
        p(k * 0.55, k * 1.2),
        p(k * 2.5, k * 1.2),
        p(k * 0.55, k * 7),
        dim,
        sail,
        sail,
      );
    }
  }
}
