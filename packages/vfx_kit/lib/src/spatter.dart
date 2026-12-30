// Blood spatter textures, drawn in code: stains for floors, walls,
// objects, vehicles and characters, in any blood colour (red, green,
// blue, yellow built in), fresh or dried (EXPORTS.md, Effects: Blood
// spatter). The recipes are in spatter_library.dart.
//
// A spatter is painted once as a small map of tones (clear, haze, thin,
// body, deep, shine, outline); a colour is a set of those tones, so
// green blood is green in its darks and its highlights, not red turned.
import 'dart:math' as math;
import 'dart:typed_data';

import 'render.dart';

part 'mud_splat.dart';
part 'paint_library.dart';
part 'paint_splat.dart';
part 'body_blood.dart';
part 'shoe_print.dart';
part 'spatter_library.dart';
part 'spatter_scenes.dart';

/// The kinds of spatter.
enum SpatterGroup {
  mist('Fine mist'),
  drops('Droplets'),
  castOff('Cast-off arcs'),
  impact('Impact bursts'),
  spray('Directional sprays'),
  splat('Thick splats'),
  pool('Pools'),
  run('Drips and runs'),
  smear('Smears'),
  drag('Drag marks'),
  print('Hand and foot prints'),
  wipe('Wipes'),
  dried('Dried and flaking'),
  edge('Corners and edges'),
  toon('Cartoon'),
  scene('On buildings and pavements');

  const SpatterGroup(this.label);
  final String label;
}

/// A texel's tone.
abstract final class SpatterTone {
  static const clear = 0, haze = 1, thin = 2, body = 3, deep = 4;
  static const shine = 5, outline = 6;

  /// Blood lying thin on skin, what is under it showing through.
  static const film = 7;
  static const names = [
    'clear',
    'haze',
    'thin',
    'body',
    'deep',
    'shine',
    'outline',
    'film',
  ];

  /// Each tone's grey in the tintable picture (and its alpha).
  static const grey = [0, 236, 236, 190, 140, 255, 40, 200];
  static const alpha = [0, 110, 255, 255, 255, 255, 255, 185];
}

/// A blood colour: its tones wet and dried, and the cartoon set's.
class BloodTones {
  const BloodTones({
    required this.name,
    required this.thin,
    required this.body,
    required this.deep,
    required this.shine,
    required this.outline,
    required this.driedThin,
    required this.driedBody,
    required this.driedDeep,
    required this.toon,
    required this.toonShade,
    required this.toonShine,
  });

  /// A colour of blood from one colour ([rgb]: its body, 0xRRGGBB): the
  /// thin, deep and shine tones and the dried ones worked out from it.
  factory BloodTones.from(int rgb, {String name = 'custom'}) {
    final r = (rgb >> 16) & 0xFF, g = (rgb >> 8) & 0xFF, b = rgb & 0xFF;
    int mix(double k, double white, [double grey = 0]) {
      final l = (r * 0.3 + g * 0.59 + b * 0.11) * k;
      int c(int v) =>
          ((v * k * (1 - grey) + l * grey) * (1 - white) + 255 * white)
              .round()
              .clamp(0, 255);
      return (c(r) << 16) | (c(g) << 8) | c(b);
    }

    return BloodTones(
      name: name,
      thin: mix(1.22, 0.04),
      body: mix(1, 0),
      deep: mix(0.62, 0),
      shine: mix(1.25, 0.42),
      outline: mix(0.2, 0),
      driedThin: mix(0.74, 0, 0.45),
      driedBody: mix(0.58, 0, 0.4),
      driedDeep: mix(0.38, 0, 0.35),
      toon: mix(1.5, 0.04),
      toonShade: mix(1.02, 0),
      toonShine: mix(1.5, 0.6),
    );
  }

  final String name;

  /// 0xRRGGBB each.
  final int thin, body, deep, shine, outline;
  final int driedThin, driedBody, driedDeep;
  final int toon, toonShade, toonShine;

  /// The colour to multiply the tintable picture by for this blood.
  int get tint => shine;

  Map<String, Object?> toJson() => {
    'tint': _hex(tint),
    'fresh': {
      'haze': _hex(thin),
      'thin': _hex(thin),
      'body': _hex(body),
      'deep': _hex(deep),
      'shine': _hex(shine),
      'outline': _hex(outline),
    },
    'dried': {
      'thin': _hex(driedDeep),
      'body': _hex(driedBody),
      'deep': _hex(driedDeep),
      'shine': _hex(driedThin),
      'outline': _hex(outline),
    },
    'cartoon': {
      'body': _hex(toon),
      'deep': _hex(toonShade),
      'shine': _hex(toonShine),
      'outline': _hex(outline),
    },
  };
}

String _hex(int rgb) =>
    '#${(rgb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// Red blood.
const bloodRed = BloodTones(
  name: 'red',
  thin: 0xA4161C,
  body: 0x800A10,
  deep: 0x4E0408,
  shine: 0xDC564E,
  outline: 0x1E0204,
  driedThin: 0x6A2A1C,
  driedBody: 0x4C140E,
  driedDeep: 0x300A08,
  toon: 0xDC141E,
  toonShade: 0x9A0A16,
  toonShine: 0xFF9A90,
);

/// Green blood (aliens, bugs, slime).
const bloodGreen = BloodTones(
  name: 'green',
  thin: 0x66C022,
  body: 0x3C9812,
  deep: 0x1C5A0A,
  shine: 0xCCF680,
  outline: 0x0A2604,
  driedThin: 0x6E8A3A,
  driedBody: 0x41621A,
  driedDeep: 0x26420E,
  toon: 0x58DC1E,
  toonShade: 0x2E9A10,
  toonShine: 0xD8FF9A,
);

/// Blue blood (machines' coolant, sea things, nobles).
const bloodBlue = BloodTones(
  name: 'blue',
  thin: 0x2E6EDA,
  body: 0x1848B8,
  deep: 0x0C2A7A,
  shine: 0xA0D2FF,
  outline: 0x04103A,
  driedThin: 0x46649C,
  driedBody: 0x223A70,
  driedDeep: 0x142650,
  toon: 0x2A7CFF,
  toonShade: 0x1448C0,
  toonShine: 0xB4E0FF,
);

/// Yellow blood (ichor, insects, acid).
const bloodYellow = BloodTones(
  name: 'yellow',
  thin: 0xF0C828,
  body: 0xD8A20C,
  deep: 0x9A6806,
  shine: 0xFFF6A8,
  outline: 0x3A2602,
  driedThin: 0xBE9C3C,
  driedBody: 0x927018,
  driedDeep: 0x6A4E0E,
  toon: 0xFFD21E,
  toonShade: 0xD89208,
  toonShine: 0xFFFAC0,
);

/// The built-in blood colours, by name.
const bloodColours = [bloodRed, bloodGreen, bloodBlue, bloodYellow];

/// The colour named [name] (red if there is none).
BloodTones bloodColour(String name) =>
    bloodColours.firstWhere((c) => c.name == name, orElse: () => bloodRed);

/// One spatter texture.
class Spatter {
  Spatter._(
    this.id,
    this.group,
    this.label,
    this.surfaces,
    this._paint, {
    this.width = 64,
    this.height = 64,
    this.soft = false,
    this.toon = false,
    this.lay = 'anywhere',
    this.across,
  });

  /// Its number in the library (1 up), for sheets and talk.
  int get number => spatterLibrary.indexOf(this) + 1;

  /// `mist_fine`, `print_hand`...
  final String id;
  final SpatterGroup group;
  final String label;

  /// What it is made for: `floor`, `wall`, `object`, `vehicle`,
  /// `character`.
  final List<String> surfaces;
  final int width, height;

  /// How wide the whole picture is in the world, in metres (the `scene`
  /// ones; null: a game sizes it).
  final double? across;

  /// Soft edged (a faint see-through haze round it; otherwise every
  /// texel is solid or clear).
  final bool soft;

  /// Of the cartoon set (outlined, flat colour).
  final bool toon;

  /// How it is laid: `anywhere` (turn it as you like), `upright` (its top
  /// is up: runs fall down the picture), `top edge`, `bottom edge`,
  /// `corner` (it sits against that side of the picture), `along x` (its
  /// travel is left to right).
  final String lay;

  final void Function(_Pad p) _paint;
  Uint8List? _map;

  /// Its tones ([SpatterTone]), [width] x [height], row by row.
  Uint8List get tones => _map ??= _tonesOf(this);

  /// How much of it is not clear, 0..1.
  double get cover {
    var n = 0;
    for (final t in tones) {
      if (t != 0) n++;
    }
    return n / tones.length;
  }

  Map<String, Object?> toJson() => {
    'number': number,
    'id': id,
    'group': group.name,
    'label': label,
    'surfaces': surfaces,
    'size': [width, height],
    if (across case final a?)
      'metres': [a, double.parse((a * height / width).toStringAsFixed(3))],
    'edge': soft ? 'soft' : 'hard',
    'style': toon ? 'cartoon' : 'gory',
    'lay': lay,
    'cover': double.parse(cover.toStringAsFixed(3)),
  };
}

/// [s] in the colour [c], wet or [dried].
FxImage renderSpatter(Spatter s, BloodTones c, {bool dried = false}) {
  final img = FxImage(s.width, s.height);
  final t = s.tones;
  final List<int> rgb;
  if (s.toon) {
    rgb = [
      0,
      c.toon,
      c.toon,
      c.toon,
      c.toonShade,
      c.toonShine,
      c.outline,
      c.toon,
    ];
  } else if (dried) {
    // (Dried: its rim dark, no shine, no haze.)
    rgb = [
      0, c.driedThin, c.driedDeep, c.driedBody, c.driedDeep, c.driedThin, //
      c.outline, c.driedBody,
    ];
  } else {
    rgb = [0, c.thin, c.thin, c.body, c.deep, c.shine, c.outline, c.body];
  }
  for (var i = 0; i < t.length; i++) {
    final tone = t[i];
    if (tone == 0 || (dried && s.soft && !s.toon && tone == SpatterTone.haze)) {
      continue;
    }
    final v = rgb[tone];
    img.rgba
      ..[i * 4] = (v >> 16) & 0xFF
      ..[i * 4 + 1] = (v >> 8) & 0xFF
      ..[i * 4 + 2] = v & 0xFF
      ..[i * 4 + 3] = SpatterTone.alpha[tone];
  }
  return img;
}

/// [s] as a grey picture to tint: multiply it by a colour
/// ([BloodTones.tint]), or swap each grey ([SpatterTone.grey]) for a
/// tone of the colour.
FxImage spatterTint(Spatter s) {
  final img = FxImage(s.width, s.height);
  final t = s.tones;
  for (var i = 0; i < t.length; i++) {
    final tone = t[i];
    if (tone == 0) continue;
    final g = SpatterTone.grey[tone];
    img.rgba
      ..[i * 4] = g
      ..[i * 4 + 1] = g
      ..[i * 4 + 2] = g
      ..[i * 4 + 3] = SpatterTone.alpha[tone];
  }
  return img;
}

// ------------------------------------------------------------ painting

Uint8List _tonesOf(Spatter s) {
  final p = _Pad(s.width, s.height, _seedOf(s.id), s.soft);
  s._paint(p);
  return s.toon ? p.toonTones() : p.tones();
}

int _seedOf(String id) {
  var h = 0x811C9DC5;
  for (final c in id.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7FFFFFFF;
  }
  return h;
}

double _hash2(int x, int y, int seed) {
  var h = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF;
  h ^= h >> 16;
  return (h & 0xFFFFFF) / 0x1000000;
}

double _noise(double x, double y, int seed) {
  final xi = x.floor(), yi = y.floor();
  final fx = x - xi, fy = y - yi;
  final sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
  final a = _hash2(xi, yi, seed), b = _hash2(xi + 1, yi, seed);
  final c = _hash2(xi, yi + 1, seed), d = _hash2(xi + 1, yi + 1, seed);
  return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy;
}

/// The canvas a recipe paints on: how thick the blood lies on each
/// texel, added up as shapes are laid over each other.
class _Pad {
  _Pad(
    this.w,
    this.h,
    this.seed,
    this.soft, {
    this.even = false,
    this.mud = false,
    this.flat = false,
  }) : t = Float32List(w * h),
       _tmp = Float32List(w * h),
       hi = Uint8List(w * h),
       _state = seed | 1;

  final int w, h, seed;
  final bool soft;

  /// Draws its random numbers from a better mixed row (the paint set; the
  /// blood set keeps the row its pictures were made with).
  final bool even;

  /// Lays mud: lumpy, gritty, no strings ([flat]: a cartoon's).
  final bool mud, flat;
  final Float32List t, _tmp;
  final Uint8List hi;

  /// Where it lies thin on skin (null: nowhere): see-through but where it
  /// is thick, its edges soaking away.
  Uint8List? sheer;
  int _state;
  int _x0 = 1 << 20, _x1 = -1, _y0 = 1 << 20, _y1 = -1;

  /// The picture's smaller side.
  double get s => math.min(w, h).toDouble();

  /// A random number a..b (the same every time for the same picture).
  double rnd([double a = 0, double b = 1]) {
    if (even) {
      _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
      var z = _state;
      z = ((z ^ (z >> 15)) * (z | 1)) & 0xFFFFFFFF;
      z ^= (z + (((z ^ (z >> 7)) * (z | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF;
      return a + (b - a) * (((z ^ (z >> 14)) & 0xFFFFFF) / 0x1000000);
    }
    _state ^= (_state << 13) & 0x7FFFFFFF;
    _state ^= _state >> 17;
    _state ^= (_state << 5) & 0x7FFFFFFF;
    return a + (b - a) * ((_state & 0xFFFFFF) / 0x1000000);
  }

  /// A random angle.
  double get turn => rnd(0, 2 * math.pi);

  double _band(double r) =>
      soft ? (r * 0.9).clamp(1.6, 7.0) : (r * 0.35).clamp(0.9, 2.0);

  void _mark(int x, int y, double v) {
    if (x < 0 || y < 0 || x >= w || y >= h || v <= 0) return;
    final i = y * w + x;
    if (v > _tmp[i]) _tmp[i] = v;
    if (x < _x0) _x0 = x;
    if (x > _x1) _x1 = x;
    if (y < _y0) _y0 = y;
    if (y > _y1) _y1 = y;
  }

  /// Lays what was marked on the picture.
  void _commit() {
    for (var y = _y0; y <= _y1; y++) {
      for (var x = _x0; x <= _x1; x++) {
        final i = y * w + x;
        if (_tmp[i] > 0) {
          t[i] = math.min(3.0, t[i] + _tmp[i]);
          _tmp[i] = 0;
        }
      }
    }
    _x0 = _y0 = 1 << 20;
    _x1 = _y1 = -1;
  }

  void _shine(double x, double y, double r) {
    if (r < 2.6) return;
    final hr = (r * 0.12).clamp(0.7, 1.3);
    final cx = x - r * 0.34, cy = y - r * 0.38;
    for (var yy = (cy - hr).floor(); yy <= (cy + hr).ceil(); yy++) {
      for (var xx = (cx - hr).floor(); xx <= (cx + hr).ceil(); xx++) {
        if (xx < 0 || yy < 0 || xx >= w || yy >= h) continue;
        final dx = xx + 0.5 - cx, dy = yy + 0.5 - cy;
        if (dx * dx + dy * dy <= hr * hr) hi[yy * w + xx] = 1;
      }
    }
  }

  /// One texel.
  void fleck(double x, double y, [double v = 0.7]) {
    final xi = x.floor(), yi = y.floor();
    if (xi < 0 || yi < 0 || xi >= w || yi >= h) return;
    final i = yi * w + xi;
    t[i] = math.min(3.0, math.max(t[i], v));
  }

  /// A lumpy blob: [lobes] bumps round its edge, [lump] deep; [k] how
  /// thick (1: plain, 2: dark in the middle); squashed [sy] and turned
  /// [rot]; [hollow] of its inside left clear (a ring).
  void blob(
    double cx,
    double cy,
    double r, {
    double k = 1,
    double lump = 0.2,
    int lobes = 5,
    double sy = 1,
    double rot = 0,
    double hollow = 0,
    bool shine = true,
  }) {
    if (mud && r > 1.4) {
      lump = math.min(0.36, lump * 1.5 + 0.08);
      lobes += 3;
    }
    // (Its edge: bumps of no two sizes, [lobes] of them and as many
    // again of smaller ones on those.)
    final n1 = math.max(3, lobes), n2 = lobes * 2 + 1;
    final b1 = [for (var i = 0; i < n1; i++) rnd(-1, 1)];
    final b2 = [for (var i = 0; i < n2; i++) rnd(-1, 1)];
    final b3 = [for (var i = 0; i < n2 * 2 + 3; i++) rnd(-1, 1)];
    double bump(List<double> b, double a) {
      final q = (a / (2 * math.pi) % 1) * b.length;
      final i = q.floor() % b.length, f = q - q.floor();
      final sm = f * f * (3 - 2 * f);
      return b[i] + (b[(i + 1) % b.length] - b[i]) * sm;
    }

    final band = _band(r);
    final reach = r * (1 + lump * 1.7) + 2;
    final ca = math.cos(rot), sa = math.sin(rot);
    for (var y = (cy - reach).floor(); y <= (cy + reach).ceil(); y++) {
      for (var x = (cx - reach).floor(); x <= (cx + reach).ceil(); x++) {
        final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
        final u = dx * ca + dy * sa, v = (-dx * sa + dy * ca) / sy;
        final d = math.sqrt(u * u + v * v);
        final a = math.atan2(v, u) + math.pi;
        final e =
            r *
            (1 +
                lump *
                    1.7 *
                    (0.58 * bump(b1, a) +
                        0.28 * bump(b2, a) +
                        0.14 * bump(b3, a)));
        var val = ((e - d) / band).clamp(0.0, 1.0);
        if (hollow > 0) {
          val = math.min(val, ((d - e * hollow) / band).clamp(0.0, 1.0));
        } else if (r >= 6 && !soft) {
          // (A big one lies thin toward its edge and deep in the middle,
          // the line between them uneven.)
          final inside = ((e - d) / (r * 0.45)).clamp(0.0, 1.0);
          val *=
              0.62 +
              0.38 * inside +
              0.16 * (_noise(x / 5, y / 5, seed + 21) - 0.5);
        }
        _mark(x, y, val * k);
      }
    }
    _commit();
    if (shine && hollow == 0 && k >= 1) _shine(cx, cy, r * math.min(1.0, sy));
  }

  /// A star of rays: [rays] points reaching [r], the body between them
  /// [inner] of that; [sharp] how thin the points are; each ray's length
  /// varied by [vary].
  void burst(
    double cx,
    double cy,
    double r, {
    int rays = 9,
    double inner = 0.5,
    double sharp = 3,
    double vary = 0.35,
    double k = 1,
    double from = 0,
    double sweep = 2 * math.pi,
    bool shine = true,
  }) {
    // (Rays where they fall, no two alike: each its own way, length and
    // width.)
    final at = <double>[], len = <double>[], wide = <double>[];
    for (var i = 0; i < rays; i++) {
      at.add((i + rnd(-0.42, 0.42)) / rays * 2 * math.pi);
      len.add(1 - vary * rnd() - (rnd() < 0.2 ? 0.3 * rnd() : 0));
      wide.add(math.pi / rays * rnd(0.55, 1.5));
    }
    final p1 = turn, p2 = turn;
    final band = _band(r * inner);
    final reach = r + 2;
    for (var y = (cy - reach).floor(); y <= (cy + reach).ceil(); y++) {
      for (var x = (cx - reach).floor(); x <= (cx + reach).ceil(); x++) {
        final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        final a0 = math.atan2(dy, dx);
        var a = (a0 - from) % (2 * math.pi);
        var side = 1.0;
        if (sweep < 2 * math.pi) {
          // (A fan: nothing outside its sweep but the body's own round.)
          final off = a > sweep ? math.min(a - sweep, 2 * math.pi - a) : 0.0;
          side = (1 - off / 0.5).clamp(0.0, 1.0);
        }
        var ray = 0.0;
        for (var i = 0; i < rays; i++) {
          var da = (a0 - at[i]).abs() % (2 * math.pi);
          if (da > math.pi) da = 2 * math.pi - da;
          if (da >= wide[i]) continue;
          final v = len[i] * math.pow(1 - da / wide[i], sharp);
          if (v > ray) ray = v.toDouble();
        }
        final core =
            inner *
            (0.55 + 0.45 * side) *
            (1 + 0.22 * math.sin(3 * a0 + p1) + 0.14 * math.sin(7 * a0 + p2));
        final e = r * (core + (1 - inner) * ray * side);
        _mark(x, y, ((e - d) / band).clamp(0.0, 1.0) * k);
      }
    }
    _commit();
    if (shine) _shine(cx, cy, r * inner);
  }

  void _seg(
    double x0,
    double y0,
    double r0,
    double x1,
    double y1,
    double r1,
    double k,
  ) {
    final reach = math.max(r0, r1) + 2;
    final ax = x1 - x0, ay = y1 - y0;
    final l2 = ax * ax + ay * ay;
    final ya = (math.min(y0, y1) - reach).floor();
    final yb = (math.max(y0, y1) + reach).ceil();
    final xa = (math.min(x0, x1) - reach).floor();
    final xb = (math.max(x0, x1) + reach).ceil();
    for (var y = ya; y <= yb; y++) {
      for (var x = xa; x <= xb; x++) {
        final px = x + 0.5 - x0, py = y + 0.5 - y0;
        final u = l2 == 0 ? 0.0 : ((px * ax + py * ay) / l2).clamp(0.0, 1.0);
        final dx = px - ax * u, dy = py - ay * u;
        final r = r0 + (r1 - r0) * u;
        final d = math.sqrt(dx * dx + dy * dy);
        _mark(x, y, ((r - d) / _band(r) + 0.35).clamp(0.0, 1.0) * k);
      }
    }
  }

  /// A line from one point to another, its half-width going [r0] to [r1].
  void line(
    double x0,
    double y0,
    double x1,
    double y1,
    double r0, [
    double? r1,
    double k = 1,
  ]) {
    _seg(x0, y0, r0, x1, y1, r1 ?? r0, k);
    _commit();
  }

  /// A line through [pts] (x, y, half-width each).
  void path(List<(double, double, double)> pts, {double k = 1}) {
    for (var i = 0; i + 1 < pts.length; i++) {
      final (x0, y0, r0) = pts[i];
      final (x1, y1, r1) = pts[i + 1];
      _seg(x0, y0, r0, x1, y1, r1, k);
    }
    _commit();
  }

  /// A drop that landed moving along [ang]: a round head, a tail
  /// drawn out the way it was going, [len] long, and now and then a
  /// small one thrown on beyond it.
  void tear(
    double x,
    double y,
    double r,
    double ang,
    double len, {
    double k = 1,
    bool satellite = true,
  }) {
    final dx = math.cos(ang), dy = math.sin(ang);
    if (r < 2) {
      // (A small one: a round head and a tail one texel wide, thinning
      // out, as a drop that hit at a slant leaves.)
      _seg(x, y, r, x + dx * r * 0.8, y + dy * r * 0.8, r * 0.6, k);
      _commit();
      for (var d = r; d <= len; d += 0.8) {
        fleck(x + dx * d, y + dy * d, d < len * 0.55 ? 0.7 : 0.3);
      }
    } else {
      _seg(x, y, r, x + dx * len, y + dy * len, 0.25, k);
      _commit();
      _shine(x, y, r);
    }
    if (satellite && len > r * 2 && rnd() < 0.6) {
      final g = len + r * rnd(0.8, 1.8);
      blob(x + dx * g, y + dy * g, math.max(0.6, r * 0.28), lump: 0);
    }
  }

  /// A run down the picture from (x, y): [len] long, wandering by
  /// [wander], [r] wide at the top, ending in a bead.
  void run(
    double x,
    double y,
    double len,
    double r, {
    double wander = 1,
    double bead = 1.5,
    double k = 1,
  }) {
    final pts = <(double, double, double)>[];
    var px = x;
    final n = math.max(2, (len / 3).round());
    final ph = turn;
    for (var i = 0; i <= n; i++) {
      final f = i / n;
      px = x + wander * math.sin(f * 4 + ph) * f * 1.6;
      pts.add((px, y + len * f, math.max(0.35, r * (1 - 0.55 * f))));
    }
    path(pts, k: k);
    if (bead > 0) {
      blob(px, y + len, math.max(0.9, r * bead), lump: 0.05, sy: 1.25, k: k);
    }
  }

  /// Small drops scattered about (cx, cy): [n] of them within [spread],
  /// thick toward the middle; each [r0]..[r1] across.
  void scatter(
    double cx,
    double cy,
    double spread,
    int n, {
    double r0 = 0.5,
    double r1 = 1.6,
    double sy = 1,
    double power = 1.6,
    double hole = 0,
  }) {
    for (var i = 0; i < n; i++) {
      final a = turn;
      final d = spread * (hole + (1 - hole) * math.pow(rnd(), 1 / power));
      final x = cx + math.cos(a) * d, y = cy + math.sin(a) * d * sy;
      final r = r0 + (r1 - r0) * math.pow(rnd(), 2.2);
      if (r < 0.8) {
        fleck(x, y, r < 0.62 ? 0.3 : 0.7);
      } else {
        blob(x, y, r, lump: 0.12, lobes: 3);
      }
    }
  }

  /// Drops thrown along [ang] from (x, y) within [cone]: [n] of them out
  /// to [reach], drawn out along the way they went, the far ones longer.
  void spray(
    double x,
    double y,
    double ang,
    double cone,
    double reach,
    int n, {
    double r0 = 0.5,
    double r1 = 1.8,
    double stretch = 2.5,
    double near = 0.1,
  }) {
    for (var i = 0; i < n; i++) {
      final a = ang + (rnd() + rnd() - 1) * cone / 2;
      final f = near + (1 - near) * math.pow(rnd(), 0.8);
      final d = reach * f;
      final px = x + math.cos(a) * d, py = y + math.sin(a) * d;
      final r = r0 + (r1 - r0) * math.pow(rnd(), 2) * (1.15 - 0.5 * f);
      if (r < 0.8) {
        fleck(px, py, r < 0.6 ? 0.3 : 0.7);
        if (f > 0.5 && rnd() < 0.5) {
          fleck(px + math.cos(a), py + math.sin(a), 0.3);
        }
      } else {
        tear(px, py, r, a, r * stretch * (0.5 + f));
      }
    }
  }

  /// A fine mist: single texels, [n] of them, by [density] (0..1 at a
  /// place: x, y in 0..1).
  void mist(int n, double Function(double x, double y) density) {
    var placed = 0, tries = 0;
    while (placed < n && tries < n * 30) {
      tries++;
      final x = rnd(), y = rnd();
      if (rnd() > density(x, y)) continue;
      fleck(x * w, y * h, rnd() < 0.35 ? 0.7 : 0.3);
      placed++;
    }
  }

  /// Wears the blood away in streaks along [ang]: [amount] 0..1 of it
  /// gone, the streaks [long] by [wide] texels (a dry brush, a wipe, a
  /// print's ridges).
  void wear(
    double amount, {
    double ang = 0,
    double long = 9,
    double wide = 1.2,
    double edge = 0,
  }) {
    final ca = math.cos(ang), sa = math.sin(ang);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (t[i] <= 0) continue;
        final u = (x * ca + y * sa) / long, v = (-x * sa + y * ca) / wide;
        final n =
            0.65 * _noise(u, v, seed + 7) +
            0.35 * _noise(u * 2.7, v * 1.9, seed + 11);
        // ([edge]: thin blood wears first, thick stays.)
        final keep = n + edge * (t[i] - 1) * 0.25;
        if (keep < amount) {
          t[i] = 0;
          hi[i] = 0;
        } else if (keep < amount + 0.1) {
          t[i] = math.min(t[i], 0.3);
          hi[i] = 0;
        }
      }
    }
  }

  /// Makes what is laid here mud: its edges ragged, muddy water soaking
  /// out from under it, specks thrown all round it. (A cartoon's: only
  /// its edges, wobbling.)
  void muddy() {
    final from = Float32List.fromList(t);
    double at(double x, double y) =>
        from[y.round().clamp(0, h - 1) * w + x.round().clamp(0, w - 1)];
    final by = flat
        ? 2.4
        : s < 100
        ? 1.3
        : 1.9;
    final wide = flat ? 8.0 : 5.0, fine = flat ? 0.0 : 1.8;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dx =
            (_noise(x / wide, y / wide, seed + 41) - 0.5) * 2 * by +
            (_noise(x / 2.1, y / 2.1, seed + 42) - 0.5) * fine;
        final dy =
            (_noise(x / wide, y / wide, seed + 43) - 0.5) * 2 * by +
            (_noise(x / 2.1, y / 2.1, seed + 44) - 0.5) * fine;
        t[y * w + x] = at(x + dx, y + dy);
      }
    }
    if (flat) return;
    // (The thick mud there is, before any water or specks.)
    final thick = Float32List.fromList(t);
    bool on(int x, int y) =>
        x >= 0 && y >= 0 && x < w && y < h && thick[y * w + x] >= 0.5;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (t[i] >= 0.14 || _noise(x / 6, y / 6, seed + 45) < 0.56) continue;
        if (on(x - 1, y) || on(x + 1, y) || on(x, y - 1) || on(x, y + 2)) {
          t[i] = 0.3;
        }
      }
    }
    // Specks, thick round the mud and fewer further off.
    var left = w * h ~/ 190;
    for (var tries = 0; tries < w * h ~/ 12 && left > 0; tries++) {
      final x = rnd(2, w - 2.0), y = rnd(2, h - 2.0);
      final a = turn, d = 3 + 15 * rnd() * rnd();
      if (on(x.toInt(), y.toInt())) continue;
      if (!on((x + math.cos(a) * d).toInt(), (y + math.sin(a) * d).toInt())) {
        continue;
      }
      left--;
      final r = 0.6 + 1.1 * math.pow(rnd(), 3);
      _seg(x, y, r, x + rnd(-0.6, 0.6), y, r, 1);
      _commit();
    }
  }

  /// Cracks it like dried mud: cells about [cell] texels across, the
  /// cracks between them clear; [flake] of the cells gone altogether.
  void crack(double cell, {double flake = 0, double gap = 0.09}) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (t[i] <= 0) continue;
        final gx = x / cell, gy = y / cell;
        final cx = gx.floor(), cy = gy.floor();
        var f1 = 9.0, f2 = 9.0, id = 0.0;
        for (var oy = -1; oy <= 1; oy++) {
          for (var ox = -1; ox <= 1; ox++) {
            final px = cx + ox + _hash2(cx + ox, cy + oy, seed + 3);
            final py = cy + oy + _hash2(cx + ox, cy + oy, seed + 5);
            final d = math.sqrt((gx - px) * (gx - px) + (gy - py) * (gy - py));
            if (d < f1) {
              f2 = f1;
              f1 = d;
              id = _hash2(cx + ox, cy + oy, seed + 9);
            } else if (d < f2) {
              f2 = d;
            }
          }
        }
        if (f2 - f1 < gap || id < flake) {
          t[i] = 0;
          hi[i] = 0;
        } else if (id < flake + 0.18) {
          // (A flake lifting: paler.)
          t[i] = math.min(t[i], 0.3);
        }
      }
    }
  }

  /// Clears a line (a wiped streak, a shoe's tread).
  void cut(double x0, double y0, double x1, double y1, double r) {
    final ax = x1 - x0, ay = y1 - y0;
    final l2 = ax * ax + ay * ay;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final px = x + 0.5 - x0, py = y + 0.5 - y0;
        final u = l2 == 0 ? 0.0 : ((px * ax + py * ay) / l2).clamp(0.0, 1.0);
        final dx = px - ax * u, dy = py - ay * u;
        if (dx * dx + dy * dy < r * r) {
          t[y * w + x] = 0;
          hi[y * w + x] = 0;
        }
      }
    }
  }

  /// Keeps only what [keep] says (x, y in texels).
  void mask(bool Function(int x, int y) keep) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (!keep(x, y)) {
          t[y * w + x] = 0;
          hi[y * w + x] = 0;
        }
      }
    }
  }

  /// No shine anywhere (a stain that soaked in).
  void matt() => hi.fillRange(0, hi.length, 0);

  Uint8List tones() {
    final out = Uint8List(w * h);
    for (var i = 0; i < out.length; i++) {
      final v = t[i];
      if (v < 0.04) continue;
      if (sheer != null && sheer![i] != 0) {
        if (v < 0.12) continue;
        out[i] = v < 0.42
            ? SpatterTone.haze
            : v < 0.85
            ? SpatterTone.film
            : v < 1.5
            ? SpatterTone.body
            : SpatterTone.deep;
        continue;
      }
      if (v < 0.14) {
        if (soft) out[i] = SpatterTone.haze;
        continue;
      }
      out[i] = v < 0.5
          ? SpatterTone.thin
          : v < 1.5
          ? SpatterTone.body
          : SpatterTone.deep;
      if (hi[i] != 0 && v >= 0.5) out[i] = SpatterTone.shine;
    }
    if (soft) {
      // (A faint haze on every clear texel beside the blood.)
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          if (out[y * w + x] != 0) continue;
          bool wet(int xx, int yy) =>
              xx >= 0 &&
              yy >= 0 &&
              xx < w &&
              yy < h &&
              out[yy * w + xx] > SpatterTone.haze;
          if (wet(x + 1, y) ||
              wet(x - 1, y) ||
              wet(x, y + 1) ||
              wet(x, y - 1)) {
            out[y * w + x] = SpatterTone.haze;
          }
        }
      }
    }
    return out;
  }

  /// The cartoon set's tones: a flat body, a shade along its lower
  /// right, a shine, and a dark line all round it.
  Uint8List toonTones() {
    final out = Uint8List(w * h);
    bool on(int x, int y) =>
        x >= 0 && y >= 0 && x < w && y < h && t[y * w + x] >= 0.5;
    final sh = math.max(2, (s / 40).round());
    final ol = s >= 96 ? 2 : 1;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (on(x, y)) {
          out[i] = hi[i] != 0
              ? SpatterTone.shine
              : !on(x + sh, y + sh)
              ? SpatterTone.deep
              : SpatterTone.body;
          continue;
        }
        var near = false;
        for (var oy = -ol; oy <= ol && !near; oy++) {
          for (var ox = -ol; ox <= ol; ox++) {
            if (ox.abs() + oy.abs() <= ol + (ol > 1 ? 1 : 0) &&
                on(x + ox, y + oy)) {
              near = true;
              break;
            }
          }
        }
        if (near) out[i] = SpatterTone.outline;
      }
    }
    return out;
  }
}

// ------------------------------------------------------------ export

/// The data file's name in a folder of spatters.
const spatterDataFile = 'blood_spatter.json';

/// A spatter's picture file: `<id>_<colour>.png`, `<id>_<colour>_dried.png`
/// or, to tint, `<id>_tint.png`.
String spatterFile(Spatter s, {BloodTones? colour, bool dried = false}) =>
    colour == null
    ? '${s.id}_tint.png'
    : '${s.id}_${colour.name}${dried && !s.toon ? '_dried' : ''}.png';

/// What the data file says (EXPORTS.md, Effects: Blood spatter): every
/// spatter with its group, the surfaces it is for, its size, how it is
/// laid and its files; the colours' tones; the tintable pictures' greys.
Map<String, Object?> spatterJson({List<BloodTones> colours = bloodColours}) => {
  'format': 'blood-spatter/1',
  'count': spatterLibrary.length,
  'filter': 'nearest',
  // (Turn its opacity down to fade a mark away: blended, not cut out.)
  'fade': 'opacity',
  // (Marks on a thing are lit as it is: EXPORTS.md, Effects: Light.)
  'light': 'scene',
  'premultipliedAlpha': false,
  'groups': {
    for (final g in SpatterGroup.values)
      g.name: {
        'label': g.label,
        'spatters': [
          for (final s in spatterLibrary)
            if (s.group == g) s.id,
        ],
      },
  },
  'colours': {for (final c in colours) c.name: c.toJson()},
  'tint': {
    'how':
        'multiply <id>_tint.png by a colour (colours.<name>.tint, or any '
        'colour of your own), or swap each grey for a tone of the colour '
        '(colours.<name>.fresh / dried / cartoon)',
    'greys': {
      for (var i = 1; i < SpatterTone.names.length; i++)
        SpatterTone.names[i]: SpatterTone.grey[i],
    },
    'hazeAlpha': SpatterTone.alpha[SpatterTone.haze],
  },
  'spatters': [
    for (final s in spatterLibrary)
      {
        ...s.toJson(),
        'files': {
          'tint': spatterFile(s),
          for (final c in colours)
            c.name: {
              'fresh': spatterFile(s, colour: c),
              if (!s.toon) 'dried': spatterFile(s, colour: c, dried: true),
            },
        },
      },
  ],
};

/// Every file of the spatter set, by name: each spatter's pictures (to
/// tint, and in every colour of [colours] wet and dried) and the data
/// file. [png] turns a picture into a file's bytes.
Map<String, List<int>> spatterFiles(
  List<int> Function(FxImage) png, {
  List<BloodTones> colours = bloodColours,
  List<int> Function(String json)? text,
}) => {
  for (final s in spatterLibrary) ...{
    spatterFile(s): png(spatterTint(s)),
    for (final c in colours) ...{
      spatterFile(s, colour: c): png(renderSpatter(s, c)),
      if (!s.toon)
        spatterFile(s, colour: c, dried: true): png(
          renderSpatter(s, c, dried: true),
        ),
    },
  },
  spatterDataFile: (text ?? (String j) => j.codeUnits)(
    _encode(spatterJson(colours: colours)),
  ),
};

String _encode(Object? v, [String pad = '']) {
  if (v is Map) {
    if (v.isEmpty) return '{}';
    final inner = '$pad  ';
    return '{\n${[for (final e in v.entries) '$inner"${e.key}": ${_encode(e.value, inner)}'].join(',\n')}\n$pad}';
  }
  if (v is List) {
    if (v.every((e) => e is num || e is String)) {
      return '[${v.map((e) => _encode(e)).join(', ')}]';
    }
    final inner = '$pad  ';
    return '[\n${[for (final e in v) '$inner${_encode(e, inner)}'].join(',\n')}\n$pad]';
  }
  if (v is String) {
    return '"${v.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}"';
  }
  return '$v';
}
