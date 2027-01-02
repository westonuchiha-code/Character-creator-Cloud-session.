// Fight openings: how the screen goes from walking to fighting. One table,
// a row an opening; each row is a flipbook drawn over the whole screen
// (it covers the walking picture, the game swaps the pictures under it,
// and it uncovers the fight picture in a way of its own) and tracks for
// what the picture underneath does meanwhile. Plain data, written as one
// JSON file ([fightOpeningsFile]) beside the sheets: nothing of an opening
// is only in code. engine3d's FightOpenings plays it from that file alone.
import 'dart:convert';
import 'dart:typed_data';

import 'fight_openings_paint.dart';
import 'png.dart';
import 'render.dart' show FxImage;

/// A value over an opening's seconds: (time, value) keys, straight lines
/// between them, held before the first and after the last.
typedef OpeningTrack = List<(double, double)>;

/// One way a fight opens.
class FightOpening {
  const FightOpening(
    this.name, {
    required this.says,
    required this.foes,
    this.times = const ['day', 'night'],
    this.places = const ['any'],
    required this.paint,
    required this.fill,
    this.frames = 28,
    this.swapFrame = 15,
    this.colours = const [],
    this.shake = const [],
    this.zoom = const [],
    this.flash = const [],
    this.flashColour = 0xFFFFFFFF,
    this.tint = const [],
    this.tintColour = 0xFF000000,
  });

  final String name;

  /// What is seen, in plain words.
  final String says;

  /// What it suits: the kind of foe (`wild`, `warden`, `rival`,
  /// `gym_leader`, `rare`), the time (`day`, `night`) and the place
  /// (`grass`, `road`, `town`, `cave`, `water`, `indoors`; `any`).
  final List<String> foes, times, places;

  final OpeningPaint paint;

  /// What covers the screen at the swap wherever the painter left a gap.
  final int fill;

  /// How many frames, and the first one shown once the pictures are
  /// swapped. (That one and the one before it cover all of the screen;
  /// the last is empty.)
  final int frames, swapFrame;

  /// Its main colours (0xAARRGGBB), for a game that matches things to it.
  final List<int> colours;

  /// What the picture underneath does: [shake] (how far it jitters, in
  /// screen heights), [zoom] (its size about its middle; empty: 1),
  /// [flash] (how much of [flashColour] is laid over it) and [tint] (how
  /// far it is multiplied towards [tintColour]).
  final OpeningTrack shake, zoom, flash, tint;
  final int flashColour, tintColour;

  double get seconds => (frames - 1) / fightOpeningFps;
  double get swapAt => swapFrame / fightOpeningFps;

  /// The moment frame [k] is drawn for.
  OpeningNow now(int k) => OpeningNow(
    (k / (swapFrame - 1)).clamp(0, 1).toDouble(),
    k <= swapFrame
        ? 0
        : ((k - swapFrame) / (frames - 1 - swapFrame)).clamp(0, 1).toDouble(),
    k / fightOpeningFps,
    k,
  );

  /// Frame [k] (0xAARRGGBB a pixel, row by row).
  Uint32List frame(int k) {
    final n = now(k);
    final out = Uint32List(fightOpeningWidth * fightOpeningHeight);
    if (n.b >= 1) return out;
    final covers = n.a >= 1 && n.b <= 0;
    for (var y = 0; y < fightOpeningHeight; y++) {
      for (var x = 0; x < fightOpeningWidth; x++) {
        var c = paint(x, y, n);
        if (covers && c >>> 24 != 255) c = fill;
        out[y * fightOpeningWidth + x] = c >>> 24 == 0 ? 0 : c;
      }
    }
    return out;
  }

  String get image => '$name.png';

  /// How the sheet is laid out and drawn.
  Map<String, Object?> get sheetJson => {
    'image': image,
    'frameWidth': fightOpeningWidth,
    'frameHeight': fightOpeningHeight,
    'frameCount': frames,
    'columns': fightOpeningColumns,
    'rows': (frames / fightOpeningColumns).ceil(),
    'fps': fightOpeningFps,
    'fit': 'cover',
    'filter': 'nearest',
    'premultipliedAlpha': false,
  };

  Map<String, Object?> toJson() => {
    'name': name,
    'says': says,
    'suits': {'foes': foes, 'times': times, 'places': places},
    'seconds': _round(seconds),
    'swapAt': _round(swapAt),
    'sheet': sheetJson,
    'fill': _hex(fill),
    'colours': [for (final c in colours) _hex(c)],
    'picture': {
      if (shake.isNotEmpty) 'shake': _keys(shake),
      if (zoom.isNotEmpty) 'zoom': _keys(zoom),
      if (flash.isNotEmpty) ...{
        'flash': _keys(flash),
        'flashColour': _hex(flashColour),
      },
      if (tint.isNotEmpty) ...{
        'tint': _keys(tint),
        'tintColour': _hex(tintColour),
      },
    },
  };
}

double _round(double v) => (v * 1000).round() / 1000;
String _hex(int argb) =>
    '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
List<List<double>> _keys(OpeningTrack k) => [
  for (final (t, v) in k) [t, v],
];

/// Frames a second, and how many frames go in a row of a sheet.
const fightOpeningFps = 24.0, fightOpeningColumns = 8;

/// Every opening.
const fightOpenings = <FightOpening>[
  FightOpening(
    'torn_paper',
    says:
        'Strips of lined paper are slapped over the screen from both sides; '
        'the sheet is torn down the middle and the halves pulled away.',
    foes: ['wild'],
    times: ['day'],
    places: ['grass', 'road', 'any'],
    paint: tornPaper,
    fill: 0xFFEFE5CA,
    colours: [0xFFEFE5CA, 0xFFD6C8A4, 0xFF7F97B4],
    shake: [(0, 0), (0.1, 0.012), (0.2, 0.004), (0.3, 0.012), (0.5, 0)],
    zoom: [(0, 1), (0.61, 1), (0.62, 1.08), (1.0, 1)],
  ),
  FightOpening(
    'crayon_scribble',
    says:
        'A wax crayon is scrawled back and forth down the screen until it '
        'is all covered; it is rubbed out in three wide passes.',
    foes: ['wild'],
    times: ['day'],
    places: ['town', 'road', 'indoors'],
    paint: crayonScribble,
    fill: 0xFF1C1630,
    frames: 30,
    swapFrame: 17,
    colours: [0xFF1C1630, 0xFF4A3E66],
    shake: [(0, 0.006), (0.6, 0.006), (0.7, 0)],
  ),
  FightOpening(
    'blinds',
    says:
        'The slats of a blind turn shut from the top down; their cords are '
        'cut and they drop away, the lowest first, each tipping.',
    foes: ['wild', 'warden'],
    times: ['day'],
    places: ['town', 'indoors'],
    paint: blinds,
    fill: 0xFFF0E8D2,
    frames: 27,
    swapFrame: 13,
    colours: [0xFFF0E8D2, 0xFF9C947E],
    tint: [(0, 0), (0.5, 0.35), (0.6, 0)],
    tintColour: 0xFF3A2A10,
  ),
  FightOpening(
    'tv_static',
    says:
        'Snow creeps over the picture band by band as a bright bar rolls '
        'through it; the snow loses its hold and rolls up off the screen.',
    foes: ['wild'],
    times: ['night'],
    places: ['any', 'town', 'road'],
    paint: tvStatic,
    fill: 0xFF808080,
    colours: [0xFFE0E0E0, 0xFF202020],
    shake: [(0, 0), (0.3, 0.008), (0.62, 0.008), (0.8, 0)],
    tint: [(0, 0), (0.5, 0.5), (0.63, 0), (1, 0)],
    tintColour: 0xFF203040,
  ),
  FightOpening(
    'eyes_in_the_dark',
    says:
        'The dark closes in from the edges and eyes open in it, pair by '
        'pair; they shut, and the dark itself opens like one great lid.',
    foes: ['wild'],
    times: ['night'],
    places: ['grass', 'cave', 'road'],
    paint: eyesInTheDark,
    fill: 0xFF0A0612,
    frames: 32,
    swapFrame: 18,
    colours: [0xFF0A0612, 0xFFE8D23C, 0xFF7A1830],
    zoom: [(0, 1), (0.7, 1.1), (0.75, 1.12), (1.3, 1)],
    tint: [(0, 0), (0.5, 0.4), (0.75, 0.4), (1.1, 0)],
    tintColour: 0xFF2E1844,
  ),
  FightOpening(
    'tape_tracking',
    says:
        'Bands of tape noise and colour bars snap on one after another; a '
        'bright bar rolls down the screen and leaves the picture clean.',
    foes: ['wild', 'warden'],
    times: ['night'],
    places: ['town', 'indoors'],
    paint: tapeTracking,
    fill: 0xFF3C3CC8,
    frames: 26,
    swapFrame: 14,
    colours: [0xFFC8C83C, 0xFF3CC8C8, 0xFFC83CC8],
    shake: [(0, 0.004), (0.55, 0.014), (0.6, 0)],
  ),
  FightOpening(
    'ink_blot',
    says:
        'Blots of ink bloom and run together until the screen is black; '
        'water runs down it and carries the ink off in streaks.',
    foes: ['wild'],
    places: ['water', 'cave'],
    paint: inkBlot,
    fill: 0xFF0A0C18,
    frames: 30,
    swapFrame: 16,
    colours: [0xFF0A0C18, 0xFF2B3160],
    tint: [(0, 0), (0.6, 0.3), (0.7, 0.3), (1.2, 0)],
    tintColour: 0xFF2B3160,
  ),
  FightOpening(
    'rising_water',
    says:
        'Water rises up the screen with a foamy top and bubbles in it; '
        'rings spread through it from three drops and it is gone.',
    foes: ['wild'],
    places: ['water'],
    paint: risingWater,
    fill: 0xFF0A3A4A,
    frames: 30,
    swapFrame: 16,
    colours: [0xFF1C8896, 0xFF052634, 0xFFEAFFF8],
    tint: [(0, 0), (0.6, 0.5), (0.7, 0.4), (1.2, 0)],
    tintColour: 0xFF1C8896,
  ),
  FightOpening(
    'jaws',
    says:
        'Two rows of teeth close over the screen, gape once and snap shut; '
        'a throat opens in the middle of them and swallows the view.',
    foes: ['wild', 'rare'],
    places: ['cave'],
    paint: jaws,
    fill: 0xFF10040A,
    frames: 30,
    swapFrame: 17,
    colours: [0xFFF0E9CC, 0xFF6A1224, 0xFFD05070],
    shake: [(0.55, 0), (0.6, 0.03), (0.75, 0)],
    zoom: [(0, 1), (0.6, 1.12), (0.72, 1.3), (1.2, 1)],
    tint: [(0, 0), (0.6, 0.4), (0.72, 0.5), (1.1, 0)],
    tintColour: 0xFF6A1224,
  ),
  FightOpening(
    'falling_tiles',
    says:
        'Stone tiles drop into place from above, the bottom rows first; '
        'each turns on its edge and is gone, in a wave from a corner.',
    foes: ['wild', 'warden'],
    places: ['cave', 'town', 'indoors'],
    paint: fallingTiles,
    fill: 0xFF36465A,
    frames: 30,
    swapFrame: 16,
    colours: [0xFF36465A, 0xFF5A6C82, 0xFF8E4426],
    shake: [(0.2, 0), (0.3, 0.01), (0.6, 0.014), (0.68, 0)],
  ),
  FightOpening(
    'scratched_record',
    says:
        'A record swells out of the middle of the screen, spinning, and is '
        'dragged back and forth; its groove is pulled off like a thread.',
    foes: ['warden'],
    paint: scratchedRecord,
    fill: 0xFF17171B,
    frames: 30,
    swapFrame: 17,
    colours: [0xFF17171B, 0xFFF0A820, 0xFFB8C4D8],
    shake: [(0.38, 0), (0.42, 0.016), (0.7, 0.016), (0.75, 0)],
    zoom: [(0, 1), (0.7, 1), (0.71, 1.1), (1.2, 1)],
  ),
  FightOpening(
    'equalizer',
    says:
        'Columns of lamps jump to a beat and climb to the top of the '
        'screen; the power goes and the lamps die one by one, flickering.',
    foes: ['warden', 'rival'],
    places: ['town', 'indoors', 'any'],
    paint: equalizer,
    fill: 0xFF07070B,
    frames: 28,
    swapFrame: 15,
    colours: [0xFF38E878, 0xFFFFD838, 0xFFFF3850],
    zoom: [(0, 1), (0.12, 1.03), (0.25, 1), (0.37, 1.03), (0.5, 1)],
  ),
  FightOpening(
    'spray_paint',
    says:
        'A spray can is swept back and forth down the screen, its paint '
        'running; thinner is thrown at it and holes eat the paint away.',
    foes: ['rival'],
    paint: sprayPaint,
    fill: 0xFFEC1F7E,
    frames: 30,
    swapFrame: 17,
    colours: [0xFFEC1F7E, 0xFF9C12A0, 0xFFFF7AB8],
    zoom: [(0, 1), (0.7, 1), (0.71, 1.12), (1.2, 1)],
    flash: [(0, 0), (0.7, 0), (0.71, 0.5), (0.95, 0)],
    flashColour: 0xFFFFD0E6,
  ),
  FightOpening(
    'shattering_glass',
    says:
        'The screen is struck: cracks run out from the hit and the pieces '
        'frost over; then they drop out, the ones round the hit first.',
    foes: ['gym_leader'],
    paint: shatteringGlass,
    fill: 0xFFC8E0EE,
    frames: 30,
    swapFrame: 16,
    colours: [0xFFC8E0EE, 0xFF5E86A6, 0xFFFFFFFF],
    shake: [(0, 0.03), (0.12, 0.006), (0.3, 0)],
    zoom: [(0, 1.05), (0.15, 1), (0.66, 1), (0.67, 1.1), (1.2, 1)],
    flash: [(0, 0.8), (0.12, 0), (0.66, 0), (0.67, 0.6), (0.9, 0)],
  ),
  FightOpening(
    'stage_curtain',
    says:
        'Heavy red curtains with gold edges swing shut from both sides and '
        'sway where they meet; they are hauled up in one piece, in swags.',
    foes: ['gym_leader', 'rival'],
    places: ['indoors', 'any'],
    paint: stageCurtain,
    fill: 0xFF7A0F22,
    frames: 32,
    swapFrame: 17,
    colours: [0xFFB01830, 0xFF3E0612, 0xFFE8C040],
    tint: [(0, 0), (0.5, 0.4), (0.72, 0.5), (1.3, 0)],
    tintColour: 0xFF000000,
  ),
  FightOpening(
    'gold_diamonds',
    says:
        'Gold and black diamonds open out from the middle of the screen '
        'with bright edges; each folds to a thin star and winks out.',
    foes: ['rare'],
    paint: goldDiamonds,
    fill: 0xFF140A1E,
    frames: 30,
    swapFrame: 16,
    colours: [0xFFFFE27A, 0xFFA87408, 0xFF140A1E],
    zoom: [(0, 1), (0.6, 1.08), (0.67, 1.15), (1.2, 1)],
    flash: [(0, 0), (0.1, 0.45), (0.3, 0), (0.67, 0.7), (1.0, 0)],
    flashColour: 0xFFFFF6C8,
  ),
  FightOpening(
    'halftone_dots',
    says:
        'Printed dots in three inks swell until they run together; each '
        'bursts into a ring that thins away, from the middle outwards.',
    foes: ['wild'],
    times: ['day'],
    places: ['town', 'road', 'any'],
    paint: halftoneDots,
    fill: 0xFF18C8E8,
    frames: 28,
    swapFrame: 15,
    colours: [0xFF18C8E8, 0xFFF0308C, 0xFFFFE030],
    zoom: [(0, 1), (0.62, 1), (0.63, 1.08), (1.1, 1)],
  ),
  FightOpening(
    'slime_drip',
    says:
        'Green slime comes down the screen with fat drops running ahead of '
        'it; bubbles swell in it and burst, each leaving a hole.',
    foes: ['wild'],
    places: ['cave', 'water'],
    paint: slimeDrip,
    fill: 0xFF4FA822,
    frames: 30,
    swapFrame: 17,
    colours: [0xFF86DC2C, 0xFF2F7A1C, 0xFFD8FF8A],
    tint: [(0, 0), (0.6, 0.45), (0.72, 0.35), (1.2, 0)],
    tintColour: 0xFF86DC2C,
  ),
  FightOpening(
    'cobweb',
    says:
        'A web is spun over the screen, thread by thread, as its spinner '
        'comes down on a line; it is torn open from the middle.',
    foes: ['wild'],
    times: ['night'],
    places: ['cave', 'grass', 'indoors'],
    paint: cobweb,
    fill: 0xFFB8BAD0,
    frames: 32,
    swapFrame: 18,
    colours: [0xFFF0F2FA, 0xFF7C7E9C, 0xFF0C0810],
    tint: [(0, 0), (0.6, 0.4), (0.76, 0.3), (1.2, 0)],
    tintColour: 0xFF30304A,
  ),
  FightOpening(
    'glitch_blocks',
    says:
        'Blocks of loud colour stutter on all over the screen until it is '
        'full; its rows are dragged off sideways, this way and that.',
    foes: ['rival', 'warden'],
    places: ['town', 'indoors', 'any'],
    paint: glitchBlocks,
    fill: 0xFF2A2AFF,
    frames: 28,
    swapFrame: 15,
    colours: [0xFF00F0C8, 0xFFFF2A6D, 0xFF2A2AFF, 0xFFF8F000],
    shake: [(0, 0.004), (0.4, 0.012), (0.62, 0.012), (0.7, 0)],
  ),
  FightOpening(
    'stitched_shut',
    says:
        'Two flaps of sackcloth close over the screen and are sewn '
        'together with crosses; the thread snaps and they are wrenched '
        'apart.',
    foes: ['warden', 'rare'],
    places: ['any', 'indoors'],
    paint: stitchedShut,
    fill: 0xFFC2A472,
    frames: 32,
    swapFrame: 18,
    colours: [0xFFC2A472, 0xFF8E7448, 0xFF2A1418],
    shake: [(0.74, 0), (0.76, 0.02), (0.9, 0)],
    tint: [(0, 0), (0.4, 0.5), (0.76, 0.4), (1.2, 0)],
    tintColour: 0xFF2A1418,
  ),
  FightOpening(
    'pocket_watch',
    says:
        'A clock hand goes once round the screen and leaves a watch face '
        'behind it; the watch is lifted away on its chain, swinging.',
    foes: ['rare', 'gym_leader'],
    paint: pocketWatch,
    fill: 0xFF0E1A16,
    frames: 33,
    swapFrame: 18,
    colours: [0xFFF6ECD0, 0xFFF0CC50, 0xFF0E1A16],
    zoom: [(0, 1), (0.74, 1), (0.76, 1.1), (1.3, 1)],
    flash: [(0, 0), (0.74, 0), (0.76, 0.5), (1.0, 0)],
    flashColour: 0xFFF6ECD0,
  ),
];

/// A pick for each case, for a game with no wish of its own.
const fightOpeningDefaults = {
  'wild_day': 'torn_paper',
  'wild_night': 'tv_static',
  'wild_cave': 'jaws',
  'wild_water': 'rising_water',
  'wild_town': 'crayon_scribble',
  'warden': 'scratched_record',
  'rival': 'spray_paint',
  'gym_leader': 'shattering_glass',
  'rare': 'gold_diamonds',
};

/// The file the openings are written to, beside their sheets.
const fightOpeningsFile = 'fight_openings.json';

/// Everything a game needs to play the openings ([fightOpeningsFile]).
Map<String, Object?> fightOpeningsJson() => {
  'format': 'fight-openings/1',
  'how': const [
    'An opening is a flipbook drawn over the whole screen, on top of '
        'everything, from the moment a fight begins. Times are seconds '
        'from then. Until `swapAt` the game goes on showing the walking '
        'picture under it; at `swapAt` (the screen is wholly covered '
        'then, and in the frame before) it shows the fight picture '
        'instead; at `seconds` the opening is over and nothing more of '
        'it is drawn.',
    'The sheet: `<name>.png`, frames left to right, top to bottom, '
        '`columns` a row; the frame at a time is floor(time x fps), held '
        'on the last. Pixels are not premultiplied; a clear pixel shows '
        'the picture under it.',
    'Fitting (`fit`: cover): scale the frame evenly until it covers the '
        'screen, centred, and cut off what sticks out: on a screen wider '
        'than 4:3 the top and bottom, on a narrower one the sides. Every '
        'opening covers the whole frame at the swap, so any screen shape '
        'is covered. `filter` nearest: keep the pixels square and sharp.',
    'The picture underneath (`picture`): each is a track of [time, value] '
        'keys, straight lines between them, held before the first and '
        'after the last; one that is not there does nothing. `zoom`: '
        'scale the picture about its middle. `shake`: move it by '
        '(value x sin(time x 145), value x cos(time x 195)) screen '
        'heights. `tint`: multiply it towards `tintColour` by the value '
        '(0 as it is, 1 wholly that colour times the picture). `flash`: '
        'lay `flashColour` over it with that much alpha, under the sheet.',
    '`suits` says what an opening was made for; `defaults` names one for '
        'each common case. Which is played is the game\'s choice.',
    'No opening is another played backwards: each frame is drawn.',
  ],
  'defaults': fightOpeningDefaults,
  'openings': [for (final o in fightOpenings) o.toJson()],
};

/// An opening's sheet: its frames, [fightOpeningColumns] a row.
FxImage fightOpeningSheet(FightOpening o) {
  const w = fightOpeningWidth, h = fightOpeningHeight;
  final rows = (o.frames / fightOpeningColumns).ceil();
  final sheet = FxImage(w * fightOpeningColumns, h * rows);
  for (var k = 0; k < o.frames; k++) {
    final f = o.frame(k);
    final left = k % fightOpeningColumns * w,
        top = k ~/ fightOpeningColumns * h;
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final c = f[y * w + x], i = ((top + y) * sheet.width + left + x) * 4;
        sheet.rgba
          ..[i] = (c >> 16) & 255
          ..[i + 1] = (c >> 8) & 255
          ..[i + 2] = c & 255
          ..[i + 3] = c >>> 24;
      }
    }
  }
  return sheet;
}

/// Every file of the openings, by name: [fightOpeningsFile] and, for each
/// opening, its sheet and a `.vfx.json` beside it that says how the sheet
/// is laid out. ([only]: just these openings' sheets.)
Map<String, Uint8List> fightOpeningFiles({Set<String>? only}) => {
  fightOpeningsFile: utf8.encode(
    const JsonEncoder.withIndent(' ').convert(fightOpeningsJson()),
  ),
  for (final o in fightOpenings)
    if (only?.contains(o.name) ?? true) ...{
      o.image: encodePng(fightOpeningSheet(o)),
      '${o.name}.vfx.json': utf8.encode(
        jsonEncode({
          'format': 'vfx-screen-flipbook/1',
          'name': o.name,
          ...o.sheetJson,
          'loop': false,
          'seconds': _round(o.seconds),
          'swapAt': _round(o.swapAt),
        }),
      ),
    },
};
