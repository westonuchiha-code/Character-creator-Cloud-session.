// Her chest is the body's own: every top takes its height, its size and its
// place from it, at whatever the sliders say, and adds only its cloth.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

// The women it is measured on.
const _builds = <String, Map<String, Object?>>{
  'regular': {'tweaks': <String, Object?>{}},
  'slim': {
    'proportions': {'legs': 1.03, 'shoulders': 0.96, 'head': 1.15},
    'tweaks': {
      'torsoWidth': -0.1, 'torsoLength': 0.05, 'hips': -0.2, //
      'armWidth': -0.15, 'neckWidth': -0.15, 'belly': -0.2,
    },
    'shape': {'waist': -0.65, 'shoulderHeight': 0.45},
  },
  'heavy': {
    'proportions': {'build': 1.06, 'shoulders': 1.03},
    'tweaks': {
      'torsoWidth': 0.35, 'hips': 0.4, 'belly': 0.4, //
      'armWidth': 0.3, 'legWidth': 0.4,
    },
    'shape': {'waist': 0.3, 'thighs': 0.3, 'seat': 0.2},
  },
};

// A small, the usual and a large chest.
const _sizes = [-0.4, 0.4, 0.75];

RealisticDesign _her(String build, double bust, String top) {
  final b = _builds[build]!;
  return RealisticDesign.fromJson({
    'kind': 'character',
    'version': 2,
    'model': 'realistic',
    'name': build,
    'body': 'female',
    'outfit': 'cropTank',
    ...b,
    'tweaks': {...b['tweaks']! as Map, 'bust': bust},
    'top': top,
  });
}

/// Her front as built: how far out the trunk is at a place.
class _Front {
  _Front(RealisticDesign d) : body = RealisticBody.build(d) {
    model = body.ps2!;
    at = model.place(body.spec, shape: d.shape, tweaks: d.tweaks).$1;
    final trunk = model.sheets.firstWhere((s) => s.name == 'trunk');
    final t = model.triangles(trunk, at);
    for (var i = 0; i < t.length; i += 3) {
      tris.add([for (var k = 0; k < 3; k++) at[trunk.ids[t[i + k]]]]);
    }
  }
  final RealisticBody body;
  late final Ps2Model model;
  late final List<V3> at;
  final tris = <List<V3>>[];

  double get chest => body.spec.chestY;

  /// How much bigger than the figure as modelled its trunk is.
  late final double size = () {
    final trunk = model.sheets.firstWhere((s) => s.name == 'trunk');
    double deep(V3 Function(int id) p) {
      final r = model.marks['arm']! + 2;
      return p(trunk.at(r, trunk.colP.indexOf(0))).$3 -
          p(trunk.at(r, trunk.colP.indexOf(180))).$3;
    }

    return deep((i) => at[i]) / deep((i) => model.corners[i].at);
  }();

  /// How far out it is at ([x], [y] over the chest's joint).
  double z(double x, double y) => _ahead(tris, x, chest + y);

  /// The furthest out of either side's crown, [y] over the joint.
  double crown(double y) => [
    for (final x in const [0.05, 0.063, 0.076]) z(x, y),
  ].reduce(math.max);
}

// How far out in front [tris] are at ([x], [y]).
double _ahead(List<List<V3>> tris, double x, double y) {
  var best = -1.0;
  for (final [a, b, c] in tris) {
    if (math.min(a.$2, math.min(b.$2, c.$2)) > y ||
        math.max(a.$2, math.max(b.$2, c.$2)) < y) {
      continue;
    }
    final d = (b.$2 - c.$2) * (a.$1 - c.$1) + (c.$1 - b.$1) * (a.$2 - c.$2);
    if (d.abs() < 1e-12) continue;
    final u = ((b.$2 - c.$2) * (x - c.$1) + (c.$1 - b.$1) * (y - c.$2)) / d;
    final v = ((c.$2 - a.$2) * (x - c.$1) + (a.$1 - c.$1) * (y - c.$2)) / d;
    if (u < -1e-9 || v < -1e-9 || u + v > 1 + 1e-9) continue;
    best = math.max(best, u * a.$3 + v * b.$3 + (1 - u - v) * c.$3);
  }
  return best;
}

// How thick [top] is over her chest as it is cut (metres).
double _cloth(LowPart top) =>
    (top.cut as LowTopCut).shape?.ease ??
    const {
      'low_hoodie_raglan': 0.026,
      'low_tee_layered': 0.015,
      'low_tank_crop': 0.009,
    }[top.id]!;

final _tops = [
  for (final p in lowParts)
    if (p.slot == PartSlot.top) p,
];

void main() {
  for (final build in _builds.keys) {
    test('$build: every top has her own chest, its cloth over it', () {
      for (final bust in _sizes) {
        final bare = _Front(_her(build, bust, LowWear.bare));
        // Where her bare chest is fullest, and how far out it is there.
        final heights = [for (var y = -0.03; y < 0.075; y += 0.003) y];
        final full = heights.reduce(
          (a, b) => bare.crown(b) > bare.crown(a) ? b : a,
        );
        for (final p in _tops) {
          final top = _Front(_her(build, bust, p.id));
          final why = '$build $bust ${p.id}';
          // As high: nowhere on the chest is it further out than there.
          final most = heights.map(top.crown).reduce(math.max);
          expect(top.crown(full), greaterThan(most - 0.005), reason: why);
          // As full: her chest and no more than the cloth.
          final over = top.crown(full) - bare.crown(full);
          expect(over, greaterThan(0), reason: why);
          expect(
            over,
            lessThan((_cloth(p) + 0.006) * math.max(1, top.size)),
            reason: why,
          );
          // Never in under her skin anywhere on it.
          for (final y in heights) {
            expect(
              top.crown(y),
              greaterThan(bare.crown(y) - 0.0015),
              reason: '$why at $y',
            );
          }
        }
      }
    });

    test('$build: a chest of any size begins at one height, bare or not', () {
      for (final id in [LowWear.bare, for (final p in _tops) p.id]) {
        final all = [for (final b in _sizes) _Front(_her(build, b, id))];
        for (var i = 1; i < all.length; i++) {
          final a = all[i - 1], b = all[i], why = '$build $id ${_sizes[i]}';
          // Just over the armpit nothing has moved; the crown has come
          // out, and nowhere on the way up there has it gone in.
          expect(b.crown(0.135), closeTo(a.crown(0.135), 0.004), reason: why);
          double out(_Front f) =>
              [for (var y = -0.03; y < 0.06; y += 0.003) f.crown(y)]
                  .reduce(math.max);
          expect(out(b), greaterThan(out(a) + 0.005), reason: why);
          for (var y = 0.09; y > 0.02; y -= 0.01) {
            expect(b.crown(y), greaterThan(a.crown(y) - 0.001), reason: why);
          }
        }
      }
    });
  }

  test('from the side it is round at any size, not a point', () {
    for (final build in _builds.keys) {
      for (final bust in _sizes) {
        for (final id in const [LowWear.bare, 'low_tee_scoop']) {
          final her = _Front(_her(build, bust, id)), why = '$build $bust $id';
          final ys = [for (var y = -0.03; y < 0.06; y += 0.003) y];
          final full = ys.reduce((a, b) => her.crown(b) > her.crown(a) ? b : a);
          // How much of it is left a way up or down from the fullest
          // place (what it stands out from: the ribs under it).
          final out = her.crown(full) - her.crown(-0.1);
          double left(double by) =>
              1 - (her.crown(full) - her.crown(full + by)) / out;
          print('T $why ${left(0.02).toStringAsFixed(3)} ${left(-0.02).toStringAsFixed(3)} ${left(0.06).toStringAsFixed(3)}'); continue;
          expect(left(0.02), greaterThan(0.78), reason: why);
          expect(left(-0.02), greaterThan(0.84), reason: why);
          expect(left(0.06), inInclusiveRange(0.1, 0.95), reason: why);
        }
      }
    }
  });

  test('the exported file has that very chest', () {
    for (final id in const [
      LowWear.bare,
      'low_tank_ribbed',
      'low_tee_scoop',
      'low_hoodie_raglan',
      'low_jacket_leather',
    ]) {
      for (final bust in _sizes) {
        final d = _her('slim', bust, id);
        final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
        expect(realisticGlbDesign(glb)!.tweaks.bust, bust);
        final built = _Front(d);
        final tris = _written(glb);
        expect(
          _ahead(tris, 0.063, built.chest + 0.03),
          closeTo(built.z(0.063, 0.03), 0.0005),
          reason: '$id $bust',
        );
      }
    }
  });
}

// Every triangle of the file's figure.
List<List<V3>> _written(Uint8List glb) {
  final head = ByteData.sublistView(glb);
  final n = head.getUint32(12, Endian.little);
  final json =
      jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map<String, Object?>;
  final bin = ByteData.sublistView(glb, 20 + n + 8);
  final accessors = (json['accessors']! as List).cast<Map>();
  int from(Map a) =>
      ((json['bufferViews']! as List)[a['bufferView'] as int]
              as Map)['byteOffset']
          as int? ??
      0;
  final body = (json['meshes']! as List).cast<Map>().firstWhere(
    (m) => m['name'].toString().endsWith('body'),
  );
  return [
    for (final prim in (body['primitives'] as List).cast<Map>())
      () {
        final idx = accessors[prim['indices'] as int];
        final pos = accessors[(prim['attributes'] as Map)['POSITION'] as int];
        V3 corner(int k) {
          final wide = idx['componentType'] == 5125;
          final at = from(idx) + (idx['byteOffset'] as int? ?? 0);
          final i = wide
              ? bin.getUint32(at + k * 4, Endian.little)
              : bin.getUint16(at + k * 2, Endian.little);
          final p = from(pos) + (pos['byteOffset'] as int? ?? 0) + i * 12;
          double v(int o) => bin.getFloat32(p + o * 4, Endian.little);
          return (v(0), v(1), v(2));
        }

        return [
          for (var k = 0; k < (idx['count'] as int); k += 3)
            [corner(k), corner(k + 1), corner(k + 2)],
        ];
      }(),
  ].expand((l) => l).toList();
}
