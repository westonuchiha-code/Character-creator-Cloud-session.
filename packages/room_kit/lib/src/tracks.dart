/// The Track kit (master list step 10j): race tracks laid on an outdoor
/// area, the way the area's streets are, and what a racing game needs to
/// know about them.
///
/// A track is a chain of pieces ([TrackPiece]) from a start spot and a
/// heading: straights, curves of any radius and angle (left or right,
/// banked or flat), jumps (a kicker, a gap and a landing), each able to
/// rise or fall (a ramp), change the track's width by its end and carry a
/// boost pad. Each piece starts exactly where the one before it ends, so
/// pieces always snap together, in any order. A closed track comes back
/// round to its start (a lap); an open one runs from a start to a finish
/// (a stage).
///
/// The surface is any ground finish the area can have (asphalt, dirt,
/// sand, grass, snow...: its skid marks come with it), with kerbs on the
/// curves (red and white, or blue and white), edge lines, a chequered
/// start line and a start grid. Along each side runs a barrier
/// ([TrackSide]: guardrail, concrete wall, tyre wall, wooden fence or
/// marker posts; a piece can change it), chevron boards stand on the
/// outside of the curves, and a start/finish gantry spans the start.
/// track_build.dart builds it; [trackGameData] is what its .glb says
/// (checkpoints, racing line, start and finish, grid, respawn points,
/// boost and ramp zones, barrier collision lines).
///
/// The land under a track is graded level across it (grade.dart's
/// [trackGrade]); what stands on the track stands on its surface
/// ([trackRaise], so ramps and banks lift it too).
library;

import 'dart:math' as math;

import 'design.dart';
import 'read.dart';

/// What a piece of track is.
enum TrackPieceKind {
  straight('Straight'),
  curve('Curve'),
  jump('Jump');

  const TrackPieceKind(this.label);
  final String label;
}

/// What runs along a side of the track.
enum TrackSide {
  none('None', 0, 0),
  guardrail('Guardrail', 0.78, 0.3),
  concrete('Concrete wall', 0.82, 0.6),
  tyres('Tyre wall', 0.66, 0.62),
  fence('Wooden fence', 1.0, 0.12),
  posts('Marker posts', 1.0, 0.12);

  const TrackSide(this.label, this.height, this.thickness);
  final String label;

  /// How tall it stands and how thick it is (metres).
  final double height, thickness;

  /// Whether a car runs into it (marker posts are knocked flat).
  bool get solid => this != none && this != posts;
}

/// The kerbs on the curves.
enum TrackKerbs {
  none('None', 0, 0),
  redWhite('Red and white', 0xFFD8322E, 0xFFF0ECE2),
  blueWhite('Blue and white', 0xFF2E5CC8, 0xFFF0ECE2);

  const TrackKerbs(this.label, this.colour, this.second);
  final String label;
  final int colour, second;
}

/// The art on the start/finish gantry's banner: our own graphic
/// patterns, no words or marks (track_build.dart draws them).
enum TrackBanner {
  stripes('Racing stripes'),
  chequer('Chequered'),
  sunburst('Sunburst'),
  zigzag('Zigzag');

  const TrackBanner(this.label);
  final String label;
}

/// One piece of a track: see the library comment. Sizes in metres,
/// angles in degrees.
class TrackPiece {
  const TrackPiece({
    this.kind = TrackPieceKind.straight,
    this.length = 20,
    this.radius = 16,
    this.angle = 90,
    this.bank = 0,
    this.rise = 0,
    this.height = 1.2,
    this.width,
    this.boost = false,
    this.left,
    this.right,
    this.floats,
  });

  final TrackPieceKind kind;

  /// A straight's or a jump's length.
  final double length;

  /// A curve's radius (to the track's middle) and how far it turns:
  /// more than 0 turns right (as the driver sees it), less than 0 left.
  final double radius, angle;

  /// A curve's banking: its outside edge raised this many degrees (the
  /// inside edge stays down), easing in and out at its ends.
  final double bank;

  /// How far the track climbs (or falls, below 0) over a straight or a
  /// curve: a ramp, smooth at both ends.
  final double rise;

  /// A jump's kicker height.
  final double height;

  /// The track's width at the piece's end (null: as it was); it widens
  /// or narrows smoothly along the piece.
  final double? width;

  /// A boost pad in its middle.
  final bool boost;

  /// The barrier along its left and right side (null: the track's own).
  final TrackSide? left, right;

  /// Whether it leaves the ground (null: as the track, sky_tracks.dart).
  final bool? floats;

  static const minLength = 4.0, maxLength = 200.0;
  static const minRadius = 6.0, maxRadius = 300.0;
  static const maxAngle = 180.0, maxBank = 30.0;
  static const minJump = 12.0, maxJump = 60.0;
  static const minHeight = 0.4, maxHeight = 4.2;

  /// The steepest a ramp gets at its middle (degrees): a kei car's
  /// clearance clears it (packages/car_kit's bodies; a test checks).
  static const maxGrade = 12.0;

  /// The most a piece of [length] metres may climb (its ramp is steepest
  /// in the middle, 1.5 times its average).
  static double maxRiseFor(double length) =>
      length * math.tan(maxGrade * math.pi / 180) / 1.5;

  /// How sharply the track may bend up or down (1/metres): a dip or a
  /// crest this sharp leaves the lowest car (a roadster, 12.5 cm) a few
  /// centimetres under its nose, tail and middle (a test rolls every
  /// car_kit body over every piece).
  static const maxBend = 0.1;

  /// The highest kicker a jump [length] metres long may have: its
  /// kicker (a [jumpLip] of it) curves up no sharper than [maxBend], and
  /// past 2 m high it leaves the lip at 22 degrees at most (the longer
  /// the jump, the higher).
  static double maxHeightFor(double length) => math.min(
    math.min(maxHeight, math.max(2.0, length * 0.07)),
    math.max(minHeight, maxBend * math.pow(jumpLip * length, 2) / 2),
  );

  /// How long it is along its middle line.
  double get lengthM => switch (kind) {
    TrackPieceKind.curve => radius * angle.abs() * math.pi / 180,
    _ => length,
  };

  /// +1 for a right turn, -1 for a left one, 0 straight on.
  int get turn => kind == TrackPieceKind.curve ? angle.sign.toInt() : 0;

  TrackPiece copyWith({
    TrackPieceKind? kind,
    double? length,
    double? radius,
    double? angle,
    double? bank,
    double? rise,
    double? height,
    double? Function()? width,
    bool? boost,
    TrackSide? Function()? left,
    TrackSide? Function()? right,
    bool? Function()? floats,
  }) => TrackPiece(
    kind: kind ?? this.kind,
    length: length ?? this.length,
    radius: radius ?? this.radius,
    angle: angle ?? this.angle,
    bank: bank ?? this.bank,
    rise: rise ?? this.rise,
    height: height ?? this.height,
    width: width == null ? this.width : width(),
    boost: boost ?? this.boost,
    left: left == null ? this.left : left(),
    right: right == null ? this.right : right(),
    floats: floats == null ? this.floats : floats(),
  );

  /// Its sizes kept within their limits.
  TrackPiece get fitted {
    final jump = kind == TrackPieceKind.jump;
    final len = jump
        ? length.clamp(minJump, maxJump)
        : length.clamp(minLength, maxLength);
    final r = radius.clamp(minRadius, maxRadius);
    var a = angle.clamp(-maxAngle, maxAngle);
    if (a.abs() < 5) a = a < 0 ? -5 : 5;
    final along = kind == TrackPieceKind.curve
        ? r * a.abs() * math.pi / 180
        : len;
    final most = maxRiseFor(along);
    return copyWith(
      length: len,
      radius: r,
      angle: a,
      bank: kind == TrackPieceKind.curve ? bank.clamp(0.0, maxBank) : 0,
      rise: jump ? 0 : rise.clamp(-most, most),
      height: height.clamp(minHeight, maxHeightFor(len)),
      width: () => width?.clamp(RoomTrack.minWidth, RoomTrack.maxWidth),
    );
  }

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    if (kind != TrackPieceKind.curve) 'length': length,
    if (kind == TrackPieceKind.curve) ...{
      'radius': radius,
      'angle': angle,
      if (bank != 0) 'bank': bank,
    },
    if (kind != TrackPieceKind.jump && rise != 0) 'rise': rise,
    if (kind == TrackPieceKind.jump) 'height': height,
    'width': ?width,
    if (boost) 'boost': true,
    if (left != null) 'left': left!.name,
    if (right != null) 'right': right!.name,
    'floats': ?floats,
  };

  static TrackPiece? fromJson(Object? j) {
    if (j is! Map) return null;
    final kind = TrackPieceKind.values
        .where((k) => k.name == j['kind'])
        .firstOrNull;
    if (kind == null) return null;
    double n(String k, double fallback) => numOf(j[k])?.toDouble() ?? fallback;
    TrackSide? side(Object? v) =>
        TrackSide.values.where((s) => s.name == v).firstOrNull;
    return TrackPiece(
      kind: kind,
      length: n('length', 20),
      radius: n('radius', 16),
      angle: n('angle', 90),
      bank: n('bank', 0),
      rise: n('rise', 0),
      height: n('height', 1.2),
      width: numOf(j['width'])?.toDouble(),
      boost: j['boost'] == true,
      left: side(j['left']),
      right: side(j['right']),
      floats: j['floats'] is bool ? j['floats'] as bool : null,
    ).fitted;
  }

  @override
  bool operator ==(Object other) =>
      other is TrackPiece &&
      other.kind == kind &&
      other.length == length &&
      other.radius == radius &&
      other.angle == angle &&
      other.bank == bank &&
      other.rise == rise &&
      other.height == height &&
      other.width == width &&
      other.boost == boost &&
      other.left == left &&
      other.right == right &&
      other.floats == floats;

  @override
  int get hashCode => Object.hash(
    kind,
    length,
    radius,
    angle,
    bank,
    rise,
    height,
    width,
    boost,
    left,
    right,
    floats,
  );
}

/// A race track: see the library comment.
class RoomTrack {
  const RoomTrack({
    required this.id,
    required this.x,
    required this.z,
    this.heading = 0,
    this.width = 9,
    this.surface = 'phAsphalt',
    this.kerbs = TrackKerbs.redWhite,
    this.lines = true,
    this.left = TrackSide.guardrail,
    this.right = TrackSide.guardrail,
    this.chevrons = true,
    this.gantry = true,
    this.banner = TrackBanner.stripes,
    this.closed = true,
    this.laps = 3,
    this.grid = 8,
    this.pieces = const [],
    this.floats = false,
    this.sky = const TrackSky(),
  });
  final String id;

  /// Where its start line's middle is (a cell) and the way it sets off
  /// (degrees about +Y, 0 along +Z, 90 along +X; steps of 15).
  final int x, z, heading;

  /// Its width at the start (metres; pieces may change it).
  final double width;

  /// Its ground finish (any the area can have): by default the town
  /// streets' road (streetFinishes: StreetStyle.town), so a track matches
  /// the town; the plain streets' road is 'phAsphaltGrey'.
  final String surface;
  final TrackKerbs kerbs;

  /// White edge lines.
  final bool lines;

  /// The barrier along its left and right side.
  final TrackSide left, right;

  /// Chevron boards on the outside of its curves.
  final bool chevrons;

  /// A gantry over the start/finish line.
  final bool gantry;

  /// The art on its banner.
  final TrackBanner banner;

  /// A loop (laps) or a stage from a start to a finish.
  final bool closed;

  /// Laps a race goes round (a closed track).
  final int laps;

  /// Start grid slots.
  final int grid;
  final List<TrackPiece> pieces;

  /// Whether its pieces leave the ground (each may say otherwise), and
  /// how what floats is made (sky_tracks.dart).
  final bool floats;
  final TrackSky sky;

  /// Whether piece [i] floats, and whether any does.
  bool pieceFloats(int i) => pieces[i].floats ?? floats;
  bool get anyFloats => pieces.any((p) => p.floats ?? floats);

  static const minWidth = 4.0, maxWidth = 20.0;
  static const maxPieces = 48, maxLaps = 99, maxGrid = 16;

  /// How high the gantry's beam is over the track (metres): over the
  /// tallest car (a kei van, 1.9 m) with a roof box and room to spare.
  static const gantryClearance = 5.0;

  RoomTrack copyWith({
    String? id,
    int? x,
    int? z,
    int? heading,
    double? width,
    String? surface,
    TrackKerbs? kerbs,
    bool? lines,
    TrackSide? left,
    TrackSide? right,
    bool? chevrons,
    bool? gantry,
    TrackBanner? banner,
    bool? closed,
    int? laps,
    int? grid,
    List<TrackPiece>? pieces,
    bool? floats,
    TrackSky? sky,
  }) => RoomTrack(
    id: id ?? this.id,
    x: x ?? this.x,
    z: z ?? this.z,
    heading: heading ?? this.heading,
    width: width ?? this.width,
    surface: surface ?? this.surface,
    kerbs: kerbs ?? this.kerbs,
    lines: lines ?? this.lines,
    left: left ?? this.left,
    right: right ?? this.right,
    chevrons: chevrons ?? this.chevrons,
    gantry: gantry ?? this.gantry,
    banner: banner ?? this.banner,
    closed: closed ?? this.closed,
    laps: laps ?? this.laps,
    grid: grid ?? this.grid,
    pieces: pieces ?? this.pieces,
    floats: floats ?? this.floats,
    sky: sky ?? this.sky,
  );

  /// Its sizes kept within their limits, at most [maxPieces] pieces.
  RoomTrack get fitted => fittedIn(AreaLimits.usual);

  /// As [fitted], in an area with [limits].
  RoomTrack fittedIn(AreaLimits limits) => copyWith(
    heading: ((heading / 15).round() * 15) % 360,
    width: width.clamp(minWidth, maxWidth),
    laps: laps.clamp(1, maxLaps),
    grid: grid.clamp(0, maxGrid),
    pieces: [for (final p in pieces.take(limits.trackPieces)) p.fitted],
    sky: sky.fitted,
  );

  /// Kept inside [d] (its start), fitted.
  RoomTrack fittedTo(RoomDesign d) =>
      fittedIn(d.limits)
          .copyWith(x: x.clamp(0, d.width - 1), z: z.clamp(0, d.depth - 1));

  Map<String, Object?> toJson() => {
    'id': id,
    'x': x,
    'z': z,
    'heading': heading,
    'width': width,
    'surface': surface,
    'kerbs': kerbs.name,
    'lines': lines,
    'left': left.name,
    'right': right.name,
    'chevrons': chevrons,
    'gantry': gantry,
    'banner': banner.name,
    'closed': closed,
    'laps': laps,
    'grid': grid,
    'pieces': [for (final p in pieces) p.toJson()],
    if (floats) 'floats': true,
    if (sky != const TrackSky()) 'sky': sky.toJson(),
  };

  static RoomTrack? fromJson(Object? j, [AreaLimits? limits]) {
    if (j is! Map) return null;
    final id = j['id'];
    if (id is! String || id.isEmpty) return null;
    T named<T extends Enum>(List<T> all, Object? v, T fallback) =>
        all.where((e) => e.name == v).firstOrNull ?? fallback;
    return RoomTrack(
      id: id,
      x: numOf(j['x'])?.toInt() ?? 0,
      z: numOf(j['z'])?.toInt() ?? 0,
      heading: numOf(j['heading'])?.toInt() ?? 0,
      width: numOf(j['width'])?.toDouble() ?? 9,
      surface: j['surface'] is String ? j['surface'] as String : 'phAsphalt',
      kerbs: named(TrackKerbs.values, j['kerbs'], TrackKerbs.redWhite),
      lines: j['lines'] != false,
      left: named(TrackSide.values, j['left'], TrackSide.guardrail),
      right: named(TrackSide.values, j['right'], TrackSide.guardrail),
      chevrons: j['chevrons'] != false,
      gantry: j['gantry'] != false,
      banner: named(TrackBanner.values, j['banner'], TrackBanner.stripes),
      closed: j['closed'] != false,
      laps: numOf(j['laps'])?.toInt() ?? 3,
      grid: numOf(j['grid'])?.toInt() ?? 8,
      pieces: [
        if (j['pieces'] is List)
          for (final p in j['pieces'] as List) ?TrackPiece.fromJson(p),
      ],
      floats: j['floats'] == true,
      sky: TrackSky.fromJson(j['sky']),
    ).fittedIn(limits ?? AreaLimits.usual);
  }

  @override
  bool operator ==(Object other) {
    if (other is! RoomTrack ||
        other.id != id ||
        other.x != x ||
        other.z != z ||
        other.heading != heading ||
        other.width != width ||
        other.surface != surface ||
        other.kerbs != kerbs ||
        other.lines != lines ||
        other.left != left ||
        other.right != right ||
        other.chevrons != chevrons ||
        other.gantry != gantry ||
        other.banner != banner ||
        other.closed != closed ||
        other.laps != laps ||
        other.grid != grid ||
        other.floats != floats ||
        other.sky != sky ||
        other.pieces.length != pieces.length) {
      return false;
    }
    for (var i = 0; i < pieces.length; i++) {
      if (other.pieces[i] != pieces[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    x,
    z,
    heading,
    width,
    surface,
    kerbs,
    lines,
    left,
    right,
    chevrons,
    gantry,
    banner,
    closed,
    laps,
    grid,
    Object.hashAll(pieces),
    floats,
    sky,
  );
}

/// The most tracks an area holds.
const maxTracks = 4;

/// Where along a jump its kicker's lip is and where its landing starts
/// (fractions of it): the gap is between.
const jumpLip = 0.35, jumpLand = 0.6;

/// How far a track's surface lies over the land under it (metres).
const trackLift = 0.03;

/// How wide its kerbs are (metres, inside its width), its edge lines,
/// and how far the lines sit in from the edge.
const trackKerbWidth = 0.9, trackLineWidth = 0.15, trackLineIn = 0.35;

/// How far the surface runs on past each edge where a barrier stands on
/// it (a verge the barrier stands on), and where a barrier's middle is
/// past the edge.
const trackShoulder = 0.9, trackBarrierOut = 0.5;

/// A point on a track's middle line, every metre or so: how far along
/// ([s]), where ([x], [z]), the way it runs ([fx], [fz], level), its
/// width, its height (the graded land under it, [base], and how far its
/// middle-line's inside edge stands over that, [lift]), its banking
/// ([bank], radians: more than 0 raises its left edge, less its right),
/// which piece it is on and how far along that piece ([t], 0-1), whether
/// it is in a jump's gap (no surface) and whether it is on a boost pad.
class TrackSample {
  TrackSample(
    this.s,
    this.x,
    this.z,
    this.fx,
    this.fz,
    this.width,
    this.piece,
    this.t,
  );
  final double s, x, z, fx, fz, width, t;
  final int piece;
  double base = 0, lift = 0, bank = 0;
  bool gap = false, boost = false;

  /// Whether it floats (sky_tracks.dart: [base] is then the deck's own
  /// height), the land under it, and how far the land still meets it (1
  /// on the ground, 0 where it is in the air).
  bool float = false;
  double land = 0, hold = 1;

  /// The way to its right (level).
  (double, double) get right => (-fz, fx);

  /// The surface's height [o] metres to the right of the middle (the
  /// bank pivots on its low edge, which stays at [lift]).
  double y(double o) {
    final b = bank;
    final h = base + trackLift + lift;
    if (b == 0) return h;
    final w = width / 2;
    // (b > 0: the left edge up, the right one down at h.)
    return h + (w - o * b.sign).clamp(0.0, double.infinity) * math.tan(b.abs());
  }

  /// The point [o] metres to its right, on the surface.
  (double, double, double) at(double o) {
    final (rx, rz) = right;
    return (x + rx * o, y(o), z + rz * o);
  }
}

/// [v] eased: 0 at 0, 1 at 1, level at both.
double _ease(double v) {
  final t = v.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A track's shape in [design]: its samples along its middle line and
/// quick nearest-point queries (room space, metres).
class TrackLine {
  TrackLine._(this.design, this.track, this.samples, this.endGap, this.endTurn);

  factory TrackLine.of(RoomDesign d, RoomTrack track) {
    // (Laid as fitted: in its limits however it was made.)
    final t = track.fittedIn(d.limits);
    final samples = <TrackSample>[];
    var (x, z) = d.cellCentre(t.x, t.z);
    var h = t.heading * math.pi / 180;
    var w = t.width;
    var s = 0.0;
    for (final (i, p) in t.pieces.indexed) {
      final len = p.lengthM;
      final w0 = w, w1 = p.width ?? w;
      final turn = p.turn;
      final a = p.angle.abs() * math.pi / 180;
      final n = math.max(
        1,
        math.max((len / 1.0).ceil(), turn == 0 ? 0 : (a / 0.08).ceil()),
      );
      // (The turning circle's middle: on the right for a right turn.)
      final (rx, rz) = (-math.cos(h), math.sin(h));
      final cx = x + rx * p.radius * turn, cz = z + rz * p.radius * turn;
      final x0 = x, z0 = z, h0 = h;
      // (A jump's lip and its landing's top get a sample each.)
      final fs = <double>{
        for (var k = i == 0 ? 0 : 1; k <= n; k++) k / n,
        if (p.kind == TrackPieceKind.jump) ...[jumpLip, jumpLand],
      }.toList()..sort();
      for (final f in fs) {
        double px, pz, ph;
        if (turn == 0) {
          px = x0 + math.sin(h0) * len * f;
          pz = z0 + math.cos(h0) * len * f;
          ph = h0;
        } else {
          // (A right turn turns the heading down: +Z towards -X.)
          ph = h0 - turn * a * f;
          final (qx, qz) = (-math.cos(ph), math.sin(ph));
          px = cx - qx * p.radius * turn;
          pz = cz - qz * p.radius * turn;
        }
        samples.add(
          TrackSample(
            s + len * f,
            px,
            pz,
            math.sin(ph),
            math.cos(ph),
            w0 + (w1 - w0) * _ease(f),
            i,
            f,
          ),
        );
      }
      s += len;
      final last = samples.last;
      x = last.x;
      z = last.z;
      h = h0 - turn * a;
      w = w1;
    }
    if (samples.isEmpty) {
      samples.add(
        TrackSample(0, x, z, math.sin(h), math.cos(h), t.width, -1, 0),
      );
    }
    // (How far its end is from its start, and how far it is turned.)
    final first = samples.first, last = samples.last;
    final gap = math.sqrt(
      math.pow(last.x - first.x, 2) + math.pow(last.z - first.z, 2),
    );
    var turned =
        (math.atan2(last.fx, last.fz) - math.atan2(first.fx, first.fz)) *
        180 /
        math.pi;
    turned = (turned + 540) % 360 - 180;
    final line = TrackLine._(d, t, samples, gap, turned);
    line._heights();
    line._index();
    return line;
  }

  final RoomDesign design;
  final RoomTrack track;
  final List<TrackSample> samples;

  /// How far its end is from its start (metres) and how far its heading
  /// is turned there (degrees): a closed track whose ends meet has both
  /// near 0.
  final double endGap, endTurn;

  /// Each piece's banking as laid (degrees, + leaning left, the outside
  /// of a right turn up): its own, eased down where it is too short for
  /// so much at its width.
  final pieceBanks = <double>[];

  /// Whether its ends meet (a closed track that comes back round).
  bool get joined => track.closed && endGap < 1.0 && endTurn.abs() < 3;

  /// How long it is.
  double get length => samples.last.s;

  /// The track's pieces' start and end along it.
  List<(double, double)> get pieceSpans {
    var s = 0.0;
    return [for (final p in track.pieces) (s, s += p.lengthM)];
  }

  // The heights: the land under the middle line, smoothed; each ramp's
  // rise, each jump's kicker, gap and landing; the banking.
  void _heights() {
    final d = design;
    final n = samples.length;
    final land = [
      for (final p in samples)
        d.outdoor
            ? levelledSoilAtGrid(
                d,
                (p.x + d.widthM / 2) / RoomDesign.cell,
                (p.z + d.depthM / 2) / RoomDesign.cell,
              )
            : 0.0,
    ];
    // (Smoothed over 4 m either way, round the loop when it is one.)
    final loop = joined;
    for (var i = 0; i < n; i++) {
      var sum = 0.0, count = 0;
      for (var k = -4; k <= 4; k++) {
        var j = i + k;
        if (loop) {
          j %= n;
        } else if (j < 0 || j >= n) {
          continue;
        }
        sum += land[j];
        count++;
      }
      samples[i].base = sum / count;
    }
    // The ramps and jumps.
    final pieces = track.pieces;
    var lift = 0.0;
    for (final (i, p) in pieces.indexed) {
      // (A floating piece runs on its own height: only a jump lifts it.)
      final floats = track.pieceFloats(i);
      if (floats) lift = 0;
      for (final q in samples) {
        if (q.piece != i) continue;
        final f = q.t;
        if (p.kind == TrackPieceKind.jump) {
          // (Kicker 35 % of it, gap 25 %, landing 40 %.)
          if (f <= jumpLip) {
            q.lift = lift + p.height * math.pow(f / jumpLip, 2);
          } else if (f < jumpLand) {
            q.lift = lift;
            q.gap = true;
          } else {
            final u = (f - jumpLand) / (1 - jumpLand);
            q.lift = lift + p.height * 0.9 * math.pow(1 - u, 2);
          }
        } else {
          q.lift = lift + p.rise * _ease(f);
        }
      }
      if (p.kind != TrackPieceKind.jump && !floats) lift += p.rise;
    }
    // (A loop comes back down to where it started over its last piece.)
    if (loop &&
        lift.abs() > 1e-6 &&
        pieces.isNotEmpty &&
        !track.pieceFloats(0)) {
      final lastPiece = pieces.length - 1;
      for (final q in samples) {
        if (q.piece == lastPiece) q.lift -= lift * _ease(q.t);
      }
    }
    for (final q in samples) {
      if (q.lift < 0) q.lift = 0;
    }
    if (track.anyFloats) layFloating(this);
    // The banking: each curve's own, easing in from where it joins (level
    // from a straight or a jump: they lie flat; half way to a curve next
    // to it) and out again over its first and last few metres
    // ([_bankEase]); eased down where the curve is too short for so much
    // bank at its width ([pieceBanks]).
    final spans = pieceSpans;
    final widest = List<double>.filled(pieces.length, 0);
    for (final q in samples) {
      if (q.piece >= 0) widest[q.piece] = math.max(widest[q.piece], q.width);
    }
    int? at(int i) {
      if (i >= 0 && i < pieces.length) return i;
      if (!loop || pieces.isEmpty) return null;
      return i % pieces.length;
    }

    double raw(int? i) {
      if (i == null) return 0;
      final p = pieces[i];
      if (p.kind != TrackPieceKind.curve) return 0;
      return p.turn * p.bank * math.pi / 180;
    }

    double join(int i) {
      final a = at(i - 1), b = at(i);
      if (a == null || b == null) return 0;
      if (pieces[a].kind != TrackPieceKind.curve ||
          pieces[b].kind != TrackPieceKind.curve) {
        return 0;
      }
      return (raw(a) + raw(b)) / 2;
    }

    final bankIn = <double>[], bankOut = <double>[];
    pieceBanks.clear();
    for (var i = 0; i < pieces.length; i++) {
      final (a, e) = spans[i];
      final from = join(i), to = join(i + 1);
      var b = raw(i);
      if (pieces[i].kind == TrackPieceKind.curve) {
        // (The most the middle may lift over half the curve: no steeper
        // than a ramp, no sharper a bend than [TrackPiece.maxBend].)
        final half = (e - a) / 2;
        final most = math.min(
          half * math.tan(TrackPiece.maxGrade * math.pi / 180) / 1.5,
          TrackPiece.maxBend * half * half / 6,
        );
        final change = math.asin(math.min(1.0, most / (widest[i] / 2)));
        final lo = math.max(from, to) - change,
            hi = math.min(from, to) + change;
        b = lo <= hi ? b.clamp(lo, hi) : (from + to) / 2;
      }
      pieceBanks.add(b * 180 / math.pi);
      bankIn.add(_bankEase(e - a, widest[i], b - from));
      bankOut.add(_bankEase(e - a, widest[i], b - to));
    }
    for (final q in samples) {
      if (q.piece < 0) continue;
      final (a, e) = spans[q.piece];
      final b = pieceBanks[q.piece] * math.pi / 180;
      final from = join(q.piece), to = join(q.piece + 1);
      final easeIn = bankIn[q.piece], easeOut = bankOut[q.piece];
      final inS = q.s - a, toEnd = e - q.s;
      var v = b;
      if (inS < easeIn) {
        v = from + (b - from) * _ease(inS / easeIn);
      } else if (toEnd < easeOut) {
        v = to + (b - to) * _ease(toEnd / easeOut);
      }
      // (A right turn's outside is its left: the left edge up.)
      q.bank = v;
      final p = pieces[q.piece];
      q.boost =
          padLaid(q.piece) &&
          (q.s - (a + e) / 2).abs() <= boostLength(p.lengthM) / 2 &&
          !q.gap;
    }
  }

  /// How long a bank takes to change by [change] (radians) on a piece
  /// [length] long and [width] wide: 6 m (a third of a short piece), or
  /// long enough that the middle of the track, lifted as the bank comes
  /// in, climbs no steeper than a ramp may ([TrackPiece.maxGrade]) and
  /// bends no sharper than [TrackPiece.maxBend]; half the piece at most.
  static double _bankEase(double length, double width, double change) {
    final lift = width / 2 * math.sin(change.abs());
    final steep = 1.5 * lift / math.tan(TrackPiece.maxGrade * math.pi / 180);
    final bend = math.sqrt(6 * lift / TrackPiece.maxBend);
    return math.min(
      math.max(math.min(6.0, length / 3), math.max(steep, bend)),
      length / 2,
    );
  }

  /// The start grid's stretch (metres along: from the last slot's tail
  /// to the start line; on a loop [from] may be below 0, round from the
  /// end); null: no grid.
  (double, double)? get gridSpan {
    if (track.grid == 0 || samples.length < 2) return null;
    final (start, _) = trackStartFinish(this);
    var tail = start;
    for (var k = 0; k < track.grid; k++) {
      tail = math.min(tail, trackGridSlot(this, k).$1);
    }
    return (tail - 2.5, start);
  }

  /// Whether piece [i]'s boost pad is laid: it has one and it is clear
  /// of the start grid (a pad under a car waiting to start would fire it
  /// off the line: such a pad is not laid, and [trackProblem] says so).
  bool padLaid(int i) {
    if (i < 0 || i >= track.pieces.length || !track.pieces[i].boost) {
      return false;
    }
    final grid = gridSpan;
    if (grid == null) return true;
    final (a, e) = pieceSpans[i];
    final half = boostLength(e - a) / 2;
    final p0 = (a + e) / 2 - half, p1 = (a + e) / 2 + half;
    final (g0, g1) = grid;
    bool overlaps(double x0, double x1) => p0 < x1 && p1 > x0;
    return !(overlaps(g0, g1) ||
        (track.closed && g0 < 0 && overlaps(length + g0, length)));
  }

  /// The length of a boost pad on a piece [length] long.
  static double boostLength(double length) => math.min(4.0, length * 0.5);

  // (A grid of 4 m squares, each listing the stretches near it.)
  final _cells = <int, List<int>>{};
  static const _cell = 4.0;
  late double _reach;

  void _index() {
    var widest = 0.0;
    for (final q in samples) {
      widest = math.max(widest, q.width);
    }
    _reach = widest / 2 + trackShoulder + 1.5;
    for (var i = 0; i + 1 < samples.length + (joined ? 1 : 0); i++) {
      final a = samples[i], b = samples[(i + 1) % samples.length];
      // (Up in the air: the land and what stands on it know nothing of
      // it.)
      if (a.hold == 0 || b.hold == 0) continue;
      final x0 = ((math.min(a.x, b.x) - _reach) / _cell).floor();
      final x1 = ((math.max(a.x, b.x) + _reach) / _cell).floor();
      final z0 = ((math.min(a.z, b.z) - _reach) / _cell).floor();
      final z1 = ((math.max(a.z, b.z) + _reach) / _cell).floor();
      for (var cz = z0; cz <= z1; cz++) {
        for (var cx = x0; cx <= x1; cx++) {
          (_cells[cx * 100003 + cz] ??= []).add(i);
        }
      }
    }
  }

  /// The stretch of middle line ([x], [z]) is nearest (within reach of
  /// the track; null: none near): its first sample's index, how far
  /// along it (0-1), how far to the right of it and how far from it.
  ({int i, double f, double o, double dist})? nearest(double x, double z) {
    final list = _cells[(x / _cell).floor() * 100003 + (z / _cell).floor()];
    if (list == null) return null;
    ({int i, double f, double o, double dist})? best;
    for (final i in list) {
      final a = samples[i], b = samples[(i + 1) % samples.length];
      final dx = b.x - a.x, dz = b.z - a.z;
      final len2 = dx * dx + dz * dz;
      final f = len2 < 1e-12
          ? 0.0
          : (((x - a.x) * dx + (z - a.z) * dz) / len2).clamp(0.0, 1.0);
      final px = a.x + dx * f, pz = a.z + dz * f;
      final dist = math.sqrt((x - px) * (x - px) + (z - pz) * (z - pz));
      if (best == null || dist < best.dist) {
        // (To the right of the way it runs: the samples' own right,
        // blended.)
        final rx = -(a.fz + (b.fz - a.fz) * f), rz = a.fx + (b.fx - a.fx) * f;
        final o = (x - px) * rx + (z - pz) * rz;
        best = (i: i, f: f, o: o, dist: dist);
      }
    }
    return best;
  }

  /// Sample [i] and the next blended [f] of the way: (width, base, the
  /// surface's height [o] to the right, in a gap).
  (double, double, double, bool) _between(int i, double f, double o) {
    final a = samples[i], b = samples[(i + 1) % samples.length];
    final w = a.width + (b.width - a.width) * f;
    final base = a.base + (b.base - a.base) * f;
    final y = a.y(o) + (b.y(o) - a.y(o)) * f;
    // (In the gap only past its edges: the lip and the landing's first
    // point are on the surface.)
    final gap = (a.gap && b.gap) || (a.gap && f < 1) || (b.gap && f > 0);
    return (w, base, y, gap);
  }

  /// The surface's height at ([x], [z]) (null: not on it: off its sides
  /// past the shoulder, or over a jump's gap).
  double? surfaceAt(double x, double z) {
    final n = nearest(x, z);
    if (n == null) return null;
    final (w, _, y, gap) = _between(n.i, n.f, n.o);
    if (gap || n.o.abs() > w / 2 + _shoulder(n.i, n.o)) return null;
    return y;
  }

  /// How far the surface runs past the edge on [o]'s side at sample [i]:
  /// the shoulder where a barrier stands on it.
  double _shoulder(int i, double o) {
    final side = sideAt(samples[i].piece, right: o > 0);
    return side.solid ? trackShoulder : 0;
  }

  /// The barrier on piece [piece]'s right (or left) side.
  TrackSide sideAt(int piece, {required bool right}) {
    if (piece < 0 || piece >= track.pieces.length) {
      return right ? track.right : track.left;
    }
    final p = track.pieces[piece];
    return (right ? p.right : p.left) ?? (right ? track.right : track.left);
  }

  /// The graded land at ([x], [z]) under and beside the track (null: the
  /// track does not reach it): its base across its whole footprint,
  /// easing back to [soil] over a bank as wide as the cut or fill is high
  /// (at least a metre).
  double? gradeAt(double x, double z, double soil) {
    final n = nearest(x, z);
    if (n == null) return null;
    final (w, base, _, _) = _between(n.i, n.f, n.o);
    final out = n.o.abs() - (w / 2 + trackShoulder + 0.3);
    final qa = samples[n.i], qb = samples[(n.i + 1) % samples.length];
    final hold = qa.hold + (qb.hold - qa.hold) * n.f;
    if (hold < 1) return _landIn(soil, base, out, hold);
    if (out <= 0) return base;
    final bank = ((base - soil).abs() * 1.6 + 0.6).clamp(1.0, 10.0);
    if (out >= bank || out > _reach) return null;
    final t = out / bank;
    return soil + (base - soil) * (1 - t * t * (3 - 2 * t));
  }

  /// The land where a floating stretch leaves the ground ([hold] of the
  /// way still on it; its height [base]; [out] metres past its side):
  /// eased from the track's height back to its own, never over the deck.
  double? _landIn(double soil, double base, double out, double hold) {
    final bank = ((base - soil).abs() * 1.6 + 0.6).clamp(1.0, 10.0);
    if (out >= bank || out > _reach) return null;
    final t = (out / bank).clamp(0.0, 1.0);
    final h = soil + (base - soil) * hold;
    final under = math.min(h, base);
    return soil + (under - soil) * (1 - t * t * (3 - 2 * t));
  }

  /// The point [s] metres along it (wrapping round a joined loop): the
  /// samples either side blended.
  TrackSample sampleAt(double s) {
    final len = length;
    if (joined && len > 0) {
      s %= len;
      if (s < 0) s += len;
    }
    s = s.clamp(0.0, len);
    var lo = 0, hi = samples.length - 1;
    while (hi - lo > 1) {
      final m = (lo + hi) >> 1;
      if (samples[m].s <= s) {
        lo = m;
      } else {
        hi = m;
      }
    }
    final a = samples[lo], b = samples[hi];
    final span = b.s - a.s;
    final f = span < 1e-9 ? 0.0 : (s - a.s) / span;
    double l(double u, double v) => u + (v - u) * f;
    var fx = l(a.fx, b.fx), fz = l(a.fz, b.fz);
    final fl = math.sqrt(fx * fx + fz * fz);
    if (fl > 1e-9) {
      fx /= fl;
      fz /= fl;
    }
    return TrackSample(
        s,
        l(a.x, b.x),
        l(a.z, b.z),
        fx,
        fz,
        l(a.width, b.width),
        f < 0.5 ? a.piece : b.piece,
        f < 0.5 ? a.t : b.t,
      )
      ..base = l(a.base, b.base)
      ..lift = l(a.lift, b.lift)
      ..bank = l(a.bank, b.bank)
      ..gap = (a.gap && b.gap) || (a.gap && f < 1) || (b.gap && f > 0)
      ..boost = a.boost && b.boost
      ..float = b.float || (a.float && f < 1e-9)
      ..land = l(a.land, b.land)
      ..hold = l(a.hold, b.hold);
  }
}

final _lines = Expando<List<TrackLine>>();

/// [d]'s tracks' shapes (made once per design; outdoors only).
List<TrackLine> trackLinesOf(RoomDesign d) => _lines[d.land] ??= [
  if (d.outdoor)
    for (final t in d.tracks) TrackLine.of(d, t),
];

/// The surface of a track at ([x], [z]) of [d] (the highest, where two
/// cross; null: no track there).
double? trackSurfaceAt(RoomDesign d, double x, double z) {
  if (d.tracks.isEmpty || !d.outdoor) return null;
  double? best;
  for (final l in trackLinesOf(d)) {
    final y = l.surfaceAt(x, z);
    if (y != null && (best == null || y > best)) best = y;
  }
  return best;
}

/// How far a track lifts what stands at ([x], [z]) over [land] (metres):
/// its surface's height over the land there, else 0.
double trackRaise(RoomDesign d, double x, double z, double land) {
  final y = trackSurfaceAt(d, x, z);
  return y == null ? 0 : math.max(0, y - land);
}

/// The land at ([x], [z]) of [d] graded for its tracks: level under each
/// one (at its base), easing back to [soil] beside it.
double trackGrade(RoomDesign d, double x, double z, double soil) {
  if (d.tracks.isEmpty || !d.outdoor) return soil;
  for (final l in trackLinesOf(d)) {
    final g = l.gradeAt(x, z, soil);
    if (g != null) return g;
  }
  return soil;
}

/// What is wrong with track [t] in [d] (null: nothing): it runs past the
/// area's edge, or (closed) its ends do not meet.
String? trackProblem(RoomDesign d, RoomTrack t) {
  final l = trackLinesOf(d).where((l) => l.track.id == t.id).firstOrNull;
  if (l == null || t.pieces.isEmpty) return 'It has no pieces yet.';
  final hw = d.widthM / 2, hd = d.depthM / 2;
  for (final q in l.samples) {
    final r = q.width / 2;
    if (q.x - r < -hw || q.x + r > hw || q.z - r < -hd || q.z + r > hd) {
      return 'It runs past the area\'s edge.';
    }
  }
  if (t.closed && !l.joined) {
    return 'Its ends are ${l.endGap.toStringAsFixed(1)} m apart, turned '
        '${l.endTurn.round()}°: add or change pieces to close the loop.';
  }
  for (final (i, p) in t.pieces.indexed) {
    if (p.boost && !l.padLaid(i)) {
      return 'Piece ${i + 1}\'s boost pad is on the start grid, so it is '
          'left out: put the pad on another piece, or move the start.';
    }
    final laid = l.pieceBanks[i].abs();
    if (p.kind == TrackPieceKind.curve && laid < p.bank - 0.5) {
      return 'Piece ${i + 1} is too short for ${p.bank.round()}° of banking '
          'at its width: it banks ${laid.round()}° (make it longer, or the '
          'track narrower).';
    }
  }
  return skyTrackProblem(l);
}

// ------------------------------------------------------------ game data

List<double> _p3(double x, double y, double z) => [
  round4(x),
  round4(y),
  round4(z),
];

List<double> _dir(double fx, double fz) => [round4(fx), 0, round4(fz)];

/// The yaw of a way [fx], [fz] (degrees about +Y, 0 along +Z).
double _yaw(double fx, double fz) =>
    round4((math.atan2(fx, fz) * 180 / math.pi + 360) % 360);

/// Where a track's start line is and its finish (metres along it): a
/// loop's are both at 0; a stage starts past its grid and finishes 3 m
/// before its end.
(double, double) trackStartFinish(TrackLine l) {
  if (l.track.closed) return (0, 0);
  final rows = (l.track.grid + 1) ~/ 2;
  final start = math.min(l.length * 0.4, rows * _gridRow + 4.0);
  return (start, math.max(start, l.length - 3));
}

/// A start grid's row spacing (metres; two cars a row, staggered).
const _gridRow = 6.0;

/// Where the start grid's slot [k] is: (metres along the track, metres
/// to the right of its middle): two a row, staggered, behind the start
/// line.
(double, double) trackGridSlot(TrackLine l, int k) {
  final (start, _) = trackStartFinish(l);
  final row = k ~/ 2, col = k % 2;
  final w = l.sampleAt(start).width;
  final across = (col == 0 ? -1.0 : 1.0) * math.min(w / 4, 2.2);
  return (start - 3.0 - row * _gridRow - col * _gridRow / 2, across);
}

/// What a racing game needs to know about track [l] (the .glb's
/// `extras.tracks[]`; EXPORTS.md "Track kit"). [skidSet]: the skid marks
/// its surface takes. [node]: its node's name.
Map<String, Object?> trackGameData(TrackLine l, {String? skidSet}) {
  final t = l.track;
  final len = l.length;
  final (start, finish) = trackStartFinish(l);
  Map<String, Object?> gate(double s) {
    final q = l.sampleAt(s);
    final (cx, cy, cz) = q.at(0);
    final (lx, ly, lz) = q.at(-q.width / 2);
    final (rx, ry, rz) = q.at(q.width / 2);
    return {
      's': round4(s),
      'centre': _p3(cx, cy, cz),
      'left': _p3(lx, ly, lz),
      'right': _p3(rx, ry, rz),
      'forward': _dir(q.fx, q.fz),
      'width': round4(q.width),
    };
  }

  // Checkpoints: the start line, then each piece's start (at least 10 m
  // apart, at most 40: more in a long piece), never in a jump's gap; a
  // stage's last is its finish.
  final marks = <double>[start];
  final ends = t.closed ? len : finish;
  final cuts = [for (final (a, _) in l.pieceSpans) a, ends];
  for (final c in cuts) {
    if (c <= marks.last) continue;
    var from = marks.last;
    while (c - from > 40) {
      from += (c - from) / ((c - from) / 40).ceil();
      marks.add(from);
    }
    if (c - marks.last >= 10 && c < ends - 5) marks.add(c);
  }
  if (!t.closed && finish - marks.last > 1) marks.add(finish);
  final checkpoints = <Map<String, Object?>>[];
  for (var s in marks) {
    // (Out of a gap: on to the landing.)
    while (l.sampleAt(s).gap && s < len) {
      s += 0.5;
    }
    checkpoints.add({'index': checkpoints.length, ...gate(s)});
  }

  // Respawn points: every 12 m on the surface, never on a jump.
  final respawns = <Map<String, Object?>>[];
  for (var s = 0.0; s <= len; s += 12) {
    final q = l.sampleAt(s);
    if (q.piece >= 0 &&
        q.piece < t.pieces.length &&
        t.pieces[q.piece].kind == TrackPieceKind.jump) {
      continue;
    }
    final (x, y, z) = q.at(0);
    respawns.add({
      'index': respawns.length,
      's': round4(s),
      'position': _p3(x, y, z),
      'forward': _dir(q.fx, q.fz),
      'yaw': _yaw(q.fx, q.fz),
      if (q.float) 'fallY': round4(y - skyFall),
    });
  }

  // The start grid.
  final grid = <Map<String, Object?>>[];
  for (var k = 0; k < t.grid; k++) {
    final (s, o) = trackGridSlot(l, k);
    if (!t.closed && s < 0) break;
    final q = l.sampleAt(s);
    final (x, y, z) = q.at(o);
    grid.add({
      'slot': k,
      's': round4(s < 0 ? s + len : s),
      'position': _p3(x, y, z),
      'forward': _dir(q.fx, q.fz),
      'yaw': _yaw(q.fx, q.fz),
    });
  }

  // The racing line.
  final racing = trackRacingLine(l);

  // Boost and ramp zones.
  final boosts = <Map<String, Object?>>[];
  final ramps = <Map<String, Object?>>[];
  for (final (i, (a, e)) in l.pieceSpans.indexed) {
    final p = t.pieces[i];
    List<List<double>> edges(double from, double to, double o) => [
      for (var s = from; s < to + 0.01; s += math.max(0.5, (to - from) / 8))
        () {
          final (x, y, z) = l.sampleAt(math.min(s, to)).at(o);
          return _p3(x, y, z);
        }(),
    ];
    if (l.padLaid(i)) {
      final mid = (a + e) / 2, half = TrackLine.boostLength(e - a) / 2;
      final q = l.sampleAt(mid);
      final pw = boostWidth(q.width) / 2;
      boosts.add({
        'piece': i,
        'node': 'track_${t.id}_boost_$i',
        'from': round4(mid - half),
        'to': round4(mid + half),
        'left': edges(mid - half, mid + half, -pw),
        'right': edges(mid - half, mid + half, pw),
        'forward': _dir(q.fx, q.fz),
      });
    }
    if (p.kind == TrackPieceKind.jump) {
      final lipS = a + (e - a) * jumpLip, landS = a + (e - a) * jumpLand;
      final lip = l.sampleAt(lipS - 0.01), land = l.sampleAt(landS + 0.01);
      final (lx, ly, lz) = lip.at(0);
      final (dx, dy, dz) = land.at(0);
      ramps.add({
        'piece': i,
        'kind': 'jump',
        'from': round4(a),
        'to': round4(e),
        'height': p.height,
        'lip': _p3(lx, ly, lz),
        'launchAngle': round4(
          math.atan(2 * p.height / (jumpLip * (e - a))) * 180 / math.pi,
        ),
        'gap': [round4(lipS), round4(landS)],
        'landing': _p3(dx, dy, dz),
        'left': edges(a, e, -lip.width / 2),
        'right': edges(a, e, lip.width / 2),
        'forward': _dir(lip.fx, lip.fz),
      });
    } else if (p.rise != 0) {
      final q = l.sampleAt((a + e) / 2);
      ramps.add({
        'piece': i,
        'kind': 'ramp',
        'from': round4(a),
        'to': round4(e),
        'rise': p.rise,
        'steepest': round4(
          math.atan(1.5 * p.rise.abs() / (e - a)) * 180 / math.pi,
        ),
        'left': edges(a, e, -q.width / 2),
        'right': edges(a, e, q.width / 2),
        'forward': _dir(q.fx, q.fz),
      });
    }
  }

  // The barriers' collision lines: each side's runs of one style.
  final barriers = <Map<String, Object?>>[];
  for (final right in [false, true]) {
    TrackSide? style;
    var pts = <List<double>>[];
    var from = 0.0;
    void close(double to) {
      if (style != null && style != TrackSide.none && pts.length >= 2) {
        barriers.add({
          'side': right ? 'right' : 'left',
          'style': style.name,
          'solid': style.solid,
          'height': style.height,
          'thickness': style.thickness,
          'from': round4(from),
          'to': round4(to),
          'points': pts,
        });
      }
      pts = [];
    }

    var before = 0.0;
    for (final q in l.samples) {
      final st = q.gap ? TrackSide.none : l.sideAt(q.piece, right: right);
      final o = (q.width / 2 + trackBarrierOut) * (right ? 1 : -1);
      final (x, _, z) = q.at(o);
      final y = q.y(q.width / 2 * (right ? 1 : -1));
      if (st != style) {
        // (The length up to here is still the one before's, as it is
        // built, so the next one starts where it ends: no hole between.)
        if (!q.gap && pts.isNotEmpty) {
          pts.add(_p3(x, y, z));
          before = q.s;
        }
        close(before);
        style = st;
        from = before;
      }
      pts.add(_p3(x, y, z));
      before = q.s;
    }
    close(len);
  }

  // The gantry.
  Map<String, Object?>? gantry;
  if (t.gantry && t.pieces.isNotEmpty) {
    final legs = trackGantryLegs(l);
    gantry = {
      'node': 'track_${t.id}_gantry',
      'clearance': RoomTrack.gantryClearance,
      'legs': [for (final (x, y, z) in legs) _p3(x, y, z)],
      'legSize': [gantryLeg, RoomTrack.gantryClearance + 1.4, gantryLeg],
      'banner': t.banner.name,
    };
  }

  return {
    'id': t.id,
    'node': 'track_${t.id}',
    'closed': t.closed,
    'joined': l.joined,
    'laps': t.closed ? t.laps : 1,
    'length': round4(len),
    'ends': {'gap': round4(l.endGap), 'turn': round4(l.endTurn)},
    'surface': t.surface,
    'skidSet': skidSet,
    'width': round4(t.width),
    'start': {...gate(start), 'gantry': ?gantry},
    'finish': gate(t.closed ? start : finish),
    'grid': grid,
    'checkpoints': checkpoints,
    'centreLine': {
      'spacing': 2,
      'points': [
        for (var s = 0.0; s <= len; s += 2)
          () {
            final (x, y, z) = l.sampleAt(s).at(0);
            return _p3(x, y, z);
          }(),
      ],
    },
    'racingLine': racing,
    'respawns': respawns,
    'boostZones': boosts,
    'rampZones': ramps,
    'barriers': barriers,
    'sky': ?skyTrackData(l),
    'pieces': [
      for (final (i, (a, e)) in l.pieceSpans.indexed)
        {
          'index': i,
          'from': round4(a),
          'to': round4(e),
          ...t.pieces[i].toJson(),
          // (Its banking as laid, degrees, + the left edge up: [bank] eased
          // down where the piece is too short for it.)
          'bankLaid': round4(l.pieceBanks[i]),
        },
    ],
  };
}

/// The width of a boost pad on a track [width] wide.
double boostWidth(double width) => math.min(3.2, width * 0.45);

/// A gantry leg's side (metres, square).
const gantryLeg = 0.5;

/// Where the gantry's two legs stand (their feet's middles), left then
/// right of the start line.
List<(double, double, double)> trackGantryLegs(TrackLine l) {
  final (start, _) = trackStartFinish(l);
  final q = l.sampleAt(start);
  final out = q.width / 2 + trackBarrierOut + 0.6 + gantryLeg / 2;
  return [
    for (final o in [-out, out])
      () {
        final (x, _, z) = q.at(o);
        // (On the surface's level at its edge on that side.)
        return (x, q.y(q.width / 2 * o.sign), z);
      }(),
  ];
}

/// A racing line round [l]: points every 2 m, as far into each curve's
/// inside as a car may go (1.2 m in from each edge), pulled as straight
/// as the track lets it (an elastic band: each point to the middle of its
/// neighbours, kept on the track): `points` ([x, y, z]), `offsets` (each
/// one's metres to the right of the middle line) and `spacing`.
Map<String, Object?> trackRacingLine(TrackLine l) {
  final len = l.length;
  final n = math.max(2, (len / 2).floor() + 1);
  final loop = l.joined;
  final step = loop ? len / n : len / (n - 1);
  final q = [for (var i = 0; i < n; i++) l.sampleAt(i * step)];
  final off = List<double>.filled(n, 0);
  final bound = [for (final p in q) math.max(0.0, p.width / 2 - 1.2)];
  // (The line that bends least: each point moved to where it makes the
  // bend through it and its neighbours least, two either side (the
  // smallest sum of squared second differences), kept inside the
  // edges. So it runs wide into a corner, clips its inside and runs
  // wide out of it, as a driver takes it; a stage's ends stay in the
  // middle.)
  (double, double) pt(int i) {
    final k = loop ? (i % n + n) % n : i.clamp(0, n - 1);
    final (rx, rz) = q[k].right;
    return (q[k].x + rx * off[k], q[k].z + rz * off[k]);
  }

  for (var it = 0; it < 3000; it++) {
    for (var i = 0; i < n; i++) {
      if (!loop && (i < 2 || i > n - 3)) continue;
      final (ax, az) = pt(i - 1);
      final (bx, bz) = pt(i + 1);
      final (cx, cz) = pt(i - 2);
      final (dx, dz) = pt(i + 2);
      final mx = (4 * (ax + bx) - (cx + dx)) / 6;
      final mz = (4 * (az + bz) - (cz + dz)) / 6;
      final p = q[i];
      final (rx, rz) = p.right;
      final o = (mx - p.x) * rx + (mz - p.z) * rz;
      // (Over-relaxed a little: it settles in fewer rounds.)
      off[i] = (off[i] + (o - off[i]) * 1.6).clamp(-bound[i], bound[i]);
    }
  }
  return {
    'spacing': round4(step),
    'points': [
      for (var i = 0; i < n; i++)
        () {
          final (x, y, z) = q[i].at(off[i]);
          return _p3(x, y, z);
        }(),
    ],
    'offsets': [for (final o in off) round4(o)],
  };
}
