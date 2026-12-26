/// The small parts of extras.dart, built, and the parts that used to
/// need a bonnet or a hatch window on the bodies that have neither. As
/// the art panels (theatre_build.dart), they are laid against the shell
/// as it is really built (probed from the side, the front and above),
/// so one builder serves every body.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show RoomTexture, roomTextures;

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/page.dart';
import 'aero.dart';
import 'aero_build.dart' show scoopMouth;
import 'extras.dart';
import 'kit_build.dart' show KitSkin;
import 'theatre_paint.dart' show signTile;

part 'body_mods_build.dart';
part 'nose_mods_build.dart';
part 'roof_mods_build.dart';
part 'lamp_mods_build.dart';

/// The corner indicators' lens on the page: 8 x 8, under the taxi
/// sign's lens.
final cornerLampTile = Atlas.free[1];

final _black = Fitted(Atlas.well), _chrome = Fitted(Atlas.chrome);
final _trim = Fitted(Atlas.trim);
const _fin = Fitted(Atlas.aero);
final _up = Vector3(0, 1, 0);

/// The shell seen along one axis: how far its panels come at a point.
class ShellProbe {
  /// [pieces] seen along [axis] (0: x, 1: y, 2: z) from its [sign] end.
  /// A point is given by the two other coordinates, in x, y, z order.
  /// [fitted]: what is fitted on the shell counts too (only the shell's
  /// own panels otherwise).
  ShellProbe(
    Iterable<CarPiece> pieces,
    this.axis,
    this.sign, {
    bool glass = true,
    bool fitted = false,
  }) {
    final u = axis == 0 ? 1 : 0, v = axis == 2 ? 1 : 2;
    for (final p in pieces) {
      if (p.ground || p.picture) continue;
      if (!fitted) {
        if (p.wheel || p.cabin || p.engine || p.extra || p.bay) continue;
      }
      if (!glass && p.glass) continue;
      final q = p.mesh.positions, ix = p.mesh.indices;
      final o = [p.position.x, p.position.y, p.position.z];
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final a = ix[t] * 3, b = ix[t + 1] * 3, c = ix[t + 2] * 3;
        _t.add([
          q[a + u] + o[u], q[a + v] + o[v], sign * (q[a + axis] + o[axis]), //
          q[b + u] + o[u], q[b + v] + o[v], sign * (q[b + axis] + o[axis]),
          q[c + u] + o[u], q[c + v] + o[v], sign * (q[c + axis] + o[axis]),
        ]);
      }
    }
  }
  final int axis;
  final double sign;
  final _t = <List<double>>[];

  /// The shell's coordinate along the axis at ([u], [v]) (null: nothing
  /// there).
  double? at(double u, double v) {
    double? out;
    for (final t in _t) {
      final d = (t[4] - t[7]) * (t[0] - t[6]) + (t[6] - t[3]) * (t[1] - t[7]);
      if (d.abs() < 1e-12) continue;
      final a = ((t[4] - t[7]) * (u - t[6]) + (t[6] - t[3]) * (v - t[7])) / d;
      final b = ((t[7] - t[1]) * (u - t[6]) + (t[0] - t[6]) * (v - t[7])) / d;
      final c = 1 - a - b;
      if (a < 0 || b < 0 || c < 0) continue;
      final z = a * t[2] + b * t[5] + c * t[8];
      if (out == null || z > out) out = z;
    }
    return out == null ? null : out * sign;
  }
}

/// A tube's rings along [path]: [sides] sides, [r] at each point.
List<List<Vector3>> _tube(List<Vector3> path, List<double> r, int sides) {
  final rings = <List<Vector3>>[];
  for (var i = 0; i < path.length; i++) {
    final t =
        (path[math.min(i + 1, path.length - 1)] - path[math.max(i - 1, 0)])
            .normalized();
    var a = t.cross(Vector3(0, 0, 1));
    if (a.length < 1e-6) a = t.cross(Vector3(1, 0, 0));
    a = a.normalized();
    final b = t.cross(a).normalized();
    rings.add([
      for (var k = 0; k < sides; k++)
        path[i] +
            a * (r[i] * math.cos((k + 0.5) * 2 * math.pi / sides)) +
            b * (r[i] * math.sin((k + 0.5) * 2 * math.pi / sides)),
    ]);
  }
  return rings;
}

/// A piece's corners in car space.
List<Vector3> _points(CarPiece p) {
  final q = p.mesh.positions;
  return [
    for (var i = 0; i + 2 < q.length; i += 3)
      Vector3(q[i], q[i + 1], q[i + 2]) + p.position,
  ];
}

/// Slats over the window [g] (foot: one end, the other; top: the other
/// end, the first), [n] out of it: [count] of them between two side
/// rails, each [far] proud at its lower edge and [cover] of the way
/// down to the next (less: more of the glass shows between them).
void _slats(
  Facets lv,
  List<Vector3> g,
  Vector3 n, {
  required int count,
  double far = 0.042,
  double cover = 0.92,
}) {
  Vector3 p(double u, double v, double off) {
    final l = g[0] + (g[3] - g[0]) * v, r = g[1] + (g[2] - g[1]) * v;
    return l + (r - l) * u + n * off;
  }

  final width = (g[1] - g[0]).length;
  final rail = 0.022 / width;
  const v0 = 0.06, v1 = 0.94;
  final pitch = (v1 - v0) / count;
  for (var i = 0; i < count; i++) {
    final top = v0 + (i + 1) * pitch;
    final low = top - cover * pitch, root = top - 0.3 * pitch;
    const near = 0.008;
    final a0 = p(rail, top, near), a1 = p(1 - rail, top, near);
    final o0 = p(rail, low, far), o1 = p(1 - rail, low, far);
    final u0 = p(rail, root, near), u1 = p(1 - rail, root, near);
    lv.face([a0, a1, o1, o0], _fin, toward: n + _up);
    lv.face([o0, o1, u1, u0], _fin, toward: n * 0.3 - _up);
  }
  for (final (ua, ub, way) in [(0.0, rail, -1.0), (1 - rail, 1.0, 1.0)]) {
    final across = (g[1] - g[0]).normalized() * way;
    final r = [
      [p(ua, v0 - 0.02, 0.004), p(ub, v0 - 0.02, 0.004)],
      [p(ua, v1 + 0.01, 0.004), p(ub, v1 + 0.01, 0.004)],
    ];
    List<Vector3> out(List<Vector3> l) => [for (final v in l) v + n * far];
    final o = [out(r[0]), out(r[1])];
    final outer = way < 0 ? 0 : 1;
    lv.face([o[0][0], o[0][1], o[1][1], o[1][0]], _fin, toward: n);
    lv.face(
      [r[0][outer], o[0][outer], o[1][outer], r[1][outer]],
      _fin,
      toward: across,
    );
    lv.face([r[1][0], r[1][1], o[1][1], o[1][0]], _fin, toward: _up);
  }
}

/// The parts [e] and, of [a], what the aero builder has no place for on
/// this body, on the shell [shell] with the kit [kit] already on it.
/// Their pieces, in the body's own space.
List<CarPiece> buildExtras(
  ExtrasSpec e,
  AeroSpec a,
  CarMounts m,
  KitSkin skin, {
  required List<CarPiece> shell,
  required List<CarPiece> kit,
}) => (_Extras(e, a, m, skin, shell, kit)..all()).out;

class _Extras {
  _Extras(this.e, this.a, this.m, this.skin, this.shell, this.kit);
  final ExtrasSpec e;
  final AeroSpec a;
  final CarMounts m;
  final KitSkin skin;
  final List<CarPiece> shell, kit;
  final out = <CarPiece>[];

  bool get _painted => a.finish == AeroFinish.paint;
  Facets _facets() =>
      Facets(page: pageTexels.toDouble())..byNormal = skin.byNormal;

  void _add(
    String name,
    Facets f, {
    bool fin = false,
    bool paint = false,
    String? mover,
  }) {
    if (f.isEmpty) return;
    out.add(
      CarPiece(
        name,
        f.build(),
        extra: true,
        paint: paint || (fin && _painted),
        mover: mover,
      ),
    );
  }

  ShellProbe? _noseProbe, _underProbe;
  late final _front = ShellProbe(shell, 0, 1, glass: false);
  late final _top = ShellProbe(shell, 1, 1, glass: false);
  ShellProbe _side(double k, {bool glass = true}) =>
      ShellProbe(shell, 2, k, glass: glass);

  CarPiece? _piece(String name) {
    for (final p in shell) {
      if (p.name == name) return p;
    }
    return null;
  }

  void all() {
    backLouvres();
    sideLouvres();
    noseMirrors();
    noseVents();
    aerial();
    cornerLamps();
    noseMods();
    bodyMods();
    roofMods();
    lampMods();
  }

  // --- Louvres over a cab's back window ------------------------------------

  void backLouvres() {
    if (a.louvres == Louvres.none || hasHatchWindow(m)) return;
    final glass = _piece('glass.back');
    if (glass == null) return;
    final pts = _points(glass);
    final lo = pts.map((p) => p.y).reduce(math.min);
    final hi = pts.map((p) => p.y).reduce(math.max);
    final mid = (lo + hi) / 2;
    Vector3 pick(bool top, double way) => pts
        .where((p) => (p.y > mid) == top)
        .reduce((p, q) => p.z * way > q.z * way ? p : q);
    final g = [pick(false, -1), pick(false, 1), pick(true, 1), pick(true, -1)];
    var n = (g[1] - g[0]).cross(g[3] - g[0]).normalized();
    if (n.x > 0 || (n.x.abs() < 1e-6 && n.y < 0)) n = -n;
    final f = _facets();
    if (a.louvres == Louvres.mesh) {
      windowMesh(f, g, n, _fin);
      _add('louvres', f, fin: true);
      return;
    }
    final run = (g[3] - g[0]).length;
    // (An upright window is looked at from above: its slats stand
    // further open, so the glass shows between them.)
    _slats(
      f,
      g,
      n,
      count: (run / 0.085).round().clamp(3, 5),
      far: 0.034,
      cover: n.y.abs() < 0.3 ? 0.6 : 0.92,
    );
    _add('louvres', f, fin: true);
  }

  // --- Louvres on the sides ------------------------------------------------

  void sideLouvres() {
    if (e.sideLouvres == SideLouvres.none) return;
    for (final side in [CarSide.right, CarSide.left]) {
      final k = side.sign;
      final f = _facets();
      final quarters = [
        for (final p in shell)
          if (p.glass && p.name.startsWith('glass.quarter.${side.name}')) p,
      ];
      for (final q in quarters) {
        final pts = _points(q);
        if (pts.length != 4) continue;
        // Round the window; its foot: the lowest edge, front end first.
        final c = pts.fold(Vector3.zero(), (s, p) => s + p) / 4.0;
        pts.sort(
          (p, q) => math
              .atan2(p.y - c.y, p.x - c.x)
              .compareTo(math.atan2(q.y - c.y, q.x - c.x)),
        );
        var foot = 0;
        for (var i = 1; i < 4; i++) {
          if (pts[i].y + pts[(i + 1) % 4].y <
              pts[foot].y + pts[(foot + 1) % 4].y) {
            foot = i;
          }
        }
        var g = [for (var i = 0; i < 4; i++) pts[(foot + i) % 4]];
        if (g[0].x < g[1].x) g = [g[1], g[0], g[3], g[2]];
        var n = (g[1] - g[0]).cross(g[3] - g[0]).normalized();
        if (n.z * k < 0) n = -n;
        final run = math.min((g[3] - g[0]).length, (g[2] - g[1]).length);
        if (run < 0.12 || (g[1] - g[0]).length < 0.15) continue;
        _slats(f, g, n, count: (run / 0.085).round().clamp(3, 6), far: 0.03);
      }
      if (quarters.isEmpty) _gills(f, side);
      _add('louvres.side.${side.name}', f, fin: true);
    }
  }

  /// Raked gills in the panel behind [side]'s door: beside the door's
  /// window where there is a panel (a cab's corner, a van's side), else
  /// under the waist (a mid-engined car's intake).
  void _gills(Facets f, CarSide side) {
    final k = side.sign;
    final door = sideDoor(m, side);
    if (door == null) return;
    var rear = door.cut.map((p) => p.x).reduce(math.min);
    for (final d in m.of(MountKind.door)) {
      if (d is DoorMount && d.side == side) {
        rear = math.min(rear, d.cut.map((p) => p.x).reduce(math.min));
      }
    }
    final waist = door.glass.length == 4
        ? math.min(door.glass[0].y, door.glass[1].y)
        : m.cabin.sideY;
    final probe = _side(k, glass: false);
    const rise = 0.02;
    // (Full size where the panel has the room; small and upright on a
    // narrow one, a cab's corner post.)
    for (final (y0, y1, start, gl, pitch, lean, slot) in [
      (waist + 0.06, waist + 0.3, 0.05, 0.045, 0.07, 0.035, 0.022),
      (waist + 0.06, waist + 0.3, 0.014, 0.026, 0.036, 0.0, 0.01),
      (waist - 0.3, waist - 0.07, 0.05, 0.045, 0.07, 0.035, 0.022),
      (waist - 0.3, waist - 0.07, 0.014, 0.026, 0.036, 0.0, 0.01),
    ]) {
      // (Where a gill's corners are on the panel: null off its edge or
      // where it is not flat.)
      List<Vector3>? gill(int i) {
        final x = rear - start - i * pitch;
        final pts = <Vector3>[];
        for (final (dx, y) in [(0.0, y0), (-gl, y0), (-gl, y1), (0.0, y1)]) {
          final px = x + dx - lean * (y - y0) / (y1 - y0);
          final z = probe.at(px, y);
          if (z == null || z * k < m.cabin.halfWidth - 0.16) return null;
          pts.add(Vector3(px, y, z));
        }
        // (Flat along the car; behind it a slot's width of panel too.)
        if ((pts[0].z - pts[1].z).abs() > 0.02 ||
            (pts[3].z - pts[2].z).abs() > 0.02) {
          return null;
        }
        if (probe.at(pts[1].x - slot - 0.004, y0) == null ||
            probe.at(pts[2].x - slot - 0.004, y1) == null) {
          return null;
        }
        return pts;
      }

      final gills = <List<Vector3>>[];
      for (var i = 0; i < 4; i++) {
        final g = gill(i);
        if (g == null) break;
        gills.add(g);
      }
      if (gills.length < 2) continue;
      final o = Vector3(0, 0, k);
      final h = rise * (gl / 0.045).clamp(0.6, 1.0);
      for (final g in gills) {
        final f0 = g[0] + o * flushGap, f1 = g[3] + o * flushGap;
        final r0 = g[1] + o * flushGap, r1 = g[2] + o * flushGap;
        final t0 = g[1] + o * h, t1 = g[2] + o * h;
        f.face([f0, f1, t1, t0], _fin, toward: o + Vector3(0.4, 0, 0));
        f.face([r0, r1, t1, t0], _black, toward: Vector3(-1, 0, 0));
        f.face([f1, r1, t1], _fin, toward: _up);
        f.face([f0, r0, t0], _fin, toward: -_up);
        final back = Vector3(-slot, 0, 0);
        f.face([r0, r1, r1 + back, r0 + back], _black, toward: o);
      }
      return;
    }
  }

  // --- Fender mirrors on a nose with no bonnet ------------------------------

  /// The nose panel's room under the windscreen: its top and bottom
  /// heights and the screen's half width (null: no windscreen found).
  (double top, double bottom, double half)? get _nosePanel {
    final screen = _piece('glass.windscreen');
    if (screen == null) return null;
    final pts = _points(screen);
    final foot = pts.map((p) => p.y).reduce(math.min);
    final half = pts.map((p) => p.z.abs()).reduce(math.max);
    var lamps = 0.0;
    for (final s in m.of(MountKind.headSocket)) {
      if (s is OpeningMount) {
        lamps = math.max(lamps, s.centre.y + s.height / 2);
      }
    }
    return (foot - 0.045, lamps + 0.03, half);
  }

  void noseMirrors() {
    if (a.mirrors != Mirrors.fender || hasBonnetPanel(m)) return;
    final panel = _nosePanel;
    if (panel == null) return;
    final driver = m.cabin.driverSide;
    for (final side in [CarSide.right, CarSide.left]) {
      final k = side.sign;
      final out = Vector3(0, 0, k);
      final back = Vector3(-1, 0, 0);
      final near = side == driver;
      final yaw = near ? 0.08 : 0.2;
      final n = back * math.cos(yaw) - out * math.sin(yaw);
      final across = out * math.cos(yaw) + back * math.sin(yaw);
      // On the nose's corner under the windscreen: a stalk forward,
      // up and out, the head where the driver sees it past the pillar.
      final y = panel.$1 - 0.03, z = k * (panel.$3 - 0.05);
      final x = _front.at(y, z);
      if (x == null) continue;
      final foot = Vector3(x + flushGap, y, z);
      final elbow = foot + Vector3(0.085, 0.03, k * 0.035);
      final top = elbow + Vector3(0.02, 0.2, k * 0.045);
      final f = _facets();
      f.loft(
        _tube([foot, elbow, top], const [0.008, 0.008, 0.007], 4),
        _chrome,
        open: 'both',
      );
      List<Vector3> ring(double hw, double u0, double u1, double d) => [
        for (final (a, b) in [(-hw, u0), (hw, u0), (hw, u1), (-hw, u1)])
          top + across * a + _up * b + n * d,
      ];
      f.loft([
        ring(0.016, 0.012, 0.04, -0.05),
        ring(0.042, 0.001, 0.058, 0.02),
      ], _chrome);
      f.face(
        [
          top + across * -0.034 + _up * 0.05 + n * 0.023,
          top + across * 0.034 + _up * 0.05 + n * 0.023,
          top + across * 0.034 + _up * 0.009 + n * 0.023,
          top + across * -0.034 + _up * 0.009 + n * 0.023,
        ],
        Fitted(Atlas.mirror),
        toward: n,
      );
      _add('mirror.${side.name}', f);
    }
  }

  // --- A scoop and vents with no bonnet --------------------------------------

  void noseVents() {
    if (hasBonnetPanel(m)) return;
    switch (a.bonnet) {
      case BonnetStyle.stock || BonnetStyle.pins:
        return;
      case BonnetStyle.bulge:
        // Down the middle of the nose panel under the windscreen:
        // standing out most at its top, running into the panel at its
        // foot.
        final f = _facets();
        final p = _nosePanel;
        if (p == null) return;
        final hw = math.min(0.24, p.$3 - 0.18);
        const out = 0.09, steps = 4;
        Vector3? on(double y, double z, double h) {
          final x = _front.at(y, z);
          return x == null ? null : Vector3(x + flushGap + h, y, z);
        }

        final yt = p.$1, yb = p.$2;
        if (yt - yb < 0.08) return;
        Vector3? foot(double t, double k) =>
            on(yt - (yt - yb) * t, k * hw * (1 - 0.15 * t), 0);
        Vector3? top(double t, double k) => on(
          yt - (yt - yb) * t,
          k * hw * 0.62 * (1 - 0.25 * t),
          out * (1 - t * t),
        );
        final fwd = Vector3(1, 0, 0);
        for (var i = 0; i < steps; i++) {
          final ta = i / steps, tb = (i + 1) / steps;
          final q = [top(ta, -1), top(ta, 1), top(tb, 1), top(tb, -1)];
          if (q.any((v) => v == null)) return;
          f.bent(q[0]!, q[1]!, q[2]!, q[3]!, _fin, toward: fwd);
          for (final k in [1.0, -1.0]) {
            final r = [foot(ta, k), foot(tb, k), top(tb, k), top(ta, k)];
            if (r.any((v) => v == null)) return;
            f.bent(
              r[0]!,
              r[1]!,
              r[2]!,
              r[3]!,
              _fin,
              toward: fwd + Vector3(0, 0, k),
            );
          }
        }
        final c = [foot(0, -1), foot(0, 1), top(0, 1), top(0, -1)];
        if (c.every((v) => v != null)) {
          scoopMouth(f, [for (final v in c) v!], -_up, _fin, _black);
        }
        _add('bonnet.addon', f, fin: true);
      case BonnetStyle.scoop:
        _roofScoop();
      case BonnetStyle.twinVents:
        final f = _facets();
        final p = _nosePanel;
        if (p == null) return;
        final zc = math.min(0.27, p.$3 - 0.2);
        _noseLouvres(f, p, [(zc - 0.08, zc + 0.08), (-zc - 0.08, -zc + 0.08)]);
        _add('bonnet.addon', f, fin: true);
      case BonnetStyle.ventedRace:
        // A wide duct in the middle, louvres beside it.
        final f = _facets();
        final p = _nosePanel;
        if (p == null) return;
        final hw = math.min(0.19, p.$3 - 0.2);
        _noseLouvres(f, p, [(-hw, hw)], most: 1, deep: 0.075, rise: 0.034);
        final zc = hw + 0.03 + 0.065;
        _noseLouvres(f, p, [
          (zc - 0.065, zc + 0.065),
          (-zc - 0.065, -zc + 0.065),
        ], most: 2);
        _add('bonnet.addon', f, fin: true);
    }
  }

  /// Louvres in the nose panel [p], one over the other from under the
  /// windscreen down, in each of [spans] (across the car): each [deep]
  /// tall, its top edge on the panel and its lower edge [rise] proud,
  /// dark under it.
  void _noseLouvres(
    Facets f,
    (double, double, double) p,
    List<(double, double)> spans, {
    int most = 3,
    double deep = 0.036,
    double rise = 0.022,
  }) {
    final pitch = deep + 0.016;
    final count = ((p.$1 - p.$2 + 0.016) / pitch).floor().clamp(0, most);
    for (final (z0, z1) in spans) {
      for (var i = 0; i < count; i++) {
        final yt = p.$1 - i * pitch, yb = yt - deep;
        Vector3? on(double y, double z, double h) {
          final x = _front.at(y, z);
          return x == null ? null : Vector3(x + h, y, z);
        }

        final ta = on(yt, z0, flushGap), tb = on(yt, z1, flushGap);
        final ba = on(yb, z0, flushGap), bb = on(yb, z1, flushGap);
        final sa = on(yb - 0.014, z0, flushGap);
        final sb = on(yb - 0.014, z1, flushGap);
        if (ta == null || tb == null || ba == null || bb == null) continue;
        final ra = ba + Vector3(rise, 0, 0), rb = bb + Vector3(rise, 0, 0);
        final fwd = Vector3(1, 0, 0);
        f.face([ta, tb, rb, ra], _fin, toward: fwd + _up * 0.5);
        f.face([ba, bb, rb, ra], _black, toward: -_up);
        f.face([ta, ba, ra], _fin, toward: Vector3(0, 0, -1));
        f.face([tb, bb, rb], _fin, toward: Vector3(0, 0, 1));
        if (sa != null && sb != null) {
          f.face([ba, bb, sb, sa], _black, toward: fwd);
        }
      }
    }
  }

  /// A scoop on the roof's front, its mouth forward (a cab with no
  /// bonnet breathes from up there).
  void _roofScoop() {
    final roof = m.find(MountKind.roof);
    if (roof is! PanelMount) return;
    final front = roof.outline.map((p) => p.x).reduce(math.max);
    final half = roof.outline.map((p) => p.z.abs()).reduce(math.max);
    final hw = math.min(0.13, half - 0.12);
    // As far forward as the roof runs straight under it (a roof that
    // rolls down to the windscreen would come up through its floor).
    var x1 = front - 0.07;
    for (var back = 0.0; back < 0.36; back += 0.03) {
      x1 = front - 0.07 - back;
      var bump = 0.0;
      for (final z in [-hw, 0.0, hw]) {
        final a = _top.at(x1 - 0.3, z), c = _top.at(x1 + 0.012, z);
        if (a == null || c == null) {
          bump = 1;
          break;
        }
        for (var t = 0.1; t < 0.95; t += 0.1) {
          final y = _top.at(x1 - 0.3 + 0.312 * t, z);
          if (y != null) bump = math.max(bump, y - (a + (c - a) * t));
        }
      }
      if (bump < 0.002) break;
    }
    final x0 = x1 - 0.3;
    const g = flushGap, hm = 0.07, hr = 0.012, deep = 0.04;
    Vector3? at(double x, double z, double h) {
      final y = _top.at(x, z);
      return y == null ? null : Vector3(x, y + h, z);
    }

    Vector3 on(double x, double z, double h) =>
        at(x, z, h) ?? Vector3(x, (_top.at(x0, 0) ?? 0) + h, z);
    if (at(x0, 0, 0) == null || at(x1, hw, 0) == null) return;
    final b = _facets();
    for (final k in [1.0, -1.0]) {
      final z = k * hw, zr = k * hw * 0.8;
      b.face(
        [
          on(x0, zr, g),
          on(x1, z, g),
          on(x1 + 0.012, z, g + hm),
          on(x0, zr, g + hr),
        ],
        _fin,
        toward: Vector3(0, 0, k),
      );
    }
    // (In two halves, either side of the roof's crown.)
    final zi = hw - 0.004, hb = g + hm * (1 - deep / (x1 - x0)) - 0.004;
    for (final (a, c) in [(-1.0, 0.0), (0.0, 1.0)]) {
      b.face(
        [
          on(x0, a * hw * 0.8, g + hr),
          on(x0, c * hw * 0.8, g + hr),
          on(x1 + 0.012, c * hw, g + hm),
          on(x1 + 0.012, a * hw, g + hm),
        ],
        _fin,
        toward: _up,
      );
      b.face(
        [
          on(x0, a * hw * 0.8, g),
          on(x0, c * hw * 0.8, g),
          on(x0, c * hw * 0.8, g + hr),
          on(x0, a * hw * 0.8, g + hr),
        ],
        _fin,
        toward: Vector3(-1, 0, 0),
      );
      b.face(
        [
          on(x1 - deep, a * zi, g + 0.001),
          on(x1 - deep, c * zi, g + 0.001),
          on(x1 - deep, c * zi, hb),
          on(x1 - deep, a * zi, hb),
        ],
        _black,
        toward: Vector3(1, 0, 0),
      );
      b.face(
        [
          on(x1 - deep, a * zi, g + 0.001),
          on(x1 - deep, c * zi, g + 0.001),
          on(x1, c * zi, g + 0.001),
          on(x1, a * zi, g + 0.001),
        ],
        _black,
        toward: _up,
      );
    }
    _add('roof.scoop', b, fin: true);
  }

  // --- The whip aerial -----------------------------------------------------------

  void aerial() {
    if (e.aerial == Aerial.none) return;
    final screen = _piece('glass.windscreen');
    if (screen == null) return;
    // On the passenger's windscreen pillar, half way up it.
    final side = m.cabin.driverSide == CarSide.right
        ? CarSide.left
        : CarSide.right;
    final k = side.sign;
    final pts = _points(screen);
    final half = pts.map((p) => p.z.abs()).reduce(math.max);
    final edge = [
      for (final p in pts)
        if (p.z * k > half - 0.12) p,
    ];
    if (edge.length < 2) return;
    final foot = edge.reduce((p, q) => p.y < q.y ? p : q);
    final head = edge.reduce((p, q) => p.y > q.y ? p : q);
    final mid = foot + (head - foot) * 0.5;
    final x = mid.x - 0.03, y = mid.y;
    final z = (_side(k).at(x, y) ?? mid.z) + k * 0.004;
    // The mast leans back as the pillar does, never far.
    final lean = math.atan2(foot.x - head.x, head.y - foot.y).clamp(0.06, 0.32);
    final dir = Vector3(-math.sin(lean), math.cos(lean), 0);
    final o = Vector3(0, 0, k);
    final base = Vector3(x, y, z) + o * 0.02;
    // Its clamp on the pillar, the sprung foot, the mast in short
    // lengths (it bends back a little toward its tip), a bead on top.
    final clamp = _facets();
    clamp.box(
      Vector3(x - 0.014, y - 0.012, math.min(z, z + k * 0.03)),
      Vector3(x + 0.014, y + 0.012, math.max(z, z + k * 0.03)),
      _chrome,
      skip: {k > 0 ? '-z' : '+z'},
    );
    clamp.loft(
      _tube([base, base + dir * 0.075], const [0.0095, 0.008], 5),
      _black,
      open: 'first',
    );
    const length = 0.82, parts = 5;
    final path = [
      for (var i = 0; i <= parts; i++)
        base +
            dir * (0.075 + length * i / parts) +
            Vector3(-0.07 * (i / parts) * (i / parts), 0, 0),
    ];
    clamp.loft(
      _tube(path, [
        for (var i = 0; i <= parts; i++) 0.0048 - 0.0016 * i / parts,
      ], 3),
      _chrome,
      open: 'first',
    );
    final tip = path.last;
    clamp.box(tip - Vector3.all(0.006), tip + Vector3.all(0.006), _black);
    _add('aerial', clamp);
  }

  // --- Indicators in the front bumper's corners -------------------------------------

  void cornerLamps() {
    if (e.cornerLamps == CornerLamps.none) return;
    final bumper = m.find(MountKind.bumperF);
    if (bumper is! BumperMount || bumper.sections.isEmpty) return;
    final probe = ShellProbe([...shell, ...kit], 0, 1, glass: false);
    final s = bumper.sections;
    final ym = (s.first.y + s.last.y) / 2;
    final end = s.map((q) => q.end.z.abs()).reduce(math.min);
    const hw = 0.045, hh = 0.02;
    for (final side in [CarSide.right, CarSide.left]) {
      final k = side.sign;
      // In the corner, where the bumper turns to the side: as far out
      // as its face is still there for the whole lamp.
      for (var inset = 0.075; inset < 0.26; inset += 0.02) {
        final zc = k * (end - inset);
        final xc = probe.at(ym, zc);
        final xo = probe.at(ym, zc + k * hw), xi = probe.at(ym, zc - k * hw);
        final xu = probe.at(ym + hh, zc), xd = probe.at(ym - hh, zc);
        if (xc == null || xo == null || xi == null) continue;
        if (xu == null || xd == null) continue;
        // (Not on a corner turned further than a lamp can follow, nor
        // over a step in the face.)
        if ((xi - xo).abs() > 0.075 || (xu - xd).abs() > 0.03) continue;
        final t = Vector3(xo - xi, 0, k * 2 * hw).normalized();
        var n = Vector3(t.z, 0, -t.x) * k;
        if (n.x < 0) n = -n;
        // Its four corners on the face as it is there, the lens a
        // little proud of it, the bezel from the lens back to the face.
        final foot = <Vector3>[];
        for (final (a, b) in [(-hw, hh), (hw, hh), (hw, -hh), (-hw, -hh)]) {
          final z = zc + t.z * a;
          final x = probe.at(ym + b, z);
          if (x == null) break;
          foot.add(Vector3(x, ym + b, z));
        }
        if (foot.length < 4) continue;
        // (Flat enough for a lamp: no corner far off the others' plane.)
        final mid = foot.fold(Vector3.zero(), (a, b) => a + b) / 4.0;
        if (foot.any((p) => ((p - mid).dot(n)).abs() > 0.02)) continue;
        if ((xc - mid.x) > 0.008) continue;
        const proud = 0.012;
        final face = [for (final p in foot) p + n * proud];
        final rim = _facets();
        for (var i = 0; i < 4; i++) {
          final j = (i + 1) % 4;
          final out = (face[i] + face[j]) / 2.0 - (mid + n * proud);
          rim.face(
            [face[i], face[j], foot[j] + n * flushGap, foot[i] + n * flushGap],
            _trim,
            toward: out,
          );
        }
        final lens = Facets(page: pageTexels.toDouble());
        lens.face(face, Whole(cornerLampTile), toward: n, lamp: true);
        _add('lamp.corner.${side.name}', rim);
        out.add(CarPiece('light.corner.${side.name}', lens.build()));
        break;
      }
    }
  }
}

/// The corner indicators' lens on [page]: amber, fluted, a darker rim.
void paintCornerLamp(Page page) {
  final t = cornerLampTile;
  page.fill(t, (x, y, u, v) {
    final tx = x - t.x.toInt(), ty = y - t.y.toInt();
    if (tx == 0 || ty == 0 || tx == 7 || ty == 7) return 0xFFB06A10;
    final c = tx.isEven ? 0xFFF2A018 : 0xFFE08C10;
    return ty == 2 ? 0xFFFFC860 : c;
  });
}

/// The same on the lit page [lit]: glowing.
void litCornerLamp(Uint32List lit) {
  final t = cornerLampTile;
  final page = Page(lit);
  page.fill(t, (x, y, u, v) {
    final tx = x - t.x.toInt(), ty = y - t.y.toInt();
    if (tx == 0 || ty == 0 || tx == 7 || ty == 7) return 0xFFFFA020;
    return tx.isEven ? 0xFFFFE090 : 0xFFFFC850;
  });
}
