/// Car Creator bodies as the Room Creator's arcade machines use them
/// (arcade_racers.dart: the back half of a car on a screen cabinet, a
/// scaled-down car as a kiddie ride).
///
/// room_kit cannot build a car (car_kit depends on room_kit), so each
/// body is built once by apps/character_creator/tool/arcade_car_bake_test.dart
/// and kept in arcade_cars.g.dart: its pieces as car_kit made them (shut,
/// undamaged) and its two pages in a few of the body's own colourways.
/// Here they are read back ([arcadeCar]) and set on an object, cut and
/// scaled ([addArcadeCar]). A car's own space: x forward, y up, z to its
/// right, metres, standing on y = 0.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'arcade_cars.g.dart';
import 'catalogue.dart';
import 'skater_art.dart' show RoomTexture;

/// One piece of a baked car: its mesh (round [position]), what it is
/// drawn with ([glass]: clear, tinted [tint]; [cabin]: the cabin page;
/// else the body page) and whether it is a road wheel.
class ArcadeCarPiece {
  ArcadeCarPiece(
    this.name,
    this.mesh,
    this.position, {
    required this.glass,
    required this.cabin,
    required this.wheel,
    required this.tint,
  });
  final String name;
  final Mesh mesh;
  final Vector3 position;
  final bool glass, cabin, wheel;
  final int tint;
}

/// A baked car: its pieces and its colourways (name, paint colour, the
/// body page and the cabin page, ARGB).
class ArcadeCar {
  ArcadeCar(this.body, this.pieces, this.pageSize, this.cabinSize, this.ways);
  final String body;
  final List<ArcadeCarPiece> pieces;
  final int pageSize, cabinSize;
  final List<(String, int, Uint32List, Uint32List)> ways;

  /// The texture ids of colourway [way]'s pages.
  String pageTex(int way) => 'ac_car_${body}_${way}_page';
  String cabinTex(int way) => 'ac_car_${body}_${way}_cabin';

  ArcadeCarPiece? piece(String name) {
    for (final p in pieces) {
      if (p.name == name) return p;
    }
    return null;
  }
}

/// The bodies baked.
List<String> get arcadeCarBodies => arcadeCarData.keys.toList();

final _cars = <String, ArcadeCar>{};

/// The baked car of body [body] (read once).
ArcadeCar arcadeCar(String body) => _cars[body] ??= _read(body);

ArcadeCar _read(String body) {
  final bytes = Uint8List.fromList(
    zlib.decode(base64Decode(arcadeCarData[body]!)),
  );
  final d = ByteData.sublistView(bytes);
  var at = 0;
  int u8() => d.getUint8(at++);
  int u16() => d.getUint16((at += 2) - 2, Endian.little);
  int i16() => d.getInt16((at += 2) - 2, Endian.little);
  int u32() => d.getUint32((at += 4) - 4, Endian.little);
  String str() {
    final n = u8();
    final s = utf8.decode(bytes.sublist(at, at + n));
    at += n;
    return s;
  }

  final pieces = <ArcadeCarPiece>[];
  final count = u16();
  for (var p = 0; p < count; p++) {
    final name = str();
    final kind = u8();
    final tint = u32();
    final pos = Vector3(i16() / 1e4, i16() / 1e4, i16() / 1e4);
    final n = u16();
    final coloured = u8() == 1;
    final positions = Float32List(n * 3), normals = Float32List(n * 3);
    final uvs = Float32List(n * 2);
    final colors = coloured ? Uint32List(n) : null;
    for (var i = 0; i < n; i++) {
      for (var a = 0; a < 3; a++) {
        positions[i * 3 + a] = i16() / 1e4;
      }
      for (var a = 0; a < 3; a++) {
        normals[i * 3 + a] = d.getInt8(at++) / 127;
      }
      for (var a = 0; a < 2; a++) {
        uvs[i * 2 + a] = u16() / 65535;
      }
      if (colors != null) colors[i] = u32();
    }
    final indices = Uint32List(u16());
    for (var i = 0; i < indices.length; i++) {
      indices[i] = u16();
    }
    pieces.add(
      ArcadeCarPiece(
        name,
        Mesh(
          positions: positions,
          normals: normals,
          uvs: uvs,
          indices: indices,
          colors: colors,
        ),
        pos,
        glass: kind & 0xF >= 2,
        cabin: kind & 0xF == 1,
        wheel: kind & 0x10 != 0,
        tint: tint,
      ),
    );
  }
  final page = u16(), cabin = u16();
  final ways = <(String, int, Uint32List, Uint32List)>[];
  final n = u8();
  Uint32List px(int size) {
    final out = Uint32List(size * size);
    for (var i = 0; i < out.length; i++) {
      out[i] = u32();
    }
    return out;
  }

  for (var i = 0; i < n; i++) {
    final label = str();
    final paint = u32();
    ways.add((label, paint, px(page), px(cabin)));
  }
  return ArcadeCar(body, pieces, page, cabin, ways);
}

/// The baked cars' pages as room textures (spread into roomTextures):
/// made from the data, no editable file (they are the Car Creator's
/// paint, not art slots).
Map<String, RoomTexture> get arcadeCarTextures => {
  for (final body in arcadeCarData.keys)
    for (var w = 0; w < _wayCounts[body]!; w++) ...{
      'ac_car_${body}_${w}_page': RoomTexture.made(
        'ac_car_${body}_${w}_page',
        _pageSizes[body]!.$1,
        _pageSizes[body]!.$1,
        () => arcadeCar(body).ways[w].$3,
      ),
      'ac_car_${body}_${w}_cabin': RoomTexture.made(
        'ac_car_${body}_${w}_cabin',
        _pageSizes[body]!.$2,
        _pageSizes[body]!.$2,
        () => arcadeCar(body).ways[w].$4,
      ),
    },
};

final _wayCounts = {
  for (final b in arcadeCarData.keys) b: arcadeCar(b).ways.length,
};
final _pageSizes = {
  for (final b in arcadeCarData.keys)
    b: (arcadeCar(b).pageSize, arcadeCar(b).cabinSize),
};

/// [m] (already in the car's space) with what lies on the far side of
/// each plane of [cuts] cut away: a plane is (axis 0..2, where, keep:
/// -1 below, 1 above). Cut edges are left open (what the car is joined
/// to covers them).
Mesh? _clip(Mesh m, List<(int, double, int)> cuts) {
  var tris = <List<_V>>[
    for (var i = 0; i < m.indices.length; i += 3)
      [for (var j = 0; j < 3; j++) _V.of(m, m.indices[i + j])],
  ];
  for (final (axis, where, keep) in cuts) {
    final next = <List<_V>>[];
    for (final t in tris) {
      double d(_V v) => (v.p[axis] - where) * keep;
      final inside = [for (final v in t) d(v) >= 0];
      final n = inside.where((e) => e).length;
      if (n == 3) {
        next.add(t);
        continue;
      }
      if (n == 0) continue;
      // (The polygon left of the triangle, walked in order.)
      final poly = <_V>[];
      for (var i = 0; i < 3; i++) {
        final a = t[i], b = t[(i + 1) % 3];
        if (inside[i]) poly.add(a);
        if (inside[i] != inside[(i + 1) % 3]) {
          poly.add(_V.mix(a, b, d(a) / (d(a) - d(b))));
        }
      }
      for (var i = 1; i + 1 < poly.length; i++) {
        next.add([poly[0], poly[i], poly[i + 1]]);
      }
    }
    tris = next;
  }
  if (tris.isEmpty) return null;
  final n = tris.length * 3;
  final positions = Float32List(n * 3), normals = Float32List(n * 3);
  final uvs = Float32List(n * 2);
  final colors = m.colors == null ? null : Uint32List(n);
  var i = 0;
  for (final t in tris) {
    for (final v in t) {
      positions.setAll(i * 3, v.p);
      normals.setAll(i * 3, v.n);
      uvs.setAll(i * 2, v.uv);
      if (colors != null) colors[i] = v.c;
      i++;
    }
  }
  return Mesh(
    positions: positions,
    normals: normals,
    uvs: uvs,
    indices: Uint32List.fromList([for (var j = 0; j < n; j++) j]),
    colors: colors,
  );
}

class _V {
  _V(this.p, this.n, this.uv, this.c);
  factory _V.of(Mesh m, int i) => _V(
    [m.positions[i * 3], m.positions[i * 3 + 1], m.positions[i * 3 + 2]],
    [m.normals[i * 3], m.normals[i * 3 + 1], m.normals[i * 3 + 2]],
    [m.uvs[i * 2], m.uvs[i * 2 + 1]],
    m.colors?[i] ?? 0xFFFFFFFF,
  );
  factory _V.mix(_V a, _V b, double t) {
    List<double> l(List<double> x, List<double> y) => [
      for (var i = 0; i < x.length; i++) x[i] + (y[i] - x[i]) * t,
    ];
    int ch(int s) =>
        (((a.c >> s) & 0xFF) + (((b.c >> s) & 0xFF) - ((a.c >> s) & 0xFF)) * t)
            .round();
    return _V(
      l(a.p, b.p),
      l(a.n, b.n),
      l(a.uv, b.uv),
      (ch(24) << 24) | (ch(16) << 16) | (ch(8) << 8) | ch(0),
    );
  }
  final List<double> p, n, uv;
  final int c;
}

/// Sets car [car] (colourway [way]) on [k]: the pieces [keep] answers
/// true for (null: all), cut by [cuts] (planes in the car's own space:
/// axis 0 x forward, 1 y up, 2 z right; where; keep -1 below or 1
/// above), then scaled by [scale] and stood with the car's origin at
/// [at], its front toward the object's +z (the object's x is the car's
/// left). Glass goes to the `clear` group, the rest to [group].
void addArcadeCar(
  ShapeKit k,
  ArcadeCar car,
  int way, {
  bool Function(ArcadeCarPiece p)? keep,
  List<(int, double, int)> cuts = const [],
  double scale = 1,
  Vector3? at,
  String group = 'body',
}) {
  final o = at ?? Vector3.zero();
  for (final p in car.pieces) {
    if (keep != null && !keep(p)) continue;
    // Into the car's space, cut, then into the object's.
    final src = p.mesh;
    final n = src.vertexCount;
    final moved = Float32List(n * 3);
    for (var i = 0; i < n; i++) {
      moved[i * 3] = src.positions[i * 3] + p.position.x;
      moved[i * 3 + 1] = src.positions[i * 3 + 1] + p.position.y;
      moved[i * 3 + 2] = src.positions[i * 3 + 2] + p.position.z;
    }
    final inCar = Mesh(
      positions: moved,
      normals: src.normals,
      uvs: src.uvs,
      indices: src.indices,
      colors: src.colors,
    );
    final cut = cuts.isEmpty ? inCar : _clip(inCar, cuts);
    if (cut == null) continue;
    final m = cut.vertexCount;
    final positions = Float32List(m * 3), normals = Float32List(m * 3);
    for (var i = 0; i < m; i++) {
      positions[i * 3] = o.x - cut.positions[i * 3 + 2] * scale;
      positions[i * 3 + 1] = o.y + cut.positions[i * 3 + 1] * scale;
      positions[i * 3 + 2] = o.z + cut.positions[i * 3] * scale;
      normals[i * 3] = -cut.normals[i * 3 + 2];
      normals[i * 3 + 1] = cut.normals[i * 3 + 1];
      normals[i * 3 + 2] = cut.normals[i * 3];
    }
    final mesh = Mesh(
      positions: positions,
      normals: normals,
      uvs: cut.uvs,
      indices: cut.indices,
      colors: cut.colors,
    );
    if (p.glass) {
      k.mesh(mesh, p.tint, group: group == 'body' ? 'clear' : group);
    } else {
      k.mesh(
        mesh,
        0xFFFFFFFF,
        group: group,
        tex: p.cabin ? car.cabinTex(way) : car.pageTex(way),
        map: const TexMap.mesh(),
      );
    }
  }
}

/// The longest side of [m]'s bounds (a quick size, for tests).
double arcadeCarSpan(ArcadeCar car) {
  var lo = 1e9, hi = -1e9;
  for (final p in car.pieces) {
    for (var i = 0; i < p.mesh.positions.length; i += 3) {
      lo = math.min(lo, p.mesh.positions[i] + p.position.x);
      hi = math.max(hi, p.mesh.positions[i] + p.position.x);
    }
  }
  return hi - lo;
}
