/// Fit checks for the hair styles, judged the way players see hair: from
/// a third-person camera behind and above the character. Each style is
/// put on a few base characters and measured from its mesh and from
/// pictures drawn two ways, the engine's (triangles sorted, no depth
/// buffer) and the true one (nearest surface wins):
///
/// * float: a piece of hair touching neither the head nor other hair
///   (a tail, a bun, a spike standing off the scalp), the widest gap;
/// * rim: the cap's lower edge standing off the head (a ring of gap
///   that shows the inside of the hair or the background);
/// * through: a lock that comes out of the cap and goes back into it
///   (a fringe cutting through the cap), how deep it goes back in;
/// * clip: two of a style's own pieces cutting into each other outside
///   the cap, how deep; and how many pairs do;
/// * holes: head or background showing inside the hair's outline from
///   the back, the back three-quarter view from above and from the top;
/// * inside: the inner side of a layer of hair seen (its dark back);
/// * skin: the head drawn over hair that is nearer (the scalp
///   flickering through close hair as the camera turns), and in how
///   many frames of a turn round the back.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'facet.dart';

/// One style on one character.
class HairCase {
  HairCase(this.style, this.design);
  final String style;
  final CharacterDesign design;
  String get label => '$style on ${design.name}';
}

/// The styles on the base characters.
List<HairCase> hairFitCases({List<String>? styles}) => [
  for (final id
      in styles ?? [for (final p in FacetParts.inSlot(PartSlot.hair)) p.id])
    for (final d in facetBaseDesigns) HairCase(id, d.copyWith(hair: id)),
];

/// A camera round the head: [yaw] (0: in front of the face; pi: behind),
/// [pitch] (below 0: from above).
typedef HairView = (String name, double yaw, double pitch);

/// The three views hair is judged from.
const hairViews = <HairView>[
  ('back', math.pi, -0.03),
  ('back 3/4 above', math.pi + 0.5, -0.32),
  ('top-down', math.pi, -1.45),
];

/// A turn round the back of the head from the side to the other side,
/// at three heights: what a third-person camera sweeps through.
final List<HairView> hairSpin = [
  for (final p in [-0.12, -0.45, -0.9])
    for (var i = 0; i <= 12; i++) ('spin', math.pi / 2 + math.pi * i / 12, p),
];

/// A turn round the front, for what hair must not do there: draw over
/// the face or a hat nearer than it.
final List<HairView> hairFront = [
  for (var i = 0; i <= 8; i++) ('front', -math.pi / 2 + math.pi * i / 8, -0.1),
];

/// What a case measured. Lengths in head heights; pixels per 10000 of
/// the hair's own.
class HairResult {
  HairResult(this.fit);
  final HairCase fit;
  double float = 0, rim = 0, through = 0, clip = 0;
  int floating = 0, clipPairs = 0;
  int hairPx = 0, holePx = 0, insidePx = 0, skinPx = 0;

  /// Pixels of the head or a hat that hair is drawn over though they are
  /// nearer (the worst frame).
  int overPx = 0;
  int skinFrames = 0, frames = 0;
  String worstClip = '', worstFloat = '';

  double per10k(int px) => hairPx == 0 ? 0 : px * 1e4 / hairPx;
  double get holes => per10k(holePx);
  double get inside => per10k(insidePx);
  double get skin => per10k(skinPx);

  Map<String, double> get metrics => {
    'float': float,
    'rim': rim,
    'through': through,
    'clip': clip,
    'clipPairs': clipPairs.toDouble(),
    'holes': holes,
    'inside': inside,
    'skin': skin,
    'skinFrames': skinFrames.toDouble(),
    'over': overPx.toDouble(),
  };
}

/// Measures hair styles (see the library's notes).
class HairChecker {
  HairChecker({this.size = 128});
  final int size;
  final _r = Renderer()..keepOrder = true;

  HairResult check(HairCase c) {
    final res = HairResult(c);
    final spec = c.design.toSpec();
    final model = FacetModel.build(spec);
    final hair = model.parts['hair']!.mesh;
    final g = HairGeometry(spec, hair, [
      model.parts['head']!.mesh,
      if (model.parts['skull'] != null) model.parts['skull']!.mesh,
    ]);
    g.measure(res);
    final nodes = <String, Node>{};
    for (final k in ['head', 'skull', 'hair', 'hat']) {
      final m = model.parts[k];
      if (m == null) continue;
      nodes[k] = Node(
        name: k,
        mesh: m.mesh,
        material: Surface(lit: false, doubleSided: k == 'hair'),
        depthBias: _bias[k]! * spec.head.height / 0.265,
        // (Ordered as the Creator orders a character.)
        sortGroup: facetSortGroup,
      );
    }
    final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 90);
    for (final n in nodes.values) {
      scene.root.add(n);
    }
    for (final v in [...hairViews, ...hairSpin, ...hairFront]) {
      final f = _frame(scene, spec, v, nodes['hair']!, g.piece);
      res.overPx = math.max(res.overPx, f.over);
      if (v.$1 == 'front') continue;
      res.frames++;
      res.hairPx += f.hairPx;
      res.skinPx += f.skin;
      if (f.skin >= 4) res.skinFrames++;
      if (v.$1 != 'spin') {
        res.holePx += f.holes;
        res.insidePx += f.inside;
      }
    }
    return res;
  }

  static const _bias = {
    'head': 0.012,
    'skull': 0.012,
    'hair': 0.03,
    'hat': 0.045,
  };

  HairFrame frame(HairCase c, HairView v) {
    final spec = c.design.toSpec();
    final model = FacetModel.build(spec);
    final hair = model.parts['hair']!.mesh;
    final g = HairGeometry(spec, hair, const []);
    final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 90);
    Node? hn;
    for (final k in ['head', 'skull', 'hair', 'hat']) {
      final m = model.parts[k];
      if (m == null) continue;
      final n = Node(
        name: k,
        mesh: m.mesh,
        material: Surface(lit: false, doubleSided: k == 'hair'),
        depthBias: _bias[k]! * spec.head.height / 0.265,
        // (Ordered as the Creator orders a character.)
        sortGroup: facetSortGroup,
      );
      if (k == 'hair') hn = n;
      scene.root.add(n);
    }
    return _frame(scene, spec, v, hn!, g.piece);
  }

  HairFrame _frame(
    Scene scene,
    FacetSpec spec,
    HairView v,
    Node hair,
    List<int> piece,
  ) {
    final hh = spec.head.height;
    final target = Vector3(0, spec.height - hh * 0.5, 0);
    const fov = 26.0;
    final dist = hh * 1.0 / math.tan(fov / 2 * math.pi / 180);
    final cam = Camera(yaw: v.$2, pitch: v.$3, fov: fov, near: 0.02);
    cam.position = target - cam.forward * dist;
    final rec = ui.PictureRecorder();
    _r.draw(
      ui.Canvas(rec),
      size.toDouble(),
      size.toDouble(),
      scene,
      cam,
      const RenderOptions(fog: false, wobble: false),
    );
    rec.endRecording().dispose();
    return HairFrame._(size, _r.lastOrder, hair, piece);
  }
}

/// One picture: per pixel what the engine drew and what is nearest
/// (-1: nothing; -2: the head; -3: a hat; else the hair's piece).
class HairFrame {
  HairFrame._(this.size, List<DrawnTriangle> order, Node hair, List<int> piece)
    : shown = Int32List(size * size)..fillRange(0, size * size, -1),
      truth = Int32List(size * size)..fillRange(0, size * size, -1),
      back = Uint8List(size * size) {
    final n = size * size;
    final shownZ = Float64List(n),
        trueZ = Float64List(n)..fillRange(0, n, -double.infinity);
    // (Which way round a front face's corners go on screen: the head is
    // drawn one-sided, so all of its drawn triangles face the camera.)
    var sign = 0.0;
    for (final t in order) {
      if (t.node.name == 'head') sign += _area(t.xy).sign;
    }
    final front = sign >= 0 ? 1.0 : -1.0;
    for (final t in order) {
      final isHair = identical(t.node, hair);
      final id = isHair ? piece[t.triangle] : (t.node.name == 'hat' ? -3 : -2);
      final bk = isHair && _area(t.xy) * front < 0 ? 1 : 0;
      _each(t, (i, z) {
        shown[i] = id;
        shownZ[i] = z;
        if (z > trueZ[i]) {
          trueZ[i] = z;
          truth[i] = id;
          back[i] = bk;
        }
      });
    }
    for (var i = 0; i < n; i++) {
      final a = truth[i];
      // (Hair lying on the head may cover what of it pokes through by a
      // little: only clearly nearer head counts; a hat, any.)
      if (a < -1 &&
          shown[i] >= 0 &&
          shownZ[i] < trueZ[i] - (a == -2 ? 0.015 : 0.003)) {
        over++;
        overAt.add(i);
      }
      if (a >= 0) {
        hairPx++;
        if (back[i] == 1) inside++;
        if (shown[i] == -2 && shownZ[i] < trueZ[i] - 0.002) {
          skin++;
          skinAt.add(i);
        }
      }
    }
    // Inside the hair's outline: hair to the left and the right, above
    // and below.
    final l = Int32List(size), r = Int32List(size);
    final top = Int32List(size)..fillRange(0, size, size),
        bottom = Int32List(size)..fillRange(0, size, -1);
    for (var y = 0; y < size; y++) {
      l[y] = size;
      r[y] = -1;
      for (var x = 0; x < size; x++) {
        if (truth[y * size + x] < 0) continue;
        l[y] = math.min(l[y], x);
        r[y] = math.max(r[y], x);
        top[x] = math.min(top[x], y);
        bottom[x] = math.max(bottom[x], y);
      }
    }
    final inner = Uint8List(n);
    for (var y = 0; y < size; y++) {
      for (var x = l[y] + 1; x < r[y]; x++) {
        final i = y * size + x;
        if (truth[i] >= 0 || truth[i] == -3) continue;
        if (y <= top[x] || y >= bottom[x]) continue;
        inner[i] = 1;
      }
    }
    // (The head showing counts; background only in thin gaps, not the
    // room between spikes or round a tail.)
    bool roomy(int p) {
      final x = p % size, y = p ~/ size;
      for (var dy = -2; dy <= 2; dy++) {
        for (var dx = -2; dx <= 2; dx++) {
          final xx = x + dx, yy = y + dy;
          if (xx < 0 || yy < 0 || xx >= size || yy >= size) return false;
          if (truth[yy * size + xx] != -1) return false;
        }
      }
      return true;
    }

    final seen = Uint8List(n);
    for (var i = 0; i < n; i++) {
      if (inner[i] == 0 || seen[i] == 1) continue;
      if (truth[i] == -2) {
        holes++;
        holeAt.add(i);
        continue;
      }
      final patch = <int>[i];
      seen[i] = 1;
      for (var k = 0; k < patch.length; k++) {
        final p = patch[k];
        final x = p % size, y = p ~/ size;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final xx = x + dx, yy = y + dy;
          if (xx < 0 || yy < 0 || xx >= size || yy >= size) continue;
          final q = yy * size + xx;
          if (seen[q] == 0 && truth[q] == -1) {
            seen[q] = 1;
            patch.add(q);
          }
        }
      }
      if (patch.any((p) => inner[p] == 0) || patch.any(roomy)) continue;
      holes += patch.length;
      holeAt.addAll(patch);
    }
  }

  final int size;
  final Int32List shown, truth;
  final Uint8List back;
  int hairPx = 0, inside = 0, skin = 0, holes = 0, over = 0;
  final skinAt = <int>[], holeAt = <int>[], overAt = <int>[];

  static double _area(Float32List xy) =>
      (xy[2] - xy[0]) * (xy[5] - xy[1]) - (xy[4] - xy[0]) * (xy[3] - xy[1]);

  void _each(DrawnTriangle t, void Function(int i, double z) f) {
    final xy = t.xy, z = t.z;
    final ax = xy[0], ay = xy[1], bx = xy[2], by = xy[3], cx = xy[4];
    final cy = xy[5];
    final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (area.abs() < 1e-9) return;
    final x0 = math.max(0, math.min(ax, math.min(bx, cx)).floor());
    final x1 = math.min(size - 1, math.max(ax, math.max(bx, cx)).ceil());
    final y0 = math.max(0, math.min(ay, math.min(by, cy)).floor());
    final y1 = math.min(size - 1, math.max(ay, math.max(by, cy)).ceil());
    final iza = 1 / z[0], izb = 1 / z[1], izc = 1 / z[2];
    for (var y = y0; y <= y1; y++) {
      final py = y + 0.5;
      for (var x = x0; x <= x1; x++) {
        final px = x + 0.5;
        final w0 = ((bx - px) * (cy - py) - (cx - px) * (by - py)) / area;
        final w1 = ((cx - px) * (ay - py) - (ax - px) * (cy - py)) / area;
        final w2 = 1 - w0 - w1;
        if (w0 < -1e-9 || w1 < -1e-9 || w2 < -1e-9) continue;
        f(y * size + x, 1 / (w0 * iza + w1 * izb + w2 * izc));
      }
    }
  }
}

/// A style's hair mesh welded and split into its pieces (triangles that
/// share corners), measured against the head's facets.
class HairGeometry {
  HairGeometry(this.spec, Mesh hair, List<Mesh> head) {
    final pos = hair.positions, idx = hair.indices;
    final key = <String, int>{};
    final at = <int>[];
    for (var i = 0; i < pos.length; i += 3) {
      final k = [for (var j = 0; j < 3; j++) (pos[i + j] * 1e5).round()]
          .join(',');
      at.add(
        key.putIfAbsent(k, () {
          pts.add(Vector3(pos[i], pos[i + 1], pos[i + 2]));
          return pts.length - 1;
        }),
      );
    }
    for (var t = 0; t < idx.length; t += 3) {
      tris.add([at[idx[t]], at[idx[t + 1]], at[idx[t + 2]]]);
    }
    final up = List<int>.generate(pts.length, (i) => i);
    int find(int i) {
      while (up[i] != i) {
        up[i] = up[up[i]];
        i = up[i];
      }
      return i;
    }

    for (final t in tris) {
      up[find(t[1])] = find(t[0]);
      up[find(t[2])] = find(t[0]);
    }
    final ids = <int, int>{};
    for (final t in tris) {
      ids.putIfAbsent(find(t[0]), () => ids.length);
    }
    piece = [for (final t in tris) ids[find(t[0])]!];
    pieces = ids.length;
    for (final m in head) {
      final p = m.positions, ix = m.indices;
      for (var t = 0; t < ix.length; t += 3) {
        headTris.add([
          for (var k = 0; k < 3; k++)
            Vector3(
              p[ix[t + k] * 3],
              p[ix[t + k] * 3 + 1],
              p[ix[t + k] * 3 + 2],
            ),
        ]);
      }
    }
    centre = Vector3(0, spec.chinY + 0.6 * hh, spec.headZ);
  }

  final FacetSpec spec;
  final pts = <Vector3>[];
  final tris = <List<int>>[];
  final headTris = <List<Vector3>>[];
  late final List<int> piece;
  late final int pieces;
  late final Vector3 centre;
  double get hh => spec.head.height;
  double y(Vector3 p) => (p.y - spec.chinY) / hh;

  /// Twelfths of a turn round the head from the back.
  double angle(Vector3 p) => math.atan2(p.x, -(p.z - spec.headZ)) * 6 / math.pi;

  /// How far [p] stands off the head's own surface at its height, in
  /// head heights (below 0: inside).
  double off(Vector3 p) {
    final ((cx, cz), (sx, sz)) = headSurfaceToward(spec, y(p), p.x, p.z);
    double d(double ax, double az) =>
        math.sqrt((ax - cx) * (ax - cx) + (az - cz) * (az - cz));
    return (d(p.x, p.z) - d(sx, sz)) / hh;
  }

  late final List<List<int>> _byPiece = () {
    final l = [for (var i = 0; i < pieces; i++) <int>[]];
    for (var t = 0; t < tris.length; t++) {
      l[piece[t]].add(t);
    }
    return l;
  }();

  late final List<Set<int>> corners = [
    for (final ts in _byPiece) {for (final t in ts) ...tris[t]},
  ];

  /// The pieces that cap the skull: round the head all the way below the
  /// crown, and up over it.
  late final List<int> caps = [
    for (var i = 0; i < pieces; i++)
      if (() {
        final bins = {
          for (final p in corners[i])
            if (y(pts[p]) < 0.9) (angle(pts[p]) + 6.5).floor() % 12,
        };
        return bins.length == 12 && corners[i].any((p) => y(pts[p]) > 0.95);
      }())
        i,
  ];

  late final List<List<double>> _box = [
    for (final c in corners)
      () {
        final b = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
        for (final p in c) {
          final v = pts[p];
          b[0] = math.min(b[0], v.x);
          b[1] = math.min(b[1], v.y);
          b[2] = math.min(b[2], v.z);
          b[3] = math.max(b[3], v.x);
          b[4] = math.max(b[4], v.y);
          b[5] = math.max(b[5], v.z);
        }
        return b;
      }(),
  ];

  bool _near(int a, int b, double pad) {
    final p = _box[a], q = _box[b];
    for (var k = 0; k < 3; k++) {
      if (p[k] > q[k + 3] + pad || q[k] > p[k + 3] + pad) return false;
    }
    return true;
  }

  /// How far out [p] is from the head's middle, beside the caps there
  /// (in head heights; below 0: under a cap; null: no cap that way).
  double? underCap(Vector3 p) {
    final d = p - centre;
    final len = d.length;
    if (len < 1e-9) return null;
    final dir = d / len;
    double? best;
    for (final c in caps) {
      for (final t in _byPiece[c]) {
        final tr = tris[t];
        final h = _ray(centre, dir, pts[tr[0]], pts[tr[1]], pts[tr[2]]);
        if (h != null && h > 1e-6 && (best == null || h > best)) best = h;
      }
    }
    return best == null ? null : (len - best) / hh;
  }

  double _toHead(Vector3 p) {
    var best = double.infinity;
    for (final t in headTris) {
      best = math.min(best, _pointTri(p, t[0], t[1], t[2]));
    }
    return best;
  }

  double _toPiece(Vector3 p, int i) {
    var best = double.infinity;
    for (final t in _byPiece[i]) {
      final tr = tris[t];
      best = math.min(best, _pointTri(p, pts[tr[0]], pts[tr[1]], pts[tr[2]]));
    }
    return best;
  }

  void measure(HairResult res) {
    final capSet = caps.toSet();
    final label = res.fit.style;
    // Floating pieces.
    for (var i = 0; i < pieces; i++) {
      if (capSet.contains(i)) continue;
      var d = double.infinity;
      for (final p in corners[i]) {
        d = math.min(d, _toHead(pts[p]));
        if (d < 0.004 * hh) break;
      }
      if (d >= 0.004 * hh) {
        for (var j = 0; j < pieces && d >= 0.004 * hh; j++) {
          if (j == i || !_near(i, j, d)) continue;
          for (final p in corners[i]) {
            d = math.min(d, _toPiece(pts[p], j));
          }
          for (final p in corners[j]) {
            d = math.min(d, _toPiece(pts[p], i));
          }
        }
      }
      final gap = d / hh;
      if (gap > 0.012) res.floating++;
      if (gap > res.float) {
        res.float = gap;
        res.worstFloat = '$label piece $i at ${_where(i)}';
      }
    }
    // The caps' lower edges.
    for (final c in caps) {
      final count = <(int, int), int>{};
      final uses = <int, int>{};
      for (final t in _byPiece[c]) {
        final tr = tris[t];
        for (var k = 0; k < 3; k++) {
          final a = tr[k], b = tr[(k + 1) % 3];
          final e = a < b ? (a, b) : (b, a);
          count[e] = (count[e] ?? 0) + 1;
          uses[a] = (uses[a] ?? 0) + 1;
        }
      }
      for (final e in count.entries) {
        // (Not the sides of a clump hanging from it, to a point only one
        // of its triangles has.)
        if (e.value != 1 || uses[e.key.$1]! < 2 || uses[e.key.$2]! < 2) {
          continue;
        }
        final p = pts[e.key.$1], q = pts[e.key.$2];
        if (math.min(y(p), y(q)) > 1.0) continue;
        for (final v in [p, q, (p + q) * 0.5]) {
          if (y(v) < 0.05) continue;
          res.rim = math.max(res.rim, off(v));
        }
      }
    }
    // Locks out of the cap and back in.
    final s = <int, double?>{};
    double? sOf(int p) => s.putIfAbsent(p, () => underCap(pts[p]));
    for (var i = 0; i < pieces; i++) {
      if (capSet.contains(i)) continue;
      // (From the root: the corner nearest the head's middle.)
      var root = corners[i].first;
      for (final p in corners[i]) {
        if ((pts[p] - centre).length < (pts[root] - centre).length) root = p;
      }
      final r0 = pts[root];
      for (final t in _byPiece[i]) {
        final tr = tris[t];
        for (var k = 0; k < 3; k++) {
          var a = tr[k], b = tr[(k + 1) % 3];
          if ((pts[a] - r0).length > (pts[b] - r0).length) (a, b) = (b, a);
          final sa = sOf(a), sb = sOf(b);
          if (sa == null || sb == null) continue;
          if (sa > 0.01 && sb < -0.01 && off(pts[b]) > 0) {
            res.through = math.max(res.through, -sb);
          }
        }
      }
    }
    // Pieces cutting into each other, outside the caps.
    final cut = <(int, int), double>{};
    for (var i = 0; i < pieces; i++) {
      if (capSet.contains(i)) continue;
      for (var j = 0; j < pieces; j++) {
        if (j == i || capSet.contains(j) || !_near(i, j, 0)) continue;
        for (final ta in _byPiece[i]) {
          final tr = tris[ta];
          for (var k = 0; k < 3; k++) {
            final p = pts[tr[k]], q = pts[tr[(k + 1) % 3]];
            for (final tb in _byPiece[j]) {
              final u = tris[tb];
              final a = pts[u[0]], b = pts[u[1]], c = pts[u[2]];
              final n = (b - a).cross(c - a);
              if (n.length < 1e-12) continue;
              n.normalize();
              final dp = (p - a).dot(n), dq = (q - a).dot(n);
              if (dp * dq >= 0) continue;
              final x = p + (q - p) * (dp / (dp - dq));
              if (!_inTri(x, a, b, c, n)) continue;
              final sx = underCap(x);
              if (sx != null && sx < 0) continue;
              if (off(x) < 0 && y(x) < 1) continue;
              final depth = math.min(dp.abs(), dq.abs()) / hh;
              final key = i < j ? (i, j) : (j, i);
              if (depth > (cut[key] ?? 0)) cut[key] = depth;
            }
          }
        }
      }
    }
    for (final e in cut.entries) {
      if (e.value > 0.02) res.clipPairs++;
      if (e.value > res.clip) {
        res.clip = e.value;
        res.worstClip =
            '$label pieces ${e.key.$1} and ${e.key.$2} at ${_where(e.key.$1)}';
      }
    }
  }

  String _where(int i) {
    final c = corners[i];
    final m = Vector3.zero();
    for (final p in c) {
      m.add(pts[p]);
    }
    m.scale(1 / c.length);
    return 'y ${y(m).toStringAsFixed(2)}, '
        'angle ${angle(m).toStringAsFixed(1)}';
  }
}

double? _ray(Vector3 o, Vector3 d, Vector3 a, Vector3 b, Vector3 c) {
  final e1 = b - a, e2 = c - a;
  final p = d.cross(e2);
  final det = e1.dot(p);
  if (det.abs() < 1e-12) return null;
  final inv = 1 / det;
  final tv = o - a;
  final u = tv.dot(p) * inv;
  if (u < 0 || u > 1) return null;
  final q = tv.cross(e1);
  final v = d.dot(q) * inv;
  if (v < 0 || u + v > 1) return null;
  return e2.dot(q) * inv;
}

bool _inTri(Vector3 x, Vector3 a, Vector3 b, Vector3 c, Vector3 n) =>
    (b - a).cross(x - a).dot(n) >= 0 &&
    (c - b).cross(x - b).dot(n) >= 0 &&
    (a - c).cross(x - c).dot(n) >= 0;

double _pointTri(Vector3 p, Vector3 a, Vector3 b, Vector3 c) {
  final ab = b - a, ac = c - a, ap = p - a;
  final d1 = ab.dot(ap), d2 = ac.dot(ap);
  if (d1 <= 0 && d2 <= 0) return ap.length;
  final bp = p - b;
  final d3 = ab.dot(bp), d4 = ac.dot(bp);
  if (d3 >= 0 && d4 <= d3) return bp.length;
  final vc = d1 * d4 - d3 * d2;
  if (vc <= 0 && d1 >= 0 && d3 <= 0) {
    return (p - (a + ab * (d1 / (d1 - d3)))).length;
  }
  final cp = p - c;
  final d5 = ab.dot(cp), d6 = ac.dot(cp);
  if (d6 >= 0 && d5 <= d6) return cp.length;
  final vb = d5 * d2 - d1 * d6;
  if (vb <= 0 && d2 >= 0 && d6 <= 0) {
    return (p - (a + ac * (d2 / (d2 - d6)))).length;
  }
  final va = d3 * d6 - d5 * d4;
  if (va <= 0 && (d4 - d3) >= 0 && (d5 - d6) >= 0) {
    final w = (d4 - d3) / ((d4 - d3) + (d5 - d6));
    return (p - (b + (c - b) * w)).length;
  }
  final denom = 1 / (va + vb + vc);
  final v = vb * denom, w = vc * denom;
  return (p - (a + ab * v + ac * w)).length;
}

/// A table of [results] per style (the worst character's), worst first
/// by [sortBy].
String hairFitSummary(List<HairResult> results, {String sortBy = 'clip'}) {
  final by = <String, Map<String, double>>{};
  for (final r in results) {
    final m = by.putIfAbsent(r.fit.style, () => {});
    for (final e in r.metrics.entries) {
      m[e.key] = math.max(m[e.key] ?? 0, e.value);
    }
  }
  final keys = results.first.metrics.keys.toList();
  final s = StringBuffer()
    ..writeln('| style | ${keys.join(' | ')} |')
    ..writeln('|---|${keys.map((_) => '---').join('|')}|');
  final order = by.keys.toList()
    ..sort((a, b) => by[b]![sortBy]!.compareTo(by[a]![sortBy]!));
  for (final st in order) {
    s.writeln(
      '| $st | ${keys.map((k) => by[st]![k]!.toStringAsFixed(k.contains('Pairs') || k.contains('Frames') ? 0 : 3)).join(' | ')} |',
    );
  }
  return s.toString();
}
