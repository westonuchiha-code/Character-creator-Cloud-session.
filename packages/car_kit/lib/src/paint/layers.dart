part of 'blood.dart';

/// One strength or pattern of a [CarLayer].
class CarLayerLevel {
  const CarLayerLevel(this.id, this.label, this.note, {this.tinted = false});
  final String id, label, note;

  /// Its picture is whites and greys, coloured by the layer's
  /// [CarLayer.colour] (multiplied by it), so it can be any colour.
  final bool tinted;
}

/// Something that lies on or is shot into the outside of the car, on any
/// part and at any damage stage: a picture a level, all of them laid by
/// the one set of coordinates [BloodSource.uvs] gives.
class CarLayer {
  const CarLayer(
    this.id,
    this.label,
    this.levels, {
    this.texels = bloodTexels,
    this.inside = false,
    this.colour,
  });

  /// Its slot in a design (`CarDesign.parts`) and its name in the file
  /// (`extras.<id>`).
  final String id;
  final String label;

  /// Its levels, 'none' left out.
  final List<CarLayerLevel> levels;

  /// Its pictures' height (twice as wide: [bloodTexels]).
  final int texels;

  /// It is on the inside of the car (its windows' inner side too), not the
  /// outside.
  final bool inside;

  /// The colour channel its [CarLayerLevel.tinted] levels take.
  final String? colour;

  /// Which level [d] asks for (-1: none).
  int of(CarDesign d) => levels.indexWhere((l) => l.id == d.parts[id]);
}

/// Mud thrown up by the wheels.
const mudLayer = CarLayer('mud', 'Mud', [
  CarLayerLevel(
    'light',
    'Light',
    'Spray behind the wheels and along the sills',
  ),
  CarLayerLevel(
    'medium',
    'Medium',
    'Splatter halfway up the sides, the nose and the tail, the '
        'windscreen wiped',
  ),
  CarLayerLevel(
    'heavy',
    'Heavy',
    'The sides thick with it up to the windows, splats on the bonnet '
        'and the roof',
  ),
  CarLayerLevel(
    'caked',
    'Caked',
    'Mud over the whole car, the paint showing in patches, a wiped '
        'windscreen to see through',
  ),
]);

/// Paint thrown over the car (driven through a barrel of it, a bucket
/// emptied over one side). Under the blood, over the mud.
const splashLayer = CarLayer('paintSplash', 'Paint splatter', [
  CarLayerLevel(
    'splats',
    'A few splats',
    'Splats here and there on every side, running where they hit',
    tinted: true,
  ),
  CarLayerLevel(
    'barrel',
    'Through a barrel',
    'The nose, the bonnet and the windscreen drenched, blown back in '
        'strings along the roof and the sides, the screen wiped',
    tinted: true,
  ),
  CarLayerLevel(
    'left',
    'Down the left side',
    'A bucketful thrown over the left side, dripping down the doors',
    tinted: true,
  ),
  CarLayerLevel(
    'right',
    'Down the right side',
    'A bucketful thrown over the right side, dripping down the doors',
    tinted: true,
  ),
  CarLayerLevel(
    'colours',
    'A row of barrels',
    'Through several barrels, a different colour in each: pink, yellow, '
        'turquoise and orange run into each other',
  ),
  CarLayerLevel(
    'covered',
    'Covered',
    'Paint over nearly all of the car, every side, the screen wiped',
    tinted: true,
  ),
], colour: 'paintSplash');

/// Frost, ice and snow, lying where the weather leaves them. (The
/// windscreen: rimed from its edges in, iced right over, then wiped by the
/// blades in the snow.)
const snowLayer = CarLayer('snow', 'Frost and snow', [
  CarLayerLevel(
    'frost',
    'Frosted',
    'A cold morning: rime on the bonnet and the roof, frost creeping in '
        'from the edges of the glass',
  ),
  CarLayerLevel(
    'ice',
    'Iced over',
    'Ice right across the windscreen and the windows, the panels glazed '
        'and streaked with it',
  ),
  CarLayerLevel(
    'snow',
    'Snowed on',
    'Snow lying on everything that faces up, the windscreen wiped, spray '
        'frozen on the sills',
  ),
  CarLayerLevel(
    'deep',
    'Deep snow',
    'Snow thick on the top and blown up the sides, the windows packed, '
        'only the wipers\' sweep clear',
  ),
]);

/// Bullet holes: patterns, not strengths, each as its gun leaves them.
/// (Buckshot: nine pellets a shell, spread about an inch a yard. A burst:
/// an oval, thickest at its middle. A glancing shot: a long hole with a
/// crease leading into it.)
const bulletLayer = CarLayer('bullets', 'Bullet holes', [
  CarLayerLevel(
    'stray',
    'Stray shots',
    'A few single holes on each side, the nose and the tail',
  ),
  CarLayerLevel(
    'bursts',
    'Bursts',
    'Short bursts from an automatic: ovals of holes, thick at the '
        'middle where they run together',
  ),
  CarLayerLevel(
    'raked',
    'Raked',
    'A line of long, glancing holes along each side and across the nose '
        'and the tail',
  ),
  CarLayerLevel(
    'buckshot',
    'Buckshot',
    'Shotgun blasts: nine small holes each, from a tight ragged one '
        'close up to a wide spread',
  ),
  CarLayerLevel(
    'cannon',
    'Heavy gun',
    'A few great torn holes, the metal peeled back round them',
  ),
  CarLayerLevel(
    'riddled',
    'Riddled',
    'Holes all over: the sides, the glass, the bonnet, the roof, the '
        'nose and the tail',
  ),
], texels: 1024);

/// The blood as a layer like the others.
final bloodLayer = CarLayer('blood', 'Blood', [
  for (final l in BloodLevel.values.skip(1))
    CarLayerLevel(l.name, l.label, l.note),
]);

/// Every layer, the undermost first: mud, the paint on it, the blood on
/// them (the mud and the blood each the outside's and the inside's), the snow over them, the holes shot
/// through. (The order they are drawn in where two are on at once.)
final carLayers = <CarLayer>[
  mudLayer,
  mudInsideLayer,
  splashLayer,
  bloodLayer,
  bloodInsideLayer,
  snowLayer,
  bulletLayer,
];

/// [px], a [CarLayerLevel.tinted] level's picture, in [colour].
Uint32List tintLayer(Uint32List px, int colour) {
  final to = <int, int>{0: 0};
  int mul(int c, int at) =>
      ((c >> at & 0xFF) * (colour >> at & 0xFF) / 255).round() << at;
  final out = Uint32List(px.length);
  for (var i = 0; i < px.length; i++) {
    final c = px[i];
    out[i] = to[c] ??= 0xFF000000 | mul(c, 16) | mul(c, 8) | mul(c, 0);
  }
  return out;
}

/// [pages] (each a picture and its height) as one, the later over the
/// earlier: its texels and its height, the biggest one's.
(Uint32List, int) stackLayers(List<(Uint32List, int)> pages) {
  final n = pages.fold(1, (a, p) => math.max(a, p.$2));
  final out = Uint32List(2 * n * n);
  for (final (px, side) in pages) {
    final k = n ~/ side;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < 2 * n; x++) {
        final c = px[y ~/ k * 2 * side + x ~/ k];
        if (c != 0) out[y * 2 * n + x] = c;
      }
    }
  }
  return (out, n);
}

const _mudTones = [
  0,
  0xFF33241A, // wet, thick
  0xFF4A3424,
  0xFF5E4531,
  0xFF7A5E44, // dried, thin
];

const _snowTones = [
  0,
  0xFF8FA9BC, // clear ice, in shade
  0xFFB4CAD8, // ice
  0xFFD2E0E8, // rime, packed snow
  0xFFEAF1F4, // snow
  0xFFFCFEFF, // its lit crest, a crystal
];

// (Paint: its thick edge in shade, its body, its lit side, a gloss.)
const _paintTones = [0, 0xFFA9A9A9, 0xFFDADADA, 0xFFF0F0F0, 0xFFFFFFFF];

// (A row of barrels: each colour's four.)
const _barrels = [
  [0, 0xFFB01E62, 0xFFE83A8C, 0xFFF45CA4, 0xFFFFC4E0],
  [0, 0xFFC89A10, 0xFFF6CE2C, 0xFFFFDE58, 0xFFFFF6C0],
  [0, 0xFF128088, 0xFF22B4BA, 0xFF44CCD0, 0xFFC4F6F4],
  [0, 0xFFB8480E, 0xFFEC6C20, 0xFFF88A40, 0xFFFFD8B4],
];

const _hole = 0xFF0C0B0B, _bare = 0xFFC3C6CA, _dent = 0xFF53565A;
const _primer = 0xFF8D9095, _torn = 0xFF5F6267;
const _glassHole = 0xFF14181B, _crushed = 0xFFE6F0F4, _crack = 0xFFC4D3DA;

/// A shot: where it lands on the side it is fired at (metres, the side's
/// two ways), how big its hole is and how many times longer than high (a
/// glancing one).
typedef _Shot = (double, double, double, double);

extension on BloodSource {
  /// Mud's tone at a point, a level each (0: none).
  List<int> _mud(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    bool screen,
  ) {
    final up = ((y - _y0) / (_y1 - _y0)).clamp(0.0, 1.0);
    final fx = ((x - _x0) / (_x1 - _x0)).clamp(0.0, 1.0);
    // Low on the car, thinning with height.
    var e = math.pow(1 - up, 1.6).toDouble() * 0.8;
    // Thrown back and up behind each wheel.
    for (final (wx, wy, wz, r, much) in _wheels) {
      if (z * wz < 0) continue;
      final dx = x - wx, dy = y - wy;
      final d = math.sqrt(dx * dx + dy * dy);
      final back = 0.72 - 0.28 * (dx / (r * 1.6)).clamp(-1.0, 1.0);
      final w = (1.0 - (d - r) / (r * 4.5)).clamp(0.0, 1.0) * back;
      e = math.max(e, w * (0.75 + 0.25 * much));
    }
    // Up the tail, in the car's own wake.
    if (nx < -0.35) e = math.max(e, 0.95 - 0.7 * up);
    if (ny < -0.5) e = math.max(e, 0.95);
    if (ny > 0.55) e *= 0.55 + 0.25 * fx;
    if (screen) e = math.max(e, 0.42);
    // (Running down an upright face: the edge drawn into strings.)
    final upright = ny.abs() < 0.55;
    final run = upright ? 0.10 * _n(x, 0.5, z, 34, 71) : 0.0;
    final yy = y + run;
    // (Drawn out along the car: it is thrown backward.)
    final lump =
        0.5 * _n(x * 0.6, yy, z, 4.5, 72) +
        0.3 * _n(x * 0.7, yy, z, 13, 73) +
        0.2 * _n(x, yy, z, 38, 74);
    final grain = _n(x, y, z, 60, 75);
    // (Where it has dried paler, in broad patches and along their edges.)
    final dry = _n(x, y, z, 3.1, 76) + 0.35 * (_n(x, yy, z, 17, 77) - 0.5);
    final tone = [0, 0, 0, 0];
    const gain = [0.5, 0.78, 1.12];
    for (var l = 0; l < 4; l++) {
      final g = l < 3 ? e * gain[l] : math.max(e * 1.2, 0.74);
      final over = g * 0.8 + 0.06 - lump;
      if (over <= 0) continue;
      tone[l] = over < 0.03
          ? 4
          : over < 0.10
          ? 3
          : dry > 0.6
          ? (grain > 0.55 ? 4 : 3)
          : dry < 0.36
          ? (grain > 0.6 ? 2 : 1)
          : grain > 0.66
          ? 3
          : 2;
    }
    // Flecks and clots past its edge.
    for (final (cell, r0, r1, much, k) in const [
      (0.045, 0.006, 0.013, 0.8, 81),
      (0.15, 0.02, 0.05, 0.8, 86),
    ]) {
      final bx = (x / cell - 0.5).floor(),
          by = (y / cell - 0.5).floor(),
          bz = (z / cell - 0.5).floor();
      for (var i = 0; i < 8; i++) {
        final cx = bx + (i & 1), cy = by + (i >> 1 & 1), cz = bz + (i >> 2);
        final h = _h(cx, cy, cz, k);
        if (h >= math.max(e * 1.2, 0.3) * much) continue;
        final r = r0 + (r1 - r0) * _h(cx, cy, cz, k + 1);
        final ox = (cx + 0.3 + 0.4 * _h(cx, cy, cz, k + 2)) * cell - x,
            oy = (cy + 0.3 + 0.4 * _h(cx, cy, cz, k + 3)) * cell - y,
            oz = (cz + 0.3 + 0.4 * _h(cx, cy, cz, k + 4)) * cell - z;
        final d = math.sqrt(ox * ox + oy * oy + oz * oz);
        if (d > r * (0.7 + 0.6 * grain)) continue;
        for (var l = 0; l < 4; l++) {
          final g = l < 3 ? e * gain[l] : math.max(e * 1.2, 0.5);
          if (tone[l] == 0 && h < g * much) tone[l] = d < r * 0.6 ? 2 : 3;
        }
      }
    }
    // The wipers' sweep, from the medium level.
    if (screen) {
      final (wiped, ridge, arc) = _sweep(x, y, z);
      for (var l = 1; l < 4; l++) {
        if (wiped) {
          tone[l] = _n(arc * 55, 0.5, z * 1.5, 1, 91) > 0.74 ? 4 : 0;
        } else if (ridge) {
          tone[l] = 2;
        }
      }
    }
    return tone;
  }

  /// The paint's colour at a point, a level each of [splashLayer].
  List<int> _splash(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    bool screen,
  ) {
    final fx = ((x - _x0) / (_x1 - _x0)).clamp(0.0, 1.0);
    final up = ((y - _y0) / (_y1 - _y0)).clamp(0.0, 1.0);
    final top = ny > 0.55, under = ny < -0.5;
    final upright = !top && !under;
    // How much of it lands here, a level each.
    final front = under
        ? 0.0
        : nx > 0.35
        ? (screen ? 0.92 : 0.96 - 0.12 * up)
        : nx < -0.35
        ? 0.02
        : top
        ? 0.05 + 0.92 * math.pow(fx, 1.9)
        : 0.03 + 0.85 * math.pow(fx, 2.8);
    double thrown(double side) {
      if (under) return 0;
      final s = z * side / _z1;
      if (upright && nz * side > 0.4) {
        // (Thickest at the doors, high up; less at the two ends.)
        final off = (fx - 0.47).abs() * 2;
        return (0.58 + 0.72 * up) * (1 - 0.95 * off * off);
      }
      if (upright && nz * side < -0.4) return 0;
      return math.max(
        0,
        (0.95 * s - 0.9 * (fx - 0.47).abs()) * (screen ? 0.6 : 1),
      );
    }

    final much = [
      under ? 0.08 : 0.36,
      front,
      thrown(-1),
      thrown(1),
      math.max(front * 1.05, under ? 0.0 : 0.13),
      under ? 0.55 : 0.88,
    ];
    if (much.every((m) => m <= 0.01)) return const [0, 0, 0, 0, 0, 0];

    // Sheets of it: the edge drawn out down an upright panel, back along
    // a top or a side near the front (the car was moving).
    final fall = _n(x * 1.0, y * 0.10, z * 1.0, 21, 151);
    final blown = _n(x * 0.09, y, z, 24, 152);
    final lump = 0.6 * _n(x, y, z, 4.2, 153) + 0.4 * _n(x, y, z, 11, 154);
    double sheet(int l) {
      final streak = l == 2 || l == 3 || l == 5
          ? (upright ? fall : blown)
          : (upright && nx.abs() > 0.35 ? fall : blown);
      return much[l] - 0.24 - 0.55 * lump - 0.6 * (streak - 0.12);
    }

    // Splats: a round middle with arms out from it, drops past them, and
    // runs down from the big ones. (How deep inside one: 0 at its edge.)
    final depth = [for (var l = 0; l < 6; l++) sheet(l) * 0.22];
    final which = List.filled(6, -1);
    void lay(int l, double d, int c) {
      if (d > depth[l]) {
        depth[l] = d;
        which[l] = c;
      }
    }

    for (final (cell, r0, r1, often, k) in const [
      (0.36, 0.06, 0.15, 0.85, 160),
      (0.15, 0.018, 0.045, 0.75, 170),
      (0.055, 0.005, 0.013, 0.60, 180),
    ]) {
      final bx = (x / cell - 0.5).floor(),
          by = (y / cell - 0.5).floor(),
          bz = (z / cell - 0.5).floor();
      final high = k == 160 && upright ? 3 : 2;
      for (var ix = 0; ix < 2; ix++) {
        for (var iy = 0; iy < high; iy++) {
          for (var iz = 0; iz < 2; iz++) {
            final cx = bx + ix, cy = by + iy, cz = bz + iz;
            final h = _h(cx, cy, cz, k);
            if (h >= often) continue;
            final r = r0 + (r1 - r0) * _h(cx, cy, cz, k + 1);
            final ox = x - (cx + 0.3 + 0.4 * _h(cx, cy, cz, k + 2)) * cell,
                oy = y - (cy + 0.3 + 0.4 * _h(cx, cy, cz, k + 3)) * cell,
                oz = z - (cz + 0.3 + 0.4 * _h(cx, cy, cz, k + 4)) * cell;
            final colour = (_h(cx, cy, cz, k + 5) * 4).floor();
            final d = math.sqrt(ox * ox + oy * oy + oz * oz);
            // (Arms: its reach by the way out from its middle.)
            var in_ = -1.0;
            if (d < r * 2.2) {
              final e = math.max(d, 1e-4);
              final arm = _n(
                ox / e * 2.6 + cx * 7,
                oy / e * 2.6 + cy * 7,
                oz / e * 2.6 + cz * 7,
                1,
                k + 6,
              );
              final reach = k == 180
                  ? r
                  : r * (0.62 + 1.5 * math.pow(arm, 2.4));
              in_ = reach - d;
            }
            if (k == 160 && upright && in_ <= 0 && oy < 0) {
              // (Runs, a bead at each one's end.)
              final side = nz.abs() > nx.abs() ? ox : oz;
              final away = (ox * nx + oy * ny + oz * nz).abs();
              if (away < 0.07) {
                for (var j = 0; j < 3; j++) {
                  final at = (_h(cx, cy, cz, k + 11 + j) - 0.5) * r * 1.3;
                  final long =
                      r * 0.5 + 0.06 + 0.26 * _h(cx, cy, cz, k + 14 + j);
                  final wide = 0.006 + (oy < 0.03 - long ? 0.004 : 0.0);
                  if (oy > -long) {
                    in_ = math.max(in_, wide - (side - at).abs());
                  }
                }
              }
            }
            if (in_ <= 0) continue;
            for (var l = 0; l < 6; l++) {
              if (h < often * math.min(1.0, much[l] * 1.25)) {
                lay(l, in_, colour);
              }
            }
          }
        }
      }
    }

    // Its light: a thick edge in shade, the body, lit where it is
    // proudest, a gloss here and there.
    final shine = _n(x, y, z, 19, 190);
    final out = List.filled(6, 0);
    for (var l = 0; l < 6; l++) {
      final d = depth[l];
      if (d <= 0) continue;
      final tone = d < 0.0045
          ? 1
          : shine > 0.83 && d > 0.014
          ? 4
          : shine > 0.62 && d > 0.010
          ? 3
          : 2;
      if (l == 4) {
        var c = which[l];
        if (c < 0) {
          // (Side by side across the car, run into each other.)
          final at =
              2.2 * (z / _z1 + 1) +
              2.4 * (_n(x * 0.6, y, z, 2.6, 192) - 0.5) +
              1.1 * ((upright ? fall : blown) - 0.5);
          c = at.floor() % 4;
        }
        out[l] = _barrels[c][tone];
      } else {
        out[l] = _paintTones[tone];
      }
    }
    if (screen) {
      final (wiped, ridge, arc) = _sweep(x, y, z);
      for (final l in const [1, 4, 5]) {
        if (wiped) {
          // (Thin arcs of it left behind the blades.)
          if (_n(arc * 55, 0.5, z * 1.5, 1, 197) < 0.72) out[l] = 0;
        } else if (ridge && out[l] == 0) {
          out[l] = l == 4 ? _barrels[(z > 0 ? 1 : 0)][2] : _paintTones[2];
        }
      }
    }
    return out;
  }

  /// The snow's tone at a point, a level each (0: none). [kind]: what the
  /// face is, as [_seen] tells it.
  List<int> _snow(
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    int kind,
  ) {
    final up = ((y - _y0) / (_y1 - _y0)).clamp(0.0, 1.0);
    final glass = kind == 2 || kind == 3, wheel = kind == 4;
    final tone = [0, 0, 0, 0];
    // (Nothing falls on the underside; spray only.)
    final under = ny < -0.5;
    final broad = _n(x, y, z, 2.3, 131), lump = _n(x, y, z, 7, 132);
    final grain = _n(x, y, z, 42, 133);
    // (A texel's own chance: rime is a scatter of crystals.)
    final spark = _h(
      (x * 130).floor(),
      (y * 130).floor(),
      (z * 130).floor(),
      134,
    );
    // Needles: thin ridges, each patch of them lying its own way.
    double needle(double f, int k) {
      final way = 2 * math.pi * _n(x, y, z, 5, k);
      final a = nz.abs() > 0.55 ? x : z;
      final b = ny.abs() > 0.8 ? x : y;
      final t = a * math.cos(way) + b * math.sin(way);
      final l = b * math.cos(way) - a * math.sin(way);
      return 1 - 2 * (_n(t * f, l * f * 0.16, 0.5, 1, k + 1) - 0.5).abs();
    }

    final fern = math.max(needle(60, 135), needle(95, 138));

    // Frost: how much of it, 0..1.
    double rime;
    if (kind == 2 && _screen != null) {
      final (sx0, sx1, sy0, sy1, sz0, sz1) = _screen!;
      final h = ((y - sy0) / math.max(sy1 - sy0, 1e-3)).clamp(0.0, 1.0);
      final w = ((z - sz0) / math.max(sz1 - sz0, 1e-3)).clamp(0.0, 1.0);
      final edge = math.min(math.min(h, 1 - h) * 0.6, math.min(w, 1 - w));
      rime = 1.05 - edge * 5.5 + 0.5 * (lump - 0.5);
    } else if (glass) {
      rime = 0.45 + 1.1 * (broad - 0.5) + 0.5 * (lump - 0.5);
    } else if (under || wheel) {
      rime = wheel ? 0.12 : 0;
    } else {
      rime = (ny > 0.55 ? 0.62 : 0.10 + 0.22 * up) + 0.5 * (broad - 0.5);
    }
    if (glass) {
      if (rime > 0.85 || (rime > 0.1 && fern > 1.18 - 0.42 * rime)) {
        tone[0] = fern > 0.93 ? 5 : (grain > 0.5 ? 4 : 3);
      }
    } else {
      // (In clusters, a few crystals loose between them.)
      final fine = 0.62 * grain + 0.38 * spark;
      if (fine < 0.12 + 0.52 * rime) {
        tone[0] = spark < 0.12 ? 5 : (fine < 0.26 ? 4 : 3);
      }
    }

    // Ice: over the glass altogether, in sheets and runs on the panels.
    if (glass) {
      tone[1] = fern > 0.95
          ? 5
          : lump + 0.4 * grain > 0.86
          ? 4
          : lump + 0.4 * grain > 0.52
          ? 3
          : 2;
      // (Clearer patches, never a hole through.)
      if (broad < 0.33 && fern < 0.8) tone[1] = 1;
    } else if (!under) {
      final double sheet;
      if (wheel) {
        sheet = 0.45 * lump + 0.25 * grain;
      } else if (ny > 0.55) {
        sheet = 0.55 * broad + 0.45 * lump + 0.22;
      } else {
        // (Run down an upright panel from its top edge.)
        final run = _n(x, y * 0.07, z, 26, 141);
        sheet = 0.34 * broad + 0.66 * run + 0.10 * up;
      }
      if (sheet > 0.5) {
        tone[1] = fern > 0.95
            ? 5
            : sheet > 0.74
            ? 3
            : sheet > 0.6
            ? 2
            : 1;
      } else if (spark < rime * 0.6) {
        tone[1] = 3;
      }
    }

    // Snow: on what faces up, drifted up the rest, thrown up round the
    // wheels and along the sills and frozen there.
    var spray = 0.0;
    if (!glass) {
      spray = math.pow(1 - up, 2.2).toDouble() * 0.55;
      for (final (wx, wy, wz, r, _) in _wheels) {
        if (z * wz < 0) continue;
        final dx = x - wx, dy = y - wy;
        final d = math.sqrt(dx * dx + dy * dy);
        spray = math.max(spray, 0.75 * (1 - (d - r) / (r * 2.2)).clamp(0, 1));
      }
      if (under) spray *= 0.55;
      // (Packed into a wheel here and there; it turns, so no way is up.)
      if (wheel) spray = 0.52;
    }
    // (Lying: a slope sheds it, a flat holds it.)
    final lie = wheel ? 0.0 : ((ny - 0.28) / 0.45).clamp(0.0, 1.0).toDouble();
    final soft = 0.5 * broad + 0.35 * lump + 0.15 * grain;
    for (final (l, much, drift) in const [(2, 0.72, 0.10), (3, 1.15, 0.46)]) {
      var e = math.max(lie * much, spray * (l == 2 ? 0.8 : 1.05));
      if (!wheel && !under) {
        e = math.max(e, drift * (0.55 + 0.75 * up));
        if (glass) e = math.max(e, l == 2 ? 0.34 : 0.72);
      }
      final over = e - soft;
      if (over > 0) {
        tone[l] = over < 0.035
            ? 2
            : over < 0.09
            ? 3
            : grain > 0.72 || (lie > 0.5 && lump > 0.62)
            ? 5
            : lump < 0.3
            ? 3
            : 4;
      } else if (glass && fern > 0.9 && over > -0.3) {
        tone[l] = 3;
      }
    }
    if (kind == 2) {
      final (wiped, ridge, arc) = _sweep(x, y, z);
      for (var l = 2; l < 4; l++) {
        if (wiped) {
          tone[l] = _n(arc * 55, 0.5, z * 1.5, 1, 142) > 0.78 ? 2 : 0;
        } else if (ridge) {
          tone[l] = 5;
        }
      }
    }
    return tone;
  }

  /// A pattern's shots at a side [long] and [high] metres across ([k]
  /// sets the sides apart; [flank]: one of the car's long sides).
  List<_Shot> _shots(int level, int k, double long, double high, bool flank) {
    double h(int i, int j) => _h(i, k, j, 101 + level);
    // (Thick at the middle, thinning out: about -1..1.)
    double mid(int i, int j) =>
        (h(i, j) + h(i, j + 1) + h(i, j + 2)) * 2 / 3 - 1;
    const r = 0.013, pellet = 0.0075;
    final some = flank ? 3 : 2;
    return switch (level) {
      // (A few, well apart: a share of the side each.)
      0 => [
        for (var i = 0; i < some + 2; i++)
          (
            long * (i + 0.15 + 0.7 * h(i, 1)) / (some + 2),
            high * (0.3 + 0.55 * h(i, 2)),
            r,
            1,
          ),
      ],
      1 => [
        for (var c = 0; c < some; c++)
          for (var i = 0; i < 9; i++)
            (
              long * (c + 0.25 + 0.5 * h(c, 5)) / some +
                  0.17 * mid(i, 10 + 6 * c),
              high * (0.4 + 0.35 * h(c, 6)) + 0.24 * mid(i, 13 + 6 * c),
              r,
              1,
            ),
      ],
      2 => () {
        final n = (long / 0.19).round();
        final from = 0.42 + 0.12 * h(0, 3), climb = 0.22 * (h(0, 4) - 0.3);
        return [
          for (var i = 0; i < n; i++)
            (
              long * (i + 0.3 + 0.4 * h(i, 1)) / n,
              high * (from + climb * i / n) + 0.06 * (h(i, 2) - 0.5),
              r,
              1.5 + h(i, 7),
            ),
        ];
      }(),
      3 => [
        for (var c = 0; c < some; c++)
          for (var i = 0; i < 9; i++)
            () {
              // (Even over the round it spreads to: close up a hand
              // across, further off a forearm.)
              final a = 2 * math.pi * (i + h(i, 10 + c)) / 9;
              final d =
                  const [0.035, 0.19, 0.11][(c + k) % 3] *
                  math.sqrt(0.08 + 0.92 * h(i, 20 + c));
              return (
                long * (c + 0.3 + 0.4 * h(c, 5)) / some + d * math.cos(a),
                high * (0.4 + 0.35 * h(c, 6)) + d * math.sin(a),
                pellet,
                1.0,
              );
            }(),
      ],
      4 => [
        for (var i = 0; i < some; i++)
          (
            long * (i + 0.25 + 0.5 * h(i, 1)) / some,
            high * (0.4 + 0.35 * h(i, 2)),
            0.032,
            1,
          ),
      ],
      _ => [
        for (var i = 0; i < (long * high * 12).round(); i++)
          (
            long * h(i, 1),
            high * (0.15 + 0.85 * h(i, 2)),
            r * (0.8 + 0.4 * h(i, 3)),
            h(i, 4) > 0.8 ? 1.8 : 1,
          ),
      ],
    };
  }

  /// Every side's shots, a pattern each: the two flanks, the nose, the
  /// tail, the top.
  List<List<List<_Shot>>> _allShots() {
    final long = _x1 - _x0, high = _y1 - _y0, wide = 2 * _z1;
    return [
      for (var l = 0; l < bulletLayer.levels.length; l++)
        [
          _shots(l, 1, long, high, true),
          _shots(l, 2, long, high, true),
          _shots(l, 3, wide, high, false),
          _shots(l, 4, wide, high, false),
          _shots(l, 5, long, wide, true),
        ],
    ];
  }

  /// The hole's colour at a point for one pattern's [shots] (0: none).
  int _bullet(
    List<List<_Shot>> shots,
    double x,
    double y,
    double z,
    double nx,
    double ny,
    double nz,
    bool glass,
  ) {
    // (The side a face is hit from, and the way across it: lengths are
    // the face's own, so a hole is round on a sloped one.)
    final int side;
    final double u, v, su, sv;
    if (nz.abs() > 0.55) {
      side = nz > 0 ? 0 : 1;
      (u, v, su, sv) = (x - _x0, y - _y0, 1, 1 / nz.abs());
    } else if (nx.abs() > 0.35) {
      side = nx > 0 ? 2 : 3;
      (u, v, su, sv) = (z + _z1, y - _y0, 1, 1 / nx.abs());
    } else if (ny > 0.55) {
      side = 4;
      (u, v, su, sv) = (x - _x0, z + _z1, 1 / ny, 1);
    } else {
      return 0;
    }
    // (Where holes run together the deepest shows: the hole itself, then
    // its lip, then the torn metal or the crushed glass, then cracks.)
    var got = 0, deep = 0;
    void put(int c, int d) {
      if (d > deep) {
        deep = d;
        got = c;
      }
    }

    for (final (i, (a, b, r, long)) in shots[side].indexed) {
      final dx = (u - a) * su / long, dy = (v - b) * sv;
      if (dx.abs() > r * 13 || dy.abs() > r * 13) continue;
      final d = math.sqrt(dx * dx + dy * dy);
      final turn = math.atan2(dy, dx) / (2 * math.pi) + 0.5;
      // (A ragged edge.)
      final edge = r * (0.88 + 0.3 * _n(turn * 9, 0.5, i * 1.0, 1, 110));
      if (d < edge) {
        put(glass ? _glassHole : _hole, 5);
        continue;
      }
      if (glass) {
        if (d < r * (1.7 + 0.8 * _n(turn * 14, 0.5, i * 1.0, 1, 111))) {
          put(_crushed, 3);
          continue;
        }
        // (Cracks out from it, each its own length, and rings between.)
        const spokes = 9;
        final s = (turn * spokes).floor();
        final off =
            (turn * spokes - s - 0.3 - 0.4 * _h(i, s, side, 112)) *
            2 *
            math.pi /
            spokes *
            d;
        final reach = r * (4 + 8 * _h(i, s, side, 113));
        if (off.abs() < 0.0032 && d < reach) put(_crack, 1);
        final ring = r * (3.2 + 1.2 * _h(i, s, side, 114));
        if ((d - ring).abs() < 0.0028 && _h(i, s, side, 115) > 0.4) {
          put(_crack, 1);
        }
        continue;
      }
      // Metal: the lip pressed in, lit from above on its far side; the
      // paint and metal torn back round it in points.
      if (d < edge + math.max(0.006, r * 0.45)) {
        put(dy < r * 0.25 ? _bare : _dent, 4);
        continue;
      }
      final points = 7 + (4 * _h(i, side, 0, 116)).floor();
      final at = turn * points, p = at.floor();
      final tip = 1 - 2 * (at - p - 0.5).abs();
      // (Some torn far, some hardly.)
      final far = r * (1.6 + 0.35 + 1.9 * _h(i, p, side, 117) * tip);
      if (d < far) {
        put(d > far - 0.005 ? _torn : _primer, 2);
        continue;
      }
      // (The crease a glancing one makes on its way in.)
      if (long > 1.3 && dx < 0 && dx > -r * 4 && dy.abs() < r * 0.28) {
        put(_primer, 1);
      }
    }
    return got;
  }
}
