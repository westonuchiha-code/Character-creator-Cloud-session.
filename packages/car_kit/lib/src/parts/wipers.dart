/// The windscreen wipers and the washers' nozzles: on every car, each
/// blade its own part that opens ([wiperIds]: 0 lying along the glass's
/// foot, 1 swept all the way over), built on the pane as it is really
/// there (cut, moved or leant), so one builder serves every body.
///
/// They sweep together, as most cars' do: each is hinged at its driver's
/// end, the driver's blade going up to the driver's own pillar. They lie
/// close on the glass (all of them within [wiperReach] of it), and are bent
/// off it with a broken windscreen (damage/damage.dart).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'extras_build.dart' show ShellProbe;

/// The parts, by the side each is hinged on ('driver': next to the
/// driver's pillar; the other in the middle).
const wiperIds = ['wiper.driver', 'wiper.middle'];

/// How far off the glass anything of a wiper comes (metres).
const wiperReach = 0.024;

/// Seconds for a sweep over and back, slow and fast.
const wiperSeconds = (slow: 1.4, fast: 0.9);

/// How far a washer's jet lands up the glass (0 its foot, 1 its top).
const washerLands = 0.6;

final _rubber = Fitted(Atlas.well), _nozzle = Fitted(Atlas.trim);

/// The windscreen as a flat pane: its foot's middle, the ways across it
/// (the car's right), up it and out of it, its height up its slope, and
/// its half width at its foot and top.
class ScreenPane {
  ScreenPane._(
    this.foot,
    this.up,
    this.out,
    this.tall,
    this.footHalf,
    this.topHalf,
  );

  /// Null: no windscreen in [pieces].
  static ScreenPane? of(Iterable<CarPiece> pieces) {
    final p = pieces.where((p) => p.name == 'glass.windscreen').firstOrNull;
    if (p == null) return null;
    final q = p.mesh.positions;
    final pts = [
      for (var i = 0; i + 2 < q.length; i += 3)
        Vector3(q[i], q[i + 1], q[i + 2]) + p.position,
    ];
    final y0 = pts.map((v) => v.y).reduce(math.min);
    final y1 = pts.map((v) => v.y).reduce(math.max);
    if (y1 - y0 < 0.15) return null;
    (double, double) row(double y) {
      final at = pts.where((v) => (v.y - y).abs() < 0.01);
      return (
        at.map((v) => v.x).reduce(math.max),
        at.map((v) => v.z.abs()).reduce(math.max),
      );
    }

    final (x0, h0) = row(y0);
    final (x1, h1) = row(y1);
    final foot = Vector3(x0, y0, 0);
    final up = Vector3(x1, y1, 0) - foot;
    final tall = up.length;
    up.normalize();
    return ScreenPane._(foot, up, Vector3(up.y, -up.x, 0), tall, h0, h1);
  }

  final Vector3 foot, up, out;
  final double tall, footHalf, topHalf;

  /// The point [z] across, [v] metres up the slope, [n] off the glass.
  Vector3 at(double z, double v, [double n = 0]) =>
      foot + Vector3(0, 0, z) + up * v + out * n;

  /// Its half width [v] metres up.
  double half(double v) => footHalf + (topHalf - footHalf) * v / tall;
}

/// One wiper as laid out on [pane]: its hinge ([z] across, [v] up), its
/// blade from [from] to [to] metres along it, [parked] radians up from
/// lying straight across, and how far it sweeps.
class WiperPlan {
  const WiperPlan(
    this.id,
    this.z,
    this.v,
    this.from,
    this.to,
    this.parked,
    this.sweep,
    this.side,
  );
  final String id;
  final double z, v, from, to, parked, sweep;

  /// The driver's side (1 the car's right, -1 its left): the blades lie
  /// away from it and sweep up to it.
  final double side;

  /// The two of a car whose driver sits on [driver].
  static List<WiperPlan> of(ScreenPane pane, CarSide driver) {
    final k = driver.sign.toDouble();
    const v = 0.022, parked = 0.035, edge = 0.03;
    final hinge = pane.footHalf - 0.07;
    // (The driver's stops short of the middle one's hinge.)
    const middle = -0.02;
    final first = math.min(hinge - middle - 0.035, pane.tall - v - edge);
    final second = math.min(pane.footHalf + middle - edge, first);
    // How far the driver's goes before its tip meets the pillar.
    var sweep = 0.0;
    for (var a = parked; a < 2.2; a += 0.01) {
      final up = v + first * math.sin(a);
      final across = hinge - first * math.cos(a);
      if (across > pane.half(up) - edge) break;
      sweep = a - parked;
    }
    return [
      WiperPlan(
        wiperIds[0],
        k * hinge,
        v,
        first * 0.2,
        first,
        parked,
        sweep,
        k,
      ),
      WiperPlan(
        wiperIds[1],
        k * middle,
        v,
        second * 0.2,
        second,
        parked,
        sweep,
        k,
      ),
    ];
  }

  /// The point [r] metres along it when it is [open] of the way over
  /// (0..1), [n] off the glass and [w] to its upper side.
  Vector3 at(ScreenPane pane, double r, double open, [double n = 0, w = 0.0]) {
    final a = parked + sweep * open;
    return pane.at(
      z - side * (r * math.cos(a) + w * math.sin(a)),
      v + r * math.sin(a) + w * math.cos(a),
      n,
    );
  }

  /// The part that turns it.
  CarMover mover(ScreenPane pane) => CarMover(
    id,
    pane.at(z, v),
    // (Turned from lying away from the driver, up and over to them.)
    pane.out * side,
    sweep,
  );
}

/// The wipers and the nozzles on the car made of [shell] and [kit], and
/// the parts that turn the wipers (nothing without a windscreen).
(List<CarPiece>, List<CarMover>) buildWipers(
  Iterable<CarPiece> shell,
  Iterable<CarPiece> kit,
  CarSide driver,
) {
  final pane = ScreenPane.of(shell);
  if (pane == null) return (const [], const []);
  final pieces = <CarPiece>[];
  final plans = WiperPlan.of(pane, driver);
  Facets facets() => Facets(page: pageTexels.toDouble());
  for (final w in plans) {
    final f = facets();
    // (Three-sided, both: a few triangles a wiper.)
    List<Vector3> ring(double r, double wide, double foot, double top) => [
      w.at(pane, r, 0, foot, -wide),
      w.at(pane, r, 0, foot, wide),
      w.at(pane, r, 0, top),
    ];
    // The arm's underside rises from the glass at the hinge to clear the
    // blade where it holds it; the blade's inner end stays under that.
    final hold = (w.from + w.to) / 2;
    const hinge = -0.014, clear = 0.0135;
    final inner =
        flushGap +
        (clear - flushGap) * (w.from - hinge) / (hold - hinge) -
        0.0005;
    // The blade: rubber on the glass, narrowing off it.
    f.loft(
      [ring(w.from, 0.01, flushGap, inner), ring(w.to, 0.01, flushGap, 0.013)],
      _rubber,
      open: 'first',
    );
    // The arm: wide at its hinge on the glass's foot, thin where it
    // holds the blade.
    f.loft(
      [
        ring(hinge, 0.015, flushGap, wiperReach - 0.002),
        ring(hold, 0.006, clear, wiperReach - 0.004),
      ],
      _rubber,
      open: 'last',
    );
    // (On the pane: it sorts before the glass, not by their middles.)
    f.sortBy = pane.out * 0.06;
    final mover = w.mover(pane);
    pieces.add(CarPiece(w.id, f.build(), mover: mover.id, extra: true));
  }
  // The nozzles: on the bonnet (or the panel) just ahead of the glass.
  final all = [...shell, ...kit];
  for (final (at, n, mover, side) in washerSpots(pane, all)) {
    final along = n.cross(Vector3(0, 0, 1))..normalize();
    final f = facets();
    Vector3 p(double a, double z, double h) =>
        at + along * a + Vector3(0, 0, z) + n * h;
    // (A little pyramid, its foot on the panel.)
    final tip = p(-0.004, 0, 0.015);
    const r = 0.013;
    final foot = [
      p(-r, -r, flushGap),
      p(r, -r, flushGap),
      p(r, r, flushGap),
      p(-r, r, flushGap),
    ];
    for (var i = 0; i < 4; i++) {
      final a = foot[i], b = foot[(i + 1) % 4];
      f.face([a, b, tip], _nozzle, toward: (a + b) / 2 - at);
    }
    f.sortBy = n * 0.06;
    pieces.add(
      CarPiece(
        'washer.${side > 0 ? 'right' : 'left'}',
        f.build(),
        mover: mover,
        extra: true,
      ),
    );
  }
  return (pieces, [for (final w in plans) w.mover(pane)]);
}

/// Where the nozzles stand: the place, the way the panel faces there, the
/// part it rides on and its side.
List<(Vector3, Vector3, String?, int)> washerSpots(
  ScreenPane pane,
  List<CarPiece> on,
) {
  final out = <(Vector3, Vector3, String?, int)>[];
  // (A bonnet runs forward from the glass; a cab-over's nose drops from
  // it, and is met from the front.)
  final solid = [
    for (final p in on)
      if (!p.glass && !p.name.startsWith('mirror') && p.name != 'aerial') p,
  ];
  final top = ShellProbe(solid, 1, 1, fitted: true);
  final front = ShellProbe(solid, 0, 1, fitted: true);
  for (final s in const [1, -1]) {
    final z = s * pane.footHalf * 0.42;
    Vector3? found, n;
    String? rides;
    for (var d = 0.07; d < 0.26; d += 0.02) {
      final x = pane.foot.x + d;
      final y = top.at(x, z);
      final y1 = top.at(x + 0.02, z), y0 = top.at(x - 0.02, z);
      if (y == null || y0 == null || y1 == null) continue;
      if ((y1 - y0).abs() > 0.03 || (y - pane.foot.y).abs() > 0.12) continue;
      final at = Vector3(x, y, z);
      // (All of its foot on the one panel, not over a shut line.)
      final on = _under(solid, at, 1);
      if (_under(solid, Vector3(x - 0.02, y0, z), 1) != on ||
          _under(solid, Vector3(x + 0.02, y1, z), 1) != on) {
        continue;
      }
      // (On the bonnet itself where there is one, else on what is first
      // ahead of the glass.)
      if (found != null && on != 'bonnet') continue;
      found = at;
      n = Vector3(-(y1 - y0), 0.04, 0)..normalize();
      rides = on;
      if (on == 'bonnet') break;
    }
    if (found == null) {
      for (final d in const [0.05, 0.07, 0.1, 0.13]) {
        final y = pane.foot.y - d;
        final x = front.at(y, z);
        final x1 = front.at(y + 0.02, z), x0 = front.at(y - 0.02, z);
        if (x == null || x0 == null || x1 == null) continue;
        if ((x1 - x0).abs() > 0.05) continue;
        found = Vector3(x, y, z);
        n = Vector3(0.04, -(x1 - x0), 0)..normalize();
        rides = _under(solid, found, 0);
        break;
      }
    }
    if (found == null || n == null) continue;
    out.add((found, n, rides, s));
  }
  return out;
}

/// The part the panel at [at] opens with (null: none): of the piece seen
/// there along [axis], as [ShellProbe] sees it.
String? _under(List<CarPiece> on, Vector3 at, int axis) {
  for (final p in on) {
    if (p.mover == null) continue;
    final seen = ShellProbe([p], axis, 1, fitted: true);
    final c = axis == 1 ? seen.at(at.x, at.z) : seen.at(at.y, at.z);
    if (c != null && (c - at.storage[axis]).abs() < 1e-5) return p.mover;
  }
  return null;
}

/// What a game needs to run them ('wipers'; car space, metres; EXPORTS.md,
/// Cars: Wipers): the glass's corners and the way it faces, each blade's
/// part, hinge, length and sweep, and each jet: its nozzle, where on the
/// glass it lands, and the way and the speed it leaves at to get there.
Map<String, Object?>? wipersGameData(CarModel m) {
  final pane = ScreenPane.of(m.undamaged);
  if (pane == null) return null;
  double r(double v) => (v * 1000).round() / 1000;
  List<double> v3(Vector3 v) => [r(v.x), r(v.y), r(v.z)];
  final plans = WiperPlan.of(pane, m.mounts.cabin.driverSide);
  return {
    'glass': {
      'node': 'glass.windscreen',
      // (Its foot from left to right, then its top from right to left.)
      'corners': [
        v3(pane.at(-pane.footHalf, 0)),
        v3(pane.at(pane.footHalf, 0)),
        v3(pane.at(pane.topHalf, pane.tall)),
        v3(pane.at(-pane.topHalf, pane.tall)),
      ],
      'out': v3(pane.out),
    },
    'blades': [
      for (final w in plans)
        {
          'node': w.id,
          'hinge': v3(pane.at(w.z, w.v)),
          'from': r(w.from),
          'to': r(w.to),
          'parked': v3(
            w.at(pane, w.to, 0) - w.at(pane, 0, 0)
              ..normalize(),
          ),
          'sweep': r(w.sweep),
        },
    ],
    'seconds': {'slow': wiperSeconds.slow, 'fast': wiperSeconds.fast},
    'washers': [
      for (final p in m.undamaged)
        if (p.name.startsWith('washer.')) _jet(p, pane, r, v3),
    ],
  };
}

Map<String, Object?> _jet(
  CarPiece p,
  ScreenPane pane,
  double Function(double) r,
  List<double> Function(Vector3) v3,
) {
  final b = p.mesh.bounds;
  final at = Vector3((b[0] + b[3]) / 2, b[4], (b[2] + b[5]) / 2) + p.position;
  final lands = pane.at(at.z, pane.tall * washerLands, 0);
  // (Thrown so that it is there in a quarter of a second: a fast, flat
  // arc that the wind does not carry off.)
  const seconds = 0.25, g = 9.81;
  final go = (lands - at) / seconds + Vector3(0, g * seconds / 2, 0);
  return {
    'node': p.name,
    'position': v3(at),
    'lands': v3(lands),
    'direction': v3(go.normalized()),
    'speed': r(go.length),
    'seconds': seconds,
  };
}
