// Mud, snow and bullet holes on the cars (paint/layers.dart; EXPORTS.md,
// Cars: Mud, snow and bullet holes): on every body, plain and kitted, the .glb read
// back carries every level's picture, the mud reaches every part, the
// holes are on every side and off the tyres, and all three layers at once
// are drawn from the file as the creator draws them.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'export_designs.dart';

/// A mesh's faces' boxes in the pictures: (u0, v0, u1, v1) a face.
typedef _Box = (double, double, double, double);

class _File {
  _File(this.glb) {
    final bd = ByteData.sublistView(glb);
    final len = bd.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(Uint8List.sublistView(glb, 20, 20 + len)),
    ) as Map<String, Object?>;
    bin = 20 + len + 8;
  }
  final Uint8List glb;
  late final Map<String, Object?> json;
  late final int bin;

  Map get extras => json['extras']! as Map;
  List<Map> list(String key) => (json[key]! as List).cast<Map>();

  Uint8List view(int i) {
    final v = list('bufferViews')[i];
    final at = bin + ((v['byteOffset'] as int?) ?? 0);
    return Uint8List.fromList(
      Uint8List.sublistView(glb, at, at + (v['byteLength'] as int)),
    );
  }

  /// A mesh's triangles' boxes in the pictures (null: it takes none).
  List<_Box>? boxes(int mesh) {
    final prim = (list('meshes')[mesh]['primitives'] as List).first as Map;
    final a = (prim['attributes'] as Map)['TEXCOORD_1'];
    if (a is! int) return null;
    final uv = view(list('accessors')[a]['bufferView'] as int).buffer
        .asUint16List();
    final ix = list('accessors')[prim['indices'] as int];
    final raw = view(ix['bufferView'] as int).buffer;
    final List<int> index = ix['componentType'] == 5123
        ? raw.asUint16List()
        : raw.asUint32List();
    return [
      for (var t = 0; t + 2 < (ix['count'] as int); t += 3)
        () {
          var u0 = 1.0, v0 = 1.0, u1 = 0.0, v1 = 0.0;
          for (var k = 0; k < 3; k++) {
            final u = uv[index[t + k] * 2] / 65535;
            final v = uv[index[t + k] * 2 + 1] / 65535;
            u0 = math.min(u0, u);
            u1 = math.max(u1, u);
            v0 = math.min(v0, v);
            v1 = math.max(v1, v);
          }
          return (u0, v0, u1, v1);
        }(),
    ];
  }

  bool on(img.Image px, List<_Box> boxes) {
    final n = px.width, h = px.height;
    for (final (u0, v0, u1, v1) in boxes) {
      for (var y = (v0 * h).floor(); y <= math.min(h - 1, v1 * h); y++) {
        for (var x = (u0 * n).floor(); x <= math.min(n - 1, u1 * n); x++) {
          if (px.getPixel(x, y).a != 0) return true;
        }
      }
    }
    return false;
  }
}

int _drawn(Node n) => !n.visible
    ? 0
    : (n.mesh?.triangleCount ?? 0) +
          n.children.fold(0, (s, c) => s + _drawn(c));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the options: on every body, saved with the design, kept out of a '
      'shuffle of everything', () {
    for (final layer in [mudLayer, snowLayer, bulletLayer]) {
      final slot = CarKit.slot(layer.id)!;
      expect(
        [for (final o in slot.options) o.id],
        ['none', for (final l in layer.levels) l.id],
      );
      expect(slot.keep, isTrue);
      for (final b in carBodies) {
        for (final (i, l) in layer.levels.indexed) {
          final d = plainCar(b.id).withPart(layer.id, l.id);
          expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${l.id}');
          expect(layer.of(CarKit.repair(d)), i);
          expect(layer.of(CarDesign.fromJson(d.toJson())), i);
        }
      }
    }
  });

  for (final b in carBodies) {
    test('${b.id}: the file carries every level of mud and bullet holes, '
        'where they belong', () {
      for (final (kind, base) in [
        ('plain', plainCar(b.id)),
        ('kitted', kittedCar(b.id)),
      ]) {
        final m = buildCarModel(
          base.withPart('mud', 'heavy').withPart('bullets', 'raked'),
        );
        final f = _File(exportCarGlb(m));
        final pictures = <String, img.Image>{};
        for (final layer in [mudLayer, bulletLayer]) {
          final x = f.extras[layer.id] as Map;
          expect(x['level'], layer == mudLayer ? 'heavy' : 'raked');
          expect(x['switchable'], isTrue);
          expect(x['size'], [layer.texels * 2, layer.texels]);
          final levels = (x['levels'] as Map).cast<String, Map>();
          expect(levels.keys, [for (final l in layer.levels) l.id]);
          var last = 0;
          for (final e in levels.entries) {
            final why = '${b.id} $kind ${layer.id} ${e.key}';
            final image = f.list('images')[e.value['image'] as int];
            expect(image['name'], '${layer.id} ${e.key}');
            final material = f.list('materials')[e.value['material'] as int];
            expect(material['alphaMode'], 'MASK');
            final px = pictures[e.key] = img.decodePng(
              f.view(image['bufferView'] as int),
            )!;
            expect((px.width, px.height), (layer.texels * 2, layer.texels));
            var n = 0;
            for (final p in px) {
              expect(p.a == 0 || p.a == 255, isTrue);
              if (p.a != 0) n++;
            }
            expect(px.getPixel(0, 0).a, 0, reason: why);
            expect(n, greaterThan(100), reason: why);
            // (More mud at each level.)
            if (layer == mudLayer) expect(n, greaterThan(last), reason: why);
            last = n;
          }
        }

        final byName = {for (final n in f.list('nodes')) n['name']: n};
        // Caked reaches every damage part at every stage it is seen in.
        final parts = ((f.extras['damage'] as Map)['parts'] as Map)
            .cast<String, Map>();
        for (final e in parts.entries) {
          final nodes = (e.value['nodes'] as Map).cast<String, List>();
          for (final s in DamageStage.values) {
            final boxes = [
              for (final name in nodes[s.name] ?? const [])
                if (byName[name]!['mesh'] case final int mesh)
                  ...?f.boxes(mesh),
            ];
            if (boxes.isEmpty) continue;
            expect(
              f.on(pictures['caked']!, boxes),
              isTrue,
              reason: '${b.id} $kind ${e.key} ${s.name}: no mud when caked',
            );
          }
        }

        // The holes: some on each side in every pattern, none on a wheel
        // that is not a panel's neighbour in the picture.
        final long = m.undamaged.where(bloodLandsOn).toList();
        final source = m.bloodSource!;
        for (final l in bulletLayer.levels) {
          final page = pictures[l.id]!;
          final sides = <String>{};
          for (final p in long) {
            if (p.wheel) continue;
            final uv = source.uvs(p);
            for (var i = 0; i < uv.length ~/ 2; i++) {
              final x = (uv[i * 2] * page.width).floor();
              final y = (uv[i * 2 + 1] * page.height).floor();
              // (A hole within four texels of the corner, 2 cm.)
              var hit = false;
              for (var dy = -4; dy <= 4 && !hit; dy++) {
                for (var dx = -4; dx <= 4 && !hit; dx++) {
                  hit =
                      page
                          .getPixel(
                            (x + dx).clamp(0, page.width - 1),
                            (y + dy).clamp(0, page.height - 1),
                          )
                          .a !=
                      0;
                }
              }
              if (!hit) continue;
              final nx = p.mesh.normals[i * 3], nz = p.mesh.normals[i * 3 + 2];
              if (nz > 0.6) sides.add('right');
              if (nz < -0.6) sides.add('left');
              if (nx > 0.6) sides.add('front');
              if (nx < -0.6) sides.add('back');
            }
          }
          if (l.id == 'riddled') {
            expect(sides, {
              'right',
              'left',
              'front',
              'back',
            }, reason: '${b.id} $kind ${l.id}');
          }
        }
      }
    });
  }

  for (final b in carBodies) {
    test('${b.id}: all three at once, switched on the file read back, are '
        'drawn as the creator draws them, and off again', () async {
      final glb = exportCarGlb(buildCarModel(plainCar(b.id)));
      final root = (await loadGltfModel(glb, name: b.id)).node;
      final sw = CarGlbSwitches(root, glb);
      await sw.loadLayers();
      for (final l in carLayers) {
        expect(sw.fileLayer(l), 'none');
        expect(sw.layerLevels(l), [for (final x in l.levels) x.id]);
      }
      final clean = _drawn(root);
      for (final levels in [
        {'mud': 'heavy'},
        {'bullets': 'bursts'},
        {'snow': 'ice'},
        {'mud': 'medium', 'blood': 'heavy', 'bullets': 'riddled'},
        {'mud': 'medium', 'snow': 'snow', 'bullets': 'stray'},
      ]) {
        await sw.showLayers(levels);
        expect(sw.layers, levels);
        final over = _drawn(root) - clean;
        final m = buildCarModel(
          levels.entries.fold(
            plainCar(b.id),
            (d, e) => d.withPart(e.key, e.value),
          ),
        );
        expect(m.layers, levels);
        final car = await instantiateCar(m);
        final drawn = _drawn(car.root) - carExportTriangles(m);
        car.dispose();
        expect(drawn, greaterThan(0), reason: '${b.id} $levels');
        expect(
          (over - drawn).abs(),
          lessThan(drawn * 0.1 + 8),
          reason: '${b.id} $levels: file $over, creator $drawn',
        );
      }
      await sw.showLayers(const {});
      expect(_drawn(root), clean, reason: b.id);
      expect(sw.overNodes, 0);
    });
  }

  for (final b in carBodies) {
    test('${b.id}: the file carries frost, ice and snow, where the weather '
        'leaves them', () {
      for (final (kind, base) in [
        ('plain', plainCar(b.id)),
        ('kitted', kittedCar(b.id)),
      ]) {
        final m = buildCarModel(base.withPart('snow', 'snow'));
        final f = _File(exportCarGlb(m));
        final x = f.extras['snow'] as Map;
        expect(x['level'], 'snow');
        expect(x['switchable'], isTrue);
        final levels = (x['levels'] as Map).cast<String, Map>();
        expect(levels.keys, [for (final l in snowLayer.levels) l.id]);
        final px = {
          for (final e in levels.entries)
            e.key: img.decodePng(
              f.view(
                f.list('images')[e.value['image'] as int]['bufferView'] as int,
              ),
            )!,
        };
        // How much of the faces [which] picks is covered, by their size.
        final source = m.bloodSource!;
        double covered(String level, bool Function(CarPiece, double) which) {
          final page = px[level]!;
          var on = 0.0, all = 0.0;
          for (final p in m.undamaged.where(bloodLandsOn)) {
            if (p.wheel) continue;
            final uv = source.uvs(p), g = p.mesh;
            for (var t = 0; t + 2 < g.indices.length; t += 3) {
              final c = [for (var k = 0; k < 3; k++) g.indices[t + k]];
              final ny = c.fold(0.0, (s, i) => s + g.normals[i * 3 + 1]) / 3;
              if (!which(p, ny)) continue;
              Vector3 at(int i) => Vector3(
                g.positions[i * 3],
                g.positions[i * 3 + 1],
                g.positions[i * 3 + 2],
              );
              final area =
                  (at(c[1]) - at(c[0])).cross(at(c[2]) - at(c[0])).length / 2;
              for (var j = 0; j < 45; j++) {
                // (Even over the face: nine rows, one more point a row.)
                final row = ((math.sqrt(8 * j + 1) - 1) / 2).floor();
                final a = (j - row * (row + 1) / 2 + 0.33) / 9;
                final b = 1 - (row + 0.67) / 9;
                final w = [a, b, 1 - a - b];
                var u = 0.0, v = 0.0;
                for (var k = 0; k < 3; k++) {
                  u += uv[c[k] * 2] * w[k];
                  v += uv[c[k] * 2 + 1] * w[k];
                }
                all += area;
                if (page
                        .getPixel(
                          (u * page.width).floor(),
                          (v * page.height).floor(),
                        )
                        .a !=
                    0) {
                  on += area;
                }
              }
            }
          }
          return on / all;
        }

        final why = '${b.id} $kind';
        bool top(CarPiece p, double ny) =>
            ny > 0.8 && (p.name == 'roof' || p.name == 'bonnet');
        bool screen(CarPiece p, double ny) =>
            p.name.startsWith('glass.windscreen') && ny > 0;
        bool side(CarPiece p, double ny) =>
            ny.abs() < 0.3 && p.name.startsWith('panel');
        // (Ice over the whole windscreen; the snow wiped off it.)
        expect(covered('ice', screen), greaterThan(0.95), reason: why);
        expect(covered('snow', screen), lessThan(0.75), reason: why);
        expect(covered('deep', screen), lessThan(0.85), reason: why);
        expect(covered('frost', screen), inInclusiveRange(0.05, 0.8));
        expect(covered('frost', top), greaterThan(0.1), reason: why);
        expect(covered('snow', top), greaterThan(0.6), reason: why);
        expect(covered('deep', top), greaterThan(0.8), reason: why);
        expect(
          covered('snow', side),
          lessThan(covered('snow', top) / 2),
          reason: why,
        );
      }
    });
  }

  test('a file made without the damage stages holds only what its design '
      'shows', () {
    final d = plainCar(carBodies.first.id).withPart('mud', 'light');
    final f = _File(exportCarGlb(buildCarModel(d), damage: false));
    expect(((f.extras['mud'] as Map)['levels'] as Map).keys, ['light']);
    expect((f.extras['bullets'] as Map)['levels'], isEmpty);
    expect((f.extras['blood'] as Map)['levels'], isEmpty);
    expect((f.extras['mud'] as Map)['switchable'], isFalse);
  });
}
