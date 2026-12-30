/// A building's window looks: panes nobody sees through, that say
/// nothing about the room behind them, so one look suits any house. Dark
/// glass, a plain warm glow, closed curtains, closed blinds, old dirty
/// glass; each by day and lit at night, any of them boarded over.
///
/// Two pictures drawn in code (spread into roomTextures), 512 texels
/// square, four rows of 128, each tiling along in four bays (a window
/// shows one bay, a shop front or a curved front a row of them):
///
/// * `wl_panes` (by day, shaded like a wall): glass with the grey sky and
///   a line of trees soft in it; curtains; blinds; dirty glass;
/// * `wl_panes_lit` (at night, unlit): a glow, brighter in the middle;
///   curtains, blinds and dirty glass with a lamp behind them.
///
/// Both in light greys: each pane's corner colour gives it its own.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'design.dart' show colourFromHex, colourHex;
import 'read.dart';
import 'skater_art.dart' show RoomTexture;

/// What a window's pane looks like (none of them seen through).
enum WindowLook {
  glass('Dark glass', 0),
  glow('Plain glow', 0),
  curtains('Curtains', 1),
  blinds('Blinds', 2),
  dirty('Dirty glass', 3);

  const WindowLook(this.label, this.row);
  final String label;

  /// Its row of both pictures (glass and glow share one: glass by day,
  /// a glow when lit; [glass] is never lit).
  final int row;
}

/// One window's own choice, over its building's.
class WindowPick {
  const WindowPick({this.look, this.lit, this.boards = false});

  /// null: its building's.
  final WindowLook? look;

  /// Lit when its building is (null: by its building's share).
  final bool? lit;

  /// Planks nailed over it.
  final bool boards;

  bool get isPlain => look == null && lit == null && !boards;

  WindowPick copyWith({
    WindowLook? Function()? look,
    bool? Function()? lit,
    bool? boards,
  }) => WindowPick(
    look: look == null ? this.look : look(),
    lit: lit == null ? this.lit : lit(),
    boards: boards ?? this.boards,
  );

  Map<String, Object?> toJson() => {
    if (look != null) 'look': look!.name,
    if (lit != null) 'lit': lit,
    if (boards) 'boards': true,
  };

  @override
  bool operator ==(Object other) =>
      other is WindowPick &&
      other.look == look &&
      other.lit == lit &&
      other.boards == boards;

  @override
  int get hashCode => Object.hash(look, lit, boards);
}

/// A building's windows: the looks they are shared among (none: the
/// older painted rooms), the curtains' and blinds' colour, how many are
/// lit at night, and single windows' own choices by number (0 first, in
/// `buildingPanes`' order).
class BuildingWindows {
  const BuildingWindows({
    this.looks = const [],
    this.cloth = 0xFFB9A88C,
    this.share = 0.75,
    this.picks = const {},
  });

  final List<WindowLook> looks;
  final int cloth;
  final double share;
  final Map<int, WindowPick> picks;

  /// Whether it is as buildings were before window looks.
  bool get isPlain => looks.isEmpty && picks.isEmpty;

  BuildingWindows copyWith({
    List<WindowLook>? looks,
    int? cloth,
    double? share,
    Map<int, WindowPick>? picks,
  }) => BuildingWindows(
    looks: looks ?? this.looks,
    cloth: cloth ?? this.cloth,
    share: share ?? this.share,
    picks: picks ?? this.picks,
  );

  /// With window [n]'s own choice [p].
  BuildingWindows withPick(int n, WindowPick p) => copyWith(
    picks: {
      for (final e in picks.entries)
        if (e.key != n) e.key: e.value,
      if (!p.isPlain) n: p,
    },
  );

  Map<String, Object?> toJson() => {
    'looks': [for (final l in looks) l.name],
    'cloth': colourHex(cloth),
    'share': share,
    if (picks.isNotEmpty)
      'picks': {
        for (final n in picks.keys.toList()..sort()) '$n': picks[n]!.toJson(),
      },
  };

  static BuildingWindows fromJson(Object? j) {
    if (j is! Map) return const BuildingWindows();
    WindowLook? look(Object? v) =>
        WindowLook.values.where((e) => e.name == v).firstOrNull;
    const plain = BuildingWindows();
    final picks = <int, WindowPick>{};
    if (j['picks'] case final Map m) {
      for (final e in m.entries) {
        final n = int.tryParse('${e.key}'), v = e.value;
        if (n == null || n < 0 || v is! Map) continue;
        final p = WindowPick(
          look: look(v['look']),
          lit: v['lit'] is bool ? v['lit'] as bool : null,
          boards: v['boards'] == true,
        );
        if (!p.isPlain) picks[n] = p;
      }
    }
    return BuildingWindows(
      looks: [
        if (j['looks'] case final List l)
          for (final v in l.toSet()) ?look(v),
      ],
      cloth: 0xFF000000 | (colourFromHex(j['cloth']) ?? plain.cloth),
      share: (numOf(j['share'])?.toDouble() ?? plain.share)
          .clamp(0.0, 1.0)
          .toDouble(),
      picks: picks,
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! BuildingWindows ||
        other.cloth != cloth ||
        other.share != share ||
        other.looks.length != looks.length ||
        other.picks.length != picks.length) {
      return false;
    }
    for (var i = 0; i < looks.length; i++) {
      if (other.looks[i] != looks[i]) return false;
    }
    return picks.entries.every((e) => other.picks[e.key] == e.value);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(looks),
    cloth,
    share,
    Object.hashAllUnordered([
      for (final e in picks.entries) Object.hash(e.key, e.value),
    ]),
  );
}

/// How a room's own window looks from inside (and its outside face): one
/// of the looks, in every window style and width. By day the light comes
/// in through it, at night it is dark glass or drawn cloth; both are in
/// the file and [night] is which one shows.
class InsideWindow {
  const InsideWindow(
    this.look, {
    this.cloth = 0xFFB9A88C,
    this.night = false,
    this.boards = false,
  });
  final WindowLook look;
  final int cloth;
  final bool night, boards;

  InsideWindow copyWith({
    WindowLook? look,
    int? cloth,
    bool? night,
    bool? boards,
  }) => InsideWindow(
    look ?? this.look,
    cloth: cloth ?? this.cloth,
    night: night ?? this.night,
    boards: boards ?? this.boards,
  );

  Map<String, Object?> toJson() => {
    'look': look.name,
    'cloth': colourHex(cloth),
    if (night) 'night': true,
    if (boards) 'boards': true,
  };

  static InsideWindow? fromJson(Object? j) {
    if (j is! Map) return null;
    final look = WindowLook.values
        .where((e) => e.name == j['look'])
        .firstOrNull;
    if (look == null) return null;
    return InsideWindow(
      look,
      cloth: 0xFF000000 | (colourFromHex(j['cloth']) ?? 0xFFB9A88C),
      night: j['night'] == true,
      boards: j['boards'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is InsideWindow &&
      other.look == look &&
      other.cloth == cloth &&
      other.night == night &&
      other.boards == boards;

  @override
  int get hashCode => Object.hash(look, cloth, night, boards);
}

/// The two pictures, their size, rows and bays along a row.
const windowPanesTexture = 'wl_panes', windowPanesLitTexture = 'wl_panes_lit';
const windowPanesSize = 512, windowPanesRows = 4, windowPanesBays = 4;

const _bay = windowPanesSize ~/ windowPanesBays;
const _tall = windowPanesSize ~/ windowPanesRows;

/// Soft noise from -1 to 1, repeating along x every picture's width.
double _soft(double x, double y, int seed) {
  double at(int ix, int iy, int px) {
    var h =
        ((ix % px) * 374761393 + iy * 668265263 + seed * 1274126177) &
        0x7fffffff;
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
    return ((h ^ (h >> 16)) & 0xffff) / 0x7fff - 1;
  }

  double layer(double cell) {
    final px = (windowPanesSize / cell).round();
    final fx = x / cell, fy = y / cell;
    final ix = fx.floor(), iy = fy.floor();
    double s(double t) => t * t * (3 - 2 * t);
    final a = s(fx - ix), b = s(fy - iy);
    final top = at(ix, iy, px) * (1 - a) + at(ix + 1, iy, px) * a;
    final low = at(ix, iy + 1, px) * (1 - a) + at(ix + 1, iy + 1, px) * a;
    return top * (1 - b) + low * b;
  }

  return layer(64) * 0.55 + layer(16) * 0.3 + layer(4) * 0.15;
}

double _ease(double a, double b, double v) {
  final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

int _grey(double k, [double r = 1, double g = 1, double b = 1]) {
  int c(double v) => (v * 255).round().clamp(0, 255);
  return 0xFF000000 | c(k * r) << 16 | c(k * g) << 8 | c(k * b);
}

/// The sky and the trees across the way, soft in the glass: 0 trees to
/// 1 sky. ([along] repeats with the picture.)
double _sky(int x, int y) {
  final a = x / windowPanesSize * math.pi * 2;
  // (Old glass is not quite flat: the picture in it wavers.)
  final wave = 2.0 * math.sin(y * 0.11 + math.sin(a * 2));
  double spike(double every, double shift) {
    final t = ((x + wave + shift) / every) % 1.0;
    return 1 - (t * 2 - 1).abs();
  }

  final line =
      74 +
      7 * math.sin(a * 3 + 1) -
      10 * spike(windowPanesSize / 19, 0) -
      6 * spike(windowPanesSize / 31, 9);
  return 1 - _ease(line - 16, line + 18, y.toDouble());
}

/// A closed pair of curtains at ([x], [y]) of a bay: how light its folds
/// are, and how near the slit where the two meet (0..1).
(double, double) _cloth(int x, int y, int bay) {
  final t = (x + 0.5) / _bay, half = t < 0.5 ? t : 1 - t;
  final sway = 1.6 * math.sin(y * 0.03 + bay);
  final f = half * _bay + sway;
  final fold =
      0.5 +
      0.32 * math.sin(f * 0.62 + bay * 1.7) +
      0.18 * math.sin(f * 0.27 + bay);
  // (Gathered on its rail: tighter, darker creases at the very top.)
  final rail = 1 - _ease(0, 14, y.toDouble());
  final slit = 1 - _ease(0.4, 2.4, (0.5 - half) * _bay);
  return (fold * (1 - rail * 0.35), slit);
}

/// A slat of a closed blind at height [y]: its light, top lip to
/// underside, and whether it is the thin gap under it.
(double, bool) _slat(int y) {
  final s = y % 8;
  return (1 - s * 0.045, s == 7);
}

Uint32List _day() {
  const n = windowPanesSize;
  final px = Uint32List(n * n);
  for (var y = 0; y < _tall; y++) {
    for (var x = 0; x < n; x++) {
      final bay = x ~/ _bay, bx = x % _bay, sky = _sky(x, y);
      void set(int row, int c) => px[(row * _tall + y) * n + x] = c;
      final down = y / _tall;
      final haze = _soft(x.toDouble(), y.toDouble(), 3);

      // Glass: sky over trees, and a wide pale band of light across it.
      final band = math.max(
        0.0,
        math.sin((x + y * 0.8) / n * math.pi * 4 + 0.6) - 0.55,
      );
      final glass =
          0.32 + sky * (0.31 - down * 0.08) + band * 0.16 + haze * 0.02;
      set(0, _grey(glass, 0.93, 1, 1.05));

      // Curtains: their folds, the glass over them giving back a little
      // of the sky.
      final (fold, slit) = _cloth(bx, y, bay);
      set(
        1,
        _grey(
          (0.56 + fold * 0.3) * (1 - slit * 0.55) + sky * 0.07 + haze * 0.02,
        ),
      );

      // Blinds: slats, two cords.
      final (slat, gap) = _slat(y);
      final cord = (bx - 26).abs() < 1 || (bx - 102).abs() < 1;
      set(
        2,
        _grey(
          (gap ? 0.42 : 0.8 * slat) * (cord ? 0.82 : 1) +
              sky * 0.06 +
              haze * 0.02,
        ),
      );

      // Dirty glass: the same sky and trees lost behind grime, thicker
      // down the pane and where rain has run.
      final run = _soft(x * 1.0, y * 0.08, 11);
      final grime = (0.5 + haze * 0.5 + down * 0.22 + run * 0.25).clamp(
        0.0,
        1.0,
      );
      set(
        3,
        _grey(
          (0.3 + sky * 0.24) * (1 - grime) + (0.5 + haze * 0.09) * grime,
          1,
          0.985,
          0.9,
        ),
      );
    }
  }
  return px;
}

Uint32List _night() {
  const n = windowPanesSize;
  final px = Uint32List(n * n);
  for (var y = 0; y < _tall; y++) {
    for (var x = 0; x < n; x++) {
      final bay = x ~/ _bay, bx = x % _bay;
      void set(int row, int c) => px[(row * _tall + y) * n + x] = c;
      final down = y / _tall;
      final haze = _soft(x.toDouble(), y.toDouble(), 5);
      // (The lamp behind: brightest in the bay's middle, a little high.)
      final dx = (bx + 0.5) / _bay - 0.5, dy = down - 0.42;
      final lamp = math.exp(-(dx * dx * 5 + dy * dy * 4.5));
      // (Its light reddens as it fades.)
      int glow(double k) => _grey(k, 1, 0.8 + 0.2 * k, 0.62 + 0.38 * k);

      set(0, glow(0.42 + 0.56 * lamp + haze * 0.02));

      final (fold, slit) = _cloth(bx, y, bay);
      final cloth = (0.3 + 0.5 * lamp) * (0.62 + fold * 0.42);
      set(1, glow(cloth + slit * 0.35 * lamp));

      final (slat, gap) = _slat(y);
      final cord = (bx - 26).abs() < 1 || (bx - 102).abs() < 1;
      set(
        2,
        glow(
          (0.3 + 0.42 * lamp) *
              (gap ? 1.4 : 0.78 + slat * 0.2) *
              (cord ? 0.8 : 1),
        ),
      );

      final run = _soft(x * 1.0, y * 0.08, 11);
      final grime = (0.35 + haze * 0.5 + down * 0.3 + run * 0.35).clamp(
        0.0,
        1.0,
      );
      set(3, glow((0.34 + 0.5 * lamp) * (1 - grime * 0.55)));
    }
  }
  return px;
}

/// The window looks' pictures by id.
final windowLookTextures = <String, RoomTexture>{
  windowPanesTexture: RoomTexture.made(
    windowPanesTexture,
    windowPanesSize,
    windowPanesSize,
    _day,
  ),
  windowPanesLitTexture: RoomTexture.made(
    windowPanesLitTexture,
    windowPanesSize,
    windowPanesSize,
    _night,
  ),
};
