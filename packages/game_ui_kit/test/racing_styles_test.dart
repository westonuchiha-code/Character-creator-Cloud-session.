import 'dart:convert';
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

/// The whole kit exported once; every test reads the files back.
late Directory dir;
late Map<String, Object?> index;

Map<String, Object?> json(String name) =>
    jsonDecode(File('${dir.path}/$name').readAsStringSync())
        as Map<String, Object?>;

bool there(String name) => File('${dir.path}/$name').existsSync();

/// The sidecars of piece [id] of style [s]: one, or one a theme.
List<Map<String, Object?>> sidecars(Map s, String id) {
  if (there('$id.ui.json')) return [json('$id.ui.json')];
  return [for (final t in s['themes'] as List) json('${id}_$t.ui.json')];
}

void checkSlots(Map<String, Object?> side) {
  final name = side['name'];
  final hud = side['hud']! as Map;
  final w = side['frameWidth']! as int, h = side['frameHeight']! as int;
  for (final sl in (hud['slots'] as List?) ?? const []) {
    final slot = sl as Map;
    final r = (slot['rect'] as List).cast<int>();
    expect(r[0] >= 0 && r[1] >= 0, isTrue, reason: '$name ${slot['name']}');
    expect(r[0] + r[2], lessThanOrEqualTo(w), reason: '$name ${slot['name']}');
    expect(r[1] + r[3], lessThanOrEqualTo(h), reason: '$name ${slot['name']}');
    if (hud['designHeight'] == 720) {
      expect(slot['example'], isA<String>(), reason: '$name');
      // Its glyph set is in the export and has every sign of the example.
      final set = json('${slot['font']}.ui.json');
      expect(set['kind'], 'glyphs', reason: '$name');
      final glyphs = (set['glyphs']! as List).cast<String>();
      for (final ch in (slot['example'] as String).split('')) {
        if (ch != ' ') expect(glyphs, contains(ch), reason: '$name "$ch"');
      }
      expect(slot['colour'], startsWith('#'), reason: '$name');
    }
  }
}

void main() {
  setUpAll(() {
    dir = Directory.systemTemp.createTempSync('racing_styles');
    exportUiKit(dir.path);
    index = json('racing_hud.json');
  });
  tearDownAll(() => dir.deleteSync(recursive: true));

  test('racing_hud.json names ten styles and the export stays small', () {
    expect(index['format'], 'racing-hud/2');
    final styles = (index['styles']! as List).cast<Map>();
    expect(
      [for (final s in styles) s['id']],
      [
        'sim',
        'dash',
        'neon',
        'glass',
        'minimal',
        'arcade',
        'retro',
        'tv',
        'sport',
        'lcd',
      ],
    );
    expect((index['kinds']! as Map).keys, hudKinds.keys);
    var bytes = 0;
    for (final f in dir.listSync().whereType<File>()) {
      bytes += f.lengthSync();
    }
    expect(bytes, lessThan(48 * 1024 * 1024));
  });

  for (final style in racingStyles) {
    test('${style.name}: its export reads back whole', () {
      final s = (index['styles']! as List).cast<Map>().firstWhere(
        (s) => s['id'] == style.id,
      );
      expect(s['designHeight'], style.designHeight);
      final pieces = s['pieces']! as Map;
      // Every kind of information has a piece in the files.
      expect(pieces.keys, hudKinds.keys);
      final seen = <String, Map<String, Object?>>{};
      for (final kind in hudKinds.keys) {
        final entry = pieces[kind] as Map;
        for (final id in [entry['id'], ...?(entry['also'] as List?)]) {
          final sides = sidecars(s, id as String);
          expect(sides, isNotEmpty, reason: '$kind $id');
          for (final side in sides) {
            final name = side['name']! as String;
            expect(side['format'], 'ui-piece/1', reason: name);
            final hud = side['hud']! as Map;
            expect(hud['style'], style.id, reason: name);
            final png = img.decodePng(
              File('${dir.path}/${side['image']}').readAsBytesSync(),
            )!;
            final fw = side['frameWidth']! as int;
            final fh = side['frameHeight']! as int;
            final n = side['frameCount']! as int;
            expect((png.width, png.height), (fw * n, fh), reason: name);
            // Every frame shows something.
            for (var k = 0; k < n; k++) {
              var ink = false;
              for (var y = 0; y < fh && !ink; y++) {
                for (var x = 0; x < fw && !ink; x++) {
                  ink = png.getPixel(k * fw + x, y).a > 0;
                }
              }
              expect(ink, isTrue, reason: '$name frame $k');
            }
            checkSlots(side);
            seen[id] = side;
            if (style is! SmoothStyle) continue;
            // (A touch control is drawn finer: three dots a point.)
            expect(
              hud['designHeight'],
              kind.startsWith('touch_') ? 1170 : 720,
              reason: name,
            );
            expect(hud['kind'], isA<String>(), reason: name);
            // Soft pictures bring no Pixel Forge sprite.
            expect(there('$name.pixelforge.json'), isFalse, reason: name);
            expect(side.containsKey('editable'), isFalse, reason: name);
            expect(side['filter'], 'linear', reason: name);
            final names = (side['frameNames'] as List?)?.cast<String>();
            switch (hud['form']) {
              case 'dial':
                final needle = json('${hud['needle']}.ui.json');
                expect(needle['frameCount'], 1, reason: name);
                final p = (hud['pivot'] as List).cast<num>();
                expect(p[0] > 0 && p[0] < fw && p[1] > 0 && p[1] < fh, isTrue);
                expect(hud['sweep'], greaterThan(0), reason: name);
              case 'arc':
                final c = (hud['centre'] as List).cast<num>();
                expect(c[0] > 0 && c[0] < fw && c[1] > 0, isTrue, reason: name);
                expect(hud['sweep'], greaterThan(0), reason: name);
                expect(names, contains('${names!.first}_lit'), reason: name);
              case 'bar':
                final r = ((hud['fill'] as Map)['rect'] as List).cast<int>();
                expect(r[0] >= 0 && r[0] + r[2] <= fw, isTrue, reason: name);
                expect(r[1] >= 0 && r[1] + r[3] <= fh, isTrue, reason: name);
                expect(
                  names!.contains('lit') ||
                      names.contains('${names.first}_lit'),
                  isTrue,
                  reason: name,
                );
            }
            if (side['kind'] == 'glyphs') {
              expect((hud['advances'] as List).length, n, reason: name);
              expect(hud['spaceAdvance'], greaterThan(0), reason: name);
            }
            if (hud['mapArea'] != null) {
              expect(names, ['back', 'ring'], reason: name);
              for (final m in hud['markers'] as List) {
                expect(there('$m.png'), isTrue, reason: '$name $m');
              }
            }
          }
        }
      }
      // A gauge is a face and one layer, never a picture a level.
      if (style is SmoothStyle) {
        for (final kind in ['speedo', 'tacho', 'boost', 'fuel', 'progress']) {
          final side = seen[style.pieceId(kind)]!;
          expect(side['frameCount'], lessThanOrEqualTo(6), reason: kind);
        }
      }
      // Its layout: every line names a piece and a frame that are there,
      // with the things a game may change.
      final layout = (s['layout']! as List).cast<Map>();
      expect(layout, isNotEmpty);
      for (final line in layout) {
        final side = sidecars(s, line['id'] as String).first;
        expect((pieces[line['kind']] as Map)['id'], line['id']);
        expect(line['anchor'], isA<String>());
        expect((line['offset'] as List).length, 2);
        expect(line['scale'], greaterThan(0));
        expect(line['opacity'], inInclusiveRange(0, 1));
        // (Touch controls wait for a touch screen.)
        expect(line['show'], line['touch'] == null);
        final frame = line['frame'] as String?;
        if (frame != null) {
          final names = (side['frameNames']! as List).cast<String>();
          expect(
            names.any((n) => n == frame || n.startsWith('${frame}_')),
            isTrue,
            reason: '${line['id']} $frame',
          );
        }
      }
    });
  }

  test('a piece of one style goes on a screen of another', () {
    // Same kind, same slot names: only the look differs.
    final styles = racingStyles.whereType<SmoothStyle>().toList();
    Map slotsOf(SmoothStyle s, String kind) => {
      for (final sl
          in ((json('${s.pieceId(kind)}.ui.json')['hud']! as Map)['slots']
              as List))
        (sl as Map)['name']: sl['align'],
    };
    for (final kind in ['position', 'lap', 'time', 'leaderboard_row', 'stat']) {
      for (final s in styles.skip(1)) {
        expect(slotsOf(s, kind), slotsOf(styles.first, kind), reason: kind);
      }
    }
  });
}
