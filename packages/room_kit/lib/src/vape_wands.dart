/// The Weapon Creator's vapes in room objects (the packaging, the
/// cartridge stand): a built-in vape wand ([buildWeaponModel]) taken as
/// it is, its page as a room texture ([vapeWandTextures]) and its
/// triangles as meshes (solid, and its see-through glass or plastic on
/// its own), whole or only some of its slots (a cartridge and its
/// mouthpiece). The weapon code is only read, never changed.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show WeaponDesign, WeaponModel, WeaponSlot, buildWeaponModel, swordSeat;
import 'package:engine3d/engine3d.dart';

import 'skater_art.dart' show RoomTexture;

/// The wands the room objects show: (type, colourway).
const vapeWands = [
  ('steelPen', 'steel'),
  ('steelPen', 'gold'),
  ('steelPen', 'pearl'),
  ('steelPen', 'gunmetal'),
];

final _models = <String, WeaponModel>{};

/// The built wand [type] in [colourway].
WeaponModel vapeWand(String type, String colourway) =>
    _models['$type/$colourway'] ??= buildWeaponModel(
      WeaponDesign(type, colourway),
    )!;

/// The room texture of a wand's page.
String vapeWandTex(String type, String colourway) =>
    'vp_wand_${type}_$colourway';

/// Every shown wand's page.
final Map<String, RoomTexture> vapeWandTextures = {
  for (final (t, c) in vapeWands)
    vapeWandTex(t, c): RoomTexture.made(
      vapeWandTex(t, c),
      WeaponModel.pageW,
      WeaponModel.pageH,
      () => vapeWand(t, c).page,
    ),
};

/// A cartridge with its mouthpiece.
const cartSlots = {WeaponSlot.cart, WeaponSlot.tip};

/// [w]'s triangles in [slots] (all: null), stood up (the wand's +z, its
/// mouthpiece's way, turned to +y), centred over the origin with its
/// bottom on y = 0: (solid, see-through or null, (half width, height)).
(Mesh, Mesh?, (double, double)) vapeMeshes(
  WeaponModel w, {
  Set<WeaponSlot>? slots,
}) {
  final m = w.mesh;
  bool keep(int t) =>
      slots == null || slots.contains(w.pieces[w.trianglePieces[t]].slot);
  bool clear(int t) => w.clear.any((r) => t >= r.$1 && t < r.$1 + r.$2);
  // (A wand is modelled slanted as it lies in the hand, by [swordSeat]:
  // that is taken out again, so it stands straight. Then x stays, z
  // becomes y, y becomes -z.)
  final cs = math.cos(swordSeat), sn = math.sin(swordSeat);
  Vector3 stood(List<double> of, int i) {
    final y = of[i * 3 + 1], z = of[i * 3 + 2];
    return Vector3(of[i * 3], y * sn + z * cs, z * sn - y * cs);
  }

  Vector3 at(int i) => stood(m.positions, i);
  var x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9, z0 = 1e9, z1 = -1e9;
  for (var t = 0; t < m.triangleCount; t++) {
    if (!keep(t)) continue;
    for (var k = 0; k < 3; k++) {
      final v = at(m.indices[t * 3 + k]);
      x0 = math.min(x0, v.x);
      x1 = math.max(x1, v.x);
      y0 = math.min(y0, v.y);
      y1 = math.max(y1, v.y);
      z0 = math.min(z0, v.z);
      z1 = math.max(z1, v.z);
    }
  }
  final shift = Vector3(-(x0 + x1) / 2, -y0, -(z0 + z1) / 2);
  Mesh? build(bool see) {
    final b = MeshBuilder();
    var any = false;
    for (var t = 0; t < m.triangleCount; t++) {
      if (!keep(t) || clear(t) != see) continue;
      any = true;
      final ids = <int>[];
      for (var k = 0; k < 3; k++) {
        final i = m.indices[t * 3 + k];
        final v = at(i) + shift, n = stood(m.normals, i);
        ids.add(
          b.vertex(
            v.x,
            v.y,
            v.z,
            n.x,
            n.y,
            n.z,
            m.uvs[i * 2],
            m.uvs[i * 2 + 1],
          ),
        );
      }
      b.triangle(ids[0], ids[1], ids[2]);
    }
    return any ? b.build() : null;
  }

  final half = math.max(x1 - x0, z1 - z0) / 2;
  return (build(false)!, build(true), (half, y1 - y0));
}
