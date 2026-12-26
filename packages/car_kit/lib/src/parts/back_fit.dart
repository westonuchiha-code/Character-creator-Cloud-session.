/// What fills the back (the owner's camper vans and loaded kei trucks): in
/// a car with no seats behind the front ones (one row, or the rear seat
/// taken out for a cargo floor), the space behind the front seats; in a
/// truck, its bed. Each fill is a few plain models in the 'back' colour
/// (the lining: carpet, boards, rubber) and the 'back2' colour (the
/// fit-out's own: a couch, a blanket, crates, a bike's frame). Only
/// looks and estimates: nothing here is game rules.
library;

import 'dart:math' as math;

import '../design.dart';
import '../mounts.dart';
import 'interior.dart';
import 'shop_box.dart' show ShopBoxPlan;

/// Where a fill goes.
enum BackPlace {
  /// Behind the front seats, inside.
  cabin,

  /// In a truck's open bed.
  bed,

  /// On the body's belt, outside: a box back (the shop box on a body
  /// with no open bed, parts/shop_box.dart).
  belt,
}

/// What fills the back. [places]: where it goes; [length], [height]: the
/// room it needs behind the front seats (metres; a bed's fills need only
/// the bed); [kg]: about what it weighs.
enum BackFit {
  none('Empty', 'Nothing in the back', {BackPlace.cabin, BackPlace.bed}, 0),
  lined(
    'Lined',
    'Carpet on the floor and lined side panels, in the back colour',
    {BackPlace.cabin},
    12,
    length: 0.4,
  ),
  camper(
    'Camper',
    'Wood-lined: a raised bed with a mattress, a blanket, pillows and a '
        'teddy, storage tubs under it (in a truck\'s bed: the bed platform '
        'on the bed)',
    {BackPlace.cabin, BackPlace.bed},
    70,
    length: 0.9,
    height: 0.85,
  ),
  tools(
    'Tools',
    'A pegboard of tools, a rolling tool chest, a toolbox and a fuel can',
    {BackPlace.cabin, BackPlace.bed},
    85,
    length: 0.75,
    height: 0.7,
  ),
  bikes(
    'Bikes and boards',
    'A BMX bike, two skateboards and a helmet',
    {BackPlace.cabin, BackPlace.bed},
    20,
    length: 1.45,
    height: 0.95,
  ),
  skatePile(
    'Skate pile',
    'Skateboards on their edges leant against the sides and each other, a helmet',
    {BackPlace.cabin, BackPlace.bed},
    25,
    length: 0.9,
    height: 0.57,
  ),
  lounge(
    'Lounge',
    'Shag carpet on the floor and the sides, a couch with cushions, fairy '
        'lights along the roof',
    {BackPlace.cabin},
    55,
    length: 1.0,
    height: 0.8,
  ),
  trash(
    'Trash',
    'Bin bags, crushed and empty cans, a bottle, snack wrappers',
    {BackPlace.cabin, BackPlace.bed},
    15,
    length: 0.6,
    height: 0.35,
  ),
  computers(
    'Computer junk',
    'Old monitors, computers, a CRT, a carton of tapes, disks and drives',
    {BackPlace.cabin, BackPlace.bed},
    60,
    length: 0.7,
    height: 0.4,
  ),
  tinyRoom(
    'Tiny room',
    'Done up as a little room: carpet, posters, a beanbag, a TV and a '
        'console, a lamp, a plant, records',
    {BackPlace.cabin},
    40,
    length: 0.9,
    height: 0.55,
  ),
  bottleCrates(
    'Bottle crates',
    'Crates of soda bottles, two high, strapped: the top ones open',
    {BackPlace.cabin, BackPlace.bed},
    120,
    length: 0.6,
    height: 0.36,
  ),
  bar(
    'Bar',
    'A little bar along the side: a counter, a shelf of bottles, glasses, '
        'taps, lights',
    {BackPlace.cabin},
    80,
    length: 0.9,
    height: 0.55,
  ),
  showVan(
    'Show van',
    'Button-tufted padding on the walls and the ceiling, a checker floor, '
        'a bed along one side, cabinets with porthole doors and a control '
        'panel along the other',
    {BackPlace.cabin},
    75,
    length: 0.45,
    height: 0.75,
  ),
  campKit(
    'Camp kitchen',
    'Wood-lined: a cushioned bench along one side, a kitchen unit with a '
        'sink and a hob along the other, cupboards over it where the roof '
        'is high (in a truck\'s bed: the bench and the unit on the bed)',
    {BackPlace.cabin, BackPlace.bed},
    65,
    length: 0.45,
    height: 0.75,
  ),
  soundWall(
    'Sound wall',
    'A wall of speakers right across, facing the back: big cones in '
        'carpeted boxes, a row of horns on top',
    {BackPlace.cabin, BackPlace.bed},
    90,
    length: 0.4,
    height: 0.45,
  ),
  parts('Car parts', 'Brake discs in stacks, suspension arms and an axle', {
    BackPlace.bed,
  }, 110),
  atv('Four-wheeler', 'A small ATV', {BackPlace.bed}, 110),
  lumber(
    'Lumber',
    'Long boards on the guard frame under a cargo net, strapped down',
    {BackPlace.bed},
    150,
  ),
  crates('Crates', 'Plastic crates stacked two high, strapped', {
    BackPlace.bed,
  }, 60),
  hay('Hay bales', 'Straw bales, a row on top', {BackPlace.bed}, 160),
  sacks('Sacks', 'Full sacks laid in rows, strapped', {BackPlace.bed}, 200),
  firewood('Firewood', 'Logs piled over the sides', {BackPlace.bed}, 250),
  tarp('Tarp', 'A tarp strapped flat over the bed, its load under it', {
    BackPlace.bed,
  }, 90),
  canopy(
    'Canopy',
    'A tall cover on a frame over the bed, roped down, a window at the back',
    {BackPlace.bed},
    45,
  ),
  paper(
    'Paper load',
    'Bundled newspapers and magazines tied with twine, flattened '
        'cartons and a box; roped down in a bed',
    {BackPlace.cabin, BackPlace.bed},
    140,
    length: 0.4,
    height: 0.3,
  ),
  shopBox(
    'Shop box',
    'A tall box on the bed (or, with no bed, on the body behind the front '
        'doors: a box back), out over the cab\'s roof where there is room '
        'behind the seats: a big hatch in its kerb side lifts up, a rolled '
        'awning over it, double doors at its back, a stripe along its foot',
    {BackPlace.bed, BackPlace.belt},
    180,
  );

  const BackFit(
    this.label,
    this.note,
    this.places,
    this.kg, {
    this.length = 0,
    this.height = 0,
  });
  final String label, note;
  final Set<BackPlace> places;
  final double kg, length, height;

  static const slot = 'backFit';
  static BackFit of(CarDesign d) {
    final v = d.parts[slot];
    for (final f in values) {
      if (f.name == v) return f;
    }
    return none;
  }

  /// Glowing bulbs (lit with the car's lights, as the dials are).
  bool get lit => this == lounge;

  /// A fitted interior with tiles of its own on the cabin's page.
  bool get fitted => this == showVan || this == campKit || this == soundWall;

  /// It reaches over the cab's roof: nothing else stands there.
  bool get overRoof => this == shopBox;
}

/// The room a fill has: along the car from [front] (the front of
/// anything taller than a seat's cushion; [lowFront]: of what is lower)
/// back to [rear]; across to [half] each side; on the floor at [floor];
/// under [top] (the roof's underside, lower under a sloping back; a bed:
/// open). [wall]: how high its sides stand (a cabin's: up to the glass;
/// a bed's: its rails). [bed]: an open truck bed.
class BackRoom {
  const BackRoom({
    required this.front,
    required this.lowFront,
    required this.rear,
    required this.half,
    required this.floor,
    required this.wall,
    required this.top,
    required this.bed,
    this.guard,
    this.lid,
    this.roofHalf,
  });
  final double front, lowFront, rear, half, floor, wall;

  /// The half width under the roof's lining (a cabin's; narrower than
  /// between the walls where the sides lean in).
  final double? roofHalf;
  final double Function(double x) top;
  final bool bed;

  /// A bed's guard frame behind the cab: its x and the top of its rail.
  final (double x, double y)? guard;

  /// A lid in a bed's floor: from, to along the car, its half width.
  final (double x0, double x1, double z)? lid;

  double get length => front - rear;

  /// The least room overhead between [x0] and [x1].
  double headroom(double x0, double x1) {
    var least = double.infinity;
    for (var i = 0; i <= 8; i++) {
      final x = x0 + (x1 - x0) * i / 8;
      least = math.min(least, top(x));
    }
    return least - floor;
  }
}

/// How far behind the hips anything taller than a seat's cushion stands:
/// clear of a backrest leant back as far as it goes with the seat slid
/// back.
const backClear = 0.62;

/// How far behind the hips the floor's lining starts (as a cargo floor:
/// clear of a cage's hoop).
const backLowClear = seatBehind + hoopRoom + 0.02;

/// The room behind [c]'s front seats (null: none: the cabin ends close
/// behind them). Measured as if the rear seat were out.
BackRoom? cabinBack(CabinMount c) {
  final hx = c.driverSeat.hip.x;
  var front = hx - backClear, low = hx - backLowClear;
  // (A step behind the seats: everything stands on it.)
  if (c.loadStep case (final sx, _) when sx < low) {
    front = math.min(front, sx - 0.01);
    low = sx - 0.01;
  }
  final rear = c.rearX + 0.03;
  if (low - rear < 0.3) return null;
  return BackRoom(
    front: front,
    lowFront: low,
    rear: rear,
    half: c.halfWidth - 0.02,
    floor: c.floorAt(rear + 0.05),
    wall: c.sideY,
    top: (x) => c.headroomAt(x) - 0.04,
    bed: false,
    roofHalf: math.min(c.roofHalfWidth, c.halfWidth) - 0.03,
  );
}

/// The open bed in [m] (null: none: a van's cargo box is its cabin).
BackRoom? bedBack(CarMounts m) {
  final b = m.find(MountKind.cargo);
  if (b is! BoxMount || b.max.x > m.cabin.rearX) return null;
  return BackRoom(
    front: b.max.x - 0.02,
    lowFront: b.max.x - 0.02,
    rear: b.min.x + 0.02,
    half: b.max.z - 0.02,
    floor: b.min.y,
    wall: b.max.y,
    top: (_) => double.infinity,
    bed: true,
    guard: b.guard,
    lid: b.lid,
  );
}

String _m(double v) => '${(v * 100).round() / 100} m';

/// Why [f] has no place in a body with [m] (null: it fits). A cabin's
/// room is measured with the rear seat out ([backCombo] asks for it).
String? fitBack(BackFit f, CarMounts m) {
  if (f == BackFit.none) return null;
  if (f.places.contains(BackPlace.bed) && bedBack(m) != null) return null;
  // (A box back stands on any body with a roof and a tail.)
  if (f.places.contains(BackPlace.belt)) {
    return ShopBoxPlan.of(m) == null ? 'Needs a roof and a tail' : null;
  }
  if (!f.places.contains(BackPlace.cabin)) return 'Needs an open bed';
  final r = cabinBack(m.cabin);
  if (r == null) {
    // (A body whose back is an open bed: room enough, but no walls or
    // roof round it.)
    if (bedBack(m) != null) {
      return f == BackFit.showVan
          ? 'Its padded walls and ceiling need a closed back: '
                'this body\'s back is an open bed'
          : 'Goes inside a closed back: this body\'s back is an open bed';
    }
    return 'No room behind the front seats';
  }
  if (r.length + 1e-9 < f.length) {
    return 'Needs ${_m(f.length)} behind the front seats '
        '(here: ${_m(r.length)})';
  }
  // (Over all but the last of it: a sloping back comes down there, and
  // the fills keep under it.)
  final h = r.headroom(r.front, r.rear + 0.35);
  if (h + 1e-9 < f.height) {
    return 'Needs ${_m(f.height)} of headroom in the back (here: ${_m(h)})';
  }
  return null;
}

/// Why [f] does not go with [d]'s other choices (null: it does): in a
/// cabin it takes the rear seat's place (the rear set to a cargo floor
/// where the body has a second row), and no roll cage's stays.
String? backCombo(
  BackFit f,
  CarDesign d,
  CarMounts m, {
  required bool hasRearRow,
}) {
  if (f == BackFit.none || bedBack(m) != null) return null;
  if (hasRearRow && RearCabin.of(d) != RearCabin.cargoFloor) {
    return 'Needs the rear set to a cargo floor';
  }
  if (RollCage.of(d) != RollCage.none) return 'Not with a roll cage';
  return null;
}

/// Why nothing stands on the roof of [d] (null: something may): a fill
/// that reaches over the cab has the roof's place.
String? overRoofCombo(CarDesign d) {
  final f = BackFit.of(d);
  return f.overRoof
      ? 'The ${f.label.toLowerCase()} reaches over the roof: '
            'take it off first'
      : null;
}

/// Why a fill that reaches over the cab does not go with what stands on
/// [d]'s roof (null: it does; [onRoof]: what stands there, in words).
String? underRoofCombo(BackFit f, String? onRoof) =>
    f.overRoof && onRoof != null
    ? 'Reaches over the roof: take the $onRoof off first'
    : null;

/// What fills the back, as a game needs it: the fill, where it is
/// (in the cabin or the bed), the lining's and the fit-out's colours,
/// about what it weighs, whether it lies over the engine's lid in the
/// bed's floor (lift it out before opening the lid), its box (car
/// space at the ride height, set by the builder), how many triangles it
/// draws and how many of those are the Room Creator's things in it,
/// and which things they are (room_kit ids, in low detail where round).
Map<String, Object?> backGameData(
  BackFit f, {
  required BackPlace? place,
  required int lining,
  required int fitOut,
  required bool overEngineLid,
  List<double>? box,
  int triangles = 0,
  int roomTriangles = 0,
  List<String> roomItems = const [],
}) => {
  'fit': f.name,
  'place': place?.name,
  'colors': {'lining': lining, 'fitOut': fitOut},
  'massKg': f.kg,
  'lights': f.lit,
  'overEngineLid': overEngineLid,
  'triangles': triangles,
  'roomTriangles': roomTriangles,
  'roomItems': roomItems,
  if (box != null)
    'box': {
      'min': [box[0], box[1], box[2]],
      'max': [box[3], box[4], box[5]],
    },
};
