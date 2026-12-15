// The fun park's rides: their data for games (states, seats on moving
// parts, paths), their moving parts posed while running, the sample
// park's track and lane pieces joining into loops, and the .glb's ride
// extras.
import 'dart:convert';
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

List<RoomObjectType> _rides() => [
  for (final t in roomObjects)
    if (t.tags.ride != null) t,
];

/// [o]'s path ends in room space (x, z).
List<Vector3> _ends(RoomDesign d, PlacedObject o) {
  final t = roomObjectType(o.type)!;
  final (x, y, z, a) = objectPlacement(d, o);
  final q = Quaternion.axisAngle(Vector3(0, 1, 0), a);
  final p = t.tags.ride!.path;
  return [
    for (final (px, _, pz) in [p.first, p.last])
      q.rotated(Vector3(px, 0, pz)) + Vector3(x, 0, z),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every ride runs, its seats ride its parts, pieces have paths', () {
    final ids = {for (final t in _rides()) t.id};
    for (final id in [
      'rdKartCream',
      'rdSemi',
      'rdEngine',
      'rdCar',
      'rdBiplanes',
      'rdCarousel',
      'rdTrack',
      'rdTrackCurve',
      'rdLane',
      'rdLaneCurve',
    ]) {
      expect(ids, contains(id));
    }
    for (final t in _rides()) {
      final k = t.shape();
      if (t.tags.ride!.kind == 'piece') {
        expect(t.tags.states, isEmpty, reason: t.id);
        expect(t.tags.ride!.path.length, greaterThan(1), reason: t.id);
        continue;
      }
      expect(t.tags.states, ['off', 'running'], reason: t.id);
      expect(k.moving.values.where((m) => m.rides), isNotEmpty, reason: t.id);
      for (final s in t.tags.seats) {
        if (s.part != null) {
          expect(
            k.moving.containsKey(s.part),
            isTrue,
            reason: '${t.id} ${s.part}',
          );
        }
      }
    }
    final carousel = roomObjectType('rdCarousel')!;
    expect(carousel.tags.seats.length, 13); // 11 horses, the dragon, a chariot
    // Bodies A and B in turn (one seat, two), all A, all B.
    expect(roomObjectType('rdBiplanes')!.tags.seats.length, 9);
    expect(roomObjectType('rdBiplanesA')!.tags.seats.length, 6);
    expect(roomObjectType('rdBiplanesB')!.tags.seats.length, 12);
  });

  test('the biplanes: bodies, colourways, bulbs playing patterns', () {
    final t = roomObjectType('rdBiplanes')!;
    final k = t.shape();
    expect(
      [for (var i = 0; i < 6; i++) k.moving['plane$i']!.info['body']],
      ['A', 'B', 'A', 'B', 'A', 'B'],
    );
    expect({
      for (var i = 0; i < 6; i++) k.moving['plane$i']!.info['look'],
    }, hasLength(6));
    final l = t.tags.ride!.lights!;
    expect(k.moving['bulb5_7']!.parent, 'arm5');
    final w = l.wear;
    expect(
      w.dead.length + w.tired.length + w.dim.length + w.stuck.length,
      {...w.dead, ...w.tired, ...w.dim, ...w.stuck}.length,
    );
    expect(l.toJson()['dead'], l.toJson()['dead']); // same every time
    // Fill: one by one out to the tip on a healthy string.
    final healthy = [
      for (var s = 0; s < 6; s++)
        if (![for (var b = 0; b < 8; b++) s * 8 + b]
            .any({...w.dead, ...w.tired, ...w.dim, ...w.stuck}.contains))
          s,
    ];
    expect(healthy, isNotEmpty);
    final s = healthy.first;
    final t0 = 3 * l.cycle + s * l.offset * 0.09 + 0.001;
    expect(
      [for (var b = 0; b < 8; b++) l.on(s, b, t0 + 0.09 * 2)],
      [true, true, true, false, false, false, false, false],
    );
    // The dark gap between patterns; dead never, stuck always.
    expect(l.on(s, 0, l.cycle - 0.1), isFalse);
    final dead = w.dead.first, stuck = w.stuck.first;
    expect(l.on(dead ~/ 8, dead % 8, 0.05), isFalse);
    expect(l.on(stuck ~/ 8, stuck % 8, l.cycle - 0.1), isTrue);
    // Bulbs swap glow and dim with the pattern while posed.
    final node = objectNode(
      t,
      state: {'on': true, 'running': true, 'time': t0},
    );
    Node? find(Node n, String name) {
      if (n.name == name) return n;
      for (final c in n.children) {
        final f = find(c, name);
        if (f != null) return f;
      }
      return null;
    }

    expect(find(node, 'x_bulb${s}_0'), isNotNull);
  });

  test('a running ride poses its parts; at rest horses stand apart', () {
    final t = roomObjectType('rdCarousel')!;
    final off = objectNode(t, state: {'on': false});
    final run = objectNode(t, state: {'on': true, 'running': true, 'time': 2});
    Node find(Node n, String name) => n.name == name
        ? n
        : n.children
              .map((c) => find(c, name))
              .firstWhere((x) => x.name == name, orElse: () => Node(name: '-'));
    final p0 = find(off, 'x_platform'), p1 = find(run, 'x_platform');
    expect(p0.name, 'x_platform');
    expect((p1.rotation.w - p0.rotation.w).abs(), greaterThan(1e-3));
    final h0 = find(off, 'x_horse0').position.y;
    final h1 = find(off, 'x_horse1').position.y;
    expect((h0 - h1).abs(), closeTo(0.28, 0.01));
  });

  test('the fun park\'s track and lane pieces join into loops', () {
    final d = funParkSample;
    for (final kind in ['rail', 'lane']) {
      final ends = <Vector3>[];
      for (final o in d.objects) {
        final r = roomObjectType(o.type)!.tags.ride;
        if (r?.kind == 'piece' && r!.track == kind) ends.addAll(_ends(d, o));
      }
      expect(ends, isNotEmpty);
      for (final e in ends) {
        final near = ends.where((f) => (f - e).length < 0.02).length;
        expect(near, 2, reason: '$kind end at $e joins one other');
      }
    }
  });

  test('the .glb carries each ride\'s data and moving parts', () {
    final glb = exportRoomGlb(funParkSample);
    final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
    final json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    final nodes = (json['nodes'] as List).cast<Map<String, Object?>>();
    Map<String, Object?> extras(String name) =>
        nodes.firstWhere((n) => n['name'] == name)['extras']!
            as Map<String, Object?>;
    final id = funParkSample.objects
        .firstWhere((o) => o.type == 'rdCarousel')
        .id;
    final e = extras('obj_$id');
    expect(e['state'], 'running');
    expect((e['logic']! as Map)['ride'], containsPair('kind', 'spin'));
    final parts = (e['rideParts']! as List).cast<Map>();
    expect(parts.firstWhere((p) => p['part'] == 'platform')['rpm'], 4.5);
    expect(parts.firstWhere((p) => p['part'] == 'horse0')['bob'], 0.14);
    expect(extras('${id}_horse0')['parent'], 'platform');
  });
}
