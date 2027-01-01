/// The lap timer: the clock starts when the car first crosses the start
/// line, and a lap counts when it crosses it again having been all the
/// way round (past every quarter of the lap, in order), so backing over
/// the line and forward again counts nothing.
///
/// On an open road ([LapTimer.open]) it times runs from the start line to
/// the finish: the clock starts at the start line, crossed the right way,
/// and stops at the finish; going back behind the start line (backing over
/// it, or put back there) clears it for another run.
library;

class LapTimer {
  LapTimer(this.length, {this.sectors = 4, this.near = 40, this.open = false});

  /// A road with a start and a finish, not a loop: [update] is given the
  /// metres from the start line, less than 0 before it and more than
  /// [length] past the finish.
  final bool open;

  /// One lap, metres.
  final double length;

  /// How many parts of the lap must be passed, in order, for a lap.
  final int sectors;

  /// How close to the line (metres, either side) a crossing is looked
  /// for.
  final double near;

  /// Whether the clock has started (the line was crossed once).
  bool get running => _running;
  bool _running = false;

  /// Seconds on the lap being driven.
  double get current => _current;
  double _current = 0;

  /// The best lap and the last lap (seconds; null: none yet).
  double? get best => _best;
  double? get last => _last;
  double? _best, _last;

  /// Laps finished.
  int get laps => _laps;
  int _laps = 0;

  double? _was;
  int _next = 1;

  /// Times the car has backed over the line (each undone by crossing it
  /// forward again).
  int _behind = 0;

  /// The car is [distance] metres along the lap now, [dt] seconds after
  /// the last update. True when this update finished a lap.
  bool update(double distance, double dt) {
    if (open) return _run(distance, dt);
    final was = _was;
    _was = distance;
    if (_running) _current += dt;
    if (was == null) return false;
    // Crossed the line forward: from just before it to just after it
    // (and backward the other way). Other jumps (cutting across the
    // grass to another part of the track) cross nothing.
    final forward = was > length - near && distance < near;
    final backward = was < near && distance > length - near;
    final part = (distance / length * sectors).floor().clamp(0, sectors - 1);
    if (backward) {
      // Back over the line: the next crossing forward only undoes it.
      _behind++;
      return false;
    }
    if (!forward) {
      // Into the next part of the lap (only forward, in order).
      if (_next < sectors && part == _next) _next++;
      return false;
    }
    if (_behind > 0) {
      _behind--;
      return false;
    }
    if (!_running) {
      _running = true;
      _current = 0;
      _next = 1;
      return false;
    }
    if (_next < sectors) {
      // Not all the way round (a short cut across the grass): no lap,
      // and the clock goes on.
      return false;
    }
    _last = _current;
    if (_best == null || _current < _best!) _best = _current;
    _laps++;
    _current = 0;
    _next = 1;
    return true;
  }

  bool _run(double distance, double dt) {
    final was = _was;
    _was = distance;
    if (distance < 0) {
      // Behind the start line: ready for a run.
      _running = false;
      _current = 0;
      _next = 1;
      return false;
    }
    if (!_running) {
      // (Only over the line itself: a car that joins halfway has no run.)
      if (was != null && was < 0 && was > -near && distance < near) {
        _running = true;
      }
      return false;
    }
    _current += dt;
    if (distance < length) {
      final part = (distance / length * sectors).floor();
      if (_next < sectors && part == _next) _next++;
      return false;
    }
    _running = false;
    // (Not all the way down, or thrown past the finish: no time.)
    if (_next < sectors || was == null || was < length - near) return false;
    _last = _current;
    if (_best == null || _current < _best!) _best = _current;
    _laps++;
    return true;
  }
}

/// Seconds as m:ss.cc ('-:--.--' for none).
String lapText(double? seconds) {
  if (seconds == null) return '-:--.--';
  final cs = (seconds * 100).floor();
  final m = cs ~/ 6000, s = cs ~/ 100 % 60, c = cs % 100;
  return '$m:${s.toString().padLeft(2, '0')}.${c.toString().padLeft(2, '0')}';
}
