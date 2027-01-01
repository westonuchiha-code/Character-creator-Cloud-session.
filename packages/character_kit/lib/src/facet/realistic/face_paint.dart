// The realistic faces, painted: a face's picture is the owner's tiles
// laid one over the other (the bare face, the nose, the mouth, the eyes,
// the brows on a layer of their own), each part brought to the skin's
// tone. The same face system as every character's drives it: any
// [FaceState] (the named faces, the moods, a blink, the lip-sync
// mouths) is shown with the nearest of the 16 eyes and of the 48 mouths
// ([RFaceParts.of]), and the brows move as the state says.
import 'dart:math' as math;
import 'dart:typed_data';

import '../emotion.dart';
import 'body_figure.dart' show rBell, rBell2, rSmooth, rTab;
import 'face_heads_shape.g.dart';
import 'body_shape.dart' show RForm;
import 'body_spec.dart' show RealisticSex;
import 'face_art.dart';
import 'face_look.dart';

/// The 16 eyes, in the sheet's order.
const realisticEyeNames = [
  'neutral', 'happySquint', 'smileShut', 'wink', 'angry', 'sad', 'surprise', //
  'fear', 'lookLeft', 'lookRight', 'lookUp', 'lookDown', 'closed', 'drowsy',
  'skeptical', 'squeezed',
];

/// What eyes with a blink and glances of their own have beside the 16
/// ([RFaceLook.eyesMove]), numbered on from them: the four slanting
/// glances (as they lie in the picture, like the sheet's) and the lids
/// on their way down.
const realisticEyeMoves = [
  'lookUpLeft', 'lookUpRight', 'lookDownLeft', 'lookDownRight', //
  'blink1', 'blink2', 'blink3',
];

/// The name of eyes [index], of the 16 or beside them.
String realisticEyeName(int index) => index < realisticEyeNames.length
    ? realisticEyeNames[index]
    : realisticEyeMoves[index - realisticEyeNames.length];

/// The 16 expression mouths, in the sheet's order.
const realisticMouthNames = [
  'relaxed', 'smile', 'grin', 'laugh', 'frown', 'clench', 'shout', 'scream', //
  'kiss', 'astonished', 'smirk', 'grimace', 'parted', 'lipBite', 'tongueOut',
  'gasp',
];

/// The 16 English speech mouths: a name and the sounds it is for.
const realisticSpeechEn = [
  ('rest', 'Rest'), ('pbm', 'P B M'), ('fv', 'F V'), ('th', 'TH'), //
  ('l', 'L'), ('tdn', 'T D N'), ('sz', 'S Z'), ('sh', 'SH ZH CH J'),
  ('kg', 'K G NG'), ('r', 'R ER'), ('aa', 'AA AE'), ('eh', 'EH'),
  ('iy', 'IY IH Y'), ('ah', 'AH AX'), ('ao', 'AO O'), ('uw', 'UW UH W'),
];

/// The 16 Japanese speech mouths.
const realisticSpeechJa = [
  ('rest', 'Rest'), ('a', 'あ a'), ('i', 'い i'), ('u', 'う u'), //
  ('e', 'え e'), ('o', 'お o'), ('pbm', 'P B M'), ('tdn', 'T D N'),
  ('kg', 'K G'), ('sz', 'S Z TS'), ('sh', 'SH CH J'), ('r', 'R ら'),
  ('f', 'F ふ'), ('w', 'W わ'), ('y', 'Y や'), ('n', 'ん N'),
];

/// Which mouths a mouth is one of.
enum RMouthSet {
  /// The face's own lips, at rest.
  own(null, null),
  mouths(RFaceSheet.labMouths, RFaceSheet.menMouths),
  en(RFaceSheet.speechEn, RFaceSheet.menSpeechEn),
  ja(RFaceSheet.speechJa, RFaceSheet.menSpeechJa);

  const RMouthSet(this._women, this._men);
  final RFaceSheet? _women, _men;

  /// The sheet it is on for a body of [sex].
  RFaceSheet? sheetOf(RealisticSex sex) =>
      sex == RealisticSex.male ? _men : _women;
}

/// Where the tiles lie on the head: a place on the head's front (from
/// its middle, and above the chin, in shares of its height) as a place
/// in a tile.
abstract final class RFaceMap {
  static const scale = 142.0;
  static const midX = 80.0, chinY = 150.5;

  static double x(double hx) => midX + scale * hx;
  static double y(double h) => chinY - scale * h;

  /// The same on the back of the head (seen from behind).
  static double backX(double hx) => midX - scale * hx;

  /// The head's half width at height [h] (shares of its height).
  static double halfWidth(double h) => rTab(const [
    -0.08, 0.02, 0, 0.11, 0.025, 0.158, 0.06, 0.196, 0.13, 0.243, 0.195, //
    0.263, 0.265, 0.282, 0.34, 0.302, 0.43, 0.316, 0.52, 0.33, 0.62, 0.34,
    0.7, 0.335, 0.78, 0.32, 0.85, 0.293, 0.905, 0.248, 0.95, 0.188, 0.985,
    0.105, 1, 0.03,
  ], h);

  /// How much the head's skin at a place seen from in front (or behind)
  /// has turned away to the side or over the top (0: facing, 1: edge
  /// on).
  static double turned(double hx, double h, [double? half]) => math.max(
    math.max(
      // (A whole head has its side's own picture: its front's is good
      // nearly to its rim.)
      half == null
          ? rSmooth(0.74, 0.95, hx.abs() / halfWidth(h))
          : rSmooth(0.9, 1.02, hx.abs() / half),
      rSmooth(0.82, 0.94, h),
    ),
    // (Under the chin's ball too: the pictures' shade there would be a
    // dark line above the neck.)
    0.85 * rSmooth(0.1, 0.035, h),
  );
}

/// A face shown as tiles: which eyes (each side its own), which mouth,
/// where the brows are, and what is over it.
class RFaceParts {
  const RFaceParts({
    this.eyeR = -1,
    this.eyeL = -1,
    this.mouthSet = RMouthSet.own,
    this.mouth = 0,
    this.mouthFlip = false,
    this.eyesHalf = false,
    this.mouthHalf = false,
    this.browR = const BrowState(),
    this.browL = const BrowState(),
    this.blush = 0,
    this.tears = 0,
    this.sweat = 0,
    this.shade = 0,
  });

  /// The character's right and left eye: one of [realisticEyeNames] (or
  /// on from them of [realisticEyeMoves], where the face has them), or
  /// -1 for the face's own eyes at rest. (The same in both: that whole
  /// tile, so the wink and the skeptical look are as drawn.)
  final int eyeR, eyeL;

  final RMouthSet mouthSet;
  final int mouth;

  /// The mouth turned left to right (a smirk to the other side).
  final bool mouthFlip;

  /// The eyes, the expression mouth, halfway from rest to what they are
  /// (only a body with halfway pictures: [hasHalves]).
  final bool eyesHalf, mouthHalf;

  /// Whether bodies of [sex] have halfway eyes and mouths.
  static bool hasHalves(RealisticSex sex) => true;

  /// These, with the eyes (and with [mouth] the mouth) halfway to
  /// [full]'s; all the rest as it is.
  RFaceParts halfwayTo(RFaceParts full, {bool mouth = true}) {
    final m = mouth && full.mouthSet == RMouthSet.mouths;
    return RFaceParts(
      eyeR: full.eyeR,
      eyeL: full.eyeL,
      eyesHalf: true,
      mouthSet: m ? full.mouthSet : mouthSet,
      mouth: m ? full.mouth : this.mouth,
      mouthFlip: m ? full.mouthFlip : mouthFlip,
      mouthHalf: m,
      browR: browR,
      browL: browL,
      blush: blush,
      tears: tears,
      sweat: sweat,
      shade: shade,
    );
  }

  final BrowState browR, browL;
  final double blush, tears, sweat, shade;

  /// The face at rest.
  static const rest = RFaceParts();

  String get key =>
      '$eyeR,$eyeL,${mouthSet.index},$mouth,${mouthFlip ? 1 : 0},'
      '${eyesHalf ? 1 : 0}${mouthHalf ? 1 : 0},'
      '${_b(browR)},${_b(browL)},$blush,$tears,$sweat,$shade';

  static String _b(BrowState b) => '${b.raise}/${b.tilt}/${b.arch}';

  /// The nearest tiles to [s] (any face of the shared face system).
  /// ([moves]: for eyes with a blink and glances of their own.)
  factory RFaceParts.of(FaceState s, {bool moves = false}) {
    double q(double v) => (v * 4).round() / 4;
    BrowState brow(BrowState b) =>
        BrowState(raise: q(b.raise), tilt: q(b.tilt), arch: q(b.arch));
    final (set, mouth, flip) = _mouth(s);
    return RFaceParts(
      eyeR: _eye(s.eyeR, s.browR, s.gazeX, s.gazeY, moves),
      eyeL: _eye(s.eyeL, s.browL, s.gazeX, s.gazeY, moves),
      mouthSet: set,
      mouth: mouth,
      mouthFlip: flip,
      browR: brow(s.browR),
      browL: brow(s.browL),
      blush: s.blush.roundToDouble().clamp(0, 3),
      tears: s.tears.roundToDouble().clamp(0, 3),
      sweat: s.sweat.roundToDouble().clamp(0, 2),
      shade: math.max(s.gloom, s.shadow * 2).roundToDouble().clamp(0, 2),
    );
  }

  static int _eye(EyeState e, BrowState b, double gx, double gy, bool moves) {
    switch (e.swap) {
      case EyeSwap.cross:
        return 15;
      case EyeSwap.line || EyeSwap.sleep || EyeSwap.hollow:
        return 12;
      case EyeSwap.plate:
        return 13;
      case EyeSwap.dot || EyeSwap.blank || EyeSwap.ring:
        return 6;
      case EyeSwap.pale || EyeSwap.shockDot:
        return 7;
      case EyeSwap.none:
    }
    if (e.spiral >= 0.5) return 15;
    if (e.happy >= 0.5) return 2;
    if (e.open <= 0.2) return 12;
    if (e.open < 0.75) {
      if (e.smile >= 0.5 || e.lower >= 0.4) return 1;
      if (!moves) return 13;
      return e.open < 0.4 ? 22 : (e.open < 0.6 ? 21 : 20);
    }
    if (e.open >= 1.08) return e.pupil < 0.7 ? 7 : 6;
    if (e.lidIn >= 0.2 && e.lidIn >= e.lidOut) return 4;
    if (e.lidOut >= 0.2) return 5;
    if (e.smile >= 0.5 || e.lower >= 0.4) return 1;
    if (b.tilt >= 0.7) return 4;
    if (b.tilt <= -0.7) return 5;
    if (moves && gx.abs() >= 0.5 && gy.abs() >= 0.5) {
      return 16 + (gy > 0 ? 2 : 0) + (gx > 0 ? 1 : 0);
    }
    if (gx.abs() >= 0.5 || gy.abs() >= 0.5) {
      // (Toward the character's left is to the picture's right.)
      if (gx.abs() >= gy.abs()) return gx > 0 ? 9 : 8;
      return gy > 0 ? 11 : 10;
    }
    return -1;
  }

  static (RMouthSet, int, bool) _mouth(FaceState s) {
    const m = RMouthSet.mouths, en = RMouthSet.en, ja = RMouthSet.ja;
    switch (s.mouth) {
      case MouthShape.rest:
        return (RMouthSet.own, 0, false);
      case MouthShape.curve:
        final o = s.mouthOpen, c = s.mouthCurve, k = s.mouthSkew;
        if (o >= 0.6) {
          if (c >= 0.3) return (m, 3, false);
          if (c <= -0.3) return (m, o >= 0.9 ? 7 : 6, false);
          return (m, s.mouthWidth < 0.85 ? 9 : 15, false);
        }
        if (o >= 0.2) {
          if (c >= 0.3) return (m, 2, false);
          if (c <= -0.3) return (m, 11, false);
          return s.mouthWidth < 0.85 ? (en, 14, false) : (m, 12, false);
        }
        if (k.abs() >= 0.2 && c > -0.2) return (m, 10, k < 0);
        if (c >= 0.25) return (m, 1, false);
        if (c <= -0.25) return (m, 4, false);
        if (s.teeth >= 0.5) return (m, 5, false);
        return (RMouthSet.own, 0, false);
      case MouthShape.smile || MouthShape.catSmile:
        return (m, 1, false);
      case MouthShape.talk:
        return (en, 13, false);
      case MouthShape.frown:
        return (m, 4, false);
      case MouthShape.smirk || MouthShape.aside:
        return (m, 10, false);
      case MouthShape.pout:
        return (m, 8, false);
      case MouthShape.wavy:
        return (m, 13, false);
      case MouthShape.grit || MouthShape.shark:
        return (m, 5, false);
      case MouthShape.round:
        return (m, 9, false);
      case MouthShape.wide || MouthShape.triangle:
        return (m, 6, false);
      case MouthShape.teeth || MouthShape.bigGrin:
        return (m, 2, false);
      case MouthShape.shut || MouthShape.pressed:
        return (en, 1, false);
      case MouthShape.laugh:
        return (m, 3, false);
      case MouthShape.wail || MouthShape.scream || MouthShape.box:
        return (m, 7, false);
      case MouthShape.yuck || MouthShape.grimace:
        return (m, 11, false);
      case MouthShape.bleh:
        return (m, 14, false);
      case MouthShape.tiny:
        return (en, 15, false);
      case MouthShape.wobble:
        return (m, 12, false);
      case MouthShape.vA:
        return (ja, 1, false);
      case MouthShape.vI:
        return (ja, 2, false);
      case MouthShape.vU:
        return (ja, 3, false);
      case MouthShape.vE:
        return (ja, 4, false);
      case MouthShape.vO:
        return (ja, 5, false);
      case MouthShape.vN || MouthShape.xN:
        return (ja, 15, false);
      case MouthShape.vM:
        return (ja, 6, false);
      case MouthShape.xM:
        return (en, 1, false);
      case MouthShape.vF || MouthShape.xF:
        return (en, 2, false);
      case MouthShape.vTH || MouthShape.xTH:
        return (en, 3, false);
      case MouthShape.vL || MouthShape.xL:
        return (en, 4, false);
      case MouthShape.vW || MouthShape.xW:
        return (en, 15, false);
      case MouthShape.vR || MouthShape.xR:
        return (en, 9, false);
      case MouthShape.vSH || MouthShape.xSH:
        return (en, 7, false);
      case MouthShape.vS:
        return (en, 6, false);
      case MouthShape.xS:
        return (m, 5, false);
      case MouthShape.xA:
        return (en, 10, false);
      case MouthShape.xI:
        return (m, 2, false);
      case MouthShape.xU:
        return (m, 8, false);
      case MouthShape.xE:
        return (en, 11, false);
      case MouthShape.xO:
        return (m, 9, false);
    }
  }
}

const _n = RFaceArt.tile;

double _lum(double r, double g, double b) => 0.3 * r + 0.59 * g + 0.11 * b;

/// One face's painter: its tiles brought to its skin, ready to be laid
/// together for any [RFaceParts].
class RFacePainter {
  RFacePainter._(this.look, this.sex) {
    _build();
  }

  static final _made = <String, RFacePainter>{};

  /// The painter of [look] (kept: a face's tiles are made once).
  /// [sex]: the body it is on (a whole head's own, if none is given).
  static RFacePainter of(RFaceLook look, [RealisticSex? sex]) {
    sex ??= (look.outline ?? RFaceArt.women) < RFaceArt.women
        ? RealisticSex.female
        : RealisticSex.male;
    if (_made.length > 3) _made.clear();
    return _made.putIfAbsent(
      '${look.key} ${sex.name}',
      () => RFacePainter._(look, sex!),
    );
  }

  final RFaceLook look;

  /// The body the head is on.
  final RealisticSex sex;

  // The head's own shape, and the one light it is painted in.
  late final RForm _form = RForm.of(sex, look.outline);

  /// The face's side, texels.
  static const size = _n;

  /// The bare face and the back of the head, in the skin's tone, their
  /// skin carried on past their outlines.
  late final RTile front, back;

  // The bare face with the nose, under everything else.
  late final RTile _under;
  late final RTile _ownEyes, _ownLips, _brows;
  RTile? _beard, _moustache;
  late (double, double, double) _irisOwn, _lipOwn;
  final _lipTints = <RMouthSet, (double, double, double)>{};
  late final double _irisLab;
  final _eyes = <(int, bool), RTile>{};
  final _mouths = <(RMouthSet, int, bool), RTile>{};
  final _pictures = <String, Uint8List>{};

  /// The skin's colour on the cheek and jaw (what the body's skin is
  /// matched to).
  late final (double, double, double) skin;

  // ---- making the tiles

  // The head whose back is drawn with a beard.
  static const _bearded = 40;

  static int _nearest(int tone) {
    final a = RFaceArt.swatch(tone);
    var best = 0, d = 1e9;
    for (var i = 0; i < RFaceArt.tones; i++) {
      if (i == tone) continue;
      final b = RFaceArt.swatch(i);
      final e = (a.$1 - b.$1).abs() + (a.$2 - b.$2).abs() + (a.$3 - b.$3).abs();
      if (e < d) {
        d = e;
        best = i;
      }
    }
    return best;
  }

  // A whole head's own skin: its cheeks' colour.
  static final _ownSkins = <int, (double, double, double)>{};
  static (double, double, double) _ownSkin(int head) =>
      _ownSkins.putIfAbsent(head, () {
        final t = RFaceArt.of(RFaceSheet.headFront, head);
        var r = 0.0, g = 0.0, b = 0.0, c = 0;
        for (var y = 84; y < 108; y++) {
          for (var x = 46; x < 114; x++) {
            if ((x - 79.5).abs() < 14) continue;
            final o = (y * _n + x) * 4;
            if (t.px[o + 3] < 0.99) continue;
            r += t.px[o];
            g += t.px[o + 1];
            b += t.px[o + 2];
            c++;
          }
        }
        return (r / c, g / c, b / c);
      });

  // A bare skin tile, in the skin's tone, its rim taken off and its skin
  // carried on outwards (softer the farther out): the head's own form
  // says where the skin ends, not the picture's outline.
  RTile _skinTile(
    RFaceSheet sheet, {
    bool noEars = false,
    bool soften = true,
    int? head,
  }) {
    final whole = head ?? look.head;
    late final RTile t;
    late final (double, double, double) a, b;
    if (whole != null) {
      // A whole head, in its own skin or the tone chosen.
      t = RFaceArt.of(sheet, whole).copy();
      a = _ownSkin(whole);
      // (Another head's ears come in this head's skin.)
      b = look.skin != null
          ? RFaceArt.swatch(look.skin!)
          : _ownSkin(look.head ?? whole);
    } else {
      // (The last head's back is drawn with its beard and glasses on:
      // the nearest other tone's back is its bare one.)
      var from = look.face;
      if (sheet == RFaceSheet.backs && from == _bearded) {
        from = _nearest(from);
      }
      t = RFaceArt.of(sheet, from).copy();
      a = RFaceArt.swatch(from);
      b = RFaceArt.swatch(look.skin!);
    }
    // (A skin far from its own keeps its light and shade in measure:
    // see [_shifted].)
    final far = math.log(_lum(b.$1, b.$2, b.$3) / _lum(a.$1, a.$2, a.$3)).abs();
    final gamma = whole == null ? 1.0 : (1 - 0.3 * far).clamp(0.6, 1.0);
    final al = _lum(a.$1, a.$2, a.$3);
    final k = (b.$1 / a.$1, b.$2 / a.$2, b.$3 / a.$3);
    final inside = Uint8List(_n * _n);
    for (var i = 0; i < _n * _n; i++) {
      var g = 1.0;
      if (gamma < 1) {
        final l = _lum(t.px[i * 4], t.px[i * 4 + 1], t.px[i * 4 + 2]) / al;
        g = math.pow(l.clamp(0.15, 3.0), gamma - 1).toDouble();
      }
      t.px[i * 4] = (t.px[i * 4] * k.$1 * g).clamp(0.0, 1.0);
      t.px[i * 4 + 1] = (t.px[i * 4 + 1] * k.$2 * g).clamp(0.0, 1.0);
      t.px[i * 4 + 2] = (t.px[i * 4 + 2] * k.$3 * g).clamp(0.0, 1.0);
      final x = i % _n, y = i ~/ _n;
      var cut = 42.0;
      if (whole != null) {
        // (A whole head's ears are cut off where its skin is, at its
        // own width there.)
        final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
        cut = h > 0.27 && h < 0.67 ? _half(h) * RFaceMap.scale - 1.5 : 1e9;
      }
      inside[i] = t.px[i * 4 + 3] > 0.97 && (!noEars || (x - 79.5).abs() < cut)
          ? 1
          : 0;
    }
    // (Three texels of rim off.)
    // (A side's picture ends in the jaw's own dark rim: more of it.)
    final rim = sheet == RFaceSheet.headSide ? 7 : 3;
    for (var pass = 0; pass < rim; pass++) {
      final was = Uint8List.fromList(inside);
      for (var y = 0; y < _n; y++) {
        for (var x = 0; x < _n; x++) {
          if (was[y * _n + x] == 0) continue;
          if (x == 0 || y == 0 || x == _n - 1 || y == _n - 1) continue;
          if (was[y * _n + x - 1] == 0 ||
              was[y * _n + x + 1] == 0 ||
              was[(y - 1) * _n + x] == 0 ||
              was[(y + 1) * _n + x] == 0) {
            inside[y * _n + x] = 0;
          }
        }
      }
    }
    _inside = Uint8List.fromList(inside);
    // Outwards: each texel the mean of the ones already filled beside
    // it, so the colour runs out and smooths as it goes.
    final filled = Uint8List.fromList(inside);
    var left = filled.where((v) => v == 0).length;
    while (left > 0) {
      final was = Uint8List.fromList(filled);
      for (var y = 0; y < _n; y++) {
        for (var x = 0; x < _n; x++) {
          if (was[y * _n + x] == 1) continue;
          var r = 0.0, g = 0.0, b = 0.0, c = 0;
          for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              final xx = x + dx, yy = y + dy;
              if (xx < 0 || yy < 0 || xx >= _n || yy >= _n) continue;
              if (was[yy * _n + xx] == 0) continue;
              final q = (yy * _n + xx) * 4;
              r += t.px[q];
              g += t.px[q + 1];
              b += t.px[q + 2];
              c++;
            }
          }
          if (c == 0) continue;
          final o = (y * _n + x) * 4;
          t.px[o] = r / c;
          t.px[o + 1] = g / c;
          t.px[o + 2] = b / c;
          filled[y * _n + x] = 1;
          left--;
        }
      }
    }
    for (var i = 0; i < _n * _n; i++) {
      t.px[i * 4 + 3] = 1;
    }
    if (!soften) return t;
    // Toward the head's sides and its top, where a picture taken from in
    // front (or behind) is seen edge on, the skin is the picture's
    // broad colour only: nothing in it to be drawn out into streaks.
    final soft = _blurred(_blurred(t, 6), 6);
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        final hh = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
        final hx = (x + 0.5 - RFaceMap.midX) / RFaceMap.scale;
        final w = RFaceMap.turned(hx, hh, whole == null ? null : _half(hh));
        // (A whole head's picture is darker toward its rim, lit from
        // in front: that shade is taken out of it there, its grain
        // kept, since the side's picture has the side's own light.)
        final even = whole == null
            ? 0.0
            : rSmooth(0.55, 0.9, hx.abs() / _half(hh));
        if (w <= 0 && even <= 0) continue;
        final o = (y * _n + x) * 4;
        // (The broad colour is the cheek's and the brow's, from further
        // in: not the picture's shaded rim.)
        final h = hh.clamp(0.14, 0.84);
        final lim =
            (whole == null ? RFaceMap.halfWidth(h) : _half(h)) *
            (whole == null ? 0.7 : 0.55) *
            RFaceMap.scale;
        soft.sample(
          RFaceMap.midX + (x + 0.5 - RFaceMap.midX).clamp(-lim, lim),
          RFaceMap.y(h),
          _s,
        );
        if (even > 0) {
          for (var c = 0; c < 3; c++) {
            final k = (_s[c] / math.max(soft.px[o + c], 0.02)).clamp(0.8, 2.2);
            t.px[o + c] = (t.px[o + c] * (1 + (k - 1) * even)).clamp(0.0, 1.0);
          }
        }
        for (var c = 0; c < 3; c++) {
          t.px[o + c] += (_s[c] - t.px[o + c]) * w;
        }
      }
    }
    return t;
  }

  static RTile _blurred(RTile t, int r) {
    final a = RTile(_n, _n), b = RTile(_n, _n);
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        for (var c = 0; c < 4; c++) {
          var v = 0.0;
          for (var d = -r; d <= r; d++) {
            v += t.px[(y * _n + (x + d).clamp(0, _n - 1)) * 4 + c];
          }
          a.px[(y * _n + x) * 4 + c] = v / (2 * r + 1);
        }
      }
    }
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        for (var c = 0; c < 4; c++) {
          var v = 0.0;
          for (var d = -r; d <= r; d++) {
            v += a.px[((y + d).clamp(0, _n - 1) * _n + x) * 4 + c];
          }
          b.px[(y * _n + x) * 4 + c] = v / (2 * r + 1);
        }
      }
    }
    return b;
  }

  // The mean colour of [part]'s soft edge, and of [under] there.
  static ((double, double, double), (double, double, double))? _edge(
    RTile part,
    RTile under,
  ) {
    var pr = 0.0, pg = 0.0, pb = 0.0, ur = 0.0, ug = 0.0, ub = 0.0, w = 0.0;
    for (var i = 0; i < _n * _n; i++) {
      final a = part.px[i * 4 + 3];
      if (a < 0.2 || a > 0.75) continue;
      pr += part.px[i * 4];
      pg += part.px[i * 4 + 1];
      pb += part.px[i * 4 + 2];
      ur += under.px[i * 4];
      ug += under.px[i * 4 + 1];
      ub += under.px[i * 4 + 2];
      w++;
    }
    if (w < 8) return null;
    return ((pr / w, pg / w, pb / w), (ur / w, ug / w, ub / w));
  }

  // The lips [part], brought to this face's skin as [toned], with their
  // own colour back ([share] of it): as much redder than the skin of the
  // face [under] as they were than the skin they were drawn on. (Toned
  // as skin is, lips are taken for more of it and come out its colour.)
  static RTile _lipsKept(
    RTile part,
    RTile toned,
    RTile under, {
    double share = 1,
  }) {
    final skins = _edge(part, under);
    if (skins == null || share <= 0) return toned;
    final (ref, _) = skins;
    final lr = _lum(ref.$1, ref.$2, ref.$3);
    // (Their hue against their skin's, all but how light it is, and how
    // much of a lip each place is; a little spread, so a glint in them
    // is lip as well.)
    final hue = RTile(_n, _n);
    for (var i = 0; i < _n * _n; i++) {
      if (part.px[i * 4 + 3] <= 0) continue;
      final l = _lum(part.px[i * 4], part.px[i * 4 + 1], part.px[i * 4 + 2]);
      if (l < 0.02) continue;
      final r = part.px[i * 4] / ref.$1 * lr / l;
      final g = part.px[i * 4 + 1] / ref.$2 * lr / l;
      final b = part.px[i * 4 + 2] / ref.$3 * lr / l;
      // (Redder than it, or, in a brown or a grey skin, pinker.)
      final w = rSmooth(1.02, 1.1, math.max(r, b) / math.max(g, 1e-3));
      hue.px[i * 4] = r * w;
      hue.px[i * 4 + 1] = g * w;
      hue.px[i * 4 + 2] = b * w;
      hue.px[i * 4 + 3] = w;
    }
    final soft = _blurred(hue, 2);
    final out = toned.copy();
    for (var i = 0; i < _n * _n; i++) {
      if (part.px[i * 4 + 3] <= 0) continue;
      final lu = math.max(
        _lum(under.px[i * 4], under.px[i * 4 + 1], under.px[i * 4 + 2]),
        1e-3,
      );
      final lo = _lum(out.px[i * 4], out.px[i * 4 + 1], out.px[i * 4 + 2]);
      // (No pale line round them: nothing there is lighter than the
      // skin.)
      if (lo > lu) {
        final k = 1 + (lu / lo - 1) * share;
        for (var c = 0; c < 3; c++) {
          out.px[i * 4 + c] *= k;
        }
      }
      final a = soft.px[i * 4 + 3];
      if (a < 0.02) continue;
      // (A speck of it alone is the skin's, not a lip's.)
      final w =
          math.max(
            hue.px[i * 4 + 3] * rSmooth(0.35, 0.55, a),
            rSmooth(0.45, 0.65, a),
          ) *
          share;
      // (Lips are never lighter than the skin they are in, nor is the
      // dark between a dark skin's as black on a pale one.)
      final q = math.min(lo / lu, 1.2);
      final l =
          lu * (q < 0.7 ? 0.7 * math.pow(q / 0.7, 0.8) : 0.7 + 0.5 * (q - 0.7));
      // (Their hue: never less red than this, or a brown skin's are
      // lost in a paler one; and a dark skin's are bluer than it, which
      // on a pale one would be mauve.)
      final h = [
        math.max(soft.px[i * 4] / a, 1.12),
        math.min(soft.px[i * 4 + 1] / a, 0.94),
        (soft.px[i * 4 + 2] / a).clamp(0.8, 0.95),
      ];
      for (var c = 0; c < 3; c++) {
        final want = under.px[i * 4 + c] / lu * h[c] * l;
        out.px[i * 4 + c] = (out.px[i * 4 + c] + (want - out.px[i * 4 + c]) * w)
            .clamp(0.0, 1.0);
      }
    }
    return out;
  }

  // [part] with its skin brought to the tone of [under] where it lies
  // (measured on its soft edge: the part fades into the face without a
  // patch); what is not skin in it (the white of an eye, a lip) keeps
  // its colour, or follows by [least].
  static RTile _toned(
    RTile part,
    RTile under, {
    double least = 0,
    bool allSkin = false,
    ((double, double, double), (double, double, double))? edge,
    ((double, double, double), (double, double, double))? tones,
    Float32List? weights,
  }) {
    // (A part of the sheets is of a known tone: from that tone to the
    // skin's first, then its skin's broad colour is the face's own
    // there, place by place, and the part gives the detail: no patch,
    // whatever light the two were drawn in.)
    if (tones != null) {
      final (ref, to) = tones;
      if (ref != to) {
        part = _shifted(
          part,
          ref,
          to,
          allSkin: allSkin,
          least: least,
          weights: weights,
        );
      }
      final tl = _lum(to.$1, to.$2, to.$3);
      final ws = Float64List(_n * _n);
      final p = RTile(_n, _n), u = RTile(_n, _n);
      for (var i = 0; i < _n * _n; i++) {
        if (part.px[i * 4 + 3] <= 0) continue;
        final r = part.px[i * 4],
            g = part.px[i * 4 + 1],
            b = part.px[i * 4 + 2];
        final l = _lum(r, g, b) / tl;
        // (A painted part says itself what is skin in it.)
        final w = weights != null
            ? weights[i]
            : allSkin
            ? rSmooth(0.25, 0.5, l)
            : math.max(least, _skinness(r, g, b, to) * rSmooth(0.3, 0.6, l));
        ws[i] = w;
        // (Measured where the face under it is skin as well.)
        final m =
            w *
            rSmooth(
              0.35,
              0.6,
              _lum(under.px[i * 4], under.px[i * 4 + 1], under.px[i * 4 + 2]) /
                  tl,
            );
        p.px[i * 4] = r * m;
        p.px[i * 4 + 1] = g * m;
        p.px[i * 4 + 2] = b * m;
        p.px[i * 4 + 3] = m;
        for (var c = 0; c < 3; c++) {
          u.px[i * 4 + c] = under.px[i * 4 + c] * m;
        }
      }
      final pb = _blurred(_blurred(p, 5), 5), ub = _blurred(_blurred(u, 5), 5);
      final out = part.copy();
      for (var i = 0; i < _n * _n; i++) {
        if (ws[i] <= 0 || pb.px[i * 4 + 3] < 0.02) continue;
        for (var c = 0; c < 3; c++) {
          final k = (ub.px[i * 4 + c] / math.max(pb.px[i * 4 + c], 1e-4)).clamp(
            0.4,
            2.5,
          );
          out.px[i * 4 + c] = (part.px[i * 4 + c] * (1 + (k - 1) * ws[i]))
              .clamp(0.0, 1.0);
        }
      }
      return out;
    }
    final e = edge ?? _edge(part, under);
    if (e == null) return part;
    final (ref, to) = e;
    final k = (
      (to.$1 / ref.$1).clamp(0.3, 2.6),
      (to.$2 / ref.$2).clamp(0.3, 2.6),
      (to.$3 / ref.$3).clamp(0.3, 2.6),
    );
    final out = part.copy();
    for (var i = 0; i < _n * _n; i++) {
      if (part.px[i * 4 + 3] <= 0) continue;
      // (What is dark in it, a lash, a brow's hair, a nostril, stays
      // as dark.)
      final l =
          _lum(part.px[i * 4], part.px[i * 4 + 1], part.px[i * 4 + 2]) /
          _lum(ref.$1, ref.$2, ref.$3);
      final w = allSkin
          ? rSmooth(0.25, 0.5, l)
          : math.max(
              least,
              _skinness(
                    part.px[i * 4],
                    part.px[i * 4 + 1],
                    part.px[i * 4 + 2],
                    ref,
                  ) *
                  rSmooth(0.3, 0.6, l),
            );
      out.px[i * 4] = (part.px[i * 4] * (1 + (k.$1 - 1) * w)).clamp(0.0, 1.0);
      out.px[i * 4 + 1] = (part.px[i * 4 + 1] * (1 + (k.$2 - 1) * w)).clamp(
        0.0,
        1.0,
      );
      out.px[i * 4 + 2] = (part.px[i * 4 + 2] * (1 + (k.$3 - 1) * w)).clamp(
        0.0,
        1.0,
      );
    }
    return out;
  }

  // [part] from the skin tone [ref] to the tone [to]: each colour keeps
  // its place in its tone's light and shade, the range drawn in where
  // the two are far apart (a dark skin's shine is no white patch on a
  // fair one, a fair skin's shade no black one on a dark).
  static RTile _shifted(
    RTile part,
    (double, double, double) ref,
    (double, double, double) to, {
    bool allSkin = false,
    double least = 0,
    Float32List? weights,
  }) {
    final far = math
        .log(_lum(to.$1, to.$2, to.$3) / _lum(ref.$1, ref.$2, ref.$3))
        .abs();
    final g = (1 - 0.42 * far).clamp(0.5, 1.0);
    final rl = _lum(ref.$1, ref.$2, ref.$3);
    final out = part.copy();
    for (var i = 0; i < _n * _n; i++) {
      if (part.px[i * 4 + 3] <= 0) continue;
      final r = part.px[i * 4], gg = part.px[i * 4 + 1], b = part.px[i * 4 + 2];
      final l = _lum(r, gg, b) / rl;
      final w = weights != null
          ? weights[i]
          : allSkin
          ? rSmooth(0.25, 0.5, l)
          : math.max(least, _skinness(r, gg, b, ref) * rSmooth(0.3, 0.6, l));
      // (The light and shade as one measure, so the hue is the tone's.)
      final k = math.pow(l.clamp(0.2, 3.0), g).toDouble();
      out.px[i * 4] = (r + (to.$1 * k - r) * w).clamp(0.0, 1.0);
      out.px[i * 4 + 1] = (gg + (to.$2 * k - gg) * w).clamp(0.0, 1.0);
      out.px[i * 4 + 2] = (b + (to.$3 * k - b) * w).clamp(0.0, 1.0);
    }
    return out;
  }

  // How much a colour is the skin [ref], lit or shaded (1), or something
  // of another colour (0).
  static double _skinness(
    double r,
    double g,
    double b,
    (double, double, double) ref,
  ) {
    final qr = r / ref.$1, qg = g / ref.$2, qb = b / ref.$3;
    final hi = math.max(qr, math.max(qg, qb));
    final lo = math.min(qr, math.min(qg, qb));
    final mean = (qr + qg + qb) / 3 + 1e-6;
    return rSmooth(0.62, 0.34, (hi - lo) / mean);
  }

  static void _over(
    RTile on,
    RTile t, {
    double strength = 1,
    bool flip = false,
  }) {
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        final s = (y * _n + (flip ? _n - 1 - x : x)) * 4, o = (y * _n + x) * 4;
        final a = t.px[s + 3] * strength;
        if (a <= 0) continue;
        on.px[o] += (t.px[s] - on.px[o]) * a;
        on.px[o + 1] += (t.px[s + 1] - on.px[o + 1]) * a;
        on.px[o + 2] += (t.px[s + 2] - on.px[o + 2]) * a;
      }
    }
  }

  // The middle of the pupil of the eye in the columns [x0]..[x1] of
  // [t]: its darkest part.
  static (double, double) _pupil(RTile t, int x0, int x1) {
    var best = 1e9, bx = 0.0, by = 0.0;
    for (var y = 62; y < 88; y++) {
      for (var x = x0 + 4; x < x1 - 4; x++) {
        var v = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final o = ((y + dy) * _n + x + dx) * 4;
            v +=
                _lum(t.px[o], t.px[o + 1], t.px[o + 2]) + (1 - t.px[o + 3]) * 3;
          }
        }
        // (Nearer the eye's middle first: a heavy lash line is as dark.)
        final ex = x0 < _n ~/ 2 ? 59.8 : 100.2;
        v +=
            0.03 * (x + 0.5 - ex) * (x + 0.5 - ex) +
            0.09 * (y + 0.5 - 73) * (y + 0.5 - 73);
        if (v < best) {
          best = v;
          bx = x + 0.5;
          by = y + 0.5;
        }
      }
    }
    return (bx, by);
  }

  // The fantasy iris on [t] where [src] has an open eye's own (between
  // [x0] and [x1], its pupil at [cx], [cy]): inside the lids only.
  void _irisOn(RTile t, RTile src, int x0, int x1, double cx, double cy) {
    // (A man's eyes are narrower.)
    final radius = sex == RealisticSex.male ? 4.6 : 5.4;
    final i = look.iris!.index;
    for (var y = cy.floor() - 6; y <= cy.floor() + 6; y++) {
      for (var x = cx.floor() - 6; x <= cx.floor() + 6; x++) {
        if (x < x0 || x >= x1) continue;
        final o = (y * _n + x) * 4;
        if (src.px[o + 3] <= 0) continue;
        final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
        final d = math.sqrt(dx * dx + dy * dy);
        final r = src.px[o], g = src.px[o + 1], b = src.px[o + 2];
        // (The skin and the lids are warm: far more red than blue.)
        final w =
            rSmooth(radius + 0.2, radius - 0.8, d) * rSmooth(0.3, 0.2, r - b);
        if (w <= 0) continue;
        final c = RFaceArt.iris(i, dx / radius, dy / radius);
        // (The glint on it stays.)
        final glint = d < 4 ? rSmooth(0.6, 0.8, _lum(r, g, b)) : 0.0;
        t.px[o] += (c.$1 + (1 - c.$1) * glint - t.px[o]) * w;
        t.px[o + 1] += (c.$2 + (1 - c.$2) * glint - t.px[o + 1]) * w;
        t.px[o + 2] += (c.$3 + (1 - c.$3) * glint - t.px[o + 2]) * w;
      }
    }
  }

  // The colour of the iris round the pupil of each eye of [t].
  static (double, double, double) _iris(RTile t) {
    final all = <(double, double, double, double)>[];
    for (final (x0, x1) in const [(38, 80), (80, 122)]) {
      final (cx, cy) = _pupil(t, x0, x1);
      for (var y = cy.floor() - 4; y <= cy.floor() + 4; y++) {
        for (var x = cx.floor() - 4; x <= cx.floor() + 4; x++) {
          final d = math.sqrt(
            (x + 0.5 - cx) * (x + 0.5 - cx) + (y + 0.5 - cy) * (y + 0.5 - cy),
          );
          if (d < 2.2 || d > 3.8 || y + 0.5 < cy - 0.5) continue;
          final o = (y * _n + x) * 4;
          all.add((
            _lum(t.px[o], t.px[o + 1], t.px[o + 2]),
            t.px[o],
            t.px[o + 1],
            t.px[o + 2],
          ));
        }
      }
    }
    // (The middle of them by how light: not a lid's shade, not the
    // white.)
    all.sort((a, b) => a.$1.compareTo(b.$1));
    var r = 0.0, g = 0.0, b = 0.0, c = 0;
    for (var i = all.length ~/ 4; i < all.length * 3 ~/ 4; i++) {
      r += all[i].$2;
      g += all[i].$3;
      b += all[i].$4;
      c++;
    }
    return c == 0 ? (0.3, 0.2, 0.15) : (r / c, g / c, b / c);
  }

  static (double, double, double) _lipColour(RTile t) {
    // (The reddest of what is there, not the dark between the lips and
    // not the skin round them.)
    final all = <(double, int)>[];
    var mean = 0.0;
    for (var y = 114; y < 129; y++) {
      for (var x = 66; x < 94; x++) {
        final o = (y * _n + x) * 4;
        if (t.px[o + 3] < 0.9) continue;
        final l = _lum(t.px[o], t.px[o + 1], t.px[o + 2]);
        all.add((
          (t.px[o] - 0.5 * (t.px[o + 1] + t.px[o + 2])) / (l + 0.02),
          o,
        ));
        mean += l;
      }
    }
    if (all.length < 12) return (0.6, 0.35, 0.33);
    mean /= all.length;
    all.sort((a, b) => b.$1.compareTo(a.$1));
    var r = 0.0, g = 0.0, b = 0.0, c = 0;
    for (final (_, o) in all.take(all.length * 2 ~/ 5)) {
      if (_lum(t.px[o], t.px[o + 1], t.px[o + 2]) < 0.6 * mean) continue;
      r += t.px[o];
      g += t.px[o + 1];
      b += t.px[o + 2];
      c++;
    }
    return c == 0 ? (0.6, 0.35, 0.33) : (r / c, g / c, b / c);
  }

  void _build() {
    final head = look.head;
    if (head != null) {
      _wide = rFaceHeadShapes[head][0];
      _deep = rFaceHeadShapes[head][1];
      // The three pictures each have their own light painted in. It is
      // taken out of each (what is left: the skin's colour and its
      // detail), the three are brought to one skin, laid on the head
      // each where it is seen best, and the head is lit once, by its
      // own shape ([RHeadLight]): no part of it is lit apart from the
      // rest.
      final tone = look.skin != null
          ? RFaceArt.swatch(look.skin!)
          : _ownSkin(head);
      _flat = tone;
      front = _skinTile(RFaceSheet.headFront, noEars: true, soften: false);
      final grain = _unlit(front, tone, keep: 0.3);
      _side = _skinTile(RFaceSheet.headSide, soften: false);
      final drawn = _side!.copy();
      _unlit(_side!, tone, match: grain);
      back = _skinTile(RFaceSheet.headBack, noEars: true, soften: false);
      _unlit(back, tone, match: grain * 0.6);
      // (Its ears: its own, or another head's in this skin.)
      if (look.ears == null || look.ears == head) {
        // (An ear's form is in its picture's own shading: half of it
        // is kept.)
        _earSide = _side!.copy();
        for (var i = 0; i < _n * _n * 4; i++) {
          _earSide!.px[i] += (drawn.px[i] - _earSide!.px[i]) * 0.5;
        }
      } else {
        _earSide = _skinTile(
          RFaceSheet.headSide,
          soften: false,
          head: look.ears,
        );
        _unlit(_earSide!, tone, match: grain);
      }
      _noUnderside(tone);
      _calm(_side!, side: true);
      _calm(back);
      _noSideEar();
      _sideOnFront();
      _light(front);
    } else {
      final shape = look.shape;
      if (shape != null) {
        _wide = rFaceHeadShapes[shape][0];
        _deep = rFaceHeadShapes[shape][1];
        // (Its ears: its shape's head's own, or another's, in this
        // skin.)
        final ears = look.ears ?? shape;
        _earSide = _skinTile(RFaceSheet.headSide, soften: false, head: ears);
      }
      front = _painted(_skinTile(RFaceSheet.bases), false);
      back = _painted(_skinTile(RFaceSheet.backs, noEars: true), true);
    }
    {
      var r = 0.0, g = 0.0, b = 0.0, c = 0;
      for (var y = 84; y < 108; y++) {
        for (var x = 46; x < 114; x++) {
          if ((x - 79.5).abs() < 14) continue;
          final o = (y * _n + x) * 4;
          r += front.px[o];
          g += front.px[o + 1];
          b += front.px[o + 2];
          c++;
        }
      }
      skin = (r / c, g / c, b / c);
    }
    _under = front.copy();
    // A part of the sheets is in its own tone's skin: to this one's.
    ((double, double, double), (double, double, double)) tones(int part) => (
      RFaceArt.partSkin(part),
      look.skin == null ? skin : RFaceArt.swatch(look.skin!),
    );
    // A whole head has its own eyes, brows and mouth painted in: what
    // the skin is without them (where another's is laid, or an
    // expression's), each from the skin round it.
    RTile? plain;
    if (head != null) {
      plain = _plainSkin(front, skin);
      _irisOwn = _iris(front);
      _lipOwn = _lipColour(front);
      _noEyes = _zone(plain, const [(59.8, 73.5), (100.2, 73.5)], 18, 10);
      _noMouth = _zone(plain, const [(80, 121.5)], 23, 11.5);
      _noBrows = _zone(plain, const [(59.5, 60.5), (100.5, 60.5)], 21, 7);
    }
    final nose = look.part(look.nose);
    if (nose != null) {
      if (plain != null) {
        _over(_under, _zone(plain, const [(80, 100)], 15, 17));
      }
      _over(
        _under,
        _toned(
          RFaceArt.of(RFaceSheet.noses, nose),
          _under,
          allSkin: true,
          tones: tones(nose),
        ),
      );
    }
    _beard = _beardLayer(look.beard);
    if (look.moustache) _moustache = RFaceArt.of(RFaceSheet.moustache, 0);
    if (look.roots case final c?) {
      _beard = _rooted(_beard, c);
      if (_moustache case final t?) _moustache = _inColour(t, c);
    }
    // (What the expression parts are measured against: the skin with
    // nothing of the head's own in their place.)
    final clear = _under.copy();
    if (head != null) {
      _over(clear, _noEyes!);
      _over(clear, _noMouth!);
    }
    final eyes = look.part(look.eyes);
    if (eyes != null) {
      final t = RFaceArt.of(RFaceSheet.eyes, eyes);
      if (head != null) _over(_under, _noEyes!);
      _eyeTones = tones(eyes);
      _ownEyes = _toned(
        t,
        clear,
        tones: _eyeTones,
        weights: look.eyesMove ? _eyeSkin(t, _eyeTones!.$1) : null,
      );
      _irisOwn = _iris(t);
    } else {
      _ownEyes = RTile(_n, _n);
    }
    final lips = look.part(look.lips);
    if (lips != null) {
      if (head != null) _over(_under, _noMouth!);
      final t = RFaceArt.of(RFaceSheet.lips, lips);
      _ownLips = _lipsKept(
        t,
        _toned(t, clear, least: 0.55, tones: tones(lips)),
        clear,
        // (A man's are quiet, near his skin's own colour; the last ones
        // are drawn as quiet as that.)
        share: sex == RealisticSex.female
            ? 1
            : lips < RFaceArt.tones
            ? 0.5
            : 0,
      );
      _lipOwn = _lipColour(_ownLips);
    } else {
      _ownLips = RTile(_n, _n);
    }
    final brows = look.part(look.brows);
    if (brows != null) {
      if (head != null) {
        _over(_under, _noBrows!);
        _over(clear, _noBrows!);
      }
      _brows = _toned(
        RFaceArt.of(RFaceSheet.brows, brows),
        clear,
        allSkin: true,
        tones: tones(brows),
      );
    } else {
      // (A whole head's own brows: taken off its picture as a layer of
      // their own, what of the brows' place is not its plain skin, so
      // they are laid over any eyes and move as any brows do.)
      final t = RTile(_n, _n);
      final zone = _noBrows!;
      for (var i = 0; i < _n * _n; i++) {
        final m = zone.px[i * 4 + 3];
        if (m <= 0) continue;
        var d = 0.0;
        for (var c = 0; c < 3; c++) {
          d +=
              (front.px[i * 4 + c] - plain!.px[i * 4 + c]).abs() /
              (plain.px[i * 4 + c] + 0.05);
        }
        final a = rSmooth(0.12, 0.5, d) * rSmooth(0.0, 0.6, m);
        if (a <= 0) continue;
        t.px[i * 4] = front.px[i * 4];
        t.px[i * 4 + 1] = front.px[i * 4 + 1];
        t.px[i * 4 + 2] = front.px[i * 4 + 2];
        t.px[i * 4 + 3] = a;
      }
      _brows = t;
      _over(_under, zone);
      _over(clear, zone);
    }
    if (eyes != null && head != null) _noEyes = null;
    // A whole head's eyes lie in its own sockets' shade (deep under a
    // heavy brow, or open and light): the expression eyes are laid in
    // that same shade, so the face stays that person's with any eyes.
    if (head != null && _noEyes != null) {
      final lit = _blurred(front, 3), flat = _blurred(plain!, 3);
      final shade = Float32List(_n * _n)..fillRange(0, _n * _n, 1);
      final zone = _noEyes!;
      for (var i = 0; i < _n * _n; i++) {
        final z = zone.px[i * 4 + 3];
        if (z <= 0) continue;
        final k =
            (_lum(lit.px[i * 4], lit.px[i * 4 + 1], lit.px[i * 4 + 2]) /
                    (_lum(
                          flat.px[i * 4],
                          flat.px[i * 4 + 1],
                          flat.px[i * 4 + 2],
                        ) +
                        1e-3))
                .clamp(0.45, 1.1);
        shade[i] = 1 + (k - 1) * _socketShare * z;
        for (var c = 0; c < 3; c++) {
          zone.px[i * 4 + c] *= shade[i];
        }
      }
      _socket = shade;
    }
    if (lips != null && head != null) _noMouth = null;
    // The expression eyes are one person's: their skin is brought to
    // this face's (all sixteen by the same measure, taken on the eyes at
    // rest), their irises to its own eyes' colour.
    final lab = RFaceArt.of(_eyeSheet(false), 0);
    _clear = clear;
    _eyeEdge = _edge(lab, clear)!;
    final theirs = _iris(lab);
    _irisLab = _lum(theirs.$1, theirs.$2, theirs.$3);
  }

  // A bare face's skin, painted: one even skin in its tone all over
  // (no edge anywhere in it), the grain of the owner's skin tile [from]
  // in it (the dark lines of age by [RFaceLook.age]), and the head's
  // forms shaded softly: the brow and the sockets, the nose's sides,
  // the cheekbones and the hollows under them, the lips' fold, the
  // jaw; the cheeks, nose and chin a little warmer.
  RTile _painted(RTile from, bool behind) {
    final tone = RFaceArt.swatch(look.skin!);
    final soft = _blurred(_blurred(from, 3), 3);
    final age = look.age;
    final t = RTile(_n, _n);
    // The light on the head's own forms (its brow, sockets, nose, cheeks,
    // lips and chin as its mesh has them), from in front and above.
    final lit = Float64List(_n * _n);
    if (!behind) {
      final form = RForm.of(RealisticSex.male, look.shape);
      final f = form.f;
      double deep(double hx, double h) {
        final up = h >= 0.23;
        final a = up ? rTab(f.head, h, stride: 4) : rTab(f.jaw, h, stride: 3);
        final d = up
            ? rTab(f.head, h, stride: 4, col: 2)
            : rTab(f.jaw, h, stride: 3, col: 2);
        final e = (hx.abs() / a).clamp(0.0, 0.999);
        return d * math.pow(1 - math.pow(e, 2.3), 1 / 2.3) +
            form.faceForms(hx, h);
      }

      const e = 1.2 / RFaceMap.scale;
      for (var y = 0; y < _n; y++) {
        final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
        for (var x = 0; x < _n; x++) {
          final hx = (x + 0.5 - RFaceMap.midX) / RFaceMap.scale * _wide;
          final zx = (deep(hx + e, h) - deep(hx - e, h)) / (2 * e);
          final zy = (deep(hx, h + e) - deep(hx, h - e)) / (2 * e);
          final l = math.sqrt(zx * zx + zy * zy + 1);
          // (Half from straight in front, half from above.)
          final facing = 1 / l, above = (-zy * 0.6 + 0.8) / l;
          // (The folds: where the skin dips between its neighbours.)
          final dip =
              (deep(hx + 3 * e, h) +
                      deep(hx - 3 * e, h) +
                      deep(hx, h + 3 * e) +
                      deep(hx, h - 3 * e)) /
                  4 -
              deep(hx, h);
          lit[y * _n + x] =
              (0.4 + 0.24 * facing + 0.46 * above.clamp(0.0, 1.2)) *
              (1 - (dip * 12).clamp(-0.07, 0.2));
        }
      }
    }
    for (var y = 0; y < _n; y++) {
      final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
      for (var x = 0; x < _n; x++) {
        final hx = (x + 0.5 - RFaceMap.midX) / RFaceMap.scale;
        final ax = hx.abs();
        final o = (y * _n + x) * 4;
        // The grain: what the tile has finer than its broad colour.
        final edge = RFaceMap.turned(hx, h);
        var grain = 0.0;
        for (var c = 0; c < 3; c++) {
          grain += from.px[o + c] / math.max(soft.px[o + c], 0.02) - 1;
        }
        grain = (grain / 3).clamp(-0.2, 0.12);
        grain *= (grain < 0 ? 0.35 + 0.65 * age : 0.9) * (1 - edge);
        var k = 1 + grain;
        var warm = 0.0;
        // (Round the head's side and behind, one even light.)
        const even = 0.87;
        if (behind) {
          k *=
              even *
              (1 + 0.04 * rBell(h - 0.75, 0.2) - 0.08 * rSmooth(0.34, 0.08, h));
        } else {
          final side = math.max(
            rSmooth(0.62, 0.96, ax / RFaceMap.halfWidth(h)),
            rSmooth(0.84, 0.95, h),
          );
          k *= lit[y * _n + x] * (1 - side) + even * side;
          // The fold from the nose's wings (deeper with age).
          k *=
              1 -
              (0.02 + 0.07 * age) *
                  rBell(ax - 0.1 - (0.33 - h) * 0.3, 0.014) *
                  rSmooth(0.34, 0.3, h) *
                  rSmooth(0.17, 0.23, h);
          // (The jaw's shade.)
          k *= 1 - 0.08 * rSmooth(0.09, -0.01, h);
          warm =
              0.06 * rBell2(ax - 0.19, h - 0.36, 0.09, 0.07) +
              0.05 * rBell2(hx, h - 0.34, 0.05, 0.04) +
              0.03 * rBell2(hx, h - 0.07, 0.07, 0.04);
        }
        t.px[o] = (tone.$1 * k * (1 + 0.5 * warm)).clamp(0.0, 1.0);
        t.px[o + 1] = (tone.$2 * k * (1 - 0.5 * warm)).clamp(0.0, 1.0);
        t.px[o + 2] = (tone.$3 * k * (1 - 0.8 * warm)).clamp(0.0, 1.0);
        t.px[o + 3] = 1;
      }
    }
    return t;
  }

  // The skin of [t] without what is not skin in it (eyes, brows, lips,
  // nostrils): each place the skin round it, broadly.
  static RTile _plainSkin(RTile t, (double, double, double) skin) {
    final sl = _lum(skin.$1, skin.$2, skin.$3);
    final p = RTile(_n, _n);
    for (var i = 0; i < _n * _n; i++) {
      final r = t.px[i * 4], g = t.px[i * 4 + 1], b = t.px[i * 4 + 2];
      final l = _lum(r, g, b) / sl;
      final w =
          _skinness(r, g, b, skin) *
              rSmooth(0.62, 0.82, l) *
              rSmooth(1.5, 1.25, l) +
          1e-4;
      p.px[i * 4] = r * w;
      p.px[i * 4 + 1] = g * w;
      p.px[i * 4 + 2] = b * w;
      p.px[i * 4 + 3] = w;
    }
    final q = _blurred(_blurred(_blurred(p, 6), 6), 6);
    for (var i = 0; i < _n * _n; i++) {
      final w = q.px[i * 4 + 3];
      q.px[i * 4] /= w;
      q.px[i * 4 + 1] /= w;
      q.px[i * 4 + 2] /= w;
      q.px[i * 4 + 3] = 1;
    }
    return q;
  }

  // [plain] in the ovals about [at] (half as wide as [rx], as tall as
  // [ry]), soft at their rims; see-through elsewhere.
  static RTile _zone(
    RTile plain,
    List<(double, double)> at,
    double rx,
    double ry,
  ) {
    final t = RTile(_n, _n);
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        var a = 0.0;
        for (final (cx, cy) in at) {
          final dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry;
          a = math.max(a, rSmooth(1.2, 0.72, math.sqrt(dx * dx + dy * dy)));
        }
        if (a <= 0) continue;
        final o = (y * _n + x) * 4;
        t.px[o] = plain.px[o];
        t.px[o + 1] = plain.px[o + 1];
        t.px[o + 2] = plain.px[o + 2];
        t.px[o + 3] = a;
      }
    }
    return t;
  }

  // A whole head's side (and the one its ears are from), and the skin
  // in place of its own eyes, mouth and brows.
  RTile? _side, _earSide, _noEyes, _noMouth, _noBrows;
  late final RTile _clear;

  // How much of a whole head's own eye sockets' shade the expression
  // eyes are laid in, and that shade (a share of the skin's light at
  // each place; null: none, the face is not a whole head's own).
  static const _socketShare = 0.8;
  Float32List? _socket;

  late final ((double, double, double), (double, double, double)) _eyeEdge;

  // The tone the face's own eyes are drawn in, and the skin's.
  ((double, double, double), (double, double, double))? _eyeTones;

  // How much each place of the eyes [t], drawn in [ref]'s skin, is skin:
  // not the white of the eye, far greyer than any skin (a glance shows
  // much of it, and it must not take the skin's colour).
  static Float32List _eyeSkin(RTile t, (double, double, double) ref) {
    final out = Float32List(_n * _n);
    final rl = _lum(ref.$1, ref.$2, ref.$3);
    for (var i = 0; i < _n * _n; i++) {
      if (t.px[i * 4 + 3] <= 0) continue;
      final r = t.px[i * 4], g = t.px[i * 4 + 1], b = t.px[i * 4 + 2];
      final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
      out[i] =
          _skinness(r, g, b, ref) *
          rSmooth(0.3, 0.6, _lum(r, g, b) / rl) *
          // (Above its middle a light place is the lid's own shine.)
          (i ~/ _n < 71 ? 1 : rSmooth(0.3, 0.38, (hi - lo) / (hi + 1e-3)));
    }
    return out;
  }

  // The face's own eyes' picture of eyes [index], where they have one
  // (else null: the sheet's): at rest, glancing, winking, drowsy, shut
  // and on the way there. ([half]: halfway to them. A glance has no
  // halfway: eyes jump.)
  RTile? _movingEyes(int index, bool half) {
    final part = look.part(look.eyes)!;
    RTile m(int i) => RFaceArt.movingEyes(part, i);
    final rest = RFaceArt.of(RFaceSheet.eyes, part);
    switch (index) {
      case 0:
        return rest;
      case 3:
        // (The eye to the picture's right shuts, as on the sheet.)
        final t = rest.copy(), shut = m(half ? 1 : 3);
        for (var y = 0; y < _n; y++) {
          for (var o = (y * _n + _n ~/ 2) * 4; o < (y + 1) * _n * 4; o++) {
            t.px[o] = shut.px[o];
          }
        }
        return t;
      case 8 || 9 || 10 || 11:
        return m(const [7, 8, 5, 10][index - 8]);
      case 12:
        return m(half ? 1 : 3);
      case 13:
        return m(half ? 0 : 1);
      case 16 || 17 || 18 || 19:
        return m(const [4, 6, 9, 11][index - 16]);
      case 20 || 21 || 22:
        return half && index == 20 ? rest : m(index - 20 - (half ? 1 : 0));
    }
    return null;
  }

  RFaceSheet _eyeSheet(bool half) => sex == RealisticSex.male
      ? (half ? RFaceSheet.menEyesHalf : RFaceSheet.menEyes)
      : (half ? RFaceSheet.labEyesHalf : RFaceSheet.labEyes);

  /// Expression eyes [index] (of [realisticEyeNames]) on this face's
  /// skin, with its own eyes' colour.
  /// ([half]: halfway to them.)
  RTile eyes(
    int index, {
    bool half = false,
  }) => _eyes.putIfAbsent((index, half), () {
    final painted = look.iris?.painted;
    if (painted != null) return _creatureEyes(painted, index, half);
    final machine = look.iris?.machine;
    if (machine != null) return RFaceArt.robotEyes(machine, index);
    final own = look.eyesMove ? _movingEyes(index, half) : null;
    if (own != null) {
      return _toned(
        own,
        _clear,
        tones: _eyeTones,
        weights: _eyeSkin(own, _eyeTones!.$1),
      );
    }
    final src = RFaceArt.of(_eyeSheet(half), index);
    final t = _toned(src, _clear, edge: _eyeEdge);
    // (In the head's own sockets' shade: the skin and the lids wholly,
    // the white of the eye half, the iris not at all: its colour is
    // the head's own eyes', measured in that shade already.)
    final shade = _socket;
    if (shade != null) {
      for (var i = 0; i < _n * _n; i++) {
        if (shade[i] == 1 || t.px[i * 4 + 3] <= 0) continue;
        final r = src.px[i * 4], g = src.px[i * 4 + 1], b = src.px[i * 4 + 2];
        final sat = math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
        final white =
            rSmooth(0.42, 0.6, _lum(r, g, b)) * rSmooth(0.3, 0.14, sat);
        final k = 1 + (shade[i] - 1) * (1 - 0.5 * white);
        for (var c = 0; c < 3; c++) {
          t.px[i * 4 + c] *= k;
        }
      }
    }
    for (final (x0, x1) in const [(38, 80), (80, 122)]) {
      final (cx, cy) = _pupil(src, x0, x1);
      double white(int o) {
        final r = src.px[o], g = src.px[o + 1], b = src.px[o + 2];
        final sat = math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
        return rSmooth(0.42, 0.6, _lum(r, g, b)) * rSmooth(0.3, 0.14, sat);
      }

      // (A shut eye has no white beside the darkest of it, and no iris
      // to colour.)
      var whites = 0.0;
      for (var y = cy.floor() - 3; y <= cy.floor() + 3; y++) {
        for (var x = cx.floor() - 11; x <= cx.floor() + 11; x++) {
          if (x < x0 || x >= x1) continue;
          whites += white((y * _n + x) * 4);
        }
      }
      if (whites < 3) continue;
      if (look.iris != null) {
        _irisOn(t, src, x0, x1, cx, cy);
        continue;
      }
      for (var y = cy.floor() - 6; y <= cy.floor() + 6; y++) {
        for (var x = cx.floor() - 6; x <= cx.floor() + 6; x++) {
          if (x < x0 || x >= x1) continue;
          final o = (y * _n + x) * 4;
          if (src.px[o + 3] <= 0) continue;
          final d = math.sqrt(
            (x + 0.5 - cx) * (x + 0.5 - cx) + (y + 0.5 - cy) * (y + 0.5 - cy),
          );
          // (The iris: round the pupil, darker than the skin and the
          // white; its light and shade kept, its colour this face's.)
          final l = _lum(src.px[o], src.px[o + 1], src.px[o + 2]);
          final w =
              rSmooth(5.2, 3.6, d) * (1 - white(o)) * rSmooth(0.52, 0.38, l);
          if (w <= 0) continue;
          // (Round the pupil it is never darker than most of its own
          // colour: a blue or a green eye reads as one.)
          final k = math.max(
            (l / _irisLab).clamp(0.0, 2.2),
            0.75 * rSmooth(1.6, 2.4, d),
          );
          t.px[o] += ((_irisOwn.$1 * k).clamp(0.0, 1.0) - t.px[o]) * w;
          t.px[o + 1] += ((_irisOwn.$2 * k).clamp(0.0, 1.0) - t.px[o + 1]) * w;
          t.px[o + 2] += ((_irisOwn.$3 * k).clamp(0.0, 1.0) - t.px[o + 2]) * w;
        }
      }
    }
    return t;
  });

  /// Mouth [index] of [set] with this face's lips' colour.
  /// ([half]: halfway to it, an expression mouth of a man's.)
  RTile mouth(RMouthSet set, int index, {bool half = false}) {
    final teeth = look.teeth;
    if (teeth == null) return _plainMouth(set, index, half);
    // (No teeth show in a shut mouth: it is the face's own, as it is
    // held. An orc's tusks stand up from between its lips.)
    final shape = _creatureShape(set, index);
    if (shape != 0) return _creatureMouth(teeth.index, set, index, half);
    final own = _plainMouth(set, index, half);
    if (teeth != RTeeth.orc) return own;
    return _tusked.putIfAbsent((set, index, half), () {
      final t = own.copy();
      final (tusks, _) = RFaceArt.creatureMouth(
        teeth.index,
        sex == RealisticSex.female,
        4,
      );
      for (var i = 0; i < _n * _n; i++) {
        final a = tusks.px[i * 4 + 3];
        if (a <= 0) continue;
        // (The lips' tile is see-through round them.)
        final under = t.px[i * 4 + 3] * (1 - a), all = a + under;
        for (var c = 0; c < 3; c++) {
          t.px[i * 4 + c] =
              (tusks.px[i * 4 + c] * a + t.px[i * 4 + c] * under) / all;
        }
        t.px[i * 4 + 3] = all;
      }
      return t;
    });
  }

  final _tusked = <(RMouthSet, int, bool), RTile>{};

  // Which painted mouth mouth [index] of [set] is (0: shut).
  static int _creatureShape(RMouthSet set, int index) => switch (set) {
    RMouthSet.own => 0,
    RMouthSet.mouths => _creatureMouths[index],
    RMouthSet.en => _creatureSpeech[index],
    RMouthSet.ja => _creatureSpeech[_jaAsEn[index]],
  };

  RTile _plainMouth(RMouthSet set, int index, bool half) => set == RMouthSet.own
      ? _ownLips
      : _mouths.putIfAbsent((set, index, half), () {
          // (Each sheet's lips have their own colour: measured on its
          // shut mouth.)
          final tint = _lipTints.putIfAbsent(
            set,
            () => _lipTint(
              _lipColour(
                RFaceArt.of(set.sheetOf(sex)!, switch (set) {
                  RMouthSet.en => 1,
                  RMouthSet.ja => 6,
                  _ => 0,
                }),
              ),
            ),
          );
          final from =
              half && set == RMouthSet.mouths && RFaceParts.hasHalves(sex)
              ? (sex == RealisticSex.male
                    ? RFaceSheet.menMouthsHalf
                    : RFaceSheet.labMouthsHalf)
              : set.sheetOf(sex)!;
          final t = RFaceArt.of(from, index).copy();
          for (var i = 0; i < _n * _n; i++) {
            if (t.px[i * 4 + 3] <= 0) continue;
            final r = t.px[i * 4], g = t.px[i * 4 + 1], b = t.px[i * 4 + 2];
            final l = _lum(r, g, b);
            final sat =
                math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
            // (The teeth keep their own colour.)
            final w = 1 - rSmooth(0.36, 0.5, l) * rSmooth(0.3, 0.18, sat);
            t.px[i * 4] = (r * (1 + (tint.$1 - 1) * w)).clamp(0.0, 1.0);
            t.px[i * 4 + 1] = (g * (1 + (tint.$2 - 1) * w)).clamp(0.0, 1.0);
            t.px[i * 4 + 2] = (b * (1 + (tint.$3 - 1) * w)).clamp(0.0, 1.0);
          }
          return t;
        });

  // What brings lips of the colour [lab] to this face's own lips'.
  // ([painted]: the painted mouths' lips are brown, a man's: most of
  // the way to this face's hue, or a woman's red lips come out tan.)
  (double, double, double) _lipTint(
    (double, double, double) lab, {
    bool painted = false,
  }) {
    // (As light as its own lips, and half way to their hue: the
    // whole way turns a red lip grey on some.)
    var l =
        _lum(_lipOwn.$1, _lipOwn.$2, _lipOwn.$3) / _lum(lab.$1, lab.$2, lab.$3);
    // (A man's are thin and near the skin's own colour: as light
    // as his own they are lost in the skin, so most of the way
    // they keep the sheet's.)
    if (sex == RealisticSex.male && l > 1) {
      l = math.pow(l, 0.2).toDouble();
    }
    double k(double own, double theirs) =>
        (l *
                (painted
                    ? math.pow(own / theirs / l, 0.85)
                    : math.sqrt(own / theirs / l)))
            .clamp(0.25, 1.8);
    return (
      k(_lipOwn.$1, lab.$1),
      k(_lipOwn.$2, lab.$2),
      k(_lipOwn.$3, lab.$3),
    );
  }

  // ---- the painted creature eyes and mouths

  // How each of the 16 eyes holds a painted pair (the picture's left
  // eye, its right): 0 at rest, 1 angry, 2 wide, 3 shut, 4 the lids
  // half shut.
  static const _creatureEyeStates = <(int, int)>[
    (0, 0), (4, 4), (3, 3), (0, 3), (1, 1), (0, 0), (2, 2), (2, 2), //
    (0, 0), (0, 0), (0, 0), (0, 0), (3, 3), (4, 4), (1, 0), (3, 3),
  ];

  // Which painted mouth (0 shut, 1 grin, 2 gritted, 3 open) each of
  // the 16 expression mouths is, and each English speech mouth.
  static const _creatureMouths = [
    0, 0, 1, 1, 0, 2, 3, 3, 0, 3, 0, 2, 0, 2, 3, 3, //
  ];
  static const _creatureSpeech = [
    0, 0, 2, 2, 2, 2, 2, 2, 2, 2, 3, 1, 1, 3, 3, 0, //
  ];

  final _creatureEyeTiles = <(int, int), RTile>{};
  final _creatureMouthTiles = <(int, bool), RTile>{};

  // Painted eyes [kind] as eyes [index] of the sixteen ([half]: halfway
  // there from rest).
  RTile _creatureEyes(int kind, int index, bool half) {
    final (l, r) = _creatureEyeStates[index];
    if (!half) return _creatureEyesHeld(kind, l, r);
    // (Halfway to shut: the lids half shut. Halfway to any other: the
    // two pictures, half of each.)
    int mid(int s) => s == 3 ? 4 : s;
    final rest = _creatureEyesHeld(kind, 0, 0);
    final t = _creatureEyesHeld(kind, mid(l), mid(r)).copy();
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        final s = x < _n ~/ 2 ? l : r;
        if (s == 0 || s == 3) continue;
        final o = (y * _n + x) * 4;
        // (Each by how much of it is there.)
        final a = t.px[o + 3], b = rest.px[o + 3];
        if (a + b <= 0) continue;
        for (var c = 0; c < 3; c++) {
          t.px[o + c] = (t.px[o + c] * a + rest.px[o + c] * b) / (a + b);
        }
        t.px[o + 3] = (a + b) / 2;
      }
    }
    return t;
  }

  // Painted eyes [kind], the picture's left eye held as [l] and its
  // right as [r], on this face: their skin brought to its own where
  // they lie (they fade into it), in the head's own sockets' shade.
  RTile _creatureEyesHeld(
    int kind,
    int l,
    int r,
  ) => _creatureEyeTiles.putIfAbsent((l, r), () {
    final (src, what) = RFaceArt.creatureEyes(
      kind,
      sex == RealisticSex.female,
      l,
      r,
    );
    final skinIn = Float32List(_n * _n);
    for (var i = 0; i < _n * _n; i++) {
      skinIn[i] = what.px[i * 4];
    }
    final t = _toned(
      src,
      _clear,
      tones: (
        RFaceArt.creatureSkin,
        look.skin == null ? skin : RFaceArt.swatch(look.skin!),
      ),
      weights: skinIn,
    );
    // (The skin and the lids wholly in the shade, the white of the
    // eye and the metal half, the iris not at all.)
    final shade = _socket;
    if (shade != null) {
      for (var i = 0; i < _n * _n; i++) {
        if (shade[i] == 1 || t.px[i * 4 + 3] <= 0) continue;
        final k =
            1 +
            (shade[i] - 1) *
                (skinIn[i] + (1 - skinIn[i]) * 0.5 * (1 - what.px[i * 4 + 1]));
        for (var c = 0; c < 3; c++) {
          t.px[i * 4 + c] *= k;
        }
      }
    }
    // The titanium implant's other eye is the face's own: its
    // iris the face's own eyes' colour. A cat's or a serpent's
    // iris keeps its painted colour, or takes the colour of the
    // eyes chosen for the face (as bright as it is painted).
    if (kind == 3 || (kind < 2 && look.eyes != null)) {
      var c = _irisOwn;
      var lab = _creatureIrisLight;
      if (kind < 2) {
        final m = _lum(c.$1, c.$2, c.$3) + 1e-3;
        double strong(double v) => (1 + (v / m - 1) * 1.6).clamp(0.03, 3.0);
        c = (strong(c.$1), strong(c.$2), strong(c.$3));
        lab = _lum(c.$1, c.$2, c.$3);
      }
      for (var i = 0; i < _n * _n; i++) {
        final w = what.px[i * 4 + 1];
        if (w <= 0) continue;
        final k =
            _lum(src.px[i * 4], src.px[i * 4 + 1], src.px[i * 4 + 2]) / lab;
        t.px[i * 4] += ((c.$1 * k).clamp(0.0, 1.0) - t.px[i * 4]) * w;
        t.px[i * 4 + 1] += ((c.$2 * k).clamp(0.0, 1.0) - t.px[i * 4 + 1]) * w;
        t.px[i * 4 + 2] += ((c.$3 * k).clamp(0.0, 1.0) - t.px[i * 4 + 2]) * w;
      }
    }
    return t;
  });

  // How light the titanium implant's other eye's iris is painted (at
  // rest): this face's own iris is as light where that one is.
  static final double _creatureIrisLight = () {
    final (src, what) = RFaceArt.creatureEyes(3, false, 0, 0);
    var v = 0.0, n = 0.0;
    for (var i = 0; i < _n * _n; i++) {
      final w = what.px[i * 4 + 1];
      v += _lum(src.px[i * 4], src.px[i * 4 + 1], src.px[i * 4 + 2]) * w;
      n += w;
    }
    return v / n;
  }();

  // The painted mouth of [kind] that mouth [index] of [set] is, its
  // lips this face's own colour ([half]: halfway open to it).
  RTile _creatureMouth(int kind, RMouthSet set, int index, bool half) {
    final shape = _creatureShape(set, index);
    final halfway = half && set == RMouthSet.mouths;
    return _creatureMouthTiles.putIfAbsent((shape, halfway), () {
      if (halfway) {
        // (Halfway to a mouth: that mouth, not so far open. The line
        // between the lips stays where it is.)
        final full = _creatureMouth(kind, set, index, false);
        final t = RTile(_n, _n);
        const line = 121.0, part = 0.62;
        for (var y = 100; y < 148; y++) {
          for (var x = 44; x < 116; x++) {
            full.sample(x + 0.5, line + (y + 0.5 - line) / part, _s);
            final o = (y * _n + x) * 4;
            for (var c = 0; c < 4; c++) {
              t.px[o + c] = _s[c];
            }
          }
        }
        return t;
      }
      final woman = sex == RealisticSex.female;
      final (t, what) = RFaceArt.creatureMouth(kind, woman, shape);
      // (Each picture's lips have their own colour, a grin's redder
      // than a shut mouth's: measured on its own, each comes to this
      // face's lips' colour.)
      var lr = 0.0, lg = 0.0, lb = 0.0, ln = 0.0, mean = 0.0, all = 0.0;
      for (var pass = 0; pass < 2; pass++) {
        for (var i = 0; i < _n * _n; i++) {
          if (t.px[i * 4 + 3] < 0.9 || what.px[i * 4] < 0.9) continue;
          final l = _lum(t.px[i * 4], t.px[i * 4 + 1], t.px[i * 4 + 2]);
          if (pass == 0) {
            mean += l;
            all++;
          } else if (l >= 0.8 * mean) {
            // (Not the dark at their edges.)
            lr += t.px[i * 4];
            lg += t.px[i * 4 + 1];
            lb += t.px[i * 4 + 2];
            ln++;
          }
        }
        if (all == 0) break;
        if (pass == 0) mean /= all;
      }
      final tint = _lipTint(
        ln < 12
            ? _lipColour(RFaceArt.creatureMouth(kind, woman, 0).$1)
            : (lr / ln, lg / ln, lb / ln),
        painted: true,
      );
      for (var i = 0; i < _n * _n; i++) {
        if (t.px[i * 4 + 3] <= 0) continue;
        // (The teeth and the tongue keep their own colour.)
        final w = what.px[i * 4];
        t.px[i * 4] = (t.px[i * 4] * (1 + (tint.$1 - 1) * w)).clamp(0.0, 1.0);
        t.px[i * 4 + 1] = (t.px[i * 4 + 1] * (1 + (tint.$2 - 1) * w)).clamp(
          0.0,
          1.0,
        );
        t.px[i * 4 + 2] = (t.px[i * 4 + 2] * (1 + (tint.$3 - 1) * w)).clamp(
          0.0,
          1.0,
        );
      }
      return t;
    });
  }

  // The English speech mouth nearest each Japanese one: the painted
  // mouths are told by the English ones.
  static const _jaAsEn = [
    0, 10, 12, 15, 11, 14, 1, 5, 8, 6, 7, 4, 2, 15, 12, 5, //
  ];

  // ---- the layers

  // The brows as [r] (the character's right: the picture's left) and
  // [l] hold them: raised, turned, arched.
  void _browsOn(RTile on, BrowState r, BrowState l) {
    final s = Float64List(4);
    for (var y = 36; y < 84; y++) {
      for (var x = 30; x < 130; x++) {
        final b = x < 80 ? r : l;
        // (0 at the brow's inner end, 1 at its tail.)
        final e = (((x + 0.5 - 80).abs() - 6) / 36).clamp(0.0, 1.0);
        final up =
            2.0 * b.raise -
            2.4 * b.tilt * (1 - e) * (1 - e) +
            0.7 * b.tilt * e +
            1.6 * b.arch * math.sin(e * math.pi);

        _brows.sample(x + 0.5, y + 0.5 + up, s);
        final a = s[3];
        if (a <= 0) continue;
        final o = (y * _n + x) * 4;
        on.px[o] += (s[0] - on.px[o]) * a;
        on.px[o + 1] += (s[1] - on.px[o + 1]) * a;
        on.px[o + 2] += (s[2] - on.px[o + 2]) * a;
      }
    }
  }

  void _eyesOn(RTile on, RFaceParts p) {
    // (With a fantasy iris the eyes at rest are the sheet's too, the ones
    // its expressions move from: a head's own are too small and dark.)
    final own = look.iris == null ? -1 : 0;
    final eyeR = math.max(p.eyeR, own), eyeL = math.max(p.eyeL, own);
    RTile tile(int i) => i < 0 ? _ownEyes : eyes(i, half: p.eyesHalf);
    final r = tile(eyeR), l = tile(eyeL);
    final none = _noEyes;
    for (var y = 50; y < 96; y++) {
      for (var x = 30; x < 130; x++) {
        final t = x < 80 ? r : l;
        final s = (y * _n + x) * 4;
        // (A whole head's own eye goes first.)
        if (none != null && (x < 80 ? eyeR : eyeL) >= 0) {
          final a = none.px[s + 3];
          if (a > 0) {
            on.px[s] += (none.px[s] - on.px[s]) * a;
            on.px[s + 1] += (none.px[s + 1] - on.px[s + 1]) * a;
            on.px[s + 2] += (none.px[s + 2] - on.px[s + 2]) * a;
          }
        }
        final a = t.px[s + 3];
        if (a <= 0) continue;
        on.px[s] += (t.px[s] - on.px[s]) * a;
        on.px[s + 1] += (t.px[s + 1] - on.px[s + 1]) * a;
        on.px[s + 2] += (t.px[s + 2] - on.px[s + 2]) * a;
      }
    }
  }

  void _marks(RTile on, RFaceParts p) {
    if (p.blush <= 0 && p.tears <= 0 && p.sweat <= 0 && p.shade <= 0) return;
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        final o = (y * _n + x) * 4;
        final ax = (x + 0.5 - 80).abs(), fy = y + 0.5;
        var r = on.px[o], g = on.px[o + 1], b = on.px[o + 2];
        if (p.blush > 0) {
          // A warm flush on the cheeks (3: across the nose too).
          var w = math.exp(
            -((ax - 25) * (ax - 25) / 190 + (fy - 97) * (fy - 97) / 90),
          );
          if (p.blush >= 3) {
            w = math.max(
              w,
              math.exp(-(fy - 95) * (fy - 95) / 40) * rSmooth(30, 20, ax),
            );
          }
          w *= 0.09 * p.blush.clamp(0, 2.4);
          g *= 1 - 0.5 * w;
          b *= 1 - 0.42 * w;
          r = r + (1 - r) * 0.2 * w;
        }
        if (p.shade > 0) {
          // Shade over the eyes and brow.
          final w = 0.045 * p.shade * rSmooth(96, 60, fy);
          r *= 1 - w;
          g *= 1 - w;
          b *= 1 - w * 0.85;
        }
        if (p.tears > 0) {
          // A tear from each eye's outer part, down the cheek.
          // (Wet skin: a little lighter, a glint at its end.)
          final len = p.tears >= 3 ? 40.0 : (p.tears >= 2 ? 24.0 : 7.0);
          final dx = ax - 23 - (fy - 84) * 0.06;
          final w =
              rSmooth(1.3, 0.4, dx.abs()) *
              rSmooth(82, 84.5, fy) *
              rSmooth(84 + len + 2, 84 + len, fy);
          final drop = rSmooth(
            1,
            0.4,
            dx * dx / 2.2 + (fy - 84 - len) * (fy - 84 - len) / 4,
          );
          final k = 0.2 * w + 0.5 * drop;
          r += (0.96 - r) * k;
          g += (0.97 - g) * k;
          b += (1.0 - b) * k;
        }
        if (p.sweat > 0) {
          // A bead at the temple (2: one at each).
          for (final cx in p.sweat >= 2 ? const [115.0, 45.0] : const [115.0]) {
            final dx = x + 0.5 - cx, dy = fy - 54;
            final w = rSmooth(1, 0.55, dx * dx / 5 + dy * dy / 14) * 0.6;
            r += (0.9 - r) * w;
            g += (0.95 - g) * w;
            b += (1.0 - b) * w;
          }
        }
        on.px[o] = r.clamp(0.0, 1.0);
        on.px[o + 1] = g.clamp(0.0, 1.0);
        on.px[o + 2] = b.clamp(0.0, 1.0);
      }
    }
  }

  /// How much of a place of the face is hair painted on it (a moustache, a
  /// beard or its roots), 0-1. With its colour there ([r], [g], [b], 0-255):
  /// only where that is the hair's, not lips or teeth drawn over it.
  double hairAt(int x, int y, [int? r, int? g, int? b]) {
    final i = (y * _n + x) * 4;
    final over = _moustache?.px[i + 3] ?? 0;
    final t = _beard;
    var under = t?.px[i + 3] ?? 0;
    if (t != null && under > 0 && r != null && g != null && b != null) {
      final off =
          (r / 255 - t.px[i]).abs() +
          (g / 255 - t.px[i + 1]).abs() +
          (b / 255 - t.px[i + 2]).abs();
      under *= rSmooth(0.35, 0.12, off);
    }
    return math.max(over, under);
  }

  RTile _compose(RFaceParts p) {
    final t = _under.copy();
    final set = p.mouthSet;
    if (set != RMouthSet.own && _noMouth != null) {
      _over(t, _noMouth!);
    }
    _over(t, mouth(set, p.mouth, half: p.mouthHalf), flip: p.mouthFlip);
    if (_beard != null) _beardOn(t);
    if (_moustache != null) _over(t, _moustache!);
    _eyesOn(t, p);
    _marks(t, p);
    _browsOn(t, p.browR, p.browL);
    return t;
  }

  static Uint8List _bytes(RTile t) {
    final out = Uint8List(t.w * t.h * 4);
    for (var i = 0; i < out.length; i++) {
      out[i] = (t.px[i] * 255).round().clamp(0, 255);
    }
    return out;
  }

  /// The face's picture showing [parts] (RGBA, [size] square, the whole
  /// front of the head; kept: not to be written on).
  Uint8List picture(RFaceParts parts) =>
      _pictures.putIfAbsent(parts.key, () => _bytes(_compose(parts)));

  /// The face's picture showing [state]: the nearest tiles to it.
  Uint8List paint(FaceState state) =>
      picture(RFaceParts.of(state, moves: look.eyesMove));

  // ---- the layers on their own (for a game that lays them itself)

  /// The face with no eyes, mouth or brows on it (the bare face, the
  /// nose, the beard): what the layers go over.
  Uint8List get bare {
    final shade = _socket, beard = _beard;
    if (shade == null && beard == null) return _bytes(_clear);
    final t = _clear.copy();
    if (shade != null) {
      // (The eyes' place in the sockets' own shade, as the eyes are.)
      for (var i = 0; i < _n * _n; i++) {
        for (var c = 0; c < 3; c++) {
          t.px[i * 4 + c] *= shade[i];
        }
      }
    }
    // (The beard is under the mouth's tiles: lips and teeth go over it.)
    if (beard != null) _over(t, beard);
    return _bytes(t);
  }

  /// The brows at rest, on their own (see-through round them).
  Uint8List get browsLayer => _bytes(_brows);

  /// The glasses' own picture (see-through round the wire): what the
  /// glasses' mesh is drawn with.
  static Uint8List get glassesPicture {
    const k = glassesSize ~/ _n;
    final src = RFaceArt.of(RFaceSheet.glasses, 0);
    // (The wire's colour all over, so its edge never blurs to another.)
    var r = 0.0, g = 0.0, b = 0.0, n = 0.0;
    for (var i = 0; i < _n * _n; i++) {
      final a = src.px[i * 4 + 3];
      r += src.px[i * 4] * a;
      g += src.px[i * 4 + 1] * a;
      b += src.px[i * 4 + 2] * a;
      n += a;
    }
    final out = Uint8List(glassesSize * glassesSize * 4);
    final s = Float64List(4);
    for (var y = 0; y < glassesSize; y++) {
      for (var x = 0; x < glassesSize; x++) {
        src.sample((x + 0.5) / k, (y + 0.5) / k, s);
        final o = (y * glassesSize + x) * 4;
        out[o] = (r / n * 200).round();
        out[o + 1] = (g / n * 200).round();
        out[o + 2] = (b / n * 205).round();
        out[o + 3] = (s[3] * 255).round().clamp(0, 255);
      }
    }
    return out;
  }

  /// The side of [glassesPicture].
  static const glassesSize = _n * 4;

  /// What goes over everything (the moustache), or null. (A beard is
  /// in [bare]: the mouth's tiles go over it.)
  Uint8List? get overLayer {
    if (_moustache == null) return null;
    final t = RTile(_n, _n);
    for (final l in [_moustache]) {
      if (l == null) continue;
      for (var i = 0; i < _n * _n; i++) {
        final a = l.px[i * 4 + 3], b = t.px[i * 4 + 3];
        final out = a + b * (1 - a);
        if (out <= 0) continue;
        for (var c = 0; c < 3; c++) {
          t.px[i * 4 + c] =
              (l.px[i * 4 + c] * a + t.px[i * 4 + c] * b * (1 - a)) / out;
        }
        t.px[i * 4 + 3] = out;
      }
    }
    return _bytes(t);
  }

  /// A sheet of 16 tiles (4 x 4, each [size] square, see-through round
  /// the parts) in this face's own colours: the eyes
  /// ([realisticEyeNames]) or one of the mouth sets.
  /// ([half]: halfway to them, for a man. [more]: the eyes beside the
  /// 16, [realisticEyeMoves], the tiles after them empty.)
  Uint8List atlas({RMouthSet? mouths, bool half = false, bool more = false}) {
    final out = Uint8List(_n * 4 * _n * 4 * 4);
    for (var k = 0; k < (more ? realisticEyeMoves.length : 16); k++) {
      final t = mouths == null
          ? eyes(more ? k + 16 : k, half: half)
          : mouth(mouths, k, half: half);
      final x0 = k % 4 * _n, y0 = k ~/ 4 * _n;
      for (var y = 0; y < _n; y++) {
        for (var x = 0; x < _n; x++) {
          final s = (y * _n + x) * 4, o = ((y0 + y) * _n * 4 + x0 + x) * 4;
          for (var c = 0; c < 4; c++) {
            out[o + c] = (t.px[s + c] * 255).round().clamp(0, 255);
          }
        }
      }
    }
    return out;
  }

  // ---- the head's skin round the face

  final _s = Float64List(4), _s2 = Float64List(4);

  // A beard style's layer (see-through round it): short, trimmed hair
  // in the moustache tile's own colour (so the two are one growth),
  // dense in its middle and thinning to skin at its edge. All of it is
  // on the face's front (nothing of it goes round the jaw), so it is
  // painted flat and needs no piece of its own.
  static RTile? _beardLayer(RBeard style) {
    if (style == RBeard.none) return null;
    final src = RFaceArt.of(RFaceSheet.moustache, 0);
    var mr = 0.0, mg = 0.0, mb = 0.0, mw = 0.0;
    for (var i = 0; i < _n * _n; i++) {
      final a = src.px[i * 4 + 3];
      if (a < 0.6) continue;
      mr += src.px[i * 4] * a;
      mg += src.px[i * 4 + 1] * a;
      mb += src.px[i * 4 + 2] * a;
      mw += a;
    }
    mr /= mw;
    mg /= mw;
    mb /= mw;
    final t = RTile(_n, _n);
    for (var y = 112; y < _n; y++) {
      for (var x = 48; x < 112; x++) {
        final px = x + 0.5, py = y + 0.5;
        final dx = (px - 80).abs();
        // The patch under the lip.
        final big = style == RBeard.soulPatch;
        final ex = dx / (big ? 7.0 : 5.0);
        final ey = (py - (big ? 134.5 : 133.0)) / (big ? 6.4 : 4.0);
        var a = rSmooth(1.15, 0.5, math.sqrt(ex * ex + ey * ey));
        if (!big) {
          // The chin's pad: round its top, to under the chin.
          final half = 14.0 - 2.0 * rSmooth(140, 131, py);
          final top = 131.0 + 4.0 * (dx / half) * (dx / half);
          final pad =
              rSmooth(half + 1.6, half - 2.2, dx) *
              rSmooth(top - 1.5, top + 2.5, py) *
              rSmooth(_n - 2.0, _n - 7.0, py);
          a = math.max(a, pad);
        }
        if (style == RBeard.circle) {
          // Up each side of the mouth, to where a moustache ends.
          final rx = dx / 21.5, ry = (py - 123.5) / 17.5;
          final strip =
              rSmooth(0.3, 0.1, (math.sqrt(rx * rx + ry * ry) - 1).abs()) *
              rSmooth(117.0, 121.5, py);
          a = math.max(a, strip);
        }
        if (a <= 0) continue;
        // (Its edge is hair, not a line: thin there, and uneven.)
        final hairs = _vnoise(px * 1.7, py * 0.55);
        a = (a * (1.25 - 0.55 * hairs) * 0.94).clamp(0.0, 0.94);
        if (a <= 0.01) continue;
        // (Short hairs: lighter and darker along their run.)
        final k = 0.78 + 0.42 * _vnoise(px * 2.3 + 40, py * 0.7 + 9);
        final o = (y * _n + x) * 4;
        t.px[o] = (mr * k).clamp(0.0, 1.0);
        t.px[o + 1] = (mg * k).clamp(0.0, 1.0);
        t.px[o + 2] = (mb * k).clamp(0.0, 1.0);
        t.px[o + 3] = a;
      }
    }
    return t;
  }

  // [t]'s hair in the colour [c], its own light and dark kept.
  static RTile _inColour(RTile t, int c) {
    final out = t.copy();
    double of(int o) => 0.3 * t.px[o] + 0.59 * t.px[o + 1] + 0.11 * t.px[o + 2];
    var sum = 0.0, w = 0.0;
    for (var i = 0; i < t.w * t.h * 4; i += 4) {
      sum += of(i) * t.px[i + 3];
      w += t.px[i + 3];
    }
    final mean = math.max(0.01, sum / math.max(0.01, w));
    for (var i = 0; i < t.w * t.h * 4; i += 4) {
      // (A pale one is not blown out: its light is drawn in.)
      final k = 0.74 * math.pow(of(i) / mean, 0.6);
      for (var ch = 0; ch < 3; ch++) {
        out.px[i + ch] = ((c >> (16 - 8 * ch) & 255) / 255 * k).clamp(0.0, 1.0);
      }
    }
    return out;
  }

  // The roots, in the colour [c], of a beard that is a piece of its own,
  // where the mouth moves: under the lip and beside it, up to where a
  // moustache ends (round that the head's own picture has them). [on]: a
  // painted beard under them.
  static RTile _rooted(RTile? on, int c) {
    final t = on == null ? RTile(_n, _n) : _inColour(on, c);
    for (var y = 108; y < _n; y++) {
      for (var x = 48; x < 112; x++) {
        final px = x + 0.5, py = y + 0.5;
        final hx = (px - RFaceMap.midX).abs() / RFaceMap.scale;
        final h = (RFaceMap.chinY - py) / RFaceMap.scale;
        final hairs = _vnoise(px * 1.7, py * 0.55);
        final top = rTab(const [
          0, 0.165, 0.03, 0.155, 0.055, 0.12, 0.11, 0.12, 0.14, 0.16, //
          0.165, 0.235, 0.2, 0.25,
        ], hx);
        final a =
            rSmooth(top + 0.02, top - 0.02, h + 0.025 * (hairs - 0.5)) *
            rSmooth(0.195, 0.17, hx) *
            0.92;
        final o = (y * _n + x) * 4;
        if (a <= math.max(0.01, t.px[o + 3])) continue;
        final k = 0.62 + 0.45 * _vnoise(px * 2.3 + 40, py * 0.7 + 9);
        for (var ch = 0; ch < 3; ch++) {
          t.px[o + ch] = (c >> (16 - 8 * ch) & 255) / 255 * k;
        }
        t.px[o + 3] = a;
      }
    }
    return t;
  }

  // The beard on [on] (a face with its mouth already on it): not over
  // the lips, the teeth or an open mouth (what there is not the plain
  // skin).
  void _beardOn(RTile on) {
    final b = _beard!;
    // (A place inside the mouth is mouth whatever its colour: a tongue
    // or a lip near the skin's own has no hairs on it.)
    final mouth = RTile(_n, _n);
    for (var y = 100; y < _n; y++) {
      for (var x = 40; x < _n - 40; x++) {
        final o = (y * _n + x) * 4;
        var d = 0.0;
        for (var c = 0; c < 3; c++) {
          d +=
              (on.px[o + c] - _clear.px[o + c]).abs() /
              (_clear.px[o + c] + 0.05);
        }
        mouth.px[o + 3] = rSmooth(0.25, 0.55, d);
      }
    }
    final round = _blurred(mouth, 2);
    for (var i = 0; i < _n * _n; i++) {
      var a = b.px[i * 4 + 3];
      if (a <= 0) continue;
      a *=
          1 -
          math.max(mouth.px[i * 4 + 3], rSmooth(0.4, 0.6, round.px[i * 4 + 3]));
      if (a <= 0) continue;
      for (var c = 0; c < 3; c++) {
        on.px[i * 4 + c] += (b.px[i * 4 + c] - on.px[i * 4 + c]) * a;
      }
    }
  }

  static double _vhash(int x, int y) {
    var n = (x * 374761393 + y * 668265263) & 0x7fffffff;
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
    n ^= n >> 16;
    return (n & 0xffff) / 65535.0;
  }

  static double _vnoise(double x, double y) {
    final xi = x.floor(), yi = y.floor();
    var fx = x - xi, fy = y - yi;
    fx = fx * fx * (3 - 2 * fx);
    fy = fy * fy * (3 - 2 * fy);
    final a = _vhash(xi, yi), b = _vhash(xi + 1, yi);
    final c = _vhash(xi, yi + 1), d = _vhash(xi + 1, yi + 1);
    return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy;
  }

  /// Where round the head (degrees from the front) a whole head's side
  /// picture begins to take over from its front: where the face's own
  /// piece of the mesh ends.
  static const sideFrom = 52.0;

  static final _sideCos = math.cos(RFaceArt.sideTurn * math.pi / 180);
  static final _sideSin = math.sin(RFaceArt.sideTurn * math.pi / 180);

  /// The column of a side tile a place on the head is in.
  static double sideColumn(double hx, double hz, double deep) =>
      RFaceArt.sideX +
      RFaceMap.scale * (hz * _sideCos - hx.abs() * _sideSin) / deep;

  // A whole head's front picture takes its side's own picture as its
  // skin turns away to the side (each place where the side's picture
  // has it, by the head's own round), over a broad band: the two are
  // one skin with no line between them, and the front's shade at its
  // rim (seen edge on from the side) is gone.
  void _sideOnFront() {
    final side = _side!;
    // First the two are brought to one colour where they overlap (the
    // cheek and temple, seen in both): the side's whole picture to the
    // front's there.
    final sums = Float64List(6);
    for (var pass = 0; pass < 2; pass++) {
      if (pass == 1) {
        final k = [
          for (var c = 0; c < 3; c++)
            (sums[c] / math.max(sums[c + 3], 1e-6)).clamp(0.85, 1.18),
        ];
        for (final t in {side, _earSide!}) {
          for (var i = 0; i < _n * _n; i++) {
            for (var c = 0; c < 3; c++) {
              t.px[i * 4 + c] = (t.px[i * 4 + c] * k[c]).clamp(0.0, 1.0);
            }
          }
        }
      }
      _sideOver(side, pass == 0 ? sums : null);
    }
  }

  void _sideOver(RTile side, Float64List? sums) {
    final light = _form.light;
    for (var y = 0; y < _n; y++) {
      final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
      final up = rSmooth(0.95, 0.86, h) * rSmooth(0.0, 0.06, h);
      if (up <= 0) continue;
      for (var x = 0; x < _n; x++) {
        // (Where on the head's own skin this texel is.)
        final hx = (x + 0.5 - RFaceMap.midX) / RFaceMap.scale * _wide;
        final deg = light.degAt(hx, h);
        final w = rSmooth(30, 62, deg) * up;
        if (w <= 0) continue;
        final hz = _form.headShare(deg, h).$2;
        side.sample(sideColumn(hx, hz, _deep), y + 0.5, _s);
        final o = (y * _n + x) * 4;
        if (sums != null) {
          if (deg > 38 && deg < 60 && h > 0.12 && h < 0.8) {
            for (var c = 0; c < 3; c++) {
              sums[c] += front.px[o + c];
              sums[c + 3] += _s[c];
            }
          }
          continue;
        }
        for (var c = 0; c < 3; c++) {
          front.px[o + c] += (_s[c] - front.px[o + c]) * w;
        }
      }
    }
  }

  // A picture's own painted light taken out of it: each texel against
  // the broad colour of the skin round it (the eyes, brows and lips not
  // counted as skin), in the one skin colour [tone]. [keep]: how much of
  // the picture's own shading stays in the middle of the face (the
  // forms of its features). Its detail is brought to as strong as
  // [match] (another picture's, returned by this). Returns how strong
  // its detail is.
  double _unlit(
    RTile t,
    (double, double, double) tone, {
    double keep = 0,
    double? match,
  }) {
    const r = 11;
    // (Only the picture's own skin is measured: past its outline there
    // is none. Near the outline, where a picture's shade falls off
    // fast, the skin round a texel is a closer round.)
    final inside = _inside;
    final rim = RTile(_n, _n);
    for (var i = 0; i < _n * _n; i++) {
      rim.px[i * 4] = inside[i].toDouble();
    }
    final deep = _blurred(_blurred(rim, 7), 7);
    final rough = _blurred(_blurred(t, r), r);
    // (What is skin: near its neighbourhood's own colour.)
    final w = RTile(_n, _n);
    for (var i = 0; i < _n * _n; i++) {
      final o = i * 4;
      final l =
          _lum(t.px[o], t.px[o + 1], t.px[o + 2]) /
          math.max(_lum(rough.px[o], rough.px[o + 1], rough.px[o + 2]), 0.02);
      final a =
          (rSmooth(0.74, 0.9, l) * rSmooth(1.4, 1.2, l) + 1e-3) *
          (inside[i] == 1 ? 1 : 1e-4);
      w.px[o] = t.px[o] * a;
      w.px[o + 1] = t.px[o + 1] * a;
      w.px[o + 2] = t.px[o + 2] * a;
      w.px[o + 3] = a;
    }
    final broad = _blurred(_blurred(w, r), r);
    final near = _blurred(_blurred(w, 4), 4);
    for (var i = 0; i < _n * _n; i++) {
      final e = rSmooth(0.93, 0.62, deep.px[i * 4]);
      if (e <= 0) continue;
      final o = i * 4;
      final a = broad.px[o + 3], b = near.px[o + 3];
      for (var ch = 0; ch < 3; ch++) {
        final v = broad.px[o + ch] / a;
        broad.px[o + ch] = (v + (near.px[o + ch] / b - v) * e) * a;
      }
    }
    // (The picture's light on the cheeks: what its shading is against.)
    var even = 0.0, n = 0;
    for (var y = 70; y < 112; y++) {
      for (var x = 50; x < 110; x++) {
        final o = (y * _n + x) * 4;
        even +=
            _lum(broad.px[o], broad.px[o + 1], broad.px[o + 2]) /
            broad.px[o + 3];
        n++;
      }
    }
    even /= n;
    var sum = 0.0, sq = 0.0, c = 0;
    final d = Float64List(_n * _n * 3);
    for (var y = 0; y < _n; y++) {
      final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
      for (var x = 0; x < _n; x++) {
        final i = y * _n + x, o = i * 4;
        final hx = (x + 0.5 - RFaceMap.midX) / RFaceMap.scale;
        // (In the face's middle a part of the picture's own shading
        // stays: the forms of its features.)
        final mid = keep * rBell2(hx, h - 0.4, 0.17, 0.27);
        final shade = mid <= 0
            ? 1.0
            : math
                  .pow(
                    (_lum(broad.px[o], broad.px[o + 1], broad.px[o + 2]) /
                            broad.px[o + 3] /
                            even)
                        .clamp(0.5, 1.5),
                    mid,
                  )
                  .toDouble();
        var l = 0.0;
        for (var ch = 0; ch < 3; ch++) {
          final b = broad.px[o + ch] / broad.px[o + 3];
          final v = (t.px[o + ch] / math.max(b, 0.02)).clamp(0.2, 1.7) * shade;
          d[i * 3 + ch] = v;
          l += v / 3;
        }
        if (inside[i] == 0) {
          // (Past the picture: plain skin.)
          d[i * 3] = d[i * 3 + 1] = d[i * 3 + 2] = double.nan;
        }
        if (w.px[o + 3] > 0.9) {
          sum += l;
          sq += l * l;
          c++;
        }
      }
    }
    final mean = sum / math.max(c, 1);
    final strong = math.sqrt(math.max(sq / math.max(c, 1) - mean * mean, 0));
    final gain = match == null
        ? 1.0
        : (match / math.max(strong, 1e-4)).clamp(0.6, 1.5);
    for (var i = 0; i < _n * _n; i++) {
      final o = i * 4;
      for (var ch = 0; ch < 3; ch++) {
        final own = d[i * 3 + ch];
        // (By a picture's outline its skin is seen edge on: no detail
        // is taken from there.)
        final v = own.isNaN
            ? 1.0
            : 1 + (own / mean - 1) * gain * rSmooth(0.52, 0.8, deep.px[i * 4]);
        final k = ch == 0 ? tone.$1 : (ch == 1 ? tone.$2 : tone.$3);
        t.px[o + ch] = (k * v).clamp(0.0, 1.0);
      }
    }
    return strong * gain;
  }

  // What of the last skin tile made is its picture's own skin.
  Uint8List _inside = Uint8List(_n * _n);

  // The side's picture shows the head cut off under the jaw and the
  // skull, drawn dark: that is no skin of ours (the neck is there).
  void _noUnderside((double, double, double) tone) {
    final t = _side!;
    for (var y = 0; y < _n; y++) {
      final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
      final low = rSmooth(0.36, 0.29, h);
      if (low <= 0) continue;
      final hx = _half(h.clamp(0.03, 0.9)) * _wide;
      for (var x = 0; x < _n; x++) {
        final z =
            ((x + 0.5 - RFaceArt.sideX) * _deep / RFaceMap.scale +
                hx * _sideSin) /
            _sideCos;
        // (Back from behind the mouth's corner: the jaw's own painted
        // shadow and its lit edge with it. The head's light gives the
        // jaw its shade.)
        final a = low * rSmooth(0.2, 0.11, z);
        if (a <= 0) continue;
        final o = (y * _n + x) * 4;
        for (var c = 0; c < 3; c++) {
          final k = c == 0 ? tone.$1 : (c == 1 ? tone.$2 : tone.$3);
          final v = t.px[o + c];
          final even = k + (v.clamp(k * 0.94, k * 1.05) - k) * 0.6;
          t.px[o + c] = v + (even - v) * a;
        }
      }
    }
  }

  // The scalp in the side's and the back's pictures is coarse (blocks
  // of colour): it is calmed to an even, fine skin.
  void _calm(RTile t, {bool side = false}) {
    final soft = _blurred(_blurred(t, 3), 3);
    for (var y = 0; y < _n; y++) {
      final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
      for (var x = 0; x < _n; x++) {
        var a = 0.8;
        if (side) {
          // (The face and the ear keep theirs: the scalp over and
          // behind them does not.)
          final z = (x + 0.5 - RFaceArt.sideX) * _deep / RFaceMap.scale;
          a *= math.max(rSmooth(0.64, 0.76, h), rSmooth(-0.2, -0.3, z));
        }
        if (a <= 0) continue;
        final o = (y * _n + x) * 4;
        for (var c = 0; c < 3; c++) {
          t.px[o + c] += (soft.px[o + c] - t.px[o + c]) * a;
        }
      }
    }
  }

  // The one skin colour of a whole head (its pictures' light out of it).
  (double, double, double) _flat = (0.6, 0.4, 0.33);

  // The side's picture without its ear ([_noEar]): the skin the ear
  // stands on is plain skin, not a picture of an ear.
  void _noSideEar() {
    final t = _side!;
    final was = t.copy();
    for (var y = 0; y < _n; y++) {
      final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
      if (h < 0.2 || h > 0.64) continue;
      final hx = _half(h) * _wide + 0.025;
      for (var x = 0; x < _n; x++) {
        // (How far back this column is on the skin by the ear.)
        final z =
            ((x + 0.5 - RFaceArt.sideX) * _deep / RFaceMap.scale +
                hx * _sideSin) /
            _sideCos;
        final dz = z / 0.118, dh = (h - 0.42) / 0.16;
        final a = rSmooth(1.25, 0.95, math.sqrt(dz * dz + dh * dh));
        if (a <= 0) continue;
        final o = (y * _n + x) * 4;
        // (In the ear's place: the cheek's own skin from just in front
        // of it, so the skin there has the cheek's grain.)
        const edge = 0.148;
        final from = edge + (edge - z) * 0.6;
        was.sample(
          x + 0.5 + (from - z) * _sideCos * RFaceMap.scale / _deep,
          y + 0.5,
          _s,
        );
        for (var c = 0; c < 3; c++) {
          t.px[o + c] += (_s[c] - t.px[o + c]) * a;
        }
      }
    }
  }

  // The head's light on a picture seen from in front.
  void _light(RTile t) {
    final light = _form.light;
    for (var y = 0; y < _n; y++) {
      final h = (RFaceMap.chinY - y - 0.5) / RFaceMap.scale;
      for (var x = 0; x < _n; x++) {
        final hx = (x + 0.5 - RFaceMap.midX) / RFaceMap.scale * _wide;
        final o = (y * _n + x) * 4;
        final c = light.lit(
          (t.px[o], t.px[o + 1], t.px[o + 2]),
          hx,
          h,
          light.degAt(hx, h),
        );
        t.px[o] = c.$1;
        t.px[o + 1] = c.$2;
        t.px[o + 2] = c.$3;
      }
    }
  }

  /// A whole head's plain skin (the neck's) in the head's light, [deg]
  /// round from the front at height [h].
  (double, double, double) plainSkin(double hx, double h, double deg) =>
      _form.light.lit(_flat, hx, h, deg);

  // A whole head's half width at a height as its front and back
  // pictures have it (its ears not counted).
  late final List<double> _halves = () {
    final m = rFaceHeadShapes[look.outline!];
    const at = [
      0.9, 0.84, 0.78, 0.72, 0.68, 0.26, 0.22, 0.18, 0.14, 0.1, 0.06, 0.03, //
    ];
    return [
      for (final (i, h) in at.indexed) ...[h, m[2 + i] / m[0]],
    ];
  }();
  double _half(double h) => rTab(_halves, h);

  // A whole head's measure: how much wider its skin is than its front
  // and back pictures have it, how much deeper than its side picture
  // (and its ears' picture) has it.
  double _wide = 1, _deep = 1;

  /// Whether the head has a side picture of its own (a whole head).
  bool get hasSide => _side != null;

  /// Whether its ears are a whole head's own ([earSkin]).
  bool get hasEars => _earSide != null;

  /// An ear's skin from the side, at [hz] out of the head's upright
  /// line and [h] above the chin: a whole head's own ear (or the one
  /// chosen), where its picture has it.
  (double, double, double) earSkin(double hx, double hz, double h) {
    if (_side != null) {
      // (A whole head's ear is where its side's picture has it, as the
      // skin beside it is: the two are one picture.)
      _earSide!.sample(sideColumn(hx, hz, _deep), RFaceMap.y(h), _s);
      final k = _form.light.at(90, h) * 0.98;
      return (_s[0] * k, _s[1] * k, _s[2] * k);
    }
    // (The ear's own picture laid on the ear: from its front edge back,
    // and by height about its middle.)
    final (cx, cy) = _earAt;
    final t = (-(hz + 0.02) / 0.155).clamp(-0.1, 1.1);
    _earSide!.sample(cx + 9.5 - 20 * t, cy - RFaceMap.scale * (h - 0.472), _s);
    return (_s[0], _s[1], _s[2]);
  }

  // Where the ear is in its side picture: the middle of its bowl's
  // shade, the darkest of the skin behind the cheek.
  late final (double, double) _earAt = () {
    final t = _earSide!;
    final lums = <double>[];
    for (var y = 58; y < 110; y++) {
      for (var x = 28; x < 68; x++) {
        final o = (y * _n + x) * 4;
        lums.add(_lum(t.px[o], t.px[o + 1], t.px[o + 2]));
      }
    }
    final sorted = [...lums]..sort();
    final mid = sorted[sorted.length ~/ 2];
    var sx = 0.0, sy = 0.0, sw = 0.0, i = 0;
    for (var y = 58; y < 110; y++) {
      for (var x = 28; x < 68; x++, i++) {
        final d = math.max(mid * 0.86 - lums[i], 0.0);
        final w = d * d;
        sx += w * (x + 0.5);
        sy += w * (y + 0.5);
        sw += w;
      }
    }
    if (sw <= 0) return (48.0, 83.0);
    return ((sx / sw).clamp(40.0, 56.0), (sy / sw).clamp(72.0, 94.0));
  }();

  /// The head's skin at a place on it (from its middle, above the chin
  /// and out of its upright line, shares of its height): the bare face
  /// seen from in front, the back of the head seen from behind, one
  /// running into the other at the sides.
  // The pictures' broad colour only (the neck's, under them).
  late final RTile _frontBroad = _blurred(_blurred(front, 8), 8);
  late final RTile _backBroad = _blurred(_blurred(back, 8), 8);
  late final RTile? _sideBroad = _side == null
      ? null
      : _blurred(_blurred(_side!, 8), 8);

  (double, double, double) headSkin(
    double hx,
    double h,
    double hz, {
    bool broad = false,
  }) {
    final deg = math.atan2(hx.abs(), hz) * 180 / math.pi;
    final side = broad ? _sideBroad : _side;
    final front = broad ? _frontBroad : this.front;
    final back = broad ? _backBroad : this.back;
    // (A whole head has its side too: the front as far as the face's
    // own piece goes, the back behind the ears.)
    final f = side == null ? rSmooth(104, 78, deg) : rSmooth(156, 118, deg);
    // (Never past the head's own outline in the pictures.)
    // (A painted skin has no outline.)
    final lim = side == null ? 0.5 : _half(h) * 0.97;
    final cx = (hx / _wide).clamp(-lim, lim);
    final ty = RFaceMap.y(h.clamp(-0.2, 0.955));
    var r = 0.0, g = 0.0, b = 0.0;
    if (side != null) {
      // A whole head: the front's picture has the head's light in it;
      // the side's and the back's are lit here, in the same light.
      final w =
          rSmooth(sideFrom, sideFrom + 20, deg) * rSmooth(0.99, 0.9, h) * f;
      if (w < f) {
        front.sample(RFaceMap.x(cx), ty, _s);
        r += _s[0] * (f - w);
        g += _s[1] * (f - w);
        b += _s[2] * (f - w);
      }
      if (f - w < 1) {
        var ar = 0.0, ag = 0.0, ab = 0.0;
        if (w > 0) {
          side.sample(sideColumn(hx, hz, _deep), ty, _s);
          ar += _s[0] * w;
          ag += _s[1] * w;
          ab += _s[2] * w;
        }
        if (f < 1) {
          back.sample(RFaceMap.backX(cx), ty, _s2);
          ar += _s2[0] * (1 - f);
          ag += _s2[1] * (1 - f);
          ab += _s2[2] * (1 - f);
        }
        final k = 1 - f + w;
        final c = _form.light.lit((ar / k, ag / k, ab / k), hx, h, deg);
        r += c.$1 * k;
        g += c.$2 * k;
        b += c.$3 * k;
      }
    } else {
      if (f > 0) {
        front.sample(RFaceMap.x(cx), ty, _s);
        r += _s[0] * f;
        g += _s[1] * f;
        b += _s[2] * f;
      }
      if (f < 1) {
        back.sample(RFaceMap.backX(cx), ty, _s2);
        r += _s2[0] * (1 - f);
        g += _s2[1] * (1 - f);
        b += _s2[2] * (1 - f);
      }
    }
    if (broad) return (r, g, b);
    return (r, g, b);
  }
}
