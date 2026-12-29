// Review sheets of the touch controls: every control in every state over
// a road, a style a row, and a phone screen a style laid out from the
// files.
//   dart run tool/touch_sheet.dart <out dir> [<style id> ...]
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:game_ui_kit/smooth.dart';

import 'hud_style_sheets.dart' as hud;

/// A road from the car, daylight or dusk, [w] by [h].
Px road(int w, int h, {bool dusk = false}) {
  final g = Vg(w, h), hz = h * 0.42;
  g.rect(
    0,
    0,
    w + 0.0,
    hz,
    dusk
        ? vGrad(0, 0xFF1A1440, hz, 0xFFC85A6A)
        : vGrad(0, 0xFF5AA8E8, hz, 0xFFD8ECF4),
  );
  g.rect(
    0,
    hz,
    w + 0.0,
    h - hz,
    dusk
        ? vGrad(hz, 0xFF2A2A40, h + 0.0, 0xFF1C2430)
        : vGrad(hz, 0xFF8AA85A, h + 0.0, 0xFF5E8038),
  );
  g.poly(
    [w * 0.46, hz, w * 0.54, hz, w * 1.02, h + 0.0, w * -0.02, h + 0.0],
    dusk
        ? vGrad(hz, 0xFF54506A, h + 0.0, 0xFF34323E)
        : vGrad(hz, 0xFF9A9A9E, h + 0.0, 0xFF6A6A70),
  );
  for (final (a, b) in const [(0.02, 0.07), (0.13, 0.24), (0.38, 0.62)]) {
    final y0 = hz + (h - hz) * a, y1 = hz + (h - hz) * b;
    final k0 = w * 0.004 * (0.3 + a * 3), k1 = w * 0.004 * (0.3 + b * 3);
    g.poly([
      w / 2 - k0, y0, w / 2 + k0, y0, w / 2 + k1, y1, w / 2 - k1, y1, //
    ], solid(0xFFF0E8D0));
  }
  return g.toPx();
}

List<HudPiece> piecesOf(HudStyle s) => [
  for (final p
      in s is RetroStyle
          ? [
              ...racingThemedPieces(racingThemes.last),
              ...racingMoreThemedPieces(racingThemes.last),
              ...plainPieces(),
            ]
          : s.pieces())
    if (p is HudPiece) p,
];

/// A phone screen of style [s] from its line of racing_hud.json, [k] dots
/// a dot of the style: the race, and the touch controls of [set], some
/// under a thumb ([held]: a kind's frame).
Px phone(
  HudStyle s,
  Px bg,
  double k,
  Map<String, String> held, {
  bool narrow = false,
}) {
  final o = bg.copy();
  final all = {for (final p in piecesOf(s)) p.id: p};
  final shower = s is SmoothStyle ? hud.Shower(s) : null;
  final style = (racingHudIndex()['styles']! as List).cast<Map>().firstWhere(
    (e) => e['id'] == s.id,
  );
  for (final l in (style['layout'] as List).cast<Map>()) {
    final kind = l['kind'] as String;
    final touch = l['touch'] as Map?;
    if (touch != null && touch['set'] == 'action') continue;
    if (touch != null && touch['spare'] == true) continue;
    if (touch == null && l['show'] != true) continue;
    final at = {
      ...l,
      ...?(l[narrow ? 'withTouchNarrow' : 'withTouch'] as Map?),
    };
    if (touch == null && at['show'] != true) continue;
    final p = all[l['id']]!;
    Px px;
    if (touch != null || shower == null) {
      final f = held[kind] ?? l['frame'] as String?;
      px =
          p.frames[f == null
              ? 0
              : p.frameNames!.indexWhere(
                  (n) => n == f || n.startsWith('${f}_'),
                )];
    } else {
      px = shower.shown(
        kind,
        frame: l['frame'] as String?,
        rows: l['rows'] as int?,
      );
    }
    px = hudScaled(px, (at['scale'] as num) * k, smooth: s is SmoothStyle);
    final off = (at['offset'] as List).cast<num>();
    final a = (at['anchor'] as String).toLowerCase();
    final x = a.contains('left')
        ? 0
        : (a.contains('right') ? o.w - px.w : (o.w - px.w) ~/ 2);
    final y = a.startsWith('top')
        ? 0
        : (a.startsWith('bottom') ? o.h - px.h : (o.h - px.h) ~/ 2);
    hudBlit(o, px, x + (off[0] * k).round(), y + (off[1] * k).round());
  }
  return o;
}

/// The controls of a game on foot, and every state, in a strip.
Px strip(HudStyle s, int w, int h) {
  final all = {for (final p in piecesOf(s)) p.id: p};
  final o = Px(w, h);
  for (var i = 0; i < o.px.length; i++) {
    o.px[i] = s is SmoothStyle && s.dusk ? 0xFF3A3850 : 0xFF6E7A78;
  }
  var x = 10;
  void put(String kind, int frame, {String? on}) {
    final p = all[s.pieceId(kind)]!;
    final r = (((p.hud['touch']! as Map)['rect']) as List).cast<int>();
    Px small(HudPiece p, int f) => s is SmoothStyle
        ? hudScaled(hudScaled(p.frames[f], 0.6), 0.6)
        : hudScaled(p.frames[f], 2, smooth: false);
    final a = small(p, frame);
    hudBlit(o, a, x, (h - a.h) ~/ 2);
    if (on != null) {
      final b = small(all[s.pieceId(on)]!, frame);
      hudBlit(o, b, x + (a.w - b.w) ~/ 2, (h - b.h) ~/ 2);
    }
    x += a.w + (r[2] > 200 ? 0 : -2);
  }

  put('touch_stick', 0, on: 'touch_stick_knob');
  for (final k in const [
    'touch_jump',
    'touch_attack',
    'touch_use',
    'touch_talk',
    'touch_button_big',
    'touch_button_small',
  ]) {
    put(k, 0);
  }
  put('touch_jump', 1);
  put('touch_boost', 0);
  put('touch_drift', 1);
  put('touch_reset', 1);
  for (var k = 0; k < 3; k++) {
    put('touch_change_car', k);
  }
  return o;
}

/// The car a race is seen from behind, where the layouts expect it.
void car(Px o) {
  final u = o.h / touchScreenHigh, g = Vg(o.w, o.h), cx = o.w / 2;
  void box(num x, num y, num w, num h, int c, num r) =>
      g.rect(cx + x * u, y * u, w * u, h * u, solid(c), r: r * u);
  box(-80, 316, 34, 24, 0xFF17171C, 5);
  box(46, 316, 34, 24, 0xFF17171C, 5);
  g.poly([
    for (final (x, y) in const [
      (-52, 200), (52, 200), (66, 246), (-66, 246), //
    ]) ...[cx + x * u, y * u],
  ], solid(0xFF2A3440));
  box(-56, 194, 112, 9, 0xFFC8662A, 4);
  box(-82, 242, 164, 84, 0xFFE07A34, 12);
  box(-74, 258, 34, 16, 0xFFB01E28, 5);
  box(40, 258, 34, 16, 0xFFB01E28, 5);
  box(-80, 302, 160, 18, 0xFF5A3420, 5);
  hudBlit(o, g.toPx(), 0, 0);
}

void main(List<String> args) {
  final out = args.first;
  final only = args.skip(1).toList();
  Directory(out).createSync(recursive: true);
  const held = {
    'touch_steer': 'left',
    'touch_gas': 'pressed',
    'touch_boost': 'ready',
  };
  for (final s in racingStyles) {
    if (only.isNotEmpty && !only.contains(s.id)) continue;
    const high = 720, gap = 12;
    final screens = [
      for (final (points, narrow) in const [
        (touchScreenWide, false),
        (touchNarrowWide, true),
      ])
        () {
          final bg = road(
            high * points ~/ touchScreenHigh,
            high,
            dusk: s is SmoothStyle && s.dusk,
          );
          car(bg);
          return phone(s, bg, high / s.designHeight, held, narrow: narrow);
        }(),
    ];
    const label = StrokeFont(weight: 0.12, width: 0.56, round: 0.4);
    final w = screens[0].w + gap + screens[1].w;
    final row = strip(s, w, 150);
    final o = Px(w, 44 + high + row.h);
    for (var i = 0; i < o.px.length; i++) {
      o.px[i] = 0xFF16161C;
    }
    final t = Vg(w, 44);
    label.draw(t, s.name.toUpperCase(), 12, 12, 20, solid(0xFFFFFFFF));
    hudBlit(o, t.toPx(), 0, 0);
    hudBlit(o, screens[0], 0, 44);
    hudBlit(o, screens[1], screens[0].w + gap, 44);
    hudBlit(o, row, 0, 44 + high);
    File('$out/${s.id}.png').writeAsBytesSync(pngOf(o));
  }
}
