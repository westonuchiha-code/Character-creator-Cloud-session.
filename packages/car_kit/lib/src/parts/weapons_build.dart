/// The weapons of weapons.dart, built: each stood on the finished car as
/// it really is (probed from above, the side and the front), so one
/// builder serves every body and whatever else is on it. Every gun is
/// drawn round its own pivots (x forward, y up, z to its right) and hung
/// on joints of its own: yaw on the car, pitch on yaw, spin on pitch.
/// Separate solids never meet; faces nobody can see are left out.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/stickers.dart' show Decal, arcadeNumerals;
import 'derby.dart';
import 'derby_paint.dart';
import 'weapons.dart';
import 'weapons_paint.dart';
import 'wheels.dart';

part 'weapons_guns.dart';
part 'weapons_clear.dart';
part 'derby_build.dart';
part 'lift_kit.dart';

final _up = Vector3(0, 1, 0);
const _coat = Fitted(coat, density: 170), _steel = Fitted(steel, density: 170);
const _dark = Fitted(dark, density: 90), _slat = Fitted(slats, density: 110);
const _bright = Fitted(bright, density: 120);

/// The weapons on a car as built.
class WeaponBuild {
  const WeaponBuild(this.pieces, this.movers, this.weapons);
  static const none = WeaponBuild([], [], []);
  final List<CarPiece> pieces;

  /// The car's parts that open (its lid under a gun opens only as far as
  /// the gun clears the windscreen), and the guns' joints after them.
  final List<CarMover> movers;
  final List<MountedWeapon> weapons;
}

/// The weapons [s] on the finished car [car] (at its ride height, [lift]
/// over its mounts [m]) with the parts [movers]; [paint]: the painted
/// finish's colour.
WeaponBuild buildWeapons(
  WeaponSpec s,
  CarMounts m, {
  required List<CarPiece> car,
  required List<CarMover> movers,
  required double lift,
  required int paint,
}) {
  if (s.isEmpty) return WeaponBuild(const [], movers, const []);
  final b = _Build(m, car, {
    for (final v in movers)
      if (v.on == null) v.id,
  }, lift);
  b.roof(s.roof);
  b.bonnet(s.bonnet);
  b.sides(s.side);
  final room = 'tex:${registerWeaponTexture(s.finish)}';
  final tint = s.finish == WeaponFinish.painted ? paint : null;
  final pieces = [for (final r in b.rigs) ...r.pieces(room, tint)];
  return WeaponBuild(
    pieces,
    [
      for (final v in movers) _lidClear(v, b.rigs, pieces, car),
      for (final r in b.rigs) ...r.joints(),
    ],
    [for (final r in b.rigs) r.weapon()],
  );
}

/// One weapon being built: its pieces by name, each on a joint (null: it
/// stands still on what the weapon is on).
class _Rig {
  _Rig(
    this.id,
    this.kind,
    this.label,
    this.slot,
    this.yawAt,
    this.pitchAt, {
    this.flip = 1,
    this.on,
    this.pitchUp = 50,
  });
  final String id, kind, label, slot;
  final Vector3 yawAt, pitchAt;
  Vector3? spinAt;

  /// -1: mirrored (the left one of a pair).
  final double flip;
  final String? on;

  /// How far it may tilt up (degrees), where the car lets it.
  final double pitchUp;
  final _parts = <String, (Facets, String?, Vector3?)>{};
  final muzzles = <WeaponPoint>[], ejects = <WeaponPoint>[];
  final rockets = <WeaponRocket>[];

  /// The faces of its piece [name] ([joint]: 'yaw', 'pitch', 'spin' or
  /// null); [at]: its own middle, for one that leaves the gun.
  Facets part(String name, String? joint, {Vector3? at}) =>
      (_parts['$id.$name'] ??= (Facets(page: weaponPage), joint, at)).$1;

  Facets get base => part('base', null);
  Facets get mount => part('mount', 'yaw');
  Facets get gun => part('gun', 'pitch');

  /// A point of the gun, from its pitch pivot (z: its right).
  Vector3 g(double x, double y, double z) => pitchAt + Vector3(x, y, z * flip);

  /// A point round its yaw pivot.
  Vector3 y(double x, double y, double z) => yawAt + Vector3(x, y, z * flip);

  Map<String, Vector3> get pivots => {
    'yaw': yawAt,
    'pitch': pitchAt,
    'spin': ?spinAt,
  };

  List<CarMover> joints() => [
    CarMover('$id.yaw', yawAt, _up, 0, on: on, joint: 'yaw'),
    CarMover(
      '$id.pitch',
      pitchAt,
      Vector3(0, 0, 1),
      0,
      on: '$id.yaw',
      joint: 'pitch',
    ),
    if (spinAt case final at?)
      CarMover(
        '$id.spin',
        at,
        Vector3(1, 0, 0),
        0,
        on: '$id.pitch',
        joint: 'spin',
      ),
  ];

  List<CarPiece> pieces(String room, int? tint) => [
    for (final MapEntry(key: name, value: (f, joint, own)) in _parts.entries)
      if (!f.isEmpty)
        () {
          final at = own ?? pivots[joint] ?? Vector3.zero();
          final mesh = f.build();
          final v = mesh.positions;
          for (var i = 0; i < v.length; i += 3) {
            v[i] -= at.x;
            v[i + 1] -= at.y;
            v[i + 2] -= at.z;
          }
          if (tint != null) _tint(mesh, tint);
          return CarPiece(
            name,
            mesh,
            position: at.clone(),
            room: room,
            extra: true,
            mover: joint == null ? on : '$id.$joint',
          );
        }(),
  ];

  MountedWeapon weapon() => MountedWeapon(
    id: id,
    kind: kind,
    label: label,
    slot: slot,
    pivots: pivots,
    muzzles: muzzles,
    ejects: ejects,
    rockets: rockets,
    pieces: [
      for (final e in _parts.entries)
        if (!e.value.$1.isEmpty) e.key,
    ],
    on: on,
    tiltUp: pitchUp,
  );
}

/// [mesh]'s painted faces in [color].
void _tint(Mesh mesh, int color) {
  final c = mesh.colors!, uv = mesh.uvs;
  for (var i = 0; i < c.length; i++) {
    if (!isCoat(uv[i * 2], uv[i * 2 + 1])) continue;
    int ch(int s) => ((c[i] >> s) & 255) * ((color >> s) & 255) ~/ 255;
    c[i] = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }
}

/// What the car's outside comes to at a point, and which part that opens
/// is there.
class _Skin {
  _Skin(List<CarPiece> car, this.axis, this.sign, {bool cabin = false}) {
    final u = axis == 0 ? 1 : 0, v = axis == 2 ? 1 : 2;
    for (final p in car) {
      if (p.wheel || p.bay || p.ground || p.picture) continue;
      if (!cabin && (p.cabin || p.engine)) continue;
      final q = p.mesh.positions, ix = p.mesh.indices;
      final o = [p.position.x, p.position.y, p.position.z];
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
        _t.add((
          [
            q[a + u] + o[u], q[a + v] + o[v], sign * (q[a + axis] + o[axis]), //
            q[b + u] + o[u], q[b + v] + o[v], sign * (q[b + axis] + o[axis]),
            q[c + u] + o[u], q[c + v] + o[v], sign * (q[c + axis] + o[axis]),
          ],
          p.mover,
        ));
      }
    }
  }
  final int axis;
  final double sign;
  final _t = <(List<double>, String?)>[];

  (double, String?)? find(double u, double v) {
    (double, String?)? out;
    for (final (t, mover) in _t) {
      final d = (t[4] - t[7]) * (t[0] - t[6]) + (t[6] - t[3]) * (t[1] - t[7]);
      if (d.abs() < 1e-12) continue;
      final a = ((t[4] - t[7]) * (u - t[6]) + (t[6] - t[3]) * (v - t[7])) / d;
      final b = ((t[7] - t[1]) * (u - t[6]) + (t[0] - t[6]) * (v - t[7])) / d;
      if (a < 0 || b < 0 || a + b > 1) continue;
      final z = a * t[2] + b * t[5] + (1 - a - b) * t[8];
      if (out == null || z > out.$1) out = (z, mover);
    }
    return out == null ? null : (out.$1 * sign, out.$2);
  }

  double? at(double u, double v) => find(u, v)?.$1;
}

class _Build {
  _Build(this.m, this.car, this.opens, this.lift);
  final CarMounts m;
  final List<CarPiece> car;

  /// The parts that open, by id.
  final Set<String> opens;
  final double lift;
  final rigs = <_Rig>[];
  late final top = _Skin(car, 1, 1);
  late final front = _Skin(car, 0, 1);
  late final _sides = {
    for (final s in const [1.0, -1.0]) s: _Skin(car, 2, s),
  };

  /// The highest of the car under a rectangle, looked at every [n]th of
  /// it.
  double _over(
    double x0,
    double x1,
    double z0,
    double z1,
    double or, {
    int n = 6,
  }) {
    double? best;
    for (var i = 0; i <= n; i++) {
      for (var j = 0; j <= n; j++) {
        final y = top.at(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * j / n);
        if (y != null && (best == null || y > best)) best = y;
      }
    }
    return best ?? or;
  }

  String? _lid(double x, double z) {
    final id = top.find(x, z)?.$2;
    return id != null && opens.contains(id) && !id.startsWith('door')
        ? id
        : null;
  }

  /// A leg from [y1] down to a pad on the car at ([x], [z]).
  void _leg(Facets f, double x, double z, double y1, {double pad = 0.024}) {
    final y0 = _over(x - pad, x + pad, z - pad, z + pad, y1 - 0.03) + flushGap;
    final padTop = math.min(y0 + 0.012, y1 - 0.004);
    f.box(
      Vector3(x - pad, y0, z - pad),
      Vector3(x + pad, padTop, z + pad),
      _steel,
      skip: const {'-y'},
    );
    if (y1 - padTop > 0.002) {
      f.box(
        Vector3(x - 0.011, padTop, z - 0.011),
        Vector3(x + 0.011, y1, z + 0.011),
        _steel,
        skip: const {'-y', '+y'},
      );
    }
  }

  /// Where a post through an open cabin stands: (x, the height of what it
  /// stands on), between or behind the front seats, wherever the cabin has
  /// room down its middle.
  (double, double) _postAt() {
    final inside = _Skin(car, 1, 1, cabin: true);
    final from = m.cabin.driverSeat.hip.x - 0.1;
    var best = (from, m.cabin.floorY + lift), least = double.infinity;
    for (var i = -3; i <= 10; i++) {
      final x = from - 0.05 * i;
      var y = m.cabin.floorY + lift;
      for (var a = -3; a <= 3; a++) {
        for (var b = -3; b <= 3; b++) {
          y = math.max(y, inside.at(x + a * 0.025, b * 0.025) ?? y);
        }
      }
      final cost = y + 0.5 * (x - from).abs();
      if (cost < least) (best, least) = ((x, y), cost);
    }
    return best;
  }

  // ---- the roof.
  void roof(RoofWeapon w) {
    if (w == RoofWeapon.none) return;
    final roof = m.find(MountKind.roof);
    if (roof is! PanelMount) return;
    final xs = roof.outline.map((p) => p.x);
    final xr = xs.reduce(math.min), xf = xs.reduce(math.max);
    final half = roof.outline.map((p) => p.z.abs()).reduce(math.max);
    final skinY = roof.outline.map((p) => p.y).reduce(math.max) + lift;
    final long = switch (w) {
      RoofWeapon.doubleCannon => 0.27,
      RoofWeapon.turret => 0.24,
      _ => 0.21,
    };
    final open = m.cabin.roofless;
    // (Over the front seats; between them with no roof to stand on.)
    final (px, footY) = open ? _postAt() : (0.0, 0.0);
    final cx = open ? px : math.max(xr + long + 0.03, xf - 0.4);
    // (Its feet stay on the roof's flat: a narrow one between gullwing
    // doors too.)
    final fz = math.min(half - 0.03, 0.2);
    final fx = math.min(long - 0.03, (xf - xr) / 2 - 0.05);
    final deckY = open
        ? skinY + 0.02
        // (Closely: thin things stand on some roofs.)
        : _over(
                cx - fx - 0.04,
                cx + fx + 0.04,
                -fz - 0.02,
                fz + 0.02,
                skinY,
                n: 18,
              ) +
              0.03;
    final on = open ? null : _lid(cx, 0);

    _Rig rig(double yawUp, Vector3 pitch, {double tilt = 50}) {
      final yaw = Vector3(cx, deckY + yawUp, 0);
      final r = _Rig(
        'weapon.roof',
        w.name,
        w.label,
        RoofWeapon.slot,
        yaw,
        yaw + pitch,
        on: on,
        pitchUp: tilt,
      );
      rigs.add(r);
      if (open) {
        // A post through the cabin from its floor.
        final at = Vector3(cx, footY + flushGap, 0);
        _cyl(
          r.base,
          at,
          at + Vector3(0, 0.02, 0),
          0.07,
          0.07,
          8,
          steel,
          capB: coatPlate,
        );
        _cyl(
          r.base,
          at + Vector3(0, 0.02, 0),
          Vector3(cx, deckY, 0),
          0.03,
          0.03,
          8,
          steel,
        );
      } else {
        for (final sx in const [1.0, -1.0]) {
          for (final sz in const [1.0, -1.0]) {
            _leg(r.base, cx + sx * fx, sz * fz, deckY);
          }
        }
      }
      return r;
    }

    switch (w) {
      case RoofWeapon.none:
        return;
      case RoofWeapon.heavyGun:
        final r = rig(0.16, Vector3(0, 0.125, 0), tilt: 60);
        _ring(r.base, Vector3(cx, deckY, 0), fx + 0.022, fz + 0.022);
        _post(r.base, Vector3(cx, deckY, 0), 0.158);
        _yoke(r, 0.125, 0.054);
        _machineGun(r, Vector3.zero(), 1, sleeveLong: 0.2, barrel: 0.5);
      case RoofWeapon.twinGuns:
        final gap = math.min(0.2, half - 0.11);
        final r = rig(0.13, Vector3(0, 0.1, 0), tilt: 55);
        _deck(r.base, cx, deckY, fx + 0.022, fz + 0.022);
        _post(r.base, Vector3(cx, deckY + 0.02, 0), 0.108);
        _yoke(r, 0.1, 0.05);
        // (The crossbar both guns are clamped to.)
        _crossbar(r, 0.05, gap + 0.03, 0.022, -0.02, 0.018);
        for (final s in const [1.0, -1.0]) {
          _machineGun(
            r,
            Vector3(0, 0.012, s * gap),
            0.78,
            side: s,
            sleeveLong: 0.26,
            barrel: 0.3,
          );
        }
      case RoofWeapon.turret:
        final r = rig(0.034, Vector3(0.16, 0.1, 0), tilt: 35);
        _deck(r.base, cx, deckY, fx + 0.022, fz + 0.022, thick: 0.03);
        _turret(r, math.min(0.18, half - 0.02));
      case RoofWeapon.rocketRack:
        final wide = half > 0.32;
        final r = rig(0.15, Vector3(0, wide ? 0.11 : 0.16, 0), tilt: 45);
        _deck(r.base, cx, deckY, fx + 0.022, fz + 0.022);
        _post(r.base, Vector3(cx, deckY + 0.02, 0), 0.128, thick: 0.04);
        _rocketRack(r, wide);
      case RoofWeapon.doubleCannon:
        final r = rig(0.05, Vector3(-0.03, 0.15, 0), tilt: 40);
        _deck(r.base, cx, deckY, fx + 0.04, fz + 0.022, slatted: true);
        final hub = Vector3(cx, deckY + 0.02, 0);
        _cyl(r.base, hub, hub + Vector3(0, 0.028, 0), 0.16, 0.15, 12, steel);
        _doubleCannon(r, math.min(1.0, (half - 0.02) / 0.19));
    }
  }

  /// A tube ring on its feet, a cross of bars to the post in its middle.
  void _ring(Facets f, Vector3 at, double rx, double rz) {
    const n = 14, t = 0.013;
    List<Vector3> ring(int k) {
      final a = 2 * math.pi * k / n;
      final c = math.cos(a), s = math.sin(a);
      Vector3 p(double r, double y) =>
          at + Vector3(c * (rx + r), y, s * (rz + r));
      return [p(t, 0), p(t, 2 * t), p(-t, 2 * t), p(-t, 0)];
    }

    for (var k = 0; k < n; k++) {
      _band(f, ring(k), ring(k + 1), steel);
    }
    // (Its feet are outside the ring's own round: a tab to each corner.)
    for (final sx in const [1.0, -1.0]) {
      for (final sz in const [1.0, -1.0]) {
        final c = at + Vector3(sx * (rx - 0.022), 0, sz * (rz - 0.022));
        final d = Vector3(sx * rx, 0, sz * rz).normalized();
        final e = at + Vector3(d.x * rx, 0, d.z * rz) * 0.99;
        f.bar(
          e + Vector3(0, t, 0) + d * t,
          c + Vector3(0, t, 0),
          0.018,
          _steel,
        );
      }
    }
    for (final d in [Vector3(1, 0, 0), Vector3(0, 0, 1)]) {
      final far = d.x > 0 ? rx : rz;
      for (final s in const [1.0, -1.0]) {
        f.bar(
          at + d * (s * (far - t - 0.001)) + Vector3(0, t, 0),
          at + d * (s * 0.056) + Vector3(0, t, 0),
          0.02,
          _steel,
          open: 'both',
        );
      }
    }
  }

  /// A plate on the feet, bolted down.
  void _deck(
    Facets f,
    double cx,
    double y,
    double hx,
    double hz, {
    double thick = 0.02,
    bool slatted = false,
  }) {
    f.box(
      Vector3(cx - hx, y, -hz),
      Vector3(cx + hx, y + thick, hz),
      _steel,
      covers: {'+y': slatted ? _slat : const Whole(coatPlate)},
    );
  }

  /// A round post on a flared foot, [tall] high.
  void _post(Facets f, Vector3 at, double tall, {double thick = 0.03}) {
    _cyl(
      f,
      at,
      at + Vector3(0, 0.03, 0),
      thick + 0.024,
      thick + 0.004,
      10,
      steel,
      capB: steel,
    );
    _cyl(
      f,
      at + Vector3(0, 0.031, 0),
      at + Vector3(0, tall, 0),
      thick,
      thick,
      10,
      coat,
    );
  }

  // ---- the bonnet, or the nose of a cab with none.
  void bonnet(BonnetWeapon w) {
    if (w == BonnetWeapon.none) return;
    final panel = m.find(MountKind.bonnet);
    final sides = w == BonnetWeapon.minigun ? const [0.0] : const [1.0, -1.0];
    final guns = w != BonnetWeapon.missiles;
    for (final s in sides) {
      final id = switch (s) {
        1.0 => 'weapon.bonnet.right',
        -1.0 => 'weapon.bonnet.left',
        _ => 'weapon.bonnet',
      };
      final double x, z, deckY;
      String? on;
      var out = 0.0;
      Facets? shelf;
      if (panel is PanelMount && panel.hingeFrom != null) {
        final xs = panel.outline.map((p) => p.x);
        final back = xs.reduce(math.min), nose = xs.reduce(math.max);
        final half = panel.outline.map((p) => p.z.abs()).reduce(math.max);
        // (Its back feet just ahead of a short bonnet's hinge.)
        x =
            back +
            math.max(0.155, math.min(guns ? 0.2 : 0.24, (nose - back) * 0.45));
        z = s * math.min(guns ? 0.3 : 0.36, half - 0.13);
        // (Over the highest of its feet: a steep bonnet falls away under
        // it.)
        deckY = _over(x - 0.145, x + 0.145, z - 0.145, z + 0.145, 0) + 0.022;
        on = _lid(x, z);
      } else {
        // A shelf out from the nose, under the windscreen.
        shelf = Facets(page: weaponPage);
        z = s * 0.36;
        final sill = _screenFoot() - 0.07;
        var face = -double.infinity;
        for (var i = 0; i <= 5; i++) {
          for (var j = -2; j <= 2; j++) {
            face = math.max(
              face,
              front.at(sill - 0.12 + 0.028 * i, z + 0.05 * j) ?? face,
            );
          }
        }
        // (Out far enough for its tail to clear the glass as it tilts.)
        out = guns ? 0.17 : 0.25;
        x = face + out;
        deckY = sill;
      }
      final up = guns ? 0.15 : 0.145;
      final yaw = Vector3(x, deckY + 0.02, z);
      final r = _Rig(
        id,
        w.name,
        w.label,
        BonnetWeapon.slot,
        yaw,
        yaw + Vector3(0, up, 0),
        flip: s < 0 ? -1 : 1,
        on: on,
        pitchUp: 45,
      );
      rigs.add(r);
      if (shelf != null) {
        final face = x - out + flushGap;
        r.base.box(
          Vector3(face, deckY - 0.115, z - 0.1),
          Vector3(face + 0.012, deckY + 0.012, z + 0.1),
          _steel,
          covers: const {'+x': Whole(coatPlate)},
          skip: const {'-x'},
        );
        r.base.box(
          Vector3(face + 0.013, deckY, z - 0.095),
          Vector3(x + 0.1, deckY + 0.018, z + 0.095),
          _steel,
          covers: const {'+y': Whole(coatPlate)},
        );
        for (final k in const [0.07, -0.07]) {
          r.base.bar(
            Vector3(face + 0.013, deckY - 0.095, z + k),
            Vector3(x + 0.075, deckY - 0.008, z + k),
            0.016,
            _steel,
          );
        }
      } else {
        r.base.box(
          Vector3(x - 0.075, deckY, z - 0.075),
          Vector3(x + 0.075, deckY + 0.018, z + 0.075),
          _steel,
          covers: const {'+y': Whole(coatPlate)},
        );
        // (Four splayed legs, a round pad under each.)
        for (final sx in const [1.0, -1.0]) {
          for (final sz in const [1.0, -1.0]) {
            final fx = x + sx * 0.115, fz = z + sz * 0.115;
            final y =
                _over(
                  fx - 0.03,
                  fx + 0.03,
                  fz - 0.03,
                  fz + 0.03,
                  deckY - 0.03,
                ) +
                flushGap;
            final at = Vector3(fx, y, fz);
            _cyl(
              r.base,
              at,
              at + Vector3(0, 0.012, 0),
              0.032,
              0.026,
              8,
              steel,
              capB: steel,
            );
            r.base.bar(
              at + Vector3(0, 0.013, 0),
              Vector3(x + sx * 0.0765, deckY + 0.009, z + sz * 0.0765),
              0.016,
              _steel,
            );
          }
        }
      }
      if (guns) {
        _yoke(r, up, 0.068);
        _minigun(r, 0.86, belt: true, handle: true);
      } else {
        _missileRail(r, up);
      }
    }
  }

  /// The windscreen's foot (its lowest point).
  double _screenFoot() {
    for (final p in car) {
      if (p.name == 'glass.windscreen') return p.mesh.bounds[1] + p.position.y;
    }
    return m.cabin.dashTopY + lift;
  }

  // ---- the sides.
  void sides(SideWeapon w) {
    if (w == SideWeapon.none) return;
    for (final (name, s) in const [('right', 1.0), ('left', -1.0)]) {
      final doors =
          m
              .of(MountKind.door)
              .whereType<DoorMount>()
              .where((d) => d.side.sign == s && d.door != DoorKind.sliding)
              .toList()
            ..sort(
              (a, b) => b.cut
                  .map((p) => p.x)
                  .reduce(math.max)
                  .compareTo(a.cut.map((p) => p.x).reduce(math.max)),
            );
      if (doors.isEmpty) continue;
      final id = 'weapon.side.$name';
      w == SideWeapon.doorGuns
          ? _doorGun(id, w, doors.first, s)
          : _wingGun(id, w, doors.first, s);
    }
  }

  void _doorGun(String id, SideWeapon w, DoorMount d, double s) {
    final hinge = d.cut.map((p) => p.x).reduce(math.max);
    final low = d.cut.map((p) => p.y).reduce(math.min) + lift;
    final belt =
        (d.glass.length == 4
            ? math.min(d.glass[0].y, d.glass[1].y)
            : low + 0.5) +
        lift;
    const k = 0.72, sleeveLong = 0.38, barrel = 0.05;
    // (All of it behind the hinge: open, it swings clear of the wing.)
    final x = hinge - 0.05 - (0.142 + sleeveLong + barrel + 0.05) * k;
    final y = math.max(low + 0.2, belt - 0.19);
    final side = _sides[s]!;
    var skin = 0.0;
    for (var i = -2; i <= 2; i++) {
      for (var j = -2; j <= 2; j++) {
        skin = math.max(skin, (side.at(x + 0.03 * i, y + 0.03 * j) ?? 0).abs());
      }
    }
    final yaw = Vector3(x, y, s * (skin + 0.1));
    final r = _Rig(
      id,
      w.name,
      w.label,
      SideWeapon.slot,
      yaw,
      yaw + Vector3(0, 0.075, 0),
      flip: s,
      on: opens.contains(d.id) ? d.id : null,
      pitchUp: 40,
    );
    rigs.add(r);
    _bracket(r, skin);
    _yoke(r, 0.075, 0.04, k: k);
    _machineGun(
      r,
      Vector3.zero(),
      k,
      side: 1,
      sleeveLong: sleeveLong,
      barrel: barrel,
      slim: true,
    );
  }

  /// A plate on the side at [skin], an arm out from it to the yaw pivot.
  void _bracket(_Rig r, double skin) {
    final s = r.flip, at = r.yawAt;
    final z0 = s * (skin + flushGap);
    r.base.box(
      Vector3(at.x - 0.06, at.y - 0.065, z0),
      Vector3(at.x + 0.06, at.y + 0.045, z0 + s * 0.012),
      _steel,
      covers: const {'+z': Whole(coatPlate), '-z': Whole(coatPlate)},
    );
    r.base.box(
      Vector3(at.x - 0.022, at.y - 0.026, z0 + s * 0.013),
      Vector3(at.x + 0.022, at.y - 0.004, at.z + s * 0.024),
      _coat,
    );
    r.base.bar(
      Vector3(at.x, at.y - 0.055, z0 + s * 0.013),
      Vector3(at.x, at.y - 0.03, at.z - s * 0.02),
      0.014,
      _steel,
    );
  }

  void _wingGun(String id, SideWeapon w, DoorMount d, double s) {
    final hinge = d.cut.map((p) => p.x).reduce(math.max);
    const k = 0.78;
    final nose = front.at(m.arches.first.hub.y + lift + 0.3, 0) ?? 1.6;
    // (Room between the door and the nose for the arm: on the wing.)
    if (nose - hinge > 0.3) {
      final x = math.min(hinge + 0.3, nose - 0.2);
      // Its foot high on the wing's side, under its edge.
      var y = 0.3 + lift, skin = 0.0;
      final side = _sides[s]!;
      final top = this.top.at(x, s * 0.6) ?? 0.8;
      y = top - 0.1;
      for (var i = -2; i <= 2; i++) {
        for (var j = -2; j <= 2; j++) {
          skin = math.max(
            skin,
            (side.at(x + 0.03 * i, y + 0.025 * j) ?? 0).abs(),
          );
        }
      }
      final yaw = Vector3(x, y + 0.02, s * (skin + 0.14));
      final r = _side(id, w, yaw, s, null);
      _bracket(r, skin);
      _yoke(r, 0.12, 0.062, k: 0.8);
      _minigun(r, k, belt: false, handle: false);
      return;
    }
    // A cab over its wheels: off the roof's front corners, over the doors.
    final roof = m.find(MountKind.roof)! as PanelMount;
    final xf = roof.outline.map((p) => p.x).reduce(math.max);
    final half = roof.outline.map((p) => p.z.abs()).reduce(math.max);
    final x = xf - 0.3;
    final z0 = half - 0.05;
    final y = _over(x - 0.07, x + 0.07, s * (z0 - 0.06), s * (z0 + 0.05), 1.8);
    final out = m.arches.first.skinAt(0.5) + 0.1;
    final yaw = Vector3(x, y + 0.045, s * out);
    final r = _side(id, w, yaw, s, _lid(x, s * z0));
    r.base.box(
      Vector3(x - 0.07, y + flushGap, s * (z0 - 0.06)),
      Vector3(x + 0.07, y + 0.016, s * (z0 + 0.05)),
      _steel,
      covers: const {'+y': Whole(coatPlate)},
    );
    r.base.box(
      Vector3(x - 0.022, y + 0.017, s * (z0 - 0.03)),
      Vector3(x + 0.022, y + 0.041, s * (out + 0.024)),
      _coat,
    );
    _yoke(r, 0.12, 0.062, k: 0.8);
    _minigun(r, k, belt: false, handle: false);
  }

  _Rig _side(String id, SideWeapon w, Vector3 yaw, double s, String? on) {
    final r = _Rig(
      id,
      w.name,
      w.label,
      SideWeapon.slot,
      yaw,
      yaw + Vector3(0, 0.12, 0),
      flip: s,
      on: on,
      pitchUp: 40,
    );
    rigs.add(r);
    return r;
  }
}
