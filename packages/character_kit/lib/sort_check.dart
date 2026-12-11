/// Draw-order check for a character's head: the engine draws without a
/// depth buffer (triangles one over another, in its order); this draws
/// the same triangles again with one (the nearest surface wins at every
/// pixel) and counts the pixels of the head, hair and what is worn on
/// them where the engine shows something farther than what is really in
/// front. For checks and pictures only; nothing here is used to draw.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import 'facet.dart';

/// Pieces of a built character counted as its head (see [SortFrame]).
bool sortCheckHeadNode(Node n) {
  final k = n.name;
  return k == 'skin:head' ||
      k == 'skin:skull' ||
      k == 'skin:hair' ||
      k == 'skin:hat' ||
      k == 'skin:gear' ||
      k.startsWith('skin:clear:') ||
      k.startsWith('move:');
}

/// One frame compared: per pixel which triangle the engine showed and
/// which is nearest.
class SortFrame {
  SortFrame(
    List<DrawnTriangle> order,
    this.width,
    this.height, {
    bool Function(Node) region = sortCheckHeadNode,
    this.tolerance = 0.005,
  }) : wrong = Uint8List(width * height) {
    final n = width * height;
    final shownD = Float64List(n)..fillRange(0, n, double.infinity);
    final trueD = Float64List(n)..fillRange(0, n, double.infinity);
    final shown = List<Node?>.filled(n, null),
        truth = List<Node?>.filled(n, null);
    for (final t in order) {
      _each(t, (i, d) {
        shown[i] = t.node;
        shownD[i] = d;
        if (d < trueD[i]) {
          trueD[i] = d;
          truth[i] = t.node;
        }
      });
    }
    for (var i = 0; i < n; i++) {
      final a = truth[i], b = shown[i];
      if (a == null) continue;
      if (!region(a) && !(b != null && region(b))) continue;
      headPx++;
      if (shownD[i] > trueD[i] + tolerance) {
        wrong[i] = 1;
        wrongPx++;
        if (!identical(a, b)) {
          wrong[i] = 2;
          crossPx++;
          final k = '${b?.name} over ${a.name}';
          pairs[k] = (pairs[k] ?? 0) + 1;
        }
      }
    }
  }

  final int width, height;

  /// Depth (scene units) the shown surface may lie behind the nearest
  /// before it counts (things lying on each other).
  final double tolerance;

  /// Pixels of the head region, of them those shown wrong, and of those
  /// the ones where one piece shows over another that is in front of it
  /// (hair over the face, the head over an ear; not a lock of the hair
  /// over another lock of it).
  int headPx = 0, wrongPx = 0, crossPx = 0;
  final Uint8List wrong;

  /// Cross pixels by which piece showed over which.
  final pairs = <String, int>{};

  /// Wrong pixels per 10000 of the head's.
  double get per10k => headPx == 0 ? 0 : wrongPx * 1e4 / headPx;

  void _each(DrawnTriangle t, void Function(int i, double d) f) {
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
    // (Things worn on others count as nearer by their depth bias, as the
    // engine sorts them: hair on the scalp, glasses on the face.)
    final bias = t.node.depthBias;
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
        f(y * width + x, 1 / inv - bias);
      }
    }
  }
}

/// The owner's "Rookie 2" as seen in their recording (2026-12-09): the
/// Creator's Random 2 with space buns, pink hair, a third eye and ears.
/// (Rebuilt from the recording: it is not in the saved library.)
CharacterDesign get sortCheckRookie2 {
  final r = CharacterDesign.random(2 * 7 + 3).toJson();
  final face = Map<String, Object?>.from(r['face']! as Map);
  final colors = Map<String, Object?>.from(r['colors']! as Map);
  return CharacterDesign.fromJson({
    ...r,
    'name': 'Rookie 2',
    'hair': 'spaceBuns',
    'face': {...face, 'eyeLayout': 'three', 'ears': true},
    'colors': {...colors, 'hair': 0xFFE0386A, 'skin': 0xFF9A5A34},
  });
}

/// A camera round [spec]'s head: [yaw] 0 in front of the face, [pitch]
/// below 0 looking down from above. The head fills about half the
/// picture.
Camera sortCheckCamera(FacetSpec spec, double yaw, double pitch) {
  final hh = spec.head.height;
  final target = Vector3(0, spec.chinY + 0.5 * hh, spec.headZ);
  const fov = 26.0;
  final dist = hh * 1.1 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position = target - cam.forward * dist;
  return cam;
}

/// The views a style is judged from: 16 turns round at 3 heights.
final List<(double yaw, double pitch)> sortCheckViews = [
  for (final p in const [-0.45, 0.0, 0.3])
    for (var i = 0; i < 16; i++) (2 * math.pi * i / 16, p),
];

/// Draws [c] from [cam] at [size] (with the engine's order kept) and
/// compares it; [canvas] given, the picture goes there too.
SortFrame sortCheckFrame(
  Renderer r,
  Scene scene,
  Camera cam,
  int size, {
  ui.Canvas? canvas,
  RenderOptions options = const RenderOptions(fog: false, wobble: false),
}) {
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
  return SortFrame(r.lastOrder, size, size);
}
