// Review sheets of the racing HUD:
//   dart run tool/racing_hud_sheets.dart <out dir> [<dir of backgrounds>]
// The backgrounds (bg_<name>_<w>x<h>.png: a game's picture at 320x240,
// 427x240 and 310x270) go under the mock screens; without them the
// screens are drawn on a plain road.
import 'dart:io';
import 'dart:math' as math;

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;

late String bgDir;

Px scaled(Px p, int k) {
  final o = Px(p.w * k, p.h * k);
  for (var y = 0; y < o.h; y++) {
    for (var x = 0; x < o.w; x++) {
      o.px[y * o.w + x] = p.px[(y ~/ k) * p.w + x ~/ k];
    }
  }
  return o;
}

Px background(String name, int w, int h) {
  final f = File('$bgDir/bg_${name}_${w}x$h.png');
  final o = Px(w, h);
  if (!f.existsSync()) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        o.set(x, y, y < h * 0.42 ? 0xFF86BEEA : 0xFF45404E);
      }
    }
    return o;
  }
  final im = img.decodePng(f.readAsBytesSync())!;
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = im.getPixel(x, y);
      o.set(
        x,
        y,
        0xFF000000 | (c.r.toInt() << 16) | (c.g.toInt() << 8) | c.b.toInt(),
      );
    }
  }
  return o;
}

/// The same picture after dark (for the night themes).
Px night(Px p) {
  final o = p.copy();
  for (var i = 0; i < o.px.length; i++) {
    final c = o.px[i];
    final r = (c >> 16) & 255, g = (c >> 8) & 255, b = c & 255;
    o.px[i] =
        0xFF000000 |
        ((r * 0.22 + 6).round() << 16) |
        ((g * 0.26 + 8).round() << 8) |
        (b * 0.42 + 24).round();
  }
  return o;
}

UiPiece still(Px p) => UiPiece(id: 'x', group: 'x', frames: [p]);

class Kit {
  Kit(this.t) : themed = racingThemedPieces(t);
  final UiTheme t;
  final List<UiPiece> themed;
  static final plain = racingPlainPieces();
  HudPiece p(String id) =>
      [...themed, ...plain].firstWhere((p) => p.id == id) as HudPiece;

  /// A dial with its needle at [f] of the scale (and the gear).
  Px dial(String id, int frame, double f, {String? gear}) {
    final d = p(id);
    final o = d.frames[frame].copy();
    final piv = (d.hud['pivot']! as List).cast<num>();
    final a = dialZero + dialSweep * f;
    final steps = p('race_needle_steps');
    final n = steps.frames[(a / needleStep).round() % steps.frames.length];
    if (gear != null) fillHudSlot(o, d, 'gear', gear);
    o.paste(n, piv[0].round() - 28, piv[1].round() - 28);
    return o;
  }

  Px slotted(
    String id,
    int frame,
    Map<String, String> texts, {
    String? digits,
  }) {
    final d = p(id);
    final o = d.frames[frame].copy();
    for (final e in texts.entries) {
      fillHudSlot(o, d, e.key, e.value, digits: digits);
    }
    return o;
  }

  /// The mini-map with a made-up road and its markers.
  Px map(bool round) {
    final d = p('race_minimap');
    final k = round ? 0 : 2;
    final o = d.frames[k].copy();
    final road = Px(o.w, o.h);
    const pts = <double>[
      14, 50, 12, 30, 22, 16, 40, 12, 56, 18, 62, 34, 52, 44, 40, 42, 34, 52, //
      44, 62, 30, 66, 18, 60, 14, 50,
    ];
    strokePath(road, pts, 5, t.ink);
    strokePath(road, pts, 3, 0xFFC8CCD8);
    for (var y = 0; y < o.h; y++) {
      for (var x = 0; x < o.w; x++) {
        final dx = x + 0.5 - 38, dy = y + 0.5 - 38;
        final r = round
            ? math.sqrt(dx * dx + dy * dy)
            : math.max(math.max(dx.abs(), dy.abs()), dx.abs() + dy.abs() - 27);
        if (r <= 31) o.over(x, y, road.get(x, y));
      }
    }
    void mark(String id, int f, int x, int y) {
      final m = p(id).frames[f];
      o.paste(m, x - m.w ~/ 2, y - m.h ~/ 2);
    }

    mark('race_map_checkpoint', 2, 14, 50);
    mark('race_map_checkpoint', 0, 56, 18);
    mark('race_map_checkpoint', 1, 52, 44);
    mark('race_map_rival', 0, 31, 14);
    mark('race_map_rival', 1, 46, 14);
    mark('race_map_rival', 2, 13, 38);
    mark('race_map_rival', 3, 61, 30);
    mark('race_map_player', 3, 22, 16);
    o.paste(d.frames[k + 1], 0, 0);
    return o;
  }

  /// A whole screen over [bg]. [layout]: `tacho` (tachometer + digital
  /// speed), `speedo` (speedometer dial) or `digital`.
  Px screen(Px bg, {String layout = 'tacho', String state = 'race'}) {
    final o = bg.copy();
    final w = o.w, h = o.h;
    const m = 5;
    // Top left: position.
    final place = state == 'finish' ? 0 : (state == 'start' ? 5 : 2);
    final pos = slotted('race_position', place, {'of': '/8'});
    o.paste(pos, m, m - 1);
    // Top right: lap, time, lap times.
    final lastLap = state == 'final' || state == 'finish';
    final lap = slotted('race_lap_counter', lastLap ? 1 : 0, {
      'lap': state == 'start' ? '1/3' : (lastLap ? '3/3' : '2/3'),
    });
    o.paste(lap, w - m - lap.w, m);
    final time = slotted('race_time_plate', 0, {
      'time': state == 'start' ? '0:00.00' : (lastLap ? '2:09.31' : '1:17.42'),
    });
    o.paste(time, w - m - time.w, m + 22);
    if (state != 'start') {
      final a = slotted('race_lap_row', 1, {'lap': '1', 'time': '0:42.18'});
      o.paste(a, w - m - a.w, m + 46);
      if (lastLap) {
        final b = slotted('race_lap_row', 0, {'lap': '2', 'time': '0:43.60'});
        o.paste(b, w - m - b.w, m + 61);
      }
    }
    // Bottom left: map.
    final mp = map(layout != 'digital');
    o.paste(mp, m - 1, h - m - mp.h + 2);
    // Bottom right: the cluster.
    final still = state == 'start';
    final speed = still ? '0' : (state == 'wrong' ? '47' : '118');
    final gear = still ? 'N' : (state == 'wrong' ? '2' : '4');
    final boost = p(state == 'boost' ? 'race_boost_burn' : 'race_boost_meter')
        .frames[still ? 10 : (state == 'boost' ? 5 : 7)];
    if (layout == 'tacho') {
      final d = dial('race_tacho_dial', 0, still ? 0.12 : 0.72, gear: gear);
      o.paste(d, w - m - d.w + 2, h - m - d.h + 2);
      final dg = slotted('race_speed_digital', 0, {'speed': speed});
      o.paste(dg, w - m - d.w - dg.w + 12, h - m - dg.h + 1);
      o.paste(boost, w - m - d.w - boost.w + 8, h - m - dg.h - boost.h + 1);
    } else if (layout == 'speedo') {
      final d = dial('race_speedo_dial', 0, still ? 0 : 118 / 180);
      o.paste(d, w - m - d.w + 2, h - m - d.h + 2);
      final g = slotted('race_gear_box', 0, {'gear': gear});
      o.paste(g, w - m - d.w - g.w + 6, h - m - g.h + 1);
      o.paste(boost, w - m - d.w - boost.w + 3, h - m - g.h - boost.h);
      final rv = p('race_rev_lights').frames[still ? 1 : 6];
      o.paste(rv, w - m - d.w - rv.w + 1, h - m - g.h - boost.h - rv.h + 1);
    } else {
      final dg = slotted('race_speed_digital', 0, {'speed': speed});
      o.paste(dg, w - m - dg.w + 2, h - m - dg.h + 1);
      final g = slotted('race_gear_box', 0, {'gear': gear});
      o.paste(g, w - m - dg.w - g.w + 8, h - m - g.h + 1);
      final rv = p('race_rev_lights').frames[still ? 1 : 7];
      o.paste(rv, w - m - rv.w + 1, h - m - dg.h - rv.h + 2);
      o.paste(boost, w - m - boost.w + 3, h - m - dg.h - rv.h - boost.h + 3);
    }
    void mid(Px p, int y) => o.paste(p, (w - p.w) ~/ 2, y);
    switch (state) {
      case 'start':
        mid(p('race_start_lights').frames[3], 52);
        mid(p('race_countdown_1').frames[2], h ~/ 2 - 38);
      case 'wrong':
        mid(p('race_wrong_way').frames[0], 34);
      case 'final':
        mid(p('race_final_lap').frames[0], 44);
      case 'finish':
        mid(p('race_finish_banner').frames[0], h ~/ 2 - 26);
        final a = slotted('race_popup_money', 1, {'amount': '+1200'});
        o.paste(a, (w - a.w) ~/ 2 - 46, h ~/ 2 + 30);
        final b = slotted('race_popup_rep', 1, {
          'amount': '+25',
        }, digits: 'digits_race_green');
        o.paste(b, (w - b.w) ~/ 2 + 46, h ~/ 2 + 30);
      case 'job':
        final a = slotted('race_popup_money', 1, {'amount': '+480'});
        o.paste(a, w ~/ 2 + 30, h ~/ 2 - 40);
        final b = slotted('race_popup_rep', 0, {
          'amount': '+5',
        }, digits: 'digits_race_green');
        o.paste(b, w ~/ 2 + 30, h ~/ 2 - 18);
    }
    return o;
  }
}

void main(List<String> args) {
  final dir = args.isEmpty ? 'review' : args.first;
  bgDir = args.length > 1 ? args[1] : '$dir/bg';
  Directory(dir).createSync(recursive: true);
  void save(String name, Px p) {
    File('$dir/$name.png').writeAsBytesSync(pngOf(p));
    stdout.writeln('$dir/$name.png');
  }

  void write(
    String name,
    List<(String, List<UiPiece>)> rows, {
    int scale = 3,
    int labelWidth = 90,
  }) => save(name, reviewSheet(rows, scale: scale, labelWidth: labelWidth));

  final kits = [for (final t in racingThemes) Kit(t)];
  final plain = Kit.plain;
  UiPiece pl(String id) => plain.firstWhere((p) => p.id == id);

  write('hud_dials', [
    for (final k in kits)
      (
        k.t.name,
        [
          still(k.dial('race_speedo_dial', 0, 96 / 180)),
          still(k.dial('race_speedo_dial', 1, 35 / 120)),
          still(k.dial('race_speedo_dial', 2, 0.9)),
          still(k.dial('race_tacho_dial', 0, 0.68, gear: '3')),
          still(k.dial('race_tacho_dial', 0, 0.93, gear: '5')),
          still(k.slotted('race_speed_digital', 0, {'speed': '128'})),
          still(k.slotted('race_gear_box', 0, {'gear': 'N'})),
        ],
      ),
    (
      'needle + steps',
      [
        kits.last.p('race_needle'),
        still(
          Px(56 * 10, 56)..paste(kits.last.p('race_needle_steps').sheet, 0, 0),
        ),
      ],
    ),
    (
      'rev lights',
      [
        for (final f in [0, 3, 6, 8, 9]) still(pl('race_rev_lights').frames[f]),
      ],
    ),
    ('gear glyphs', [pl('digits_gear')]),
  ], scale: 3);

  write('hud_race_info', [
    for (final id in [
      'digits_race_big',
      'digits_race_big_gold',
      'digits_race',
      'digits_race_gold',
      'digits_race_green',
      'digits_race_red',
      'digits_race_small',
    ])
      (id, [pl(id)]),
    (
      'in use',
      [
        still(hudText(pl('digits_race'), '1:23.45')),
        still(hudText(pl('digits_race'), '1\'23"45')),
        still(hudText(pl('digits_race_green'), '-0.31')),
        still(hudText(pl('digits_race_red'), '+1.07')),
        still(hudText(pl('digits_race_gold'), '+1200')),
        still(hudText(pl('digits_race_big'), '128')),
      ],
    ),
    ('position', [pl('race_position')]),
    for (final k in kits)
      (
        k.t.name,
        [
          still(k.slotted('race_lap_counter', 0, {'lap': '2/3'})),
          still(k.slotted('race_lap_counter', 1, {'lap': '3/3'})),
          still(k.slotted('race_time_plate', 0, {'time': '1:17.42'})),
          still(k.slotted('race_time_plate', 1, {'time': '0:42.18'})),
          still(k.slotted('race_lap_row', 0, {'lap': '2', 'time': '0:43.60'})),
          still(k.slotted('race_lap_row', 1, {'lap': '1', 'time': '0:42.18'})),
        ],
      ),
  ], scale: 3);

  write('hud_map_boost_popups', [
    for (final k in kits)
      (
        k.t.name,
        [
          still(k.map(true)),
          still(k.map(false)),
          still(k.p('race_boost_meter').frames[0]),
          still(k.p('race_boost_meter').frames[6]),
          still(k.p('race_boost_meter').frames[10]),
          still(k.p('race_boost_ready').frames[0]),
          still(k.p('race_boost_burn').frames[5]),
        ],
      ),
    for (final k in kits)
      (
        '${k.t.name} pop-ups',
        [
          still(k.slotted('race_popup_money', 0, {'amount': '+480'})),
          still(k.slotted('race_popup_money', 1, {'amount': '+1200'})),
          still(
            k.slotted('race_popup_money', 2, {
              'amount': '-350',
            }, digits: 'digits_race_red'),
          ),
          still(
            k.slotted('race_popup_rep', 0, {
              'amount': '+5',
            }, digits: 'digits_race_green'),
          ),
          still(
            k.slotted('race_popup_rep', 1, {
              'amount': '+25',
            }, digits: 'digits_race_green'),
          ),
          still(
            k.slotted('race_popup_rep', 2, {
              'amount': '+2',
            }, digits: 'digits_race_red'),
          ),
        ],
      ),
    ('frame parts', [kits.last.p('race_minimap')]),
    ('player', [pl('race_map_player')]),
    ('rivals', [pl('race_map_rival')]),
    ('checkpoints', [pl('race_map_checkpoint')]),
    ('boost pips', [pl('race_boost_pip')]),
  ], scale: 3);

  write('hud_callouts', [
    for (final id in [
      'race_countdown_3',
      'race_countdown_2',
      'race_countdown_1',
      'race_countdown_go',
      'race_start_lights',
      'race_wrong_way',
      'race_final_lap',
    ])
      (id, [pl(id)]),
    (
      'race_finish_banner',
      [
        still(pl('race_finish_banner').frames[0]),
        still(pl('race_finish_banner').frames[1]),
      ],
    ),
  ], scale: 3);

  // Mock screens.
  Kit kit(String id) => kits.firstWhere((k) => k.t.id == id);
  Px pair(Px a, Px b, int k) {
    final o = Px((a.w + b.w) * k + 8, a.h * k);
    o.px.fillRange(0, o.px.length, 0xFF2E3036);
    return o
      ..paste(scaled(a, k), 0, 0)
      ..paste(scaled(b, k), a.w * k + 8, 0);
  }

  save(
    'hud_screen_4x3',
    pair(
      kit('street').screen(background('b', 320, 240)),
      kit('ps1')
          .screen(background('a', 320, 240), layout: 'speedo', state: 'start'),
      3,
    ),
  );
  save(
    'hud_screen_16x9',
    pair(
      kit('street').screen(background('a', 427, 240), state: 'final'),
      kit('neon').screen(
        night(background('b', 427, 240)),
        layout: 'digital',
        state: 'wrong',
      ),
      3,
    ),
  );
  save(
    'hud_screen_handheld',
    scaled(kit('street').screen(background('b', 310, 270), state: 'boost'), 4),
  );
  save(
    'hud_screen_finish_job',
    pair(
      kit('street').screen(night(background('c', 320, 240)), state: 'finish'),
      kit('candy')
          .screen(background('c', 320, 240), layout: 'speedo', state: 'job'),
      3,
    ),
  );
  // Every theme on the same screen.
  final all = Px(320 * 2 * 4 + 24, 240 * 2 * 2 + 8);
  all.px.fillRange(0, all.px.length, 0xFF2E3036);
  for (final (i, k) in kits.indexed) {
    final dark = k.t.id == 'neon' || k.t.id == 'iron';
    final bg = background('b', 320, 240);
    final s = k.screen(
      dark ? night(bg) : bg,
      layout: const ['tacho', 'speedo', 'digital'][i % 3],
    );
    all.paste(scaled(s, 2), (i % 4) * 648, (i ~/ 4) * 488);
  }
  save('hud_screen_themes', all);
}
