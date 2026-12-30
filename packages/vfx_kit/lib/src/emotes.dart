// JRPG emote bubbles ("!", "?", hearts...) that pop up above a head.
// Hand-authored pixel grids in this file, drawn with pixel_kit sprites and
// limited to the Sega Genesis 9-bit palette (3 bits per channel).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pixel_kit/pixel_kit.dart';

import 'png.dart';
import 'render.dart' show FxImage;

/// The 8 levels a Genesis colour channel can take.
const genesisLevels = [0, 36, 73, 109, 146, 182, 219, 255];

/// Opaque Genesis colour from channel levels 0..7.
int genesis(int r, int g, int b) =>
    argb(255, genesisLevels[r], genesisLevels[g], genesisLevels[b]);

/// True when every channel sits on a Genesis level.
bool isGenesisColour(int c) =>
    genesisLevels.contains(redOf(c)) &&
    genesisLevels.contains(greenOf(c)) &&
    genesisLevels.contains(blueOf(c));

/// Ink keys used in the glyph grids below.
final emoteInks = <String, int>{
  '#': genesis(0, 0, 1), // outline / ink, navy-black
  'w': genesis(7, 7, 7), // bubble white
  's': genesis(5, 6, 7), // bubble shade
  'r': genesis(7, 1, 1), // red
  'R': genesis(5, 0, 0), // dark red
  'p': genesis(7, 5, 6), // pink highlight
  'y': genesis(7, 6, 1), // yellow
  'b': genesis(1, 3, 7), // blue
  'c': genesis(3, 6, 7), // light blue
  'o': genesis(7, 3, 0), // Dreamcast-style bright orange accent
};

/// Pixel Forge palette with exactly the emote colours.
Palette get emotePalette =>
    Palette('Sega Genesis (emotes)', emoteInks.values.toList());

const emoteSize = 24;

/// Tail tip of the bubble: the point that sits above the head.
const emoteAnchorX = 10, emoteAnchorY = 21;

/// Pop-in: (scale, y offset, ms) per frame, then hold the last frame.
const _pop = [(0.45, 0, 60), (0.8, 0, 60), (1.0, -1, 80), (1.0, 0, 120)];

/// name -> glyph rows ('.' = leave the bubble as is).
const emoteGlyphs = <String, List<String>>{
  'exclaim': ['rrr', 'rrR', 'rrR', 'rrR', 'rrR', '.R.', '...', 'rrr', 'rRR'],
  'question': [
    '.bbbbb.',
    'bb...bb',
    '.....bb',
    '....bb.',
    '...bb..',
    '...bb..',
    '.......',
    '...bb..',
    '...bb..',
  ],
  'sad': [
    '.#.....#.',
    '.#.....#.',
    '.........',
    '..c......',
    '..c..###.',
    '....#...#',
    '...#.....',
  ],
  'heart': [
    '.rrr.rrr.',
    'rpprrrrrr',
    'rprrrrrrR',
    'rrrrrrrrR',
    '.rrrrrrR.',
    '..rrrrR..',
    '...rrR...',
    '....R....',
  ],
  'anger': [
    '...r.r...',
    '..rR.Rr..',
    'rrR...Rrr',
    '.........',
    'rrR...Rrr',
    '..rR.Rr..',
    '...r.r...',
  ],
  'sweat': [
    '...c...',
    '...c...',
    '..ccc..',
    '.ccccc.',
    '.wcccbc',
    'cwccccb',
    'ccccccb',
    '.ccccb.',
    '..bbb..',
  ],
  'music': [
    '...bbbbbb',
    '...bbbbbb',
    '...b....b',
    '...b....b',
    '...b....b',
    '.bbb..bbb',
    'bbbb.bbbb',
    '.bb...bb.',
  ],
  'dots': ['##..##..##', '##..##..##'],
  'zzz': [
    '.......bbbb',
    '..........b',
    '.........b.',
    '........bbbb',
    'bbbbbb......',
    '....bb......',
    '...bb.......',
    '..bb........',
    '.bb.........',
    'bbbbbb......',
  ],
  'idea': [
    'o...yyy...o',
    '...yyyyy...',
    '..yywyyyy..',
    'o.ywyyyyy.o',
    '..yyyyyyy..',
    '...yyyyy...',
    '....yyy....',
    '....###....',
    '....###....',
    '.....#.....',
  ],
  // Gloom: dark lines hanging down, longest at the sides, over a frown.
  'gloom': [
    'b.b.b.b.b',
    'b.b.b.b.b',
    'b.b.b.b.b',
    'b.b.c.b.b',
    'b.c...c.b',
    'c.......c',
    '..#####..',
    '.#.....#.',
  ],
};

bool _inBubble(int x, int y) {
  if (y >= 1 && y <= 17 && x >= 1 && x <= 22) {
    // Rounded corners (radius 3).
    final cx = x < 4 ? 4 : (x > 19 ? 19 : x);
    final cy = y < 4 ? 4 : (y > 14 ? 14 : y);
    final dx = x - cx, dy = y - cy;
    return dx * dx + dy * dy <= 10;
  }
  // Tail, leaning left, tip at the anchor.
  const tail = {18: (9, 13), 19: (9, 12), 20: (10, 11), 21: (10, 10)};
  final t = tail[y];
  return t != null && x >= t.$1 && x <= t.$2;
}

/// The still (last-frame) picture of one emote, ARGB.
Uint32List emoteBase(String name) {
  const n = emoteSize;
  final px = Uint32List(n * n);
  final ink = emoteInks;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if (!_inBubble(x, y)) continue;
      final edge =
          !_inBubble(x - 1, y) ||
          !_inBubble(x + 1, y) ||
          !_inBubble(x, y - 1) ||
          !_inBubble(x, y + 1);
      final shade = !_inBubble(x, y + 2) || !_inBubble(x + 2, y);
      px[y * n + x] = edge ? ink['#']! : (shade ? ink['s']! : ink['w']!);
    }
  }
  final rows = emoteGlyphs[name]!;
  final gw = rows.fold(0, (m, r) => r.length > m ? r.length : m);
  final gx = (n - gw) ~/ 2, gy = 9 - rows.length ~/ 2;
  for (final (j, row) in rows.indexed) {
    for (var i = 0; i < row.length; i++) {
      final c = ink[row[i]];
      if (c != null) px[(gy + j) * n + gx + i] = c;
    }
  }
  return px;
}

/// The emote as a Pixel Forge sprite with its pop-in frames.
Sprite emoteSprite(String name) {
  const n = emoteSize;
  final base = emoteBase(name);
  final s = Sprite.blank(n, n);
  s.layers.first.name = name;
  for (final (k, (scale, dy, ms)) in _pop.indexed) {
    if (k > 0) s.addFrame(copy: false);
    final cel = s.cel(k, 0);
    s.frames[k].durationMs = ms;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final sx = (emoteAnchorX + 0.5 + (x + 0.5 - emoteAnchorX - 0.5) / scale)
            .floor();
        final sy =
            (emoteAnchorY + 0.5 + (y - dy + 0.5 - emoteAnchorY - 0.5) / scale)
                .floor();
        if (sx < 0 || sy < 0 || sx >= n || sy >= n) continue;
        cel[y * n + x] = base[sy * n + sx];
      }
    }
  }
  return s;
}

/// One row of frames, straight-alpha RGBA.
FxImage emoteSheet(Sprite s) {
  final sheet = spriteSheet(s);
  final out = FxImage(sheet.width, sheet.height);
  for (var i = 0; i < sheet.pixels.length; i++) {
    final c = sheet.pixels[i];
    out.rgba
      ..[i * 4] = redOf(c)
      ..[i * 4 + 1] = greenOf(c)
      ..[i * 4 + 2] = blueOf(c)
      ..[i * 4 + 3] = alphaOf(c);
  }
  return out;
}

Map<String, Object?> emoteSidecar(String name, Sprite s) => {
  'format': 'vfx-flipbook/1',
  'kind': 'emote',
  'name': 'emote_$name',
  'image': 'emote_$name.png',
  'frameWidth': emoteSize,
  'frameHeight': emoteSize,
  'frameCount': s.frames.length,
  'columns': s.frames.length,
  'rows': 1,
  'fps': 12,
  'frameDurationsMs': [for (final f in s.frames) f.durationMs],
  'loop': false,
  'holdLastFrame': true,
  'blend': 'alpha',
  // (A sign over someone: as bright at night.)
  'light': 'glow',
  'premultipliedAlpha': false,
  'filter': 'nearest',
  'billboardMetres': 0.45,
  'pivot': [(emoteAnchorX + 0.5) / emoteSize, (emoteAnchorY + 1) / emoteSize],
  'offsetAboveHeadMetres': 0.12,
  'palette': 'sega-genesis-9bit',
  'editable': 'emote_$name.pixelforge.json',
};

/// The palette's file, beside any emote.
const emotePaletteFile = 'genesis_emotes.palette.json';

/// The files of the emote [name], by name: `emote_<name>.png`,
/// `.vfx.json`, `.pixelforge.json` (open it in Pixel Forge to edit) and
/// the palette.
Map<String, Uint8List> emoteFiles(String name) {
  final s = emoteSprite(name);
  return {
    'emote_$name.png': encodePng(emoteSheet(s)),
    'emote_$name.vfx.json': utf8.encode(
      const JsonEncoder.withIndent('  ').convert(emoteSidecar(name, s)),
    ),
    'emote_$name.pixelforge.json': utf8.encode(jsonEncode(s.toJson())),
    emotePaletteFile: utf8.encode(jsonEncode(emotePalette.toJson())),
  };
}

/// Writes every emote's files ([emoteFiles]).
void exportEmotes(String dir) {
  Directory(dir).createSync(recursive: true);
  for (final name in emoteGlyphs.keys) {
    for (final e in emoteFiles(name).entries) {
      File('$dir/${e.key}').writeAsBytesSync(e.value);
    }
  }
}

/// Preview for people: one row per emote, scaled up, on grey.
FxImage emoteContactSheet({int scale = 4, int gap = 4}) {
  final names = emoteGlyphs.keys.toList();
  final cell = emoteSize * scale + gap;
  final cols = _pop.length;
  final out = FxImage(cols * cell + gap, names.length * cell + gap);
  for (var i = 0; i < out.rgba.length; i += 4) {
    out.rgba
      ..[i] = 73
      ..[i + 1] = 82
      ..[i + 2] = 96
      ..[i + 3] = 255;
  }
  for (final (r, name) in names.indexed) {
    final s = emoteSprite(name);
    for (var f = 0; f < cols; f++) {
      final px = s.flatten(f);
      for (var y = 0; y < emoteSize * scale; y++) {
        for (var x = 0; x < emoteSize * scale; x++) {
          final c = px[(y ~/ scale) * emoteSize + x ~/ scale];
          if (alphaOf(c) == 0) continue;
          final o = ((gap + r * cell + y) * out.width + gap + f * cell + x) * 4;
          out.rgba
            ..[o] = redOf(c)
            ..[o + 1] = greenOf(c)
            ..[o + 2] = blueOf(c);
        }
      }
    }
  }
  return out;
}
