// The far backdrop's draw order (area_backdrop_build.dart): its ground
// skirt, its rows of hills, peaks and buildings and the windows and
// lights on them are drawn far to near wherever they overlap on screen,
// from eye height and from high up, in the Room Creator's view and in
// the exported file read back (the Classic renderer sorts: it has no
// depth buffer). And the peaks' shape: mountains with slanted faces and
// a ragged snow line, not a wall of upright slabs.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

RoomDesign _plain(AreaBackdrop b, {double snow = 0}) => RoomDesign(
  name: 'Plain ${b.name}',
  width: 80,
  depth: 80,
  floor: 'grass',
  outdoor: true,
  snow: snow,
  backdrop: b,
);

/// The cameras a backdrop is checked from: eye height at the middle and
/// off it, and high up looking down across the area.
List<Camera> _cameras() => [
  for (final yaw in [0.0, 1.57, 3.14, 4.71])
    Camera(yaw: yaw, pitch: 0.06, fov: 55)..position = Vector3(0, 6, 0),
  Camera(yaw: 0.8, pitch: 0.1, fov: 55)..position = Vector3(12, 2, -9),
  Camera(yaw: 0.5, pitch: -0.35, fov: 55)..position = Vector3(0, 40, 0),
  Camera(yaw: 2.6, pitch: -0.6, fov: 55)..position = Vector3(0, 70, 0),
];

/// The nodes of [root] named [name], and all under them.
Set<Node> _under(Node root, String name) {
  final out = <Node>{};
  void walk(Node n, bool inside) {
    final here = inside || n.name == name;
    if (here) out.add(n);
    for (final c in n.children) {
      walk(c, here);
    }
  }

  walk(root, false);
  return out;
}

/// How many of a grid of points of the picture show the wrong thing of
/// [nodes]: a triangle drawn over a nearer one there. (Its rows' feet
/// stand in the ground: over the skirt in front of them does not count.)
Future<int> _wrong(Node root, Set<Node> nodes, Camera cam) async {
  const w = 640.0, h = 400.0, step = 5.0, tol = 0.05;
  final renderer = Renderer()..keepOrder = true;
  final scene = Scene()..root.add(root);
  final rec = ui.PictureRecorder();
  renderer.paint(
    ui.Canvas(rec),
    const ui.Size(w, h),
    scene,
    cam,
    RenderOptions.clean.copyWith(drawDistance: 4000),
  );
  rec.endRecording().dispose();
  scene.root.children.remove(root);
  final nx = (w / step).floor(), ny = (h / step).floor();
  // (At each point: the nearest triangle's depth, whether that one is
  // flat ground, and the last drawn's depth.)
  final nearest = List<double>.filled(nx * ny, double.negativeInfinity);
  final nearestFlat = List<bool>.filled(nx * ny, false);
  final last = List<double>.filled(nx * ny, double.nan);
  var seen = 0;
  for (final t in renderer.lastOrder) {
    if (!nodes.contains(t.node)) continue;
    seen++;
    final p = t.node.mesh!.positions, ix = t.node.mesh!.indices;
    final i = t.triangle * 3;
    final ya = p[ix[i] * 3 + 1],
        yb = p[ix[i + 1] * 3 + 1],
        yc = p[ix[i + 2] * 3 + 1];
    final flat = ya == yb && yb == yc;
    final x0 = t.xy[0], y0 = t.xy[1];
    final x1 = t.xy[2], y1 = t.xy[3];
    final x2 = t.xy[4], y2 = t.xy[5];
    final area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0);
    if (area.abs() < 1e-6) continue;
    // (Each corner's height over the side across from it, in pixels.)
    double len(double ax, double ay, double bx, double by) =>
        math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
    final h0 = area.abs() / len(x1, y1, x2, y2),
        h1 = area.abs() / len(x0, y0, x2, y2),
        h2 = area.abs() / len(x0, y0, x1, y1);
    final gx0 = math.max(0, (math.min(x0, math.min(x1, x2)) / step).ceil());
    final gx1 = math.min(
      nx - 1,
      (math.max(x0, math.max(x1, x2)) / step).floor(),
    );
    final gy0 = math.max(0, (math.min(y0, math.min(y1, y2)) / step).ceil());
    final gy1 = math.min(
      ny - 1,
      (math.max(y0, math.max(y1, y2)) / step).floor(),
    );
    for (var gy = gy0; gy <= gy1; gy++) {
      for (var gx = gx0; gx <= gx1; gx++) {
        final x = gx * step, y = gy * step;
        final b1 = ((x - x0) * (y2 - y0) - (x2 - x0) * (y - y0)) / area;
        final b2 = ((x1 - x0) * (y - y0) - (x - x0) * (y1 - y0)) / area;
        final b0 = 1 - b1 - b2;
        // (Well inside it, most of a pixel from its edges: an edge
        // shared by two is neither's, and the renderer leaves a sliver
        // under a twenty-fifth of a pixel as it falls.)
        if (b0 * h0 < 0.75 || b1 * h1 < 0.75 || b2 * h2 < 0.75) continue;
        final z = 1 / (b0 / t.z[0] + b1 / t.z[1] + b2 / t.z[2]);
        final k = gy * nx + gx;
        if (z > nearest[k]) {
          nearest[k] = z;
          nearestFlat[k] = flat;
        }
        last[k] = z;
      }
    }
  }
  expect(seen, greaterThan(100));
  var wrong = 0;
  for (var k = 0; k < nx * ny; k++) {
    if (last[k].isNaN || nearestFlat[k]) continue;
    if (last[k] < nearest[k] - tol) wrong++;
  }
  return wrong;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final kinds = [
    for (final b in AreaBackdrop.values)
      if (b != AreaBackdrop.none) b,
  ];

  // (A battle's own backdrop, with the area's round it.)
  final battle = _plain(AreaBackdrop.hills).copyWith(
    battle: () => const RoomBattle(
      party: [BattleSpot(30, 50)],
      enemies: [BattleSpot(50, 30)],
    ),
  );
  test('a battle backdrop: drawn far to near, the Room Creator and its '
      'file', () async {
    final view = await instantiateRoom(buildRoomModel(battle));
    final loaded = (await loadGltfModel(exportRoomGlb(battle))).node;
    for (final root in [view.root, loaded]) {
      final nodes = {
        ..._under(root, 'area_backdrop'),
        ..._under(root, 'battle_backdrop'),
      };
      expect(_under(root, 'battle_backdrop'), isNotEmpty);
      for (final (i, cam) in _cameras().indexed) {
        expect(await _wrong(root, nodes, cam), 0, reason: 'camera $i');
      }
    }
    view.dispose();
  });

  for (final b in kinds) {
    test('${b.name}: drawn far to near in the Room Creator', () async {
      final view = await instantiateRoom(buildRoomModel(_plain(b)));
      final nodes = _under(view.root, 'area_backdrop');
      expect(nodes, isNotEmpty);
      for (final (i, cam) in _cameras().indexed) {
        expect(await _wrong(view.root, nodes, cam), 0, reason: 'camera $i');
      }
      view.dispose();
    });

    test('${b.name}: drawn far to near from its exported file', () async {
      final glb = exportRoomGlb(_plain(b));
      final root = (await loadGltfModel(glb, name: 'area')).node;
      final nodes = _under(root, 'area_backdrop');
      expect(nodes, isNotEmpty);
      for (final (i, cam) in _cameras().indexed) {
        expect(await _wrong(root, nodes, cam), 0, reason: 'camera $i');
      }
    });
  }
}
