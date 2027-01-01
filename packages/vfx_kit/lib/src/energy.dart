// Energy attacks: balls of energy, flaming balls, beams in three sizes,
// the glow that gathers before one is fired and the burst where it hits,
// as low-poly meshes a game moves and stretches itself.
//
// The look is the cel-shaded glow of shonen anime, built for an additive
// blend: a solid white-hot core inside a few nested shells of flat
// colour. Where shells overlap on screen they add up, so the glow falls
// off outward in hard bands and its middle burns out to white, from any
// side, with no shader. Flames are crowns of pointed tongues; flicker is
// stepped (15 steps a second), as hand-drawn effects are.
//
// A piece ([EnergyPiece]) is a small tree of named nodes ([EnergyNode]),
// each with a mesh in one of four materials ([EnergySlot]), and named
// animations of the nodes' places, turns and sizes ([EnergyAnim]).
// Nothing fades: every piece ends by shrinking or thinning to nothing,
// so a game needs only to play the animation. Recolouring is three
// colours ([EnergyColours]).
//
// Metres, +y up, +z the way the attack travels. A ball's origin is its
// middle; a beam's its start (the body is 1 m long along +z: the game
// stretches it); a charge's the point it gathers on; an impact's the
// point hit.
//
// energy_export.dart writes the files. Format notes:
// apps/character_creator/EXPORTS.md, "Energy attacks".
import 'dart:math' as math;
import 'dart:typed_data';

import 'render.dart' show FxImage;

/// The material a mesh is drawn in.
enum EnergySlot {
  /// The white-hot middle: solid, unlit, [EnergyColours.core].
  core,

  /// The glow: added to what is behind it, [EnergyColours.glow].
  glow,

  /// The outer glow and flames: added, [EnergyColours.aura].
  aura,

  /// Crackles of lightning: added, [EnergyColours.core].
  spark,
}

/// The three colours of an energy attack (0xRRGGBB).
class EnergyColours {
  const EnergyColours(this.core, this.glow, this.aura);

  /// The middle (near white), the glow and the outer glow.
  final int core, glow, aura;

  int of(EnergySlot s) => switch (s) {
    EnergySlot.core || EnergySlot.spark => core,
    EnergySlot.glow => glow,
    EnergySlot.aura => aura,
  };

  /// Read back from [toJson]'s `#RRGGBB` colours.
  factory EnergyColours.fromJson(Map<String, Object?> j) {
    int c(String k) => int.parse((j[k] as String).substring(1), radix: 16);
    return EnergyColours(c('core'), c('glow'), c('aura'));
  }

  Map<String, Object?> toJson() => {
    'core': _hex(core),
    'glow': _hex(glow),
    'aura': _hex(aura),
  };
}

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Ready-made colour sets (any three colours work).
const energyColourways = <String, EnergyColours>{
  'azure': EnergyColours(0xF2FBFF, 0x38B4FF, 0x2456F0),
  'gold': EnergyColours(0xFFFBE2, 0xFFC428, 0xF07A10),
  'ember': EnergyColours(0xFFF4C8, 0xFF9A20, 0xE8361C),
  'crimson': EnergyColours(0xFFEDE6, 0xFF4438, 0xB80C3C),
  'violet': EnergyColours(0xF7EEFF, 0xB45CFF, 0x5A2CE0),
  'jade': EnergyColours(0xF0FFEA, 0x48E078, 0x089C8C),
  'rose': EnergyColours(0xFFF0F7, 0xFF68B4, 0xD8248C),
};

/// A mesh: per corner a place, a normal, a texture place and a
/// brightness (0 adds nothing; written as COLOR_0).
class EnergyMesh {
  EnergyMesh(this.positions, this.normals, this.uvs, this.shade, this.indices);
  final Float32List positions, normals, uvs, shade;
  final Uint16List indices;
  int get triangles => indices.length ~/ 3;
}

/// A node of a piece. One with [billboard] is a flat card a game turns
/// to face the camera every frame (its own +z at the camera).
class EnergyNode {
  EnergyNode(
    this.name, {
    this.parent,
    this.mesh,
    this.slot = EnergySlot.glow,
    this.billboard = false,
    List<double>? at,
    List<double>? turn,
    List<double>? size,
  }) : at = at ?? [0, 0, 0],
       turn = turn ?? [0, 0, 0, 1],
       size = size ?? [1, 1, 1];
  final String name;
  final String? parent;
  final EnergyMesh? mesh;
  final EnergySlot slot;
  final bool billboard;

  /// Its place, turn (x, y, z, w) and size in its parent, at rest.
  final List<double> at, turn, size;
}

/// The keys of one node's place ('translation'), turn ('rotation') or
/// size ('scale'). [step]: each value holds until the next key.
class EnergyTrack {
  EnergyTrack(
    this.node,
    this.path,
    this.times,
    this.values, {
    this.step = false,
  });
  final String node, path;
  final List<double> times;
  final List<List<double>> values;
  final bool step;
}

class EnergyAnim {
  EnergyAnim(this.name, this.seconds, this.tracks, {this.loop = false});
  final String name;
  final double seconds;
  final bool loop;
  final List<EnergyTrack> tracks;
}

/// One exported piece: `<name>.glb` + `<name>.energy.json`.
class EnergyPiece {
  EnergyPiece(
    this.name,
    this.kind,
    this.nodes,
    this.anims,
    this.data, {
    this.colours = 'azure',
  });
  final String name;

  /// 'ball', 'beam', 'charge' or 'impact'.
  final String kind;
  final List<EnergyNode> nodes;
  final List<EnergyAnim> anims;

  /// Sizes, hit volume and hints, as written in the sidecar.
  final Map<String, Object?> data;

  /// The colourway it is written in ([energyColourways]).
  final String colours;

  int get triangles => nodes.fold(0, (n, e) => n + (e.mesh?.triangles ?? 0));
}

// ---- the texture ------------------------------------------------------------

/// Where a picture is on the texture page (0 to 1).
class _Cell {
  const _Cell(this.u0, this.v0, this.u1, this.v1);
  final double u0, v0, u1, v1;
  double u(double f) => u0 + (u1 - u0) * f;
  double v(double f) => v0 + (v1 - v0) * f;
}

/// The texture page's size (pixels).
const energyPageWidth = 256, energyPageHeight = 128;
// (Each cell half a texel in from its edges.)
const _halo = _Cell(0.5 / 256, 0.5 / 128, 63.5 / 256, 63.5 / 128);
const _streak = _Cell(64.5 / 256, 0.5 / 128, 127.5 / 256, 63.5 / 128);
const _flat = _Cell(16 / 256, 80 / 128, 112 / 256, 112 / 128);
_Cell _ringCell(int i) => _Cell(
  (128 + i % 2 * 64 + 0.5) / 256,
  (i ~/ 2 * 64 + 0.5) / 128,
  (128 + i % 2 * 64 + 63.5) / 256,
  (i ~/ 2 * 64 + 63.5) / 128,
);

double _hash(int a, int b, [int c = 0]) {
  var h = (a * 374761393 + b * 668265263 + c * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  return ((h ^ (h >> 16)) & 0xFFFF) / 0xFFFF;
}

/// The one texture page every piece shares: white, its alpha the
/// brightness, in a few hard levels. Top left: a round glow with a
/// four-point flare. Beside it: streaks. Under them: plain. The right
/// half: a shock ring in four frames, thick to broken.
FxImage energyPage() {
  const w = energyPageWidth, h = energyPageHeight;
  final img = FxImage(w, h);
  void put(int x, int y, double a) {
    final i = (y * w + x) * 4;
    img.rgba
      ..[i] = 255
      ..[i + 1] = 255
      ..[i + 2] = 255
      ..[i + 3] = (a.clamp(0.0, 1.0) * 255).round();
  }

  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      // The glow: hard bands, and the flare's arms.
      final dx = (x + 0.5) / 32 - 1, dy = (y + 0.5) / 32 - 1;
      final d = math.sqrt(dx * dx + dy * dy);
      var a = d < 0.2
          ? 1.0
          : d < 0.36
          ? 0.6
          : d < 0.58
          ? 0.28
          : d < 0.82
          ? 0.09
          : 0.0;
      final ax = dx.abs(), ay = dy.abs();
      double arm(double along, double across, double reach) {
        if (along >= reach) return 0;
        final wide = 0.01 + 0.055 * (1 - along / reach);
        if (across > wide) return 0;
        return along < reach * 0.45 ? 0.8 : 0.4;
      }

      a = math.max(a, math.max(arm(ax, ay, 0.97), arm(ay, ax, 0.97)));
      const r = 0.7071;
      final px = (dx * r + dy * r).abs(), py = (dx * r - dy * r).abs();
      a = math.max(a, math.max(arm(px, py, 0.4), arm(py, px, 0.4)));
      put(x, y, a);

      // Streaks: lanes along v, each in dashes of its own.
      final lane = x ~/ 4;
      final level = [0.35, 0.6, 0.8, 1.0][(_hash(lane, 7) * 4).floor() % 4];
      final period = 14 + (_hash(lane, 11) * 26).floor();
      final on =
          (y + (_hash(lane, 3) * 64).floor()) % period <
          period * (0.45 + 0.3 * _hash(lane, 5));
      final edge = x % 4 == 0 || x % 4 == 3;
      put(64 + x, y, on ? (edge ? level * 0.6 : level) : level * 0.22);
    }
  }
  // Plain.
  for (var y = 64; y < h; y++) {
    for (var x = 0; x < 128; x++) {
      put(x, y, 1);
    }
  }
  // The shock ring, four frames.
  const radius = [0.5, 0.68, 0.84, 0.93], thick = [0.3, 0.17, 0.085, 0.045];
  for (var f = 0; f < 4; f++) {
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        final dx = (x + 0.5) / 32 - 1, dy = (y + 0.5) / 32 - 1;
        final d = math.sqrt(dx * dx + dy * dy);
        final off = (d - radius[f]).abs() / thick[f];
        var a = off < 0.45
            ? 1.0
            : off < 1
            ? 0.5
            : 0.0;
        if (f == 3) {
          // (the last frame breaks up)
          final seg = ((math.atan2(dy, dx) / math.pi + 1) * 11).floor();
          if (_hash(seg, 21) < 0.45) a = 0;
        }
        put(128 + f % 2 * 64 + x, f ~/ 2 * 64 + y, a);
      }
    }
  }
  return img;
}

// ---- mesh building --------------------------------------------------------

class _Mb {
  final _p = <double>[], _uv = <double>[], _k = <double>[];
  final _i = <int>[];

  int v(double x, double y, double z, double u, double w, double k) {
    _p.addAll([x, y, z]);
    _uv.addAll([u, w]);
    _k.add(k);
    return _k.length - 1;
  }

  void tri(int a, int b, int c) {
    if (a == b || b == c || a == c) return;
    _i.addAll([a, b, c]);
  }

  void quad(int a, int b, int c, int d) {
    tri(a, b, c);
    tri(a, c, d);
  }

  /// A surface turned about z: rings of (z, radius, brightness), the
  /// picture [cell] wrapped [wraps] times round and once along.
  void lathe(
    List<(double, double, double)> rings,
    int sides,
    _Cell cell, {
    int wraps = 1,
    double twist = 0,
  }) {
    final first = <int>[];
    for (final (ri, (z, r, k)) in rings.indexed) {
      final f = rings.length == 1 ? 0.0 : ri / (rings.length - 1);
      first.add(_k.length);
      for (var s = 0; s <= sides; s++) {
        final a = 2 * math.pi * s / sides + twist * f;
        final uu = (s * wraps / sides) % 1.0;
        v(
          r * math.cos(a),
          r * math.sin(a),
          z,
          cell.u(s == sides ? 1 : uu),
          cell.v(f),
          k,
        );
      }
    }
    for (var ri = 0; ri + 1 < rings.length; ri++) {
      for (var s = 0; s < sides; s++) {
        final a = first[ri] + s, b = first[ri + 1] + s;
        // (a ring of no radius is a point: one triangle a side)
        if (rings[ri].$2 > 1e-9) tri(a, a + 1, b + 1);
        if (rings[ri + 1].$2 > 1e-9) tri(a, b + 1, b);
      }
    }
  }

  /// A ball: [rx] wide, [rz] long along z, its middle at z = [z0].
  void ball(
    double rx,
    double k,
    _Cell cell, {
    double? rz,
    double z0 = 0,
    int sides = 8,
    int rings = 5,
  }) {
    rz ??= rx;
    lathe(
      [
        for (var i = 0; i <= rings; i++)
          (
            z0 - rz * math.cos(math.pi * i / rings),
            rx * math.sin(math.pi * i / rings),
            k,
          ),
      ],
      sides,
      cell,
    );
  }

  /// A crown of flame: a collar from ([z0], [r0]) to ([z1], [r1]) whose
  /// far edge runs out in pointed tongues to about ([tipZ], [tipR]),
  /// with valleys between at ([valZ], [valR]). [sides] even: half as
  /// many tongues, each of its own length ([rnd]).
  void crown(
    int sides, {
    required double z0,
    required double r0,
    required double k0,
    required double z1,
    required double r1,
    required double k1,
    required double tipZ,
    required double tipR,
    required double valZ,
    required double valR,
    required math.Random rnd,
    _Cell cell = _flat,
    double jitter = 0.35,
  }) {
    final a = <int>[], b = <int>[], c = <int>[];
    for (var s = 0; s < sides; s++) {
      final ang = 2 * math.pi * s / sides;
      final cx = math.cos(ang), sy = math.sin(ang);
      final u = cell.u((s % 2) * 1.0);
      a.add(v(r0 * cx, r0 * sy, z0, u, cell.v(0), k0));
      b.add(v(r1 * cx, r1 * sy, z1, u, cell.v(0.4), k1));
      if (s.isOdd) {
        final f = 1 + jitter * (rnd.nextDouble() * 2 - 1);
        final z = z1 + (tipZ - z1) * f, r = r1 + (tipR - r1) * f;
        // (a tongue leans a little round, as a flame licks)
        final lean = ang + 0.25 * (rnd.nextDouble() - 0.5);
        c.add(v(r * math.cos(lean), r * math.sin(lean), z, u, cell.v(1), 0));
      } else {
        c.add(v(valR * cx, valR * sy, valZ, u, cell.v(0.7), k1 * 0.35));
      }
    }
    for (var s = 0; s < sides; s++) {
      final t = (s + 1) % sides;
      quad(a[s], a[t], b[t], b[s]);
      quad(b[s], b[t], c[t], c[s]);
    }
  }

  /// A flat card facing +z, [w] across.
  void card(double w, _Cell cell, double k) {
    final h = w / 2;
    final a = v(-h, -h, 0, cell.u(0), cell.v(1), k);
    final b = v(h, -h, 0, cell.u(1), cell.v(1), k);
    final c = v(h, h, 0, cell.u(1), cell.v(0), k);
    final d = v(-h, h, 0, cell.u(0), cell.v(0), k);
    quad(a, b, c, d);
  }

  /// A strip from [from] to [to], [w] wide, as two crossed cards (seen
  /// from any side); [k0] bright at [from], [k1] at [to].
  void needle(
    List<double> from,
    List<double> to,
    double w,
    double k0,
    double k1, {
    double w1 = -1,
    _Cell cell = _flat,
  }) {
    if (w1 < 0) w1 = w;
    final d = _unit(_sub(to, from));
    var side = _cross(d, d[1].abs() < 0.9 ? [0, 1, 0] : [1, 0, 0]);
    side = _unit(side);
    final up = _cross(d, side);
    for (final s in [side, up]) {
      final a = v(
        from[0] - s[0] * w / 2,
        from[1] - s[1] * w / 2,
        from[2] - s[2] * w / 2,
        cell.u(0),
        cell.v(0),
        k0,
      );
      final b = v(
        from[0] + s[0] * w / 2,
        from[1] + s[1] * w / 2,
        from[2] + s[2] * w / 2,
        cell.u(1),
        cell.v(0),
        k0,
      );
      final c = v(
        to[0] + s[0] * w1 / 2,
        to[1] + s[1] * w1 / 2,
        to[2] + s[2] * w1 / 2,
        cell.u(1),
        cell.v(1),
        k1,
      );
      final e = v(
        to[0] - s[0] * w1 / 2,
        to[1] - s[1] * w1 / 2,
        to[2] - s[2] * w1 / 2,
        cell.u(0),
        cell.v(1),
        k1,
      );
      quad(a, b, c, e);
    }
  }

  /// A jagged crackle from [from] to [to].
  void bolt(
    List<double> from,
    List<double> to,
    double w,
    math.Random rnd, {
    int parts = 5,
    double wander = 0.28,
  }) {
    final len = _len(_sub(to, from));
    var at = from;
    for (var i = 1; i <= parts; i++) {
      final f = i / parts;
      var next = [for (var q = 0; q < 3; q++) from[q] + (to[q] - from[q]) * f];
      if (i < parts) {
        next = [
          for (var q = 0; q < 3; q++)
            next[q] + (rnd.nextDouble() * 2 - 1) * wander * len,
        ];
      }
      needle(at, next, w, 1, 1, w1: i == parts ? w * 0.3 : w);
      at = next;
    }
  }

  /// A spike along +z, 1 long and 1 across at its widest.
  void spike() {
    final tail = v(0, 0, 0, _flat.u(0.5), _flat.v(0), 0.55);
    final tip = v(0, 0, 1, _flat.u(0.5), _flat.v(1), 1);
    final mid = [
      for (var s = 0; s < 4; s++)
        v(
          0.5 * math.cos(math.pi / 2 * s),
          0.5 * math.sin(math.pi / 2 * s),
          0.2,
          _flat.u(0.5),
          _flat.v(0.3),
          1,
        ),
    ];
    for (var s = 0; s < 4; s++) {
      tri(tail, mid[(s + 1) % 4], mid[s]);
      tri(tip, mid[s], mid[(s + 1) % 4]);
    }
  }

  /// A ribbon wound round z: [turns] round from z 0 to 1 at [radius],
  /// [w] wide along z.
  void helix(double radius, double turns, double w, double phase, double k) {
    const n = 24;
    int? pa, pb;
    for (var i = 0; i <= n; i++) {
      final f = i / n;
      final a = phase + 2 * math.pi * turns * f;
      final x = radius * math.cos(a), y = radius * math.sin(a);
      // (thinning out to nothing at both ends)
      final kk = k * math.sin(math.pi * f).clamp(0.0, 1.0);
      final na = v(x, y, f - w / 2, _streak.u(0.2), _streak.v(f), kk);
      final nb = v(x, y, f + w / 2, _streak.u(0.45), _streak.v(f), kk);
      if (pa != null) quad(pa, na, nb, pb!);
      pa = na;
      pb = nb;
    }
  }

  EnergyMesh done() {
    final n = _k.length;
    final nor = Float32List(n * 3);
    for (var t = 0; t + 2 < _i.length; t += 3) {
      final a = _i[t] * 3, b = _i[t + 1] * 3, c = _i[t + 2] * 3;
      final e = [_p[b] - _p[a], _p[b + 1] - _p[a + 1], _p[b + 2] - _p[a + 2]];
      final f = [_p[c] - _p[a], _p[c + 1] - _p[a + 1], _p[c + 2] - _p[a + 2]];
      final x = _cross(e, f);
      for (final o in [a, b, c]) {
        nor[o] += x[0];
        nor[o + 1] += x[1];
        nor[o + 2] += x[2];
      }
    }
    for (var o = 0; o < n * 3; o += 3) {
      final l = math.sqrt(
        nor[o] * nor[o] + nor[o + 1] * nor[o + 1] + nor[o + 2] * nor[o + 2],
      );
      if (l < 1e-12) {
        nor[o + 1] = 1;
      } else {
        nor[o] /= l;
        nor[o + 1] /= l;
        nor[o + 2] /= l;
      }
    }
    return EnergyMesh(
      Float32List.fromList(_p),
      nor,
      Float32List.fromList(_uv),
      Float32List.fromList(_k),
      Uint16List.fromList(_i),
    );
  }
}

List<double> _sub(List<double> a, List<double> b) => [
  a[0] - b[0],
  a[1] - b[1],
  a[2] - b[2],
];
double _len(List<double> a) =>
    math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);
List<double> _unit(List<double> a) {
  final l = _len(a) + 1e-12;
  return [a[0] / l, a[1] / l, a[2] / l];
}

List<double> _cross(List<double> a, List<double> b) => [
  a[1] * b[2] - a[2] * b[1],
  a[2] * b[0] - a[0] * b[2],
  a[0] * b[1] - a[1] * b[0],
];

/// A turn of [angle] radians about a unit axis.
List<double> _axis(List<double> ax, double angle) {
  final s = math.sin(angle / 2);
  return [ax[0] * s, ax[1] * s, ax[2] * s, math.cos(angle / 2)];
}

List<double> _spinZ(double angle) => _axis([0, 0, 1], angle);

/// The turn that takes +z to [dir].
List<double> _aim(List<double> dir) {
  final d = _unit(dir);
  final c = d[2].clamp(-1.0, 1.0);
  if (c > 0.99999) return [0, 0, 0, 1];
  if (c < -0.99999) return [1, 0, 0, 0];
  return _axis(_unit(_cross([0, 0, 1], d)), math.acos(c));
}

EnergyMesh _ballMesh(
  double r,
  double k, {
  double? rz,
  double z0 = 0,
  int sides = 8,
  int rings = 5,
  _Cell cell = _flat,
}) => (_Mb()..ball(r, k, cell, rz: rz, z0: z0, sides: sides, rings: rings))
    .done();

EnergyMesh _cardMesh(double w, _Cell cell, double k) =>
    (_Mb()..card(w, cell, k)).done();

// ---- animation helpers ------------------------------------------------------

/// How many steps a second the flicker runs at.
const energyStepsPerSecond = 15;

/// [values] held one after another over [seconds], round again at the
/// end (a loop's seam).
EnergyTrack _steps(
  String node,
  String path,
  double seconds,
  List<List<double>> values,
) => EnergyTrack(
  node,
  path,
  [for (var i = 0; i <= values.length; i++) seconds * i / values.length],
  [...values, values.first],
  step: true,
);

/// Sizes [s] (each one number: the same every way) held in turn.
EnergyTrack _pulse(String node, double seconds, List<double> s) =>
    _steps(node, 'scale', seconds, [
      for (final v in s) [v, v, v],
    ]);

/// A steady turn about z, [turns] times in [seconds].
EnergyTrack _spin(String node, double seconds, double turns) {
  final n = (turns.abs() * 8).ceil().clamp(2, 64);
  return EnergyTrack(
    node,
    'rotation',
    [for (var i = 0; i <= n; i++) seconds * i / n],
    [for (var i = 0; i <= n; i++) _spinZ(2 * math.pi * turns * i / n)],
  );
}

/// Turned about z to each of [angles] (radians) in turn, held.
EnergyTrack _flick(String node, double seconds, List<double> angles) =>
    _steps(node, 'rotation', seconds, [for (final a in angles) _spinZ(a)]);

EnergyTrack _keys(String node, String path, List<(double, List<double>)> k) =>
    EnergyTrack(
      node,
      path,
      [for (final e in k) e.$1],
      [for (final e in k) e.$2],
    );

List<double> _all(double s) => [s, s, s];

// ---- the pieces ---------------------------------------------------------------

/// The middle, the shells and the flare of a ball of energy [r] across
/// its glow, as nodes under [parent], named `<prefix>_...`.
List<EnergyNode> _orb(
  String prefix,
  String? parent,
  double r, {
  double halo = 5.5,
  double long = 1,
  int sides = 8,
}) => [
  EnergyNode(
    '${prefix}_core',
    parent: parent,
    slot: EnergySlot.core,
    mesh: _ballMesh(r * 0.56, 1, rz: r * 0.56 * long, sides: sides),
  ),
  EnergyNode(
    '${prefix}_glow1',
    parent: parent,
    mesh: _ballMesh(r * 0.8, 0.5, rz: r * 0.8 * long, sides: sides),
  ),
  EnergyNode(
    '${prefix}_glow2',
    parent: parent,
    mesh: _ballMesh(r * 1.04, 0.3, rz: r * 1.04 * long, sides: sides),
  ),
  EnergyNode(
    '${prefix}_aura',
    parent: parent,
    slot: EnergySlot.aura,
    mesh: _ballMesh(r * 1.42, 0.22, rz: r * 1.42 * long, sides: sides),
  ),
  EnergyNode('${prefix}_halo', parent: parent, billboard: true),
  EnergyNode(
    '${prefix}_flare',
    parent: '${prefix}_halo',
    mesh: _cardMesh(r * halo, _halo, 0.6),
  ),
];

/// The flicker of an orb's middle and flare.
List<EnergyTrack> _orbFlicker(String prefix, double seconds) => [
  _pulse('${prefix}_core', seconds, [1, 1.1, 0.95, 1.06, 1, 1.12]),
  // (the flare is a card under the node the game turns to the camera)
  _pulse('${prefix}_flare', seconds, [1, 1.28, 0.9, 1.16, 0.96, 1.34]),
  _flick('${prefix}_flare', seconds, [0, 0.6, 0, 0.3, 0.9, 0.15]),
];

/// A small ball of energy with a tail, flying along +z.
EnergyPiece energyBall({double radius = 0.09}) {
  final r = radius;
  const loop = 0.4;
  return EnergyPiece(
    'energy_ball',
    'ball',
    [
      EnergyNode('ball'),
      ..._orb('ball', 'ball', r),
      EnergyNode('tail', parent: 'ball'),
      EnergyNode(
        'tail_glow',
        parent: 'tail',
        mesh:
            (_Mb()..lathe(
                  [
                    (0.1 * r, 0.92 * r, 0.42),
                    (-1.6 * r, 0.6 * r, 0.3),
                    (-4.6 * r, 0, 0),
                  ],
                  8,
                  _flat,
                ))
                .done(),
      ),
      EnergyNode(
        'tail_aura',
        parent: 'tail',
        slot: EnergySlot.aura,
        mesh:
            (_Mb()..lathe(
                  [
                    (0.3 * r, 1.3 * r, 0.34),
                    (-2.4 * r, 0.85 * r, 0.26),
                    (-7 * r, 0, 0),
                  ],
                  8,
                  _streak,
                  wraps: 2,
                ))
                .done(),
      ),
    ],
    [
      EnergyAnim('fly', loop, loop: true, [
        ..._orbFlicker('ball', loop),
        _spin('tail_aura', loop, 0.5),
        _steps('tail', 'scale', loop, [
          for (final z in [1.0, 1.18, 0.9, 1.1, 0.94, 1.24]) [1, 1, z],
        ]),
      ]),
    ],
    {
      'radius': r,
      'hit': {'shape': 'sphere', 'radius': _r(r * 1.05)},
      'speed': 16.0,
      'tail': {
        'node': 'tail',
        'how':
            'scale z stretches the tail (1 as drawn, about 7 radii '
            'long); 0 hides it on a ball held still',
      },
    },
  );
}

/// A flaming ball of energy: a ball in two crowns of flame swept back.
EnergyPiece energyFlameBall({double radius = 0.16}) {
  final r = radius;
  const loop = 0.4;
  final rnd = math.Random(41);
  final embers = <EnergyNode>[];
  final emberTracks = <EnergyTrack>[];
  final shard = (_Mb()..spike()).done();
  for (var i = 0; i < 4; i++) {
    final a = 2 * math.pi * (i / 4 + 0.13);
    final off = [1.15 * r * math.cos(a), 1.15 * r * math.sin(a)];
    embers.add(
      EnergyNode(
        'ember_$i',
        parent: 'flameball',
        slot: i.isEven ? EnergySlot.glow : EnergySlot.aura,
        mesh: shard,
        turn: _aim([0, 0, -1]),
      ),
    );
    // (each lets go at its own moment, drifts back and out, and shrinks)
    final t0 = loop * i / 4;
    List<double> at(double f) => [
      off[0] * (1 + 0.5 * f),
      off[1] * (1 + 0.5 * f),
      -r * (1.6 + 4.4 * f),
    ];
    List<double> size(double f) => [
      0.3 * r * (1 - f),
      0.3 * r * (1 - f),
      1.1 * r * (1 - 0.6 * f),
    ];
    final times = <double>[],
        places = <List<double>>[],
        sizes = <List<double>>[];
    for (var q = 0; q <= 6; q++) {
      final t = loop * q / 6;
      times.add(t);
      final f = ((t - t0) / loop) % 1.0;
      places.add(at(f));
      sizes.add(size(f));
    }
    emberTracks
      ..add(EnergyTrack('ember_$i', 'translation', times, places, step: true))
      ..add(EnergyTrack('ember_$i', 'scale', times, sizes, step: true));
  }
  return EnergyPiece(
    'energy_ball_flame',
    'ball',
    colours: 'ember',
    [
      EnergyNode('flameball'),
      ..._orb('flameball', 'flameball', r, halo: 6.5),
      EnergyNode(
        'flame_inner',
        parent: 'flameball',
        mesh:
            (_Mb()..crown(
                  10,
                  z0: 0.62 * r,
                  r0: 0.74 * r,
                  k0: 0.5,
                  z1: -0.25 * r,
                  r1: 1.14 * r,
                  k1: 0.5,
                  tipZ: -3.4 * r,
                  tipR: 0.4 * r,
                  valZ: -1.05 * r,
                  valR: 0.98 * r,
                  rnd: rnd,
                ))
                .done(),
      ),
      EnergyNode(
        'flame_outer',
        parent: 'flameball',
        slot: EnergySlot.aura,
        mesh:
            (_Mb()..crown(
                  14,
                  z0: 0.8 * r,
                  r0: 0.72 * r,
                  k0: 0.42,
                  z1: -0.1 * r,
                  r1: 1.42 * r,
                  k1: 0.42,
                  tipZ: -5.0 * r,
                  tipR: 0.62 * r,
                  valZ: -1.4 * r,
                  valR: 1.26 * r,
                  rnd: rnd,
                ))
                .done(),
      ),
      ...embers,
    ],
    [
      EnergyAnim('fly', loop, loop: true, [
        ..._orbFlicker('flameball', loop),
        // (the crowns jump round a tongue at a time, opposite ways, and
        // lick longer and shorter)
        _flick('flame_inner', loop, [
          for (var i = 0; i < 6; i++) 2 * math.pi / 5 * (i * 0.5),
        ]),
        _steps('flame_inner', 'scale', loop, [
          for (final z in [1.0, 1.2, 0.86, 1.1, 0.94, 1.26]) [1, 1, z],
        ]),
        _flick('flame_outer', loop, [
          for (var i = 0; i < 6; i++) -2 * math.pi / 7 * (i * 0.5),
        ]),
        _steps('flame_outer', 'scale', loop, [
          for (final z in [1.12, 0.9, 1.22, 0.96, 1.16, 0.84]) [1.04, 1.04, z],
        ]),
        ...emberTracks,
      ]),
    ],
    {
      'radius': r,
      'hit': {'shape': 'sphere', 'radius': _r(r * 1.1)},
      'speed': 12.0,
    },
  );
}

/// The three beams.
enum EnergyBeamSize {
  /// A needle from a finger tip.
  thin(0.035, 44),

  /// A beam from one palm or two.
  medium(0.13, 30),

  /// The big wave, wider than the body.
  wave(0.4, 20);

  const EnergyBeamSize(this.radius, this.extendSpeed);

  /// The glow's radius, and how fast the head runs out (m/s; a hint).
  final double radius, extendSpeed;
}

/// A beam: the flare where it starts (`muzzle`), a body 1 m long along
/// +z (`body`: the game scales its z to the beam's length) and the head
/// (`head`: the game moves it to the beam's end).
EnergyPiece energyBeam(EnergyBeamSize size) {
  final r = size.radius;
  final thin = size == EnergyBeamSize.thin, wave = size == EnergyBeamSize.wave;
  final sides = thin ? 6 : 8;
  const loop = 0.4;
  final rnd = math.Random(7 + size.index);
  EnergyMesh tube(double rad, double k, _Cell cell, {int wraps = 1}) =>
      (_Mb()..lathe([(0, rad, k), (1, rad, k)], sides, cell, wraps: wraps))
          .done();
  // (the flare at the start is bigger on a thin beam, for its size; on
  // the big wave it is smaller than the beam, so it does not swallow the
  // one firing it: the start sits at the hands, the body just behind)
  final m = thin
      ? 2.4
      : wave
      ? 0.8
      : 1.55;
  final h = thin ? 1.9 : 1.5;
  // (the splash round the start, by the beam's radius)
  final sr = wave ? r * 0.55 : r;
  final nodes = <EnergyNode>[
    EnergyNode('beam'),
    // ---- the start
    EnergyNode('muzzle', parent: 'beam'),
    ..._orb(
      'muzzle',
      'muzzle',
      r * m,
      halo: thin
          ? 7
          : wave
          ? 3.2
          : 5,
      sides: sides,
    ),
    if (!thin)
      EnergyNode(
        'muzzle_splash',
        parent: 'muzzle',
        slot: EnergySlot.aura,
        mesh:
            (_Mb()..crown(
                  wave ? 16 : 12,
                  z0: 0.9 * sr,
                  r0: 1.2 * sr,
                  k0: 0.4,
                  z1: 0.1 * sr,
                  r1: 2.1 * sr,
                  k1: 0.4,
                  tipZ: -1.5 * sr,
                  tipR: 3.5 * sr,
                  valZ: -0.2 * sr,
                  valR: 2.3 * sr,
                  rnd: rnd,
                ))
                .done(),
      ),
    // ---- the body, 1 m long
    EnergyNode('body', parent: 'beam'),
    EnergyNode('body_shape', parent: 'body'),
    EnergyNode(
      'body_core',
      parent: 'body_shape',
      slot: EnergySlot.core,
      mesh: tube(r * 0.5, 1, _flat),
    ),
    EnergyNode(
      'body_glow1',
      parent: 'body_shape',
      mesh: tube(r * 0.76, 0.5, _flat),
    ),
    EnergyNode(
      'body_glow2',
      parent: 'body_shape',
      mesh: tube(r * 1.04, 0.36, _streak, wraps: 2),
    ),
    if (!thin)
      EnergyNode(
        'body_aura',
        parent: 'body_shape',
        slot: EnergySlot.aura,
        mesh: tube(r * 1.42, 0.24, _streak, wraps: 2),
      ),
    if (wave)
      EnergyNode(
        'body_spiral',
        parent: 'body_shape',
        mesh:
            (_Mb()
                  ..helix(r * 1.75, 0.5, 0.05, 0, 0.6)
                  ..helix(r * 1.75, 0.5, 0.05, math.pi, 0.6))
                .done(),
      ),
    // ---- the head
    EnergyNode('head', parent: 'beam', at: [0, 0, 1]),
    EnergyNode('head_shape', parent: 'head'),
    EnergyNode(
      'head_core',
      parent: 'head_shape',
      slot: EnergySlot.core,
      mesh:
          (_Mb()..lathe(
                [
                  (-2.2 * r * h, 0.5 * r, 1),
                  (-0.9 * r * h, 0.68 * r * h, 1),
                  (0, 0.8 * r * h, 1),
                  (0.75 * r * h, 0.6 * r * h, 1),
                  (1.2 * r * h, 0.28 * r * h, 1),
                  (1.36 * r * h, 0, 1),
                ],
                sides,
                _flat,
              ))
              .done(),
    ),
    EnergyNode(
      'head_glow1',
      parent: 'head_shape',
      mesh:
          (_Mb()..lathe(
                [
                  (-3.0 * r * h, 0.76 * r, 0.5),
                  (-1.0 * r * h, 1.0 * r * h, 0.5),
                  (0, 1.14 * r * h, 0.5),
                  (1.0 * r * h, 0.84 * r * h, 0.5),
                  (1.62 * r * h, 0.36 * r * h, 0.5),
                  (1.8 * r * h, 0, 0.5),
                ],
                sides,
                _flat,
              ))
              .done(),
    ),
    EnergyNode(
      'head_glow2',
      parent: 'head_shape',
      slot: EnergySlot.aura,
      mesh:
          (_Mb()..lathe(
                [
                  (-3.8 * r * h, 1.04 * r, 0.3),
                  (-1.2 * r * h, 1.36 * r * h, 0.3),
                  (0, 1.52 * r * h, 0.3),
                  (1.3 * r * h, 1.1 * r * h, 0.3),
                  (2.1 * r * h, 0.46 * r * h, 0.3),
                  (2.32 * r * h, 0, 0.3),
                ],
                sides,
                _flat,
              ))
              .done(),
    ),
    if (!thin)
      EnergyNode(
        'head_skirt',
        parent: 'head_shape',
        mesh:
            (_Mb()..crown(
                  wave ? 16 : 12,
                  z0: 1.2 * r * h,
                  r0: 0.9 * r * h,
                  k0: 0.34,
                  z1: -0.4 * r * h,
                  r1: 1.75 * r * h,
                  k1: 0.34,
                  tipZ: -5.2 * r * h,
                  tipR: 1.5 * r * h,
                  valZ: -1.6 * r * h,
                  valR: 1.7 * r * h,
                  rnd: rnd,
                ))
                .done(),
      ),
    EnergyNode('head_halo', parent: 'head_shape', billboard: true),
    EnergyNode(
      'head_flare',
      parent: 'head_halo',
      mesh: _cardMesh(r * h * (thin ? 9 : 5.5), _halo, 0.6),
    ),
  ];
  return EnergyPiece(
    'energy_beam_${size.name}',
    'beam',
    nodes,
    [
      EnergyAnim('flow', loop, loop: true, [
        ..._orbFlicker('muzzle', loop),
        // (the streaks wrap twice round: half a turn is a whole loop)
        _spin('body_glow2', loop, 0.5),
        if (!thin) _spin('body_aura', loop, -0.5),
        if (wave) _spin('body_spiral', loop, 1),
        _steps('body_shape', 'scale', loop, [
          for (final s in [1.0, 1.07, 0.96, 1.04, 0.98, 1.1]) [s, s, 1],
        ]),
        _pulse('head_shape', loop, [1, 1.08, 0.95, 1.05, 0.98, 1.1]),
        _pulse('head_flare', loop, [1, 1.3, 0.9, 1.15, 0.95, 1.36]),
        _flick('head_flare', loop, [0, 0.5, 0.2, 0.8, 0.1, 0.6]),
        if (!thin) ...[
          _flick('head_skirt', loop, [
            for (var i = 0; i < 6; i++) math.pi / 6 * i * (wave ? 0.75 : 1),
          ]),
          _steps('head_skirt', 'scale', loop, [
            for (final z in [1.0, 1.2, 0.88, 1.12, 0.94, 1.24]) [1, 1, z],
          ]),
          _flick('muzzle_splash', loop, [
            for (var i = 0; i < 6; i++) -math.pi / 6 * i,
          ]),
          _steps('muzzle_splash', 'scale', loop, [
            for (final z in [1.0, 1.25, 0.85, 1.1, 0.92, 1.3]) [1, 1, z],
          ]),
        ],
      ]),
      // The beam dying: it thins to nothing, the start and the head
      // shrink away.
      EnergyAnim('end', 0.24, [
        _keys('body_shape', 'scale', [
          (0, [1, 1, 1]),
          (0.08, [0.6, 0.6, 1]),
          (0.24, [0, 0, 1]),
        ]),
        _keys('head_shape', 'scale', [
          (0, _all(1)),
          (0.1, _all(0.55)),
          (0.24, _all(0)),
        ]),
        _keys('muzzle', 'scale', [
          (0, _all(1)),
          (0.06, _all(1.2)),
          (0.24, _all(0)),
        ]),
      ]),
    ],
    {
      'radius': r,
      'hit': {
        'shape': 'capsule',
        'radius': _r(r * 1.04),
        'from': 'the origin',
        'to': 'the head node',
      },
      'extendSpeed': size.extendSpeed,
      'stretch': {
        'body': 'body',
        'head': 'head',
        'how':
            'a beam L metres long: body scale z = L, head translation '
            'z = L (the body is 1 m long as written); L grows at '
            'extendSpeed until it meets something',
      },
      'headLength': _r(1.36 * r * h),
      'muzzleRadius': _r(r * m),
    },
  );
}

/// The glow that gathers before an attack, 0.1 m in radius as written:
/// the game scales it to the attack.
EnergyPiece energyCharge() {
  const r = 0.1;
  final rnd = math.Random(3);
  List<double> anyWay() {
    while (true) {
      final v = [
        rnd.nextDouble() * 2 - 1,
        rnd.nextDouble() * 2 - 1,
        rnd.nextDouble() * 2 - 1,
      ];
      final l = _len(v);
      if (l > 0.2 && l <= 1) return _unit(v);
    }
  }

  // Streaks rushing in to the middle.
  EnergyMesh gather() {
    final b = _Mb();
    for (var i = 0; i < 9; i++) {
      final d = anyWay();
      final a = 1.7 + rnd.nextDouble() * 0.9,
          len = 1.6 + rnd.nextDouble() * 1.8;
      b.needle(
        [for (final q in d) q * a * r],
        [for (final q in d) q * (a + len) * r],
        0.16 * r,
        0.85,
        0,
        w1: 0.03 * r,
      );
    }
    return b.done();
  }

  // Crackles round the ball.
  EnergyMesh arcs() {
    final b = _Mb();
    for (var i = 0; i < 3; i++) {
      final d = anyWay(), e = anyWay();
      b.bolt(
        [for (final q in d) q * 1.15 * r],
        [for (var q = 0; q < 3; q++) (d[q] * 0.9 + e[q] * 1.4) * 1.5 * r],
        0.09 * r,
        rnd,
      );
    }
    return b.done();
  }

  // One rush inward: far and faint to near and gone.
  List<EnergyTrack> rush(String node, double from, double every, double until) {
    double sizeAt(double f) => 1.25 - 0.95 * f;
    final times = <double>[], sizes = <List<double>>[];
    final turnTimes = <double>[], turns = <List<double>>[];
    var k = 0;
    for (
      var t = from > 0 ? from - every : 0.0;
      t < until - 1e-6;
      t += every, k++
    ) {
      final a = math.max(0.0, t), b = math.min(until, t + every) - 0.001;
      times.addAll([a, b]);
      sizes.addAll([
        _all(sizeAt((a - t) / every)),
        _all(sizeAt((b - t) / every)),
      ]);
      turnTimes.add(a);
      turns.add(
        _axis(
          _unit([math.sin(k * 2.4), math.cos(k * 1.7), math.sin(k * 0.9 + 1)]),
          k * 2.1,
        ),
      );
    }
    times.add(until);
    sizes.add(sizes.first);
    turnTimes.add(until);
    turns.add(turns.first);
    return [
      EnergyTrack(node, 'scale', times, sizes),
      EnergyTrack(node, 'rotation', turnTimes, turns, step: true),
    ];
  }

  List<double> wild(int i) => _axis(
    _unit([math.sin(i * 1.9 + 0.3), math.cos(i * 2.7), math.sin(i * 1.3 + 2)]),
    i * 2.3,
  );
  EnergyTrack crackle(String node, double seconds, int off) => _steps(
    node,
    'rotation',
    seconds,
    [for (var i = 0; i < (seconds * 15).round(); i++) wild(i * 2 + off)],
  );
  // (each set shows every other step)
  EnergyTrack blink(String node, double seconds, int off) =>
      _steps(node, 'scale', seconds, [
        for (var i = 0; i < (seconds * 15).round(); i++)
          _all((i + off) % 3 == 0 ? 0.0 : 1.0 + 0.2 * (i % 2)),
      ]);

  const gatherFor = 1.0, hold = 0.6;
  return EnergyPiece(
    'energy_charge',
    'charge',
    [
      EnergyNode('charge'),
      EnergyNode('orb', parent: 'charge'),
      ..._orb('orb', 'orb', r, halo: 6),
      EnergyNode('gather_a', parent: 'charge', mesh: gather()),
      EnergyNode(
        'gather_b',
        parent: 'charge',
        slot: EnergySlot.aura,
        mesh: gather(),
      ),
      EnergyNode(
        'arcs_a',
        parent: 'charge',
        slot: EnergySlot.spark,
        mesh: arcs(),
      ),
      EnergyNode(
        'arcs_b',
        parent: 'charge',
        slot: EnergySlot.spark,
        mesh: arcs(),
      ),
    ],
    [
      // Gathering: the ball grows out of nothing while streaks rush in.
      EnergyAnim('gather', gatherFor, [
        _keys('orb', 'scale', [
          (0, _all(0.05)),
          (0.25, _all(0.4)),
          (0.7, _all(0.8)),
          (1.0, _all(1)),
        ]),
        ..._orbFlicker('orb', gatherFor),
        ...rush('gather_a', 0, 0.25, gatherFor),
        ...rush('gather_b', 0.125, 0.25, gatherFor),
        crackle('arcs_a', gatherFor, 0),
        crackle('arcs_b', gatherFor, 1),
        blink('arcs_a', gatherFor, 0),
        blink('arcs_b', gatherFor, 1),
      ]),
      // Held, full.
      EnergyAnim('hold', hold, loop: true, [
        _pulse('orb', hold, [1, 1.07, 0.97, 1.05, 1, 1.1, 0.96, 1.04, 1.08]),
        ..._orbFlicker('orb', hold),
        ...rush('gather_a', 0, 0.3, hold),
        ...rush('gather_b', 0.15, 0.3, hold),
        crackle('arcs_a', hold, 0),
        crackle('arcs_b', hold, 1),
        blink('arcs_a', hold, 0),
        blink('arcs_b', hold, 1),
      ]),
      // Let go: a flash, and gone (the attack takes over).
      EnergyAnim('release', 0.12, [
        _keys('orb', 'scale', [
          (0, _all(1)),
          (0.04, _all(1.6)),
          (0.12, _all(0)),
        ]),
        for (final n in ['gather_a', 'gather_b', 'arcs_a', 'arcs_b'])
          _keys(n, 'scale', [(0, _all(0)), (0.12, _all(0))]),
      ]),
    ],
    {
      'radius': r,
      'how': 'scale the whole piece by (the attack\'s charge radius / radius)',
    },
  );
}

/// The three bursts.
enum EnergyImpactSize {
  small(0.45, 0.36, 7, 5),
  medium(0.9, 0.48, 10, 8),
  big(2.0, 0.72, 14, 12);

  const EnergyImpactSize(this.reach, this.seconds, this.spikes, this.shards);

  /// How far the burst reaches (metres) and how long it lasts.
  final double reach, seconds;
  final int spikes, shards;
}

/// The burst where an attack hits: a white flash, a star of spikes
/// shooting out and thinning, a shock ring in four frames, a crown
/// splashing back the way the attack came and bits flying off. Its +z
/// is the way the attack was travelling.
EnergyPiece energyImpact(EnergyImpactSize size) {
  final s = size.reach, d = size.seconds;
  final rnd = math.Random(19 + size.index);
  final spike = (_Mb()..spike()).done();
  final nodes = <EnergyNode>[
    EnergyNode('impact'),
    EnergyNode(
      'flash',
      parent: 'impact',
      slot: EnergySlot.core,
      mesh: _ballMesh(1, 1),
      size: _all(0),
    ),
    EnergyNode(
      'glow',
      parent: 'impact',
      mesh: _ballMesh(1, 0.45),
      size: _all(0),
    ),
    EnergyNode(
      'glow_aura',
      parent: 'impact',
      slot: EnergySlot.aura,
      mesh: _ballMesh(1, 0.28),
      size: _all(0),
    ),
    EnergyNode(
      'halo',
      parent: 'impact',
      billboard: true,
      mesh: _cardMesh(1, _halo, 0.85),
      size: _all(0),
    ),
    EnergyNode(
      'splash',
      parent: 'impact',
      size: _all(0),
      mesh:
          (_Mb()..crown(
                size == EnergyImpactSize.small ? 10 : 14,
                z0: 0.02,
                r0: 0.6,
                k0: 0.15,
                z1: -0.08,
                r1: 0.66,
                k1: 0.55,
                tipZ: -0.8,
                tipR: 1.0,
                valZ: -0.2,
                valR: 0.7,
                rnd: rnd,
              ))
              .done(),
    ),
    for (var f = 0; f < 4; f++)
      EnergyNode(
        'ring_$f',
        parent: 'impact',
        billboard: true,
        mesh: _cardMesh(1, _ringCell(f), const [0.8, 0.65, 0.5, 0.38][f]),
        size: _all(0),
      ),
  ];
  final tracks = <EnergyTrack>[
    _keys('flash', 'scale', [
      (0, _all(0.08 * s)),
      (0.07 * d, _all(0.42 * s)),
      (0.18 * d, _all(0.34 * s)),
      (0.4 * d, _all(0)),
      (d, _all(0)),
    ]),
    _keys('glow', 'scale', [
      (0, _all(0.1 * s)),
      (0.1 * d, _all(0.62 * s)),
      (0.3 * d, _all(0.56 * s)),
      (0.55 * d, _all(0)),
      (d, _all(0)),
    ]),
    _keys('glow_aura', 'scale', [
      (0, _all(0.1 * s)),
      (0.14 * d, _all(0.86 * s)),
      (0.36 * d, _all(0.78 * s)),
      (0.66 * d, _all(0)),
      (d, _all(0)),
    ]),
    _keys('halo', 'scale', [
      (0, _all(0.6 * s)),
      (0.08 * d, _all(4.2 * s)),
      (0.24 * d, _all(2.6 * s)),
      (0.5 * d, _all(0)),
      (d, _all(0)),
    ]),
    // The crown opens out and back, then its tongues draw in to nothing.
    EnergyTrack(
      'splash',
      'scale',
      [0, 0.16 * d, 0.42 * d, 0.7 * d, 0.7 * d + 0.001, d],
      [
        [0.3 * s, 0.3 * s, 0.2 * s],
        [0.95 * s, 0.95 * s, 1.0 * s],
        [1.2 * s, 1.2 * s, 0.75 * s],
        [1.3 * s, 1.3 * s, 0.05 * s],
        _all(0),
        _all(0),
      ],
    ),
    _flick('splash', d, [for (var i = 0; i < (d * 15).round(); i++) i * 0.45]),
  ];
  // The ring: each frame shown in its turn, growing all the while.
  for (var f = 0; f < 4; f++) {
    final t0 = d * (0.06 + 0.2 * f), t1 = d * (0.06 + 0.2 * (f + 1));
    double wide(double t) => s * (1.2 + 2.6 * t / d);
    tracks.add(
      EnergyTrack(
        'ring_$f',
        'scale',
        [0, t0, t1, d],
        [_all(0), _all(wide(t0)), _all(0), _all(0)],
        step: true,
      ),
    );
  }
  // The spikes: mostly out to the sides and back toward the attacker.
  for (var i = 0; i < size.spikes; i++) {
    final a = 2 * math.pi * (i + rnd.nextDouble() * 0.6) / size.spikes;
    final back = -0.75 + rnd.nextDouble() * 1.15;
    final dir = _unit([math.cos(a), math.sin(a), back]);
    final len = s * (0.75 + rnd.nextDouble() * 0.55);
    final w = s * (0.1 + rnd.nextDouble() * 0.07);
    final gone = d * (0.6 + rnd.nextDouble() * 0.38);
    final name = 'spike_${i.toString().padLeft(2, '0')}';
    nodes.add(
      EnergyNode(
        name,
        parent: 'impact',
        slot: i % 3 == 2 ? EnergySlot.aura : EnergySlot.glow,
        mesh: spike,
        turn: _aim(dir),
        size: _all(0),
      ),
    );
    tracks
      ..add(
        _keys(name, 'scale', [
          (0, [w, w, 0.25 * len]),
          (0.12 * d, [w, w, len]),
          (gone, [0, 0, 1.2 * len]),
          (d, [0, 0, 1.2 * len]),
        ]),
      )
      ..add(
        _keys(name, 'translation', [
          (0, [for (final q in dir) q * 0.12 * s]),
          (0.12 * d, [for (final q in dir) q * 0.3 * s]),
          (d, [for (final q in dir) q * 0.62 * s]),
        ]),
      );
  }
  // Bits flying off, falling a little, shrinking away.
  for (var i = 0; i < size.shards; i++) {
    final a = 2 * math.pi * rnd.nextDouble();
    final dir = _unit([
      math.cos(a),
      math.sin(a),
      -0.9 + rnd.nextDouble() * 1.4,
    ]);
    final speed = s * (1.6 + rnd.nextDouble() * 1.6) / d;
    final big = s * (0.07 + rnd.nextDouble() * 0.06);
    final name = 'shard_${i.toString().padLeft(2, '0')}';
    nodes.add(
      EnergyNode(
        name,
        parent: 'impact',
        slot: i.isEven ? EnergySlot.core : EnergySlot.glow,
        mesh: spike,
        turn: _aim(dir),
        size: _all(0),
      ),
    );
    final n = (d * 15).round();
    tracks
      ..add(
        EnergyTrack(
          name,
          'translation',
          [for (var q = 0; q <= n; q++) d * q / n],
          [
            for (var q = 0; q <= n; q++)
              () {
                final t = d * q / n;
                // (slowing as it goes, and falling)
                final go = speed * t * (1 - 0.35 * t / d);
                return [
                  dir[0] * go,
                  dir[1] * go - 1.6 * s * (t / d) * (t / d) * 0.25,
                  dir[2] * go,
                ];
              }(),
          ],
        ),
      )
      ..add(
        _keys(name, 'scale', [
          (0, [big, big, 2.2 * big]),
          (0.5 * d, [0.7 * big, 0.7 * big, 1.5 * big]),
          (d, _all(0)),
        ]),
      );
  }
  return EnergyPiece(
    'energy_impact_${size.name}',
    'impact',
    nodes,
    [EnergyAnim('burst', d, tracks)],
    {
      'reach': s,
      'hit': {'shape': 'sphere', 'radius': _r(s * 0.6)},
      'how':
          'put it on the point hit, its +z the way the attack was '
          'going, play `burst` once and remove it',
    },
  );
}

double _r(double v) => (v * 10000).round() / 10000;

/// Every piece.
List<EnergyPiece> energyPieces() => [
  energyCharge(),
  energyBall(),
  energyFlameBall(),
  for (final s in EnergyBeamSize.values) energyBeam(s),
  for (final s in EnergyImpactSize.values) energyImpact(s),
];
