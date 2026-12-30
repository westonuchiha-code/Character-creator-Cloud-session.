// What a breakable thing comes apart into (break_pieces.dart), read back
// from exported rooms: every thing that smashes or blows up, in every
// colourway and look, has its pieces in the file, whole, light, in its
// own colours and just where the thing stands.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> json(Uint8List glb) {
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

RoomDesign one(RoomObjectType t, {String? way, int look = 0}) {
  final d = placeObject(
    const RoomDesign(name: 'Hall', width: 20, depth: 20, height: 4),
    t.id,
    8,
    8,
    0,
    id: 'o',
  ).$1!;
  final o = d.object('o')!;
  return d.withObject(
    o.copyWith(
      colourway: () => way,
      state: {...o.state, 'alt': look == 1, if (look > 1) 'look': look - 1},
    ),
  );
}

/// The box round node [i] of [j] and all under it, about the node's
/// parent, and its triangles.
(Vector3, Vector3, int) boxOf(Map<String, Object?> j, int i) {
  var lo = Vector3.all(1e9), hi = Vector3.all(-1e9), tris = 0;
  final nodes = (j['nodes']! as List).cast<Map>();
  final acc = (j['accessors']! as List).cast<Map>();
  void walk(int i, Vector3 at) {
    final n = nodes[i];
    final t = (n['translation'] as List?)?.cast<num>();
    if (t != null) at = at + Vector3(t[0] + 0.0, t[1] + 0.0, t[2] + 0.0);
    if (n['mesh'] case final int m) {
      final mesh = (j['meshes']! as List)[m] as Map;
      for (final p in (mesh['primitives'] as List).cast<Map>()) {
        final a = acc[(p['attributes'] as Map)['POSITION'] as int];
        final mn = (a['min'] as List).cast<num>();
        final mx = (a['max'] as List).cast<num>();
        lo = Vector3(
          math.min(lo.x, mn[0] + at.x),
          math.min(lo.y, mn[1] + at.y),
          math.min(lo.z, mn[2] + at.z),
        );
        hi = Vector3(
          math.max(hi.x, mx[0] + at.x),
          math.max(hi.y, mx[1] + at.y),
          math.max(hi.z, mx[2] + at.z),
        );
        tris += (acc[p['indices'] as int]['count'] as int) ~/ 3;
      }
    }
    for (final c in (n['children'] as List? ?? const [])) {
      walk(c as int, at);
    }
  }

  walk(i, Vector3.zero());
  return (lo, hi, tris);
}

/// The base colours of the materials node [i] and those under it use.
Set<String> coloursOf(Map<String, Object?> j, int i) {
  final nodes = (j['nodes']! as List).cast<Map>();
  final out = <String>{};
  void walk(int i) {
    if (nodes[i]['mesh'] case final int m) {
      for (final p
          in (((j['meshes']! as List)[m] as Map)['primitives'] as List)
              .cast<Map>()) {
        final mat = (j['materials']! as List)[p['material'] as int] as Map;
        out.add('${mat['name']}');
      }
    }
    for (final c in (nodes[i]['children'] as List? ?? const [])) {
      walk(c as int);
    }
  }

  walk(i);
  return out;
}

void main() {
  final breaks = [
    for (final t in roomObjects)
      if (t.tags.breaks case final b? when b.kind != 'knocks') t,
  ];

  test('everything that smashes or blows up says into what', () {
    expect(breaks.length, greaterThan(14));
    for (final t in breaks) {
      expect(
        smashes.containsKey(t.id) ||
            t.tags.breaks!.pieces.isNotEmpty ||
            // (A steel ramp bends: nothing comes off it.)
            t.id == 'rpSteel',
        isTrue,
        reason: t.id,
      );
    }
    for (final id in smashes.keys) {
      expect(roomObjectType(id)?.tags.breaks?.kind, isNot('knocks'));
      expect(roomObjectType(id)?.tags.breaks, isNotNull, reason: id);
    }
  });

  for (final t in breaks.where((t) => smashes.containsKey(t.id))) {
    test('${t.id}: its pieces are in the file, in every colourway', () {
      final looks = 1 + (t.tags.swap == null ? 0 : 1);
      for (final way in [null, for (final w in colourwaysOf(t)) w.id]) {
        for (var look = 0; look < looks; look++) {
          final j = json(exportRoomGlb(one(t, way: way, look: look)));
          final nodes = (j['nodes']! as List).cast<Map>();
          int node(String n) => nodes.indexWhere((e) => e['name'] == n);
          final root = (j['extras'] as Map?) ?? nodes.first['extras']! as Map;
          final b = (root['breakables']! as List).cast<Map>().single;
          final e = nodes[node('obj_o')]['extras']! as Map;
          final own = (e['logic']! as Map)['breaks']! as Map;
          expect(
            {...b}..removeWhere((k, _) => k == 'node' || k == 'object'),
            own,
          );
          final pieces = (b['pieces']! as List).cast<Map>();
          expect(pieces.length, inInclusiveRange(4, 24), reason: t.id);
          expect(
            pieces.fold(0.0, (s, p) => s + (p['mass'] as num)),
            closeTo(b['mass'] as num, 0.05),
          );
          var lo = Vector3.all(1e9), hi = Vector3.all(-1e9), tris = 0;
          final colours = <String>{};
          for (final p in pieces) {
            final i = node(p['node'] as String);
            expect(i, isNonNegative, reason: '${p['node']}');
            final x = nodes[i]['extras']! as Map;
            expect(x['breakPiece'], t.id);
            expect(x['what'], p['what']);
            final (a, c, n) = boxOf(j, i);
            // Its origin is its middle.
            expect(((a + c) * 0.5).length, lessThan(0.002), reason: '$p');
            expect(n, lessThan(350), reason: '${t.id} $p');
            tris += n;
            final at = (p['at'] as List).cast<num>();
            final v = Vector3(at[0] + 0.0, at[1] + 0.0, at[2] + 0.0);
            lo = Vector3(
              math.min(lo.x, a.x + v.x),
              math.min(lo.y, a.y + v.y),
              math.min(lo.z, a.z + v.z),
            );
            hi = Vector3(
              math.max(hi.x, c.x + v.x),
              math.max(hi.y, c.y + v.y),
              math.max(hi.z, c.z + v.z),
            );
            colours.addAll(coloursOf(j, i));
          }
          final whole = boxOf(j, node('obj_o'));
          final at = (nodes[node('obj_o')]['translation'] as List).cast<num>();
          final o = Vector3(at[0] + 0.0, at[1] + 0.0, at[2] + 0.0);
          // (What stays, broken, is not in them: the power core's base.)
          if (t.tags.breaks!.stages.isNotEmpty) {
            expect(pieces.map((p) => p['goneIn']), everyElement(['broken']));
            final left = boxOf(j, node('o_state_broken'));
            expect(lo.y, greaterThan(0.25), reason: t.id);
            expect(left.$2.y, lessThan(0.65), reason: t.id);
            lo = Vector3(whole.$1.x - o.x, 0, whole.$1.z - o.z);
            hi = Vector3(whole.$2.x - o.x, hi.y, whole.$2.z - o.z);
          }
          // Together they fill its place.
          expect((lo - (whole.$1 - o)).length, lessThan(0.02), reason: t.id);
          expect((hi - (whole.$2 - o)).length, lessThan(0.02), reason: t.id);
          expect(
            coloursOf(j, node('obj_o')).containsAll(colours),
            isTrue,
            reason: '${t.id}: $colours',
          );
          expect(tris, lessThan(1800), reason: t.id);
          if (way == null) {
            // ignore: avoid_print
            print(
              '${t.id} $look: ${pieces.length} pieces, $tris triangles '
              '(whole: ${whole.$3})',
            );
          }
          expect((b['effect']! as Map)['effect'], startsWith('debris_'));
        }
      }
    });
  }

  test('the power core: lit, unlit and broken, each in the file', () {
    final t = roomObjectType('lbPowerCore')!;
    expect(t.tags.states, ['off', 'on', 'broken']);
    expect(t.tags.startValue, 'on');
    expect(colourwaysOf(t).length, 5);
    for (final way in [for (final w in colourwaysOf(t)) w.id]) {
      for (final state in t.tags.states) {
        var d = one(t, way: way);
        d = d.withObject(d.object('o')!.withValue(state));
        final j = json(exportRoomGlb(d));
        final nodes = (j['nodes']! as List).cast<Map>();
        Map node(String n) => nodes.firstWhere((e) => e['name'] == n);
        bool shown(String n) => (node(n)['extras'] as Map)['visible'] != false;
        // Its whole parts and its broken ones: one of the two shown, both
        // in the file, so a game can go from one to the other.
        expect(shown('o_state_off+on'), state != 'broken', reason: state);
        expect(shown('o_state_broken'), state == 'broken', reason: state);
        // About a metre across and 1.24 m high, whole.
        final (lo, hi, n) = boxOf(j, nodes.indexOf(node('obj_o')));
        expect(hi.y, closeTo(1.24, 0.01));
        expect(hi.x - lo.x, inInclusiveRange(0.9, 1.0));
        expect(hi.z - lo.z, inInclusiveRange(0.9, 1.0));
        expect(n, lessThan(1500));
        // Its glass glows lit, dark otherwise; its base too.
        final glows = nodes.where(
          (e) => (e['extras'] as Map?)?['glow'] == true,
        );
        expect(glows.length, 2);
        for (final g in glows) {
          expect((g['extras'] as Map)['glowIn'], ['on']);
          expect((g['extras'] as Map)['visible'] != false, state == 'on');
        }
        final dark = nodes.where((e) => '${e['name']}'.endsWith('_off'));
        expect(dark, hasLength(2));
        final b = (j['extras']! as Map)['breakables'] as List;
        expect((b.single as Map)['kind'], 'explodes');
        expect((b.single as Map)['blast'], 3);
        expect((b.single as Map)['stages'], [
          {
            'state': 'broken',
            'speed': 5,
            'from': ['off', 'on'],
          },
        ]);
        // Its pieces are the same whatever state it stands in.
        expect((b.single as Map)['pieces'], hasLength(greaterThan(12)));
      }
    }
  });

  test('the pieces are hidden, once for each colourway, and in a world '
      'in its pieces file', () {
    var d = const RoomDesign(
      name: 'Yard',
      width: 60,
      depth: 60,
      floor: 'phConcrete',
      outdoor: true,
    );
    for (final (i, way) in const [null, null, 'red'].indexed) {
      d = placeObject(d, 'tkCrate', 6 + i * 20, 10, 0, id: 'c$i').$1!;
      d = d.withObject(d.object('c$i')!.copyWith(colourway: () => way));
    }
    final j = json(exportRoomGlb(d));
    final nodes = (j['nodes']! as List).cast<Map>();
    final holder = nodes.singleWhere((n) => n['name'] == 'break_pieces');
    expect((holder['extras']! as Map)['visible'], isFalse);
    final kids = [
      for (final c in holder['children']! as List) nodes[c as int]['name'],
    ];
    expect(kids.toSet(), hasLength(kids.length));
    final ways = colourwaysOf(roomObjectType('tkCrate')!);
    expect(ways.map((w) => w.id), contains('red'));
    expect(kids.where((k) => '$k'.contains('_red_')), hasLength(11));
    expect(kids.where((k) => '$k'.contains('_original_')), hasLength(11));

    final files = <String, Uint8List>{};
    exportRoomWorld(d, write: (n, b) => files[n] = b, read: (n) => files[n]!);
    final once = json(
      files.entries.firstWhere((e) => e.key.endsWith('pieces.glb')).value,
    );
    final names = {
      for (final n in (once['nodes']! as List).cast<Map>()) n['name'],
    };
    expect(names, containsAll(kids));
  });
}
