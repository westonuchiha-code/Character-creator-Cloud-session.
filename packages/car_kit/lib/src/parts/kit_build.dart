/// The kits, built: every part is made from the body's mounts alone (the
/// bumper's own section, the lamp sockets, the grille's opening, the
/// exhaust's cut-out), so one builder serves every body. Lamps sit back
/// in their sockets behind a bezel and a bowl; a body with no real
/// sockets (a grey box) gets them as housings standing on its face.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'engine.dart' show UnderPlan;
import 'engine_build.dart' show tailPipeAt;
import 'kit.dart';

part 'kit_retro.dart';
part 'kit_faces.dart';

/// How the kit's painted parts are skinned on a body.
class KitSkin {
  const KitSkin({
    required this.modelled,
    required this.byNormal,
    required this.plain,
  });

  /// A grey box: its page holds its grey in the jamb's swatch.
  static final grey = KitSkin(
    modelled: false,
    byNormal: (_) =>
        (_) => Atlas.jamb.mid,
    plain: Fitted(Atlas.jamb),
  );

  /// The body's panels are modelled: its lamp sockets and grille slot
  /// are real, and the kit builds its bumpers.
  final bool modelled;

  /// The body's paint for a face by the way it faces (a bumper's skin).
  final UvMap Function(Vector3 normal) byNormal;

  /// Plain body paint, for a small painted part (an eyelid).
  final Cover plain;
}

/// The kit [k] on a body with the mounts [m]: its pieces, in car space.
List<CarPiece> buildKit(
  KitSpec k,
  CarMounts m,
  KitSkin skin, {
  bool exhaust = true,
}) => (_Kit(k, m, skin)..all(exhaust: exhaust)).finish();

final _trim = Fitted(Atlas.trim), _black = Fitted(Atlas.well);
final _chrome = Fitted(Atlas.chrome), _iron = Fitted(Atlas.iron);
final _alloy = Fitted(Atlas.alloy);
const _accent = Fitted(Atlas.accent), _tread = Fitted(Atlas.tread8);

/// A tube's section: [n] sides, a flat one each way across.
List<(double, double)> _round(double r, int n) => [
  for (var i = 0; i < n; i++)
    (
      r * math.cos((i + 0.5) * 2 * math.pi / n),
      r * math.sin((i + 0.5) * 2 * math.pi / n),
    ),
];

final _none = Mapped((_) => (0.0, 0.0));
final _up = Vector3(0, 1, 0);

/// A lamp lens's tint: nearly colourless.
const lensTint = carLensTint;

/// A yellow film's and a smoked lens's tints.
const yellowFilm = 0xFFFFD030, smokedLens = 0xFF5C5258;

/// Where a diffuser's fins stand across the bumper's flat face (1 its
/// edge).
const diffuserFins = [-0.52, -0.2, 0.2, 0.52];

/// How far the long tail reaches back past the rear bumper, and how
/// tall its fins stand over the bumper's top (metres).
const longTailReach = 0.32, longTailFin = 0.55;

/// Where a centre exhaust's two pairs of tips are across the rear
/// bumper (of its half width): between a diffuser's fins.
const centrePairs = 0.36;

/// How far a kit bumper stands off a body that draws its own.
const _shell = 0.008;

/// How the skins that lie on the nose sort (a whole front's panels, the
/// lamps on them): as if half a metre before it, so that where the
/// body's own pieces behind the nose order each other in a circle, the
/// circle is broken among them and not at the skin lying on the nose.
final _onNose = Vector3(0.5, 0, 0);

/// A flat place on the body: [o] on its surface, [a] across (outboard on
/// a side mount), [u] up along the surface (it may lean), [n] out of it.
class _Frame {
  _Frame(this.o, this.a, this.u, this.n);

  factory _Frame.of(OpeningMount m) =>
      _Frame.facing(m.centre, m.facing, lean: m.lean, side: m.side.sign);

  factory _Frame.facing(
    Vector3 o,
    Vector3 facing, {
    double lean = 0,
    double side = 0,
  }) {
    final n = facing.normalized();
    var a = _up.cross(n).normalized();
    if (a.z * (side == 0 ? 1 : side) < 0) a = -a;
    return _Frame(o, a, _up + n * lean, n);
  }

  final Vector3 o, a, u, n;

  Vector3 at(double x, double y, [double z = 0]) => o + a * x + u * y + n * z;

  /// Where [p] is across and up.
  (double, double) of(Vector3 p) => ((p - o).dot(a), p.y - o.y);
}

/// One height of a bumper being built: [cover] skins the strip above it
/// (null: the body's paint).
class _Sec {
  _Sec(this.y, this.out, this.half, this.end, [this.cover]);
  final double y, out, half;
  final Vector3 end;
  final Cover? cover;

  _Sec moved(double by) => _Sec(y, out + by, half, end, cover);
}

/// A bumper's section and the way it faces.
class _Bumper {
  _Bumper(this.mount)
    : stock = [for (final s in mount.sections) _Sec(s.y, s.out, s.half, s.end)],
      sx = mount.outward.x < 0 ? -1.0 : 1.0,
      hungFrom = null;

  _Bumper._hung(this.mount, this.stock, this.sx, this.hungFrom);

  /// This bumper as a steel one that needs a face [tall] high (pockets,
  /// a winch): on a body whose bumper is shorter, it hangs below the
  /// body's line (as steel bumpers on small four-wheel drives do), its
  /// face flat from its new bottom to the stock top half; else itself.
  _Bumper hung(double tall) {
    if (mount.own || h + 1e-9 >= tall) return this;
    final low = y1 - tall, mid = at(0.5);
    return _Bumper._hung(
      mount,
      [
        _Sec(low, outMax, mid.half, Vector3(mid.end.x, low, mid.end.z)),
        for (final s in stock)
          if (s.y > y0 + 0.6 * h) s,
      ],
      sx,
      y0,
    );
  }

  final BumperMount mount;
  final List<_Sec> stock;

  /// The body's own bottom line, where this bumper hangs below it (null:
  /// it does not).
  final double? hungFrom;

  /// 1 at the front, -1 at the back.
  final double sx;

  double get y0 => stock.first.y;
  double get y1 => stock.last.y;
  double get h => y1 - y0;
  double get outMax => stock.map((s) => s.out).reduce(math.max);
  double get halfMax => stock.map((s) => s.half).reduce(math.max);

  /// The stock section at [v] of the way up (0 the bottom, 1 the top).
  _Sec at(double v, [Cover? cover]) => _sectionAt(stock, y0 + v * h, cover);

  Vector3 p(double out, double y, double z) => Vector3(sx * out, y, z);
}

/// [secs] at the height [y].
_Sec _sectionAt(List<_Sec> secs, double y, [Cover? cover]) {
  if (y <= secs.first.y) {
    final s = secs.first;
    return _Sec(y, s.out, s.half, s.end, cover);
  }
  for (var i = 0; i + 1 < secs.length; i++) {
    final a = secs[i], b = secs[i + 1];
    if (y > b.y || b.y - a.y < 1e-9) continue;
    final t = (y - a.y) / (b.y - a.y);
    return _Sec(
      y,
      a.out + (b.out - a.out) * t,
      a.half + (b.half - a.half) * t,
      a.end + (b.end - a.end) * t,
      cover,
    );
  }
  final s = secs.last;
  return _Sec(y, s.out, s.half, s.end, cover);
}

/// A lamp's hole in a plate: [n] sides (8: round, 4: a rectangle).
class _Hole {
  const _Hole(this.cx, this.cy, this.rx, this.ry, this.n, this.tile);
  final double cx, cy, rx, ry;
  final int n;

  /// The lens's picture.
  final Tex tile;

  List<(double, double)> ring([double k = 1]) => n == 4
      ? [
          (cx + rx * k, cy + ry * k),
          (cx - rx * k, cy + ry * k),
          (cx - rx * k, cy - ry * k),
          (cx + rx * k, cy - ry * k),
        ]
      : [
          for (var i = 0; i < n; i++)
            (
              cx +
                  rx *
                      k *
                      math.cos((i + 0.5) * 2 * math.pi / n) /
                      math.cos(math.pi / n),
              cy +
                  ry *
                      k *
                      math.sin((i + 0.5) * 2 * math.pi / n) /
                      math.cos(math.pi / n),
            ),
        ];
}

Tex _sub(Tex t, double x, double y, double w, double h) =>
    Tex(t.x + x, t.y + y, w, h);

class _Kit {
  _Kit(this.k, this.m, this.skin);
  final KitSpec k;
  final CarMounts m;
  final KitSkin skin;

  final _facets = <String, Facets>{};
  final _extra = <String>{}, _paint = <String>{};
  final _clear = <String, int>{};
  final _moves = <String, String>{};

  /// [mover]: the part that opens it turns with. [onNose]: it lies on the
  /// nose (it sorts before the nose's own panels: [_onNose]).
  Facets f(
    String name, {
    bool extra = false,
    bool paint = false,
    int? clear,
    String? mover,
    bool onNose = false,
  }) {
    if (onNose) f(name).sortBy = _onNose;
    if (mover != null) _moves[name] = mover;
    if (extra) _extra.add(name);
    if (paint) _paint.add(name);
    if (clear != null) _clear[name] = clear;
    return _facets[name] ??= Facets(page: pageTexels.toDouble())
      ..byNormal = skin.byNormal;
  }

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty)
        CarPiece(
          e.key,
          e.value.build(),
          extra: _extra.contains(e.key),
          glass: _clear.containsKey(e.key),
          tint: _clear[e.key],
          paint: _paint.contains(e.key),
          mover: _moves[e.key],
        ),
  ];

  bool get modelled => skin.modelled;

  /// [exhaust]: the car has a tail pipe (an electric one has none).
  void all({bool exhaust = true}) {
    front();
    grille();
    lamps(head: true);
    lamps(head: false);
    rear();
    if (exhaust) this.exhaust();
  }

  // --- Sweeps -----------------------------------------------------------

  /// [path] with points added so that no stretch is over [most] long, and
  /// none given twice.
  static List<Vector3> _cut(List<Vector3> path, [double most = 0.32]) {
    final out = <Vector3>[];
    for (final p in path) {
      if (out.isNotEmpty) {
        final d = (p - out.last).length;
        if (d < 1e-5) continue;
        final n = (d / most).ceil();
        final from = out.last;
        for (var i = 1; i < n; i++) {
          out.add(from + (p - from) * (i / n));
        }
      }
      out.add(p);
    }
    return out;
  }

  /// The section [profile] carried along [path], mitred at its corners.
  /// The path lies in the plane across [ref]; a profile point is (across
  /// the path: along tangent x [ref]; along [ref]).
  static List<List<Vector3>> _rings(
    List<Vector3> path,
    Vector3 ref,
    List<(double, double)> profile, {
    bool closed = false,
  }) {
    final n = path.length;
    Vector3 dir(int i) => (path[(i + 1) % n] - path[i % n]).normalized();
    final rings = <List<Vector3>>[];
    for (var i = 0; i < n; i++) {
      final tin = (closed || i > 0) ? dir(i - 1 + n) : dir(i);
      final tout = (closed || i + 1 < n) ? dir(i) : tin;
      var t = tin + tout;
      t = t.length < 1e-6 ? tout : t.normalized();
      final side = t.cross(ref).normalized();
      final was = tin.cross(ref).normalized();
      final k = 1 / math.max(0.3, side.dot(was));
      rings.add([
        for (final (a, b) in profile) path[i] + side * (a * k) + ref * b,
      ]);
    }
    if (closed) rings.add(rings.first);
    return rings;
  }

  void sweep(
    Facets f,
    List<Vector3> path,
    Vector3 ref,
    List<(double, double)> profile,
    Cover cover, {
    bool closed = false,
    Cover? cap,
    double most = 0.32,
  }) {
    final cutPath = closed ? path : _cut(path, most);
    if (cutPath.length < 2) return;
    f.loft(
      _rings(cutPath, ref, profile, closed: closed),
      cover,
      cap: cap,
      open: closed ? 'both' : '',
    );
  }

  static List<(double, double)> _rect(
    double a0,
    double a1,
    double b0,
    double b1,
  ) => [(a0, b0), (a1, b0), (a1, b1), (a0, b1)];

  // --- Bumpers ----------------------------------------------------------

  /// The bumper [secs] as strips: the flat face (cut in [cols] columns a
  /// side) and the corners round to the body's sides. [skipFlat]: strips
  /// whose flat face is built elsewhere (with pockets).
  void strips(
    Facets f,
    _Bumper b,
    List<_Sec> secs, {
    int cols = 2,
    Set<int> skipFlat = const {},
  }) {
    for (var i = 0; i + 1 < secs.length; i++) {
      final s0 = secs[i], s1 = secs[i + 1];
      // Out of the face: across the strip's own slope.
      final toward = Vector3(
        b.sx * (s1.y - s0.y + 1e-4),
        -(s1.out - s0.out),
        0,
      );
      for (final side in [1.0, -1.0]) {
        Vector3 p(_Sec s, double t) => b.p(s.out, s.y, side * s.half * t);
        if (!skipFlat.contains(i)) {
          for (var c = 0; c < cols; c++) {
            f.face(
              [
                p(s0, c / cols),
                p(s0, (c + 1) / cols),
                p(s1, (c + 1) / cols),
                p(s1, c / cols),
              ],
              s0.cover,
              toward: toward,
            );
          }
        }
        Vector3 e(_Sec s) => Vector3(s.end.x, s.end.y, side * s.end.z);
        f.bent(
          p(s0, 1),
          e(s0),
          e(s1),
          p(s1, 1),
          s0.cover,
          toward: toward + Vector3(0, 0, side * toward.length),
        );
      }
    }
  }

  /// Where the fog lamps stand: a frame each side, how big a lamp may be
  /// there (half sizes), and how deep a pocket it stands in.
  final _fogSeats = <(_Frame, double, double)>[];

  /// Where the pods' bar stands: its middle, on the bumper's top.
  Vector3? _podSeat;

  /// The bumper's face as the tow hook finds it.
  List<_Sec> _frontFace = const [];

  /// Under a bumper hung below the body's line: its underside, from the
  /// face's bottom edge back to its corners, and a plate up behind it to
  /// the body, so it is a solid steel box seen from below or the side.
  void _hangCap(Facets f, _Bumper b, List<_Sec> face) {
    final top = b.hungFrom;
    if (top == null) return;
    final s = face.first, y = s.y;
    Vector3 e(double side) => Vector3(s.end.x, y, side * s.end.z);
    f.face(
      [b.p(s.out, y, -s.half), e(-1), e(1), b.p(s.out, y, s.half)],
      s.cover,
      toward: Vector3(0, -1, 0),
    );
    f.face(
      [
        e(-1),
        Vector3(s.end.x, top, -s.end.z),
        Vector3(s.end.x, top, s.end.z),
        e(1),
      ],
      s.cover,
      toward: Vector3(-b.sx, 0, 0),
    );
  }

  void front() {
    final mount = m.find(MountKind.bumperF);
    if (mount is! BumperMount) return;
    final b = switch (k.bumperF) {
      FrontBumper.rally || FrontBumper.winch => _Bumper(mount).hung(tallBumper),
      _ => _Bumper(mount),
    };
    final own = mount.own;
    final off = own ? _shell : 0.0;
    final h = b.h, y0 = b.y0, y1 = b.y1;
    final nose = f('bumper.front.nose', paint: true);
    // The stock section, closed back onto a body that has its own.
    List<_Sec> shell(List<_Sec> secs) => own
        ? [
            for (final (i, s) in secs.indexed)
              _Sec(
                i == secs.length - 1 ? s.y - 0.005 : s.y,
                s.out + off,
                s.half,
                s.end,
                s.cover,
              ),
            _Sec(secs.last.y, secs.last.out, secs.last.half, secs.last.end),
          ]
        : secs;
    var face = b.stock;
    var fogV = 0.445, fogA = 0.655;
    switch (k.bumperF) {
      case FrontBumper.stock ||
          FrontBumper.lip ||
          FrontBumper.bullBar ||
          FrontBumper.pushBar:
        if (!own) strips(nose, b, face);
      case FrontBumper.micro:
        // The nose flat (nothing proud of the body's line above it), a
        // tiny bar across its foot, short of its corners.
        if (!own) {
          final line = b.stock.last.out;
          face = [
            for (final s in b.stock)
              _Sec(s.y, math.min(s.out, line), s.half, s.end, s.cover),
          ];
          strips(nose, b, face);
        }
        // (Photo 102: a small rounded band in the body's colour across
        // the foot, a dark lip under it; short of the corners.)
        final bar = f('bumper.front.micro', paint: true);
        final yb = y0 + 0.3 * h, hh = math.min(0.032, 0.2 * h);
        final at = _sectionAt(face, yb);
        final o = at.out + off + flushGap, hz = 0.86 * at.half;
        final lip = math.min(0.03, yb - hh - y0 - 0.004);
        // (Either side of the number plate where it is in the way.)
        final plate = m.find(MountKind.plateF);
        final spans = <(double, double)>[(-hz, hz)];
        if (plate is OpeningMount &&
            (plate.centre.y - yb).abs() <
                plate.height / 2 + hh + math.max(lip, 0) + 0.004) {
          final gap = plate.width / 2 + 0.015;
          spans
            ..clear()
            ..addAll([(-hz, -gap), (gap, hz)]);
        }
        for (final (za, zb) in spans) {
          if (zb - za < 0.04) continue;
          // A rounded band: the face proud, its top and foot set back.
          final ends = [za, zb];
          List<Vector3> sec(double z) => [
            b.p(o, yb - hh, z),
            b.p(o + 0.026, yb - 0.55 * hh, z),
            b.p(o + 0.034, yb, z),
            b.p(o + 0.026, yb + 0.55 * hh, z),
            b.p(o, yb + hh, z),
          ];
          final a0 = sec(ends[0]), a1 = sec(ends[1]);
          final axis = b.p(o - 0.01, yb, 0);
          for (var i = 0; i + 1 < a0.length; i++) {
            final mid = (a0[i] + a0[i + 1]) / 2;
            bar.quad(
              a0[i],
              a1[i],
              a1[i + 1],
              a0[i + 1],
              skin.plain,
              toward: Vector3(mid.x - axis.x, mid.y - axis.y, 0),
            );
          }
          for (final (ring, z) in [(a0, ends[0]), (a1, ends[1])]) {
            bar.face(ring, skin.plain, toward: Vector3(0, 0, z.sign));
          }
          if (lip > 0.008) {
            final c0 = b.p(o, yb - hh - lip, za);
            final c1 = b.p(o + 0.014, yb - hh, zb);
            bar.box(
              Vector3(math.min(c0.x, c1.x), c0.y, c0.z),
              Vector3(math.max(c0.x, c1.x), c1.y, c1.z),
              _trim,
              skip: {b.sx > 0 ? '-x' : '+x', '+y'},
            );
          }
        }
      case FrontBumper.aero:
        // A jaw under the plate, its chin lower and further forward.
        final jaw = b.outMax + 0.022;
        face = shell([
          _Sec(
            y0 - 0.05,
            b.stock.first.out + 0.05,
            b.stock.first.half + 0.02,
            b.stock.first.end,
          ),
          _Sec(y0 - 0.022, jaw, b.at(0.1).half, b.stock.first.end),
          _Sec(y0 + 0.26 * h, jaw, b.at(0.26).half, b.at(0.26).end),
          b.at(0.3),
          for (final s in b.stock)
            if (s.y > y0 + 0.31 * h) s,
        ]);
        strips(nose, b, face);
        fogV = 0.48;
      case FrontBumper.rally:
        face = shell([
          _Sec(
            y0,
            own
                ? b.stock.first.out
                : math.min(b.stock.first.out + 0.03, b.outMax - 0.02),
            b.stock.first.half,
            b.stock.first.end,
          ),
          for (final s in b.stock.skip(1)) s,
        ]);
        // Its tallest strip holds the pockets.
        var tall = 0;
        for (var i = 0; i + 1 < face.length; i++) {
          if (face[i + 1].y - face[i].y >
              face[tall + 1].y - face[tall].y + 1e-9) {
            tall = i;
          }
        }
        strips(nose, b, face, skipFlat: {tall});
        // (On a body with its own bumper they are only as deep as the
        // skin: nothing sinks into the body.)
        _pockets(
          nose,
          b,
          face[tall],
          face[tall + 1],
          depth: own ? off - 0.003 : 0.05,
        );
      case FrontBumper.wideMouth:
        // A deep jaw, flat-faced from its chin to over half the way up:
        // the mouth and the core in it are its art.
        final jaw = b.outMax + 0.02;
        face = shell([
          _Sec(
            y0 - 0.045,
            b.stock.first.out + 0.035,
            b.stock.first.half + 0.012,
            b.stock.first.end,
          ),
          _Sec(y0 - 0.02, jaw, b.at(0.1).half, b.stock.first.end),
          _Sec(y0 + 0.52 * h, jaw, b.at(0.52).half, b.at(0.52).end),
          b.at(0.58),
          for (final s in b.stock)
            if (s.y > y0 + 0.59 * h) s,
        ]);
        strips(nose, b, face);
        fogV = 0.72;
      case FrontBumper.steelBar || FrontBumper.overrider:
        // A plain valance set back, a chromed girder before it on two
        // brackets: flat-faced, its edges turned back, its ends capped.
        // (The chrome blade: slimmer, two overriders standing on it.)
        final blade = k.bumperF == FrontBumper.overrider;
        final hb = blade ? 0.036 : 0.05;
        const deep = 0.055;
        final back = b.outMax - 0.095;
        if (!own) {
          face = [
            _Sec(
              y0,
              math.min(b.stock.first.out, back),
              b.stock.first.half,
              b.stock.first.end,
            ),
            _Sec(y1 - 0.02, back, b.at(0.94).half, b.at(0.94).end),
            _Sec(
              y1,
              math.min(b.stock.last.out, b.outMax - 0.03),
              b.stock.last.half,
              b.stock.last.end,
            ),
          ];
          strips(nose, b, face);
        }
        final yc = y0 + 0.58 * h, s = b.at(0.58);
        final corner = b.p(s.out, yc, s.half);
        final wrap = corner + (Vector3(s.end.x, yc, s.end.z) - corner) * 0.25;
        Vector3 mz(Vector3 v) => Vector3(v.x, v.y, -v.z);
        // (Its face where the stock bumper's was: just behind the plate;
        // on a body with its own bumper, standing on that.)
        final a0 = own ? deep + 0.004 : 0.0;
        final shine = Mapped(
          (p) => Atlas.bar.at(0.5, (yc + hb - p.y) / (2 * hb)),
        );
        // (Its ends turn back round the corners, unless so short a turn
        // is sharper than the bar is deep: it would twist.)
        final along = (mz(corner) - corner).normalized();
        final last = corner - wrap;
        final bend = math.acos((last.normalized().dot(along)).clamp(-1.0, 1.0));
        final turns = last.length > deep * math.tan(bend / 2) + 0.004;
        sweep(
          f('bumper.front.bar'),
          [if (turns) wrap, corner, mz(corner), if (turns) mz(wrap)],
          _up,
          [
            (a0 - deep, -hb),
            (a0 - 0.4 * deep, -hb),
            (a0, -0.5 * hb),
            (a0, 0.5 * hb),
            (a0 - 0.4 * deep, hb),
            (a0 - deep, hb),
          ],
          shine,
        );
        if (!own) {
          final from = _sectionAt(face, yc).out + flushGap;
          final to = s.out - deep - flushGap;
          if (to - from > 0.012) {
            for (final side in [1.0, -1.0]) {
              final z = side * 0.5 * s.half;
              f('bumper.front.bar').box(
                b.p(from, yc - 0.028, z - 0.03),
                b.p(to, yc + 0.028, z + 0.03),
                _iron,
                skip: const {'-x', '+x'},
              );
            }
          }
        }
        if (blade) {
          // The overriders: upright blocks on the blade's face, a rubber
          // pad down each.
          final at = s.out + a0;
          for (final side in [1.0, -1.0]) {
            final z = side * 0.36 * s.half;
            f('bumper.front.bar').box(
              b.p(at + flushGap, yc - hb - 0.03, z - 0.024),
              b.p(at + 0.03, yc + hb + 0.04, z + 0.024),
              _chrome,
            );
            f('bumper.front.bar').face(
              [
                b.p(at + 0.03 + flushGap, yc + hb + 0.026, z - 0.011),
                b.p(at + 0.03 + flushGap, yc + hb + 0.026, z + 0.011),
                b.p(at + 0.03 + flushGap, yc - hb - 0.016, z + 0.011),
                b.p(at + 0.03 + flushGap, yc - hb - 0.016, z - 0.011),
              ],
              _black,
              toward: mount.outward,
            );
          }
        }
        fogV = 0.2;
      case FrontBumper.winch:
        // A flat steel plate bumper, a tread plate on top (on a body
        // with its own bumper: a plate on its face).
        final flat = b.outMax + off;
        face = [
          _Sec(y0, own ? flat : flat - 0.03, b.at(0).half, b.at(0).end, _iron),
          _Sec(y0 + 0.03, flat, b.at(0.1).half, b.at(0.1).end, _iron),
          _Sec(y1 - 0.03, flat, b.at(0.9).half, b.at(0.9).end, _tread),
          _Sec(
            y1 - (own ? 0.005 : 0),
            own ? flat : math.min(b.stock.last.out, flat - 0.02),
            b.stock.last.half,
            b.stock.last.end,
            _tread,
          ),
          if (own)
            _Sec(y1, b.stock.last.out, b.stock.last.half, b.stock.last.end),
        ];
        strips(f('bumper.front.nose'), b, face);
        _winch(b, face);
        fogV = 0.6;
      case FrontBumper.chunky:
        // A deep square slab in the accent colour (kit_retro.dart).
        face = _chunky(b, off);
        strips(nose, b, face, cols: 3);
    }
    _frontFace = face;
    _hangCap(nose, b, face);

    // Add-ons that grow from the bumper's lines.
    if (k.bumperF == FrontBumper.lip) _lip(b);
    if (k.bumperF == FrontBumper.aero) _splitter(b, face);
    if (k.bumperF == FrontBumper.bullBar) _bullBar(b);
    if (k.bumperF == FrontBumper.pushBar) _pushBar(b);

    // Seats for the fog lamps and the pods.
    if (k.bumperF != FrontBumper.rally) {
      final y = y0 + fogV * h;
      final s = _sectionAt(face, y);
      final lean = _leanAt(face, y);
      for (final side in [1.0, -1.0]) {
        _fogSeats.add((
          _Frame.facing(
            b.p(s.out, y, side * fogA * b.halfMax),
            mount.outward,
            lean: lean,
            side: side,
          ),
          0.06,
          math.min(0.043, 0.14 * h),
        ));
      }
    }
    if (_podSeat == null) {
      // On the bumper's top, behind its nose (before a face with no top).
      final top = face.last, under = face[face.length - 2];
      final out = top.out + 0.024;
      final back = out - 0.01;
      final y = back >= under.out || (under.out - top.out).abs() < 1e-6
          ? top.y
          : top.y +
                (under.y - top.y) * (back - top.out) / (under.out - top.out);
      _podSeat = b.p(out, math.max(y, top.y - 0.03), 0);
    }
    // (Rally lamps stand before a ribbed panel, not in it.)
    if (k.grille == Grille.ribbed && k.fogs == FogLamps.rallyPods) {
      final seat = _podSeat!;
      final clear = _ribbedFront(seat.y, seat.y + 0.17);
      if (clear != null && seat.x * b.sx < clear + 0.014) {
        _podSeat = Vector3(b.sx * (clear + 0.014), seat.y, seat.z);
      }
    }
    fogs(b);
    hook(b);
  }

  /// How a bumper's face leans at [y]: along its outward for each metre
  /// up.
  static double _leanAt(List<_Sec> secs, double y) {
    for (var i = 0; i + 1 < secs.length; i++) {
      final a = secs[i], b = secs[i + 1];
      if (y <= b.y && b.y - a.y > 1e-6) return (b.out - a.out) / (b.y - a.y);
    }
    return 0;
  }

  /// The strip from [s0] to [s1] with a square pocket each side: the face
  /// round it, its walls and its dark back; a fog lamp stands in it.
  void _pockets(
    Facets f,
    _Bumper b,
    _Sec s0,
    _Sec s1, {
    required double depth,
  }) {
    final hh = math.min(0.16, s1.y - s0.y - 0.06);
    final ym = (s0.y + s1.y) / 2, ya = ym - hh / 2, yb = ym + hh / 2;
    final half = math.min(s0.half, s1.half);
    final za = 0.5 * half, zb = 0.86 * half;
    final lean = (s1.out - s0.out) / (s1.y - s0.y);
    double out(double y) => s0.out + (y - s0.y) * lean;
    double halfAt(double y) =>
        s0.half + (s1.half - s0.half) * (y - s0.y) / (s1.y - s0.y);
    final toward = Vector3(b.sx, -lean * b.sx.abs(), 0);
    for (final side in [1.0, -1.0]) {
      Vector3 p(double y, double z, [double d = 0]) =>
          b.p(out(y) - d, y, side * z);
      void flat(double ya_, double yb_, double z0, double z1) {
        final z0b = z0 < 0 ? halfAt(yb_) : z0, z0a = z0 < 0 ? halfAt(ya_) : z0;
        final z1b = z1 < 0 ? halfAt(yb_) : z1, z1a = z1 < 0 ? halfAt(ya_) : z1;
        f.face(
          [p(ya_, z0a), p(ya_, z1a), p(yb_, z1b), p(yb_, z0b)],
          s0.cover,
          toward: toward,
        );
      }

      // (-1: out to the face's edge.)
      flat(s0.y, s1.y, 0, za);
      flat(s0.y, s1.y, zb, -1);
      flat(s0.y, ya, za, zb);
      flat(yb, s1.y, za, zb);
      void wall(double ya_, double za_, double yb_, double zb_, Vector3 way) {
        f.face(
          [p(ya_, za_), p(yb_, zb_), p(yb_, zb_, depth), p(ya_, za_, depth)],
          _black,
          toward: way,
        );
      }

      wall(ya, za, ya, zb, _up);
      wall(yb, za, yb, zb, -_up);
      wall(ya, za, yb, za, Vector3(0, 0, side));
      wall(ya, zb, yb, zb, Vector3(0, 0, -side));
      f.face(
        [
          p(ya, za, depth),
          p(ya, zb, depth),
          p(yb, zb, depth),
          p(yb, za, depth),
        ],
        _black,
        toward: toward,
      );
      _fogSeats.add((
        _Frame.facing(
          p(ym, (za + zb) / 2, depth),
          b.mount.outward,
          lean: lean,
          side: side,
        ),
        (zb - za) / 2 - 0.012,
        hh / 2 - 0.012,
      ));
    }
  }

  /// The bumper's plan at [y]: its ends and corners, right to left.
  static List<Vector3> _plan(_Bumper b, _Sec s, double y, {double ends = 1}) {
    final corner = b.p(s.out, y, s.half);
    final end = corner + (Vector3(s.end.x, y, s.end.z) - corner) * ends;
    Vector3 mz(Vector3 v) => Vector3(v.x, v.y, -v.z);
    return [end, corner, mz(corner), mz(end)];
  }

  /// A chin lip along the bumper's bottom edge, corner to corner.
  void _lip(_Bumper b) {
    final s = b.stock.first;
    final reach = (b.outMax - s.out).clamp(0.03, 0.07);
    sweep(
      f('lip.front', extra: true),
      _plan(b, s, s.y - flushGap),
      _up,
      // (Across a path that runs right to left at the front: forward.)
      [
        (-0.02 * b.sx, 0),
        (reach * 0.85 * b.sx, -0.006),
        (reach * b.sx, -0.034),
        (-0.02 * b.sx, -0.034),
      ],
      _trim,
    );
  }

  /// The splitter under an aero bumper's jaw, and the rods that hold it.
  void _splitter(_Bumper b, List<_Sec> face) {
    final s = face.first;
    final y = s.y - flushGap;
    final sp = f('splitter', extra: true);
    sweep(
      sp,
      [b.p(s.out, y, s.half), b.p(s.out, y, -s.half)],
      _up,
      _rect(-0.04 * b.sx, 0.075 * b.sx, -0.012, 0),
      _black,
    );
    final jaw = face[1];
    for (final side in [1.0, -1.0]) {
      final z = side * 0.6 * s.half;
      f('splitter.rods', extra: true).bar(
        b.p(s.out + 0.06, y + 0.004, z),
        b.p(jaw.out + 0.012, jaw.y + 0.05, z),
        0.009,
        _chrome,
      );
    }
  }

  /// A steel hoop before the bumper, a bar across it, lamp guards round
  /// the corners and a skid tray under it.
  void _bullBar(_Bumper b) {
    const r = 0.021, bend = 0.06, c45 = 0.2929;
    final bar = f('bullbar', extra: true);
    final head = m.find(MountKind.headSocket, CarSide.right);
    final headY = head is OpeningMount ? head.centre.y : b.y1 + 0.1;
    final hh = head is OpeningMount ? head.height / 2 : 0.05;
    final top = headY + hh + 0.075;
    final off = b.mount.own ? _shell : 0.0;
    final x = b.outMax + off + 0.03 + r;
    final zu = 0.46 * b.halfMax, low = b.y0 - 0.035;
    Vector3 p(double y, double z) => b.p(x, y, z);
    final ref = Vector3(b.sx, 0, 0);
    // The hoop: a round tube, bent at its shoulders.
    sweep(
      bar,
      [
        p(low, zu),
        p(top - bend, zu),
        p(top - bend * c45, zu - bend * c45),
        p(top, zu - bend),
        p(top, -zu + bend),
        p(top - bend * c45, -zu + bend * c45),
        p(top - bend, -zu),
        p(low, -zu),
      ],
      ref,
      _round(r, 6),
      _iron,
      cap: _black,
      most: 0.9,
    );
    // The bar across, between the uprights (it ends at their sides).
    final ym = b.y1 + 0.01, zin = zu - r - flushGap;
    bar.loft(
      _rings(
        [p(ym, zin), p(ym, -zin)],
        ref,
        _rect(-0.014, 0.014, -0.014, 0.014),
      ),
      _iron,
      open: 'both',
    );
    // Lamp guards: a hoop round each headlamp, from the upright out.
    if (head is OpeningMount) {
      const gt = 0.01;
      final gh = hh + 0.012, zi = zu + r + flushGap;
      final zo = math.min(
        head.centre.z.abs() + head.width / 2 + 0.02,
        b.at(1).half,
      );
      final c = math.min(0.4 * gh, (zo - zi) / 3);
      if (zo - zi > 0.08) {
        for (final side in [1.0, -1.0]) {
          Vector3 g(double dy, double z) => p(headY + dy, side * z);
          // (Its ends meet the upright: no caps.)
          bar.loft(
            _rings(
              [
                g(gh, zi),
                g(gh, zo - c),
                g(gh - c, zo),
                g(-gh + c, zo),
                g(-gh, zo - c),
                g(-gh, zi),
              ],
              ref,
              _rect(-gt, gt, -gt, gt),
            ),
            _iron,
            open: 'both',
          );
        }
      }
    }
    // The skid tray, sloping back under the chin.
    final z = zu - r - 0.004;
    List<Vector3> ring(double out, double y, double th) => [
      b.p(out, y, -z),
      b.p(out, y, z),
      b.p(out, y - th, z),
      b.p(out, y - th, -z),
    ];
    bar.loft([
      ring(x - r, low + 0.03, 0.03),
      ring(b.stock.first.out - 0.03, b.y0 - 0.012, 0.012),
    ], _iron);
    _podSeat = b.p(x - 0.012, top + r, 0);
  }

  /// A patrol car's push bar: two upright plates before the bumper, a
  /// rubber strip down the front of each, two rails between them and a
  /// stay from each back under the chin. The uprights stand outside the
  /// number plate and inside the headlamps, and rise to the headlamps'
  /// middle.
  void _pushBar(_Bumper b) {
    const t = 0.013, deep = 0.05, r = 0.015;
    final bar = f('pushbar', extra: true);
    final head = m.find(MountKind.headSocket, CarSide.right);
    final plate = m.find(MountKind.plateF);
    final off = b.mount.own ? _shell : 0.0;
    final x0 = b.outMax + off + 0.03, x1 = x0 + deep;
    final low = b.y0 - 0.02;
    var zu = 0.42 * b.halfMax;
    if (plate is OpeningMount) zu = math.max(zu, plate.width / 2 + 0.03 + t);
    var top = b.y1 + 0.1;
    if (head is OpeningMount) {
      final inner = head.centre.z.abs() - head.width / 2 - 0.012 - t;
      if (zu <= inner) {
        top = math.max(top, head.centre.y);
      } else {
        // (Before a headlamp: they stop under it.)
        top = math.min(top, head.centre.y - head.height / 2 - 0.012);
      }
    }
    top = math.max(top, b.y1 + 0.045);
    for (final side in [1.0, -1.0]) {
      final zc = side * zu;
      // An upright: its front corners cut, its back straight.
      List<Vector3> ring(double z) => [
        b.p(x0, low, z),
        b.p(x1 - 0.022, low, z),
        b.p(x1, low + 0.03, z),
        b.p(x1, top - 0.036, z),
        b.p(x1 - 0.028, top, z),
        b.p(x0, top, z),
      ];
      bar.loft([ring(zc - t), ring(zc + t)], _iron, cap: _iron);
      // Its rubber, standing a little proud.
      bar.box(
        b.p(x1 + flushGap, low + 0.042, zc - t + 0.004),
        b.p(x1 + 0.011, top - 0.048, zc + t - 0.004),
        _black,
        skip: {b.sx > 0 ? '-x' : '+x'},
      );
      // Its stay, back under the chin.
      List<Vector3> stay(double out, double y, double th) => [
        b.p(out, y, zc - t + 0.003),
        b.p(out, y, zc + t - 0.003),
        b.p(out, y - th, zc + t - 0.003),
        b.p(out, y - th, zc - t + 0.003),
      ];
      bar.loft([
        stay(x0 + 0.012, low + 0.034, 0.028),
        stay(b.stock.first.out - 0.03, b.y0 - 0.012, 0.012),
      ], _iron);
    }
    // The rails between them (they end at the uprights' sides): one at
    // their top, one at the bumper's.
    final zin = zu - t - flushGap, xc = x0 + deep * 0.42;
    final ref = Vector3(b.sx, 0, 0);
    for (final y in [top - r - 0.004, if (top - b.y1 > 0.085) b.y1 + 0.004]) {
      bar.loft(
        _rings([b.p(xc, y, zin), b.p(xc, y, -zin)], ref, _round(r, 6)),
        _iron,
        open: 'both',
      );
    }
    _podSeat = b.p(xc, top - 0.004 + flushGap, 0);
  }

  /// A winch in a cradle under the plate (a roller fairlead, the hook on
  /// its cable) and a shackle each side.
  void _winch(_Bumper b, List<_Sec> face) {
    final w = f('winch', extra: true);
    final flat = face[1].out, y0 = b.y0;
    final plate = m.find(MountKind.plateF);
    final yTop = math.min(
      y0 + 0.45 * b.h,
      plate is OpeningMount ? plate.centre.y - plate.height / 2 - 0.012 : 9.0,
    );
    // (It hangs a little below the bumper.)
    final yBot = y0 - 0.04;
    final rd = ((yTop - yBot) / 2 - 0.004).clamp(0.03, 0.06);
    final ym = yBot + rd + 0.004;
    const half = 0.17, cheek = 0.032;
    final a = flat + flushGap, xc = a + rd;
    final hidden = {b.sx > 0 ? '-x' : '+x'};
    // The drum between two cheeks: dark, the cable's turns bright on it.
    final zd = half - cheek - flushGap;
    List<Vector3> drum(double z) => [
      for (final (dx, dy) in _round(rd, 6)) b.p(xc + dx, ym + dy, z),
    ];
    w.loft(
      [drum(-zd), drum(zd)],
      Mapped((p) => Atlas.cable.at(0.5 + p.z / (2 * zd), 0.5)),
      open: 'both',
    );
    for (final side in [1.0, -1.0]) {
      w.box(
        b.p(a, ym - rd - 0.004, side * (half - cheek)),
        b.p(a + 2 * rd + 0.006, ym + rd + 0.004, side * half),
        _iron,
      );
    }
    // The fairlead before the drum's middle: two rollers across, two
    // upright between them.
    const r = 0.026, gap = 0.016, fz = 0.07;
    final fx = a + 2 * rd + flushGap + r / 2;
    for (final dy in [gap + r / 2, -gap - r / 2]) {
      sweep(
        w,
        [b.p(fx, ym + dy, fz), b.p(fx, ym + dy, -fz)],
        Vector3(b.sx, 0, 0),
        _rect(-r / 2, r / 2, -r / 2, r / 2),
        _chrome,
      );
    }
    for (final z in [fz - r / 2, -fz + r / 2]) {
      w.loft(
        _rings(
          [b.p(fx, ym - gap, z), b.p(fx, ym + gap, z)],
          Vector3(b.sx, 0, 0),
          _rect(-r / 2, r / 2, -r / 2, r / 2),
        ),
        _chrome,
        open: 'both',
      );
    }
    // The hook, hanging before the rollers.
    final hk = fx + r / 2 + flushGap;
    w.box(
      b.p(hk, ym - gap - r - 0.012, -0.026),
      b.p(hk + 0.026, ym + gap * 0.5, 0.026),
      _accent,
      skip: hidden,
    );
    // Shackles: a tab on the face, a ring through it.
    final ys = y0 + 0.095;
    for (final side in [1.0, -1.0]) {
      final z = side * 0.8 * b.halfMax;
      w.box(
        b.p(a, ys - 0.03, z - 0.011),
        b.p(a + 0.04, ys + 0.03, z + 0.011),
        _iron,
        skip: hidden,
      );
      final o = a + 0.04 + flushGap + 0.009;
      sweep(
        w,
        [
          b.p(o, ys + 0.04, z),
          b.p(o + 0.065, ys + 0.018, z),
          b.p(o + 0.065, ys - 0.04, z),
          b.p(o, ys - 0.065, z),
        ],
        Vector3(0, 0, 1),
        _rect(-0.009, 0.009, -0.026, 0.026),
        _accent,
      );
    }
  }

  // --- Fog lamps ----------------------------------------------------------

  /// A lamp standing on a face: a drum, the bowl inside its rim and the
  /// lens at the bowl's back.
  void _drum(
    Facets body,
    Facets lens,
    _Frame fr,
    _Hole hole,
    double depth, {
    bool back = false,
    Cover? wall,
    double face = 0.76,
  }) {
    final outer = [for (final (x, y) in hole.ring(1.0)) fr.at(x, y, depth)];
    final base = [for (final (x, y) in hole.ring(1.0)) fr.at(x, y, flushGap)];
    final inner = [
      for (final (x, y) in hole.ring(face)) fr.at(x, y, depth * 0.5),
    ];
    body.loft([base, outer], wall ?? _black, open: back ? 'last' : 'both');
    final c = fr.at(hole.cx, hole.cy, depth);
    for (var i = 0; i < outer.length; i++) {
      final j = (i + 1) % outer.length;
      final mid = (outer[i] + outer[j]) / 2.0;
      body.face(
        [outer[i], outer[j], inner[j], inner[i]],
        _chrome,
        toward: (c - mid) + fr.n * (c - mid).length,
      );
    }
    lens.face(
      inner,
      Mapped(_lensMap(fr, hole, face)),
      toward: fr.n,
      lamp: true,
    );
  }

  UvMap _lensMap(_Frame fr, _Hole h, [double k = 0.76]) => (p) {
    final (x, y) = fr.of(p);
    return h.tile.at(
      0.5 - (x - h.cx) / (2 * h.rx * k),
      0.5 - (y - h.cy) / (2 * h.ry * k),
    );
  };

  void fogs(_Bumper b) {
    switch (k.fogs) {
      case FogLamps.none:
        return;
      case FogLamps.roundYellow || FogLamps.square || FogLamps.squareYellow:
        for (final (i, (fr, hx, hy)) in _fogSeats.indexed) {
          final name = i == 0 ? 'right' : 'left';
          final round = k.fogs == FogLamps.roundYellow;
          final r = math.min(hx, hy);
          _drum(
            f('fog.$name', extra: true),
            f('light.fog.$name', extra: true),
            fr,
            round
                ? _Hole(0, 0, r, r, 8, Atlas.fog)
                // (Photo 7: near square yellow pods, as big as the seat
                // lets them be.)
                : k.fogs == FogLamps.squareYellow
                ? _Hole(0, 0, 0.058, 0.05, 4, Atlas.fog)
                : _Hole(
                    0,
                    0,
                    math.min(hx, 0.058),
                    math.min(hy, 0.032),
                    4,
                    Atlas.fog,
                  ),
            // (Yellow square pods stand out on their own boxes.)
            round
                ? 0.04
                : k.fogs == FogLamps.squareYellow
                ? 0.07
                : 0.032,
            // (A thin rim: the pod's face is nearly all lens.)
            face: k.fogs == FogLamps.squareYellow ? 0.88 : 0.76,
          );
        }
      case FogLamps.rallyPods:
        final seat = _podSeat;
        if (seat == null) return;
        final pods = f('pods', extra: true);
        final lens = f('light.pods', extra: true);
        final head = m.find(MountKind.headSocket, CarSide.right);
        // Four across, between the headlamps.
        final room = head is OpeningMount
            ? head.centre.z - head.width / 2 - 0.01
            : 0.3;
        final r = math.min(0.065, room / 4 - 0.006);
        final step = 2 * r + 0.012;
        const bt = 0.02;
        final span = 1.5 * step + r * 0.6;
        // The bar they stand on, and its two feet.
        final barY = seat.y + flushGap + bt / 2;
        sweep(
          pods,
          [Vector3(seat.x, barY, span), Vector3(seat.x, barY, -span)],
          Vector3(b.sx, 0, 0),
          _rect(-bt / 2, bt / 2, -bt / 2, bt / 2),
          _iron,
        );
        final fr = _Frame.facing(
          Vector3(seat.x - b.sx * 0.004, barY + bt / 2 + flushGap + r, 0),
          b.mount.outward,
        );
        for (final i in [-1.5, -0.5, 0.5, 1.5]) {
          _drum(
            pods,
            lens,
            fr,
            _Hole(i * step, 0, r, r, 6, Atlas.fog),
            0.075,
            back: true,
            wall: _trim,
          );
        }
    }
  }

  // --- Tow hook -----------------------------------------------------------

  void hook(_Bumper b) {
    if (k.hook == TowHook.none || _frontFace.isEmpty) return;
    final face = _frontFace;
    final y = b.y0 + 0.035;
    final s = _sectionAt(face, y);
    var z = 0.56 * b.halfMax;
    // Beside a splitter's rod, not in it.
    if (k.bumperF == FrontBumper.aero) {
      final rod = 0.6 * face.first.half;
      if ((z - rod).abs() < 0.035) z = rod - 0.035;
    }
    final o = s.out + flushGap;
    final h = f('hook', extra: true);
    Vector3 p(double out, double dy) => b.p(o + out, y + dy, z);
    final ref = Vector3(0, 0, 1);
    switch (k.hook) {
      case TowHook.none:
        return;
      case TowHook.strap:
        // A webbing loop, hanging a little; its two ends on the face at
        // their own heights (a sloping chin).
        Vector3 end(double dy) =>
            b.p(_sectionAt(face, y + dy).out + flushGap, y + dy, z);
        sweep(
          h,
          [
            end(0.014),
            p(0.06, 0.012),
            p(0.088, -0.004),
            p(0.06, -0.02),
            end(-0.014),
          ],
          ref,
          _rect(-0.003, 0.003, -0.019, 0.019),
          _accent,
        );
      case TowHook.steel:
        // A stem and a forged eye.
        sweep(
          h,
          [p(0, 0), p(0.03, 0)],
          ref,
          _rect(-0.009, 0.009, -0.007, 0.007),
          _iron,
        );
        const r = 0.027;
        const c = 0.03 + r + 0.007;
        sweep(
          h,
          [
            for (var i = 0; i < 6; i++)
              p(
                c + r * math.cos((i + 0.5) * math.pi / 3),
                r * math.sin((i + 0.5) * math.pi / 3),
              ),
          ],
          ref,
          _rect(-0.007, 0.007, -0.007, 0.007),
          _iron,
          closed: true,
        );
    }
  }

  // --- The grille ---------------------------------------------------------

  void grille() {
    final mount = m.find(MountKind.grille);
    if (mount is! OpeningMount) return;
    if (k.grille == Grille.ribbed) {
      // A pressed panel over the nose (kit_retro.dart).
      _ribbedGrille();
      return;
    }
    if (k.grille == Grille.chromeBar) {
      // Bright bars across the nose (kit_faces.dart).
      _barGrille();
      return;
    }
    if (!modelled && (k.grille == Grille.stock || k.grille == Grille.delete)) {
      return;
    }
    final fr = _Frame.of(mount);
    final hw = mount.width / 2, hh = mount.height / 2;
    final g = f('grille');
    // The slot's back: at its depth, or (no slot) a frame standing on
    // the face.
    final socket = modelled && mount.depth > 0.01;
    final back = socket ? -mount.depth : 0.005;
    final front = socket ? 0.0 : 0.03;
    if (!socket) _walls(g, fr, -hw, hw, -hh, hh, front, _trim);
    void backFace(Cover cover) => g.face(
      [
        fr.at(-hw, hh, back),
        fr.at(hw, hh, back),
        fr.at(hw, -hh, back),
        fr.at(-hw, -hh, back),
      ],
      cover,
      toward: fr.n,
    );
    UvMap whole(Tex t) => (p) {
      final (x, y) = fr.of(p);
      return t.at(0.5 + x / (2 * hw), 0.5 - y / (2 * hh));
    };
    switch (k.grille) {
      case Grille.stock || Grille.mesh:
        backFace(Mapped(whole(Atlas.grille)));
      case Grille.slats:
        backFace(_black);
        // Three louvres, their top edges set back.
        for (final yc in [-0.64 * hh, 0.0, 0.64 * hh]) {
          for (final side in [1.0, -1.0]) {
            g.face(
              [
                fr.at(0, yc - 0.2 * hh, front - 0.004),
                fr.at(side * (hw - 0.002), yc - 0.2 * hh, front - 0.004),
                fr.at(side * (hw - 0.002), yc + 0.2 * hh, front - 0.017),
                fr.at(0, yc + 0.2 * hh, front - 0.017),
              ],
              _trim,
              toward: fr.n + _up * 0.3,
            );
          }
        }
      case Grille.chromeRetro:
        backFace(_black);
        // Upright bars in the slot, a bright frame standing round it.
        const n = 9;
        for (var i = 0; i < n; i++) {
          final x = -hw + (i + 0.5) * 2 * hw / n;
          g.face(
            [
              fr.at(x - 0.008, hh, front - 0.008),
              fr.at(x + 0.008, hh, front - 0.008),
              fr.at(x + 0.008, -hh, front - 0.008),
              fr.at(x - 0.008, -hh, front - 0.008),
            ],
            _chrome,
            toward: fr.n,
          );
        }
        const e = 0.007;
        sweep(
          f('grille.frame'),
          [
            fr.at(hw + e, hh + e, front),
            fr.at(-hw - e, hh + e, front),
            fr.at(-hw - e, -hh - e, front),
            fr.at(hw + e, -hh - e, front),
          ],
          fr.n,
          _rect(-0.008, 0.008, 0.004, 0.016),
          _chrome,
          closed: true,
        );
      case Grille.delete:
        // Smoothed over: the panel carried on across the slot (the body
        // leaves its walls out), in the body's own paint, cut down the
        // middle as the panel is.
        final plate = f('grille.plate', paint: true);
        final paint = Mapped(skin.byNormal(fr.n));
        for (final (x0, x1) in [(-hw, 0.0), (0.0, hw)]) {
          plate.face(
            [fr.at(x0, hh), fr.at(x1, hh), fr.at(x1, -hh), fr.at(x0, -hh)],
            paint,
            toward: fr.n,
          );
        }
      case Grille.intercooler:
        // The core across the slot, an end tank each side.
        backFace(Mapped(whole(Atlas.grille)));
        for (final side in [1.0, -1.0]) {
          final x0 = side * (hw - 0.002), x1 = side * (hw * 0.86);
          final z0 = back + flushGap, z1 = back + 0.014;
          g.face(
            [
              fr.at(x0, hh - 0.002, z1),
              fr.at(x1, hh - 0.002, z1),
              fr.at(x1, -hh + 0.002, z1),
              fr.at(x0, -hh + 0.002, z1),
            ],
            _alloy,
            toward: fr.n,
          );
          g.face(
            [
              fr.at(x1, hh - 0.002, z1),
              fr.at(x1, hh - 0.002, z0),
              fr.at(x1, -hh + 0.002, z0),
              fr.at(x1, -hh + 0.002, z1),
            ],
            _alloy,
            toward: fr.a * -side,
          );
        }
      case Grille.ribbed || Grille.chromeBar:
        break;
    }
  }

  /// The four walls of a housing standing on a face, from [z] back to
  /// it.
  void _walls(
    Facets f,
    _Frame fr,
    double x0,
    double x1,
    double y0,
    double y1,
    double z,
    Cover cover,
  ) {
    final c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)];
    final mid = fr.at((x0 + x1) / 2, (y0 + y1) / 2, z / 2);
    for (var i = 0; i < 4; i++) {
      final (ax, ay) = c[i];
      final (bx, by) = c[(i + 1) % 4];
      final q = [
        fr.at(ax, ay, 0.0008),
        fr.at(bx, by, 0.0008),
        fr.at(bx, by, z),
        fr.at(ax, ay, z),
      ];
      f.face(q, cover, toward: (q[0] + q[2]) / 2.0 - mid);
    }
  }

  // --- Headlights and taillights -----------------------------------------

  /// A plate over the rectangle ([x0]..[x1], [y0]..[y1]) at [z] with
  /// [hole] in it, the bowl behind the hole and the lens at its back
  /// ([zLens]).
  void _unit(
    Facets body,
    Facets lens,
    _Frame fr,
    double x0,
    double x1,
    double y0,
    double y1,
    _Hole hole,
    double z,
    double zLens,
    Cover plate, {
    (Facets, double)? core,
    Cover? bowl,
  }) {
    final ring = hole.ring();
    // Where a ray from the hole's middle through each of its corners
    // meets the rectangle, and on which edge (right, top, left, bottom).
    (double, double, int) cast(double x, double y) {
      final dx = x - hole.cx, dy = y - hole.cy;
      var best = double.infinity;
      var edge = 0;
      void tryEdge(double t, int e) {
        if (t > 0 && t < best) {
          best = t;
          edge = e;
        }
      }

      if (dx > 1e-9) tryEdge((x1 - hole.cx) / dx, 0);
      if (dy > 1e-9) tryEdge((y1 - hole.cy) / dy, 1);
      if (dx < -1e-9) tryEdge((x0 - hole.cx) / dx, 2);
      if (dy < -1e-9) tryEdge((y0 - hole.cy) / dy, 3);
      return (hole.cx + dx * best, hole.cy + dy * best, edge);
    }

    final corners = [(x1, y1), (x0, y1), (x0, y0), (x1, y0)];
    final outer = [for (final (x, y) in ring) cast(x, y)];
    for (var i = 0; i < ring.length; i++) {
      final j = (i + 1) % ring.length;
      final (ox, oy, oe) = outer[i];
      final (px, py, pe) = outer[j];
      body.face(
        [
          fr.at(ring[i].$1, ring[i].$2, z),
          fr.at(ox, oy, z),
          for (var e = oe; e != pe; e = (e + 1) % 4)
            fr.at(corners[e].$1, corners[e].$2, z),
          fr.at(px, py, z),
          fr.at(ring[j].$1, ring[j].$2, z),
        ],
        plate,
        toward: fr.n,
      );
    }
    final inner = hole.ring(0.78);
    final c = fr.at(hole.cx, hole.cy, z);
    for (var i = 0; i < ring.length; i++) {
      final j = (i + 1) % ring.length;
      final a = fr.at(ring[i].$1, ring[i].$2, z);
      final b = fr.at(ring[j].$1, ring[j].$2, z);
      final mid = (a + b) / 2.0;
      body.face(
        [
          a,
          b,
          fr.at(inner[j].$1, inner[j].$2, zLens),
          fr.at(inner[i].$1, inner[i].$2, zLens),
        ],
        bowl ?? _chrome,
        toward: (c - mid) + fr.n * (c - mid).length,
      );
    }
    final map = Mapped(_lensMap(fr, hole, 0.78));
    if (core == null) {
      lens.face(
        [for (final (x, y) in inner) fr.at(x, y, zLens)],
        map,
        toward: fr.n,
        lamp: true,
      );
      return;
    }
    // The lens's middle ([core]'s fraction of it) is a lamp of its own
    // (a reverse lamp in an indicator's ring): a ring and a middle.
    final (middle, k) = core;
    final mid = hole.ring(0.78 * k);
    for (var i = 0; i < inner.length; i++) {
      final j = (i + 1) % inner.length;
      lens.face(
        [
          fr.at(inner[i].$1, inner[i].$2, zLens),
          fr.at(inner[j].$1, inner[j].$2, zLens),
          fr.at(mid[j].$1, mid[j].$2, zLens),
          fr.at(mid[i].$1, mid[i].$2, zLens),
        ],
        map,
        toward: fr.n,
        lamp: true,
      );
    }
    middle.face(
      [for (final (x, y) in mid) fr.at(x, y, zLens)],
      map,
      toward: fr.n,
      lamp: true,
    );
  }

  void lamps({required bool head}) {
    for (final side in [CarSide.right, CarSide.left]) {
      final mount = m.find(
        head ? MountKind.headSocket : MountKind.tailSocket,
        side,
      );
      if (mount is! OpeningMount) continue;
      // (A body with no real sockets, a grey box, gets its lamps as
      // housings standing on its face, the stock ones too: they light.)
      final fr = _Frame.of(mount);
      final hw = mount.width / 2, hh = mount.height / 2;
      final socket = modelled && mount.depth > 0.01;
      final kind = head ? 'head' : 'tail';
      final body = f('lamp.$kind.${side.name}');
      // The lenses by what they do (lights.dart: CarLamp.of): the main
      // beam or the tail, the indicator, the high beam, the reverse.
      final lens = f('light.$kind.${side.name}');
      final ind = f('light.$kind.${side.name}.ind');
      // The glass before the reflector: clear, a yellow film or smoked.
      final glass = f(
        'lens.$kind.${side.name}',
        clear: head
            ? (k.covers == LightCovers.yellow ? yellowFilm : lensTint)
            : (k.taillights == Taillights.smoked ? smokedLens : lensTint),
      );
      // The plate's and the lens's planes: in the socket, or in a
      // housing standing on the face.
      if (head && k.headlights.cheek) {
        for (final on in [body, lens, ind, glass]) {
          on.sortBy = _onNose;
        }
        // A panel over the socket, the lamps standing on it
        // (kit_retro.dart, kit_faces.dart).
        switch (k.headlights) {
          case Headlights.roundEyes:
            _pod(mount, body, lens, ind, glass, ribs: false, bright: true);
          case Headlights.frogEye:
            _pod(mount, body, lens, ind, glass, ribs: false, frog: true);
          case Headlights.boxFour:
            _boxLamps(mount, body, lens, ind, glass);
          case Headlights.slim:
            _slimLamp(mount, body, lens, ind, glass);
          case _:
            _pod(mount, body, lens, ind, glass);
        }
        continue;
      }
      final z = socket ? -0.006 : 0.03;
      final zLens = socket ? -mount.depth + 0.003 : 0.009;
      final zFlat = socket ? -mount.depth : 0.01;
      final zBrow = socket ? -0.005 : z - 0.004;
      if (!socket) _walls(body, fr, -hw, hw, -hh, hh, z, _trim);
      final tile = head ? Atlas.head : Atlas.tail;
      // The reflector's picture at the back, the glass near the mouth.
      // Its parts are lamps of their own, cut where the tile's parts
      // meet: a headlamp's indicator at its outer end (the tile's first
      // 9 of 32 columns), a tail's indicator over its tail over its
      // reverse lamp (rows 7 and 18 of 24).
      void flat() {
        final map = Mapped(_lensMap(fr, _Hole(0, 0, hw, hh, 4, tile), 1));
        // Where the tile's texel line [t] of [n] falls across (from the
        // outer end) or down (from the top).
        double at(double t, double n) => 1 - 2 * (t - 0.3) / (n - 0.6);
        void band(Facets to, double x0, double x1, double y0, double y1) =>
            to.face(
              [
                fr.at(x0, y1, zFlat),
                fr.at(x1, y1, zFlat),
                fr.at(x1, y0, zFlat),
                fr.at(x0, y0, zFlat),
              ],
              map,
              toward: fr.n,
              lamp: true,
            );
        if (head) {
          final cut = hw * at(9, tile.w);
          band(lens, -hw, cut, -hh, hh);
          band(ind, cut, hw, -hh, hh);
        } else {
          final a = hh * at(7, tile.h), b = hh * at(18, tile.h);
          band(ind, -hw, hw, a, hh);
          band(lens, -hw, hw, b, a);
          band(f('light.tail.${side.name}.rev'), -hw, hw, -hh, b);
        }
        final zg = socket ? -0.007 : z - 0.005;
        const e = 0.002;
        // (A headlamp's glass is cut where the lamps behind it are: each
        // piece sorts with its own lamp, not half a wide lamp away.)
        final xs = head
            ? [-hw + e, hw * at(9, tile.w), hw - e]
            : [-hw + e, hw - e];
        for (var i = 0; i + 1 < xs.length; i++) {
          glass.face(
            [
              fr.at(xs[i], hh - e, zg),
              fr.at(xs[i + 1], hh - e, zg),
              fr.at(xs[i + 1], -hh + e, zg),
              fr.at(xs[i], -hh + e, zg),
            ],
            _none,
            toward: fr.n,
          );
        }
      }

      void unit(
        double x0,
        double x1,
        double y0,
        double y1,
        _Hole hole, {
        Facets? to,
        (Facets, double)? core,
      }) {
        _unit(
          body,
          to ?? lens,
          fr,
          x0,
          x1,
          y0,
          y1,
          hole,
          z,
          zLens,
          // (Twin round lamps stand in a black panel, as on the retro
          // vans (photo 35): in the trim colour, a pale trim washed the
          // small lamps out.)
          k.headlights == Headlights.roundTwin ? _black : _trim,
          core: core,
        );
        // The glass, just inside the bowl's mouth.
        const dz = 0.004;
        final kk = 1 - 0.22 * dz / (z - zLens) - 0.012;
        glass.face(
          [for (final (x, y) in hole.ring(kk)) fr.at(x, y, z - dz)],
          _none,
          toward: fr.n,
        );
      }

      if (head) {
        final a = _sub(tile, 0, 0, 16, 16), bTile = _sub(tile, 16, 0, 16, 16);
        // The main lamp is outboard, as wide as the socket is tall.
        final split = hw - math.min(2 * hh, 1.2 * hw);
        switch (k.headlights) {
          case Headlights.rect:
            flat();
          case Headlights.slant:
            flat();
            // The brow: from the outer top corner down to the grille.
            f('brow.${side.name}', paint: true).face(
              [
                fr.at(-hw, hh, zBrow),
                fr.at(hw * 0.8, hh, zBrow),
                fr.at(-hw, -0.25 * hh, zBrow),
              ],
              skin.plain,
              toward: fr.n,
            );
          case Headlights.roundSingle || Headlights.square:
            final round = k.headlights == Headlights.roundSingle;
            final r = (hw - split) / 2 - (round ? 0.007 : 0.011);
            final ry = math.min(r, hh - (round ? 0.007 : 0.011));
            unit(
              split,
              hw,
              -hh,
              hh,
              _Hole((split + hw) / 2, 0, round ? ry : r, ry, round ? 8 : 4, a),
            );
            unit(
              -hw,
              split,
              -hh,
              hh,
              _Hole(
                (split - hw) / 2,
                0,
                (split + hw) / 2 - 0.014,
                hh * 0.5,
                4,
                bTile,
              ),
              to: ind,
            );
          case Headlights.roundTwin:
            // (The inner lamp is the high beam; a twin set has no
            // indicator in its socket.)
            final r = math.min(hh, hw / 2) - 0.007;
            unit(0, hw, -hh, hh, _Hole(hw / 2, 0, r, r, 8, a));
            unit(
              -hw,
              0,
              -hh,
              hh,
              _Hole(-hw / 2, 0, r, r, 8, bTile),
              to: f('light.head.${side.name}.high'),
            );
          case Headlights.popUp:
            _lampBox(
              mount,
              fr,
              hw,
              hh,
              k.covers == LightCovers.yellow ? yellowFilm : lensTint,
            );
          case Headlights.cutIn:
            _cutIn(mount, fr, hw, hh, zLens, lens, ind, glass, a, bTile);
          case Headlights.roundPod ||
              Headlights.roundEyes ||
              Headlights.frogEye ||
              Headlights.boxFour ||
              Headlights.slim:
            break;
        }
        final zFront = socket ? 0.0 : z;
        switch (k.covers) {
          case LightCovers.none || LightCovers.yellow:
            break;
          case LightCovers.clear || LightCovers.smoked:
            final zc = zFront - (socket ? 0.002 : -0.004);
            f(
              'cover.head.${side.name}',
              clear: k.covers == LightCovers.smoked ? smokedLens : lensTint,
            ).face(
              [
                fr.at(-hw + 0.002, hh - 0.002, zc),
                fr.at(hw - 0.002, hh - 0.002, zc),
                fr.at(hw - 0.002, -hh + 0.002, zc),
                fr.at(-hw + 0.002, -hh + 0.002, zc),
              ],
              _none,
              toward: fr.n,
            );
          case LightCovers.eyelids:
            // A lid over the top of the lamp, deeper at the grille's
            // end, standing a little further off at its lower edge.
            Vector3 lid(double x, double y) =>
                fr.at(x, y, zFront + 0.004 + (hh - y) * 0.06);
            f('eyelid.${side.name}', paint: true).face(
              [
                lid(-hw - 0.004, hh + 0.004),
                lid(hw + 0.004, hh + 0.004),
                lid(hw + 0.004, 0.42 * hh),
                lid(-hw - 0.004, 0.05 * hh),
              ],
              skin.plain,
              toward: fr.n,
            );
        }
      } else {
        switch (k.taillights) {
          case Taillights.stock ||
              Taillights.clear ||
              Taillights.smoked ||
              Taillights.ledBar:
            flat();
          case Taillights.round:
            // Two round lamps, one over the other (side by side in a
            // wide socket).
            final tall = hh >= hw;
            final r =
                (tall ? math.min(hw, hh / 2) : math.min(hh, hw / 2)) - 0.007;
            final th = tile.h / 2;
            final top = _sub(tile, 0, 0, tile.w, th);
            final low = _sub(tile, 0, th, tile.w, th);
            // The upper (outer) lamp is the tail; the other an amber
            // indicator ring round a white reverse lamp.
            final rev = (f('light.tail.${side.name}.rev'), 0.33);
            if (tall) {
              unit(-hw, hw, 0, hh, _Hole(0, hh / 2, r, r, 8, top));
              unit(
                -hw,
                hw,
                -hh,
                0,
                _Hole(0, -hh / 2, r, r, 8, low),
                to: ind,
                core: rev,
              );
            } else {
              unit(0, hw, -hh, hh, _Hole(hw / 2, 0, r, r, 8, top));
              unit(
                -hw,
                0,
                -hh,
                hh,
                _Hole(-hw / 2, 0, r, r, 8, low),
                to: ind,
                core: rev,
              );
            }
        }
      }
    }
  }

  // --- The rear ---------------------------------------------------------

  void rear() {
    final mount = m.find(MountKind.bumperR);
    if (mount is! BumperMount) return;
    final b = _Bumper(mount);
    final own = mount.own;
    final off = own ? _shell : 0.0;
    final h = b.h, y0 = b.y0, y1 = b.y1;
    final tail = f('bumper.rear.tail', paint: true);
    switch (k.bumperR) {
      case RearBumper.stock || RearBumper.diffuser || RearBumper.towHitch:
        if (!own) strips(tail, b, b.stock);
      case RearBumper.longTail:
        if (!own) strips(tail, b, b.stock);
        _longTail(b, off);
      case RearBumper.step:
        // A bright girder with a tread plate on top, the body's valance
        // above and below it. (On a short bumper the girder takes
        // nearly all of it: still a step a foot can stand on, and the
        // exhaust still runs out under it.)
        final short = h + 1e-9 < tallBumper;
        final lo = y0 + (short ? 0.06 : 0.28) * h;
        final hi = y0 + (short ? 0.9 : 0.8) * h;
        final flat = b.outMax + off;
        final top = b.stock.last;
        _Sec s(double y, double out, Cover? cover) {
          final at = _sectionAt(b.stock, y);
          return _Sec(y, out, at.half, at.end, cover);
        }

        if (own) {
          // On a body with its own bumper: the girder alone, on its face.
          strips(tail, b, [
            s(lo - 0.005, _sectionAt(b.stock, lo).out, _chrome),
            s(lo, flat, _chrome),
            s(hi, flat, _tread),
            s(hi + 0.005, _sectionAt(b.stock, hi).out, null),
          ]);
        } else {
          final under = math.min(b.stock.first.out + 0.015, flat - 0.03);
          strips(tail, b, [
            s(y0, under, null),
            s(lo, under, _chrome),
            s(lo + 0.004, flat, _chrome),
            s(hi, flat, _tread),
            s(hi + 0.004, math.min(top.out, flat - 0.02), null),
            s(y1, math.min(top.out, flat - 0.02), null),
          ]);
        }
    }
    if (k.bumperR == RearBumper.diffuser) {
      // Fins under the bumper, deeper at the back.
      final o = b.stock.first.out, y = y0 - flushGap;
      // (Behind a rear engine's sump: the fins stop short of it.)
      var reach = 0.17;
      final plan = UnderPlan.of(m);
      if (plan != null && plan.place != EnginePlace.front) {
        final back = plan.sumpX - 0.125;
        final x0 = b.p(o, y, 0).x, x1 = b.p(o - 1, y, 0).x;
        final room = (back - x0) / (x1 - x0);
        if (room > 0.06) reach = math.min(reach, room);
      }
      final d = f('diffuser', extra: true);
      for (final a in diffuserFins) {
        final z = a * b.stock.first.half;
        List<Vector3> fin(double zz) => [
          b.p(o - reach, y, zz),
          b.p(o + 0.035, y, zz),
          b.p(o + 0.035, y - 0.075, zz),
          b.p(o - reach, y - 0.02, zz),
        ];
        d.loft([fin(z - 0.006), fin(z + 0.006)], _trim);
      }
    }
    if (k.bumperR == RearBumper.towHitch) {
      // A receiver under the bumper, the tongue and the ball.
      final hitch = f('hitch', extra: true);
      final o = b.outMax + off, y = y0 - flushGap - 0.025;
      final ref = Vector3(0, 0, 1);
      sweep(
        hitch,
        [b.p(b.stock.first.out - 0.06, y, 0), b.p(o + 0.02, y, 0)],
        ref,
        _rect(-0.025, 0.025, -0.03, 0.03),
        _iron,
      );
      sweep(
        hitch,
        [b.p(o + 0.02, y, 0), b.p(o + 0.1, y, 0)],
        ref,
        _rect(-0.012, 0.012, -0.022, 0.022),
        _iron,
      );
      List<Vector3> ring(double r, double dy) => [
        for (var i = 0; i < 6; i++)
          b.p(
            o + 0.075 + r * math.cos((i + 0.5) * math.pi / 3),
            y + 0.012 + flushGap + dy,
            r * math.sin((i + 0.5) * math.pi / 3),
          ),
      ];
      hitch.loft([
        ring(0.011, 0),
        ring(0.011, 0.018),
        ring(0.024, 0.03),
        ring(0.024, 0.046),
        ring(0.012, 0.058),
      ], _chrome);
    }
  }

  /// The long tail (photo 43): a deck behind the rear bumper [b] from
  /// above the exhaust's tip up to the bumper's top, [longTailReach]
  /// back, the body's colour, its front following the bumper's face; up
  /// each side at its end a tall fin rising from the deck, a blade across
  /// between their tops. ([off]: a body's own bumper's skin.)
  void _longTail(_Bumper b, double off) {
    final top = b.stock.last;
    final zs = math.max(top.end.z.abs(), b.stock.first.end.z.abs()) - 0.004;
    // (Clear over the tail pipe's tip.)
    var yb = b.y0;
    final pipe = tailPipeAt(m);
    if (pipe != null) {
      yb = math.max(yb, pipe.at.y + pipe.r * 1.6 + 0.02);
    }
    final y1 = b.y1;
    // (A slim deck, not a box: no deeper than a hand at its front,
    // thinner toward its end.)
    yb = math.max(yb, y1 - 0.12);
    if (y1 - yb < 0.05) yb = y1 - 0.05;
    final ybEnd = y1 - 0.6 * (y1 - yb);
    final o1 = b.outMax + off + longTailReach;
    // The face the deck starts at, at height y and across at z.
    double faceAt(double y, double z) {
      final s = _sectionAt(b.stock, y);
      if (z.abs() <= s.half) return s.out + off;
      final endOut = b.sx * s.end.x;
      final t = ((z.abs() - s.half) / math.max(1e-6, s.end.z.abs() - s.half))
          .clamp(0.0, 1.0);
      return s.out + off + (endOut - s.out) * t;
    }

    final ring = <(double, double)>[];
    for (final y in [yb, y1]) {
      final h = math.min(_sectionAt(b.stock, y).half, zs - 0.01);
      final zz = [-zs, -h, h, zs];
      ring.addAll([for (final z in y == yb ? zz : zz.reversed) (y, z)]);
    }
    final deck = f('bumper.rear.longTail', paint: true);
    final front = [for (final (y, z) in ring) b.p(faceAt(y, z), y, z)];
    final back = [for (final (y, z) in ring) b.p(o1, y == yb ? ybEnd : y, z)];
    deck.loft([front, back], skin.plain, open: 'first', cap: skin.plain);
    // The fins: up each side at the deck's end, rising from its middle.
    const t = 0.022;
    final yf = y1 + longTailFin;
    final fin = f('bumper.rear.longTail.fins', paint: true);
    for (final k in [1.0, -1.0]) {
      final zo = k * zs, zi = k * (zs - t);
      final oF = faceAt(y1, zs) + 0.02;
      // (Low at the bumper, sweeping up to its full height at the end:
      // a fin, not a wall.)
      final prof = [
        (oF, y1),
        (o1, y1),
        (o1, yf),
        (o1 - 0.16, yf),
        (oF + 0.35 * (o1 - oF), y1 + 0.18 * longTailFin),
      ];
      List<Vector3> side(double z) => [for (final (o, y) in prof) b.p(o, y, z)];
      fin.face(side(zo), skin.plain, toward: Vector3(0, 0, k));
      fin.face(side(zi), skin.plain, toward: Vector3(0, 0, -k));
      // (Its edges, all but the foot on the deck.)
      final so = side(zo), si = side(zi);
      for (var i = 1; i < prof.length; i++) {
        final j = (i + 1) % prof.length;
        final mid = (so[i] + so[j] + si[i] + si[j]) / 4.0;
        final c = (so[0] + so[2] + si[0] + si[2]) / 4.0;
        fin.face([so[i], so[j], si[j], si[i]], skin.plain, toward: mid - c);
      }
    }
    // The blade across between the fins' tops.
    final c0 = b.p(o1 - 0.16, yf - 0.04, -(zs - t));
    final c1 = b.p(o1, yf, zs - t);
    fin.box(
      Vector3(math.min(c0.x, c1.x), c0.y, c0.z),
      Vector3(math.max(c0.x, c1.x), c1.y, c1.z),
      skin.plain,
      skip: const {'-z', '+z'},
    );
  }

  // --- The exhaust --------------------------------------------------------

  /// A tip along [d] from [from] to [to]: its wall, its rolled edge and
  /// the dark inside. [rx], [ry]: its half sizes across and up.
  void _tip(
    Facets f,
    Vector3 from,
    Vector3 to,
    double rx,
    double ry, {
    Cover? wall,
    int n = 8,
  }) {
    final d = (to - from).normalized();
    final across = d.cross(_up).normalized(), upw = across.cross(d);
    List<Vector3> ring(Vector3 c, double k) => [
      for (var i = 0; i < n; i++)
        c +
            across * (rx * k * math.cos((i + 0.5) * 2 * math.pi / n)) +
            upw * (ry * k * math.sin((i + 0.5) * 2 * math.pi / n)),
    ];
    final outer0 = ring(from, 1), outer1 = ring(to, 1);
    final lip = ring(to, 0.74), deep = ring(to - d * 0.03, 0.74);
    f.loft([outer0, outer1], wall ?? _chrome, open: 'both');
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      f.face(
        [outer1[i], outer1[j], lip[j], lip[i]],
        wall ?? _chrome,
        toward: d,
      );
      final mid = (lip[i] + lip[j]) / 2.0;
      f.face([lip[i], lip[j], deep[j], deep[i]], _black, toward: to - mid);
    }
    f.face(deep, _black, toward: d);
  }

  void exhaust() {
    final mount =
        m.find(MountKind.exhaust, CarSide.left) ??
        m.find(MountKind.exhaust, CarSide.right) ??
        m.find(MountKind.exhaust);
    if (mount is! PointMount) return;
    if (!modelled && k.exhaust == Exhaust.stock) return;
    // (A show exhaust is laid round the car as built: pipes_build.dart.)
    if (k.exhaust.custom) return;
    final d = mount.facing.normalized();
    final r = mount.size / 2;
    // (A body with no cut-out for it: the pipe hangs under its tail.)
    final tailB = m.find(MountKind.bumperR);
    final at = tailB is BumperMount && tailB.own
        ? Vector3(
            mount.at.x,
            math.min(mount.at.y, tailB.sections.first.y - 1.4 * r - 0.006),
            mount.at.z,
          )
        : mount.at;
    final across = d.cross(_up).normalized();
    switch (k.exhaust) {
      case Exhaust.stock:
        _tip(
          f('exhaust'),
          at - d * 0.17,
          at - d * 0.045,
          r * 0.8,
          r * 0.8,
          wall: _iron,
          n: 6,
        );
      case Exhaust.singleRound:
        _tip(
          f('exhaust', extra: true),
          at - d * 0.16,
          at + d * 0.045,
          r * 1.35,
          r * 1.35,
        );
      case Exhaust.oval:
        _tip(
          f('exhaust', extra: true),
          at - d * 0.16,
          at + d * 0.045,
          r * 2.1,
          r * 1.15,
        );
      case Exhaust.twin:
        for (final s in [1.0, -1.0]) {
          final c = at + across * (s * (r * 1.05 + 0.004));
          _tip(
            f('exhaust', extra: true),
            c - d * 0.16,
            c + d * 0.045,
            r * 1.05,
            r * 1.05,
            n: 6,
          );
        }
      case Exhaust.centre:
        // A wide flat tip in the middle, a pair of round tips either
        // side of it, between a diffuser's fins where it has them.
        final c0 = Vector3(at.x, at.y, 0);
        final rb = m.find(MountKind.bumperR);
        final half = rb is BumperMount ? rb.sections.first.half : 0.5;
        final ex = f('exhaust', extra: true);
        _tip(ex, c0 - d * 0.16, c0 + d * 0.045, r * 1.9, r * 0.95);
        for (final s in [1.0, -1.0]) {
          for (final o in [1.0, -1.0]) {
            final c =
                Vector3(at.x, at.y, s * centrePairs * half) +
                across * (o * (r + 0.003));
            _tip(ex, c - d * 0.16, c + d * 0.045, r, r, n: 6);
          }
        }
      case Exhaust.sideExit:
        final sill = m.find(MountKind.sill, mount.side);
        if (sill is! LineMount) return;
        // Out under the sill, just ahead of the rear wheel.
        final out = sill.outward.normalized();
        final along = (sill.line.last - sill.line.first).normalized();
        final c =
            sill.line.last -
            along * 0.1 +
            Vector3(0, sill.groundHeight - 0.036 - sill.line.last.y, 0);
        final way = (out + along * 0.35).normalized();
        _tip(
          f('exhaust', extra: true),
          c - way * 0.14,
          c + way * 0.03,
          r * 1.2,
          r * 1.2,
        );
      case Exhaust.highExit:
        // A round stack bent up the rear corner, behind the wheel, on
        // two brackets; its mouth cut at a slant, heat-tinted below it.
        ArchMount? arch;
        for (final a in m.arches) {
          if (a.axle == Axle.rear && a.side == mount.side) arch = a;
        }
        if (arch == null) return;
        final side = arch.side.sign;
        final halfW = arch.hub.z.abs() + arch.maxWheelWidth / 2;
        const r = 0.027, t = 2 * r, bend = 0.07, c45 = 0.2929;
        final x = arch.hub.x + d.x.sign * (arch.archRadius + 0.05);
        // The body's half width where the stack stands: the tail's
        // corners may be cut off.
        var zBody = halfW, yb = at.y;
        final rb = m.find(MountKind.bumperR);
        if (rb is BumperMount) {
          final xf = x - d.x.sign * t / 2;
          zBody = 0;
          for (final s in rb.sections) {
            final cx = rb.outward.x.sign * s.out;
            final k = (s.end.x - cx).abs() < 1e-6
                ? 0.0
                : ((s.end.x - xf) / (s.end.x - cx)).clamp(0.0, 1.0);
            zBody = math.max(zBody, s.end.z + (s.half - s.end.z) * k);
          }
          yb = rb.sections.first.y - flushGap - t / 2;
        }
        final roof = m.find(MountKind.roof);
        final tailS = m.find(MountKind.tailSocket, mount.side);
        var top = roof is PanelMount
            ? roof.outline.map((p) => p.y).reduce(math.max) - 0.1
            : 1.2;
        var zTop = roof is PanelMount
            ? roof.outline.map((p) => p.z.abs()).reduce(math.max) + 0.13
            : zBody;
        var waist = yb + 0.4;
        if (tailS is OpeningMount) {
          waist = tailS.centre.y + tailS.height / 2 + 0.05;
          top = math.min(top, waist + 0.5);
        }
        final z0 = zBody + 0.018 + r;
        zTop = zTop.clamp(z0 - 0.12, z0);
        Vector3 p(double y, double z) => Vector3(x, y, side * z);
        // From under the corner, up the side, leaning in with the cabin
        // above the waist.
        final tube = _round(r, 6);
        final rings = _rings(
          [
            p(yb, z0 - 0.2),
            p(yb, z0 - bend),
            p(yb + bend * c45, z0 - bend * c45),
            p(yb + bend, z0),
            p(waist, z0),
          ],
          Vector3(1, 0, 0),
          tube,
        );
        final lean = p(top, zTop) - p(waist, z0);
        // (The mouth: its outer side cut lower.)
        rings.add([
          for (final v in rings.last)
            v + lean + _up * ((z0 - v.z * side) * 0.7),
        ]);
        final pipe = f('exhaust', extra: true);
        pipe.loft(
          rings,
          Mapped((q) => Atlas.heat.at(0.5, (top - q.y) / 0.26)),
          cap: _black,
        );
        for (final y in [yb + bend + 0.07, waist - 0.07]) {
          pipe.box(
            Vector3(x - 0.02, y - 0.016, side * (zBody + flushGap)),
            Vector3(x + 0.02, y + 0.016, side * (z0 - r * 0.866 - flushGap)),
            _iron,
            skip: const {'-z', '+z'},
          );
        }
      default:
        break;
    }
  }
}
