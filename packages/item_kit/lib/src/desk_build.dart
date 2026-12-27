/// Builds a desk toy resting on Y = 0, its front toward +Z. The ray gun
/// vape is character_kit's own model ([buildDeskRayGun]: the same parts,
/// page and baked light it had as a wand), laid on its side: the side
/// away from the thumb down, the barrel along +X, the grip toward the
/// front. Its see-through parts (the glass cartridge that is its barrel)
/// stay see-through.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart'
    show FacetLook, WeaponModel, buildDeskRayGun;
import 'package:engine3d/engine3d.dart';

import 'design.dart';
import 'kit_build.dart';
import 'model.dart';
import 'paint.dart' show premultiply;

/// [d] (a desk toy) as a model.
ItemModel buildDeskToy(GameItemDesign d, FacetLook look) {
  final colourway = d.part('deskColourway', 'pearl');
  final w = buildDeskRayGun(colourway);
  // Wand frame (x across the fist, y toward the wrist: the barrel, z out
  // of the top of the fist) to the desk's: X = y, Y = x, Z = -z.
  Vector3 turn(double x, double y, double z) => Vector3(y, x, -z);
  var lo = Vector3.all(double.infinity);
  final p = w.mesh.positions;
  for (var i = 0; i < p.length; i += 3) {
    final v = turn(p[i], p[i + 1], p[i + 2]);
    lo = Vector3(math.min(lo.x, v.x), math.min(lo.y, v.y), math.min(lo.z, v.z));
  }
  var hi = Vector3.all(-double.infinity);
  for (var i = 0; i < p.length; i += 3) {
    final v = turn(p[i], p[i + 1], p[i + 2]);
    hi = Vector3(math.max(hi.x, v.x), math.max(hi.y, v.y), math.max(hi.z, v.z));
  }
  // (Centred over the origin, resting on Y = 0.)
  final shift = Vector3(-(lo.x + hi.x) / 2, -lo.y, -(lo.z + hi.z) / 2);
  final pieces = _pieces(w, (x, y, z) => turn(x, y, z) + shift);
  final (blo, bhi) = piecesBounds(pieces);
  final mid = (blo + bhi) / 2;
  final size = bhi - blo;
  final big = math.max(size.x, math.max(size.y, size.z));
  final shots = {
    ...shotsOf(
      blo,
      bhi,
      blo,
      bhi,
      detail: (mid, big * 0.7),
      end: (mid, big * 1.1),
    ),
    // (Lying flat, it is seen from above as it sits on a desk.)
    'item': ItemShot(mid, big * 1.15, -0.75, 0.35),
    'full': ItemShot(mid, big * 1.2, -0.75, 0.35),
  };
  final info = ItemInfo(
    family: 'desk',
    material: 'plastic',
    hold: mid,
    holdRadius: size.y / 2,
    bounds: (blo, bhi),
    points: {
      'top': Vector3(mid.x, bhi.y, mid.z),
      'bottom': Vector3(mid.x, blo.y, mid.z),
      'middle': mid,
    },
    game: {
      'itemKind': d.part('deskToy', 'rayGun'),
      'use': 'decor',
      // (For show: not a weapon, not a vape wand a figure draws on.)
      'usable': false,
      'colourway': w.colors.id,
      'restsOn': 'side',
      'lengthMm': (size.x * 10000).round() / 10,
    },
  );
  final page = Uint32List.fromList(w.page);
  premultiply(page);
  final clear = w.clear.isEmpty ? null : w.clear.first.$3.look;
  return ItemModel(
    design: d,
    look: look,
    pieces: pieces,
    page: page,
    pageSize: WeaponModel.pageW,
    info: info,
    shots: shots,
    room: null,
    placing: Placing.none,
    clearBody: clear,
    clarity: clear == null ? 'opaque' : 'clear',
    frosted: false,
  );
}

/// [w]'s mesh moved by [to], cut into its solid triangles ('rayGun') and
/// its see-through ones ('glass': the first clear kind as the body's
/// clear look, any other as glass).
List<ItemPiece> _pieces(
  WeaponModel w,
  Vector3 Function(double x, double y, double z) to,
) {
  final m = w.mesh;
  final p = m.positions, n = m.normals;
  final pos = Float32List(p.length), nor = Float32List(n.length);
  for (var i = 0; i < p.length; i += 3) {
    final v = to(p[i], p[i + 1], p[i + 2]);
    pos
      ..[i] = v.x
      ..[i + 1] = v.y
      ..[i + 2] = v.z;
    // (A turn only: X = y, Y = x, Z = -z.)
    nor
      ..[i] = n[i + 1]
      ..[i + 1] = n[i]
      ..[i + 2] = -n[i + 2];
  }
  final so = m.sortOffsets;
  Float32List? offsets(int from, int count) {
    if (so == null) return null;
    final out = Float32List(count * 3);
    for (var t = 0; t < count; t++) {
      final k = (from + t) * 3;
      out
        ..[t * 3] = so[k + 1]
        ..[t * 3 + 1] = so[k]
        ..[t * 3 + 2] = -so[k + 2];
    }
    return out;
  }

  // (X = y, Y = x, Z = -z is a half turn, not a mirror: the triangles
  // keep their winding.)
  Mesh range(int from, int count) => Mesh(
    positions: pos,
    normals: nor,
    uvs: m.uvs,
    colors: m.colors,
    indices: Uint32List.fromList([
      for (var t = from; t < from + count; t++) ...[
        m.indices[t * 3],
        m.indices[t * 3 + 1],
        m.indices[t * 3 + 2],
      ],
    ]),
    sortOffsets: offsets(from, count),
  );

  final total = m.triangleCount;
  final solid = w.clear.isEmpty ? total : w.clear.first.$1;
  return [
    ItemPiece('rayGun', range(0, solid), Surf.solid),
    for (final (i, (start, count, _)) in w.clear.indexed)
      ItemPiece(
        i == 0 ? 'glass' : 'glass$i',
        range(start, count),
        i == 0 ? Surf.body : Surf.gem,
      ),
  ];
}
