// Curves drawn by hand: up to sixteen points that a connection follows
// while a note sounds.
import 'dart:typed_data';

import 'params.dart';
import 'pattern.dart';

int _at(String id) => params.indexWhere((p) => p.id == id);

/// Where each of the points is, 0 to 1, from how [wide] the ways between
/// them are.
List<double> drawnPlaces(List<double> wide) {
  final sum = wide.fold(0.0, (a, b) => a + b);
  var at = 0.0;
  return [
    0,
    for (final (i, w) in wide.indexed) i == wide.length - 1 ? 1 : at += w / sum,
  ];
}

/// How wide the ways between points at these [places] are; the widest is 1.
List<double> drawnWidths(List<double> places) {
  final all = [
    for (var i = 1; i < places.length; i++) places[i] - places[i - 1],
  ];
  final top = all.fold(1e-9, (double a, b) => a > b ? a : b);
  return [for (final w in all) (w / top).clamp(0.01, 1.0)];
}

/// One curve as a note goes along it.
class Drawn {
  Drawn(int n)
    : _time = _at('draw$n.time'),
      _bars = _at('draw$n.bars'),
      _points = _at('draw$n.points'),
      _line = _at('draw$n.line'),
      _play = _at('draw$n.play'),
      _stay = _at('draw$n.stay'),
      _high = _at('draw$n.point1'),
      _wide = _at('draw$n.wide1');

  final int _time, _bars, _points, _line, _play, _stay, _high, _wide;

  /// How far along it is: 0 to 1, or to 2 on the way back.
  double _along = 0;
  bool _held = true;

  void start() {
    _along = 0;
    _held = true;
  }

  void letGo() => _held = false;

  void take(Drawn d) {
    _along = d._along;
    _held = d._held;
  }

  /// Where it is now, then [dt] seconds on.
  double next(Float64List s, double dt, Beat beat) {
    final v = value(s);
    final bars = s[_bars];
    final step = dt / (bars < 0.5 ? s[_time] : bars.round() * 4 / beat.hz);
    final was = _along;
    _along += step;
    switch (drawnPlays[s[_play].round()]) {
      case 'once':
        if (_along > 1) _along = 1;
      case 'hold':
        final stay = _place(s, s[_stay].round() - 1);
        if (_held && was <= stay && _along > stay) _along = stay;
        if (_along > 1) _along = 1;
      case 'round':
        _along %= 1;
      default:
        _along %= 2;
    }
    return v;
  }

  /// Where point [i] is.
  double _place(Float64List s, int i) {
    final n = s[_points].round() - 1;
    if (i >= n) return 1;
    var sum = 0.0, at = 0.0;
    for (var k = 0; k < n; k++) {
      if (k < i) at += s[_wide + k];
      sum += s[_wide + k];
    }
    return at / sum;
  }

  double value(Float64List s) {
    final n = s[_points].round() - 1;
    var sum = 0.0;
    for (var k = 0; k < n; k++) {
      sum += s[_wide + k];
    }
    var x = (_along > 1 ? 2 - _along : _along) * sum, i = 0;
    while (i < n - 1 && x >= s[_wide + i]) {
      x -= s[_wide + i++];
    }
    final t = (x / s[_wide + i]).clamp(0.0, 1.0);
    final a = s[_high + i], b = s[_high + i + 1];
    return switch (drawnLines[s[_line].round()]) {
      'steps' => t < 1 ? a : b,
      'smooth' => a + (b - a) * t * t * (3 - 2 * t),
      _ => a + (b - a) * t,
    };
  }
}
