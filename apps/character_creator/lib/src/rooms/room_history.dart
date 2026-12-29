/// The Room Creator's steps to undo and redo, kept small: a world's
/// terrain is tens of megabytes, so a step that changed one keeps only
/// the part of it that differs.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:room_kit/room_kit.dart';

import '../saved_library.dart' show SaveSlot;

/// What one terrain has that another of the same size and grounds has
/// not: the box of points in which they differ, as the one has them.
class TerrainPatch {
  TerrainPatch._(this.i0, this.j0, this.i1, this.j1, this.heights, this.paint);

  /// The points it covers (from, up to but not with).
  final int i0, j0, i1, j1;
  final Float32List heights;

  /// Its weights, a whole box for each ground in turn.
  final Uint8List paint;

  /// [has], as it differs from [other] (null: they are not alike enough:
  /// another size, other grounds).
  static TerrainPatch? between(RoomTerrain has, RoomTerrain other) {
    final nx = has.nx, nz = has.nz, n = nx * nz;
    if (nx != other.nx || nz != other.nz) return null;
    if (has.grounds.length != other.grounds.length) return null;
    for (var g = 0; g < has.grounds.length; g++) {
      if (has.grounds[g] != other.grounds[g]) return null;
    }
    var i0 = nx, j0 = nz, i1 = 0, j1 = 0;
    void point(int p) {
      final i = p % nx, j = p ~/ nx;
      i0 = math.min(i0, i);
      j0 = math.min(j0, j);
      i1 = math.max(i1, i + 1);
      j1 = math.max(j1, j + 1);
    }

    final a = has.heights, b = other.heights;
    if (!identical(a, b)) {
      for (var p = 0; p < n; p++) {
        if (a[p] != b[p]) point(p);
      }
    }
    final u = has.paint, v = other.paint;
    if (!identical(u, v)) {
      for (var p = 0; p < u.length; p++) {
        if (u[p] != v[p]) point(p % n);
      }
    }
    if (i1 == 0) {
      return TerrainPatch._(0, 0, 0, 0, Float32List(0), Uint8List(0));
    }
    final w = i1 - i0, h = j1 - j0;
    final heights = Float32List(w * h);
    final paint = Uint8List(w * h * has.grounds.length);
    for (var j = 0; j < h; j++) {
      final from = (j0 + j) * nx + i0;
      heights.setRange(j * w, j * w + w, a, from);
      for (var g = 0; g < has.grounds.length; g++) {
        final to = g * w * h + j * w;
        paint.setRange(to, to + w, u, g * n + from);
      }
    }
    return TerrainPatch._(i0, j0, i1, j1, heights, paint);
  }

  /// [other] with this part of it as the one had it.
  RoomTerrain on(RoomTerrain other) {
    final w = i1 - i0, h = j1 - j0;
    if (w == 0) return other;
    final nx = other.nx, n = nx * other.nz;
    final hs = Float32List.fromList(other.heights);
    final ps = Uint8List.fromList(other.paint);
    for (var j = 0; j < h; j++) {
      final to = (j0 + j) * nx + i0;
      hs.setRange(to, to + w, heights, j * w);
      for (var g = 0; g < other.grounds.length; g++) {
        ps.setRange(g * n + to, g * n + to + w, paint, g * w * h + j * w);
      }
    }
    return RoomTerrain(
      nx: nx,
      nz: other.nz,
      heights: hs,
      grounds: other.grounds,
      paint: ps,
    );
  }

  /// About how many bytes it holds.
  int get bytes => heights.length * 4 + paint.length;
}

/// One design to go back (or forward) to, and where it was saved.
class _Step {
  _Step(this.design, this.slot);
  RoomDesign design;
  final SaveSlot slot;
  TerrainPatch? patch;

  /// About how much memory it holds that no other step does.
  int bytes = 0;

  /// Kept as how it differs from [next], the design it was left for.
  void pack(RoomDesign next) {
    final t = design.terrain, o = next.terrain;
    if (t == null || !RoomTerrain.isBig(t.nx, t.nz)) return;
    // (The same terrain: shared, it costs nothing.)
    if (o != null &&
        identical(t.heights, o.heights) &&
        identical(t.paint, o.paint)) {
      return;
    }
    patch = o == null ? null : TerrainPatch.between(t, o);
    if (patch case final p?) {
      design = design.copyWith(terrain: () => null);
      bytes = p.bytes;
    } else {
      bytes = t.heights.length * 4 + t.paint.length;
    }
  }

  RoomDesign from(RoomDesign next) => patch == null
      ? design
      : design.copyWith(terrain: () => patch!.on(next.terrain!));
}

/// Steps, the last one first to come back: at most [most] of them, and
/// the oldest let go where they hold more than [room] bytes together.
/// Each is kept by how it differs from the one after it; the last stays
/// whole, since the design after it may still be changing (a stroke).
class RoomSteps {
  RoomSteps(this.most, {this.room = 200 << 20});
  final int most, room;
  final _steps = <_Step>[];

  bool get isEmpty => _steps.isEmpty;
  bool get isNotEmpty => _steps.isNotEmpty;
  int get length => _steps.length;

  /// About how much memory the steps hold.
  int get bytes => _steps.fold(0, (a, s) => a + s.bytes);

  /// Puts [design] away, the one on show until now.
  void add(RoomDesign design, SaveSlot slot) {
    if (_steps.isNotEmpty) _steps.last.pack(design);
    _steps.add(_Step(design, slot));
    var held = bytes;
    while (_steps.length > most || (held > room && _steps.length > 1)) {
      held -= _steps.removeAt(0).bytes;
    }
  }

  /// The last one put away, [now] the design on show.
  (RoomDesign, SaveSlot) takeLast(RoomDesign now) {
    final s = _steps.removeLast();
    return (s.from(now), s.slot);
  }

  void clear() => _steps.clear();
}
