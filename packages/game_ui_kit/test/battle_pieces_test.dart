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
        'icon_mail_2',
        'icon_mail_new',
        'icon_wanted',
        'kind_medicine',
        'kind_food',
        'kind_armour',
        'kind_part',
        'kind_key_item',
        'kind_scrap',
        'status_acid_2',
        'status_down',
        'status_paralysis_2',
        'status_confusion_2',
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
      'icon_money_2',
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

  test('the party face pieces are in the kit, their windows blank', () {
    final all = {for (final p in partyPieces()) p.id: p};
    expect(all.keys, ['face_badge', 'party_head']);
    expect({for (final p in plainPieces()) p.id}, containsAll(all.keys));
    void clear(String id, int x, int y, int w, int h) {
      for (final (n, f) in all[id]!.frames.indexed) {
        expect(
          {
            for (var j = y; j < y + h; j++)
              for (var i = x; i < x + w; i++) f.get(i, j),
          }.length,
          1,
          reason: '$id $n',
        );
      }
    }

    clear('face_badge', 6, 6, 16, 16);
    clear('party_head', 2, 2, 10, 10);
  });

  test('the talking and counting pieces are in the kit, blank where a '
      'game writes', () {
    final all = {for (final p in talkPieces()) p.id: p};
    expect(all.keys, [
      'name_tag',
      'choice_box',
      'place_plate',
      'enemy_tag',
      'command_row',
      'timing_gauge',
      'timing_marker',
      'hit_plate',
      'order_tag',
      'money_plate',
      'pause_badge',
      'floor_badge',
      'ride_bubble',
    ]);
    expect({for (final p in plainPieces()) p.id}, containsAll(all.keys));
    expect(uiGroups, contains('Talk'));
    // (Each window EXPORTS.md names is one flat colour: nothing drawn
    // where a game's words or digits go.)
    void clear(String id, int frame, int x, int y, int w, int h) {
      final f = all[id]!.frames[frame];
      expect(
        {
          for (var j = y; j < y + h; j++)
            for (var i = x; i < x + w; i++) f.get(i, j),
        }.length,
        1,
        reason: '$id $frame',
      );
    }

    clear('name_tag', 0, 3, 2, 38, 9);
    clear('name_tag', 1, 7, 2, 38, 9);
    clear('choice_box', 0, 3, 4, 50, 9);
    clear('choice_box', 0, 3, 17, 50, 9);
    clear('place_plate', 0, 6, 5, 84, 7);
    clear('enemy_tag', 0, 2, 2, 52, 5);
    clear('enemy_tag', 0, 2, 9, 52, 2);
    clear('command_row', 0, 16, 3, 46, 8);
    clear('command_row', 1, 16, 3, 46, 8);
    clear('hit_plate', 0, 11, 7, 22, 10);
    clear('order_tag', 0, 2, 2, 18, 5);
    clear('money_plate', 0, 15, 3, 38, 8);
    clear('floor_badge', 0, 4, 3, 12, 10);
    clear('ride_bubble', 3, 2, 2, 20, 13);
    expect(all['choice_box']!.frameNames, ['none', 'first', 'second']);
    expect(all['command_row']!.frameNames, ['idle', 'picked', 'off']);
    expect(all['ride_bubble']!.frameNames, ['tank', 'car', 'animal', 'blank']);
    // (A fuller bar has more of its fill colour.)
    final tag = all['enemy_tag']!;
    int filled(int f) => [
      for (var x = 2; x <= 53; x++)
        if (tag.frames[f].get(x, 10) != tag.frames[0].get(x, 10)) x,
    ].length;
    expect(filled(1), greaterThan(filled(2)));
    expect(filled(2), greaterThan(filled(3)));
    expect(filled(3), greaterThan(0));
    // (The gauge's best zone lies inside its good zone.)
    final g = all['timing_gauge']!.frames.first;
    expect(g.get(31, 5), isNot(g.get(22, 5)));
    expect(g.get(22, 5), g.get(42, 5));
    expect(g.get(22, 5), isNot(g.get(8, 5)));
    expect(all['timing_marker']!.pivot, (2, 11));
  });

  test('every piece exports and reads back the same', () {
    final dir = Directory.systemTemp.createTempSync('battle_ui');
    addTearDown(() => dir.deleteSync(recursive: true));
    final pieces = [
      ...battlePieces(),
      ...explorePieces(),
      ...talkPieces(),
      ...partyPieces(),
    ];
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
