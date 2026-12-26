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

  // The second batch.
  final plain2 = screens2PlainPieces();
  List<UiPiece> of2(bool Function(UiPiece) f) => plain2.where(f).toList();
  write('screen2_icons', [
    ('status', of2((p) => p.group == 'Status')),
    ('shop', of2((p) => p.group == 'Icons')),
    ('equip ghosts', of2((p) => p.id == 'equip_ghost')),
    ('markers', of2((p) => p.group == markerGroup)),
  ], scale: 5);
  write('screen2_transitions', [
    for (final p in of2((p) => p.id.startsWith('transition_')))
      (p.id.substring(11), [p]),
  ], scale: 2);
  write('screen2_pieces', [
    for (final t in uiThemes) (t.id, screens2ThemedPieces(t)),
  ], scale: 2);

  LaidOutPiece laid(UiTheme t, String id) =>
      screens2ThemedPieces(t).firstWhere((p) => p.id == id) as LaidOutPiece;
  UiPiece piece(UiTheme t, String id) =>
      screens2ThemedPieces(t).firstWhere((p) => p.id == id);
  final itemIcons = {for (final p in screenPlainPieces()) p.id: p.frames[0]};
  void words(Px out, UiArea a, String text, int c, {bool right = false}) {
    final w = textPx(text, 'small', c);
    out.paste(w, right ? a.x + a.w - w.w : a.x, a.y + (a.h - w.h) ~/ 2);
  }

  // A shop: tabs, rows, the money counter.
  Px shop(UiTheme t) {
    final out = windowPx(t, 170, 112);
    final tab = piece(t, 'shop_tab');
    for (final (i, word) in ['BUY', 'SELL'].indexed) {
      final f = stretchSlice(tab.frames[i == 0 ? 1 : 0], tab.slice!, 40, 15);
      out.paste(f, 8 + i * 42, 6);
      final w = textPx(word, 'small', i == 0 ? t.ink : t.label);
      out.paste(w, 8 + i * 42 + (40 - w.w) ~/ 2, 10);
    }
    final money = laid(t, 'money_counter');
    final m = money.frames[0].copy();
    words(m, money.areas['amount']!, '4850', t.label, right: true);
    out.paste(m, 170 - 68, 5);
    final row = laid(t, 'shop_row');
    for (final (i, (icon, name, price)) in [
      ('item_medicine', 'Repair kit', '120'),
      ('item_ammo', 'Shells x10', '60'),
      ('item_fuel', 'Fuel can', '45'),
      ('item_part', 'Engine part', '9000'),
    ].indexed) {
      const w = 154;
      final state = i == 1 ? 1 : (i == 3 ? 2 : 0);
      final f = stretchSlice(row.frames[state], row.slice!, w, 22);
      final a = row.areas;
      f.paste(itemIcons[icon]!, a['icon']!.x, a['icon']!.y);
      final ink = state == 1 ? t.ink : (state == 2 ? t.grey[0] : t.label);
      final grow = w - row.width;
      words(f, (x: a['name']!.x, y: a['name']!.y, w: 80, h: 8), name, ink);
      final pr = a['price']!;
      words(
        f,
        (x: pr.x + grow, y: pr.y, w: pr.w, h: pr.h),
        price,
        state == 2 ? t.grey[2] : t.label,
        right: true,
      );
      out.paste(f, 8, 22 + i * 21);
    }
    return out;
  }

  // Equipment: slots with ghosts, items, the selected and a locked one.
  Px equip(UiTheme t) {
    final out = windowPx(t, 92, 64);
    final slot = laid(t, 'equip_slot');
    final ghosts = plain2.firstWhere((p) => p.id == 'equip_ghost');
    final spec = [
      (1, 'item_gun'),
      (0, ''),
      (2, 'item_armour'),
      (0, ''),
      (0, ''),
      (3, ''),
    ];
    for (final (i, (state, icon)) in spec.indexed) {
      final f = slot.frames[state].copy();
      final a = slot.areas['item']!;
      if (icon.isNotEmpty) {
        f.paste(itemIcons[icon]!, a.x, a.y);
      } else if (state == 0) {
        f.paste(ghosts.frames[i], a.x + 2, a.y + 2);
      }
      out.paste(f, 8 + (i % 3) * 26, 8 + (i ~/ 3) * 26);
    }
    return out;
  }

  Px banner(UiTheme t) {
    final b = piece(t, 'place_banner');
    final out = stretchSlice(b.frames[0], b.slice!, 124, 20);
    final w = textPx('RUST HOLLOW', 'small', t.label);
    out.paste(w, (124 - w.w) ~/ 2, 6);
    return out;
  }

  Px saves(UiTheme t) {
    final out = windowPx(t, 166, 136);
    final slot = laid(t, 'save_slot');
    for (var i = 0; i < 3; i++) {
      final state = i == 0 ? 2 : (i == 1 ? 1 : 0);
      final f = stretchSlice(slot.frames[state], slot.slice!, 150, 40);
      final a = slot.areas;
      if (state != 0) {
        final ink = state == 2 ? t.ink : t.label;
        words(f, a['title']!, i == 0 ? 'File 1  Lv 12' : 'File 2  Lv 7', ink);
        words(f, a['place']!, i == 0 ? 'Rust Hollow' : 'Salt Flats', ink);
        words(f, a['time']!, i == 0 ? '12:40' : '5:02', ink);
        final pic = a['picture']!;
        f.paste(
          itemIcons[i == 0 ? 'item_hat' : 'item_key']!,
          pic.x + 4,
          pic.y + 4,
        );
      } else {
        words(f, a['title']!, 'Empty', t.grey[2]);
      }
      out.paste(f, 8, 6 + i * 42);
    }
    return out;
  }

  write('screens2_in_use', [
    for (final t in [uiThemes[0], uiThemes[5], uiThemes[2]]) ...[
      (t.id, [still(shop(t)), still(saves(t))]),
      ('', [still(equip(t)), still(banner(t))]),
    ],
  ], scale: 3);
}
