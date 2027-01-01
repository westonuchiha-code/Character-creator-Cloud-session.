/// The game's look, loaded: the creators' exported interface pieces and
/// fonts (`exports/ui_export.dart`) with their pictures. Loaded once,
/// kept for the whole game.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart' show HSVColor;

import '../exports/ui_export.dart';
import '../exports/ui_look.dart';

/// A piece with its picture.
class KitPiece {
  KitPiece._(this.file, this.image, this._rgba);
  final UiPieceFile file;
  final ui.Image image;
  final ByteData _rgba;

  /// Where frame [i] is on the picture.
  ui.Rect source(int i) => ui.Rect.fromLTWH(
    (i * file.width).toDouble(),
    0,
    file.width.toDouble(),
    file.height.toDouble(),
  );

  ui.Size get size => ui.Size(file.width.toDouble(), file.height.toDouble());

  /// The colour in the middle of frame [i]: what is written on it stands
  /// on that.
  late final List<int> middles = [
    for (var i = 0; i < file.count; i++)
      _argb(i * file.width + file.width ~/ 2, file.height ~/ 2),
  ];

  int _argb(int x, int y) {
    final v = _rgba.getUint32((y * image.width + x) * 4);
    return (v & 255) << 24 | v >>> 8;
  }

  final _inks = <int, ui.Rect>{};

  /// What of frame [i] is drawn, without the clear (or barely glowing)
  /// room round it.
  ui.Rect ink(int i) => _inks[i] ??= () {
    var x0 = file.width, y0 = file.height, x1 = 0, y1 = 0;
    for (var y = 0; y < file.height; y++) {
      for (var x = 0; x < file.width; x++) {
        final at = (y * image.width + i * file.width + x) * 4 + 3;
        if (_rgba.getUint8(at) < 80) continue;
        x0 = math.min(x0, x);
        x1 = math.max(x1, x + 1);
        y0 = math.min(y0, y);
        y1 = math.max(y1, y + 1);
      }
    }
    return x1 <= x0
        ? ui.Offset.zero & size
        : ui.Rect.fromLTRB(
            x0.toDouble(),
            y0.toDouble(),
            x1.toDouble(),
            y1.toDouble(),
          );
  }();
}

/// A font with its sheet.
class KitFont {
  KitFont._(this.file, this.image);
  final UiFontFile file;
  final ui.Image image;
}

/// The menu pieces the game's screens use (by id; the racing HUD's come
/// from its style).
const _menuPieces = [
  'window',
  'panel_inset',
  'title_plate',
  'place_banner',
  'button',
  'button_round',
  'radio',
  'select_brackets',
  'select_frame',
  'hand_theme',
  'loading_arrow',
  'icon_back',
  'icon_drive',
  'icon_settings',
  'icon_about',
  'icon_saved',
  'pause_badge',
  'face_layout',
  'face_a',
  'face_b',
  'face_x',
  'face_y',
  'trigger_l',
  'trigger_r',
  'start_button',
  'select_button',
  'key_wide',
];

/// The style's pieces for a finger that this game has a use for: a thumb
/// stick, the driving buttons (not boost: the push here comes by itself when
/// a drift ends), the blank one for the triggers, and change car for the
/// menus.
const touchKindsUsed = {
  'touch_stick',
  'touch_stick_knob',
  'touch_button_big',
  'touch_gas',
  'touch_brake',
  'touch_drift',
  'touch_reset',
  'touch_pause',
  'touch_change_car',
};

/// The kinds of racing HUD piece the drive screen can fill: what the
/// game really knows. A kind that is not here (gear and revs: the
/// driving has neither; places and gaps: there are no rivals yet) is
/// left out of every style's layout.
const hudKindsKnown = {
  'speedo',
  'speed_digital',
  'lap',
  'time',
  'lap_row',
  'boost',
  'map_flat',
  'map_tilted',
  'map_outline',
  'map_line',
};

class UiKit {
  UiKit._(
    this.look,
    this.style,
    this._pieces,
    this.text,
    this.title,
    this._pal,
  );

  /// Reads the interface files through [read] (a file's name in `ui/` to
  /// its bytes).
  static Future<UiKit> load(
    Future<Uint8List> Function(String file) read,
  ) async {
    Future<Object?> json(String f) async =>
        jsonDecode(utf8.decode(await read(f)));
    final l = (await json(uiLookFile))! as Map;
    final look = UiLook(
      hud: l['hud'] as String,
      hudTheme: l['hudTheme'] as String,
      theme: l['theme'] as String,
      text: l['text'] as String,
      title: l['title'] as String,
    );
    final style = HudStyleFile.parse(
      utf8.decode(await read(uiHudFile)),
      look.hud,
    );
    final listed = {
      for (final p in ((await json(uiListFile))! as Map)['pieces'] as List)
        (p as Map)['name'] as String: p,
    };
    String? nameOf(String id) => [
      id,
      '${id}_${look.theme}',
      '${id}_${look.hudTheme}',
    ].where(listed.containsKey).firstOrNull;

    final pieces = <String, KitPiece>{};
    // A piece, then the ones it names (its lettering, its needle, its
    // markers).
    Future<void> take(String id) async {
      final name = nameOf(id);
      if (name == null || pieces.containsKey(name)) return;
      final p = listed[name]!;
      final file = UiPieceFile.parse(
        utf8.decode(await read(p['sidecar'] as String)),
      );
      if (pieces.containsKey(name)) return;
      pieces[name] = await _picture(file, await read(p['image'] as String));
      await Future.wait([
        for (final s in file.slots)
          if (s.font != null) take(s.font!),
        if (file.gauge?.needle case final String n) take(n),
        for (final m in (file.hud['markers'] as List?) ?? const [])
          take(m as String),
      ]);
    }

    Future<KitFont> font(String id) async => KitFont._(
      UiFontFile.parse(utf8.decode(await read('$id.bmfont.json'))),
      await _decode(await read('$id.png')),
    );

    await Future.wait([
      for (final id in _menuPieces) take(id),
      for (final k in touchKindsUsed) take(style.pieceId(k)),
      for (final k in hudKindsKnown)
        for (final id in [style.pieceId(k), ...style.also(k)])
          if (!id.endsWith('_steps')) take(id),
    ]);
    final colours =
        ((await json('ui_${look.theme}.palette.json'))! as Map)['colors']
            as List;
    return UiKit._(
      look,
      style,
      {
        for (final e in pieces.entries) ...{
          e.key: e.value,
          e.value.file.id: e.value,
        },
      },
      await font(look.text),
      await font(look.title),
      [for (final c in colours) uiColour(c as String)],
    );
  }

  final UiLook look;
  final HudStyleFile style;
  final Map<String, KitPiece> _pieces;

  /// The font of names and lines, and of titles.
  final KitFont text, title;
  final List<int> _pal;

  /// The piece of [id], in the look's own theme.
  KitPiece piece(String id) => _pieces[id]!;
  KitPiece? maybe(String? id) => _pieces[id];

  /// The racing HUD's piece of [kind].
  KitPiece? hud(String kind) => _pieces[style.pieceId(kind)];

  final _onto = <int, int>{};

  /// The theme's colour that reads best on [ground].
  int inkOn(int ground) => _onto[ground] ??= () {
    double light(int c) {
      double part(int s) => math.pow(((c >> s) & 255) / 255, 2.2).toDouble();
      return 0.2126 * part(16) + 0.7152 * part(8) + 0.0722 * part(0);
    }

    double apart(int c) {
      final a = light(c), b = light(ground);
      return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
    }

    return _pal.reduce((a, b) => apart(b) > apart(a) ? b : a);
  }();

  /// What a window is filled with.
  int get panel => piece('window').middles[0];

  /// The loudest colour of a window's border.
  late final int rim = () {
    final w = piece('window');
    double loud(int c) {
      final h = HSVColor.fromColor(ui.Color(c));
      return h.saturation * h.value;
    }

    return [for (var x = 0; x < 4; x++) w._argb(x, w.file.height ~/ 2)]
        .reduce((a, b) => loud(b) > loud(a) ? b : a);
  }();

  void dispose() {
    for (final p in _pieces.values.toSet()) {
      p.image.dispose();
    }
    text.image.dispose();
    title.image.dispose();
  }

  static Future<KitPiece> _picture(UiPieceFile f, Uint8List png) async {
    final image = await _decode(png);
    if (image.width != f.width * f.count || image.height != f.height) {
      throw FormatException('${f.image} is not the size ${f.name} says');
    }
    return KitPiece._(
      f,
      image,
      (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!,
    );
  }

  static Future<ui.Image> _decode(Uint8List png) async {
    final codec = await ui.instantiateImageCodec(png);
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    return image;
  }
}
