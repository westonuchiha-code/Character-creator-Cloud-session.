part of 'blood.dart';

/// Blood inside the car, whatever the outside is like.
const bloodInsideLayer = CarLayer('bloodInside', 'Blood inside', [
  CarLayerLevel(
    'spots',
    'Spots',
    "Drops and a splat or two round the driver's seat",
  ),
  CarLayerLevel(
    'splattered',
    'Splattered',
    'Splats and runs on the seats, the dash, the doors and the roof '
        'lining, a hand print on the glass',
  ),
  CarLayerLevel(
    'soaked',
    'Soaked',
    'The seats soaked, pools on the floor, runs down everything, hand '
        'prints dragged down the glass',
  ),
], inside: true);

/// Mud inside, brought in on boots.
const mudInsideLayer = CarLayer('mudInside', 'Mud inside', [
  CarLayerLevel(
    'boots',
    'Muddy boots',
    'Boot prints and crumbs on the floor and the mats',
  ),
  CarLayerLevel(
    'tracked',
    'Tracked in',
    'The floor muddy, smears on the seat edges and low on the doors, '
        'where someone climbs in and out',
  ),
], inside: true);

/// The body's own cabin pieces (on its page, not the cabin's).
const _bodyInside = {'cabin', 'headliner', 'dash'};

/// Whether [p] is of the inside: what the inside's blood and mud lie on
/// and the outside's do not (not the engine bay, a picture or a glow).
bool isInsidePiece(CarPiece p) =>
    (p.cabin || _bodyInside.contains(p.base ?? p.name)) &&
    !p.engine &&
    !p.bay &&
    !p.ground &&
    !p.picture &&
    !(p.room?.startsWith('glow') ?? false);

/// Whether [p] has places in the layers' pictures: outside or inside.
bool takesLayers(CarPiece p) => bloodLandsOn(p) || isInsidePiece(p);

/// Which of the six ways a face mostly looks (+X -X +Y -Y +Z -Z).
int _way(double x, double y, double z) {
  final ax = x.abs(), ay = y.abs(), az = z.abs();
  if (ay >= ax && ay >= az) return y > 0 ? 2 : 3;
  if (ax >= az) return x > 0 ? 0 : 1;
  return z > 0 ? 4 : 5;
}

/// The two ways across a chart of faces looking [way].
(double, double) _across(int way, double x, double y, double z) =>
    switch (way >> 1) {
      0 => (z, y),
      1 => (x, z),
      _ => (x, y),
    };

/// Where a piece's faces that look one way lie in the inside's half of
/// the pictures: a flat view of them, its corner in the picture and how
/// big a metre is.
class _Chart {
  double a0 = double.infinity, a1 = -double.infinity;
  double b0 = double.infinity, b1 = -double.infinity;
  double u = 0, v = 0;

  void add(double a, double b) {
    a0 = math.min(a0, a);
    a1 = math.max(a1, a);
    b0 = math.min(b0, b);
    b1 = math.max(b1, b);
  }
}

/// The inside laid out flat: a chart a piece and way its faces look, all
/// packed into a square at the biggest scale that fits.
class _InsideMap {
  _InsideMap(Iterable<CarPiece> pieces, this._z1, double x0, double x1)
    : _tailX = x0 + 0.35 * (x1 - x0) {
    for (final p in pieces) {
      final whole = isInsidePiece(p);
      if (!whole && !_panel(p)) continue;
      final m = p.mesh;
      final name = p.base ?? p.name;
      for (var i = 0; i < m.vertexCount; i++) {
        final x = m.positions[i * 3] + p.position.x,
            y = m.positions[i * 3 + 1] + p.position.y,
            z = m.positions[i * 3 + 2] + p.position.z;
        final nx = m.normals[i * 3],
            ny = m.normals[i * 3 + 1],
            nz = m.normals[i * 3 + 2];
        if (!whole && !_inward(x, z, nx, nz)) continue;
        final way = _way(nx, ny, nz);
        final (a, b) = _across(way, x, y, z);
        (_charts[(name, way)] ??= _Chart()).add(a, b);
      }
    }
    _pack();
  }

  final double _z1, _tailX;
  final _charts = <(String, int), _Chart>{};
  double _scale = 1;

  /// (A gap of two texels and a little round each chart.)
  static const _gap = 2.5 / bloodTexels;

  void _pack() {
    final all = _charts.values.toList()
      ..sort((p, q) => (q.b1 - q.b0).compareTo(p.b1 - p.b0));
    bool fits(double k) {
      var u = _gap, v = _gap, row = 0.0;
      for (final c in all) {
        final w = (c.a1 - c.a0) * k + _gap, h = (c.b1 - c.b0) * k + _gap;
        if (u + w > 1) {
          u = _gap;
          v += row;
          row = 0;
        }
        if (u + w > 1 || v + h > 1) return false;
        c
          ..u = u
          ..v = v;
        u += w;
        row = math.max(row, h);
      }
      return true;
    }

    // (Not finer than the outside: a centimetre or so a texel.)
    var k = 0.4;
    while (!fits(k)) {
      k *= 0.97;
    }
    _scale = k;
  }

  /// A part that opens into the cabin (a door, a hatch): its inner side
  /// is of the inside.
  static bool _panel(CarPiece p) =>
      bloodLandsOn(p) &&
      !p.glass &&
      !p.wheel &&
      p.lamp == null &&
      (p.mover?.startsWith('door.') ?? false);

  bool _inward(double x, double z, double nx, double nz) =>
      (z.abs() > 0.4 * _z1 && nz * z.sign < -0.5) || (x < _tailX && nx > 0.5);

  /// The chart name for [p]: its own, or the piece's it is a stage of (a
  /// dented door, a door card).
  String? _nameOf(CarPiece p) {
    var n = p.base ?? p.name;
    while (true) {
      for (var w = 0; w < 6; w++) {
        if (_charts.containsKey((n, w))) return n;
      }
      final at = n.lastIndexOf('.');
      if (at < 0) return null;
      n = n.substring(0, at);
    }
  }

  /// [p]'s corners that are of the inside, each its place (0..1 of the
  /// inside's half); null: a corner of the outside.
  List<(double, double)?> places(CarPiece p) {
    final m = p.mesh;
    final whole = isInsidePiece(p);
    if (!whole && !_panel(p)) return List.filled(m.vertexCount, null);
    final name = _nameOf(p);
    return [
      for (var i = 0; i < m.vertexCount; i++)
        () {
          final x = m.positions[i * 3] + p.position.x,
              y = m.positions[i * 3 + 1] + p.position.y,
              z = m.positions[i * 3 + 2] + p.position.z;
          final nx = m.normals[i * 3],
              ny = m.normals[i * 3 + 1],
              nz = m.normals[i * 3 + 2];
          if (!whole && !_inward(x, z, nx, nz)) return null;
          final way = _way(nx, ny, nz);
          final c = _charts[(name, way)];
          // (A way the piece as built has no face: the clear corner.)
          if (c == null) return (0.0, 0.0);
          final (a, b) = _across(way, x, y, z);
          return (
            c.u + (a.clamp(c.a0, c.a1) - c.a0) * _scale,
            c.v + (b.clamp(c.b0, c.b1) - c.b0) * _scale,
          );
        }(),
    ];
  }
}

/// How far ([dx], [dy]) (metres, fingers up) is from a hand's print:
/// under 0 on it.
double _hand(double dx, double dy) {
  double finger(double ax, double ay, double bx, double by, double r) {
    final ux = bx - ax, uy = by - ay;
    final t = (((dx - ax) * ux + (dy - ay) * uy) / (ux * ux + uy * uy)).clamp(
      0.0,
      1.0,
    );
    final ex = dx - ax - ux * t, ey = dy - ay - uy * t;
    return math.sqrt(ex * ex + ey * ey) - r;
  }

  final palm = math.sqrt(dx * dx + dy * dy * 0.8) - 0.042;
  var d = palm;
  // (The palm's print breaks from the fingers', as a real one does.)
  d = math.min(d, finger(-0.036, 0.058, -0.05, 0.105, 0.0095));
  d = math.min(d, finger(-0.013, 0.064, -0.017, 0.125, 0.0105));
  d = math.min(d, finger(0.013, 0.063, 0.018, 0.118, 0.0105));
  d = math.min(d, finger(0.036, 0.054, 0.051, 0.092, 0.009));
  d = math.min(d, finger(-0.05, -0.005, -0.082, 0.036, 0.0115));
  return d;
}

extension on BloodSource {
  /// The blood's tones on the inside at a point, a level each. [glass]:
  /// the inner side of a window.
  List<int> _bloodInside(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz, {
    bool glass = false,
  }) {
    final (vx, vy, vz) = _seat;
    final dx = x - vx, dy = y - vy, dz = z - vz;
    final near = math.exp(-(dx * dx + dy * dy + dz * dz) / 0.55);
    final got = _blood(
      x,
      y,
      z,
      nx,
      ny,
      nz,
      false,
      given: math.min(1.1, near * 1.15 + 0.16),
    );
    final tone = [got & 0xFF, got >> 8 & 0xFF, got >> 16 & 0xFF];
    // (The first level only by the seat.)
    if (near < 0.25) tone[0] = 0;
    if (!glass) {
      // Soaked in: pools on what is flat, runs down what is upright.
      final pool = ny > 0.55
          ? 0.7 * _n(x, y, z, 5, 121) + 0.3 * _n(x, y, z, 21, 122)
          : 0.45 * _n(x, y, z, 4, 121) + 0.55 * _n(x, y * 0.1, z, 34, 122);
      final much = [0.0, 0.30 * near + 0.05, 0.36 * near + 0.27];
      for (var l = 1; l < 3; l++) {
        final m = ny < -0.5 ? much[l] * 0.6 : much[l];
        if (tone[l] == 0 && pool < m) {
          tone[l] = pool < m - 0.10
              ? 3
              : pool < m - 0.04
              ? 2
              : 1;
        }
      }
    } else {
      // Hand prints: on the driver's window; soaked, on the other side's
      // and the windscreen too, and dragged down.
      final side = nz.abs() > 0.55;
      for (final (at, from) in [
        if (side && z * vz >= 0) (vx + 0.24, 1),
        if (side && z * vz < 0) (vx + 0.12, 2),
        if (!side && nx.abs() > 0.3 && x > vx) (vz * 0.35, 2),
      ]) {
        final a = side ? x - at : (z - at) * (vz < 0 ? 1 : -1);
        final h = y - (vy + 0.17);
        final on = _hand(a, h);
        final broken = _n(x, y, z, 70, 125);
        for (var l = from; l < 3; l++) {
          if (on < 0 && broken > 0.22) tone[l] = on < -0.006 ? 2 : 1;
          // (Dragged: each finger's streak, thinning.)
          if (l == 2 && tone[l] == 0 && h < 0.06 && h > -0.24) {
            final streak = _hand(a, math.max(h, 0.07));
            final heel = a.abs() < 0.035 && h < 0;
            if ((streak < 0 || heel) &&
                _n(a * 3, h * 0.2, 0, 60, 126) > 0.35 - h * 1.2) {
              tone[l] = 1;
            }
          }
        }
      }
    }
    return tone;
  }

  /// The mud's tones on the inside at a point, a level each. [seat]: a
  /// seat, that nobody stands on.
  List<int> _mudInside(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz, {
    bool seat = false,
  }) {
    final tone = [0, 0];
    final (vx, _, vz) = _seat;
    final h = y - _floorY;
    final grain = _n(x, y, z, 60, 75);
    final lump =
        0.5 * _n(x, y, z, 7, 131) +
        0.3 * _n(x, y, z, 19, 132) +
        0.2 * _n(x, y, z, 45, 133);
    if (!seat && ny > 0.55 && h < 0.16) {
      // The floor: thick where the feet go, by the doors.
      final feet = math.exp(
        -(math.pow(x - vx - 0.55, 2) / 0.12 +
            math.pow(z.abs() - vz.abs(), 2) / 0.05),
      );
      final e = [0.22 + 0.24 * feet, 0.36 + 0.24 * feet];
      for (var l = 0; l < 2; l++) {
        final over = e[l] - lump;
        if (over > 0) {
          tone[l] = over < 0.03
              ? 4
              : grain > 0.6
              ? 3
              : over > 0.14
              ? 1
              : 2;
        }
      }
      // Boot prints: a sole and a heel, ribbed.
      for (var i = 0; i < 10; i++) {
        final by = i < 6 ? (i.isEven ? 1.0 : -1.0) : 0.0;
        final px = i < 6
            ? vx + 0.35 + 0.13 * i * 0.6 + 0.06 * _h(i, 1, 0, 134)
            : vx - 0.25 * (i - 5) - 0.2;
        final pz = i < 6
            ? by * vz.abs() +
                  0.1 * (_h(i, 2, 0, 134) - 0.5) +
                  0.05 * (i % 3 - 1)
            : 0.16 * (i.isEven ? 1 : -1);
        final turn = (_h(i, 3, 0, 134) - 0.5) * 0.9;
        final ex = x - px, ez = z - pz;
        final a = ex * math.cos(turn) + ez * math.sin(turn);
        final b = -ex * math.sin(turn) + ez * math.cos(turn);
        final sole =
            math.pow((a - 0.045) / 0.095, 2) + math.pow(b / 0.048, 2) < 1;
        final heel =
            math.pow((a + 0.105) / 0.04, 2) + math.pow(b / 0.038, 2) < 1;
        if (!sole && !heel) continue;
        final rib = (a * 48).floor().isEven;
        if (!rib || grain < 0.24) continue;
        if (i < 5 && tone[0] == 0) tone[0] = 2;
        if (tone[1] == 0 || tone[1] == 4) tone[1] = 1;
      }
    } else {
      // Rubbed off climbing in: low on what is upright, and the edge of
      // the seat by the door.
      final low = math.exp(-math.max(0, h - 0.04) / 0.11);
      final edge = z.abs() > vz.abs() + 0.08 && h < 0.55 && x > vx - 0.05
          ? 0.3
          : 0.0;
      final e = math.max(seat ? 0.0 : 0.52 * low, edge);
      final smear =
          0.6 * _n(x * 0.5, y, z, 11, 135) + 0.4 * _n(x * 0.4, y, z, 40, 136);
      if (ny > -0.5 && smear < e) tone[1] = smear < e - 0.1 ? 2 : 4;
      if (ny > -0.5 && !seat && smear < 0.34 * low && h < 0.12) tone[0] = 3;
    }
    return tone;
  }
}
