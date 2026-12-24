/// Paint finishes: how a colour is laid on the texture page (its grain,
/// sheen and flake), and how each facet answers the baked light by the way
/// it faces (a metallic's flop, a pearl's colour shift, a candy's deep
/// shadows, a matte's flat light). Everything is baked once, when the car
/// is built: nothing here runs per frame.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Vector3;

import '../design.dart';
import '../geometry.dart';
import 'page.dart';
import 'tiles.dart';

/// A paint's finish.
enum PaintFinish {
  solid('Solid', 'Gloss colour on the panel grain'),
  metallic('Metallic', 'Fine silver flake; lighter where it meets the light'),
  pearl('Pearl', 'Shifts colour with the way each panel faces'),
  candy('Candy', 'A deep clear tint over silver: dark, rich shadows'),
  flake(
    'Metal flake',
    'Big flakes thick in the paint, glinting silver, gold and the '
        "colour's own light",
  ),
  shift(
    'Colour shift',
    'Turns from the body colour to the shift colour as a panel tips '
        'up to the light',
  ),
  satin('Satin', 'Half gloss: a soft sheen'),
  matte('Matte', 'No shine: flat light, the grain shows'),
  primer('Primer', 'Chalky, dusty and flat');

  const PaintFinish(this.label, this.note);
  final String label, note;

  /// The slot it is chosen in.
  static const slot = 'paintFinish';

  /// [d]'s finish (solid if it names none or one that does not exist).
  static PaintFinish of(CarDesign d) => _named(values, d.parts[slot], solid);
}

/// Where the second colour goes.
enum TwoTone {
  sills('Lower sills', 'Below the bumper line'),
  mono('One colour', 'The second colour is not used'),
  halves('Lower half', 'Everything below the side strip'),
  roof('Roof', 'The roof and the pillars'),
  roofSills(
    'Roof and sills',
    'The roof and pillars, and below the bumper line',
  ),
  bonnet(
    'Bonnet',
    'The bonnet alone, inside its shut lines (a body with none: the nose '
        'panel under the windscreen)',
  );

  const TwoTone(this.label, this.note);
  final String label, note;

  static const slot = 'twoTone';
  static TwoTone of(CarDesign d) => _named(values, d.parts[slot], sills);

  bool get lower => this == sills || this == roofSills || this == halves;
  bool get top => this == roof || this == roofSills;
}

/// What the trim (side strips, lamp surrounds, handles, mirrors, window
/// frames) is made of.
enum TrimStyle {
  plastic('Plastic', 'Moulded plastic in the trim colour'),
  chrome('Chrome', 'Bright metal'),
  body('Body colour', 'Painted to match');

  const TrimStyle(this.label, this.note);
  final String label, note;

  static const slot = 'trimStyle';
  static TrimStyle of(CarDesign d) => _named(values, d.parts[slot], plastic);
}

T _named<T extends Enum>(List<T> values, String? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

const _white = 0xFFFFFFFF;

Grain _tile(String id) => grain(id);

/// A texel's own number, the same every time (flake placement).
double _hash(int x, int y) {
  var h = (x * 374761393 + y * 668265263) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h ^= h >> 16;
  return (h & 0xFFFF) / 65536;
}

/// [c]'s hue (0..1), saturation and value.
(double, double, double) _hsv(int c) {
  final r = (c >> 16 & 255) / 255, g = (c >> 8 & 255) / 255;
  final b = (c & 255) / 255;
  final mx = math.max(r, math.max(g, b)), mn = math.min(r, math.min(g, b));
  final d = mx - mn;
  var h = 0.0;
  if (d > 1e-9) {
    if (mx == r) {
      h = ((g - b) / d) % 6;
    } else if (mx == g) {
      h = (b - r) / d + 2;
    } else {
      h = (r - g) / d + 4;
    }
    h /= 6;
    if (h < 0) h += 1;
  }
  return (h, mx < 1e-9 ? 0 : d / mx, mx);
}

int _fromHsv(double h, double s, double v) {
  h = (h % 1) * 6;
  final i = h.floor(), f = h - i;
  final p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f));
  final (r, g, b) = switch (i % 6) {
    0 => (v, t, p),
    1 => (q, v, p),
    2 => (p, v, t),
    3 => (p, q, v),
    4 => (t, p, v),
    _ => (v, p, q),
  };
  int ch(double x) => (x * 255).round().clamp(0, 255);
  return 0xFF000000 | ch(r) << 16 | ch(g) << 8 | ch(b);
}

/// [c] with [k] of its colour taken out (toward its own grey).
int desaturate(int c, double k) {
  final (h, s, v) = _hsv(c);
  return _fromHsv(h, s * (1 - k), v);
}

/// [a] times [b], channel by channel (255 is one).
int multiply(int a, int b) {
  int ch(int s) => ((a >> s & 255) * (b >> s & 255) / 255).round();
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// One coat of paint: a [finish] in a colour. [shift]: the colour a
/// colour-shift paint turns to (none given: the colour's own, a third
/// of the way round the colour wheel).
class Coat {
  Coat(this.finish, int color, {int? shift}) : color = 0xFF000000 | color {
    final c = this.color;
    shiftTo = shift == null ? _shiftOf(c) : 0xFF000000 | shift;
    switch (finish) {
      case PaintFinish.candy:
        // The tint: the colour made deep and clear.
        final (h, s, v) = _hsv(c);
        base = s < 0.08 || v < 0.25
            ? shade(c, 0.86)
            : _fromHsv(h, math.max(s, 0.8), math.min(1, v * 0.95));
      case PaintFinish.matte:
        base = shade(desaturate(c, 0.2), 0.9);
      case PaintFinish.satin:
        base = desaturate(c, 0.05);
      case PaintFinish.primer:
        base = mix(desaturate(c, 0.45), 0xFFA8A6A0, 0.28);
      case PaintFinish.solid ||
          PaintFinish.metallic ||
          PaintFinish.pearl ||
          PaintFinish.flake ||
          PaintFinish.shift:
        base = c;
    }
    _flop = finish == PaintFinish.shift ? _shiftFlop() : _pearlFlop(c);
    if (finish == PaintFinish.shift) {
      _ramp = [for (var i = 0; i < 4; i++) _hueMix(c, shiftTo, i / 3)];
    }
    if (finish == PaintFinish.flake) {
      final (h, s, v) = _hsv(c);
      // The flakes' glints: silver, a warm one and a cool one of the
      // colour's own (a grey paint: silver, gold and ice).
      _glints = s < 0.1
          ? const [0xFFF4F4F0, 0xFFF2DC9A, 0xFFC8E4F4]
          : [
              0xFFF4F4F0,
              _fromHsv(h + 0.07, s * 0.55, math.min(1, v * 1.5 + 0.25)),
              _fromHsv(h - 0.07, s * 0.55, math.min(1, v * 1.5 + 0.25)),
            ];
    }
  }

  /// The colour a colour-shift paint of [c] turns to when none is
  /// chosen.
  static int _shiftOf(int c) {
    final (h, s, v) = _hsv(c);
    if (s < 0.12) return _fromHsv(0.83, 0.45, math.max(0.55, v));
    return _fromHsv(h + 0.33, s, math.max(0.5, v));
  }

  /// [a] to [b] the short way round the colour wheel ([t]: 0..1).
  static int _hueMix(int a, int b, double t) {
    final (ha, sa, va) = _hsv(a);
    final (hb, sb, vb) = _hsv(b);
    // (A grey has no hue of its own: it takes the other's.)
    final h0 = sa < 0.05 ? hb : ha, h1 = sb < 0.05 ? ha : hb;
    var d = h1 - h0;
    if (d > 0.5) d -= 1;
    if (d < -0.5) d += 1;
    return _fromHsv(h0 + d * t, sa + (sb - sa) * t, va + (vb - va) * t);
  }

  /// What a colour-shift paint's faces that tip to the ends are
  /// multiplied by: toward the colour midway.
  int _shiftFlop() {
    final p = _hueMix(color, shiftTo, 0.5);
    int ch(int sh) {
      final a = color >> sh & 255, b = p >> sh & 255;
      return (a < 8 ? 255 : (255 * b / a).round()).clamp(176, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// The colour a colour-shift paint turns to.
  late final int shiftTo;
  late final List<int> _ramp;
  late final List<int> _glints;

  final PaintFinish finish;

  /// The colour asked for, and as it is painted.
  final int color;
  late final int base;
  late final int _flop;

  /// How far a flake goes toward white: less on a dark paint.
  late final double _flake = 0.08 + 0.14 * _hsv(base).$3;

  /// The colour a pearl turns to on faces that tip away from the side
  /// (the roof, the nose, the tail): a multiplier, 255 = one.
  static int _pearlFlop(int c) {
    final (h, s, v) = _hsv(c);
    // White, silver and black pearls turn pink-violet.
    if (s < 0.15) return 0xFFFFE4F2;
    final p = _fromHsv(h + 0.08, math.min(1, s * 1.05), v);
    int ch(int sh) {
      final a = c >> sh & 255, b = p >> sh & 255;
      return (a < 8 ? 255 : (255 * b / a).round()).clamp(150, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  /// The grain the paint lies on (a panel's: enamel; primer's chalk:
  /// paper).
  Grain get grain => grainOf(finish);

  static Grain grainOf(PaintFinish f) =>
      f == PaintFinish.primer ? _paper : _enamel;
  static final _enamel = _tile('enamel'), _paper = _tile('paper');

  /// How much of a gloss highlight it takes (1: a full gloss).
  double get gloss => switch (finish) {
    PaintFinish.solid || PaintFinish.metallic || PaintFinish.pearl => 1,
    PaintFinish.candy || PaintFinish.flake || PaintFinish.shift => 1.15,
    PaintFinish.satin => 0.45,
    PaintFinish.matte || PaintFinish.primer => 0,
  };

  /// The texel at page ([x], [y]). [light]: how much this spot of the
  /// panel faces up into the light (0 low on a side, 1 the roof): a
  /// metallic's sheen. [on]: the grain under it if not the panel's (a
  /// painted plastic bumper).
  int at(int x, int y, double light, {Grain? on}) {
    final g = on ?? grain;
    final r = _hash(x, y);
    switch (finish) {
      case PaintFinish.solid:
        return g.tint(base, x, y, 0.03);
      case PaintFinish.satin:
        return g.tint(base, x, y, 0.04);
      case PaintFinish.matte:
        return g.tint(base, x, y, 0.06);
      case PaintFinish.primer:
        return (on ?? _paper).tint(base, x, y, 0.1);
      case PaintFinish.metallic:
        var c = _sheen(
          x,
          y,
          light,
          shade(base, 0.93),
          base,
          mix(base, _white, 0.09),
        );
        // Flake: bright on a light paint, a quiet glint on a dark one
        // (white specks on black read as noise).
        if (r < 0.045) {
          c = mix(c, _white, _flake);
        } else if (r < 0.075) {
          c = shade(c, 0.88);
        }
        return g.tint(c, x, y, 0.018);
      case PaintFinish.pearl:
        final glow = mix(multiply(base, _flop), _white, 0.22);
        var c = _sheen(
          x,
          y,
          light,
          shade(base, 0.95),
          base,
          mix(base, glow, 0.55),
        );
        if (r < 0.03) c = mix(c, _white, _flake * 0.6);
        return g.tint(c, x, y, 0.018);
      case PaintFinish.candy:
        // Silver under a clear tint: the silver's own sheen and flake,
        // multiplied through the colour.
        final silver = _sheen(x, y, light, 0xFFB4B7BC, 0xFFD2D4D8, 0xFFEEEFF0);
        var c = multiply(silver, base);
        if (r < 0.045) {
          c = mix(c, _white, _flake);
        } else if (r < 0.075) {
          c = shade(c, 0.84);
        }
        return g.tint(c, x, y, 0.015);
      case PaintFinish.flake:
        var c = _sheen(
          x,
          y,
          light,
          shade(base, 0.86),
          base,
          mix(base, _white, 0.1),
        );
        // Big flakes, thick: one texel in nine glints (silver, or one of
        // the colour's own lights), as many lie turned away, dark.
        if (r < 0.1) {
          final k = (_hash(x + 71, y + 13) * 3).floor().clamp(0, 2);
          c = mix(c, _glints[k], 0.35 + 0.5 * _hash(y + 5, x + 3));
        } else if (r < 0.19) {
          c = shade(c, 0.82);
        }
        return g.tint(c, x, y, 0.012);
      case PaintFinish.shift:
        // The body colour low on a side, turning through the colours
        // between to the shift colour on the faces that look up.
        // (Most of the turn is at the shoulder: the lower side holds the
        // body colour.)
        final l = ((light - 0.3) / 0.62).clamp(0.0, 1.0);
        final t = l * l * (3 - 2 * l) * 3;
        final i = t.floor().clamp(0, 2);
        var c = dither(x, y, t - i) ? _ramp[i + 1] : _ramp[i];
        if (r < 0.04) {
          c = mix(c, _white, _flake);
        } else if (r < 0.07) {
          c = shade(c, 0.9);
        }
        return g.tint(c, x, y, 0.015);
    }
  }

  /// Three tones dithered by [light]: dark low down, [mid], [hi] on top.
  static int _sheen(int x, int y, double light, int lo, int mid, int hi) {
    final t = light.clamp(0.0, 1.0) * 2;
    final i = t.floor().clamp(0, 1), f = t - i;
    final a = i == 0 ? lo : mid, b = i == 0 ? mid : hi;
    return dither(x, y, f) ? b : a;
  }

  /// What the baked light of a facet facing [n] is multiplied by (255 is
  /// one; it can only darken: the page holds the brightest).
  int facing(Vector3 n) {
    final s = carShade(n).clamp(carShadeFloor, 1.0);
    final f = (s - carShadeFloor) / (1 - carShadeFloor);
    int grey(double k) {
      final v = (k.clamp(0.0, 1.0) * 255).round();
      return 0xFF000000 | v << 16 | v << 8 | v;
    }

    // Flat light: the bright faces brought down toward the rest.
    int flat(double amount) {
      final target = 0.84 + (s - 0.84) * (1 - 0.6 * amount);
      return grey(math.min(1, target / s));
    }

    switch (finish) {
      case PaintFinish.solid:
        return _white;
      case PaintFinish.satin:
        return flat(0.5);
      case PaintFinish.matte:
        return flat(1.25);
      case PaintFinish.primer:
        return flat(1.5);
      case PaintFinish.metallic:
        return grey(0.86 + 0.14 * f);
      case PaintFinish.pearl:
        // Sides show the colour; faces tipped up or to the ends turn.
        final t = math.max(
          math.max(0.0, n.y) * 0.6,
          n.x.abs() * 0.5 + math.max(0.0, n.y) * 0.2,
        );
        final k = 0.93 + 0.07 * f;
        return multiply(mix(_white, _flop, t.clamp(0.0, 1.0)), grey(k));
      case PaintFinish.candy:
        // Deep shadows in the tint's own colour.
        final (h, s0, _) = _hsv(base);
        final deep = s0 < 0.08 ? _white : _fromHsv(h, 0.55, 1);
        return multiply(mix(_white, deep, (1 - f) * 0.6), grey(0.7 + 0.3 * f));
      case PaintFinish.flake:
        return grey(0.8 + 0.2 * f);
      case PaintFinish.shift:
        // Faces tipped to the ends turn a step on round the colours.
        final t = n.x.abs() * 0.8 + math.max(0.0, n.y) * 0.15;
        return multiply(
          mix(_white, _flop, t.clamp(0.0, 1.0)),
          grey(0.9 + 0.1 * f),
        );
    }
  }
}

/// Whether the page texel ([u], [v]) (texels) is body paint: the panels'
/// world-space regions, the door jambs and the bay, and the aero parts'
/// tiles (painted with the body when that is their finish: only then
/// are their pieces baked).
bool isPaintTexel(double u, double v) {
  bool inside(Tex t) => u >= t.x && u < t.x + t.w && v >= t.y && v < t.y + t.h;
  return inside(Atlas.sideR) ||
      inside(Atlas.sideL) ||
      inside(Atlas.top) ||
      inside(Atlas.front) ||
      inside(Atlas.back) ||
      inside(Atlas.jamb) ||
      inside(Atlas.aero) ||
      inside(Atlas.rivet);
}

/// Bakes [coat]'s answer to the light into the vertex colours of the
/// painted faces of [colors] (normals [normals], page coordinates [uvs]
/// 0..1 on a [page]-texel page). Faces at full light (lamps) are left.
void bakeFinish(
  Uint32List colors,
  Float32List normals,
  Float32List uvs,
  Coat coat, {
  int page = pageTexels,
}) {
  if (coat.finish == PaintFinish.solid) return;
  for (var v = 0; v < colors.length; v++) {
    if (colors[v] == 0xFFFFFFFF) continue;
    if (!isPaintTexel(uvs[v * 2] * page, uvs[v * 2 + 1] * page)) continue;
    final n = Vector3(normals[v * 3], normals[v * 3 + 1], normals[v * 3 + 2]);
    colors[v] = multiply(colors[v], coat.facing(n));
  }
}
