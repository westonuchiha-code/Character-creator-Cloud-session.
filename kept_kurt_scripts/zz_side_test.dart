// Long hair over what is worn on the back (a hood, a thick jacket, a roll
// neck), with and without a hat that comes low: it lies over it, and never
// goes in under the cloth to come out again below.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _P = (double, double, double);

// A 4 mm grid, 32 cm wide and 60 cm down from the ears.
const _step = 0.004, _wide = 80, _tall = 150;

/// Its corners as drawn and as exported (fitted to its skeleton).
List<_P> _placed(RealisticBody b) =>
    b.ps2!.place(b.spec, shape: b.design.shape, tweaks: b.design.tweaks).$1;

/// What is seen from [deg] round on that grid: 1 hair, 2 cloth, 3 the rest;
/// where there is hair at all; how near what is seen is, and the hair.
typedef _View = ({
  Uint8List what,
  Uint8List hair,
  Float32List depth,
  Float32List hairDepth,
});

_View _seenFrom(RealisticBody body, List<_P> at, double deg) {
  final low = body.ps2!, f = low.f;
  final top = f.chinY + 0.35 * f.headH;
  final a = deg * math.pi / 180, sx = math.sin(a), cz = math.cos(a);
  final depth = Float32List(_wide * _tall)..fillRange(0, _wide * _tall, -9);
  final behind = Float32List.fromList(depth);
  final what = Uint8List(_wide * _tall), hair = Uint8List(_wide * _tall);
  void cast(PSheet s, int id) {
    final t = low.triangles(s, at);
    _P seen(_P p) {
      final d = p.$3 - f.headZ;
      return (p.$1 * cz - d * sx, p.$2, p.$1 * sx + d * cz);
    }

    for (var i = 0; i < t.length; i += 3) {
      final face = [for (var k = 0; k < 3; k++) at[s.ids[t[i + k]]]];
      // (Hair in front of the shoulder is another part of it.)
      if (id == 1 && face.any((p) => p.$3 > f.headZ - 0.03)) continue;
      final p = seen(face[0]), q = seen(face[1]), r = seen(face[2]);
      final area =
          (q.$1 - p.$1) * (r.$2 - p.$2) - (r.$1 - p.$1) * (q.$2 - p.$2);
      if (area.abs() < 1e-12) continue;
      int across(double x) => ((x + 0.16) / _step).floor().clamp(0, _wide - 1);
      int down(double y) => ((top - y) / _step).floor().clamp(0, _tall - 1);
      final ys = [p.$2, q.$2, r.$2], xs = [p.$1, q.$1, r.$1];
      if (ys.reduce(math.min) > top) continue;
      for (
        var gy = down(ys.reduce(math.max));
        gy <= down(ys.reduce(math.min));
        gy++
      ) {
        for (
          var gx = across(xs.reduce(math.min));
          gx <= across(xs.reduce(math.max));
          gx++
        ) {
          final x = (gx + 0.5) * _step - 0.16, y = top - (gy + 0.5) * _step;
          final u = ((q.$1 - x) * (r.$2 - y) - (r.$1 - x) * (q.$2 - y)) / area;
          final v = ((r.$1 - x) * (p.$2 - y) - (p.$1 - x) * (r.$2 - y)) / area;
          if (u < 0 || v < 0 || u + v > 1) continue;
          final z = p.$3 * u + q.$3 * v + r.$3 * (1 - u - v);
          final o = gy * _wide + gx;
          if (id == 1) {
            hair[o] = 1;
            behind[o] = math.max(behind[o], z);
          }
          if (z > depth[o]) {
            depth[o] = z;
            what[o] = id;
          }
        }
      }
    }
  }

  for (final s in low.hairSheets) {
    cast(s, 1);
  }
  for (final s in low.sheets) {
    cast(s, const {'trunk', 'arm', 'neck'}.contains(s.name) ? 2 : 3);
  }
  return (what: what, hair: hair, depth: depth, hairDepth: behind);
}

// (Before hair was laid over clothes, up to 66 cm2 in the middle and 41 at the sides.)
/// How much cloth lies across the hair (hair over it, hair under
/// it), seen from [deg] round, in cm2: down the middle of the back
/// (10 cm), and at the sides, where it parts round the neck and rests on the
/// shoulders.
(double, double) _band(RealisticBody body, List<_P> at, double deg) {
  final (:what, :hair, depth: _, hairDepth: _) = _seenFrom(body, at, deg);
  var middle = 0, edge = 0;
  for (var x = 0; x < _wide; x++) {
    var last = -1;
    for (var y = 0; y < _tall; y++) {
      if (what[y * _wide + x] != 1) continue;
      if (last >= 0 &&
          [for (var k = last + 1; k < y; k++) k * _wide + x]
              .every((o) => what[o] == 2 && hair[o] == 1)) {
        final out = y - last - 1;
        ((x + 0.5) * _step - 0.16).abs() < 0.05 ? middle += out : edge += out;
      }
      last = y;
    }
  }
  const cell = _step * _step * 1e4;
  return (middle * cell, edge * cell);
}

/// How much of a hood's or collar's standing rim comes out through the hair
/// it stands in (within 3 cm of it), seen from [deg] round, in cm2.
double _rimThrough(RealisticBody body, List<_P> at, double deg) {
  final v = _seenFrom(body, at, deg);
  final rows = (0.55 * body.ps2!.f.headH / _step).round();
  var n = 0;
  for (var o = 0; o < rows * _wide; o++) {
    if (v.what[o] != 2 || v.hair[o] != 1) continue;
    if (v.depth[o] - v.hairDepth[o] < 0.03) n++;
  }
  return n * _step * _step * 1e4;
}

/// [at] with the head tipped back by [deg], a third of it in the neck, each
/// corner following its joints as a game moves it.
List<_P> _lookingUp(RealisticBody body, List<_P> at, double deg) {
  final low = body.ps2!, f = low.f;
  _P tip(_P p, double deg, _P round) {
    final a = deg * math.pi / 180, c = math.cos(a), s = math.sin(a);
    final y = p.$2 - round.$2, z = p.$3 - round.$3;
    return (p.$1, round.$2 + y * c + z * s, round.$3 - y * s + z * c);
  }

  final neck = (0.0, f.neckY, f.headZ);
  final head = (0.0, f.chinY + 0.08 * f.headH, f.headZ);
  return [
    for (final (i, p) in at.indexed)
      () {
        final w = low.corners[i].weight;
        final n = tip(p, deg / 3, neck);
        final h = tip(n, deg * 2 / 3, tip(head, deg / 3, neck));
        final wn = w[FJ.neck] ?? 0, wh = w[FJ.head] ?? 0, o = 1 - wn - wh;
        return (
          p.$1 * o + n.$1 * wn + h.$1 * wh,
          p.$2 * o + n.$2 * wn + h.$2 * wh,
          p.$3 * o + n.$3 * wn + h.$3 * wh,
        );
      }(),
  ];
}

/// Every corner of the exported file's `hair` mesh.
List<_P> _inFile(Uint8List glb) {
  final data = ByteData.sublistView(glb);
  final n = data.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
  List<Map> of(String k) => (j[k] as List).cast<Map>();
  final node = of('nodes').singleWhere((n) => n['name'] == 'hair');
  final prims = (of('meshes')[node['mesh'] as int]['primitives'] as List);
  return [
    for (final p in prims.cast<Map>())
      ...() {
        final a = of('accessors')[(p['attributes'] as Map)['POSITION'] as int];
        final v = of('bufferViews')[a['bufferView'] as int];
        final from =
            28 +
            n +
            (v['byteOffset'] as int? ?? 0) +
            (a['byteOffset'] as int? ?? 0);
        final step = v['byteStride'] as int? ?? 12;
        double at(int i, int k) =>
            data.getFloat32(from + i * step + k * 4, Endian.little);
        return [
          for (var i = 0; i < (a['count'] as int); i++)
            (at(i, 0), at(i, 1), at(i, 2)),
        ];
      }(),
  ];
}

/// How much of each corner of the exported file's `hair` the head and neck
/// hold, for the corners behind the back below [under].
List<double> _heldByHead(Uint8List glb, double under, double behind) {
  final data = ByteData.sublistView(glb);
  final n = data.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
  List<Map> of(String k) => (j[k] as List).cast<Map>();
  final node = of('nodes').singleWhere((n) => n['name'] == 'hair');
  final joints = [
    for (final i in of('skins')[node['skin'] as int]['joints'] as List)
      of('nodes')[i as int]['name'],
  ];
  final out = <double>[];
  for (final p
      in (of('meshes')[node['mesh'] as int]['primitives'] as List)
          .cast<Map>()) {
    (int, int, int, int) open(String k) {
      final a = of('accessors')[(p['attributes'] as Map)[k] as int];
      final v = of('bufferViews')[a['bufferView'] as int];
      final type = a['componentType'] as int;
      final size = type == 5126 ? 4 : (type == 5123 ? 2 : 1);
      return (
        28 +
            n +
            (v['byteOffset'] as int? ?? 0) +
            (a['byteOffset'] as int? ?? 0),
        v['byteStride'] as int? ?? size * (a['type'] == 'VEC3' ? 3 : 4),
        size,
        a['count'] as int,
      );
    }

    double read((int, int, int, int) o, int i, int k) {
      final at = o.$1 + i * o.$2 + k * o.$3;
      return switch (o.$3) {
        4 => data.getFloat32(at, Endian.little),
        2 => data.getUint16(at, Endian.little).toDouble(),
        _ => data.getUint8(at).toDouble(),
      };
    }

    final pos = open('POSITION'), on = open('JOINTS_0');
    final w = open('WEIGHTS_0');
    for (var i = 0; i < pos.$4; i++) {
      if (read(pos, i, 1) > under || read(pos, i, 2) > behind) continue;
      if (read(pos, i, 0).abs() > 0.06) continue;
      var held = 0.0, all = 0.0;
      for (var k = 0; k < 4; k++) {
        final share = read(w, i, k);
        all += share;
        if (const ['head', 'neck'].contains(joints[read(on, i, k).round()])) {
          held += share;
        }
      }
      out.add(held / all);
    }
  }
  return out;
}

void main() {
  for (final sex in RealisticSex.values) {
    test('m $sex', () {
      for (final top in const ['low_hoodie_raglan']) {
        for (final hat in const [null, 'low_hat_melon']) {
          for (final p in lowParts) {
            if (p.slot != PartSlot.hair || !p.listed) continue;
            final body = RealisticBody.build(RealisticDesign(sex: sex, outfit: ROutfit.of(sex),
              clothes: {'hair': p.id, 'top': top, 'head': ?hat}));
            final at = _placed(body);
            final out = [for (final d in const [120.0, 150.0, 180.0, 210.0, 240.0]) () { return _rimThrough(body, at, d).toStringAsFixed(1); }()];
            print('Q ${sex.name} $hat ${p.id} ${out.join(" ")}');
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}
