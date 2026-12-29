// Inventory icons: a small picture of a weapon or an item, the kind a
// JRPG shows beside each line of its item list. The thing alone on a
// transparent background, in the creator's look, turned to a clear angle
// (a sword diagonal, tip to the top right; a shield from the front
// three-quarter; an item by its own icon view) and framed to fill the icon. Rendered like the
// portraits (renderPicture).
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:item_kit/item_kit.dart';

import 'graphics_safety.dart';
import 'portraits.dart' show pngOf, renderPicture;
import 'weapons/weapon_render.dart' show weaponFaceYaw;

/// Icons are this many pixels square: room for the look's texture detail,
/// and halves cleanly to the 64, 32 and 16 a game's list may draw them at.
const inventoryIconSize = 128;

/// How much of the icon the thing spans (the rest: an even margin).
const iconFill = 0.9;

/// The icon camera's field of view (degrees): narrow, so near and far
/// ends of a long blade come out nearly the same size.
const iconFov = 18.0;

/// The yaw (radians) a sword's flat side is seen from in its icon: flat
/// on, turned a little so the blade shows its edge bevels.
const swordIconYaw = weaponFaceYaw + 0.3;

/// The yaw and pitch a shield's icon is seen from: its face, from the
/// front three-quarter, a little from above.
const shieldIconYaw = weaponFaceYaw + 0.45, shieldIconPitch = -0.18;

/// The Locker name of [name]'s icon.
String iconName(String name, String fallback) =>
    name.trim().isEmpty ? fallback : name.trim();

/// How a model is turned for its icon, seen by a camera looking down -Z:
/// the turn a camera at [yaw] and [pitch] would see it from, then [roll]
/// (radians, anticlockwise) round the line of sight.
Quaternion iconTurn({double yaw = 0, double pitch = 0, double roll = 0}) =>
    Quaternion.axisAngle(Vector3(0, 0, 1), roll) *
    Quaternion.axisAngle(Vector3(1, 0, 0), -pitch) *
    Quaternion.axisAngle(Vector3(0, 1, 0), -yaw);

/// A camera looking down -Z at everything shown under [root] so it fills
/// [fill] of a square picture, centred.
Camera iconCamera(Node root, {double fov = iconFov, double fill = iconFill}) {
  final pts = <double>[];
  root.visit(Matrix4.identity(), (n, world) {
    final m = n.mesh;
    if (m == null) return;
    final p = m.positions, v = Vector3.zero();
    for (var i = 0; i < p.length; i += 3) {
      v.setValues(p[i], p[i + 1], p[i + 2]);
      world.transform3(v);
      pts.addAll([v.x, v.y, v.z]);
    }
  });
  final cam = Camera(fov: fov, near: 0.002);
  if (pts.isEmpty) {
    cam.position = Vector3(0, 0, 1);
    return cam;
  }
  var lo = Vector3.all(double.infinity), hi = Vector3.all(-double.infinity);
  for (var i = 0; i < pts.length; i += 3) {
    final v = Vector3(pts[i], pts[i + 1], pts[i + 2]);
    Vector3.min(lo, v, lo);
    Vector3.max(hi, v, hi);
  }
  final t = math.tan(fov / 2 * math.pi / 180);
  final mid = (lo + hi) * 0.5;
  final size = math.max(hi.x - lo.x, hi.y - lo.y);
  var px = mid.x, py = mid.y;
  var dist = math.max(size, 1e-3) / 2 / t / fill;
  // (Where the outline lands on the picture, -1 to 1 across it.)
  (double, double, double, double) outline() {
    var x0 = double.infinity, x1 = -double.infinity;
    var y0 = double.infinity, y1 = -double.infinity;
    final pz = mid.z + dist;
    for (var i = 0; i < pts.length; i += 3) {
      final d = math.max(pz - pts[i + 2], 1e-4) * t;
      final sx = (pts[i] - px) / d, sy = (pts[i + 1] - py) / d;
      x0 = math.min(x0, sx);
      x1 = math.max(x1, sx);
      y0 = math.min(y0, sy);
      y1 = math.max(y1, sy);
    }
    return (x0, x1, y0, y1);
  }

  // (Perspective: centre it and size it a few times over.)
  for (var k = 0; k < 10; k++) {
    final (x0, x1, y0, y1) = outline();
    px += (x0 + x1) / 2 * t * dist;
    py += (y0 + y1) / 2 * t * dist;
    final ext = math.max(x1 - x0, y1 - y0) / 2;
    dist = math.max(dist * ext / fill, (hi.z - mid.z) + 0.01);
  }
  // (Never past the edge, whatever is left of the error.)
  for (var k = 0; k < 40; k++) {
    final (x0, x1, y0, y1) = outline();
    final out = [-x0, x1, -y0, y1].reduce(math.max);
    if (out <= (1 + fill) / 2) break;
    dist *= 1.02;
  }
  cam.position = Vector3(px, py, mid.z + dist);
  return cam;
}

/// The thing [root] holds, turned by [turn], as an icon [size] pixels
/// square on a transparent background, as a PNG.
Future<Uint8List> iconPng(
  Node root,
  Quaternion turn,
  RenderOptions render, {
  int size = inventoryIconSize,
}) async {
  final stand = Node(name: 'icon', rotation: turn, children: [root]);
  final scene = Scene(sky: 0x00000000, fogNear: 50, fogFar: 90)
    ..root.add(stand);
  final img = await renderPicture(
    GpuRenderer(),
    scene,
    iconCamera(scene.root),
    render.copyWith(fog: false),
    size,
    size,
  );
  final png = await pngOf(img);
  // (Never drawn on screen: safe to free at once.)
  img.dispose();
  return png;
}

/// The icon turn of a weapon: a sword (or anything held in the hand)
/// diagonal, tip to the top right; a shield from the front three-quarter.
Quaternion weaponIconTurn(WeaponModel m) {
  if (m.type.carry == WeaponCarry.rightHand) {
    // (Built along z: stood blade up first, as on the turntable.)
    return iconTurn(yaw: swordIconYaw, roll: -math.pi / 4) *
        Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
  }
  return iconTurn(yaw: shieldIconYaw, pitch: shieldIconPitch);
}

/// [m]'s inventory icon in [render] (the creator's look), as a PNG.
Future<Uint8List> weaponIconPng(
  WeaponModel m,
  RenderOptions render, {
  int size = inventoryIconSize,
}) => GraphicsSafety.gpuWork(() async {
  final w = await instantiateWeapon(m);
  try {
    return await iconPng(w.node, weaponIconTurn(m), render, size: size);
  } finally {
    w.dispose();
  }
});

/// [m]'s inventory icon in [render], as a PNG: the item alone (no carton
/// or opener), turned as its own [IconView] says.
Future<Uint8List> itemIconPng(
  ItemModel m,
  RenderOptions render, {
  int size = inventoryIconSize,
}) => GraphicsSafety.gpuWork(() async {
  final v = await instantiateItem(m);
  try {
    final nodes = v.root.children;
    for (var i = 0; i < m.pieces.length && i < nodes.length; i++) {
      if (m.pieces[i].carrier) nodes[i].visible = false;
    }
    final i = m.iconView;
    final turn = iconTurn(yaw: i.yaw, pitch: i.pitch, roll: i.roll);
    return await iconPng(v.root, turn, m.options(render), size: size);
  } finally {
    v.dispose();
  }
});
