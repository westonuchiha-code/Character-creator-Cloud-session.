// Review sheets of the smooth racing HUD styles: every piece of a style
// as a game would show it, and a race screen put together from the
// style's own layout.
//   dart run tool/hud_style_sheets.dart <out dir> [<style id> ...]
// (BG=<dir of backgrounds made by racing_hud_sheets.dart>.)
import 'dart:io';
import 'dart:math' as math;

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:game_ui_kit/smooth.dart';

import 'racing_hud_sheets.dart' as sheets;

const course = <double>[
  0.10, 0.70, 0.06, 0.38, 0.22, 0.14, 0.50, 0.08, 0.78, 0.18, 0.88, 0.44, //
  0.72, 0.60, 0.52, 0.56, 0.42, 0.72, 0.60, 0.90, 0.36, 0.96, 0.16, 0.86,
];

(double, double) courseAt(List<double> p, double u) {
  final n = p.length ~/ 2;
  final f = (u % 1) * n, i = f.floor(), j = (i + 1) % n, t = f - i;
  return (
    p[i * 2] + (p[j * 2] - p[i * 2]) * t,
    p[i * 2 + 1] + (p[j * 2 + 1] - p[i * 2 + 1]) * t,
  );
}

int colourOf(Object? hexText) =>
    int.parse((hexText as String).substring(1), radix: 16);

class Shower {
  Shower(this.s) : all = {for (final p in s.pieces()) p.id: p as HudPiece};
  final SmoothStyle s;
  final Map<String, HudPiece> all;

  HudPiece piece(String kind) => all[s.pieceId(kind)]!;

  void _markers(Px o, List<double> pts, bool Function(double, double) inside) {
    final rival = piece('map_rival'), me = piece('map_player');
    for (final (i, u) in [0.74, 0.52, 0.33, 0.2].indexed) {
      final (x, y) = courseAt(pts, u);
      if (!inside(x, y)) continue;
      final f = rival.frames[[0, 1, 3, 4][i]];
      hudBlit(o, f, (x - f.w / 2).round(), (y - f.h / 2).round());
    }
    final (x, y) = courseAt(pts, 0.44);
    final f = me.frames[0];
    hudBlit(o, f, (x - f.w / 2).round(), (y - f.h / 2).round());
  }

  /// A map as a game would show it.
  Px map(String kind) {
    final p = piece(kind);
    final o = p.frames[0].copy();
    final area = p.hud['mapArea'] as Map;
    final c = (area['centre'] as List).cast<num>();
    final r = (area['radii'] as List).cast<num>();
    final line = p.hud['outline'] as Map;
    final k = kind == 'map_flat' ? 1.5 : 0.82;
    final pts = <double>[
      for (var i = 0; i < course.length; i += 2) ...[
        c[0] + (course[i] - 0.5) * 2 * r[0] * k,
        c[1] + (course[i + 1] - 0.5) * 2 * r[1] * k,
      ],
    ];
    if (kind == 'map_flat') {
      // A close view about the player.
      final (px, py) = courseAt(pts, 0.44);
      for (var i = 0; i < pts.length; i += 2) {
        pts[i] += c[0] - px;
        pts[i + 1] += c[1] - py + r[1] * 0.3;
      }
    }
    final g = Vg(o.w, o.h);
    g.stroke(
      pts,
      (line['casingWidth'] as num).toDouble(),
      solid(colourOf(line['casingColour'])),
      closed: true,
    );
    final dots = line['dots'] as num?;
    if (dots != null) {
      // A course in dots on a grid.
      final seen = <(int, int)>{};
      for (var k = 0; k < 400; k++) {
        final (x, y) = courseAt(pts, k / 400);
        final cell = ((x / dots).round(), (y / dots).round());
        if (!seen.add(cell)) continue;
        g.rect(
          cell.$1 * dots - 2.0,
          cell.$2 * dots - 2.0,
          dots - 1.0,
          dots - 1.0,
          solid(colourOf(line['colour'])),
        );
      }
    } else {
      g.stroke(
        pts,
        (line['lineWidth'] as num).toDouble(),
        solid(colourOf(line['colour'])),
        closed: true,
      );
    }
    // Only inside the map's area.
    final road = g.toPx();
    bool inside(double x, double y) {
      final dx = (x - c[0]) / r[0], dy = (y - c[1]) / r[1];
      return area['shape'] == 'ellipse'
          ? dx * dx + dy * dy <= 1
          : dx.abs() <= 1 && dy.abs() <= 1;
    }

    for (var y = 0; y < o.h; y++) {
      for (var x = 0; x < o.w; x++) {
        if (!inside(x + 0.5, y + 0.5)) road.px[y * o.w + x] = 0;
      }
    }
    hudBlit(o, road, 0, 0);
    _markers(o, pts, inside);
    hudBlit(o, p.frames[1], 0, 0);
    return o;
  }

  Px line() {
    final p = piece('map_line');
    final o = hudShown(s, 'map_line');
    final r = ((p.hud['fill'] as Map)['rect'] as List).cast<int>();
    final cy = r[1] + r[3] / 2;
    void put(Px f, double u) => hudBlit(
      o,
      f,
      (r[0] + r[2] * u - f.w / 2).round(),
      (cy - f.h / 2).round(),
    );
    final cp = piece('map_checkpoint');
    put(cp.frames[2], 1);
    for (final (i, u) in [0.74, 0.52, 0.33, 0.2].indexed) {
      put(piece('map_rival').frames[[0, 1, 3, 4][i]], u);
    }
    put(hudTurned(piece('map_player').frames[0], 90), 0.44);
    return o;
  }

  Px rows(int n) {
    final p = piece('leaderboard_row');
    final step = (p.hud['rowStep'] as num).round();
    final o = Px(p.width, p.height + step * (n - 1));
    for (var i = 0; i < n; i++) {
      final r = hudRacers[i];
      hudBlit(
        o,
        hudShown(
          s,
          'leaderboard_row',
          frame: r.$1 == 'YOU' ? 'player' : (i == 0 ? 'leader' : 'normal'),
          texts: {'place': '${i + 1}', 'name': r.$1, 'gap': r.$2},
        ),
        0,
        i * step,
      );
    }
    return o;
  }

  static const moment = <String, Map<String, String>>{
    'speed_digital': {'speed': '118'},
    'speedo': {'speed': '118'},
    'tacho': {'gear': '4'},
    'gear': {'gear': '4'},
    'position': {'place': '3', 'of': '/8'},
    'lap': {'lap': '2/3'},
    'lap_row': {'lap': '1', 'time': '0:42.18'},
    'popup_money': {'amount': '+250'},
    'popup_rep': {'amount': '+15'},
    'objective': {'text': 'FINISH TOP 3'},
  };
  static const statTexts = {
    'progress': '61',
    'distance': '3.4',
    'time_left': '0:08.81',
    'drift': '12480',
    'drift_distance': '86',
  };
  static const timeTexts = {
    'time': '1:17.42',
    'best': '0:42.18',
    'lap': '0:35.24',
    'gap': '-0.31',
    'sector': '14.08',
  };

  /// A piece of [kind] as a game would show it in the test race.
  Px shown(String kind, {String? frame, int? rows, double? value}) {
    if (kind == 'leaderboard_row' && rows != null) return this.rows(rows);
    if (kind == 'map_line') return line();
    if (kind.startsWith('map_') && piece(kind).hud['mapArea'] != null) {
      return map(kind);
    }
    final texts = kind == 'stat'
        ? {'value': statTexts[frame ?? 'progress']!}
        : kind == 'time'
        ? {'time': timeTexts[frame ?? 'time']!}
        : moment[kind] ?? const <String, String>{};
    return hudShown(s, kind, frame: frame, texts: texts, value: value);
  }

  /// The race screen from the style's layout.
  Px screen(Px bg) {
    final o = bg.copy();
    for (final e in s.layout()) {
      if (e['show'] != true) continue;
      final kind = e['kind'] as String;
      final sc = (e['scale'] as num).toDouble();
      final p = hudScaled(
        shown(kind, frame: e['frame'] as String?, rows: e['rows'] as int?),
        sc,
      );
      final off = (e['offset'] as List).cast<num>();
      final a = (e['anchor'] as String).toLowerCase();
      final x = a.contains('left')
          ? 0
          : (a.contains('right') ? o.w - p.w : (o.w - p.w) ~/ 2);
      final y = a.startsWith('top')
          ? 0
          : (a.startsWith('bottom') ? o.h - p.h : (o.h - p.h) ~/ 2);
      hudBlit(
        o,
        p,
        x + off[0].round(),
        y + off[1].round(),
        opacity: (e['opacity'] as num).toDouble(),
      );
    }
    return o;
  }

  /// Every piece, with its name.
  Px sheet(Px Function(int w, int h) bg) {
    final items = <(String, Px)>[];
    void add(
      String kind, {
      String? frame,
      int? rows,
      double? value,
      String? say,
    }) => items.add((
      say ?? (frame == null ? kind : '$kind: $frame'),
      shown(kind, frame: frame, rows: rows, value: value),
    ));
    void each(String kind, {double? value}) {
      for (final f in piece(kind).frameNames!) {
        if (f.endsWith('_lit') || f == 'track') continue;
        add(kind, frame: f, value: value);
      }
    }

    each('speedo');
    add('tacho');
    if (all[s.pieceId('needle')] != null) {
      items.add(('needle', piece('needle').frames[0]));
    }
    add('rev_lights');
    each('speed_digital');
    add('gear');
    add('position');
    {
      final p = piece('ordinal');
      final o = Px(p.width * 4, p.height);
      for (var i = 0; i < 4; i++) {
        hudBlit(o, p.frames[i], i * p.width, 0);
      }
      items.add(('ordinal', o));
    }
    add('leaderboard_row', rows: 8, say: 'leaderboard_row x 8');
    each('lap');
    each('time');
    each('lap_row');
    {
      final p = piece('sector');
      final o = Px(p.width * 4, p.height);
      for (var i = 0; i < 4; i++) {
        hudBlit(o, p.frames[i], i * (p.width - s.m), 0);
      }
      items.add(('sector: none faster best slower', o));
    }
    each('stat');
    add('progress');
    add('boost');
    add('boost', frame: 'burn', value: 0.4);
    add('boost', frame: 'ready', value: 1);
    add('fuel');
    add('fuel', frame: 'low', value: 0.12);
    add('temp');
    add('temp', frame: 'hot', value: 0.95);
    add('damage');
    add('damage', frame: 'bad', value: 0.9);
    add('map_flat');
    add('map_tilted');
    add('map_outline');
    add('map_line');
    {
      final ps = [
        ...piece('map_player').frames,
        ...piece('map_rival').frames,
        ...piece('map_checkpoint').frames,
      ];
      final o = Px(
        ps.fold(0, (a, p) => a + p.w),
        ps.map((p) => p.h).reduce(math.max),
      );
      var x = 0;
      for (final p in ps) {
        hudBlit(o, p, x, (o.h - p.h) ~/ 2);
        x += p.w;
      }
      items.add(('map_player, map_rival, map_checkpoint', o));
    }
    each('countdown');
    each('start_lights');
    each('wrong_way');
    each('final_lap');
    add('finish');
    each('popup_money');
    each('popup_rep');
    each('objective');
    for (final (kind, say) in const [
      ('digits_big', '0123456789'),
      ('digits', '1:23.45'),
      ('text', 'THE QUICK BROWN FOX 0123456789'),
    ]) {
      final set = piece(kind);
      final cap = (set.hud['capHeight'] as num).ceil();
      final o = Px(
        (say.length *
                    (set.hud['advances'] as List).cast<num>().reduce(math.max))
                .ceil() +
            s.m * 2,
        cap + s.m * 2,
      );
      hudWrite(
        o,
        {
          'rect': [s.m, s.m, o.w - s.m * 2, cap],
          'align': 'left',
          'colour': hex(s.ink),
        },
        set,
        say,
      );
      items.add((kind, o));
    }
    // Flow them.
    const sw = 1600, gap = 14, capH = 16;
    const label = StrokeFont(weight: 0.11, width: 0.56, round: 0.4);
    final spots = <(int, int)>[];
    var x = gap, y = gap + 34, rowH = 0;
    for (final (_, p) in items) {
      final w = math.max(p.w, 60);
      if (x + w + gap > sw) {
        x = gap;
        y += rowH + capH + gap;
        rowH = 0;
      }
      spots.add((x, y));
      x += w + gap;
      rowH = math.max(rowH, p.h);
    }
    final o = bg(sw, y + rowH + capH + gap);
    final caps = Vg(o.w, o.h);
    label.draw(
      caps,
      '${s.name.toUpperCase()}   ${items.length} OF ITS PIECES AS A GAME SHOWS THEM',
      gap.toDouble(),
      14,
      14,
      solid(0xFFFFFFFF),
    );
    for (final (i, (name, p)) in items.indexed) {
      final (px, py) = spots[i];
      caps.rect(
        px.toDouble(),
        py.toDouble(),
        math.max(p.w, 60) + 0.0,
        12,
        solid(0x90000000),
      );
      label.draw(
        caps,
        name.toUpperCase().replaceAll('_', ' '),
        px + 3.0,
        py + 3.0,
        6.5,
        solid(0xFFFFFFFF),
      );
      hudBlit(o, p, px, py + capH);
    }
    hudBlit(o, caps.toPx(), 0, 0);
    return o;
  }
}

/// The Retro Pixel style's further kinds, three times their size.
Px retroSheet(Px Function(int w, int h) bg) {
  final t = racingThemes.last;
  final items = <(String, Px)>[];
  for (final p in racingMoreThemedPieces(t).cast<HudPiece>()) {
    final names = p.frameNames ?? const ['-'];
    final show = switch (p.hud['kind']) {
      'progress' => [12],
      'fuel' || 'temp' || 'damage' => [5, 10, 17],
      _ => [for (var i = 0; i < p.frames.length; i++) i],
    };
    final isMap = p.hud['mapArea'] != null;
    for (final i in isMap ? [0] : show) {
      final o = p.frames[i].copy();
      for (final sl in (p.hud['slots'] as List?) ?? const []) {
        final slot = sl as Map;
        final ex = switch ((p.hud['kind'], names[i], slot['name'])) {
          ('stat', 'distance', _) => '3.4',
          ('stat', 'time_left', _) => '0:08.81',
          ('stat', 'drift', _) => '12480',
          ('stat', 'drift_distance', _) => '86',
          _ => slot['example'] as String,
        };
        if (slot['digits'] != null) {
          fillHudSlot(o, p, slot['name'] as String, ex);
        } else {
          final r = (slot['rect'] as List).cast<int>();
          o.paste(
            textPx(ex, slot['font'] as String, colourOf(slot['colour'])),
            r[0],
            r[1],
          );
        }
      }
      if (isMap) {
        final area = p.hud['mapArea'] as Map;
        final c = (area['centre'] as List).cast<num>();
        final r = (area['radii'] as List).cast<num>();
        final pts = <double>[
          for (var k = 0; k < course.length; k += 2) ...[
            c[0] + (course[k] - 0.5) * 1.7 * r[0],
            c[1] + (course[k + 1] - 0.5) * 1.7 * r[1],
          ],
        ];
        final n = pts.length ~/ 2;
        for (var k = 0; k < 600; k++) {
          final (x, y) = courseAt(pts, k / 600);
          o.set(x.round(), y.round(), 0xFFFFFFFF);
        }
        assert(n > 0);
        final (x, y) = courseAt(pts, 0.44);
        o.box(
          x.round() - 1,
          y.round() - 1,
          x.round() + 1,
          y.round() + 1,
          0xFFFFD23C,
        );
        o.paste(p.frames[1], 0, 0);
      }
      items.add((
        '${p.id.substring(5)}${names.length > 1 && !isMap ? ': ${names[i]}' : ''}',
        hudScaled(o, 3, smooth: false),
      ));
    }
  }
  const sw = 1600, gap = 14, capH = 16;
  const label = StrokeFont(weight: 0.11, width: 0.56, round: 0.4);
  final spots = <(int, int)>[];
  var x = gap, y = gap + 34, rowH = 0;
  for (final (_, p) in items) {
    if (x + p.w + gap > sw) {
      x = gap;
      y += rowH + capH + gap;
      rowH = 0;
    }
    spots.add((x, y));
    x += p.w + gap;
    rowH = math.max(rowH, p.h);
  }
  final o = bg(sw, y + rowH + capH + gap);
  final caps = Vg(o.w, o.h);
  label.draw(
    caps,
    'RETRO PIXEL   THE KINDS ADDED TO IT (ITS APPROVED PIECES ARE UNCHANGED)',
    gap.toDouble(),
    14,
    14,
    solid(0xFFFFFFFF),
  );
  for (final (i, (name, p)) in items.indexed) {
    final (px, py) = spots[i];
    caps.rect(px.toDouble(), py.toDouble(), p.w + 0.0, 12, solid(0x90000000));
    label.draw(
      caps,
      name.toUpperCase().replaceAll('_', ' '),
      px + 3.0,
      py + 3.0,
      6.5,
      solid(0xFFFFFFFF),
    );
    hudBlit(o, p, px, py + capH);
  }
  hudBlit(o, caps.toPx(), 0, 0);
  return o;
}

void main(List<String> args) {
  final dir = args.isEmpty ? 'review/hud' : args.first;
  Directory(dir).createSync(recursive: true);
  final only = args.skip(1).toSet();
  sheets.bgDir = Platform.environment['BG'] ?? '$dir/bg';
  final big = hudScaled(sheets.background('b', 427, 240), 3, smooth: false);
  Px shot(bool dusk) {
    final o = Px(1280, 720);
    final src = dusk ? sheets.night(big) : big;
    for (var y = 0; y < 720; y++) {
      for (var x = 0; x < 1280; x++) {
        o.px[y * 1280 + x] = src.px[y * src.w + x];
      }
    }
    return o;
  }

  Px dimmed(Px src, int w, int h) {
    final o = Px(w, h);
    for (var y = 0; y < h; y++) {
      final sy = (y ~/ 720).isEven ? y % 720 : 719 - y % 720;
      for (var x = 0; x < w; x++) {
        final sx = (x ~/ 1280).isEven ? x % 1280 : 1279 - x % 1280;
        final c = src.px[sy * 1280 + sx];
        o.px[y * w + x] =
            0xFF000000 |
            ((((c >> 16) & 255) * 0.7).round() << 16) |
            ((((c >> 8) & 255) * 0.7).round() << 8) |
            ((c & 255) * 0.7).round();
      }
    }
    return o;
  }

  final screens = <(String, Px)>[];
  if (only.isEmpty || only.contains('retro')) {
    final day = shot(false);
    File('$dir/hud_set_retro.png')
        .writeAsBytesSync(pngOf(retroSheet((w, h) => dimmed(day, w, h))));
    stdout.writeln('$dir/hud_set_retro.png');
  }
  for (final st in racingStyles) {
    if (st is! SmoothStyle) {
      if (only.isEmpty) {
        final s = sheets.Kit(racingThemes.last).screen(
          sheets.background('b', 427, 240),
          layout: 'tacho',
          state: 'race',
        );
        final big = hudScaled(s, 3, smooth: false);
        final o = Px(1280, 720);
        for (var y = 0; y < 720; y++) {
          for (var x = 0; x < 1280; x++) {
            o.px[y * 1280 + x] = big.px[y * big.w + x];
          }
        }
        screens.add((st.name, o));
      }
      continue;
    }
    if (only.isNotEmpty && !only.contains(st.id)) continue;
    final sw = Stopwatch()..start();
    final sh = Shower(st);
    final dusk = st.dusk;
    final bgShot = shot(dusk);
    Px bg(int w, int h) {
      final o = Px(w, h);
      for (var y = 0; y < h; y++) {
        final sy = (y ~/ 720).isEven ? y % 720 : 719 - y % 720;
        for (var x = 0; x < w; x++) {
          final sx = (x ~/ 1280).isEven ? x % 1280 : 1279 - x % 1280;
          final c = bgShot.px[sy * 1280 + sx];
          // Dimmed a little, so every piece reads.
          o.px[y * w + x] =
              0xFF000000 |
              ((((c >> 16) & 255) * 0.7).round() << 16) |
              ((((c >> 8) & 255) * 0.7).round() << 8) |
              ((c & 255) * 0.7).round();
        }
      }
      return o;
    }

    File('$dir/hud_set_${st.id}.png').writeAsBytesSync(pngOf(sh.sheet(bg)));
    final scr = sh.screen(bgShot);
    screens.add((st.name, scr));
    File('$dir/hud_set_${st.id}_screen.png').writeAsBytesSync(pngOf(scr));
    stdout.writeln(
      '$dir/hud_set_${st.id}.png + _screen.png  '
      '(${sh.all.length} pieces, ${sw.elapsedMilliseconds} ms)',
    );
  }
  if (only.isEmpty) {
    const tw = 800, th = 450, gap = 10, bar = 30;
    final sheet = Px(tw * 2 + gap * 3, (th + bar + gap) * 5 + gap);
    sheet.px.fillRange(0, sheet.px.length, 0xFF1C1E24);
    const label = StrokeFont(weight: 0.12, width: 0.56, round: 0.4);
    for (final (i, (name, scr)) in screens.indexed) {
      final x = gap + (i % 2) * (tw + gap);
      final y = gap + (i ~/ 2) * (th + bar + gap);
      final cap = Vg(tw, bar);
      label.draw(
        cap,
        '${i + 1}  ${name.toUpperCase()}',
        4,
        9,
        13,
        solid(0xFFFFFFFF),
      );
      hudBlit(sheet, cap.toPx(), x, y);
      sheet.paste(shrunk(scr, tw, th), x, y + bar);
    }
    File('$dir/hud_set_screens.png').writeAsBytesSync(pngOf(sheet));
    stdout.writeln('$dir/hud_set_screens.png');
  }
}
