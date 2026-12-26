import 'dart:math' as math;

import 'emotion.dart';
import 'face_gags.dart';
import 'face_mouths.dart';
import 'jewel.dart';
import 'lashes.dart';
import 'painter.dart';
import 'parts.dart';
import 'spec.dart';
import 'wardrobe/materials.dart';

part 'face_eyes2.dart';

/// The face part library: styles of eyes, of the highlights in them and
/// of what is drawn under them, for a creator to pick from. All our own
/// drawings in the manner of anime of several decades (never a copy of
/// any character).
///
/// They work inside the emotion system: an eye style paints the eye
/// itself (open, shut, or with the cheeks pushed up) from the emotion's
/// gaze and pupil; the lids, squints, sparkles and tears of a mood are
/// drawn over it the same for every style. Each is drawn on whole texels
/// where it matters, to read on the 64-texel PS1 face page.

const _white = 0xFFFFFFFF, _shade = 0xFFC4CAE4;

bool _inEllipse(
  double x,
  double y,
  double cx,
  double cy,
  double rx,
  double ry,
) {
  if (rx <= 0 || ry <= 0) return false;
  final dx = (x - cx) / rx, dy = (y - cy) / ry;
  return dx * dx + dy * dy <= 1;
}

bool _inPoly(List<(double, double)> p, double x, double y) {
  var inside = false;
  for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
    final (xi, yi) = p[i];
    final (xj, yj) = p[j];
    if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}

/// A style of one small thing on a face (under the eyes, a highlight).
class FaceFeature {
  const FaceFeature(this.id, this.label, {this.base, this.piercing});
  final String id, label;

  /// A style that comes with a piercing: which piercing it is, and the
  /// plain style it is drawn as under it ([base]; null: the usual one).
  /// Its material and colour are the face's own choice (a `Jewel`).
  final String? base, piercing;
}

/// What can be drawn under the eyes.
const underEyeStyles = [
  FaceFeature('none', 'Nothing'),
  FaceFeature('hatch', 'Hatch lines'),
  FaceFeature('softLid', 'Soft lower-lid line'),
  FaceFeature('bags', 'Eye bags'),
  FaceFeature('blushHatch', 'Blush hatching'),
  FaceFeature('lowerLashes', 'Lower lashes'),
];

/// How the highlights in the eyes can be drawn (in place of the eye
/// style's own).
const highlightStyles = [
  FaceFeature('star', 'Star sparkle'),
  FaceFeature('double', 'Two round lights'),
  FaceFeature('window', 'Window panes'),
  FaceFeature('crescent', 'Low crescent'),
  FaceFeature('none', 'None (flat)'),
];

/// How the pupil can be drawn (in place of the eye style's own).
const pupilStyles = [
  FaceFeature('dot', 'Small dot'),
  FaceFeature('slit', 'Cat slit'),
  FaceFeature('star', 'Star'),
];

/// Iris colours a creator can offer (any colour will do: these suit the
/// styles).
const irisColors = <(String, int)>[
  ('Amber', 0xFFF09A1E),
  ('Teal', 0xFF24B4AC),
  ('Leaf', 0xFF3CA86C),
  ('Sky', 0xFF4A9CF0),
  ('Violet', 0xFF8A5AE0),
  ('Rose', 0xFFE8527A),
  ('Ruby', 0xFFC8283C),
  ('Hazel', 0xFF9A6A3A),
  ('Slate', 0xFF6B7890),
  ('Gold', 0xFFE8C030),
];

/// How the nose can be drawn (in place of the eye family's own hint).
const noseStyles = [
  FaceFeature('none', 'None'),
  FaceFeature('tick', 'Tick'),
  FaceFeature('wedge', 'Shadow wedge'),
  FaceFeature('button', 'Button'),
  FaceFeature('tip', 'Triangle tip'),
  FaceFeature('bridge', 'Long bridge line'),
  FaceFeature('nostrils', 'Two dots'),
  // With a nose piercing (the eye family's own nose, unless it says).
  FaceFeature(
    'septumHorseshoe',
    'Septum horseshoe',
    piercing: 'septumHorseshoe',
  ),
  FaceFeature('septumRing', 'Septum ring', piercing: 'septumRing'),
  FaceFeature('septumClicker', 'Septum clicker', piercing: 'septumClicker'),
  FaceFeature('nostrilStud', 'Nostril stud', piercing: 'nostrilStud'),
  FaceFeature('nostrilHoop', 'Nostril hoop', piercing: 'nostrilHoop'),
  FaceFeature('nostrilStar', 'Nostril star wire', piercing: 'nostrilStar'),
  FaceFeature('bridgeBar', 'Bridge bar', piercing: 'bridgeBar'),
  FaceFeature(
    'button+septumRing',
    'Button nose, septum ring',
    base: 'button',
    piercing: 'septumRing',
  ),
  FaceFeature(
    'tick+nostrilHoop',
    'Tick nose, nostril hoop',
    base: 'tick',
    piercing: 'nostrilHoop',
  ),
];

/// How the brows can be drawn (in place of the eye family's own).
const browStyles = [
  FaceFeature('thinArch', 'Thin, arched'),
  FaceFeature('thick', 'Thick'),
  FaceFeature('dashes', 'Short floating dashes'),
  FaceFeature('straight', 'Straight'),
  FaceFeature('bushy', 'Bushy'),
  FaceFeature('tapered', 'Tapered wedge'),
  FaceFeature('flatGlare', 'Flat glare'),
  FaceFeature('worried', 'Worried tilt'),
  // With a brow piercing (in the character's left brow).
  FaceFeature('browBarbell', 'Brow barbell', piercing: 'browBarbell'),
  FaceFeature('browRing', 'Brow ring', piercing: 'browRing'),
  FaceFeature('browDouble', 'Two brow barbells', piercing: 'browDouble'),
  FaceFeature('browSpikes', 'Brow spikes', piercing: 'browSpikes'),
  FaceFeature(
    'thick+browBarbell',
    'Thick brows, barbell',
    base: 'thick',
    piercing: 'browBarbell',
  ),
  FaceFeature(
    'tapered+browRing',
    'Tapered brows, ring',
    base: 'tapered',
    piercing: 'browRing',
  ),
  // No brows at all (last: older lists keep their places).
  FaceFeature('none', 'None'),
];

/// The mouth's own shape (in place of the plain one). Every emotion's
/// mouth keeps to it: see [paintMouthBase] and [paintMouthOver].
const mouthStyles = [
  FaceFeature('small', 'Small "o"'),
  FaceFeature('cat', 'Cat mouth'),
  FaceFeature('fang', 'One fang'),
  FaceFeature('flat', 'Flat line'),
  // With a lip piercing (the plain mouth, unless it says).
  FaceFeature('snakeBites', 'Snake bites', piercing: 'snakeBites'),
  FaceFeature('labret', 'Labret stud', piercing: 'labret'),
  FaceFeature('sideSpikes', 'Side spikes', piercing: 'sideSpikes'),
  FaceFeature('spiderBites', 'Spider bites', piercing: 'spiderBites'),
  FaceFeature('angelBites', 'Angel bites', piercing: 'angelBites'),
  FaceFeature('medusa', 'Medusa stud', piercing: 'medusa'),
  FaceFeature('lipRing', 'Lip ring', piercing: 'lipRing'),
  FaceFeature('lipRings', 'Two lip rings', piercing: 'lipRings'),
  FaceFeature(
    'fang+lipRing',
    'One fang, lip ring',
    base: 'fang',
    piercing: 'lipRing',
  ),
  FaceFeature(
    'cat+medusa',
    'Cat mouth, medusa stud',
    base: 'cat',
    piercing: 'medusa',
  ),
  FaceFeature(
    'flat+snakeBites',
    'Flat line, snake bites',
    base: 'flat',
    piercing: 'snakeBites',
  ),
  // No mouth at all (last: older lists keep their places).
  FaceFeature('none', 'None'),
];

/// How the lips are made up (none: only the mouth's line).
const lipStyles = [
  FaceFeature('gloss', 'Gloss'),
  FaceFeature('line', 'Lip line'),
  FaceFeature('full', 'Both lips'),
  FaceFeature('tint', 'Soft tint'),
];

/// A skin colour a creator can offer. [human]: of the natural range;
/// the others are for zombies, aliens, monsters and the like, and bring
/// a [blush] and a [lip] colour of their own (a rose blush is wrong on
/// teal skin: it blushes a deeper, cooler colour of its own kind).
class SkinTone {
  const SkinTone(this.id, this.label, this.color, {this.blush, this.lip});
  final String id, label;
  final int color;
  final int? blush, lip;
  bool get human => blush == null;
}

/// The skin colours: the natural range from porcelain to the deepest
/// brown, then the others.
const skinTones = <SkinTone>[
  SkinTone('porcelain', 'Porcelain', 0xFFFBE0C8),
  SkinTone('fair', 'Fair', 0xFFF6CDA8),
  SkinTone('light', 'Light', 0xFFEEBE98),
  SkinTone('tan', 'Tan', 0xFFD49A6C),
  SkinTone('medium', 'Medium brown', 0xFFB67850),
  SkinTone('brown', 'Brown', 0xFF8A5438),
  SkinTone('deepBrown', 'Deep brown', 0xFF6E4530),
  SkinTone('deep', 'Deep', 0xFF5E3A24),
  SkinTone('darkest', 'Darkest brown', 0xFF46291A),
  SkinTone(
    'zombieTeal',
    'Pale teal (zombie)',
    0xFF8FD4CC,
    blush: 0xFF78A2D8,
    lip: 0xFF46609C,
  ),
  SkinTone(
    'mint',
    'Mint green',
    0xFFA8E0A8,
    blush: 0xFF60BE8C,
    lip: 0xFF3A8A66,
  ),
  SkinTone(
    'slate',
    'Slate blue-grey',
    0xFF8A9CB4,
    blush: 0xFF9A86C8,
    lip: 0xFF5E5490,
  ),
  SkinTone(
    'lavender',
    'Lavender',
    0xFFC8B4EC,
    blush: 0xFFE088D0,
    lip: 0xFFA04CA0,
  ),
  SkinTone('sky', 'Sky blue', 0xFF9CCDF4, blush: 0xFF8C9CF0, lip: 0xFF4C5CC0),
  SkinTone('ash', 'Ash grey', 0xFFBEBEC2, blush: 0xFFA890A8, lip: 0xFF70586E),
  SkinTone(
    'devil',
    'Red (devil)',
    0xFFD8483C,
    blush: 0xFFA01C34,
    lip: 0xFF6E0E24,
  ),
  SkinTone('gold', 'Gold', 0xFFE8B83C, blush: 0xFFE88838, lip: 0xFFB45A20),
];

/// The blush and lip colours that go with [skin], if it is not of the
/// natural range: a listed tone's own, or for any other such colour
/// (green, blue, grey...) a deeper one turned a little toward violet.
/// Null for natural skin (it keeps the rose every face had).
(int blush, int lip)? unnaturalSkinColors(int skin) {
  for (final t in skinTones) {
    if (t.color == skin) return t.human ? null : (t.blush!, t.lip!);
  }
  final r = (skin >> 16) & 255, g = (skin >> 8) & 255, b = skin & 255;
  final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
  // (Natural skin: red over green over blue, and not grey.)
  if (r >= g && g >= b && hi - lo > 24) return null;
  final blush = mixColor(
    shadeColor(skin, 0.86),
    0xFF7060D0,
    hi - lo > 24 ? 0.3 : 0.2,
  );
  return (blush, mixColor(shadeColor(blush, 0.7), 0xFF40285A, 0.25));
}

/// Lip colours a creator can offer.
const lipColors = <(String, int)>[
  ('Rose', 0xFFD8607A),
  ('Coral', 0xFFE8705A),
  ('Cherry', 0xFFC02840),
  ('Plum', 0xFF7E3A6C),
  ('Peach', 0xFFEFA088),
  ('Black', 0xFF2A2430),
];

/// How the cheeks blush at rest (in place of the soft ovals). An
/// emotion's blush still comes over any of them.
const blushStyles = [
  FaceFeature('none', 'No blush'),
  FaceFeature('circles', 'Round spots'),
  FaceFeature('hatch', 'Hatch lines'),
  FaceFeature('band', 'Across the nose'),
  FaceFeature('spots', 'Flat oval spots'),
  FaceFeature('cloud', 'Puffy cloud'),
];

/// The extras a face can have, several at once (up to [maxFaceMarks]).
const faceMarks = [
  FaceFeature('frecklesNose', 'Freckles across the nose'),
  FaceFeature('frecklesHeavy', 'Freckles all over the cheeks'),
  FaceFeature('moleEye', 'Mole under the eye'),
  FaceFeature('moleLip', 'Mole by the mouth'),
  FaceFeature('moleCheek', 'Mole on the cheek'),
  FaceFeature('stripes', 'Face paint: cheek stripes'),
  FaceFeature('whiskers', 'Face paint: whiskers'),
  FaceFeature('star', 'Face paint: a star'),
  FaceFeature('heart', 'Face paint: a heart'),
  FaceFeature('plaster', 'A plaster on the nose'),
  FaceFeature('scar', 'A scar on the cheek'),
  FaceFeature('wings', 'Eyeliner wings'),
  FaceFeature('shadow', 'Eye shadow'),
  FaceFeature('sweatDrop', 'A sweat drop on the temple'),
  FaceFeature('stitches', 'Stitches on the cheeks'),
  FaceFeature('dripTears', 'Drip-streak tears'),
  FaceFeature('ticks', 'Little cheek ticks'),
  FaceFeature('paintWhite', 'Face paint: white all over'),
  FaceFeature('paintSockets', 'Face paint: dark eyes and hollow cheeks'),
];
const maxFaceMarks = 6;

/// Hair colours a creator can offer: the natural range, then the bold
/// ones (arcade neons, 90s box dyes, pastel washes, two-tone tops over
/// dark roots, frosted bleach). Some bring a light or roots of their own.
const hairColorways = <Colorway>[
  Colorway('Jet black', {ColorChannel.hair: 0xFF2A2226}),
  Colorway('Espresso', {ColorChannel.hair: 0xFF40281C}),
  Colorway('Chestnut', {ColorChannel.hair: 0xFF7A4A2C}),
  Colorway('Auburn', {ColorChannel.hair: 0xFF9C3E24}),
  Colorway('Copper', {ColorChannel.hair: 0xFFD0682C}),
  Colorway('Honey blonde', {ColorChannel.hair: 0xFFD9A441}),
  Colorway('Platinum', {ColorChannel.hair: 0xFFECE4C8}),
  Colorway('Silver', {ColorChannel.hair: 0xFFB4B8C4}),
  Colorway('Bubblegum', {ColorChannel.hair: 0xFFFF6EB4}),
  Colorway('Arcade blue', {ColorChannel.hair: 0xFF2E6CF0}),
  Colorway('Slime green', {
    ColorChannel.hair: 0xFF8CE02C,
    ColorChannel.hairLight: 0xFFF2FF8A,
  }),
  Colorway('Traffic cone', {ColorChannel.hair: 0xFFFF7A1C}),
  Colorway('Grape soda', {
    ColorChannel.hair: 0xFF7A3CD8,
    ColorChannel.hairLight: 0xFFFF9CF0,
  }),
  Colorway('Cherry cola', {ColorChannel.hair: 0xFF8C1430}),
  Colorway('Swimming pool', {
    ColorChannel.hair: 0xFF24C8C0,
    ColorChannel.hairLight: 0xFFD8FFF0,
  }),
  Colorway('Lilac wash', {ColorChannel.hair: 0xFFC8A8F0}),
  Colorway('Highlighter', {
    ColorChannel.hair: 0xFFF2E82C,
    ColorChannel.hairRoots: 0xFF2A2226,
  }),
  Colorway('Bleach over roots', {
    ColorChannel.hair: 0xFFF4E6B0,
    ColorChannel.hairRoots: 0xFF40281C,
  }),
  Colorway('Flamingo over midnight', {
    ColorChannel.hair: 0xFFFF5C8A,
    ColorChannel.hairRoots: 0xFF1E2450,
  }),
  Colorway('Sunset', {
    ColorChannel.hair: 0xFFFF5A3C,
    ColorChannel.hairLight: 0xFFFFD84A,
  }),
  Colorway('Seafoam over plum', {
    ColorChannel.hair: 0xFF7CE8B4,
    ColorChannel.hairRoots: 0xFF5A2460,
  }),
  Colorway('Ink and ice', {
    ColorChannel.hair: 0xFF1C2038,
    ColorChannel.hairLight: 0xFF7CD8FF,
  }),
  // Older heads: grey, salt and pepper (dark, its light strands white),
  // white, and a blue rinse.
  Colorway('Steel grey', {ColorChannel.hair: 0xFF8E9098}),
  Colorway('Salt and pepper', {
    ColorChannel.hair: 0xFF5C5C66,
    ColorChannel.hairLight: 0xFFE6E6EA,
  }),
  Colorway('Snow white', {
    ColorChannel.hair: 0xFFEEECE6,
    ColorChannel.hairLight: 0xFFFFFFFF,
  }),
  Colorway('Blue rinse', {
    ColorChannel.hair: 0xFFB4C0EC,
    ColorChannel.hairLight: 0xFFF0F4FF,
  }),
];

/// Beard tints a creator can offer (in place of the hair's own colour):
/// the natural ones, salt and pepper, and dyed.
const beardColors = <(String, int)>[
  ('Black', 0xFF2A2226),
  ('Dark brown', 0xFF40281C),
  ('Ginger', 0xFFC0602C),
  ('Sandy', 0xFFC8A060),
  ('Salt and pepper', 0xFF8C8C94),
  ('White', 0xFFE8E4DC),
  ('Bleached', 0xFFF4E6B0),
  ('Arcade blue', 0xFF2E6CF0),
  ('Bubblegum', 0xFFFF6EB4),
  ('Slime green', 0xFF8CE02C),
  ('Grape soda', 0xFF7A3CD8),
  ('Swimming pool', 0xFF24C8C0),
  ('Steel grey', 0xFF8E9098),
];

/// Hair on the face, painted in the hair's colour (its roots', under
/// dyed hair) or a tint of its own.
const beardStyles = [
  FaceFeature('stubble', 'Stubble'),
  FaceFeature('moustache', 'Moustache'),
  FaceFeature('goatee', 'Goatee'),
  FaceFeature('chinStrap', 'Chin strap'),
  FaceFeature('fullBeard', 'Full beard'),
  FaceFeature('muttonChops', 'Mutton chops'),
];

/// Whether the point ([dx] texels from the face's middle, row [y]) of a
/// face whose jaw is [half] texels wide there and whose mouth is on row
/// [my] ([wide]: its scale) is under the beard [kind]; 2: its shaded
/// edge.
int _beardAt(
  String kind,
  double dx,
  double y,
  double half,
  double my,
  double wide,
) {
  final ax = dx.abs();
  if (ax > half) return 0;
  final t = half <= 0 ? 1.0 : ax / half;
  // (The lips stay clear.)
  final lips = ax < 3.4 * wide && y > my - 1.3 && y < my + 2.3;
  bool tash(double reach, double thick) =>
      ax < reach * wide &&
      y > my - 1.2 - thick + ax * 0.22 &&
      y < my - 0.9 + ax * 0.34;
  switch (kind) {
    case 'moustache':
      if (!tash(6.6, 3.0)) return 0;
      return y > my - 1.9 + ax * 0.34 ? 2 : 1;
    case 'goatee':
      if (lips) return 0;
      final dy = y - (my + 6.2);
      final chin = y > my + 2.3 && ax * ax / 30 + dy * dy / 26 < 1;
      final sides =
          ax > 3.3 * wide && ax < 5.2 * wide && y > my - 1 && y < my + 5.5;
      if (!(tash(5.2, 2.2) || chin || sides)) return 0;
      return chin && (dy > 2.6 || ax > 4.4) ? 2 : 1;
    case 'chinStrap':
      // A narrow band down the jaw from the ears and under the chin.
      final top = my - 2.2 - 12 * math.pow(t, 2.2);
      if (y < top) return 0;
      final under = 58.2 + 2.2 * t * t;
      if (!(half - ax < 3.6 || y > under)) return 0;
      return half - ax < 1.2 || y > 60.6 ? 2 : 1;
    case 'muttonChops':
      // Broad sideburns down the cheeks' edges, flaring toward the jaw;
      // the chin and the lip clean.
      if (y < my - 13 || y > my + 5) return 0;
      final f = ((y - (my - 13)) / 18).clamp(0.0, 1.0);
      final width = 2.4 + 5.2 * f;
      final inner = half - ax;
      if (inner > width) return 0;
      if (y > my + 1 + 4 * (1 - inner / width)) return 0;
      return inner < 1.2 || inner > width - 1 ? 2 : 1;
    case 'fullBeard' || 'stubble':
      if (lips) return 0;
      final top = my - 2.2 - 12 * math.pow(t, 2.2);
      final cheeks = y > top && (y > my + 1.6 || ax > 4.6 * wide || t > 0.5);
      if (!(cheeks || tash(5.8, 2.4))) return 0;
      return half - ax < 1.6 || y > 59.5 || (y - top < 1.1 && cheeks) ? 2 : 1;
  }
  return 0;
}

/// Paints [s]'s facial hair on the face page, under the mouth (drawn
/// after it): [cx] the face's middle, [my] the mouth's row, [wide] its
/// scale, [half] the face's half width in texels on a row.
void paintBeard(
  Painter p,
  FacetSpec s,
  double cx,
  double my,
  double wide,
  double Function(double y) half,
) {
  final kind = s.head.beard;
  if (kind == null) return;
  final c = s.palette;
  final (base, shade) = _beardInk(s);
  int at(double x, double y) => _beardAt(kind, x - cx, y, half(y), my, wide);
  if (kind == 'stubble') {
    // A shadow of bristles: the hair's colour thinned over the skin.
    final ink = stubbleBeardColor(s);
    p.shape(0, my - 16, 64, 64, (x, y) => at(x, y) > 0, ink, opacity: 0.4);
    p.shape(0, my - 16, 64, 64, (x, y) => at(x, y) > 0, ink, dither: 0.5);
    return;
  }
  p.shape(0, my - 18, 64, 64, (x, y) => at(x, y) == 1, base);
  p.shape(0, my - 18, 64, 64, (x, y) => at(x, y) == 2, shade);
  if (kind == 'fullBeard') {
    // Its nap: a few crisp flecks of light on the cheeks and the chin.
    final light = s.head.beardColor == null
        ? mixColor(base, c.hairLight, 0.55)
        : mixColor(base, 0xFFFFFFFF, 0.4);
    for (final (fx, fy) in const [
      (-9.0, 3.0),
      (-6.5, 6.5),
      (-11.0, -1.0),
      (-2.0, 8.5),
      (3.0, 9.0),
      (7.0, 6.0),
      (9.5, 2.5),
      (11.5, -1.5),
    ]) {
      final x = cx + fx * wide.clamp(0.9, 1.1), y = my + fy;
      if (at(x, y) == 1 && at(x, y + 1.6) == 1) {
        p.rect(x - 0.5, y, x + 0.5, y + 1.6, light);
      }
    }
  }
}

/// A beard's colour and its shade: its own tint, or the hair's (the
/// roots', under dyed hair).
(int, int) _beardInk(FacetSpec s) {
  final c = s.palette;
  final base = s.head.beardColor ?? c.hairRoots ?? c.hair;
  return (
    base,
    base == c.hair
        ? c.hairShade
        : mixColor(shadeColor(base, 0.78), 0xFF40285A, 0.25),
  );
}

/// The colour of a day's growth on [s]'s chin.
int stubbleBeardColor(FacetSpec s) {
  final c = s.palette;
  final tint = s.head.beardColor;
  return mixColor(
    tint ?? mixColor(c.hairRoots ?? c.hairShade, 0xFF2A2630, 0.5),
    c.skinShade,
    0.3,
  );
}

/// Paints the beard on the strip the jaw's sides are coloured from (the
/// face page's second column, by height; [row]: a height's row), so it
/// runs on from the face round the jaw.
void paintJawBeard(Painter p, FacetSpec s, double Function(double y) row) {
  final (base, shade) = _beardInk(s);
  switch (s.head.beard) {
    case 'fullBeard':
      p.rect(1.5, row(0.36), 2.8, 64, base);
      p.rect(1.5, row(0.12), 2.8, 64, shade);
    case 'chinStrap':
      p.rect(1.5, row(0.22), 2.8, 64, base);
      p.rect(1.5, row(0.1), 2.8, 64, shade);
    case 'muttonChops':
      p.rect(1.5, row(0.36), 2.8, row(0.12), base);
      p.rect(1.5, row(0.16), 2.8, row(0.12), shade);
    case 'stubble':
      // (One colour by height here: dots would smear into stripes.)
      p.rect(1.5, row(0.36), 2.8, 64, stubbleBeardColor(s), opacity: 0.6);
  }
}

/// Paints the beard where it comes round onto the side of the head (the
/// side picture, [w] by [h] texels: the face's edge at its left, a row
/// for a height by [row]): down the jaw in front of the ear.
void paintSideBeard(
  Painter p,
  FacetSpec s,
  double w,
  double Function(double y) row,
) {
  final kind = s.head.beard;
  final (base, shade) = _beardInk(s);
  switch (kind) {
    case 'chinStrap':
      p.poly([
        (0, row(0.5)),
        (w * 0.07, row(0.5)),
        (w * 0.1, row(0.26)),
        (0, row(0.1)),
      ], base);
    case 'muttonChops':
      p.poly([
        (0, row(0.56)),
        (w * 0.08, row(0.56)),
        (w * 0.14, row(0.3)),
        (w * 0.1, row(0.16)),
        (0, row(0.12)),
      ], base);
      p.line(w * 0.14, row(0.3), w * 0.1, row(0.16), shade, width: 1);
    case 'fullBeard':
      p.poly([
        (0, row(0.5)),
        (w * 0.1, row(0.5)),
        (w * 0.14, row(0.3)),
        (w * 0.1, row(0.16)),
        (0, row(0.06)),
      ], base);
      p.line(w * 0.1, row(0.5), w * 0.14, row(0.3), shade, width: 1);
      p.line(w * 0.14, row(0.3), w * 0.1, row(0.16), shade, width: 1);
    case 'stubble':
      p.poly(
        [
          (0, row(0.48)),
          (w * 0.1, row(0.48)),
          (w * 0.14, row(0.3)),
          (w * 0.1, row(0.16)),
          (0, row(0.06)),
        ],
        stubbleBeardColor(s),
        dither: 0.5,
      );
  }
}

FaceFeature? _named(List<FaceFeature> all, String? id) {
  for (final f in all) {
    if (f.id == id) return f;
  }
  // Any plain style with any piercing of its kind: "<style>+<piercing>".
  if (id != null && id.contains('+')) {
    final at = id.indexOf('+');
    final base = _named(all, id.substring(0, at));
    final pierced = _named(all, id.substring(at + 1));
    if (base != null &&
        base.piercing == null &&
        pierced != null &&
        pierced.piercing == pierced.id) {
      return FaceFeature(
        id,
        '${base.label}, ${pierced.label.toLowerCase()}',
        base: base.id,
        piercing: pierced.piercing,
      );
    }
  }
  return null;
}

/// The plain style [id] is drawn as (itself, or a pierced style's
/// base), and the piercing it comes with, if any.
String? _baseOf(List<FaceFeature> all, String? id) {
  final f = _named(all, id);
  return f == null || f.piercing == null ? id : f.base;
}

String? _piercingOf(List<FaceFeature> all, String? id) =>
    _named(all, id)?.piercing;

/// The piercing a nose, brow or mouth style comes with (null: none).
String? nosePiercing(String? style) => _piercingOf(noseStyles, style);
String? browPiercing(String? style) => _piercingOf(browStyles, style);
String? mouthPiercing(String? style) => _piercingOf(mouthStyles, style);

FaceFeature? underEyeStyle(String? id) => _named(underEyeStyles, id);
FaceFeature? highlightStyle(String? id) => _named(highlightStyles, id);
FaceFeature? pupilStyle(String? id) => _named(pupilStyles, id);

/// Whether the eye shape [eyes] has a pupil a pupil style can change
/// (the base three and most of the library do; solid dots do not).
bool eyesHavePupil(String? eyes) =>
    eyes != noEyes.id &&
    (faceEyeParts.where((e) => e.id == eyes).firstOrNull?.hasPupil ?? true);
FaceFeature? noseStyle(String? id) => _named(noseStyles, id);
FaceFeature? browStyle(String? id) => _named(browStyles, id);
FaceFeature? mouthStyle(String? id) => _named(mouthStyles, id);
FaceFeature? lipStyle(String? id) => _named(lipStyles, id);
FaceFeature? blushStyle(String? id) => _named(blushStyles, id);
FaceFeature? beardStyle(String? id) => _named(beardStyles, id);
FaceFeature? faceMark(String? id) => _named(faceMarks, id);

/// Draws the cheek at ([bx], [y]) blushing in [s]'s own style; false if
/// it has none (the soft ovals are drawn then), and for the cheeks of an
/// emotion that blushes on a face that does not at rest.
bool paintBlush(
  Painter p,
  FacetSpec s,
  FaceState look,
  double cx,
  double bx,
  double y,
  double d,
) {
  final kind = s.head.blushStyle;
  if (kind == null) return false;
  final c = s.palette;
  final strong = look.blush >= 0.5;
  switch (kind) {
    case 'none':
      // (Nothing at rest; an emotion's blush as on any face.)
      return !strong;
    case 'circles':
      final r = strong ? 3.4 : 2.6;
      p.ellipse(bx + d * 0.6, y + 1.2, r, r, c.blush);
      p.rect(
        bx + d * 0.6 - 1.5,
        y,
        bx + d * 0.6 - 0.5,
        y + 1,
        mixColor(c.blush, 0xFFFFFFFF, 0.5),
      );
    case 'hatch':
      if (strong) p.ellipse(bx, y, 4.6, 2.3, c.blush, dither: 0.5);
      for (final o in [-2.4, 0.0, 2.4]) {
        p.line(bx + o + 0.9, y - 1.6, bx + o - 0.9, y + 1.6, c.blush, width: 1);
      }
    case 'band':
      // One flush from cheek to cheek, over the nose (each side its half).
      final x0 = d < 0 ? bx - 4 : cx, x1 = d < 0 ? cx : bx + 4;
      p.rect(x0, y - 1.5, x1, y + 1.5, c.blush, dither: 0.5);
      p.rect(
        x0 + 1,
        y - 0.5,
        x1 - 1,
        y + 0.5,
        c.blush,
        dither: strong ? 1 : 0.5,
      );
      p.ellipse(bx, y, 3.2, strong ? 2.2 : 1.6, c.blush);
    case 'spots':
      // Flat oval spots: solid, no edge, no light.
      p.ellipse(
        bx + d * 0.4,
        y + 0.8,
        strong ? 4.0 : 3.2,
        strong ? 2.0 : 1.5,
        c.blush,
      );
    case 'cloud':
      // A puffy cloud: three bumps along the top, a light on one.
      final g = strong ? 0.6 : 0.0;
      p.ellipse(bx - 2.2, y + 1.0, 2.2 + g, 1.8 + g, c.blush);
      p.ellipse(bx + 0.4, y - 0.4, 2.6 + g, 2.1 + g, c.blush);
      p.ellipse(bx + 2.9, y + 1.0, 2.0 + g, 1.6 + g, c.blush);
      p.rect(
        bx - 0.6,
        y - 1.6,
        bx + 0.6,
        y - 0.8,
        mixColor(c.blush, 0xFFFFFFFF, 0.55),
      );
    default:
      return false;
  }
  return true;
}

/// Draws [s]'s extras on the skin (freckles, moles, face paint, a
/// plaster, a scar), before the eyes and mouth are drawn over them.
/// [cheekY], [eyeY], [noseY] and [mouthY] are rows of the face page.
void paintFaceMarks(
  Painter p,
  FacetSpec s,
  double cx,
  double cheekY,
  double eyeY,
  double noseY,
  double mouthY,
  double gap,
  double ew,
  double eh, {
  bool oneEye = false,
}) {
  final h = s.head, c = s.palette;
  if (h.marks.isEmpty) return;
  // (The marks by the eyes go by the single eye in the middle, if that
  // is what the face has; the cheeks' stay where they are.)
  final eyeGap = oneEye ? 0.0 : gap;
  if (oneEye) {
    ew *= oneEyeScale;
    eh *= oneEyeScale;
  }
  final paint = h.markColor ?? c.accent;
  final freckle = mixColor(c.skinShade, c.line, 0.5);
  final mole = mixColor(c.line, c.skinShade, 0.25);
  void dot(double x, double y, int col) {
    final rx = x.floorToDouble(), ry = y.floorToDouble();
    p.rect(rx, ry, rx + 1, ry + 1, col);
  }

  double cheek(double d) => cx + d * (gap + 0.035 * 64);
  // (A white base goes on first, under every other mark.)
  if (h.marks.contains('paintWhite')) {
    const white = 0xFFF2F0EA;
    final cy = (eyeY + mouthY) / 2 - 0.5;
    final rx = eyeGap + ew * 1.25 + 4.5, ry = (mouthY - eyeY) * 1.05 + 5;
    p.ellipse(cx, cy, rx + 1.5, ry + 1.5, white, dither: 0.5);
    p.ellipse(cx, cy, rx, ry, white);
  }
  for (final m in h.marks) {
    switch (m) {
      case 'paintSockets':
        // Dark hollows painted round the eyes (the eyes drawn over
        // them), running down into the cheeks toward the mouth.
        final ink = h.markColor ?? 0xFF3A3A42;
        final soft = mixColor(ink, c.skin, 0.35);
        for (final d in oneEye ? [0.0] : [-1.0, 1.0]) {
          final ex = cx + d * eyeGap;
          p.ellipse(ex, eyeY, ew * 0.72 + 1, eh * 0.68 + 1, soft, dither: 0.5);
          p.ellipse(ex, eyeY, ew * 0.7 + 0.5, eh * 0.65 + 0.5, ink);
        }
        for (final d in [-1.0, 1.0]) {
          final ox = cx + d * (eyeGap + ew * 0.45);
          final y0 = eyeY + eh * 0.4, y1 = mouthY - 0.5;
          p.poly(
            [
              (ox, y0),
              (ox - d * 2.2, y0),
              (cx + d * 4.5, y1),
              (cx + d * 6.5, y1 - 1.5),
            ],
            soft,
            dither: 0.5,
          );
          p.poly([
            (ox - d * 0.4, y0),
            (ox - d * 1.6, y0),
            (cx + d * 5.2, y1 - 0.6),
            (cx + d * 6.0, y1 - 1.4),
          ], ink);
        }
      case 'paintWhite':
        break;
      case 'frecklesNose':
        for (final (i, x) in [-5.5, -3.5, -1.5, 0.5, 2.5, 4.5].indexed) {
          dot(cx + x, cheekY - 2.4 + (i.isEven ? 0 : 1.2), freckle);
        }
      case 'frecklesHeavy':
        for (final d in [-1.0, 1.0]) {
          for (final (fx, fy) in [
            (-3.0, -2.0),
            (-1.0, -3.2),
            (1.2, -1.4),
            (3.2, -2.8),
            (-2.2, 0.4),
            (0.4, 1.0),
            (2.8, 0.2),
            (4.6, -0.8),
          ]) {
            dot(cheek(d) + fx * d, cheekY + fy, freckle);
          }
        }
      case 'moleEye':
        dot(cx + eyeGap + ew * 0.28, eyeY + eh / 2 + 2.6, mole);
      case 'moleLip':
        dot(cx - 5.2, mouthY + 1.6, mole);
      case 'moleCheek':
        dot(cheek(1) + 3.4, cheekY + 3.4, mole);
      case 'stripes':
        for (final d in [-1.0, 1.0]) {
          for (final o in [0.0, 2.6]) {
            p.line(
              cheek(d) - d * 2.6,
              cheekY - 1.4 + o,
              cheek(d) + d * 3.4,
              cheekY - 0.2 + o,
              paint,
              width: 1.3,
            );
          }
        }
      case 'whiskers':
        for (final d in [-1.0, 1.0]) {
          for (final (dy0, dy1) in [(-0.4, -2.6), (0.6, 0.6), (1.6, 3.6)]) {
            p.line(
              cheek(d) - d * 0.5,
              cheekY + dy0,
              cheek(d) + d * 5.5,
              cheekY + dy1,
              mixColor(c.line, c.skinShade, 0.2),
              width: 1,
            );
          }
        }
      case 'star':
        final x = cheek(1).roundToDouble() + 1.5,
            y = cheekY.roundToDouble() + 1.5;
        p.rect(x - 0.5, y - 2.5, x + 0.5, y + 2.5, paint);
        p.rect(x - 2.5, y - 0.5, x + 2.5, y + 0.5, paint);
        p.rect(x - 1.5, y - 1.5, x + 1.5, y + 1.5, paint);
        p.rect(
          x - 0.5,
          y - 0.5,
          x + 0.5,
          y + 0.5,
          mixColor(paint, 0xFFFFFFFF, 0.6),
        );
      case 'heart':
        final x = cheek(-1).roundToDouble() - 1, y = cheekY.roundToDouble() + 1;
        p.rect(x - 2, y - 1, x, y + 1, paint);
        p.rect(x + 1, y - 1, x + 3, y + 1, paint);
        p.rect(x - 2, y, x + 3, y + 1, paint);
        p.rect(x - 1, y + 1, x + 2, y + 2, paint);
        p.rect(x, y + 2, x + 1, y + 3, paint);
      case 'plaster':
        // Across the bridge of the nose: a strip, its pad in the middle.
        final y = ((eyeY + noseY) / 2 + 1).roundToDouble();
        const strip = 0xFFF0E2C4, pad = 0xFFDCC8A0;
        p.rect(cx - 4, y - 1, cx + 4, y + 1, strip);
        p.rect(cx - 1.5, y - 1, cx + 1.5, y + 1, pad);
        p.rect(cx - 4, y + 1, cx + 4, y + 1.6, c.skinShade);
      case 'scar':
        final x = cheek(1) + 1, col = mixColor(c.skinShade, 0xFF9A4040, 0.5);
        p.line(x - 2, cheekY - 2.6, x + 1.6, cheekY + 3, col, width: 1);
        p.line(x - 1.6, cheekY + 0.4, x + 0.8, cheekY - 0.6, col, width: 1);
      case 'sweatDrop':
        // A bead on the character's right temple, beside the eye.
        const tear = 0xFF8FD0FF, light = 0xFFE4F6FF;
        final x = cx - eyeGap - ew * 0.5 - 3.2, y = eyeY - eh * 0.25;
        p.poly([(x, y - 3.2), (x + 1.8, y + 0.6), (x - 1.8, y + 0.6)], tear);
        p.ellipse(x, y + 0.7, 1.8, 1.7, tear);
        p.rect(x - 1, y - 0.2, x, y + 1, light);
      case 'stitches':
        // A seam across each cheek: a line with short ticks through it.
        final ink = mixColor(c.line, c.skinShade, 0.3);
        for (final d in [-1.0, 1.0]) {
          final x0 = cheek(d) - d * 2.6, x1 = cheek(d) + d * 2.8;
          final y0 = cheekY + 1.2, y1 = cheekY + 2.6;
          p.line(x0, y0, x1, y1, ink, width: 1);
          for (final k in [0.15, 0.5, 0.85]) {
            final x = x0 + (x1 - x0) * k, y = y0 + (y1 - y0) * k;
            p.line(x - 0.4, y - 1.4, x + 0.4, y + 1.4, ink, width: 0.9);
          }
        }
      case 'dripTears':
        // A streak of tear running from under each eye, a drop at its
        // end, painted on (a mark, not a mood).
        final tear = mixColor(0xFF8FD0FF, c.skinShade, 0.25);
        for (final d in oneEye ? [1.0] : [-1.0, 1.0]) {
          final x = (cx + d * (eyeGap - ew * 0.15)).roundToDouble();
          final y0 = eyeY + eh * 0.5 + 1.0, y1 = mouthY + 0.5;
          p.rect(x, y0, x + 1, y1, tear);
          p.ellipse(x + 0.5, y1 + 0.6, 1.4, 1.5, tear);
          p.rect(
            x + 0.1,
            y1,
            x + 0.5,
            y1 + 0.8,
            mixColor(tear, 0xFFFFFFFF, 0.6),
          );
        }
      case 'ticks':
        // Two little slanted ticks high on each cheek.
        final ink = mixColor(c.line, c.skinShade, 0.4);
        for (final d in [-1.0, 1.0]) {
          for (final o in [0.0, 2.2]) {
            final x = cheek(d) + d * (2.0 + o), y = cheekY - 2.2 + o * 0.5;
            p.line(x, y + 1.2, x + d * 0.9, y - 0.8, ink, width: 1);
          }
        }
    }
  }
}

/// Draws [s]'s eye make-up round the eye at ([ex], [ey]): the shadow
/// [under] the eye's own drawing, the liner's wing over it.
void paintEyeMakeup(
  Painter p,
  FacetSpec s,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d, {
  required bool under,
}) {
  final h = s.head, c = s.palette;
  if (h.marks.isEmpty) return;
  if (under && h.marks.contains('shadow')) {
    // A soft wash of colour on the lid, fading out above it.
    final col = mixColor(h.markColor ?? c.accent, c.skin, 0.45);
    final sx = ex + d * 0.8, sy = ey - eh * 0.12;
    p.shape(
      ex - ew,
      ey - eh * 1.2,
      ex + ew,
      sy,
      (x, y) => _inEllipse(x, y, sx, sy, ew * 0.62, eh * 0.74),
      col,
      dither: 0.5,
    );
    p.shape(
      ex - ew,
      ey - eh * 1.2,
      ex + ew,
      sy,
      (x, y) => _inEllipse(x, y, sx, sy, ew * 0.54, eh * 0.6),
      col,
    );
  }
  if (!under && h.marks.contains('wings')) {
    if (eye.happy >= 0.5 ||
        eye.spiral >= 0.5 ||
        eye.swap != EyeSwap.none ||
        _lidDown(eye)) {
      return;
    }
    final shut = eye.open < 0.15;
    final ox = ex + d * ew * 0.5, oy = shut ? ey + eh * 0.12 : ey - eh * 0.22;
    p.poly([
      (ox - d * 1.8, oy - 1.0),
      (ox + d * 4.8, oy - eh * 0.36 - 1.6),
      (ox + d * 0.8, oy + 1.4),
    ], c.line);
  }
}

/// Where an emotion's mouth is, whatever it is drawn as: its corners
/// (the character's right, then left), the height of its top and bottom
/// in the middle (the same for a closed line), and whether it is open.
class _Mouth {
  const _Mouth(
    this.xl,
    this.yl,
    this.xr,
    this.yr,
    this.top,
    this.bottom, {
    this.open = false,
  });

  /// A mouth [w] to each side of [cx], its corners at [y].
  const _Mouth.even(
    double cx,
    double w,
    double y,
    this.top,
    this.bottom, {
    this.open = false,
  }) : xl = cx - w,
       xr = cx + w,
       yl = y,
       yr = y;
  final double xl, yl, xr, yr, top, bottom;
  final bool open;
  double get cx => (xl + xr) / 2;
  double get half => (xr - xl) / 2;
}

_Mouth _mouthOf(
  FacetSpec s,
  FaceState look,
  double cx,
  double my,
  double wide,
) {
  switch (look.mouth) {
    case MouthShape.curve:
      final w = 3.6 * wide * look.mouthWidth;
      final curve = look.mouthCurve, skew = look.mouthSkew;
      final open = look.mouthOpen.clamp(0.0, 1.0);
      final yl = my - (curve - skew) * 2.0, yr = my - (curve + skew) * 2.0;
      final mid = my + curve * 1.1;
      if (open < 0.1) return _Mouth(cx - w, yl, cx + w, yr, mid, mid);
      return _Mouth(
        cx - w,
        yl,
        cx + w,
        yr,
        mid - open * 1.4 - (curve > 0 ? curve * 1.3 : 0),
        mid + open * 4.6 + (curve < 0 ? -curve * 0.6 : 0),
        open: true,
      );
    case MouthShape.rest:
      return _Mouth.even(cx, 2.8 * wide, my - 0.3, my + 0.5, my + 0.5);
    case MouthShape.smile:
      return s.head.eyes == EyeStyle.round
          ? _Mouth.even(cx, 6.5, my - 2, my - 2, my + 3.8, open: true)
          : _Mouth.even(cx, 4.6, my - 1.5, my + 1.2, my + 1.2);
    case MouthShape.talk:
      return _Mouth.even(
        cx,
        3.3 * wide,
        my + 0.6,
        my - 2.7,
        my + 3.9,
        open: true,
      );
    case MouthShape.frown:
      return _Mouth.even(cx, 3.4 * wide, my + 1.3, my - 0.1, my - 0.1);
    case MouthShape.smirk:
      return _Mouth(
        cx - 3 * wide,
        my + 0.5,
        cx + 4.4 * wide,
        my - 1.9,
        my + 0.7,
        my + 0.7,
      );
    case MouthShape.pout:
      return _Mouth.even(cx, 2, my + 0.9, my - 0.5, my - 0.5);
    case MouthShape.wavy:
      return _Mouth.even(cx, 4.2, my + 0.2, my + 0.7, my + 0.7);
    case MouthShape.grit:
      return _Mouth.even(
        cx,
        4.4 * wide,
        my - 1.6,
        my - 1.6,
        my + 2.2,
        open: true,
      );
    case MouthShape.round:
      return _Mouth.even(cx, 2.3, my + 0.8, my - 2.1, my + 3.7, open: true);
    case MouthShape.wide:
      return _Mouth.even(
        cx,
        3.8 * wide,
        my + 1.2,
        my - 3.2,
        my + 5.6,
        open: true,
      );
    case MouthShape.teeth:
      return _Mouth.even(
        cx,
        5 * wide,
        my - 1.5,
        my - 1.5,
        my + 2.4,
        open: true,
      );
    case MouthShape.shut:
      return _Mouth.even(cx, 2.2 * wide, my + 0.15, my - 0.5, my + 0.8);
    case MouthShape.laugh:
      return _Mouth.even(cx, 6, my - 2.2, my - 2.2, my + 4.4, open: true);
    case MouthShape.wail:
      return _Mouth.even(cx, 4.6, my + 1, my - 1.3, my + 3.8, open: true);
    case MouthShape.yuck:
      return _Mouth.even(cx, 4, my + 1, my + 0.3, my + 0.3);
    case MouthShape.aside:
      return _Mouth(cx + 0.4, my + 0.5, cx + 4.2, my - 0.6, my + 0.2, my + 0.2);
    default:
      final (w, corner, top, bottom, open) =
          gagMouthBox(look.mouth, wide) ?? talkMouthBox(look.mouth, wide)!;
      return _Mouth.even(cx, w, my + corner, my + top, my + bottom, open: open);
  }
}

/// How wide [s]'s mouth style makes every mouth (1: as drawn).
double mouthScale(FacetSpec s) =>
    _baseOf(mouthStyles, s.head.mouthStyle) == 'small' ? 0.7 : 1.0;

/// Draws [look]'s mouth in [s]'s own mouth style, where the style has a
/// drawing of its own for it (the mouths at rest, and a cat's closed
/// smiles); false where it has not: the emotion's mouth is then drawn
/// as ever, and [paintMouthOver] makes it this style's.
bool paintMouthBase(
  Painter p,
  FacetSpec s,
  FaceState look,
  double cx,
  double my,
  double wide,
  int line,
) {
  final kind = _baseOf(mouthStyles, s.head.mouthStyle);
  if (kind == null) return false;
  final m = _mouthOf(s, look, cx, my, wide);
  final rest = look.mouth == MouthShape.rest;
  switch (kind) {
    case 'small':
      if (!rest) return false;
      // A tiny "o": two texels of mouth.
      final x = cx.roundToDouble(), y = (my + 0.4).roundToDouble();
      p.rect(x - 1, y - 1, x + 1, y + 1, 0xFF6E2630);
      p.rect(x - 1, y - 1, x + 1, y, line);
      return true;
    case 'flat':
      if (!rest) return false;
      p.rect(cx - 2.6 * wide, my - 0.1, cx + 2.6 * wide, my + 0.9, line);
      return true;
    case 'cat':
      // An "ω": the lip dips either side of a point in the middle. Any
      // closed mouth that is not turned down.
      final closedCurve =
          look.mouth == MouthShape.curve && !m.open && look.mouthCurve > -0.2;
      final smile = look.mouth == MouthShape.smile && !m.open;
      if (!rest && !closedCurve && !smile) return false;
      final w = math.max(m.half, 3.0), low = m.bottom + 0.9;
      p.path(
        [
          (m.cx - w, m.yl),
          (m.cx - w * 0.5, low),
          (m.cx, low - 1.6),
          (m.cx + w * 0.5, low),
          (m.cx + w, m.yr),
        ],
        line,
        width: 1.15,
      );
      return true;
    default:
      return false;
  }
}

/// What [s]'s mouth and lip styles add to [look]'s mouth once it is
/// drawn: a cat's point in the top lip, a fang, and the lips' make-up
/// round whatever shape the emotion gave the mouth.
void paintMouthOver(
  Painter p,
  FacetSpec s,
  FaceState look,
  double cx,
  double my,
  double wide,
  int line,
) {
  final h = s.head, c = s.palette;
  if (h.mouthStyle == null && h.lips == null) return;
  final m = _mouthOf(s, look, cx, my, wide);
  final style = _baseOf(mouthStyles, h.mouthStyle);
  final pierced = mouthPiercing(h.mouthStyle);
  if (pierced != null) {
    _lipPiercing(p, s, pierced, m, h.mouthJewel ?? const Jewel());
  }
  const white = 0xFFFFFFFF;
  if (style == 'cat' && m.open) {
    // The top lip comes to a point in the open mouth.
    p.poly([
      (m.cx - 1.8, m.top - 0.6),
      (m.cx + 1.8, m.top - 0.6),
      (m.cx, m.top + 1.7),
    ], c.skin);
    p.path(
      [(m.cx - 1.8, m.top), (m.cx, m.top + 1.7), (m.cx + 1.8, m.top)],
      line,
      width: 1,
    );
  }
  if (style == 'fang') {
    // One fang, on the character's left: in an open mouth it hangs from
    // the top; over a closed one it shows below the line.
    final fx = (m.cx + m.half * 0.45).roundToDouble();
    final fy = m.open ? m.top : m.top * 0.55 + m.yr * 0.45 + 0.4;
    p.poly([(fx - 1, fy), (fx + 1, fy), (fx, fy + 2.2)], white);
    if (!m.open) p.rect(fx - 1, fy - 0.5, fx + 1, fy + 0.3, line);
  }
  final lips = h.lips;
  if (lips == null) return;
  final ink = h.lipColor ?? c.lip ?? mixColor(c.blush, 0xFFC0304A, 0.5);
  final w = math.max(1.7, m.half * 0.62);
  // (A tongue hangs over the lower lip in disgust.)
  final lower = look.mouth != MouthShape.yuck;
  final lipY = m.bottom + (m.open ? 0.3 : 0.6);
  bool lowerLip(double x, double y) =>
      y >= lipY && _inEllipse(x, y, m.cx, lipY - 0.4, w, 2.4);
  bool upperLip(double x, double y) =>
      y <= m.top - (m.open ? 0.2 : 0.5) &&
      _inEllipse(x, y, m.cx, m.top + 0.2, w * 1.05, 1.9) &&
      // (The dip of the bow in the middle.)
      !_inEllipse(x, y, m.cx, m.top - 2.0, 0.8, 1.0);
  void fill(bool Function(double, double) f, int col, {double dither = 1}) =>
      p.shape(
        m.cx - w - 1,
        m.top - 3,
        m.cx + w + 1,
        m.bottom + 4,
        f,
        col,
        dither: dither,
      );
  switch (lips) {
    case 'gloss':
      if (lower) {
        fill(lowerLip, ink);
        // The shine: a light on the lip.
        final gx = (m.cx - w * 0.35).roundToDouble();
        p.rect(
          gx,
          lipY + 0.1,
          gx + 1.6,
          lipY + 1.0,
          mixColor(ink, white, 0.75),
        );
      }
      fill(upperLip, mixColor(ink, c.skin, 0.45));
    case 'full':
      if (lower) fill(lowerLip, ink);
      fill(upperLip, shadeColor(ink, 0.82));
    case 'tint':
      if (lower) fill(lowerLip, mixColor(ink, c.skin, 0.35), dither: 0.5);
    case 'line':
      // No colour: the lower lip's outline under the mouth.
      if (lower) {
        p.path(
          [
            (m.cx - w * 0.8, lipY + 0.9),
            (m.cx, lipY + 2.0),
            (m.cx + w * 0.8, lipY + 0.9),
          ],
          mixColor(c.skinShade, c.line, 0.35),
          width: 1,
        );
      }
  }
}

/// Draws the nose style [s] has chosen, its tip at ([cx], [ny]); false if
/// it has chosen none (the eye family's hint is drawn then). The head's
/// own nose still stands out of the face under any of them.
bool paintNose(Painter p, FacetSpec s, double cx, double ny, int skinLight) {
  final h = s.head, c = s.palette;
  final kind = _baseOf(noseStyles, h.noseStyle);
  if (kind == null) return false;
  final ink = mixColor(c.skinShade, c.line, 0.45);
  final w = h.noseW;
  switch (kind) {
    case 'tick':
      // One short slanted stroke beside the tip.
      p.line(cx + 0.5 * w, ny - 1.8, cx + 1.7 * w, ny + 0.6, ink, width: 1);
    case 'wedge':
      // No line at all: a wedge of shade down one side.
      p.poly([
        (cx + 0.3, ny - 4.5 * h.nose),
        (cx + 2.8 * w, ny + 1.1),
        (cx + 0.3, ny + 1.1),
      ], c.skinShade);
      p.rect(cx - 0.9, ny - 1.6, cx + 0.1, ny - 0.6, skinLight);
    case 'button':
      // A little curve under a round tip, a light on it.
      p.path(
        [(cx - 1.9 * w, ny + 0.1), (cx, ny + 1.3), (cx + 1.9 * w, ny + 0.1)],
        ink,
        width: 1,
      );
      p.rect(cx - 0.9, ny - 1.7, cx + 0.3, ny - 0.5, skinLight);
    case 'tip':
      // A tiny open triangle: one side and the underside.
      p.path(
        [
          (cx - 0.1 * w, ny - 2.2),
          (cx + 1.7 * w, ny + 0.9),
          (cx - 1.3 * w, ny + 0.9),
        ],
        ink,
        width: 1,
      );
    case 'bridge':
      // A long line down the bridge, hooked under the tip.
      p.path(
        [
          (cx + 0.9, ny - 7.5 * h.nose),
          (cx + 1.7, ny - 0.4),
          (cx + 0.1, ny + 1.1),
        ],
        ink,
        width: 1,
      );
      p.rect(cx - 1.6 * w, ny + 1.1, cx + 0.2, ny + 1.9, c.skinShade);
    case 'nostrils':
      final y = ny.roundToDouble();
      p.rect(cx - 1.9 * w, y, cx - 1.9 * w + 1, y + 1, ink);
      p.rect(cx + 0.9 * w, y, cx + 0.9 * w + 1, y + 1, ink);
    default:
      break;
  }
  return true;
}

/// Draws the brow style [s] has chosen over the eye at [ex] ([d]: which
/// side), at height [by] (the emotion's raise is in it), tipped by
/// [lift] and bowed by [arch] as the emotion asks; false if it has
/// chosen none (the eye family's brow is drawn then).
bool paintBrow(
  Painter p,
  FacetSpec s,
  double d,
  double ex,
  double by,
  double ew,
  double lift,
  double arch,
  int ink,
) {
  final h = s.head;
  final kind = _baseOf(browStyles, h.browStyle);
  if (kind == null) return false;
  if (kind == 'none') return true;
  // Thickness: the slider, and a little from Size too (a longer brow is
  // a bigger one); arches rise with the brow's length ([ew] has Size in
  // it), so both sliders show on every style.
  final k = h.browThick * (0.7 + 0.3 * h.browSize);
  final inX = ex - d * ew * 0.48, outX = ex + d * ew * 0.56;
  // (The stroke keeps itself at least a texel and a bit thick, more
  // where it runs steep, so it stays one unbroken line on the PS1 page.)
  double w(List<(double, double)> prof, double u, {double floor = 1.15}) =>
      math.max(_browProfile(prof, u) * k, u < 0.85 ? floor : 0);

  switch (kind) {
    case 'thinArch':
      // One fine line, arched high just past the middle, its tail
      // dropping and thinning to a point.
      const prof = [
        (0.0, 0.8),
        (0.1, 1.15),
        (0.35, 1.25),
        (0.6, 1.1),
        (0.8, 0.85),
        (0.93, 0.5),
        (1.0, 0.15),
      ];
      _browStroke(
        p,
        d,
        inX,
        outX + d * 0.8,
        (u) =>
            by +
            0.4 +
            lift * (1 - 2 * u) -
            _browBump(u, 0.55) * (0.2 * ew + arch) +
            0.9 * _browTail(u, 0.55),
        (u) => w(prof, u),
        ink,
        above: 0.5,
        head: (0.35, 0.1),
      );
    case 'thick':
      // Heavy all along, a low broad arch, a blunt tail.
      const prof = [
        (0.0, 2.1),
        (0.1, 2.6),
        (0.35, 2.7),
        (0.6, 2.4),
        (0.85, 1.8),
        (1.0, 1.2),
      ];
      _browStroke(
        p,
        d,
        inX,
        outX,
        (u) =>
            by +
            0.2 +
            lift * (1 - 2 * u) -
            _browBump(u, 0.5) * (0.1 * ew + arch) +
            0.4 * _browTail(u, 0.6),
        (u) => w(prof, u, floor: 1.4),
        ink,
        head: (0.5, 0.2),
        tail: (0.5, 0.1),
      );
    case 'dashes':
      // Short and floating: a rounded stub over the inner half, well
      // above the eye.
      const prof = [(0.0, 1.3), (0.2, 1.9), (0.8, 1.9), (1.0, 1.3)];
      _browStroke(
        p,
        d,
        ex - d * ew * 0.36,
        ex + d * ew * 0.08,
        (u) =>
            by -
            1.6 +
            lift * (0.8 - 1.1 * u) -
            u * arch * 0.6 -
            _browBump(u, 0.5) * (0.05 * ew + 0.4 * arch),
        (u) => w(prof, u),
        ink,
        head: (0.6, 0),
        tail: (0.6, 0),
      );
    case 'straight':
      // A flat bar: it tips with a mood, but never bows.
      const prof = [(0.0, 1.35), (0.15, 1.5), (0.85, 1.5), (1.0, 1.25)];
      _browStroke(
        p,
        d,
        inX,
        outX,
        (u) => by + lift * (1 - 2 * u),
        (u) => w(prof, u, floor: 1.2),
        ink,
        head: (0.25, 0),
        tail: (0.25, 0),
      );
    case 'bushy':
      // Big and full, its top edge broken into tufts leaning out to the
      // temple, its underside a little ragged too.
      const prof = [(0.0, 2.6), (0.2, 3.2), (0.5, 3.0), (0.8, 2.2), (1.0, 0.9)];
      _browStroke(
        p,
        d,
        inX - d * 0.4,
        outX + d * 0.8,
        (u) =>
            by +
            lift * (1 - 2 * u) -
            _browBump(u, 0.45) * (0.12 * ew + arch) +
            0.5 * _browTail(u, 0.6),
        (u) => w(prof, u, floor: 1.5),
        ink,
        n: 12,
        rough: 0.55 + 0.35 * k,
        head: (0.5, 0.3),
      );
    case 'tapered':
      // A wedge: heavy and square at the nose, a point past the temple.
      const prof = [
        (0.0, 2.5),
        (0.15, 2.6),
        (0.5, 1.8),
        (0.85, 0.8),
        (1.0, 0.1),
      ];
      _browStroke(
        p,
        d,
        inX,
        outX + d * 1.2,
        (u) =>
            by +
            lift * (1 - 2 * u) -
            _browBump(u, 0.45) * (0.07 * ew + 0.8 * arch) +
            0.2 * u,
        (u) => w(prof, u),
        ink,
        above: 0.55,
        head: (0.2, 0),
      );
    case 'flatGlare':
      // A heavy flat bar sitting low on the eye, its inner end pressed
      // lower still and cut off sharp: a glare at rest.
      const prof = [(0.0, 1.9), (0.5, 1.9), (0.9, 1.7), (1.0, 1.4)];
      _browStroke(
        p,
        d,
        inX,
        outX,
        (u) => by + 1.8 - 0.8 * u + lift * (1 - 2 * u),
        (u) => w(prof, u, floor: 1.3),
        ink,
        head: (0.7, 0.7 * k),
        tail: (0.3, -0.2),
      );
    case 'worried':
      // The inner end lifted and curling up, the rest sloping down to
      // a thin outer end: worry at rest.
      const prof = [
        (0.0, 1.1),
        (0.15, 1.6),
        (0.4, 1.6),
        (0.75, 1.2),
        (1.0, 0.5),
      ];
      _browStroke(
        p,
        d,
        inX,
        outX,
        (u) =>
            by +
            lift * (1 - 2 * u) -
            1.7 * math.pow(1 - u, 1.6) +
            0.9 * u -
            _browBump(u, 0.3) * (0.04 * ew + arch),
        (u) => w(prof, u),
        ink,
        head: (0.4, -0.4),
      );
    default:
      break;
  }
  return true;
}

/// [prof]'s value at [u]: straight between its (u, value) points.
double _browProfile(List<(double, double)> prof, double u) {
  for (var i = 1; i < prof.length; i++) {
    final (u0, t0) = prof[i - 1];
    final (u1, t1) = prof[i];
    if (u <= u1) return t0 + (t1 - t0) * (u - u0) / (u1 - u0);
  }
  return prof.last.$2;
}

/// A hump from 0 at both ends to 1 at [peak] (u from 0 to 1).
double _browBump(double u, double peak) {
  final v = math.pow(u, math.log(0.5) / math.log(peak)).toDouble();
  return 4 * v * (1 - v);
}

/// 0 up to [from], then easing up to 1 at the end.
double _browTail(double u, double from) =>
    u > from ? math.pow((u - from) / (1 - from), 2).toDouble() : 0.0;

/// A brow drawn round its middle line: from its head at [inX] to its
/// tail at [outX], [spine] its height and [thick] its thickness along u
/// (0 at the head, 1 at the tail), [above] of it over the line. [head]
/// and [tail] are the points capping its ends (out past them, and down),
/// [n] the pieces it is cut in; [rough] breaks its top edge into tufts
/// (and its underside a little) leaning out to the temple.
void _browStroke(
  Painter p,
  double d,
  double inX,
  double outX,
  double Function(double u) spine,
  double Function(double u) thick,
  int ink, {
  double above = 0.45,
  (double, double) head = (0.45, 0),
  (double, double)? tail,
  int n = 10,
  double rough = 0,
}) {
  final top = <(double, double)>[], under = <(double, double)>[];
  for (var i = 0; i <= n; i++) {
    final u = i / n;
    final x = inX + (outX - inX) * u, y = spine(u);
    // Its height across (it is measured straight up and down): where it
    // runs steep it needs more to stay one line of touching texels.
    final u0 = math.max(u - 0.02, 0.0), u1 = math.min(u + 0.02, 1.0);
    final slope = ((spine(u1) - spine(u0)) / ((outX - inX).abs() * (u1 - u0)))
        .abs();
    final t = math.max(
      thick(u),
      u < 0.85 ? slope + 0.6 : math.min(slope * 0.9, 1.3) * (1 - u) * 6.6,
    );
    final tuft = rough > 0 && i.isOdd && i < n ? rough * (1 - 0.5 * u) : 0.0;
    top.add((x + d * tuft * 0.6, y - t * above - tuft));
    under.add((x, y + t * (1 - above) + (tuft > 0 ? 0 : rough * 0.3)));
  }
  p.poly([
    ...top,
    if (tail != null) (outX + d * tail.$1, spine(1) + tail.$2),
    ...under.reversed,
    (inX - d * head.$1, spine(0) + head.$2),
  ], ink);
}

/// Draws the highlight style [s] has chosen in an iris at ([ix], [iy]),
/// [irx] by [iry]; false if it has chosen none (the eye style then draws
/// its own).
bool paintHighlight(
  Painter p,
  FacetSpec s,
  double ix,
  double iy,
  double irx,
  double iry,
) {
  final kind = s.head.highlight;
  if (kind == null) return false;
  // (On whole texels: a highlight is two or three texels on the PS1 page.)
  final hx = (ix - irx * 0.45).roundToDouble() + 0.5,
      hy = (iy - iry * 0.45).roundToDouble() + 0.5;
  switch (kind) {
    case 'star':
      p.rect(hx - 0.5, hy - 2.5, hx + 0.5, hy + 2.5, _white);
      p.rect(hx - 2.5, hy - 0.5, hx + 2.5, hy + 0.5, _white);
      p.rect(hx - 1.5, hy - 1.5, hx + 1.5, hy + 1.5, _white, opacity: 0.5);
      p.rect(
        ix + irx * 0.4,
        iy + iry * 0.45,
        ix + irx * 0.4 + 1,
        iy + iry * 0.45 + 1,
        _white,
      );
    case 'double':
      p.ellipse(hx, hy, 1.5, 1.5, _white);
      p.ellipse(ix + irx * 0.4, iy + iry * 0.42, 1.0, 1.0, _white);
    case 'window':
      for (final (dx, dy) in [
        (-1.5, -1.5),
        (0.5, -1.5),
        (-1.5, 0.5),
        (0.5, 0.5),
      ]) {
        p.rect(hx + dx, hy + dy, hx + dx + 1.2, hy + dy + 1.2, _white);
      }
    case 'crescent':
      p.shape(
        ix - irx,
        iy,
        ix + irx,
        iy + iry,
        (x, y) =>
            _inEllipse(x, y, ix, iy, irx * 0.8, iry * 0.82) &&
            !_inEllipse(x, y, ix, iy - iry * 0.3, irx * 0.85, iry * 0.8),
        _white,
      );
    default:
      break;
  }
  return true;
}

/// Draws the pupil style [s] has chosen in an iris at ([ix], [iy]), [irx]
/// by [iry] (the iris's own middle, where its pupil goes), kept to
/// [inside]; false if it has chosen none (the eye style then draws its
/// own). [ink] is the pupil's colour.
bool paintPupil(
  Painter p,
  FacetSpec s,
  bool Function(double x, double y) inside,
  double ix,
  double iy,
  double irx,
  double iry,
  int ink,
) {
  final kind = s.head.pupil;
  if (kind == null) return false;
  final x0 = ix - irx - 1, x1 = ix + irx + 1;
  final y0 = iy - iry - 1, y1 = iy + iry + 1;
  switch (kind) {
    case 'dot':
      // A small round pupil: a texel of it on the PS1 page at least, and
      // smaller than the shapes' own (so it shows on small eyes too).
      final rx = math.max(irx * 0.18, 0.55), ry = math.max(iry * 0.2, 0.55);
      p.shape(
        x0,
        y0,
        x1,
        y1,
        (x, y) => inside(x, y) && _inEllipse(x, y, ix, iy, rx, ry),
        ink,
      );
    case 'slit':
      // A cat's slit: a tall lens, a texel wide in the middle.
      final h = iry * 0.82, w = math.max(irx * 0.18, 0.6);
      p.shape(x0, y0, x1, y1, (x, y) {
        final dy = (y - iy).abs() / h;
        if (dy > 1) return false;
        return inside(x, y) && (x - ix).abs() <= w * (1 - dy * dy) + 0.3;
      }, ink);
    case 'star':
      // A four-point star: its points reach most of the way out.
      final a = math.max(irx * 0.78, 1.5), b = math.max(iry * 0.8, 1.5);
      p.shape(x0, y0, x1, y1, (x, y) {
        final dx = ((x - ix) / a).abs(), dy = ((y - iy) / b).abs();
        if (dx > 1 || dy > 1) return false;
        return inside(x, y) && math.pow(dx, 2 / 3) + math.pow(dy, 2 / 3) <= 1;
      }, ink);
    default:
      return false;
  }
  return true;
}

/// Draws the under-eye style [id] for the eye at ([ex], [ey]).
void paintUnderEye(
  Painter p,
  FacetSpec s,
  String id,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  if (id == 'none') return;
  final c = s.palette;
  final rx = ew / 2, ry = eh / 2;
  final ink = mixColor(c.skinShade, c.line, 0.45);
  final y = ey + ry;
  switch (id) {
    case 'hatch':
      // Three short slanted strokes under the outer half.
      for (final k in [0.05, 0.42, 0.8]) {
        final x = ex + d * rx * k;
        p.line(x + d * 0.9, y + 1.6, x - d * 0.6, y + 3.8, ink, width: 1);
      }
    case 'softLid':
      p.path(
        [
          (ex - d * rx * 0.75, y + 1.2),
          (ex - d * rx * 0.1, y + 2.1),
          (ex + d * rx * 0.6, y + 1.9),
          (ex + d * rx * 1.0, y + 0.9),
        ],
        mixColor(c.skinShade, c.line, 0.25),
        width: 1,
      );
    case 'bags':
      // A dark crescent, well under the eye, and its crease.
      final dark = mixColor(c.skinShade, 0xFF4A3A5C, 0.35);
      p.shape(
        ex - rx,
        y + 0.8,
        ex + rx,
        y + 5.2,
        (px, py) =>
            _inEllipse(px, py, ex, y + 1.4, rx * 0.85, 3.4) &&
            !_inEllipse(px, py, ex, y + 0.2, rx * 0.95, 2.6),
        dark,
      );
      p.path(
        [
          (ex - d * rx * 0.75, y + 2.6),
          (ex, y + 4.6),
          (ex + d * rx * 0.8, y + 2.8),
        ],
        mixColor(dark, c.line, 0.5),
        width: 1,
      );
    case 'blushHatch':
      final bx = ex + d * rx * 0.25, by = y + 4.2;
      p.ellipse(bx, by, rx * 0.95, 2.2, c.blush, dither: 0.5);
      for (final o in [-3.0, -1.0, 1.0, 3.0]) {
        p.line(
          bx + o + 0.9,
          by - 1.7,
          bx + o - 0.9,
          by + 1.7,
          mixColor(c.blush, 0xFF6E2630, 0.4),
          width: 1,
        );
      }
    case 'lowerLashes':
      for (final k in [0.35, 0.65, 0.92]) {
        final x = ex + d * rx * k;
        p.line(
          x,
          y + 0.6,
          x + d * 1.1,
          y + 2.6,
          s.head.lashColor ?? c.line,
          width: 1,
        );
      }
  }
}

/// Whether a mood has brought the upper lid well down at the outer
/// corner: wings and lashes drawn up from the open eye's corner would
/// stand clear of the lid, so they are left off.
bool _lidDown(EyeState e) =>
    e.lidOut + (e.open < 1 ? (1 - e.open) * 0.9 : 0) > 0.3;

/// The lower lid pushed up by a smile, for eyes with whites: skin over
/// the bottom of the eye, and the lid's line.
void _cheeks(
  Painter p,
  FacetPalette c,
  double ex,
  double ey,
  double rx,
  double ry,
) {
  p.shape(
    ex - rx - 2,
    ey + ry * 0.4,
    ex + rx + 2,
    ey + ry + 2.5,
    (x, y) => !_inEllipse(x, y, ex, ey - ry * 0.9, rx * 1.6, ry * 1.62),
    c.skin,
  );
  p.path(
    [
      (ex - rx * 0.8, ey + ry * 0.5),
      (ex, ey + ry * 0.74),
      (ex + rx * 0.8, ey + ry * 0.5),
    ],
    mixColor(c.skinShade, c.line, 0.5),
    width: 1,
  );
}

/// An iris: a dark rim, deep at the top, bright low down, a pupil.
/// Returns nothing; [inside] keeps it to the eye's white.
void _iris(
  Painter p,
  int eye,
  bool Function(double x, double y) inside,
  double ix,
  double iy,
  double irx,
  double iry, {
  double pupilX = 0.36,
  double pupilY = 0.4,
  double glow = 0.42,
  FacetSpec? spec,
  double? pupilAt,
}) {
  // (Where the pupil's middle is: a little above the iris's, or lower
  // where a lid would hide it.)
  final py = pupilAt ?? iy - iry * 0.08;
  bool rim(double x, double y) =>
      inside(x, y) && _inEllipse(x, y, ix, iy, irx, iry);
  bool inner(double x, double y) =>
      inside(x, y) && _inEllipse(x, y, ix, iy, irx - 0.9, iry - 0.9);
  final x0 = ix - irx - 1,
      x1 = ix + irx + 1,
      y0 = iy - iry - 1,
      y1 = iy + iry + 1;
  p.shape(x0, y0, x1, y1, rim, shadeColor(eye, 0.34));
  p.shape(x0, y0, x1, y1, inner, eye);
  p.shape(x0, y0, x1, iy - iry * 0.05, inner, shadeColor(eye, 0.58));
  p.shape(x0, iy + iry * glow, x1, y1, inner, mixColor(eye, _white, 0.5));
  final pupil = shadeColor(eye, 0.16);
  if (spec != null && paintPupil(p, spec, inner, ix, py, irx, iry, pupil)) {
    return;
  }
  p.shape(
    x0,
    y0,
    x1,
    y1,
    (x, y) =>
        inner(x, y) && _inEllipse(x, y, ix, py, irx * pupilX, iry * pupilY),
    pupil,
  );
}

// ---------------------------------------------------------------------------
// glossy80s

/// Big, glossy 80s eyes: tall, a heavy lashed lid, a huge iris in bands
/// of colour with layered highlights and a star in it.
void _glossy(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.06, ry = eh / 2 * 1.08;
  void lashes(double y) {
    if (!s.head.ownLashes) return;
    for (final (k, len) in [(0.55, 2.4), (0.85, 3.0), (1.05, 2.4)]) {
      p.poly([
        (ex + d * rx * (k - 0.16), y - ry * (1.02 - k * 0.5)),
        (ex + d * (rx * k + len), y - ry * (1.25 - k * 0.55) - 1),
        (ex + d * rx * (k + 0.1), y - ry * (0.8 - k * 0.5)),
      ], s.head.lashOr(c.line));
    }
  }

  if (mode == EyeMode.shut) {
    p.path(
      [
        (ex - rx, ey + ry * 0.05),
        (ex - rx * 0.5, ey + ry * 0.45),
        (ex + rx * 0.5, ey + ry * 0.45),
        (ex + rx, ey + ry * 0.05),
      ],
      c.line,
      width: 1.8,
    );
    if (s.head.ownLashes) {
      for (final k in [0.3, 0.65, 1.0]) {
        p.line(
          ex + d * rx * k,
          ey + ry * 0.3,
          ex + d * (rx * k + 1.4),
          ey + ry * 0.75,
          s.head.lashOr(c.line),
        );
      }
    }
    return;
  }
  bool white(double x, double y) =>
      _inEllipse(x, y, ex, ey + 0.8, rx - 0.3, ry - 0.8);
  // The lid: a thick dark arch, lashes sweeping out from its corner.
  p.shape(
    ex - rx - 1.5,
    ey - ry - 1.5,
    ex + rx + 1.5,
    ey + ry * 0.1,
    (x, y) => _inEllipse(x, y, ex, ey, rx + 1, ry + 1.2),
    c.line,
  );
  if (!_lidDown(eye)) lashes(ey);
  p.shape(ex - rx, ey - ry, ex + rx, ey + ry + 1, white, _white);
  p.shape(ex - rx, ey - ry, ex + rx, ey - ry * 0.45, white, _shade);
  final ix = ex - d * 0.3 + look.gazeX, iy = ey + 0.9 + look.gazeY;
  final irx = ew * 0.37 * eye.pupil, iry = eh * 0.45 * eye.pupil;
  _iris(p, c.eye, white, ix, iy, irx, iry, glow: 0.3, spec: s);
  // A band of light across the iris, under the pupil.
  p.shape(
    ix - irx,
    iy + iry * 0.12,
    ix + irx,
    iy + iry * 0.3,
    (x, y) => white(x, y) && _inEllipse(x, y, ix, iy, irx - 0.9, iry - 0.9),
    mixColor(c.eye, _white, 0.25),
  );
  if (!paintHighlight(p, s, ix, iy, irx, iry)) {
    if (p.middleEye) {
      // (A middle eye: the big oval high on the middle line, the small
      // round one low on it; no star.)
      final mx = ex + look.gazeX;
      p.ellipse(mx, iy - iry * 0.5, irx * 0.44, iry * 0.34, _white);
      p.ellipse(mx, iy + iry * 0.55, 1.1, 1.1, _white);
    } else {
      // Layered lights: a big oval, a small round one, and a star.
      p.ellipse(ix - irx * 0.4, iy - iry * 0.5, irx * 0.44, iry * 0.34, _white);
      p.ellipse(ix + irx * 0.42, iy + iry * 0.5, 1.1, 1.1, _white);
      final sx = (ix + irx * 0.4).roundToDouble() + 0.5,
          sy = (iy - iry * 0.42).roundToDouble() + 0.5;
      p.rect(sx - 0.5, sy - 1.5, sx + 0.5, sy + 1.5, _white);
      p.rect(sx - 1.5, sy - 0.5, sx + 1.5, sy + 0.5, _white);
    }
  }
  // The lower lid, and two little lashes under its outer end. (A middle
  // eye keeps the upper lashes, a fan at each corner, and no lower ones:
  // mirrored, they would ring the whole eye.)
  p.path(
    [
      (ex - d * rx * 0.3, ey + ry + 0.4),
      (ex + d * rx * 0.4, ey + ry + 0.5),
      (ex + d * rx * 0.9, ey + ry * 0.7),
    ],
    mixColor(c.skinShade, c.line, 0.5),
    width: 1,
  );
  if (s.head.ownLashes && !p.middleEye) {
    for (final k in [0.55, 0.85]) {
      p.line(
        ex + d * rx * k,
        ey + ry * 0.92,
        ex + d * (rx * k + 1),
        ey + ry * 0.92 + 1.6,
        s.head.lashOr(c.line),
      );
    }
  }
  if (mode == EyeMode.cheeks) _cheeks(p, c, ex, ey, rx, ry);
}

// ---------------------------------------------------------------------------
// narrow90s

/// Sharp, narrow 90s eyes: long and low under a heavy slanted lid with a
/// winged, lashed corner; a small iris half under the lid.
void _narrow(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.14, ry = eh / 2 * 0.62;
  final inX = ex - d * rx, outX = ex + d * rx;
  void wing() {
    if (!s.head.ownLashes) return;
    p.poly([
      (outX - d * 1.5, ey - ry * 0.9),
      (outX + d * 3.2, ey - ry * 1.7 - 1),
      (outX + d * 0.6, ey - ry * 0.1),
    ], s.head.lashOr(c.line));
    p.line(
      outX - d * 0.3,
      ey + ry * 0.3,
      outX + d * 2.2,
      ey + ry * 0.1,
      s.head.lashOr(c.line),
    );
  }

  if (mode == EyeMode.shut) {
    p.path(
      [(inX, ey + ry * 0.5), (ex, ey + ry * 0.75), (outX, ey - ry * 0.2)],
      c.line,
      width: 1.6,
    );
    wing();
    return;
  }
  final squint = mode == EyeMode.cheeks ? 0.6 : 1.0;
  final shape = [
    (inX, ey + ry * 0.15),
    (ex - d * rx * 0.25, ey - ry * 0.85),
    (outX, ey - ry * 1.05),
    (outX - d * 0.6, ey + ry * 0.25 * squint),
    (ex + d * rx * 0.1, ey + ry * 0.95 * squint),
    (inX + d * 1.6, ey + ry * 0.75 * squint),
  ];
  bool white(double x, double y) => _inPoly(shape, x, y);
  // The lid: one heavy stroke, two texels thick, rising to the wing.
  // (Its tail past the corner goes when a mood brings the lid down.)
  final tail = _lidDown(eye) ? 0.0 : 1.6;
  p.poly([
    (inX - d * 0.8, ey + ry * 0.15 - 0.6),
    (ex - d * rx * 0.25, ey - ry * 0.85 - 2),
    (outX + d * tail, ey - ry * 1.05 - 2),
    (outX + d * tail * 0.75, ey + ry * 0.2 * tail / 1.6),
    (outX - d * 0.4, ey - ry * 1.05 + 0.6),
    (ex - d * rx * 0.25, ey - ry * 0.85 + 0.5),
    (inX, ey + ry * 0.15 + 0.9),
  ], c.line);
  if (!_lidDown(eye)) wing();
  p.shape(ex - rx - 1, ey - ry * 1.2, ex + rx + 1, ey + ry + 1, white, _white);
  p.shape(
    ex - rx - 1,
    ey - ry * 1.2,
    ex + rx + 1,
    ey - ry * 0.35,
    white,
    _shade,
  );
  final ix = ex - d * 0.4 + look.gazeX, iy = ey - ry * 0.05 + look.gazeY;
  final ir = math.min(rx * 0.5, ry * 1.25) * eye.pupil;
  _iris(p, c.eye, white, ix, iy, ir, ir * 1.1, glow: 0.35, spec: s);
  if (!paintHighlight(p, s, ix, iy, ir, ir)) {
    // One cold slit of light.
    final hx = (ix - ir * 0.6).roundToDouble(),
        hy = (iy - ir * 0.55).roundToDouble();
    p.rect(hx, hy, hx + 2, hy + 1, _white);
    p.rect(hx + 1, hy + 1, hx + 2, hy + 2, _white);
  }
  p.line(
    ex - d * rx * 0.2,
    ey + ry * squint + 0.5,
    outX - d * 0.6,
    ey + ry * 0.35 * squint + 0.4,
    mixColor(c.skinShade, c.line, 0.55),
    width: 1,
  );
}

// ---------------------------------------------------------------------------
// chibiDot

/// Chibi eyes: a tall dark dot with one light in it, and a line for the
/// lid. No whites.
void _dot(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex0,
  double ey0,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final ex = ex0.roundToDouble(), ey = ey0.roundToDouble();
  final rx = (ew * 0.27).roundToDouble(), ry = (eh * 0.4).roundToDouble();
  if (mode != EyeMode.open) {
    // Shut: a line, arching up in a smile.
    final up = mode == EyeMode.cheeks ? -1.0 : 1.0;
    p.path(
      [
        (ex - rx * 1.5, ey + up * 1.2),
        (ex, ey - up * 1.2),
        (ex + rx * 1.5, ey + up * 1.2),
      ],
      c.line,
      width: 1.6,
    );
    return;
  }
  final k = 0.75 + 0.25 * eye.pupil;
  final dx = ex + look.gazeX * 0.8, dy = ey + 1 + look.gazeY * 0.8;
  final ink = mixColor(c.line, c.eye, 0.18);
  p.ellipse(dx, dy, rx * k, ry * k, ink);
  // A glow of the eye's colour low in it; a light on top.
  p.shape(
    dx - rx,
    dy + ry * 0.2,
    dx + rx,
    dy + ry,
    (x, y) => _inEllipse(x, y, dx, dy + ry * 0.15, rx * k * 0.7, ry * k * 0.7),
    mixColor(c.eye, ink, 0.35),
  );
  if (!paintHighlight(p, s, dx, dy, rx * k, ry * k)) {
    if (p.middleEye) {
      // (A middle eye: the one light, high on the middle line.)
      final mx = (ex + look.gazeX * 0.8).roundToDouble();
      p.rect(mx - 1, dy - ry * 0.7, mx + 1, dy - ry * 0.7 + 2, _white);
    } else {
      p.rect(
        dx - rx * 0.6,
        dy - ry * 0.7,
        dx - rx * 0.6 + 2,
        dy - ry * 0.7 + 2,
        _white,
      );
      p.rect(
        dx + rx * 0.2,
        dy + ry * 0.3,
        dx + rx * 0.2 + 1,
        dy + ry * 0.3 + 1,
        _white,
      );
    }
  }
  // The lid: a short curved line, flicked at the corner. (A middle eye:
  // a rounder arch, the same both ends, and no flick.)
  p.path(
    p.middleEye
        ? [
            (ex - d * rx * 1.6, ey - ry * 0.8),
            (ex - d * rx * 0.8, ey - ry * 1.08),
            (ex, ey - ry * 1.15),
            (ex + d * rx * 0.8, ey - ry * 1.08),
            (ex + d * rx * 1.6, ey - ry * 0.8),
          ]
        : [
            (ex - d * rx * 1.5, ey - ry * 0.75),
            (ex, ey - ry * 1.15),
            (ex + d * rx * 1.7, ey - ry * 0.8),
          ],
    c.line,
    width: 1.3,
  );
  if (s.head.ownLashes && !_lidDown(eye) && !p.middleEye) {
    p.line(
      ex + d * rx * 1.7,
      ey - ry * 0.8,
      ex + d * (rx * 1.7 + 1.6),
      ey - ry * 1.15,
      s.head.lashOr(c.line),
    );
  }
}

// ---------------------------------------------------------------------------
// heavyLid

/// Heavy-lidded eyes: the lid lies flat across the top third, a crease
/// above it; a half-moon of iris below. Cool, or sleepy.
void _heavy(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.04, ry = eh / 2 * 0.84;
  final inX = ex - d * rx, outX = ex + d * rx;
  final lid = (ey - ry * 0.22).roundToDouble();
  void crease() => p.path(
    [
      (inX + d * 0.6, lid - ry * 0.55),
      (ex, lid - ry * 0.85),
      (outX + d * 0.8, lid - ry * 0.5),
    ],
    mixColor(c.skinShade, c.line, 0.4),
    width: 1,
  );
  if (mode == EyeMode.shut) {
    p.path(
      [(inX, lid + ry * 0.5), (ex, lid + ry * 0.8), (outX, lid + ry * 0.45)],
      c.line,
      width: 1.7,
    );
    crease();
    return;
  }
  bool white(double x, double y) =>
      y > lid && _inEllipse(x, y, ex, ey + 0.4, rx - 0.3, ry);
  // The lid's own skin, a shade down, between the crease and its edge.
  p.shape(
    ex - rx,
    lid - ry * 0.7,
    ex + rx,
    lid,
    (x, y) => _inEllipse(x, y, ex, ey + 0.4, rx + 0.4, ry + 1.4),
    mixColor(c.skin, c.skinShade, 0.55),
  );
  crease();
  p.shape(ex - rx, lid, ex + rx, ey + ry + 1.5, white, _white);
  p.shape(ex - rx, lid, ex + rx, lid + 1.6, white, _shade);
  final ix = ex - d * 0.3 + look.gazeX, iy = ey + 0.3 + look.gazeY;
  final irx = ew * 0.33 * eye.pupil, iry = eh * 0.4 * eye.pupil;
  // (The pupil sits low enough to show under the heavy lid's edge.)
  _iris(
    p,
    c.eye,
    white,
    ix,
    iy,
    irx,
    iry,
    glow: 0.38,
    spec: s,
    // (A low, wide pupil, so a slit, dot or star in its place still
    // shows.)
    pupilX: 0.6,
    pupilY: 0.26,
    pupilAt: math.max(iy - iry * 0.08, lid + 1 + iry * 0.5),
  );
  if (!paintHighlight(p, s, ix, iy + iry * 0.35, irx, iry)) {
    final hx = (ix - irx * 0.6).roundToDouble(),
        hy = (iy + iry * 0.1).roundToDouble();
    p.rect(hx, hy, hx + 2, hy + 1.2, _white);
  }
  // The lid's heavy edge, dipping at the outer corner; one flick.
  p.poly([
    (inX - d * 0.8, lid - 1.4),
    (outX + d * 1.4, lid - 1.6),
    (outX + d * 1.6, lid + 1.6),
    (outX - d * 0.2, lid + 0.6),
    (inX, lid + 0.7),
  ], c.line);
  if (s.head.ownLashes && !_lidDown(eye)) {
    p.line(
      outX + d * 1.2,
      lid - 0.6,
      outX + d * 3,
      lid - 1.8,
      s.head.lashOr(c.line),
    );
  }
  p.path(
    [
      (ex - d * rx * 0.5, ey + ry + 0.6),
      (ex + d * rx * 0.2, ey + ry + 0.9),
      (ex + d * rx * 0.9, ey + ry * 0.5),
    ],
    mixColor(c.skinShade, c.line, 0.4),
    width: 1,
  );
  if (mode == EyeMode.cheeks) _cheeks(p, c, ex, ey, rx, ry);
}

// ---------------------------------------------------------------------------
// innocent

/// Round, innocent eyes: a full circle, finely outlined, the iris nearly
/// filling it, two big round lights.
void _innocent(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex0,
  double ey0,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final ex = ex0.roundToDouble(), ey = ey0.roundToDouble();
  final r = (math.min(ew, eh) * 0.53).roundToDouble();
  final ry = r * (eh > ew ? 1.08 : 1.0);
  if (mode != EyeMode.open) {
    final up = mode == EyeMode.cheeks ? -1.0 : 1.0;
    p.path(
      [
        (ex - r, ey + up * ry * 0.3),
        (ex - r * 0.5, ey - up * ry * 0.15),
        (ex + r * 0.5, ey - up * ry * 0.15),
        (ex + r, ey + up * ry * 0.3),
      ],
      c.line,
      width: 1.6,
    );
    return;
  }
  bool white(double x, double y) => _inEllipse(x, y, ex, ey + 0.5, r, ry);
  // A soft ring all round, heavy over the top.
  p.ellipse(
    ex,
    ey + 0.5,
    r + 0.9,
    ry + 0.9,
    mixColor(c.skinShade, c.line, 0.55),
  );
  p.shape(
    ex - r - 2,
    ey - ry - 2,
    ex + r + 2,
    ey - ry * 0.1,
    (x, y) => _inEllipse(x, y, ex, ey + 0.3, r + 1.1, ry + 1.5),
    c.line,
  );
  p.shape(ex - r, ey - ry, ex + r, ey + ry + 1, white, _white);
  p.shape(ex - r, ey - ry, ex + r, ey - ry * 0.55, white, _shade);
  final ix = ex - d * 0.3 + look.gazeX, iy = ey + 0.7 + look.gazeY;
  final ir = r * 0.84 * eye.pupil;
  _iris(
    p,
    c.eye,
    white,
    ix,
    iy,
    ir,
    ir * (ry / r),
    pupilX: 0.3,
    pupilY: 0.32,
    glow: 0.2,
    spec: s,
  );
  if (!paintHighlight(p, s, ix, iy, ir, ir)) {
    if (p.middleEye) {
      // (A middle eye: the one big light, high on the middle line.)
      p.ellipse(
        ex + look.gazeX,
        (iy - ir * 0.42).roundToDouble() + 0.5,
        math.max(2.0, ir * 0.34),
        math.max(2.0, ir * 0.34),
        _white,
      );
    } else {
      p.ellipse(
        (ix - ir * 0.38).roundToDouble() + 0.5,
        (iy - ir * 0.42).roundToDouble() + 0.5,
        // (Bigger than the Two round lights style's, so it still shows.)
        math.max(2.0, ir * 0.34),
        math.max(2.0, ir * 0.34),
        _white,
      );
      p.ellipse(ix + ir * 0.4, iy + ir * 0.45, 1.1, 1.1, _white);
    }
  }
  if (s.head.ownLashes && !_lidDown(eye)) {
    for (final k in [0.72, 1.0]) {
      p.line(
        ex + d * r * k,
        ey - ry * (1.1 - k * 0.5),
        ex + d * (r * k + 1.6),
        ey - ry * (1.35 - k * 0.5),
        s.head.lashOr(c.line),
      );
    }
  }
}

// ---------------------------------------------------------------------------
// catEye

/// Cat eyes: almonds tipped up at the outer corner under a winged line,
/// a tall narrow iris with a slit of a pupil.
void _cat(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {
  final c = s.palette;
  final rx = ew / 2 * 1.08, ry = eh / 2 * 0.84;
  final inX = ex - d * rx, outX = ex + d * rx;
  // (A middle eye: an almond pointed at both corners, each a little
  // lifted and winged, so the mirrored halves meet in one cat's eye.)
  final mid = p.middleEye;
  final cornerY = mid ? ey - ry * 0.1 : ey - ry * 1.0;
  void wing() => p.poly(
    mid
        ? [
            (outX - d * 1.6, cornerY - 0.6),
            (outX + d * 3.2, cornerY - ry * 0.8),
            (outX + d * 0.4, cornerY + ry * 0.4),
          ]
        : [
            (outX - d * 1.6, ey - ry * 0.95),
            (outX + d * 3.4, ey - ry * 1.75),
            (outX + d * 0.4, ey - ry * 0.15),
          ],
    c.line,
  );
  if (mode == EyeMode.shut) {
    p.path(
      mid
          ? [
              (inX, ey + ry * 0.2),
              (ex - rx * 0.5, ey + ry * 0.6),
              (ex + rx * 0.5, ey + ry * 0.6),
              (outX + d, ey + ry * 0.2),
            ]
          : [
              (inX, ey + ry * 0.55),
              (ex, ey + ry * 0.7),
              (outX + d, ey - ry * 0.5),
            ],
      c.line,
      width: 1.6,
    );
    wing();
    return;
  }
  final squint = mode == EyeMode.cheeks ? 0.6 : 1.0;
  final shape = mid
      ? [
          (inX, cornerY),
          (ex - d * rx * 0.5, ey - ry * 0.9),
          (ex, ey - ry),
          (ex + d * rx * 0.5, ey - ry * 0.9),
          (outX + d * 0.6, cornerY),
          (ex + d * rx * 0.55, ey + ry * 0.75 * squint),
          (ex, ey + ry * 0.95 * squint),
          (ex - d * rx * 0.55, ey + ry * 0.75 * squint),
        ]
      : [
          (inX, ey + ry * 0.4),
          (ex - d * rx * 0.2, ey - ry * 0.8),
          (outX + d * 0.6, ey - ry * 1.0),
          (outX - d * 0.9, ey + ry * 0.2 * squint),
          (ex, ey + ry * 0.95 * squint),
          (inX + d * 1.4, ey + ry * 0.85 * squint),
        ];
  bool white(double x, double y) => _inPoly(shape, x, y);
  // The liner: thick along the top, out to the wing.
  p.poly(
    mid
        ? [
            (inX - d * 0.8, cornerY - 0.5),
            (ex - d * rx * 0.5, ey - ry * 0.9 - 1.8),
            (ex, ey - ry - 1.8),
            (ex + d * rx * 0.5, ey - ry * 0.9 - 1.8),
            (outX + d * 1.2, cornerY - 1.2),
            (outX + d * 0.4, cornerY + 0.6),
            (ex + d * rx * 0.5, ey - ry * 0.9 + 0.4),
            (ex, ey - ry + 0.4),
            (ex - d * rx * 0.5, ey - ry * 0.9 + 0.4),
            (inX, cornerY + 0.9),
          ]
        : [
            (inX - d * 0.8, ey + ry * 0.4 - 0.5),
            (ex - d * rx * 0.2, ey - ry * 0.8 - 1.8),
            (outX + d * 1.2, ey - ry * 1.0 - 1.8),
            (outX + d * 0.4, ey - ry * 1.0 + 0.4),
            (ex - d * rx * 0.2, ey - ry * 0.8 + 0.4),
            (inX, ey + ry * 0.4 + 0.9),
          ],
    c.line,
  );
  if (!_lidDown(eye)) wing();
  p.shape(ex - rx - 1, ey - ry * 1.2, ex + rx + 2, ey + ry + 1, white, _white);
  p.shape(
    ex - rx - 1,
    ey - ry * 1.2,
    ex + rx + 2,
    ey - ry * 0.35,
    white,
    _shade,
  );
  final ix = ex + look.gazeX, iy = ey + look.gazeY;
  final irx = ew * 0.25 * eye.pupil, iry = eh * 0.43 * eye.pupil;
  _iris(
    p,
    c.eye,
    white,
    ix,
    iy,
    irx,
    iry,
    // (An almond, wider than the Cat slit pupil style, so that style
    // still shows on these eyes.)
    pupilX: 0.44,
    pupilY: 0.74,
    glow: 0.5,
    spec: s,
  );
  if (!paintHighlight(p, s, ix, iy, irx, iry)) {
    final hx = mid
        ? (ex + look.gazeX).roundToDouble() - 0.7
        : (ix - irx * 0.7).roundToDouble();
    final hy = (iy - iry * 0.6).roundToDouble();
    p.rect(hx, hy, hx + 1.4, hy + 2.4, _white);
  }
  p.line(
    ex - d * rx * 0.1,
    ey + ry * squint + 0.4,
    outX - d * 0.9,
    ey + ry * 0.3 * squint + 0.3,
    mixColor(c.line, c.skinShade, 0.4),
    width: 1,
  );
}

/// The eye styles of the face part library.
const faceEyeParts = <EyePart>[
  EyePart(
    id: 'glossy80s',
    label: 'Big and glossy (80s)',
    style: EyeStyle.tall,
    paint: _glossy,
    lids: glossyLids,
  ),
  EyePart(
    id: 'narrow90s',
    label: 'Sharp and narrow (90s)',
    style: EyeStyle.sharp,
    paint: _narrow,
    lids: narrowLids,
  ),
  EyePart(
    id: 'chibiDot',
    label: 'Chibi dots',
    style: EyeStyle.round,
    paint: _dot,
    lids: dotLids,
    hasPupil: false,
  ),
  EyePart(
    id: 'heavyLid',
    label: 'Heavy-lidded',
    style: EyeStyle.tall,
    paint: _heavy,
    lids: heavyLids,
  ),
  EyePart(
    id: 'innocent',
    label: 'Round and innocent',
    style: EyeStyle.round,
    paint: _innocent,
    lids: innocentLids,
  ),
  EyePart(
    id: 'catEye',
    label: 'Cat eyes',
    style: EyeStyle.sharp,
    paint: _cat,
    lids: catLids,
  ),
  ...faceEyeParts2,
];

/// No eyes at all: nothing is painted where they would be (no lids,
/// lashes, tears or make-up either: see `paintFaceState`).
const noEyes = EyePart(
  id: 'none',
  label: 'None',
  style: EyeStyle.tall,
  paint: _noEye,
  hasPupil: false,
);

void _noEye(
  Painter p,
  FacetSpec s,
  EyeMode mode,
  FaceState look,
  EyeState eye,
  double ex,
  double ey,
  double ew,
  double eh,
  double d,
) {}

/// The nose, brow and mouth styles without a piercing.
List<FaceFeature> get plainNoseStyles => _plain(noseStyles);
// (Without "None": a random face always has brows and a mouth.)
List<FaceFeature> get plainBrowStyles => _plain(browStyles, off: false);
List<FaceFeature> get plainMouthStyles => _plain(mouthStyles, off: false);

List<FaceFeature> _plain(List<FaceFeature> all, {bool off = true}) => [
  for (final f in all)
    if (f.piercing == null && (off || f.id != 'none')) f,
];

/// Whether [h] has no eyes, no brows or no mouth drawn at all.
bool eyesOff(FacetHead h) => h.eyePart == 'none';
bool browsOff(FacetHead h) => _baseOf(browStyles, h.browStyle) == 'none';
bool mouthOff(FacetHead h) => _baseOf(mouthStyles, h.mouthStyle) == 'none';

// ---------------------------------------------------------------------------
// Piercings: painted on the face, where the feature they are in is (a
// lip's follow the mouth as an emotion shapes it; a brow's ride the
// brow). Each is a texel or three on the PS1 page: a stud is a bright
// texel with its shadow, a ring an arc, in the jewel's own shine.

int _jw(Jewel j, double t) => jewelShine(j, t);

/// A ball at ([x], [y]), [r] across, its shadow on [s]'s skin.
void _stud(
  Painter p,
  FacetSpec s,
  Jewel j,
  double x,
  double y, {
  double r = 1.05,
}) {
  final c = s.palette;
  final shade = mixColor(c.skinShade, c.line, 0.35);
  p.ellipse(x + 0.4, y + 0.6, r + 0.2, r + 0.2, shade, opacity: 0.6);
  // (A dark edge, so it reads on any skin.)
  p.ellipse(x, y, r + 0.3, r + 0.3, mixColor(_jw(j, 0), c.line, 0.5));
  switch (j.material) {
    case JewelMaterial.enamel:
      // Colour under a glaze, set in a steel rim.
      const rim = Jewel();
      p.ellipse(x, y, r, r, _jw(rim, 0.7));
      p.ellipse(x, y, r * 0.72, r * 0.72, _jw(j, 0.4));
      p.ellipse(x - 0.1, y - 0.15, r * 0.45, r * 0.4, _jw(j, 0.8));
    case JewelMaterial.acrylic:
      // Clear: the skin shows through its middle, light along its rim.
      p.ellipse(x, y, r, r, _jw(j, 0.8));
      p.ellipse(x + 0.1, y + 0.1, r * 0.7, r * 0.7, c.skin);
      p.ellipse(x + 0.1, y + 0.1, r * 0.7, r * 0.7, _jw(j, 0.4), opacity: 0.5);
      p.rect(x - r * 0.6, y - r * 0.6, x - r * 0.05, y - r * 0.05, _jw(j, 1));
    case JewelMaterial.rubber:
      // Matte: one flat colour, the lower side a little darker.
      p.ellipse(x, y, r, r, _jw(j, 0.2));
      p.ellipse(x - 0.1, y - 0.15, r * 0.8, r * 0.75, _jw(j, 0.6));
    case JewelMaterial.plastic:
      // Even colour and one hard white spot.
      p.ellipse(x, y, r, r, _jw(j, 0.3));
      p.ellipse(x - 0.1, y - 0.1, r * 0.8, r * 0.8, _jw(j, 0.6));
      p.rect(x - r * 0.65, y - r * 0.65, x, y, _jw(j, 1));
    default:
      p.ellipse(x, y, r, r, _jw(j, 0.4));
      p.ellipse(x - 0.12, y - 0.12, r * 0.72, r * 0.72, _jw(j, 0.7));
      p.rect(x - r * 0.6, y - r * 0.6, x - r * 0.05, y - r * 0.05, _jw(j, 1));
  }
}

/// A ring round ([x], [y]), [rx] by [ry], from the angle [a0] round to
/// [a1] (radians, clockwise from the top).
void _ring(
  Painter p,
  FacetSpec s,
  Jewel j,
  double x,
  double y,
  double rx,
  double ry, {
  double a0 = 0,
  double a1 = 2 * math.pi,
  double width = 1.05,
}) {
  final c = s.palette;
  final shade = mixColor(c.skinShade, c.line, 0.35);
  const steps = 10;
  List<(double, double)> arc(double dx, double dy) => [
    for (var i = 0; i <= steps; i++)
      () {
        final a = a0 + (a1 - a0) * i / steps;
        return (x + dx + math.sin(a) * rx, y + dy - math.cos(a) * ry);
      }(),
  ];
  final o = j.material.clear ? 0.72 : 1.0;
  final edge = mixColor(_jw(j, 0), c.line, 0.5);
  for (final (pts, col, op, width) in [
    (arc(0.4, 0.55), shade, 0.5, width + 0.3),
    (arc(0, 0), edge, 1.0, width + 0.7),
    (arc(0, 0), _jw(j, 0.6), o, width),
  ]) {
    for (var i = 0; i + 1 < pts.length; i++) {
      p.line(
        pts[i].$1,
        pts[i].$2,
        pts[i + 1].$1,
        pts[i + 1].$2,
        col,
        width: width,
        opacity: op,
      );
    }
  }
  // A glint on its upper left (rubber has none: its top shine is flat).
  final g = arc(0, 0)[steps ~/ 4];
  p.rect(g.$1 - 0.4, g.$2 - 0.4, g.$1 + 0.3, g.$2 + 0.3, _jw(j, 1));
}

/// A spike from ([x], [y]) [len] along ([dx], [dy]).
void _spike(
  Painter p,
  FacetSpec s,
  Jewel j,
  double x,
  double y,
  double dx,
  double dy,
  double len,
) {
  final l = math.sqrt(dx * dx + dy * dy);
  final ux = dx / l, uy = dy / l;
  p.poly([
    (x - uy * 1.3 - ux * 0.3, y + ux * 1.3 - uy * 0.3),
    (x + uy * 1.3 - ux * 0.3, y - ux * 1.3 - uy * 0.3),
    (x + ux * (len + 0.5), y + uy * (len + 0.5)),
  ], mixColor(_jw(j, 0), s.palette.line, 0.5));
  p.poly([
    (x - uy * 0.9, y + ux * 0.9),
    (x + uy * 0.9, y - ux * 0.9),
    (x + ux * len, y + uy * len),
  ], _jw(j, 0.5));
  p.line(
    x - uy * 0.5,
    y + ux * 0.5,
    x + ux * len,
    y + uy * len,
    _jw(j, 0.95),
    width: 0.6,
  );
}

/// The lip piercing [kind] on the mouth [m].
void _lipPiercing(Painter p, FacetSpec s, String kind, _Mouth m, Jewel j) {
  // Along the lips: t from -1 (the character's right corner) to 1.
  final half = math.max(m.half, 2.6);
  double x(double t) => m.cx + t * half;
  double lower(double t) =>
      m.bottom + ((t < 0 ? m.yl : m.yr) - m.bottom) * t * t;
  double upper(double t) => m.top + ((t < 0 ? m.yl : m.yr) - m.top) * t * t;
  switch (kind) {
    case 'labret':
      _stud(p, s, j, m.cx, lower(0) + 2.4);
    case 'medusa':
      _stud(p, s, j, m.cx, upper(0) - 2.2);
    case 'snakeBites':
      for (final t in [-0.62, 0.62]) {
        _ring(p, s, j, x(t), lower(t) + 1.0, 1.0, 1.25, a0: 1.2, a1: 5.1);
      }
    case 'spiderBites':
      for (final t in [0.42, 0.82]) {
        _stud(p, s, j, x(t), lower(t) + 1.7, r: 0.9);
      }
    case 'angelBites':
      for (final t in [-0.6, 0.6]) {
        _stud(p, s, j, x(t), upper(t) - 1.8, r: 0.9);
      }
    case 'sideSpikes':
      for (final t in [-0.8, 0.8]) {
        _spike(p, s, j, x(t), lower(t) + 1.0, t * 0.35, 1, 2.6);
      }
    case 'lipRing':
      _ring(p, s, j, x(0.55), lower(0.55) + 1.0, 1.1, 1.4, a0: 1.2, a1: 5.1);
    case 'lipRings':
      for (final t in [0.3, 0.72]) {
        _ring(p, s, j, x(t), lower(t) + 1.0, 0.95, 1.3, a0: 1.2, a1: 5.1);
      }
  }
}

/// Draws the piercing of [s]'s nose style, if it has one: the nose's
/// tip is at ([cx], [ny]). Called once the nose is drawn.
void paintNosePiercing(Painter p, FacetSpec s, double cx, double ny) {
  final h = s.head;
  final kind = nosePiercing(h.noseStyle);
  if (kind == null) return;
  final j = h.noseJewel ?? const Jewel();
  final w = h.noseW;
  // (The character's left nostril.)
  final nx = cx + 2.3 * w, nyy = ny + 0.2;
  switch (kind) {
    case 'septumHorseshoe':
      // A "U" under the nose, a ball on each end.
      _ring(p, s, j, cx, ny + 1.5, 1.5, 1.5, a0: 1.75, a1: 4.55);
      _stud(p, s, j, cx - 1.5, ny + 1.3, r: 0.75);
      _stud(p, s, j, cx + 1.5, ny + 1.3, r: 0.75);
    case 'septumRing':
      // A plain ring: all of it that shows under the nose, a bead on it.
      _ring(p, s, j, cx, ny + 1.4, 1.35, 1.7, a0: 1.5, a1: 4.8);
      _stud(p, s, j, cx, ny + 3.1, r: 0.75);
    case 'septumClicker':
      // A wide hinged ring with a row of points on its lower edge.
      _ring(p, s, j, cx, ny + 1.2, 2.0, 1.9, a0: 1.6, a1: 4.7, width: 1.2);
      for (final dx in [-1.5, 0.0, 1.5]) {
        _spike(p, s, j, cx + dx, ny + 2.9 - dx.abs() * 0.5, dx * 0.2, 1, 1.5);
      }
    case 'nostrilStud':
      _stud(p, s, j, nx, nyy - 0.4);
    case 'nostrilHoop':
      _ring(p, s, j, nx - 0.4, nyy + 0.2, 1.2, 1.3, a0: 0.4, a1: 3.6);
    case 'nostrilStar':
      // A little star on a wire: four points.
      p.rect(nx - 0.5, nyy - 2.0, nx + 0.5, nyy + 1.0, _jw(j, 0.6));
      p.rect(nx - 1.5, nyy - 1.0, nx + 1.5, nyy, _jw(j, 0.6));
      p.rect(nx - 0.5, nyy - 1.0, nx + 0.5, nyy, _jw(j, 1));
    case 'bridgeBar':
      // A ball each side of the bridge, between the eyes.
      final y = ny - 7.2 * h.nose;
      _stud(p, s, j, cx - 2.0, y, r: 0.95);
      _stud(p, s, j, cx + 2.0, y, r: 0.95);
  }
}

/// Draws the piercing of [s]'s brow style, if it has one, in the brow
/// over the eye at [ex] (the same brow [paintBrow] is given; only the
/// character's left one is pierced).
void paintBrowPiercing(
  Painter p,
  FacetSpec s,
  double d,
  double ex,
  double by,
  double ew,
  double lift,
  double arch,
) {
  final h = s.head;
  final kind = browPiercing(h.browStyle);
  if (kind == null || d < 0 || browsOff(h)) return;
  final j = h.browJewel ?? const Jewel();
  // Along the brow: k from 0.1 (its middle) to 0.56 (its outer end).
  (double, double) on(double k) {
    final midY = by - lift * 0.2 - arch;
    final u = ((k - 0.1) / 0.46).clamp(0.0, 1.0);
    return (ex + d * ew * k, midY + (by - lift - midY) * u);
  }

  void barbell(double k) {
    final (x, y) = on(k);
    _stud(p, s, j, x - d * 0.3, y - 1.9, r: 0.9);
    _stud(p, s, j, x + d * 0.3, y + 1.9, r: 0.9);
  }

  switch (kind) {
    case 'browBarbell':
      barbell(0.38);
    case 'browDouble':
      barbell(0.27);
      barbell(0.46);
    case 'browRing':
      final (x, y) = on(0.42);
      _ring(p, s, j, x, y + 0.2, 1.0, 2.0);
    case 'browSpikes':
      for (final k in [0.3, 0.46]) {
        final (x, y) = on(k);
        _spike(p, s, j, x, y - 1.0, d * 0.25, -1, 2.4);
        _stud(p, s, j, x, y + 1.8, r: 0.75);
      }
  }
}
