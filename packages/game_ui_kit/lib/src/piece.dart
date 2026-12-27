// One piece of the kit (an arrow, a window, a digit set...), the little
// pixel picture type it is drawn on, and its export: a PNG strip of its
// frames, a JSON description (`ui-piece/1`, EXPORTS.md "Game UI") and a
// Pixel Forge sprite to edit it.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pixel_kit/pixel_kit.dart';

import 'racing_hud.dart' show racingGroup;
import 'racing_styles.dart' show racingHudIndex;
import 'theme.dart';

/// A small ARGB picture to draw on.
class Px {
  Px(this.w, this.h) : px = Uint32List(w * h);
  Px.of(this.w, this.h, this.px);

  final int w, h;
  final Uint32List px;

  bool inside(int x, int y) => x >= 0 && y >= 0 && x < w && y < h;
  int get(int x, int y) => inside(x, y) ? px[y * w + x] : 0;
  void set(int x, int y, int c) {
    if (inside(x, y)) px[y * w + x] = c;
  }

  /// [c] over what is there (for see-through colours).
  void over(int x, int y, int c) {
    if (!inside(x, y) || alphaOf(c) == 0) return;
    final i = y * w + x;
    px[i] = alphaOf(c) == 255 ? c : blendOver(px[i], c);
  }

  bool solid(int x, int y) => alphaOf(get(x, y)) != 0;

  /// Filled box, corners included.
  void box(int x0, int y0, int x1, int y1, int c) {
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        set(x, y, c);
      }
    }
  }

  void hline(int x0, int x1, int y, int c) => box(x0, y, x1, y, c);
  void vline(int x, int y0, int y1, int c) => box(x, y0, x, y1, c);

  /// A grid of characters, [inks] giving each its colour ('.' and
  /// unknown characters are left alone).
  void stamp(List<String> rows, Map<String, int> inks, [int x = 0, int y = 0]) {
    for (final (j, row) in rows.indexed) {
      for (var i = 0; i < row.length; i++) {
        final c = inks[row[i]];
        if (c != null) set(x + i, y + j, c);
      }
    }
  }

  /// A one-dot [c] outline round everything drawn (sides only, or the
  /// corners too with [round] false).
  void outline(int c, {bool round = true}) {
    final add = <int>[];
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (solid(x, y)) continue;
        var touch =
            solid(x - 1, y) ||
            solid(x + 1, y) ||
            solid(x, y - 1) ||
            solid(x, y + 1);
        if (!touch && !round) {
          touch =
              solid(x - 1, y - 1) ||
              solid(x + 1, y - 1) ||
              solid(x - 1, y + 1) ||
              solid(x + 1, y + 1);
        }
        if (touch) add.add(y * w + x);
      }
    }
    for (final i in add) {
      px[i] = c;
    }
  }

  /// A copy of the shape in [c] one dot down and right, under it.
  void dropShadow(int c, {int dx = 1, int dy = 1}) {
    final was = Uint32List.fromList(px);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        if (alphaOf(was[y * w + x]) == 0) continue;
        final tx = x + dx, ty = y + dy;
        if (inside(tx, ty) && alphaOf(was[ty * w + tx]) == 0) {
          px[ty * w + tx] = c;
        }
      }
    }
  }

  /// [o] drawn with its corner at ([x], [y]) (see-through dots skipped).
  void paste(Px o, int x, int y) {
    for (var j = 0; j < o.h; j++) {
      for (var i = 0; i < o.w; i++) {
        over(x + i, y + j, o.px[j * o.w + i]);
      }
    }
  }

  Px copy() => Px.of(w, h, Uint32List.fromList(px));

  /// Turned a quarter clockwise.
  Px turned() {
    final o = Px(h, w);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        o.px[x * h + (h - 1 - y)] = px[y * w + x];
      }
    }
    return o;
  }

  Px flippedX() {
    final o = Px(w, h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        o.px[y * w + (w - 1 - x)] = px[y * w + x];
      }
    }
    return o;
  }

  /// Moved by ([dx], [dy]) inside the same size (what leaves is lost).
  Px shifted(int dx, int dy) {
    final o = Px(w, h);
    o.paste(this, dx, dy);
    return o;
  }

  /// Every colour replaced through [map] (colours not in it stay).
  Px recoloured(Map<int, int> map) {
    final o = copy();
    for (var i = 0; i < o.px.length; i++) {
      o.px[i] = map[o.px[i]] ?? o.px[i];
    }
    return o;
  }

  /// Straight-alpha RGBA bytes (for PNG and Flutter's decodeImageFromPixels).
  Uint8List get rgba {
    final out = Uint8List(w * h * 4);
    for (var i = 0; i < px.length; i++) {
      final c = px[i];
      out
        ..[i * 4] = redOf(c)
        ..[i * 4 + 1] = greenOf(c)
        ..[i * 4 + 2] = blueOf(c)
        ..[i * 4 + 3] = alphaOf(c);
    }
    return out;
  }
}

/// How a piece is meant to be used.
enum UiKind {
  /// One picture.
  still,

  /// Pictures of the same thing (states, directions, colours): see
  /// [UiPiece.frameNames].
  variants,

  /// Frames played in turn.
  animation,

  /// One frame per character ([UiPiece.glyphs]): digits, words, keys.
  glyphs,

  /// Stretched to any size: corners kept, edges and middle stretched
  /// ([UiPiece.slice]).
  nineSlice,
}

/// The insets (dots) of a 9-slice: what stays as drawn at each side.
typedef Slice = ({int left, int top, int right, int bottom});

/// One finished piece: its frames and how a game uses it.
class UiPiece {
  UiPiece({
    required this.id,
    required this.group,
    required this.frames,
    this.theme,
    this.kind = UiKind.still,
    this.frameNames,
    this.glyphs,
    this.glyphWidths,
    this.durationsMs,
    this.loop = true,
    this.pivot,
    this.slice,
    this.demoSize,
    this.about = '',
  }) : assert(frames.every((f) => f.w == frames[0].w && f.h == frames[0].h));

  /// Without the theme (`window`, `hand_glove`).
  final String id;
  final String group;

  /// Null for pieces with their own colours (numbers, icons, prompts).
  final UiTheme? theme;
  final List<Px> frames;
  final UiKind kind;

  /// The name of each frame (variants and 9-slice states).
  final List<String>? frameNames;

  /// The character of each frame ([UiKind.glyphs]) and how many dots of
  /// each frame it fills from the left.
  final String? glyphs;
  final List<int>? glyphWidths;

  /// Animation timing (ms per frame).
  final List<int>? durationsMs;
  final bool loop;

  /// The dot that sits on the spot it marks (a fingertip, an arrow's tip);
  /// the middle when null.
  final (int, int)? pivot;
  final Slice? slice;

  /// A size to show a 9-slice stretched to.
  final (int, int)? demoSize;

  /// One line for people.
  final String about;

  /// Pixel art (it also gets a Pixel Forge sprite); false for pictures
  /// with soft edges.
  bool get pixelArt => true;

  /// File name: the id, with the theme's id after it when it has one.
  String get name => theme == null ? id : '${id}_${theme!.id}';
  int get width => frames[0].w;
  int get height => frames[0].h;

  /// As a Pixel Forge sprite (one frame each).
  Sprite get sprite {
    final s = Sprite.blank(width, height);
    s.layers.first.name = id;
    for (final (k, f) in frames.indexed) {
      if (k > 0) s.addFrame(copy: false);
      s.cel(k, 0).setAll(0, f.px);
      s.frames[k].durationMs = durationsMs?[k] ?? 100;
    }
    return s;
  }

  /// The frames side by side, one row.
  Px get sheet {
    final out = Px(width * frames.length, height);
    for (final (k, f) in frames.indexed) {
      for (var y = 0; y < height; y++) {
        out.px.setRange(
          y * out.w + k * width,
          y * out.w + (k + 1) * width,
          f.px,
          y * width,
        );
      }
    }
    return out;
  }

  /// The JSON description written beside the PNG (EXPORTS.md, "Game UI").
  Map<String, Object?> get sidecar {
    final (px, py) = pivot ?? (width ~/ 2, height ~/ 2);
    return {
      'format': 'ui-piece/1',
      'kind': kind.name,
      'name': name,
      'id': id,
      'group': group,
      'theme': theme?.id,
      'image': '$name.png',
      'frameWidth': width,
      'frameHeight': height,
      'frameCount': frames.length,
      'columns': frames.length,
      'rows': 1,
      'frameNames': ?frameNames,
      if (glyphs != null) 'glyphs': glyphs!.split(''),
      'glyphWidths': ?glyphWidths,
      if (kind == UiKind.animation) ...{
        'frameDurationsMs': durationsMs,
        'loop': loop,
      },
      'pivotPx': [px, py],
      'pivot': [(px + 0.5) / width, (py + 0.5) / height],
      if (slice != null)
        'slice': {
          'left': slice!.left,
          'top': slice!.top,
          'right': slice!.right,
          'bottom': slice!.bottom,
          'center': 'stretch',
        },
      'filter': 'nearest',
      'premultipliedAlpha': false,
      if (theme != null) 'palette': 'ui_${theme!.id}.palette.json',
      'editable': '$name.pixelforge.json',
      if (about.isNotEmpty) 'about': about,
    };
  }

  /// What the page shows: animations and variants as they are, a 9-slice
  /// stretched to [demoSize], glyphs as a line of them.
  List<Px> get demo {
    final s = slice;
    if (s != null && demoSize != null) {
      final (dw, dh) = demoSize!;
      return [for (final f in frames) stretchSlice(f, s, dw, dh)];
    }
    if (kind == UiKind.glyphs) return [glyphLine(this)];
    return frames;
  }
}

/// [src] stretched to [w] x [h] by its 9-slice insets [s] (nearest dot).
Px stretchSlice(Px src, Slice s, int w, int h) {
  final out = Px(w, h);
  int map(int v, int size, int lo, int hi, int srcSize) {
    if (v < lo) return v;
    if (v >= size - hi) return srcSize - (size - v);
    final mid = srcSize - lo - hi;
    final span = size - lo - hi;
    return lo + ((v - lo) * mid ~/ span).clamp(0, mid - 1);
  }

  for (var y = 0; y < h; y++) {
    final sy = map(y, h, s.top, s.bottom, src.h);
    for (var x = 0; x < w; x++) {
      final sx = map(x, w, s.left, s.right, src.w);
      out.px[y * w + x] = src.px[sy * src.w + sx];
    }
  }
  return out;
}

/// Every glyph of [p] set in a row at its own width, one dot apart.
Px glyphLine(UiPiece p, {String? text}) {
  final chars = (text ?? p.glyphs!).split('');
  final widths = p.glyphWidths ?? List.filled(p.frames.length, p.width);
  var total = 0;
  for (final ch in chars) {
    final k = p.glyphs!.indexOf(ch);
    if (k >= 0) total += widths[k] + 1;
  }
  final out = Px(total > 0 ? total - 1 : 1, p.height);
  var x = 0;
  for (final ch in chars) {
    final k = p.glyphs!.indexOf(ch);
    if (k < 0) continue;
    out.paste(p.frames[k], x, 0);
    x += widths[k] + 1;
  }
  return out;
}

/// PNG bytes of [img].
Uint8List pngOf(Px p) => img.encodePng(toImage(p.px, p.w, p.h));

/// The folders that got racing_hud.json in this run.
final _indexed = <String>{};

/// The files of [p] by name: `<name>.png`, `<name>.ui.json` and, for
/// pixel art, `<name>.pixelforge.json`.
Map<String, Uint8List> pieceFiles(UiPiece p) => {
  '${p.name}.png': pngOf(p.sheet),
  '${p.name}.ui.json': utf8.encode(
    const JsonEncoder.withIndent('  ').convert(p.sidecar),
  ),
  if (p.pixelArt)
    '${p.name}.pixelforge.json': utf8.encode(jsonEncode(p.sprite.toJson())),
};

/// The racing HUD's index file (it goes with any of its pieces): its
/// styles, which piece is which kind in each, and each style's layout.
const racingHudIndexFile = 'racing_hud.json';

/// The racing HUD's index, as its file holds it.
Uint8List racingHudIndexBytes() =>
    utf8.encode(const JsonEncoder.withIndent('  ').convert(racingHudIndex()));

/// The palette file of theme [t] and what it holds.
String paletteFileOf(UiTheme t) => 'ui_${t.id}.palette.json';
Uint8List paletteBytesOf(UiTheme t) =>
    utf8.encode(jsonEncode(t.palette.toJson()));

/// Writes `<name>.png`, `<name>.ui.json` and, for pixel art,
/// `<name>.pixelforge.json` into [dir]; returns the PNG.
File exportPiece(UiPiece p, String dir) {
  Directory(dir).createSync(recursive: true);
  for (final e in pieceFiles(p).entries) {
    File('$dir/${e.key}').writeAsBytesSync(e.value);
  }
  final png = File('$dir/${p.name}.png');
  // The racing HUD's index goes with any of its pieces.
  final index = File('$dir/$racingHudIndexFile');
  if (p.group == racingGroup && (_indexed.add(dir) || !index.existsSync())) {
    index.writeAsBytesSync(racingHudIndexBytes());
  }
  final t = p.theme;
  if (t != null) {
    final pal = File('$dir/${paletteFileOf(t)}');
    if (!pal.existsSync()) {
      pal.writeAsBytesSync(paletteBytesOf(t));
    }
  }
  return png;
}
