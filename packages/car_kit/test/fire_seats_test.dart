// Every body's .glb says where fires sit on it (extras.fire.seats: the
// engine, the lines an engine under the roof escapes by, the dash, the
// front, the tank's side and back leaks with their jets' way, the cabin
// floor, every window, every wheel arch), read back from the file alone;
// and the rim sparks stand as the file's tyres.sparks.place says.
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart' show rimSparkPixelsPerMetre, roadEffects;

import 'export_designs.dart';

Vector3 _v(Object? l) {
  final n = (l as List).cast<num>();
  return Vector3(n[0].toDouble(), n[1].toDouble(), n[2].toDouble());
}

/// The bounds of the loaded nodes called [name] (with what is under them).
(Vector3, Vector3)? _box(Node root, String name) {
  Vector3? lo, hi;
  void walk(Node n, Matrix4 parent, bool inside) {
    final world = parent * n.local;
    final take = inside || n.name == name;
    final p = n.mesh?.positions;
    if (take && p != null) {
      for (var i = 0; i + 2 < p.length; i += 3) {
        final v = world.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
        lo ??= v.clone();
        hi ??= v.clone();
        lo!.setValues(
          math.min(lo!.x, v.x),
          math.min(lo!.y, v.y),
          math.min(lo!.z, v.z),
        );
        hi!.setValues(
          math.max(hi!.x, v.x),
          math.max(hi!.y, v.y),
          math.max(hi!.z, v.z),
        );
      }
    }
    for (final c in n.children) {
      walk(c, world, take);
    }
  }

  walk(root, Matrix4.identity(), false);
  return lo == null ? null : (lo!, hi!);
}

void _checkSeat(Map s, String why, Vector3 lo, Vector3 hi) {
  expect(['panel', 'line', 'point', 'jet'], contains(s['rig']), reason: why);
  final x = _v(s['x']), y = _v(s['y']), z = _v(s['z']);
  for (final a in [x, y, z]) {
    expect(a.length, closeTo(1, 1e-6), reason: why);
  }
  expect(x.dot(y).abs(), lessThan(1e-6), reason: why);
  expect(y.dot(z).abs(), lessThan(1e-6), reason: why);
  expect(x.dot(z).abs(), lessThan(1e-6), reason: why);
  // (Up out of it, never upside down.)
  expect(y.y, greaterThan(0.5), reason: why);
  final o = _v(s['origin']);
  for (var a = 0; a < 3; a++) {
    expect(o[a], inInclusiveRange(lo[a] - 0.25, hi[a] + 0.25), reason: why);
  }
  if (s['rig'] == 'panel') {
    expect(s['width'], greaterThan(0.2), reason: why);
    expect(s['length'], greaterThan(0.2), reason: why);
  }
  if (s['rig'] == 'line') {
    expect(s['width'], greaterThan(0.1), reason: why);
    expect(s['depth'], greaterThan(0), reason: why);
  }
  if (s['rig'] == 'jet') {
    expect(_v(s['dir']), z, reason: why);
  }
}

void main() {
  test('every body\'s file holds its fire seats', () async {
    for (final body in carBodies) {
      for (final d in [plainCar(body.id), kittedCar(body.id)]) {
        final glb = exportCarGlb(buildCarModel(d));
        final extras = glbJson(glb)!['extras']! as Map;
        final b = extras['bounds'] as Map;
        final lo = _v(b['min']), hi = _v(b['max']);
        final fire = extras['fire'] as Map;
        expect(fire['space'], isNotEmpty);
        expect(fire['rigs'], isNotEmpty);
        final seats = fire['seats'] as Map;
        final why = d.name;
        for (final k in [
          'engine',
          'dash',
          'front',
          'tankSide',
          'tankBack',
          'cabinFloor',
        ]) {
          _checkSeat(seats[k] as Map, '$why $k', lo, hi);
        }
        final engine = seats['engine'] as Map;
        expect(engine['rig'], 'panel');
        expect(engine['underRoof'], isA<bool>());
        if (engine['underRoof'] == true) {
          final escape = (engine['escape'] as List).cast<Map>();
          expect([for (final e in escape) e['side']], ['right', 'left']);
          for (final e in escape) {
            _checkSeat(e, '$why escape', lo, hi);
            expect(e['depth'], carFireDepths['engineEscape']);
          }
        } else {
          expect(engine['escape'], isNull, reason: why);
        }
        expect((seats['dash'] as Map)['rig'], 'point');
        expect((seats['front'] as Map)['depth'], carFireDepths['front']);
        // The leaks point out of the right side (-X) and out of the back.
        expect(_v((seats['tankSide'] as Map)['dir']).x, lessThan(-0.9));
        expect(_v((seats['tankBack'] as Map)['dir']).z, lessThan(-0.9));
        // The cabin floor is on the floor.
        expect(
          _v((seats['cabinFloor'] as Map)['origin']).y,
          ((extras['cabin'] as Map)['floorY'] as num).toDouble(),
        );
        final windows = (seats['windows'] as Map).cast<String, Map>();
        expect(windows.keys, contains('glass.windscreen'), reason: why);
        for (final e in windows.entries) {
          expect(carFireWindows, contains(e.key));
          _checkSeat(e.value, '$why ${e.key}', lo, hi);
          expect(e.value['depth'], carFireDepths['window']);
        }
        final wheels = ((extras['tyres'] as Map)['wheels'] as Map).keys;
        final arches = (seats['arches'] as Map).cast<String, Map>();
        expect(arches.keys, wheels, reason: why);
        for (final e in arches.entries) {
          _checkSeat(e.value, '$why arch ${e.key}', lo, hi);
          // (Over its wheel, outward on its side.)
          final hub = _v(
            ((extras['tyres'] as Map)['wheels'] as Map)[e.key]['hub'],
          );
          final o = _v(e.value['origin']);
          expect(o.z, closeTo(hub.z, 1e-9));
          expect(o.y, greaterThan(hub.y));
          expect(_v(e.value['z']).x.sign, hub.x.sign);
        }

        // Where the loaded file has the parts the seats sit on.
        final root = (await loadGltfModel(glb, name: why)).node;
        final dash = _box(root, 'dash');
        if (dash != null) {
          final o = _v((seats['dash'] as Map)['origin']);
          for (var a = 0; a < 3; a++) {
            expect(
              o[a],
              inInclusiveRange(dash.$1[a] - 1e-6, dash.$2[a] + 1e-6),
              reason: '$why dash',
            );
          }
        }
        final screen = _box(root, 'glass.windscreen')!;
        expect(
          _v(windows['glass.windscreen']!['origin']).y,
          closeTo(screen.$1.y + 0.03, 1e-4),
          reason: '$why windscreen',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('the engine shut in under the roof escapes along the sills', () {
    final van = glbJson(exportCarGlb(buildCarModel(plainCar('keiVan'))))!;
    final engine =
        (((van['extras'] as Map)['fire'] as Map)['seats'] as Map)['engine']
            as Map;
    expect(engine['underRoof'], isTrue);
    expect((engine['escape'] as List).length, 2);
    final hatch = glbJson(exportCarGlb(buildCarModel(plainCar('hotHatch'))))!;
    expect(
      ((((hatch['extras'] as Map)['fire'] as Map)['seats'] as Map)['engine']
          as Map)['underRoof'],
      isFalse,
    );
  });

  test('rim sparks stand as the file\'s tyres.sparks.place says', () async {
    final glb = exportCarGlb(buildCarModel(plainCar('hotHatch')));
    final root = (await loadGltfModel(glb, name: 'car')).node;
    final sw = CarGlbSwitches(root, glb);
    expect(sw.sparks, isNotNull);
    final wheel =
        (((glbJson(glb)!['extras'] as Map)['tyres'] as Map)['wheels']
            as Map)['rear.right'];
    final contact = _v((wheel['rimContacts'] as List).first);
    final hub = _v(wheel['hub']);
    final thrown = Vector3(0, 0, -1);
    final place = sw.sparks!['place'] as Map;
    // From the side: the end-on picture all but gone.
    final side = sw.rimSparks(
      strength: 'steady',
      contact: contact,
      hub: hub,
      thrown: thrown,
      camera: contact + Vector3(-5, 1, 0),
    );
    expect([for (final c in side) c.part], ['flat', 'upright', 'end']);
    final [flat, upright, end] = side;
    expect(flat.effect, (sw.sparks!['effects'] as Map)['steady']);
    expect(end.effect, (sw.sparks!['endEffects'] as Map)['steady']);
    expect(flat.pivot.y, closeTo(contact.y + place['flat']['lift'], 1e-9));
    expect(flat.right, -thrown);
    // (Out: from the hub towards the contact, the right side's -X.)
    expect(flat.up.x, lessThan(0));
    expect(upright.up, Vector3(0, 1, 0));
    expect(
      upright.pivot.x,
      closeTo(contact.x - (place['upright']['out'] as num), 1e-9),
    );
    expect(end.opacity, lessThan(0.01));
    expect(
      end.pivot.z,
      closeTo(contact.z - (place['end']['back'] as num), 1e-9),
    );
    // From behind: the end-on picture full, facing the camera.
    final behind = sw.rimSparks(
      strength: 'shower',
      contact: contact,
      hub: hub,
      thrown: thrown,
      camera: contact + Vector3(0, 1, -6),
    );
    expect(behind[2].opacity, closeTo(1, 1e-9));
    expect(behind[2].right.dot(Vector3(0, 0, 1)).abs(), lessThan(1e-9));
    // (The pivot of every picture is on the road, its drawing's foot: up
    // from the frame's bottom edge by the room under the drawing.)
    for (final c in behind) {
      final corners = c.corners;
      final bm = (c.effect['billboardMetres'] as num).toDouble();
      expect((corners[0] - corners[3]).length, closeTo(bm, 1e-9));
      final fx = roadEffects.firstWhere((f) => f.name == c.effect['name']);
      final under = fx.frameRoom.bottom / rimSparkPixelsPerMetre;
      expect((c.pivot - corners[3]).dot(c.up), closeTo(under, 1e-9));
      expect(under, inExclusiveRange(0, 0.3));
    }
  });
}
