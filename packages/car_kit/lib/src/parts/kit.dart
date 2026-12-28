/// The front and rear kits: bumpers, grilles, headlights and their
/// covers, fog lamps, tow hooks, taillights and exhausts. Every part
/// reads only the body's mounts (the bumper's section, the lamp sockets,
/// the grille opening, the exhaust's cut-out), so it fits any body that
/// has room for it; one that has not says why ([CarOption.fit]).
library;

import '../design.dart';
import '../mounts.dart';

T _named<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

/// The front bumper.
enum FrontBumper {
  stock('Stock', 'The body\'s own bumper'),
  lip('Lip', 'A chin lip under the stock bumper'),
  aero('Full aero', 'A deep jaw with a wide mouth and a splitter on rods'),
  rally('Rally', 'Square pockets for fog lamps'),
  chunky(
    'Chunky',
    'A deep square bumper in the accent colour, ribbed along its face, '
        'its ends turned round the corners',
  ),
  overrider(
    'Chrome blade',
    'A slim chromed blade on brackets, two upright overriders on it',
  ),
  wideMouth(
    'Wide mouth',
    'A deep jaw, its mouth open right across: an intercooler\'s core '
        'shows in it, a brake duct each side',
  ),
  micro(
    'Microcar',
    'One smooth nose in the body\'s colour, no second colour and no '
        'intakes on it, a small rounded bumper moulded right across it '
        'and round the corners, a dark slot under it (photo 102)',
  ),
  steelBar('Steel bar', 'A plain chromed girder on brackets'),
  bullBar('Bull bar', 'A steel hoop and lamp guards over the bumper'),
  pushBar(
    'Push bar',
    'Two rubber-faced uprights and two rails before the bumper',
  ),
  winch('Winch bumper', 'A steel plate bumper with a winch and shackles');

  const FrontBumper(this.label, this.note);
  final String label, note;
  static const slot = 'bumperF';
  static FrontBumper of(CarDesign d) => _named(values, d.parts[slot]);

  /// It is made of steel (not painted with the body).
  bool get steel => this == steelBar || this == winch;

  /// A bright bar before a plain valance.
  bool get bar => this == steelBar || this == overrider;

  /// It is moulded in the accent colour (not painted with the body).
  bool get moulded => this == chunky;

  /// It is one moulding with the nose, all in the body's first colour:
  /// the two-tone's second colour and its line stop at the bumper's
  /// ends ([microShade] paints it).
  bool get oneNose => this == micro;
}

/// The microcar bumper's rounded moulding up the bumper's face (0 its
/// bottom, 1 its top): from [microV0] to [microV1], its belly at
/// [microBelly], standing [microProud] metres before the nose's line.
/// Under it, down to the bumper's foot, a dark slot.
const microV0 = 0.15, microV1 = 0.68, microBelly = 0.4, microProud = 0.052;

/// The grille.
enum Grille {
  stock('Stock', 'Thin bars across the slot'),
  mesh('Mesh', 'Black woven mesh'),
  slats('Slats', 'Three deep louvres in the trim'),
  chromeRetro('Chrome retro', 'A bright frame and upright bars'),
  ribbed(
    'Ribbed panel',
    'A pressed panel over the nose between the lamps: a raised middle '
        'with louvres, split down its centre, mesh vents over it where '
        'the nose is tall',
  ),
  chromeBar(
    'Chrome bars',
    'Bright bars in a dark band right across the nose, from lamp to lamp',
  ),
  delete('Delete', 'Smoothed over in the body colour'),
  intercooler('Intercooler', 'No grille: the intercooler\'s core shows');

  const Grille(this.label, this.note);
  final String label, note;
  static const slot = 'grille';
  static Grille of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The headlights.
enum Headlights {
  rect('Rectangular', 'The stock lamp: reflector and indicator in one'),
  roundSingle('Round', 'One round lamp, the indicator beside it'),
  roundTwin('Twin round', 'Two round lamps side by side'),
  roundPod(
    'Round pods',
    'One big round lamp in a chrome ring, standing on a ribbed cheek '
        'panel in its own bucket, a round amber indicator by it',
  ),
  roundEyes(
    'Round eyes',
    'One big round lamp in a deep chrome bezel at each corner of a '
        'smooth nose, a round amber indicator by it',
  ),
  frogEye(
    'Frog eyes',
    'Big round lamps in long pods of the body colour, standing high and '
        'proud of the nose',
  ),
  popUp(
    'Pop-up headlights',
    'Lamp boxes that rise out of the bonnet (out of the nose on a body '
        'with no bonnet), the lamp on each box\'s front; down, the nose '
        'is smooth (an opening part, \'lamps\')',
  ),
  cutIn(
    'Cut-in',
    'A round lamp and a small one beside it, sunk in funnels cut into a '
        'smooth nose',
  ),
  boxFour(
    'Box four',
    'Two square lamps a side in a black box standing on the nose, an '
        'amber indicator at its outer end',
  ),
  slim('Slim', 'A thin lamp strip right across each corner of a smooth nose'),
  square('Square', 'A square sealed beam, the indicator beside it'),
  slant('Slant', 'The stock lamp under a brow that slopes to the grille');

  /// The lamp stands on the nose in a bucket of its own (not set in the
  /// socket).
  bool get pod => this == roundPod;

  /// A whole corner of the nose: a panel over the body's own lamp
  /// socket, the lamps standing on it (kit_retro.dart, kit_faces.dart).
  bool get cheek =>
      this == roundPod ||
      this == roundEyes ||
      this == frogEye ||
      this == boxFour ||
      this == slim;

  /// Its indicator is a round amber lamp (the second half of the tile).
  bool get roundIndicator =>
      this == roundPod || this == roundEyes || this == frogEye || this == cutIn;

  /// Its lamps are in boxes that rise.
  bool get lids => this == popUp;

  const Headlights(this.label, this.note);
  final String label, note;
  static const slot = 'headlights';
  static Headlights of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What covers the headlights.
/// The part that raises [Headlights.popUp]'s lamp boxes ([CarPose]):
/// both turn together. How far they turn up (radians): a box in the
/// bonnet, and one that swings out of the nose of a body with none.
const lampLidsId = 'lamps';

/// Each lamp box's own lid, on the part that raises both: open, it has
/// turned its box back down while the other stays up (a wink).
String lampWinkId(CarSide side) => 'wink.${side.name}';
const lampBoxHoodOpen = 0.62, lampBoxNoseOpen = 1.2;

enum LightCovers {
  none('None', ''),
  clear('Clear', 'A smooth clear cover over the socket'),
  yellow('Yellow film', 'The lenses tinted yellow'),
  smoked('Smoked covers', 'Dark smoked covers over the lamps (photo 4)'),
  eyelids('Eyelids', 'Body-colour lids over the top of the lamps');

  const LightCovers(this.label, this.note);
  final String label, note;
  static const slot = 'lightCovers';
  static LightCovers of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The fog lamps.
enum FogLamps {
  none('None', ''),
  roundYellow('Round yellow', 'Two round yellow lamps on the bumper'),
  square('Square', 'Two flat white lamps on the bumper'),
  squareYellow('Square yellow', 'Two square yellow pods on the bumper'),
  rallyPods('Rally pods', 'Four big lamps on a bar before the grille');

  const FogLamps(this.label, this.note);
  final String label, note;

  /// Its lenses are yellow.
  bool get yellow => this == roundYellow || this == squareYellow;

  /// Its lamps are square.
  bool get isSquare => this == square || this == squareYellow;

  static const slot = 'fogLamps';
  static FogLamps of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The tow hook.
enum TowHook {
  none('None', ''),
  strap('Strap', 'A webbing loop in the accent colour'),
  steel('Steel hook', 'A fixed steel eye');

  const TowHook(this.label, this.note);
  final String label, note;
  static const slot = 'towHook';
  static TowHook of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The rear bumper.
enum RearBumper {
  stock('Stock', 'The body\'s own bumper'),
  diffuser('Diffuser', 'Fins under the stock bumper'),
  step('Step', 'A steel step bumper with a tread plate'),
  towHitch('Tow hitch', 'A receiver and ball under the stock bumper'),
  longTail(
    'Long tail',
    'The tail stretched back on a deck behind the bumper, a tall fin up '
        'each side at its end and a blade across between them (photo 43)',
  );

  const RearBumper(this.label, this.note);
  final String label, note;
  static const slot = 'bumperR';
  static RearBumper of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Why the long tail does not go with the rest of [d] (null: it does):
/// its fin is the tail's wing, a tall exhaust would rise through its
/// deck, a shop box stands where it reaches.
String? longTailCombo(CarDesign d) {
  final wing = d.parts['wing'] ?? 'none';
  if (wing != 'none') {
    return 'Its fins and blade are the tail\'s wing: take the wing off first';
  }
  if (Exhaust.of(d).tall) {
    return 'The tall pipes would rise through its deck: take another '
        'exhaust first';
  }
  if (d.parts['backFit'] == 'shopBox') {
    return 'The shop box stands where it reaches: take the box off first';
  }
  return null;
}

/// The doors the long tail keeps shut on a body with [m] (their movers'
/// ids): rear doors that swing out sideways or drop down through its
/// fins and deck. A game leaves them shut while it is fitted.
List<String> longTailKeepsShut(CarMounts m, Iterable<String?> movers) {
  final shut = <String>{};
  final hatch = m.find(MountKind.hatch);
  if (hatch is DoorMount &&
      (hatch.door == DoorKind.barn || hatch.door == DoorKind.dropSide)) {
    shut.add(hatch.id);
  }
  for (final id in movers) {
    if (id != null && id.contains('.twin.')) shut.add(id);
  }
  return [...shut]..sort();
}

/// The taillights.
enum Taillights {
  stock('Stock', 'Indicator, tail and reverse in one tall lamp'),
  round('Round', 'Two round lamps, one over the other'),
  clear('Clear', 'Clear lenses over chrome, coloured bulbs'),
  smoked('Smoked', 'The stock lamp behind dark lenses'),
  ledBar('LED bar', 'Thin bright bars on a dark panel');

  const Taillights(this.label, this.note);
  final String label, note;
  static const slot = 'taillights';
  static Taillights of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The exhaust's tip.
enum Exhaust {
  stock('Stock', 'A plain pipe tucked under the bumper'),
  singleRound('Single round', 'One bright round tip'),
  oval('Oval', 'One wide oval tip'),
  twin('Twin', 'Two round tips side by side'),
  centre(
    'Centre cluster',
    'A wide flat tip in the middle of the tail, two round tips either side '
        'of it (photo 77)',
  ),
  sideExit('Side exit', 'Out under the sill, ahead of the rear wheel'),
  highExit('High exit', 'A stack up the rear corner, clear of water and mud'),
  quad('Quad', 'Two round tips under each corner of the tail'),
  sidePipes(
    'Side pipes',
    'A long pipe hung along each sill, its mouth ahead of the rear wheel',
  ),
  takeyari(
    'Takeyari',
    'Two tall pipes raked back from under the tail, cut at a slant',
  ),
  takeyariTall('Takeyari, upright', 'Two pipes straight up past the roof'),
  takeyariCross(
    'Takeyari, crossed',
    'One pipe from each corner, crossing behind the tail',
  ),
  takeyariRoof(
    'Takeyari, over the roof',
    'Two pipes up the tail and forward over the roof, past the windscreen',
  ),
  takeyariZigzag(
    'Takeyari, lightning',
    'One pipe zigzagging up the rear corner like a bolt of lightning',
  ),
  takeyariOrgan(
    'Takeyari, organ pipes',
    'Four stepped pipes leaning out from each corner of the tail',
  ),
  takeyariSingle(
    'Takeyari, single',
    'One straight pipe up from the corner of the tail, past the roof '
        '(photo 28)',
  );

  const Exhaust(this.label, this.note);
  final String label, note;
  static const slot = 'exhaust';
  static Exhaust of(CarDesign d) => _named(values, d.parts[slot]);

  /// A show exhaust, laid round the car as it is built
  /// (pipes_build.dart); the others are tips in the tail's cut-out
  /// (kit_build.dart).
  bool get custom => index >= quad.index;

  /// Two pipes side by side from one collector across the run's end.
  bool get paired =>
      this == twin ||
      this == quad ||
      this == takeyari ||
      this == takeyariTall ||
      this == takeyariRoof;

  /// Out under the sill, not under the tail.
  bool get atSill => this == sideExit || this == sidePipes;

  /// Up the rear corner, behind the wheel.
  bool get atCorner => this == highExit || this == takeyariZigzag;

  /// Pipes standing up past the roof.
  bool get tall => index >= takeyari.index;
}

/// What the show exhausts' pipes are finished in ([Exhaust.custom]; a
/// plain tip is always bright).
enum PipeFinish {
  chrome('Bright', 'Polished steel, blued by the heat toward the mouth'),
  painted('Painted', 'In the accent colour'),
  black('Black', 'Heat-proof black');

  const PipeFinish(this.label, this.note);
  final String label, note;
  static const slot = 'pipeFinish';
  static PipeFinish of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A mark painted on a bumper's face.
enum ArtKind {
  /// An intake: a dark opening.
  hole,

  /// A bar in the accent colour.
  accent,

  /// A woven mesh in an opening.
  mesh,

  /// A red reflector.
  reflector,

  /// An intercooler's core: fine fins between flat tubes.
  core,
}

/// A mark on a bumper's flat face, in the face's own measure, so it
/// lands on any body's bumper: across from [a0] to [a1] (0 the middle, 1
/// the face's edge; on both sides unless [side] says one: -1 left, 1
/// right) and up from [v0] to [v1] (0 the bumper's bottom, 1 its top).
class BumperArt {
  const BumperArt(
    this.kind,
    this.a0,
    this.a1,
    this.v0,
    this.v1, {
    this.side = 0,
  });
  final ArtKind kind;
  final double a0, a1, v0, v1;
  final int side;

  /// Whether it covers the point [a] across (signed: left below 0), [v]
  /// up.
  bool covers(double a, double v) {
    if (side != 0 && a * side < 0) return false;
    final x = a.abs();
    return x >= a0 && x <= a1 && v >= v0 && v <= v1;
  }
}

/// A design's kit choices.
class KitSpec {
  const KitSpec({
    this.bumperF = FrontBumper.stock,
    this.grille = Grille.stock,
    this.headlights = Headlights.rect,
    this.covers = LightCovers.none,
    this.fogs = FogLamps.none,
    this.hook = TowHook.none,
    this.bumperR = RearBumper.stock,
    this.taillights = Taillights.stock,
    this.exhaust = Exhaust.stock,
  });

  factory KitSpec.of(CarDesign d) => KitSpec(
    bumperF: FrontBumper.of(d),
    grille: Grille.of(d),
    headlights: Headlights.of(d),
    covers: LightCovers.of(d),
    fogs: FogLamps.of(d),
    hook: TowHook.of(d),
    bumperR: RearBumper.of(d),
    taillights: Taillights.of(d),
    exhaust: Exhaust.of(d),
  );

  final FrontBumper bumperF;
  final Grille grille;
  final Headlights headlights;
  final LightCovers covers;
  final FogLamps fogs;
  final TowHook hook;
  final RearBumper bumperR;
  final Taillights taillights;
  final Exhaust exhaust;

  /// Everything stock: what a body is drawn with by itself.
  bool get isStock =>
      bumperF == FrontBumper.stock &&
      grille == Grille.stock &&
      headlights == Headlights.rect &&
      covers == LightCovers.none &&
      fogs == FogLamps.none &&
      hook == TowHook.none &&
      bumperR == RearBumper.stock &&
      taillights == Taillights.stock &&
      exhaust == Exhaust.stock;

  /// Whether the grille's slot keeps its dark surround (smoothed over:
  /// it does not).
  bool get grilleSurround => grille != Grille.delete;

  /// Whether the body paints the dark surround round its lamp sockets
  /// (not under a whole front: its nose is smooth, in the body colour).
  bool get lampSurround =>
      !headlights.cheek &&
      headlights != Headlights.popUp &&
      headlights != Headlights.cutIn;

  /// The marks on the front bumper's face.
  List<BumperArt> get frontArt => switch (bumperF) {
    // Two intakes with a bar across each, a slot under the plate.
    FrontBumper.stock ||
    FrontBumper.lip ||
    FrontBumper.bullBar ||
    FrontBumper.pushBar => const [
      BumperArt(ArtKind.hole, 0.38, 0.9, 0.31, 0.58),
      BumperArt(ArtKind.accent, 0.38, 0.9, 0.415, 0.475),
      BumperArt(ArtKind.hole, 0, 0.54, 0.05, 0.155),
    ],
    // A wide mouth in the jaw, a brake duct each side.
    FrontBumper.aero => const [
      BumperArt(ArtKind.mesh, 0, 0.6, -0.12, 0.22),
      BumperArt(ArtKind.hole, 0.68, 0.92, -0.08, 0.2),
      BumperArt(ArtKind.accent, 0.68, 0.92, 0.2, 0.25),
      BumperArt(ArtKind.hole, 0.4, 0.9, 0.4, 0.56),
    ],
    // (The pockets are modelled.) A slot under the plate.
    FrontBumper.rally => const [
      BumperArt(ArtKind.mesh, 0, 0.4, 0.05, 0.17),
      BumperArt(ArtKind.accent, 0.42, 0.9, 0.86, 0.93),
    ],
    // The mouth, an intercooler's core in it; a brake duct each side.
    FrontBumper.wideMouth => const [
      BumperArt(ArtKind.hole, 0, 0.7, -0.12, 0.5),
      BumperArt(ArtKind.core, 0, 0.66, -0.08, 0.46),
      BumperArt(ArtKind.hole, 0.76, 0.93, -0.04, 0.4),
      BumperArt(ArtKind.accent, 0.76, 0.93, 0.16, 0.21),
    ],
    // (A microcar's nose: plain.)
    FrontBumper.micro ||
    FrontBumper.steelBar ||
    FrontBumper.overrider ||
    FrontBumper.winch ||
    FrontBumper.chunky => const [],
  };

  /// The marks on the rear bumper's face.
  List<BumperArt> get rearArt => switch (bumperR) {
    RearBumper.step || RearBumper.longTail => const [],
    _ => [
      // The notch over the exhaust (a side or high exit leaves none).
      if (exhaust != Exhaust.sideExit &&
          exhaust != Exhaust.highExit &&
          exhaust != Exhaust.centre)
        const BumperArt(ArtKind.hole, 0.57, 0.78, -0.2, 0.16, side: -1),
      const BumperArt(ArtKind.reflector, 0.69, 0.9, 0.73, 0.88),
      if (bumperR == RearBumper.diffuser)
        const BumperArt(ArtKind.hole, 0, 0.5, -0.2, 0.2),
    ],
  };
}

String _mm(double m) => '${(m * 1000).round()}';

BumperMount? _bumper(CarMounts m, MountKind k) {
  final b = m.find(k);
  return b is BumperMount ? b : null;
}

/// How tall the bumper's face is on [m] (0: it publishes no section).
double bumperFace(CarMounts m, MountKind k) {
  final b = _bumper(m, k);
  return b == null ? 0 : b.sections.last.y - b.sections.first.y;
}

/// The least bumper face a bumper with pockets or a winch needs: on a
/// body whose bumper is shorter it hangs below the body's line, and a
/// step's girder fills the face (parts/kit_build.dart).
const tallBumper = 0.2;

/// Pods on a bar before the grille need the bumper's top below the
/// lamps.
String? fitPods(CarMounts m) {
  final b = _bumper(m, MountKind.bumperF);
  final s = m.find(MountKind.headSocket, CarSide.right);
  if (b == null || s is! OpeningMount) return null;
  final room = s.centre.y + s.height / 2 - b.sections.last.y;
  return room >= 0.1
      ? null
      : 'Needs ${_mm(0.1)} mm between the bumper\'s top and the lamps\' '
            '(here: ${_mm(room)} mm)';
}
