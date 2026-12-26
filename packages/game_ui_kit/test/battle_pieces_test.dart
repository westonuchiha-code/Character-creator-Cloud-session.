// The battle and vehicle pieces (battle_pieces.dart) and the aiming and
// way-finding pieces (explore_pieces.dart): each is in the kit, exports,
// and reads back from its files as it was drawn.
import 'dart:convert';
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

void main() {
  test('the pieces are in the kit, in their groups', () {
    final ids = {for (final p in battlePieces()) p.id};
    expect(
      ids,
      containsAll([
        'icon_drive',
        'icon_weapon',
        'icon_ammo',
        'icon_repair',
        'icon_tow',
        'icon_mail',
        'icon_mail_new',
        'icon_wanted',
        'kind_medicine',
        'kind_food',
        'kind_armour',
        'kind_part',
        'kind_key_item',
        'kind_scrap',
        'status_acid',
        'status_down',
        'status_paralysis',
        'status_confusion',
        'trouble_lamps',
        'weapon_slot',
        'ride_tag',
        'turn_faces',
      ]),
    );
    final kit = {for (final p in plainPieces()) p.id};
    expect(kit, containsAll(ids));
    expect(uiGroups, containsAll(['Item kinds', 'Battle']));
  });

  test('lamps come dark and lit; a slot has its four states', () {
    final all = battlePieces();
    final lamps = all.firstWhere((p) => p.id == 'trouble_lamps');
    expect(lamps.frameNames, [
      'burn_off',
      'burn_on',
      'acid_off',
      'acid_on',
      'poison_off',
      'poison_on',
      'stun_off',
      'stun_on',
      'down_off',
      'down_on',
    ]);
    for (var i = 0; i < lamps.frames.length; i += 2) {
      final off = lamps.frames[i].px.toSet(),
          on = lamps.frames[i + 1].px.toSet();
      // (Dark: the plate's few greys; lit: the picture's own colours.)
      expect(on.length, greaterThan(off.length), reason: lamps.frameNames![i]);
    }
    final slot = all.firstWhere((p) => p.id == 'weapon_slot');
    expect(slot.frameNames, ['empty', 'loaded', 'picked', 'broken']);
    expect((slot.width, slot.height), (40, 14));
    // (The window is clear for a game's digits in the states that count.)
    for (final s in [1, 2]) {
      final f = slot.frames[s];
      final window = {
        for (var y = 4; y <= 10; y++)
          for (var x = 16; x <= 36; x++) f.get(x, y),
      };
      expect(window.length, 1, reason: slot.frameNames![s]);
    }
  });

  test('the aiming and map pieces are in the kit, with their frames', () {
    final all = {for (final p in explorePieces()) p.id: p};
    expect(all.keys, [
      'lock_brackets',
      'target_bar',
      'ground_ring',
      'range_circle',
      'map_tiles',
      'map_markers',
      'radar',
      'compass',
      'time_badge',
      'item_slot',
      'party_panel',
      'icon_money',
    ]);
    expect({for (final p in plainPieces()) p.id}, containsAll(all.keys));
    expect(uiGroups, containsAll(['Targets', 'Maps']));
    const sides = ['foe', 'friend', 'other', 'picked'];
    for (final id in ['target_bar', 'ground_ring', 'range_circle']) {
      expect(all[id]!.frameNames, sides, reason: id);
    }
    // (The brackets close in and hold; the bar's track is clear.)
    final lock = all['lock_brackets']!;
    expect(lock.kind, UiKind.animation);
    expect(lock.loop, isFalse);
    final bar = all['target_bar']!.frames.first;
    expect(
      {
        for (var y = 1; y <= 2; y++)
          for (var x = 2; x <= 13; x++) bar.get(x, y),
      }.length,
      1,
    );
    // (A range circle is see-through inside, solid on its rim.)
    final circle = all['range_circle']!.frames.first;
    expect(circle.get(32, 14) >>> 24, inExclusiveRange(0, 255));
    expect(circle.get(32, 26) >>> 24, 255);
    expect(all['map_tiles']!.frameNames, mapTileGrids.keys);
    expect(all['map_markers']!.frameNames, mapMarkerGrids.keys);
    expect(all['compass']!.frames.length, 8);
    // (Every compass frame differs: the needle has turned.)
    final seen = <String>{
      for (final f in all['compass']!.frames) f.px.join(','),
    };
    expect(seen.length, 8);
    // (A panel's face socket and bar tracks are where EXPORTS.md says.)
    final panel = all['party_panel']!.frames.first;
    expect(panel.get(10, 10), 0xFF16141E);
    for (final y in [5, 12, 18]) {
      expect(panel.get(24, y), panel.get(61, y), reason: 'track ends $y');
      expect(panel.get(25, y), panel.get(60, y + 2), reason: 'track $y');
    }
  });

  test('every piece exports and reads back the same', () {
    final dir = Directory.systemTemp.createTempSync('battle_ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final pieces = [...battlePieces(), ...explorePieces()];
    expect(exportUiKit(dir.path, pieces: pieces), pieces.length);
    for (final p in pieces) {
      final side = jsonDecode(
        File('${dir.path}/${p.name}.ui.json').readAsStringSync(),
      ) as Map<String, Object?>;
      expect(side['format'], 'ui-piece/1', reason: p.id);
      expect(side['group'], p.group);
      expect(side['frameCount'], p.frames.length, reason: p.id);
      expect(side['frameNames'], p.frameNames, reason: p.id);
      final png = img.decodePng(
        File('${dir.path}/${p.name}.png').readAsBytesSync(),
      )!;
      expect((png.width, png.height), (p.width * p.frames.length, p.height));
      for (final (f, frame) in p.frames.indexed) {
        for (var y = 0; y < p.height; y++) {
          for (var x = 0; x < p.width; x++) {
            final c = png.getPixel(f * p.width + x, y);
            final argb =
                (c.a.toInt() << 24) |
                (c.r.toInt() << 16) |
                (c.g.toInt() << 8) |
                c.b.toInt();
            final want = frame.get(x, y);
            if ((want >> 24) == 0) {
              expect(c.a.toInt(), 0, reason: '${p.id} $f $x,$y');
            } else {
              expect(argb, want, reason: '${p.id} $f $x,$y');
            }
          }
        }
      }
      expect(
        File('${dir.path}/${p.name}.pixelforge.json').existsSync(),
        isTrue,
      );
    }
  });
}
