// The engine bay's 2D / 3D toggle: a drawn picture in the open bay (the
// start) or the modelled engine. The picture lies in every body's bay,
// is hidden with the bay shut, nothing pokes through it; 3D is the
// engine as it was; old designs load as 2D.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'support/car_cache.dart';

CarModel _build(String body, [Map<String, String> parts = const {}]) =>
    sharedCarModel(CarKit.repair(CarDesign(parts: {'body': body, ...parts})));

Iterable<Vector3> _points(CarPiece p) sync* {
  final v = p.mesh.positions;
  for (var i = 0; i < v.length; i += 3) {
    yield Vector3(v[i], v[i + 1], v[i + 2]) + p.position;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the slot: 2D pictures first, then 3D; kept by a shuffle', () {
    final s = CarKit.slot(BayView.slot)!;
    expect(
      [for (final o in s.options) o.id],
      ['picture1', 'picture2', 'model'],
    );
    expect(s.start, 'picture1');
    expect(s.area, 'engine');
    expect(s.keep, isTrue);
    for (final b in carBodies) {
      for (final o in s.options) {
        expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} ${o.id}');
      }
    }
  });

  test('an old design without the setting loads as 2D', () {
    final old = CarDesign.fromJson(
      jsonDecode(
        '{"kind":"car","version":1,"name":"Old","parts":{"body":"hotHatch",'
        '"engine":"turboThree"},"colors":{}}',
      ),
    );
    expect(BayView.of(old), BayView.picture1);
    expect(BayView.of(CarKit.repair(old)), BayView.picture1);
    final m = sharedCarModel(old);
    expect(m.pieces.where((p) => p.picture), hasLength(1));
    expect(m.bayPicture, isNotNull);
  });

  test('the choice survives JSON', () {
    for (final v in BayView.values) {
      final d = CarKit.repair(
        CarDesign(parts: {'body': 'keiTruck', BayView.slot: v.name}),
      );
      final back = CarDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(BayView.of(back), v);
    }
  });

  test('the generated data matches the pictures in assets/', () {
    for (final (i, name) in ['bay_one', 'bay_two'].indexed) {
      final png = img.decodePng(
        File('assets/engine_bay/$name.png').readAsBytesSync(),
      )!;
      final page = bayPicturePage(BayView.values[i])!;
      for (var y = 0; y < bayPictureHeight; y++) {
        for (var x = 0; x < bayPictureWidth; x++) {
          final q = png.getPixel(x, y);
          final c =
              0xFF000000 | q.r.toInt() << 16 | q.g.toInt() << 8 | q.b.toInt();
          expect(page[y * bayPictureTexels + x], c, reason: '$name $x,$y');
        }
      }
    }
  });

  test('the picture\'s painted edges take the car\'s paint', () {
    Set<int> edge(int paint) {
      final m = sharedCarModel(
        CarKit.repair(
          CarDesign(
            parts: const {'body': 'hotHatch'},
            colors: {'paint': paint},
          ),
        ),
      );
      final px = m.bayPicture!;
      return {for (var y = 0; y < 3; y++) px[y * bayPictureTexels + 40]};
    }

    final red = edge(0xC02020), blue = edge(0x2040C0);
    expect(red.intersection(blue), isEmpty);
    // (The engine itself stays as drawn.)
    int middle(int paint) => sharedCarModel(
      CarKit.repair(
        CarDesign(parts: const {'body': 'hotHatch'}, colors: {'paint': paint}),
      ),
    ).bayPicture![40 * bayPictureTexels + 64];
    expect(middle(0xC02020), middle(0x2040C0));
  });

  // Drawn anyway under a shut cover, the picture changes a pixel or
  // two down the shut lines at most (as the modelled engine).
  test('2D: under a shut cover nothing of the picture shows', () async {
    // (Drawn as the app draws: on the graphics card where there is one
    // (a depth buffer, hard PS1 edges), else the Classic renderer. A
    // recorded Classic paint() under Impeller has every edge smoothed by
    // Impeller's own multisampling, so the shut lines' hairline gaps and
    // the order of overlapping edges tint whole lines of pixels.)
    await GpuRenderer.prepare();
    final renderer = GpuRenderer();
    const size = 128;
    Future<Uint8List> shot(Scene scene, Camera cam) async {
      final img = await renderer.renderImage(
        scene,
        cam,
        const RenderOptions(fog: false, wobble: false),
        width: size,
        height: size,
      );
      final px = (await img.toByteData())!.buffer.asUint8List();
      img.dispose();
      renderer.clearCache();
      return px;
    }

    for (final id in modelledBodies.keys) {
      final m = sharedCarModel(CarKit.repair(CarDesign(parts: {'body': id})));
      final car = await instantiateCar(m);
      final scene = Scene(sky: 0xFF204060)..root.add(car.root);
      final nodes = car.root.byName();
      final bounds = visibleBounds(car.root)!;
      var differ = 0, views = 0;
      for (final (yaw, pitch) in flushViews(turns: 8)) {
        final cam = flushCamera(bounds, yaw, pitch);
        final hidden = await shot(scene, cam);
        for (final p in m.pieces.where((p) => p.picture)) {
          nodes[p.name]!.visible = true;
        }
        final drawn = await shot(scene, cam);
        car.pose = CarPose.shut;
        views++;
        for (var i = 0; i < hidden.length; i += 4) {
          if (hidden[i] != drawn[i] ||
              hidden[i + 1] != drawn[i + 1] ||
              hidden[i + 2] != drawn[i + 2]) {
            differ++;
          }
        }
      }
      // (A pixel here and there down a shut line: under 1 in 5000.)
      expect(differ, lessThan(views * size * size / 5000), reason: id);
      car.dispose();
    }
  });

  for (final body in modelledBodies.keys) {
    group(body, () {
      for (final view in [BayView.picture1, BayView.picture2]) {
        test('${view.name}: one picture over the whole bay, no engine', () {
          final m = _build(body, {BayView.slot: view.name});
          final bay = m.pieces.where((p) => p.bay).toList();
          expect(bay.map((p) => p.name), [bayPictureName]);
          final pic = bay.single;
          expect(pic.picture, isTrue);
          expect(m.bayPicture, hasLength(bayPictureTexels * bayPictureTexels));
          expect(m.bayPictureSize, bayPictureTexels);
          final box = m.mounts.find(MountKind.engineBay) as BoxMount;
          final lift = m.lift;
          final ps = _points(pic).toList();
          double lo(double Function(Vector3) f) =>
              ps.map(f).reduce((a, b) => a < b ? a : b);
          double hi(double Function(Vector3) f) =>
              ps.map(f).reduce((a, b) => a > b ? a : b);
          // Flat (under a bonnet: sloping with it), as high as the
          // modelled engine's top (under the opening), across the whole
          // bay.
          final sloped = m.bayAccess == 'bonnet';
          if (!sloped) {
            expect(hi((p) => p.y) - lo((p) => p.y), lessThan(1e-6));
          }
          if (!sloped) {
            expect(
              lo((p) => p.y),
              lessThanOrEqualTo(box.max.y + lift - bayPictureDrop + 1e-6),
            );
          }
          final engineTop =
              sharedCarModel(
                    CarKit.repair(
                      CarDesign(parts: {'body': body, BayView.slot: 'model'}),
                    ),
                  ).pieces
                  .where((p) => p.bay)
                  .expand(_points)
                  .map((p) => p.y)
                  .reduce((a, b) => a > b ? a : b);
          expect(lo((p) => p.y), closeTo(engineTop, sloped ? 0.13 : 0.06));
          expect(lo((p) => p.x), closeTo(box.min.x, 0.005));
          expect(hi((p) => p.x), closeTo(box.max.x, 0.005));
          expect(lo((p) => p.z), closeTo(box.min.z, 0.005));
          expect(hi((p) => p.z), closeTo(box.max.z, 0.005));
          // Facing up (as the bonnet's curve down to the nose is, at most);
          // its texels inside the picture.
          final n = pic.mesh.normals;
          for (var i = 0; i < n.length; i += 3) {
            expect(n[i + 1], sloped ? greaterThan(0.5) : closeTo(1, 1e-6));
          }
          final uv = pic.mesh.uvs;
          for (var i = 0; i < uv.length; i += 2) {
            expect(uv[i], inInclusiveRange(0, 1));
            expect(uv[i + 1], inInclusiveRange(0, bayPictureHeight / 128));
          }
        });
      }

      test('nothing pokes up through the picture', () {
        final m = _build(body);
        final pic = m.pieces.firstWhere((p) => p.picture);
        final ps = _points(pic).toList();
        // (It slopes under a bonnet: its height at each place along it.)
        final row = ps.toList()..sort((a, b) => a.x.compareTo(b.x));
        double yAt(double x) {
          for (var i = 1; i < row.length; i++) {
            if (row[i].x < x || row[i].x - row[i - 1].x < 1e-9) continue;
            final u = (x - row[i - 1].x) / (row[i].x - row[i - 1].x);
            return row[i - 1].y + (row[i].y - row[i - 1].y) * u;
          }
          return row.last.y;
        }

        final x0 = ps.map((p) => p.x).reduce((a, b) => a < b ? a : b);
        final x1 = ps.map((p) => p.x).reduce((a, b) => a > b ? a : b);
        final z0 = ps.map((p) => p.z).reduce((a, b) => a < b ? a : b);
        final z1 = ps.map((p) => p.z).reduce((a, b) => a > b ? a : b);
        // (What opens to show the bay moves out of the way.)
        final cover = m.bayAccess;
        for (final p in m.pieces) {
          if (p.bay || p.mover == cover || p.wheel || p.ground) continue;
          final v = p.mesh.positions, idx = p.mesh.indices;
          for (var t = 0; t < idx.length; t += 3) {
            final tri = [
              for (var k = 0; k < 3; k++)
                Vector3(
                      v[idx[t + k] * 3],
                      v[idx[t + k] * 3 + 1],
                      v[idx[t + k] * 3 + 2],
                    ) +
                    p.position,
            ];
            final inside = tri.every(
              (q) =>
                  q.x > x0 + 0.01 &&
                  q.x < x1 - 0.01 &&
                  q.z > z0 + 0.01 &&
                  q.z < z1 - 0.01,
            );
            if (!inside) continue;
            final above = tri.any((q) => q.y > yAt(q.x) + 1e-4);
            final below = tri.any((q) => q.y < yAt(q.x) - 1e-4);
            expect(above && below, isFalse, reason: '${p.name} crosses it');
          }
        }
      });

      // What the owner missed: from beside the car, as a game looks at
      // it, the engine shows over the front of an open bay.
      if (_build(body).bayAccess == 'bonnet') {
        for (final view in BayView.values) {
          for (final lid in CarKit.slot('bonnet')!.options) {
            test('${view.name}, ${lid.id}: close under the shut bonnet', () {
              final m = _build(body, {
                BayView.slot: view.name,
                'bonnet': lid.id,
              });
              final under = bayCover(m.pieces, m.mounts)!;
              final box = m.mounts.find(MountKind.engineBay) as BoxMount;
              var least = double.infinity;
              for (final p in m.pieces.where((p) => p.bay)) {
                for (final q in _points(p)) {
                  if (q.x > box.max.x + 1e-6) continue;
                  least = math.min(least, under(q.x, q.z) - q.y);
                }
              }
              expect(least, greaterThan(0.005), reason: lid.id);
              if (view.isPicture) {
                expect(least, lessThan(0.04), reason: lid.id);
              }
            });
          }
        }
      }

      test('the picture shows only with the bay open', () async {
        final car = await buildCar(
          CarKit.repair(CarDesign(parts: {'body': body})),
        );
        final node = car.root.byName()[bayPictureName]!;
        expect(node.visible, isFalse);
        expect(node.material!.texture, isNotNull);
        car.pose = CarPose({car.model.bayAccess: 1});
        expect(node.visible, isTrue);
        car.pose = CarPose.shut;
        expect(node.visible, isFalse);
        car.dispose();
      });

      test('3D: the modelled engine, as it was', () {
        final d = CarKit.repair(
          CarDesign(parts: {'body': body, BayView.slot: 'model'}),
        );
        final m = sharedCarModel(d);
        expect(m.bayPicture, isNull);
        expect(m.pieces.where((p) => p.picture), isEmpty);
        final b = CarKit.bodyOf(d);
        final old = buildEngine(
          EngineSpec.of(d),
          mountsFor(b, d.drive),
          wheels: WheelSpec.of(d, b),
          kit: KitSpec.of(d),
          modelled: true,
        );
        final now = [
          for (final p in m.pieces)
            if (p.engine || p.bay) p,
        ];
        expect(now.map((p) => p.name), old.map((p) => p.name));
        for (final (i, p) in now.indexed) {
          expect(p.bay, old[i].bay);
          final up = p.position.y - old[i].position.y - m.lift;
          if (m.bayAccess == 'bonnet' && p.bay) {
            // (Set up under the bonnet, all of it by as much.)
            expect(up, inInclusiveRange(0, 0.3), reason: p.name);
            final first = now.firstWhere((q) => q.bay && q.name == p.name);
            expect(first.position.y, p.position.y);
          } else {
            expect(up, closeTo(0, 1e-9), reason: p.name);
          }
          expect(p.mesh.positions, old[i].mesh.positions, reason: p.name);
        }
        // And 2D keeps everything of it that is not in the bay.
        final pic = _build(body);
        expect(
          [
            for (final p in pic.pieces)
              if (p.engine && !p.bay) p.name,
          ],
          [
            for (final p in old)
              if (!p.bay && p.engine) p.name,
          ],
        );
      });
    });
  }
}
