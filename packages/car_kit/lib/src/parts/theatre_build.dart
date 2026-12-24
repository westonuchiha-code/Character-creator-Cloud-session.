/// The show truck's add-ons, built (parts/theatre.dart): from the
/// body's mounts and its panels as built, so each goes on every body.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart' show roomTextures;

import '../geometry.dart';
import '../model.dart';
import '../mounts.dart';
import '../paint/cabin_page.dart' show cabinTexels;
import 'back_fit.dart';
import 'shop_box.dart';
import 'side_probe.dart';
import 'theatre.dart';
import 'theatre_paint.dart';

/// The photo tiles the add-ons are made of (the owner's photos' grain,
/// tinted by the pieces' own colours).
const _brassTex = 'ph_brass', _ironTex = 'ph_gunmetal';

/// Gilt, old brass, verdigris, dark iron; two ivy greens.
const _gilt = 0xFFE8C36A, _brass = 0xFFC9963F, _verdigris = 0xFF5FA08C;
const _darkIron = 0xFF3A3A40;
const _ivy = [0xFF3E7F4A, 0xFF2F6B3D, 0xFF58994F, 0xFF4A8C58];

/// [mesh] with its baked light tinted [argb].
Mesh _tint(Mesh mesh, int argb) {
  final c = mesh.colors;
  if (c == null) return mesh;
  final r = argb >> 16 & 255, g = argb >> 8 & 255, b = argb & 255;
  for (var i = 0; i < c.length; i++) {
    final s = c[i] & 255;
    c[i] =
        0xFF000000 | (r * s ~/ 255) << 16 | (g * s ~/ 255) << 8 | b * s ~/ 255;
  }
  return mesh;
}

/// A photo tile's cover and its page (texels).
(Cover, double) _photo(String id) {
  final size = (roomTextures[id]?.w ?? 32).toDouble();
  return (Fitted(Tex(0, 0, size, size), density: 40), size);
}

/// One board of an art panel: from [x0] to [x1], up to [y1], its foot
/// at [foot] (cut round an arch), leaning with the side (z = [z0] at
/// [y0], [lean] a metre up); with [mover]: on what moves.
class _Board {
  _Board(this.x0, this.x1, this.y0, this.y1, this.z0, this.lean, {this.mover});
  final double x0, x1, y0, y1, z0, lean;
  final String? mover;
  double z(double y) => z0 + lean * (y - y0);
}

class _Theatre {
  _Theatre(this.s, this.m, this.body, this.box);
  final TheatreSpec s;
  final CarMounts m;
  final List<CarPiece> body;
  final ShopBoxPlan? box;
  final out = <CarPiece>[];

  PanelMount? get roof {
    final r = m.find(MountKind.roof);
    return r is PanelMount ? r : null;
  }

  // --- Art panels -----------------------------------------------------------

  void art() {
    for (final k in [1.0, -1.0]) {
      final boards = _boards(k);
      if (boards.isEmpty) continue;
      // (One picture over all of a side's boards.)
      final xa = boards.map((b) => b.x0).reduce(math.min);
      final xb = boards.map((b) => b.x1).reduce(math.max);
      final ya = boards.map((b) => b.y0).reduce(math.min);
      final yb = boards.map((b) => b.y1).reduce(math.max);
      final aspect = (xb - xa) / math.max(0.05, yb - ya);
      // The picture's window: all of it across and a band of its
      // height, or all of its height and a part across.
      final uw = math.min(1.0, aspect / 2), vh = math.min(1.0, 2 / aspect);
      (double, double) uv(Vector3 p) {
        // (Read from outside: the nose to the right on the right side.)
        var u = (p.x - xa) / (xb - xa);
        if (k < 0) u = 1 - u;
        final v = (yb - p.y) / (yb - ya);
        return (
          (0.5 + (u - 0.5) * uw) * muralW,
          (0.5 + (v - 0.5) * vh) * muralH,
        );
      }

      final side = k > 0 ? 'right' : 'left';
      for (final (i, b) in boards.indexed) {
        final tag = boards.length == 1 ? '' : '.$i';
        final arch = _archOver(b, k);
        final f = Facets(page: muralW.toDouble())
          ..sortBy = Vector3(0, 0, k * 0.03);
        const cols = 12;
        double foot(double x) => math.max(b.y0, arch(x));
        Vector3 p(double x, double y, [double outBy = 0]) =>
            Vector3(x, y, k * (b.z(y) + outBy));
        for (var c = 0; c < cols; c++) {
          final xl = b.x0 + (b.x1 - b.x0) * c / cols;
          final xr = b.x0 + (b.x1 - b.x0) * (c + 1) / cols;
          f.face(
            [p(xl, foot(xl)), p(xr, foot(xr)), p(xr, b.y1), p(xl, b.y1)],
            Mapped(uv),
            toward: Vector3(0, 0, k),
          );
        }
        out.add(
          CarPiece(
            'art.$side$tag',
            f.build(),
            room: 'tex:${s.art.texture}',
            mover: b.mover,
            extra: true,
          ),
        );
        // Its frame: gilt battens round it, standing a little proud.
        final (brass, page) = _photo(_brassTex);
        final fr = Facets(page: page)..sortBy = Vector3(0, 0, k * 0.04);
        const wd = 0.022, proud = 0.007, back = -0.014;
        void batten(Vector3 a, Vector3 bb, Vector3 a2, Vector3 b2) {
          // (Its face, and its outer edge back to the body.)
          fr.face([a, bb, b2, a2], brass, toward: Vector3(0, 0, k));
        }

        Vector3 q(double x, double y) => p(x, y, proud);
        batten(
          q(b.x0 - wd, b.y1 + wd),
          q(b.x1 + wd, b.y1 + wd),
          q(b.x0 - wd, b.y1),
          q(b.x1 + wd, b.y1),
        );
        batten(
          q(b.x0 - wd, foot(b.x0)),
          q(b.x0, foot(b.x0)),
          q(b.x0 - wd, b.y1),
          q(b.x0, b.y1),
        );
        batten(
          q(b.x1, foot(b.x1)),
          q(b.x1 + wd, foot(b.x1)),
          q(b.x1, b.y1),
          q(b.x1 + wd, b.y1),
        );
        for (var c = 0; c < cols; c++) {
          final xl = b.x0 + (b.x1 - b.x0) * c / cols;
          final xr = b.x0 + (b.x1 - b.x0) * (c + 1) / cols;
          batten(
            q(xl, foot(xl) - wd),
            q(xr, foot(xr) - wd),
            q(xl, foot(xl)),
            q(xr, foot(xr)),
          );
        }
        // The board's top and ends, back to the body.
        fr.face(
          [
            p(b.x0 - wd, b.y1 + wd, proud),
            p(b.x1 + wd, b.y1 + wd, proud),
            p(b.x1 + wd, b.y1 + wd, back),
            p(b.x0 - wd, b.y1 + wd, back),
          ],
          brass,
          toward: Vector3(0, 1, 0),
        );
        for (final (x, way) in [(b.x0 - wd, -1.0), (b.x1 + wd, 1.0)]) {
          fr.face(
            [
              p(x, foot(x.clamp(b.x0, b.x1)) - wd, proud),
              p(x, b.y1 + wd, proud),
              p(x, b.y1 + wd, back),
              p(x, foot(x.clamp(b.x0, b.x1)) - wd, back),
            ],
            brass,
            toward: Vector3(way, 0, 0),
          );
        }
        out.add(
          CarPiece(
            'art.$side$tag.frame',
            _tint(fr.build(), _gilt),
            room: 'tex:$_brassTex',
            mover: b.mover,
            extra: true,
          ),
        );
      }
    }
  }

  /// The top of a rear arch's cut over a board, along the car (below
  /// the board's foot where there is none).
  double Function(double x) _archOver(_Board b, double k) {
    if (b.mover == shopHatchId || box != null) return (_) => -1;
    final arches = [
      for (final a in m.arches)
        if (a.side.sign == k && a.hub.x - a.archRadius < b.x1) a,
    ];
    if (bedBack(m) != null) return (_) => -1;
    return (x) {
      var y = -1.0;
      for (final a in arches) {
        final r = a.archRadius + 0.07, dx = x - a.hub.x;
        if (dx.abs() < r) {
          y = math.max(y, a.hub.y + math.sqrt(r * r - dx * dx));
        }
      }
      return y;
    };
  }

  List<_Board> _boards(double k) {
    // On a shop box: its plain wall; on the hatch's side, the hatch.
    if (box case final p?) {
      final z = p.half + 0.006;
      if (p.side == k) {
        final (x0, x1, y0, y1) = p.hatch;
        return [
          _Board(
            x0 + 0.06,
            x1 - 0.06,
            y0 + 0.06,
            y1 - 0.06,
            z,
            0,
            mover: shopHatchId,
          ),
        ];
      }
      return [
        _Board(p.rear + 0.1, p.front - 0.1, p.foot + 0.1, p.top - 0.1, z, 0),
      ];
    }
    // Over an open bed's side: a hoarding standing on it, up to the
    // guard behind the cab.
    final bed = bedBack(m);
    if (bed != null) {
      final cargo = m.find(MountKind.cargo) as BoxMount;
      final top = (bed.guard?.$2 ?? bed.wall + 0.7) - 0.05;
      return [
        _Board(
          bed.rear + 0.05,
          bed.front - 0.05,
          bed.wall - 0.2,
          top,
          cargo.max.z + 0.012,
          0,
        ),
      ];
    }
    // A closed body: its side behind the front door.
    final doors = [
      for (final d in m.of(MountKind.door).whereType<DoorMount>())
        if (d.side.sign == k) d,
    ]..sort((a, b) => _maxX(b.cut).compareTo(_maxX(a.cut)));
    if (doors.isEmpty) return const [];
    final probe = SideProbe(body, k);
    final front = doors.first;
    final x1 = _minX(front.cut) - 0.04;
    final y0 = front.cut.map((p) => p.y).reduce(math.min) + 0.035;
    // How far back the side goes at the foot of the doors' glass.
    final belt = front.glass.isEmpty
        ? y0 + 0.3
        : front.glass.map((p) => p.y).reduce(math.min);
    var x0 = x1;
    // (A door's cut line is a gap: only a run of misses is the end.)
    var misses = 0;
    for (var x = x1; x > x1 - 2.6 && misses < 4; x -= 0.03) {
      if (probe.at(x, belt - 0.08) == null) {
        misses++;
      } else {
        misses = 0;
        x0 = x;
      }
    }
    x0 += 0.07;
    if (x1 - x0 < 0.25) return const [];
    // How high: as far up as most of the side still stands.
    const cols = 9;
    var y1 = belt - 0.03;
    for (var y = belt; y < 2.2; y += 0.03) {
      var hits = 0;
      for (var c = 0; c <= cols; c++) {
        if (probe.at(x0 + (x1 - x0) * c / cols, y) != null) hits++;
      }
      if (hits < 0.75 * (cols + 1)) break;
      y1 = y - 0.05;
    }
    if (y1 - y0 < 0.2) return const [];
    // The board's plane: leaning as the side does, clear of all of it.
    double far(double y) {
      var z = 0.0;
      for (var c = 0; c <= cols; c++) {
        z = math.max(z, probe.at(x0 + (x1 - x0) * c / cols, y) ?? 0);
      }
      return z;
    }

    final ya = y0 + 0.04, yb = y1 - 0.04;
    final lean = (far(yb) - far(ya)) / (yb - ya);
    var z0 = far(ya) - lean * (ya - y0);
    for (var r = 0; r <= 8; r++) {
      final y = y0 + (y1 - y0) * r / 8;
      z0 = math.max(z0, far(y) - lean * (y - y0));
    }
    z0 += 0.012;
    // Cut where a rear door is: its part of the board opens with it.
    final cuts = <(double, double, String?)>[];
    var at = x1;
    for (final d in doors.skip(1)) {
      final da = _minX(d.cut) + 0.03, db = _maxX(d.cut) - 0.03;
      if (db < x0 + 0.1 || da > at) continue;
      if (at - (db + 0.06) > 0.12) cuts.add((db + 0.06, at, null));
      cuts.add((math.max(da, x0), math.min(db, at), d.id));
      at = da - 0.06;
    }
    if (at - x0 > 0.12) cuts.add((x0, at, null));
    return [
      for (final (a, b, id) in cuts) _Board(a, b, y0, y1, z0, lean, mover: id),
    ];
  }

  // --- Where things stand on top --------------------------------------------

  /// The top's front edge (x), its height there, its half width, and
  /// how far back it runs: the box's, or the roof's.
  ({
    double front,
    double rear,
    double half,
    double crown,
    double Function(double x) y,
  })?
  get top {
    if (box case final p?) {
      return (
        front: p.nose,
        rear: p.rear,
        half: p.half,
        crown: 0,
        y: (_) => p.top,
      );
    }
    final r = roof;
    if (r == null) return null;
    final pts = [...r.outline]..sort((a, b) => a.x.compareTo(b.x));
    final half = r.outline.map((p) => p.z.abs()).reduce(math.max);
    double y(double x) {
      if (x <= pts.first.x) return pts.first.y;
      for (var i = 0; i + 1 < pts.length; i++) {
        final a = pts[i], b = pts[i + 1];
        if (x <= b.x && b.x - a.x > 1e-6) {
          return a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x);
        }
      }
      return pts.last.y;
    }

    return (
      front: pts.last.x,
      rear: pts.first.x,
      half: half,
      crown: r.crownAt(0),
      y: y,
    );
  }

  // --- The sign board ---------------------------------------------------------

  void topper() {
    final t = top;
    if (t == null) return;
    final w = (2 * t.half * 0.92).clamp(0.4, 1.0);
    final h = w * 0.2;
    final x = t.front - 0.06, y0 = t.y(x) + t.crown + 0.04;
    const thick = 0.024, tilt = 0.14;
    // (Leaning back a little: x at a height over its foot.)
    Vector3 at(double z, double up, [double dx = 0]) =>
        Vector3(x - up * tilt + dx, y0 + up, z);
    final board = Facets(page: cabinTexels.toDouble());
    // The lettered face: its tile whole, read from the front.
    board.face(
      [at(w / 2, h), at(-w / 2, h), at(-w / 2, 0), at(w / 2, 0)],
      const Whole(signTile),
      toward: Vector3(1, 0, 0),
    );
    out.add(CarPiece('sign.board', board.build(), engine: true, extra: true));
    // Its back and edges, its feet, the scrolled top.
    final (brass, page) = _photo(_brassTex);
    final g = Facets(page: page);
    g.face(
      [
        at(w / 2, h, -thick),
        at(-w / 2, h, -thick),
        at(-w / 2, 0, -thick),
        at(w / 2, 0, -thick),
      ],
      brass,
      toward: Vector3(-1, 0, 0),
    );
    for (final k in [1.0, -1.0]) {
      g.face(
        [
          at(k * w / 2, 0),
          at(k * w / 2, h),
          at(k * w / 2, h, -thick),
          at(k * w / 2, 0, -thick),
        ],
        brass,
        toward: Vector3(0, 0, k),
      );
      // A foot each side, down to the roof.
      g.box(
        Vector3(x - thick - 0.012, y0 - 0.034, k * w * 0.36 - 0.02),
        Vector3(x + 0.012, y0 - 0.002, k * w * 0.36 + 0.02),
        brass,
      );
    }
    g.face(
      [
        at(w / 2, 0),
        at(-w / 2, 0),
        at(-w / 2, 0, -thick),
        at(w / 2, 0, -thick),
      ],
      brass,
      toward: Vector3(0, -1, 0),
    );
    // The top: a low arch between two scrolls' curls.
    const n = 12;
    List<Vector3> line(double dx) => [
      for (var i = 0; i <= n; i++)
        () {
          final u = i / n * 2 - 1;
          final rise =
              h *
              (0.34 * math.cos(u * math.pi / 2) +
                  0.2 * math.pow(u.abs(), 6) +
                  0.06);
          return at(-u * w / 2 * 1.04, h + rise, dx);
        }(),
    ];
    final crestF = line(0.004), crestB = line(-thick - 0.004);
    for (var i = 0; i < n; i++) {
      final lo0 = at(crestF[i].z, h - 0.004, 0.004);
      final lo1 = at(crestF[i + 1].z, h - 0.004, 0.004);
      g.face(
        [crestF[i], crestF[i + 1], lo1, lo0],
        brass,
        toward: Vector3(1, 0, 0),
      );
      final b0 = at(crestB[i].z, h - 0.004, -thick - 0.004);
      final b1 = at(crestB[i + 1].z, h - 0.004, -thick - 0.004);
      g.face(
        [crestB[i], crestB[i + 1], b1, b0],
        brass,
        toward: Vector3(-1, 0, 0),
      );
      g.face(
        [crestF[i], crestF[i + 1], crestB[i + 1], crestB[i]],
        brass,
        toward: Vector3(0, 1, 0),
      );
    }
    out.add(
      CarPiece(
        'sign.scroll',
        _tint(g.build(), _gilt),
        room: 'tex:$_brassTex',
        extra: true,
      ),
    );
    if (s.topper == SignTopper.crest) {
      final c = at(0, h * 1.34 + w * 0.085, -thick / 2);
      out.add(
        CarPiece(
          'sign.crest',
          _tint(
            _gear(c, w * 0.11, 10, thick + 0.012, page, brass, along: true),
            _brass,
          ),
          room: 'tex:$_brassTex',
          extra: true,
        ),
      );
    }
  }

  /// A gear standing at [c]: radius [r] to its teeth's roots, [teeth]
  /// teeth, [thick] through. [along]: its face to the front (else to
  /// the sides).
  Mesh _gear(
    Vector3 c,
    double r,
    int teeth,
    double thick,
    double page,
    Cover cover, {
    bool along = false,
  }) {
    final f = Facets(page: page);
    Vector3 p(double a, double rad, double t) {
      final u = rad * math.cos(a), v = rad * math.sin(a);
      return along
          ? Vector3(c.x + t, c.y + v, c.z + u)
          : Vector3(c.x + u, c.y + v, c.z + t);
    }

    final axis = along ? Vector3(1, 0, 0) : Vector3(0, 0, 1);
    // (A tooth's tip and the root after it: one face each; a tooth's
    // flank is the step between them.)
    final n = teeth * 2;
    double rad(int i) => i.isEven ? r * 1.2 : r;
    final hub = r * 0.3;
    for (var i = 0; i < n; i++) {
      final a0 = 2 * math.pi * i / n, a1 = 2 * math.pi * (i + 1) / n;
      final r0 = rad(i), r1 = r0;
      for (final t in [thick / 2, -thick / 2]) {
        f.face(
          [p(a0, hub, t), p(a0, r0, t), p(a1, r1, t), p(a1, hub, t)],
          cover,
          toward: axis * t.sign,
        );
      }
      final mid = (a0 + a1) / 2;
      final outward = p(mid, 1, 0) - c;
      f.face(
        [
          p(a0, r0, thick / 2),
          p(a1, r1, thick / 2),
          p(a1, r1, -thick / 2),
          p(a0, r0, -thick / 2),
        ],
        cover,
        toward: outward,
      );
      final ra = rad(i), rb = rad(i + 1);
      f.face(
        [
          p(a1, ra, thick / 2),
          p(a1, rb, thick / 2),
          p(a1, rb, -thick / 2),
          p(a1, ra, -thick / 2),
        ],
        cover,
        toward: p(a1 + (ra > rb ? 0.5 : -0.5), 1, 0) - c,
      );
      // (The hub's hole: its wall.)
      f.face(
        [
          p(a0, hub, thick / 2),
          p(a1, hub, thick / 2),
          p(a1, hub, -thick / 2),
          p(a0, hub, -thick / 2),
        ],
        cover,
        toward: -outward,
      );
    }
    return f.build();
  }

  // --- Decorations --------------------------------------------------------------

  void gears() {
    final t = top;
    if (t == null) return;
    final (brass, page) = _photo(_brassTex);
    final (iron, ironPage) = _photo(_ironTex);
    final len = t.front - t.rear;
    // Along the middle of the top, the three of them whole between its
    // rear edge and its front (or the back of a sign standing there):
    // smaller on a short top, never into the sign.
    final lo = t.rear + 0.03;
    final hi = t.front - (s.topper == SignTopper.none ? 0.03 : 0.2);
    final unit = math.min(
      0.17,
      math.min((hi - lo) / 4.7, math.min(len * 0.22, t.half * 0.5)),
    );
    final cx = (lo + hi) / 2 - 0.2 * unit;
    final y = t.y(cx) + t.crown;
    final set = [
      (0.0, 1.0, 12, _brass),
      (1.72, 0.66, 8, _verdigris),
      (-1.5, 0.5, 7, _gilt),
    ];
    for (final (i, (dx, size, teeth, color)) in set.indexed) {
      final r = unit * size;
      // (Each in a plane of its own: they overlap, never touch.)
      final c = Vector3(
        cx + dx * unit,
        y + 0.04 + r * 1.2,
        const [0.0, 0.045, -0.045][i],
      );
      out.add(
        CarPiece(
          'decor.gear.$i',
          _tint(_gear(c, r, teeth, 0.03, page, brass), color),
          room: 'tex:$_brassTex',
          extra: true,
        ),
      );
    }
    // Their stand: a rail along the roof, a post under each.
    final st = Facets(page: ironPage);
    st.box(
      Vector3(cx - 1.9 * unit, y + 0.004, -0.07),
      Vector3(cx + 2.1 * unit, y + 0.034, 0.07),
      iron,
    );
    out.add(
      CarPiece(
        'decor.gear.stand',
        _tint(st.build(), _darkIron),
        room: 'tex:$_ironTex',
        extra: true,
      ),
    );
  }

  void ivy() {
    final t = top;
    if (t == null) return;
    // (Lying on the top: sorted before it.)
    final f = Facets(page: 16)..sortBy = Vector3(0, 0.04, 0);
    // A garland lying on the top, just inside its edge: along the
    // front, down both sides; leaves in pairs off a wandering stem.
    const inset = 0.035;
    final half = t.half - inset;
    final xf = t.front - inset - (s.topper == SignTopper.none ? 0 : 0.15);
    final xr = t.rear + inset;
    final path = <Vector3>[
      for (var x = xr; x < xf; x += 0.045) Vector3(x, 0, -half),
      for (var z = -half; z < half; z += 0.045) Vector3(xf, 0, z),
      for (var x = xf; x > xr; x -= 0.045) Vector3(x, 0, half),
    ];
    var seed = 12345;
    double rnd() {
      seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF;
      return seed / 0x7FFFFFFF;
    }

    final shades = <int>[];
    for (final (i, at) in path.indexed) {
      final turn = rnd() * math.pi * 2;
      final size = 0.032 + rnd() * 0.022;
      final c = Vector3(
        at.x + (rnd() - 0.5) * 0.03,
        // (On the top's crown where it is.)
        t.y(at.x) +
            t.crown * math.max(0.0, 1 - math.pow(at.z / t.half, 2)) +
            0.012 +
            rnd() * 0.022,
        at.z + (rnd() - 0.5) * 0.03,
      );
      // A leaf: a pointed five-sided blade, tipped up a little.
      final tipUp = 0.35 + rnd() * 0.5;
      Vector3 q(double along, double across) {
        final dx = along * math.cos(turn) - across * math.sin(turn);
        final dz = along * math.sin(turn) + across * math.cos(turn);
        return c + Vector3(dx * size, along * size * tipUp * 0.5, dz * size);
      }

      final before = f.triangleCount;
      f.face(
        [q(-0.9, 0), q(-0.2, 0.75), q(1.1, 0), q(-0.2, -0.75)],
        const Whole(Tex(0, 0, 16, 16)),
        toward: Vector3(0, 1, 0),
      );
      final shade = _ivy[(i + (rnd() * 4).floor()) % _ivy.length];
      for (var k = before; k < f.triangleCount; k++) {
        shades.add(shade);
      }
    }
    final mesh = f.build();
    // (Each leaf its own green.)
    final c = mesh.colors!;
    final ix = mesh.indices;
    for (var tri = 0; tri * 3 + 2 < ix.length && tri < shades.length; tri++) {
      final g = shades[tri];
      for (var v = 0; v < 3; v++) {
        final i = ix[tri * 3 + v];
        final sh = c[i] >> 24 == 0xFF && (c[i] >> 16 & 255) == (c[i] & 255)
            ? c[i] & 255
            : 255;
        c[i] =
            0xFF000000 |
            ((g >> 16 & 255) * sh ~/ 255) << 16 |
            ((g >> 8 & 255) * sh ~/ 255) << 8 |
            (g & 255) * sh ~/ 255;
      }
    }
    out.add(CarPiece('decor.ivy', mesh, room: 'tex:$ivyTexture', extra: true));
  }
}

double _minX(List<Vector3> p) => p.map((v) => v.x).reduce(math.min);
double _maxX(List<Vector3> p) => p.map((v) => v.x).reduce(math.max);

/// [s]'s pieces on a body with [m], in the body's own space. [body]:
/// its panels as built (the art panels stand on them); [box]: the shop
/// box fitted (null: none).
List<CarPiece> buildTheatre(
  TheatreSpec s,
  CarMounts m, {
  required List<CarPiece> body,
  ShopBoxPlan? box,
}) {
  if (s.isEmpty) return const [];
  registerTheatreTextures(s);
  final t = _Theatre(s, m, body, box);
  if (s.art != ArtPanel.none) t.art();
  if (s.topper != SignTopper.none) t.topper();
  if (s.decor.hasGears) t.gears();
  if (s.decor.hasIvy) t.ivy();
  return t.out;
}
