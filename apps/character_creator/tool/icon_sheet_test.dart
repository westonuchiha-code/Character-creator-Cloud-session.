// Inventory icon sheets: every weapon type's icon on one sheet, every
// ready-made item of every family on another, each labelled, at the
// icon's own size on a plain backdrop (the transparent background shows
// as the backdrop).
//
//   cd apps/character_creator && /opt/flutter/bin/flutter test tool/icon_sheet_test.dart --dart-define=OUT=/some/dir
//
// Options (all --dart-define=...):
//   OUT=dir      where weapon_icons.png and item_icons.png go (default .)
//   LOOK=clean   a FacetLook name (default ps1)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/icons.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');

const _size = inventoryIconSize, _cellW = 150, _cellH = 182, _perRow = 8;
const _head = 34, _bg = 0xFF3A3F47, _well = 0xFF4A505A;

TextPainter _text(String s, double size, {double? maxWidth}) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
  maxLines: 2,
  textAlign: TextAlign.center,
)..layout(maxWidth: maxWidth ?? double.infinity);

Future<ui.Image> _decode(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  return (await codec.getNextFrame()).image;
}

Future<void> _sheet(
  String title,
  List<(String, Uint8List)> icons,
  String path,
) async {
  final rows = (icons.length + _perRow - 1) ~/ _perRow;
  final w = _cellW * _perRow, h = _head + rows * _cellH;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(
    Rect.fromLTWH(0, 0, w + 0.0, h + 0.0),
    Paint()..color = const Color(_bg),
  );
  _text(title, 16).paint(c, const Offset(8, 8));
  for (var i = 0; i < icons.length; i++) {
    final (label, png) = icons[i];
    final x = (i % _perRow) * _cellW + (_cellW - _size) / 2;
    final y = _head + (i ~/ _perRow) * _cellH + 4.0;
    c.drawRect(
      Rect.fromLTWH(x, y, _size + 0.0, _size + 0.0),
      Paint()..color = const Color(_well),
    );
    final img = await _decode(png);
    c.drawImage(img, Offset(x, y), Paint()..filterQuality = FilterQuality.none);
    final t = _text(label, 11, maxWidth: _cellW - 6.0);
    t.paint(
      c,
      Offset((i % _perRow) * _cellW + (_cellW - t.width) / 2, y + _size + 3),
    );
  }
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  final bytes = (await img.toByteData(format: ui.ImageByteFormat.png))!;
  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
  // ignore: avoid_print
  print('wrote $path (${icons.length} icons)');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('icon sheets', () async {
    // (Without a real font the labels are blocks.)
    final l = FontLoader('Inter');
    for (final path in const [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      'C:/Windows/Fonts/segoeui.ttf',
      'C:/Windows/Fonts/arial.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();
    final look = FacetLook.values.byName(_look);
    final render = GraphicsSafety.stage(look);
    Directory(_out).createSync(recursive: true);

    final weapons = <(String, Uint8List)>[
      for (final kind in WeaponKind.values)
        for (final t in weaponTypesOf(kind))
          (
            t.label,
            await weaponIconPng(buildWeaponModel(WeaponDesign(t.id))!, render),
          ),
    ];
    await _sheet(
      'Weapon icons (${look.label}, $_size px): every sword, shield and vape wand',
      weapons,
      '$_out/weapon_icons.png',
    );

    final items = <(String, Uint8List)>[
      for (final f in itemFamilies.where((f) => f.ready))
        for (final d in ItemKit.presetsOf(f.id))
          (
            '${f.noun}: ${d.name}',
            await itemIconPng(buildItemModel(d, look), render),
          ),
    ];
    await _sheet(
      'Item icons (${look.label}, $_size px): every ready-made item of every family',
      items,
      '$_out/item_icons.png',
    );
  });
}
