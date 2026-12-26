// Item icons as small as a game's list draws them: each plain item's own
// exported icon (128 px), and the same picture scaled to 48 and to 32,
// both shown twice as big. Numbered, not named (NAMES=true names them):
// if you cannot tell what one is, its icon is not done.
//
//   cd apps/character_creator && /opt/flutter/bin/flutter test tool/small_icon_sheet_test.dart --dart-define=OUT=/some/dir
//
// Options (all --dart-define=...):
//   OUT=dir           where small_icons_<family>.png go (default .)
//   FAMILY=drop,...   only these families (default: the plain ones; any
//                     family's id works: its ready-made items)
//   ONLY=feather,...  only these kinds of plain item
//   WAYS=true         every colourway, not just the first
//   NAMES=true        their names under them
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/icons.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _family = String.fromEnvironment('FAMILY');
const _only = String.fromEnvironment('ONLY');
const _ways = bool.fromEnvironment('WAYS');
const _names = bool.fromEnvironment('NAMES');

const _perRow = 5, _cw = 312.0, _ch = 152.0;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final render = GraphicsSafety.stage(FacetLook.ps1);
  final families = _family.isEmpty
      ? [for (final f in plainFamilies) f.$1]
      : _family.split(',');

  setUpAll(() async {
    final l = FontLoader('Inter');
    final f = File('/usr/share/fonts/opentype/inter/Inter-Regular.otf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
  });

  test('every kind asked for is a kind', () {
    for (final k in _only.split(',').where((k) => k.isNotEmpty)) {
      expect(plainKind(k), isNotNull, reason: 'ONLY=$k is no plain kind');
    }
  });

  for (final fam in families) {
    test('small icons: $fam', () async {
      final things = <(String, GameItemDesign)>[
        if (!isPlainFamily(fam))
          for (final d in ItemKit.presetsOf(fam)) (d.name, d)
        else
          for (final k in plainKindsOf(fam))
            if (_only.isEmpty || _only.split(',').contains(k.id))
              for (final w in _ways ? k.ways : k.ways.take(1))
                (
                  '${k.label}${_ways ? ', ${w.label}' : ''}',
                  GameItemDesign(
                    name: k.label,
                    family: fam,
                    parts: {'${fam}Kind': k.id, '${fam}Way': '${k.id}.${w.id}'},
                    sliders: {'${fam}Wear': plainWearRest},
                  ),
                ),
      ];
      if (things.isEmpty) return;
      final rows = (things.length + _perRow - 1) ~/ _perRow;
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      final w = _cw * _perRow, h = _ch * rows;
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF3A3F47),
      );
      for (var i = 0; i < things.length; i++) {
        final (name, d) = things[i];
        final x = i % _perRow * _cw + 4, y = i ~/ _perRow * _ch + 4;
        final codec = await ui.instantiateImageCodec(
          await itemIconPng(buildItemModel(d), render),
        );
        final img = (await codec.getNextFrame()).image;
        const full = ui.Rect.fromLTWH(0, 0, 128, 128);
        void well(ui.Rect r, ui.Image im) {
          c.drawRect(r, ui.Paint()..color = const ui.Color(0xFF4A505A));
          c.drawImageRect(
            im,
            ui.Rect.fromLTWH(0, 0, im.width + 0.0, im.height + 0.0),
            r,
            ui.Paint()..filterQuality = ui.FilterQuality.none,
          );
        }

        well(ui.Rect.fromLTWH(x, y, 128, 128), img);
        var sx = x + 132;
        for (final s in [48, 32]) {
          final r2 = ui.PictureRecorder();
          ui.Canvas(r2).drawImageRect(
            img,
            full,
            ui.Rect.fromLTWH(0, 0, s + 0.0, s + 0.0),
            ui.Paint()..filterQuality = ui.FilterQuality.medium,
          );
          final small = await r2.endRecording().toImage(s, s);
          well(ui.Rect.fromLTWH(sx, y, s * 2.0, s * 2.0), small);
          sx += s * 2 + 4;
        }
        final p =
            ui.ParagraphBuilder(ui.ParagraphStyle(fontSize: 11, maxLines: 1))
              ..pushStyle(
                ui.TextStyle(
                  color: const ui.Color(0xFFF2F2F4),
                  fontFamily: 'Inter',
                ),
              )
              ..addText(_names ? '${i + 1} $name' : '${i + 1}');
        c.drawParagraph(
          p.build()..layout(const ui.ParagraphConstraints(width: _cw - 8)),
          ui.Offset(x, y + 131),
        );
      }
      final img = await rec.endRecording().toImage(w.round(), h.round());
      final png = (await img.toByteData(format: ui.ImageByteFormat.png))!;
      File('$_out/small_icons_$fam.png')
          .writeAsBytesSync(png.buffer.asUint8List());
    });
  }
}
