/// The underglow and the under-dash glow, built from the body's mounts:
/// a frosted tube under each sill (and, for a full set, one across ahead
/// of the front wheels and one behind the rear ones), and the fall of
/// their light on the ground, a soft patch drawn on layer -1 (over the
/// ground's base, layer -2). The tubes are lamps ([CarLamp]: 'glow.*');
/// the patch is drawn only while they are on.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../lights.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'engine_build.dart' show exhaustInlet;
import 'kit.dart';
import 'kit_build.dart' show centrePairs, diffuserFins;
import 'lights_paint.dart';
import 'service.dart';

/// A glow tube's radius.
const glowTubeR = 0.011;

/// How far the light falls on the ground out from a tube.
const glowReach = 0.55;

/// The ground patch's height (over the ground; it is drawn on layer -1).
const glowGroundY = 0.002;

/// How far a tube hangs under the body (its top a few mm under).
const _hang = glowTubeR + 0.005;

/// How far in from the sill's line the side tubes run.
const _inset = 0.07;

/// How far the end tubes stand off the largest wheel an arch takes, and
/// the least they stand inside the bumper's face.
const _endGap = 0.025, _faceGap = 0.03;

final _up = Vector3(0, 1, 0);

/// The tubes of a full underglow: ahead of the front wheels, behind the
/// rear ones (null: there is no room), each (x, y, half width).
(double, double, double)? _end(CarMounts m, Axle axle) {
  ArchMount? arch;
  for (final a in m.arches) {
    if (a.axle == axle && a.side == CarSide.right) arch = a;
  }
  final sill = m.find(MountKind.sill, CarSide.right);
  final bumper = m.find(
    axle == Axle.front ? MountKind.bumperF : MountKind.bumperR,
  );
  if (arch == null || sill is! LineMount || bumper is! BumperMount) {
    return null;
  }
  final way = axle == Axle.front ? 1.0 : -1.0;
  final x = arch.hub.x + way * (arch.maxWheelRadius + _endGap);
  // The bumper's face: the tube stays well inside it.
  final face = bumper.sections.first.out * way;
  if ((face - x) * way < _faceGap) return null;
  final y = math.min(sill.groundHeight, bumper.sections.first.y) - _hang;
  if (y < 0.05) return null;
  return (x, y, sill.line.first.z.abs() - _inset);
}

/// Why the underglow [u] cannot go on a body with the mounts [m] (null:
/// it can): its tubes need sills long enough and room under them; a
/// full set needs room ahead of the front wheels and behind the rear.
String? fitUnderglow(CarMounts m, Underglow u) {
  if (u == Underglow.none) return null;
  final sill = m.find(MountKind.sill, CarSide.right);
  if (sill is! LineMount) return 'Needs sills';
  if (sill.length < 0.6) {
    return 'Needs sills at least 600 mm long '
        '(these: ${(sill.length * 1000).round()} mm)';
  }
  if (sill.groundHeight - _hang < 0.05) {
    return 'Needs ${((0.05 + _hang) * 1000).round()} mm under the sills '
        '(here: ${(sill.groundHeight * 1000).round()} mm)';
  }
  if (u == Underglow.full) {
    if (_end(m, Axle.front) == null) {
      return 'Needs room for a tube ahead of the front wheels';
    }
    if (_end(m, Axle.rear) == null) {
      return 'Needs room for a tube behind the rear wheels';
    }
  }
  return null;
}

String? fitSideGlow(CarMounts m) => fitUnderglow(m, Underglow.sides);
String? fitFullGlow(CarMounts m) => fitUnderglow(m, Underglow.full);

/// The under-dash glow needs a dash: a cabin.
String? fitDashGlow(CarMounts m) =>
    m.has(MountKind.cabin) ? null : 'Needs a cabin';

/// The glow's pieces: [body] stands with the body (lifted to its ride
/// height), [ground] stays on the ground.
class GlowPieces {
  const GlowPieces(this.body, this.ground);
  final List<CarPiece> body, ground;
}

/// The underglow [u] and the under-dash glow [dash] on a body with the
/// mounts [m]. [kit]: what is under the tail (the exhaust's tip keeps
/// the rear tube apart); [exhaust]: the car has a tail pipe. The patch
/// is on the ground (y 0), the tubes where the mounts say.
GlowPieces buildGlow(
  Underglow u,
  DashGlow dash,
  CarMounts m, {
  required KitSpec kit,
  bool exhaust = true,
  bool modelled = true,
}) {
  final body = <CarPiece>[];
  final ground = <CarPiece>[];
  if (u != Underglow.none && fitUnderglow(m, u) == null) {
    final tubes = Facets(page: pageTexels.toDouble());
    // Each tube's line on the ground, for the patch.
    final lines = <(Vector3, Vector3)>[];
    final sides = <double>[];
    for (final side in [CarSide.right, CarSide.left]) {
      final sill = m.find(MountKind.sill, side);
      if (sill is! LineMount) continue;
      final l0 = sill.line.first, l1 = sill.line.last;
      final along = (l1 - l0).normalized();
      final len = (l1 - l0).length;
      final o = sill.outward.normalized();
      final y = sill.groundHeight - _hang;
      Vector3 p(double t) => l0 + along * t + _up * (y - l0.y) - o * _inset;
      // (A side exit's pipe comes out under the sill before the rear
      // wheel: the tube stops short of it.)
      final short =
          exhaust &&
          kit.exhaust.atSill &&
          m.find(MountKind.exhaust, side) != null;
      final a = p(0.12), b = p(len - (short ? 0.34 : 0.12));
      _tube(tubes, a, b);
      lines.add((a, b));
      sides.add(a.z);
    }
    if (u == Underglow.full) {
      final f = _end(m, Axle.front)!, r = _end(m, Axle.rear)!;
      _tube(tubes, Vector3(f.$1, f.$2, -f.$3), Vector3(f.$1, f.$2, f.$3));
      // The rear one kept apart where the tail pipe comes out, round a
      // tow hitch's receiver and between a diffuser's fins.
      final gaps = <(double, double)>[];
      final pipe = exhaust && !kit.exhaust.atSill
          ? exhaustInlet(kit, m, modelled: modelled)
          : null;
      if (pipe != null && !kit.exhaust.atCorner) {
        final w = kit.exhaust == Exhaust.takeyariOrgan
            ? 0.16
            : (kit.exhaust.paired ? 0.14 : 0.1);
        gaps.add((pipe.$1.z - w, pipe.$1.z + w));
        // (A centre cluster: its two pairs too.)
        final rb = m.find(MountKind.bumperR);
        if (kit.exhaust == Exhaust.centre && rb is BumperMount) {
          final zp = centrePairs * rb.sections.first.half;
          gaps.add((zp - 0.08, zp + 0.08));
          gaps.add((-zp - 0.08, -zp + 0.08));
        }
        // (Four tips, crossed pipes, organ pipes: the other corner too.)
        if (kit.exhaust == Exhaust.quad ||
            kit.exhaust == Exhaust.takeyariCross ||
            kit.exhaust == Exhaust.takeyariOrgan) {
          gaps.add((-pipe.$1.z - w, -pipe.$1.z + w));
        }
      }
      final bumper = m.find(MountKind.bumperR);
      if (bumper is BumperMount) {
        final half = bumper.sections.first.half;
        if (kit.bumperR == RearBumper.towHitch) gaps.add((-0.07, 0.07));
        if (kit.bumperR == RearBumper.diffuser) {
          for (final a in diffuserFins) {
            gaps.add((a * half - 0.03, a * half + 0.03));
          }
        }
      }
      gaps.sort((a, b) => a.$1.compareTo(b.$1));
      var z0 = -r.$3;
      for (final (g0, g1) in [...gaps, (r.$3, r.$3)]) {
        if (math.min(g0, r.$3) - z0 > 0.06) {
          _tube(
            tubes,
            Vector3(r.$1, r.$2, z0),
            Vector3(r.$1, r.$2, math.min(g0, r.$3)),
          );
        }
        z0 = math.max(z0, g1);
      }
      ground.add(
        CarPiece(
          'glow.ground',
          _loopPatch(r.$1, f.$1, math.max(f.$3, r.$3)),
          extra: true,
          ground: true,
        ),
      );
    } else {
      final g = Facets(page: pageTexels.toDouble());
      for (final (a, b) in lines) {
        _bandPatch(g, a, b, a.z.sign);
      }
      ground.add(CarPiece('glow.ground', g.build(), extra: true, ground: true));
    }
    body.add(CarPiece('glow.under', tubes.build()));
  }
  if (dash == DashGlow.on && m.has(MountKind.cabin)) {
    final c = m.cabin;
    final tubes = Facets(page: pageTexels.toDouble());
    final x = c.dashX + 0.03, y = c.dashLowY - 0.03;
    final hw = c.doorHalfWidth - 0.12;
    // Across under the dash, apart round the steering column.
    final col = c.driverSeat.hip.z;
    for (final (z0, z1) in [
      (-hw, math.min(hw, col - 0.09)),
      (math.max(-hw, col + 0.09), hw),
    ]) {
      if (z1 - z0 > 0.08) {
        _tube(tubes, Vector3(x, y, z0), Vector3(x, y, z1));
      }
    }
    body.add(CarPiece('glow.dash', tubes.build()));
  }
  return GlowPieces(body, ground);
}

/// A four-sided frosted tube from [a] to [b] (a diamond: thin as it is,
/// more sides would not show), capped: each face its row of the tube's
/// tile by how it faces (pale on top, darker under).
void _tube(Facets f, Vector3 a, Vector3 b) {
  final along = (b - a).normalized();
  var side = along.cross(_up);
  if (side.length < 1e-6) side = Vector3(1, 0, 0);
  side.normalize();
  final up = side.cross(along).normalized();
  const n = 4;
  List<Vector3> ring(Vector3 c) => [
    for (var i = 0; i < n; i++)
      c +
          side * (glowTubeR * math.cos(i * 2 * math.pi / n)) +
          up * (glowTubeR * math.sin(i * 2 * math.pi / n)),
  ];
  final t = Atlas.glowTube;
  // (Cut in lengths: long faces sort badly beside small parts.)
  final cuts = math.max(1, ((b - a).length / 0.5).ceil());
  for (var c = 0; c < cuts; c++) {
    final ca = a + (b - a) * (c / cuts), cb = a + (b - a) * ((c + 1) / cuts);
    final r0 = ring(ca), r1 = ring(cb);
    for (var i = 0; i < n; i++) {
      final j = (i + 1) % n;
      final q = [r0[i], r0[j], r1[j], r1[i]];
      final mid = q.fold(Vector3.zero(), (s, v) => s + v) / 4.0;
      final m = (ca + cb) / 2.0;
      final out = mid - m - along * (mid - m).dot(along);
      final v = (0.5 - 0.48 * out.normalized().y).clamp(0.0, 1.0);
      final uv = t.at(0.5, v);
      f.face(q, Mapped((_) => uv), toward: out, lamp: true);
    }
  }
  final r0 = ring(a), r1 = ring(b);
  final mid = t.at(0.5, 0.5);
  f.face(r0, Mapped((_) => mid), toward: -along, lamp: true);
  f.face(r1, Mapped((_) => mid), toward: along, lamp: true);
}

/// The ground's texel for a point [d] metres from a tube.
(double, double) _fade(double d) =>
    Atlas.glowFade.at((d / glowReach).clamp(0.0, 1.0), 0.5);

/// The patch round a side tube from [a] to [b] on the ground: out from
/// the car (side [out]: 1 right, -1 left) by [glowReach], in under it
/// by less; rounded ends.
void _bandPatch(Facets g, Vector3 a, Vector3 b, double out) {
  const h = glowGroundY;
  final a0 = Vector3(a.x, h, a.z), b0 = Vector3(b.x, h, b.z);
  final o = Vector3(0, 0, out);
  const inner = 0.3;
  // The distance from the tube's line (projected on the ground).
  double dist(Vector3 p) {
    final ab = b0 - a0;
    final t = ((p - a0).dot(ab) / ab.length2).clamp(0.0, 1.0);
    final q = a0 + ab * t;
    return math.sqrt(math.pow(p.x - q.x, 2) + math.pow(p.z - q.z, 2));
  }

  final map = Mapped((p) => _fade(dist(p)));
  final upFace = _up;
  g.face(
    [a0, b0, b0 + o * glowReach, a0 + o * glowReach],
    map,
    toward: upFace,
    lamp: true,
  );
  g.face(
    [a0, b0, b0 - o * inner, a0 - o * inner],
    map,
    toward: upFace,
    lamp: true,
  );
  // The ends: half discs, from out to in.
  for (final (c, way) in [
    (a0, (a0 - b0).normalized()),
    (b0, (b0 - a0).normalized()),
  ]) {
    const k = 5;
    final rim = <Vector3>[];
    for (var i = 0; i <= k; i++) {
      final t = i / k;
      final ang = t * math.pi;
      final r = glowReach + (inner - glowReach) * t;
      rim.add(c + way * (math.sin(ang) * r) + o * (math.cos(ang) * r));
    }
    for (var i = 0; i < k; i++) {
      g.face([c, rim[i], rim[i + 1]], map, toward: upFace, lamp: true);
    }
  }
}

/// The patch round a full set: a rectangle from [x0] (rear) to [x1]
/// (front), [hz] either side, its light falling off out from it by
/// [glowReach], round at the corners; under the car softer.
Mesh _loopPatch(double x0, double x1, double hz) {
  final g = Facets(page: pageTexels.toDouble());
  const h = glowGroundY;
  double dist(Vector3 p) {
    final dx = math.max(0.0, math.max(x0 - p.x, p.x - x1));
    final dz = math.max(0.0, p.z.abs() - hz);
    return math.sqrt(dx * dx + dz * dz);
  }

  final edge = Mapped((p) => _fade(dist(p)));
  final under = Mapped((_) => _fade(glowReach * 0.25));
  Vector3 v(double x, double z) => Vector3(x, h, z);
  final corners = [v(x1, hz), v(x1, -hz), v(x0, -hz), v(x0, hz)];
  // Under the car: softer, cut so no face runs long.
  for (var i = 0; i < 4; i++) {
    final xa = x0 + (x1 - x0) * i / 4, xb = x0 + (x1 - x0) * (i + 1) / 4;
    g.face(
      [v(xb, hz), v(xb, -hz), v(xa, -hz), v(xa, hz)],
      under,
      toward: _up,
      lamp: true,
    );
  }
  // Out from each side, and round each corner.
  for (var i = 0; i < 4; i++) {
    final a = corners[(i + 3) % 4], b = corners[i];
    // The edge from a to b faces outs[...]: the side between them.
    final o = _sideOut(a, b, x0, x1);
    g.face(
      [a, b, b + o * glowReach, a + o * glowReach],
      edge,
      toward: _up,
      lamp: true,
    );
    // The corner at b: from this side's out round to the next one's.
    final next = _sideOut(b, corners[(i + 1) % 4], x0, x1);
    const k = 3;
    final a0 = math.atan2(o.z, o.x), a1 = math.atan2(next.z, next.x);
    var da = a1 - a0;
    while (da > math.pi) {
      da -= 2 * math.pi;
    }
    while (da < -math.pi) {
      da += 2 * math.pi;
    }
    for (var s = 0; s < k; s++) {
      final t0 = a0 + da * s / k, t1 = a0 + da * (s + 1) / k;
      g.face(
        [
          b,
          b + Vector3(math.cos(t0), 0, math.sin(t0)) * glowReach,
          b + Vector3(math.cos(t1), 0, math.sin(t1)) * glowReach,
        ],
        edge,
        toward: _up,
        lamp: true,
      );
    }
  }
  return g.build();
}

/// Which way is out of the rectangle across its edge from [a] to [b].
Vector3 _sideOut(Vector3 a, Vector3 b, double x0, double x1) {
  final mid = (a + b) / 2.0;
  if ((a.x - b.x).abs() < 1e-9) {
    return Vector3((mid.x - (x0 + x1) / 2).sign, 0, 0);
  }
  return Vector3(0, 0, mid.z.sign);
}

/// Each light of [pieces] as a game needs it (car space, metres): its
/// kind ('head', 'high', 'tail', 'brake', 'reverse', 'indicator', 'fog',
/// 'roof', 'dash', 'underglow', 'dashGlow'), its side (-1 left, 1 right,
/// 0 the middle), where it is (its lens's middle), which way it shines
/// and its colour (opaque ARGB). A tail lamp is its brake lamp too: it is
/// listed as both.
List<Map<String, Object?>> lightsGameData(
  List<CarPiece> pieces, {
  required KitSpec kit,
  required int glow,
  ServiceSpec? service,
  List<CarMover> movers = const [],
}) {
  double r(double v) => (v * 1000).round() / 1000;
  final out = <Map<String, Object?>>[];
  for (final p in pieces) {
    final lamp = p.lamp;
    if (lamp == null) continue;
    final m = p.mesh;
    final b = m.bounds;
    final at =
        Vector3((b[0] + b[3]) / 2, (b[1] + b[4]) / 2, (b[2] + b[5]) / 2) +
        p.position;
    // Which way it faces: its faces' normals together.
    final n = Vector3.zero();
    for (var i = 0; i < m.normals.length; i += 3) {
      n.add(Vector3(m.normals[i], m.normals[i + 1], m.normals[i + 2]));
    }
    final glows = lamp.kind == LampKind.glow || lamp.kind == LampKind.dashGlow;
    var way = glows || n.length < 1e-6 ? Vector3(0, -1, 0) : n.normalized();
    // A lamp that rides on a part that opens (a pop-up lamp's box) is
    // given as it is with the part open: where it shines from.
    final own = movers.where((v) => v.id == p.mover).firstOrNull;
    // (One on a part of its own on that: up as it is with that part open
    // and its own not.)
    final rides = movers.where((v) => v.id == own?.on).firstOrNull ?? own;
    if (rides != null && rides.slide == null) {
      // (As the live car's pose turns the part's node.)
      final turn = Quaternion.axisAngle(
        rides.axis.normalized(),
        rides.angle,
      ).asRotationMatrix();
      at.setFrom(rides.pivot + turn.transformed(at - rides.pivot));
      way = turn.transformed(way);
    }
    final head = kit.covers == LightCovers.yellow ? 0xFFFFE07A : headLight;
    Map<String, Object?>? beam(
      int color, {
      bool brake = false,
      bool main = false,
    }) {
      final l = LampBeam.of(lamp.kind, p.name, brake: brake, main: main);
      if (l == null) return null;
      final aim = l.aim(way, ahead: lamp.kind != LampKind.indicator);
      // (Smoked covers over the headlamps let less through.)
      final smoked =
          kit.covers == LightCovers.smoked && p.name.startsWith('light.head.');
      return {
        'colour':
            '#${(color & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
        'range': l.range,
        'inner': l.inner,
        'cone': l.cone,
        'strength': r(l.strength * (smoked ? 0.6 : 1)),
        'direction': [r(aim.x), r(aim.y), r(aim.z)],
        'width': r(b[5] - b[2]),
      };
    }

    void add(String kind, int color) => out.add({
      'kind': kind,
      'node': p.name,
      'side': lamp.side,
      'position': [r(at.x), r(at.y), r(at.z)],
      'direction': [r(way.x), r(way.y), r(way.z)],
      'color': color,
      // (Hidden in the body until the part it rides on is open.)
      if (rides != null) 'behind': rides.id,
      // (And again when its own lid is shut.)
      if (own != null && own != rides) 'shutBy': own.id,
      // (What it throws on the world: [LampBeam].)
      'beam': ?beam(color, brake: kind == 'brake'),
      if (kind == 'head' && p.name.startsWith('light.head.'))
        'highBeam': ?beam(color, main: true),
    });
    switch (lamp.kind) {
      case LampKind.head:
        add('head', head);
      case LampKind.high:
        add('high', head);
      case LampKind.indicator:
        add('indicator', indicatorAmber);
      case LampKind.tail:
        add('tail', tailRed);
        add('brake', tailRed);
      case LampKind.reverse:
        add('reverse', reverseWhite);
      case LampKind.fog:
        add('fog', kit.fogs.yellow ? fogYellow : headLight);
      case LampKind.roof:
        add('roof', headLight);
      case LampKind.dash:
        add('dash', dialGlow);
      case LampKind.glow:
        add('underglow', glow);
      case LampKind.dashGlow:
        add('dashGlow', glow);
      // (A taxi's sign and meter, a patrol car's beacons: their colours
      // are the design's, in the game data's 'service'.)
      case LampKind.sign:
        add('sign', service?.sign ?? headLight);
      case LampKind.meter:
        add('meter', meterGlow);
      case LampKind.beacon:
        add(
          'beacon',
          (lamp.side > 0 ? service?.beacon2 : service?.beacon) ?? tailRed,
        );
    }
  }
  return out;
}
