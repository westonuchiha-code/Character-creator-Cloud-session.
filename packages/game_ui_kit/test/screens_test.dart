import 'dart:convert';
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;
import 'package:pixel_kit/pixel_kit.dart';
import 'package:test/test.dart';

void main() {
  UiPiece plain(String id) => plainPieces().firstWhere((p) => p.id == id);

  test('the new groups come last and the pieces asked for are there', () {
    expect(uiGroups.sublist(uiGroups.length - 3), [
      itemKindGroup,
      screenGroup,
      markerGroup,
    ]);
    final ids = {for (final p in plainPieces()) p.id};
    // Commands: the old ones and the new ones together cover the list.
    for (final c in [
      'attack', 'items', 'defend', 'run', 'equip', 'save', //
      'talk', 'look', 'use', 'get_in', 'get_out', 'mail',
    ]) {
      expect(ids, contains('icon_$c'));
    }
    expect(itemKindGrids.length, 19);
    expect(itemKindGrids, contains('toast'));
    for (final k in itemKindGrids.keys) {
      expect(plain('item_$k').group, itemKindGroup);
      expect((plain('item_$k').width, plain('item_$k').height), (16, 16));
    }
    for (final v in vehiclePanelRows) {
      expect(plain('vehicle_$v').group, screenGroup);
    }
    expect(plain('vehicle_state').frameNames, [
      'ok',
      'damaged',
      'broken',
      'none',
    ]);
    expect(plain('icon_mail').frameNames, ['closed', 'open']);
    for (final t in uiThemes) {
      expect(
        [
          for (final p in themedPieces(t))
            if (p.group == screenGroup) p.id,
        ],
        [
          'vehicle_panel',
          'mail_window',
          'badge_new',
          'money_counter',
          'shop_row',
          'shop_tab',
          'equip_slot',
          'place_banner',
          'save_slot',
        ],
        reason: t.id,
      );
    }
  });

  test('wanted poster: three papers, a clear picture window, areas inside', () {
    final p = wantedPosterPiece() as LaidOutPiece;
    expect(p.frameNames, posterPapers.keys.toList());
    expect(p.areas.keys, ['header', 'picture', 'name', 'reward']);
    final pic = p.areas['picture']!;
    for (final f in p.frames) {
      for (var y = pic.y; y < pic.y + pic.h; y++) {
        for (var x = pic.x; x < pic.x + pic.w; x++) {
          expect(alphaOf(f.get(x, y)), 0, reason: 'picture window $x,$y');
        }
      }
      // Paper all round the window.
      expect(alphaOf(f.get(pic.x - 1, pic.y + 2)), 255);
      expect(alphaOf(f.get(pic.x + pic.w, pic.y + 2)), 255);
    }
    for (final a in p.areas.values) {
      expect(a.x >= 0 && a.y >= 0, isTrue);
      expect(a.x + a.w <= p.width && a.y + a.h <= p.height, isTrue);
    }
  });

  test('vehicle panel: a slot and a lamp spot per part, none overlapping', () {
    for (final t in uiThemes) {
      final p = themedPieces(
        t,
      ).firstWhere((p) => p.id == 'vehicle_panel') as LaidOutPiece;
      expect(p.areas.keys, [
        'name',
        for (final r in vehiclePanelRows) ...[r, '${r}_lamp'],
      ]);
      final boxes = p.areas.values.toList();
      for (final a in boxes) {
        expect(a.w > 0 && a.h > 0, isTrue);
        expect(a.x >= 0 && a.y >= 0, isTrue, reason: t.id);
        expect(a.x + a.w <= p.width && a.y + a.h <= p.height, isTrue);
      }
      for (var i = 0; i < boxes.length; i++) {
        for (var j = i + 1; j < boxes.length; j++) {
          final a = boxes[i], b = boxes[j];
          final apart =
              a.x + a.w <= b.x ||
              b.x + b.w <= a.x ||
              a.y + a.h <= b.y ||
              b.y + b.h <= a.y;
          expect(apart, isTrue, reason: '${t.id}: areas $i and $j overlap');
        }
      }
      // The state lamp fits its spot; a slot holds four small digits.
      final lamp = plain('vehicle_state');
      final spot = p.areas['armour_lamp']!;
      expect((spot.w, spot.h), (lamp.width, lamp.height));
      expect(p.areas['armour']!.w, greaterThanOrEqualTo(24));
    }
  });

  test('mail window stretches to any size and keeps its header', () {
    for (final t in uiThemes) {
      final p = themedPieces(t).firstWhere((p) => p.id == 'mail_window');
      final s = p.slice!;
      expect(p.kind, UiKind.nineSlice);
      for (final (w, h) in [(60, 40), (200, 120)]) {
        final out = stretchSlice(p.frames.first, s, w, h);
        expect((out.w, out.h), (w, h));
        // The header strip (with its envelope) is in the fixed top part.
        for (var y = 0; y < s.top; y++) {
          for (var x = 0; x < s.left; x++) {
            expect(out.get(x, y), p.frames.first.get(x, y));
          }
        }
      }
    }
  });

  test('they export: areas, variants and slice read back from the files', () {
    final dir = Directory.systemTemp.createTempSync('ui_screens');
    addTearDown(() => dir.deleteSync(recursive: true));
    final t = uiThemes.first;
    final pieces = [...screenPlainPieces(), ...screenThemedPieces(t)];
    expect(exportUiKit(dir.path, pieces: pieces), pieces.length);
    Map<String, Object?> side(String name) =>
        jsonDecode(File('${dir.path}/$name.ui.json').readAsStringSync())
            as Map<String, Object?>;
    for (final p in pieces) {
      final j = side(p.name);
      expect(j['format'], 'ui-piece/1', reason: p.name);
      expect(j['frameCount'], p.frames.length);
      final png = img.decodePng(
        File('${dir.path}/${p.name}.png').readAsBytesSync(),
      )!;
      expect(png.height, p.height, reason: p.name);
      expect(png.width, greaterThanOrEqualTo(p.width * p.frames.length));
      expect(File('${dir.path}/${p.name}.pixelforge.json').existsSync(), true);
    }
    final poster = side('wanted_poster');
    expect(poster['frameNames'], posterPapers.keys.toList());
    final areas = poster['areas'] as Map<String, Object?>;
    final pic = posterAreas['picture']!;
    expect(areas['picture'], [pic.x, pic.y, pic.w, pic.h]);
    // The picture window is clear in the PNG itself.
    final png = img.decodePng(
      File('${dir.path}/wanted_poster.png').readAsBytesSync(),
    )!;
    expect(png.getPixel(pic.x + pic.w ~/ 2, pic.y + pic.h ~/ 2).a, 0);
    final panel = side('vehicle_panel_${t.id}')['areas'] as Map;
    expect(panel.keys, containsAll([...vehiclePanelRows, 'name', 'load_lamp']));
    expect(side('mail_window_${t.id}')['slice'], isNotNull);
    expect(side('badge_new_${t.id}')['frameNames'], ['dot', 'burst', 'word']);
  });

  test('the toast icon is in every style, exported', () {
    for (final t in uiThemes) {
      final piece = uiPieces(t).singleWhere((p) => p.id == 'item_toast');
      final dir = Directory.systemTemp.createTempSync('toast_icon');
      try {
        exportUiKit(dir.path, pieces: [piece]);
        final files = dir.listSync(recursive: true).whereType<File>().toList();
        final png = files.singleWhere((f) => f.path.endsWith('.png'));
        final p = img.decodePng(png.readAsBytesSync())!;
        expect((p.width, p.height), (16, 16), reason: t.id);
        expect(p.getPixel(0, 0).a, 0);
        expect(p.getPixel(8, 9).a, 255);
        final json = files.singleWhere((f) => f.path.endsWith('.ui.json'));
        expect(json.readAsStringSync(), contains('item_toast'));
      } finally {
        dir.deleteSync(recursive: true);
      }
    }
  });

  test('the life and speed icons are in every style, exported', () {
    for (final t in uiThemes) {
      for (final id in ['item_life', 'item_speed']) {
        final piece = uiPieces(t).singleWhere((p) => p.id == id);
        final dir = Directory.systemTemp.createTempSync('ui_icon');
        try {
          exportUiKit(dir.path, pieces: [piece]);
          final files = dir
              .listSync(recursive: true)
              .whereType<File>()
              .toList();
          final png = files.singleWhere((f) => f.path.endsWith('.png'));
          final p = img.decodePng(png.readAsBytesSync())!;
          expect((p.width, p.height), (16, 16), reason: '${t.id} $id');
          expect(p.getPixel(0, 0).a, 0);
          expect(p.getPixel(8, 9).a, 255);
          final json = files.singleWhere((f) => f.path.endsWith('.ui.json'));
          expect(json.readAsStringSync(), contains(id));
        } finally {
          dir.deleteSync(recursive: true);
        }
      }
    }
  });
}
