// Every car has two front seats side by side and its steering wheel in
// front of the driver's seat, never in the middle of the dash, read back
// from the exported car .glb alone (its seat nodes and game data, and the
// steering wheel's triangles as engine3d loads them). The driver sits on
// the same side in every body (the Kei Truck's side; the other side with
// left-hand drive), and the Micro Van, a kei van, is checked against the
// Kei Truck itself.
import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

/// What the export says of [d]: each front seat's hips across (file x)
/// and whether it is the driver's, and the steering wheel's middle
/// across (the middle of its triangles' reach, file x).
Future<({List<(double x, bool driver)> front, double wheelX, double halfW})>
_read(CarDesign d) async {
  final m = buildCarModel(d);
  final glb = exportCarGlb(m);
  final json = glbJson(glb)!;
  final extras = json['extras']! as Map;
  final game = extras['gameData']! as Map;
  final nodes = (json['nodes']! as List).cast<Map>();
  final front = <(double, bool)>[];
  for (final s in (game['seats']! as List).cast<Map>()) {
    if (s['row'] != 0) continue;
    // (The seat's node is where the game data says.)
    final node = nodes.firstWhere((n) => n['name'] == s['node']);
    final t = [for (final v in node['translation']! as List) (v as num) * 1.0];
    final hip = [for (final v in s['hip']! as List) (v as num) * 1.0];
    expect(t[0], closeTo(hip[0], 1e-3), reason: '${d.name} ${s['node']}');
    front.add((hip[0], s['driver'] == true));
  }
  final car = await loadGltfModel(glb, name: d.name);
  var lo = double.infinity, hi = double.negativeInfinity, found = 0;
  car.node.visit(Matrix4.identity(), (n, world) {
    final mesh = n.mesh;
    if (mesh == null || !n.name.toLowerCase().contains('steering')) return;
    found++;
    final p = mesh.positions;
    for (var i = 0; i + 2 < p.length; i += 3) {
      final x = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2])).x;
      if (x < lo) lo = x;
      if (x > hi) hi = x;
    }
  });
  expect(found, greaterThan(0), reason: '${d.name}: a steering wheel node');
  return (front: front, wheelX: (lo + hi) / 2, halfW: m.body.width / 2);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final drive in Drive.values) {
    group('${drive.name}:', () {
      CarDesign car(String body) =>
          plainCar(body).withPart('drive', drive.name);
      late final double truckDriverX;
      setUpAll(() async {
        final t = await _read(car('keiTruck'));
        truckDriverX = t.front.firstWhere((s) => s.$2).$1;
      });

      for (final b in carBodies) {
        test('${b.id}: two front seats, the wheel before the driver', () async {
          final r = await _read(car(b.id));
          expect(r.front, hasLength(2), reason: '${b.id}: two front seats');
          final driver = r.front.where((s) => s.$2).toList();
          expect(driver, hasLength(1), reason: '${b.id}: one driver');
          final dx = driver.single.$1;
          final px = r.front.firstWhere((s) => !s.$2).$1;
          // Side by side, one each side of the middle.
          expect(dx.sign, isNot(px.sign), reason: '${b.id}: side by side');
          expect((dx - px).abs(), greaterThan(0.4), reason: b.id);
          // The driver on the Kei Truck's side.
          expect(dx.sign, truckDriverX.sign, reason: '${b.id}: driver side');
          // The wheel: never in the middle; in front of the driver.
          expect(
            r.wheelX.abs(),
            greaterThan(0.15),
            reason: '${b.id}: the steering wheel is centred',
          );
          expect(r.wheelX.sign, dx.sign, reason: '${b.id}: wheel side');
          expect(
            r.wheelX,
            closeTo(dx, 0.08),
            reason: '${b.id}: the wheel before the driver',
          );
          expect(r.wheelX.abs(), lessThan(r.halfW), reason: b.id);
        });
      }

      test('the Micro Van drives from the Kei Truck\'s seat side', () async {
        final van = await _read(car('microVan'));
        final truck = await _read(car('keiTruck'));
        final vd = van.front.firstWhere((s) => s.$2).$1;
        final td = truck.front.firstWhere((s) => s.$2).$1;
        expect(vd, closeTo(td, 0.05));
        expect(van.wheelX, closeTo(truck.wheelX, 0.05));
      });
    });
  }
}
