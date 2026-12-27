// Review sheets of the monsters' pictures and icons (monster_pictures.dart),
// one per look, read back from the exported PNGs: each picture, its icon
// at its real size, and its 32-pixel icon (real size, and enlarged without
// smoothing), on a dark and a light backdrop; and how much of the 32-pixel
// icon is solid.
//   MODE=review    ready-made ones of every kind (with TYPE, all of its)
//   MODE=extremes  every slider at its ends and random mixes
//   TYPE=<kind>    that kind only
//
//   flutter test tool/monster_pictures_sheet_test.dart --enable-impeller \
//     --enable-flutter-gpu --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/monsters/monster_pictures.dart';
import 'package:character_creator/src/portraits.dart' show pngOf;
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'review');
const _type = String.fromEnvironment('TYPE');

/// The designs shown of kind [t], with their labels.
List<(String, MonsterDesign)> _designs(MonsterType t) {
  if (_mode == 'review') {
    final p = t.presets;
    return [
      for (final d in _type.isEmpty ? {p.first, p[p.length ~/ 2], p.last} : p)
        (d.name, d),
    ];
  }
  MonsterDesign ends(double Function(MonsterSlider s) at) {
    var d = t.start;
    for (final s in t.sliders) {
      d = s.setIn(d, at(s));
    }
    return MonsterKit.repair(d);
  }

  return [
    ('all small', ends((s) => s.min)),
    ('all big', ends((s) => s.max)),
    for (final s in t.sliders)
      if (s.id != 'size') ...[
        ('${s.id} min', MonsterKit.repair(s.setIn(t.start, s.min))),
        ('${s.id} max', MonsterKit.repair(s.setIn(t.start, s.max))),
      ],
    for (var i = 1; i <= 9; i++)
      ('random $i', MonsterKit.shuffle(t.start, null, i * 17)),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sheets', () async {
    final font = FontLoader('Sheet')
      ..addFont(
        File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf')
            .readAsBytes()
            .then(ByteData.sublistView),
      );
    await font.load();
    await GpuRenderer.prepare();
    final types = [
      for (final t in MonsterKit.types.values)
        if (_type.isEmpty || t.id == _type) t,
    ];
    const big = _mode == 'review' ? 256.0 : 128.0;
    const cw = big + 128 + 128 + 24, ch = big + 22;
    const perRow = _mode == 'review' ? 3 : 4;
    for (final look in monsterPictureLooks) {
      final cells = <(String, ui.Image, ui.Image, ui.Image)>[];
      for (final t in types) {
        for (final (name, d) in _designs(t)) {
          final files = await monsterPictures(
            d,
            build: (d, look) async => buildMonsterModel(d, look),
          );
          Future<ui.Image> read(String kind) async {
            final codec = await ui.instantiateImageCodec(
              files[monsterPictureSuffix(kind, look.name)]!,
            );
            return (await codec.getNextFrame()).image;
          }

          final small = await read('icon32');
          final px = (await small.toByteData())!;
          var solid = 0.0;
          for (var i = 3; i < px.lengthInBytes; i += 4) {
            solid += px.getUint8(i) / 255 / (small.width * small.height);
          }
          cells.add((
            '${t.label}: $name  ${(solid * 100).round()}%',
            await read('picture'),
            await read('icon'),
            small,
          ));
        }
      }
      final rows = (cells.length / perRow).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      final plain = ui.Paint();
      final nearest = ui.Paint()..filterQuality = ui.FilterQuality.none;
      final smooth = ui.Paint()..filterQuality = ui.FilterQuality.medium;
      ui.Rect box(ui.Image i) =>
          ui.Rect.fromLTWH(0, 0, i.width + 0.0, i.height + 0.0);
      for (final (i, (name, pic, icon, small)) in cells.indexed) {
        final x = (i % perRow) * cw, y = (i ~/ perRow) * ch;
        c.drawRect(
          ui.Rect.fromLTWH(x, y, cw, ch),
          ui.Paint()..color = const ui.Color(0xFF20232B),
        );
        // (The dark half, and the light half under it or beside it.)
        final light = ui.Paint()..color = const ui.Color(0xFFE9E4D6);
        c
          ..drawRect(ui.Rect.fromLTWH(x + big / 2, y + 22, big / 2, big), light)
          ..drawImageRect(
            pic,
            box(pic),
            ui.Rect.fromLTWH(x, y + 22, big, big),
            smooth,
          );
        for (final (k, dy) in [(0, 0.0), if (_mode == 'review') (1, 128.0)]) {
          if (k == 1) {
            c.drawRect(
              ui.Rect.fromLTWH(x + big, y + 22 + dy, cw - big, 128),
              light,
            );
          }
          final top = y + 22 + dy;
          c
            ..drawImage(icon, ui.Offset(x + big, top), plain)
            ..drawImage(small, ui.Offset(x + big + 128, top + 48), plain)
            ..drawImageRect(
              small,
              box(small),
              ui.Rect.fromLTWH(x + big + 160, top + 16, 96, 96),
              nearest,
            );
        }
        final p =
            (ui.ParagraphBuilder(
                    ui.ParagraphStyle(fontFamily: 'Sheet', fontSize: 13),
                  )
                  ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
                  ..addText(name))
                .build()
              ..layout(const ui.ParagraphConstraints(width: cw));
        c.drawParagraph(p, ui.Offset(x + 4, y + 3));
      }
      final img = await rec.endRecording().toImage(
        (perRow * cw).round(),
        math.max(1, (rows * ch).round()),
      );
      final what = _mode == 'review' ? '' : '_$_mode';
      final kind = _type.isEmpty ? '' : '_$_type';
      File('$_out/monster_pictures$what${kind}_${look.name}.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(await pngOf(img));
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
