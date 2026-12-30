/// Elements: what turns a plain monster into a fire, water or poison one.
/// Three choices that mix freely, each its own slot:
///
/// - a skin ([elementSkinSlot]): painted over the monster's own page,
///   with a second picture of only what glows ([ElementPaint.glow]);
/// - parts ([elementPartsSlot]): flames that stand on its body, each on a
///   joint of its own, so every move carries them, burning
///   ([elementFlames], [burnClips]);
/// - an effect that stays on it ([elementEffectSlot], [elementEffects]):
///   vfx_kit's own, played round and round where it says.
///
/// Every option belongs to one element ([elementOf]), so another element
/// is more options here, and another kind of monster takes one by adding
/// its slots, sliders and channels (fire's [elementSlots]; [waterSlots])
/// to its registry and saying where its skin and its parts go
/// ([ElementPatch], [ElementSeat]).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show TexRect, mixColor, photoTile, shadeColor;
import 'package:engine3d/engine3d.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

import 'design.dart';
import 'mesher.dart';
import 'model.dart';
import 'registry.dart';

const elementArea = MonsterArea('element', 'Element', 'full');

const elementSkinSlot = MonsterSlot('elementSkin', 'Element skin', [
  MonsterOption('none', 'None'),
  MonsterOption('fireEmbers', 'Fire: embers in the fur'),
  MonsterOption('fireCracks', 'Fire: glowing lava cracks'),
], area: 'element');

const elementPartsSlot = MonsterSlot('elementParts', 'Element parts', [
  MonsterOption('none', 'None'),
  MonsterOption('fireTail', 'Fire: flames on the tail'),
  MonsterOption('fireBack', 'Fire: flames along the back'),
  MonsterOption('fireBackTail', 'Fire: back and tail'),
  MonsterOption('fireAll', 'Fire: back, tail and paws'),
], area: 'element');

const elementEffectSlot = MonsterSlot('elementEffect', 'Element effect', [
  MonsterOption('none', 'None'),
  MonsterOption('fireEmbers', 'Fire: embers rising off it'),
], area: 'element');

const elementSlots = [elementSkinSlot, elementPartsSlot, elementEffectSlot];

const elementSliders = [
  MonsterSlider(
    'elementSize',
    'Flame size',
    min: 0.5,
    max: 1.8,
    start: 1.0,
    area: 'element',
  ),
];

/// Water: what a drowned thing brings up with it.
const waterSkinSlot = MonsterSlot('elementSkin', 'Element skin', [
  MonsterOption('none', 'None'),
  MonsterOption('waterSpots', 'Water: wet, with deep-sea lights'),
  MonsterOption('waterRipple', 'Water: light rippling through it'),
], area: 'element');

const waterPartsSlot = MonsterSlot('elementParts', 'Element parts', [
  MonsterOption('none', 'None'),
  MonsterOption('waterWeed', 'Water: weed hanging off it'),
  MonsterOption('waterJets', 'Water: vents blowing water'),
  MonsterOption('waterAll', 'Water: weed and vents'),
], area: 'element');

const waterEffectSlot = MonsterSlot('elementEffect', 'Element effect', [
  MonsterOption('none', 'None'),
  MonsterOption('waterDrips', 'Water: dripping wet'),
  MonsterOption('waterFroth', 'Water: froth at the mouth'),
  MonsterOption('waterBoth', 'Water: dripping and frothing'),
], area: 'element');

const waterSlots = [waterSkinSlot, waterPartsSlot, waterEffectSlot];

const waterSliders = [
  MonsterSlider(
    'elementSize',
    'Weed and jet size',
    min: 0.5,
    max: 1.8,
    start: 1.0,
    area: 'element',
  ),
];

/// The colours an element glows in: most of it, and its hottest part.
const elementGlow = 0xFFFF6A14, elementHot = 0xFFFFE27A;

const elementChannels = [
  MonsterChannel('glow', 'Element glow', elementGlow, [
    elementGlow, 0xFFE8240C, 0xFFFFA818, 0xFF38B8FF, 0xFF9A48FF, //
    0xFF40E070, 0xFFFF3C9C, 0xFFB8F0FF, 0xFFD8D0C0, 0xFF20E0C8,
  ], area: 'colours'),
  MonsterChannel('glowHot', 'Element, hottest', elementHot, [
    elementHot, 0xFFFFF6D8, 0xFFFFC030, 0xFFD8F6FF, 0xFFF0C8FF, //
    0xFFE8FF90, 0xFFFFD0E8, 0xFFFFFFFF, 0xFFFF8A30, 0xFFB0FFE8,
  ], area: 'colours'),
];

const waterGlow = 0xFF2CCFC4, waterHot = 0xFFDCFFF2;

const waterChannels = [
  MonsterChannel('glow', 'Element glow', waterGlow, [
    waterGlow, 0xFF2A7CF0, 0xFF58E890, 0xFF9A6CFF, 0xFFE84A9A, //
    0xFFB8F0FF, 0xFFE8D048, 0xFFE8503C, 0xFF7A9AA8, 0xFF3CE0F8,
  ], area: 'colours'),
  MonsterChannel('glowHot', 'Element, brightest', waterHot, [
    waterHot, 0xFFFFFFFF, 0xFFC8E8FF, 0xFFE8FFB0, 0xFFF0D8FF, //
    0xFFFFE0EC, 0xFFFFF4C0, 0xFFA8FFE0, 0xFFFFC8B0, 0xFFD0D8E0,
  ], area: 'colours'),
];

/// Which element [option] (of any of the three slots) belongs to: 'fire'
/// or 'water', or null for none.
String? elementOf(String? option) => option == null
    ? null
    : const ['fire', 'water'].where(option.startsWith).firstOrNull;

String _pick(MonsterDesign d, MonsterSlot s) => d.parts[s.id] ?? 'none';

/// Whether [d] has any element at all.
bool hasElement(MonsterDesign d) =>
    elementSlots.any((s) => elementOf(_pick(d, s)) != null);

double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _hash(int x, int y, int seed) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return (h & 0xFFFF) / 65535.0;
}

double _noise(double x, double y, int seed, [int wrap = 0]) {
  final x0 = x.floor(), y0 = y.floor();
  final fx = _smooth(0, 1, x - x0), fy = _smooth(0, 1, y - y0);
  int wx(int v) => wrap > 0 ? v % wrap : v;
  final a = _hash(wx(x0), y0, seed), b = _hash(wx(x0 + 1), y0, seed);
  final c = _hash(wx(x0), y0 + 1, seed), d = _hash(wx(x0 + 1), y0 + 1, seed);
  return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy;
}

int _to15(int c) {
  int q(int v) => ((v >> 3) * 255 / 31).round();
  return 0xFF000000 |
      (q((c >> 16) & 255) << 16) |
      (q((c >> 8) & 255) << 8) |
      q(c & 255);
}

// ---------------------------------------------------------------- the skin

/// One place of a monster's page the element's skin goes over: [rect] (in
/// texels of a 128 square), [across] by [down] cells of the pattern over
/// it, [round] when its left edge meets its right, and how strong it is
/// at each place ([much]; null: all over).
///
/// [place]: where each spot of it is on the monster at rest, in cells of
/// the pattern (null: cracks run over the picture instead). Cracks are cut
/// through the monster itself, so they run on from one part into the next
/// wherever two meet. Parts on both sides share one picture: x is taken
/// as its distance from the middle.
class ElementPatch {
  const ElementPatch(
    this.rect,
    this.across,
    this.down, {
    this.round = false,
    this.much,
    this.place,
  });
  final TexRect rect;
  final int across;
  final double down;
  final bool round;
  final double Function(double u, double v)? much;
  final Vector3 Function(double u, double v)? place;
}

/// Paints [d]'s element skin over [px] (a page [size] square, [scale]
/// texels a texel) on [patches], and gives back a picture of only what
/// glows, black elsewhere (null: it has no element skin, and [px] is
/// untouched).
Uint32List? paintElementSkin(
  MonsterDesign d,
  Uint32List px,
  int size,
  int scale,
  List<ElementPatch> patches,
) {
  final kind = _pick(d, elementSkinSlot);
  if (elementOf(kind) == null) return null;
  final glow = 0xFF000000 | (d.colors['glow'] ?? elementGlow);
  final hot = 0xFF000000 | (d.colors['glowHot'] ?? elementHot);
  final deep = shadeColor(glow, 0.34);
  final out = Uint32List(size * size)..fillRange(0, size * size, 0xFF000000);
  final crust = photoTile('rubber');
  for (final (n, p) in patches.indexed) {
    final seed = 101 + n * 17;
    final r = p.rect;
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    // (Round what is one texel wide: a crack is never lost between two.)
    final texel = p.across / r.w;
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, v = (j + 0.5) / h;
        final at = (y0 + j) * size + x0 + i;
        final k = (p.much?.call(u, v) ?? 1.0).clamp(0.0, 1.0);
        final wrap = p.round ? p.across : 0;
        final gx = u * p.across, gy = v * p.down;
        // How hot this place is: 0 cold, 1 the middle of a crack.
        double heat;
        var char = 0.0;
        if (elementOf(kind) == 'water') {
          final q = p.place?.call(u, v);
          final x = q == null ? gx : q.x.abs();
          final (y, z) = q == null ? (gy, seed * 0.5) : (q.y, q.z);
          double wave(double f, int n) => _noise3(x * f, y * f, z * f, n);
          // Soaked: dark, with a cold shine that runs down it.
          var wet = mixColor(px[at], 0xFF041218, 0.24 * k);
          final slick = _smooth(0.66, 0.8, wave(1.7, 71)) * k;
          wet = mixColor(wet, 0xFFB8D8D8, 0.16 * slick);
          if (kind == 'waterSpots') {
            // Deep-sea lights: round, of every size, some gone out.
            final (off, id) = _stone3(x * 1.25, y * 1.25, z * 1.25, 83);
            final big = 0.13 + 0.2 * _hash(id, 5, 83);
            final lit = _hash(id, 6, 83) > 0.34 ? k : 0.0;
            final rim = 1 - _smooth(big, big + 0.1, off);
            wet = mixColor(wet, 0xFF02080C, 0.55 * rim * k);
            heat = lit * (1 - _smooth(big * 0.5, big * 0.95, off));
            heat = heat * (0.5 + 0.45 * _hash(id, 7, 83));
            heat = math.max(
              heat,
              0.2 * lit * (1 - _smooth(big, big + 0.3, off)),
            );
          } else {
            // Light coming up through water: a net of soft bright lines
            // that swells and thins.
            double bend(int n) => 0.9 * (wave(1.3, n) - 0.5);
            final edge = _crack3(x + bend(73), y + bend(74), z + bend(75), 89);
            final open = _smooth(0.3, 0.72, wave(0.5, 79)) * k;
            final line = 1 - _smooth(0.0, 0.1 + 0.16 * open, edge);
            heat =
                open *
                (0.86 * line * line + 0.12 * (1 - _smooth(0, 0.5, edge)));
          }
          var col = wet;
          if (heat > 0.02) {
            final lit = heat < 0.5
                ? mixColor(deep, glow, heat / 0.5)
                : mixColor(glow, hot, (heat - 0.5) / 0.5);
            final over = _smooth(0, 0.35, heat);
            col = mixColor(col, lit, over);
            out[at] = _to15(shadeColor(lit, over));
          }
          px[at] = _to15(col);
          continue;
        }
        if (kind == 'fireCracks') {
          final double edge, near;
          var fine = texel;
          if (p.place case final place?) {
            final q = place(u, v);
            // (How far it is to the next texel, whichever way.)
            fine = math.min(
              0.35,
              math.max(
                (place(u < 0.5 ? u + 1 / w : u - 1 / w, v) - q).length,
                (place(u, v < 0.5 ? v + 1 / h : v - 1 / h) - q).length,
              ),
            );
            final x = q.x.abs(), y = q.y, z = q.z;
            double bend(int n) => 0.8 * (_noise3(x * 2, y * 2, z * 2, n) - 0.5);
            edge = _crack3(x + bend(41), y + bend(42), z + bend(43), 47);
            near =
                0.75 * _noise3(x * 0.45, y * 0.45, z * 0.45, 61) +
                0.25 * _noise3(x * 1.4, y * 1.4, z * 1.4, 59) +
                // (Fire is never far under it: only the coolest parts close.)
                0.05;
          } else {
            final bend = _noise(gx * 2, gy * 2, seed + 1, wrap * 2) - 0.5;
            final bend2 = _noise(gx * 2, gy * 2, seed + 2, wrap * 2) - 0.5;
            edge = _crack(gx + 0.8 * bend, gy + 0.8 * bend2, seed, wrap);
            // (Wide and white-hot where the fire is close under the skin,
            // a hair's breadth and dull red away from it, shut elsewhere.)
            near =
                0.75 * _noise(gx * 0.45, gy * 0.45, seed + 3) +
                0.25 * _noise(gx * 1.4, gy * 1.4, seed + 7, 0);
          }
          final open = _smooth(0.42, 0.86, near + 0.12 * (k - 0.7)) * k;
          final wide = 0.02 + 0.1 * open;
          final line = 1 - _smooth(wide * 0.4, wide + fine * 0.5, edge);
          heat = line * (0.12 + 0.86 * open) * _smooth(0.0, 0.12, open);
          // (Its heat shows dull through the crust beside it.)
          heat = math.max(
            heat,
            0.24 * open * (1 - _smooth(wide, wide + 0.2, edge)),
          );
          char = k * (0.42 + 0.4 * open);
        } else {
          // Embers: hair tips burning, in clumps, and the coat singed
          // round them. Each is a short stroke along the hair.
          final clump = _noise(gx * 0.6, gy * 0.6, seed + 4);
          final near = _smooth(0.45, 0.8, clump) * k;
          final sx = gx * 7, col = sx.floor();
          final sy = gy * 2.4 + 3 * _hash(col, 3, seed), row = sy.floor();
          final h = _hash(col, row, seed + 5);
          final along = sy - row, off = (sx - col - 0.5).abs() * 2;
          final fine = 1 - _smooth(0.35, 0.95, off + 0.6 * along);
          heat = h > 1 - 0.5 * near
              ? fine * (0.35 + 0.65 * _hash(row, col, 9))
              : 0;
          heat = math.max(heat, 0.2 * _smooth(0.5, 1, near));
          char = 0.55 * near;
        }
        var col = px[at];
        if (char > 0) {
          var burnt = mixColor(col, 0xFF0C0808, char);
          if (kind == 'fireCracks' && crust != null) {
            burnt = crust.texel(burnt, i ~/ scale, j ~/ scale, gain: 0.35 * k);
          }
          col = burnt;
        }
        if (heat > 0) {
          final lit = heat < 0.45
              ? mixColor(deep, glow, heat / 0.45)
              : mixColor(glow, hot, (heat - 0.45) / 0.55);
          final over = _smooth(0, 0.3, heat);
          col = mixColor(col, lit, over);
          out[at] = _to15(shadeColor(lit, over));
        }
        px[at] = _to15(col);
      }
    }
  }
  return out;
}

int _mix3(int x, int y, int z) => x * 73856093 ^ y * 19349663 ^ z * 83492791;

/// [_noise] through a space.
double _noise3(double x, double y, double z, int seed) {
  final x0 = x.floor(), y0 = y.floor(), z0 = z.floor();
  final fx = _smooth(0, 1, x - x0), fy = _smooth(0, 1, y - y0);
  final fz = _smooth(0, 1, z - z0);
  var sum = 0.0;
  for (var c = 0; c < 8; c++) {
    final i = c & 1, j = (c >> 1) & 1, k = c >> 2;
    sum +=
        _hash(_mix3(x0 + i, y0 + j, z0 + k) & 0xFFFFFF, 0, seed) *
        (i == 1 ? fx : 1 - fx) *
        (j == 1 ? fy : 1 - fy) *
        (k == 1 ? fz : 1 - fz);
  }
  return sum;
}

/// [_crack] through a space of stones.
double _crack3(double x, double y, double z, int seed) {
  final cx = x.floor(), cy = y.floor(), cz = z.floor();
  var a = 9.0, b = 9.0;
  for (var c = 0; c < 27; c++) {
    final gx = cx + c % 3 - 1, gy = cy + c ~/ 3 % 3 - 1, gz = cz + c ~/ 9 - 1;
    final n = _mix3(gx, gy, gz) & 0xFFFFFF;
    final dx = x - gx - 0.1 - 0.8 * _hash(n, 1, seed);
    final dy = y - gy - 0.1 - 0.8 * _hash(n, 2, seed);
    final dz = z - gz - 0.1 - 0.8 * _hash(n, 3, seed);
    final d = math.sqrt(dx * dx + dy * dy + dz * dz);
    if (d < a) {
      b = a;
      a = d;
    } else if (d < b) {
      b = d;
    }
  }
  return b - a;
}

/// How far a place is from the middle of the nearest of a space of
/// scattered stones, and that stone's own number.
(double, int) _stone3(double x, double y, double z, int seed) {
  final cx = x.floor(), cy = y.floor(), cz = z.floor();
  var best = 9.0, id = 0;
  for (var c = 0; c < 27; c++) {
    final gx = cx + c % 3 - 1, gy = cy + c ~/ 3 % 3 - 1, gz = cz + c ~/ 9 - 1;
    final n = _mix3(gx, gy, gz) & 0xFFFFFF;
    final dx = x - gx - 0.15 - 0.7 * _hash(n, 1, seed);
    final dy = y - gy - 0.15 - 0.7 * _hash(n, 2, seed);
    final dz = z - gz - 0.15 - 0.7 * _hash(n, 3, seed);
    final d = dx * dx + dy * dy + dz * dz;
    if (d < best) {
      best = d;
      id = n;
    }
  }
  return (math.sqrt(best), id);
}

/// How far (x, y) is from the nearest edge between two of a field of
/// scattered stones (cells of one unit; [wrap]: x comes round again).
double _crack(double x, double y, int seed, int wrap) {
  final cx = x.floor(), cy = y.floor();
  var a = 9.0, b = 9.0;
  for (var j = -1; j <= 1; j++) {
    for (var i = -1; i <= 1; i++) {
      final gx = cx + i, gy = cy + j;
      final hx = wrap > 0 ? gx % wrap : gx;
      final px = gx + 0.1 + 0.8 * _hash(hx, gy, seed + 11);
      final py = gy + 0.1 + 0.8 * _hash(hx, gy, seed + 13);
      final d = math.sqrt((x - px) * (x - px) + (y - py) * (y - py));
      if (d < a) {
        b = a;
        a = d;
      } else if (d < b) {
        b = d;
      }
    }
  }
  return b - a;
}

// --------------------------------------------------------------- the flames

/// Where a flame stands: on [joint], at [at] (the monster's space, at
/// rest), out of the body along [out], [tall] metres high, [wide] times
/// as wide as a plain one. [group] 'back', 'tail' or 'paw' (water:
/// 'shell', 'claw'). [kind]: a 'flame', a 'jet' of water (both light
/// themselves and stand up), or a strand of 'weed' (lit like the body,
/// hanging down).
class ElementSeat {
  const ElementSeat(
    this.group,
    this.joint,
    this.at,
    this.out,
    this.tall, {
    this.wide = 1,
    this.kind = 'flame',
  });
  final String group, joint, kind;
  final Vector3 at, out;
  final double tall, wide;

  /// Lights itself (a flame, a jet).
  bool get lit => kind != 'weed';
}

/// The groups of seats [d]'s parts use.
Set<String> elementSeatGroups(MonsterDesign d) =>
    switch (_pick(d, elementPartsSlot)) {
      'fireTail' => const {'tail'},
      'fireBack' => const {'back'},
      'fireBackTail' => const {'back', 'tail'},
      'fireAll' => const {'back', 'tail', 'paw'},
      'waterWeed' => const {'weed'},
      'waterJets' => const {'jet'},
      'waterAll' => const {'weed', 'jet'},
      _ => const {},
    };

/// The flames' own picture: four different ones, side by side, each with
/// its tip at the top; clear round them.
const elementPageTexels = 64;
const _flameTiles = [
  TexRect(0, 0, 16, 64),
  TexRect(16, 0, 16, 64),
  TexRect(32, 0, 16, 64),
  TexRect(48, 0, 16, 64),
];

/// Paints the flames' picture in [d]'s colours, [scale] texels a texel.
Uint32List paintElementPage(MonsterDesign d, int scale) {
  final glow = 0xFF000000 | (d.colors['glow'] ?? elementGlow);
  final hot = 0xFF000000 | (d.colors['glowHot'] ?? elementHot);
  final deep = shadeColor(glow, 0.5);
  final size = elementPageTexels * scale;
  final px = Uint32List(size * size);
  final jets = elementOf(_pick(d, elementPartsSlot)) == 'water';
  for (final (n, r) in _flameTiles.indexed) {
    final w = (r.w * scale).round(), h = (r.h * scale).round();
    final x0 = (r.x * scale).round(), y0 = (r.y * scale).round();
    if (jets) {
      // A jet: a tight column at its foot that spreads as it climbs, frays
      // and breaks into drops.
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          final u = (i + 0.5) / w, up = 1 - (j + 0.5) / h;
          final mid = 0.5 + 0.05 * up * math.sin(up * 6 + n * 2.1);
          final wide = 0.12 + 0.36 * up * up;
          final off = (u - mid).abs() / wide;
          if (off >= 1) continue;
          // (Strings of water along the way it goes, further apart the
          // higher they get.)
          final run = _noise(u * 19 + n * 5, up * 3, 61 + n);
          final drop = _noise(u * 13 + n * 7, up * 17, 67 + n);
          final gone = _smooth(0.2, 1.0, up + 0.3 * off * up);
          if (0.6 * run + 0.4 * drop < 0.2 + 0.5 * gone) continue;
          final heat = (1 - 0.45 * off) * (0.12 + 0.95 * run);
          px[(y0 + j) * size + x0 + i] = _to15(
            heat < 0.3
                ? deep
                : heat < 0.62
                ? mixColor(deep, glow, _smooth(0.3, 0.5, heat))
                : mixColor(glow, hot, _smooth(0.62, 0.85, heat)),
          );
        }
      }
      continue;
    }
    // Each a big tongue and two smaller ones licking off beside it:
    // (foot, lean, height, half width).
    final tongues = [
      for (var q = 0; q < 3; q++)
        (
          0.5 + (q - 1) * 0.2 + 0.08 * (_hash(q, n, 3) - 0.5),
          (_hash(q, n, 5) - 0.5) * 0.34,
          q == 1 ? 0.97 : 0.5 + 0.28 * _hash(q, n, 7),
          q == 1 ? 0.27 : 0.17,
        ),
    ];
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < w; i++) {
        final u = (i + 0.5) / w, up = 1 - (j + 0.5) / h;
        var heat = 0.0;
        for (final (q, (foot, lean, tall, half)) in tongues.indexed) {
          final t = up / tall;
          if (t >= 1) continue;
          // (It winds as it climbs, and comes to a point.)
          final mid =
              foot +
              lean * t * t +
              0.09 * t * math.sin(t * 7 + n * 1.7 + q * 2.3);
          final wide =
              half *
              math.pow(1 - t, 0.75) *
              (0.72 + 0.5 * math.sin(math.pi * math.min(1, t * 1.7 + 0.12)));
          final rag = 0.045 * (_noise(u * 9, up * 14, 31 + n) - 0.5);
          final off = ((u - mid).abs() + rag) / wide;
          if (off >= 1) continue;
          heat = math.max(heat, (1 - off) * (1.25 - 0.95 * t));
        }
        if (heat <= 0.04) continue;
        final col = heat < 0.2
            ? deep
            : heat < 0.46
            ? mixColor(deep, glow, _smooth(0.2, 0.34, heat))
            : mixColor(glow, hot, _smooth(0.46, 0.74, heat));
        px[(y0 + j) * size + x0 + i] = _to15(col);
      }
    }
  }
  return px;
}

/// The joint of each of [seats]: `flame1`, `flame2`..., `jet1`...,
/// `weed1`...
List<String> elementJointNames(List<ElementSeat> seats) {
  final count = <String, int>{};
  return [
    for (final s in seats)
      '${s.kind}${count[s.kind] = (count[s.kind] ?? 0) + 1}',
  ];
}

/// The flames of [d] standing on [seats]: a joint each (`flame1`...) and a
/// piece on it. Weed is painted from [weed] on the body's own page
/// ([weedTexels] square).
({List<MonsterJoint> joints, List<MonsterPiece> pieces}) elementFlames(
  MonsterDesign d,
  List<ElementSeat> seats, {
  TexRect? weed,
  double weedTexels = 128,
}) {
  final joints = <MonsterJoint>[], pieces = <MonsterPiece>[];
  final names = elementJointNames(seats);
  for (final (n, s) in seats.indexed) {
    final name = names[n];
    joints.add(MonsterJoint(name, s.joint, s.at));
    if (!s.lit) {
      pieces.add(MonsterPiece(name, name, _strand(s, n, weed!, weedTexels)));
      continue;
    }
    final m = Mesher(s.at, texels: elementPageTexels.toDouble());
    final turn = _hash(n, 1, 17) * math.pi;
    // Three bent cards crossing on the flame's middle, so it is as full
    // from any side.
    for (var c = 0; c < 3; c++) {
      final a = turn + c * math.pi / 3;
      final tile = _flameTiles[(n + c) % 4];
      final k = c == 0 ? 1.0 : 0.74 + 0.2 * _hash(n, c, 19);
      final across = Vector3(math.cos(a), 0, math.sin(a));
      final off = Vector3(-math.sin(a), 0, math.cos(a));
      final half = s.tall * 0.2 * s.wide;
      const rows = 4;
      Vector3 at(int row, double x) {
        final t = row / rows;
        final bow = 0.1 * s.tall * math.sin(t * 3 + n + c * 2);
        // (Its foot a little way in, so none shows an edge.)
        return s.at +
            across * (x * half) +
            off * (bow * t) +
            Vector3(0, (t * k - 0.06) * s.tall, 0);
      }

      for (var row = 0; row < rows; row++) {
        final v0 = 1 - row / rows, v1 = 1 - (row + 1) / rows;
        final pts = [at(row, -1), at(row, 1), at(row + 1, 1), at(row + 1, -1)];
        m.face(
          pts,
          [tile.at(0, v0), tile.at(1, v0), tile.at(1, v1), tile.at(0, v1)],
          inside: (pts[0] + pts[2]) / 2 - off,
          sort: s.out.normalized() * (0.3 * s.tall),
        );
      }
    }
    final mesh = m.build();
    pieces.add(
      MonsterPiece(
        name,
        name,
        Mesh(
          positions: mesh.positions,
          normals: mesh.normals,
          uvs: mesh.uvs,
          indices: mesh.indices,
          // (Fire is its own light: none is baked into it.)
          colors: Uint32List(mesh.vertexCount)
            ..fillRange(0, mesh.vertexCount, 0xFFFFFFFF),
          sortOffsets: mesh.sortOffsets,
        ),
        glow: true,
      ),
    );
  }
  return (joints: joints, pieces: pieces);
}

/// A strand of weed on [s]: three ribbons of different lengths that hang
/// from one root, seen from both sides.
Mesh _strand(ElementSeat s, int n, TexRect t, double texels) {
  final m = Mesher(s.at, texels: texels);
  for (var c = 0; c < 3; c++) {
    final a = _hash(n, c, 27) * math.pi;
    final across = Vector3(math.cos(a), 0, math.sin(a));
    final off = Vector3(-math.sin(a), 0, math.cos(a));
    final long = s.tall * (c == 0 ? 1.0 : 0.5 + 0.35 * _hash(n, c, 29));
    final half = s.tall * 0.075 * s.wide;
    const rows = 2;
    Vector3 at(int row, double x) {
      final f = row / rows;
      final wide = half * (row == rows ? 0.12 : 1 - 0.35 * f);
      final bow = 0.07 * s.tall * math.sin(f * 4 + n + c * 2);
      return s.at +
          off * ((c - 1) * half * 0.8 + bow * f) +
          across * (x * wide + 0.05 * s.tall * math.sin(f * 5 + c) * f) -
          Vector3(0, f * long, 0);
    }

    for (var row = 0; row < rows; row++) {
      final v0 = row / rows, v1 = (row + 1) / rows;
      final pts = [at(row, -1), at(row, 1), at(row + 1, 1), at(row + 1, -1)];
      final uv = [t.at(0, v0), t.at(1, v0), t.at(1, v1), t.at(0, v1)];
      final mid = (pts[0] + pts[2]) / 2;
      for (final side in const [1.0, -1.0]) {
        m.face(
          pts,
          uv,
          inside: mid - off * side,
          sort: s.out.normalized() * (0.1 * s.tall),
        );
      }
    }
  }
  return m.build();
}

/// [clips] with [seats]' flames burning in them (the flames' joints are
/// the last of [joints]): each rises straight up whatever the body does,
/// leaning back the faster it moves, licking higher and lower, and is
/// smothered where the body lies on it. Weed hangs straight down the same
/// way, swings behind, and gathers up on the ground. A loop's flames come
/// round with it.
List<MonsterClip> burnClips(
  List<MonsterClip> clips,
  List<MonsterJoint> joints,
  List<ElementSeat> seats,
) {
  if (seats.isEmpty) return clips;
  final body = joints.sublist(0, joints.length - seats.length);
  final flames = joints.sublist(joints.length - seats.length);
  final bind = {for (final j in joints) j.name: j.bind};
  final burnt = [for (final c in clips) _burn(c, body, flames, bind, seats)];
  final ready = burnt.where((c) => c.id == 'battleIdle').firstOrNull;
  if (ready == null) return burnt;
  return [
    for (final c in burnt)
      if (c.loop) c else _joined(c, ready, body, flames),
  ];
}

/// [c] with its flames eased from and back to how they are on [ready]'s
/// first key, at each end where the body itself is as it is there: a move
/// played out of the battle idle and into it again has no jump in them.
MonsterClip _joined(
  MonsterClip c,
  MonsterClip ready,
  List<MonsterJoint> body,
  List<MonsterJoint> flames,
) {
  final last = c.times.length - 1;
  bool same(int key) => body.every((j) {
    final a = c.rotations[j.name], b = ready.rotations[j.name];
    if (a == null || b == null) return a == b;
    var dot = 0.0;
    for (var x = 0; x < 4; x++) {
      dot += a[key * 4 + x] * b[x];
    }
    return dot.abs() > 0.9999;
  });
  const over = 0.2;
  final from = same(0), to = same(last);
  if (!from && !to) return c;
  for (final f in flames) {
    final q = c.rotations[f.name]!, q0 = ready.rotations[f.name]!;
    final s = c.scales[f.name]!, s0 = ready.scales[f.name]!;
    for (var i = 0; i <= last; i++) {
      final t = c.times[i];
      var k = 0.0;
      if (from) k = math.max(k, 1 - _smooth(0, over, t));
      if (to) k = math.max(k, 1 - _smooth(0, over, c.times[last] - t));
      if (k <= 0) continue;
      var dot = 0.0;
      for (var x = 0; x < 4; x++) {
        dot += q[i * 4 + x] * q0[x];
      }
      final way = dot < 0 ? -k : k;
      var long = 0.0;
      for (var x = 0; x < 4; x++) {
        final v = q[i * 4 + x] * (1 - k) + q0[x] * way;
        q[i * 4 + x] = v;
        long += v * v;
      }
      long = math.sqrt(long);
      for (var x = 0; x < 4; x++) {
        q[i * 4 + x] /= long;
      }
      for (var x = 0; x < 3; x++) {
        s[i * 3 + x] += (s0[x] - s[i * 3 + x]) * k;
      }
    }
  }
  return c;
}

Quaternion _between(Vector3 a, Vector3 b) {
  final axis = a.cross(b);
  if (axis.length < 1e-9) return Quaternion.identity();
  return Quaternion.axisAngle(
    axis.normalized(),
    math.acos(a.dot(b).clamp(-1.0, 1.0)),
  );
}

MonsterClip _burn(
  MonsterClip c,
  List<MonsterJoint> body,
  List<MonsterJoint> flames,
  Map<String, Vector3> bind,
  List<ElementSeat> seats,
) {
  final n = c.times.length;
  final turns = [for (final _ in flames) Float32List(n * 4)];
  final sizes = [for (final _ in flames) Float32List(n * 3)];
  final was = List<Quaternion?>.filled(flames.length, null);
  // (Whole licks in a loop, so its end is its start.)
  double beat(double hz) {
    final k = c.loop ? math.max(1, (hz * c.duration).round()) : null;
    return 2 * math.pi * (k == null ? hz : k / c.duration);
  }

  final spots = <List<Vector3>>[];
  final worlds = <List<Quaternion>>[], ups = <List<double>>[];
  for (var i = 0; i < n; i++) {
    final at = <String, (Vector3, Quaternion)>{};
    for (final j in body) {
      final r = c.rotations[j.name];
      final q = r == null
          ? Quaternion.identity()
          : Quaternion(r[i * 4], r[i * 4 + 1], r[i * 4 + 2], r[i * 4 + 3]);
      final up = j.parent;
      final moved = up == null ? c.rootPlace : c.places[j.name];
      final here = moved != null
          ? Vector3(moved[i * 3], moved[i * 3 + 1], moved[i * 3 + 2])
          : j.bind - bind[up]!;
      if (up == null) {
        at[j.name] = (here, q);
      } else {
        final (pp, pq) = at[up]!;
        at[j.name] = (pp + _turn(pq, here), pq * q);
      }
    }
    spots.add([
      for (final f in flames)
        () {
          final (pp, pq) = at[f.parent]!;
          return pp + _turn(pq, f.bind - bind[f.parent]!);
        }(),
    ]);
    worlds.add([for (final f in flames) at[f.parent]!.$2]);
    ups.add([
      for (final (k, f) in flames.indexed)
        _turn(at[f.parent]!.$2, seats[k].out.normalized()).y,
    ]);
  }
  final top = Vector3(0, 1, 0);
  for (var k = 0; k < flames.length; k++) {
    final s = seats[k];
    final phase = 2 * math.pi * _hash(k, 2, 23);
    final slow = beat(2.1 + 0.8 * _hash(k, 3, 23));
    final fast = beat(4.6 + 1.6 * _hash(k, 4, 23));
    for (var i = 0; i < n; i++) {
      final t = c.times[i];
      // Blown back by how fast its seat goes (smoothed over a few keys).
      Vector3 spot(int key) => c.loop
          ? spots[(key % (n - 1) + (n - 1)) % (n - 1)][k]
          : spots[key.clamp(0, n - 1)][k];
      final wind = (spot(i + 2) - spot(i - 2)) * (monsterClipFps / 4);
      if (c.rootSpeed != null) wind.z += c.rootSpeed!;
      final rise = 3.2 * math.sqrt(s.tall);
      var way = Vector3(
        -wind.x / rise + 0.16 * math.sin(slow * t + phase),
        1,
        -wind.z / rise + 0.13 * math.cos(slow * t + phase * 1.7),
      );
      final weed = s.kind == 'weed';
      if (weed) {
        // (Its foot trails, not its top.)
        way = Vector3(-way.x * 0.6, 1, -way.z * 0.6);
      }
      final flat = math.sqrt(way.x * way.x + way.z * way.z);
      // (However fast, it never lies quite flat.)
      if (flat > 1.5) way = Vector3(way.x * 1.5 / flat, 1, way.z * 1.5 / flat);
      way.normalize();
      final under = worlds[i][k];
      var q = (under.conjugated() * _between(top, way))..normalize();
      final p = was[k];
      if (p != null && p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
        q = Quaternion(-q.x, -q.y, -q.z, -q.w);
      }
      was[k] = q;
      turns[k][i * 4] = q.x;
      turns[k][i * 4 + 1] = q.y;
      turns[k][i * 4 + 2] = q.z;
      turns[k][i * 4 + 3] = q.w;
      if (weed) {
        // (What reaches the ground lies in a heap on it.)
        final room = ((spots[i][k].y - 0.02 * s.tall) / s.tall).clamp(
          0.05,
          1.0,
        );
        sizes[k][i * 3] = 1;
        sizes[k][i * 3 + 1] = room;
        sizes[k][i * 3 + 2] = 1;
        continue;
      }
      // (Under the body it is put out.)
      final free = 0.05 + 0.95 * _smooth(-0.35, 0.15, ups[i][k]);
      // (Water comes in spurts, each vent in its own time.)
      final lick = s.kind == 'jet'
          ? 0.78 +
                0.4 * math.sin(slow * t + phase) +
                0.08 * math.sin(fast * t + phase * 2.3)
          : 1 +
                0.17 * math.sin(slow * t + phase) +
                0.13 * math.sin(fast * t + phase * 2.3);
      final girth = 1 - 0.1 * math.sin(fast * t + phase * 2.3);
      sizes[k][i * 3] = girth * free;
      sizes[k][i * 3 + 1] = lick * free;
      sizes[k][i * 3 + 2] = girth * free;
    }
  }
  return MonsterClip(
    id: c.id,
    label: c.label,
    duration: c.duration,
    loop: c.loop,
    group: c.group,
    times: c.times,
    rotations: {
      ...c.rotations,
      for (final (k, f) in flames.indexed) f.name: turns[k],
    },
    rootPlace: c.rootPlace,
    events: c.events,
    rootSpeed: c.rootSpeed,
    rootOffset: c.rootOffset,
    places: c.places,
    scales: {
      ...c.scales,
      for (final (k, f) in flames.indexed) f.name: sizes[k],
    },
    effects: c.effects,
  );
}

/// [v] turned by [q] the way a node's matrix turns it.
Vector3 _turn(Quaternion q, Vector3 v) => q.conjugated().rotated(v);

// -------------------------------------------------------------- the effect

/// The effects that stay on [d], over [spots] (an attach point or joint,
/// and how many metres of the monster it covers there).
List<MonsterWornEffect> elementEffects(
  MonsterDesign d,
  List<(String, double)> spots, {
  String mouth = 'mouth',
  double mouthMetres = 1,
}) => switch (_pick(d, elementEffectSlot)) {
  'fireEmbers' => [
    for (final (n, (at, metres)) in spots.indexed)
      (
        effect: 'coat_embers',
        at: at,
        metres: metres,
        // (None in step with the next.)
        start: (n * 1.07) % 2.4,
        colour: 0xFF000000 | (d.colors['glow'] ?? elementGlow),
      ),
  ],
  final wet when elementOf(wet) == 'water' => [
    if (wet != 'waterFroth')
      for (final (n, (at, metres)) in spots.indexed)
        (
          effect: 'coat_drips',
          at: at,
          metres: metres,
          start: (n * 1.07) % 2.4,
          colour: 0xFF000000 | (d.colors['glow'] ?? waterGlow),
        ),
    if (wet != 'waterDrips')
      (
        effect: 'mouth_froth',
        at: mouth,
        metres: mouthMetres,
        start: 0.0,
        colour: 0xFF000000 | (d.colors['glow'] ?? waterGlow),
      ),
  ],
  _ => const [],
};

/// The colour each effect that stays on a monster is made in.
const _effectHome = {'coat_drips': waterGlow, 'mouth_froth': waterGlow};

/// The version of [effect] a game pack carries that is nearest to
/// [colour]: the effect itself where that is its own, or one of its
/// `shootingTints`.
String elementEffectTinted(String effect, int colour) {
  double far(int c) {
    double d(int s) => (((c >> s) & 255) - ((colour >> s) & 255)).toDouble();
    return d(16) * d(16) + d(8) * d(8) + d(0) * d(0);
  }

  var best = effect, least = far(_effectHome[effect] ?? elementGlow);
  for (final t in vfx.shootingTints.entries) {
    if (far(t.value) < least) {
      best = '${effect}_${t.key}';
      least = far(t.value);
    }
  }
  return best;
}

/// What a game reads of [d]'s element (its file's `game.element`).
Map<String, Object?> elementFacts(MonsterDesign d, List<ElementSeat> seats) {
  String hex(int c) => '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  final picks = {for (final s in elementSlots) s.id: _pick(d, s)};
  final names = elementJointNames(seats);
  return {
    'elements': [
      ...{for (final o in picks.values) ?elementOf(o)},
    ],
    'skin': picks['elementSkin'],
    'parts': picks['elementParts'],
    'effect': picks['elementEffect'],
    'glow': hex(d.colors['glow'] ?? elementGlow),
    'glowHot': hex(d.colors['glowHot'] ?? elementHot),
    // (A list for each kind it can have.)
    for (final kind in [
      if (picks.values.any((o) => elementOf(o) == 'water')) ...[
        'jet',
        'weed',
      ] else
        'flame',
    ])
      kind == 'weed' ? kind : '${kind}s': [
        for (final (n, s) in seats.indexed)
          if (s.kind == kind)
            {
              'joint': names[n],
              'on': s.joint,
              'group': s.group,
              'metres': (s.tall * 1000).round() / 1000,
            },
      ],
  };
}
