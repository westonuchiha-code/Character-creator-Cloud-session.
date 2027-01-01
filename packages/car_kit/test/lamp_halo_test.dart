// Each lamp's halo in the exported .glb, on every body (EXPORTS.md, Cars:
// Lamp halos).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

Map _json(Uint8List glb) => jsonDecode(
  utf8.decode(
    Uint8List.sublistView(
      glb,
      20,
      20 + ByteData.sublistView(glb).getUint32(12, Endian.little),
    ),
  ),
) as Map;

CarDesign _design(String body, [Map<String, String> parts = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...parts}));

const _kinds = {
  'head',
  'high',
  'fog',
  'roof',
  'tail',
  'brake',
  'reverse',
  'indicator',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final b in carBodies) {
    test('${b.id}: every lit lamp has its halo', () async {
      final sizes = <String>[];
      for (final (name, parts) in <(String, Map<String, String>)>[
        ('plain', {}),
        (
          'show',
          {
            'headlights': 'popUp',
            'noseStrip': 'lightStrip',
            'rearBar': 'lightBar',
            'dayLights': 'ledStrips',
          },
        ),
        (
          'lamps',
          {
            'headlights': 'roundTwin',
            'dayLights': 'halo',
            'fogLamps': 'rallyPods',
            'roofRack': 'podRack',
          },
        ),
      ]) {
        final glb = exportCarGlb(buildCarModel(_design(b.id, parts)));
        final json = _json(glb);
        final nodes = (json['nodes'] as List).cast<Map>();
        final at = {for (final n in nodes) n['name'] as String: n};
        Map? parentOf(String name) {
          final i = nodes.indexOf(at[name]!);
          return nodes
              .where((n) => (n['children'] as List?)?.contains(i) ?? false)
              .firstOrNull;
        }

        final lights =
            ((json['scenes'] as List).isEmpty
                    ? null
                    : _find(json, 'gameData')!['lights'] as List)!
                .cast<Map>();
        final seen = <String>{};
        var bytes = 0, triangles = 0;
        for (final l in lights) {
          final kind = l['kind'] as String;
          if (!_kinds.contains(kind) || l['litNode'] == null) continue;
          final lamp = l['node'] as String;
          final why = '$name $lamp';
          expect(l['haloNode'], '$lamp.halo', reason: why);
          final halo = at['$lamp.halo']!;
          final e = halo['extras'] as Map;
          expect((at[lamp]!['extras'] as Map)['haloNode'], '$lamp.halo');
          expect(e['halo'], isTrue);
          expect(e['of'], lamp);
          expect(e['radius'] as num, inInclusiveRange(0.08, 0.6));
          expect(e['width'] as num, greaterThanOrEqualTo(e['radius'] as num));
          expect(e['colour'], (l['beam'] as Map?)?['colour'] ?? e['colour']);
          // Hidden, beside the lit twin.
          expect(e['visible'], isFalse);
          expect(
            ((halo['extensions'] as Map)['KHR_node_visibility']
                as Map)['visible'],
            isFalse,
          );
          expect(parentOf('$lamp.halo'), parentOf('$lamp.lit'), reason: why);
          // Where the lamp shines from (a pop-up lamp's: up), in front of
          // it.
          final c = (e['centre'] as List).cast<num>();
          final p = (l['position'] as List).cast<num>();
          expect((c[1] - p[1]).abs(), lessThan(0.06), reason: why);
          expect((c[0] - p[0]).abs(), lessThan(0.12), reason: why);

          if (!seen.add(lamp)) continue;
          final prim =
              ((json['meshes'] as List)[halo['mesh'] as int]
                      as Map)['primitives'][0]
                  as Map;
          final mat = (json['materials'] as List)[prim['material'] as int];
          expect((mat as Map)['name'], 'halo');
          expect((mat['extras'] as Map)['blend'], 'add');
          for (final a in [
            prim['indices'],
            ...(prim['attributes'] as Map).values,
          ]) {
            final acc = (json['accessors'] as List)[a as int] as Map;
            bytes +=
                (json['bufferViews'] as List)[acc['bufferView']
                        as int]['byteLength']
                    as int;
          }
          triangles +=
              ((json['accessors'] as List)[prim['indices'] as int]
                      as Map)['count']
                  as int;
        }
        triangles ~/= 3;
        expect(seen, isNotEmpty);
        if (name == 'lamps') {
          expect({
            for (final l in lights) l['kind'],
          }, containsAll(['fog', 'roof']));
        }
        expect(
          nodes.where((n) => (n['extras'] as Map?)?['halo'] == true).length,
          greaterThanOrEqualTo(seen.length),
        );
        final all = _find(json, 'halos')!;
        expect(all['triangles'], greaterThanOrEqualTo(triangles));
        sizes.add(
          '$name ${seen.length} halos, $triangles triangles, '
          '${(bytes / 1024).toStringAsFixed(1)} KB of '
          '${(glb.length / 1024).round()} (all stages: ${all['count']} '
          'halos, ${all['triangles']} triangles)',
        );

        // Read back and switched: a lit lamp's halo shows only when asked
        // for, faces the way the lamp shines, and nothing of the car
        // stands before its middle.
        final root = (await loadGltfModel(glb, name: b.id)).node;
        final sw = CarGlbSwitches(root, glb);
        final halos = <Node>[];
        void walk(Node n) {
          // (The loader holds its mesh in a child of its name.)
          if (n.name.endsWith('.halo')) return halos.add(n);
          n.children.forEach(walk);
        }

        walk(root);
        expect(halos.where((h) => h.visible), isEmpty);
        sw.lights = const CarLights(
          beam: Beam.high,
          brake: true,
          reverse: true,
          indicate: Indicate.hazard,
          fogs: true,
          roof: true,
        );
        expect(halos.where((h) => h.visible), isEmpty);
        sw.halos = true;
        final lit = {for (final h in halos.where((h) => h.visible)) h.name};
        expect(lit, {for (final s in seen) '$s.halo'}, reason: name);
        root.visit(Matrix4.identity(), (n, w) {
          final m = n.mesh;
          if (m == null || n.material?.name != 'halo') return;
          expect(n.material!.clear, isNotNull);
          final own = lights.firstWhere(
            (l) => '${l['node']}.halo' == n.name,
            orElse: () => const {},
          );
          if (own.isEmpty) return;
          final c = ((at[n.name]!['extras'] as Map)['centre'] as List)
              .cast<num>();
          final o = w.getTranslation();
          for (final (i, v) in [o.x, o.y, o.z].indexed) {
            expect(v, closeTo(c[i], 0.004), reason: '$name ${n.name} $i');
          }
          final d = (own['direction'] as List).cast<num>();
          final f =
              w.transformed3(
                Vector3(m.normals[0], m.normals[1], m.normals[2]),
              ) -
              o;
          expect(f.y.abs(), lessThan(0.01), reason: n.name);
          expect(f.x * d[0] + f.z * d[2], greaterThan(0.3), reason: n.name);
          // Its rim adds nothing.
          expect(m.colors!.any((c) => c & 0xFFFFFF == 0), isTrue);
          expect(math.max(f.x.abs(), f.z.abs()), greaterThan(0.5));
        });
        sw.lights = CarLights.off;
        expect(halos.where((h) => h.visible), isEmpty);
      }
      // ignore: avoid_print
      print('${b.id}: ${sizes.join('; ')}');
    });
  }
}

/// The first map called [key] in the scene's or a node's extras.
Map? _find(Map json, String key) {
  for (final list in ['scenes', 'nodes']) {
    for (final n in (json[list] as List).cast<Map>()) {
      if ((n['extras'] as Map?)?[key] case final Map m) return m;
    }
  }
  return ((json['extras'] ?? (json['asset'] as Map)['extras']) as Map?)?[key]
      as Map?;
}
