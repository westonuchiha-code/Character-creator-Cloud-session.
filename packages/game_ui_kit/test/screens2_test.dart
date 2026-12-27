import 'dart:convert';
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;
import 'package:pixel_kit/pixel_kit.dart';
import 'package:test/test.dart';

void main() {
  UiPiece plain(String id) => plainPieces().firstWhere((p) => p.id == id);
  UiPiece themed(UiTheme t, String id) =>
      themedPieces(t).firstWhere((p) => p.id == id);

  test('the pieces asked for are there, each in its group', () {
    for (final s in [
      'paralysis',
      'confusion',
      'acid',
      'part_broken',
      'out_of_shells',
    ]) {
      expect(plain('status_$s').group, 'Status');
      expect((plain('status_$s').width, plain('status_$s').height), (12, 12));
    }
    for (final i in ['buy', 'sell', 'money']) {
      expect(plain('icon_$i').group, 'Icons');
    }
    expect(plain('equip_ghost').frameNames, [
      'weapon',
      'head',
      'body',
      'hands',
      'feet',
      'accessory',
    ]);
    final markers = plainPieces().where((p) => p.group == markerGroup);
    expect(markers.map((p) => p.id), [
      for (final k in [
        'shop_items',
        'shop_weapons',
        'shop_armour',
        'shop_parts',
        'inn',
        'bar',
        'medic',
        'fuel',
        'save',
        'exit',
        'wanted',
      ])
        'marker_$k',
    ]);
    // No two markers look alike, and each is told by its colour too.
    final looks = {for (final m in markers) m.frames[0].px.join(',')};
    expect(looks, hasLength(markers.length));
    expect(uiGroups.last, markerGroup);
  });

  test('screen changes into battle: cover more each frame, end covered', () {
    for (final k in transitionKinds.keys) {
      final p = plain('transition_$k');
      expect(p.kind, UiKind.animation);
      expect(p.loop, isFalse);
      expect((p.width, p.height), (48, 27));
      expect(p.durationsMs, hasLength(p.frames.length));
      var before = 0;
      for (final f in p.frames) {
        final n = f.px.where((c) => alphaOf(c) != 0).length;
        expect(n, greaterThan(before), reason: k);
        // One flat colour over the picture.
        expect(f.px.where((c) => alphaOf(c) != 0).toSet(), {transitionInk});
        before = n;
      }
      expect(before, 48 * 27, reason: '$k ends with the screen covered');
    }
    expect(transitionKinds.keys, ['iris', 'slash', 'blinds', 'squares']);
  });

  test('the screen change out of battle: covered, then clearer each frame', () {
    final p = plain('transition_out_tear');
    expect(p.kind, UiKind.animation);
    expect(p.loop, isFalse);
    expect((p.width, p.height), (48, 27));
    expect(p.frames, hasLength(8));
    expect(p.durationsMs, hasLength(8));
    var before = 48 * 27 + 1;
    for (final f in p.frames) {
      final dark = f.px.where((c) => alphaOf(c) != 0);
      expect(dark.length, lessThan(before));
      expect(dark.toSet().difference({transitionInk}), isEmpty);
      before = dark.length;
    }
    final first = p.frames.first.px;
    expect(first.where((c) => alphaOf(c) != 0), hasLength(48 * 27));
    // Ends with scraps at the two sides and nothing over the middle.
    expect(before, inInclusiveRange(1, 48 * 27 ~/ 20));
    final last = p.frames.last;
    for (var y = 0; y < 27; y++) {
      for (var x = 6; x < 42; x++) {
        expect(alphaOf(last.px[y * 48 + x]), 0);
      }
    }
    // Its own shape: no frame of it is one of the ways in.
    final ins = {
      for (final k in transitionKinds.keys)
        for (final f in plain('transition_$k').frames.take(7)) f.px.join(','),
    };
    for (final f in p.frames) {
      expect(ins, isNot(contains(f.px.join(','))));
    }
  });

  test('every screen change comes in white too, the same shapes', () {
    for (final id in [...transitionKinds.keys, 'out_tear']) {
      final dark = plain('transition_$id');
      final white = plain('transition_${id}_white');
      expect(white.durationsMs, dark.durationsMs);
      expect((white.kind, white.loop), (dark.kind, dark.loop));
      expect(white.frames, hasLength(dark.frames.length));
      for (final (i, f) in white.frames.indexed) {
        expect(f.px.where((c) => alphaOf(c) != 0).toSet(), {0xFFFFFFFF});
        expect(
          [for (final c in f.px) alphaOf(c)],
          [for (final c in dark.frames[i].px) alphaOf(c)],
          reason: '$id $i',
        );
      }
    }
  });

  test('rows, slots and the banner stretch and keep their fixed ends', () {
    for (final t in uiThemes) {
      for (final (id, states) in [
        ('shop_row', ['normal', 'selected', 'disabled']),
        ('shop_tab', ['off', 'on']),
        ('save_slot', ['empty', 'filled', 'selected']),
        ('place_banner', null),
      ]) {
        final p = themed(t, id);
        expect(p.kind, UiKind.nineSlice, reason: id);
        expect(p.frameNames, states, reason: id);
        final s = p.slice!;
        for (final f in p.frames) {
          final out = stretchSlice(f, s, p.width + 60, p.height);
          expect(out.w, p.width + 60);
          // The left end and the right end are as drawn.
          for (var y = 0; y < p.height; y++) {
            for (var x = 0; x < s.left; x++) {
              expect(out.get(x, y), f.get(x, y), reason: '${p.name} left');
            }
            for (var x = 1; x <= s.right; x++) {
              expect(
                out.get(out.w - x, y),
                f.get(f.w - x, y),
                reason: '${p.name} right',
              );
            }
          }
        }
        // The states can be told apart.
        final looks = {for (final f in p.frames) f.px.join(',')};
        expect(looks, hasLength(p.frames.length), reason: p.name);
      }
      final slot = themed(t, 'equip_slot') as LaidOutPiece;
      expect(slot.frameNames, ['empty', 'filled', 'selected', 'locked']);
      final a = slot.areas['item']!;
      expect((a.w, a.h), (16, 16));
      expect(plain('item_gun').width, a.w);
    }
  });

  test('areas sit inside their pieces, in the fixed ends where they must', () {
    for (final t in uiThemes) {
      for (final id in [
        'money_counter',
        'shop_row',
        'equip_slot',
        'save_slot',
      ]) {
        final p = themed(t, id) as LaidOutPiece;
        final boxes = p.areas.values.toList();
        for (final a in boxes) {
          expect(a.x >= 0 && a.y >= 0 && a.w > 0 && a.h > 0, isTrue);
          expect(a.x + a.w <= p.width && a.y + a.h <= p.height, isTrue);
        }
        for (var i = 0; i < boxes.length; i++) {
          for (var j = i + 1; j < boxes.length; j++) {
            final a = boxes[i], b = boxes[j];
            expect(
              a.x + a.w <= b.x ||
                  b.x + b.w <= a.x ||
                  a.y + a.h <= b.y ||
                  b.y + b.h <= a.y,
              isTrue,
              reason: '${p.name}: areas $i and $j overlap',
            );
          }
        }
      }
      final row = themed(t, 'shop_row') as LaidOutPiece;
      final s = row.slice!;
      // The icon is in the fixed left end, the price in the fixed right.
      expect(row.areas['icon']!.x + 16, lessThanOrEqualTo(s.left));
      expect(row.areas['price']!.x, greaterThanOrEqualTo(row.width - s.right));
      final save = themed(t, 'save_slot') as LaidOutPiece;
      expect(
        save.areas['picture']!.x + save.areas['picture']!.w,
        lessThanOrEqualTo(save.slice!.left),
      );
    }
  });

  test('they export: areas, states, timing and slice read back', () {
    final dir = Directory.systemTemp.createTempSync('ui_screens2');
    addTearDown(() => dir.deleteSync(recursive: true));
    final t = uiThemes[2];
    final pieces = [...screens2PlainPieces(), ...screens2ThemedPieces(t)];
    expect(exportUiKit(dir.path, pieces: pieces), pieces.length);
    Map<String, Object?> side(String name) =>
        jsonDecode(File('${dir.path}/$name.ui.json').readAsStringSync())
            as Map<String, Object?>;
    for (final p in pieces) {
      final j = side(p.name);
      expect(j['format'], 'ui-piece/1', reason: p.name);
      expect(j['frameCount'], p.frames.length);
      expect(j['group'], p.group);
      final png = img.decodePng(
        File('${dir.path}/${p.name}.png').readAsBytesSync(),
      )!;
      expect(png.height, p.height, reason: p.name);
      expect(png.width, greaterThanOrEqualTo(p.width * p.frames.length));
      expect(File('${dir.path}/${p.name}.pixelforge.json').existsSync(), true);
    }
    final row = side('shop_row_${t.id}');
    expect(row['frameNames'], ['normal', 'selected', 'disabled']);
    expect(row['slice'], isNotNull);
    expect((row['areas'] as Map).keys, ['icon', 'name', 'price']);
    final a = shopRowAreas['price']!;
    expect((row['areas'] as Map)['price'], [a.x, a.y, a.w, a.h]);
    expect((side('save_slot_${t.id}')['areas'] as Map).keys, [
      'picture',
      'title',
      'place',
      'time',
    ]);
    expect((side('money_counter_${t.id}')['areas'] as Map).keys, ['amount']);
    final wipe = side('transition_iris');
    expect(wipe['kind'], 'animation');
    expect(wipe['frameCount'], 8);
    final out = side('transition_out_tear');
    expect(out['kind'], 'animation');
    expect(out['frameCount'], 8);
    expect(out['loop'], isFalse);
    expect(side('transition_out_tear_white')['frameCount'], 8);
    expect(side('equip_ghost')['frameNames'], equipGhostGrids.keys.toList());
    expect(side('marker_save')['group'], markerGroup);
  });
}
