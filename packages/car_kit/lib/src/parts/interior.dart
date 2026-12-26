/// The interior: seats and their covers, the steering wheel, the gear
/// lever and its knob, what stands on the dash, mats, a roll cage,
/// harnesses and what is behind the front seats. As the kits and the
/// aero parts, every part reads only the body's mounts (the cabin: its
/// floor, walls, seat spots, steering column, dash and roof lining); one
/// a body has no room for says why ([CarOption.fit]).
library;

import 'package:engine3d/engine3d.dart' show Vector3;

import '../design.dart';
import '../mounts.dart';

T _named<T extends Enum>(List<T> values, String? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}

/// The front seats. [half]: a seat's half width; [sink]: how much lower
/// than the body's seat spot the hips sit; [recline]: how far the
/// backrest leans back as built (radians); [maxRecline]: as far as it
/// goes for a tall driver; [maxDrop]: how far the cushion can be set
/// down.
enum Seats {
  buckets(
    'Buckets',
    'Two shaped seats with side bolsters and headrests',
    half: 0.22,
    recline: 0.21,
    maxRecline: 0.56,
    maxDrop: 0.05,
  ),
  bench(
    'Bench',
    'One seat right across, a low back',
    half: 0.22,
    recline: 0.17,
    maxRecline: 0.3,
    maxDrop: 0.03,
  ),
  splitBench(
    'Split bench',
    'Two flat halves side by side, each with its own back',
    half: 0.235,
    recline: 0.19,
    maxRecline: 0.5,
    maxDrop: 0.04,
  ),
  racing(
    'Racing buckets',
    'Deep fixed-back shells with shoulder wings',
    half: 0.215,
    sink: 0.04,
    recline: 0.2,
    maxRecline: 0.2,
    maxDrop: 0.06,
  ),
  captain(
    'Captain chairs',
    'Wide, tall armchairs with an armrest each',
    half: 0.235,
    recline: 0.23,
    maxRecline: 0.6,
    maxDrop: 0.04,
  );

  const Seats(
    this.label,
    this.note, {
    required this.half,
    this.sink = 0,
    required this.recline,
    required this.maxRecline,
    required this.maxDrop,
  });
  final String label, note;
  final double half, sink, recline, maxRecline, maxDrop;
  static const slot = 'seats';
  static Seats of(CarDesign d) => _named(values, d.parts[slot]);

  /// One seat across the cabin.
  bool get across => this == bench;
}

/// What the seats' panels are covered in: the material and its pattern
/// (the owner's interior photos: plaid and zebra cloth, diamond-quilted,
/// pleated and button-tufted leather, bouclé centres in suede, two-tone
/// striped vinyl, quilted pastels with little printed motifs, harlequin
/// diamonds, herringbone tweed, shag fur). Colours: the seats' channels
/// ('seat' the sides, 'seat2' the panels, 'seat3' a pattern's own
/// colour). [material]: what it is made of, for the game data; [whole]:
/// a cloth whose pattern runs right round the seat (its sides too, unless
/// [SeatSides] says otherwise).
enum SeatCover {
  plain('Plain', 'Grained vinyl with pleated panels', 'vinyl'),
  velour('Velour', 'Soft brushed cloth in wide channels', 'velour'),
  corduroy('Corduroy', 'Fine ribbed cloth', 'corduroy'),
  quilted('Quilted diamond', 'Leather stitched in diamonds', 'leather'),
  check(
    'Check inserts',
    'A woven check in the panels, vinyl round it',
    'cloth',
  ),
  leather('Leather', 'Smooth leather, a seam across each panel', 'leather'),
  pleated('Pleated leather', 'Fat stitched rolls across the seat', 'leather'),
  tufted(
    'Button tufted',
    'Leather puffed into diamonds by deep buttons',
    'leather',
  ),
  suede('Suede', 'Soft brushed suede, no seams', 'suede'),
  boucle('Bouclé', 'Fluffy looped wool, flecked', 'boucle'),
  shag('Shag fur', 'Long shaggy fur right round the seat', 'fur', whole: true),
  sportCloth(
    'Sport cloth',
    'Woven cloth flecked in the pattern colour, fine channels',
    'cloth',
  ),
  tweed(
    'Herringbone tweed',
    'A woven zigzag of two threads right round the seat',
    'cloth',
    whole: true,
  ),
  tartan(
    'Tartan',
    'Plaid in three colours right round the seat',
    'cloth',
    whole: true,
  ),
  zebra(
    'Zebra stripe',
    'Wavy stripes woven right round the seat',
    'cloth',
    whole: true,
  ),
  harlequin('Harlequin', 'Cloth in diamonds of two colours', 'cloth'),
  stripes('Striped vinyl', 'Two-tone vinyl, a stripe down each pleat', 'vinyl'),
  motifs(
    'Quilted motifs',
    'Soft quilting, a little star or heart printed in each diamond',
    'vinyl',
  );

  const SeatCover(this.label, this.note, this.material, {this.whole = false});
  final String label, note, material;
  final bool whole;
  static const slot = 'seatCover';
  static SeatCover of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What the seats' sides and bolsters are covered in (the panels are the
/// [SeatCover]): [match] keeps the cover's own (vinyl round a check,
/// leather round quilting, suede round bouclé, the pattern itself round a
/// whole-seat cloth); the rest put any cover in another material's
/// sides, in the 'seat' colour (bouclé centres in suede, a tartan in
/// leather, cloth panels in vinyl).
enum SeatSides {
  match('As the cover', "The cover's own sides"),
  vinyl('Vinyl', 'Grained vinyl'),
  leather('Leather', 'Smooth leather'),
  suede('Suede', 'Soft brushed suede'),
  cloth('Cloth', 'Plain woven cloth'),
  velour('Velour', 'Soft brushed velour'),
  corduroy('Corduroy', 'Fine ribbed cloth');

  const SeatSides(this.label, this.note);
  final String label, note;
  static const slot = 'seatSides';
  static SeatSides of(CarDesign d) => _named(values, d.parts[slot]);

  /// The sides as built round [c] (never [match]).
  static SeatSides resolve(SeatSides s, SeatCover c) => s != match
      ? s
      : switch (c) {
          SeatCover.plain ||
          SeatCover.check ||
          SeatCover.stripes ||
          SeatCover.motifs => vinyl,
          SeatCover.velour => velour,
          SeatCover.corduroy => corduroy,
          SeatCover.quilted ||
          SeatCover.leather ||
          SeatCover.pleated ||
          SeatCover.tufted => leather,
          SeatCover.suede || SeatCover.boucle => suede,
          SeatCover.sportCloth || SeatCover.harlequin => cloth,
          // (A whole-seat cloth: its own pattern.)
          SeatCover.shag ||
          SeatCover.tweed ||
          SeatCover.tartan ||
          SeatCover.zebra => match,
        };
}

/// The steering wheel. [radius]: to the rim's outside; [dish]: how far
/// the rim stands off the hub towards the driver; [rim]: how thick the
/// rim is.
enum SteeringWheel {
  twoSpoke('Stock two-spoke', 'A plain wheel, a wide pad', 0.175, 0.012, 0.03),
  threeSpoke('Three-spoke', 'A sport wheel, a round boss', 0.17, 0.02, 0.032),
  deepDish(
    'Deep dish',
    'The rim far out on three long spokes',
    0.165,
    0.085,
    0.03,
  ),
  smallRace('Small race', 'Small and thick, a flat bottom', 0.14, 0.03, 0.036),
  thinRetro(
    'Thin retro',
    'A big thin wooden rim on slim bright spokes',
    0.19,
    0.03,
    0.02,
  );

  const SteeringWheel(this.label, this.note, this.radius, this.dish, this.rim);
  final String label, note;
  final double radius, dish, rim;
  static const slot = 'steering';
  static SteeringWheel of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The gear lever.
enum Shifter {
  floor('Floor', 'A lever in a gaiter on the floor'),
  column('Column', 'A stalk on the steering column'),
  short('Short shift', 'A short lever on a raised plinth');

  const Shifter(this.label, this.note);
  final String label, note;
  static const slot = 'shifter';
  static Shifter of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The lever's knob.
enum ShiftKnob {
  ball('Ball', 'A round black knob'),
  tall('Tall', 'A long bright grip'),
  clear('Clear', 'A clear plastic ball with a little shape inside');

  const ShiftKnob(this.label, this.note);
  final String label, note;
  static const slot = 'shiftKnob';
  static ShiftKnob of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is on the dash.
enum Dash {
  stock('Stock', 'The dash as the body has it'),
  gaugePod('Gauge pod', 'Three extra dials in a pod, turned to the driver'),
  screen('Screen', 'A flat screen on a foot in the middle');

  const Dash(this.label, this.note);
  final String label, note;
  static const slot = 'dash';
  static Dash of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A small ornament on the dash (or hung from the mirror).
enum DashOrnament {
  none('None', 'Nothing on the dash'),
  helmet('Helmet', 'A little racing helmet on the dash, a stripe over it'),
  figure('Nodding dog', 'A nodding dog on the dash'),
  charm('Hanging charm', 'A lucky charm on a cord under the mirror, a tassel'),
  airHorns(
    'Musical air horns',
    'A row of five chrome trumpets on the dash, stepped short to long, '
        'their bells to the windscreen (photo 52)',
  );

  const DashOrnament(this.label, this.note);
  final String label, note;
  static const slot = 'ornament';
  static DashOrnament of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Curtains inside the windows: down the sides behind the front seats
/// where there is a cabin there, across the back glass where there is
/// not (a two-seater, a truck's cab).
enum Curtains {
  none('None', 'Bare windows'),
  tied('Tied back', 'Gathered and tied at each end under a frilled pelmet'),
  drawn('Drawn', 'Pulled shut across the glass');

  const Curtains(this.label, this.note);
  final String label, note;
  static const slot = 'curtains';

  /// Their colour's channel.
  static const channel = 'curtain';
  static Curtains of(CarDesign d) => _named(values, d.parts[slot]);
}

/// Where a cabin's curtains hang: the run down each side (rear x to
/// front x) when there is at least a window's length behind the front
/// seats and glass in the sides there ([sideGlass]; a panel van has
/// none), else null (they hang across the back glass).
(double, double)? curtainRun(CabinMount c, {bool sideGlass = true}) {
  if (!sideGlass) return null;
  final front = c.driverSeat.hip.x - seatBehind - 0.02;
  var rear = c.rearX + 0.03;
  while (rear < front && c.headroomAt(rear) - c.sideY < 0.2) {
    rear += 0.02;
  }
  return front - rear >= 0.3 ? (rear, front) : null;
}

/// The floor mats.
enum Mats {
  plain('Plain', 'Ribbed rubber'),
  chequer('Chequer', 'Two-colour squares');

  const Mats(this.label, this.note);
  final String label, note;
  static const slot = 'mats';
  static Mats of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The roll cage.
enum RollCage {
  none('None', ''),
  half('Half cage', 'A hoop behind the front seats, stays to the back'),
  full('Full cage', 'The hoop, bars along the roof and down the pillars');

  const RollCage(this.label, this.note);
  final String label, note;
  static const slot = 'rollCage';
  static RollCage of(CarDesign d) => _named(values, d.parts[slot]);
}

/// The harnesses.
enum Harness {
  none('None', ''),
  fourPoint('Four-point', 'Two shoulder straps and a lap belt on each bucket');

  const Harness(this.label, this.note);
  final String label, note;
  static const slot = 'harness';
  static Harness of(CarDesign d) => _named(values, d.parts[slot]);
}

/// What is behind the front seats.
enum RearCabin {
  seat('Rear seat', 'A bench (where the body has a second row)'),
  foldFlat('Fold-flat seats', 'The rear backrest folded down flat'),
  cargoFloor('Cargo floor', 'No rear seat: a flat load floor with runners');

  const RearCabin(this.label, this.note);
  final String label, note;
  static const slot = 'rearCabin';
  static RearCabin of(CarDesign d) => _named(values, d.parts[slot]);
}

/// A design's interior choices.
class InteriorSpec {
  const InteriorSpec({
    this.seats = Seats.buckets,
    this.cover = SeatCover.plain,
    this.sides = SeatSides.match,
    this.wheel = SteeringWheel.twoSpoke,
    this.shifter = Shifter.floor,
    this.knob = ShiftKnob.ball,
    this.dash = Dash.stock,
    this.mats = Mats.plain,
    this.cage = RollCage.none,
    this.harness = Harness.none,
    this.rear = RearCabin.seat,
    this.ornament = DashOrnament.none,
    this.curtains = Curtains.none,
  });

  factory InteriorSpec.of(CarDesign d) => InteriorSpec(
    seats: Seats.of(d),
    cover: SeatCover.of(d),
    sides: SeatSides.of(d),
    wheel: SteeringWheel.of(d),
    shifter: Shifter.of(d),
    knob: ShiftKnob.of(d),
    dash: Dash.of(d),
    mats: Mats.of(d),
    cage: RollCage.of(d),
    harness: Harness.of(d),
    rear: RearCabin.of(d),
    ornament: DashOrnament.of(d),
    curtains: Curtains.of(d),
  );

  final Seats seats;
  final SeatCover cover;
  final SeatSides sides;
  final SteeringWheel wheel;
  final Shifter shifter;
  final ShiftKnob knob;
  final Dash dash;
  final Mats mats;
  final RollCage cage;
  final Harness harness;
  final RearCabin rear;
  final DashOrnament ornament;
  final Curtains curtains;
}

String _mm(double m) => '${(m * 1000).round()}';

// --- The seats' shape (shared by the builder, the fits and the seating) --

/// A seat runs this far ahead of the hips and this far behind them (its
/// backrest's top, leaning back).
const seatAhead = 0.33, seatBehind = 0.33;

/// The rear bench: its half width inside the walls.
double rearBenchHalf(CabinMount c) => c.halfWidth - 0.02;

/// The front seats' spots, from the left.
List<SeatSpot> frontRow(CabinMount c) => c.rows.first;

/// The rear seats' spots (empty: the body has one row).
List<SeatSpot> rearRow(CabinMount c) =>
    c.rows.length > 1 ? c.rows[1] : const [];

/// A bench runs right across: the body needs two seats in front.
String? fitBench(CarMounts m) => frontRow(m.cabin).length >= 2
    ? null
    : 'Needs two front seats (this body has one)';

/// The least room between two front seats (a console's width).
const seatGap = 0.02;

/// Why front seats reaching [outer] from the hips towards the door and
/// [inner] towards the middle have no room in [m]'s cabin (null: they
/// fit).
String? _fitWidth(CarMounts m, double outer, double inner, String what) {
  final c = m.cabin, row = frontRow(c);
  final out = row.map((s) => s.hip.z.abs()).reduce((a, b) => a > b ? a : b);
  final room = c.doorHalfWidth - out;
  if (room + 1e-9 < outer + 0.01) {
    return '$what need ${_mm(outer + 0.01)} mm from the hips to the door '
        '(here: ${_mm(room)} mm)';
  }
  if (row.length > 1) {
    final apart = (row.last.hip.z - row.first.hip.z).abs();
    if (apart + 1e-9 < 2 * inner + seatGap) {
      return '$what need ${_mm(2 * inner + seatGap)} mm between the '
          'hips (here: ${_mm(apart)} mm)';
    }
  }
  return null;
}

/// A split bench's halves nearly meet in the middle: each one's half
/// width in the cabin [c].
double splitHalf(CabinMount c) {
  final row = frontRow(c);
  if (row.length < 2) return Seats.splitBench.half;
  final apart = (row.last.hip.z - row.first.hip.z).abs();
  return (apart / 2 - 0.008).clamp(0.18, 0.3);
}

String? fitSplitBench(CarMounts m) =>
    fitBench(m) ??
    _fitWidth(m, splitHalf(m.cabin), Seats.splitBench.half, 'The halves');

String? fitCaptain(CarMounts m) => _fitWidth(
  m,
  Seats.captain.half,
  Seats.captain.half + captainArm,
  'Captain chairs',
);

/// A captain chair's armrest: how far it stands out from the seat,
/// towards the middle of the car.
const captainArm = 0.04;

/// The least a cage's hoop needs behind the front seats' backs.
const hoopRoom = 0.08;

/// Where a cage's main hoop stands (x): just behind the front seats.
double hoopX(CabinMount c) => c.driverSeat.hip.x - seatBehind - hoopRoom / 2;

/// A cage's hoop stands between the front seats' backs and whatever is
/// behind them (a rear seat, the cab's back wall).
String? fitCage(CarMounts m) {
  final c = m.cabin;
  final back = c.driverSeat.hip.x - seatBehind;
  final rear = rearRow(c);
  final limit = rear.isEmpty ? c.rearX : rear.first.hip.x + seatAhead;
  final room = back - limit;
  if (room + 1e-9 < hoopRoom) {
    return 'Needs ${_mm(hoopRoom)} mm behind the front seats for its hoop '
        '(here: ${_mm(room < 0 ? 0 : room)} mm)';
  }
  return null;
}

/// A full cage runs along the roof to the windscreen: it needs a roof
/// lining longer than the hoop is far back.
String? fitFullCage(CarMounts m) {
  final c = m.cabin;
  final why = fitCage(m);
  if (why != null) return why;
  final run = c.headerX - hoopX(c);
  return run >= 0.3
      ? null
      : 'Needs 300 mm of roof ahead of its hoop (here: ${_mm(run)} mm)';
}

/// Fold-flat seats and a cargo floor take the rear seat's place.
String? fitRearRow(CarMounts m) => rearRow(m.cabin).isEmpty
    ? 'Needs a rear seat row (this body has one row)'
    : null;

/// The floor a lever needs between the seats' fronts and the dash.
const leverRoom = 0.17;

/// A lever on the floor stands ahead of the seats, behind the dash.
String? fitFloorLever(CarMounts m) {
  final c = m.cabin;
  final room = c.dashX - (c.driverSeat.hip.x + seatAhead);
  return room + 1e-9 >= leverRoom
      ? null
      : 'Needs ${_mm(leverRoom)} mm of floor between the seats and the dash '
            '(here: ${_mm(room < 0 ? 0 : room)} mm)';
}

/// A seat as built: where a sitter's hips go, and how far the seat can
/// be set for a tall one (the game data's seat spots).
class CarSeat {
  const CarSeat({
    required this.id,
    required this.hip,
    required this.cushionY,
    required this.driver,
    required this.row,
    required this.half,
    required this.recline,
    required this.maxRecline,
    required this.maxDrop,
    this.cushion,
    this.back,
    this.pivot,
    this.tallest = 0,
    this.shortest = 0,
  });

  /// 'front.right', 'front.left', 'rear.right'...
  final String id;

  /// The hip joint (car space) and the cushion's top under it.
  final Vector3 hip;
  final double cushionY;
  final bool driver;

  /// 0: the front row.
  final int row;

  /// The seat's half width at the hips.
  final double half;

  /// How far the backrest leans back as built, and at most (radians);
  /// how far the cushion can be set down.
  final double recline, maxRecline, maxDrop;

  /// The pieces that move when the seat is set (`Car.setSeat`): the
  /// cushion's and the backrest's names, the backrest's hinge. Null: the
  /// seat is fixed (a rear bench).
  final String? cushion, back;
  final Vector3? pivot;

  /// The tallest person who fits (standing height, metres; the seat set
  /// down and back as far as it goes), and for the driver's seat the
  /// shortest whose hands still reach the wheel (the feet and the pedals
  /// are not judged; 0: not worked out).
  final double tallest, shortest;

  CarSeat copyWith({
    Vector3? hip,
    Vector3? pivot,
    double? tallest,
    double? shortest,
  }) => CarSeat(
    id: id,
    hip: hip ?? this.hip,
    cushionY: cushionY + ((hip?.y ?? this.hip.y) - this.hip.y),
    driver: driver,
    row: row,
    half: half,
    recline: recline,
    maxRecline: maxRecline,
    maxDrop: maxDrop,
    cushion: cushion,
    back: back,
    pivot: pivot ?? this.pivot,
    tallest: tallest ?? this.tallest,
    shortest: shortest ?? this.shortest,
  );

  /// The game data's seat spot.
  Map<String, Object?> toJson() => {
    'id': id,
    'hip': [hip.x, hip.y, hip.z],
    'cushionY': cushionY,
    'driver': driver,
    'row': row,
    'recline': recline,
    'maxRecline': maxRecline,
    'maxDrop': maxDrop,
    'tallestFits': tallest,
    if (driver) 'shortestDrives': shortest,
  };
}
