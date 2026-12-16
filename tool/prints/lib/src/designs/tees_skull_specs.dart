/// Skull in specs: our own skull wearing thick round glasses, a nod to the
/// gamer-streetwear tees and stickers of the 2000s (black and white, chunky
/// pixels, a bit of a joke). Our own drawing, no lettering: a boxy skull,
/// round frames with eyes glancing sideways, two nose slits and a jaw
/// hanging open on square teeth.
///
/// A group of its own: ids `skull_specs*`, catalogue `skull_specs`. Every
/// colour is a fixed ink, so the prints also work as stickers.
library;

import '../design.dart';
import '../pen.dart';

typedef _Way = (String, String, List<Ink>);

/// The colourways: classic black and white, then two louder ones.
List<Ink> _inks(int bone, int boneD, int line, int lens, int glint) => [
  Ink('bone', bone),
  Ink('boneD', boneD),
  Ink('line', line),
  Ink('lens', lens),
  Ink('glint', glint),
];

final List<_Way> _ways = [
  (
    '',
    'black and white',
    _inks(0xF2F0E8, 0xA9A8A6, 0x141418, 0xCFDDE6, 0xFFFFFF),
  ),
  (
    'toxic',
    'toxic lime',
    _inks(0xB6F03A, 0x5F9E1C, 0x2A1050, 0xFF4FB0, 0xFFF0FA),
  ),
  (
    'arcade',
    'arcade sunset',
    _inks(0xFFD23C, 0xF0701E, 0x1A1A40, 0x4FE6F0, 0xFFFFFF),
  ),
];

List<PrintDesign> _family(
  String id,
  String title,
  void Function(Pen p) draw,
  String notes, {
  String kind = 'front',
}) => [
  for (final (end, name, inks) in _ways)
    PrintDesign(
      id: end.isEmpty ? id : _withWay(id, end),
      title: '$title, $name',
      catalog: 'skull_specs',
      kind: kind,
      width: kind == 'sleeve' ? 12 : 32,
      height: 32,
      inks: inks,
      bestOn: const ['black', 'white', 'cream'],
      notes: 'Skull in specs. $notes',
      draw: draw,
    ),
];

/// `skull_specs_mark` + `toxic` -> `skull_specs_toxic_mark` (the chest
/// marks keep `_mark` last).
String _withWay(String id, String way) => id.endsWith('_mark')
    ? '${id.substring(0, id.length - 5)}_${way}_mark'
    : '${id}_$way';

final teesSkullSpecs = <PrintDesign>[
  ..._family(
    'skull_specs',
    'Skull in specs (big chest)',
    _drawBig,
    'A big chest print: a boxy skull in thick round glasses, eyes '
        'glancing to one side, the jaw hanging open on square teeth, a '
        'black keyline all round. No words.',
  ),
  ..._family(
    'skull_specs_8bit',
    'Skull in specs, 8-bit',
    _drawEightBit,
    'The same skull as a chunky sprite: every big pixel a little tile '
        '(on the clean version each has a shaded edge).',
  ),
  ..._family(
    'skull_specs_mark',
    'Skull in specs (small chest badge)',
    _drawMark,
    'A small pixel badge on the wearer\'s left chest; the rest is bare.',
  ),
  ..._family(
    'skull_specs_sleeve',
    'Sleeve: skull in specs and falling pixels',
    _drawSleeve,
    'Down the outside of a long sleeve: the little skull at the shoulder, '
        'then pixels breaking up toward the cuff. No letters.',
    kind: 'sleeve',
  ),
];

// ------------------------------------------------------------ pixel skull

/// The skull as a sprite, 15 x 16 cells. o outline, b bone, d bone in
/// shade, g frame, l lens, w glint.
const _sprite = [
  '....ooooooo....',
  '..oobbbbbbboo..',
  '.obbbbbbbbbbbo.',
  'obbbbbbbbbbbbdo',
  'obbgggbbbgggbdo',
  'obgllwgbgllwgdo',
  'obglolggglolgdo',
  'obglllgbglllgdo',
  'obbgggbbbgggbdo',
  'obbbbbobobbbbdo',
  '.obbbbbbbbbbdo.',
  '..obobobobobo..',
  '..ooooooooooo..',
  '...obobobobo...',
  '...odddddddo...',
  '....ooooooo....',
];

/// The little one for a sleeve, 7 x 8 cells.
const _spriteSmall = [
  '.ooooo.',
  'obbbbbo',
  'ggggggg',
  'glgggwg',
  'gggbggg',
  'obbobbo',
  '.obobo.',
  '..ooo..',
];

String _inkOf(String ch) => switch (ch) {
  'b' => 'bone',
  'd' => 'boneD',
  'l' => 'lens',
  'w' => 'glint',
  _ => 'line',
};

/// Draws [rows] with its corner at ([x0], [y0]), [cell] design units a
/// cell. [tiles]: on the clean version each bone cell gets a shaded
/// bottom and right edge (a block of a sprite).
void _cells(
  Pen p,
  List<String> rows,
  double x0,
  double y0,
  double cell, {
  bool tiles = false,
}) {
  for (var r = 0; r < rows.length; r++) {
    for (var k = 0; k < rows[r].length; k++) {
      final ch = rows[r][k];
      if (ch == '.') continue;
      final x = x0 + k * cell, y = y0 + r * cell;
      p.fill(rectS(x, y, x + cell, y + cell), p.c(_inkOf(ch)));
      if (tiles && p.hi && (ch == 'b' || ch == 'd')) {
        final e = cell * .125;
        final sh = ch == 'b' ? p.c('boneD') : p.c('line');
        p.fill(rectS(x, y + cell - e, x + cell, y + cell), sh);
        p.fill(rectS(x + cell - e, y, x + cell, y + cell), sh);
        if (ch == 'b') p.fill(rectS(x, y, x + e, y + e), p.c('glint'));
      }
    }
  }
}

void _drawEightBit(Pen p) => _cells(p, _sprite, 1, 0, 2, tiles: true);

void _drawMark(Pen p) => _cells(p, _sprite, 17, 5, 1);

void _drawSleeve(Pen p) {
  _cells(p, _spriteSmall, 2.5, 1, 1);
  // Pixels falling away from it, fewer toward the cuff (the same on both
  // resolutions: whole 2 x 2 blocks on a grid).
  for (var r = 0; r < 8; r++) {
    for (var k = 0; k < 4; k++) {
      final y = 11.0 + r * 2.5, x = 1.0 + k * 2.5;
      if (hash(k, r, 41) > 1 - r / 12) continue;
      p.fill(rectS(x, y, x + 1.5, y + 1.5), p.c(r.isEven ? 'bone' : 'boneD'));
    }
  }
}

// ------------------------------------------------------------ big chest

void _drawBig(Pen p) {
  final bone = p.c('bone'), shade = p.c('boneD'), line = p.c('line');
  final lens = p.c('lens'), glint = p.c('glint');
  // A boxy cranium over narrower cheeks, a jaw hanging open below.
  final cranium = rrect(5, 2.5, 27, 18.5, 6.5);
  final cheeks = poly([7, 16, 25, 16, 22.8, 20.6, 9.2, 20.6]);
  final jaw = rrect(9.8, 23.4, 22.2, 28.8, 2.2);
  final head = union([cranium, cheeks]);
  // In shade along the right and the bottom.
  Tint lit(Shape s) =>
      (x, y) => s(x + p.by(1.6, 1.5), y + p.by(.9, .8)) ? bone : shade;
  p.paint(head, lit(head));
  // Teeth, square: a row under the cheeks, a row on the jaw, the open
  // mouth between.
  p.fill(rectS(9.2, 20.6, 22.8, 23.4), line);
  final top = rectS(9.6, 20.6, 22.4, 22.2), low = rectS(10.2, 23.4, 21.8, 24.8);
  p.paint(union([top, jaw]), lit(union([cheeks, jaw])));
  p.fill(low, bone);
  for (var i = 1; i < 5; i++) {
    final x = 9.6 + i * 12.8 / 5;
    p.fill(rectS(x - p.by(.5, .3), 20.6, x + p.by(.5, .3), 22.2), line);
    final x2 = 10.2 + i * 11.6 / 5 + .8;
    p.fill(rectS(x2 - p.by(.5, .3), 23.4, x2 + p.by(.5, .3), 24.8), line);
  }
  p.fill(rectS(9.8, 24.8, 22.2, 24.8 + p.by(.6, .3)), line);
  // Nose: two slits.
  for (final x in [14.8, 17.2]) {
    p.fill(rrect(x - .5, 15.8, x + .5, 17.8, .4), line);
  }
  // A crack over the brow.
  p.ppath([9.6, 3.6, 10.8, 5.4, 9.8, 6.6, 11, 8], line);
  // The glasses: two thick round frames, a bridge, the arms back.
  const ly = 11.6;
  for (final cx in [11, 21.0]) {
    p.fill(ellipse(cx.toDouble(), ly, 4.9, 4.5), line);
    p.fill(ellipse(cx.toDouble(), ly, 3.1, 2.8), lens);
    // The eye, looking to one side.
    p.fill(ellipse(cx - 1.2, ly + .4, p.by(1.0, 1.1), p.by(1.2, 1.3)), line);
    // A glint across the lens's top right.
    p.fill(
      inter(
        ellipse(cx.toDouble(), ly, 3.1, 2.8),
        capsule(cx + .6, ly - 2.2, cx + 2.4, ly - .4, p.by(.5, .4)),
      ),
      glint,
    );
  }
  p.fill(rectS(15, ly - 1.6, 17, ly), line);
  p.fill(rectS(3.4, ly - 2, 6.4, ly - .4), line);
  p.fill(rectS(25.6, ly - 2, 28.6, ly - .4), line);
  if (p.hi) {
    // A shine on the crown and a seam where the jaw hinges.
    p.fill(capsule(10.4, 4.2, 14.4, 3.4, .35), glint);
    p.ppath([7.4, 18.2, 9.4, 18.6], shade);
    p.ppath([24.6, 18.2, 22.6, 18.6], shade);
  }
  p.outlineAll(line);
}
