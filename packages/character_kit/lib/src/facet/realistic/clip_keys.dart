// The keys of a move as a non-anime figure's .glb carries them: a joint's
// keys that the straight move between the ones round them gives back are
// left out, and the same keys are written once for the whole file. What
// plays is the move as it was baked.
import 'dart:convert' show base64;
import 'dart:math' as math;
import 'dart:typed_data';

import 'head_glb.dart' show RBin;

/// How far a key left out may be from what the keys round it give, by
/// quaternion part (about a thousandth of a degree) or metres (a
/// hundredth of a millimetre).
const clipKeyTolerance = 0.00001;

/// What a channel of its own times costs beside its keys, in bytes (two
/// accessors in the file's JSON): fewer saved than this, and all its keys
/// stay, on the clip's own times.
const _ownTimesCost = 200;

/// The keys of [v] ([w] numbers each, at [times]) that have to stay: from
/// one to the next, a player gives every key between them within
/// [clipKeyTolerance]. [turns]: quaternions, checked both ways a player
/// may go between two (even turning, or a straight line made whole again).
List<int> keptKeys(
  Float32List times,
  Float32List v,
  int w, {
  required bool turns,
}) {
  final n = times.length;
  if (n <= 2) return [for (var k = 0; k < n; k++) k];
  var still = true;
  for (var i = w; i < v.length && still; i++) {
    still = v[i] == v[i % w];
  }
  if (still) return [0, n - 1];
  final even = Float64List(w), line = Float64List(w);

  // Whether keys [a] and [b] give key [m] between them back.
  bool gives(int a, int b, int m) {
    final f = (times[m] - times[a]) / (times[b] - times[a]);
    if (!turns) {
      for (var i = 0; i < w; i++) {
        final got = v[a * w + i] + (v[b * w + i] - v[a * w + i]) * f;
        if ((got - v[m * w + i]).abs() > clipKeyTolerance) return false;
      }
      return true;
    }
    var dot = 0.0;
    for (var i = 0; i < 4; i++) {
      dot += v[a * 4 + i] * v[b * 4 + i];
    }
    final way = dot < 0 ? -1.0 : 1.0;
    final angle = math.acos(math.min(1.0, dot.abs())), s = math.sin(angle);
    final from = s < 1e-6 ? 1 - f : math.sin((1 - f) * angle) / s;
    final to = s < 1e-6 ? f : math.sin(f * angle) / s;
    var evenLong = 0.0, lineLong = 0.0;
    for (var i = 0; i < 4; i++) {
      final p = v[a * 4 + i], q = v[b * 4 + i] * way;
      even[i] = p * from + q * to;
      line[i] = p * (1 - f) + q * f;
      evenLong += even[i] * even[i];
      lineLong += line[i] * line[i];
    }
    evenLong = math.sqrt(evenLong);
    lineLong = math.sqrt(lineLong);
    var side = 0.0;
    for (var i = 0; i < 4; i++) {
      side += even[i] * v[m * 4 + i];
    }
    final as = side < 0 ? -1.0 : 1.0;
    for (var i = 0; i < 4; i++) {
      final want = v[m * 4 + i] * as;
      if ((even[i] / evenLong - want).abs() > clipKeyTolerance) return false;
      if ((line[i] / lineLong - want).abs() > clipKeyTolerance) return false;
    }
    return true;
  }

  final keep = <int>[0];
  var from = 0;
  for (var k = 2; k < n; k++) {
    var all = true;
    for (var m = k - 1; m > from && all; m--) {
      all = gives(from, k, m);
    }
    if (!all) {
      keep.add(k - 1);
      from = k - 1;
    }
  }
  return keep..add(n - 1);
}

/// Writes the moves' keys into a figure's buffers.
class ClipKeys {
  ClipKeys(this.bin, {this.everyKey = false});
  final RBin bin;

  /// Every key as it was baked (what the thinned file is checked against).
  final bool everyKey;

  final _seen = <String, int>{};
  final _bytes = BytesBuilder();
  final _open = <Map<String, Object?>>[];

  int _accessor(Float32List v, String type, int w, {bool bounds = false}) {
    final raw = Uint8List.sublistView(v);
    final key = '$type ${base64.encode(raw)}';
    if (_seen[key] case final had?) return had;
    final a = <String, Object?>{
      'byteOffset': _bytes.length,
      'componentType': 5126,
      'count': v.length ~/ w,
      'type': type,
      if (bounds) ...{
        'min': [v.first],
        'max': [v.last],
      },
    };
    _bytes.add(raw);
    _open.add(a);
    bin.accessors.add(a);
    return _seen[key] = bin.accessors.length - 1;
  }

  /// A sampler of [values] (`VEC3`, or `VEC4` for turns) at [times].
  Map<String, Object?> sampler(
    Float32List times,
    List<double> values,
    String type,
  ) {
    var t = times, v = Float32List.fromList(values);
    final w = type == 'VEC4' ? 4 : 3;
    if (!everyKey) {
      final keep = keptKeys(times, v, w, turns: type == 'VEC4');
      final less = (times.length * w - keep.length * (w + 1)) * 4;
      if (keep.length == 2 || less > _ownTimesCost) {
        final all = v;
        t = Float32List.fromList([for (final k in keep) times[k]]);
        v = Float32List.fromList([
          for (final k in keep) ...all.getRange(k * w, k * w + w),
        ]);
      }
    }
    return {
      'input': _accessor(t, 'SCALAR', 1, bounds: true),
      'output': _accessor(v, type, w),
      'interpolation': 'LINEAR',
    };
  }

  /// Puts the keys written since the last call in the file, as one piece.
  void end() {
    if (_open.isEmpty) return;
    final view = bin.keys(_bytes.takeBytes());
    for (final a in _open) {
      a['bufferView'] = view;
    }
    _open.clear();
  }
}
