// Review sheets of the screen pieces: dart run tool/screen_sheets.dart <dir>
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';

void main(List<String> args) {
  final dir = args.isEmpty ? 'review' : args.first;
  Directory(dir).createSync(recursive: true);
  void write(String name, List<(String, List<UiPiece>)> rows, {int scale = 4}) {
    File(
      '$dir/$name.png',
    ).writeAsBytesSync(pngOf(reviewSheet(rows, scale: scale, labelWidth: 70)));
    stdout.writeln('$dir/$name.png');
  }

  final plain = screenPlainPieces();
  List<UiPiece> of(bool Function(UiPiece) f) => plain.where(f).toList();
  final kinds = of((p) => p.group == itemKindGroup);
  write('screen_icons', [
    ('commands', of((p) => p.group == 'Icons')),
    ('item kinds', kinds.take(8).toList()),
    ('', kinds.skip(8).toList()),
    ('vehicle', of((p) => p.id.startsWith('vehicle_'))),
    for (final t in uiThemes) ('badge ${t.id}', [screenThemedPieces(t).last]),
  ], scale: 5);
  write('screen_poster', [
    ('wanted_poster', [wantedPosterPiece()]),
  ]);
  write('screen_panels', [
    for (final t in uiThemes) (t.id, screenThemedPieces(t).take(2).toList()),
  ], scale: 3);

  // In use, with stand-in words and numbers (the game's own to fill).
  UiPiece still(Px p) => UiPiece(id: 'x', group: 'x', frames: [p]);
  Px poster(int k, String name, String reward) {
    final piece = wantedPosterPiece() as LaidOutPiece;
    final a = piece.areas;
    final ink = posterPapers.values.elementAt(k)[3];
    final mark = posterPapers.values.elementAt(k)[5];
    final out = Px(piece.width, piece.height);
    // A stand-in face behind the window.
    final pic = a['picture']!;
    out.box(pic.x, pic.y, pic.x + pic.w - 1, pic.y + pic.h - 1, 0xFF8898A8);
    out.box(pic.x + 13, pic.y + 8, pic.x + 28, pic.y + 22, 0xFF3A4150);
    out.box(pic.x + 7, pic.y + 24, pic.x + 34, pic.y + 35, 0xFF3A4150);
    out.paste(piece.frames[k], 0, 0);
    void put(String area, String text, String font, int c) {
      final r = a[area]!;
      final t = textPx(text, font, c);
      out.paste(t, r.x + (r.w - t.w) ~/ 2, r.y + (r.h - t.h) ~/ 2);
    }

    put('header', 'WANTED', 'arcade', mark);
    put('name', name, 'small', ink);
    put('reward', reward, 'small', ink);
    return out;
  }

  Px panel(UiTheme t) {
    final piece = screenThemedPieces(t).first as LaidOutPiece;
    final out = piece.frames.first.copy();
    final a = piece.areas;
    final lamps = screenPlainPieces().firstWhere(
      (p) => p.id == 'vehicle_state',
    );
    final name = textPx('RED WOLF', 'small', t.label);
    out.paste(name, a['name']!.x, a['name']!.y + 1);
    for (final (i, id) in vehiclePanelRows.indexed) {
      final r = a[id]!;
      final v = textPx(
        ['320', '105', '7.7', 'S-E', 'V48', '12t'][i],
        'small',
        t.label,
      );
      out.paste(v, r.x + r.w - v.w - 1, r.y + (r.h - v.h) ~/ 2);
      final l = a['${id}_lamp']!;
      out.paste(lamps.frames[[0, 0, 1, 3, 0, 2][i]], l.x, l.y);
    }
    return out;
  }

  Px mail(UiTheme t) {
    final piece = screenThemedPieces(t)[1];
    final out = stretchSlice(piece.frames.first, piece.slice!, 132, 62);
    out.paste(
      textPx('From: Mechanic', 'small', t.accent[3]),
      piece.slice!.left + 2,
      piece.slice!.top - 11,
    );
    for (final (i, line) in [
      'Your engine is ready.',
      'Come by the garage.',
    ].indexed) {
      out.paste(
        textPx(line, 'small', t.label),
        8,
        piece.slice!.top + 4 + i * 10,
      );
    }
    final badge = screenThemedPieces(t)[2];
    out.paste(badge.frames[2], 132 - 24, 2);
    return out;
  }

  write('screens_in_use', [
    (
      'posters',
      [
        still(poster(0, 'MAD MUSCLE', '5000 G')),
        still(poster(1, 'BIG CANNON', '12000 G')),
        still(poster(2, 'DUST RAT', '800 G')),
      ],
    ),
    for (final t in [uiThemes[0], uiThemes[5], uiThemes[2]])
      (t.id, [still(panel(t)), still(mail(t))]),
  ], scale: 3);
}
