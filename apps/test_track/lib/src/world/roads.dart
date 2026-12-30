/// An area's roads as its export gives them (EXPORTS.md, Roads and
/// traffic: the .glb's `extras.roads`): each street's lanes, ends,
/// guardrails and bridges, typed for what drives on them. Points are in
/// the area's own space; [raw] keeps the export's whole entry for
/// anything not typed here yet (pieces, crossings, marks, closures,
/// shortcuts).
library;

import '../exports/glb.dart';
import '../sim/vec.dart';

Vec3 _point(Object? v, String what) {
  final (x, y, z) = jsonXyz(v, what);
  return Vec3(x, y, z);
}

List<Vec3> _points(Object? v, String what) => [
  for (final p in (v as List?) ?? const []) _point(p, what),
];

List<double> _doubles(Object? v) => [
  for (final p in (v as List?) ?? const []) (p as num).toDouble(),
];

/// One lane of a street: a line traffic follows, in the order it
/// drives.
class Lane {
  Lane._(this.raw, this.road)
    : id = raw['id']! as String,
      forward = raw['direction'] == 'forward',
      index = (raw['index']! as num).toInt(),
      speedKmh = (raw['speedKmh']! as num).toDouble(),
      width = (raw['width']! as num).toDouble(),
      loop = raw['loop'] == true,
      s = _doubles(raw['s']),
      points = _points(raw['points'], 'lane points'),
      widths = _doubles(raw['widths']),
      fullFrom = _doubles(raw['full']).first,
      fullTo = _doubles(raw['full']).last;

  final Json raw;
  final Road road;
  final String id;

  /// It runs the way the street is laid (else the other way).
  final bool forward;

  /// 0 next to the middle (the fast lane), higher outwards.
  final int index;
  final double speedKmh, width;

  /// A ring's lane: its last point is its first.
  final bool loop;

  /// Along its drive: metres along the street's middle line, the
  /// lane's middle there (at the road's real height: on a bridge, on
  /// its deck) and its width there.
  final List<double> s;
  final List<Vec3> points;
  final List<double> widths;

  /// Where (in [s]) it is its full width: cars drive and are put in it
  /// only there.
  final double fullFrom, fullTo;

  /// The lane it runs into at its end (a taper or a slip road), if any.
  String? get mergesInto => raw['mergesInto'] as String?;

  /// The lane it leaves from at its start (a slip road), if any.
  String? get divergesFrom => raw['divergesFrom'] as String?;

  /// Whether point [i] is where the lane is its full width.
  bool fullAt(int i) => s[i] >= fullFrom - 1e-6 && s[i] <= fullTo + 1e-6;

  /// The way traffic drives at point [i] (level, one long).
  Vec3 directionAt(int i) {
    final a = points[i > 0 ? i - 1 : i];
    final b = points[i + 1 < points.length ? i + 1 : i];
    return Vec3(b.x - a.x, 0, b.z - a.z).normalized(Vec3.unitZ);
  }
}

/// An end of a street: where it stops, joins another street, or lies
/// open on the area's edge for a road of the next area to join on.
class RoadEnd {
  RoadEnd._(this.raw)
    : start = raw['end'] == 'start',
      position = _point(raw['position'], 'road end position'),
      outward = _point(raw['outward'], 'road end outward'),
      yawDegrees = (raw['yaw']! as num).toDouble(),
      open = raw['open'] == true,
      joinsStreet = (raw['joins'] as Json?)?['street'] as String?;

  final Json raw;

  /// The street's first end (else its last).
  final bool start;

  /// The middle line's end and the level way out of the road there.
  final Vec3 position, outward;
  final double yawDegrees;

  /// No street there: a road of another area can join on.
  final bool open;

  /// The street it runs into (null: none).
  final String? joinsStreet;

  /// The profile a road must have to join on: lanes each way, the
  /// median, the lane width, the side traffic keeps to.
  Json get lanes => (raw['lanes'] as Json?) ?? const {};

  /// The lanes across it, left to right looking out: each `{lane,
  /// offset, leaving}`.
  List<Json> get across => ((raw['across'] as List?) ?? const []).cast();
}

/// A run of cut rock or concrete along one side of a mountain road.
class RoadFace {
  RoadFace._(Json raw)
    : kind = (raw['kind'] as String?) ?? 'rock',
      solid = raw['solid'] != false,
      left = raw['side'] == 'left',
      drop = raw['where'] == 'drop',
      line = _points(raw['line'], 'hill face'),
      heights = _doubles(raw['height']);

  /// `rock` or `wall` (concrete).
  final String kind;
  final bool solid;

  /// On the left of the way the street is laid.
  final bool left;

  /// It falls away under the road's edge (else it stands over the road).
  final bool drop;

  /// Its foot (a [drop]'s top) and how high it stands at each point.
  final List<Vec3> line;
  final List<double> heights;
}

/// A run of guardrail along one side of a street.
class RoadRail {
  RoadRail._(Json raw)
    : left = raw['side'] == 'left',
      height = (raw['height']! as num).toDouble(),
      points = _points(raw['points'], 'rail points'),
      ground = _doubles(raw['ground']);

  final bool left;

  /// The rail's top over its foot.
  final double height;

  /// Its foot about every metre, and each point's lowest reach.
  final List<Vec3> points;
  final List<double> ground;
}

/// A run of a bridge's parapet, along one side of its deck.
class RoadParapet {
  RoadParapet._(Json raw)
    : left = raw['side'] == 'left',
      height = (raw['height']! as num).toDouble(),
      thickness = (raw['thickness']! as num).toDouble(),
      points = _points(raw['points'], 'parapet points');

  /// On the left of the way the street is laid.
  final bool left;

  /// Its top over its foot, and how thick it is, outward.
  final double height, thickness;

  /// The foot of its inner face (what a car on the bridge hits), about
  /// every metre, the way the street is laid.
  final List<Vec3> points;

  /// The line along its middle: [points] half its thickness outward.
  late final List<Vec3> middle = [
    for (var i = 0; i < points.length; i++)
      () {
        final a = points[i > 0 ? i - 1 : i];
        final b = points[i + 1 < points.length ? i + 1 : i];
        final d = Vec3(b.x - a.x, 0, b.z - a.z).normalized(Vec3.unitZ);
        final out = left ? thickness / 2 : -thickness / 2;
        return points[i] + Vec3(d.z, 0, -d.x) * out;
      }(),
  ];
}

/// A bridge of a street: a deck on piers.
class RoadBridge {
  RoadBridge._(this.raw)
    : id = raw['id']! as String,
      from = (raw['from']! as num).toDouble(),
      to = (raw['to']! as num).toDouble(),
      deckLowest = ((raw['deck']! as Json)['lowest']! as num).toDouble(),
      deckHighest = ((raw['deck']! as Json)['highest']! as num).toDouble(),
      deckDepth = ((raw['deck']! as Json)['depth'] as num?)?.toDouble() ?? 0.6,
      parapet = ((raw['deck']! as Json)['parapet']! as num).toDouble(),
      parapets = [
        for (final e in (raw['parapets'] as List?) ?? const [])
          RoadParapet._(e as Json),
      ];

  final Json raw;
  final String id;

  /// Where it runs along its street, metres.
  final double from, to;

  /// Its road's height, how thick the deck is under it, and its
  /// parapets' height over it.
  final double deckLowest, deckHighest, deckDepth, parapet;

  /// Its walls: one a side, or more where a slip road joins it on the
  /// deck (there is none across the mouth).
  final List<RoadParapet> parapets;

  /// The streets it crosses over: each `{street, s, clearance}`.
  List<Json> get over => ((raw['over'] as List?) ?? const []).cast();
}

class Road {
  Road._(this.raw)
    : id = raw['id']! as String,
      rightHand = raw['drive'] != 'left',
      speedClass = (raw['speedClass'] as String?) ?? '',
      speedKmh = (raw['speedKmh']! as num).toDouble(),
      laneWidth = (raw['laneWidth']! as num).toDouble(),
      width = (raw['width']! as num).toDouble(),
      length = (raw['length']! as num).toDouble(),
      loop = raw['loop'] == true,
      centreLine = _points(
        (raw['centreLine'] as Json?)?['points'],
        'centre line',
      ),
      centreS = _doubles((raw['centreLine'] as Json?)?['s']),
      ends = [
        for (final e in (raw['ends'] as List?) ?? const [])
          RoadEnd._(e as Json),
      ],
      rails = [
        for (final e in (raw['rails'] as List?) ?? const [])
          RoadRail._(e as Json),
      ],
      bridges = [
        for (final e in (raw['bridges'] as List?) ?? const [])
          RoadBridge._(e as Json),
      ],
      faces = [
        for (final e in (raw['faces'] as List?) ?? const [])
          RoadFace._(e as Json),
      ] {
    lanes = [
      for (final l in (raw['lanes'] as List?) ?? const [])
        Lane._(l as Json, this),
    ];
  }

  /// The export's whole entry for this street.
  final Json raw;
  final String id;

  /// Traffic keeps to the right (else the left).
  final bool rightHand;

  /// `residential`, `town`, `main`, `highway`, and its limit.
  final String speedClass;
  final double speedKmh;

  /// Each lane's width, the road's at its start, its length along its
  /// middle line.
  final double laneWidth, width, length;

  /// A ring (a roundabout): it ends where it starts.
  final bool loop;

  /// Its middle line every 2 m and how far along each point is.
  final List<Vec3> centreLine;
  final List<double> centreS;

  late final List<Lane> lanes;
  final List<RoadEnd> ends;
  final List<RoadRail> rails;
  final List<RoadBridge> bridges;

  /// The cut rock and concrete beside it where it lies in a hillside.
  final List<RoadFace> faces;

  /// A slip road of another street: `{street, at, side, kind}`.
  Json? get slip => raw['slip'] as Json?;

  /// The streets ending on it: each `{street, end, s}`.
  List<Json> get joined => ((raw['joined'] as List?) ?? const []).cast();

  /// What does not work well on it, for a game's own drivers: each `{kind,
  /// from, to, note}`.
  List<Json> get marks => ((raw['marks'] as List?) ?? const []).cast();
}

/// The roads in a .glb's file [extras].
List<Road> readRoads(Json extras) => [
  for (final r in (extras['roads'] as List?) ?? const []) Road._(r as Json),
];
