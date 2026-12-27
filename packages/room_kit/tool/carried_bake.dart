// Bakes the Room Creator's pocket things (a pager, a cassette player, a
// disposable camera, handheld games) for the Item Creator, so each is one
// model in both: item_kit cannot build a room object (room_kit depends on
// item_kit), so its triangles, colours and pictures are kept in
// packages/item_kit/lib/src/carried.g.dart, in each of its colourways, and
// item_kit's carried.dart builds the item from them.
//
// Triangles no one can see from outside (a chip's underside on its board)
// are left out: an item is small and carried by many.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart';

const carriedFile = '../item_kit/lib/src/carried.g.dart';

/// The room objects a character picks up: the item's kind, the object,
/// and how far the object is turned from square on (undone here).
const carriedObjects = <(String, String, double)>[
  ('pager', 'ctPager', -0.25),
  ('cassettePlayer', 'ctWalkman', 0.2),
  ('disposableCamera', 'ctDisposable', 0.25),
  ('handheldGame', 'hhClassic', 0.32),
  ('tallHandheld', 'hhTall', 0.18),
];

/// Of an object that is more than the thing itself (the player's cord and
/// headphones), the box its pieces must lie in, across (x, once turned)
/// and up.
const carriedWithin = {'cassettePlayer': (-0.15, -0.012, 0.094)};

/// [tris] less every joined-up piece that reaches out of [box].
List<_Tri> _within(List<_Tri> tris, (double, double, double)? box) {
  if (box == null) return tris;
  final root = <String, String>{};
  String key(Vector3 p) =>
      [for (var a = 0; a < 3; a++) (p[a] * 1e6).round()].join(' ');
  String find(String k) {
    var r = k;
    while (root[r] != null && root[r] != r) {
      r = root[r]!;
    }
    return root[k] = r;
  }

  for (final t in tris) {
    final a = find(key(t.p[0]));
    for (final p in t.p.skip(1)) {
      root[find(key(p))] = find(a);
    }
  }
  final out = {
    for (final t in tris)
      if (t.p.any((p) => p.x < box.$1 || p.x > box.$2 || p.y > box.$3))
        find(key(t.p[0])),
  };
  return [
    for (final t in tris)
      if (!out.contains(find(key(t.p[0])))) t,
  ];
}

/// An item's most triangles (item_kit's plain_test.dart): a colourway over
/// it would stay a room object only.
const carriedMost = 1400;

class _Tri {
  _Tri(this.p, this.uv, this.tex, this.colour, this.clear);
  final List<Vector3> p;
  final List<(double, double)> uv;
  final String? tex;
  final int colour;
  final bool clear;
  Vector3 get n => (p[1] - p[0]).cross(p[2] - p[0]);
}

List<_Tri> _trisOf(RoomObjectType t, String? way, double yaw) {
  final m = buildRoomModel(
    RoomDesign(
      name: 'bake',
      width: 4,
      depth: 4,
      objects: [PlacedObject(id: 'x', x: 1, z: 1, type: t.id, colourway: way)],
    ),
  );
  final turn = Matrix4.rotationY(-yaw);
  final out = <_Tri>[];
  for (final part in m.objectPart('x')!.all) {
    final mesh = part.mesh;
    if (mesh == null) continue;
    final mat = part.material, colon = mat.indexOf(':');
    for (var i = 0; i < mesh.indices.length; i += 3) {
      final ix = [for (var k = 0; k < 3; k++) mesh.indices[i + k]];
      out.add(
        _Tri(
          [
            for (final j in ix)
              turn.transformed3(
                Vector3(
                  mesh.positions[j * 3],
                  mesh.positions[j * 3 + 1],
                  mesh.positions[j * 3 + 2],
                ),
              ),
          ],
          [for (final j in ix) (mesh.uvs[j * 2], mesh.uvs[j * 2 + 1])],
          colon < 0 ? null : mat.substring(colon + 1),
          mesh.colors![ix[0]],
          mat == 'clear',
        ),
      );
    }
  }
  return out;
}

/// Which of [tris] can be seen from somewhere outside: drawn from 24
/// turns at 7 heights, through the clear ones.
List<bool> _seen(List<_Tri> tris) {
  const size = 360;
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  for (final t in tris) {
    for (final p in t.p) {
      for (var a = 0; a < 3; a++) {
        lo[a] = math.min(lo[a], p[a]);
        hi[a] = math.max(hi[a], p[a]);
      }
    }
  }
  final mid = (lo + hi) / 2, k = size / ((hi - lo).length * 1.02);
  final seen = List.filled(tris.length, false);
  final z = Float64List(size * size), id = Int32List(size * size);
  void draw(int i, Vector3 r, Vector3 u, Vector3 f, bool solid) {
    final s = [
      for (final p in tris[i].p)
        (
          (p - mid).dot(r) * k + size / 2,
          (p - mid).dot(u) * k + size / 2,
          (p - mid).dot(f),
        ),
    ];
    final (ax, ay, az) = s[0];
    final (bx, by, bz) = s[1];
    final (cx, cy, cz) = s[2];
    final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (area.abs() < 1e-9) return;
    final x0 = math.max(0, [ax, bx, cx].reduce(math.min).floor());
    final x1 = math.min(size - 1, [ax, bx, cx].reduce(math.max).ceil());
    final y0 = math.max(0, [ay, by, cy].reduce(math.min).floor());
    final y1 = math.min(size - 1, [ay, by, cy].reduce(math.max).ceil());
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final px = x + 0.5, py = y + 0.5;
        final w1 = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / area;
        final w2 = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / area;
        if (w1 < 0 || w2 < 0 || w1 + w2 > 1) continue;
        final d = az + (bz - az) * w1 + (cz - az) * w2;
        final at = y * size + x;
        if (d <= z[at]) continue;
        if (solid) {
          z[at] = d;
          id[at] = i;
        } else {
          seen[i] = true;
        }
      }
    }
  }

  for (final pitch in const [-1.55, -1.0, -0.5, 0.0, 0.5, 1.0, 1.55]) {
    for (var turn = 0; turn < 24; turn++) {
      final a = turn * math.pi / 12;
      // (Toward the eye, right, up.)
      final f = Vector3(
        math.sin(a) * math.cos(pitch),
        math.sin(pitch),
        math.cos(a) * math.cos(pitch),
      );
      final r = Vector3(math.cos(a), 0, -math.sin(a)), u = f.cross(r);
      z.fillRange(0, z.length, -1e9);
      id.fillRange(0, id.length, -1);
      final facing = [
        for (var i = 0; i < tris.length; i++)
          if (tris[i].n.dot(f) > 0) i,
      ];
      for (final i in facing) {
        if (!tris[i].clear) draw(i, r, u, f, true);
      }
      for (final i in id) {
        if (i >= 0) seen[i] = true;
      }
      for (final i in facing) {
        if (tris[i].clear && !seen[i]) draw(i, r, u, f, false);
      }
    }
  }
  return seen;
}

/// carried.g.dart's text.
String bakeCarried({void Function(String s)? log}) {
  final data = <String, Object?>{};
  final pictures = <String, Object?>{};
  for (final (item, id, yaw) in carriedObjects) {
    final t = roomObjectType(id)!;
    final shapes = <Object?>[];
    final keys = <String>[];
    final ways = <String, Object?>{};
    // (What only a clear colourway shows is its inside: 2 in its look.)
    final own = <String>{};
    String place(_Tri q) => [
      for (final p in q.p)
        for (var a = 0; a < 3; a++) (p[a] * 1e5).round(),
    ].join(' ');
    for (final w in colourwaysOf(t)) {
      final all = _within(
        _trisOf(t, w.isOriginal ? null : w.id, yaw),
        carriedWithin[item],
      );
      final seen = _seen(all);
      final tris = [
        for (var i = 0; i < all.length; i++)
          if (seen[i]) all[i],
      ];
      log?.call('$item ${w.id}: ${tris.length} of ${all.length} triangles');
      if (tris.length > carriedMost) continue;
      // (Its groups: one look each, in the order they come.)
      final looks = <String, int>{};
      final pos = <int>[], uvs = <int>[], group = <int>[];
      final list = <Object?>[];
      for (final q in tris) {
        if (w.isOriginal) own.add(place(q));
        final kind = q.clear
            ? 1
            : own.contains(place(q))
            ? 0
            : 2;
        final key = '${q.tex} ${q.colour} $kind';
        group.add(
          looks.putIfAbsent(key, () {
            list.add([q.tex ?? '', q.colour, kind]);
            return list.length - 1;
          }),
        );
        // (Hundredths of a millimetre; thousandths of the picture.)
        for (final p in q.p) {
          pos.addAll([for (var a = 0; a < 3; a++) (p[a] * 1e5).round()]);
        }
        for (final (u, v) in q.uv) {
          uvs.addAll(
            q.tex == null ? [0, 0] : [(u * 1e3).round(), (v * 1e3).round()],
          );
        }
        final tex = q.tex;
        if (tex != null) {
          pictures.putIfAbsent(tex, () {
            final x = roomTextures[tex]!;
            return [x.w, x.h, x.pixels.toList()];
          });
        }
      }
      // (Colourways mostly share a shape: kept once.)
      final shape = [pos, uvs, group], text = jsonEncode(shape);
      var at = keys.indexOf(text);
      if (at < 0) {
        at = keys.length;
        keys.add(text);
        shapes.add(shape);
      }
      ways[w.id] = [at, list];
    }
    data[item] = {'object': id, 'shapes': shapes, 'ways': ways};
  }
  final packed = base64Encode(
    zlib.encode(
      utf8.encode(jsonEncode({'things': data, 'pictures': pictures})),
    ),
  );
  final out = StringBuffer(
    '// GENERATED by packages/room_kit/tool/carried_bake_test.dart from\n'
    '// room_kit: do not edit. (Read by carried.dart: zlib, then base64.)\n'
    'const carriedData =\n',
  );
  for (var i = 0; i < packed.length; i += 76) {
    out.writeln(
      "    '${packed.substring(i, math.min(i + 76, packed.length))}'",
    );
  }
  return '${out.toString().trimRight()};\n';
}
