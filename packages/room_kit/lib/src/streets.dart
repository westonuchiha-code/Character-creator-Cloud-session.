/// Streets on outdoor ground: roads with kerbs and raised pavements,
/// laid on the land like paths (they follow it), that join where they
/// meet (a corner, a T, a crossroads: their kerbs run round in a curve),
/// with painted lines (a centre line, lane lines, edge lines) and zebra
/// crossings at the junctions.
///
/// A street is laid one of two ways: through a line of points (cells,
/// as a path's), or as road pieces end to end from a start (the open-world
/// road system, master list step 10j2): straights and curves of any radius
/// ([RoadPiece]), each starting exactly where the last one ends, so they
/// always snap together. Its road has lanes: [RoomStreet.forward] lanes
/// running the way it is laid and [RoomStreet.backward] lanes the other
/// way (0: a one-way road, its lanes centred on its line), with a raised
/// median between the two ways ([RoomStreet.median]; 0: none) for a
/// divided highway; any piece can change the lane counts or the median by
/// its end (the road widens or narrows smoothly along it). Its sizes: the
/// road's [RoomStreet.width] (all its lanes and the median), the pavement
/// each side ([RoomStreet.walk]; 0: none) raised a kerb
/// ([RoomStreet.kerb]) over the road, and a [StreetStyle]: the town's
/// (blue-black asphalt, warm slabs) or a plain one (grey asphalt,
/// concrete). The streets together make one shape ([StreetNet]): the road
/// where the nearest road is within its edges (the joins rounded off,
/// [streetCornerRadius]), the pavement round it and the median a kerb
/// high; street_build.dart builds it, [streetRaise] lifts whatever stands
/// on a pavement, and road_data.dart's [streetGameData] is what a game
/// reads of it (lanes, their directions, speed classes, the ends where
/// roads join on).
library;

import 'dart:math' as math;

import 'design.dart';
import 'near_grid.dart';
import 'read.dart';
import 'road_bank.dart';
import 'road_lead.dart';

/// A street's look: the town's own (asphalt with a blue-black cast, warm
/// paving slabs, a yellow centre line) or a plain one (grey asphalt,
/// concrete, white lines).
enum StreetStyle {
  town('Town'),
  plain('Plain');

  const StreetStyle(this.label);
  final String label;
}

/// A street's centre line.
enum StreetLine {
  none('None'),
  dashed('Dashed'),
  solid('Solid'),
  double('Double');

  const StreetLine(this.label);
  final String label;
}

/// Which side of the road traffic keeps to.
enum DriveSide {
  right('Right'),
  left('Left');

  const DriveSide(this.label);
  final String label;
}

/// A road's speed class and the usual limit on it (km/h).
enum RoadSpeed {
  residential('Residential', 30),
  town('Town', 50),
  main('Main road', 70),
  highway('Highway', 100);

  const RoadSpeed(this.label, this.kmh);
  final String label;
  final int kmh;
}

/// What a piece of road is.
enum RoadPieceKind {
  straight('Straight'),
  curve('Curve');

  const RoadPieceKind(this.label);
  final String label;
}

/// How round the kerbs run where streets join (metres).
const streetCornerRadius = 2.5;

/// How far a road lies over the land (metres).
const streetLift = 0.02;

/// The kerbstone's width along the pavement's edge (metres).
const kerbWidth = 0.18;

/// One piece of a road laid in pieces: a straight or a curve, and the
/// lanes and median at its end (null: as before; they change smoothly
/// along it). Sizes in metres, angles in degrees.
class RoadPiece {
  const RoadPiece({
    this.kind = RoadPieceKind.straight,
    this.length = 20,
    this.radius = 30,
    this.angle = 45,
    this.forward,
    this.backward,
    this.median,
    this.rise = 0,
    this.bridge = false,
    this.tunnel = false,
    this.bank = 0,
    this.bankEase = 15,
    this.hill,
    this.crest,
  });

  final RoadPieceKind kind;

  /// A straight's length.
  final double length;

  /// A curve's radius (to the road's middle line) and how far it turns:
  /// more than 0 turns right (as the driver sees it), less than 0 left.
  final double radius, angle;

  /// The lanes each way and the median's width at its end (null: as
  /// before).
  final int? forward, backward;
  final double? median;

  /// How far the road climbs (or falls, below 0) over it (metres): its
  /// height eases smoothly through the pieces' joints (a run of pieces
  /// climbing one way is one smooth ramp).
  final double rise;

  /// A bridge: its road is a deck on piers over whatever is under it (a
  /// road, a dip), the land left as it is; elsewhere the land is built up
  /// (or cut) under the road.
  final bool bridge;

  /// In a tunnel: the land closed over it, lamps along it, a mouth at each
  /// end (road_tunnel.dart). Pieces after one another are one tunnel. Not a
  /// bridge at once.
  final bool tunnel;

  /// A curve's bank (degrees; 0: level): how far it leans into its turn,
  /// its outside the higher, eased in and out over [bankEase] metres at
  /// each end (road_bank.dart).
  final double bank, bankEase;
  static const maxBank = 12.0, minBankEase = 5.0, maxBankEase = 40.0;

  /// How it lies in a hillside (a mountain road: rock on one side, the
  /// drop on the other, road_hill.dart; null: the ordinary banks). Not on
  /// a bridge or in a tunnel.
  final RoadHill? hill;

  /// A crest or a jump in it (road_crest.dart; null: none). A jump only
  /// on a straight, neither in a tunnel.
  final RoadCrest? crest;

  /// Its bank with its way: more than 0, its right side is the lower.
  double get lean => bank * turn;

  static const minLength = 2.0, maxLength = 100.0;

  /// The steepest a piece may climb on average is a third less than this
  /// (degrees): a smooth ramp is steepest in its middle, half as steep
  /// again; the Track kit's limit, which every kei car clears.
  static const maxGrade = 12.0;

  /// The most a piece [length] metres long may climb.
  static double maxRiseFor(double length) =>
      length * math.tan(maxGrade * math.pi / 180) / 1.5;
  static const minRadius = 6.0, maxRadius = 600.0, maxAngle = 180.0;

  /// How far a curve's road's inside edge stays from its middle at the
  /// least (metres): the radius grows to keep it (RoomStreet.fitted).
  static const minInside = 3.0;

  /// How long it is along its middle line.
  double get lengthM => kind == RoadPieceKind.curve
      ? radius * angle.abs() * math.pi / 180
      : length;

  /// +1 for a right turn, -1 for a left one, 0 straight on.
  int get turn => kind == RoadPieceKind.curve ? angle.sign.toInt() : 0;

  /// Whether it changes the lanes or the median.
  bool get changes => forward != null || backward != null || median != null;

  RoadPiece copyWith({
    RoadPieceKind? kind,
    double? length,
    double? radius,
    double? angle,
    int? Function()? forward,
    int? Function()? backward,
    double? Function()? median,
    double? rise,
    bool? bridge,
    bool? tunnel,
    double? bank,
    double? bankEase,
    RoadHill? Function()? hill,
    RoadCrest? Function()? crest,
  }) => RoadPiece(
    kind: kind ?? this.kind,
    length: length ?? this.length,
    radius: radius ?? this.radius,
    angle: angle ?? this.angle,
    forward: forward == null ? this.forward : forward(),
    backward: backward == null ? this.backward : backward(),
    median: median == null ? this.median : median(),
    rise: rise ?? this.rise,
    bridge: bridge ?? this.bridge,
    tunnel: tunnel ?? this.tunnel,
    bank: bank ?? this.bank,
    bankEase: bankEase ?? this.bankEase,
    hill: hill == null ? this.hill : hill(),
    crest: crest == null ? this.crest : crest(),
  );

  /// Its sizes kept within their limits.
  RoadPiece get fitted {
    var a = angle.clamp(-maxAngle, maxAngle);
    if (a.abs() < 1) a = a < 0 ? -1 : 1;
    final len = length.clamp(minLength, maxLength);
    final r = radius.clamp(minRadius, maxRadius);
    final long = kind == RoadPieceKind.curve
        ? r * a.abs() * math.pi / 180
        : len;
    final most = maxRiseFor(long);
    return copyWith(
      length: len,
      radius: r,
      angle: a,
      rise: rise.clamp(-most, most),
      bridge: bridge && !tunnel,
      bank: kind == RoadPieceKind.curve ? bank.clamp(0.0, maxBank) : 0,
      bankEase: bankEase.clamp(minBankEase, maxBankEase),
      hill: () => bridge || tunnel ? null : hill?.fitted,
      crest: () =>
          tunnel ||
              (kind == RoadPieceKind.curve && crest?.kind == CrestKind.jump)
          ? null
          : crest?.fittedTo(long),
      forward: () => forward?.clamp(0, RoomStreet.maxLanes),
      backward: () => backward?.clamp(0, RoomStreet.maxLanes),
      median: () => median?.clamp(0.0, RoomStreet.maxMedian),
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    if (kind == RoadPieceKind.straight) 'length': length,
    if (kind == RoadPieceKind.curve) ...{'radius': radius, 'angle': angle},
    'forward': ?forward,
    'backward': ?backward,
    'median': ?median,
    if (rise != 0) 'rise': rise,
    if (bridge) 'bridge': true,
    if (tunnel) 'tunnel': true,
    if (bank != 0) ...{'bank': bank, 'bankEase': bankEase},
    'hill': ?hill?.toJson(),
    'crest': ?crest?.toJson(),
  };

  static RoadPiece? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = RoadPieceKind.values
        .where((k) => k.name == j['kind'])
        .firstOrNull;
    if (kind == null) return null;
    double n(String k, double fallback) => numOf(j[k])?.toDouble() ?? fallback;
    return RoadPiece(
      kind: kind,
      length: n('length', 20),
      radius: n('radius', 30),
      angle: n('angle', 45),
      forward: numOf(j['forward'])?.toInt(),
      backward: numOf(j['backward'])?.toInt(),
      median: numOf(j['median'])?.toDouble(),
      rise: n('rise', 0),
      bridge: j['bridge'] == true,
      tunnel: j['tunnel'] == true,
      bank: n('bank', 0),
      bankEase: n('bankEase', 15),
      hill: RoadHill.fromJson(j['hill']),
      crest: RoadCrest.fromJson(j['crest']),
    ).fitted;
  }

  @override
  bool operator ==(Object other) =>
      other is RoadPiece &&
      other.rise == rise &&
      other.bridge == bridge &&
      other.tunnel == tunnel &&
      other.bank == bank &&
      other.bankEase == bankEase &&
      other.hill == hill &&
      other.crest == crest &&
      other.kind == kind &&
      other.length == length &&
      other.radius == radius &&
      other.angle == angle &&
      other.forward == forward &&
      other.backward == backward &&
      other.median == median;

  @override
  int get hashCode => Object.hash(
    kind,
    length,
    radius,
    angle,
    forward,
    backward,
    median,
    rise,
    bridge,
    tunnel,
    bank,
    bankEase,
    hill,
    crest,
  );
}

/// A road's lanes at a place along it: lanes running the way it is laid
/// ([forward]) and the other way ([backward]), and the median's width
/// (metres). Along a piece that changes them they are in between (a lane
/// at 0.5 there is half its width).
typedef RoadLanes = ({double forward, double backward, double median});

/// A road's cross-section: where its two ways meet ([divide], metres to
/// the right of its middle line: 0, or a one-way road's lanes centred on
/// the line) and how far its edges are left and right of the line.
typedef RoadSection = ({double divide, double left, double right});

/// Whether a slip road leaves its road (an off-ramp) or joins it (an
/// on-ramp).
enum SlipKind {
  off('Off-ramp (leaves it)'),
  on('On-ramp (joins it)');

  const SlipKind(this.label);
  final String label;
}

/// A slip road's place on the road it serves: that street's id, how far
/// along it ([at], metres) and on which side ([right]: of the way that
/// street is laid). The slip road starts there, beside that road's
/// outermost lane, running the way that side's traffic goes (an
/// off-ramp) or the other way (an on-ramp, laid back from where it joins:
/// its traffic drives towards the road and merges into that lane).
class RoadSlip {
  const RoadSlip({
    required this.street,
    this.at = 10,
    this.right = true,
    this.kind = SlipKind.off,
    this.beside = 0,
  });
  final String street;
  final double at;
  final bool right;
  final SlipKind kind;

  /// How far it runs beside that road before its own pieces begin (metres
  /// along that road; 0: they begin at once): round its curve with it, up,
  /// down and leaning with it, and on its bridges. Off a curve it needs at
  /// least its taper's length ([StreetNet.slipTaper]).
  final double beside;
  static const maxBeside = 80.0;

  RoadSlip copyWith({
    String? street,
    double? at,
    bool? right,
    SlipKind? kind,
    double? beside,
  }) => RoadSlip(
    street: street ?? this.street,
    at: at ?? this.at,
    right: right ?? this.right,
    kind: kind ?? this.kind,
    beside: beside ?? this.beside,
  );

  Map<String, Object?> toJson() => {
    'street': street,
    'at': at,
    'side': right ? 'right' : 'left',
    'kind': kind.name,
    if (beside > 0) 'beside': beside,
  };

  static RoadSlip? fromJson(Object? j) {
    if (j is! Map || j['street'] is! String) return null;
    return RoadSlip(
      street: j['street'] as String,
      at: math.max(0, numOf(j['at'])?.toDouble() ?? 10),
      right: j['side'] != 'left',
      kind:
          SlipKind.values.where((k) => k.name == j['kind']).firstOrNull ??
          SlipKind.off,
      beside: (numOf(j['beside'])?.toDouble() ?? 0).clamp(0.0, maxBeside),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoadSlip &&
      other.street == street &&
      other.at == at &&
      other.right == right &&
      other.kind == kind &&
      other.beside == beside;

  @override
  int get hashCode => Object.hash(street, at, right, kind, beside);
}

/// Where a street has guardrails: along neither side, both, or one
/// (left or right of the way it is laid).
enum StreetRails {
  none('None'),
  both('Both sides'),
  left('Left side'),
  right('Right side');

  const StreetRails(this.label);
  final String label;

  /// Whether the side to the right ([right]) or left has one.
  bool on({required bool right}) =>
      this == both || this == (right ? StreetRails.right : StreetRails.left);
}

/// Where a street has no guardrail and its bridge no parapet, from [from]
/// to [to] metres along it, on its [side] (both, left or right): a gap a
/// road's edge is open at, to jump or fall through.
class RailGap {
  const RailGap(this.from, this.to, [this.side = StreetRails.both]);
  final double from, to;
  final StreetRails side;

  Map<String, Object?> toJson() => {
    'from': from,
    'to': to,
    if (side != StreetRails.both) 'side': side.name,
  };

  static RailGap? fromJson(Object? j) {
    if (j is! Map) return null;
    final a = numOf(j['from'])?.toDouble(), b = numOf(j['to'])?.toDouble();
    if (a == null || b == null || !(b > a)) return null;
    return RailGap(
      math.max(0, a),
      b,
      StreetRails.values.where((v) => v.name == j['side']).firstOrNull ??
          StreetRails.both,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RailGap &&
      other.from == from &&
      other.to == to &&
      other.side == side;

  @override
  int get hashCode => Object.hash(from, to, side);
}

/// A street: see the library comment.
class RoomStreet {
  const RoomStreet({
    required this.id,
    required this.points,
    this.width = 6,
    this.walk = 2.5,
    this.kerb = 0.12,
    this.style = StreetStyle.town,
    this.centre = StreetLine.dashed,
    this.edges = false,
    this.crossings = true,
    this.forward = 1,
    this.backward = 1,
    this.median = 0,
    this.drive = DriveSide.right,
    this.speed,
    this.heading = 0,
    this.pieces = const [],
    this.slip,
    this.fork,
    this.rails = StreetRails.none,
    this.railGaps = const [],
    this.murals = const [],
    this.tunnel = const TunnelLook(),
    this.viaduct,
  });
  final String id;

  /// The cells its middle line runs through; laid in [pieces], only the
  /// first: its start.
  final List<(int, int)> points;

  /// The road's width at its start (all its lanes and the median), the
  /// pavement's each side and the kerb's height (metres). Real ones: a
  /// lane 3-3.5 m (a two-lane town street 6-7 m, a one-way lane
  /// 3.5-4.5 m, a highway's lanes 3.5 m), a pavement 2-3 m, a kerb
  /// 10-15 cm; the defaults are a two-lane street's.
  final double width, walk, kerb;
  final StreetStyle style;
  final StreetLine centre;

  /// Edge lines along the road's sides (and along a median).
  final bool edges;

  /// Zebra crossings where it meets another street.
  final bool crossings;

  /// Lanes at its start running the way it is laid, and the other way
  /// (0: one-way).
  final int forward, backward;

  /// The median's width at its start (metres; 0: none): a raised strip
  /// between the two ways, kerbed and paved like the pavements.
  final double median;

  /// Which side traffic keeps to: on the right, [forward] lanes are on
  /// the right of the way it is laid.
  final DriveSide drive;

  /// Its speed class (null: from its lanes, [speedClass]).
  final RoadSpeed? speed;

  /// Laid in [pieces]: the way it sets off from its first point
  /// (degrees about +Y, 0 along +Z, 90 along +X; steps of 15).
  final int heading;

  /// Its pieces end to end (empty: laid through its [points]).
  final List<RoadPiece> pieces;

  /// Laid in [pieces] as a slip road of another street (null: from its
  /// own start): its start and heading come from that street, its lanes
  /// all run one way (an off-ramp's the way it is laid, an on-ramp's back
  /// towards that street).
  final RoadSlip? slip;

  /// Laid in [pieces] as a fork of another street (road_fork.dart; null:
  /// from its own start): it starts in that one, the same way.
  final RoadFork? fork;

  /// Its guardrails: steel W-beam rails on posts just outside its
  /// pavements (or its road's edge), following its curves and climbs,
  /// along its bridges too, open where another street meets it.
  final StreetRails rails;

  /// Where its sides are open: no guardrail there, and no parapet on a
  /// bridge (at most [maxRailGaps]).
  final List<RailGap> railGaps;
  static const maxRailGaps = 24;

  /// The pictures painted on its mountain walls (road_mural.dart; at most
  /// [maxMurals]).
  final List<RoadMural> murals;
  static const maxMurals = 16;

  /// Its lengths from [from] to [to] metres along it that are no gap on
  /// one side of it.
  List<(double, double)> openTo({
    required bool right,
    required double from,
    required double to,
  }) {
    final gaps = [
      for (final g in railGaps)
        if (g.side.on(right: right) && g.to > from && g.from < to) g,
    ]..sort((a, b) => a.from.compareTo(b.from));
    final out = <(double, double)>[];
    var at = from;
    for (final g in gaps) {
      if (g.from > at) out.add((at, g.from));
      at = math.max(at, g.to);
    }
    if (to > at) out.add((at, to));
    return out;
  }

  /// How its tunnels look (its pieces that are in one).
  final TunnelLook tunnel;

  /// Its bridges built as viaducts, how (null: plain bridges).
  final ViaductLook? viaduct;

  static const maxPoints = 12, maxPieces = 24;
  static const minWidth = 3.0, maxWidth = 36.0;
  static const maxWalk = 5.0, maxKerb = 0.25;
  static const maxLanes = 4, maxMedian = 8.0;

  /// The lane widths the lane width setting offers (metres): a kei car
  /// (1.475 m wide) has over half a metre either side of it from 2.5 m.
  static const minLane = 2.5, maxLane = 3.75;

  /// Whether it is laid in pieces.
  bool get byPieces => pieces.isNotEmpty;

  /// Each lane's width (metres): the road's width less the median, shared
  /// by its lanes at the start; the same all along it.
  double get laneWidth => (width - median) / math.max(1, forward + backward);

  /// Its speed class: its own, else from its lanes (a median and two or
  /// more lanes a way somewhere along it: a highway; two or more lanes a
  /// way: a main road; else a town street).
  RoadSpeed get speedClass {
    if (speed != null) return speed!;
    var most = 0.0;
    var divided = false;
    for (final l in pieceLanes) {
      most = math.max(most, math.max(l.forward, l.backward));
      divided = divided || l.median > 0;
    }
    if (divided && most >= 2) return RoadSpeed.highway;
    if (most >= 2) return RoadSpeed.main;
    return RoadSpeed.town;
  }

  /// Its lanes at its start and at the end of each piece.
  List<RoadLanes> get pieceLanes {
    final out = <RoadLanes>[
      (
        forward: forward.toDouble(),
        backward: backward.toDouble(),
        median: median,
      ),
    ];
    for (final p in pieces) {
      final a = out.last;
      out.add((
        forward: p.forward?.toDouble() ?? a.forward,
        backward: p.backward?.toDouble() ?? a.backward,
        median: p.median ?? a.median,
      ));
    }
    return out;
  }

  /// Its lanes on its right and on its left (as laid) for [l].
  (double, double) sides(RoadLanes l) => drive == DriveSide.right
      ? (l.forward, l.backward)
      : (l.backward, l.forward);

  /// Its cross-section for [l]: the two ways meet on its middle line; a
  /// one-way road's lanes are centred on it (easing over as the second
  /// way's last lane comes or goes).
  RoadSection section(RoadLanes l) {
    final lw = laneWidth;
    final (r, lt) = sides(l);
    final c = (r - lt) * lw / 2 * (1 - math.min(lt, r)).clamp(0.0, 1.0);
    return (
      divide: -c,
      left: l.median / 2 + lt * lw + c,
      right: l.median / 2 + r * lw - c,
    );
  }

  RoomStreet copyWith({
    String? id,
    List<(int, int)>? points,
    double? width,
    double? walk,
    double? kerb,
    StreetStyle? style,
    StreetLine? centre,
    bool? edges,
    bool? crossings,
    int? forward,
    int? backward,
    double? median,
    DriveSide? drive,
    RoadSpeed? Function()? speed,
    int? heading,
    List<RoadPiece>? pieces,
    RoadSlip? Function()? slip,
    RoadFork? Function()? fork,
    StreetRails? rails,
    List<RailGap>? railGaps,
    List<RoadMural>? murals,
    TunnelLook? tunnel,
    ViaductLook? Function()? viaduct,
  }) => RoomStreet(
    id: id ?? this.id,
    points: points ?? this.points,
    width: width ?? this.width,
    walk: walk ?? this.walk,
    kerb: kerb ?? this.kerb,
    style: style ?? this.style,
    centre: centre ?? this.centre,
    edges: edges ?? this.edges,
    crossings: crossings ?? this.crossings,
    forward: forward ?? this.forward,
    backward: backward ?? this.backward,
    median: median ?? this.median,
    drive: drive ?? this.drive,
    speed: speed == null ? this.speed : speed(),
    heading: heading ?? this.heading,
    pieces: pieces ?? this.pieces,
    slip: slip == null ? this.slip : slip(),
    fork: fork == null ? this.fork : fork(),
    rails: rails ?? this.rails,
    railGaps: railGaps ?? this.railGaps,
    murals: murals ?? this.murals,
    tunnel: tunnel ?? this.tunnel,
    viaduct: viaduct == null ? this.viaduct : viaduct(),
  );

  /// A roundabout: a one-way ring of [lanes] lanes [lane] metres wide
  /// round the middle of cell ([x], [z]), [radius] metres to its middle
  /// line, laid as two half-circle pieces; its traffic goes round with
  /// the island on the drivers' left for right-hand traffic (on their
  /// right for left-hand). Its island is the land inside its inner
  /// pavement; streets ending on its road join it.
  static RoomStreet roundabout({
    required String id,
    required int x,
    required int z,
    double radius = 14,
    int lanes = 1,
    double lane = 4,
    double walk = 2.5,
    DriveSide drive = DriveSide.right,
    StreetStyle style = StreetStyle.town,
  }) {
    // (Right-hand traffic turns left round it: its middle on the left
    // of the way it sets off, +z, which is +x.)
    final cells = (radius / RoomDesign.cell).round();
    final left = drive == DriveSide.right;
    return RoomStreet(
      id: id,
      points: [(left ? x - cells : x + cells, z)],
      walk: walk,
      style: style,
      centre: StreetLine.none,
      drive: drive,
      crossings: false,
      pieces: [
        for (var k = 0; k < 2; k++)
          RoadPiece(
            kind: RoadPieceKind.curve,
            radius: cells * RoomDesign.cell,
            angle: left ? -180 : 180,
          ),
      ],
    ).withLanes(forward: lanes, backward: 0, lane: lane);
  }

  /// A copy with [forward] + [backward] lanes [lane] metres wide and a
  /// [median] (the road's width worked out from them), fitted.
  RoomStreet withLanes({
    int? forward,
    int? backward,
    double? lane,
    double? median,
  }) {
    final f = forward ?? this.forward, b = backward ?? this.backward;
    final m = median ?? this.median;
    final lw = lane ?? laneWidth;
    return copyWith(
      forward: f,
      backward: b,
      median: m,
      width: math.max(1, f + b) * lw + m,
    ).fitted;
  }

  /// [fittedIn] an area up to 100 m a side.
  RoomStreet get fitted => fittedIn(AreaLimits.usual);

  /// Its sizes kept within their limits, at most [maxPoints] points and
  /// [maxPieces] pieces (more in a big area: [limits]); a curve's radius
  /// grown where its road is too wide for it ([RoadPiece.minInside]).
  RoomStreet fittedIn(AreaLimits limits) {
    final maxPoints = limits.streetPoints, maxPieces = limits.streetPieces;
    var f = forward.clamp(0, maxLanes), b = backward.clamp(0, maxLanes);
    if (f + b == 0) f = 1;
    // (A slip road's lanes all one way: an off-ramp's forward, an
    // on-ramp's back towards the road it joins.)
    final sl = pieces.isEmpty ? null : slip;
    if (sl != null) {
      final n = math.max(f, b);
      (f, b) = sl.kind == SlipKind.off ? (n, 0) : (0, n);
    }
    final w = width.clamp(minWidth, maxWidth);
    final m = median
        .clamp(0.0, math.max(0.0, math.min(maxMedian, w - (f + b) * 1.0)))
        .toDouble();
    final base = copyWith(
      points: points.length > maxPoints ? points.sublist(0, maxPoints) : null,
      width: w,
      walk: walk.clamp(0.0, maxWalk),
      kerb: kerb.clamp(0.0, maxKerb),
      forward: f,
      backward: b,
      median: m,
      heading: ((heading / 15).round() * 15) % 360,
      pieces: [for (final p in pieces.take(maxPieces)) p.fitted],
      slip: () => sl,
      murals: [for (final m in murals.take(maxMurals)) m.fitted],
      fork: () => pieces.isEmpty || sl != null ? null : fork,
      railGaps: railGaps.length > maxRailGaps
          ? railGaps.sublist(0, maxRailGaps)
          : null,
    );
    if (!base.byPieces) return base;
    // (Each curve wide enough round for the road on it, and never all a
    // piece's lanes gone.)
    final out = <RoadPiece>[];
    var at = base.pieceLanes.first;
    for (final p0 in base.pieces) {
      var p = p0;
      final nf = p.forward ?? at.forward.round();
      final nb = p.backward ?? at.backward.round();
      if (nf + nb == 0) p = p.copyWith(forward: () => 1);
      final end = (
        forward: (p.forward ?? at.forward.round()).toDouble(),
        backward: (p.backward ?? at.backward.round()).toDouble(),
        median: p.median ?? at.median,
      );
      if (p.kind == RoadPieceKind.curve) {
        var half = 0.0;
        for (final l in [at, end]) {
          final sc = base.section(l);
          half = math.max(half, math.max(sc.left, sc.right));
        }
        final least = math.min(RoadPiece.maxRadius, half + RoadPiece.minInside);
        if (p.radius < least) p = p.copyWith(radius: least);
      }
      out.add(p);
      at = end;
    }
    return base.copyWith(pieces: out);
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'width': width,
    'walk': walk,
    'kerb': kerb,
    'style': style.name,
    'centre': centre.name,
    'edges': edges,
    'crossings': crossings,
    if (forward != 1) 'forward': forward,
    if (backward != 1) 'backward': backward,
    if (median != 0) 'median': median,
    if (drive != DriveSide.right) 'drive': drive.name,
    if (speed != null) 'speed': speed!.name,
    if (rails != StreetRails.none) 'rails': rails.name,
    if (railGaps.isNotEmpty) 'railGaps': [for (final g in railGaps) g.toJson()],
    if (murals.isNotEmpty) 'murals': [for (final m in murals) m.toJson()],
    if (tunnel != const TunnelLook()) 'tunnel': tunnel.toJson(),
    if (viaduct case final v?) 'viaduct': v.toJson(),
    'points': [
      for (final (x, z) in points) [x, z],
    ],
    // (Kept too while it has no pieces: the way its first one will go.)
    if (byPieces || heading != 0) 'heading': heading,
    if (byPieces) ...{
      'pieces': [for (final p in pieces) p.toJson()],
      if (slip != null) 'slip': slip!.toJson(),
      if (fork != null) 'fork': fork!.toJson(),
    },
  };

  static RoomStreet? fromJson(Object? j, [AreaLimits? limits]) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    double num_(String k, double fallback) =>
        numOf(j[k])?.toDouble() ?? fallback;
    return RoomStreet(
      id: id,
      width: num_('width', 6),
      walk: num_('walk', 2.5),
      kerb: num_('kerb', 0.12),
      style: named(StreetStyle.values, j['style'], StreetStyle.town),
      centre: named(StreetLine.values, j['centre'], StreetLine.dashed),
      edges: j['edges'] == true,
      crossings: j['crossings'] != false,
      forward: numOf(j['forward'])?.toInt() ?? 1,
      backward: numOf(j['backward'])?.toInt() ?? 1,
      median: num_('median', 0),
      drive: named(DriveSide.values, j['drive'], DriveSide.right),
      speed: RoadSpeed.values.where((v) => v.name == j['speed']).firstOrNull,
      heading: numOf(j['heading'])?.toInt() ?? 0,
      slip: RoadSlip.fromJson(j['slip']),
      fork: RoadFork.fromJson(j['fork']),
      rails: named(StreetRails.values, j['rails'], StreetRails.none),
      murals: [
        if (j['murals'] case final List all)
          for (final m in all) ?RoadMural.fromJson(m),
      ],
      railGaps: [
        if (j['railGaps'] case final List all)
          for (final g in all) ?RailGap.fromJson(g),
      ],
      tunnel: TunnelLook.fromJson(j['tunnel']),
      viaduct: ViaductLook.fromJson(j['viaduct']),
      pieces: [
        if (j['pieces'] is List)
          for (final p in j['pieces'] as List) ?RoadPiece.fromJson(p),
      ],
      points: [
        if (j['points'] is List)
          for (final p in j['points'] as List)
            if (p is List &&
                p.length == 2 &&
                numOf(p[0]) != null &&
                numOf(p[1]) != null)
              ((p[0] as num).toInt(), (p[1] as num).toInt()),
      ],
    ).fittedIn(limits ?? AreaLimits.usual);
  }

  @override
  bool operator ==(Object other) {
    if (other is! RoomStreet ||
        other.id != id ||
        other.width != width ||
        other.walk != walk ||
        other.kerb != kerb ||
        other.style != style ||
        other.centre != centre ||
        other.edges != edges ||
        other.crossings != crossings ||
        other.forward != forward ||
        other.backward != backward ||
        other.median != median ||
        other.drive != drive ||
        other.speed != speed ||
        other.heading != heading ||
        other.slip != slip ||
        other.fork != fork ||
        other.rails != rails ||
        other.tunnel != tunnel ||
        other.viaduct != viaduct ||
        other.points.length != points.length ||
        other.pieces.length != pieces.length ||
        other.railGaps.length != railGaps.length ||
        other.murals.length != murals.length) {
      return false;
    }
    for (var i = 0; i < points.length; i++) {
      if (other.points[i] != points[i]) return false;
    }
    for (var i = 0; i < pieces.length; i++) {
      if (other.pieces[i] != pieces[i]) return false;
    }
    for (var i = 0; i < railGaps.length; i++) {
      if (other.railGaps[i] != railGaps[i]) return false;
    }
    for (var i = 0; i < murals.length; i++) {
      if (other.murals[i] != murals[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    width,
    walk,
    kerb,
    style,
    centre,
    edges,
    crossings,
    forward,
    backward,
    median,
    drive,
    speed,
    heading,
    slip,
    Object.hash(fork, rails),
    tunnel,
    viaduct,
    Object.hashAll(points),
    Object.hashAll([...pieces, ...railGaps, ...murals]),
  );
}

/// The most streets an area holds.
const maxStreets = 12;

/// A smooth minimum of [a] and [b]: the lesser, rounded off over [k]
/// where they are close (a kerb's curve where two roads join).
double smoothMin(double a, double b, double k) {
  if (k <= 0) return math.min(a, b);
  final h = math.max(k - (a - b).abs(), 0.0) / k;
  return math.min(a, b) - h * h * k / 4;
}

/// Where a point is next to a street's middle line: how far from it,
/// how far along it ([s], metres from its first point), how far to its
/// right ([o]), and the stretch it is nearest ([seg]): a straight's start
/// ([ax], [az], [s0] metres along) and its direction ([ux], [uz]); round
/// a curve, its nearest point and the way it runs there.
typedef StreetSpot = ({
  double dist,
  double s,
  double o,
  double ax,
  double az,
  double ux,
  double uz,
  double s0,
  int seg,
});

/// [v] eased: 0 at 0, 1 at 1, level at both.
double _ease(double v) {
  final t = v.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// One stretch of a street's middle line: straight from ([ax], [az])
/// [len] metres along ([ux], [uz]), or an arc round ([cx], [cz]) of
/// radius [r] from angle [a0] (of its start from the middle,
/// atan2(z, x)) through [sweep] radians ([turn]: +1 a right turn, -1 a
/// left one). It starts [s0] metres along the street.
class _Seg {
  _Seg.line(this.ax, this.az, this.ux, this.uz, this.len, this.s0)
    : cx = 0,
      cz = 0,
      r = 0,
      a0 = 0,
      sweep = 0,
      turn = 0;
  _Seg.arc(this.cx, this.cz, this.r, this.a0, this.sweep, this.s0)
    : turn = sweep.sign.toInt(),
      len = r * sweep.abs(),
      ax = cx + r * math.cos(a0),
      az = cz + r * math.sin(a0),
      ux = 0,
      uz = 0;

  final double ax, az, ux, uz, len, s0;
  final double cx, cz, r, a0, sweep;
  final int turn;

  bool get arc => turn != 0;

  /// The point [t] metres along it and the way it runs there.
  (double, double, double, double) at(double t) {
    if (!arc) return (ax + ux * t, az + uz * t, ux, uz);
    final a = a0 + sweep * (t / len);
    final sg = sweep.sign;
    return (
      cx + r * math.cos(a),
      cz + r * math.sin(a),
      -math.sin(a) * sg,
      math.cos(a) * sg,
    );
  }

  /// Where ([x], [z]) is from it as if it ran on past its ends: metres
  /// along the street and to its right.
  (double, double) local(double x, double z) {
    if (!arc) {
      return (
        s0 + (x - ax) * ux + (z - az) * uz,
        (x - ax) * -uz + (z - az) * ux,
      );
    }
    final dx = x - cx, dz = z - cz;
    final d = math.sqrt(dx * dx + dz * dz);
    // (The angle from its middle, so it never wraps across the arc.)
    final mid = a0 + sweep / 2;
    var a = math.atan2(dz, dx) - mid;
    a = (a + math.pi) % (2 * math.pi) - math.pi;
    return (s0 + r * (a * sweep.sign + sweep.abs() / 2), turn * (r - d));
  }

  /// The box it lies in (an arc's: its whole circle's).
  GroundBox get box {
    if (arc) return (cx - r, cz - r, cx + r, cz + r);
    final bx = ax + ux * len, bz = az + uz * len;
    return (
      math.min(ax, bx),
      math.min(az, bz),
      math.max(ax, bx),
      math.max(az, bz),
    );
  }

  /// Its nearest point to ([x], [z]): (how far, metres along it).
  (double, double) nearest(double x, double z) {
    if (!arc) {
      final t = ((x - ax) * ux + (z - az) * uz).clamp(0.0, len);
      final px = ax + ux * t, pz = az + uz * t;
      return (math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz)), t);
    }
    final (s, o) = local(x, z);
    final t = s - s0;
    if (t >= 0 && t <= len) return (o.abs(), t);
    double from(double tt) {
      final (px, pz, _, _) = at(tt);
      return math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
    }

    final a = from(0), b = from(len);
    return a <= b ? (a, 0.0) : (b, len);
  }
}

/// How wide a gap between two pavements (a building's lot and a street's
/// or another lot's) has to be to stay unpaved (metres).
const lotGap = 0.6;

/// A building's paved lot: its walls' box (room space metres), the
/// pavement's width out from them, whether only across its front (the
/// way [fx], [fz]).
class _Lot {
  _Lot(
    this.x0,
    this.z0,
    this.x1,
    this.z1,
    this.paving,
    this.front,
    this.fx,
    this.fz,
  );
  final double x0, z0, x1, z1, paving, fx, fz;
  final bool front;

  /// How far ([x], [z]) is outside its pavement (below 0: on it): out to
  /// [paving] from its walls, not under them (a little under, so it meets
  /// them whole), only in front of its front wall if [front].
  double outside(double x, double z) => _at(x, z).$1;

  /// [outside], and whether ([x], [z]) is out past its building's walls.
  (double, bool) _at(double x, double z) {
    final cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
    final hx = (x1 - x0) / 2, hz = (z1 - z0) / 2;
    final dx = (x - cx).abs() - hx, dz = (z - cz).abs() - hz;
    final e = dx > 0 || dz > 0
        ? math.sqrt(
            math.pow(math.max(dx, 0.0), 2) + math.pow(math.max(dz, 0.0), 2),
          )
        : math.max(dx, dz);
    var v = math.max(e - paving, -0.2 - e);
    if (front) {
      final reach = fx.abs() * hx + fz.abs() * hz;
      v = math.max(v, reach - 0.2 - ((x - cx) * fx + (z - cz) * fz));
    }
    return (v, e > -0.2);
  }
}

/// The streets of a design as one shape: distance queries in metres
/// (room space).
class StreetNet {
  StreetNet._(this.streets) : _n = streets.length;

  /// [d]'s streets (those with two points or more, or a start and pieces).
  factory StreetNet.of(RoomDesign d) {
    final net = StreetNet._([
      for (final s in d.streets)
        if (s.byPieces ? s.points.isNotEmpty : s.points.length >= 2) s,
    ]);
    final n = net._n;
    net._segs.addAll(List.filled(n, const []));
    net._pts.addAll(List.filled(n, const []));
    net._stops.addAll(List.filled(n, const {}));
    net._spans.addAll(List.filled(n, const []));
    net._lanes.addAll([for (final s in net.streets) s.pieceLanes]);
    net._rises.addAll(List.filled(n, const []));
    net._crests.addAll(List.filled(n, const []));
    net._bridges.addAll(List.filled(n, const []));
    net._tunnels.addAll(List.filled(n, const []));
    net._offLand.addAll(List.filled(n, const []));
    net._base.addAll(List.filled(n, 0));
    net._slipOf.addAll(List.filled(n, -1));
    net._leads.addAll(List.filled(n, null));
    net._forks.addAll(List.filled(n, null));
    net._loop.addAll(List.filled(n, false));
    net._banks.addAll(List.filled(n, RoadBanks.none));
    net._slipSide.addAll(List.filled(n, 1));
    for (final b in d.buildings) {
      if (b.paving <= 0) continue;
      final fx = math.sin(b.facing.yaw), fz = math.cos(b.facing.yaw);
      for (final pc in buildingPieces(b)) {
        if (pc.onTop) continue;
        final (x0, z0, x1, z1) = buildingRect(d, pc.body);
        net._lots.add(_Lot(x0, z0, x1, z1, b.paving, b.pavingFront, fx, fz));
      }
    }
    // (Streets first; then slip roads and forks, which start from their
    // street, each after the one it is on.)
    final on = [
      for (final st in net.streets)
        if ((st.byPieces ? st.slip?.street ?? st.fork?.street : null)
            case final id?)
          net.streets.indexWhere(
            (o) =>
                o.id == id && o.id != st.id && !(o.byPieces && o.slip != null),
          )
        else
          -1,
    ];
    for (var i = 0; i < n; i++) {
      // (Round in a ring of forks: on its own.)
      var k = 0, j = i;
      while (j >= 0 && k <= n) {
        j = on[j];
        k++;
      }
      if (k > n) on[i] = -1;
    }
    for (var i = 0; i < n; i++) {
      var k = 0;
      for (var j = on[i]; j >= 0; j = on[j]) {
        k++;
      }
      net._after.add(k);
    }
    for (var pass = 0; pass <= net._after.fold(0, math.max); pass++) {
      for (var i = 0; i < n; i++) {
        if (net._after[i] == pass) net._lay(d, i, on[i]);
      }
    }
    // (A street ending on a roundabout's road stops at its outer edge, so
    // the ring and its island keep their own shape: [_cut].)
    net._rings.addAll(List.filled(n, const []));
    for (var l = 0; l < n; l++) {
      if (!net._loop[l]) continue;
      final pts = net.line(l);
      var cx = 0.0, cz = 0.0;
      for (final (x, z) in pts) {
        cx += x / pts.length;
        cz += z / pts.length;
      }
      final island = net.spot(l, cx, cz).o < 0 ? -1.0 : 1.0;
      for (var i = 0; i < n; i++) {
        if (i == l || net._loop[i] || net.length(i) <= 0) continue;
        final ends = [net.line(i).first, net.line(i).last];
        if (ends.any((e) => net.roadOf(l, e.$1, e.$2) < 0)) {
          net._rings[i] = [...net._rings[i], (l, island)];
        }
      }
    }
    return net;
  }

  /// Each street's roundabouts it ends on: the ring's index, and which
  /// side of its line its island is (1: right, -1: left).
  final _rings = <List<(int, double)>>[];

  final List<RoomStreet> streets;
  final int _n;
  final _segs = <List<_Seg>>[];
  final _pts = <List<(double, double)>>[];
  final _stops = <Set<int>>[];
  final _spans = <List<(double, double)>>[];
  final _lanes = <List<RoadLanes>>[];

  /// Each street's height over its land (its pieces' rises, eased
  /// through their joints) at its start and each joint, and how steeply
  /// it runs through each (the slope).
  final _rises = <List<(double, double)>>[];

  /// Each street's bridges: stretches (from, to along it) of bridge
  /// pieces in a row.
  final _bridges = <List<(double, double)>>[];

  /// Each street's tunnels, and both: where its road does not lie on the
  /// land.
  final _tunnels = <List<(double, double)>>[];
  final _offLand = <List<(double, double)>>[];

  /// Each street's height at its start over its land: a slip road's, its
  /// street's where it starts.
  final _base = <double>[];

  /// Each slip road's street (its index; -1: none).
  final _slipOf = <int>[];

  /// Where each slip road runs beside its street (null: nowhere).
  final _leads = <SlipLead?>[];

  /// How many streets each one starts from, one after another (a slip road
  /// or a fork of a street: 1; a fork of that: 2).
  final _after = <int>[];
  int after(int i) => _after[i];

  /// Where each fork lies over its street (null: not a fork).
  final _forks = <ForkLead?>[];
  ForkLead? forkOf(int i) => _forks[i];

  /// Whether any street is a fork.
  late final hasForks = _forks.any((f) => f != null);

  /// The streets [i] is one road with [s] metres along it (it forks from
  /// them there, or they from it), [i] too, the first laid first.
  List<int> forkParts(int i, double s, {double more = 0}) {
    if (!hasForks) return [i];
    final out = {i};
    void add(int k, double s) {
      final f = _forks[k];
      if (f != null && s <= f.len + more && out.add(f.host)) {
        add(f.host, f.hostS(s));
      }
      for (var j = 0; j < _n; j++) {
        final g = _forks[j];
        if (g == null || g.host != k || out.contains(j)) continue;
        if (s < g.over.$1 - more || s > g.over.$2 + more) continue;
        out.add(j);
      }
    }

    add(i, s);
    return out.toList()..sort((a, b) {
      final c = _after[a].compareTo(_after[b]);
      return c != 0 ? c : a.compareTo(b);
    });
  }

  /// The streets [i]'s [right] side may run on past, [s] metres along it: a
  /// fork's street on its far side, a street's fork on its other one and
  /// before it starts.
  List<int> forkFar(int i, double s, {required bool right}) => [
    for (final j in forkParts(i, s, more: 3))
      if (j != i)
        if (_forks[i]?.host == j
            ? right == (_forks[i]!.right == (_forks[i]!.way > 0))
            : _forks[j]?.host == i
            ? right != _forks[j]!.right ||
                  // (Its own rail goes on right up to the fork's.)
                  (s - _forks[j]!.hostS(0)) * _forks[j]!.way <= 0
            : false)
          j,
  ];

  /// Whether ([x], [z]) lies between the middle lines of [a] and [b], one
  /// a fork of the other: where their two edges part.
  bool _between(int a, StreetSpot sa, int b, StreetSpot sb) {
    final f = _forks[a]?.host == b ? _forks[a]! : _forks[b]!;
    final (h, k) = _forks[a]?.host == b ? (sb, sa) : (sa, sb);
    final side = f.right ? 1.0 : -1.0;
    return h.o * side > 0 && k.o * side * f.way < 0;
  }

  bool _forked(int a, int b) => _forks[a]?.host == b || _forks[b]?.host == a;

  /// Where slip road [i] runs beside its street (null: nowhere).
  SlipLead? leadOf(int i) => _leads[i];

  /// Whether each street is a ring (a roundabout): its pieces come back
  /// round to its start.
  final _loop = <bool>[];

  /// Whether street [i] is a ring (a roundabout): it has no ends, its
  /// lanes run on round past its start.
  bool loop(int i) => _loop[i];

  /// Which side of each slip road its street is on (1: its right, -1:
  /// its left).
  final _slipSide = <double>[];

  /// How long a slip road's taper is (metres): over it the slip road
  /// widens from nothing at its street's edge to its full width, quickly
  /// at first (half its width within the first quarter), so its lanes
  /// leave (or merge into) its street's outer lane as a real ramp's do
  /// and are a full lane beside it soon after, never a long thin sliver.
  static const slipTaper = 12.0;

  /// Lays street [i] (a slip road of street [target], -1: none).
  void _lay(RoomDesign d, int i, int target) {
    final st = streets[i];
    final sg = <_Seg>[];
    final p = <(double, double)>[];
    final stop = <int>{};
    final span = <(double, double)>[];
    if (!st.byPieces) {
      final c = [for (final (x, z) in st.points) d.cellCentre(x, z)];
      var s = 0.0;
      for (var k = 1; k < c.length; k++) {
        final dx = c[k].$1 - c[k - 1].$1, dz = c[k].$2 - c[k - 1].$2;
        final len = math.sqrt(dx * dx + dz * dz);
        final l = math.max(1e-9, len);
        sg.add(_Seg.line(c[k - 1].$1, c[k - 1].$2, dx / l, dz / l, len, s));
        s += len;
      }
      p.addAll(c);
      stop.addAll([for (var k = 0; k < c.length; k++) k]);
    } else {
      var (x, z) = d.cellCentre(st.points.first.$1, st.points.first.$2);
      var h = st.heading * math.pi / 180;
      if (target >= 0 && st.slip == null) {
        // (In its street, edge on edge on the side it parts to.)
        final f = st.fork!;
        final at = f.at.clamp(0.0, length(target));
        final (tx, tz, fx, fz) = frameAt(target, at);
        final way = f.kind == ForkKind.split ? 1.0 : -1.0;
        final side = f.right ? 1.0 : -1.0;
        final sc = sectionAt(target, at), mine = st.section(_lanes[i].first);
        final off =
            side *
            ((f.right ? sc.right : sc.left) -
                (side * way > 0 ? mine.right : mine.left));
        x = tx - fz * off;
        z = tz + fx * off;
        h = math.atan2(fx * way, fz * way);
        _base[i] = elevAt(target, at) + tilt(target, at, off);
      } else if (target >= 0) {
        // (Beside its street's outermost lane on its side, the way that
        // side's traffic goes, or back against it for an on-ramp.)
        final sl = st.slip!;
        final o = streets[target];
        final at = sl.at.clamp(0.0, length(target));
        final (tx, tz, fx, fz) = frameAt(target, at);
        final sc = sectionAt(target, at);
        final mine = st.section(_lanes[i].first);
        final half = math.max(mine.left, mine.right);
        final off = sl.right ? sc.right + half : -(sc.left + half);
        x = tx - fz * off;
        z = tz + fx * off;
        final traffic = sl.right == (o.drive == DriveSide.right) ? 1.0 : -1.0;
        final way = sl.kind == SlipKind.off ? traffic : -traffic;
        h = math.atan2(fx * way, fz * way);
        _slipOf[i] = target;
        // (Its street to its right: towards (-fz, fx) of its own way.)
        final sx = math.sin(h), sz = math.cos(h);
        _slipSide[i] = ((tx - x) * -sz + (tz - z) * sx) >= 0 ? 1 : -1;
        _base[i] = elevAt(target, at);
        if (sl.beside > 0) _leads[i] = _lead(target, at, way, sl.beside, off);
      }
      var s = 0.0;
      p.add((x, z));
      stop.add(0);
      final lead = _leads[i];
      if (lead != null) {
        // (Beside its street first, on that road's own curves drawn wider
        // or tighter.)
        for (final (a, b, h0, h1) in lead.runs) {
          final g = _segAt(target, (h0 + h1) / 2);
          final _Seg q;
          if (g.arc) {
            q = _Seg.arc(
              g.cx,
              g.cz,
              g.r - g.turn * lead.off,
              g.a0 + g.sweep * (h0 - g.s0) / g.len,
              g.sweep * (h1 - h0) / g.len,
              a,
            );
          } else {
            final (gx, gz, ux, uz) = g.at(h0 - g.s0);
            q = _Seg.line(
              gx - uz * lead.off,
              gz + ux * lead.off,
              ux * lead.way,
              uz * lead.way,
              b - a,
              a,
            );
          }
          sg.add(q);
          final n = math.max(1, ((b - a) / 2).ceil());
          for (var k = 1; k <= n; k++) {
            final (px, pz, _, _) = q.at((b - a) * k / n);
            p.add((px, pz));
          }
          final (ex, ez, fx, fz) = q.at(b - a);
          (x, z, h) = (ex, ez, math.atan2(fx, fz));
          s = b;
        }
        stop.add(p.length - 1);
        // (Its own pieces go on from its street's height there; what its
        // place across a banked street adds eases away.)
        _base[i] = elevAt(target, lead.runs.last.$4);
      }
      for (final pc in st.pieces) {
        final fx = math.sin(h), fz = math.cos(h);
        final len = pc.lengthM;
        if (pc.turn == 0) {
          sg.add(_Seg.line(x, z, fx, fz, len, s));
          x += fx * len;
          z += fz * len;
        } else {
          // (The turning circle's middle: on the right for a right
          // turn; the right of the way (fx, fz) is (-fz, fx).)
          final t = pc.turn.toDouble();
          final cx = x - fz * pc.radius * t, cz = z + fx * pc.radius * t;
          final a0 = math.atan2(z - cz, x - cx);
          final sweep = pc.angle * math.pi / 180;
          final arc = _Seg.arc(cx, cz, pc.radius, a0, sweep, s);
          sg.add(arc);
          // (Points along it every 5° or 3 m, whichever comes first.)
          final n = math.max(
            1,
            math.max((sweep.abs() / 0.087).ceil(), (len / 3).ceil()),
          );
          for (var k = 1; k < n; k++) {
            final (px, pz, _, _) = arc.at(len * k / n);
            p.add((px, pz));
          }
          final (ex, ez, _, _) = arc.at(len);
          x = ex;
          z = ez;
          h -= sweep;
        }
        span.add((s, s + len));
        s += len;
        p.add((x, z));
        stop.add(p.length - 1);
      }
    }
    _segs[i] = sg;
    _pts[i] = p;
    _stops[i] = stop;
    _spans[i] = span;
    _crests[i] = [
      if (st.byPieces)
        for (final (k, q) in st.pieces.indexed)
          if (q.crest case final c? when k < span.length)
            (span[k].$1, span[k].$2, c),
    ];
    // Its heights at its joints and the slopes through them: level at
    // its ends and wherever the climb turns (or a level piece meets
    // one); else the slopes either side blended (harmonic mean), so a
    // run of climbing pieces is one smooth ramp.
    // (Beside its street up or down a climb: it leaves at that slope.)
    final lead = _leads[i];
    var away = 0.0;
    if (lead != null) {
      final e = lead.len;
      away = (_beside(lead, e) - _beside(lead, e - 0.2)) / 0.2;
      if (away.abs() < 1e-4) away = 0;
    }
    if (st.byPieces && (away != 0 || st.pieces.any((q) => q.rise != 0))) {
      final hs = <double>[0];
      final slopes = <double>[];
      for (final (k, q) in st.pieces.indexed) {
        hs.add(hs.last + q.rise);
        final (a, b) = span[k];
        slopes.add(q.rise / math.max(1e-9, b - a));
      }
      final out = <(double, double)>[];
      for (var k = 0; k < hs.length; k++) {
        var m = k == 0 ? away : 0.0;
        if (k > 0 && k < hs.length - 1) {
          final a = slopes[k - 1], b = slopes[k];
          if (a * b > 0) m = 2 * a * b / (a + b);
        }
        out.add((hs[k], m));
      }
      _rises[i] = out;
    }
    List<(double, double)> runs(bool Function(RoadPiece q) on) {
      final br = <(double, double)>[];
      for (final (k, q) in st.pieces.indexed) {
        if (!on(q)) continue;
        final (a, b) = span[k];
        if (br.isNotEmpty && (br.last.$2 - a).abs() < 1e-6) {
          br[br.length - 1] = (br.last.$1, b);
        } else {
          br.add((a, b));
        }
      }
      return br;
    }

    _bridges[i] = runs((q) => q.bridge && !q.tunnel);
    if (target >= 0 && st.slip != null) {
      // (Beside its street, on its bridges with it: over its taper, or as
      // far as it runs beside it.)
      final host = bridges(target);
      if (host.isNotEmpty) {
        final near =
            lead ??
            _lead(
              target,
              st.slip!.at.clamp(0.0, length(target)),
              _wayOf(i, target),
              slipTaperOf(i),
              0,
            );
        _bridges[i] = joinRuns([..._bridges[i], ...?near?.beside(host)]);
      }
    }
    _tunnels[i] = runs((q) => q.tunnel);
    _offLand[i] = _tunnels[i].isEmpty
        ? _bridges[i]
        : ([..._bridges[i], ..._tunnels[i]]
            ..sort((a, b) => a.$1.compareTo(b.$1)));
    // (A ring: its pieces come back round to its start, the same way.)
    if (st.byPieces && sg.isNotEmpty) {
      final (x0, z0) = p.first;
      final (x1, z1) = p.last;
      final turned = st.pieces.fold(0.0, (a, q) => a + q.turn * q.angle.abs());
      _loop[i] =
          (x1 - x0).abs() < 0.05 &&
          (z1 - z0).abs() < 0.05 &&
          (turned.abs() - 360).abs() < 0.5;
    }
    _banks[i] = RoadBanks.of(
      st,
      span,
      loop: _loop[i],
      lead: lead == null || !banked(target)
          ? null
          : (
              at: (s) => bankAt(target, lead.hostS(s)) * lead.way,
              to: lead.len,
              end: _lengthOf(sg),
            ),
    );
    if (target >= 0 && st.slip == null) _forks[i] = _over(i, target);
  }

  /// Where fork [i] lies over its street [t].
  ForkLead _over(int i, int t) {
    final f = streets[i].fork!;
    final way = f.kind == ForkKind.split ? 1.0 : -1.0;
    final side = f.right ? 1.0 : -1.0;
    final on = <(double, double)>[];
    final len = math.min(length(i), ForkLead.most);
    for (var s = 0.0; s <= len + 1e-6; s += ForkLead.step) {
      final (x, z, fx, fz) = frameAt(i, s);
      final sp = spot(t, x, z);
      on.add((sp.s, sp.o));
      // (Its near edge, its pavement too, past that road's.)
      final mine = sectionAt(i, s);
      final o =
          -side *
          way *
          ((side * way > 0 ? mine.left : mine.right) + streets[i].walk);
      final e = spot(t, x - fz * o, z + fx * o);
      final sc = sectionAt(t, e.s);
      if (e.dist > (f.right ? sc.right : sc.left) + streets[t].walk &&
          e.o * side > 0) {
        return ForkLead(t, way, f.right, on, parts: true);
      }
    }
    return ForkLead(t, way, f.right, on, parts: false);
  }

  /// How high fork [i] is over the land's grade: its street's height as
  /// far as it lies over it, then easing to its own climb's.
  double _forkElev(ForkLead l, int i, double s) {
    double follow(double s) {
      final (h, o) = l.at(s);
      final sc = sectionAt(l.host, h);
      // (On the edge of a banked one, about which its own lean goes.)
      final edge = l.right ? sc.right : -sc.left;
      return elevAt(l.host, h) +
          tilt(l.host, h, edge) -
          (o - edge) * l.way * math.tan(_forkLean(l, s) * math.pi / 180);
    }

    if (s <= l.len) return follow(s);
    double own(double s) => _rise(i, s) + _hump(i, s);
    final e = l.len;
    final off = follow(e) - own(e);
    final b = math.min(1.0, e);
    final slope = b < 1e-6
        ? 0.0
        : ((follow(e) - follow(e - b)) - (own(e) - own(e - b))) / b;
    if (off.abs() < 1e-6 && slope.abs() < 1e-6) return own(s);
    final long = math.min(
      length(i) - e,
      math.max(math.max(40.0, off.abs() / 0.04), slope.abs() * 300),
    );
    final t = (s - e) / math.max(1e-9, long);
    if (t >= 1) return own(s);
    return own(s) +
        off * (1 - 3 * t * t + 2 * t * t * t) +
        slope * long * (t - 2 * t * t + t * t * t);
  }

  /// How long the stretches [sg] are together.
  static double _lengthOf(List<_Seg> sg) =>
      sg.isEmpty ? 0 : sg.last.s0 + sg.last.len;

  /// The way slip road [i] runs along its street [t] (1: as that is laid).
  double _wayOf(int i, int t) {
    final sl = streets[i].slip!;
    final traffic = sl.right == (streets[t].drive == DriveSide.right)
        ? 1.0
        : -1.0;
    return sl.kind == SlipKind.off ? traffic : -traffic;
  }

  /// Street [i]'s stretch [s] metres along it.
  _Seg _segAt(int i, double s) => _segs[i].firstWhere(
    (g) => s <= g.s0 + g.len,
    orElse: () => _segs[i].last,
  );

  /// Beside street [t] from [at] metres along it, [beside] metres of it
  /// the way [way], [off] metres to its right (null: no room there).
  SlipLead? _lead(int t, double at, double way, double beside, double off) {
    final all = length(t);
    final out = <(double, double, double, double)>[];
    var left = beside, h = at, s = 0.0;
    while (left > 1e-3 && out.length < 60) {
      if (way > 0 && h >= all - 1e-6) {
        if (!_loop[t]) break;
        h = 0;
      } else if (way < 0 && h <= 1e-6) {
        if (!_loop[t]) break;
        h = all;
      }
      final g = _segs[t].firstWhere(
        (g) => way > 0 ? h < g.s0 + g.len - 1e-6 : h <= g.s0 + g.len + 1e-6,
        orElse: () => _segs[t].last,
      );
      final room = way > 0 ? g.s0 + g.len - h : h - g.s0;
      final d = math.min(left, room);
      // (Inside a tight curve there may be no room for it.)
      final r = g.arc ? (g.r - g.turn * off) / g.r : 1.0;
      if (d <= 1e-9 || (g.arc && g.r - g.turn * off < 2)) break;
      out.add((s, s + d * r, h, h + way * d));
      s += d * r;
      h += way * d;
      left -= d;
    }
    return out.isEmpty ? null : SlipLead(t, off, way, out);
  }

  /// How high over the land's grade a slip road is beside its street:
  /// that road's own height and what its lean adds that far out.
  double _beside(SlipLead l, double s) {
    final h = l.hostS(s);
    return elevAt(l.host, h) + tilt(l.host, h, l.off);
  }

  /// What a banked street's lean still adds to slip road [i], [s] metres
  /// along it, past where it runs beside it (easing away).
  double _leanLeft(SlipLead l, int i, double s) {
    final lean = tilt(l.host, l.runs.last.$4, l.off);
    if (lean == 0) return 0;
    final room = length(i) - l.len;
    final over = math.min(room, math.max(20.0, lean.abs() / 0.05));
    return lean * (1 - _ease((s - l.len) / math.max(1e-9, over)));
  }

  /// Each street's banked curves.
  final _banks = <RoadBanks>[];

  /// Whether street [i] is banked anywhere.
  bool banked(int i) {
    final f = _forks[i];
    return !_banks[i].isEmpty || (f != null && banked(f.host));
  }

  /// Street [i]'s bank [s] metres along it (degrees): more than 0, its
  /// right side is the lower (a right turn).
  double bankAt(int i, double s) {
    final f = _forks[i];
    if (f == null) return _banks[i].at(s);
    // (As its street leans where it lies over it, then its own.)
    if (s <= f.len) return _forkLean(f, s);
    final t = ((s - f.len) / math.max(1e-9, math.min(15.0, length(i) - f.len)))
        .clamp(0.0, 1.0);
    return _banks[i].at(s) * _ease(t);
  }

  /// How a fork leans over its street, [s] metres along it (degrees): as
  /// that does at first, level by where the two part.
  double _forkLean(ForkLead l, double s) {
    if (!banked(l.host)) return 0;
    final (h, o) = l.at(s);
    final last = l.on.last.$2.abs();
    final t = last < 1e-6 ? 0.0 : (o.abs() / last).clamp(0.0, 1.0);
    return bankAt(l.host, h) * l.way * (1 - _ease(t));
  }

  /// How much higher than its middle line street [i] is [o] metres to its
  /// right [s] metres along it (its bank; 0 on a level one).
  double tilt(int i, double s, double o) {
    if (!banked(i)) return 0;
    return -o * math.tan(bankAt(i, s) * math.pi / 180);
  }

  /// [tilt] at ([x], [z]), as far out as its pavements' edges and level
  /// past them ([past]: leaning on as far past them); [from]: as [from]
  /// metres along it is.
  double tiltAt(int i, double x, double z, {double? from, double past = 0}) {
    if (!banked(i)) return 0;
    final sp = spot(i, x, z);
    final s = from ?? sp.s;
    final sc = sectionAt(i, s);
    final w = streets[i].walk + past;
    return tilt(i, s, sp.o.clamp(-sc.left - w, sc.right + w));
  }

  /// Street [i]'s height over its land [s] metres along it (its pieces'
  /// rises; a slip road starts at its street's).
  double elevAt(int i, double s) {
    final f = _forks[i];
    if (f != null) return _forkElev(f, i, s);
    final lead = _leads[i];
    if (lead == null) return _rise(i, s) + _hump(i, s);
    if (s <= lead.len) return _beside(lead, s);
    return _rise(i, s) + _leanLeft(lead, i, s) + _hump(i, s);
  }

  /// How far over its climb street [i] is [s] metres along it: its crests
  /// and jumps.
  double _hump(int i, double s) {
    for (final (a, b, c) in _crests[i]) {
      if (s > a && s < b) return c.at(s - a, b - a);
    }
    return 0;
  }

  /// Street [i]'s crests and jumps: (from, to, which) along it.
  List<(double, double, RoadCrest)> crests(int i) => _crests[i];
  final _crests = <List<(double, double, RoadCrest)>>[];

  double _rise(int i, double s) {
    final r = _rises[i];
    if (r.isEmpty) return _base[i];
    final sp = _spans[i];
    if (sp.isEmpty) return _base[i] + r.last.$1;
    final k = _spanAt(sp, s);
    final (a, b) = sp[k];
    final len = math.max(1e-9, b - a);
    final t = ((s - a) / len).clamp(0.0, 1.0);
    final (h0, m0) = r[k];
    final (h1, m1) = r[k + 1];
    final t2 = t * t, t3 = t2 * t;
    return _base[i] +
        (2 * t3 - 3 * t2 + 1) * h0 +
        (t3 - 2 * t2 + t) * len * m0 +
        (-2 * t3 + 3 * t2) * h1 +
        (t3 - t2) * len * m1;
  }

  /// Which of [spans] [s] metres along is on (the last: past them all).
  static int _spanAt(List<(double, double)> spans, double s) => math.min(
    spans.length - 1,
    firstWhere(spans.length, (k) => s <= spans[k].$2),
  );

  /// Whether street [i] climbs or falls anywhere (or starts raised: a
  /// slip road of a raised road).
  bool raised(int i) =>
      _rises[i].isNotEmpty ||
      _crests[i].isNotEmpty ||
      _base[i] != 0 ||
      (_leads[i] != null &&
          (raised(_leads[i]!.host) || banked(_leads[i]!.host))) ||
      (_forks[i] != null &&
          (raised(_forks[i]!.host) || banked(_forks[i]!.host)));

  /// Street [i]'s bridges: (from, to) along it.
  List<(double, double)> bridges(int i) => _bridges[i];

  /// The slip road [i]'s street (its index; -1: not a slip road, or its
  /// street is not there).
  int slipOf(int i) => _slipOf[i];

  /// Whether [s] metres along street [i] is on one of its bridges.
  bool onBridge(int i, double s) {
    for (final (a, b) in _bridges[i]) {
      if (s > a && s < b) return true;
    }
    return false;
  }

  /// Street [i]'s tunnels: (from, to) along it.
  List<(double, double)> tunnels(int i) => _tunnels[i];

  /// Street [i]'s pieces in a hillside: (from, to, how) along it.
  late final List<List<(double, double, RoadHill)>> _hills = [
    for (var i = 0; i < _n; i++)
      [
        for (final (k, q) in streets[i].pieces.indexed)
          if (k < _spans[i].length)
            if (q.hill case final h?)
              // (A slip road's first metres may be its street's bridge.)
              if (!isOffLand(i, (_spans[i][k].$1 + _spans[i][k].$2) / 2))
                (_spans[i][k].$1, _spans[i][k].$2, h),
      ],
  ];
  List<(double, double, RoadHill)> hills(int i) => _hills[i];

  /// Whether any street runs in a hillside.
  late final hasHills = _hills.any((h) => h.isNotEmpty);

  /// Street [i]'s stretches of pieces in a hillside after one another.
  List<(double, double)> hillRuns(int i) => _hillRuns[i];
  late final List<List<(double, double)>> _hillRuns = [
    for (final h in _hills) joinRuns([for (final (a, b, _) in h) (a, b)]),
  ];

  /// How tight street [i] turns [s] metres along it: its piece's radius
  /// (below 0: a left turn; endless: straight on).
  double tightAt(int i, double s) {
    final k = _spanAt(_spans[i], s);
    final p = streets[i].pieces[k];
    return p.turn == 0 ? double.infinity : p.radius * p.turn;
  }

  /// Whether any street has a tunnel.
  late final hasTunnels = _tunnels.any((t) => t.isNotEmpty);

  /// Street [i]'s bridges and tunnels: where its road is built on its own,
  /// not on the land.
  List<(double, double)> offLand(int i) => _offLand[i];

  /// Whether [s] metres along street [i] is on a bridge or in a tunnel.
  bool isOffLand(int i, double s) {
    for (final (a, b) in _offLand[i]) {
      if (s > a && s < b) return true;
    }
    return false;
  }

  bool get isEmpty => streets.isEmpty;

  /// Street [i]'s middle line's points (metres): through its points, or
  /// along its pieces (their joints, and every few metres round a
  /// curve).
  List<(double, double)> line(int i) => _pts[i];

  /// Which of [line]'s points are its points or its pieces' joints (where
  /// its grade may change: grade.dart).
  Set<int> stops(int i) => _stops[i];

  /// Street [i]'s pieces' start and end along it (laid in pieces).
  List<(double, double)> pieceSpans(int i) => _spans[i];

  /// Street [i]'s length (metres).
  double length(int i) {
    final sg = _segs[i];
    return sg.isEmpty ? 0 : sg.last.s0 + sg.last.len;
  }

  /// The point [s] metres along street [i]'s middle line.
  (double, double) at(int i, double s) {
    final (x, z, _, _) = frameAt(i, s);
    return (x, z);
  }

  /// The point [s] metres along street [i]'s middle line and the way it
  /// runs there (a level unit).
  (double, double, double, double) frameAt(int i, double s) {
    final sg = _segs[i];
    if (sg.isEmpty) {
      final (x, z) = _pts[i].first;
      return (x, z, 0, 1);
    }
    final g =
        sg[math.min(
          sg.length - 1,
          firstWhere(sg.length, (k) => s <= sg[k].s0 + sg[k].len),
        )];
    return g.at((s - g.s0).clamp(0.0, g.len));
  }

  /// Street [i]'s lanes [s] metres along it.
  RoadLanes lanesAt(int i, double s) {
    final l = _lanes[i];
    final spans = _spans[i];
    if (spans.isEmpty || s <= 0) return l.first;
    final k = _spanAt(spans, s);
    final (a, b) = spans[k];
    final p = l[k], q = l[k + 1];
    // (The same all along it: nothing to blend.)
    if (p == q) return p;
    final t = _ease((s - a) / math.max(1e-9, b - a));
    return (
      forward: p.forward + (q.forward - p.forward) * t,
      backward: p.backward + (q.backward - p.backward) * t,
      median: p.median + (q.median - p.median) * t,
    );
  }

  /// Street [i]'s cross-section [s] metres along it.
  RoadSection sectionAt(int i, double s) => streets[i].section(lanesAt(i, s));

  /// The most street [i]'s road reaches either side of its middle line.
  double maxHalf(int i) {
    var h = 0.0;
    for (final l in _lanes[i]) {
      final sc = streets[i].section(l);
      h = math.max(h, math.max(sc.left, sc.right));
    }
    return h;
  }

  /// How far from a point (metres) the squares' lists of streets reach:
  /// near it, and further off. A street not in a point's list has its
  /// road and its pavements at least this far from it.
  static const near = 32.0, _far = 160.0;

  /// Where the lists' answers stand: a street left out is too far to
  /// change (by its joins' rounding, [smoothMin]) one nearer than this.
  static const _nearSure = near - 12, _farSure = _far - 12;

  late final LineGrid _nearGrid = _grid(16, near);
  late final LineGrid _farGrid = _grid(64, _far);

  LineGrid _grid(double cell, double reach) {
    final out = [
      for (var i = 0; i < _n; i++)
        reach +
            math.max(maxHalf(i), streets[i].width / 2) +
            streets[i].walk +
            1,
    ];
    return LineGrid(
      [for (final sg in _segs) sg.length],
      cell: cell,
      reach: (i, k) => out[i],
      box: (i, k) => _segs[i][k].box,
      distance: (i, k, x, z) => _segs[i][k].nearest(x, z).$1,
    );
  }

  /// The streets (their indexes, in order) whose road or pavement may be
  /// within [near] metres of ([x], [z]): every one that is, and a few
  /// more.
  Iterable<int> streetsNear(double x, double z) =>
      _nearGrid.at(x, z).map((n) => n.line);

  /// The least of [of] over the streets near ([x], [z]) (all but
  /// [except]), joined by [k] ([smoothMin]; 0: the plain least): from the
  /// near list where it answers, else the far one, else every street. A
  /// value of [past] metres or more may come back as any such.
  double _least(
    double x,
    double z,
    double k,
    double Function(int i, double x, double z, List<int>? stretches) of,
    double past, [
    int except = -1,
    List<int>? skip,
  ]) {
    double over(List<NearLine> list) {
      var f = double.infinity;
      final near = <(int, StreetSpot)>[];
      for (final n in list) {
        if (n.line == except || (skip?.contains(n.line) ?? false)) continue;
        final v = of(n.line, x, z, n.stretches);
        // (A fork and its street: rounded only where their edges part.)
        var by = k;
        if (hasForks && k > 0) {
          final sp = spot(n.line, x, z, n.stretches);
          for (final (j, sj) in near) {
            if (_forked(n.line, j) && !_between(n.line, sp, j, sj)) by = 0;
          }
          near.add((n.line, sp));
        }
        f = f.isInfinite ? v : smoothMin(f, v, by);
      }
      return f;
    }

    var f = over(_nearGrid.at(x, z));
    if (f < _nearSure || past <= _nearSure) return f;
    f = over(_farGrid.at(x, z));
    if (f < _farSure || past <= _farSure) return f;
    f = double.infinity;
    for (var i = 0; i < streets.length; i++) {
      if (i == except || (skip?.contains(i) ?? false)) continue;
      final v = of(i, x, z, null);
      f = f.isInfinite ? v : smoothMin(f, v, k);
    }
    return f;
  }

  /// Where ([x], [z]) is next to street [i]'s middle line ([stretches]:
  /// looking only at these of it).
  StreetSpot spot(int i, double x, double z, [List<int>? stretches]) {
    final sg = _segs[i];
    StreetSpot? best;
    final count = stretches?.length ?? sg.length;
    for (var n = 0; n < count; n++) {
      final k = stretches == null ? n : stretches[n];
      final g = sg[k];
      final (dist, t) = g.nearest(x, z);
      if (best != null && dist >= best.dist) continue;
      if (!g.arc) {
        best = (
          dist: dist,
          s: g.s0 + t,
          o: (x - g.ax) * -g.uz + (z - g.az) * g.ux,
          ax: g.ax,
          az: g.az,
          ux: g.ux,
          uz: g.uz,
          s0: g.s0,
          seg: k,
        );
      } else {
        final (px, pz, ux, uz) = g.at(t);
        best = (
          dist: dist,
          s: g.s0 + t,
          o: t > 0 && t < g.len
              ? g.local(x, z).$2
              : (x - px) * -uz + (z - pz) * ux,
          ax: px,
          az: pz,
          ux: ux,
          uz: uz,
          s0: g.s0 + t,
          seg: k,
        );
      }
    }
    if (best == null) {
      final (px, pz) = _pts[i].first;
      final d = math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
      return (
        dist: d,
        s: 0,
        o: 0,
        ax: px,
        az: pz,
        ux: 0,
        uz: 1,
        s0: 0,
        seg: -1,
      );
    }
    return best;
  }

  /// Where ([x], [z]) is from street [i]'s stretch [seg] as if it ran on
  /// past its ends: (metres along the street, metres to its right).
  (double, double) local(int i, int seg, double x, double z) {
    if (seg < 0) return (0, 0);
    return _segs[i][seg].local(x, z);
  }

  /// Whether street [i] is a plain two-way band: its road [width] wide,
  /// centred on its line, the same all along (as streets always were).
  bool _plain(int i) {
    final st = streets[i];
    return !st.byPieces && st.median == 0 && st.forward == st.backward;
  }

  /// How far the point at [sp] is outside street [i]'s road's edge on
  /// its side, its median left in (less than 0: between its edges).
  double _edgeOf(int i, StreetSpot sp) {
    final st = streets[i];
    if (_plain(i)) return sp.dist - st.width / 2;
    final sc = sectionAt(i, sp.s);
    return sp.dist - (sp.o >= 0 ? sc.right : sc.left);
  }

  /// How far ([x], [z]) is outside street [i]'s road (less than 0:
  /// inside it; its median is outside it).
  double roadOf(int i, double x, double z, [List<int>? stretches]) =>
      _roadOf(i, x, z, stretches);

  /// [roadOf] with its bridges and tunnels (which are no part of the
  /// land's shape): what a fork of it or its street asks.
  double roadOver(int i, double x, double z) =>
      _roadOf(i, x, z, null, offLand: true);

  double _roadOf(
    int i,
    double x,
    double z,
    List<int>? stretches, {
    bool offLand = false,
  }) {
    final sp = spot(i, x, z, stretches);
    final v = math.max(_edgeOf(i, sp), _cut(i, sp, x, z, offLand: offLand));
    if (_plain(i)) return v;
    final l = lanesAt(i, sp.s);
    if (l.median <= 1e-3) return v;
    final divide = streets[i].section(l).divide;
    return math.max(v, l.median / 2 - (sp.o - divide).abs());
  }

  /// How far ([x], [z]) is outside street [i]'s road with its pavements
  /// (less than 0: on its road, its median or a pavement).
  double outerOf(int i, double x, double z, [List<int>? stretches]) {
    final sp = spot(i, x, z, stretches);
    return math.max(_edgeOf(i, sp) - streets[i].walk, _cut(i, sp, x, z));
  }

  /// What is left out of street [i]'s shape on the land at ([x], [z])
  /// (more than 0: left out): its bridges (built on their own, so what
  /// passes under them is not joined to them) and, before a slip road's
  /// start, its square end against its street.
  /// ([offLand]: its bridges left in.)
  double _cut(
    int i,
    StreetSpot sp,
    double x,
    double z, {
    bool offLand = false,
  }) {
    var v = double.negativeInfinity;
    for (final (a, b) in offLand ? const <(double, double)>[] : _offLand[i]) {
      if (sp.s > a - 1e-9 && sp.s < b + 1e-9) {
        // (How far in from its nearer end, along the street.)
        final (sl, _) = local(i, sp.seg, x, z);
        v = math.max(v, math.min(sl - a, b - sl));
      }
    }
    if (_rings.length > i) {
      for (final (l, island) in _rings[i]) {
        // (Inside the ring's outer road edge: left to the ring.)
        final rp = spot(l, x, z);
        final sc = sectionAt(l, rp.s);
        final out = island > 0 ? sc.left : sc.right;
        v = math.max(v, out + island * rp.o);
      }
    }
    if (_forks[i] != null && sp.s < 1e-6 && sp.seg >= 0) {
      // (Square at its start, in its street.)
      v = math.max(v, -local(i, sp.seg, x, z).$1);
    }
    if (_slipOf[i] >= 0 && sp.s < slipTaper && sp.seg >= 0) {
      // (Square against its street at its start; over its taper only as
      // wide as it has grown, out from its street's edge.)
      final (sl, o) = local(i, sp.seg, x, z);
      v = math.max(v, -sl);
      final (lo, hi) = slipSpan(i, sl);
      v = math.max(v, math.max(lo - o, o - hi));
    }
    return v;
  }

  /// How much of slip road [i]'s width is there [s] metres along it
  /// (0 to 1: over its taper, else 1; 1 for other streets).
  double slipGrown(int i, double s) {
    if (_slipOf[i] < 0) return 1;
    final t = (s / slipTaperOf(i)).clamp(0.0, 1.0);
    return 1 - (1 - t) * (1 - t);
  }

  /// How long slip road [i]'s taper is (metres; 0: not a slip road).
  double slipTaperOf(int i) =>
      _slipOf[i] < 0 ? 0 : math.min(slipTaper, length(i) * 0.6);

  /// Which side of slip road [i] its street is on (1: right, -1: left).
  double slipSide(int i) => _slipSide[i];

  /// Where across slip road [i] its road is [s] metres along it (from,
  /// to: offsets, right of its line positive): over its taper, out from
  /// the edge on its street's side.
  (double, double) slipSpan(int i, double s) {
    final sc = sectionAt(i, s);
    final f = slipGrown(i, s);
    final w = sc.left + sc.right;
    return _slipSide[i] > 0
        ? (sc.right - w * f, sc.right)
        : (-sc.left, -sc.left + w * f);
  }

  /// How far ([x], [z]) is outside the roads (less than 0: on one), the
  /// joins rounded off ([past]: 20 metres or more off may come back as
  /// any distance past it, which is quicker).
  double road(double x, double z, {double past = double.infinity}) =>
      _least(x, z, streetCornerRadius, roadOf, past);

  /// How far ([x], [z]) is outside the streets with their pavements
  /// (less than 0: on a road, a median or a pavement; [past] as
  /// [road]'s).
  double outer(double x, double z, {double past = double.infinity}) =>
      _least(x, z, streetCornerRadius * 0.5, outerOf, past);

  /// [outer] with the buildings' paved lots (AreaBuilding.paving): how
  /// far ([x], [z]) is outside every pavement, the streets' and the
  /// lots'. Where they meet, their edges run on straight; a gap between
  /// two too narrow for ground of its own ([lotGap]) is paved over. The
  /// land is graded for the streets alone ([outer]); a lot's pavement
  /// lies on its building's levelled pad, level with its floor
  /// (grade.dart). ([past] as [road]'s.)
  double paved(double x, double z, {double past = double.infinity}) {
    final streetsOnly = outer(x, z, past: past);
    if (streets.isEmpty || _lots.isEmpty) return streetsOnly;
    var f = streetsOnly;
    for (final i in _lotGrid.at(x, z)) {
      f = math.min(f, _lots[i].outside(x, z));
    }
    if (f > 0 && f < lotGap) {
      f = math.min(f, _narrowGap(x, z));
    }
    if (f < _nearSure || past <= _nearSure) return f;
    f = streetsOnly;
    for (final l in _lots) {
      f = math.min(f, l.outside(x, z));
    }
    return f;
  }

  /// How far ([x], [z]), off every pavement, is outside a gap too narrow
  /// to stay unpaved ([lotGap]): between a lot's edge and another's, or
  /// the streets', that face each other there (the less they do, the
  /// narrower it has to be; two in one line are no gap). Its end, where
  /// it opens out, runs straight across it.
  double _narrowGap(double x, double z) {
    const e = 0.02;
    // (Each pavement near: how far it is, and the way away from it.)
    final near = <(double, double, double)>[];
    void add(double v, double Function(double x, double z) far) {
      if (v >= lotGap) return;
      final gx = far(x + e, z) - far(x - e, z);
      final gz = far(x, z + e) - far(x, z - e);
      final len = math.sqrt(gx * gx + gz * gz);
      if (len > 1e-9) near.add((v, gx / len, gz / len));
    }

    add(outer(x, z), outer);
    for (final i in _lotGrid.at(x, z)) {
      final l = _lots[i];
      // (Not under its building.)
      final (v, out) = l._at(x, z);
      if (out) add(v, l.outside);
    }
    var least = double.infinity;
    for (var i = 0; i < near.length; i++) {
      for (var j = i + 1; j < near.length; j++) {
        final (a, ax, az) = near[i];
        final (b, bx, bz) = near[j];
        final facing = -(ax * bx + az * bz);
        if (facing > 0) least = math.min(least, a + b - lotGap * facing);
      }
    }
    return least;
  }

  late final BoxGrid _lotGrid = BoxGrid([
    for (final (x0, z0, x1, z1) in lotBoxes)
      (x0 - near, z0 - near, x1 + near, z1 + near),
  ]);

  /// The buildings' paved lots (AreaBuilding.paving).
  final _lots = <_Lot>[];

  /// The paved lots' boxes (x0, z0, x1, z1, room space metres): where
  /// their pavement reaches.
  List<(double, double, double, double)> get lotBoxes => [
    for (final l in _lots)
      (l.x0 - l.paving, l.z0 - l.paving, l.x1 + l.paving, l.z1 + l.paving),
  ];

  /// The street whose road ([x], [z]) is nearest (its index).
  int nearest(double x, double z) {
    var best = 0, d = double.infinity;
    for (final n in _nearGrid.at(x, z)) {
      final v = roadOf(n.line, x, z, n.stretches);
      if (v < d) {
        d = v;
        best = n.line;
      }
    }
    if (d < near) return best;
    best = 0;
    d = double.infinity;
    for (var i = 0; i < streets.length; i++) {
      final v = roadOf(i, x, z);
      if (v < d) {
        d = v;
        best = i;
      }
    }
    return best;
  }

  /// How far ([x], [z]) is outside every road but street [i]'s.
  /// ([skip]: nor these.)
  double others(
    int i,
    double x,
    double z, {
    double past = double.infinity,
    List<int>? skip,
  }) => _least(x, z, 0, roadOf, past, i, skip);

  /// How far ([x], [z]) is outside every street with its pavements but
  /// street [i].
  double othersOuter(
    int i,
    double x,
    double z, {
    double past = double.infinity,
    List<int>? skip,
  }) => _least(x, z, 0, outerOf, past, i, skip);

  /// The kerb's height at ([x], [z]): the nearest street's.
  double kerbAt(double x, double z) => streets[nearest(x, z)].kerb;

  /// Where along street [i] its zebra crossings are: each the stretch
  /// ([s] from, to) just before it runs into another street's pavement,
  /// or just after it comes out of one.
  List<(double, double)> crossings(int i) {
    final st = streets[i];
    if (!st.crossings || streets.length < 2) return const [];
    const step = 0.25, long = 3.0;
    final len = length(i);
    bool inside(double s) {
      final (x, z) = at(i, s);
      return othersOuter(
            i,
            x,
            z,
            past: 0,
            skip: hasForks ? forkParts(i, s, more: 1) : null,
          ) <
          0;
    }

    final out = <(double, double)>[];
    var was = inside(0);
    for (var s = step; s <= len; s += step) {
      final now = inside(s);
      if (now != was) {
        final (a, b) = now
            ? (s - streetCornerRadius - long, s - streetCornerRadius)
            : (s + streetCornerRadius, s + streetCornerRadius + long);
        // (Never on a bridge: the street it passes over is under it.)
        final bridged = _offLand[i].any((r) => a < r.$2 + 1 && b > r.$1 - 1);
        if (a >= 0 && b <= len && !bridged) out.add((a, b));
      }
      was = now;
    }
    return out;
  }
}

final _nets = Expando<StreetNet>();

/// [d]'s streets as one shape (made once per design).
StreetNet streetNetOf(RoomDesign d) => _nets[d.land] ??= StreetNet.of(d);

/// How far a pavement lifts what stands at ([x], [z]) over the land
/// (metres): its kerb's height on a pavement (or a median), else 0.
double streetRaise(RoomDesign d, double x, double z) {
  if (d.streets.isEmpty) return 0;
  final n = streetNetOf(d);
  if (n.isEmpty) return 0;
  final o = n.paved(x, z, past: 0);
  if (o >= 0) return 0;
  if (n.road(x, z, past: 0) < 0) return 0;
  return n.kerbAt(x, z);
}
