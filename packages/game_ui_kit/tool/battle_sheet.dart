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
  // (SET=explore in the second argument: the aiming and map pieces.)
  final explore = args.length > 1 && args[1] == 'explore';
  final made = explore ? explorePieces() : battlePieces();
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
  final rows = explore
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
  final name = explore ? 'explore_pieces' : 'battle_pieces';
  File('$dir/$name.png').writeAsBytesSync(
    pngOf(reviewSheet(rows, scale: explore ? 5 : 6, labelWidth: 60)),
  );
  stdout.writeln('$dir/$name.png');
}
