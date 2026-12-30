/// Where the racing HUD's pieces go on a screen. The style's own layout
/// (`racing_hud.json`) says where it means them; the game leaves out what
/// it cannot fill, and moves a piece only when it would lie over another
/// one, over the touch controls or off the screen.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../exports/ui_export.dart';
import 'ui_kit.dart' show hudKindsKnown;

/// A piece as the game shows it: a line of the style's layout and what
/// it is for.
class HudItem {
  const HudItem(this.line, this.shows, this.size, this.ink);
  final HudLine line;
  final HudShows shows;

  /// Its frame's size in dots, and the part of it that is drawn.
  final Size size;
  final Rect ink;
}

enum HudShows { speed, lap, now, best, last, boost, map }

/// The style's [layout] as the game uses it. A gauge for revs, which the
/// driving has none of, becomes the style's gauge for speed in the same
/// place (and the number beside it goes, when that gauge has the number
/// in it). Without [laps] nothing of a race is shown. The best and the
/// last lap go under the time when the style has no place of its own for
/// them.
List<HudItem> hudPlan(
  HudStyleFile style,
  UiPieceFile? Function(String id) piece,
  Rect Function(String id, String? frame) inkOf, {
  required bool laps,
  HudRoom room = HudRoom.plain,
}) {
  final all = [
    for (final l in style.layout)
      if (l.show) l.on(room),
  ];
  final hasSpeedo = all.any((l) => l.kind == 'speedo');
  bool used(HudLine l) => switch (l.kind) {
    'tacho' => !hasSpeedo,
    'speedo' || 'speed_digital' || 'boost' => true,
    'time' => laps && const [null, 'time', 'lap', 'best'].contains(l.frame),
    _ => laps && hudKindsKnown.contains(l.kind),
  };
  // What is left in a corner moves up into it: sideways along its own
  // row, and all of it up or down.
  HudLine closed(HudLine l) {
    final corner = all.where((o) => o.anchor == l.anchor);
    final row = corner.where((o) => (o.dy - l.dy).abs() < 20);
    double gap(
      Iterable<HudLine> of,
      double Function(HudLine) edge,
      bool low,
      bool high,
    ) {
      if (!low && !high) return 0;
      double most(Iterable<HudLine> some) =>
          some.map(edge).reduce(low ? math.min : math.max);
      return most(of) - most(of.where(used));
    }

    return l.copyWith(
      dx: l.dx + gap(row, (o) => o.dx, l.left, l.right),
      dy: l.dy + gap(corner, (o) => o.dy, l.top, l.bottom),
    );
  }

  // (With thumbs on the screen the style has put each piece where there is
  // room for it: it stays.)
  final lines = [
    for (final l in all.where(used)) room == HudRoom.plain ? closed(l) : l,
  ];
  final out = <HudItem>[];
  void add(HudLine l, HudShows shows) {
    final p = piece(l.id);
    if (p == null) return;
    out.add(
      HudItem(
        l,
        shows,
        Size(p.width.toDouble(), p.height.toDouble()),
        inkOf(l.id, l.frame),
      ),
    );
  }

  var numberIn = false;
  for (final l in lines) {
    if (l.kind != 'speedo' && l.kind != 'tacho') continue;
    final id = style.pieceId('speedo');
    final to = l.copyWith(kind: 'speedo', id: id, frame: 'kmh');
    numberIn |= piece(id)?.slot('speed') != null;
    add(to, HudShows.speed);
  }
  HudItem? now, best;
  for (final l in lines) {
    switch (l.kind) {
      case 'speed_digital':
        if (!numberIn) {
          add(l.copyWith(frame: l.frame ?? 'kmh'), HudShows.speed);
        }
      case 'boost':
        add(l, HudShows.boost);
      case 'lap':
        add(l, HudShows.lap);
      case 'time':
        if (l.frame == 'best') {
          add(l, HudShows.best);
          best = out.last;
        } else if (l.frame == 'time' || l.frame == 'lap') {
          add(l, HudShows.now);
          now = out.last;
        }
      case 'lap_row':
        add(l.copyWith(frame: 'lap'), HudShows.last);
      case 'map_flat' || 'map_tilted' || 'map_outline' || 'map_line':
        add(l, HudShows.map);
    }
  }
  if (laps && now != null) {
    // Under (or, at the foot of the screen, over) the one before.
    HudLine beside(HudItem of, String kind, String frame) {
      final id = style.pieceId(kind);
      final p = piece(id)!;
      final ink = inkOf(id, frame);
      final s = of.line.scale;
      const gap = 5;
      final dy = of.line.bottom
          ? of.line.dy -
                (of.size.height - of.ink.top) * s +
                (p.height - ink.bottom) * s -
                gap
          : of.line.dy + of.ink.bottom * s - ink.top * s + gap;
      return of.line.copyWith(kind: kind, id: id, frame: frame, dy: dy);
    }

    if (best == null) {
      add(beside(now, 'time', 'best'), HudShows.best);
      best = out.last;
    }
    if (!out.any((i) => i.shows == HudShows.last)) {
      final own = piece(style.pieceId('time'))?.frame('last') != null;
      add(
        own ? beside(best, 'time', 'last') : beside(best, 'lap_row', 'lap'),
        HudShows.last,
      );
    }
  }
  return out;
}

/// A piece on the screen.
class HudPlaced {
  const HudPlaced(this.item, this.rect, this.dot);
  final HudItem item;

  /// Its whole frame, in logical pixels (its clear rim may hang over the
  /// screen's edge), and the size of one of its dots.
  final Rect rect;
  final double dot;

  /// What of it is drawn.
  Rect get ink => Rect.fromLTRB(
    rect.left + item.ink.left * dot,
    rect.top + item.ink.top * dot,
    rect.left + item.ink.right * dot,
    rect.top + item.ink.bottom * dot,
  );
}

/// Lays [items] out on [screen] (logical pixels, [ratio] of the display's
/// to one), clear of [taken] (touch controls, buttons) and inside [safe].
/// On a small screen the pieces are drawn larger than the style's height
/// asks, as far as they still fit where they belong.
List<HudPlaced> layOutHud(
  List<HudItem> items, {
  required double designHeight,
  required Size screen,
  required double ratio,
  bool pixels = false,
  HudRoom room = HudRoom.plain,
  List<Rect> taken = const [],
  EdgeInsetsLike safe = const EdgeInsetsLike(),
}) {
  if (items.isEmpty || screen.isEmpty) return const [];
  final base = screen.height / designHeight;
  // (Style dots a 720-line screen high: under about 0.72 points each,
  // small letters are hard to read in the hand.)
  // (Beside touch controls the style's own sizes: they are for a phone.)
  final want = room != HudRoom.plain
      ? base
      : math.max(base, math.min(base * 1.45, 0.76 * 720 / designHeight));
  final units = <double>{};
  if (pixels) {
    // Whole pixels a dot.
    for (var n = (want * ratio).floor().clamp(1, 99); n >= 1; n--) {
      units.add(n / ratio);
    }
  } else {
    for (final f in const [1.0, 0.92, 0.84, 0.76, 0.69, 0.62, 0.55, 0.48]) {
      units.add(want * f);
    }
  }
  List<HudPlaced>? best;
  var bestCost = double.infinity;
  for (final u in units) {
    final (placed, moved) = _at(
      items,
      u,
      screen,
      ratio,
      pixels,
      taken,
      safe,
      room == HudRoom.plain ? 0.6 : 2.5,
    );
    if (placed.length < items.length) continue;
    // (Beside touch controls there is less room: smaller sooner than over
    // the road.)
    final cost =
        moved / screen.height +
        (want / u - 1) * (room == HudRoom.touch ? 0.4 : 0.9);
    if (cost < bestCost) {
      bestCost = cost;
      best = placed;
    }
  }
  // (Nothing holds them all: as many as go on, in the layout's order.)
  return best ??
      _at(
        items,
        units.last,
        screen,
        ratio,
        pixels,
        taken,
        safe,
        room == HudRoom.plain ? 0.6 : 2.5,
      ).$1;
}

/// The room a phone's notch and corners take, logical pixels.
class EdgeInsetsLike {
  const EdgeInsetsLike({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });
  final double left, top, right, bottom;
}

(List<HudPlaced>, double) _at(
  List<HudItem> items,
  double unit,
  Size screen,
  double ratio,
  bool pixels,
  List<Rect> taken,
  EdgeInsetsLike safe,
  double hiding,
) {
  final inside = Rect.fromLTRB(
    safe.left + 2,
    safe.top + 2,
    screen.width - safe.right - 2,
    screen.height - safe.bottom - 2,
  );
  // The road ahead and the car: nothing is moved in front of them while
  // there is room elsewhere.
  final view = Rect.fromLTRB(
    screen.width * 0.3,
    screen.height * 0.26,
    screen.width * 0.7,
    screen.height * 0.92,
  );
  HudPlaced meant(HudItem item) {
    final l = item.line;
    var dot = unit * l.scale;
    if (pixels) dot = math.max(1, (dot * ratio).round()) / ratio;
    final w = item.size.width * dot, h = item.size.height * dot;
    final x = l.left
        ? safe.left
        : (l.right ? screen.width - safe.right - w : (screen.width - w) / 2);
    final y = l.top
        ? safe.top
        : (l.bottom
              ? screen.height - safe.bottom - h
              : (screen.height - h) / 2);
    return HudPlaced(
      item,
      Rect.fromLTWH(
        ((x + l.dx * unit) * ratio).round() / ratio,
        ((y + l.dy * unit) * ratio).round() / ratio,
        w,
        h,
      ),
      dot,
    );
  }

  final out = <HudPlaced>[];
  bool free(Rect ink) =>
      ink.left >= inside.left - 0.5 &&
      ink.top >= inside.top - 0.5 &&
      ink.right <= inside.right + 0.5 &&
      ink.bottom <= inside.bottom + 0.5 &&
      !taken.any((t) => t.overlaps(ink)) &&
      !out.any((o) => o.ink.overlaps(ink));
  double hides(Rect r) {
    final over = r.intersect(view);
    return over.width > 0 && over.height > 0
        ? over.width * over.height / (r.width * r.height)
        : 0;
  }

  // The least a [group] can be moved, together, to be in nobody's way
  // (null: it fits nowhere).
  (Offset, double)? room(List<HudPlaced> group) {
    final inks = [for (final p in group) p.ink];
    final all = inks.reduce((a, b) => a.expandToInclude(b));
    double cost(Offset by) =>
        by.distance +
        [for (final i in inks) hides(i.shift(by))].reduce(math.max) *
            screen.height *
            hiding;
    bool goes(Offset by) => inks.every((i) => free(i.shift(by)));
    if (goes(Offset.zero)) return (Offset.zero, cost(Offset.zero));
    if (all.width > inside.width || all.height > inside.height) return null;
    const step = 6.0;
    (Offset, double)? best;
    for (var y = inside.top; ; y += step) {
      y = math.min(y, inside.bottom - all.height);
      for (var x = inside.left; ; x += step) {
        x = math.min(x, inside.right - all.width);
        final by = Offset(
          ((x - all.left) * ratio).round() / ratio,
          ((y - all.top) * ratio).round() / ratio,
        );
        final c = cost(by);
        if (c < (best?.$2 ?? double.infinity) && goes(by)) best = (by, c);
        if (x >= inside.right - all.width) break;
      }
      if (y >= inside.bottom - all.height) break;
    }
    return best;
  }

  void put(List<HudPlaced> group, Offset by) => out.addAll([
    for (final p in group) HudPlaced(p.item, p.rect.shift(by), p.dot),
  ]);

  // What the style keeps together in a corner stays together; only when
  // that fits nowhere is each piece placed on its own.
  var moved = 0.0;
  for (final anchor in {for (final i in items) i.line.anchor}) {
    final group = [
      for (final i in items)
        if (i.line.anchor == anchor) meant(i),
    ];
    final apart = [
      for (final (k, p) in group.indexed)
        for (final o in group.skip(k + 1)) p.ink.overlaps(o.ink),
    ].contains(true);
    if (!apart) {
      if (room(group) case (final by, final cost)) {
        put(group, by);
        moved += cost;
        continue;
      }
    }
    for (final p in group) {
      if (room([p]) case (final by, final cost)) {
        put([p], by);
        moved += cost + (apart ? 0 : 20);
      }
    }
  }
  return (out, moved);
}
