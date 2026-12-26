// The non-anime creator's low-poly figures (a test): the man and the
// woman, each dressed, exported as a .glb a game loads and read back
// here: one skinned piece on every character's 17 joints, inside the
// triangle budget of a console of the early 2000s, mitten hands (a
// paddle and a thumb, no fingers), one small picture with everything
// painted in it, the body sliders changing the file, the design read
// back from it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

class _Glb {
  _Glb(Uint8List glb) {
    final d = ByteData.sublistView(glb);
    if (d.getUint32(0, Endian.little) != 0x46546C67 ||
        d.getUint32(8, Endian.little) != glb.length) {
      throw StateError('not a .glb');
    }
    final len = d.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    bin = Uint8List.sublistView(glb, 20 + len + 8);
  }
  late final Map<String, Object?> json;
  late final Uint8List bin;

  List<Map> get nodes => (json['nodes']! as List).cast<Map>();
  List<Map> get meshes => (json['meshes']! as List).cast<Map>();
  Map get extras => json['extras']! as Map;

  List<num> read(int accessor) {
    final a = (json['accessors']! as List)[accessor] as Map;
    final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
    final n =
        (a['count'] as int) *
        const {
          'SCALAR': 1,
          'VEC2': 2,
          'VEC3': 3,
          'VEC4': 4,
          'MAT4': 16,
        }[a['type']]!;
    final at = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
    final d = ByteData.sublistView(bin);
    return switch (a['componentType']) {
      5126 => [
        for (var i = 0; i < n; i++) d.getFloat32(at + i * 4, Endian.little),
      ],
      5123 => [
        for (var i = 0; i < n; i++) d.getUint16(at + i * 2, Endian.little),
      ],
      _ => throw StateError('component ${a['componentType']}'),
    };
  }

  Uint8List image(int i) {
    final im = (json['images']! as List)[i] as Map;
    final v = (json['bufferViews']! as List)[im['bufferView'] as int] as Map;
    final at = v['byteOffset'] as int? ?? 0;
    return Uint8List.sublistView(bin, at, at + (v['byteLength'] as int));
  }
}

void main() {
  for (final sex in RealisticSex.values) {
    final design = RealisticDesign.dressed(name: sex.label, sex: sex);

    test('${sex.label}: one low-poly piece, mitten hands, one picture', () {
      expect(design.outfit, ROutfit.of(sex));
      final e = exportRealisticBody(design);
      final g = _Glb(e.glb);
      final x = g.extras;
      expect(x['look'], 'lowPoly');
      expect(x['outfit'], design.outfit!.name);
      expect(x['hands'], 'mitten');
      expect(x['joints'], facetJoints);

      // One mesh, skinned, on one material with one picture.
      expect(g.meshes, hasLength(1));
      expect(g.meshes.single['name'], 'body');
      final node = g.nodes.singleWhere((n) => n['mesh'] != null);
      expect(node['skin'], 0);
      expect(node['name'], 'body');
      final prim = (g.meshes.single['primitives'] as List).single as Map;
      final at = prim['attributes'] as Map;
      final pos = g.read(at['POSITION'] as int);
      final uv = g.read(at['TEXCOORD_0'] as int);
      final joints = g.read(at['JOINTS_0'] as int);
      final weights = g.read(at['WEIGHTS_0'] as int);
      final idx = g.read(prim['indices'] as int);
      final n = pos.length ~/ 3;
      expect(uv.length, n * 2);
      expect(joints.length, n * 4);

      // The budget: a dressed character of that time.
      final triangles = idx.length ~/ 3;
      expect(x['triangles'], triangles);
      expect(triangles, inInclusiveRange(1500, 3000));
      expect(n, lessThan(3000));

      // Every corner follows joints of the skeleton, wholly.
      for (var i = 0; i < n; i++) {
        var sum = 0.0;
        for (var k = 0; k < 4; k++) {
          sum += weights[i * 4 + k];
          expect(joints[i * 4 + k], lessThan(facetJoints.length));
        }
        expect(sum, closeTo(1, 1e-4));
      }

      // The hands are mittens: all that follows a hand's joint is two
      // small closed shapes, a paddle and a thumb (the detailed body's
      // hand is a palm and five fingers of three joints each).
      for (final hand in ['handL', 'handR']) {
        final j = facetJoints.indexOf(hand);
        bool whole(int v) => joints[v * 4] == j && weights[v * 4] > 0.99;
        final tris = <List<int>>[];
        for (var t = 0; t < idx.length; t += 3) {
          final a = idx[t] as int, b = idx[t + 1] as int, c = idx[t + 2] as int;
          if (whole(a) && whole(b) && whole(c)) tris.add([a, b, c]);
        }
        expect(tris.length, inInclusiveRange(30, 90), reason: hand);
        // (Corners at one place are one corner: the picture's seam.)
        String key(int v) =>
            [for (var k = 0; k < 3; k++) (pos[v * 3 + k] * 1e5).round()]
                .join(',');
        final group = <String, String>{};
        String root(String k) {
          while (group[k] != k) {
            k = group[k]!;
          }
          return k;
        }

        for (final t in tris) {
          for (final v in t) {
            group.putIfAbsent(key(v), () => key(v));
          }
          final a = root(key(t[0]));
          group[root(key(t[1]))] = a;
          group[root(key(t[2]))] = a;
        }
        final shapes = {for (final k in group.keys) root(k)};
        expect(shapes, hasLength(2), reason: '$hand: a paddle and a thumb');
      }
      expect(
        e.body.ps2!.sheets.map((s) => s.name).toSet(),
        isNot(contains('finger')),
      );

      // The legs stay each on its own side (nothing runs into anything:
      // the clothes are the figure's one skin).
      for (final (leg, side) in [
        ('upperLegL', 1),
        ('lowerLegL', 1),
        ('upperLegR', -1),
        ('lowerLegR', -1),
      ]) {
        final j = facetJoints.indexOf(leg);
        for (var v = 0; v < n; v++) {
          if (joints[v * 4] == j && weights[v * 4] > 0.99) {
            expect(pos[v * 3] * side, greaterThan(0), reason: leg);
          }
        }
      }

      // One picture, small, opaque, painted all over its pieces; every
      // corner's place in it is inside one of them.
      final images = (g.json['images']! as List).cast<Map>();
      expect(images, hasLength(1));
      expect(images.single['name'], 'body');
      expect((g.json['materials']! as List), hasLength(1));
      final pic = img.decodePng(g.image(0))!;
      expect(pic.width, 512);
      expect(pic.height, 512);
      expect(x['textureSize'], 512);
      final texture = x['texture'] as Map;
      expect(texture['size'], [512, 512]);
      final pieces = (texture['pieces'] as Map).cast<String, List>();
      expect(
        pieces.keys,
        containsAll(['trunk', 'leg', 'arm', 'hand', 'thumb', 'shoe', 'head']),
      );
      for (var v = 0; v < n; v++) {
        final px = uv[v * 2] * 512, py = uv[v * 2 + 1] * 512;
        expect(
          pieces.values.any(
            (r) =>
                px >= r[0] &&
                px <= r[0] + r[2] &&
                py >= r[1] &&
                py <= r[1] + r[3],
          ),
          isTrue,
          reason: 'corner $v at $px, $py',
        );
      }
      for (final e in pieces.entries) {
        final r = e.value.cast<int>();
        final seen = <int>{};
        for (var y = r[1]; y < r[1] + r[3]; y += 3) {
          for (var xx = r[0]; xx < r[0] + r[2]; xx += 3) {
            final p = pic.getPixel(xx, y);
            seen.add(
              (p.r.toInt() >> 3) << 10 |
                  (p.g.toInt() >> 3) << 5 |
                  p.b.toInt() >> 3,
            );
          }
        }
        // (Skin and the wristband are a few soft tones; the clothes,
        // the shoes and the head are full of detail.)
        const busy = {'trunk', 'leg', 'shoe', 'head'};
        expect(
          seen.length,
          greaterThan(busy.contains(e.key) ? 24 : 2),
          reason: '${e.key} is painted',
        );
      }

      // The file says which design it is.
      expect(
        jsonEncode(realisticGlbDesign(e.glb)!.toJson()),
        jsonEncode(design.toJson()),
      );
      expect(
        jsonEncode(
          RealisticDesign.fromJson(
            jsonDecode(jsonEncode(design.toJson())) as Map<String, Object?>,
          ).toJson(),
        ),
        jsonEncode(design.toJson()),
      );
    });

    test('${sex.label}: the sliders reshape it, a smaller picture', () {
      final base = _Glb(exportRealisticBody(design, picture: 256).glb);
      expect(img.decodePng(base.image(0))!.width, 256);
      expect(base.extras['textureSize'], 256);
      final big = design.copyWith(
        proportions: const Proportions(height: 1.08, build: 1.2, legs: 1.05),
        tweaks: BodyTweaks.fromJson({BodyTweaks.ids.first: 0.8}),
      );
      final g = _Glb(exportRealisticBody(big, picture: 256).glb);
      expect(g.extras['triangles'], base.extras['triangles']);
      expect(
        (g.extras['height'] as num).toDouble(),
        greaterThan((base.extras['height'] as num) * 1.04),
      );
      expect(
        ((g.extras['max'] as List)[0] as num).toDouble(),
        greaterThan((base.extras['max'] as List)[0] as num),
      );
      final prim = (g.meshes.single['primitives'] as List).single as Map;
      final pos = g.read((prim['attributes'] as Map)['POSITION'] as int);
      expect(pos.every((v) => v.isFinite), isTrue);
    });
  }

  test('a design without an outfit is the earlier detailed body still', () {
    const d = RealisticDesign();
    expect(d.outfit, isNull);
    expect(d.toJson().containsKey('outfit'), isFalse);
    expect(RealisticBody.build(d).ps2, isNull);
    expect(RealisticBody.build(d).parts.length, greaterThan(1));
  });
}
