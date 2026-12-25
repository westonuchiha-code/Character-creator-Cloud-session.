/// A three-wheeler's nose, built ([Nose]): everything of the body ahead
/// of the cabin cut away and one cowl grown from the cut in its place.
/// The cowl starts as the body's own section there (measured on its
/// panels as built) and tapers, rounded, down and forward to a blunt tip
/// before the single front wheel; its foot sweeps up over the wheel, a
/// bright strip along it. The front arches behind the cut are closed
/// with painted panels (smooth flanks). The wheel, the size of the rear
/// ones, stands whole under the cowl ahead of the cabin; its mudguard
/// and fork turn with it. Round lamps stand on the cowl. All from the
/// body's mounts and its panels, so it goes on every body.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'kit_build.dart' show KitSkin;
import 'layout.dart';
import 'side_probe.dart';
import 'wheels.dart';

final _trim = Fitted(Atlas.trim), _dark = Fitted(Atlas.well);
final _iron = Fitted(Atlas.iron), _chrome = Fitted(Atlas.chrome);

/// [p] with what of it is ahead of [cut] (x, the body's own space) cut
/// away (null: nothing of it is left).
CarPiece? clipPieceAhead(CarPiece p, double cut) {
  final m = p.mesh;
  final limit = cut - p.position.x;
  final b = m.bounds;
  if (m.vertexCount == 0 || b[3] <= limit) return p;
  if (b[0] >= limit) return null;
  final pos = <double>[...m.positions], nor = <double>[...m.normals];
  final uv = <double>[...m.uvs];
  final col = m.colors == null ? null : <int>[...m.colors!];
  final so = m.sortOffsets;
  final ix = <int>[], sorts = <double>[];
  int between(int a, int c) {
    // The point on the edge a-c on the cut.
    final xa = pos[a * 3], xc = pos[c * 3];
    final t = (limit - xa) / (xc - xa);
    double mixOf(List<double> v, int n, int k) =>
        v[a * n + k] + (v[c * n + k] - v[a * n + k]) * t;
    final at = pos.length ~/ 3;
    for (var k = 0; k < 3; k++) {
      pos.add(mixOf(pos, 3, k));
    }
    for (var k = 0; k < 3; k++) {
      nor.add(mixOf(nor, 3, k));
    }
    for (var k = 0; k < 2; k++) {
      uv.add(mixOf(uv, 2, k));
    }
    if (col != null) {
      int ch(int s) =>
          ((col[a] >> s & 255) +
                  ((col[c] >> s & 255) - (col[a] >> s & 255)) * t)
              .round();
      col.add(ch(24) << 24 | ch(16) << 16 | ch(8) << 8 | ch(0));
    }
    return at;
  }

  final src = m.indices;
  for (var t = 0; t + 2 < src.length; t += 3) {
    final tri = [src[t], src[t + 1], src[t + 2]];
    final inside = [for (final v in tri) pos[v * 3] <= limit];
    final poly = <int>[];
    for (var e = 0; e < 3; e++) {
      final a = tri[e], c = tri[(e + 1) % 3];
      if (inside[e]) poly.add(a);
      if (inside[e] != inside[(e + 1) % 3]) poly.add(between(a, c));
    }
    for (var k = 1; k + 1 < poly.length; k++) {
      ix.addAll([poly[0], poly[k], poly[k + 1]]);
      if (so != null) sorts.addAll([so[t], so[t + 1], so[t + 2]]);
    }
  }
  if (ix.isEmpty) return null;
  // (Only the points still used are kept.)
  final to = <int, int>{};
  final pos2 = <double>[], nor2 = <double>[], uv2 = <double>[];
  final col2 = <int>[];
  for (var i = 0; i < ix.length; i++) {
    final v = ix[i];
    ix[i] = to.putIfAbsent(v, () {
      pos2.addAll(pos.getRange(v * 3, v * 3 + 3));
      nor2.addAll(nor.getRange(v * 3, v * 3 + 3));
      uv2.addAll(uv.getRange(v * 2, v * 2 + 2));
      if (col != null) col2.add(col[v]);
      return to.length;
    });
  }
  return p.withMesh(
    Mesh(
      positions: Float32List.fromList(pos2),
      normals: Float32List.fromList(nor2),
      uvs: Float32List.fromList(uv2),
      indices: Uint32List.fromList(ix),
      colors: col == null ? null : Uint32List.fromList(col2),
      sortOffsets: so == null ? null : Float32List.fromList(sorts),
    ),
  );
}

/// [pieces] with what is ahead of [cut] cut away. [slivers]: a piece
/// cut down to less than that much (metres along the car) goes whole (a
/// bar's foot, a lamp's back).
List<CarPiece> clipAhead(
  Iterable<CarPiece> pieces,
  double cut, {
  double slivers = 0,
}) {
  final out = <CarPiece>[];
  for (final p in pieces) {
    final c = clipPieceAhead(p, cut);
    if (c == null) continue;
    if (!identical(c, p) && slivers > 0) {
      final b = c.mesh.bounds;
      if (b[3] - b[0] < slivers) continue;
    }
    out.add(c);
  }
  return out;
}

/// The panels closing the front arches of a body with [m] (a skin over
/// each wing, painted as the side is just behind the arch).
List<CarPiece> buildArchBlanks(CarMounts m, KitSkin skin) {
  const lap = 0.012, steps = 4;
  final out = <CarPiece>[];
  for (final a in m.arches) {
    if (a.axle != Axle.front) continue;
    final k = a.side.sign;
    final f = Facets(page: pageTexels.toDouble())
      ..byNormal = skin.byNormal
      // (A skin over the wing: sorted before it.)
      ..sortBy = Vector3(0, 0, k * 0.02);
    final rr = a.archRadius + lap;
    // (The side's paint as it is just behind the arch, drawn along the
    // panel: its bands and two-tone carry on over it, the arch's own
    // shadow on the page does not.)
    final side = skin.byNormal(Vector3(0, 0, k));
    final ref = a.hub.x - a.archRadius - 0.025;
    final paint = Mapped((p) => side(Vector3(ref, p.y, p.z)));
    final sill = m.find(MountKind.sill, a.side);
    final under = m.find(MountKind.under);
    var foot = a.hub.y - 0.1;
    if (sill is LineMount) foot = sill.groundHeight;
    if (under is PanelMount) {
      foot = math.min(foot, under.outline.first.y);
    }
    foot = math.min(foot, a.hub.y - 0.02) - 0.004;
    double z(double y) =>
        math.max(a.hub.z.abs() + a.maxWheelWidth / 2, a.skinAt(y)) + 0.004;
    // Rows up the panel: its foot, the hub's height, then round the top.
    final rows = <(double y, double half)>[
      (foot, rr),
      (a.hub.y, rr),
      for (var i = 1; i < steps; i++)
        (
          a.hub.y + rr * math.sin(math.pi / 2 * i / steps),
          rr * math.cos(math.pi / 2 * i / steps),
        ),
      (a.hub.y + rr, rr * 0.2),
    ];
    for (var i = 0; i + 1 < rows.length; i++) {
      final (y0, h0) = rows[i];
      final (y1, h1) = rows[i + 1];
      f.face(
        [
          Vector3(a.hub.x - h0, y0, k * z(y0)),
          Vector3(a.hub.x + h0, y0, k * z(y0)),
          Vector3(a.hub.x + h1, y1, k * z(y1)),
          Vector3(a.hub.x - h1, y1, k * z(y1)),
        ],
        paint,
        toward: Vector3(0, 0, k),
      );
    }
    out.add(
      CarPiece(
        'blank.front.${a.side.name}',
        f.build(),
        paint: true,
        extra: true,
      ),
    );
  }
  return out;
}

/// How many points go up a ring's side and over its top to the middle.
const _nSide = 5, _nTop = 6;

/// The nose's own pieces for [nose] and the wheels [w] on a body with
/// [m]: `body`, fixed to the body (its own space: raised and lowered
/// with it), and `wheel`, standing on the road with the front wheel and
/// turning with it (its fork and mudguard: `fork.front.centre`).
/// [shell]: the body's panels as built, before they are cut (the cowl
/// starts as their section at the cut).
({List<CarPiece> body, List<CarPiece> wheel}) buildThreeWheel(
  Nose nose,
  WheelSpec w,
  ArchMount arch,
  CarMounts m,
  KitSkin skin, {
  required List<CarPiece> shell,
}) {
  if (arch.side != CarSide.centre) return (body: const [], wheel: const []);
  w = wheelOn(w, arch);
  final r = w.radius, hx = arch.hub.x;
  final cut = noseCut(m);
  final body = <CarPiece>[];

  // --- The body's section at the cut ----------------------------------------
  final bumper = m.find(MountKind.bumperF);
  final yLow = bumper is BumperMount
      ? bumper.sections.first.y
      : arch.hub.y * 0.6;
  var yS = m.cabin.floorY + 0.55;
  for (final p in shell) {
    if (p.name == 'glass.windscreen') {
      yS = p.mesh.bounds[1] + p.position.y - 0.02;
    }
  }
  final probe = SideProbe(shell, 1, glass: false);
  final px = cut - 0.012;
  var last = 0.0;
  for (final a in m.arches) {
    last = math.max(last, a.hub.z.abs() + a.maxWheelWidth / 2);
  }
  // (Up the right side, then over the top to the middle: y, z.)
  final root = <(double, double)>[];
  final zs = <double>[];
  for (var i = 0; i < _nSide; i++) {
    final y = yLow + (yS - yLow) * i / (_nSide - 1);
    // (Just inside its ends: the very edge may be a seam.)
    final z = probe.at(px, y.clamp(yLow + 0.02, yS - 0.02)) ?? last;
    last = z;
    zs.add(z);
    root.add((y, z));
  }
  for (var i = 1; i <= _nTop; i++) {
    root.add((yS, zs.last * (1 - i / _nTop)));
  }
  final w0 = zs.reduce(math.max);

  // --- The cowl's stations ---------------------------------------------------
  const guardOver = 0.03, wall = 0.012, hzHub = 0.29;
  final rg = r + guardOver;
  // (Heights in the body's own space: it rides [WheelSpec.ride] higher.)
  final yN = r + rg + threeWheelRoom + wall - w.ride;
  final ySk = 1.3 * r - w.ride;
  final tip = hx + r + 0.075;
  final len = tip - cut, tH = (hx - cut) / len;
  const rungs = 14;
  List<(double, double)> section(double t) {
    final double top, half, foot;
    if (t <= tH) {
      final u = 1 - t / tH;
      top = yN + math.max(0.0, yS - yN) * math.pow(u, 1.6);
      half = hzHub + (w0 - hzHub) * math.pow(u, 1.35);
      // (Its foot runs on at the body's own, then arches up over the
      // wheel.)
      final dx = (hx - (cut + len * t)) / (r + 0.1);
      foot = dx >= 1
          ? yLow
          : yLow + math.max(0.0, ySk - yLow) * math.sqrt(1 - dx * dx);
    } else {
      final s = (t - tH) / (1 - tH);
      foot = ySk + 0.3 * r * s * s;
      final round = math.sqrt(math.max(0.0, 1 - s * s));
      top = foot + 0.07 + (yN - foot - 0.07) * round;
      half = math.max(0.06, hzHub * math.pow(round, 0.8));
    }
    final rad = math.min(half, (top - foot) * 0.75) * 0.85;
    final sh = top - rad;
    return [
      for (var i = 0; i < _nSide; i++)
        (foot + (sh - foot) * i / (_nSide - 1), half),
      for (var i = 1; i <= _nTop; i++)
        () {
          final v = i / _nTop, a = v * math.pi / 2;
          return (
            sh + rad * math.sin(a),
            (half - rad) * (1 - v) + rad * math.cos(a),
          );
        }(),
    ];
  }

  // (The first of it is the body's own section, eased into the cowl's.)
  List<Vector3> ring(int i, double inset) {
    final t = i / rungs;
    final x = cut + len * t;
    final sec = section(t);
    final b = math.min(1.0, t / (0.5 * tH));
    final e = b * b * (3 - 2 * b);
    return [
      for (var k = 0; k < root.length; k++)
        () {
          final y = root[k].$1 + (sec[k].$1 - root[k].$1) * e;
          final z = root[k].$2 + (sec[k].$2 - root[k].$2) * e;
          // (The lining: a wall's thickness inside the skin.)
          final zi = math.max(0.0, z - inset);
          final yi = k >= _nSide ? y - inset : y;
          return Vector3(x, yi, zi);
        }(),
    ];
  }

  // (Its flanks painted as the body's side is at the cut, drawn along
  // them: a two-tone or a band carries on round the nose; its top in
  // plain paint.)
  final sideAt = skin.byNormal(Vector3(0, 0, 1));
  final flank = Mapped((p) => sideAt(Vector3(cut - 0.03, p.y, p.z.abs())));
  final cowl = Facets(page: pageTexels.toDouble());
  final lining = Facets(page: pageTexels.toDouble());
  final strip = Facets(page: pageTexels.toDouble());
  final nK = root.length;
  for (var i = 0; i < rungs; i++) {
    final a = ring(i, 0), b = ring(i + 1, 0);
    final ai = ring(i, wall), bi = ring(i + 1, wall);
    final mid = Vector3((a[0].x + b[0].x) / 2, (a[0].y + a[nK - 1].y) / 2, 0);
    for (final sg in [1.0, -1.0]) {
      Vector3 f(Vector3 v) => Vector3(v.x, v.y, sg * v.z);
      for (var k = 0; k + 1 < nK; k++) {
        final q = [f(a[k]), f(a[k + 1]), f(b[k + 1]), f(b[k])];
        final c = q.fold(Vector3.zero(), (s, v) => s + v) / 4.0;
        cowl.bent(
          q[0],
          q[1],
          q[2],
          q[3],
          k < _nSide - 1 ? flank : skin.plain,
          toward: c - mid,
        );
        final qi = [f(ai[k]), f(ai[k + 1]), f(bi[k + 1]), f(bi[k])];
        lining.bent(qi[0], qi[1], qi[2], qi[3], _dark, toward: mid - c);
      }
      // Its foot: the wall's edge, and the bright strip along it.
      cowl.bent(
        f(a[0]),
        f(b[0]),
        f(bi[0]),
        f(ai[0]),
        _trim,
        toward: Vector3(0, -1, 0),
      );
      Vector3 up(Vector3 lo, Vector3 hi, double h, double out) {
        final d = (hi - lo)..normalize();
        final p = lo + d * h;
        return Vector3(p.x, p.y, sg * (p.z + out));
      }

      strip.bent(
        up(a[0], a[1], 0.004, 0.005),
        up(b[0], b[1], 0.004, 0.005),
        up(b[0], b[1], 0.034, 0.005),
        up(a[0], a[1], 0.034, 0.005),
        _chrome,
        toward: Vector3(0, 0, sg),
      );
    }
  }
  // The tip, closed, and the bulkhead behind the wheel (the cut closed:
  // the cab's painted front beside the cowl): in bands across, from one
  // side's point to the other's.
  void closed(List<Vector3> pts, Vector3 toward) {
    for (var k = 0; k + 1 < pts.length; k++) {
      final a = pts[k], b = pts[k + 1];
      if ((a.y - b.y).abs() < 1e-5 && k >= _nSide - 1) continue;
      cowl.face(
        [a, b, Vector3(b.x, b.y, -b.z), Vector3(a.x, a.y, -a.z)],
        skin.plain,
        toward: toward,
      );
    }
  }

  closed(ring(rungs, 0), Vector3(1, 0, 0));
  // (The bulkhead down to the body's foot at the cut, painted as the
  // side is there: nothing of the body's inside shows beside the cowl.)
  var low = yLow;
  for (var y = yLow - 0.02; y > 0.08; y -= 0.02) {
    if (probe.at(px, y) == null) break;
    low = y;
  }
  // (Behind the cowl standing before it: sorted after it.)
  final wall0 = Facets(page: pageTexels.toDouble())
    ..sortBy = Vector3(-0.04, 0, 0);
  // (Out to the panel closing a front arch the cut runs through.)
  double wide(double y, double z) {
    for (final a in m.arches) {
      if (a.axle != Axle.front || a.side != CarSide.right) continue;
      final rr = a.archRadius + 0.012, dx = (cut - a.hub.x).abs();
      if (dx >= rr) continue;
      final dy = y - a.hub.y;
      if (dy > 0 && dx * dx + dy * dy > rr * rr) continue;
      z = math.max(
        z,
        math.max(a.hub.z.abs() + a.maxWheelWidth / 2, a.skinAt(y)) + 0.004,
      );
    }
    return z;
  }

  final face = [
    if (low < yLow - 1e-6)
      Vector3(cut + 0.002, low, wide(low, probe.at(px, low) ?? zs.first)),
    for (final (k, v) in ring(0, 0).indexed)
      Vector3(cut + 0.002, v.y, k < _nSide ? wide(v.y, v.z) : v.z),
  ];
  for (var k = 0; k + 1 < face.length; k++) {
    final a = face[k], b = face[k + 1];
    if ((a.y - b.y).abs() < 1e-5) continue;
    // (Cut across into short faces: each sorts at its own place.)
    const cuts = 8;
    for (var i = 0; i < cuts; i++) {
      final u0 = 1 - 2 * i / cuts, u1 = 1 - 2 * (i + 1) / cuts;
      wall0.face(
        [
          Vector3(a.x, a.y, a.z * u0),
          Vector3(b.x, b.y, b.z * u0),
          Vector3(b.x, b.y, b.z * u1),
          Vector3(a.x, a.y, a.z * u1),
        ],
        flank,
        toward: Vector3(1, 0, 0),
      );
    }
  }
  body
    ..add(CarPiece('nose.cowl', cowl.build(), paint: true))
    ..add(CarPiece('nose.bulkhead', wall0.build(), paint: true))
    ..add(CarPiece('nose.cowl.lining', lining.build()))
    ..add(CarPiece('nose.cowl.strip', strip.build(), extra: true));

  // --- The lamps -------------------------------------------------------------
  // Round, in a short bucket standing on the cowl and facing ahead: one
  // on each cheek, or one in the middle; a small round indicator on each
  // flank.
  final head = Atlas.head;
  void lamp(String id, Vector3 c, double rad, {bool indicator = false}) {
    final bucket = Facets(page: pageTexels.toDouble())
      ..sortBy = Vector3(0.08, 0.03, c.z.sign * 0.05);
    final lens = Facets(page: pageTexels.toDouble())
      ..sortBy = Vector3(0.1, 0.03, c.z.sign * 0.05);
    const n = 10;
    Vector3 at(int i, double k, double dx) => Vector3(
      c.x + dx,
      c.y + k * rad * math.sin(2 * math.pi * i / n),
      c.z + k * rad * math.cos(2 * math.pi * i / n),
    );
    final back = indicator ? 0.05 : 0.15;
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final outward = at(i, 1, 0) + at(j, 1, 0) - c * 2.0;
      // The bucket, tapering back into the cowl; its bright rim.
      bucket.bent(
        at(i, 0.45, -back),
        at(j, 0.45, -back),
        at(j, 1, -0.012),
        at(i, 1, -0.012),
        skin.plain,
        toward: outward,
      );
      bucket.bent(
        at(i, 1, -0.012),
        at(j, 1, -0.012),
        at(j, 1, 0.006),
        at(i, 1, 0.006),
        _chrome,
        toward: outward,
      );
      bucket.face(
        [
          at(i, 1, 0.006),
          at(j, 1, 0.006),
          at(j, 0.84, 0.006),
          at(i, 0.84, 0.006),
        ],
        _chrome,
        toward: Vector3(1, 0, 0),
      );
    }
    // The glass: the page's round lamp (its first half: the beam; its
    // second: the indicator).
    final u0 = head.x + (indicator ? 16 : 0);
    lens.face(
      [for (var i = 0; i < n; i++) at(i, 0.84, 0.004)],
      Mapped(
        (p) => (
          u0 + 8 - (p.z - c.z) / (0.84 * rad) * 7 * (c.z < 0 ? -1 : 1),
          head.y + 8 - (p.y - c.y) / (0.84 * rad) * 7,
        ),
      ),
      toward: Vector3(1, 0, 0),
      lamp: true,
    );
    final side = id.split('.').first;
    body
      ..add(
        CarPiece(
          indicator ? 'pod.$side.ind' : 'pod.$side',
          bucket.build(),
          paint: true,
          extra: true,
        ),
      )
      ..add(CarPiece('light.head.$id', lens.build()));
  }

  // (Where the cowl's skin is at a station, a share of the way over its
  // top from the shoulder to the middle.)
  Vector3 on(double t, int k) => ring((t * rungs).round(), 0)[k];
  final tL = tH + 0.32 * (1 - tH);
  if (nose == Nose.cowlSingle) {
    final p = on(tL, _nSide + _nTop - 1);
    lamp('centre', Vector3(p.x + 0.08, p.y - 0.06, 0), 0.1);
  } else {
    final p = on(tH * 0.9, _nSide + 1);
    for (final sg in [1.0, -1.0]) {
      lamp(
        sg > 0 ? 'right' : 'left',
        Vector3(p.x + 0.14, p.y - 0.02, sg * (p.z - 0.04)),
        0.09,
      );
    }
  }
  final pi = on(tH * 0.35, _nSide - 2);
  for (final sg in [1.0, -1.0]) {
    lamp(
      '${sg > 0 ? 'right' : 'left'}.ind',
      Vector3(pi.x + 0.05, pi.y, sg * (pi.z + 0.012)),
      0.035,
      indicator: true,
    );
  }

  // --- What turns with the wheel: the mudguard and the fork ------------------
  final at = Vector3(hx, r, 0);
  final g = Facets(page: pageTexels.toDouble());
  final half = w.h + 0.028;
  const from = 15.0, to = 165.0, seg = 10;
  Vector3 at2(double deg, double rad, double z) => Vector3(
    rad * math.cos(deg * math.pi / 180),
    rad * math.sin(deg * math.pi / 180),
    z,
  );
  for (var i = 0; i < seg; i++) {
    final a0 = from + (to - from) * i / seg;
    final a1 = from + (to - from) * (i + 1) / seg;
    final out = at2((a0 + a1) / 2, 1, 0);
    // The band over the tread, its underside, a cheek each side.
    g.face(
      [
        at2(a0, rg, -half),
        at2(a0, rg, half),
        at2(a1, rg, half),
        at2(a1, rg, -half),
      ],
      _trim,
      toward: out,
    );
    g.face(
      [
        at2(a0, rg - 0.008, -half + 0.008),
        at2(a0, rg - 0.008, half - 0.008),
        at2(a1, rg - 0.008, half - 0.008),
        at2(a1, rg - 0.008, -half + 0.008),
      ],
      _dark,
      toward: -out,
    );
    for (final k in [1.0, -1.0]) {
      g.face(
        [
          at2(a0, rg, k * half),
          at2(a1, rg, k * half),
          at2(a1, rg - 0.05, k * half),
          at2(a0, rg - 0.05, k * half),
        ],
        _trim,
        toward: Vector3(0, 0, k),
      );
      g.face(
        [
          at2(a0, rg - 0.008, k * (half - 0.008)),
          at2(a1, rg - 0.008, k * (half - 0.008)),
          at2(a1, rg - 0.05, k * (half - 0.008)),
          at2(a0, rg - 0.05, k * (half - 0.008)),
        ],
        _dark,
        toward: Vector3(0, 0, -k),
      );
    }
  }
  // (Its ends: closed.)
  for (final (deg, way) in [(from, -90.0), (to, 90.0)]) {
    g.face(
      [
        at2(deg, rg, -half),
        at2(deg, rg, half),
        at2(deg, rg - 0.05, half),
        at2(deg, rg - 0.05, -half),
      ],
      _trim,
      toward: at2(deg + way, 1, 0),
    );
  }
  // The fork: a blade each side from the axle up outside the mudguard
  // to a yoke over it, a spring beside each blade, a nut on each end of
  // the axle.
  final zb = half + 0.024, yoke = rg + 0.008;
  for (final k in [1.0, -1.0]) {
    g.bar(Vector3(0, 0, k * zb), Vector3(0, yoke, k * zb), 0.024, _iron);
    g.bar(
      Vector3(0.03, r * 0.25, k * (zb + 0.004)),
      Vector3(0.03, yoke - 0.02, k * (zb + 0.004)),
      0.03,
      _chrome,
    );
    g.box(
      Vector3(-0.024, -0.024, k * (zb + 0.013)),
      Vector3(0.024, 0.024, k * (zb + 0.028)),
      _chrome,
    );
  }
  g.box(
    Vector3(-0.022, yoke, -zb - 0.012),
    Vector3(0.022, yoke + 0.02, zb + 0.012),
    _iron,
  );
  return (
    body: body,
    wheel: [
      CarPiece(
        'fork.$threeWheelFront',
        g.build(),
        position: at,
        unsprung: true,
        kingpin: at,
        extra: true,
      ),
    ],
  );
}
