// Worn-thing icon sheets (master list step 4): every top, jacket, bottom,
// pair of socks and shoes and every accessory (hats, glasses, earrings,
// chains, bracelets, rings, bags, belts) as the inventory icon its equip
// set carries, one sheet per category, each labelled, at the icon's own
// size on a plain backdrop. Each is made the way an export makes it: an
// equip set of a base wearing it (exportEquipSet), then its icon from
// the piece's own .glb (worn_icons.dart). Each thing is shown on the
// first base body it fits.
//
//   cd apps/character_creator && /opt/flutter/bin/flutter test tool/worn_icon_sheet_test.dart --enable-impeller --enable-flutter-gpu --dart-define=OUT=/some/dir
//
// Options (all --dart-define=...):
//   OUT=dir        where worn_icons_<category>.png go (default .)
//   LOOK=clean     a FacetLook name (default ps1)
//   CATS=top,feet  only these categories (default all: top, outer,
//                  bottoms, socks, feet and every accessory slot's name)
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/icons.dart';
import 'package:character_creator/src/worn_icons.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
const _cats = String.fromEnvironment('CATS');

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

/// The underclothes and bare feet: the bare body's, never an item.
const _bare = {
  'under_bra',
  'under_bare_chest',
  'under_vest',
  'under_briefs',
  'under_boxers',
  barefootId,
  'plain',
};

/// What wears each thing of [slot] (one per thing, on the first base it
/// fits): its design, named after the thing.
List<CharacterDesign> wearersOf(String slot) {
  final out = <CharacterDesign>[];
  final seen = <String>{};
  for (final base in facetBaseDesigns) {
    CharacterDesign? wear(FacetPart p) => switch (slot) {
      pieceTop => base.copyWith(top: p.id),
      pieceOuter when (p as TopPart).isOuter => base.copyWith(
        outer: p.id,
        outerOpen: true,
      ),
      pieceOuter => null,
      pieceBottoms => base.copyWith(bottom: p.id),
      pieceSocks => base.copyWith(socks: p.id, bottom: 'shorts_bike'),
      pieceFeet => base.copyWith(shoes: p.id),
      _ => base.copyWith(
        accessories: {...base.accessories, PartSlot.values.byName(slot): p.id},
      ),
    };
    final ps = switch (slot) {
      pieceTop || pieceOuter => PartSlot.top,
      pieceBottoms => PartSlot.bottom,
      pieceSocks => PartSlot.socks,
      pieceFeet => PartSlot.shoes,
      _ => PartSlot.values.byName(slot),
    };
    for (final p in FacetParts.fitting(ps, base.body)) {
      if (_bare.contains(p.id) || p.id == necklacesPartId) continue;
      if (seen.contains(p.id)) continue;
      final d = wear(p);
      if (d == null || d.validate().isNotEmpty) continue;
      seen.add(p.id);
      out.add(d.copyWith(name: p.id));
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('worn icon sheets', () async {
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
    final cats = _cats.isEmpty
        ? [
            pieceTop,
            pieceOuter,
            pieceBottoms,
            pieceSocks,
            pieceFeet,
            ...pieceAccessorySlots.map((s) => s.name),
          ]
        : _cats.split(',');
    for (final slot in cats) {
      final icons = <(String, Uint8List)>[];
      // (A set per base: each thing fitted to the base it was put on.)
      final wearers = wearersOf(slot);
      for (final base in facetBaseDesigns) {
        final mine = [
          for (final w in wearers)
            if (w.body == base.body) w,
        ];
        if (mine.isEmpty) continue;
        final set = exportEquipSet(base, outfits: mine, look: look);
        final files = await addWornIcons(set.files, render);
        final index = jsonDecode(utf8.decode(files[equipSetFile]!)) as Map;
        for (final item in (index['items']! as List).cast<Map>()) {
          if (item['slot'] != slot) continue;
          final from = (item['from']! as List).cast<String>();
          if (!from.any((f) => mine.any((w) => w.name == f))) continue;
          icons.add((
            '${item['label']}',
            files[(item['icon']! as Map)['file']]!,
          ));
        }
      }
      await _sheet(
        'Worn icons: $slot (${look.label}, $_size px, ${icons.length})',
        icons,
        '$_out/worn_icons_$slot.png',
      );
    }
  }, timeout: const Timeout(Duration(hours: 2)));
}
