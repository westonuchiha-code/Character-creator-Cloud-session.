// A race's road as its design lays it: a street of the kit's (asphalt), or
// the Track kit's track and its run-off (a dirt one). Metres along it, the
// area's own places.
library;

import 'package:room_kit/room_kit.dart';

class Way {
  Way._(this._d, this._lines);

  factory Way.of(RoomDesign d) => Way._(d, [
    if (d.streets.isEmpty)
      for (final l in trackLinesOf(d))
        if (l.track.id == run || l.track.id == runOff) l,
  ]);

  /// The dirt road's own track, and the one it runs out on.
  static const run = 'run', runOff = 'runOff';

  final RoomDesign _d;
  final List<TrackLine> _lines;

  bool get dirt => _lines.isNotEmpty;

  double get length =>
      dirt ? _lines.fold(0, (s, l) => s + l.length) : streetNetOf(_d).length(0);

  bool get loop => !dirt && streetNetOf(_d).loop(0);

  TrackSample _at(double s) {
    var k = s.clamp(0.0, length);
    for (final l in _lines) {
      if (k <= l.length || l == _lines.last) return l.sampleAt(k);
      k -= l.length;
    }
    throw StateError('no track');
  }

  /// Its middle [s] metres along it and the way it runs there.
  (double, double, double, double) frameAt(double s) {
    if (!dirt) return streetNetOf(_d).frameAt(0, s);
    final q = _at(s);
    return (q.x, q.z, q.fx, q.fz);
  }

  /// How high its middle is.
  double y(double s) =>
      dirt ? _at(s).y(0) : gradeNetOf(_d).lines.first.surface(s);

  /// How much higher it is [o] metres right of its middle.
  double tilt(double s, double o) {
    if (!dirt) return streetNetOf(_d).tilt(0, s, o);
    final q = _at(s);
    return q.y(o) - q.y(0);
  }

  /// Whether it is over a jump's gap there: only the land under it.
  bool gap(double s) => dirt && _at(s).gap;
}
