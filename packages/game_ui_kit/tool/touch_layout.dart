// Works out lib/src/touch_layout_data.dart: for every racing HUD style,
// which of its pieces would lie under a thumb and where they go instead,
// where everything goes on a narrow screen, and where there is room for
// pause, change car and back on the road.
//   dart run tool/touch_layout.dart     (after changing a style's layout,
//   the size of a piece in it, or touchPlaces; the test says when)
import 'dart:io';
import 'dart:math' as math;

import 'package:game_ui_kit/game_ui_kit.dart';

const high = touchScreenHigh + 0.0;

class Box {
  Box(this.x, this.y, this.w, this.h);
  final double x, y, w, h;
  double get r => x + w;
  double get b => y + h;
  bool hits(Box o, [double g = 0]) =>
      x < o.r + g && o.x < r + g && y < o.b + g && o.y < b + g;
  Box join(Box o) {
    final nx = math.min(x, o.x), ny = math.min(y, o.y);
    return Box(nx, ny, math.max(r, o.r) - nx, math.max(b, o.b) - ny);
  }
}

/// What a player looks at most, first: the last ones go when a narrow
/// screen has no room.
const wanted = [
  'speedo', 'speed_digital', 'position', 'lap', 'time', 'boost', //
  'map_flat', 'map_tilted', 'map_outline', 'map_line', 'gear', 'tacho',
  'progress', 'objective', 'rev_lights', 'fuel', 'leaderboard_row',
];
int rank(Map l) {
  if (l['kind'] == 'time' && l['frame'] != 'time') return 98;
  final i = wanted.indexOf(l['kind'] as String);
  return i < 0 ? 99 : i;
}

typedef Found = ({
  Map<int, TouchPlace> pieces,
  Map<String, (String, num, num)> small,
});

class Solver {
  Solver(this.s) {
    pieces = {
      for (final p
          in s is RetroStyle
              ? [
                  ...racingThemedPieces(racingThemes.first),
                  ...racingMoreThemedPieces(racingThemes.first),
                  ...plainPieces(),
                ]
              : s.pieces())
        p.id: p,
    };
  }
  final HudStyle s;
  late final Map<String, UiPiece> pieces;
  late final lines = s.layout();
  late final double k = s.designHeight / touchScreenHigh;

  /// Line [i] on a screen [wide] points wide, [size] times its size.
  Box own(int i, double wide, double size) {
    final l = lines[i], p = pieces[l['id']]!, c = l['scale']! as double;
    var h = p.height.toDouble();
    if (l['rows'] case final int n) {
      h += ((p as HudPiece).hud['rowStep']! as num) * (n - 1);
    }
    final off = (l['offset']! as List).cast<num>();
    return at(
      l['anchor']! as String,
      off[0] / k * size,
      off[1] / k * size,
      p.width * c * size / k,
      h * c * size / k,
      wide,
    );
  }

  static Box at(
    String anchor,
    double dx,
    double dy,
    double w,
    double h,
    double wide,
  ) {
    final a = anchor.toLowerCase();
    final x = a.contains('left')
        ? 0.0
        : (a.contains('right') ? wide - w : (wide - w) / 2);
    final y = a.startsWith('top')
        ? 0.0
        : (a.startsWith('bottom') ? high - h : (high - h) / 2);
    return Box(x + dx, y + dy, w, h);
  }

  /// Everything placed at [size] on a screen [wide] points wide, or null.
  /// [narrow]: the narrow screen's controls, and every piece placed anew.
  /// [drop]: leave out what has no room.
  Found? place(
    double wide,
    double size, {
    bool narrow = false,
    bool drop = false,
  }) {
    final by = narrow ? touchNarrowPlaces : touchPlaces;
    final btn = narrow ? touchNarrowScale : 1.0;
    final taken = <Box>[
      for (final spec in touchSpecs)
        if (spec.set == 'racing' && !spec.isKnob)
          if (by[spec.kind] case (final a, final x, final y))
            at(a, x + 0.0, y + 0.0, spec.w * btn, spec.h * btn, wide),
    ];
    final car = Box(
      wide / 2 - touchCar.halfWide,
      touchCar.top + 0.0,
      touchCar.halfWide * 2,
      (touchCar.foot - touchCar.top) + 0.0,
    );
    // Where the car is going: left clear when there is room elsewhere.
    final ahead = Box(wide / 2 - 110, 96, 220, 94);
    bool clear(Box b, [double g = 3]) =>
        !b.hits(car) && !taken.any((o) => o.hits(b, g));
    bool inside(Box b) =>
        b.x >= -8 && b.r <= wide + 8 && b.y >= -11 && b.b <= high + 8;

    Box? free(double w, double h, double px, double py, [double g = 3]) {
      Box? best;
      var d = double.infinity;
      final edge = narrow ? 2.0 : 8.0;
      for (var y = edge; y + h <= high - 2; y += 2) {
        for (var x = edge; x + w <= wide - edge; x += 2) {
          final b = Box(x, y, w, h);
          final e =
              (x + w / 2 - px).abs() +
              (y + h / 2 - py).abs() * 1.4 +
              (b.hits(ahead) ? 260 : 0);
          if (e >= d || !clear(b, g)) continue;
          best = b;
          d = e;
        }
      }
      return best;
    }

    final found = <int, TouchPlace>{};
    num tidy(double v) => s is RetroStyle ? v.round() : (v * 10).round() / 10;
    void put(int i, Box b) {
      // Kept to the edge it is nearest.
      final m = b.x + b.w / 2;
      final low = b.y + b.h / 2 > high * 0.6;
      final side = m < wide * 0.36 ? 'Left' : (m > wide * 0.64 ? 'Right' : '');
      final x = side == 'Left'
          ? b.x
          : (side == 'Right' ? b.r - wide : m - wide / 2);
      found[i] = (
        '${low ? 'bottom' : 'top'}$side',
        tidy(x * k),
        tidy((low ? b.b - high : b.y) * k),
        ((lines[i]['scale']! as double) * size * 1000).round() / 1000,
      );
    }

    final small = <String, (String, num, num)>{};
    bool button(String kind, double px, double py) {
      final n = touchSpecOf(kind).w * btn;
      final b = free(n, n, px, py);
      if (b == null) return false;
      taken.add(b);
      final m = b.x + n / 2;
      final (a, x) = m < wide * 0.36
          ? ('topLeft', b.x)
          : m > wide * 0.64
          ? ('topRight', b.r - wide)
          : ('top', m - wide / 2);
      small[kind] = (a, (x * 10).round() / 10, (b.y * 10).round() / 10);
      return true;
    }

    // Pieces of one corner that touch each other stay together.
    final boxes = [for (var i = 0; i < lines.length; i++) own(i, wide, size)];
    final full = [for (var i = 0; i < lines.length; i++) own(i, wide, 1)];
    final groups = <List<int>>[];
    for (var i = 0; i < lines.length; i++) {
      final near = [
        for (final g in groups)
          if (g.any(
            (j) =>
                lines[j]['anchor'] == lines[i]['anchor'] &&
                boxes[j].hits(boxes[i], 8),
          ))
            g,
      ];
      final g = [for (final n in near) ...n, i];
      groups
        ..removeWhere(near.contains)
        ..add(g);
    }
    final todo = <List<int>>[];
    if (narrow) {
      if (!button('touch_pause', wide - 26, 26)) return null;
      todo.addAll(groups);
    } else {
      // Those in nobody's way stay as they are.
      for (final g in groups) {
        if (g.every((i) => clear(full[i], 0))) {
          taken.addAll([for (final i in g) full[i]]);
        } else {
          todo.add(g);
        }
      }
      if (!button('touch_pause', wide - 38, 34)) return null;
    }
    int first(List<int> g) => g.map((i) => rank(lines[i])).reduce(math.min);
    todo.sort((a, b) => first(a).compareTo(first(b)));

    bool group(List<int> g, {required bool split}) {
      final all = [for (final i in g) boxes[i]].reduce((a, b) => a.join(b));
      Box? b;
      if (narrow && inside(all) && clear(all) && !all.hits(ahead)) {
        b = all;
      } else {
        b = free(all.w, all.h, all.x + all.w / 2, all.y + all.h / 2);
      }
      // (Far from where it was is no place for a whole cluster.)
      if (b == null) {
        if (!split || g.length == 1) return false;
        final one = [...g]
          ..sort((x, y) => rank(lines[x]).compareTo(rank(lines[y])));
        var ok = true;
        for (final i in one) {
          if (!group([i], split: false)) {
            ok = false;
            if (!drop) return false;
          }
        }
        return ok || drop;
      }
      for (final i in g) {
        final o = boxes[i];
        final to = Box(b.x + o.x - all.x, b.y + o.y - all.y, o.w, o.h);
        put(i, to);
        taken.add(to);
      }
      return true;
    }

    // Back on the road before the pieces nobody misses.
    var reset = false;
    for (final g in todo) {
      if (!reset && first(g) > 10) {
        reset = button('touch_reset', wide - 38, 110);
        if (!reset) return null;
      }
      if (!group(g, split: true) && !drop) return null;
    }
    if (!reset && !button('touch_reset', wide - 38, 110)) return null;
    if (!button('touch_change_car', wide - 38, 110)) return null;
    return (pieces: found, small: small);
  }
}

void main() {
  const file = 'lib/src/touch_layout_data.dart';
  final old = File(file).readAsStringSync();
  const start = 'const touchRoomOf = <String, TouchRoom>{';
  final out = StringBuffer(old.substring(0, old.indexOf(start)));
  out.writeln(start);
  for (final s in racingStyles) {
    final solver = Solver(s), pixel = s is RetroStyle;
    // As big as there is room for. (Pixel art keeps whole dots: on 1080
    // lines 2/3 is three to a dot.)
    Found? wide, narrow;
    for (var q = 1.0; wide == null && q > 0.6; q -= 0.04) {
      wide = solver.place(touchScreenWide + 0.0, q);
      if (pixel) break;
    }
    wide ??= solver.place(touchScreenWide + 0.0, pixel ? 1 : 0.7, drop: true);
    for (var q = pixel ? 2 / 3 : 0.92; narrow == null && q > 0.66; q -= 0.04) {
      narrow = solver.place(touchNarrowWide + 0.0, q, narrow: true);
    }
    for (var q = 0.7; narrow == null && q > 0.5; q -= 0.05) {
      narrow = solver.place(
        touchNarrowWide + 0.0,
        pixel ? 2 / 3 : q,
        narrow: true,
        drop: true,
      );
    }
    if (wide == null || narrow == null) {
      throw StateError('${s.id}: no room (wide $wide, narrow $narrow)');
    }
    out.writeln("  '${s.id}': (");
    for (final (name, f) in [('moved', wide), ('narrow', narrow)]) {
      out.writeln('    $name: {');
      for (final i in f.pieces.keys.toList()..sort()) {
        final (a, x, y, c) = f.pieces[i]!;
        out.writeln(
          "      $i: ('$a', $x, $y, $c), // ${solver.lines[i]['kind']}",
        );
      }
      out.writeln('    },');
    }
    for (final (name, f) in [('places', wide), ('narrowPlaces', narrow)]) {
      out.writeln('    $name: {');
      for (final e in f.small.entries) {
        final (a, x, y) = e.value;
        out.writeln("      '${e.key}': ('$a', $x, $y),");
      }
      out.writeln('    },');
    }
    out.writeln('  ),');
    final gone = [
      for (var i = 0; i < solver.lines.length; i++)
        if (!narrow.pieces.containsKey(i)) solver.lines[i]['kind'],
    ];
    stdout.writeln(
      '${s.id}: moved ${wide.pieces.values.map((p) => p.$4).toSet()}, '
      'narrow ${narrow.pieces.values.map((p) => p.$4).toSet()}, no room for $gone',
    );
  }
  out.writeln('};');
  File(file).writeAsStringSync('$out');
}
