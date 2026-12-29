/// What is near a point, looked up by the square of ground it is on, so
/// an area's streets, buildings, waters and the rest are asked about only
/// where they are, however many it holds. Every list comes back in the
/// order things were given in, so what is worked out from it is what the
/// whole list would give.
library;

import 'dart:math' as math;

/// A box on the ground (room space metres): x0, z0, x1, z1.
typedef GroundBox = (double, double, double, double);

/// One that is everywhere.
const GroundBox endlessBox = (
  double.negativeInfinity,
  double.negativeInfinity,
  double.infinity,
  double.infinity,
);

/// The first of [n] things [test] holds for ([n]: none), when it holds
/// for every one after the first it holds for.
int firstWhere(int n, bool Function(int i) test) {
  var lo = 0, hi = n;
  while (lo < hi) {
    final m = (lo + hi) >> 1;
    if (test(m)) {
      hi = m;
    } else {
      lo = m + 1;
    }
  }
  return lo;
}

/// Boxes filed by the squares ([cell] metres) they reach over. An endless
/// box is near everywhere.
class BoxGrid {
  BoxGrid(List<GroundBox> boxes, {this.cell = 16}) : _count = boxes.length {
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    bool endless(GroundBox b) =>
        !b.$1.isFinite || !b.$2.isFinite || !b.$3.isFinite || !b.$4.isFinite;
    for (final b in boxes) {
      if (endless(b)) continue;
      x0 = math.min(x0, b.$1);
      z0 = math.min(z0, b.$2);
      x1 = math.max(x1, b.$3);
      z1 = math.max(z1, b.$4);
    }
    if (x0 <= x1) {
      _i0 = (x0 / cell).floor();
      _j0 = (z0 / cell).floor();
      _nx = (x1 / cell).floor() - _i0 + 1;
      _nz = (z1 / cell).floor() - _j0 + 1;
    }
    _squares = List.filled(_nx * _nz, null);
    for (var k = 0; k < boxes.length; k++) {
      final b = boxes[k];
      if (endless(b)) {
        for (var s = 0; s < _squares.length; s++) {
          (_squares[s] ??= [..._everywhere]).add(k);
        }
        _everywhere.add(k);
        continue;
      }
      final i1 = (b.$3 / cell).floor() - _i0, j1 = (b.$4 / cell).floor() - _j0;
      for (var j = (b.$2 / cell).floor() - _j0; j <= j1; j++) {
        for (var i = (b.$1 / cell).floor() - _i0; i <= i1; i++) {
          (_squares[j * _nx + i] ??= [..._everywhere]).add(k);
        }
      }
    }
  }

  final double cell;
  final int _count;
  int _i0 = 0, _j0 = 0, _nx = 0, _nz = 0;
  late final List<List<int>?> _squares;
  final _everywhere = <int>[];

  /// The boxes (their places in the list, lowest first) that reach over
  /// the square ([x], [z]) is on: every one it is inside, and some near.
  List<int> at(double x, double z) {
    final i = (x / cell).floor() - _i0, j = (z / cell).floor() - _j0;
    if (i < 0 || j < 0 || i >= _nx || j >= _nz) return _everywhere;
    return _squares[j * _nx + i] ?? _everywhere;
  }

  /// The boxes that reach over [box]'s squares, lowest first.
  List<int> over(GroundBox box) {
    if (!box.$1.isFinite || !box.$2.isFinite) {
      return [for (var k = 0; k < _count; k++) k];
    }
    final out = <int>{..._everywhere};
    final i0 = math.max(0, (box.$1 / cell).floor() - _i0);
    final j0 = math.max(0, (box.$2 / cell).floor() - _j0);
    final i1 = math.min(_nx - 1, (box.$3 / cell).floor() - _i0);
    final j1 = math.min(_nz - 1, (box.$4 / cell).floor() - _j0);
    for (var j = j0; j <= j1; j++) {
      for (var i = i0; i <= i1; i++) {
        if (_squares[j * _nx + i] case final s?) out.addAll(s);
      }
    }
    return out.toList()..sort();
  }
}

/// A line near a square, and which of its stretches are.
typedef NearLine = ({int line, List<int> stretches});

/// Lines made of stretches (streets, paths, rivers) filed by square: at a
/// point, every stretch that can be within its reach of it, line by line
/// in order.
class LineGrid {
  /// [lines]: for each line, how many stretches it has. Stretch `k` of
  /// line `i` is filed in every square within [reach] (i, k) metres of it
  /// (endless: everywhere), by its [box] and how far a point is from it
  /// ([distance]). In the lists stretch `k` is `k` + [first].
  LineGrid(
    List<int> lines, {
    required this.cell,
    int first = 0,
    required double Function(int i, int k) reach,
    required GroundBox Function(int i, int k) box,
    required double Function(int i, int k, double x, double z) distance,
  }) {
    var x0 = double.infinity, z0 = double.infinity;
    var x1 = -double.infinity, z1 = -double.infinity;
    final reaches = [
      for (var i = 0; i < lines.length; i++)
        [for (var k = 0; k < lines[i]; k++) reach(i, k)],
    ];
    for (var i = 0; i < lines.length; i++) {
      for (var k = 0; k < lines[i]; k++) {
        final r = reaches[i][k];
        if (!r.isFinite) continue;
        final (ax, az, bx, bz) = box(i, k);
        x0 = math.min(x0, ax - r);
        z0 = math.min(z0, az - r);
        x1 = math.max(x1, bx + r);
        z1 = math.max(z1, bz + r);
      }
    }
    if (x0 <= x1) {
      _i0 = (x0 / cell).floor();
      _j0 = (z0 / cell).floor();
      _nx = (x1 / cell).floor() - _i0 + 1;
      _nz = (z1 / cell).floor() - _j0 + 1;
    }
    _squares = List.filled(_nx * _nz, null);
    // (How far a square's corner is from its middle.)
    final half = cell * math.sqrt1_2 + 1e-6;
    void add(List<NearLine> to, int i, int k) {
      if (to.isEmpty || to.last.line != i) to.add((line: i, stretches: []));
      to.last.stretches.add(k + first);
    }

    List<NearLine> copy() => [
      for (final n in _everywhere) (line: n.line, stretches: [...n.stretches]),
    ];
    for (var i = 0; i < lines.length; i++) {
      for (var k = 0; k < lines[i]; k++) {
        final r = reaches[i][k];
        if (!r.isFinite) {
          for (var s = 0; s < _squares.length; s++) {
            add(_squares[s] ??= copy(), i, k);
          }
          add(_everywhere, i, k);
          continue;
        }
        final (ax, az, bx, bz) = box(i, k);
        final i1 = ((bx + r) / cell).floor(), j1 = ((bz + r) / cell).floor();
        for (var j = ((az - r) / cell).floor(); j <= j1; j++) {
          for (var c = ((ax - r) / cell).floor(); c <= i1; c++) {
            final mx = (c + 0.5) * cell, mz = (j + 0.5) * cell;
            if (distance(i, k, mx, mz) > r + half) continue;
            add(_squares[(j - _j0) * _nx + c - _i0] ??= copy(), i, k);
          }
        }
      }
    }
  }

  final double cell;
  int _i0 = 0, _j0 = 0, _nx = 0, _nz = 0;
  late final List<List<NearLine>?> _squares;
  final _everywhere = <NearLine>[];

  /// The lines near the square ([x], [z]) is on.
  List<NearLine> at(double x, double z) {
    final i = (x / cell).floor() - _i0, j = (z / cell).floor() - _j0;
    if (i < 0 || j < 0 || i >= _nx || j >= _nz) return _everywhere;
    return _squares[j * _nx + i] ?? _everywhere;
  }
}
