// Whatever can be open or shut stands as its state says, in the Room
// Creator's own build and in the .glb read back, and the file still lets
// a game open and shut it: its node on its pivot with its whole travel
// (EXPORTS.md, Dungeon workings), its mesh the same in every state.
import 'dart:convert';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Every object with a part that opens: a gate, a door or a hatch, whose
/// part says where it is in each state, and a container.
final _opens = [
  for (final t in roomObjects)
    if (t.tags.container != null ||
        t.shape().moving.values.any(
          (m) => (m.info['at'] as Map?)?.containsKey('open') ?? false,
        ))
      t,
];

/// How far along its travel part [g] of [t] stands in state [s]
/// (EXPORTS.md: a gate's `at`; a container open in `open` and `empty`).
double _along(RoomObjectType t, String g, Movable m, String s) =>
    t.tags.container == null
    ? ((m.info['at']! as Map)[s] as num).toDouble()
    : g == t.tags.container && (s == 'open' || s == 'empty')
    ? 1
    : 0;

RoomDesign _roomWith(RoomObjectType t, String value) {
  final (d, why) = placeObject(
    const RoomDesign(name: 'Open', width: 14, depth: 14, height: 4),
    t.id,
    5,
    t.mount == RoomMount.wall ? 0 : 5,
    0,
    id: 'it',
  );
  if (d == null) fail('${t.id} cannot be placed: $why');
  return d.withObject(d.object('it')!.withValue(value));
}

RoomPart? _find(RoomPart p, String name) {
  if (p.name == name) return p;
  for (final c in p.children) {
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

/// Where part [m] is and how it is turned, [k] of its travel.
(Vector3, Quaternion) _pose(Movable m, double k) => (
  m.pivot + (m.slide ?? Vector3.zero()) * k,
  m.axis == null
      ? Quaternion.identity()
      : Quaternion.axisAngle(m.axis!, m.angle * k),
);

void _same(List<num> got, List<num> want, String why) {
  for (var i = 0; i < want.length; i++) {
    expect(got[i], closeTo(want[i], 1e-3), reason: '$why: $got, not $want');
  }
}

List<double> _v(Vector3 v) => [v.x, v.y, v.z];
List<double> _q(Quaternion q) => [q.x, q.y, q.z, q.w];

void main() {
  test('the ways through are among them', () {
    expect({
      for (final t in _opens) t.id,
    }, containsAll(['dwPortcullis', 'dwCellDoor', 'dwStoneDoor', 'dwHatch']));
  });

  for (final t in _opens) {
    for (final s in t.tags.states) {
      test('${t.id} $s: drawn so, and so in the .glb', () {
        final d = _roomWith(t, s);
        final live = buildRoomModel(d);
        final j = glbJson(exportRoomGlb(d));
        final nodes = (j['nodes']! as List).cast<Map>();
        t.shape().moving.forEach((g, m) {
          final (at, turn) = _pose(m, _along(t, g, m, s));
          final p = _find(live.root, 'it_$g')!;
          _same(_v(p.position), _v(at), 'drawn, $g');
          _same(_q(p.rotation), _q(turn), 'drawn, $g turned');

          final n = nodes.singleWhere((n) => n['name'] == 'it_$g');
          _same(
            (n['translation'] as List? ?? const [0, 0, 0]).cast<num>(),
            _v(at),
            'in the file, $g',
          );
          _same(
            (n['rotation'] as List? ?? const [0, 0, 0, 1]).cast<num>(),
            _q(turn),
            'in the file, $g turned',
          );
          // (What a game drives it by, whichever way it was saved.)
          final x = n['extras']! as Map;
          _same((x['pivot']! as List).cast<num>(), _v(m.pivot), '$g pivot');
          for (final e in m.info.entries) {
            expect(x[e.key], e.value, reason: '$g ${e.key}');
          }
          if (m.axis != null) {
            expect(x['openAngle'], closeTo(m.angle, 1e-3));
            _same((x['axis']! as List).cast<num>(), _v(m.axis!), '$g axis');
          }
          if (m.slide != null) {
            _same((x['slide']! as List).cast<num>(), _v(m.slide!), '$g slide');
          }
        });
        final obj = nodes.singleWhere((n) => n['name'] == 'obj_it');
        expect((obj['extras']! as Map)['state'], s);
      });
    }

    test('${t.id}: saved open, it is whole when a game shuts it', () {
      // (Every mesh's own shape, by node: no face cut away for the state
      // it was saved in.)
      Map<String, Object?> shapes(String s) {
        final j = glbJson(exportRoomGlb(_roomWith(t, s)));
        final nodes = (j['nodes']! as List).cast<Map>();
        final meshes = (j['meshes']! as List).cast<Map>();
        final acc = (j['accessors']! as List).cast<Map>();
        final out = <String, Object?>{};
        void walk(Map n, String path) {
          final name = '$path/${n['name']}';
          if (n['mesh'] case final int m) {
            ((out[name] ??= <Object?>[]) as List).add([
              for (final p in (meshes[m]['primitives'] as List).cast<Map>())
                for (final a in [
                  acc[(p['attributes'] as Map)['POSITION'] as int],
                  acc[p['indices'] as int],
                ])
                  [a['count'], a['min'], a['max']],
            ]);
          }
          for (final c in (n['children'] as List? ?? const [])) {
            walk(nodes[c as int], name);
          }
        }

        walk(nodes.singleWhere((n) => n['name'] == 'obj_it'), '');
        return out;
      }

      final shut = jsonEncode(shapes('closed'));
      for (final s in t.tags.states) {
        expect(jsonEncode(shapes(s)), shut, reason: s);
      }
    });
  }

  test('in the .glb what opens and its frame are whole', () {
    // (Each group's surface is as much as it is on its own: nothing cut
    // where the other covers it, shut or open.)
    double area(Mesh m) {
      Vector3 v(int i) => Vector3(
        m.positions[i * 3],
        m.positions[i * 3 + 1],
        m.positions[i * 3 + 2],
      );
      var sum = 0.0;
      for (var i = 0; i < m.indices.length; i += 3) {
        final a = v(m.indices[i]);
        sum +=
            (v(m.indices[i + 1]) - a).cross(v(m.indices[i + 2]) - a).length / 2;
      }
      return sum;
    }

    // (Not the looks and states it is not in.)
    double total(RoomPart p) => p.extras['visible'] == false
        ? 0
        : (p.mesh == null ? 0.0 : area(p.mesh!)) +
              p.children.fold(0.0, (n, c) => n + total(c));

    final short = <String>[];
    for (final t in _opens) {
      // (What is there in one state only is not there in the other.)
      final stated = t.shape().parts.any((p) => p.inStates != null);
      for (var l = 0; l < lookCount(t); l++) {
        double it(String s, {required bool file}) {
          final d = _roomWith(t, s);
          final o = d.object('it')!;
          final m = buildRoomModel(
            d.withObject(o.copyWith(state: {...o.state, ...lookFlags(l)})),
            allLooks: file,
          );
          return total(_find(m.root, 'obj_it')!);
        }

        final drawn = {
          for (final v in ['closed', 'open']) v: it(v, file: false),
        };
        for (final s in ['closed', 'open']) {
          final file = it(s, file: true);
          for (final v in ['closed', 'open']) {
            if (s != v && stated) continue;
            if (file < drawn[v]! - 1e-4) {
              short.add('${t.id} look $l saved $s has less than drawn $v');
            }
          }
        }
      }
    }
    expect(short, isEmpty);
  });

  test('what sinks into the floor is not drawn under it', () {
    // (The Creator draws a room's floor first, so a slab left whole
    // under it would show through.)
    final p = _find(
      buildRoomModel(_roomWith(roomObjectType('dwStoneDoor')!, 'open')).root,
      'it_slab',
    )!;
    void low(RoomPart p, double y) {
      final at = y + p.position.y;
      final v = p.mesh?.positions ?? const <double>[];
      for (var i = 1; i < v.length; i += 3) {
        expect(v[i] + at, greaterThan(-1e-4), reason: p.name);
      }
      for (final c in p.children) {
        low(c, at);
      }
    }

    low(p, 0);
  });
}
