// Works out lib/src/touch_layout_data.dart: for every racing HUD style,
// which of its pieces would lie under a thumb and where they go instead,
// and where there is room for pause and back on the road.
//   dart run tool/touch_layout.dart     (after changing a style's layout,
//   the size of a piece in it, or touchPlaces; the test says when)
import 'dart:io';
import 'dart:math' as math;

import 'package:game_ui_kit/game_ui_kit.dart';

const wide = touchScreenWide + 0.0, high = touchScreenHigh + 0.0;
const gap = 8.0;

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

/// A [w] by [h] thing put at ([dx], [dy]) from [anchor], in points.
Box boxAt(String anchor, double dx, double dy, double w, double h) {
  final a = anchor.toLowerCase();
  final x = a.contains('left')
      ? 0.0
      : (a.contains('right') ? wide - w : (wide - w) / 2);
  final y = a.startsWith('top')
      ? 0.0
      : (a.startsWith('bottom') ? high - h : (high - h) / 2);
  return Box(x + dx, y + dy, w, h);
}

void main() {
  final out = StringBuffer('''
// Made by tool/touch_layout.dart: where each racing HUD style has room
// for thumbs. Do not edit by hand.

/// [moved]: lines of the style's layout (by index) that would lie under a
/// thumb: anchor, offset (dots of its designHeight) and scale instead.
/// [places]: anchor and offset (points) of the small buttons.
typedef TouchRoom = ({
  Map<int, (String, num, num, double)> moved,
  Map<String, (String, num, num)> places,
});

const touchRoomOf = <String, TouchRoom>{
''');
  for (final s in racingStyles) {
    final pieces = {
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
    final k = s.designHeight / touchScreenHigh;
    final lines = s.layout();
    (double, double) sizeOf(Map l, double scale) {
      final p = pieces[l['id']]!;
      var h = p.height.toDouble();
      if (l['rows'] case final int n) {
        h += (p as HudPiece).hud['rowStep']! as num > 0
            ? (p.hud['rowStep']! as num) * (n - 1)
            : 0;
      }
      return (p.width * scale / k, h * scale / k);
    }

    Box boxOf(Map l) {
      final off = (l['offset'] as List).cast<num>();
      final (w, h) = sizeOf(l, l['scale'] as double);
      return boxAt(l['anchor'] as String, off[0] / k, off[1] / k, w, h);
    }

    final thumbs = [
      for (final spec in touchSpecs)
        if (spec.set == 'racing' && !spec.isKnob)
          if (touchPlaces[spec.kind] case (final a, final x, final y))
            boxAt(a, x + 0.0, y + 0.0, spec.w + 0.0, spec.h + 0.0),
    ];
    final boxes = [for (final l in lines) boxOf(l)];
    final placed = <Box>[...thumbs];
    final moved = <int, (String, num, num, double)>{};
    // The clusters at the foot of the screen, left to right.
    final low = <String, List<int>>{
      'bottomLeft': [],
      'bottom': [],
      'bottomRight': [],
    };
    final under = <String, List<int>>{};
    for (var i = 0; i < lines.length; i++) {
      final at = low[lines[i]['anchor']];
      if (at != null) {
        at.add(i);
      } else if (thumbs.any((t) => t.hits(boxes[i], 2))) {
        (under[lines[i]['anchor'] as String] ??= []).add(i);
      } else {
        placed.add(boxes[i]);
      }
    }
    num tidy(double v) => s is RetroStyle ? v.round() : (v * 10).round() / 10;
    void put(int i, Box b, double scale, bool centred) {
      // Kept to the edge it is nearest.
      final m = b.x + b.w / 2;
      final low = b.y + b.h / 2 > high * 0.6;
      final side = centred
          ? ''
          : m < wide * 0.36
          ? 'Left'
          : (m > wide * 0.64 ? 'Right' : '');
      final x = side == 'Left'
          ? b.x
          : (side == 'Right' ? b.r - wide : m - wide / 2);
      moved[i] = (
        '${low ? 'bottom' : 'top'}$side',
        tidy(x * k),
        tidy((low ? b.b - high : b.y) * k),
        ((lines[i]['scale'] as double) * scale * 1000).round() / 1000,
      );
    }

    Box of(List<int> g) =>
        [for (final i in g) boxes[i]].reduce((a, b) => a.join(b));
    void putGroup(
      List<int> g,
      double x,
      double y,
      double scale, {
      bool centred = false,
    }) {
      final all = of(g);
      for (final i in g) {
        final b = boxes[i];
        put(
          i,
          Box(
            x + (b.x - all.x) * scale,
            y + (b.y - all.y) * scale,
            b.w * scale,
            b.h * scale,
          ),
          scale,
          centred,
        );
      }
      placed.add(Box(x, y, all.w * scale, all.h * scale));
    }

    // Between the thumbs, the same room each side of the middle.
    final left = thumbs
        .where((t) => t.r < wide / 2)
        .map((t) => t.r)
        .reduce(math.max);
    final right = thumbs
        .where((t) => t.x > wide / 2)
        .map((t) => t.x)
        .reduce(math.min);
    final room = 2 * (math.min(wide / 2 - left, right - wide / 2) - gap);
    final row = [
      for (final g in low.values)
        if (g.isNotEmpty) g,
    ];
    final least = s is RetroStyle ? 1.0 : 0.72;
    final aside = <List<int>>[];
    double total() =>
        row.fold(0.0, (a, g) => a + of(g).w) + gap * (row.length - 1);
    while (row.length > 1 && room / total() < least) {
      // The smallest cluster goes elsewhere.
      row.sort((a, b) => of(a).x.compareTo(of(b).x));
      final small = row.reduce((a, b) => of(a).w <= of(b).w ? a : b);
      row.remove(small);
      aside.add(small);
    }
    if (row.isNotEmpty) {
      final sc = math.min(1.0, room / total());
      var x = wide / 2 - total() * sc / 2;
      for (final g in row) {
        final b = of(g);
        putGroup(g, x, high - gap - b.h * sc, sc, centred: true);
        x += (b.w + gap) * sc;
      }
    }

    /// The free place for a [w] by [h] thing nearest ([px], [py]).
    Box? free(double w, double h, double px, double py) {
      Box? best;
      var d = double.infinity;
      for (var y = gap; y + h <= high - gap; y += 3) {
        for (var x = 12.0; x + w <= wide - 12; x += 3) {
          final b = Box(x, y, w, h);
          final e = (x + w / 2 - px).abs() + (y + h / 2 - py).abs() * 1.4;
          if (e >= d || placed.any((o) => o.hits(b, 6))) continue;
          best = b;
          d = e;
        }
      }
      return best;
    }

    final places = <String, (String, num, num)>{};
    void small(String kind, double px, double py) {
      final b =
          free(44, 44, px, py) ??
          (throw StateError('${s.id}: no room for $kind'));
      placed.add(b);
      final m = b.x + 22;
      places[kind] = m < wide * 0.36
          ? ('topLeft', b.x, b.y)
          : m > wide * 0.64
          ? ('topRight', b.r - wide, b.y)
          : ('top', m - wide / 2, b.y);
    }

    small('touch_pause', wide - 38, 34);
    for (final g in [...aside, ...under.values]) {
      final b = of(g);
      Box? at;
      var sc = 1.0;
      while (at == null && sc >= least) {
        at = free(b.w * sc, b.h * sc, b.x + b.w / 2, b.y + b.h / 2);
        if (at == null) sc -= 0.07;
      }
      if (at == null)
        throw StateError(
          '${s.id}: no room for ${[for (final i in g) lines[i]['kind']]}',
        );
      putGroup(g, at.x, at.y, sc);
    }
    small('touch_reset', wide - 38, 120);

    out.writeln("  '${s.id}': (\n    moved: {");
    for (final e in moved.entries) {
      final (a, x, y, c) = e.value;
      out.writeln(
        "      ${e.key}: ('$a', $x, $y, $c), // ${lines[e.key]['kind']}",
      );
    }
    out.writeln('    },\n    places: {');
    for (final e in places.entries) {
      final (a, x, y) = e.value;
      out.writeln("      '${e.key}': ('$a', ${x.round()}, ${y.round()}),");
    }
    out.writeln('    },\n  ),');
  }
  out.writeln('};');
  File('lib/src/touch_layout_data.dart').writeAsStringSync('$out');
}
