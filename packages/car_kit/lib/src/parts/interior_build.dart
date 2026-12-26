/// The interior, built: seats, the steering wheel, the gear lever, what
/// stands on the dash, mats, a roll cage, harnesses and what is behind
/// the front seats. Every part is made from the body's cabin mount alone
/// (its floor, walls, seat spots, steering column, dash and roof
/// lining), so one builder serves every body; right- and left-hand drive
/// follow the mount. A body with no cabin of its own (a grey box) gets a
/// plain floor, dash and pedals too.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/cabin_page.dart';
import 'interior.dart';

/// What [buildInterior] makes: the pieces, and the seats as built.
class InteriorBuild {
  const InteriorBuild(this.pieces, this.seats);
  final List<CarPiece> pieces;
  final List<CarSeat> seats;
}

/// The interior [s] in a body with the mounts [m]. [shell]: the body has
/// no cabin of its own (a grey box): a floor, a dash and pedals are
/// built too. [clearTint]: a clear knob's colour.
InteriorBuild buildInterior(
  InteriorSpec s,
  CarMounts m, {
  bool shell = false,
  int clearTint = 0xFFE86A5A,
  bool sideGlass = true,
}) {
  final b = _Interior(s, m.cabin, clearTint)..sideGlass = sideGlass;
  if (shell) b.shell();
  b.all();
  return InteriorBuild(b.finish(), b.seats);
}

/// The steering wheel's rim in a cabin: its middle, the way it faces
/// (towards the driver) and its radius to the middle of the rim.
(Vector3 centre, Vector3 axis, double radius) steeringRim(
  SteeringWheel w,
  CabinMount c,
) {
  final axis = (c.columnTo - c.columnFrom).normalized();
  return (c.columnTo + axis * w.dish, axis, w.radius - w.rim / 2);
}

const _seat = Fitted(CabinAtlas.seat, density: 64);
const _dark = Fitted(CabinAtlas.dark), _chrome = Fitted(CabinAtlas.chrome);
const _carpet = Fitted(CabinAtlas.carpet, density: 30);
const _knob = Fitted(CabinAtlas.knob), _grip = Fitted(CabinAtlas.grip);
const _cage = Fitted(CabinAtlas.cage), _spoke = Fitted(CabinAtlas.spoke);
const _boss = Fitted(CabinAtlas.boss), _board = Fitted(CabinAtlas.board);
const _runner = Fitted(CabinAtlas.runner);
final _up = Vector3(0, 1, 0);
final _fwd = Vector3(1, 0, 0), _aft = Vector3(-1, 0, 0);

/// The section [profile] carried along [path], mitred at its corners. A
/// profile point is (across the path: along tangent x [ref]; along
/// [ref]).
List<List<Vector3>> _sweep(
  List<Vector3> path,
  Vector3 ref,
  List<(double, double)> profile,
) {
  final n = path.length;
  Vector3 dir(int i) => (path[i + 1] - path[i]).normalized();
  final rings = <List<Vector3>>[];
  for (var i = 0; i < n; i++) {
    final tin = i > 0 ? dir(i - 1) : dir(i);
    final tout = i + 1 < n ? dir(i) : tin;
    var t = tin + tout;
    t = t.length < 1e-6 ? tout : t.normalized();
    final side = t.cross(ref).normalized();
    final was = tin.cross(ref).normalized();
    final k = 1 / math.max(0.3, side.dot(was));
    rings.add([
      for (final (a, b) in profile) path[i] + side * (a * k) + ref * b,
    ]);
  }
  return rings;
}

List<(double, double)> _square(double t) => [
  (-t / 2, -t / 2),
  (t / 2, -t / 2),
  (t / 2, t / 2),
  (-t / 2, t / 2),
];

/// A seat's shape.
class _Shape {
  const _Shape({
    required this.w,
    this.bolster = 0,
    this.bolsterW = 0.05,
    this.thick = 0.07,
    required this.backH,
    this.backT = 0.09,
    required this.rings,
    this.head,
    this.panels = 1,
  });

  /// Half width; the cushion's bolsters (how far they stand up, how
  /// wide); the cushion's thickness.
  final double w, bolster, bolsterW, thick;

  /// The backrest: its height and thickness, and its sections bottom to
  /// top (how far up, 0..1; half width; how far the bolsters stand out).
  final double backH, backT;
  final List<(double, double, double)> rings;

  /// A headrest: half width, height (null: none).
  final (double, double)? head;

  /// Panels across (a bench: one for each sitter).
  final int panels;
}

class _Interior {
  _Interior(this.s, this.c, this.clearTint);
  final InteriorSpec s;
  final CabinMount c;
  final int clearTint;

  /// The body has glass in its sides behind the front doors.
  bool sideGlass = true;

  final _facets = <String, Facets>{};
  final _origin = <String, Vector3>{};
  final _clear = <String>{};
  final seats = <CarSeat>[];

  /// The driver's side: 1 right, -1 left.
  double get d => c.driverSide.sign;

  Facets f(String name, {Vector3? origin, bool clear = false}) {
    if (origin != null) _origin[name] = origin;
    if (clear) _clear.add(name);
    return _facets[name] ??= Facets(page: cabinTexels.toDouble());
  }

  List<CarPiece> finish() => [
    for (final e in _facets.entries)
      if (!e.value.isEmpty)
        CarPiece(
          e.key,
          e.value.build(),
          position: _origin[e.key],
          cabin: true,
          glass: _clear.contains(e.key),
          tint: _clear.contains(e.key) ? clearTint : null,
          plastic: _clear.contains(e.key),
        ),
  ];

  late final front = frontRow(c);
  late final rear = rearRow(c);
  double get floor => c.floorY + 0.0006;

  /// The floor under [spot] (a step it stands on, or the cabin's).
  double floorOf(SeatSpot spot) =>
      spot.floorY == null ? floor : spot.floorY! + 0.0006;

  /// The middle of the front row, across.
  late final double mid = front.length < 2
      ? front.first.hip.z - d * (s.seats.half + 0.12)
      : (front.first.hip.z + front.last.hip.z) / 2;

  void all() {
    frontSeats();
    rearCabin();
    steering();
    lever();
    dash();
    mats();
    cage();
    ornament();
    curtains();
  }

  // --- A grey box's cabin ---------------------------------------------------

  void shell() {
    final g = f('cabin.floor');
    final x0 = c.pedalMax.x, hw = c.halfWidth;
    g.quad(
      Vector3(x0, c.floorY, -hw),
      Vector3(x0, c.floorY, hw),
      Vector3(c.rearX, c.floorY, hw),
      Vector3(c.rearX, c.floorY, -hw),
      _carpet,
      toward: _up,
      slab: 0.5,
    );
    // The dash: a slab from the bulkhead back to its face, the dials
    // before the driver.
    final dw = c.doorHalfWidth - 0.02;
    final deep = math.min(0.28, math.max(0.08, x0 - c.dashX - 0.02));
    final lo = Vector3(c.dashX, c.dashLowY, -dw);
    final hi = Vector3(c.dashX + deep, c.dashTopY, dw);
    f('dash').box(lo, hi, _dark, skip: {'+x', '-x'});
    // Its face (as the box's): the dials a lamp of their own.
    wholeParts(
      [
        Vector3(lo.x, hi.y, lo.z),
        Vector3(lo.x, hi.y, hi.z),
        Vector3(lo.x, lo.y, hi.z),
        Vector3(lo.x, lo.y, lo.z),
      ],
      Whole(CabinAtlas.dash, flip: d < 0),
      dashDials,
      (i) => f(i == 1 ? 'dash.dials' : 'dash'),
      toward: Vector3(-1, 0, 0),
    );
    // The pedals: clutch, brake, accelerator.
    final zd = c.driverSeat.hip.z;
    final px = c.pedalMax.x - 0.02;
    for (final (z, w, top) in [
      (-0.1, 0.03, 0.125),
      (0.0, 0.035, 0.125),
      (0.1, 0.022, 0.155),
    ]) {
      f('pedals').box(
        Vector3(px - 0.015, c.floorY + 0.055, zd + z - w),
        Vector3(px, c.floorY + top, zd + z + w),
        const Fitted(CabinAtlas.pedal),
      );
    }
  }

  // --- The seats ------------------------------------------------------------

  /// One seat: its cushion ([name]), its backrest ('seatback...': its
  /// own piece, hinged at its foot) and its base. [hx], [zc]: the hips
  /// along and the seat's middle across; [yc]: the cushion's top;
  /// [lean]: how far the backrest leans back. Returns the hinge.
  /// How far each seat's cushion stands clear of the floor.
  final _room = <String, double>{};

  Vector3 seat(
    String id,
    _Shape sh,
    double hx,
    double zc,
    double yc,
    double lean, {
    bool harness = false,
    double arm = 0,
    bool fixed = false,
    double swing = 0,
    double? on,
  }) {
    // (The floor it stands on.)
    final floor = on ?? this.floor;
    final cu = f('seat.$id');
    Vector3 p(double fx, double y, double z) => Vector3(hx + fx, y, zc + z);
    // (A low cabin's cushion is thinner: it stands on the floor, and
    // goes down no further than that.)
    final w = sh.w, y0 = math.max(yc - sh.thick, floor + 0.006);
    _room[id] = y0 - floor - 0.004;
    final padW = sh.bolster > 0 ? w - sh.bolsterW - 0.025 : w;

    // The cushion: its section from the left over the top to the right,
    // carried from under the backrest to the front, where it rolls off.
    final yb = yc + sh.bolster;
    final section = <(double, double)>[
      (-w, y0),
      (-w, sh.bolster > 0 ? yb : yc),
      if (sh.bolster > 0) ...[(-w + sh.bolsterW, yb), (-padW, yc)],
      for (var i = 1; i < sh.panels; i++)
        (-padW + 2 * padW * i / sh.panels, yc),
      if (sh.bolster > 0) ...[(padW, yc), (w - sh.bolsterW, yb)],
      (w, sh.bolster > 0 ? yb : yc),
      (w, y0),
    ];
    // (The backrest goes down behind the cushion to its underside: the
    // cushion starts at the backrest's face, clear of it however far it
    // leans.)
    final by = yc + 0.006;
    final bd0 = sh.rings.first.$3;
    final u0 = (y0 - by - math.sin(lean) * bd0) / math.cos(lean);
    final back =
        -0.11 -
        math.sin(lean) * u0 +
        math.cos(lean) * bd0 +
        flushGap +
        swing * (by - y0);
    const roll = 0.24, tip = seatAhead;
    List<Vector3> ring(double fx, double fall) => [
      for (final (z, y) in section)
        p(fx, y > y0 ? math.max(y0, y - fall) : y, z),
    ];
    final rings = [ring(back, 0), ring(roll, 0), ring(tip, 0.032)];
    bool isPad(int k) {
      final (za, ya) = section[k];
      final (zb, yb2) = section[k + 1];
      return ya == yc && yb2 == yc && za.abs() <= padW + 1e-9 && zb > za;
    }

    Cover padCover(int k) {
      final za = section[k].$1, zb = section[k + 1].$1;
      return Mapped(
        (q) => CabinAtlas.insert.at(
          (q.z - zc - za) / (zb - za),
          (tip - (q.x - hx)) / (tip - back),
        ),
      );
    }

    for (var i = 0; i + 1 < rings.length; i++) {
      final a = rings[i], b = rings[i + 1];
      for (var k = 0; k + 1 < section.length; k++) {
        final q = [a[k], a[k + 1], b[k + 1], b[k]];
        final n = (a[k + 1] - a[k]).cross(b[k] - a[k]);
        cu.face(q, isPad(k) ? padCover(k) : _seat, toward: n);
      }
    }
    // Its front and its back.
    final last = rings.last;
    if (sh.bolster > 0) {
      final n = section.length;
      Vector3 under(int k) => p(tip, y0, section[k].$1);
      cu.face(
        [last[0], last[1], last[2], last[3], under(3)],
        _seat,
        toward: _fwd,
      );
      cu.face(
        [under(3), last[3], last[n - 4], under(n - 4)],
        _seat,
        toward: _fwd,
      );
      cu.face(
        [under(n - 4), last[n - 4], last[n - 3], last[n - 2], last[n - 1]],
        _seat,
        toward: _fwd,
      );
    } else {
      cu.face(
        [last.first, last[1], last[last.length - 2], last.last],
        _seat,
        toward: _fwd,
      );
    }
    cu.face(
      [p(back, y0, -w), p(back, yc, -w), p(back, yc, w), p(back, y0, w)],
      _seat,
      toward: _aft,
    );

    // The base: a dark plinth under it, open on top (a cushion set down
    // goes into it).
    final top = y0 - 0.004;
    if (top - floor > 0.02) {
      f('seatbase.$id').box(
        p(-0.11, floor, -w + 0.05),
        p(0.27, top, w - 0.05),
        _dark,
        skip: {'-y', '+y'},
      );
    }

    // The backrest: hinged at its foot, leaning back; its section from
    // the right round the front to the left, and across the back.
    final pivot = p(-0.16, by, 0);
    final bk = f(
      fixed ? 'seat.$id' : 'seatback.$id',
      origin: fixed ? null : pivot,
    );
    final o = fixed ? Vector3.zero() : pivot;
    final up = Vector3(-math.sin(lean), math.cos(lean), 0);
    final out = Vector3(math.cos(lean), math.sin(lean), 0);
    final foot = p(-0.11, by, 0) - o;
    // (In a low cabin the back's foot stands on the floor.)
    final least = floor + 0.004 - o.y;
    Vector3 q(double u, double n, double z) {
      final v = foot + up * u + out * n + Vector3(0, 0, z);
      if (v.y < least) v.y = least;
      return v;
    }

    final h = sh.backH, t = sh.backT;
    final flat = sh.rings.every((r) => r.$3 == 0);
    List<(double z, double n)> loop((double, double, double) r) {
      // (A little narrower than the cushion: their sides are not in one
      // plane.)
      final hw = r.$2 - 0.004, bd = r.$3;
      final pw = flat ? hw : hw - sh.bolsterW - 0.02;
      return [
        (hw, -t),
        (hw, bd),
        if (!flat) ...[(hw - sh.bolsterW, bd), (pw, 0)],
        for (var i = 1; i < sh.panels; i++) (pw - 2 * pw * i / sh.panels, 0),
        if (!flat) ...[(-pw, 0), (-hw + sh.bolsterW, bd)],
        (-hw, bd),
        (-hw, -t),
      ];
    }

    final loops = [for (final r in sh.rings) loop(r)];
    final count = loops.first.length;
    final padFrom = flat ? 1 : 3, padTo = padFrom + sh.panels;
    for (var i = 0; i + 1 < loops.length; i++) {
      final ua = i == 0 ? u0 : sh.rings[i].$1 * h, ub = sh.rings[i + 1].$1 * h;
      for (var k = 0; k < count; k++) {
        final k1 = (k + 1) % count;
        final (za, na) = loops[i][k];
        final (zb, nb) = loops[i][k1];
        final (zc2, nc) = loops[i + 1][k1];
        final (zd2, nd) = loops[i + 1][k];
        final a = q(ua, na, za), b = q(ua, nb, zb);
        final e = q(ub, nc, zc2), g = q(ub, nd, zd2);
        final n = (b - a).cross(g - a);
        final pad = k >= padFrom && k < padTo;
        final zl = loops.first[k].$1, zr = loops.first[k1].$1;
        cu2(
          bk,
          [a, b, e, g],
          pad
              ? Mapped((v) {
                  final rel = v - foot;
                  return CabinAtlas.insert.at(
                    zl == zr ? 0.5 : (zl - rel.z) / (zl - zr),
                    (1 - rel.dot(up) / h).clamp(0.0, 1.0),
                  );
                })
              : _seat,
          n,
        );
      }
    }
    // Its top.
    final (_, tw, _) = sh.rings.last;
    bk.face(
      [q(h, -t, tw), q(h, 0, tw), q(h, 0, -tw), q(h, -t, -tw)],
      _seat,
      toward: up,
    );
    // A headrest, a finger above the back.
    if (sh.head case (final hw, final hh)?) {
      final u0 = h + 0.006, u1 = h + 0.006 + hh;
      List<Vector3> rect(double n, double inset) => [
        q(u1 - inset, n, hw - inset),
        q(u1 - inset, n, -hw + inset),
        q(u0, n, -hw + inset),
        q(u0, n, hw - inset),
      ];
      final fr = rect(-0.008, 0.012), mid = rect(-0.03, 0);
      final rr = rect(-t + 0.012, 0.008);
      bk.face(fr, _seat, toward: out);
      bk.face(rr, _seat, toward: -out);
      for (final (a, b) in [(fr, mid), (mid, rr)]) {
        for (final k in [0, 1, 3]) {
          final k1 = (k + 1) % 4;
          final quad = [a[k], a[k1], b[k1], b[k]];
          final m4 = quad.fold(Vector3.zero(), (x, v) => x + v) / 4.0;
          final centre = q((u0 + u1) / 2, -t / 2, 0);
          bk.face(quad, _seat, toward: m4 - centre);
        }
      }
    }
    // A harness: two shoulder straps down the back, a lap belt with its
    // buckle across the cushion.
    if (harness) {
      const belt = Whole(CabinAtlas.belt);
      for (final k in [1.0, -1.0]) {
        bk.face(
          [
            q(0.74 * h, 0.005, k * 0.04),
            q(0.06 * h, 0.005, k * 0.03),
            q(0.06 * h, 0.005, k * 0.075),
            q(0.74 * h, 0.005, k * 0.085),
          ],
          belt,
          toward: out,
        );
      }
      final ly = yc + 0.005;
      for (final (z0, z1, cover) in <(double, double, Cover)>[
        (-padW + 0.005, -0.03, belt),
        (-0.03, 0.03, const Whole(CabinAtlas.buckle)),
        (0.03, padW - 0.005, belt),
      ]) {
        cu.face(
          [p(0.07, ly, z0), p(0.07, ly, z1), p(0.02, ly, z1), p(0.02, ly, z0)],
          cover,
          toward: _up,
        );
      }
    }
    // An armrest along the side towards the middle of the car.
    if (arm != 0) {
      final z0 = arm * (w + 0.005), z1 = arm * (w + captainArm);
      cu.box(p(-0.2, yc + 0.16, z0), p(0.2, yc + 0.2, z1), _seat);
    }
    return pivot;
  }

  /// A face whose normal is known from its winding.
  void cu2(Facets to, List<Vector3> q, Cover cover, Vector3 n) =>
      to.face(q, cover, toward: n);

  void frontSeats() {
    final st = s.seats;
    final harness = s.harness == Harness.fourPoint && st == Seats.racing;
    if (st.across && front.length > 1) {
      // One bench for the row.
      final hx = front.first.hip.x, zc = mid;
      final w = (front.last.hip.z - front.first.hip.z) / 2 + st.half;
      final yc = front.first.cushionY;
      final pivot = seat(
        'front',
        _Shape(
          w: w,
          backH: 0.46,
          backT: 0.08,
          rings: [(0, w, 0), (0.7, w, 0), (1, w - 0.02, 0)],
          panels: front.length,
        ),
        hx,
        zc,
        yc,
        st.recline,
        swing: st.maxRecline - st.recline,
        on: floorOf(front.first),
      );
      for (final spot in front) {
        seats.add(_spot(spot, 0, st, 'front', pivot));
      }
      return;
    }
    for (final spot in front) {
      final side = spot.hip.z >= mid ? 'right' : 'left';
      final id = front.length == 1 ? 'front.right' : 'front.$side';
      final yc = spot.cushionY - _sink(spot, st);
      final w = st == Seats.splitBench ? splitHalf(c) : st.half;
      final shape = switch (st) {
        Seats.buckets || Seats.bench => _Shape(
          w: w,
          bolster: 0.035,
          backH: 0.56,
          rings: [(0, w, 0.04), (0.62, w, 0.04), (1, w - 0.035, 0)],
          head: (0.11, 0.16),
        ),
        Seats.splitBench => _Shape(
          w: w,
          backH: 0.5,
          backT: 0.08,
          rings: [(0, w, 0), (0.7, w, 0), (1, w - 0.03, 0)],
          head: (0.1, 0.11),
        ),
        Seats.racing => _Shape(
          w: w,
          bolster: 0.07,
          bolsterW: 0.045,
          thick: 0.055,
          backH: 0.74,
          backT: 0.06,
          rings: [
            (0, w, 0.06),
            (0.45, w - 0.025, 0.05),
            (0.7, w + 0.005, 0.065),
            (0.79, w - 0.095, 0.03),
            (1, w - 0.11, 0),
          ],
        ),
        Seats.captain => _Shape(
          w: w,
          bolster: 0.018,
          bolsterW: 0.06,
          thick: 0.085,
          backH: 0.6,
          backT: 0.085,
          rings: [(0, w, 0.02), (0.65, w, 0.028), (1, w - 0.03, 0)],
          head: (0.13, 0.19),
        ),
      };
      final pivot = seat(
        id,
        shape,
        spot.hip.x,
        spot.hip.z,
        yc,
        st.recline,
        swing: st.maxRecline - st.recline,
        harness: harness,
        arm: st == Seats.captain ? (spot.hip.z >= mid ? -1 : 1) : 0,
        on: floorOf(spot),
      );
      seats.add(_spot(spot, 0, st, id, pivot));
    }
  }

  /// How much lower than the body's own seat [st] sits (a deep bucket),
  /// as far as the floor leaves room.
  double _sink(SeatSpot spot, Seats st) =>
      math.max(0, math.min(st.sink, spot.cushionY - floorOf(spot) - 0.03));

  CarSeat _spot(SeatSpot spot, int row, Seats st, String piece, Vector3 pivot) {
    final side = spot.hip.z >= mid ? 'right' : 'left';
    return CarSeat(
      id: front.length == 1 ? 'front' : 'front.$side',
      hip: Vector3(spot.hip.x, spot.hip.y - _sink(spot, st), spot.hip.z),
      cushionY: spot.cushionY - _sink(spot, st),
      driver: spot.driver,
      row: row,
      half: st == Seats.splitBench ? splitHalf(c) : st.half,
      recline: st.recline,
      maxRecline: st.maxRecline,
      maxDrop: math.min(st.maxDrop, math.max(0, _room[piece]!)),
      cushion: 'seat.$piece',
      back: 'seatback.$piece',
      pivot: pivot,
    );
  }

  // --- Behind the front seats -------------------------------------------------

  /// The rear seat's backrest: how far it leans, how tall it is.
  static const rearLean = 0.2, rearBackH = 0.46;

  void rearCabin() {
    if (rear.isEmpty) return;
    final hx = rear.first.hip.x, yc = rear.first.cushionY;
    final zc = (rear.first.hip.z + rear.last.hip.z) / 2;
    final w = rearBenchHalf(c);
    switch (s.rear) {
      case RearCabin.seat:
        seat(
          'rear',
          _Shape(
            w: w,
            backH: rearBackH,
            backT: 0.08,
            rings: [(0, w, 0), (0.7, w, 0), (1, w - 0.02, 0)],
            panels: math.max(1, rear.length),
          ),
          hx,
          zc,
          yc,
          rearLean,
          fixed: true,
          on: floorOf(rear.first),
        );
        for (final spot in rear) {
          seats.add(
            CarSeat(
              id: rear.length == 1
                  ? 'rear'
                  : 'rear.${spot.hip.z >= zc ? 'right' : 'left'}',
              hip: spot.hip,
              cushionY: spot.cushionY,
              driver: false,
              row: 1,
              half: rear.length == 1 ? w : w / rear.length,
              recline: rearLean,
              maxRecline: rearLean,
              maxDrop: 0,
            ),
          );
        }
      case RearCabin.foldFlat:
        // The cushion, and the backrest lying forward on it: its
        // carpeted back is the load floor.
        final g = f('seat.rear');
        Vector3 p(double fx, double y, double z) => Vector3(hx + fx, y, zc + z);
        g.box(
          p(-0.15, math.max(yc - 0.07, floor + 0.006), -w),
          p(seatAhead, yc, w),
          _seat,
          skip: {'-y', '+y'},
        );
        if (yc - 0.074 - floor > 0.02) {
          f('seatbase.rear').box(
            p(-0.11, floor, -w + 0.05),
            p(0.27, yc - 0.074, w - 0.05),
            _dark,
            skip: {'-y', '+y'},
          );
        }
        final y0 = yc + 0.004, y1 = yc + 0.084;
        final x0 = -0.15, x1 = math.min(seatAhead - 0.01, x0 + rearBackH);
        g.box(p(x0, y0, -w), p(x1, y1, w), _seat, skip: {'-y', '+y'});
        g.quad(
          p(x0, y1, -w),
          p(x0, y1, w),
          p(x1, y1, w),
          p(x1, y1, -w),
          _carpet,
          toward: _up,
          slab: 0.5,
        );
      case RearCabin.cargoFloor:
        // A raised load floor from behind the front seats to the back,
        // two runners along it.
        final g = f('cargo.floor');
        final x1 = c.driverSeat.hip.x - seatBehind - hoopRoom - 0.02;
        final x0 = c.rearX + 0.02;
        final hw = c.halfWidth - 0.07;
        final top = floor + 0.07;
        if (x1 - x0 < 0.1) return;
        g.box(
          Vector3(x0, floor, -hw),
          Vector3(x1, top, hw),
          _dark,
          skip: {'-y', '+y'},
        );
        g.quad(
          Vector3(x0, top, -hw),
          Vector3(x0, top, hw),
          Vector3(x1, top, hw),
          Vector3(x1, top, -hw),
          _board,
          toward: _up,
          slab: 0.5,
        );
        for (final k in [1.0, -1.0]) {
          f('cargo.runners').box(
            Vector3(x0 + 0.04, top + 0.004, k * hw * 0.55 - 0.02),
            Vector3(x1 - 0.04, top + 0.016, k * hw * 0.55 + 0.02),
            _runner,
            skip: {'-y'},
          );
        }
    }
  }

  // --- The steering wheel -----------------------------------------------------

  void steering() {
    final w = s.wheel;
    final st = f('steering');
    final hub = c.columnTo;
    final axis = (hub - c.columnFrom).normalized();
    final across = Vector3(0, 0, 1), upw = axis.cross(across).normalized();
    final centre = hub + axis * w.dish;
    final r = w.radius, rim = w.rim;
    final n = w == SteeringWheel.thinRetro ? 10 : 8;
    final t = rim * 0.4;
    // (A race wheel's bottom is cut flat.)
    final flatAt = w == SteeringWheel.smallRace ? -0.7 * r : -2 * r;
    Vector3 on(int i, double rad, double off) {
      final a = 2 * math.pi * (i + 0.5) / n;
      return centre +
          across * (rad * math.cos(a)) +
          upw * math.max(flatAt + (rad - r), rad * math.sin(a)) +
          axis * off;
    }

    for (var i = 0; i < n; i++) {
      final a = 2 * math.pi * (i + 1) / n;
      final radial = across * math.cos(a) + upw * math.sin(a);
      if (w == SteeringWheel.thinRetro) {
        // A thin rim: three faces round it.
        final mid = r - rim / 2;
        st.face(
          [
            on(i, r - rim, 0),
            on(i, mid, t),
            on(i + 1, mid, t),
            on(i + 1, r - rim, 0),
          ],
          _grip,
          toward: axis - radial,
        );
        st.face(
          [on(i, mid, t), on(i, r, 0), on(i + 1, r, 0), on(i + 1, mid, t)],
          _grip,
          toward: axis + radial,
        );
        st.face(
          [
            on(i, r - rim, 0),
            on(i, r, 0),
            on(i + 1, r, 0),
            on(i + 1, r - rim, 0),
          ],
          _grip,
          toward: -axis,
        );
        continue;
      }
      st.face(
        [
          on(i, r - rim, t),
          on(i, r, t),
          on(i + 1, r, t),
          on(i + 1, r - rim, t),
        ],
        _grip,
        toward: axis,
      );
      st.face(
        [
          on(i, r - rim, -t),
          on(i, r, -t),
          on(i + 1, r, -t),
          on(i + 1, r - rim, -t),
        ],
        _grip,
        toward: -axis,
      );
      st.face(
        [on(i, r, t), on(i + 1, r, t), on(i + 1, r, -t), on(i, r, -t)],
        _grip,
        toward: radial,
      );
      st.face(
        [
          on(i, r - rim, t),
          on(i + 1, r - rim, t),
          on(i + 1, r - rim, -t),
          on(i, r - rim, -t),
        ],
        _grip,
        toward: -radial,
      );
    }
    // The spokes: each a flat bar from the boss out to the rim (a dished
    // wheel's lean out to it), seen from both sides.
    Vector3 sp(double x, double y, double off) =>
        hub + across * x + upw * y + axis * off;
    final reach = (r - rim) * (w == SteeringWheel.thinRetro ? 0.97 : 0.92);
    void spoke(double angle, double width, double from) {
      final dir = across * math.cos(angle) + upw * math.sin(angle);
      final side = across * -math.sin(angle) + upw * math.cos(angle);
      // (Its outer end stays inside a flat-bottomed rim.)
      var far = reach;
      if (math.sin(angle) < -0.5) far = math.min(far, -flatAt - rim - 0.004);
      for (final off in [0.006, -0.006]) {
        final a = hub + dir * from + axis * (0.014 + off);
        final b = hub + dir * far + axis * (w.dish + off);
        st.face(
          [
            a + side * (width / 2),
            b + side * (width * 0.36),
            b - side * (width * 0.36),
            a - side * (width / 2),
          ],
          _spoke,
          toward: axis * off.sign,
        );
      }
    }

    void boss(double half, double tall, {int sides = 4}) {
      List<Vector3> ring(double h, double off) => [
        for (var i = 0; i < sides; i++)
          sp(
            h * math.cos(2 * math.pi * (i + 0.5) / sides),
            h * math.sin(2 * math.pi * (i + 0.5) / sides),
            off,
          ),
      ];
      st.loft(
        [ring(half, 0.022), ring(half * 0.8, 0.022 + tall)],
        _boss,
        open: 'first',
      );
    }

    switch (w) {
      case SteeringWheel.twoSpoke:
        // One bar right across, a wide pad over it.
        for (final off in [0.008, -0.008]) {
          st.face(
            [
              sp(-reach, 0.012, w.dish + off),
              sp(reach, 0.012, w.dish + off),
              sp(reach, -0.04, w.dish + off),
              sp(-reach, -0.04, w.dish + off),
            ],
            _spoke,
            toward: axis * off.sign,
          );
        }
        st.loft(
          [
            [
              sp(-0.06, 0.035, 0.024),
              sp(0.06, 0.035, 0.024),
              sp(0.06, -0.05, 0.024),
              sp(-0.06, -0.05, 0.024),
            ],
            [
              sp(-0.05, 0.028, 0.048),
              sp(0.05, 0.028, 0.048),
              sp(0.05, -0.042, 0.048),
              sp(-0.05, -0.042, 0.048),
            ],
          ],
          _boss,
          open: 'first',
        );
      case SteeringWheel.threeSpoke:
        spoke(-0.12, 0.04, 0.05);
        spoke(math.pi + 0.12, 0.04, 0.05);
        spoke(-math.pi / 2, 0.045, 0.05);
        boss(0.055, 0.03, sides: 6);
      case SteeringWheel.deepDish:
        spoke(0.0, 0.036, 0.035);
        spoke(math.pi, 0.036, 0.035);
        spoke(-math.pi / 2, 0.036, 0.035);
        boss(0.04, 0.02, sides: 6);
      case SteeringWheel.smallRace:
        spoke(0.0, 0.04, 0.04);
        spoke(math.pi, 0.04, 0.04);
        spoke(-math.pi / 2, 0.04, 0.04);
        boss(0.045, 0.022);
      case SteeringWheel.thinRetro:
        spoke(0.0, 0.022, 0.03);
        spoke(math.pi, 0.022, 0.03);
        spoke(-math.pi / 2, 0.022, 0.03);
        boss(0.034, 0.02, sides: 6);
    }
    // The column, from the dash to the wheel.
    final run = hub.x - c.columnFrom.x;
    final k = run.abs() < 1e-6
        ? 0.0
        : ((c.dashX - 0.014 - c.columnFrom.x) / run).clamp(0.0, 0.85);
    st.bar(
      c.columnFrom + (hub - c.columnFrom) * k,
      hub - axis * 0.003,
      0.045,
      _dark,
    );
  }

  // --- The gear lever -------------------------------------------------------

  void lever() {
    final g = f('lever');
    Vector3 top;
    List<Vector3> sq(Vector3 o, double h) => [
      o + Vector3(-h, 0, -h),
      o + Vector3(-h, 0, h),
      o + Vector3(h, 0, h),
      o + Vector3(h, 0, -h),
    ];
    final x0 = c.driverSeat.hip.x + seatAhead + 0.09;
    switch (s.shifter) {
      case Shifter.floor:
        // A gaiter, the stick leaning back to the hand.
        final base = Vector3(x0, floor, mid);
        final neck = Vector3(x0 - 0.008, c.floorY + 0.065, mid);
        top = Vector3(x0 - 0.035, c.floorY + 0.235, mid);
        g.loft([sq(base, 0.055), sq(neck, 0.014)], _dark, open: 'both');
        g.loft([sq(neck, 0.011), sq(top, 0.011)], _chrome, open: 'both');
      case Shifter.short:
        // A raised plinth, a short stick.
        final h = c.floorY + 0.11;
        g.box(
          Vector3(x0 - 0.07, floor, mid - 0.05),
          Vector3(x0 + 0.07, h, mid + 0.05),
          _dark,
          skip: {'-y'},
        );
        final foot = Vector3(x0, h + 0.004, mid);
        final neck = Vector3(x0 - 0.004, h + 0.03, mid);
        top = Vector3(x0 - 0.012, h + 0.085, mid);
        g.loft([sq(foot, 0.03), sq(neck, 0.012)], _knob, open: 'first');
        g.loft([sq(neck, 0.009), sq(top, 0.009)], _chrome, open: 'both');
      case Shifter.column:
        // A stalk on the column, out towards the middle of the car.
        final hub = c.columnTo;
        final axis = (hub - c.columnFrom).normalized();
        final from = hub - axis * 0.09 + Vector3(0, 0.01, -d * 0.027);
        top = from + Vector3(0, 0.05, -d * 0.15) + axis * 0.02;
        g.bar(from, top, 0.014, _chrome, open: 'both');
    }
    // The knob.
    switch (s.knob) {
      case ShiftKnob.ball:
        g.loft([
          sq(top + Vector3(0, 0.002, 0), 0.011),
          sq(top + Vector3(0, 0.022, 0), 0.024),
          sq(top + Vector3(0, 0.044, 0), 0.012),
        ], _knob);
      case ShiftKnob.tall:
        g.loft(
          [
            sq(top + Vector3(0, 0.002, 0), 0.015),
            sq(top + Vector3(0, 0.085, 0), 0.018),
            sq(top + Vector3(0, 0.1, 0), 0.01),
          ],
          _chrome,
          cap: _knob,
        );
      case ShiftKnob.clear:
        // A clear ball, a little gem inside it.
        final o = top + Vector3(0, 0.004, 0);
        f('knob.clear', clear: true).loft([
          sq(o, 0.014),
          sq(o + Vector3(0, 0.014, 0), 0.03),
          sq(o + Vector3(0, 0.042, 0), 0.03),
          sq(o + Vector3(0, 0.056, 0), 0.014),
        ], const Mapped(_origin2));
        const gem = Fitted(CabinAtlas.charm);
        final mid2 = o + Vector3(0, 0.028, 0);
        List<Vector3> dia(double h) => [
          mid2 + Vector3(-h, 0, 0),
          mid2 + Vector3(0, 0, h),
          mid2 + Vector3(h, 0, 0),
          mid2 + Vector3(0, 0, -h),
        ];
        final ring = dia(0.013);
        for (final tip in [0.016, -0.016]) {
          final apex = mid2 + Vector3(0, tip, 0);
          for (var i = 0; i < 4; i++) {
            final a = ring[i], b = ring[(i + 1) % 4];
            g.face(
              [a, b, apex],
              gem,
              toward: (a + b) / 2.0 + apex * 0.5 - mid2 * 1.5,
            );
          }
        }
    }
  }

  static (double, double) _origin2(Vector3 _) => (0.0, 0.0);

  // --- On the dash ------------------------------------------------------------

  void dash() {
    final y = c.dashTopY + 0.003;
    switch (s.dash) {
      case Dash.stock:
        return;
      case Dash.gaugePod:
        // Three dials in one housing on the dash's top, towards the
        // middle, turned to the driver.
        final g = f('dash.pod');
        const turn = 0.35;
        final zd = c.driverSeat.hip.z;
        // (Clear of the windscreen where the dash is shallow: its back
        // corner and its top's corner both.)
        const turnC = 0.939, turnS = 0.343;
        const half = 0.12, tall = 0.078, deep = 0.065, clear = 0.012;
        var ox = c.dashX + 0.105;
        if (c.glassX(tall * 0.55) case final low?) {
          final high = c.glassX(tall)!;
          ox = math.min(
            ox,
            math.min(
              low - clear - deep * turnC - half * turnS,
              high - clear - half * turnS,
            ),
          );
        }
        final o = Vector3(ox, y, zd - d * 0.3);
        final n = Vector3(-math.cos(turn), 0, d * math.sin(turn));
        final a = _up.cross(n);
        Vector3 v(double x, double h, double back) =>
            o + a * x + _up * h - n * back;
        for (var i = 0; i < 3; i++) {
          final a0 = -half + i * 0.08, a1 = a0 + 0.08;
          f('dash.pod.dials').face(
            [v(a0, tall, 0), v(a1, tall, 0), v(a1, 0, 0), v(a0, 0, 0)],
            const Whole(CabinAtlas.gauge),
            toward: n,
          );
        }
        // Its hood: the top, sloping down to the back; its sides and
        // back.
        g.face(
          [
            v(-half, tall, 0),
            v(half, tall, 0),
            v(half, tall * 0.55, deep),
            v(-half, tall * 0.55, deep),
          ],
          _dark,
          toward: _up,
        );
        for (final k in [half, -half]) {
          g.face(
            [v(k, tall, 0), v(k, tall * 0.55, deep), v(k, 0, deep), v(k, 0, 0)],
            _dark,
            toward: a * k,
          );
        }
        g.face(
          [
            v(-half, tall * 0.55, deep),
            v(half, tall * 0.55, deep),
            v(half, 0, deep),
            v(-half, 0, deep),
          ],
          _dark,
          toward: -n,
        );
      case Dash.screen:
        // A flat screen on a foot.
        final g = f('dash.screen');
        var x = c.dashX + 0.1;
        if (c.glassX(0.148) case final glass?) {
          x = math.min(x, glass - 0.012 - 0.018);
        }
        final lo = Vector3(x, y + 0.035, mid - 0.11);
        final hi = Vector3(x + 0.018, y + 0.145, mid + 0.11);
        g.box(lo, hi, _dark, skip: {'-x'});
        // Its face (as the box's): a lamp of its own.
        f('dash.screen.dials').face(
          [
            Vector3(lo.x, hi.y, lo.z),
            Vector3(lo.x, hi.y, hi.z),
            Vector3(lo.x, lo.y, hi.z),
            Vector3(lo.x, lo.y, lo.z),
          ],
          const Whole(CabinAtlas.screen),
          toward: Vector3(-1, 0, 0),
        );
        g.box(
          Vector3(x - 0.012, y, mid - 0.035),
          Vector3(x + 0.03, y + 0.031, mid + 0.035),
          _dark,
          skip: {'-y'},
        );
    }
  }

  // --- A dash ornament, curtains ----------------------------------------------

  void ornament() {
    if (s.ornament == DashOrnament.none) return;
    final g = f('dash.ornament');
    List<Vector3> sq(Vector3 o, double hx, double hz) => [
      o + Vector3(-hx, 0, -hz),
      o + Vector3(-hx, 0, hz),
      o + Vector3(hx, 0, hz),
      o + Vector3(hx, 0, -hz),
    ];
    // On the dash's top, on the passenger's side: its foot (the middle
    // of it) and how big it is made, so that it stands wholly on the
    // dash and clear of the glass (a shallow dash: a smaller one).
    // [back]: how far it reaches towards the cabin; [front]: how far
    // forward at each height.
    (Vector3, double) stand(double back, List<(double, double)> front) {
      var size = 1.0, lo = 0.0, hi = 0.0;
      for (; size > 0.45; size -= 0.05) {
        lo = c.dashX + 0.004 + back * size;
        hi = c.dashX + 0.1;
        for (final (h, reach) in front) {
          if (c.glassX(h * size) case final glass?) {
            hi = math.min(hi, glass - 0.012 - reach * size);
          }
        }
        if (hi >= lo) break;
      }
      return (
        Vector3(
          math.max(lo, hi),
          c.dashTopY + 0.003,
          -c.driverSeat.hip.z * 0.9,
        ),
        size,
      );
    }

    switch (s.ornament) {
      case DashOrnament.none:
        return;
      case DashOrnament.helmet:
        // A little helmet looking back into the cabin: its shell, a
        // visor across its face, a dark rim under it.
        const shell = Fitted(CabinAtlas.shell), visor = Whole(CabinAtlas.visor);
        final (o, k) = stand(0.0535, const [
          (0.035, 0.05),
          (0.075, 0.046),
          (0.098, 0.026),
        ]);
        Vector3 v(double x, double y, double z) => o + Vector3(x, y, z) * k;
        g.loft(
          [
            sq(v(0, 0, 0), 0.04 * k, 0.04 * k),
            sq(v(0, 0.035, 0), 0.05 * k, 0.048 * k),
            sq(v(0, 0.075, 0), 0.046 * k, 0.044 * k),
            sq(v(0, 0.098, 0), 0.026 * k, 0.026 * k),
          ],
          shell,
          cap: shell,
          open: 'first',
        );
        g.face(
          [
            v(-0.0515, 0.072, -0.036),
            v(-0.0515, 0.072, 0.036),
            v(-0.0535, 0.04, 0.038),
            v(-0.0535, 0.04, -0.038),
          ],
          visor,
          toward: Vector3(-1, 0, 0),
        );
        g.box(
          v(-0.042, 0, -0.042),
          v(0.042, 0.008, 0.042),
          _dark,
          skip: {'-y', '+y'},
        );
      case DashOrnament.figure:
        // A nodding dog: its body, its head (a part of its own, on its
        // neck: a game can nod it), two ears, a tail.
        const coat = Fitted(CabinAtlas.dogCoat);
        final (o, k) = stand(0.05, const [(0.05, 0.068), (0.1, 0.01)]);
        Vector3 v(double x, double y, double z) => o + Vector3(x, y, z) * k;
        g.box(v(-0.022, 0, -0.022), v(0.05, 0.042, 0.022), coat, skip: {'-y'});
        g.box(v(0.05, 0.03, -0.006), v(0.068, 0.05, 0.006), coat, skip: {'-x'});
        final neck = v(-0.012, 0.044, 0);
        final h = f('dash.ornament.head', origin: neck);
        h.box(
          Vector3(-0.036, 0.002, -0.027) * k,
          Vector3(0.016, 0.05, 0.027) * k,
          coat,
          covers: const {'-x': Whole(CabinAtlas.dogFace)},
        );
        for (final e in [-1.0, 1.0]) {
          h.box(
            Vector3(-0.012, 0.022, e * 0.027) * k,
            Vector3(0.008, 0.052, e * 0.036) * k,
            _dark,
            skip: {e > 0 ? '-z' : '+z'},
          );
        }
      case DashOrnament.airHorns:
        // (Photo 52.) Five chrome trumpets standing up in a row on a bar
        // on the dash, bells up, stepped short to tall (long cones, as
        // air horns are; each rises from the bar's top, so its foot is
        // the bar).
        const count = 5, pitch = 0.032, bell = 0.017, pipe = 0.006;
        final (o, k) = stand(0.016, const [(0.02, 0.016), (0.12, 0.018)]);
        final yb = o.y + 0.014 * k;
        g.box(
          Vector3(o.x - 0.014 * k, o.y, o.z - pitch * 2.6 * k),
          Vector3(o.x + 0.014 * k, yb, o.z + pitch * 2.6 * k),
          _chrome,
          skip: {'-y'},
        );
        List<Vector3> ring(double y, double z, double r) => [
          for (var i = 0; i < 5; i++)
            Vector3(
              o.x + r * math.cos(i * 2 * math.pi / 5),
              y,
              z + r * math.sin(i * 2 * math.pi / 5),
            ),
        ];
        for (var i = 0; i < count; i++) {
          final z = o.z + (i - (count - 1) / 2) * pitch * k;
          final top = yb + (0.055 + 0.011 * i) * k;
          g.loft(
            [ring(yb, z, pipe * k), ring(top, z, bell * k)],
            _chrome,
            cap: _dark,
            open: 'first',
          );
        }
      case DashOrnament.charm:
        // Hung under the mirror at the windscreen's top: a cord, a
        // little pouch, a tassel. A part of its own on its cord's top
        // (a game can swing it).
        final top = Vector3(c.headerX - 0.035, c.headroomY - 0.012, 0);
        final h = f('dash.ornament', origin: top);
        h.box(
          Vector3(-0.002, -0.08, -0.002),
          Vector3(0.002, 0, 0.002),
          _chrome,
          skip: {'-y', '+y'},
        );
        h.box(
          Vector3(-0.005, -0.135, -0.021),
          Vector3(0.005, -0.08, 0.021),
          const Fitted(CabinAtlas.charm),
        );
        h.loft([
          sq(Vector3(0, -0.137, 0), 0.004, 0.004),
          sq(Vector3(0, -0.15, 0), 0.009, 0.009),
          sq(Vector3(0, -0.19, 0), 0.011, 0.011),
        ], const Fitted(CabinAtlas.belt));
    }
  }

  void curtains() {
    if (s.curtains == Curtains.none) return;
    const cloth = Whole(CabinAtlas.curtain);
    // A hanging panel from [a] to [b] along its rail (both at the
    // rail), [top] to [foot] at each end; seen from both sides.
    void panel(
      Facets g,
      Vector3 a,
      Vector3 b,
      double footA,
      double footB,
      Vector3 inward,
    ) {
      final q = [a, b, Vector3(b.x, footB, b.z), Vector3(a.x, footA, a.z)];
      g.face(q, cloth, toward: inward);
      g.face(q, cloth, toward: -inward);
    }

    // A run of curtain along [along] from [p0] (at the rail; the roof's
    // underside there is [top]) for [len], down to [foot].
    void run(
      Facets g,
      Vector3 p0,
      Vector3 along,
      double len,
      double Function(Vector3) top,
      double foot,
      Vector3 inward,
    ) {
      Vector3 at(double t, [double out = 0]) {
        final p = p0 + along * t + inward * out;
        return Vector3(p.x, top(p), p.z);
      }

      // The rail.
      for (var i = 0; i < 2; i++) {
        final a = at(len * i / 2), b = at(len * (i + 1) / 2);
        final lo = Vector3(0, -0.012, 0), up = Vector3(0, 0.004, 0);
        g.face([a + up, b + up, b + lo, a + lo], _chrome, toward: inward);
      }
      const pleat = 0.075, wave = 0.012;
      switch (s.curtains) {
        case Curtains.none:
          return;
        case Curtains.drawn:
          // Shut: pleats right along, in and out.
          final n = math.max(2, (len / pleat).round());
          for (var i = 0; i < n; i++) {
            final a = at(len * i / n, i.isEven ? 0.004 : wave + 0.004);
            final b = at(len * (i + 1) / n, i.isEven ? wave + 0.004 : 0.004);
            panel(g, a, b, foot, foot, inward);
          }
        case Curtains.tied:
          // A frilled pelmet right along; a bundle at each end, pinched
          // by its tie, flaring again under it.
          // (Wide, soft scallops: half the drawn cloth's pleats.)
          final n = math.max(2, (len / (pleat * 2)).round());
          for (var i = 0; i < n; i++) {
            final a = at(len * i / n, i.isEven ? 0.014 : wave + 0.014);
            final b = at(len * (i + 1) / n, i.isEven ? wave + 0.014 : 0.014);
            panel(g, a, b, a.y - 0.075, b.y - 0.075, inward);
          }
          final w = math.min(0.17, len * 0.3);
          for (final end in [0.0, 1.0]) {
            // (From the end inwards.)
            double t(double d) => end == 0 ? d : len - d;
            final a = at(t(0), 0.006), b = at(t(w), 0.006);
            final m = at(t(w * 0.5), 0.01);
            final tieY = foot + (a.y - foot) * 0.42;
            final pa = Vector3(a.x, tieY, a.z) + (b - a) * 0.12;
            final pb = Vector3(a.x, tieY, a.z) + (b - a) * 0.42;
            final pm = Vector3(a.x, tieY, a.z) + (b - a) * 0.27 + inward * 0.01;
            // Over the tie: two leaves gathering in.
            for (final (u0, u1, v0, v1) in [(a, m, pa, pm), (m, b, pm, pb)]) {
              final q = [u0, u1, v1, v0];
              g.face(q, cloth, toward: inward);
              g.face(q, cloth, toward: -inward);
            }
            // Under it: flaring out to the foot.
            final fa = Vector3(a.x, foot, a.z) + (b - a) * 0.02;
            final fb = Vector3(a.x, foot, a.z) + (b - a) * 0.62;
            final fm = (fa + fb) / 2.0 + inward * 0.014;
            for (final (u0, u1, v0, v1) in [
              (pa, pm, fa, fm),
              (pm, pb, fm, fb),
            ]) {
              final q = [u0, u1, v1, v0];
              g.face(q, cloth, toward: inward);
              g.face(q, cloth, toward: -inward);
            }
            // The tie.
            g.face(
              [
                pa + Vector3(0, 0.012, 0) + inward * 0.004,
                pb + Vector3(0, 0.012, 0) + inward * 0.004,
                pb + Vector3(0, -0.012, 0) + inward * 0.004,
                pa + Vector3(0, -0.012, 0) + inward * 0.004,
              ],
              const Fitted(CabinAtlas.charm),
              toward: inward,
            );
          }
      }
    }

    if (curtainRun(c, sideGlass: sideGlass) case (final rear, final front)) {
      // Down each side behind the front seats, hung straight from the
      // roof's edge, inside the glass.
      for (final k in [-1.0, 1.0]) {
        run(
          f(k > 0 ? 'curtain.right' : 'curtain.left'),
          Vector3(rear, 0, k * (c.roofHalfWidth - 0.022)),
          Vector3(1, 0, 0),
          front - rear,
          (p) => c.headroomAt(p.x) - 0.016,
          c.sideY + 0.015,
          Vector3(0, 0, -k),
        );
      }
    } else {
      // No cabin behind the seats: across the back glass.
      // (Under a sloping back: forward to where it has a hand's drop.)
      final foot = math.max(c.sideY, c.backFoot?.$2 ?? c.sideY) + 0.015;
      var x = c.rearX + 0.028;
      // (Never into the seats' backs.)
      final limit = math.min(
        c.roofRearX,
        c.driverSeat.hip.x - seatBehind - 0.05,
      );
      while (x < limit && c.headroomAt(x) - foot < 0.3) {
        x += 0.01;
      }
      final w = math.min(c.roofHalfWidth, c.halfWidth) - 0.03;
      run(
        f('curtain.back'),
        Vector3(x, 0, -w),
        Vector3(0, 0, 1),
        w * 2,
        (p) => c.headroomAt(x) - 0.016,
        foot,
        Vector3(1, 0, 0),
      );
    }
  }

  // --- Mats -------------------------------------------------------------------

  void mats() {
    final g = f('mats');
    final y = c.floorY + 0.005;
    const mat = Whole(CabinAtlas.mat);
    void lay(double x0, double x1, double z0, double z1) {
      if (x1 - x0 < 0.08 || z1 - z0 < 0.08) return;
      g.face(
        [
          Vector3(x1, y, z0),
          Vector3(x1, y, z1),
          Vector3(x0, y, z1),
          Vector3(x0, y, z0),
        ],
        mat,
        toward: _up,
      );
    }

    // A front mat in each footwell, clear of the lever.
    final behind = c.driverSeat.hip.x + seatAhead + 0.03;
    final ahead = math.min(c.pedalMax.x - 0.05, c.dashX + 0.27);
    for (final spot in front) {
      final z = spot.hip.z, side = z >= mid ? 1.0 : -1.0;
      final inner = math.max((z - mid).abs() - 0.19, 0.085);
      final outer = math.min((z - mid).abs() + 0.19, c.halfWidth - mid.abs());
      final lo = mid + side * inner, hi = mid + side * outer;
      lay(behind, ahead, math.min(lo, hi), math.max(lo, hi));
    }
    // Rear mats, where there is a seat to sit on.
    if (rear.isNotEmpty && s.rear == RearCabin.seat) {
      final x1 = c.driverSeat.hip.x - 0.11 - 0.04;
      final x0 = rear.first.hip.x + seatAhead + 0.03;
      final out = c.halfWidth - 0.09;
      for (final side in [1.0, -1.0]) {
        final lo = side * 0.1, hi = side * out;
        lay(x0, x1, math.min(lo, hi), math.max(lo, hi));
      }
    }
  }

  // --- A roll cage ------------------------------------------------------------

  /// The highest a hoop at [hx] (its tube [tube] square) can stand: clear
  /// under a back that comes down behind the roof, and over no front
  /// seat's back (a low seat leans its back far behind its hips).
  double _hoopTop(double hx, double tube) {
    final x0 = hx - tube / 2 - 0.01, x1 = hx + tube / 2 + 0.01;
    // (The back's glass or top stands in from its outside.)
    var top = c.headroomAt(x0) - 0.1;
    for (final e in _facets.entries) {
      if (!e.key.startsWith('seatback.front')) continue;
      final o = _origin[e.key] ?? Vector3.zero();
      for (final t in e.value.triangles) {
        for (var i = 0; i < 3; i++) {
          final a = t[i] + o, b = t[(i + 1) % 3] + o;
          // (Where its edges are over the hoop's span.)
          if (a.x <= x1 && a.x >= x0) top = math.min(top, a.y);
          for (final x in [x0, x1]) {
            if ((a.x - x) * (b.x - x) < 0) {
              top = math.min(top, a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x));
            }
          }
        }
      }
    }
    return top - tube / 2 - 0.012;
  }

  void cage() {
    if (s.cage == RollCage.none) return;
    const tube = 0.04;
    final g = f('cage');
    final hx = hoopX(c);
    final zh = c.halfWidth - 0.035;
    final zt = math.min(zh, c.roofHalfWidth - 0.07);
    final top = math.min(c.headroomY - 0.045, _hoopTop(hx, tube));
    // Where a tube's leg from [up] ends at [x], [z]: its slanted end
    // stands on the floor, not in it.
    Vector3 foot(Vector3 up, double x, double z) {
      final run = math.sqrt((up.x - x) * (up.x - x) + (up.z - z) * (up.z - z));
      final len = math.sqrt(run * run + (up.y - floor) * (up.y - floor));
      return Vector3(x, floor + 0.002 + tube * 0.75 * run / len, z);
    }

    // The main hoop.
    g.loft(
      _sweep(
        [
          foot(Vector3(hx, top, -zt), hx, -zh),
          Vector3(hx, top, -zt),
          Vector3(hx, top, zt),
          foot(Vector3(hx, top, zt), hx, zh),
        ],
        Vector3(1, 0, 0),
        _square(tube),
      ),
      _cage,
      open: 'both',
    );
    // A diagonal across it.
    g.bar(
      Vector3(hx, c.floorY + 0.12, -zh + 0.045),
      Vector3(hx, top - 0.06, zt - 0.045),
      0.03,
      _cage,
    );
    // Stays back to feet on the side walls.
    final sx = math.max(c.rearX + 0.12, hx - 1.05);
    final sy = math.min(c.sideY + 0.02, top - 0.2);
    for (final k in [1.0, -1.0]) {
      final zs = k * (c.halfWidth - 0.035);
      g.bar(
        Vector3(hx - tube / 2 - 0.014, top - 0.02, k * zt),
        Vector3(sx, sy, zs),
        0.03,
        _cage,
      );
      f('cage.feet').box(
        Vector3(sx - 0.03, sy - 0.05, k * (c.halfWidth - 0.014)),
        Vector3(sx + 0.03, sy + 0.03, k * (c.halfWidth - 0.004)),
        _cage,
      );
    }
    if (s.cage != RollCage.full) return;
    // The full cage: a bar each side along the roof and down the
    // windscreen pillar to the floor beside the dash, one across over
    // the windscreen.
    final zf = math.min(c.doorHalfWidth - 0.07, c.halfWidth + 0.045);
    final zk = math.min(zf, c.roofHalfWidth - 0.07);
    final kx = c.headerX - 0.07, ky = c.headroomY - 0.05;
    for (final k in [1.0, -1.0]) {
      g.loft(
        _sweep(
          [
            Vector3(hx + tube / 2 + 0.004, top, k * zt),
            Vector3(kx, ky, k * zk),
            foot(Vector3(kx, ky, k * zk), c.dashX - 0.035, k * zf),
          ],
          Vector3(0, 0, 1),
          _square(tube),
        ),
        _cage,
        open: 'both',
      );
    }
    g.bar(
      Vector3(kx, ky, -zk + tube / 2 + 0.004),
      Vector3(kx, ky, zk - tube / 2 - 0.004),
      0.03,
      _cage,
      open: 'both',
    );
  }
}
