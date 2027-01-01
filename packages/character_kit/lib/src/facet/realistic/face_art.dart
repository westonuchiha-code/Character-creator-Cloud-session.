// The realistic faces' art: the owner's own face sheets, read into
// tiles. Every tile is 160 x 160 and laid out on the front of the head
// (the same place in every sheet), so a face is its tiles laid one over
// the other.
import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'face_creature.g.dart';
import 'face_fantasy.g.dart';
import 'hair_locks.g.dart';
import 'face_backs.g.dart';
import 'face_bases.g.dart';
import 'face_heads_back.g.dart';
import 'face_heads_front.g.dart';
import 'face_heads_side.g.dart';
import 'face_lab.g.dart';
import 'face_lab_men.g.dart';
import 'face_more.g.dart';
import 'face_parts.g.dart';

/// The sheets.
enum RFaceSheet {
  /// The bare faces and the backs of the heads, one a skin tone.
  bases(5),
  backs(5),

  /// The whole heads (the twenty women, then the twenty men) from in
  /// front, from the side (the figure's right side, a little from
  /// behind: [RFaceArt.sideTurn]) and from behind, laid out like the
  /// bare faces and with the eyes and mouth at the parts' heights.
  headFront(5),
  headSide(5),
  headBack(5),

  /// The parts, one a skin tone: noses, eyes, ears, lips, brows.
  noses(5),
  eyes(5),
  ears(5),
  lips(5),
  brows(5),

  /// The expression eyes and mouths, and the speech mouths (English,
  /// Japanese): 16 each.
  labEyes(4),
  labMouths(4),
  speechEn(4),
  speechJa(4),

  /// The same mouths on a man: thinner lips, no lipstick.
  menMouths(4),
  menSpeechEn(4),
  menSpeechJa(4),

  /// A man's expression eyes (narrower, no lashes), and his eyes and
  /// mouths halfway from rest to each expression.
  menEyes(4),
  menEyesHalf(4),
  menMouthsHalf(4),

  /// The women's, halfway too.
  labEyesHalf(4),
  labMouthsHalf(4),

  /// One tile each.
  glasses(1),
  beard(1),
  moustache(1);

  const RFaceSheet(this.across);

  /// Tiles across the sheet.
  final int across;
}

/// A tile (or any picture): straight RGBA, 0..1.
class RTile {
  RTile(this.w, this.h) : px = Float32List(w * h * 4);
  final int w, h;
  final Float32List px;

  RTile copy() => RTile(w, h)..px.setAll(0, px);

  /// The colour and cover at ([x], [y]) (a texel's middle is at its
  /// number and a half), between the texels; past the edge, the edge.
  void sample(double x, double y, Float64List out) {
    final fx = (x - 0.5).clamp(0.0, w - 1.0),
        fy = (y - 0.5).clamp(0.0, h - 1.0);
    final x0 = fx.floor(), y0 = fy.floor();
    final x1 = x0 + 1 < w ? x0 + 1 : x0, y1 = y0 + 1 < h ? y0 + 1 : y0;
    final a = fx - x0, b = fy - y0;
    for (var c = 0; c < 4; c++) {
      final p = px[(y0 * w + x0) * 4 + c], q = px[(y0 * w + x1) * 4 + c];
      final r = px[(y1 * w + x0) * 4 + c], s = px[(y1 * w + x1) * 4 + c];
      out[c] = (p + (q - p) * a) * (1 - b) + (r + (s - r) * a) * b;
    }
  }
}

/// How old a whole head looks.
enum RHeadAge { young, adult, older, elderly }

/// The owner's face sheets, as tiles.
abstract final class RFaceArt {
  /// A tile's side.
  static const tile = 160;

  /// How many skin tones (and faces, noses, eyes, ears, lips, brows).
  static const tones = 41;

  /// How many noses, eyes, lips and brows there are: the sheets', one a
  /// skin tone, then the ones sent on their own.
  static final parts = tones + rFaceMoreParts.length;

  /// The skin part [i] is drawn in.
  static (double, double, double) partSkin(int i) =>
      i < tones ? swatch(i) : rFaceMoreSkins[i - tones];

  /// Whether eyes [part] came with their own blink and glances.
  static bool eyesMove(int part) =>
      part >= tones && rFaceMoreParts[part - tones].containsKey('eyesMoving');

  /// Picture [index] of eyes [part]'s own moving ones ([eyesMove]): the
  /// lids coming down (0 a little, 1 half, 2 nearly), 3 shut, then the
  /// glances as they lie in the picture, row by row (4 up and left, 5
  /// up, 6 up and right, 7 left, 8 right, 9 down and left, 10 down, 11
  /// down and right).
  static RTile movingEyes(int part, int index) => _moving.putIfAbsent(part, () {
    final im = img
        .decodePng(base64.decode(rFaceMoreParts[part - tones]['eyesMoving']!))!
        .convert(numChannels: 4);
    return [
      for (var i = 0; i < 12; i++)
        _read(im, i % 4 * tile, i ~/ 4 * tile, tile, tile),
    ];
  })[index];
  static final _moving = <int, List<RTile>>{};

  /// How many whole heads: the women, then the men.
  static const heads = 40, women = 20;

  /// How old each whole head looks in its pictures (read from them by
  /// eye): a marker a game reads from the export, e.g. to keep an
  /// elderly head off a young body.
  static const headAges = <RHeadAge>[
    _y, _y, _y, _o, _y, _a, _y, _a, _o, _e, //
    _y, _a, _o, _e, _a, _y, _y, _a, _a, _y,
    _y, _o, _a, _y, _y, _a, _o, _o, _a, _a,
    _a, _a, _a, _y, _e, _e, _a, _y, _a, _a,
  ];
  static const _y = RHeadAge.young, _a = RHeadAge.adult;
  static const _o = RHeadAge.older, _e = RHeadAge.elderly;

  /// A side tile: the column of the head's upright line (through the
  /// ears), and how far round behind the side it is seen from
  /// (degrees).
  static const sideX = 71.5, sideTurn = 22.0;

  static final _sheets = <RFaceSheet, img.Image>{};
  static final _tiles = <(RFaceSheet, int), RTile>{};

  static String _source(RFaceSheet s) => switch (s) {
    RFaceSheet.bases => rFaceBasesPng,
    RFaceSheet.backs => rFaceBacksPng,
    RFaceSheet.headFront => rFaceHeadsFrontPng,
    RFaceSheet.headSide => rFaceHeadsSidePng,
    RFaceSheet.headBack => rFaceHeadsBackPng,
    RFaceSheet.noses => rFaceNosesPng,
    RFaceSheet.eyes => rFaceEyesPng,
    RFaceSheet.ears => rFaceEarsPng,
    RFaceSheet.lips => rFaceLipsPng,
    RFaceSheet.brows => rFaceBrowsPng,
    RFaceSheet.labEyes => rFaceLabEyesPng,
    RFaceSheet.labMouths => rFaceLabMouthsPng,
    RFaceSheet.speechEn => rFaceLabEnPng,
    RFaceSheet.speechJa => rFaceLabJaPng,
    RFaceSheet.menMouths => rFaceMenMouthsPng,
    RFaceSheet.menSpeechEn => rFaceMenEnPng,
    RFaceSheet.menSpeechJa => rFaceMenJaPng,
    RFaceSheet.menEyes => rFaceMenEyesPng,
    RFaceSheet.menEyesHalf => rFaceMenEyesHalfPng,
    RFaceSheet.menMouthsHalf => rFaceMenMouthsHalfPng,
    RFaceSheet.labEyesHalf => rFaceWomenEyesHalfPng,
    RFaceSheet.labMouthsHalf => rFaceWomenMouthsHalfPng,
    RFaceSheet.glasses => rFaceGlassesPng,
    RFaceSheet.beard => rFaceBeardPng,
    RFaceSheet.moustache => rFaceMoustachePng,
  };

  static RTile _read(img.Image im, int x0, int y0, int w, int h) {
    final t = RTile(w, h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final p = im.getPixel(x0 + x, y0 + y);
        final o = (y * w + x) * 4;
        t.px[o] = p.rNormalized.toDouble();
        t.px[o + 1] = p.gNormalized.toDouble();
        t.px[o + 2] = p.bNormalized.toDouble();
        t.px[o + 3] = p.aNormalized.toDouble();
      }
    }
    return t;
  }

  /// Tile [index] of [sheet] (not to be written on: [RTile.copy] first).
  static RTile of(RFaceSheet sheet, int index) =>
      _tiles.putIfAbsent((sheet, index), () {
        final more = switch (sheet) {
          RFaceSheet.noses => 'nose',
          RFaceSheet.eyes => 'eyes',
          RFaceSheet.lips => 'lips',
          RFaceSheet.brows => 'brows',
          _ => null,
        };
        if (more != null && index >= tones) {
          final one = img
              .decodePng(base64.decode(rFaceMoreParts[index - tones][more]!))!
              .convert(numChannels: 4);
          return _read(one, 0, 0, tile, tile);
        }
        final im = _sheets.putIfAbsent(
          sheet,
          () => img
              .decodePng(base64.decode(_source(sheet)))!
              .convert(numChannels: 4),
        );
        return _read(
          im,
          index % sheet.across * tile,
          index ~/ sheet.across * tile,
          tile,
          tile,
        );
      });

  static List<(double, double, double)>? _swatches;

  /// Skin tone [i]'s colour.
  static (double, double, double) swatch(int i) => (_swatches ??= () {
    final im = img
        .decodePng(base64.decode(rFaceTonesPng))!
        .convert(numChannels: 4);
    return [
      for (var k = 0; k < tones; k++)
        () {
          final p = im.getPixel(k % 5 * 80 + 40, k ~/ 5 * 80 + 40);
          return (
            p.rNormalized.toDouble(),
            p.gNormalized.toDouble(),
            p.bNormalized.toDouble(),
          );
        }(),
    ];
  }())[i];

  static final _creature = <String, RTile>{};

  static RTile _creatureSheet(String name, String png) =>
      _creature.putIfAbsent(name, () {
        final im = img.decodePng(base64.decode(png))!.convert(numChannels: 4);
        return _read(im, 0, 0, im.width, im.height);
      });

  /// The painted skin round the creature eyes.
  static const creatureSkin = rFaceCreatureSkin;

  /// How the painted creature eyes are held: at rest, angry, wide,
  /// shut, the lids half shut.
  static const creatureEyeStates = 5;

  /// Whole painted creature eyes [kind] ([RIris.painted]) for a man or
  /// a [woman], the picture's left eye held as [left] and its right as
  /// [right] (each 0..[creatureEyeStates] - 1): the eyes with their
  /// lids and the skin round them (see-through away from them), and
  /// what is what in them (red: how much is skin; green: how much is
  /// the iris).
  static (RTile, RTile) creatureEyes(
    int kind,
    bool woman,
    int left,
    int right,
  ) {
    final art = _creatureSheet('eyes', rFaceCreatureEyesPng);
    final what = _creatureSheet('eyesWhat', rFaceCreatureEyesWhatPng);
    final [x0, y0, w, h] = rFaceCreatureEyesBox;
    final t = RTile(tile, tile), m = RTile(tile, tile);
    final row = ((woman ? 4 : 0) + kind) * h;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final s =
            ((row + y) * art.w + (x0 + x < tile ~/ 2 ? left : right) * w + x) *
            4;
        final o = ((y0 + y) * tile + x0 + x) * 4;
        for (var c = 0; c < 4; c++) {
          t.px[o + c] = art.px[s + c];
          m.px[o + c] = what.px[s + c];
        }
      }
    }
    return (t, m);
  }

  /// Whole painted creature mouth [shape] (shut, grin, gritted, open)
  /// of [kind] ([RTeeth]'s order) for a man or a [woman]: the lips and
  /// all in them (nothing round them), and how much of each texel is
  /// lip (red).
  static (RTile, RTile) creatureMouth(int kind, bool woman, int shape) {
    final art = _creatureSheet('mouths', rFaceCreatureMouthsPng);
    final what = _creatureSheet('mouthsWhat', rFaceCreatureMouthsWhatPng);
    final [x0, y0, w, h] = rFaceCreatureMouthsBox;
    final t = RTile(tile, tile), m = RTile(tile, tile);
    final row = ((woman ? 5 : 0) + kind) * h;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final s = ((row + y) * art.w + shape * w + x) * 4;
        final o = ((y0 + y) * tile + x0 + x) * 4;
        for (var c = 0; c < 4; c++) {
          t.px[o + c] = art.px[s + c];
          m.px[o + c] = what.px[s + c];
        }
      }
    }
    return (t, m);
  }

  static img.Image? _robotSheet;

  /// Robot eyes [kind] in expression [i], nothing but them in the tile.
  static RTile robotEyes(int kind, int i) {
    final im = _robotSheet ??= img
        .decodePng(base64.decode(rFaceRobotEyesPng))!
        .convert(numChannels: 4);
    final t = RTile(tile, tile);
    for (final (e, cx) in const [(0, 59), (1, 101)]) {
      for (var y = 0; y < 24; y++) {
        for (var x = 0; x < 32; x++) {
          final p = im.getPixel(
            (i % 4 * 2 + e) * 32 + x,
            (kind * 4 + i ~/ 4) * 24 + y,
          );
          if (p.a == 0) continue;
          final o = ((y + 73 - 12) * tile + cx - 16 + x) * 4;
          t.px[o] = p.rNormalized.toDouble();
          t.px[o + 1] = p.gNormalized.toDouble();
          t.px[o + 2] = p.bNormalized.toDouble();
          t.px[o + 3] = p.aNormalized.toDouble();
        }
      }
    }
    return t;
  }

  static RTile? _locks;

  /// A piece of hair's own drawing: [kind] straight, wavy, curly or tight
  /// coils, [n] one of its four, at ([u], [v]) across and down it (0-1).
  /// Into [out]: how light it is, and (at 3) how much is there.
  static void hairLock(int kind, int n, double u, double v, Float64List out) {
    final t = _locks ??= () {
      final im = img
          .decodePng(base64.decode(rHairLocksPng))!
          .convert(numChannels: 4);
      return _read(im, 0, 0, im.width, im.height);
    }();
    t.sample(
      n * 64 + (u * 64).clamp(0.6, 63.4),
      kind * 192 + (v * 192).clamp(0.6, 191.4),
      out,
    );
  }

  static img.Image? _irisSheet;

  /// The colour of fantasy iris [i] at ([x], [y]) from its middle, its
  /// edge at 1: the middle of the dots an eye's own dot covers.
  static (double, double, double) iris(int i, double x, double y) {
    final im = _irisSheet ??= img.decodePng(base64.decode(rFaceIrisesPng))!;
    var r = 0.0, g = 0.0, b = 0.0;
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        final p = im.getPixel(
          i % 4 * 40 + (20 + x * 20 + dx * 1.3).floor().clamp(0, 39),
          i ~/ 4 * 40 + (20 + y * 20 + dy * 1.3).floor().clamp(0, 39),
        );
        r += p.rNormalized;
        g += p.gNormalized;
        b += p.bNormalized;
      }
    }
    return (r / 9, g / 9, b / 9);
  }

  static RTile? _earSide;

  /// An ear seen from the side (its front edge to the picture's right),
  /// with the skin round it.
  static RTile get earSide => _earSide ??= () {
    final im = img
        .decodePng(base64.decode(rFaceEarSidePng))!
        .convert(numChannels: 4);
    return _read(im, 0, 0, im.width, im.height);
  }();
}
