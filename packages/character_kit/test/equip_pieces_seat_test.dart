// What a top's piece must not hold (EXPORTS.md, "Equip set"): the base
// set's own tops paint the seat (shorts or trousers, in the bottoms'
// colours) from their hem down, and that seat is the bottoms' piece's,
// never the top's, or a player keeps those shorts under every pair of
// trousers it equips. And no garment piece keeps a lone fleck of cloth
// (a triangle or two of its paint across a seam, apart from the rest).
// And what is painted on the body (a belt, a chain, a bracelet, straps)
// holds only its own texels, never the top's or the bottoms' paint
// round it. On every body and size.
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

import 'bare_body_test.dart' show bareBases;

bool _near(int a, int b) {
  for (final s in const [16, 8, 0]) {
    if ((((a >> s) & 255) - ((b >> s) & 255)).abs() > 12) return false;
  }
  return true;
}

/// How many of [p]'s triangles show [seat] (the colour of the bottoms a
/// piece is cut over) at their middle.
int _seatTriangles(EquipPiece p, int seat) {
  final m = p.mesh.mesh, uv = m.uvs, ix = m.indices;
  final w = p.textureWidth, h = p.textureHeight;
  var n = 0;
  for (var t = 0; t < m.triangleCount; t++) {
    var u = 0.0, v = 0.0;
    for (var k = 0; k < 3; k++) {
      u += uv[ix[t * 3 + k] * 2] / 3;
      v += uv[ix[t * 3 + k] * 2 + 1] / 3;
    }
    final x = (u * w).floor().clamp(0, w - 1);
    final y = (v * h).floor().clamp(0, h - 1);
    if (_near(p.texture[y * w + x], seat)) n++;
  }
  return n;
}

/// The bits of [p] on the arms and legs apart from the rest (triangles
/// joined by a shared corner, to the half millimetre) of fewer than
/// [loneCloth] triangles: how many of its triangles are in them. (Small
/// bits on the trunk are a garment's own: buttons, a zip's pull.)
int _lone(EquipPiece p) {
  final m = p.mesh.mesh, pos = m.positions, ix = m.indices;
  final n = m.triangleCount;
  final up = List<int>.generate(n, (i) => i);
  int find(int i) {
    while (up[i] != i) {
      up[i] = up[up[i]];
      i = up[i];
    }
    return i;
  }

  final at = <String, int>{};
  for (var t = 0; t < n; t++) {
    for (var k = 0; k < 3; k++) {
      final v = ix[t * 3 + k];
      final key = [for (var a = 0; a < 3; a++) (pos[v * 3 + a] * 2000).round()]
          .join(',');
      final o = at[key];
      if (o == null) {
        at[key] = t;
      } else {
        up[find(o)] = find(t);
      }
    }
  }
  final size = <int, int>{};
  for (var t = 0; t < n; t++) {
    size[find(t)] = (size[find(t)] ?? 0) + 1;
  }
  return [
    for (var t = 0; t < n; t++)
      if (size[find(t)]! < loneCloth &&
          !bareTrunkZones.contains(p.triangleZones[t]))
        t,
  ].length;
}

/// Colours no garment has, for the top and the bottoms.
const _topProbe = 0xFF12E8F0, _bottomProbe = 0xFFF01CC8;

/// How many of [p]'s triangles show, at their middle or half way to a
/// corner, an opaque texel of [colour].
int _showing(EquipPiece p, int colour) {
  final m = p.mesh.mesh, uv = m.uvs, ix = m.indices;
  final w = p.textureWidth, h = p.textureHeight;
  var n = 0;
  for (var t = 0; t < m.triangleCount; t++) {
    final c = [for (var k = 0; k < 3; k++) ix[t * 3 + k]];
    final mu = c.map((i) => uv[i * 2]).reduce((a, b) => a + b) / 3;
    final mv = c.map((i) => uv[i * 2 + 1]).reduce((a, b) => a + b) / 3;
    for (final (u, v) in [
      (mu, mv),
      for (final i in c) ((mu + uv[i * 2]) / 2, (mv + uv[i * 2 + 1]) / 2),
    ]) {
      final x = (u * w).floor().clamp(0, w - 1);
      final y = (v * h).floor().clamp(0, h - 1);
      final texel = p.texture[y * w + x];
      if (texel >>> 24 != 0 && _near(texel, colour)) {
        n++;
        break;
      }
    }
  }
  return n;
}

void main() {
  final bases = bareBases();

  test('a top piece holds none of the bottoms\' seat', () {
    for (final (name, d) in bases) {
      // (A top is cut over boxer shorts: their colour is the seat's.)
      final seat = bareBodyDesign(
        d,
        Underclothes.boxerShorts,
      ).toSpec().inScope(ColorScope.bottom).palette.bottom;
      for (final top in FacetParts.fitting(PartSlot.top, d.body)) {
        final p = equipPiece(d.copyWith(top: top.id), pieceTop);
        if (p == null) continue;
        expect(_seatTriangles(p, seat), 0, reason: '${top.id} on $name');
      }
    }
  });

  test('no lone flecks of cloth in a top, jacket or bottoms', () {
    for (final (name, d) in bases) {
      for (final top in FacetParts.fitting(PartSlot.top, d.body)) {
        final p = equipPiece(d.copyWith(top: top.id), pieceTop);
        if (p == null) continue;
        expect(_lone(p), 0, reason: '${top.id} on $name');
      }
      for (final b in FacetParts.fitting(PartSlot.bottom, d.body)) {
        final p = equipPiece(d.copyWith(bottom: b.id), pieceBottoms);
        if (p == null) continue;
        expect(_lone(p), 0, reason: '${b.id} on $name');
      }
    }
  });

  test('what is painted on the body holds only its own texels', () {
    for (final (name, d0) in bases) {
      final d = d0.copyWith(
        colors: {
          ...d0.colors,
          ColorScope.key(ColorScope.top, ColorChannel.top): _topProbe,
          ColorScope.key(ColorScope.top, ColorChannel.topShade): _topProbe,
          ColorScope.key(ColorScope.bottom, ColorChannel.bottom): _bottomProbe,
          ColorScope.key(ColorScope.bottom, ColorChannel.bottomShade):
              _bottomProbe,
        },
      );
      for (final slot in const [
        PartSlot.waist,
        PartSlot.neck,
        PartSlot.wrists,
      ]) {
        for (final a in FacetParts.fitting(slot, d.body)) {
          final worn = d.copyWith(accessories: {...d.accessories, slot: a.id});
          if (worn.validate().isNotEmpty || a.id == necklacesPartId) continue;
          final p = equipPiece(worn, slot.name);
          if (p == null) continue;
          final why = '${a.id} on $name';
          expect(_showing(p, _topProbe), 0, reason: '$why: the top');
          expect(_showing(p, _bottomProbe), 0, reason: '$why: the bottoms');
        }
      }
    }
  });

  test('a piece worn below the neck holds nothing of the head', () {
    // (A hair with a cap of its own built it into every accessory piece.)
    for (final (name, d) in bases) {
      for (final slot in const [
        PartSlot.waist,
        PartSlot.wrists,
        PartSlot.hands,
      ]) {
        final a = FacetParts.fitting(slot, d.body).first;
        final p = equipPiece(
          d.copyWith(accessories: {...d.accessories, slot: a.id}),
          slot.name,
        );
        if (p == null) continue;
        final head = p.triangleZones.where(
          (z) => z.startsWith('head') || z.startsWith('neck'),
        );
        expect(head, isEmpty, reason: '${a.id} on $name');
      }
    }
  });

  test('a belt never takes the flare of a hem over it', () {
    // (A long, boxy tee hides the belt under its hem: the hem's underside
    // takes the rows the belt is painted on. Worn with it, a belt holds no
    // more that faces down than with the base's own top: a buckle's own
    // underside, no flare.)
    int down(EquipPiece p) {
      final m = p.mesh.mesh;
      var n = 0;
      for (var t = 0; t < m.triangleCount; t++) {
        final v = [0.0, 0.0, 0.0];
        for (var k = 0; k < 3; k++) {
          final i = m.indices[t * 3 + k];
          for (var q = 0; q < 3; q++) {
            v[q] += m.normals[i * 3 + q];
          }
        }
        final len = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
        if (len > 0 && v[1] / len < -0.6) n++;
      }
      return n;
    }

    for (final (name, d0) in bases) {
      for (final a in FacetParts.fitting(PartSlot.waist, d0.body)) {
        final own = d0.copyWith(
          accessories: {...d0.accessories, PartSlot.waist: a.id},
        );
        final boxy = own.copyWith(top: 'tee_boxy_oversized');
        if (own.validate().isNotEmpty || boxy.validate().isNotEmpty) continue;
        final p = equipPiece(boxy, PartSlot.waist.name);
        if (p == null) continue;
        final q = equipPiece(own, PartSlot.waist.name);
        expect(
          down(p),
          lessThanOrEqualTo(q == null ? 0 : down(q)),
          reason: '${a.id} on $name',
        );
      }
    }
  });
}
