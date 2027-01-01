// A car's .glb (EXPORTS.md, "Cars"), on every body as it starts and with
// as much fitted as it takes: it states its real size (`size`, `bounds`
// against the file's own triangles), faces +Z (the model's triangles
// turned a quarter turn, front wheels ahead), shows every triangle the
// creator draws with everything shut (what it shows only now and then
// is hidden: test/car_glb_data_test.dart), opens in engine3d's reader with
// all of them, and can be rebuilt from the file alone.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart'
    show exportSizeText, glbDesign, glbJson, glbMeshBox, readExportBounds;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

/// The triangles drawn of [n] and what is under it (hidden nodes left
/// out).
int _drawn(Node n) => !n.visible
    ? 0
    : (n.mesh?.triangleCount ?? 0) +
          n.children.fold(0, (s, c) => s + _drawn(c));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rows = <String>[];
  for (final b in carBodies) {
    for (final (kind, d) in [
      ('plain', plainCar(b.id)),
      ('kitted', kittedCar(b.id)),
    ]) {
      final why = '${b.id} $kind';
      test(why, () async {
        expect(CarKit.validate(d), isEmpty, reason: why);
        final m = buildCarModel(d);
        final glb = exportCarGlb(m);
        final json = glbJson(glb)!;
        final extras = json['extras'] as Map;

        // Baked light (COLOR_0) in 16 bits: linear light in 8 rounds the
        // dark shades to a few sRGB steps.
        final accessors = (json['accessors'] as List).cast<Map>();
        for (final mesh in (json['meshes'] as List).cast<Map>()) {
          for (final p in (mesh['primitives'] as List).cast<Map>()) {
            final i = (p['attributes'] as Map)['COLOR_0'] as int?;
            if (i == null) continue;
            expect(accessors[i]['componentType'], 5123, reason: why);
            expect(accessors[i]['normalized'], isTrue, reason: why);
          }
        }

        // Parts alike share their lists: none is in the file twice.
        final bin = ByteData.sublistView(glb).getUint32(12, Endian.little) + 28;
        final views = (json['bufferViews'] as List).cast<Map>();
        final seen = <String>{};
        for (final a in accessors) {
          final v = views[a['bufferView'] as int];
          final at = bin + (v['byteOffset'] as int);
          final list = base64.encode(
            Uint8List.sublistView(glb, at, at + (v['byteLength'] as int)),
          );
          final what = {...a, 'bufferView': null, 'target': v['target']};
          expect(seen.add('$what $list'), isTrue, reason: '$why: $what twice');
        }

        // Size: the stated box is the file's own triangles'.
        // (What is hidden until switched on: the engine bay, the lamps
        // lit, the underglow's light; not in the size.)
        final real = glbMeshBox(glb, skip: (e) => e['visible'] == false);
        final (lo, hi) = readExportBounds(extras['bounds'])!;
        final size = (extras['size'] as List).cast<num>();
        for (var a = 0; a < 3; a++) {
          expect(lo[a], closeTo(real.min[a], 1e-3), reason: '$why min $a');
          expect(hi[a], closeTo(real.max[a], 1e-3), reason: '$why max $a');
          expect(size[a], closeTo(hi[a] - lo[a], 2e-4), reason: why);
        }

        // Forward: +Z. The file's box is the model's (what it shows)
        // turned: its length along z, its right side at -x.
        expect(extras['forward'], '+Z', reason: why);
        final mb = [
          double.infinity,
          double.infinity,
          double.infinity,
          -double.infinity,
          -double.infinity,
          -double.infinity,
        ];
        for (final p in m.pieces) {
          if (!carExports(p) || p.mesh.triangleCount == 0) continue;
          final pb = p.mesh.bounds;
          for (var k = 0; k < 3; k++) {
            mb[k] = math.min(mb[k], pb[k] + p.position[k]);
            mb[k + 3] = math.max(mb[k + 3], pb[k + 3] + p.position[k]);
          }
        }
        expect(real.min[2], closeTo(mb[0], 1e-3), reason: '$why back');
        expect(real.max[2], closeTo(mb[3], 1e-3), reason: '$why nose');
        expect(real.min[0], closeTo(-mb[5], 1e-3), reason: '$why right');
        expect(real.max[0], closeTo(-mb[2], 1e-3), reason: '$why left');
        expect(real.min[1], closeTo(mb[1], 1e-3), reason: why);
        expect(size[2], greaterThan(size[0]), reason: '$why long along z');
        // The steered (front) wheels ahead of the others, both sides.
        final nodes = (json['nodes'] as List).cast<Map>();
        final wheels = [
          for (final n in nodes)
            // (The wheels shown: each wheel's other tyre states are in
            // the file too, hidden: EXPORTS.md, Cars: Tyres.)
            if ((n['extras'] as Map?)?['wheel'] == true &&
                (n['extras'] as Map)['visible'] != false)
              n,
        ];
        expect(wheels, hasLength(4), reason: why);
        double z(Map n) => ((n['translation'] as List)[2] as num).toDouble();
        double x(Map n) => ((n['translation'] as List)[0] as num).toDouble();
        final front = [
          for (final w in wheels)
            if ((w['extras'] as Map)['steer'] == true) w,
        ];
        expect(front, hasLength(2), reason: why);
        for (final f in front) {
          for (final w in wheels) {
            if (!front.contains(w)) {
              expect(z(f), greaterThan(z(w)), reason: why);
            }
          }
        }
        // The right front wheel at -x.
        final rf = nodes.firstWhere((n) => n['name'] == 'wheel.front.right');
        expect(x(rf), lessThan(0), reason: '$why right side -x');

        // Every triangle the creator draws with everything shut: the
        // car as the creator puts it in a scene, and as engine3d reads
        // the file back.
        final count = carExportTriangles(m);
        expect(extras['triangles'], count, reason: why);
        final car = await instantiateCar(m);
        expect(_drawn(car.root), count, reason: '$why in the creator');
        car.dispose();
        final loaded = await loadGltfModel(glb, name: why);
        expect(_drawn(loaded.node), count, reason: '$why read back');

        // The parts that open, at their hinges, with their pieces.
        for (final mv in m.movers) {
          final n = nodes.firstWhere((n) => n['name'] == mv.id);
          final x = n['extras'] as Map;
          // (A weapon's joint is turned by a game: it is no lid.)
          expect(mv.joint != null, isWeapon(mv.id), reason: '$why ${mv.id}');
          expect(x['joint'], mv.joint, reason: '$why ${mv.id}');
          expect(
            x['opens'],
            mv.joint == null ? true : null,
            reason: '$why ${mv.id}',
          );
        }
        // Textured: the body's page and the interior's.
        final images = (json['images'] as List).cast<Map>();
        expect(images.map((i) => i['name']), containsAll(['car', 'cabin']));

        // It can be rebuilt from the file alone.
        expect(CarDesign.fromJson(glbDesign(glb)), d, reason: why);
        rows.add(
          '$why: ${exportSizeText(real)}, $count triangles, '
          '${m.movers.length} opening parts',
        );
      });
    }
  }
  tearDownAll(() {
    // ignore: avoid_print
    print(rows.join('\n'));
  });
}
