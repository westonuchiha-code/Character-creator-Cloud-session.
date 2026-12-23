/// An area's race tracks as its export gives them (EXPORTS.md, Track
/// kit: the .glb's `extras.tracks`), typed for what drives on them.
/// Points are in the area's own space; [raw] keeps the export's whole
/// entry.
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

/// A place on a track with a way to face: a grid slot, a respawn.
class TrackSpot {
  TrackSpot._(Json raw)
    : s = (raw['s']! as num).toDouble(),
      position = _point(raw['position'], 'track spot'),
      forward = _point(raw['forward'], 'track spot forward'),
      yawDegrees = (raw['yaw']! as num).toDouble();

  /// Metres along the track from the start line.
  final double s;
  final Vec3 position, forward;
  final double yawDegrees;
}

/// A line across the track: the start, the finish, a checkpoint.
class TrackLine {
  TrackLine._(Json raw)
    : s = (raw['s']! as num).toDouble(),
      centre = _point(raw['centre'], 'track line'),
      left = _point(raw['left'], 'track line left'),
      right = _point(raw['right'], 'track line right'),
      forward = _point(raw['forward'], 'track line forward');

  final double s;
  final Vec3 centre, left, right, forward;
}

/// A run of one barrier along one side.
class TrackBarrier {
  TrackBarrier._(Json raw)
    : left = raw['side'] == 'left',
      style = raw['style']! as String,
      solid = raw['solid'] == true,
      height = (raw['height']! as num).toDouble(),
      thickness = (raw['thickness']! as num).toDouble(),
      points = _points(raw['points'], 'barrier points');

  final bool left;

  /// `guardrail`, `concrete`, `tyres`, `fence`, `posts`.
  final String style;

  /// A car stops on it (marker posts are driven through).
  final bool solid;
  final double height, thickness;

  /// Along its foot, the barrier's middle.
  final List<Vec3> points;
}

/// A ramp or a jump of the track.
class TrackRamp {
  TrackRamp._(this.raw)
    : jump = raw['kind'] == 'jump',
      from = (raw['from']! as num).toDouble(),
      to = (raw['to']! as num).toDouble();

  final Json raw;

  /// A jump (a kicker, a gap, a landing); else a ramp up or down.
  final bool jump;

  /// Where it runs along the track, metres.
  final double from, to;

  /// A jump's gap: where there is no surface, metres along the track.
  (double, double)? get gap {
    final g = raw['gap'];
    return g is List
        ? ((g[0] as num).toDouble(), (g[1] as num).toDouble())
        : null;
  }

  /// A jump's lip (the kicker's top), if it is one.
  Vec3? get lip => raw['lip'] == null ? null : _point(raw['lip'], 'lip');
}

class Track {
  Track._(this.raw)
    : id = raw['id']! as String,
      closed = raw['closed'] == true,
      laps = (raw['laps']! as num).toInt(),
      length = (raw['length']! as num).toDouble(),
      width = (raw['width']! as num).toDouble(),
      start = TrackLine._(raw['start']! as Json),
      finish = TrackLine._(raw['finish']! as Json),
      grid = [
        for (final g in (raw['grid'] as List?) ?? const [])
          TrackSpot._(g as Json),
      ],
      checkpoints = [
        for (final c in (raw['checkpoints'] as List?) ?? const [])
          TrackLine._(c as Json),
      ],
      centreLine = _points(
        (raw['centreLine'] as Json?)?['points'],
        'track centre line',
      ),
      racingLine = _points(
        (raw['racingLine'] as Json?)?['points'],
        'racing line',
      ),
      respawns = [
        for (final r in (raw['respawns'] as List?) ?? const [])
          TrackSpot._(r as Json),
      ],
      ramps = [
        for (final r in (raw['rampZones'] as List?) ?? const [])
          TrackRamp._(r as Json),
      ],
      barriers = [
        for (final b in (raw['barriers'] as List?) ?? const [])
          TrackBarrier._(b as Json),
      ];

  /// The export's whole entry for this track.
  final Json raw;
  final String id;

  /// A loop raced in laps (else a stage from a start to a finish).
  final bool closed;
  final int laps;

  /// Metres round, and its width at the start.
  final double length, width;
  final TrackLine start, finish;

  /// The start grid, slot 0 at the front.
  final List<TrackSpot> grid;

  /// In race order; index 0 is the start line.
  final List<TrackLine> checkpoints;

  /// The middle line every 2 m, and a driving line for computer drivers.
  final List<Vec3> centreLine, racingLine;

  /// Where a car that left the track goes back: every 12 m on the
  /// middle line, never on a jump.
  final List<TrackSpot> respawns;
  final List<TrackRamp> ramps;
  final List<TrackBarrier> barriers;

  /// The boost pads' stretches: each `{piece, node, from, to, left,
  /// right, forward}`.
  List<Json> get boostZones =>
      ((raw['boostZones'] as List?) ?? const []).cast();

  /// Each piece as laid: `{index, from, to, kind, bankLaid, ...}`.
  List<Json> get pieces => ((raw['pieces'] as List?) ?? const []).cast();
}

/// The tracks in a .glb's file [extras].
List<Track> readTracks(Json extras) => [
  for (final t in (extras['tracks'] as List?) ?? const []) Track._(t as Json),
];
