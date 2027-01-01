// The recording in grains: tiny overlapping pieces, each from its own
// place and at its own pitch. Held still it goes on for ever from one
// moment; scattered it is a cloud, a crowd or a swarm.
import 'dart:math' as math;
import 'dart:typed_data';

import 'motion.dart';
import 'params.dart';
import 'recording.dart';
import 'synth.dart';

class GrainSource extends Source {
  static final _level = Settings.at('grain.level');
  static final _place = Settings.at('grain.place');
  static final _travel = Settings.at('grain.travel');
  static final _size = Settings.at('grain.size');
  static final _many = Settings.at('grain.many');
  static final _spray = Settings.at('grain.spray');
  static final _loose = Settings.at('grain.loose');
  static final _scatter = Settings.at('grain.scatter');
  static final _notes = Settings.at('grain.notes');
  static final _back = Settings.at('grain.back');
  static final _soft = Settings.at('grain.soft');
  static final _wide = Settings.at('grain.wide');
  static final _semis = Settings.at('grain.semis');
  static final _keys = Settings.at('grain.keys');
  static final _root = Settings.at('rec.root');

  /// The most that sound at once in a voice.
  static const most = 40;

  /// What a grain may be tuned to, by [grainNotes].
  static const _steps = [
    <int>[],
    [0, 12, -12],
    [0, 7, 12, -5, -12],
    [0, 4, 7, 12, 16, -5, -12],
    [0, 3, 7, 12, 15, -5, -12],
    [0, 2, 4, 7, 9, 12, 14, -3, -5, -8, -12],
  ];

  Dice _dice = Dice(1);
  Recording? _of;

  // Each grain: where it is, which way it goes, how fast beside the rest,
  // how far through it is, how much of itself a sample is, and its sides.
  final _at = Float64List(most), _way = Float64List(most);
  final _tune = Float64List(most);
  final _done = Float64List(most), _by = Float64List(most);
  final _l = Float64List(most), _r = Float64List(most);
  final _edge = Float64List(most), _layer = Int32List(most);
  final _on = List<bool>.filled(most, false);

  /// How far the travelling has come, and how long until the next grain.
  double _gone = 0, _wait = 0, _loud = 0, _fast = 0;

  @override
  void start(Voice v) {
    _dice = Dice(v.order * 193 + v.note + 170003);
    _of = v.recording?.pick(v.note, v.touch);
    _on.fillRange(0, most, false);
    _gone = _wait = _fast = 0;
    _loud = -1;
  }

  @override
  bool wide(Voice v) {
    final rec = v.recording;
    return rec != null && v.now[_level] > 0 && (rec.stereo || v.now[_wide] > 0);
  }

  /// Where the playing begins and ends in the recording as it was made
  /// ready.
  static (int, int) _whole(Recording rec) =>
      (rec.start, math.max(rec.end, rec.start + 1));

  void _begin(Voice v, Recording rec, double speed) {
    var i = 0;
    while (i < most && _on[i]) {
      i++;
    }
    if (i == most) return;
    final s = v.now;
    final (from, to) = _whole(rec);
    final long = to - from;
    // A grain is never longer than there is recording for it.
    var tune = s[_scatter] * _dice.both();
    final steps = _steps[s[_notes].round()];
    if (steps.isNotEmpty) tune += steps[_dice.next() % steps.length];
    final ratio = math.pow(2, tune / 12).toDouble();
    final rate = speed * ratio;
    final size = math.min(s[_size] * v.rate, long / rate);
    final span = size * rate;
    var p = s[_place] + _gone + s[_spray] * _dice.both();
    // Past the end it goes on from the beginning.
    if (p < 0 || p > 1) p -= p.floorToDouble();
    final back = _dice.unit() < s[_back];
    final at = from + p * math.max(0, long - span);
    _on[i] = true;
    _at[i] = back ? at + span : at;
    _way[i] = back ? -1 : 1;
    _tune[i] = ratio;
    _done[i] = 0;
    _by[i] = 1 / math.max(size, 16);
    _edge[i] = math.max(0.04, 0.5 * s[_soft]);
    // Played high, it is read from the copy with nothing left to fold down.
    _layer[i] = rate <= 1.5
        ? 0
        : math.min(
            rec.levels.length - 1,
            (math.log(rate / 1.5) / math.ln2).ceil(),
          );
    final side = s[_wide] * _dice.both();
    _l[i] = math.sqrt(1 - side);
    _r[i] = math.sqrt(1 + side);
  }

  @override
  void add(Voice v, Float64List l, Float64List r) {
    final s = v.now, rec = _of, level = s[_level];
    if (rec == null || v.recording == null || (level <= 0 && _loud <= 0)) {
      return;
    }
    const n = Voice.block;
    final zone = rec.zone;
    final keys = zone?.follows ?? true ? s[_keys] : 0.0;
    final semis =
        (v.key - (zone?.root ?? s[_root])) * keys +
        v.moved * (1 - keys) +
        s[_semis];
    final speed = math
        .min(rec.rate / v.rate * math.pow(2, semis / 12), 16.0)
        .toDouble();
    var fast = _fast == 0 ? speed : _fast;
    final df = (speed - fast) / n;
    _fast = speed;

    final many = s[_many];
    // Grains that overlap add up as noise does, not as one sound.
    final loud = level * 1.6 / math.sqrt(math.max(1, many * 0.6));
    var g = _loud < 0 ? loud : _loud;
    final dg = (loud - g) / n;
    _loud = loud;

    final (from, to) = _whole(rec);
    _gone += s[_travel] * n * rec.rate / v.rate / (to - from);
    _gone -= _gone.floorToDouble();
    _wait -= n;
    var turns = 0;
    while (_wait <= 0 && turns++ < 8) {
      _begin(v, rec, speed);
      _wait += s[_size] * v.rate / many * (1 + 0.95 * s[_loose] * _dice.both());
    }
    if (_wait < 0) _wait = 0;

    final stereo = !identical(l, r);
    for (var i = 0; i < most; i++) {
      if (!_on[i]) continue;
      final k = _layer[i], small = 1 / (1 << k);
      final data = rec.levels[k];
      final a = data[0], b = data.length > 1 ? data[1] : a;
      final last = a.length - 3;
      final by = _by[i], edge = _edge[i];
      var at = _at[i], done = _done[i];
      final sl = stereo ? _l[i] : 1.0, sr = _r[i];
      var f = fast, h = g;
      final step = _way[i] * _tune[i];
      for (var j = 0; j < n; j++) {
        f += df;
        h += dg;
        if (done >= 1) break;
        final near = done < 0.5 ? done : 1 - done;
        var w = 1.0;
        if (near < edge) {
          final u = near / edge;
          w = u * u * (3 - 2 * u);
        }
        final x = at * small, q = x.floor();
        if (q > 0 && q < last) {
          final t = x - q;
          l[j] += _between(a, q, t) * w * h * sl;
          if (stereo) r[j] += _between(b, q, t) * w * h * sr;
        }
        at += f * step;
        done += by;
      }
      _at[i] = at;
      _done[i] = done;
      if (done >= 1) _on[i] = false;
    }
  }

  static double _between(List<double> x, int i, double t) {
    final a = x[i - 1], b = x[i], c = x[i + 1], d = x[i + 2];
    final m = 0.5 * (c - a);
    final q = a - 2.5 * b + 2 * c - 0.5 * d;
    final u = 0.5 * (d - a) + 1.5 * (b - c);
    return ((u * t + q) * t + m) * t + b;
  }
}
