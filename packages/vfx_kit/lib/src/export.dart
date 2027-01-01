// Flipbook sheet + JSON sidecar export, and a preview contact sheet.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'effect.dart';
import 'hit_sizes.dart';
import 'light.dart';
import 'png.dart';
import 'racing.dart' show racingEffects, racingFrame;
import 'render.dart';
import 'blood_fx.dart';
import 'road.dart' show roadEffects, rimSparkFrame;
import 'shooting.dart'
    show
        cleanLookName,
        cleanLookSource,
        isShooting,
        isWasteland,
        moreFrame,
        rowBlastSides,
        shootingFrame;
import 'spatter.dart';

/// The frame size (pixels, square) [fx] is exported at: its drawing's
/// ([drawnFrameSize]) and the room round it ([VfxEffect.frameRoom]).
int exportFrameSize(VfxEffect fx) => fx.frameSizeAt(drawnFrameSize(fx));

/// The size (pixels, square) [fx]'s drawing itself is exported at: the
/// size it was drawn and approved at. The racing effects (racing.dart:
/// [racingFrame]) and the rim sparks (road.dart: [rimSparkFrame]) are
/// drawn 64 pixels a metre, so their frames are as big as they need;
/// the shooting effects (shooting.dart: [shootingFrame]) about 40 a
/// metre; a hit in one of its sizes (hit_sizes.dart) what that size
/// says; every other effect 64.
int drawnFrameSize(VfxEffect fx) {
  if (fx.drawnPixels case final n?) return n;
  if (racingEffects.contains(fx)) return racingFrame(fx);
  if (roadEffects.contains(fx)) return rimSparkFrame(fx);
  if (isShooting(fx) || isWasteland(fx)) return shootingFrame(fx);
  if (moreFrame(fx) case final n?) return n;
  return 64;
}

/// All frames of an effect side by side in one row, transparent, at
/// [exportFrameSize]; or, with the drawing [drawnSize] pixels square, as
/// big a frame as that makes ([VfxEffect.frameSizeAt]).
FxImage renderSheet(VfxEffect fx, {int? drawnSize}) {
  drawnSize ??= drawnFrameSize(fx);
  final frames = renderFrames(fx, size: drawnSize, room: true);
  final frameSize = frames.first.width;
  final sheet = FxImage(frameSize * frames.length, frameSize);
  if (frames.first.glow != null) sheet.glow = Uint8List(sheet.rgba.length ~/ 4);
  for (final (k, f) in frames.indexed) {
    for (var y = 0; y < frameSize; y++) {
      sheet.glow?.setRange(
        y * sheet.width + k * frameSize,
        y * sheet.width + (k + 1) * frameSize,
        f.glow!,
        y * frameSize,
      );
      sheet.rgba.setRange(
        (y * sheet.width + k * frameSize) * 4,
        (y * sheet.width + (k + 1) * frameSize) * 4,
        f.rgba,
        y * frameSize * 4,
      );
    }
  }
  return sheet;
}

/// The widest an exported sheet may be, in pixels: every graphics chip
/// takes a picture this wide, not every phone's takes a wider one.
const maxSheetWidth = 4096;

/// How many frames [frameSize] pixels wide go in one row of a sheet of
/// [frames]: all of them, or as many as [maxSheetWidth] holds.
int sheetColumns(int frames, int frameSize) =>
    math.min(frames, maxSheetWidth ~/ frameSize);

/// The sheet as a file holds it: [renderSheet]'s row, and what would go
/// past [maxSheetWidth] in rows under it (left to right, top to bottom).
FxImage exportSheet(VfxEffect fx, {int? drawnSize}) {
  final row = renderSheet(fx, drawnSize: drawnSize);
  final size = row.height, cols = sheetColumns(fx.frames, size);
  if (cols == fx.frames) return row;
  final sheet = FxImage(cols * size, (fx.frames / cols).ceil() * size);
  if (row.glow != null) sheet.glow = Uint8List(sheet.rgba.length ~/ 4);
  for (var k = 0; k < fx.frames; k++) {
    final left = k % cols * size, top = k ~/ cols * size;
    for (var y = 0; y < size; y++) {
      sheet.glow?.setRange(
        (top + y) * sheet.width + left,
        (top + y) * sheet.width + left + size,
        row.glow!,
        y * row.width + k * size,
      );
      sheet.rgba.setRange(
        ((top + y) * sheet.width + left) * 4,
        ((top + y) * sheet.width + left + size) * 4,
        row.rgba,
        (y * row.width + k * size) * 4,
      );
    }
  }
  return sheet;
}

/// The JSON sidecar describing a sheet (see EXPORTS.md, "Effects").
Map<String, Object?> sidecar(VfxEffect fx, {int? drawnSize}) =>
    _sidecar(fx, fx.frameSizeAt(drawnSize ?? drawnFrameSize(fx)));

Map<String, Object?> _sidecar(VfxEffect fx, int frameSize) => {
  'format': 'vfx-flipbook/1',
  'name': fx.name,
  'image': '${fx.name}.png',
  'frameWidth': frameSize,
  'frameHeight': frameSize,
  'frameCount': fx.frames,
  'columns': sheetColumns(fx.frames, frameSize),
  'rows': (fx.frames / sheetColumns(fx.frames, frameSize)).ceil(),
  if (fx.ending > 0) 'endingFrames': fx.ending,
  'fps': fx.fps,
  'loop': fx.loop,
  if (fx.loop) 'seamless': fx.seamless,
  if (fx.tile)
    'tile': {
      'metres': [fx.billboardMetres, fx.billboardMetres],
      'wraps': fx.strip
          ? 'x: a ground strip; frames laid side by side meet without seams '
                '(lay it once, along the ground line at the pivot)'
          : 'x and y: frames laid side by side and stacked meet without seams',
    },
  'blend': fx.blend.name,
  ...pictureLightJson(fx),
  if (fx.smooth) 'filter': 'linear',
  'premultipliedAlpha': false,
  'billboardMetres': fx.frameMetres,
  'pivot': [fx.framePivotX, fx.framePivotY],
  'anchor': fx.anchorName,
  if (fx.flat)
    'flat':
        'lay it flat on the ground at the pivot, not facing the camera: '
        'right in the frame along +x, up along -z',
  ...hitSizeJson(fx),
  if (rowBlastSides(fx.name) case final sides?)
    'joins': {'set': 'blast_row', 'metres': fx.billboardMetres, 'sides': sides},
  if (fx.reachMetres != null) 'reachMetres': fx.reachMetres,
  if (fx.travelSeconds != null) 'travelSeconds': fx.travelSeconds,
  if (fx.tint != 0xFFFFFFFF) 'tint': argbHex(fx.tint),
  if (fx.aimDegrees != null) 'aimDegrees': fx.aimDegrees,
  if (fx.reveal != null) 'reveal': fx.reveal!.toJson(),
  // (A bloody effect: the spatter textures that suit what it leaves.)
  if (bloodEffectBase(fx.name) case final base?) ...{
    'colour': fx.name.substring(base.length + 1),
    'leaves': bloodLeaves[base],
  },
  // (Its other looks, or the effect it is another look of.)
  if (cleanLookName(fx.name) case final clean?) 'looks': {'clean': clean},
  if (cleanLookSource(fx.name) case final own?) ...{
    'look': 'clean',
    'lookOf': own,
  },
  'effect': fx.toJson(),
};

/// How [fx]'s picture is lit, for its sidecar (EXPORTS.md, Effects:
/// Light): `light`, and for a mixed one the picture that says where it
/// glows and how much of each frame does.
Map<String, Object?> pictureLightJson(VfxEffect fx) {
  final how = pictureLight(fx);
  return {
    'light': how.name,
    if (how == PictureLight.mixed) ...{
      'glowImage': glowImageName(fx),
      'glowFrames': glowFrames(renderFrames(fx)),
    },
  };
}

/// The file name of the glow picture of [fx] (a mixed one).
String glowImageName(VfxEffect fx) => '${fx.name}.glow.png';

/// The pictures of [fx], by file name: its sheet and, for one that partly
/// glows, its glow picture, laid out the same.
Map<String, Uint8List> effectPictures(VfxEffect fx, {int? drawnSize}) {
  final sheet = exportSheet(fx, drawnSize: drawnSize);
  return {
    '${fx.name}.png': encodePng(sheet),
    if (sheet.glow != null) glowImageName(fx): encodePng(glowImage(sheet)),
  };
}

/// Writes `<name>.png`, `<name>.vfx.json` and, for an effect that partly
/// glows, `<name>.glow.png` into [dir]; returns the PNG.
File exportEffect(VfxEffect fx, String dir, {int? drawnSize}) {
  Directory(dir).createSync(recursive: true);
  for (final e in effectPictures(fx, drawnSize: drawnSize).entries) {
    File('$dir/${e.key}').writeAsBytesSync(e.value);
  }
  final png = File('$dir/${fx.name}.png');
  File('$dir/${fx.name}.vfx.json').writeAsStringSync(
    const JsonEncoder.withIndent('  ')
        .convert(sidecar(fx, drawnSize: drawnSize)),
  );
  return png;
}

/// Preview for people: one row per effect over a dark background, scaled
/// up [scale] times. Not an export format.
FxImage contactSheet(
  List<VfxEffect> effects, {
  int frameSize = 64,
  int scale = 2,
  int background = 0xFF14141C,
  int gap = 2,
}) {
  final rows = [for (final fx in effects) renderFrames(fx, size: frameSize)];
  final cols = rows.fold(0, (m, r) => r.length > m ? r.length : m);
  final cell = frameSize * scale + gap;
  final out = FxImage(cols * cell + gap, rows.length * cell + gap);
  final br = (background >> 16) & 0xFF, bg = (background >> 8) & 0xFF;
  final bb = background & 0xFF;
  for (var i = 0; i < out.rgba.length; i += 4) {
    out.rgba
      ..[i] = br ~/ 2
      ..[i + 1] = bg ~/ 2
      ..[i + 2] = bb ~/ 2
      ..[i + 3] = 255;
  }
  for (final (ry, row) in rows.indexed) {
    for (final (cx, f) in row.indexed) {
      for (var y = 0; y < frameSize * scale; y++) {
        for (var x = 0; x < frameSize * scale; x++) {
          final s = ((y ~/ scale) * frameSize + x ~/ scale) * 4;
          final a = f.rgba[s + 3] / 255;
          final o =
              ((gap + ry * cell + y) * out.width + gap + cx * cell + x) * 4;
          out.rgba[o] = (f.rgba[s] * a + br * (1 - a)).round();
          out.rgba[o + 1] = (f.rgba[s + 1] * a + bg * (1 - a)).round();
          out.rgba[o + 2] = (f.rgba[s + 2] * a + bb * (1 - a)).round();
        }
      }
    }
  }
  return out;
}

/// Writes the blood spatter textures into [dir]: every picture and
/// `blood_spatter.json` (EXPORTS.md, Effects: Blood spatter). Returns
/// the data file.
File exportSpatters(String dir, {List<BloodTones> colours = bloodColours}) {
  Directory(dir).createSync(recursive: true);
  final files = spatterFiles(encodePng, colours: colours, text: utf8.encode);
  for (final e in files.entries) {
    File('$dir/${e.key}').writeAsBytesSync(e.value);
  }
  return File('$dir/$spatterDataFile');
}

/// Writes the paint splatter textures into [dir]: every picture and
/// `paint_splatter.json` (EXPORTS.md, Effects: Paint splatter). Returns
/// the data file.
File exportPaint(String dir, {List<PaintTones>? colours}) {
  Directory(dir).createSync(recursive: true);
  final files = paintFiles(encodePng, colours: colours, text: utf8.encode);
  for (final e in files.entries) {
    File('$dir/${e.key}').writeAsBytesSync(e.value);
  }
  return File('$dir/$paintDataFile');
}

/// Writes the mud splatter textures into [dir]: every picture and
/// `mud_splatter.json` (EXPORTS.md, Effects: Mud splatter). Returns the
/// data file.
File exportMud(String dir, {List<PaintTones>? colours}) {
  Directory(dir).createSync(recursive: true);
  final files = mudFiles(encodePng, colours: colours, text: utf8.encode);
  for (final e in files.entries) {
    File('$dir/${e.key}').writeAsBytesSync(e.value);
  }
  return File('$dir/$mudDataFile');
}
