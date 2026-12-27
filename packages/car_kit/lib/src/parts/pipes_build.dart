/// The show exhausts of kit.dart ([Exhaust.custom]), built: four tips,
/// pipes along the sills, and the tall pipes of the kaido racers
/// (takeyari, "bamboo spears") in their forms. As the small extras
/// (extras_build.dart), they are laid round the car as it is really
/// built (the shell and what is fitted on it, probed from behind, the
/// side and above), so one builder serves every body, and a pipe stands
/// clear of a bumper, a flare or a roof rack whatever is chosen.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'engine_build.dart' show exhaustInlet, tailPipeAt;
import 'extras_build.dart' show ShellProbe;
import 'kit.dart';
import 'kit_build.dart' show KitSkin;

final _black = Fitted(Atlas.well), _iron = Fitted(Atlas.iron);
final _chrome = Fitted(Atlas.chrome);
const _accent = Fitted(Atlas.accent);
final _up = Vector3(0, 1, 0);

/// How far a tall pipe may stand behind the body's tail, and over its
/// roof.
const pipeBehind = 0.34, pipeOver = 0.5;

/// The pieces of [k]'s show exhaust on a body with [m] (none: a stock
/// or plain tip, kit_build.dart's). [shell]: the body as built;
/// [around]: what is fitted on it.
List<CarPiece> buildPipes(
  KitSpec k,
  PipeFinish finish,
  CarMounts m,
  KitSkin skin, {
  required List<CarPiece> shell,
  required List<CarPiece> around,
}) {
  if (!k.exhaust.custom) return const [];
  final b = _Pipes(k, finish, m, skin, shell, around);
  if (!b.ready) return const [];
  b.build();
  return b.out;
}

class _Pipes {
  _Pipes(this.k, this.finish, this.m, this.skin, this.shell, this.around);
  final KitSpec k;
  final PipeFinish finish;
  final CarMounts m;
  final KitSkin skin;
  final List<CarPiece> shell, around;
  final out = <CarPiece>[];

  late final _tail = tailPipeAt(m);
  bool get ready => _tail != null;
  Vector3 get at => _tail!.at;
  double get r => _tail!.r;

  /// The mount's side: -1 left, 1 right.
  late final double s = at.z < 0 ? -1 : 1;

  /// The shell's own panels, and with them everything fitted.
  late final _bare = [
    for (final p in shell)
      if (!(p.wheel || p.cabin || p.engine || p.extra || p.bay)) p,
  ];
  late final _all = [..._bare, ...around];
  late final _rear = ShellProbe(_all, 0, -1, fitted: true);
  late final _top = ShellProbe(_all, 1, 1, fitted: true);
  late final _roofTop = ShellProbe(shell, 1, 1);
  ShellProbe _side(double side, {bool bare = false}) => bare
      ? ShellProbe(shell, 2, side)
      : ShellProbe(_all, 2, side, fitted: true);

  /// The roof's height, its ends and the body's own tail.
  late final (double y, double x0, double x1) _roof = () {
    final roof = m.find(MountKind.roof);
    if (roof is PanelMount) {
      final xs = [for (final p in roof.outline) p.x];
      return (
        roof.outline.map((p) => p.y).reduce(math.max),
        xs.reduce(math.min),
        xs.reduce(math.max),
      );
    }
    return (1.3, -0.6, 0.3);
  }();
  double get roofY => _roof.$1;

  final _f = Facets(page: pageTexels.toDouble());

  /// The pipes' wall: bright steel blued by the heat toward the mouth
  /// at [mouth], the accent colour, or black.
  Cover _wall(Vector3 mouth) => switch (finish) {
    PipeFinish.chrome => Mapped(
      (q) => Atlas.heat.at(0.5, ((q - mouth).length / 0.3).clamp(0.0, 1.0)),
    ),
    PipeFinish.painted => _accent,
    PipeFinish.black => _iron,
  };

  /// The pipes' wall away from the mouth.
  Cover get _body => switch (finish) {
    PipeFinish.chrome => _chrome,
    PipeFinish.painted => _accent,
    PipeFinish.black => _iron,
  };

  /// A round pipe through [path] (any way in space), [n]-sided, mitred
  /// at its bends. Its mouth, at the last point, is cut at a slant
  /// ([slash]: how far its long side, toward [long], stands past the
  /// short one) and dark inside; [mouth] false: a closed end.
  void _pipe(
    List<Vector3> way,
    double pr, {
    int n = 6,
    double slash = 0,
    Vector3? long,
    bool mouth = true,
    bool lip = true,
    bool capStart = false,
    Cover? wall,
  }) {
    // (The heat's colours are on the last of it only: a ring is set
    // there for them to end at.)
    final path = [...way];
    const hot = 0.3;
    final tinted = wall == null && mouth;
    if (tinted) {
      final a = path[path.length - 2], b = path.last;
      if ((b - a).length > hot + 0.04) {
        path.insert(path.length - 1, b + (a - b).normalized() * hot);
      }
    }
    final cover = wall ?? (tinted ? _wall(path.last) : _body);
    Vector3 dir(int i) => (path[i + 1] - path[i]).normalized();
    var t = dir(0);
    var u = t.cross(Vector3(0, 0, 1));
    if (u.length < 1e-3) u = t.cross(Vector3(1, 0, 0));
    u = u.normalized();
    final v = t.cross(u).normalized();
    var offs = [
      for (var i = 0; i < n; i++)
        u * (pr * math.cos((i + 0.5) * 2 * math.pi / n)) +
            v * (pr * math.sin((i + 0.5) * 2 * math.pi / n)),
    ];
    final rings = <List<Vector3>>[
      [for (final o in offs) path[0] + o],
    ];
    for (var i = 1; i < path.length; i++) {
      if (i == path.length - 1) {
        var l = long ?? _up;
        l = l - t * l.dot(t);
        l = l.length < 1e-6 ? Vector3.zero() : l.normalized();
        rings.add([
          for (final o in offs)
            path[i] + o + t * (slash * 0.5 * (o.dot(l) / pr)),
        ]);
      } else {
        final tout = dir(i);
        var nb = t + tout;
        nb = nb.length < 1e-6 ? t : nb.normalized();
        final ring = <Vector3>[], next = <Vector3>[];
        // (A mitre: each side carried on to the plane between the two
        // runs; never further than a sharp point four radii long.)
        final cosHalf = math.max(t.dot(nb), 0.25);
        for (final o in offs) {
          final q = o + t * (-o.dot(nb) / cosHalf);
          ring.add(path[i] + q);
          var o2 = q - tout * q.dot(tout);
          o2 = o2.length < 1e-9 ? o : o2 * (pr / o2.length);
          next.add(o2);
        }
        rings.add(ring);
        offs = next;
        t = tout;
      }
    }
    final body = wall ?? _body;
    if (tinted && rings.length > 2) {
      _f.loft(rings.sublist(0, rings.length - 1), body, open: 'both');
      _f.loft(rings.sublist(rings.length - 2), cover, open: 'both');
    } else {
      _f.loft(rings, cover, open: 'both');
    }
    if (capStart) _f.face(rings.first, body, toward: -dir(0));
    final end = rings.last;
    if (!mouth) {
      _f.face(end, cover, toward: t);
      return;
    }
    // (A thin pipe's mouth: dark, no rolled edge.)
    if (!lip) {
      _f.face(end, _black, toward: t);
      return;
    }
    final c = end.fold(Vector3.zero(), (a, b) => a + b) / n.toDouble();
    final inner = [for (final p in end) c + (p - c) * 0.74];
    final deep = [for (final p in inner) p - t * 0.03];
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      _f.face([end[i], end[j], inner[j], inner[i]], cover, toward: t);
      final mid = (inner[i] + inner[j]) / 2.0;
      _f.face([inner[i], inner[j], deep[j], deep[i]], _black, toward: c - mid);
    }
    _f.face(deep, _black, toward: t);
  }

  /// The furthest back anything stands between [y0] and [y1] up, about
  /// [z] across (the body's box where nothing is there).
  double _back(double z, double y0, double y1) {
    var x = at.x;
    for (var y = y0; y <= y1 + 1e-6; y += 0.05) {
      for (final dz in [-0.05, 0.0, 0.05]) {
        final v = _rear.at(y, z + dz);
        if (v != null && v < x) x = v;
      }
    }
    return x;
  }

  /// The body's own tail: its furthest point back.
  late final double _tailX = () {
    var x = at.x;
    for (final p in shell) {
      if (p.wheel || p.cabin || p.engine || p.ground || p.extra) continue;
      final q = p.mesh.positions;
      for (var i = 0; i + 2 < q.length; i += 3) {
        x = math.min(x, q[i] + p.position.x);
      }
    }
    return x;
  }();

  void build() {
    switch (k.exhaust) {
      case Exhaust.quad:
        _quad();
      case Exhaust.sidePipes:
        _sidePipes();
      case Exhaust.takeyari:
        _spears(top: roofY + 0.3, rake: 0.3, slash: 0.07);
      case Exhaust.takeyariTall:
        _spears(top: roofY + pipeOver, rake: 0.03, slash: 0.035);
      case Exhaust.takeyariCross:
        _cross();
      case Exhaust.takeyariRoof:
        _overRoof();
      case Exhaust.takeyariZigzag:
        _zigzag();
      case Exhaust.takeyariOrgan:
        _organ();
      case Exhaust.takeyariSingle:
        _single();
      default:
        return;
    }
    if (_f.isEmpty) return;
    _f.byNormal = skin.byNormal;
    out.add(CarPiece('exhaust', _f.build(), extra: true));
  }

  // --- Four tips -----------------------------------------------------------

  void _quad() {
    final d = _tail!.way;
    final across = d.cross(_up).normalized();
    for (final side in [1.0, -1.0]) {
      final c0 = Vector3(at.x, at.y, at.z * side);
      for (final o in [1.0, -1.0]) {
        final c = c0 + across * (o * (r * 1.05 + 0.004));
        _pipe(
          [c - d * 0.16, c + d * 0.045],
          r * 1.05,
          wall: _body,
          capStart: side < 0,
        );
      }
    }
  }

  // --- Pipes along the sills ----------------------------------------------

  void _sidePipes() {
    const pr = 0.03;
    final inlet = exhaustInlet(k, m, modelled: skin.modelled);
    for (final side in CarSide.values) {
      final sill = m.find(MountKind.sill, side);
      if (sill is! LineMount) continue;
      final l0 = sill.line.first, l1 = sill.line.last;
      final along = (l1 - l0).normalized();
      final len = (l1 - l0).length;
      final o = sill.outward.normalized();
      final y = sill.groundHeight + 0.014;
      // How far out the sill, or a skirt on it, comes along the run.
      final probe = _side(side.sign);
      var zOut = l0.z.abs();
      for (var t = 0.1; t <= len - 0.1; t += 0.08) {
        final x = (l0 + along * t).x;
        for (final dy in [-0.8 * pr, 0.0, pr, pr + 0.03]) {
          final z = probe.at(x, y + dy);
          if (z != null) zOut = math.max(zOut, z.abs());
        }
      }
      final zc = zOut + pr + 0.008;
      Vector3 p(double t, [double out = 0, double up = 0]) =>
          Vector3((l0 + along * t).x, y + up, side.sign * (zc + out));
      final t0 = 0.1, t1 = len - 0.16;
      final mouth = p(t1) + o * 0.05;
      // Along the sill from behind the front wheel, its front end
      // closed, its mouth turned out ahead of the rear wheel.
      _pipe(
        [p(t0), p(t1 - 0.08), mouth],
        pr,
        slash: 0.045,
        long: along,
        capStart: true,
      );
      // Its clamps: a band round it, against the sill.
      for (final t in [0.22, 0.5, 0.78]) {
        final c = p(t0 + (t1 - t0 - 0.08) * t);
        final ring = [
          for (final dx in [-0.011, 0.011])
            [
              for (var i = 0; i < 6; i++)
                c +
                    Vector3(
                      dx,
                      (pr + 0.005) * math.sin((i + 0.5) * math.pi / 3),
                      (pr + 0.005) * math.cos((i + 0.5) * math.pi / 3),
                    ),
            ],
        ];
        _f.loft(ring, _iron, open: 'both');
      }
      // The run from the engine comes out under the sill on its side,
      // and on under the pipe.
      if (inlet != null && inlet.$1.z.sign == side.sign) {
        final (from, way, _) = inlet;
        final reach = (zc - from.z.abs()) / math.max(way.z.abs(), 0.2);
        if (reach > 0.02) {
          // (Wide enough to stand clear of the run's end inside it.)
          _pipe([from, from + way * reach], 0.02, mouth: false);
        }
      }
    }
  }

  // --- Takeyari ------------------------------------------------------------

  /// Where a pipe coming out under the bumper about [z] across may turn
  /// up: clear behind everything up to [reach] over it.
  double _rise(double z, double pr, {double reach = 0.5}) =>
      _back(z, at.y - 0.02, at.y + reach) - pr - 0.014;

  /// One tall pipe: from under the bumper at [z] across, turned up at
  /// [xr], to [top] (its mouth).
  void _spear(
    double z,
    double xr,
    Vector3 top,
    double pr, {
    double slash = 0.05,
    Vector3? long,
    bool stub = false,
    Cover? wall,
  }) {
    final d = _tail!.way;
    final y = at.y;
    _pipe(
      [
        Vector3(at.x - d.x * (stub ? 0.1 : 0.16), y, z),
        Vector3(xr + 0.05, y, z),
        Vector3(xr, y + 0.05, z),
        top,
      ],
      pr,
      slash: slash,
      long: long ?? d,
      capStart: stub,
      wall: wall,
    );
  }

  /// Two pipes side by side, raked back by [rake] (how far back a metre
  /// up) as far as the room behind the tail lets them.
  void _spears({
    required double top,
    required double rake,
    required double slash,
  }) {
    const pr = 0.024;
    final xr = _rise(at.z, pr, reach: top - at.y);
    final h = top - (at.y + 0.05);
    final lean = math.min(rake, math.max(0.0, xr - (_tailX - pipeBehind)) / h);
    for (final o in [1.0, -1.0]) {
      final z = at.z + o * (pr + 0.004);
      _spear(z, xr, Vector3(xr - h * lean, top, z), pr, slash: slash);
    }
    // A band holds the two together, a third of the way up.
    final yb = at.y + 0.05 + h * 0.36, xb = xr - (yb - at.y - 0.05) * lean;
    _f.box(
      Vector3(xb - pr - 0.004, yb - 0.012, at.z - 2 * pr - 0.008),
      Vector3(xb + pr + 0.004, yb + 0.012, at.z + 2 * pr + 0.008),
      _iron,
    );
  }

  /// One straight pipe up from the tail's corner, past the roof, raked
  /// back a little as the room behind the tail lets it.
  void _single() {
    const pr = 0.03, rake = 0.06;
    final top = roofY + pipeOver;
    final xr = _rise(at.z, pr, reach: top - at.y);
    final h = top - (at.y + 0.05);
    final lean = math.min(rake, math.max(0.0, xr - (_tailX - pipeBehind)) / h);
    _spear(at.z, xr, Vector3(xr - h * lean, top, at.z), pr, slash: 0.04);
  }

  /// One pipe from each corner, crossing behind the tail.
  void _cross() {
    const pr = 0.026;
    final top = roofY + 0.22;
    final za = at.z.abs();
    var xr = math.min(
      _rise(at.z, pr, reach: 0.6),
      _rise(-at.z, pr, reach: 0.6),
    );
    // (Clear of the tail all the way across, where they lean over it.)
    for (var z = -za; z <= za; z += 0.1) {
      xr = math.min(xr, _back(z, at.y + 0.3, top) - pr - 0.014);
    }
    final h = top - (at.y + 0.05);
    final lean = math.min(0.1, math.max(0.0, xr - (_tailX - pipeBehind)) / h);
    for (final side in [1.0, -1.0]) {
      // (The second stands a pipe's width behind the first.)
      final x = side == s ? xr : xr - 2 * pr - 0.006;
      _spear(
        at.z.abs() * side,
        x,
        Vector3(x - h * lean, top, -side * za * 0.85),
        pr,
        slash: 0.06,
        long: _up,
        stub: side != s,
      );
    }
  }

  /// Four stepped pipes leaning out from each corner.
  void _organ() {
    const pr = 0.019, pitch = 0.043;
    final top = roofY + 0.3;
    final d = _tail!.way;
    for (final side in [1.0, -1.0]) {
      final zc = at.z.abs() * side;
      final xr = _rise(zc, pr + 0.012, reach: 0.4);
      final h = top - at.y;
      final lean = math.min(0.2, math.max(0.0, xr - (_tailX - pipeBehind)) / h);
      for (var i = 0; i < 4; i++) {
        final z = zc + side * (i - 1.5) * pitch;
        final l = h * (0.55 + 0.15 * i);
        final tip = Vector3(xr - l * lean, at.y + l, z + side * l * 0.2);
        _pipe(
          [Vector3(xr, at.y, z), tip],
          pr,
          n: 5,
          lip: false,
          slash: 0.04,
          long: Vector3(0, 0, side),
        );
      }
      // The block they stand in, and the pipe to it under the bumper.
      _f.box(
        Vector3(xr - 0.03, at.y - 0.028, zc - 2 * pitch - 0.004),
        Vector3(xr + 0.03, at.y + 0.03, zc + 2 * pitch + 0.004),
        _body,
        skip: const {'-y'},
      );
      // (The other corner's block hangs on the bumper: its pipe is
      // out of sight under the floor.)
      if (side != s) continue;
      _f.loft(
        [
          for (final x in [at.x - d.x * 0.16, xr + 0.03])
            [
              for (final (dy, dz) in [(-1, -1), (-1, 1), (1, 1), (1, -1)])
                Vector3(x, at.y + dy * r * 0.8, zc + dz * r * 0.8),
            ],
        ],
        _body,
        open: 'both',
      );
    }
  }

  /// Two pipes up the tail and forward over the roof, to past the
  /// windscreen's top, on two stays.
  void _overRoof() {
    const pr = 0.024, slope = 0.1;
    final (_, rx0, rx1) = _roof;
    final xr = _rise(at.z, pr, reach: 0.5);
    final x0 = xr + 0.06, xEnd = rx1 + 0.28;
    // The line they run on: over everything that is under them (every
    // face that reaches under the pair, a rack's thin rails too).
    var y0 = roofY + 0.07 + pr - slope * (rx0 - x0);
    final zl = at.z - 2 * pr - 0.02, zh = at.z + 2 * pr + 0.02;
    for (final p in _all) {
      if (p.ground || p.picture) continue;
      final q = p.mesh.positions, ix = p.mesh.indices;
      final o = p.position;
      for (var t = 0; t + 2 < ix.length; t += 3) {
        var xa = 1e9, xb = -1e9, za = 1e9, zb = -1e9, top = -1e9;
        for (var c = 0; c < 3; c++) {
          final v = ix[t + c] * 3;
          final x = q[v] + o.x, y = q[v + 1] + o.y, z = q[v + 2] + o.z;
          xa = math.min(xa, x);
          xb = math.max(xb, x);
          za = math.min(za, z);
          zb = math.max(zb, z);
          top = math.max(top, y);
        }
        if (zb < zl || za > zh || xb < x0 || xa > xEnd) continue;
        // (Where it is highest it may be anywhere along its length:
        // taken at its back end, the line's lowest over it.)
        final x = math.max(xa, x0);
        y0 = math.max(y0, top + 0.04 + pr - slope * (x - x0));
      }
    }
    double line(double x) => y0 + slope * (x - x0);
    final d = _tail!.way;
    for (final o in [1.0, -1.0]) {
      final z = at.z + o * (pr + 0.004);
      _pipe(
        [
          Vector3(at.x - d.x * 0.16, at.y, z),
          Vector3(xr + 0.05, at.y, z),
          Vector3(xr, at.y + 0.05, z),
          Vector3(xr, line(x0) - 0.06, z),
          Vector3(x0, line(x0), z),
          Vector3(xEnd, line(xEnd), z),
        ],
        pr,
        slash: 0.07,
        long: _up,
      );
    }
    // The stays: on the bare roof, where nothing fitted is in the way.
    for (final x in [rx0 + 0.12, rx1 - 0.12]) {
      final foot = _roofTop.at(x, at.z), all = _top.at(x, at.z);
      if (foot == null || all == null || all > foot + 0.01) continue;
      final yp = line(x);
      if (yp - pr - foot < 0.02 || yp - foot > 0.7) continue;
      _f.box(
        Vector3(x - 0.008, foot + flushGap, at.z - pr - 0.012),
        Vector3(x + 0.008, yp - pr * 0.5, at.z + pr + 0.012),
        _iron,
        skip: const {'-y'},
      );
    }
    // A band behind the tail.
    final yb = at.y + 0.05 + (line(x0) - at.y) * 0.4;
    _f.box(
      Vector3(xr - pr - 0.004, yb - 0.012, at.z - 2 * pr - 0.008),
      Vector3(xr + pr + 0.004, yb + 0.012, at.z + 2 * pr + 0.008),
      _iron,
    );
  }

  /// One pipe up the rear corner like a bolt of lightning.
  void _zigzag() {
    const pr = 0.027;
    final inlet = exhaustInlet(k, m, modelled: skin.modelled);
    if (inlet == null) return;
    final (from, _, _) = inlet;
    ArchMount? arch;
    for (final a in m.arches) {
      if (a.axle == Axle.rear && a.side.sign == s) arch = a;
    }
    if (arch == null) return;
    final x0 = from.x, yb = from.y;
    final y1 = arch.hub.y + arch.archRadius + 0.14;
    final top = roofY + 0.42;
    final h = top - y1;
    // The bolt's points: forward and up, back, forward and up, and a
    // last stroke back to its tip.
    final bolt = [
      (0.0, 0.0),
      (0.44, 0.3),
      (0.04, 0.4),
      (0.4, 0.78),
      (0.12, 1.0),
    ];
    // Outside everything it passes: the body, what is on it, the wheel.
    final probe = _side(s);
    var zOut = arch.hub.z.abs() + arch.maxWheelWidth / 2;
    for (var i = 0; i + 1 < bolt.length; i++) {
      for (var t = 0.0; t <= 1.0; t += 0.125) {
        final x = x0 + bolt[i].$1 + (bolt[i + 1].$1 - bolt[i].$1) * t;
        final y = y1 + h * (bolt[i].$2 + (bolt[i + 1].$2 - bolt[i].$2) * t);
        final z = probe.at(x, y);
        if (z != null) zOut = math.max(zOut, z.abs());
      }
    }
    for (var y = yb; y <= y1; y += 0.06) {
      final z = probe.at(x0, y);
      if (z != null) zOut = math.max(zOut, z.abs());
    }
    final zp = s * (zOut + pr + 0.014);
    final pts = [for (final (dx, f) in bolt) Vector3(x0 + dx, y1 + h * f, zp)];
    _pipe(
      [
        from,
        Vector3(x0, yb, zp - s * 0.05),
        Vector3(x0, yb + 0.05, zp),
        ...pts,
      ],
      pr,
      slash: 0.08,
      long: Vector3(-1, 0, 0),
    );
    // Its stays to the body, where the body is near behind it.
    final bare = _side(s, bare: true);
    for (final i in [1, 3]) {
      final c = pts[i] + (pts[i + 1] - pts[i]) * 0.12;
      final z = bare.at(c.x, c.y);
      if (z == null || (zp - z).abs() > 0.3) continue;
      final a = z + s * flushGap, b = zp - s * pr * 0.5;
      _f.box(
        Vector3(c.x - 0.02, c.y - 0.009, math.min(a, b)),
        Vector3(c.x + 0.02, c.y + 0.009, math.max(a, b)),
        _iron,
        skip: const {'-z', '+z'},
      );
    }
  }
}

/// What [k]'s exhaust does not go well with on a body with [m] (codes
/// for a game to read; nothing is refused).
List<Map<String, String>> pipeMarkers(KitSpec k, CarMounts m) {
  final e = k.exhaust;
  if (!e.custom) return const [];
  final sliding = m
      .of(MountKind.door)
      .whereType<DoorMount>()
      .any((d) => d.door == DoorKind.sliding);
  final tailgate = m.find(MountKind.hatch) != null;
  return [
    if (e == Exhaust.takeyariZigzag && sliding)
      {
        'code': 'pipeBesideSlidingDoor',
        'level': 'yellow',
        'text':
            'the lightning pipe stands off the rear corner where the '
            'sliding door comes back: slide the door only part of the way',
      },
    if (e.tall && e != Exhaust.takeyariZigzag && tailgate)
      {
        'code': 'pipesBehindTailgate',
        'level': 'yellow',
        'text':
            'the tall pipes stand behind the tail: the tailgate or hatch '
            'opens against them',
      },
  ];
}
