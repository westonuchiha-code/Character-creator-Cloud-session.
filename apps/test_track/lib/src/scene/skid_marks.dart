/// The marks the tyres leave, laid as EXPORTS.md (Skid marks) says: the
/// ground's set of marks, the wheel's tread and what the wheel is doing
/// pick a piece of the export's picture, and pieces follow the wheel's
/// path, a start, middles and an end.
///
/// A fixed number of pieces is kept ([budget]); the oldest go. They are
/// held in runs of [_run] pieces: only the run being laid is sent to the
/// graphics card again (a few kilobytes of corners), never a picture.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../sim/car_body.dart';
import '../sim/vec.dart';

/// Pieces in one run.
const _run = 48;

class SkidMarks {
  /// From an area's `extras.skidMarks` ([info]) and its [pictures] by
  /// set. Without either, nothing is laid.
  SkidMarks(Json? info, Map<String, ui.Image> pictures, {this.budget = 1200}) {
    final sets = info?['sets'];
    if (info == null || sets is! Json) return;
    _long = (info['lengthPerTyreWidth'] as num?)?.toDouble() ?? 2;
    for (final e in sets.entries) {
      final picture = pictures[e.key];
      if (picture == null) continue;
      final s = e.value! as Json;
      final size = (s['size']! as List).cast<num>();
      _sets[e.key] = _MarkSet(
        s['rects']! as Json,
        size[0].toDouble(),
        size[1].toDouble(),
        (s['widthPerTyreWidth']! as num).toDouble(),
        ((s['marks'] as List?) ?? const []).cast<String>().toSet(),
        Surface(
          texture: picture,
          lit: false,
          doubleSided: true,
          // (Laid over the ground by the picture's own alpha.)
          clear: const Clear(tint: 0, cover: 1, edge: 0, shine: 0),
          name: 'skid ${e.key}',
        ),
      );
    }
  }

  /// The most pieces on the ground at once.
  final int budget;

  final Node root = Node(name: 'skid marks');
  final _sets = <String, _MarkSet>{};
  double _long = 2;
  final _runs = <_Run>[];
  final _open = <String, _Run>{};
  final _trails = <WheelState, _Trail>{};
  int _pieces = 0;

  /// Pieces on the ground now, how many of them are in the meshes drawn
  /// (all of them after [follow]), and laid in all.
  int get pieces => _pieces;
  int get drawn =>
      _runs.fold(0, (n, r) => n + (r.node.mesh?.triangleCount ?? 0) ~/ 2);
  int laid = 0;

  /// The kinds of mark laid so far (set and type), for tests.
  final laidKinds = <String>{};

  /// How hard a tyre must slide to begin a mark, and to keep it going.
  static const _begin = 0.22, _keep = 0.08;

  /// A turn marks the road only when it is a hard one: the tyre is past
  /// its grip, going this far off its own direction (the sideways share
  /// of its speed: 0.1 is about 6 degrees), and has been for this many
  /// metres. A flick of the wheel is over sooner.
  static const _hardTurn = 0.1, _hardTurnFor = 3.0;

  /// Wheels spun from a standstill mark the road up to this speed, m/s.
  /// Over it, a wheel that spins a little on the power (the light inside
  /// one in a bend) leaves nothing.
  static const _burnoutUnder = 4.0;

  /// The mark a wheel makes now: only a drift, a locked wheel, a
  /// burnout or a hard turn makes one.
  static String? _markOf(CarBody car, WheelState w, _Trail t) {
    final going = t.type != null;
    final here = w.contactPoint;
    final v = car.velocity.length;
    final past =
        w.slip == WheelSlip.sideways &&
        w.slipLat.abs() / math.max(v, 3) > _hardTurn;
    t.past = past ? t.past + (here - (t.was ?? here)).length : 0;
    t.was = here;
    if (w.slip == WheelSlip.none || w.slide <= (going ? _keep : _begin)) {
      return null;
    }
    switch (w.slip) {
      case WheelSlip.locked:
        return 'brake';
      case WheelSlip.spinning:
        return car.drifting || v < _burnoutUnder ? 'burnout' : null;
      case WheelSlip.sideways:
        return car.drifting || t.past > _hardTurnFor ? 'yaw' : null;
      case WheelSlip.none:
        return null;
    }
  }

  /// Lays what [car]'s wheels leave since the last call (once a frame).
  void follow(CarBody car) {
    for (final w in car.wheels) {
      _wheel(car, w, _trails[w] ??= _Trail());
    }
    for (final r in _open.values) {
      r.send();
    }
  }

  /// The wheels were lifted off (the car was put back): marks end here.
  void lift() {
    for (final t in _trails.values) {
      t
        ..stop()
        ..past = 0
        ..was = null;
    }
  }

  void clear() {
    lift();
    _runs.clear();
    _open.clear();
    root.children.clear();
    _pieces = 0;
  }

  void _wheel(CarBody car, WheelState w, _Trail t) {
    final set = w.contact ? _sets[w.surface?.skidSet] : null;
    if (set == null) {
      t
        ..stop()
        ..past = 0
        ..was = null;
      return;
    }
    var type = _markOf(car, w, t);
    if (type != null && !set.marks.contains(type)) type = null;
    final at = w.contactPoint + w.contactNormal * 0.012;
    if (t.set != set) t.stop();
    final from = t.at;
    if (from == null) {
      if (type == null) return;
      t
        ..set = set
        ..at = at
        ..type = type
        ..fresh = true;
      return;
    }
    final ending = type == null;
    if (!ending) t.type = type;
    final piece = w.spec.width * _long;
    var left = (at - from).length;
    // (A leap: it was put somewhere else.)
    if (left > 6) {
      t.stop();
      return;
    }
    while (left >= piece) {
      final a = t.at!;
      final b = a + (at - a) * (piece / left);
      _lay(
        set,
        w,
        t,
        b,
        t.fresh
            ? 'start'
            : ending
            ? 'end'
            : 'middle',
      );
      left -= piece;
      if (ending && !t.fresh) {
        t.stop();
        return;
      }
      t.fresh = false;
    }
    if (ending && t.fresh) t.stop();
  }

  void _lay(_MarkSet set, WheelState w, _Trail t, Vec3 to, String part) {
    final byTread =
        (set.rects[w.spec.tread] ?? set.rects.values.first)! as Json;
    final rects = byTread[t.type];
    if (rects is! Json) return;
    final r = (rects[part]! as List).cast<num>();
    final from = t.at!;
    final along = (to - from).normalized(Vec3.unitZ);
    final half = w.spec.width * set.wide / 2;
    // The strip's sides, square to the path; each piece starts on the
    // last one's end so a curve has no gaps.
    final side = w.contactNormal.cross(along).normalized() * half;
    final l0 = t.left ?? from + side, r0 = t.right ?? from - side;
    final l1 = to + side, r1 = to - side;
    final id = w.surface!.skidSet!;
    var run = _open[id];
    if (run == null || run.full) {
      // (Its last pieces were added since the last frame.)
      run?.send();
      run = _open[id] = _Run(set.surface);
      _runs.add(run);
      root.add(run.node);
    }
    run.add(l0, r0, l1, r1, w.contactNormal, set.uv(r));
    t
      ..at = to
      ..left = l1
      ..right = r1;
    _pieces++;
    laid++;
    laidKinds.add('$id ${t.type}');
    while (_pieces > budget && _runs.length > 1) {
      final old = _runs.removeAt(0);
      _open.removeWhere((_, r) => identical(r, old));
      root.children.remove(old.node);
      _pieces -= old.count;
    }
  }
}

class _MarkSet {
  _MarkSet(this.rects, this.w, this.h, this.wide, this.marks, this.surface);
  final Json rects;
  final double w, h, wide;
  final Set<String> marks;
  final Surface surface;

  /// A piece's (left, top, right, bottom) in the picture, just inside
  /// its edge so its neighbours do not show.
  (double, double, double, double) uv(List<num> r) => (
    (r[0] + 0.25) / w,
    (r[1] + 0.5) / h,
    (r[0] + r[2] - 0.25) / w,
    (r[1] + r[3] - 0.5) / h,
  );
}

/// One wheel's mark being laid.
class _Trail {
  _MarkSet? set;
  String? type;
  Vec3? at, left, right;
  bool fresh = false;

  /// How far the tyre has been past its grip in a turn, metres, and
  /// where it was last.
  double past = 0;
  Vec3? was;

  void stop() {
    set = null;
    type = null;
    at = null;
    left = null;
    right = null;
    fresh = false;
  }
}

/// Up to [_run] pieces of one set: one mesh.
class _Run {
  _Run(Surface s) : node = Node(name: 'skid run', material: s, depthBias: 0.02);

  final Node node;
  final _p = Float32List(_run * 12), _n = Float32List(_run * 12);
  final _uv = Float32List(_run * 8);
  int count = 0;
  bool _changed = false;

  bool get full => count == _run;

  void add(
    Vec3 l0,
    Vec3 r0,
    Vec3 l1,
    Vec3 r1,
    Vec3 up,
    (double, double, double, double) uv,
  ) {
    final v = count * 12;
    for (final (i, p) in [l0, r0, l1, r1].indexed) {
      _p
        ..[v + i * 3] = p.x
        ..[v + i * 3 + 1] = p.y
        ..[v + i * 3 + 2] = p.z;
      _n
        ..[v + i * 3] = up.x
        ..[v + i * 3 + 1] = up.y
        ..[v + i * 3 + 2] = up.z;
    }
    final (x0, y0, x1, y1) = uv;
    _uv.setAll(count * 8, [x0, y0, x0, y1, x1, y0, x1, y1]);
    count++;
    _changed = true;
  }

  /// Makes the mesh again when pieces were added since the last frame.
  void send() {
    if (!_changed) return;
    _changed = false;
    final p = _p.sublist(0, count * 12);
    final tris = count * 2;
    // Every triangle sorts as if at the run's middle: the run is drawn
    // in one go however runs cross.
    var mx = 0.0, my = 0.0, mz = 0.0;
    for (var i = 0; i < p.length; i += 3) {
      mx += p[i];
      my += p[i + 1];
      mz += p[i + 2];
    }
    final n = math.max(1, p.length ~/ 3);
    mx /= n;
    my /= n;
    mz /= n;
    final idx = Uint32List(tris * 3);
    final sort = Float32List(tris * 3);
    for (var i = 0; i < count; i++) {
      final a = i * 4;
      idx.setAll(i * 6, [a, a + 1, a + 2, a + 1, a + 3, a + 2]);
    }
    for (var t = 0; t < tris; t++) {
      final a = idx[t * 3] * 3, b = idx[t * 3 + 1] * 3, c = idx[t * 3 + 2] * 3;
      sort
        ..[t * 3] = mx - (p[a] + p[b] + p[c]) / 3
        ..[t * 3 + 1] = my - (p[a + 1] + p[b + 1] + p[c + 1]) / 3
        ..[t * 3 + 2] = mz - (p[a + 2] + p[b + 2] + p[c + 2]) / 3;
    }
    node.mesh = Mesh(
      positions: p,
      normals: _n.sublist(0, count * 12),
      uvs: _uv.sublist(0, count * 8),
      indices: idx,
      sortOffsets: sort,
    );
  }
}
