// The inside's blood and mud (paint/inside.dart; EXPORTS.md, Cars: Blood
// and mud inside): on every body, plain and kitted, the .glb read back
// carries every level; the blood reaches the seats, the floor and the
// lining at every interior condition and leaves the paintwork clean; the
// mud stays off the seats' middles and the glass; and a level switched on
// the file is drawn as the creator draws it.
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

int _solid(img.Image p, {bool? inside}) {
  var n = 0;
  for (final q in p) {
    if (q.a != 0 && (inside == null || (q.x >= p.width ~/ 2) == inside)) n++;
  }
  return n;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const layers = [bloodInsideLayer, mudInsideLayer];

  test('the options: on every body, saved, kept out of a shuffle', () {
    for (final layer in layers) {
      final slot = CarKit.slot(layer.id)!;
      expect(slot.keep, isTrue);
      expect(
        [for (final o in slot.options) o.id],
        ['none', for (final l in layer.levels) l.id],
      );
      for (final b in carBodies) {
        for (final (i, l) in layer.levels.indexed) {
          final d = plainCar(b.id).withPart(layer.id, l.id);
          expect(CarKit.validate(d), isEmpty, reason: '${b.id} ${l.id}');
          expect(layer.of(CarDesign.fromJson(d.toJson())), i);
        }
      }
    }
  });

  for (final b in carBodies) {
    test('${b.id}: the file carries every level, on every interior '
        'condition, and the paintwork stays clean', () {
      for (final (kind, design) in [
        ('plain', plainCar(b.id)),
        ('kitted', kittedCar(b.id)),
      ]) {
        final f = _File(exportCarGlb(buildCarModel(design)));
        final pages = <String, img.Image>{};
        for (final layer in layers) {
          final x = f.extras[layer.id] as Map;
          expect(x['inside'], isTrue);
          expect(x['level'], 'none');
          expect(x['switchable'], isTrue);
          var last = 0;
          final levels = (x['levels'] as Map).cast<String, Map>();
          expect(levels.keys, [for (final l in layer.levels) l.id]);
          for (final e in levels.entries) {
            final image = f.list('images')[e.value['image'] as int];
            final px = pages[e.key] = img.decodePng(
              f.view(image['bufferView'] as int),
            )!;
            final n = _solid(px, inside: true);
            expect(n, greaterThan(last), reason: '${b.id} $kind ${e.key}');
            last = n;
          }
        }
        final byName = {for (final n in f.list('nodes')) n['name']: n};
        List<_Box> boxes(Object? name) => switch (byName[name]?['mesh']) {
          final int m => f.boxes(m) ?? const [],
          _ => const [],
        };

        // Every condition's seats, floor and lining are bloody and none of
        // it is without places in the pictures.
        final wear = ((f.extras['interiorWear'] as Map)['nodes'] as Map)
            .cast<String, List>();
        expect(wear.keys, [for (final w in InteriorWear.values) w.name]);
        for (final e in wear.entries) {
          final soaked = <String>{};
          for (final name in e.value.cast<String>()) {
            final at = boxes(name);
            expect(at, isNotEmpty, reason: '${b.id} $kind $name');
            if (f.on(pages['soaked']!, at)) soaked.add(name.split('.').first);
            if (name.startsWith('cabin')) {
              expect(f.on(pages['tracked']!, at), isTrue, reason: name);
            }
          }
          expect(
            soaked,
            containsAll(['cabin', 'headliner', 'dash', 'seatback']),
            reason: '${b.id} $kind ${e.key}',
          );
        }

        // Outside: only on the windows.
        final glass = [
          for (final n in byName.keys)
            if ('$n'.startsWith('glass')) ...boxes(n),
        ];
        for (final l in bloodInsideLayer.levels) {
          final p = pages[l.id]!;
          final w = p.width, h = p.height;
          final on = Uint8List(w * h);
          for (final (u0, v0, u1, v1) in glass) {
            for (
              var y = math.max(0, (v0 * h).floor() - 1);
              y <= math.min(h - 1, v1 * h + 1);
              y++
            ) {
              for (
                var x = math.max(0, (u0 * w).floor() - 1);
                x <= math.min(w - 1, u1 * w + 1);
                x++
              ) {
                on[y * w + x] = 1;
              }
            }
          }
          for (final q in p) {
            if (q.a != 0 && q.x < w ~/ 2 && on[q.y * w + q.x] == 0) {
              fail('${b.id} $kind ${l.id}: blood on the paint at $q');
            }
          }
        }
        expect(_solid(pages['soaked']!, inside: false), greaterThan(50));
        for (final l in mudInsideLayer.levels) {
          expect(_solid(pages[l.id]!, inside: false), 0);
        }
      }
    });

    test('${b.id}: switched on the file read back, with the outside clean or '
        'not, as the creator draws it, at every interior condition', () async {
      final wear = InteriorWear
          .values[carBodies.indexOf(b) % InteriorWear.values.length];
      final d = plainCar(b.id).withPart('interiorWear', wear.name);
      final glb = exportCarGlb(buildCarModel(d));
      final root = (await loadGltfModel(glb, name: b.id)).node;
      final sw = CarGlbSwitches(root, glb);
      await sw.loadLayers();
      final clean = _drawn(root);
      for (final levels in [
        {'bloodInside': 'soaked'},
        {'mudInside': 'tracked'},
        {'mud': 'medium', 'mudInside': 'boots', 'bloodInside': 'splattered'},
      ]) {
        await sw.showLayers(levels);
        final over = _drawn(root) - clean;
        final m = buildCarModel(
          levels.entries.fold(d, (d, e) => d.withPart(e.key, e.value)),
        );
        final car = await instantiateCar(m);
        final drawn = _drawn(car.root) - carExportTriangles(m);
        car.dispose();
        expect(drawn, greaterThan(20), reason: '${b.id} $levels');
        expect(
          (over - drawn).abs(),
          lessThan(drawn * 0.1 + 8),
          reason: '${b.id} $levels: file $over, creator $drawn',
        );
      }
      await sw.showLayers(const {});
      expect(_drawn(root), clean);
    });
  }
}
