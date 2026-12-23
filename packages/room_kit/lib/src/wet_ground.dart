/// Wet ground after rain (master list step 10j4, part 1): a street's
/// road, pavement, kerb and lines as they look wet ([RoomDesign.wet]):
/// darker, a touch more saturated and cooler, with a scatter of small
/// sky-coloured glints where the wet surface catches the light (the PS1
/// look: a shine in the picture, no real reflections). Made from the dry
/// finish's own texels, so every ground a street uses has its wet twin.
library;

import 'dart:typed_data';

import 'finishes.dart';

/// The wet look of material [m] (`ground:<id>`, `street:<colour>` ...):
/// `<m>~wet`.
String wetMaterial(String m) => '$m~wet';

final _wet = <String, RoomFinish>{};

/// Finish [f] wet ([level] 0..1, rounded to tenths; at least a damp
/// look). Made once a level and kept.
RoomFinish wetFinish(RoomFinish f, double level) {
  final lv = (level.clamp(0.1, 1.0) * 10).round() / 10;
  final key = '${f.id}|${f.colour}|$lv';
  return _wet[key] ??= RoomFinish(
    '${f.id}_wet${(lv * 100).round()}',
    '${f.label}, wet',
    f.uses,
    _wetTexel(f.colour, 0, 0, lv, glint: false),
    (_) {},
    metres: f.metres,
    size: f.size,
    bends: f.bends,
    source: () => _wetted(f, lv),
  );
}

Uint32List _wetted(RoomFinish f, double lv) {
  final n = f.size;
  final src = f.pixels();
  final out = Uint32List(src.length);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final i = y * n + x;
      out[i] = (src[i] & 0xFF000000) | (_wetTexel(src[i], x, y, lv) & 0xFFFFFF);
    }
  }
  return out;
}

int _hash(int a, int b) {
  var h = (a * 374761393 + b * 668265263 + 977) & 0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 1103515245) & 0x7FFFFFFF;
  return h ^ (h >> 16);
}

/// One texel [c] at ([x], [y]) wet [lv]: darkened (the wetter, the
/// darker), its colour deepened a little and cooled toward the rain sky,
/// and now and then a glint: a small bright speck of sky.
int _wetTexel(int c, int x, int y, double lv, {bool glint = true}) {
  final r = (c >> 16 & 255).toDouble(),
      g = (c >> 8 & 255).toDouble(),
      b = (c & 255).toDouble();
  final l = 0.299 * r + 0.587 * g + 0.114 * b;
  // (Deeper colour: away from its grey.)
  final sat = 1 + 0.25 * lv;
  final dark = 1 - 0.42 * lv;
  double ch(double v, double cool) {
    final s = l + (v - l) * sat;
    return (s * dark + (cool - s * dark) * 0.1 * lv).clamp(0.0, 255.0);
  }

  var nr = ch(r, 0x2A), ng = ch(g, 0x34), nb = ch(b, 0x46);
  if (glint) {
    // (A glint: about 1 % of texels when soaked, a small speck of the
    // sky's light.)
    final h = _hash(x, y) % 1000;
    if (h < 10 * lv) {
      const k = 0.4;
      nr += (0xC8 - nr) * k;
      ng += (0xD4 - ng) * k;
      nb += (0xE2 - nb) * k;
    }
  }
  return 0xFF000000 | nr.round() << 16 | ng.round() << 8 | nb.round();
}
