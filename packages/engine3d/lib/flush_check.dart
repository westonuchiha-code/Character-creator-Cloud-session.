/// Flush-surface check for any model drawn with engine3d. The engine has
/// no depth buffer (it sorts triangles), so two layers lying close (a
/// screen in its frame, a door on its cabinet, glass in a window) can
/// show the farther over the nearer, often as a triangle that comes and
/// goes as the view turns. Two checks:
///
/// * [flushCheck] draws a model from many views ([flushViews]) and
///   draws the same triangles again with a depth buffer (the nearest
///   surface wins at every pixel), counting the pixels where the engine
///   shows something farther than what is really in front (`blame`
///   is told each such pixel's shown and nearest triangle).
/// * [coplanarLayers] finds triangles that lie in one plane and overlap
///   (a decal flat on a face, two faces of one pane): no order of them
///   is right from every side, and a depth buffer would flicker too.
///
/// For tests, tools and pictures only; nothing here is used to draw.
/// The rules every model follows are in docs/MODEL_RULES.md.
library;

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'engine3d.dart';

/// One frame compared: per pixel what the engine showed and what is
/// nearest.
int blameView = 0;

class FlushFrame {
  FlushFrame(
    List<DrawnTriangle> order,
    this.width,
    this.height, {
    this.tolerance = 0.002,
    bool Function(Node)? region,
    void Function(DrawnTriangle shown, DrawnTriangle nearest)? blame,
  }) : wrong = Uint8List(width * height) {
    final n = width * height;
    final shownD = Float64List(n)..fillRange(0, n, double.infinity);
    final trueD = Float64List(n)..fillRange(0, n, double.infinity);
    final shownT = List<DrawnTriangle?>.filled(n, null);
    final truth = List<DrawnTriangle?>.filled(n, null);
    for (final t in order) {
      if (region != null && !region(t.node)) continue;
      _raster(t, width, height, (i, d) {
        shownD[i] = d;
        shownT[i] = t;
        if (d < trueD[i]) {
          trueD[i] = d;
          truth[i] = t;
        }
      });
    }
    for (var i = 0; i < n; i++) {
      if (truth[i] == null) continue;
      covered++;
      if (shownD[i] > trueD[i] + tolerance) {
        wrong[i] = 1;
        wrongPx++;
        if (Platform.environment['BLOG'] != null) File(Platform.environment['BLOG']!).writeAsStringSync('${blameView} px ${i % width},${i ~/ width} depth ${shownD[i].toStringAsFixed(5)} nearest ${trueD[i].toStringAsFixed(5)} shown ${shownT[i]!.triangle}/${shownT[i]!.node.name} ${shownT[i]!.xy.map((v)=>v.toStringAsFixed(2)).toList()} near ${truth[i]!.triangle}/${truth[i]!.node.name} ${truth[i]!.xy.map((v)=>v.toStringAsFixed(2)).toList()}\n', mode: FileMode.append);
        blame?.call(shownT[i]!, truth[i]!);
      }
    }
  }

  final int width, height;

  /// Depth (scene units) the shown surface may lie behind the nearest
  /// before it counts (surfaces touching).
  final double tolerance;

  /// Pixels the model covers, and of them those shown wrong.
  int covered = 0, wrongPx = 0;
  final Uint8List wrong;

  double get per10k => covered == 0 ? 0 : wrongPx * 1e4 / covered;
}

/// Calls [f] with each pixel [t] covers and its true depth there.
void _raster(
  DrawnTriangle t,
  int width,
  int height,
  void Function(int i, double d) f,
) {
  final xy = t.xy, z = t.z;
  final ax = xy[0], ay = xy[1], bx = xy[2], by = xy[3];
  final cx = xy[4], cy = xy[5];
  final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
  if (area.abs() < 1e-9) return;
  final x0 = math.max(0, math.min(ax, math.min(bx, cx)).floor());
  final x1 = math.min(width - 1, math.max(ax, math.max(bx, cx)).ceil());
  final y0 = math.max(0, math.min(ay, math.min(by, cy)).floor());
  final y1 = math.min(height - 1, math.max(ay, math.max(by, cy)).ceil());
  final ia = -1 / z[0], ib = -1 / z[1], ic = -1 / z[2];
  for (var y = y0; y <= y1; y++) {
    final py = y + 0.5;
    for (var x = x0; x <= x1; x++) {
      final px = x + 0.5;
      final l1 = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / area;
      final l2 = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / area;
      final l0 = 1 - l1 - l2;
      if (l0 < 0 || l1 < 0 || l2 < 0) continue;
      final inv = l0 * ia + l1 * ib + l2 * ic;
      if (inv <= 0) continue;
      f(y * width + x, 1 / inv);
    }
  }
}

/// The views a model is judged from: 16 turns round at each of
/// [pitches] (below 0: from above).
List<(double yaw, double pitch)> flushViews({
  List<double> pitches = const [-0.45, 0.0, 0.3],
  int turns = 16,
}) => [
  for (final p in pitches)
    for (var i = 0; i < turns; i++) (2 * math.pi * i / turns, p),
];

/// Pitches for things seen from above only (a room, what stands in it).
const flushRoomPitches = [-0.2, -0.5, -0.85];

/// World bounds of what is visible under [root] (min x, y, z, max x, y,
/// z), or null when it has no mesh. A glow (a surface that only adds
/// its light to what is behind it, as a lamp's halo) is no part of a
/// thing's size; nor is a shade (a surface that only darkens what is
/// behind it: the shadow on the ground under a thing).
List<double>? visibleBounds(Node root) {
  final b = [
    double.infinity,
    double.infinity,
    double.infinity,
    -double.infinity,
    -double.infinity,
    -double.infinity,
  ];
  var any = false;
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null) return;
    if (n.material?.clear case final c?) {
      if (c.glow || (c.cover <= 0 && c.edge <= 0 && c.shine <= 0)) return;
    }
    final p = m.positions;
    for (var i = 0; i < p.length; i += 3) {
      final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
      b[0] = math.min(b[0], v.x);
      b[1] = math.min(b[1], v.y);
      b[2] = math.min(b[2], v.z);
      b[3] = math.max(b[3], v.x);
      b[4] = math.max(b[4], v.y);
      b[5] = math.max(b[5], v.z);
      any = true;
    }
  });
  return any ? b : null;
}

/// A camera round [bounds] (see [visibleBounds]) at [yaw] (0 in front,
/// on +z) and [pitch], the whole box in the picture.
Camera flushCamera(List<double> bounds, double yaw, double pitch) {
  final c = Vector3(
    (bounds[0] + bounds[3]) / 2,
    (bounds[1] + bounds[4]) / 2,
    (bounds[2] + bounds[5]) / 2,
  );
  final r =
      0.5 *
      math.sqrt(
        math.pow(bounds[3] - bounds[0], 2) +
            math.pow(bounds[4] - bounds[1], 2) +
            math.pow(bounds[5] - bounds[2], 2),
      );
  const fov = 30.0;
  final dist = math.max(r, 0.05) / math.sin(fov / 2 * math.pi / 180) * 1.02;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: dist * 0.02);
  cam.position = c - cam.forward * dist;
  return cam;
}

/// A model's result over every view.
class FlushResult {
  FlushResult(this.name);
  final String name;
  int covered = 0, wrongPx = 0, views = 0;

  /// The worst view: its wrong pixels per 10000 and its index.
  double worst = 0;
  int worstView = -1;

  /// Coplanar overlapping area found by [coplanarLayers] (m²).
  double coplanar = 0;

  /// Wrong pixels per 10000 of the model's, over every view.
  double get per10k => covered == 0 ? 0 : wrongPx * 1e4 / covered;

  void add(FlushFrame f, int view) {
    covered += f.covered;
    wrongPx += f.wrongPx;
    views++;
    if (f.per10k > worst) {
      worst = f.per10k;
      worstView = view;
    }
  }

  @override
  String toString() =>
      '$name: ${per10k.toStringAsFixed(1)}/10k '
      '(worst view ${worst.toStringAsFixed(0)}, '
      'coplanar ${(coplanar * 1e4).toStringAsFixed(1)} cm²)';
}

/// Draws [scene] from each of [views] round [subject] (default: the
/// scene's root) at [size] px and compares each frame. [prepare] runs
/// before each frame with its camera (cut a room's walls away). With
/// [canvasFor], frame k is drawn there too (for pictures).
FlushResult flushCheck(
  String name,
  Scene scene, {
  Node? subject,
  List<(double, double)>? views,
  int size = 128,
  double tolerance = 0.002,
  void Function(Camera cam)? prepare,
  Renderer? renderer,
  ui.Canvas? Function(int view)? canvasFor,
  void Function(DrawnTriangle shown, DrawnTriangle nearest)? blame,
}) {
  final r = renderer ?? Renderer();
  final res = FlushResult(name);
  if (Platform.environment['ONLYN'] case final o? when !o.split(',').contains(name)) return res;
  final vs = views ?? flushViews();
  for (var k = 0; k < vs.length; k++) {
    final (yaw, pitch) = vs[k];
    blameView = k;
    // (Bounds of what shows: a room's cut walls come and go.)
    final probe = flushCamera(
      visibleBounds(subject ?? scene.root) ?? [0, 0, 0, 1, 1, 1],
      yaw,
      pitch,
    );
    prepare?.call(probe);
    final cam = flushCamera(
      visibleBounds(subject ?? scene.root) ?? [0, 0, 0, 1, 1, 1],
      yaw,
      pitch,
    );
    res.add(
      flushFrame(
        r,
        scene,
        cam,
        size,
        tolerance: tolerance,
        canvas: canvasFor?.call(k),
        blame: blame,
      ),
      k,
    );
  }
  if (Platform.environment['FLOG'] case final f?) {
    File(f).writeAsStringSync('${res.name}\t${res.wrongPx}\t${res.covered}\n', mode: FileMode.append);
  }
  return res;
}

/// One frame of [scene] from [cam], compared.
FlushFrame flushFrame(
  Renderer r,
  Scene scene,
  Camera cam,
  int size, {
  double tolerance = 0.002,
  ui.Canvas? canvas,
  RenderOptions options = const RenderOptions(fog: false, wobble: false),
  void Function(DrawnTriangle shown, DrawnTriangle nearest)? blame,
}) {
  final keep = r.keepOrder;
  r.keepOrder = true;
  final rec = canvas == null ? ui.PictureRecorder() : null;
  r.draw(
    canvas ?? ui.Canvas(rec!),
    size.toDouble(),
    size.toDouble(),
    scene,
    cam,
    options,
  );
  rec?.endRecording().dispose();
  r.keepOrder = keep;
  return FlushFrame(
    r.lastOrder,
    size,
    size,
    tolerance: tolerance,
    blame: blame,
  );
}

/// Pairs of triangles under [root] (visible nodes, world space) that
/// lie in one plane (within [eps]) facing the same way, or either way
/// when one is double sided, and overlap by more than [minArea] (m²):
/// flush layers no draw order gets right from every side. Returns the
/// overlapping area by pair of node names.
Map<String, double> coplanarLayers(
  Node root, {
  double eps = 0.0008,
  double minArea = 2e-6,
}) {
  final pts = <double>[], nrm = <double>[], who = <Node>[];
  final two = <bool>[];
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null) return;
    final both =
        (n.material?.doubleSided ?? false) ||
        (n.parts?.any((p) => p.$3.doubleSided) ?? false);
    final p = m.positions, idx = m.indices;
    for (var t = 0; t < idx.length; t += 3) {
      final v = [
        for (var k = 0; k < 3; k++)
          world.transformed3(
            Vector3(
              p[idx[t + k] * 3],
              p[idx[t + k] * 3 + 1],
              p[idx[t + k] * 3 + 2],
            ),
          ),
      ];
      final nn = (v[1] - v[0]).cross(v[2] - v[0]);
      final len = nn.length;
      if (len < 1e-10) continue;
      nn.scale(1 / len);
      for (final q in v) {
        pts.addAll([q.x, q.y, q.z]);
      }
      nrm.addAll([nn.x, nn.y, nn.z]);
      who.add(n);
      two.add(both);
    }
  });
  final n = who.length;
  // Bounds per triangle, sorted by min x for a sweep.
  final order = List<int>.generate(n, (i) => i)
    ..sort((a, b) => _minX(pts, a).compareTo(_minX(pts, b)));
  final out = <String, double>{};
  final poly = Float64List(32), poly2 = Float64List(32);
  for (var oi = 0; oi < n; oi++) {
    final i = order[oi];
    final ix1 = _maxX(pts, i) + eps;
    for (var oj = oi + 1; oj < n; oj++) {
      final j = order[oj];
      if (_minX(pts, j) > ix1) break;
      if (!_boxes(pts, i, j, eps)) continue;
      final dot =
          nrm[i * 3] * nrm[j * 3] +
          nrm[i * 3 + 1] * nrm[j * 3 + 1] +
          nrm[i * 3 + 2] * nrm[j * 3 + 2];
      if (dot < 0.9995 && !(dot < -0.9995 && (two[i] || two[j]))) continue;
      // j's corners on i's plane?
      var off = false;
      for (var k = 0; k < 3 && !off; k++) {
        final d =
            (pts[j * 9 + k * 3] - pts[i * 9]) * nrm[i * 3] +
            (pts[j * 9 + k * 3 + 1] - pts[i * 9 + 1]) * nrm[i * 3 + 1] +
            (pts[j * 9 + k * 3 + 2] - pts[i * 9 + 2]) * nrm[i * 3 + 2];
        if (d.abs() > eps) off = true;
      }
      if (off) continue;
      final a = _overlap2d(pts, nrm, i, j, poly, poly2);
      if (a < minArea) continue;
      final ka = who[i].name, kb = who[j].name;
      final key = ka.compareTo(kb) <= 0 ? '$ka | $kb' : '$kb | $ka';
      out[key] = (out[key] ?? 0) + a;
    }
  }
  return out;
}

double _minX(List<double> p, int t) =>
    math.min(p[t * 9], math.min(p[t * 9 + 3], p[t * 9 + 6]));
double _maxX(List<double> p, int t) =>
    math.max(p[t * 9], math.max(p[t * 9 + 3], p[t * 9 + 6]));

bool _boxes(List<double> p, int a, int b, double eps) {
  for (var k = 1; k < 3; k++) {
    final a0 = math.min(
      p[a * 9 + k],
      math.min(p[a * 9 + 3 + k], p[a * 9 + 6 + k]),
    );
    final a1 = math.max(
      p[a * 9 + k],
      math.max(p[a * 9 + 3 + k], p[a * 9 + 6 + k]),
    );
    final b0 = math.min(
      p[b * 9 + k],
      math.min(p[b * 9 + 3 + k], p[b * 9 + 6 + k]),
    );
    final b1 = math.max(
      p[b * 9 + k],
      math.max(p[b * 9 + 3 + k], p[b * 9 + 6 + k]),
    );
    if (a0 > b1 + eps || b0 > a1 + eps) return false;
  }
  return true;
}

/// Area where triangles [i] and [j] overlap, both put flat on [i]'s
/// plane.
double _overlap2d(
  List<double> p,
  List<double> nrm,
  int i,
  int j,
  Float64List poly,
  Float64List poly2,
) {
  final n = Vector3(nrm[i * 3], nrm[i * 3 + 1], nrm[i * 3 + 2]);
  final u = (n.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 1, 0)).cross(n)
    ..normalize();
  final w = n.cross(u);
  List<double> flat(int t) => [
    for (var k = 0; k < 3; k++) ...[
      p[t * 9 + k * 3] * u.x +
          p[t * 9 + k * 3 + 1] * u.y +
          p[t * 9 + k * 3 + 2] * u.z,
      p[t * 9 + k * 3] * w.x +
          p[t * 9 + k * 3 + 1] * w.y +
          p[t * 9 + k * 3 + 2] * w.z,
    ],
  ];
  final a = flat(i), b = flat(j);
  final bArea = (b[2] - b[0]) * (b[5] - b[1]) - (b[4] - b[0]) * (b[3] - b[1]);
  final sgn = bArea < 0 ? -1.0 : 1.0;
  var src = poly, dst = poly2;
  var count = 3;
  for (var k = 0; k < 6; k++) {
    src[k] = a[k];
  }
  for (var e = 0; e < 3 && count > 0; e++) {
    final px = b[e * 2], py = b[e * 2 + 1];
    final qx = b[(e + 1) % 3 * 2], qy = b[(e + 1) % 3 * 2 + 1];
    final ex = qx - px, ey = qy - py;
    var out = 0;
    for (var k = 0; k < count; k++) {
      final x0 = src[k * 2], y0 = src[k * 2 + 1];
      final k1 = (k + 1) % count;
      final x1 = src[k1 * 2], y1 = src[k1 * 2 + 1];
      final d0 = sgn * (ex * (y0 - py) - ey * (x0 - px));
      final d1 = sgn * (ex * (y1 - py) - ey * (x1 - px));
      if (d0 >= 0) {
        dst[out * 2] = x0;
        dst[out * 2 + 1] = y0;
        out++;
      }
      if ((d0 >= 0) != (d1 >= 0)) {
        final s = d0 / (d0 - d1);
        dst[out * 2] = x0 + (x1 - x0) * s;
        dst[out * 2 + 1] = y0 + (y1 - y0) * s;
        out++;
      }
    }
    count = out;
    final t = src;
    src = dst;
    dst = t;
  }
  if (count < 3) return 0;
  var area = 0.0;
  for (var k = 0; k < count; k++) {
    final k1 = (k + 1) % count;
    area += src[k * 2] * src[k1 * 2 + 1] - src[k1 * 2] * src[k * 2 + 1];
  }
  return area.abs() / 2;
}
