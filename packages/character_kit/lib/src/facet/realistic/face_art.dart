// The realistic faces' art: the owner's own face sheets, read into
// tiles. Every tile is 160 x 160 and laid out on the front of the head
// (the same place in every sheet), so a face is its tiles laid one over
// the other.
import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'face_backs.g.dart';
import 'face_bases.g.dart';
import 'face_heads_back.g.dart';
import 'face_heads_front.g.dart';
import 'face_heads_side.g.dart';
import 'face_lab.g.dart';
import 'face_lab_men.g.dart';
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
