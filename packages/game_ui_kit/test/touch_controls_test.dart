// The touch controls: every racing HUD style has every control in every
// state, at its size, see-through, and a place for each on a phone where
// no thumb covers anything else. All read back from the exported files.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

late Directory dir;
late Map<String, Object?> index;

Map<String, Object?> json(String name) =>
    jsonDecode(File('${dir.path}/$name').readAsStringSync())
        as Map<String, Object?>;

/// What the brief asks for: size in points of a screen 390 high, states.
const wanted = <String, (int, int, List<String>)>{
  'touch_steer': (236, 104, ['normal', 'left', 'right']),
  'touch_steer_knob': (56, 56, ['normal', 'held']),
  'touch_gas': (112, 112, ['normal', 'pressed']),
  'touch_brake': (88, 88, ['normal', 'pressed']),
  'touch_drift': (88, 88, ['normal', 'pressed']),
  'touch_reset': (44, 44, ['normal', 'pressed']),
  'touch_pause': (44, 44, ['normal', 'pressed']),
  'touch_boost': (88, 88, ['empty', 'ready', 'pressed']),
  'touch_stick': (132, 132, ['normal', 'held']),
  'touch_stick_knob': (60, 60, ['normal', 'held']),
  'touch_button_big': (88, 88, ['normal', 'pressed']),
  'touch_button_small': (64, 64, ['normal', 'pressed']),
  'touch_jump': (88, 88, ['normal', 'pressed']),
  'touch_attack': (88, 88, ['normal', 'pressed']),
  'touch_use': (64, 64, ['normal', 'pressed']),
  'touch_talk': (64, 64, ['normal', 'pressed']),
};

/// Where a layout's line puts its piece on an 844 x 390 phone, points.
math.Rectangle<double> boxOf(Map style, Map line, {bool art = false}) {
  final at = {...line, ...?(line['withTouch'] as Map?)};
  final themes = (style['themes'] as List).cast<String>();
  final id = line['id'] as String;
  final side = json(
    File('${dir.path}/$id.ui.json').existsSync()
        ? '$id.ui.json'
        : '${id}_${themes.first}.ui.json',
  );
  final hud = side['hud']! as Map;
  final k = 390 / (style['designHeight'] as int);
  final s = (at['scale'] as num) * k;
  final fw = (side['frameWidth']! as int) * s;
  var fh = (side['frameHeight']! as int) * s;
  if (line['rows'] case final int n)
    fh += (hud['rowStep'] as num) * (n - 1) * s;
  final off = (at['offset'] as List).cast<num>();
  final a = (at['anchor'] as String).toLowerCase();
  final x =
      off[0] * k +
      (a.contains('left')
          ? 0
          : (a.contains('right') ? 844 - fw : 422 - fw / 2));
  final y =
      off[1] * k +
      (a.startsWith('top')
          ? 0
          : (a.startsWith('bottom') ? 390 - fh : 195 - fh / 2));
  if (!art) return math.Rectangle(x, y, fw, fh);
  final r = ((hud['touch'] as Map)['rect'] as List).cast<int>();
  return math.Rectangle(x + r[0] * s, y + r[1] * s, r[2] * s, r[3] * s);
}

/// How far two boxes reach into each other, points (0: apart).
double overlap(math.Rectangle<double> a, math.Rectangle<double> b) {
  final i = a.intersection(b);
  return i == null ? 0 : math.min(i.width, i.height);
}

void main() {
  setUpAll(() {
    dir = Directory.systemTemp.createTempSync('touch_controls');
    final files = uiKitFiles(styles: [for (final s in racingStyles) s.id]);
    for (final e in files.entries) {
      File('${dir.path}/${e.key}').writeAsBytesSync(e.value);
    }
    index = json('racing_hud.json');
  });
  tearDownAll(() => dir.deleteSync(recursive: true));

  Map styleOf(HudStyle s) =>
      (index['styles']! as List).cast<Map>().firstWhere((e) => e['id'] == s.id);

  test('every control is asked for, and listed', () {
    expect({for (final s in touchSpecs) s.kind}, wanted.keys.toSet());
    expect({
      for (final k in (index['kinds']! as Map).keys)
        if ((k as String).startsWith('touch_')) k,
    }, wanted.keys.toSet());
    expect(index['placing'], contains('touch'));
  });

  final looks = <String, Map<int, String>>{};
  for (final style in racingStyles) {
    test('${style.name}: every control in every state, see-through', () {
      final pieces = styleOf(style)['pieces'] as Map;
      for (final MapEntry(key: kind, value: (w, h, states)) in wanted.entries) {
        final id = (pieces[kind] as Map)['id'] as String;
        for (final name
            in style is RetroStyle
                ? [for (final t in style.themes) '${id}_$t']
                : [id]) {
          final side = json('$name.ui.json');
          expect(side['frameNames'], states, reason: name);
          final hud = side['hud']! as Map, touch = hud['touch'] as Map;
          expect((hud['kind'], hud['style']), (kind, style.id), reason: name);
          expect(touch['points'], [w, h], reason: name);
          expect(hud['use'], isNotEmpty, reason: name);
          final r = (touch['rect'] as List).cast<int>();
          // Its size: three dots a point, or the pixel style's own.
          if (style is RetroStyle) {
            expect(r[2], closeTo(w * 240 / 390, 1), reason: name);
            expect(r[3], closeTo(h * 240 / 390, 1), reason: name);
          } else {
            expect((r[2], r[3]), (w * 3, h * 3), reason: name);
            expect(hud['designHeight'], 390 * 3, reason: name);
          }
          final fw = side['frameWidth']! as int;
          expect(r[0] + r[2], lessThanOrEqualTo(fw), reason: name);
          expect(r[1] + r[3], lessThanOrEqualTo(side['frameHeight']! as int));
          final png = img.decodePng(
            File('${dir.path}/$name.png').readAsBytesSync(),
          )!;
          final frames = <int>{};
          for (var f = 0; f < states.length; f++) {
            var clear = 0, drawn = 0;
            var look = 17;
            for (var y = r[1]; y < r[1] + r[3]; y++) {
              for (var x = r[0]; x < r[0] + r[2]; x++) {
                final p = png.getPixel(f * fw + x, y);
                if (p.a > 0) drawn++;
                if (p.a > 0 && p.a < 240) clear++;
                look = Object.hash(look, p.r, p.g, p.b, p.a);
              }
            }
            expect(drawn / (r[2] * r[3]), greaterThan(0.2), reason: name);
            // The road shows through (a knob may be solid: it lies on
            // its pad).
            if (f == 0 && !kind.endsWith('_knob')) {
              // (In the pixel style a small button is 27 or 39 dots
              // across: its picture and rim are most of it, so the face
              // is judged on the blank one, `touch_button_small`.)
              final least =
                  style is RetroStyle && w <= 64 && !kind.contains('button')
                  ? 0.15
                  : 0.4;
              expect(clear / drawn, greaterThan(least), reason: name);
            }
            expect(frames.add(look), isTrue, reason: '$name: a state alike');
          }
          if (name == id ||
              name == '${id}_${(style as RetroStyle).themes.first}') {
            (looks[kind] ??= {})[frames.first] = style.id;
          }
          // Where a thumb counts, and what a game needs beside it.
          if (kind == 'touch_steer') {
            final press = touch['press'] as Map;
            expect(press.keys, ['left', 'right']);
            expect(pieces.keys, contains(touch['knob']));
            final from = ((touch['travel'] as Map)['from'] as List).cast<num>();
            final to = ((touch['travel'] as Map)['to'] as List).cast<num>();
            expect(from[0], greaterThan(r[0]));
            expect(to[0], greaterThan(from[0]));
            expect(to[0], lessThan(r[0] + r[2]));
          } else if (!kind.endsWith('_knob')) {
            expect((touch['press'] as Map)['radius'], r[2] / 2, reason: name);
          }
          if (kind == 'touch_boost') {
            expect((touch['fill'] as Map)['to'], 'ready');
          }
        }
      }
    });

    test('${style.name}: a place for each, nothing under a thumb', () {
      final s = styleOf(style);
      final layout = (s['layout'] as List).cast<Map>();
      final controls = [
        for (final l in layout)
          if (l['touch'] != null) l,
      ];
      final rest = [
        for (final l in layout)
          if (l['touch'] == null) l,
      ];
      expect(
        [for (final l in controls) l['kind']],
        [for (final t in touchSpecs) t.kind],
      );
      // Hidden till a game on a touch screen shows them; the rest stay.
      expect(controls.every((l) => l['show'] == false), isTrue);
      expect(rest.every((l) => l['show'] == true), isTrue);
      expect(rest, hasLength(style.layout().length));

      final at = {
        for (final l in controls) l['kind'] as String: boxOf(s, l, art: true),
      };
      for (final MapEntry(key: kind, value: b) in at.entries) {
        final (w, h, _) = wanted[kind]!;
        // (The pixel style keeps to whole dots.)
        final near = style is RetroStyle ? 2.0 : 0.2;
        expect(b.width, closeTo(w, near), reason: kind);
        expect(b.height, closeTo(h, near), reason: kind);
        expect(b.left, greaterThan(0), reason: kind);
        expect(b.top, greaterThan(0), reason: kind);
        expect(b.right, lessThan(844), reason: kind);
        expect(b.bottom, lessThan(390), reason: kind);
        final thumb =
            (controls.firstWhere((l) => l['kind'] == kind)['touch']
                as Map)['thumb'];
        if (thumb == 'left') expect(b.right, lessThan(422), reason: kind);
        if (thumb == 'right') expect(b.left, greaterThan(422), reason: kind);
      }
      for (final set in ['racing', 'action']) {
        final mine = [
          for (final l in controls)
            if ([set, 'any'].contains((l['touch'] as Map)['set']) &&
                !(l['kind'] as String).endsWith('_knob') &&
                // The spare ones lie among the action buttons.
                (set == 'action' || (l['touch'] as Map)['spare'] != true))
              l['kind'] as String,
        ];
        for (final (i, a) in mine.indexed) {
          for (final b in mine.skip(i + 1)) {
            expect(overlap(at[a]!, at[b]!), 0, reason: '$set: $a on $b');
          }
        }
        if (set == 'action') continue;
        // The style's own pieces, moved as `withTouch` says.
        for (final l in rest) {
          final box = boxOf(s, l);
          for (final k in mine) {
            expect(
              overlap(box, at[k]!),
              lessThan(3),
              reason: '${l['kind']} under $k: dart run tool/touch_layout.dart',
            );
          }
          // (The others are where the style itself has them.)
          if (l['withTouch'] == null) continue;
          expect(box.left > -8 && box.right < 852, isTrue, reason: '$l');
          expect(box.top > -8 && box.bottom < 398, isTrue, reason: '$l');
        }
      }
      // The knobs start in the middle of what they slide on.
      for (final (knob, base) in const [
        ('touch_steer_knob', 'touch_steer'),
        ('touch_stick_knob', 'touch_stick'),
      ]) {
        final a = at[knob]!, b = at[base]!;
        expect(a.left + a.width / 2, closeTo(b.left + b.width / 2, 1.7));
        expect(a.top + a.height / 2, closeTo(b.top + b.height / 2, 1.7));
      }
    });
  }

  test('no two styles draw a control alike', () {
    for (final e in looks.entries) {
      expect(e.value, hasLength(racingStyles.length), reason: e.key);
    }
  });

  test('the touch controls alone, for a game with no race in it', () {
    final files = uiKitFiles(touch: ['neon']);
    final list = jsonDecode(utf8.decode(files['ui.json']!)) as Map;
    expect(list['racingStyles'], isEmpty);
    expect(list['touchStyles'], ['neon']);
    expect(
      {for (final p in (list['pieces'] as List).cast<Map>()) p['id']},
      {for (final k in wanted.keys) 'neon_$k'},
    );
    expect(files, contains('racing_hud.json'));
    // A style's own pieces have them already, once.
    final all = uiKitPieces(styles: ['neon'], touch: ['neon']);
    expect(
      [for (final p in all) p.name],
      [
        for (final p in uiKitPieces(styles: ['neon'])) p.name,
      ],
    );
  });
}
