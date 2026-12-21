/// Builds a vehicle: the chassis's running gear, the body to its mount,
/// and every part where the layout leaves room for it. Parts set on a
/// surface stand [flushGap] off it; parts that share an end of the body
/// are stacked outwards in bands so none cuts through another.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';

import 'body.dart';
import 'design.dart';
import 'geometry.dart';
import 'layout.dart';
import 'model.dart';
import 'paint.dart';
import 'registry.dart';

const _g = flushGap;

VehicleModel buildVehicle(VehicleDesign raw, FacetLook look) {
  final d = VehicleKit.repair(raw);
  final chassis = chassisOf(d);
  final m = mountFor(chassis, seatsOf(d));
  final body = BodyShape(bodySpecs[d.body] ?? bodySpecs['kart']!, m);
  return _Builder(d, look, chassis, m, body).build();
}

class _Builder {
  _Builder(this.d, this.look, this.c, this.m, this.body);
  final VehicleDesign d;
  final FacetLook look;
  final ChassisSpec c;
  final Mount m;
  final BodyShape body;

  final _f = <String, Facets>{};
  late final PaintFrame paint;
  final pieces = <VehiclePiece>[];
  final wheels = <WheelSpot>[];
  final lights = <LightSpot>[];
  final collision = <Box3>[];
  Vector3? prop;

  Facets f(String name) => _f.putIfAbsent(
    name,
    () => Facets(pageTexels.toDouble())..byNormal = paint.byNormal,
  );

  String p(String slot) => VehicleKit.slot(slot)!.valueIn(d);

  double get rearX => m.x0 - body.endPad;
  double get frontX => m.x1 + body.endPad;
  double get baseY => m.baseY;

  VehicleModel build() {
    final top = math.max(m.roofY + 0.2, m.baseY + 0.6);
    paint = PaintFrame(m.x0 - 0.05, m.x1 + 0.05, m.baseY, top, m.halfW);
    body.buildShell(f('body'), paint);
    body.buildCabin(f('cabin'), f('glass'), paint);
    _runningGear();
    _seats();
    _steering();
    _front();
    final rearDepth = _back();
    _top();
    _motor(rearDepth);
    _windscreen();

    for (final e in _f.entries) {
      if (!e.value.isEmpty) pieces.add(VehiclePiece(e.key, e.value.build()));
    }
    final plan = PaintPlan(
      design: d,
      frame: paint,
      baseY: m.baseY,
      beltY: body.topAt((m.ck0 + m.ck1) / 2),
      hoodX: (m.ck1 + m.x1) / 2 + 0.05,
      doorX: (m.ck0 + m.ck1) / 2,
      doorY: m.baseY + (body.topAt((m.ck0 + m.ck1) / 2) - m.baseY) * 0.55,
      halfW: m.halfW,
    );
    final page = paintVehicle(plan, look.textureScale);
    _premultiply(page);
    return VehicleModel(
      design: d,
      look: look,
      pieces: pieces,
      page: page,
      pageSize: pageTexels * look.textureScale,
      info: _info(),
      shots: _shots(),
      shape: body,
    );
  }

  // ------------------------------------------------------------ chassis

  void _runningGear() {
    if (c.gear == Gear.hull) {
      _hull();
      return;
    }
    final fr = f('frame');
    final frameUv = flat(Atlas.frame);
    final plateLo = c.deckY - c.frameT;
    fr.box(
      Vector3(m.x0 + 0.1, plateLo, -c.frameHalfW),
      Vector3(m.x1 - 0.1, c.deckY, c.frameHalfW),
      frameUv,
    );
    final r = c.wheelR, w = c.wheelW, wz = wheelZ(c, m);
    for (final ax in [c.axleX, -c.axleX]) {
      for (final s in [1.0, -1.0]) {
        final inner = wz - w / 2;
        // The arm from the frame to the hub.
        fr.box(
          Vector3(ax - 0.03, r - 0.025, s * (c.frameHalfW + _g)),
          Vector3(ax + 0.03, r + 0.025, s * (inner - _g)),
          frameUv,
        );
        // A link up to the frame when the hub is below it.
        if (r + 0.025 < plateLo - 0.01) {
          fr.box(
            Vector3(ax - 0.025, r - 0.025, s * (c.frameHalfW - 0.06)),
            Vector3(ax + 0.025, plateLo - _g, s * (c.frameHalfW - 0.01)),
            frameUv,
          );
        }
        if (c.springs) {
          final sz = s * (c.frameHalfW + 0.09);
          f('springs').cylinderY(
            ax,
            sz,
            0.035,
            r + 0.025 + _g,
            c.deckY - _g,
            flat(Atlas.accent2),
          );
        }
        final name = 'wheel${ax > 0 ? 'F' : 'R'}${s > 0 ? 'R' : 'L'}';
        final hub = Vector3(ax, r, s * wz);
        pieces.add(
          VehiclePiece(name, _wheel(r, w, s), position: hub, wheel: true),
        );
        wheels.add(WheelSpot(name, hub, r, w, steer: ax > 0, drive: ax < 0));
      }
    }
  }

  /// A wheel round its hub: tread round the band, the rim on its sides,
  /// a hub nub outside.
  Mesh _wheel(double r, double w, double side) {
    final g = Facets(pageTexels.toDouble());
    const n = 14;
    Vector3 at(int i, double z) {
      final a = (i + 0.5) / n * 2 * math.pi;
      return Vector3(r * math.cos(a), r * math.sin(a), z);
    }

    for (var i = 0; i < n; i++) {
      final q = [
        at(i, -w / 2),
        at(i + 1, -w / 2),
        at(i + 1, w / 2),
        at(i, w / 2),
      ];
      final uv = [
        Atlas.tread.at(i / n, 0),
        Atlas.tread.at((i + 1) / n, 0),
        Atlas.tread.at((i + 1) / n, 1),
        Atlas.tread.at(i / n, 1),
      ];
      g.face(q, (p) => uv[q.indexOf(p)], inside: Vector3.zero());
    }
    UvMap rim(double s) =>
        (p) => Atlas.rim.at(0.5 + s * p.x / (2 * r), 0.5 - p.y / (2 * r));
    for (final z in [-w / 2, w / 2]) {
      g.face(
        [for (var i = 0; i < n; i++) at(i, z)],
        rim(z * side > 0 ? 1 : -1),
        inside: Vector3.zero(),
      );
    }
    final out = side * (w / 2 + _g);
    g.cylinderZ(
      0,
      0,
      r * 0.16,
      math.min(out, out + side * 0.03),
      math.max(out, out + side * 0.03),
      flat(Atlas.chrome),
      sides: 8,
    );
    return g.build();
  }

  void _hull() {
    final h = f('hull');
    final top = c.deckY;
    // (t along, deck half width, chine half width, chine Y, keel Y)
    const st = [
      (0.0, .92, .86, -.05, -.2),
      (0.45, .98, .9, -.06, -.24),
      (0.8, .86, .66, -.02, -.19),
      (1.0, .14, .06, .07, .02),
    ];
    final rings = [
      for (final (t, w, wc, cy, ky) in st)
        () {
          final x = m.x0 + t * m.length;
          final hw = w * m.halfW, cw = wc * m.halfW;
          return [
            Vector3(x, top, -hw),
            Vector3(x, top, hw),
            Vector3(x, cy, cw),
            Vector3(x, ky, 0),
            Vector3(x, cy, -cw),
          ];
        }(),
    ];
    (double, double) hullUv(Vector3 p) =>
        Atlas.hull.at((p.x - m.x0) / m.length, (top - p.y) / (top - c.keelY));
    h.loft(rings, hullUv);
    // No motor: a rudder and a little jet under the transom.
    if (p('motor') == 'none') {
      final x = m.x0;
      h.box(
        Vector3(x - 0.06, c.keelY + 0.06, -0.01),
        Vector3(x - _g, -0.03, 0.01),
        flat(Atlas.black),
      );
      prop = Vector3(x - 0.08, -0.12, 0);
    }
  }

  // ------------------------------------------------------------ cockpit

  void _seats() {
    final s = f('seats');
    final style = p('seat');
    final back = switch (style) {
      'bench' => 0.34,
      'racing' => 0.64,
      _ => 0.5,
    };
    final half = style == 'racing' ? 0.19 : 0.2;
    final uv = flat(Atlas.seat);
    for (final z in m.seatZ) {
      s.box(
        Vector3(m.hipX - 0.13, m.floorY + _g, z - half),
        Vector3(m.hipX + 0.22, m.cushionY, z + half),
        uv,
      );
      final y0 = m.floorY + _g, y1 = m.cushionY + back;
      s.loft([
        [
          Vector3(m.hipX - 0.21, y0, z - half),
          Vector3(m.hipX - 0.14, y0, z - half),
          Vector3(m.hipX - 0.14 - 0.04, y1, z - half),
          Vector3(m.hipX - 0.21 - 0.04, y1, z - half),
        ],
        [
          Vector3(m.hipX - 0.21, y0, z + half),
          Vector3(m.hipX - 0.14, y0, z + half),
          Vector3(m.hipX - 0.14 - 0.04, y1, z + half),
          Vector3(m.hipX - 0.21 - 0.04, y1, z + half),
        ],
      ], uv);
    }
    // Pedals for the driver.
    final dz = m.seatZ.first;
    for (final k in [-0.07, 0.07]) {
      s.box(
        Vector3(m.ck1 - 0.12, m.floorY + _g, dz + k - 0.03),
        Vector3(m.ck1 - 0.07, m.floorY + 0.06, dz + k + 0.03),
        flat(Atlas.chrome),
      );
    }
  }

  void _steering() {
    final s = f('steering');
    final kind = p('steer');
    final r = switch (kind) {
      'racing' => 0.12,
      'helm' => 0.17,
      _ => 0.14,
    };
    final t = kind == 'racing' ? 0.03 : 0.022;
    final hub = Vector3(m.steerX, m.steerY, m.seatZ.first);
    // Tilted back towards the driver.
    const tilt = 0.45;
    final ct = math.cos(tilt), stn = math.sin(tilt);
    s.transform = (p) =>
        hub + Vector3(p.x * ct - p.y * stn, p.x * stn + p.y * ct, p.z);
    // The rim: a ring in the local YZ plane.
    const n = 16;
    final path = <Vector3>[], rings = <List<Vector3>>[];
    for (var i = 0; i < n; i++) {
      final a = i / n * 2 * math.pi;
      final dir = Vector3(0, math.cos(a), math.sin(a));
      final c = dir * r;
      path.add(c);
      rings.add([
        c + dir * (t / 2) + Vector3(t / 2, 0, 0),
        c + dir * (t / 2) - Vector3(t / 2, 0, 0),
        c - dir * (t / 2) - Vector3(t / 2, 0, 0),
        c - dir * (t / 2) + Vector3(t / 2, 0, 0),
      ]);
    }
    s.tubeLoop(rings, path, flat(Atlas.black));
    // The hub and the spokes.
    const hb = 0.035;
    s.box(Vector3(-0.02, -hb, -hb), Vector3(0.02, hb, hb), flat(Atlas.trim));
    final spokes = switch (kind) {
      'helm' => [for (var i = 0; i < 8; i++) i * math.pi / 4],
      'racing' => [math.pi / 2, -math.pi / 2],
      _ => [math.pi / 2, -math.pi / 2, math.pi],
    };
    for (final a in spokes) {
      final dir = Vector3(0, math.cos(a), math.sin(a));
      s.bar(
        dir * (hb * 1.45 + _g),
        dir * (r - t / 2 - _g),
        0.014,
        flat(Atlas.chrome),
      );
    }
    s.transform = null;
    // The column, from behind the hub down into the dash.
    final fwd = Vector3(ct, stn, 0);
    final end = Vector3(
      m.ck1 - 0.03,
      math.min(m.floorY + 0.2, body.topAt(m.ck1) - 0.03),
      hub.z,
    );
    s.bar(hub + fwd * 0.03, end, 0.03, flat(Atlas.trim));
  }

  void _windscreen() {
    if (!openTop(d)) return;
    final kind = p('screen');
    if (kind == 'none') return;
    final x0 = m.ck1 - 0.012;
    final y0 = body.topAt(x0) + _g;
    final hgt = kind == 'tall' ? 0.42 : 0.2;
    final hw = math.min(body.widthAt(x0) - 0.02, m.ckHalfW + 0.04);
    // (Below the roll bar's reach and clear of the steering wheel.)
    pane(f('glass'), x0, y0, x0 - hgt * 0.45, y0 + hgt, hw);
  }

  // ------------------------------------------------------------ ends

  void _front() {
    final pt = f('parts');
    final x = frontX;
    final w0 = body.widthAt(m.x1);
    final bw = math.max(w0, 0.2) * 0.85 + 0.05;
    final bwz = math.min(bw, m.halfW * 0.85);
    switch (p('bumperF')) {
      case 'bar':
        pt.box(
          Vector3(x + _g, baseY + 0.005, -bwz),
          Vector3(x + 0.08, baseY + 0.065, bwz),
          flat(Atlas.trim),
        );
      case 'bull':
        pt.box(
          Vector3(x + _g, baseY + 0.005, -bwz),
          Vector3(x + 0.08, baseY + 0.065, bwz),
          flat(Atlas.trim),
        );
        final uz = bwz * 0.6;
        for (final s in [1.0, -1.0]) {
          pt.box(
            Vector3(x + 0.025, baseY + 0.065 + _g, s * uz - 0.02),
            Vector3(x + 0.06, baseY + 0.3, s * uz + 0.02),
            flat(Atlas.chrome),
          );
        }
        pt.box(
          Vector3(x + 0.02, baseY + 0.3 + _g, -uz - 0.03),
          Vector3(x + 0.065, baseY + 0.34, uz + 0.03),
          flat(Atlas.chrome),
        );
      case _:
        break;
    }
    collision.add(
      Box3(
        Vector3(m.x0 - body.endPad, m.baseY, -m.halfW),
        Vector3(m.x1 + body.endPad, body.topOver(m.x0, m.x1), m.halfW),
      ),
    );
    // Headlights.
    final kind = p('headlights');
    if (kind == 'none') return;
    final l = f('lamps');
    final lamp = flat(Atlas.headLamp);
    if (kind == 'bar') {
      double xa, xb, y, hw;
      if (body.flatRoof) {
        xa = body.roofX1! - 0.07;
        xb = body.roofX1! - 0.02;
        y = body.roofTop! + _g;
        hw = body.roofHalfW! * 0.5;
      } else {
        xa = m.x1 - 0.16;
        xb = m.x1 - 0.1;
        y = body.topOver(xa, xb) + _g;
        hw = body.widthAt(xa) * 0.5;
      }
      l.box(Vector3(xa, y, -hw), Vector3(xb, y + 0.05, hw), lamp, lamp: true);
      lights.add(
        LightSpot(
          'head',
          Vector3(xb, y + 0.025, 0),
          Vector3(1, 0, 0),
          0xFFFFF6C8,
        ),
      );
      return;
    }
    final xa = m.x1 - 0.18, xb = m.x1 - 0.12;
    final z = body.widthAt(m.x1 - 0.15) * 0.55;
    const r = 0.045;
    final y = body.topOver(xa, xb) + _g;
    for (final s in [1.0, -1.0]) {
      if (kind == 'round') {
        l.cylinderX(y + r, s * z, r, xa, xb, lamp, lamp: true);
      } else {
        l.box(
          Vector3(xa, y, s * z - r),
          Vector3(xb, y + 2 * r, s * z + r),
          lamp,
          lamp: true,
        );
      }
      lights.add(
        LightSpot(
          'head',
          Vector3(xb, y + r, s * z),
          Vector3(1, 0, 0),
          0xFFFFF6C8,
        ),
      );
    }
  }

  /// The parts behind the body, in bands outwards; returns how deep they
  /// reach behind [rearX] (an outboard goes behind them).
  double _back() {
    final pt = f('parts');
    final x = rearX;
    final w0 = body.widthAt(m.x0);
    final bwz = math.min(math.max(w0, 0.2) * 0.85 + 0.05, m.halfW * 0.85);
    var depth = 0.0;
    final bumper = p('bumperR');
    if (bumper != 'none') {
      pt.box(
        Vector3(x - 0.08, baseY + 0.005, -bwz),
        Vector3(x - _g, baseY + 0.065, bwz),
        flat(Atlas.trim),
      );
      depth = 0.085;
      if (bumper == 'tow') {
        pt.box(
          Vector3(x - 0.2, baseY + 0.02, -0.02),
          Vector3(x - 0.08 - _g, baseY + 0.045, 0.02),
          flat(Atlas.chrome),
        );
        pt.box(
          Vector3(x - 0.2, baseY + 0.045 + _g, -0.022),
          Vector3(x - 0.156, baseY + 0.09, 0.022),
          flat(Atlas.chrome),
        );
        depth = 0.205;
      }
    }
    // Taillights on the back face (above a ring).
    final lampZ = w0 - 0.05;
    final kind = p('taillights');
    final ly = baseY + (body.spec.ring ? 0.135 : 0.1);
    if (kind != 'none') {
      final l = f('lamps');
      final lamp = flat(Atlas.tailLamp);
      final lx = m.x0;
      for (final s in [1.0, -1.0]) {
        if (kind == 'round') {
          l.cylinderX(
            ly,
            s * lampZ,
            0.025,
            lx - 0.02,
            lx - _g,
            lamp,
            lamp: true,
          );
        } else {
          l.box(
            Vector3(lx - 0.02, ly - 0.015, s * lampZ - 0.03),
            Vector3(lx - _g, ly + 0.015, s * lampZ + 0.03),
            lamp,
            lamp: true,
          );
        }
        lights.add(
          LightSpot(
            'tail',
            Vector3(lx - 0.02, ly, s * lampZ),
            Vector3(-1, 0, 0),
            0xFFFF3A2E,
          ),
        );
      }
      if (!body.spec.ring) depth = math.max(depth, 0.023);
    }
    // Exhausts: pipes between the lamps, or stacks.
    final ex = p('exhaust');
    final room = kind == 'none' ? m.halfW : lampZ - 0.03 - 0.028 - _g;
    final pipes = switch (ex) {
      'twin' => [0.12],
      'quad' => [0.08, 0.17],
      _ => <double>[],
    };
    for (final z in pipes) {
      if (z > room) continue;
      for (final s in [1.0, -1.0]) {
        pt.cylinderX(
          baseY + 0.1,
          s * z,
          0.028,
          x - 0.1,
          x - _g,
          flat(Atlas.chrome),
        );
      }
      depth = math.max(depth, 0.105);
    }
    if (ex == 'stacks') {
      final top = body.topAt(m.x0) + 0.22;
      for (final s in [1.0, -1.0]) {
        pt.cylinderY(
          x - 0.05,
          s * 0.12,
          0.03,
          baseY + 0.072,
          top,
          flat(Atlas.chrome),
        );
      }
      depth = math.max(depth, 0.085);
    }
    return depth;
  }

  /// The rear deck: where the spoiler, a rocket and the antenna stand
  /// (the roof's back end on a van).
  double get _deckStart =>
      body.hasRoof && body.spec.roofToTail ? body.roofX0! + 0.02 : m.x0 + 0.03;

  void _top() {
    final pt = f('parts');
    final xs = _deckStart;
    // Spoiler.
    final sp = p('spoiler');
    final deck = body.topOver(xs, xs + 0.18);
    if (sp == 'ducktail') {
      final hw = body.widthAt(xs) - 0.03;
      final y = deck + _g;
      pt.loft([
        for (final z in [-hw, hw])
          [
            Vector3(xs, y, z),
            Vector3(xs + 0.16, y, z),
            Vector3(xs, y + 0.07, z),
          ],
      ], null);
    } else if (sp == 'wing' || sp == 'twin') {
      final sz = body.widthAt(xs + 0.09) - 0.04;
      for (final s in [1.0, -1.0]) {
        pt.box(
          Vector3(xs + 0.06, deck + _g, s * sz - 0.012),
          Vector3(xs + 0.12, deck + 0.24, s * sz + 0.012),
          flat(Atlas.trim),
        );
      }
      final ww = sz + 0.05;
      for (var i = 0; i < (sp == 'twin' ? 2 : 1); i++) {
        final y = deck + 0.24 + _g + i * 0.08;
        pt.loft([
          for (final z in [-ww, ww])
            [
              Vector3(xs, y + 0.01, z),
              Vector3(xs + 0.18, y + 0.03, z),
              Vector3(xs + 0.18, y, z),
            ],
        ], flat(Atlas.accent));
      }
    }
    // Antenna, behind the spoiler.
    final ant = p('antenna');
    if (ant != 'none') {
      final x = xs + 0.24;
      final onRoof = body.hasRoof && x >= body.roofX0! && x <= body.roofX1!;
      final z = onRoof ? body.roofHalfW! - 0.015 : body.widthAt(x) - 0.05;
      final y0 = body.topOver(x - 0.006, x + 0.006) + _g;
      final y1 = y0 + 0.65;
      pt.box(
        Vector3(x - 0.006, y0, z - 0.006),
        Vector3(x + 0.006, y1, z + 0.006),
        flat(Atlas.black),
      );
      final fx = x - 0.006 - _g;
      switch (ant) {
        case 'flag':
          pt.box(
            Vector3(fx - 0.22, y1 - 0.17, z - 0.003),
            Vector3(fx, y1 - 0.01, z + 0.003),
            (q) => Atlas.flag.at((fx - q.x) / 0.22, (y1 - 0.01 - q.y) / 0.16),
          );
        case 'pennant':
          pt.loft([
            for (final dz in [-0.003, 0.003])
              [
                Vector3(fx, y1 - 0.01, z + dz),
                Vector3(fx - 0.26, y1 - 0.07, z + dz),
                Vector3(fx, y1 - 0.13, z + dz),
              ],
          ], (q) => Atlas.flag.at((fx - q.x) / 0.26, (y1 - 0.01 - q.y) / 0.12));
        case 'ball':
          const r = 0.04;
          final c = Vector3(x, y1 + _g + r, z);
          pt.loft([
            for (var i = 0; i <= 4; i++)
              () {
                final a = -math.pi / 2 + i * math.pi / 4;
                final rr = math.max(0.004, r * math.cos(a));
                final y = c.y + r * math.sin(a);
                return [
                  for (var k = 0; k < 6; k++)
                    Vector3(
                      c.x + rr * math.cos(k / 6 * 2 * math.pi),
                      y,
                      c.z + rr * math.sin(k / 6 * 2 * math.pi),
                    ),
                ];
              }(),
          ], flat(Atlas.flag));
      }
    }
    // Roof rack.
    final rack = p('rack');
    if (rack != 'none' && body.flatRoof) {
      final a = body.spec.roofToTail ? body.roofX0! + 0.3 : body.roofX0! + 0.08;
      final b = body.roofX1! - 0.1;
      final rz = body.roofHalfW! - 0.062;
      final y = body.roofTop! + _g;
      for (final s in [1.0, -1.0]) {
        pt.box(
          Vector3(a, y, s * rz - 0.015),
          Vector3(b, y + 0.03, s * rz + 0.015),
          flat(Atlas.black),
        );
      }
      final cz = body.roofHalfW! - 0.04;
      final y2 = y + 0.03 + _g;
      final cross = [a + 0.06, (a + b) / 2, b - 0.06];
      for (final cx in cross) {
        pt.box(
          Vector3(cx - 0.015, y2, -cz),
          Vector3(cx + 0.015, y2 + 0.025, cz),
          flat(Atlas.chrome),
        );
      }
      if (rack == 'basket') {
        final y3 = y2 + 0.025 + _g;
        for (final s in [1.0, -1.0]) {
          pt.box(
            Vector3(a + 0.04, y3, s * (cz - 0.02) - 0.012),
            Vector3(b - 0.04, y3 + 0.06, s * (cz - 0.02) + 0.012),
            flat(Atlas.black),
          );
        }
      }
    }
  }

  void _motor(double rearDepth) {
    final kind = p('motor');
    final pt = f('motor');
    switch (kind) {
      case 'outboard' || 'twin':
        final xo = rearX - rearDepth - _g;
        final boat = c.gear == Gear.hull;
        final cy0 = baseY + 0.06, cy1 = baseY + 0.26;
        final legBottom = boat ? -0.16 : math.max(0.08, cy0 - 0.3);
        final zs = kind == 'twin' ? [-0.13, 0.13] : [0.0];
        for (final z in zs) {
          pt.box(
            Vector3(xo - 0.22, cy0, z - 0.09),
            Vector3(xo, cy1, z + 0.09),
            flat(Atlas.motor),
          );
          pt.box(
            Vector3(xo - 0.16, legBottom, z - 0.025),
            Vector3(xo - 0.1, cy0 - _g, z + 0.025),
            flat(Atlas.black),
          );
          pt.cylinderX(
            legBottom + 0.03,
            z,
            0.03,
            xo - 0.2,
            xo - 0.16 - 0.005,
            flat(Atlas.chrome),
          );
          pt.box(
            Vector3(xo - 0.215, legBottom - 0.04, z - 0.012),
            Vector3(xo - 0.205, legBottom + 0.1, z + 0.012),
            flat(Atlas.chrome),
          );
        }
        prop = Vector3(xo - 0.21, legBottom + 0.03, 0);
      case 'blower':
        final xa = m.ck1 + 0.08, xb = m.ck1 + 0.3;
        final y = body.topOver(xa, xb) + _g;
        pt.box(
          Vector3(xa, y, -0.11),
          Vector3(xb, y + 0.12, 0.11),
          flat(Atlas.chrome),
        );
        pt.box(
          Vector3(xa + 0.02, y + 0.12 + _g, -0.08),
          Vector3(xb - 0.06, y + 0.19, 0.08),
          flat(Atlas.motor),
        );
      case 'rocket':
        final xa = _deckStart;
        final xb = xa + 0.42;
        final duck = p('spoiler') == 'ducktail' ? 0.07 + _g : 0.0;
        const r = 0.075;
        final y = body.topOver(xa, xb) + _g + duck + r;
        pt.cylinderX(y, 0, r, xa, xb, flat(Atlas.motor), sides: 10);
        pt.cylinderX(
          y,
          0,
          r * 0.75,
          xb + _g,
          xb + 0.08,
          flat(Atlas.chrome),
          sides: 10,
        );
    }
  }

  // ------------------------------------------------------------ data

  VehicleInfo _info() {
    var lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    void grow(Vector3 q) {
      lo = Vector3(
        math.min(lo.x, q.x),
        math.min(lo.y, q.y),
        math.min(lo.z, q.z),
      );
      hi = Vector3(
        math.max(hi.x, q.x),
        math.max(hi.y, q.y),
        math.max(hi.z, q.z),
      );
    }

    for (final fs in _f.values) {
      fs.points.forEach(grow);
    }
    for (final w in wheels) {
      grow(
        w.hub + Vector3(w.radius, w.radius, w.width / 2 + 0.035 * w.hub.z.sign),
      );
      grow(w.hub - Vector3(w.radius, w.radius, w.width / 2));
    }
    final dz = m.seatZ.first;
    return VehicleInfo(
      chassis: c.id,
      body: body.spec.id,
      seats: [
        for (final (i, z) in m.seatZ.indexed)
          SeatSpot(
            Vector3(m.hipX, m.cushionY + Mount.hipLift, z),
            m.cushionY,
            driver: i == 0,
          ),
      ],
      pedals: Box3(
        Vector3(m.hipX + 0.25, m.floorY, dz - 0.15),
        Vector3(m.ck1 - 0.03, m.floorY + 0.08, dz + 0.15),
      ),
      steeringWheel: Vector3(m.steerX, m.steerY, dz),
      wheels: wheels,
      travel: c.travel,
      mass: c.mass + _bodyMass(),
      bounds: Box3(lo, hi),
      collision: [
        ...collision,
        if (c.gear == Gear.hull)
          Box3(
            Vector3(m.x0, c.keelY, -m.halfW),
            Vector3(m.x1, c.deckY, m.halfW),
          )
        else
          Box3(
            Vector3(m.x0 + 0.1, c.deckY - c.frameT, -c.frameHalfW),
            Vector3(m.x1 - 0.1, c.deckY, c.frameHalfW),
          ),
        if (body.hasRoof)
          Box3(
            Vector3(body.roofX0!, m.roofY, -body.roofHalfW!),
            Vector3(
              body.roofX1!,
              body.roofTopAt((body.roofX0! + body.roofX1!) / 2),
              body.roofHalfW!,
            ),
          ),
      ],
      lights: lights,
      waterline: c.gear == Gear.hull ? 0 : null,
      prop: prop,
      roofUnderside: body.hasRoof ? m.roofY : null,
    );
  }

  double _bodyMass() => switch (body.spec.id) {
    'van' || 'monster' || 'pod' => 220,
    'pickup' || 'cabin' => 180,
    'kart' || 'hover' => 60,
    _ => 120,
  };

  Map<String, VehicleShot> _shots() {
    final l = m.length + 2 * body.endPad;
    final h = math.max(
      body.hasRoof ? body.roofTopAt(m.ck0 + 0.3) : m.cushionY + 0.6,
      c.wheelR * 2,
    );
    final mid = Vector3((m.x0 + m.x1) / 2, h * 0.45, 0);
    final big = math.max(l, h * 1.4);
    final wheel = wheels.isEmpty
        ? Vector3(m.x0, 0, 0)
        : wheels.firstWhere((w) => w.hub.z > 0 && w.hub.x > 0).hub;
    return {
      'full': VehicleShot(mid, big * 1.3, -0.42, 0.72),
      'side': VehicleShot(mid, big * 1.12, -0.04, 0),
      'front': VehicleShot(mid, big * 0.95, -0.25, math.pi / 2 - 0.45),
      'back': VehicleShot(mid, big * 0.95, -0.3, -math.pi / 2 - 0.45),
      'top': VehicleShot(mid, big * 1.1, -1.5, 0),
      'wheels': VehicleShot(wheel, math.max(c.wheelR, 0.2) * 5, -0.15, 0.45),
      'cockpit': VehicleShot(
        Vector3(m.hipX + 0.2, m.cushionY + 0.15, 0),
        1.5,
        -0.8,
        0.5,
      ),
    };
  }
}

void _premultiply(List<int> page) {
  for (var i = 0; i < page.length; i++) {
    final c = page[i], a = (c >> 24) & 255;
    if (a == 255) continue;
    int ch(int s) => (((c >> s) & 255) * a + 127) ~/ 255;
    page[i] = (a << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }
}
