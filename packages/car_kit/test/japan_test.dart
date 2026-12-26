// The parts from the Japan photos (the retro front: the ribbed panel,
// the round pods, the chunky bumper; the shop box and its hatch; their
// looks): on which bodies they go and why not on the rest, what they
// build, and all of it read back from the exported .glb (the nodes, the
// hatch's node and how it opens, its state and its opening and the room
// inside in the game data), the front seats left as they were, and the
// patch of plain paint the panels are painted from. The business stripe
// (a livery): on every body, in its two colours, read back from the
// picture in the exported .glb.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:car_kit/src/bodies/gullwing_coupe_shape.dart';
import 'package:car_kit/src/bodies/kei_4x4_shape.dart';
import 'package:car_kit/src/bodies/kei_truck_shape.dart';
import 'package:car_kit/src/bodies/kei_van_shape.dart';
import 'package:car_kit/src/bodies/micro_van_shape.dart';
import 'package:car_kit/src/bodies/retro_coupe_shape.dart';
import 'package:car_kit/src/bodies/roadster_shape.dart';
import 'package:car_kit/src/bodies/shell_build.dart' show shellPlain;
import 'package:car_kit/src/bodies/tall_wagon_shape.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'support/car_cache.dart';

const _front = {
  'grille': 'ribbed',
  'headlights': 'roundPod',
  'bumperF': 'chunky',
};

/// The pieces each front part adds.
const _adds = {
  'grille': ['grille.panel'],
  'headlights': ['pod.right', 'pod.left'],
};

CarDesign _car(String body, [Map<String, String> more = const {}]) =>
    CarKit.repair(CarDesign(parts: {'body': body, ...more}));

List<double> _nums(Object? v) => [for (final x in v! as List) (x as num) * 1.0];

/// The picture named [name] in a .glb, decoded.
img.Image _glbPicture(Uint8List glb, String name) {
  final data = ByteData.sublistView(glb);
  final jsonLength = data.getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + jsonLength))) as Map;
  final bin = 20 + jsonLength + 8;
  final image = (json['images'] as List).cast<Map>().firstWhere(
    (i) => i['name'] == name,
  );
  final view = (json['bufferViews'] as List)[image['bufferView'] as int] as Map;
  final at = bin + ((view['byteOffset'] as int?) ?? 0);
  return img.decodePng(glb.sublist(at, at + (view['byteLength'] as int)))!;
}

int _far(img.Pixel p, int c) =>
    (p.r.toInt() - (c >> 16 & 255)).abs() +
    (p.g.toInt() - (c >> 8 & 255)).abs() +
    (p.b.toInt() - (c & 255)).abs();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the business stripe', () {
    const paint = 0xFFF4F1E6, band = 0xFFE8501E, line = 0xFF1D2B5C;
    CarDesign striped(String body, {int one = band, int two = line}) =>
        CarKit.repair(
          CarDesign(
            parts: {
              'body': body,
              'livery': 'businessStripe',
              'twoTone': 'mono',
              'paintFinish': 'solid',
            },
            colors: {'paint': paint, 'livery1': one, 'livery2': two},
          ),
        );

    test('is a livery of two colours, on every body', () {
      final o = CarKit.slot(Livery.slot)!.option('businessStripe')!;
      expect(Livery.businessStripe.colours, 2);
      for (final b in carBodies) {
        expect(CarKit.fitProblem(o, b), isNull, reason: b.id);
        expect(striped(b.id).parts['livery'], 'businessStripe', reason: b.id);
      }
    });

    for (final b in carBodies) {
      test('${b.id}: both sides carry it in the .glb, in its colours', () {
        final m = sharedCarModel(striped(b.id));
        final glb = sharedCarGlbOf(m);
        final extras = glbJson(glb)!['extras'] as Map;
        expect(
          (extras['design'] as Map)['parts'],
          containsPair('livery', 'businessStripe'),
        );
        final g = (extras['gameData'] as Map)['livery'] as Map;
        expect(g['livery'], 'businessStripe');
        expect(g['colors'], [band, line]);
        final picture = _glbPicture(glb, 'car');
        final f = modelledBodies[b.id]!.livery;
        final p = LiveryPaint(LiverySpec(livery: Livery.businessStripe), f);
        for (final face in [PanelFace.sideR, PanelFace.sideL]) {
          final z = face == PanelFace.sideR ? f.w2 : -f.w2;
          // Points well inside the band, in its line, and over it.
          final seen = [0, 0, 0], right = [0, 0, 0];
          for (var s = 0.3; s < f.length - 0.1; s += 0.04) {
            for (var h = f.base; h < f.belt(s); h += 0.012) {
              int k(double ds, double dh) =>
                  p.channel(face, s + ds, h + dh, z, 0, 0);
              final c = k(0, 0);
              if (k(0.03, 0) != c || k(-0.03, 0) != c) continue;
              if (c != 2 && (k(0, 0.03) != c || k(0, -0.03) != c)) continue;
              final (x, y) = f.texel(face, s, h);
              final want = [paint, band, line][c];
              int near(int y) {
                final px = picture.getPixel(x, y);
                return [
                  paint,
                  band,
                  line,
                ].reduce((a, b) => _far(px, a) <= _far(px, b) ? a : b);
              }

              seen[c]++;
              // (The fine line is about a texel high: it is in this
              // row or the one next to it.)
              final rows = c == 2 ? [y - 1, y, y + 1] : [y];
              if (rows.any((y) => near(y) == want)) right[c]++;
            }
          }
          // (The rest: the arches, the seams and handles drawn over it.)
          expect(seen[1], greaterThan(60), reason: '${b.id} $face band');
          expect(seen[2], greaterThan(10), reason: '${b.id} $face line');
          expect(right[1] / seen[1], greaterThan(0.75), reason: '${b.id} band');
          expect(right[2] / seen[2], greaterThan(0.5), reason: '${b.id} line');
          expect(right[0] / seen[0], greaterThan(0.6), reason: '${b.id} paint');
        }
      });
    }

    test('its colours are the design\'s: recoloured, the picture changes', () {
      final a = sharedCarModel(striped('keiVan'));
      final b = sharedCarModel(striped('keiVan', one: 0xFF1E8C8A));
      final c = sharedCarModel(striped('keiVan', two: 0xFFF2D640));
      expect(a.page, isNot(equals(b.page)));
      expect(a.page, isNot(equals(c.page)));
      expect(b.gameData['livery'], containsPair('colors', [0xFF1E8C8A, line]));
      // Only paint: on every body the same triangles as the plain car
      // (nothing new for the draw order to get wrong).
      for (final body in carBodies) {
        final d = striped(body.id);
        final plain = sharedCarModel(
          CarKit.repair(d.copyWith(parts: {...d.parts, 'livery': 'none'})),
        );
        expect(
          sharedCarModel(d).triangleCount,
          plain.triangleCount,
          reason: body.id,
        );
      }
    });
  });

  test('the retro front goes on every body, each part by itself too', () {
    for (final b in carBodies) {
      for (final e in _front.entries) {
        final o = CarKit.slot(e.key)!.option(e.value)!;
        expect(CarKit.fitProblem(o, b), isNull, reason: '${b.id} ${e.value}');
        final stock = sharedCarModel(_car(b.id));
        final m = sharedCarModel(_car(b.id, {e.key: e.value}));
        expect(m.design.parts[e.key], e.value, reason: b.id);
        final names = {for (final p in m.pieces) p.name};
        for (final n in _adds[e.key] ?? const <String>[]) {
          expect(names, contains(n), reason: '${b.id} ${e.value}');
          final p = m.pieces.firstWhere((p) => p.name == n);
          expect(p.mesh.triangleCount, greaterThan(0), reason: '${b.id} $n');
          expect(p.paint, isTrue, reason: '${b.id} $n');
        }
        expect(
          m.triangleCount,
          isNot(stock.triangleCount),
          reason: '${b.id} ${e.value}',
        );
      }
      // All three: two round lamps and their indicators, lit as any
      // headlamp is.
      final m = sharedCarModel(_car(b.id, _front));
      for (final side in ['right', 'left']) {
        for (final n in ['light.head.$side', 'light.head.$side.ind']) {
          final p = m.pieces.where((p) => p.name == n);
          expect(p, isNotEmpty, reason: '${b.id} $n');
          expect(CarLamp.of(n), isNotNull, reason: n);
        }
      }
    }
  });

  test('a knocked corner takes its pod with the headlamp', () {
    final m = sharedCarModel(_car('keiTruck', _front));
    for (final side in ['right', 'left']) {
      final pod = m.pieces.firstWhere((p) => p.name == 'pod.$side');
      final lamp = m.pieces.firstWhere((p) => p.name == 'lamp.head.$side');
      expect(damagePartOf(pod, 'keiTruck'), isNotNull);
      expect(damagePartOf(pod, 'keiTruck'), damagePartOf(lamp, 'keiTruck'));
    }
  });

  test('the box goes on every body: on a bed, or as a box back', () {
    final o = CarKit.slot(BackFit.slot)!.option('shopBox')!;
    var beds = 0;
    for (final b in carBodies) {
      expect(CarKit.fitProblem(o, b), isNull, reason: b.id);
      if (bedBack(CarKit.mountsOf(b)) != null) beds++;
      expect(
        _car(b.id, {
          'backFit': 'shopBox',
          'rearCabin': 'cargoFloor',
        }).parts['backFit'],
        'shopBox',
        reason: b.id,
      );
    }
    expect(beds, greaterThan(0));
  });

  test('the box and what stands on the roof say they do not go together', () {
    final box = CarKit.slot(BackFit.slot)!.option('shopBox')!;
    for (final (slot, id) in [
      (RoofRack.slot, RoofRack.values.last.name),
      (RoofSign.slot, 'beacon'),
    ]) {
      final o = CarKit.slot(slot)!.option(id)!;
      expect(
        CarKit.comboProblem(
          CarDesign(parts: {'body': 'keiTruck', 'backFit': 'shopBox'}),
          o,
        ),
        isNotEmpty,
        reason: '$slot.$id on a boxed truck',
      );
      expect(
        CarKit.comboProblem(
          CarDesign(parts: {'body': 'keiTruck', slot: id}),
          box,
        ),
        isNotEmpty,
        reason: 'the box under $slot.$id',
      );
      // (Repaired: one of the two gives way, the car still builds.)
      final d = _car('keiTruck', {'backFit': 'shopBox', slot: id});
      expect(
        d.parts['backFit'] == 'shopBox' && d.parts[slot] == id,
        isFalse,
        reason: '$slot.$id',
      );
    }
    // (A truck with no box keeps its rack.)
    final rack = CarKit.slot(RoofRack.slot)!.option(RoofRack.values.last.name)!;
    expect(
      CarKit.comboProblem(CarDesign(parts: {'body': 'keiTruck'}), rack),
      isNull,
    );
  });

  test('the looks: six, one faithful, each with its rims, on every body', () {
    expect(shopLooks.length, 6);
    expect(shopLooks.where((l) => l.faithful).length, 1);
    expect({for (final l in shopLooks) l.label}.length, shopLooks.length);
    expect({for (final l in shopLooks) l.colors['paint']}.length, 6);
    final channels = {for (final c in CarKit.channels) c.id};
    for (final l in shopLooks) {
      expect(
        l.colors.keys,
        containsAll(['paint', 'back', 'back2', 'accent', 'rim']),
      );
      expect(channels, containsAll(l.colors.keys), reason: l.label);
      for (final preset in CarKit.presets) {
        final d = CarKit.repair(l.applyTo(preset));
        for (final e in _front.entries) {
          expect(d.parts[e.key], e.value, reason: '${l.label} ${preset.body}');
        }
        // (On a bed, or as a box back where the rear is a cargo floor.)
        final bed = bedBack(CarKit.mountsOf(carBody(preset.body)!)) != null;
        if (bed) {
          expect(
            d.parts['backFit'],
            'shopBox',
            reason: '${l.label} ${preset.body}',
          );
        }
        expect(d.colors['rim'], l.colors['rim']);
      }
    }
  });

  test('the front seats and the driver stay as they were', () {
    for (final b in carBodies) {
      final stock = sharedCarModel(_car(b.id));
      final m = sharedCarModel(
        CarKit.repair(shopLooks.first.applyTo(_car(b.id))),
      );
      final front = [
        for (final s in m.seats)
          if (s.toJson()['row'] == 0) s.toJson(),
      ];
      expect(front.length, 2, reason: b.id);
      expect(front.where((s) => s['driver'] == true).length, 1, reason: b.id);
      expect(
        jsonEncode(front),
        jsonEncode([
          for (final s in stock.seats)
            if (s.toJson()['row'] == 0) s.toJson(),
        ]),
        reason: b.id,
      );
    }
  });

  for (final b in carBodies) {
    test('${b.id}: the retro front is in the .glb', () {
      final d = CarKit.repair(shopLooks.first.applyTo(_car(b.id)));
      final m = sharedCarModel(d);
      final json = glbJson(sharedCarGlbOf(m))!;
      final parts = ((json['extras'] as Map)['design'] as Map)['parts'] as Map;
      for (final e in _front.entries) {
        expect(parts, containsPair(e.key, e.value));
      }
      final nodes = (json['nodes'] as List).cast<Map>();
      final names = {for (final n in nodes) n['name']};
      for (final n in [
        'grille.panel',
        'grille',
        'pod.right',
        'pod.left',
        'lamp.head.right',
        'lamp.head.left',
        'light.head.right',
        'light.head.left',
        'light.head.right.ind',
        'light.head.left.ind',
        'bumper.front.nose',
      ]) {
        expect(names, contains(n), reason: b.id);
        expect(
          nodes.firstWhere((x) => x['name'] == n)['mesh'],
          isNotNull,
          reason: '${b.id} $n',
        );
      }
    });
  }

  group('the box in the .glb', () {
    for (final b in carBodies) {
      if (bedBack(CarKit.mountsOf(b)) == null) continue;
      for (final drive in Drive.values) {
        test('${b.id} ${drive.name}: nodes, the hatch and its state', () async {
          final d = CarKit.repair(
            shopLooks.first.applyTo(_car(b.id, {'drive': drive.name})),
          );
          final m = sharedCarModel(d);
          final glb = sharedCarGlbOf(m);
          final json = glbJson(glb)!;
          final extras = json['extras'] as Map;
          expect(
            (extras['design'] as Map)['parts'],
            containsPair('backFit', 'shopBox'),
          );
          final nodes = (json['nodes'] as List).cast<Map>();
          Map node(String name) => nodes.firstWhere((n) => n['name'] == name);
          for (final n in [
            'back.box.shell',
            'back.box.inside',
            'back.box.hatch',
            'back.box.awning',
          ]) {
            expect(node(n)['mesh'], isNotNull, reason: n);
          }
          // The hatch's node: it opens about its axis, the door under it.
          final g = (extras['gameData'] as Map)['back'] as Map;
          expect(g['fit'], 'shopBox');
          expect(g['place'], 'bed');
          expect(g['massKg'], BackFit.shopBox.kg);
          final hatch = g['hatch'] as Map;
          expect(hatch['node'], shopHatchId);
          final hinge = node(shopHatchId);
          final ex = hinge['extras'] as Map;
          expect(ex['opens'], isTrue);
          expect(ex['openAngle'], closeTo(shopHatchOpen, 1e-3));
          expect(hatch['openAngle'], closeTo(shopHatchOpen, 1e-6));
          final axis = _nums(ex['axis']);
          expect(axis[2].abs(), closeTo(1, 1e-6), reason: 'along the car');
          final kids = (hinge['children'] as List).cast<int>();
          // (The hatch, and its damage stages: the box takes damage.)
          final names = [for (final k in kids) nodes[k]['name'] as String];
          expect(names, contains('back.box.hatch'));
          expect(names.every((n) => n.startsWith('back.box.hatch')), isTrue);
          expect(hatch['states'], ['shut', 'open']);
          expect(hatch['state'], 'shut');
          // On the kerb side: away from the driver.
          final driver = (extras['gameData'] as Map)['seats'] as List;
          final seat = driver.cast<Map>().firstWhere(
            (s) => s['driver'] == true,
          );
          final driverX = _nums(seat['hip'])[0];
          expect(hatch['side'], driverX < 0 ? 'left' : 'right');
          // Its opening (in the file's axes): a tall wide hole in one
          // wall, the hinge along its top; the room inside behind it,
          // inside the whole box.
          final open = hatch['opening'] as Map;
          final lo = _nums(open['min']), hi = _nums(open['max']);
          expect(hi[2] - lo[2], greaterThan(0.6), reason: 'long');
          expect(hi[1] - lo[1], greaterThan(0.4), reason: 'tall');
          expect(lo[0], closeTo(hi[0], 1e-6), reason: 'in the wall');
          expect(lo[0].sign, -driverX.sign, reason: 'kerb side');
          final pivot = _nums(hinge['translation']);
          expect(pivot[1], closeTo(hi[1], 0.03));
          expect(pivot[0], closeTo(lo[0], 0.03));
          final room = g['inside'] as Map;
          final box = g['box'] as Map;
          final r0 = _nums(room['min']), r1 = _nums(room['max']);
          final b0 = _nums(box['min']), b1 = _nums(box['max']);
          for (var k = 0; k < 3; k++) {
            expect(r0[k], lessThan(r1[k]));
            // (The room's floor is the bed's, under the box's own foot
            // on the bed's walls: `back.box` is what the box builds.)
            if (k == 1) {
              expect(r0[k], lessThan(b0[k]), reason: 'the bed is its floor');
            } else {
              expect(
                r0[k],
                greaterThanOrEqualTo(b0[k] - 1e-6),
                reason: 'axis $k',
              );
            }
            expect(r1[k], lessThanOrEqualTo(b1[k] + 1e-6), reason: 'axis $k');
          }
          expect(lo[1], greaterThan(r0[1]));
          expect(hi[1], lessThan(r1[1]));
          expect(lo[2], greaterThan(r0[2]));
          expect(hi[2], lessThan(r1[2]));
          // The whole box is as big as what is drawn (the model's own
          // game data says the same as the file's).
          expect(g['triangles'], (m.gameData['back'] as Map)['triangles']);
          // Read back and opened as a game would: the door swings up
          // and out, and nothing else moves.
          final car = await loadGltfModel(glb, name: b.id);
          final hingeNode = car.node.byName()[shopHatchId]!;
          expect(car.node.byName()['back.box.hatch'], isNotNull);
          final under = <Node>{};
          hingeNode.visit(Matrix4.identity(), (n, _) => under.add(n));
          (double foot, double reach) doorNow() {
            var y = double.infinity, out = 0.0;
            car.node.visit(Matrix4.identity(), (n, world) {
              final mesh = n.mesh;
              if (mesh == null || !under.contains(n)) return;
              final p = mesh.positions;
              for (var i = 0; i + 2 < p.length; i += 3) {
                final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
                if (v.y < y) y = v.y;
                if (v.x.abs() > out) out = v.x.abs();
              }
            });
            return (y, out);
          }

          final (shutFoot, shutReach) = doorNow();
          hingeNode.rotation = Quaternion.axisAngle(
            Vector3(axis[0], axis[1], axis[2]),
            shopHatchOpen,
          );
          final (openFoot, openReach) = doorNow();
          expect(openFoot, greaterThan(shutFoot + 0.3), reason: 'lifts');
          expect(openReach, greaterThan(shutReach + 0.4), reason: 'swings out');
        });
      }
    }
  });

  test('every pose that opens everything opens the hatch', () {
    expect(CarPose.allOpen.of(shopHatchId), 1);
    expect(CarPose.shut.of(shopHatchId), 0);
    final m = sharedCarModel(_car('keiTruck', {'backFit': 'shopBox'}));
    final mv = m.movers.firstWhere((v) => v.id == shopHatchId);
    expect(mv.angle, shopHatchOpen);
    expect(m.pieces.where((p) => p.mover == shopHatchId).length, 1);
  });

  test('the patch of plain paint is plain on every body', () {
    final shapes = {
      'keiTruck': keiTruckShape,
      'keiVan': keiVanShape,
      'tallWagon': tallWagonShape,
      'roadster': roadsterShape,
      'gullwingCoupe': gullwingCoupeShape,
      'microVan': microVanShape,
      'retroCoupe': retroCoupeShape,
      'kei4x4': kei4x4Shape,
    };
    for (final e in shapes.entries) {
      final m = sharedCarModel(
        CarKit.repair(
          CarDesign(
            parts: {'body': e.key, 'twoTone': 'mono', 'paintFinish': 'solid'},
            colors: const {'paint': 0xFFF0802A},
          ),
        ),
      );
      final t = shellPlain(e.value);
      expect(t.w, greaterThanOrEqualTo(4), reason: e.key);
      final n = m.pageSize;
      var lo = 255, hi = 0;
      for (var y = t.y.toInt(); y < t.y + t.h; y++) {
        for (var x = t.x.toInt(); x < t.x + t.w; x++) {
          // (No seam's line, no washer jet: one paint, its sheen only.)
          final g = (m.page![y * n + x] >> 8) & 0xFF;
          if (g < lo) lo = g;
          if (g > hi) hi = g;
        }
      }
      expect(hi - lo, lessThan(24), reason: '${e.key} $lo..$hi');
    }
  });
}
