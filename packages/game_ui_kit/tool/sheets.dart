// Review sheets: dart run tool/sheets.dart <out dir>
import 'dart:io';

import 'package:game_ui_kit/game_ui_kit.dart';

void main(List<String> args) {
  final dir = args.isEmpty ? 'review' : args.first;
  Directory(dir).createSync(recursive: true);
  void write(String name, List<(String, List<UiPiece>)> rows) {
    File('$dir/$name.png').writeAsBytesSync(pngOf(reviewSheet(rows)));
    stdout.writeln('$dir/$name.png');
  }

  final ids = arrowPieces(uiThemes.first).map((p) => p.id).toList();
  final cids = cursorPieces(uiThemes.first).map((p) => p.id).toList();
  write('arrows_cursors', [
    for (final (i, id) in ids.indexed)
      (id, [for (final t in uiThemes) arrowPieces(t)[i]]),
    for (final p in handPieces()) (p.id, [p]),
    for (final (i, id) in cids.indexed)
      (id, [for (final t in uiThemes) cursorPieces(t)[i]]),
  ]);
  final bids = buttonPieces(uiThemes.first).map((p) => p.id).toList();
  write('buttons_prompts', [
    for (final (i, id) in bids.indexed)
      (id, [for (final t in uiThemes) buttonPieces(t)[i]]),
    for (final p in promptPieces()) (p.id, [p]),
  ]);
  final nums = numberPieces();
  UiPiece n(String id) => nums.firstWhere((p) => p.id == id);
  final hit = n('burst').frames.last.copy();
  final crit = glyphLine(n('digits_critical'), text: '1250');
  hit.paste(crit, (hit.w - crit.w) ~/ 2, (hit.h - crit.h) ~/ 2);
  UiPiece still(Px p) => UiPiece(id: 'x', group: 'x', frames: [p]);
  write('numbers_popups', [
    for (final p in nums) (p.id, [p]),
    (
      'in use',
      [
        still(glyphLine(n('digits_damage'), text: '-120')),
        still(glyphLine(n('digits_heal'), text: '+340')),
        still(glyphLine(n('digits_mp'), text: '+25')),
        still(hit),
        still(glyphLine(n('digits_hud'), text: '252/300')),
      ],
    ),
  ]);
  final icons = iconPieces();
  File('$dir/icons.png').writeAsBytesSync(
    pngOf(
      reviewSheet(
        [
          for (final g in ['Icons', 'Status'])
            for (var i = 0; i < icons.length; i += 8)
              (
                i == 0 ? g : '',
                [
                  for (final p
                      in icons.where((p) => p.group == g).skip(i).take(8))
                    p,
                ],
              ),
        ]..removeWhere((r) => r.$2.isEmpty),
        scale: 6,
        labelWidth: 50,
      ),
    ),
  );
  stdout.writeln('$dir/icons.png');
  final wids = windowPieces(uiThemes.first).map((p) => p.id).toList();
  // A bar put together: frame, a fill part way, per theme.
  Px bar(UiTheme t, String fill, int pct) {
    final f = stretchSlice(
      barPieces(t).first.frames.first,
      (left: 3, top: 3, right: 3, bottom: 3),
      64,
      8,
    );
    final fp = barFillPiece();
    final k = fp.frameNames!.indexOf(fill);
    final w = (60 * pct / 100).round();
    if (w > 0) {
      f.paste(stretchSlice(fp.frames[k], fp.slice!, w, 4), 2, 2);
    }
    return f;
  }

  write('windows_bars', [
    for (final (i, id) in wids.indexed)
      (id, [for (final t in uiThemes) windowPieces(t)[i]]),
    ('bar_frame', [for (final t in uiThemes) barPieces(t).first]),
    ('bar_fill', [barFillPiece()]),
    (
      'bars in use',
      [
        for (final t in uiThemes)
          UiPiece(
            id: 'x',
            group: 'x',
            frames: [
              Px(64, 30)
                ..paste(bar(t, 'hp', 80), 0, 0)
                ..paste(bar(t, 'mp', 45), 0, 10)
                ..paste(bar(t, 'time', 100), 0, 20),
            ],
          ),
      ],
    ),
  ]);
  write('animations', [
    for (final t in uiThemes) ('spinner ${t.id}', [animationPieces(t)[0]]),
    for (final t in uiThemes) ('arrow ${t.id}', [animationPieces(t)[1]]),
    ('press_blink', [pressBlinkPiece()]),
    for (final p in [
      ...arrowPieces(uiThemes.first).where((p) => p.kind == UiKind.animation),
      ...handPieces().take(2),
      numberPieces().firstWhere((p) => p.id == 'burst'),
    ])
      (p.id, [p]),
  ]);
}
