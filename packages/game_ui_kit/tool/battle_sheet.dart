// The battle and vehicle pieces' review sheet:
// dart run tool/battle_sheet.dart <out dir>
// Read back from the exported files (each piece's PNG strip and JSON).
import 'dart:convert';
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';
import 'package:image/image.dart' as img;

void main(List<String> args) {
  final dir = args.isEmpty ? 'review' : args.first;
  final out = Directory('$dir/battle_export')..createSync(recursive: true);
  // (explore as the second argument: the aiming and map pieces; talk:
  // the talking, choosing and counting pieces.)
  final explore = args.length > 1 && args[1] == 'explore';
  final talk = args.length > 1 && args[1] == 'talk';
  final party = args.length > 1 && args[1] == 'party';
  final made = party
      ? partyPieces()
      : talk
      ? talkPieces()
      : explore
      ? explorePieces()
      : battlePieces();
  exportUiKit(out.path, pieces: made);
  // (Every piece again, from its files.)
  final pieces = <UiPiece>[];
  for (final p in made) {
    final j = jsonDecode(
      File('${out.path}/${p.name}.ui.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final strip = img.decodePng(
      File('${out.path}/${p.name}.png').readAsBytesSync(),
    )!;
    final fw = j['frameWidth'] as int, fh = j['frameHeight'] as int;
    final frames = <Px>[];
    for (var f = 0; f < (j['frameCount'] as int); f++) {
      final px = Px(fw, fh);
      for (var y = 0; y < fh; y++) {
        for (var x = 0; x < fw; x++) {
          final c = strip.getPixel(f * fw + x, y);
          px.set(
            x,
            y,
            (c.a.toInt() << 24) |
                (c.r.toInt() << 16) |
                (c.g.toInt() << 8) |
                c.b.toInt(),
          );
        }
      }
      frames.add(px);
    }
    pieces.add(
      UiPiece(
        id: p.id,
        group: p.group,
        frames: frames,
        kind: p.kind,
        frameNames: p.frameNames,
      ),
    );
  }
  UiPiece n(String id) => pieces.firstWhere((p) => p.id == id);
  // (A slot in use: a loaded slot with a count in its window.)
  final digits = numberPieces().firstWhere((p) => p.id == 'digits_hud');
  Px slotWith(int frame, String count) {
    final s = n('weapon_slot').frames[frame].copy();
    if (count.isNotEmpty) {
      final t = glyphLine(digits, text: count);
      s.paste(t, 36 - t.w, 4 + (7 - t.h) ~/ 2);
    }
    return s;
  }

  UiPiece still(Px p) => UiPiece(id: 'x', group: 'x', frames: [p]);
  var number = 0;
  String tag(String what) => '${++number}  $what';
  final rows = explore || talk || party
      ? <(String, List<UiPiece>)>[
          for (final p in pieces) (tag(p.id.replaceAll('_', ' ')), [p]),
        ]
      : <(String, List<UiPiece>)>[
          (
            tag('commands'),
            [for (final p in pieces.where((p) => p.group == 'Icons')) p],
          ),
          (
            tag('item kinds'),
            [for (final p in pieces.where((p) => p.group == 'Item kinds')) p],
          ),
          (
            tag('status'),
            [for (final p in pieces.where((p) => p.group == 'Status')) p],
          ),
          (tag('trouble lamps'), [n('trouble_lamps')]),
          (tag('weapon slot'), [n('weapon_slot')]),
          (
            tag('slots in use'),
            [
              still(slotWith(2, '24')),
              still(slotWith(1, '08')),
              still(slotWith(1, '99')),
              still(slotWith(3, '')),
              still(slotWith(0, '')),
            ],
          ),
          (tag('on foot / driving'), [n('ride_tag')]),
          (tag('turn faces'), [n('turn_faces')]),
        ];
  if (explore) {
    // (In use: a small map laid from the tiles with markers on it, and
    // a fighter panel with its bars filled.)
    final tiles = n('map_tiles'), marks = n('map_markers');
    Px tile(String name) => tiles.frames[tiles.frameNames!.indexOf(name)];
    Px mark(String name) => marks.frames[marks.frameNames!.indexOf(name)];
    const plan = [
      ['room', 'hall_across', 'room', '', 'room_unseen'],
      ['hall_up', '', 'hall_up', '', 'hall_up'],
      ['room', 'hall_across', 'room_here', 'hall_across', 'room'],
      ['', '', 'hall_up', '', ''],
      ['', '', 'room', 'hall_across', 'room'],
    ];
    final map = Px(44, 44)..box(0, 0, 43, 43, 0xE016141E);
    for (final (j, row) in plan.indexed) {
      for (final (i, name) in row.indexed) {
        if (name.isNotEmpty) map.paste(tile(name), 2 + i * 8, 2 + j * 8);
      }
    }
    map
      ..paste(tile('stairs_down'), 34, 34)
      ..paste(tile('chest'), 2, 2)
      ..paste(mark('you'), 17, 17)
      ..paste(mark('foe'), 33, 17)
      ..paste(mark('save'), 1, 17);
    final panel = n('party_panel').frames[1].copy();
    final fill = barFillPiece();
    for (final (name, y, w) in const [
      ('hp', 5, 30),
      ('mp', 12, 22),
      ('time', 18, 14),
    ]) {
      final f = fill.frames[fill.frameNames!.indexOf(name)];
      panel.paste(stretchSlice(f, fill.slice!, w, 3), 25, y);
    }
    final radar = n('radar').frames.first.copy()
      ..paste(mark('you'), 20, 19)
      ..paste(mark('foe'), 30, 9)
      ..paste(mark('foe'), 9, 14)
      ..paste(mark('goal'), 26, 32);
    rows.add((tag('in use'), [still(map), still(radar), still(panel)]));
  }
  if (talk) {
    // (In use: a command list, the gauge with its marker, a hit count
    // and a money count.)
    final list = Px(64, 44);
    for (final (i, f) in const [1, 0, 2].indexed) {
      list.paste(n('command_row').frames[f], 0, i * 15);
    }
    final gauge = Px(64, 16)
      ..paste(n('timing_gauge').frames.first, 0, 6)
      ..paste(n('timing_marker').frames.first, 30, 0);
    final hits = n('hit_plate').frames[1].copy();
    final count = glyphLine(digits, text: '27');
    hits.paste(count, (44 - count.w) ~/ 2, (24 - count.h) ~/ 2);
    final money = n('money_plate').frames.first.copy();
    final coin = explorePieces().firstWhere((p) => p.id == 'icon_money_2');
    money.paste(coin.frames.first, 0, 0);
    final sum = glyphLine(digits, text: '4850');
    money.paste(sum, 52 - sum.w, 3 + (8 - sum.h) ~/ 2);
    final floor = n('floor_badge').frames[2].copy();
    final no = glyphLine(digits, text: '3');
    floor.paste(no, 4 + (12 - no.w) ~/ 2, 3 + (10 - no.h) ~/ 2);
    rows.add((
      tag('in use'),
      [still(list), still(gauge), still(hits), still(money), still(floor)],
    ));
  }
  final name = party
      ? 'party_pieces'
      : talk
      ? 'talk_pieces'
      : explore
      ? 'explore_pieces'
      : 'battle_pieces';
  File('$dir/$name.png').writeAsBytesSync(
    pngOf(
      reviewSheet(
        rows,
        scale: explore || talk || party ? 5 : 6,
        labelWidth: 60,
      ),
    ),
  );
  stdout.writeln('$dir/$name.png');
}
