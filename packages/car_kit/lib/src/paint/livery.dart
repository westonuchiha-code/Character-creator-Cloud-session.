/// Livery, numbers, stickers, plates, wear and dirt: all painted into
/// the car's texture page once, when it is built (never a frame). A
/// livery is a function of where a point is on the car (how far back,
/// how high, how far out), so a stripe runs on across the panels and
/// over the edges between the page's regions. Stickers and plates keep
/// their own colours; wear and dirt go over everything.
library;

import 'dart:math' as math;

import '../bodies/body.dart';
import '../design.dart';
import '../geometry.dart';
import 'finish.dart';
import 'lettering.dart';
import 'manga.dart';
import 'page.dart';
import 'paint_jobs.dart';
import 'patterns.dart';
import 'service_crests.dart';
import 'stickers.dart';
import 'tiles.dart';
import 'wrap.dart';

T _named<T extends Enum>(List<T> values, String? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

/// A livery: stripes and graphic shapes in the livery's own colours
/// (the channels 'livery1', 'livery2', 'livery3').
enum Livery {
  none('None', 'Plain paint', 0),
  twinStripes('Twin stripes', 'Two racing stripes nose to tail, pinstriped', 2),
  centreStripe('Centre stripe', 'One wide stripe over the middle', 2),
  offsetStripe('Offset stripe', 'A stripe down one side of the top', 2),
  beltStripe('Side stripe', 'A band and a pinstripe right round the car', 2),
  rockerStripe('Sill stripe', 'A low stripe between the wheels, cut in', 2),
  rallySplit('Rally split', 'The tail in a second colour, cut on a slant', 3),
  fadeBack('Fade to the tail', 'The colour fades in toward the back', 1),
  fadeUp('Fade from the sills', 'The colour fades out going up', 1),
  speedBlocks('Speed blocks', "'80s leaning blocks, smaller to the front", 2),
  zigzag('Zigzag', "A '90s zigzag band and its echo", 2),
  swoosh('Swoosh', "A '90s brush sweep rising to the tail", 2),
  heritage('Three bands', 'Three bands along the side, up over the roof', 3),
  checker('Chequered sills', 'Two rows of checks between the wheels', 2),
  flames('Flames', 'Flames from the nose, licking back', 2),
  cabBand('Cab band', 'A chequered band right round the car, lined', 2),
  cabDoors(
    'Cab panels',
    'The side between the wheels in a second colour, a stripe at its foot',
    2,
  ),
  patrolHalves(
    'Patrol two-tone',
    'The lower body, the bonnet and the tail in a second colour',
    2,
  ),
  patrolBand(
    'Patrol band',
    'A wide band along the side, hashed at the tail',
    2,
  ),
  businessStripe(
    'Business stripe',
    'A shop or trade van\'s broad band along each side from the nose to '
        'the tail, its front end cut on a slant, a fine line under it',
    2,
  ),
  lightning(
    'Lightning',
    'A bolt down each side from the nose to the tail, edged',
    2,
  ),
  diagonalBands(
    'Diagonal bands',
    'Three wide bands leaning back up each side and on over the roof',
    2,
  ),
  sunrise(
    'Sunrise',
    "A '70s sun rising from the sill between the wheels, ringed in "
        'three colours',
    3,
  ),
  broadcast(
    'Broadcast',
    'A station car: the lower body in one colour under a fine line, '
        'signal waves ringing out over the rear wheel',
    3,
  ),
  // The manga liveries (manga.dart): the paint is the paper, the first
  // colour the ink, the second the tone or the spot colour.
  mangaInk(
    'Manga ink',
    'Drawn like a comic: ink outlines along the panels, the lower body '
        'cross-hatched in shadow. The paint is the paper',
    1,
  ),
  mangaTone(
    'Manga screentone',
    'Ink outlines, and screentone dots that grow toward the sills',
    2,
  ),
  mangaSpeed(
    'Manga speed lines',
    'Speed lines streaking back along the sides and over the roof, a few '
        'in a second colour',
    2,
  ),
  mangaBurst(
    'Manga burst',
    'Focus lines closing in on a jagged flash in the middle of each side',
    2,
  ),
  mangaSpot(
    'Manga spot colour',
    'Ink outlines and hatching, the tail in one spot colour that breaks '
        'up into dots toward the nose',
    2,
  ),
  // The show paint jobs (paint_jobs.dart): whole-car custom paintwork,
  // every shade mixed from the livery's three colours.
  monsterFace(
    'Monster face',
    'A roaring mouth of crooked teeth across the bumper, staring eyes '
        'round the lamps, a furrowed brow over the bonnet. Skin, mouth, teeth',
    3,
  ),
  flowingHair(
    'Flowing hair',
    'A face drawn in line behind the front wheel, its hair streaming back '
        'along the side in coloured locks',
    3,
  ),
  candyPanels(
    'Lowrider panels',
    'Borders within borders on every panel, the middles fading from deep '
        'to bright under fine lines. Made for candy or metal flake',
    3,
  ),
  webFans(
    'Web fans',
    'Spider-web fans in the bonnet and the roof, fish scales along the '
        'sides, broad borders round them',
    2,
  ),
  showScrolls(
    'Show scrolls',
    'Lined spears on the bonnet and the roof, a vine of scrolls curling '
        'along each side',
    2,
  ),
  tornOpen(
    'Torn open',
    'The paint torn away at the back: riveted plate under it, and in its '
        'openings gears, pipes and coils',
    2,
  ),
  folkFlowers(
    'Folk flowers',
    'Big daisies, leaves growing up from the sills, a dragonfly on the '
        'nose, outlined by hand',
    3,
  ),
  colourGrid(
    'Colour grid',
    'Blocks of white and three plain colours in a grid of black bars',
    3,
  ),
  serape(
    'Serape stripes',
    'A striped blanket\'s colours nose to tail over the car, ending in a '
        'sweep down the sides',
    3,
  ),
  comicSunset(
    'Comic sunset',
    'Streaks of two colours fading into each other, the panels outlined '
        'and ticked in brushed ink, the third colour',
    3,
  ),
  boneDriver(
    'Skeleton driver',
    'A skeleton at the wheel painted on each door, as if the door were '
        'clear. Bones, seat, ink',
    3,
  ),
  koiWaves(
    'Koi and waves',
    'Koi leaping through clawed waves that climb to the tail. Fish, sea, '
        'foam',
    3,
  ),
  pixels(
    'Pixels',
    'The whole car in squares drifting from colour to colour',
    3,
  ),
  lineScallops(
    'Line scallops',
    'Bold lines laid inside each panel, a deep U within them, long thin '
        'darts between',
    2,
  ),
  streetShapes(
    'Street shapes',
    'Clouds, drips, blocks, arrows and checks crowded together in one '
        'thick black line. No words',
    3,
  ),
  flameLicks(
    'Flame licks',
    'Long licks of flame curling back from the nose, the wheels and the '
        'screen, lined in the second colour',
    2,
  ),
  colourBands(
    'Colour bands',
    'Broad bands right round the car from nose to tail, each its own '
        'colour',
    3,
  ),
  neonGeometry(
    'Neon geometry',
    'Leaning bars, frames, triangles, dots and checks in bright colours. '
        'Boldest on a black car',
    3,
  ),
  galaxy(
    'Galaxy',
    'Clouds of coloured gas and light from end to end, thick with stars. '
        'Deep, bright, light',
    3,
  );

  /// One of the manga liveries (manga.dart).
  bool get manga => index >= mangaInk.index && index <= mangaSpot.index;

  /// One of the show paint jobs (paint_jobs.dart).
  bool get job => index >= monsterFace.index;

  const Livery(this.label, this.note, this.colours);
  final String label, note;

  /// How many of the livery's colours it uses.
  final int colours;

  static const slot = 'livery';
  static Livery of(CarDesign d) => _named(values, d.parts[slot], none);
}

/// A race number on the doors (the design's text 'number').
enum RaceNumber {
  none('None', 'No number'),
  roundel('Roundel', 'Black on a white disc'),
  panel('Panel', 'Black on a white panel, a rally door plate'),
  plain('Plain', 'White numerals, edged black'),
  disc(
    'Colour disc',
    'A disc in the number\'s colour, ringed, its numerals in the second',
  ),
  board(
    'Number board',
    'A square board in the number\'s colour, lined, its numerals in the '
        'second',
  ),
  shadowed(
    'Shadowed',
    'Big numerals in the number\'s colour, a drop shadow in the second',
  ),
  sprayed(
    'Sprayed on',
    'Big rough numerals sprayed on by hand in the number\'s colour over a '
        'loose pass of the second, running where it is thick',
  );

  const RaceNumber(this.label, this.note);
  final String label, note;

  static const slot = 'number';
  static RaceNumber of(CarDesign d) => _named(values, d.parts[slot], none);
}

/// A number plate's style (our own; the design's text 'plate' on it).
enum PlateStyle {
  white('White', 'Green on white'),
  yellow('Yellow', 'Black on yellow'),
  black('Black', 'Silver on black, an older plate'),
  green('Green', 'White on green'),
  band('Blue band', "Black on white, a blue band: a '90s plate");

  const PlateStyle(this.label, this.note);
  final String label, note;

  static const slot = 'plate';
  static PlateStyle of(CarDesign d) => _named(values, d.parts[slot], white);
}

/// Whether the front plate is on.
enum FrontPlate {
  fitted('Fitted', 'A plate front and rear'),
  none('None', 'The front plate taken off');

  const FrontPlate(this.label, this.note);
  final String label, note;

  static const slot = 'plateFront';
  static FrontPlate of(CarDesign d) => _named(values, d.parts[slot], fitted);
}

/// How worn the paint is.
enum Wear {
  showroom('Showroom', 'As new'),
  scratched('Scratched', 'Scuffed corners, stone chips, a few scratches'),
  weathered('Weathered', 'Sun-faded top, chips'),
  rusty('Rusty', 'Rust at the arches, sills and edges'),
  barnFind(
    'Barn find',
    'Left for years: the paint faded and chalky, rust through the panels '
        'and in runs under the windows, rusty wheels, a film of dust',
  ),
  primerDoor('Primer door', 'One door from another car, in primer');

  const Wear(this.label, this.note);
  final String label, note;

  static const slot = 'wear';
  static Wear of(CarDesign d) => _named(values, d.parts[slot], showroom);
}

/// How dirty the car is.
enum Dirt {
  clean('Clean', 'Washed'),
  dusty('Dusty', 'Road dust low down and on the tail'),
  muddy('Muddy', 'Mud thrown up behind the wheels and along the sills');

  const Dirt(this.label, this.note);
  final String label, note;

  static const slot = 'dirt';
  static Dirt of(CarDesign d) => _named(values, d.parts[slot], clean);
}

/// The sticker slots' ids.
abstract final class StickerSlots {
  static const door = 'stickerDoor';
  static const quarter = 'stickerQuarter';
  static const bonnet = 'stickerBonnet';
  static const banner = 'banner';
  static const rear = 'stickerRear';
  static const window = 'stickerWindow';
  static const crest = 'doorCrest';
}

/// The typed words a car carries: their ids.
abstract final class CarTexts {
  static const plate = 'plate', number = 'number', banner = 'banner';
  static const script = 'script';
  static const signName = 'signName', signLine = 'signLine';
}

/// A car's livery, stickers, plates and wear.
class LiverySpec {
  const LiverySpec({
    this.livery = Livery.none,
    this.number = RaceNumber.none,
    this.numberText = '7',
    this.door = 'none',
    this.quarter = 'none',
    this.bonnet = 'none',
    this.banner = 'none',
    this.bannerText = 'KEI CLUB',
    this.rear = 'none',
    this.window = 'none',
    this.crest = 'none',
    this.plate = PlateStyle.white,
    this.frontPlate = FrontPlate.fitted,
    this.plateText = '58-21',
    this.wear = Wear.showroom,
    this.dirt = Dirt.clean,
    this.colors = const [0xFF1D2B5C, 0xFFE8742A, 0xFFF2D640],
    this.finish = PaintFinish.solid,
    this.pattern = BodyPattern.none,
    this.patternColors = const [0xFFF4F1E6, 0xFFE0408C],
    this.numberTop = NumberTop.none,
    this.numberColors = const [0xFFF2D640, 0xFF141418],
    this.script = ScriptStyle.none,
    this.scriptText = 'Night Runner',
    this.sign = SignStyle.none,
    this.signName = 'Sunny Bakery',
    this.signLine = 'FRESH EVERY DAY',
    this.letterColors = const [0xFFF4F1E6, 0xFF1D2B5C],
    this.wrap = WrapStyle.none,
    this.wrapColors = const [0xFFF8B8D0, 0xFFD8306C],
    this.wrapPicture,
  });

  factory LiverySpec.of(
    CarDesign d, {
    List<int>? colors,
    List<int>? patternColors,
    List<int>? numberColors,
    List<int>? letterColors,
    List<int>? wrapColors,
  }) => LiverySpec(
    livery: Livery.of(d),
    number: RaceNumber.of(d),
    numberText: d.texts[CarTexts.number] ?? '7',
    door: d.parts[StickerSlots.door] ?? 'none',
    quarter: d.parts[StickerSlots.quarter] ?? 'none',
    bonnet: d.parts[StickerSlots.bonnet] ?? 'none',
    banner: d.parts[StickerSlots.banner] ?? 'none',
    bannerText: d.texts[CarTexts.banner] ?? 'KEI CLUB',
    rear: d.parts[StickerSlots.rear] ?? 'none',
    window: d.parts[StickerSlots.window] ?? 'none',
    crest: d.parts[StickerSlots.crest] ?? 'none',
    plate: PlateStyle.of(d),
    frontPlate: FrontPlate.of(d),
    plateText: d.texts[CarTexts.plate] ?? '58-21',
    wear: Wear.of(d),
    dirt: Dirt.of(d),
    colors: colors ?? const [0xFF1D2B5C, 0xFFE8742A, 0xFFF2D640],
    finish: PaintFinish.of(d),
    pattern: BodyPattern.of(d),
    patternColors: patternColors ?? const [0xFFF4F1E6, 0xFFE0408C],
    numberTop: NumberTop.of(d),
    numberColors: numberColors ?? const [0xFFF2D640, 0xFF141418],
    script: ScriptStyle.of(d),
    scriptText: d.texts[CarTexts.script] ?? 'Night Runner',
    sign: SignStyle.of(d),
    signName: d.texts[CarTexts.signName] ?? 'Sunny Bakery',
    signLine: d.texts[CarTexts.signLine] ?? 'FRESH EVERY DAY',
    letterColors: letterColors ?? const [0xFFF4F1E6, 0xFF1D2B5C],
    wrap: WrapStyle.of(d),
    wrapColors: wrapColors ?? const [0xFFF8B8D0, 0xFFD8306C],
    wrapPicture: d.pictures[WrapStyle.pictureId],
  );

  final Livery livery;
  final RaceNumber number;
  final String numberText;

  /// The sticker chosen in each place ('none': none): a row of makers'
  /// labels on the doors' foot, a sticker or a stack of labels on the
  /// rear quarters, one on the bonnet, the windscreen's banner, the
  /// back window's and the side windows' stickers.
  final String door, quarter, bonnet, banner, rear, window;

  /// A taxi's or a patrol car's crest on the doors ('none': none;
  /// paint/service_crests.dart).
  final String crest;
  final String bannerText;
  final PlateStyle plate;
  final FrontPlate frontPlate;
  final String plateText;
  final Wear wear;
  final Dirt dirt;

  /// The livery's three colours and the paint's finish (the livery is
  /// painted in it too).
  final List<int> colors;
  final PaintFinish finish;

  /// The paint's pattern, under the livery (paint/patterns.dart), and
  /// its two colours.
  final BodyPattern pattern;
  final List<int> patternColors;

  /// The number on the bonnet and the roof too; the colours of the
  /// number styles that take them (its ground, its numerals).
  final NumberTop numberTop;
  final List<int> numberColors;

  /// The side script and the signwriting (paint/lettering.dart), their
  /// words and their two colours (the letters; their shadow, outline or
  /// ground).
  final ScriptStyle script;
  final String scriptText;
  final SignStyle sign;
  final String signName, signLine;
  final List<int> letterColors;

  /// The itasha wrap (paint/wrap.dart): its backdrop, the backdrop's two
  /// colours, and the character's picture (null: none chosen; painted
  /// only when the car has a wrap).
  final WrapStyle wrap;
  final List<int> wrapColors;
  final CarPicture? wrapPicture;

  /// The banner's picture (null: none).
  Decal? get bannerArt =>
      bannerIds.contains(banner) ? bannerArtOf(banner, bannerText) : null;

  /// The back window's sticker and the side windows' (null: none).
  Decal? get rearArt => rear == rearPictureId
      ? (wrapPicture == null
            ? null
            : wrapPanel(wrapPicture!, Atlas.rearSticker.w.toInt(), 12))
      : (stickerIn(rearStickers, rear) ?? stickerIn(sceneStickers, rear))?.art;

  /// How big a texel of the back window's sticker is, in metres (the
  /// picture: a mural the width of the glass).
  double get rearTexel => rear == rearPictureId ? 0.026 : 0.012;

  /// The back window's sticker that is the wrap's picture (a mural in
  /// the back window).
  static const rearPictureId = 'wrapPicture';
  Decal? get windowArt => stickerIn(windowStickers, window)?.art;

  /// What a game may want to know (JSON).
  Map<String, Object?> get gameData => {
    'livery': livery.name,
    'colors': colors.take(livery.colours).toList(),
    'pattern': pattern.name,
    'patternColors': patternColors.take(pattern.colours).toList(),
    'number': number == RaceNumber.none ? null : numberText,
    if (number != RaceNumber.none) 'numberStyle': number.name,
    if (number != RaceNumber.none) 'numberTop': numberTop.name,
    if (number != RaceNumber.none) 'numberColors': numberColors,
    if (script != ScriptStyle.none || sign != SignStyle.none)
      'letterColors': letterColors,
    if (wrap != WrapStyle.none)
      'wrap': {
        'style': wrap.name,
        'colors': wrapColors,
        'picture': wrapPicture != null,
      },
    if (script != ScriptStyle.none) 'script': scriptText,
    if (sign != SignStyle.none)
      'sign': {'style': sign.name, 'name': signName, 'line': signLine},
    'plate': {
      'style': plate.name,
      'text': plateText,
      'front': frontPlate == FrontPlate.fitted,
    },
    'wear': wear.name,
    'dirt': dirt.name,
  };
}

/// The banner [id]'s picture.
Decal bannerArtOf(String id, String text) => bannerArt(id, text);

/// The faces the body's paint is laid over.
enum PanelFace { sideR, sideL, top, front, back }

/// What the livery's painters need to know of a body: its size and the
/// lines along its side, and where on the page its paint is.
class LiveryFrame {
  const LiveryFrame({
    required this.body,
    required this.frame,
    required this.crease,
    required this.stripTop,
    required this.sill,
    this.lamp,
  });
  final CarBody body;
  final PaintFrame frame;

  /// The line along the side at the bumpers' tops; the top of the strip
  /// (or the line) that runs along it; the sill's top under the doors.
  final double crease, stripTop, sill;

  /// The headlamp's socket on the right: out from the middle, up from
  /// the ground.
  final ({double z0, double z1, double y0, double y1})? lamp;

  double get length => frame.length;
  double get w2 => frame.halfWidth;

  /// The body's bottom.
  double get base => frame.y0;

  /// The belt (the lower body's top) at [s].
  double belt(double s) => body.lowerTop(s.clamp(0.06, length - 0.06));

  /// The region of [face] on the page.
  static Tex region(PanelFace face) => switch (face) {
    PanelFace.sideR => Atlas.sideR,
    PanelFace.sideL => Atlas.sideL,
    PanelFace.top => Atlas.top,
    PanelFace.front => Atlas.front,
    PanelFace.back => Atlas.back,
  };

  /// Where the texel at ([u], [v]) (0..1 across and down its region) of
  /// [face] is on the car: metres back from the nose, up from the
  /// ground, out from the middle (right: positive).
  (double s, double h, double z) at(PanelFace face, double u, double v) {
    final f = frame;
    switch (face) {
      case PanelFace.sideR:
      case PanelFace.sideL:
        return (
          u * length,
          f.y1 - v * (f.y1 - f.y0),
          face == PanelFace.sideR ? w2 : -w2,
        );
      case PanelFace.top:
        final s = u * length;
        return (s, body.top(s.clamp(0.0, length)), (v - 0.5) * 2 * w2);
      case PanelFace.front:
        return (0, f.y0 + (1 - v) * (f.frontY1 - f.y0), (u - 0.5) * 2 * w2);
      case PanelFace.back:
        return (length, f.y1 - v * (f.y1 - f.y0), (u - 0.5) * 2 * w2);
    }
  }

  /// The page texel of a point on a side (or the top: [h] is then how
  /// far out, z).
  (int, int) texel(PanelFace face, double s, double h) {
    final t = region(face);
    final f = frame;
    final x = t.x + s / length * t.w;
    final y = face == PanelFace.top
        ? t.y + (h + w2) / (2 * w2) * t.h
        : t.y + (f.y1 - h) / (f.y1 - f.y0) * t.h;
    return (x.round(), y.round());
  }
}

/// A livery being painted: which of its colours (as a coat of the
/// paint's finish) covers a point of the car.
class LiveryPaint {
  LiveryPaint(this.spec, this.f)
    : _coats = [for (final c in spec.colors) Coat(spec.finish, c)],
      pattern = PatternPaint(spec.pattern, f, spec.patternColors, spec.finish),
      wrap = WrapPaint(spec.wrap, f, spec.wrapColors),
      job = spec.livery.job ? PaintJob(spec.livery, f, spec.colors) : null;
  final LiverySpec spec;
  final LiveryFrame f;
  final List<Coat> _coats;

  /// The paint's pattern: under the livery, over the body's paint.
  final PatternPaint pattern;

  /// The itasha wrap's backdrop: vinyl over the livery and the paint.
  final WrapPaint wrap;

  /// The show paint job, when the livery is one, and its shades' coats.
  final PaintJob? job;
  final _shades = <int, Coat>{};

  bool get isNone => spec.livery == Livery.none;

  /// The coat over the point [s] back, [h] up, [z] out on [face]
  /// (null: the body's own paint). ([x], [y]: its page texel, for a
  /// fade's dither.)
  Coat? coat(PanelFace face, double s, double h, double z, int x, int y) {
    if (wrap.coat(face, s, h, z, x, y) case final c?) return c;
    if (job != null) {
      if (job!.at(face, s, h, z) case (_, final c)) {
        return _shades[c] ??= Coat(spec.finish, c);
      }
    } else if (!isNone) {
      final k = channel(face, s, h, z, x, y);
      if (k != 0) return _coats[k - 1];
    }
    return pattern.coat(face, s, h, z);
  }

  /// Which of the livery's colours covers the point: 1, 2 or 3 (0:
  /// none).
  int channel(PanelFace face, double s, double h, double z, int x, int y) {
    final side = face == PanelFace.sideR || face == PanelFace.sideL;
    final top = face == PanelFace.top;
    final a = z.abs();
    final l = f.length, base = f.base, crease = f.crease;
    final clear = f.stripTop;
    final fa = f.body.frontAxleS, ra = f.body.rearAxleS;
    final arch = f.body.archRadius;
    if (job != null) return job!.at(face, s, h, z)?.$1 ?? 0;
    if (spec.livery.manga) return mangaChannel(spec.livery, f, face, s, h, z);
    switch (spec.livery) {
      case Livery.none:
      case Livery.mangaInk:
      case Livery.mangaTone:
      case Livery.mangaSpeed:
      case Livery.mangaBurst:
      case Livery.mangaSpot:
      // (Painted by [job].)
      case Livery.monsterFace:
      case Livery.flowingHair:
      case Livery.candyPanels:
      case Livery.webFans:
      case Livery.showScrolls:
      case Livery.tornOpen:
      case Livery.folkFlowers:
      case Livery.colourGrid:
      case Livery.serape:
      case Livery.comicSunset:
      case Livery.boneDriver:
      case Livery.koiWaves:
      case Livery.pixels:
      case Livery.lineScallops:
      case Livery.streetShapes:
      case Livery.flameLicks:
      case Livery.colourBands:
      case Livery.neonGeometry:
      case Livery.galaxy:
        return 0;
      case Livery.twinStripes:
        if (side) return 0;
        if (a > 0.06 && a < 0.2) return 1;
        return a > 0.228 && a < 0.25 ? 2 : 0;
      case Livery.centreStripe:
        if (side) return 0;
        if (a < 0.15) return 1;
        return a > 0.182 && a < 0.206 ? 2 : 0;
      case Livery.offsetStripe:
        if (side) return 0;
        if (z > 0.2 && z < 0.4) return 1;
        return z > 0.432 && z < 0.456 ? 2 : 0;
      case Livery.beltStripe:
        if (top) return 0;
        if (h > clear + 0.02 && h < clear + 0.09) return 1;
        return h > clear + 0.108 && h < clear + 0.128 ? 2 : 0;
      case Livery.rockerStripe:
        if (!side) return 0;
        final s0 = fa + arch + 0.07, s1 = ra - arch - 0.07;
        final y0 = base + 0.1, y1 = math.min(base + 0.19, crease - 0.04);
        // (Its front end cut into three leaning bars.)
        final q = s - s0 - (h - y0) * 0.8;
        if (h > y0 && h < y1 && q > 0 && s < s1) {
          if (q < 0.3) return (q / 0.05).floor().isEven ? 1 : 0;
          return 1;
        }
        if (h > y1 + 0.016 && h < y1 + 0.034 && s > s0 + 0.2 && s < s1) {
          return 2;
        }
        return 0;
      case Livery.rallySplit:
        final d = s - (l * 0.5 + (h - base) * 0.55);
        if (d > 0.17) return 1;
        if (d > 0.085) return 2;
        return d > 0 ? 3 : 0;
      case Livery.fadeBack:
        final t = (s / l - 0.28) / 0.5;
        return t > 0 && dither(x, y, t) ? 1 : 0;
      case Livery.fadeUp:
        if (top) return 0;
        final t = 1.05 - (h - base) / (f.belt(s) - base) * 1.15;
        return t > 0 && dither(x, y, t) ? 1 : 0;
      case Livery.speedBlocks:
        if (top) return 0;
        final y0 = clear + 0.07, y1 = y0 + 0.2;
        if (h < y0 || h > y1) return 0;
        // (Leaning forward: measured back from the tail.)
        var q = l + 0.2 - (s + (h - y0) * 0.5);
        for (final w in const [0.62, 0.36, 0.22, 0.13, 0.08]) {
          if (q < 0) return 0;
          if (q < w) return h > (y0 + y1) / 2 ? 1 : 2;
          q -= w + 0.07;
        }
        return 0;
      case Livery.zigzag:
        if (top) return 0;
        final p = (s / 0.44) % 1;
        final tri = (p < 0.5 ? p : 1 - p) * 2;
        final hc = clear + 0.1 + tri * 0.13;
        if ((h - hc).abs() < 0.038) return 1;
        return (h - (hc - 0.085)).abs() < 0.017 ? 2 : 0;
      case Livery.swoosh:
        if (top) return 0;
        final t = s / l;
        final hc = base + 0.16 + t * t * 0.78;
        final th = 0.035 + 0.13 * t;
        if (h < hc && h > hc - th) return 1;
        return h < hc - th - 0.022 && h > hc - th - 0.03 - 0.05 * t ? 2 : 0;
      case Livery.heritage:
        // Three bands along the side, turned up over the roof.
        // (Sheared, not turned: each band keeps its height.)
        const band = 0.05, slope = 1.5;
        final sk = l * 0.6, h0 = clear + 0.04;
        // (Not over the bonnet: the bands go round the nose below it.)
        if (top && s <= sk) return 0;
        final q = s <= sk ? h - h0 : h - h0 - (s - sk) * slope;
        if (q < 0 || q >= band * 3) return 0;
        return 3 - (q / band).floor().clamp(0, 2);
      case Livery.checker:
        if (!side) return 0;
        final s0 = fa + arch + 0.06, s1 = ra - arch - 0.06;
        const sq = 0.0858;
        final y0 = base + 0.085;
        if (s < s0 || s > s1 || h < y0 || h >= y0 + sq * 2) return 0;
        final i = ((s - s0) / sq).floor(), j = ((h - y0) / sq).floor();
        return (i + j).isEven ? 1 : 2;
      case Livery.flames:
        // How far back the flames reach here: tongues, by height on the
        // sides and by the way across on top.
        final double reach, phase;
        if (side) {
          phase = (h - base) / 0.17;
          reach = l * 0.2;
        } else if (top) {
          phase = a / 0.17 + 0.5;
          reach = l * 0.13;
        } else {
          return face == PanelFace.front ? 1 : 0;
        }
        final p = phase % 1;
        // (A tongue: wide at its root, a point at its tip.)
        final tongue = 1 - (p - 0.5).abs() * 2;
        final long = 0.45 + 0.55 * ((phase.floor() * 7 + 3) % 5) / 4;
        final edge = reach + tongue * tongue * l * (side ? 0.3 : 0.1) * long;
        if (s > edge) return 0;
        return s > edge - 0.05 - tongue * 0.1 ? 2 : 1;
      case Livery.cabBand:
        // Two rows of small checks, a line over and under them.
        if (top) return 0;
        const sq = 0.045;
        final y0 = clear + 0.05, q = h - y0;
        if (q < -0.022 || q >= sq * 2 + 0.022) return 0;
        if (q < -0.008 || q >= sq * 2 + 0.008) return 1;
        if (q < 0 || q >= sq * 2) return 0;
        final i = ((side ? s : z + f.w2) / sq).floor();
        return (i + (q / sq).floor()).isEven ? 1 : 2;
      case Livery.cabDoors:
        // The doors' skin between the wheels, its ends leaning; a stripe
        // along its foot.
        if (!side) return 0;
        // (Its top: the belt, no higher than it is at the door's front.)
        final y0 = f.sill + 0.03;
        final y1 = math.min(f.belt(s), f.belt(fa + arch + 0.3)) - 0.035;
        if (h < y0 || h > y1) return 0;
        final lean = (h - y0) * 0.22;
        final s0 = fa + arch + 0.09 - lean, s1 = ra - arch - 0.09 - lean;
        if (s < s0 || s > s1) return 0;
        return h > y0 + 0.05 && h < y0 + 0.085 ? 2 : 1;
      case Livery.patrolHalves:
        // Everything under the split line, the bonnet and the tail's top;
        // a fine line over the split.
        final split = clear + 0.15;
        if (top) {
          final low = f.body.top(s.clamp(0.0, l)) < clear + 0.45;
          return low && f.body.top(s.clamp(0.0, l)) - f.belt(s) < 0.03 ? 1 : 0;
        }
        if (h < split) return 1;
        return h > split + 0.02 && h < split + 0.036 ? 2 : 0;
      case Livery.patrolBand:
        // A wide band at the waist; over the rear wheel it is cut into
        // leaning bars.
        if (top) return 0;
        final y0 = clear + 0.045, y1 = y0 + 0.13;
        if (h > y1 + 0.016 && h < y1 + 0.03) return 2;
        if (h < y0 || h > y1) return 0;
        if (side && s > ra - arch - 0.12) {
          final q = s - (ra - arch - 0.12) + (h - y0) * 0.7;
          return (q / 0.075).floor().isEven ? 2 : 1;
        }
        return 1;
      case Livery.businessStripe:
        // A broad band along each side under the windows, from behind
        // the nose's corner to the tail; its front end leans back; a
        // fine line runs under it.
        if (!side) return 0;
        final y0 = clear + 0.05;
        // (Its top: under the belt, no higher than at the door's front.)
        final y1 = math.max(
          y0 + 0.07,
          math.min(
            y0 + 0.18,
            math.min(f.belt(s), f.belt(fa + arch + 0.3)) - 0.045,
          ),
        );
        if (s < 0.07 + (h - y0) * 0.7) return 0;
        if (h > y0 && h < y1) return 1;
        // (The line is one row of the page's texels, a row clear of
        // the band: on every body it is whole and the gap is even.)
        final row = (f.frame.y1 - f.frame.y0) / Atlas.sideR.h;
        final under = ((f.frame.y1 - y0) / row + 0.5).floor();
        return ((f.frame.y1 - h) / row).floor() == under + 1 ? 2 : 0;
      case Livery.lightning:
        // A bolt from the nose's shoulder to the tail's foot: long
        // strokes back and down, short kicks forward, thinning.
        if (!side) return 0;
        final y0 = f.sill + 0.03;
        final room = f.belt(fa + arch + 0.3) - 0.03 - y0;
        const pts = [
          (0.07, 0.98),
          (0.37, 0.6),
          (0.3, 0.52),
          (0.64, 0.25),
          (0.57, 0.17),
          (0.95, 0.0),
        ];
        var best = double.infinity;
        for (var i = 0; i + 1 < pts.length; i++) {
          final d = _segDist(
            s,
            h,
            pts[i].$1 * l,
            y0 + pts[i].$2 * room,
            pts[i + 1].$1 * l,
            y0 + pts[i + 1].$2 * room,
          );
          if (d < best) best = d;
        }
        final half = 0.062 - 0.044 * (s / l);
        if (best < half) return 1;
        return best < half + 0.024 ? 2 : 0;
      case Livery.diagonalBands:
        // Leaning back as they rise; over the roof they run on straight
        // across (the roof is one height).
        if (!side && !top) return 0;
        final q = s - (h - base) * 0.6 - l * 0.3;
        if (q < 0 || q > 0.86) return 0;
        final k = (q / 0.3).floor();
        if (q - k * 0.3 > 0.2) return 0;
        return k == 1 ? 2 : 1;
      case Livery.broadcast:
        if (top) return 0;
        final mid = f.sill + (f.belt(fa + arch + 0.3) - f.sill) * 0.46;
        if ((h - mid).abs() < 0.014) return 2;
        if (h < mid) return 1;
        if (!side) return 0;
        // The waves: rings about a point on the line over the rear
        // wheel, the nearest the brightest.
        final dx = s - (ra - 0.04), dy = h - mid;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < 0.06) return 3;
        for (var k = 1; k <= 3; k++) {
          if ((d - (0.06 + k * 0.1)).abs() < 0.021) return k.isOdd ? 2 : 3;
        }
        return 0;
      case Livery.sunrise:
        // A half sun on the sill between the wheels, three rings round
        // it; the outer ring's ends run on along the sill as a line.
        if (!side) return 0;
        final y0 = f.sill + 0.02;
        if (h < y0) return 0;
        final mid = (fa + ra) / 2;
        final reach = math.min(
          f.belt(mid) - 0.04 - y0,
          (ra - fa) / 2 - arch - 0.06,
        );
        final d = math.sqrt((s - mid) * (s - mid) + (h - y0) * (h - y0));
        final t = d / reach;
        if (t < 0.4) return 1;
        if (t < 0.46) return 0;
        if (t < 0.62) return 2;
        if (t < 0.68) return 0;
        if (t < 0.84) return 3;
        if (t < 0.9) return 0;
        if (t < 1) return 1;
        return 0;
    }
  }
}

/// A sticker put on the page: [art]'s middle at the texel ([cx], [cy]).
/// [flip]: left to right (the right side's region is seen mirrored);
/// [turn]: a quarter turn (the top's region: its up is toward the
/// tail).
void stampDecal(
  Page page,
  Decal art,
  int cx,
  int cy, {
  bool flip = false,
  bool turn = false,
  Tex? within,
}) {
  final w = turn ? art.h : art.w, h = turn ? art.w : art.h;
  final x0 = cx - w ~/ 2, y0 = cy - h ~/ 2;
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      // (Turned: the art's top is at the region's right.)
      var ax = turn ? art.w - 1 - j : i;
      final ay = turn ? art.h - 1 - i : j;
      if (flip) ax = art.w - 1 - ax;
      final c = art.at(ax, ay);
      if (c == 0) continue;
      final x = x0 + i, y = y0 + j;
      if (within != null &&
          (x < within.x ||
              y < within.y ||
              x >= within.x + within.w ||
              y >= within.y + within.h)) {
        continue;
      }
      if (x < 0 || y < 0 || x >= pageTexels || y >= pageTexels) continue;
      page.px[y * pageTexels + x] = to15(c);
    }
  }
}

/// Where a body takes its stickers.
class DecalSpots {
  const DecalSpots({
    required this.number,
    required this.doorRow,
    required this.quarter,
    required this.bonnet,
  });

  /// On each side: the number's middle on the door, the rear quarter's
  /// sticker (metres back from the nose, up from the ground).
  final (double s, double h) number, quarter;

  /// The makers' labels along the side's foot, each one's middle: two
  /// on the door, one behind it.
  final List<(double s, double h)> doorRow;

  /// The bonnet's sticker (metres back, out from the middle).
  final (double s, double z) bonnet;
}

/// A race number's picture: [text] (one or two numerals) in the Arcade
/// font, doubled.
Decal numberArt(
  RaceNumber style,
  String text, {
  List<int> colors = const [0xFFF2D640, 0xFF141418],
  int tall = 27,
}) {
  final black = arcadeNumerals(text);
  final w = black.w, h = black.h;
  final ground = colors[0] | 0xFF000000, ink = colors[1] | 0xFF000000;
  // (The numerals in a colour.)
  Decal inked(int c) {
    final d = Decal(w, h);
    for (var i = 0; i < w * h; i++) {
      if (black.px[i] != 0) d.px[i] = c;
    }
    return d;
  }

  final digits = black;
  switch (style) {
    case RaceNumber.disc:
      // (Two numerals: a disc drawn out to a pill.) Its ring: a line
      // just inside its edge.
      const r = 12.5;
      final extra = math.max(0, w - 15);
      final d = Decal.shape(25 + extra, 25, (x, y) {
        final cx = x.clamp(r, r + extra);
        final dx = x - cx, dy = y - r;
        final q = math.sqrt(dx * dx + dy * dy);
        if (q >= r) return 0;
        return q > r - 2.6 && q < r - 1.2 ? ink : ground;
      });
      d.stamp(inked(ink), (d.w - w) ~/ 2, (25 - h) ~/ 2);
      return d;
    case RaceNumber.board:
      final bw = math.max(w + 10, 25);
      final d = Decal(bw, 25)..rect(0, 0, bw, 25, ink);
      d.rect(1, 1, bw - 2, 23, ground);
      d.rect(3, 3, bw - 6, 1, ink);
      d.rect(3, 21, bw - 6, 1, ink);
      d.stamp(inked(ink), (bw - w) ~/ 2, (25 - h) ~/ 2 + 1);
      return d;
    case RaceNumber.shadowed:
      final d = Decal(w + 2, h + 2);
      d.stamp(inked(ink), 2, 2);
      d.stamp(inked(ink), 1, 1);
      d.stamp(inked(ground), 0, 0);
      return d;
    case RaceNumber.sprayed:
      return sprayedNumerals(text, ground, ink, tall: tall);
    case RaceNumber.none:
      return Decal(1, 1);
    case RaceNumber.plain:
      // White numerals, edged black.
      final d = Decal(w, h);
      for (var i = 0; i < w * h; i++) {
        if (digits.px[i] != 0) d.px[i] = 0xFFF4F4F0;
      }
      return d.edged(0xFF141418);
    case RaceNumber.panel:
      final d = Decal(w + 8, h + 6)..rect(0, 0, w + 8, h + 6, 0xFFF4F4F0);
      d.stamp(digits, 4, 3);
      return d.edged(0xFF141418);
    case RaceNumber.roundel:
      // A disc (two numerals: a disc drawn out to a pill).
      const r = 11.5;
      final extra = math.max(0, w - 15);
      final d = Decal.shape(23 + extra, 23, (x, y) {
        final cx = x.clamp(r, r + extra);
        final dx = x - cx, dy = y - r;
        return dx * dx + dy * dy < r * r ? 0xFFF4F4F0 : 0;
      });
      d.stamp(digits, (d.w - w) ~/ 2, (23 - h) ~/ 2);
      return d;
  }
}

/// Each numeral as a hand draws it with a can: strokes through points on
/// a 10 by 18 field.
const _sprayStrokes = {
  '0': [
    [
      (5, 0),
      (1, 3),
      (0, 9),
      (1, 15),
      (5, 18),
      (9, 15),
      (10, 8),
      (9, 3),
      (4, 0),
    ],
  ],
  '1': [
    [(1, 4), (5, 0), (5, 18)],
  ],
  '2': [
    [(0, 4), (3, 0), (8, 1), (9, 5), (6, 10), (0, 18), (10, 17)],
  ],
  '3': [
    [
      (0, 2),
      (5, 0),
      (9, 3),
      (8, 7),
      (4, 9),
      (9, 11),
      (9, 15),
      (5, 18),
      (0, 16),
    ],
  ],
  '4': [
    [(6, 0), (0, 11), (10, 11)],
    [(7, 6), (7, 18)],
  ],
  '5': [
    [(9, 0), (1, 0), (1, 8), (6, 7), (10, 11), (8, 16), (4, 18), (0, 16)],
  ],
  '6': [
    [(8, 0), (2, 5), (0, 12), (3, 18), (8, 17), (10, 13), (7, 9), (1, 11)],
  ],
  '7': [
    [(0, 1), (10, 0), (6, 8), (3, 18)],
  ],
  '8': [
    [
      (8, 2),
      (4, 0),
      (1, 3),
      (3, 8),
      (8, 11),
      (9, 16),
      (5, 18),
      (1, 15),
      (3, 10),
      (8, 6),
      (8, 2),
    ],
  ],
  '9': [
    [(9, 7), (4, 9), (0, 5), (3, 0), (8, 1), (9, 7), (7, 18)],
  ],
};

/// [text]'s numerals sprayed on by hand: [paint] over a loose pass of
/// [under], the can's mist as single texels round the edge, a few runs.
Decal sprayedNumerals(String text, int paint, int under, {int tall = 27}) {
  const m = 4;
  final big = tall / 18, step = (15.5 * big).round(), thick = 1.25 * big;
  final glyphs = [for (final c in text.split('')) ?_sprayStrokes[c]];
  if (glyphs.isEmpty) return arcadeNumerals(text);
  final d = Decal(
    step * glyphs.length + 2 * m - (5 * big).round(),
    tall + 2 * m + 5,
  );
  int hash(int x, int y) {
    var h = (x * 73856093) ^ (y * 19349663) ^ 0x5bd1;
    h = (h ^ (h >> 13)) * 1274126177;
    return (h >> 16) & 255;
  }

  /// How far (texels) each texel is from the strokes.
  double near(double x, double y) {
    var best = 99.0;
    for (final (g, strokes) in glyphs.indexed) {
      // (No two alike: each a little higher, bigger or leant.)
      final dy = const [0.0, 1.0, -0.6][g % 3], lean = g.isEven ? 0.06 : -0.05;
      for (final s in strokes) {
        for (var i = 0; i + 1 < s.length; i++) {
          double px(int k) =>
              m + g * step + big * (s[k].$1 - lean * (s[k].$2 - 9));
          double py(int k) => m - 1 + dy + big * s[k].$2;
          final ax = px(i),
              ay = py(i),
              bx = px(i + 1) - ax,
              by = py(i + 1) - ay;
          final t = (((x - ax) * bx + (y - ay) * by) / (bx * bx + by * by))
              .clamp(0.0, 1.0);
          final ex = x - ax - bx * t, ey = y - ay - by * t;
          best = math.min(best, math.sqrt(ex * ex + ey * ey));
        }
      }
    }
    return best;
  }

  void pass(int c, double ox, double oy, double r, double mist) {
    for (var y = 0; y < d.h; y++) {
      for (var x = 0; x < d.w; x++) {
        final e = near(x - ox, y - oy) - r;
        if (e <= 0 || (e < mist && hash(x, y) / 255 > 0.35 + 0.6 * e / mist)) {
          d.px[y * d.w + x] = c;
        }
      }
    }
  }

  pass(under, 1.8, 1.6, thick, 1.2);
  pass(paint, 0, 0, thick, 2.2);
  // Runs: from under a stroke's low edge, thinning to a bead.
  for (final (g, _) in glyphs.indexed) {
    for (final (dx, long) in const [(0.35, 8), (0.7, 5)]) {
      final x = m + g * step + (10 * big * dx).round() + (g.isOdd ? 1 : 0);
      var y = d.h - 1;
      while (y > 0 && d.px[y * d.w + x] != paint) {
        y--;
      }
      for (var i = 1; i <= long && y + i < d.h; i++) {
        d.px[(y + i) * d.w + x] = paint;
      }
    }
  }
  return d;
}

/// Paints [spec]'s number and panel stickers on [page] at [spots].
void paintStickers(
  Page page,
  LiverySpec spec,
  LiveryFrame f,
  DecalSpots spots,
) {
  void sides(Decal art, (double, double) at) {
    for (final face in [PanelFace.sideR, PanelFace.sideL]) {
      final (x, y) = f.texel(face, at.$1, at.$2);
      stampDecal(
        page,
        art,
        x,
        y,
        flip: face == PanelFace.sideR,
        within: LiveryFrame.region(face),
      );
    }
  }

  if (makerRows[spec.door] case final row?) {
    for (final (i, id) in row.$2.indexed) {
      if (i < spots.doorRow.length) sides(makerArt(id), spots.doorRow[i]);
    }
  }
  // (A taxi's or a patrol car's crest on the door's middle: a race
  // number has that place first.)
  if (stickerIn(serviceCrests, spec.crest)?.art case final art?
      when spec.number == RaceNumber.none) {
    sides(art, spots.number);
  }
  final quarter = makerStacks[spec.quarter] != null
      ? makerStack(makerStacks[spec.quarter]!.$2)
      : stickerIn(sceneStickers, spec.quarter)?.art;
  if (quarter != null) sides(quarter, spots.quarter);
  if (stickerIn(sceneStickers, spec.bonnet)?.art case final art?) {
    final (x, y) = f.texel(PanelFace.top, spots.bonnet.$1, spots.bonnet.$2);
    stampDecal(page, art, x, y, turn: true, within: Atlas.top);
  }
  final b = f.body;
  final tx = f.length / Atlas.sideR.w;
  final fa = b.frontAxleS, ra = b.rearAxleS, arch = b.archRadius;
  final ty = (f.frame.y1 - f.frame.y0) / Atlas.sideR.h;
  // Signwriting: on the panel behind the doors where there is one wide
  // enough (a van's side), else across the doors between the wheels.
  // The wrap's character first: lettering and numbers go over it.
  if (spec.wrapPicture case final pic? when spec.wrap != WrapStyle.none) {
    if (spec.wrap == WrapStyle.mural) {
      paintWrapMural(page, pic, f);
    } else {
      paintWrapPicture(page, pic, f);
    }
  }
  final (signS, signRoom, signLow, signTop) = signSpot(f);
  if (signArt(
        spec.sign,
        spec.signName,
        spec.signLine,
        spec.letterColors[0] | 0xFF000000,
        spec.letterColors[1] | 0xFF000000,
        maxW: (signRoom / tx).floor().clamp(30, 64),
        maxH: ((signTop - signLow) / ty).floor(),
      )
      case final art?) {
    final mid = math.max(signTop - art.h * ty / 2, signLow + art.h * ty / 2);
    sides(art, (signS, mid));
  }
  // The side script: along the sill between the wheels.
  final room = ra - fa - 2 * arch - 0.08;
  if (scriptArt(
        spec.script,
        spec.scriptText,
        spec.letterColors[0] | 0xFF000000,
        spec.letterColors[1] | 0xFF000000,
        maxW: (room / tx).floor(),
      )
      case final art?) {
    sides(art, ((fa + ra) / 2, f.sill + 0.045 + art.h * ty / 2));
  }
  if (spec.number != RaceNumber.none) {
    final art = numberArt(
      spec.number,
      spec.numberText,
      colors: spec.numberColors,
    );
    if (spec.number == RaceNumber.sprayed) {
      // (As big as the panel under the window takes, whatever the body.)
      final (at, h) = spots.number;
      final top = f.belt(at) - 0.02;
      // (Over the front wheel, a cab-over's: down to its arch.)
      final low = (at - fa).abs() < arch + 0.2
          ? math.max(f.sill, arch * 1.9)
          : f.sill;
      final big = numberArt(
        spec.number,
        spec.numberText,
        colors: spec.numberColors,
        tall: ((top - low) * 0.78 / ty).floor().clamp(16, 30),
      );
      sides(big, (at, math.min(h, top - big.h * ty / 2)));
    } else {
      sides(art, spots.number);
    }
    // On the top too: the bonnet (a body with none: the roof's front),
    // the roof.
    final roof = b.roofSpan;
    final hasBonnet = b.cabin.first.$1 > 0.62;
    final rs = roof.$2 - roof.$1;
    final mid = (roof.$1 + roof.$2) / 2;
    // (A body with no bonnet and a roof too short for two: one, in the
    // roof's middle.)
    final two = rs > 1.3;
    final at = <double>[
      if (spec.numberTop.onBonnet)
        hasBonnet
            ? b.cabin.first.$1 * 0.5
            : (two && spec.numberTop.onRoof ? roof.$1 + 0.36 : mid),
      if (spec.numberTop.onRoof)
        if (hasBonnet || !spec.numberTop.onBonnet)
          mid
        else if (two)
          roof.$2 - 0.36,
    ];
    for (final s in at) {
      final (x, y) = f.texel(PanelFace.top, s, 0);
      stampDecal(page, art, x, y, turn: true, within: Atlas.top);
    }
  }
}

/// Where [f]'s signwriting goes on a side: its middle (metres back from
/// the nose), the room it has along the car, and its lowest and highest
/// lines. A blank box side (a panel van's) takes it over the rear wheel,
/// a side with a panel behind the doors takes it there, any other across
/// the doors between the wheels.
(double s, double room, double low, double top) signSpot(LiveryFrame f) {
  final b = f.body;
  final fa = b.frontAxleS, ra = b.rearAxleS, arch = b.archRadius;
  final s0 = fa + arch + 0.05, s1 = ra - arch - 0.05;
  final low = f.sill + 0.05;
  // (Under the windows all along it.)
  double top(double s, double room) =>
      [
        for (final ds in [-0.4, 0.0, 0.4]) f.belt(s + ds * room),
      ].reduce(math.min) -
      0.06;
  if (b.doors.isNotEmpty) {
    final back = b.doors.last.toS + 0.07;
    final overWheel = b.wheelRadius + arch + 0.06;
    final end = b.length - 0.15;
    if (end - back > 0.9 &&
        top((back + end) / 2, end - back) > overWheel + 0.6) {
      final room = math.min(end - back, 1.1);
      final s = back + room / 2;
      return (s, room, overWheel, math.min(top(s, room), overWheel + 0.85));
    }
    if (s1 - back > 0.62) {
      final s = (back + s1) / 2;
      return (s, s1 - back, low, top(s, s1 - back));
    }
  }
  // (Across the doors, as a signwriter letters a short car.)
  final room = math.min(s1 - s0, 1.1);
  return ((s0 + s1) / 2, room, low, top((s0 + s1) / 2, room));
}

/// Paints the window stickers' tiles: the banner, the back window's and
/// the side windows' stickers, each at its tile's top left.
void paintWindowStickers(Page page, LiverySpec spec) {
  void tile(Tex t, Decal? art) {
    if (art == null) return;
    for (var j = 0; j < art.h && j < t.h; j++) {
      for (var i = 0; i < art.w && i < t.w; i++) {
        final c = art.at(i, j);
        page.px[(t.y.toInt() + j) * pageTexels + t.x.toInt() + i] = to15(
          c == 0 ? 0xFFF4F4F0 : c,
        );
      }
    }
  }

  tile(Atlas.banner, spec.bannerArt);
  tile(Atlas.rearSticker, spec.rearArt);
  tile(Atlas.windowSticker, spec.windowArt);
}

/// A window sticker's part of its tile [t]: [art]'s size at the tile's
/// top left.
Tex stickerTex(Tex t, Decal art) => Tex(
  t.x,
  t.y,
  math.min(art.w.toDouble(), t.w),
  math.min(art.h.toDouble(), t.h),
);

/// Paints the number plate's tile: [text] typed in the Small font on a
/// plate of [style].
void paintPlate(Page page, PlateStyle style, String text) {
  final (paper, ink, edge) = switch (style) {
    PlateStyle.white => (0xFFF0EEE4, 0xFF1E5A3A, 0xFF1E5A3A),
    PlateStyle.yellow => (0xFFF0C830, 0xFF141418, 0xFF141418),
    PlateStyle.black => (0xFF18181C, 0xFFE4E4DE, 0xFFA8ACB2),
    PlateStyle.green => (0xFF1E6A44, 0xFFF4F4F0, 0xFFF4F4F0),
    PlateStyle.band => (0xFFF0EEE4, 0xFF141418, 0xFF141418),
  };
  const t = Atlas.plate;
  final w = t.w.toInt(), h = t.h.toInt();
  final d = Decal(w, h)..rect(0, 0, w, h, edge);
  d.rect(1, 1, w - 2, h - 2, paper);
  final band = style == PlateStyle.band ? 4 : 0;
  if (band > 0) d.rect(1, 1, band, h - 2, 0xFF2A58C8);
  // The fixing bolts.
  final bolt = style == PlateStyle.black ? 0xFF6A6E74 : 0xFF8A8E94;
  d.set(band + 6, 2, bolt);
  d.set(w - 7, 2, bolt);
  final tw = typedWidth(text);
  typeOn(d, text, band + 1 + (w - 2 - band - tw) ~/ 2, 5, ink);
  final paperGrain = grain('paper');
  final x0 = t.x.toInt(), y0 = t.y.toInt();
  for (var j = 0; j < h; j++) {
    for (var i = 0; i < w; i++) {
      page.px[(y0 + j) * pageTexels + x0 + i] = to15(
        paperGrain.tint(d.px[j * w + i], x0 + i, y0 + j, 0.035),
      );
    }
  }
}

/// A texel's own number, the same every time.
double _hash(int x, int y, [int seed = 0]) {
  var h = (x * 374761393 + y * 668265263 + seed * 362437) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h ^= h >> 16;
  return (h & 0xFFFF) / 65536;
}

/// Smooth noise at ([x], [y]) (lattice of one), 0..1.
double _noise(double x, double y, [int seed = 0]) {
  final xi = x.floor(), yi = y.floor();
  var fx = x - xi, fy = y - yi;
  fx = fx * fx * (3 - 2 * fx);
  fy = fy * fy * (3 - 2 * fy);
  final a = _hash(xi, yi, seed), b = _hash(xi + 1, yi, seed);
  final c = _hash(xi, yi + 1, seed), d = _hash(xi + 1, yi + 1, seed);
  return a + (b - a) * fx + (c - a + (a - b + d - c) * fx) * fy;
}

double _segDist(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final dx = bx - ax, dy = by - ay;
  final l = dx * dx + dy * dy;
  final t = l < 1e-12
      ? 0.0
      : (((px - ax) * dx + (py - ay) * dy) / l).clamp(0.0, 1.0);
  final qx = ax + dx * t - px, qy = ay + dy * t - py;
  return math.sqrt(qx * qx + qy * qy);
}

/// A barn find's texel: [c] (the paint at [x], [y] on [face], [s] back,
/// [h] up, [z] out; [r] its own random number; [rf], [rr] how far it is
/// from the front and rear hubs) faded, rusted through and dusty.
int _barnFind(
  int c,
  LiveryFrame f,
  PanelFace face,
  double s,
  double h,
  double z,
  int x,
  int y,
  double r,
  bool bumper,
  double rf,
  double rr,
) {
  final body = f.body;
  final arch = body.archRadius;
  final hub = body.wheelRadius;
  final side = face == PanelFace.sideR || face == PanelFace.sideL;
  final seed = face.index + 1;
  final a = z.abs();
  final metal = grain('gunmetal');
  if (bumper) {
    // Plastic goes grey and chalky.
    return mix(desaturate(c, 0.5), 0xFF8C8C88, 0.22 + 0.1 * r);
  }
  // The paint: flat and faded everywhere, chalky in patches where the
  // light came in on it (the top most).
  final sun = face == PanelFace.top ? 1.0 : (side ? 0.55 : 0.7);
  final chalk =
      (_noise(s * 2.2, a * 2.2 + h * 1.6, 17) * 0.65 +
          _noise(s * 8, a * 8 + h * 5, 18) * 0.35) *
      sun;
  c = mix(desaturate(c, 0.38), 0xFFE8E4D8, 0.13);
  if (chalk > 0.5) {
    c = mix(desaturate(c, 0.35), 0xFFF2EEE2, 0.24);
  } else if (chalk > 0.42) {
    c = mix(c, 0xFFF2EEE2, 0.1);
  }
  // Rust: where water sat (the arches, sills, seams, gutters and edges),
  // and broken through the flat panels in blotches of its own.
  var wgt = 0.0;
  final roof = body.roofSpan;
  if (side) {
    for (final (rw, reach) in [(rr, 0.16), (rf, 0.13)]) {
      if (rw > arch - 0.02 && rw < arch + reach && h > hub - 0.08) {
        wgt = math.max(wgt, 1.0 * (1 - (rw - arch).abs() / reach));
      }
    }
    if (h < f.sill + 0.12) {
      wgt = math.max(wgt, 0.9 * (1 - (h - f.base) / (f.sill + 0.12 - f.base)));
    }
    for (final d in body.doors) {
      for (final edge in [d.fromS, d.toS]) {
        if ((s - edge).abs() < 0.035 && h < f.belt(s) - 0.02) {
          wgt = math.max(wgt, 0.5 + 0.3 * (1 - (h - f.sill) / 0.5));
        }
      }
    }
    // Runs from the window's foot and the gutter: narrow streaks, each
    // its own length.
    final belt = f.belt(s);
    final col = _hash((s / 0.035).floor(), seed, 211);
    if (col < 0.3 && h < belt && h > belt - 0.08 - col * 0.9) {
      wgt = math.max(wgt, 0.62 - (belt - h) * 0.9);
    }
    if (s < 0.1 || s > f.length - 0.1) wgt = math.max(wgt, 0.5);
  } else if (face == PanelFace.top) {
    if (s < 0.2) wgt = 0.75 * (1 - s / 0.2);
    if (s > f.length - 0.14) wgt = 0.6;
    if (a > f.w2 - 0.16) wgt = math.max(wgt, 0.65 * (a - (f.w2 - 0.16)) / 0.1);
    for (final e in [roof.$1, roof.$2]) {
      if ((s - e).abs() < 0.08) wgt = math.max(wgt, 0.6);
    }
  } else {
    // The nose and the tail: under the lamps and along the panel's foot.
    final up = h - f.crease;
    if (up > 0 && up < 0.16) wgt = 0.7 * (1 - up / 0.16);
    if (a > f.w2 - 0.12) wgt = math.max(wgt, 0.45);
  }
  // (The blotches: a slow noise, so they are few and big.)
  final blot =
      _noise(s * 1.7 + 3.1, (side ? h : a) * 2.3 + face.index * 5.7, 23) *
          0.75 +
      _noise(s * 6.5, (side ? h : a) * 6.5, 24) * 0.25;
  if (blot > 0.6) wgt = math.max(wgt, (blot - 0.6) * 4.2);
  if (wgt > 0) {
    final n = _noise(x / 2.6, y / 2.6, 90 + seed) * 0.7 + r * 0.3;
    final k = wgt.clamp(0.0, 1.15);
    if (n < k * 0.3) {
      // (Eaten right through: a dark hole in the middle of the worst.)
      c = k > 0.95 && n < 0.09
          ? shade(_rustCore, 0.45)
          : metal.tint(_rustCore, x, y, 0.3);
    } else if (n < k * 0.58) {
      c = metal.tint(_rust, x, y, 0.3);
    } else if (n < k * 0.72) {
      c = mix(c, _rustEdge, 0.7);
    } else if (n < k * 0.84) {
      c = mix(c, _rustEdge, 0.28);
    }
  }
  // Dust: settled thick on everything that looks up, thin on the sides'
  // shoulders, wiped by nothing.
  final lie = face == PanelFace.top
      ? 0.34
      : (side && h > f.belt(s) - 0.07 ? 0.2 : 0.07);
  final d = lie * (0.7 + 0.6 * _noise(x / 3.1, y / 3.1, 130 + seed));
  final step = ((d + (r - 0.5) * 0.1) * 6).floor() / 6;
  if (step > 0) c = mix(c, _dust, step.clamp(0.0, 0.6));
  return c;
}

/// A barn find's wheels: the rims' paint and metal on [page] gone to
/// rust (the wheel's own tile inside [rim] of its [radius], and the
/// rims' small tiles), the tyres grey with dust.
void paintWheelRust(Page page, double radius, double rim) {
  final metal = grain('gunmetal');
  int rusted(int c, int x, int y, double k) {
    final n = _noise(x / 2.1, y / 2.1, 171) * 0.6 + _hash(x, y, 172) * 0.4;
    if (n < k * 0.45) return metal.tint(_rustCore, x, y, 0.3);
    if (n < k * 0.85) return metal.tint(_rust, x, y, 0.3);
    return mix(desaturate(c, 0.5), _rustEdge, 0.45);
  }

  const t = Atlas.wheel;
  for (var y = t.y.toInt(); y < t.y + t.h; y++) {
    for (var x = t.x.toInt(); x < t.x + t.w; x++) {
      final u = (x + 0.5 - t.x) / t.w, v = (y + 0.5 - t.y) / t.h;
      final dx = (u - 0.5) * 2 * radius, dy = (0.5 - v) * 2 * radius;
      final rho = math.sqrt(dx * dx + dy * dy);
      final i = y * pageTexels + x;
      if (rho > radius) continue;
      page.px[i] = to15(
        rho > rim
            // (Dust in the tyre's wall, most at its foot.)
            ? mix(page.px[i], _dust, 0.16 + 0.1 * (0.5 - dy / radius))
            : rusted(page.px[i], x, y, 0.95),
      );
    }
  }
  for (final t in [Atlas.rimPaint, Atlas.rimDeep, Atlas.rimLip]) {
    for (var y = t.y.toInt(); y < t.y + t.h; y++) {
      for (var x = t.x.toInt(); x < t.x + t.w; x++) {
        final i = y * pageTexels + x;
        page.px[i] = to15(rusted(page.px[i], x, y, 0.95));
      }
    }
  }
}

/// A barn find's small paint tiles on [page] (the door jambs' and the
/// painted kit's, the bay's, the aero parts'): faded like the body; the
/// steel ones speckled with rust.
void paintBarnTiles(Page page) {
  final metal = grain('gunmetal');
  for (final (t, steel) in [
    (Atlas.jamb, true),
    (Atlas.bay, true),
    (Atlas.aero, false),
    (Atlas.rivet, false),
  ]) {
    for (var y = t.y.toInt(); y < t.y + t.h; y++) {
      for (var x = t.x.toInt(); x < t.x + t.w; x++) {
        final i = y * pageTexels + x;
        var c = mix(desaturate(page.px[i], 0.42), 0xFFE8E4D8, 0.17);
        if (steel) {
          // (Fine speckle: a tile repeats, so no patch to catch the eye.)
          final n = _hash(x, y, 191);
          if (n < 0.07) {
            c = metal.tint(_rust, x, y, 0.3);
          } else if (n < 0.14) {
            c = mix(c, _rustEdge, 0.4);
          }
        }
        page.px[i] = to15(c);
      }
    }
  }
}

const _rustCore = 0xFF4E2C18, _rust = 0xFF8A4A22, _rustEdge = 0xFFB4682C;
const _dust = 0xFFB4A688, _mud = 0xFF75654A, _mudWet = 0xFF4E4232;
const _primer = 0xFF8E9092, _plasticBare = 0xFF2A2A2E;

/// Paints [wear] and [dirt] over the body's paint on [page]: where a
/// car really wears and gathers dirt (corners, edges, arches, sills, the
/// tail), not evenly all over.
void paintWear(Page page, LiveryFrame f, Wear wear, Dirt dirt) {
  if (wear == Wear.showroom && dirt == Dirt.clean) return;
  final l = f.length, base = f.base, crease = f.crease;
  final body = f.body;
  final fa = body.frontAxleS, ra = body.rearAxleS, arch = body.archRadius;
  final hub = body.wheelRadius;
  final metal = grain('gunmetal'), paper = grain('paper');
  final door = body.doors.isEmpty ? null : body.doors.first;
  final roof = body.roofSpan;
  // A side's scratches, as lines (fractions of the length, heights).
  const scratches = [
    [(0.34, 0.615), (0.47, 0.585)],
    [(0.36, 0.6), (0.44, 0.578)],
    [(0.68, 0.7), (0.76, 0.62)],
    [(0.5, 0.4), (0.57, 0.385)],
    [(0.2, 0.66), (0.245, 0.69)],
  ];
  const texel = 0.0172;

  for (final face in PanelFace.values) {
    final t = LiveryFrame.region(face);
    final side = face == PanelFace.sideR || face == PanelFace.sideL;
    final seed = face.index + 1;
    for (var y = t.y.toInt(); y < t.y + t.h; y++) {
      for (var x = t.x.toInt(); x < t.x + t.w; x++) {
        final u = (x + 0.5 - t.x) / t.w, v = (y + 0.5 - t.y) / t.h;
        final (s, h, z) = f.at(face, u, v);
        final a = z.abs();
        final i = y * pageTexels + x;
        var c = page.px[i];
        final r = _hash(x, y, seed);
        // Plastic (the bumpers) does not rust or fade.
        final bumper = side
            ? h < crease && (s < fa - arch || s > ra + arch)
            : (face != PanelFace.top && h < crease);
        // How far the texel is from each wheel's hub (on a side).
        final rf = math.sqrt((s - fa) * (s - fa) + (h - hub) * (h - hub));
        final rr = math.sqrt((s - ra) * (s - ra) + (h - hub) * (h - hub));

        // --- Wear -------------------------------------------------------
        if (wear == Wear.primerDoor &&
            face == PanelFace.sideL &&
            door != null &&
            s > door.fromS + 0.012 &&
            s < door.toS - 0.012 &&
            h > f.sill + 0.02 &&
            h < f.belt(s) - 0.012) {
          // A door in primer: chalky and flat, sanded patches.
          final n = _noise(s * 7, h * 7, 41);
          c = paper.tint(n > 0.62 ? shade(_primer, 0.86) : _primer, x, y, 0.1);
        }
        if (wear == Wear.scratched || wear == Wear.primerDoor) {
          // Scuffed bumper corners: the bare plastic showing.
          final corner = side
              ? (s < 0.13 || s > l - 0.13) && h < crease - 0.03 && h > base
              : (face != PanelFace.top && a > f.w2 - 0.2 && h < crease - 0.03);
          if (corner && _noise(x / 2.2, y / 1.4, seed) > 0.58) {
            c = mix(c, _plasticBare, 0.7);
          }
        }
        if (wear == Wear.scratched || wear == Wear.weathered) {
          // Stone chips on the nose and the bonnet's front.
          final nose =
              face == PanelFace.front ||
              (face == PanelFace.top && s < 0.3) ||
              (side && s < 0.5 && h < crease + 0.1);
          if (nose && r < (face == PanelFace.front ? 0.045 : 0.025)) {
            c = mix(c, 0xFFB4B4AE, 0.6);
          }
        }
        if (wear == Wear.scratched && side) {
          for (final (k, line) in scratches.indexed) {
            // (Each side its own.)
            if ((k + seed).isOdd && k > 1) continue;
            final dy = face == PanelFace.sideL ? 0.03 : 0.0;
            final d = _segDist(
              s,
              h,
              line[0].$1 * l,
              line[0].$2 + dy,
              line[1].$1 * l,
              line[1].$2 + dy,
            );
            if (d < texel * 0.55 && r > 0.12) c = mix(c, 0xFFF0F0EC, 0.5);
          }
        }
        if (wear == Wear.weathered && !bumper) {
          // The lacquer gone chalky where the sun stands on it: the roof
          // and the bonnet, in patches; a little down the shoulders.
          final sun = face == PanelFace.top
              ? 1.0
              : (side && h > f.belt(s) - 0.1 ? 0.45 : 0.0);
          if (sun > 0) {
            final n =
                _noise(s * 2.6, z * 2.6 + h, 7) * 0.7 +
                _noise(s * 9, z * 9 + h * 4, 8) * 0.3;
            final k = n * sun;
            if (k > 0.5) {
              c = mix(desaturate(c, 0.4), 0xFFFFFFFF, 0.24);
              // (Worn through to the primer in the middle of a patch.)
              if (k > 0.68 && r < 0.4) c = mix(c, _primer, 0.45);
            } else if (k > 0.45) {
              c = mix(desaturate(c, 0.2), 0xFFFFFFFF, 0.1);
            }
          }
        }
        if (wear == Wear.rusty && !bumper) {
          // Where water sits: the arches' lips, the sills, the hatch's
          // foot, the bonnet's front edge, the gutters.
          var wgt = 0.0;
          if (side) {
            if (rr > arch - 0.02 && rr < arch + 0.1 && h > hub - 0.05) {
              wgt = math.max(wgt, 0.82 * (1 - (rr - arch).abs() / 0.1));
            }
            if (rf > arch - 0.02 && rf < arch + 0.08 && h > hub - 0.05) {
              wgt = math.max(wgt, 0.55 * (1 - (rf - arch).abs() / 0.08));
            }
            if (h < f.sill + 0.07 && s > fa && s < ra) {
              wgt = math.max(wgt, 0.62 * (1 - (h - base) / (f.sill + 0.07)));
            }
            if (door != null && (s - door.toS).abs() < 0.05 && h < crease) {
              wgt = math.max(wgt, 0.45);
            }
          } else if (face == PanelFace.top) {
            if (s < 0.14) wgt = 0.42 * (1 - s / 0.14);
            if (s > roof.$1 && s < roof.$2 && a > f.w2 - 0.14) {
              wgt = math.max(wgt, 0.5 * (a - (f.w2 - 0.14)) / 0.09);
            }
            if ((s - roof.$2).abs() < 0.06) wgt = math.max(wgt, 0.4);
          } else if (face == PanelFace.back) {
            if (h > crease && h < crease + 0.12) {
              wgt = 0.5 * (1 - (h - crease) / 0.12);
            }
          }
          if (wgt > 0) {
            final n = _noise(x / 2.6, y / 2.6, 90 + seed) * 0.7 + r * 0.3;
            if (n < wgt * 0.55) {
              c = metal.tint(n < wgt * 0.3 ? _rustCore : _rust, x, y, 0.3);
            } else if (n < wgt * 0.7) {
              c = mix(c, _rustEdge, 0.7);
            } else if (n < wgt * 0.82) {
              // (The paint bubbling at a patch's edge.)
              c = mix(c, _rustEdge, 0.28);
            }
          }
        }

        if (wear == Wear.barnFind) {
          c = _barnFind(c, f, face, s, h, z, x, y, r, bumper, rf, rr);
        }

        // --- Dirt -------------------------------------------------------
        if (dirt != Dirt.clean && face != PanelFace.top) {
          // Dust: thick low down, thinning by the belt; the tail takes
          // more (it is drawn in behind the car), in streaks.
          final up = ((h - base) / (f.belt(s) - base)).clamp(0.0, 1.6);
          var k = up < 1 ? 0.62 * (1 - up) * (1 - up) : 0.0;
          if (face == PanelFace.back) k = 0.3 + 0.5 * (1 - up / 1.6);
          if (side && s > ra - 0.1 && up < 1) k += 0.14 * (1 - up);
          k *= 0.75 + 0.5 * _noise(x / 1.3, y / 9, 60 + seed);
          if (dirt == Dirt.muddy) k *= 0.8;
          // (In steps, as the page's other shades.)
          final step = ((k + (r - 0.5) * 0.16) * 5).floor() / 5;
          if (step > 0) c = mix(c, _dust, step.clamp(0.0, 0.8));
        }
        if (dirt == Dirt.dusty && face == PanelFace.top) {
          if (r < 0.1) c = mix(c, _dust, 0.2);
        }
        if (dirt == Dirt.muddy) {
          var m = 0.0;
          if (side) {
            // Thrown up behind each wheel, and a little before it; caked
            // along the sill.
            for (final (rw, axle) in [(rf, fa), (rr, ra)]) {
              if (rw < arch - 0.03 || h < hub - 0.1) continue;
              final behind = s - axle;
              final reach = behind > 0 ? 0.5 : 0.16;
              final fall = 1 - (rw - arch) / reach;
              final low = 1 - ((h - base) / 0.55).clamp(0.0, 1.0);
              if (fall > 0) m = math.max(m, fall * (0.45 + 0.55 * low));
            }
            if (h < base + 0.1) m = math.max(m, 0.9 - (h - base) * 3);
          } else if (face == PanelFace.back) {
            m = 0.75 - (h - base) * 1.5;
          } else if (face == PanelFace.front) {
            m = 0.5 - (h - base) * 2;
          }
          if (m > 0) {
            // Blobs (a coarse noise) and spatter (single texels).
            final n =
                _noise(x / 2.6, y / 2.6, 30 + seed) * 0.75 +
                _noise(x / 1.1, y / 1.1, 31 + seed) * 0.25;
            if (n < m * 0.72) {
              c = paper.tint(n < m * 0.4 ? _mudWet : _mud, x, y, 0.1);
            } else if (r < m * 0.14) {
              c = mix(c, _mud, 0.85);
            }
          }
        }
        page.px[i] = to15(c);
      }
    }
  }
}
