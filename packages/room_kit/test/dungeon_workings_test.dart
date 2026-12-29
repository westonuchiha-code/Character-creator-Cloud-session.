// The dungeon workings (dungeon_workings.dart: levers, plates, blocks to
// push, gates, traps): each in the catalogue in four finishes, game-light,
// on the ground and inside its footprint, its moving parts on their
// pivots, all of it in the exported .glb, and drawing in order.
import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'flush_subjects.dart';

/// The most triangles one look may show.
const _most = 700;

/// The states [t] can be in ([null]: it has none).
List<String?> _states(RoomObjectType t) =>
    t.tags.states.isEmpty ? [null] : t.tags.states;

/// Whether state [s] is a moving part of [t] standing open.
bool _opens(RoomObjectType t, String? s) =>
    s == 'open' &&
    t.shape().moving.values.any(
      (m) => ((m.info['at'] as Map?)?['open'] ?? 0) != 0,
    );

/// The flags of [t] in look [look] and state [value].
Map<String, Object?> _flags(int look, String? value) => {
  'on': value != null && PlacedObject.glows(value),
  ...lookFlags(look),
};

/// [t] on its own as a room draws it, in look [look] and state [value].
Node _live(RoomObjectType t, int look, String? value) =>
    objectNode(t, state: _flags(look, value), value: value);

/// What shows of [n], in triangles.
int _triangles(Node n) {
  var t = 0;
  n.visit(Matrix4.identity(), (m, _) => t += m.mesh?.triangleCount ?? 0);
  return t;
}

/// The parts of [t] in look [look].
List<ShapePart> _inLook(RoomObjectType t, int look) => [
  for (final p in t.shape().parts)
    if (p.inLooks?.contains(look) ?? true) p,
];

String _where(RoomObjectType t, int look, [String? value]) =>
    '${t.id} (${workingLooks[look]}${value == null ? '' : ', $value'})';

/// A room with one [t] in it, called `it`.
RoomDesign _roomWith(RoomObjectType t) {
  final d = RoomDesign(
    name: 'Working',
    width: 14,
    depth: 14,
    height: math.max(3.0, t.height + 0.5),
  );
  final (x, z) = t.mount == RoomMount.wall ? (5, 0) : (5, 5);
  final (next, why) = placeObject(d, t.id, x, z, 0, id: 'it');
  if (next == null) fail('${t.id} cannot be placed: $why');
  return next;
}

List<RoomPart> _all(RoomPart p) => [p, for (final c in p.children) ..._all(c)];

/// The extras a moving part's node must have for a game to drive it.
void _checkMoves(String id, String g, Movable m, Map<Object?, Object?> extras) {
  final why = '$id: $g';
  expect(extras['moves'], g, reason: why);
  final pivot = extras['pivot'] as List?;
  expect(pivot, isNotNull, reason: '$why has no pivot');
  for (var i = 0; i < 3; i++) {
    expect(pivot![i] as num, closeTo(m.pivot[i], 1e-3), reason: '$why pivot');
  }
  expect(
    m.axis != null || m.slide != null,
    isTrue,
    reason: '$why neither turns nor slides',
  );
  if (m.axis != null) {
    expect(extras['openAngle'], isA<num>(), reason: '$why openAngle');
    expect(
      extras['openAngle'] as num,
      closeTo(m.angle, 1e-3),
      reason: '$why openAngle',
    );
    expect(extras['axis'], [m.axis!.x, m.axis!.y, m.axis!.z], reason: why);
  }
  if (m.slide != null) {
    final slide = extras['slide'] as List?;
    expect(slide, isNotNull, reason: '$why has no slide');
    for (var i = 0; i < 3; i++) {
      expect(slide![i] as num, closeTo(m.slide![i], 1e-3), reason: why);
    }
  }
  // (Everything it says of itself: `at` and the rest.)
  for (final e in m.info.entries) {
    expect(extras[e.key], e.value, reason: '$why ${e.key}');
  }
}

/// [m]'s part moved [t] of its travel.
Matrix4 _posed(Movable m, double t) {
  final at = Matrix4.translation(m.pivot);
  if (m.slide case final s?) at.translateByVector3(s * t);
  if (m.axis case final a?) {
    at.multiply(
      Matrix4.compose(
        Vector3.zero(),
        Quaternion.axisAngle(a, m.angle * t),
        Vector3.all(1),
      ),
    );
  }
  return at..translateByVector3(-m.pivot);
}

/// A part's box, turned as it is, after [pose].
class _Box {
  _Box(ShapePart p, [Matrix4? pose]) {
    final v = p.mesh.positions;
    final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
    for (var i = 0; i < v.length; i += 3) {
      final q = Vector3(v[i], v[i + 1], v[i + 2]);
      Vector3.min(lo, q, lo);
      Vector3.max(hi, q, hi);
    }
    final xf = pose == null ? p.transform : pose.multiplied(p.transform);
    corners = [
      for (var i = 0; i < 8; i++)
        xf.transformed3(
          Vector3(
            i & 1 == 0 ? lo.x : hi.x,
            i & 2 == 0 ? lo.y : hi.y,
            i & 4 == 0 ? lo.z : hi.z,
          ),
        ),
    ];
    axes = [
      for (final i in [1, 2, 4]) (corners[i] - corners[0]).normalized(),
    ];
  }
  late final List<Vector3> corners, axes;

  double get top => corners.map((c) => c.y).reduce((a, b) => a > b ? a : b);

  /// How far this box is into [o] (metres; 0: clear of it).
  double into(_Box o) {
    var least = 1e9;
    for (final a in [
      ...axes,
      ...o.axes,
      for (final x in axes)
        for (final y in o.axes)
          if (x.cross(y).length > 1e-3) x.cross(y).normalized(),
    ]) {
      final p = [for (final c in corners) c.dot(a)]..sort();
      final q = [for (final c in o.corners) c.dot(a)]..sort();
      final over = [p.last - q.first, q.last - p.first]..sort();
      if (over.first <= 0) return 0;
      if (over.first < least) least = over.first;
    }
    return least;
  }
}

/// Where [t]'s moving parts reach in look [look], at the end of their
/// travel (lowest x, y, z, highest x, y, z).
List<double> _swept(RoomObjectType t, int look) {
  final moving = t.shape().moving;
  final out = [1e9, 1e9, 1e9, -1e9, -1e9, -1e9];
  for (final p in _inLook(t, look)) {
    final m = moving[p.group];
    if (m == null) continue;
    for (final c in _Box(p, _posed(m, 1)).corners) {
      for (var i = 0; i < 3; i++) {
        out[i] = math.min(out[i], c[i]);
        out[i + 3] = math.max(out[i + 3], c[i]);
      }
    }
  }
  return out;
}

/// An exported room's nodes, by its .glb's JSON.
class _Glb {
  _Glb(RoomDesign d) : _j = glbJson(exportRoomGlb(d));
  final Map<String, Object?> _j;
  late final nodes = (_j['nodes']! as List).cast<Map<String, Object?>>();
  late final _meshes = (_j['meshes']! as List).cast<Map<String, Object?>>();
  late final _accessors = (_j['accessors']! as List)
      .cast<Map<String, Object?>>();

  static Map<Object?, Object?> extras(Map<String, Object?> n) =>
      n['extras'] as Map? ?? const {};

  static bool hidden(Map<String, Object?> n) =>
      ((n['extensions'] as Map?)?['KHR_node_visibility'] as Map?)?['visible'] ==
      false;

  List<Map<String, Object?>> children(Map<String, Object?> n) => [
    for (final c in (n['children'] as List? ?? const [])) nodes[c as int],
  ];

  Map<String, Object?> single(String name) =>
      nodes.singleWhere((n) => n['name'] == name);

  /// Every node under [n], itself too.
  Iterable<Map<String, Object?>> under(Map<String, Object?> n) sync* {
    yield n;
    for (final c in children(n)) {
      yield* under(c);
    }
  }

  /// Where the meshes under [n] reach (each one's lowest and highest x,
  /// y and z).
  List<num> extents(Map<String, Object?> n) => [
    for (final u in under(n))
      if (u['mesh'] case final int m)
        for (final p in (_meshes[m]['primitives']! as List).cast<Map>())
          for (final k in ['min', 'max'])
            ...((_accessors[(p['attributes'] as Map)['POSITION'] as int][k]!
                    as List)
                .cast<num>()),
  ];

  /// The triangles that show under [n] once a game has switched it to
  /// look [look] and state [value] as EXPORTS.md ("Room object states")
  /// has it, the glow as [glowIn] says.
  int shown(
    Map<String, Object?> n,
    int look,
    String? value,
    List<Object?> glowIn,
  ) {
    final name = '${n['name']}', x = extras(n);
    if (name.contains('_look_') && x['look'] != look) return 0;
    if (name.contains('_state_') && !(x['shownIn']! as List).contains(value)) {
      return 0;
    }
    if (name.endsWith('_glow') && !glowIn.contains(value)) return 0;
    if (name.endsWith('_glow_off') && glowIn.contains(value)) return 0;
    var t = 0;
    if (n['mesh'] case final int m) {
      for (final p in (_meshes[m]['primitives']! as List).cast<Map>()) {
        t += (_accessors[p['indices'] as int]['count']! as int) ~/ 3;
      }
    }
    for (final c in children(n)) {
      t += shown(c, look, value, glowIn);
    }
    return t;
  }
}

void main() {
  test('the workings are in the catalogue, each in four finishes', () {
    expect(dungeonWorkings, isNotEmpty);
    expect(roomObjects.toSet().containsAll(dungeonWorkings), isTrue);
    expect(
      {for (final t in roomObjects) t.id}.length,
      roomObjects.length,
      reason: 'an id is used twice',
    );
    expect(workingLooks, ['cave', 'ruin', 'sewer', 'factory']);
  });

  for (final t in dungeonWorkings) {
    group(t.id, () {
      final moving = t.shape().moving;

      test('its id, group, textures and four finishes', () {
        expect(t.id, startsWith('dw'));
        expect(t.group, 'Dungeon');
        expect(roomObjectType(t.id), same(t));
        expect(lookCount(t), workingLooks.length);
        for (final p in t.shape().parts) {
          for (final x in [?p.tex, ?p.altTex, ...?p.lookTex]) {
            expect(roomTexture(x), isNotNull, reason: '${t.id} texture $x');
          }
        }
        // (What each look is painted in: no two the same.)
        final paints = <String, int>{};
        for (var l = 0; l < lookCount(t); l++) {
          final parts = _inLook(t, l);
          expect(parts, isNotEmpty, reason: _where(t, l));
          final paint = ({
            for (final p in parts) '${p.colour.toRadixString(16)} ${p.tex}',
          }.toList()..sort()).join(', ');
          expect(
            paints[paint],
            isNull,
            reason: '${_where(t, l)} is painted as look ${paints[paint]} is',
          );
          paints[paint] = l;
        }
      });

      test('light, on the ground, inside its size', () {
        final counts = <String>[];
        // (Open, a gate stands over its lintel, a door out in front, a
        // lid up behind: further than its size by its own travel, no more.)
        final shut = visibleBounds(_live(t, 0, t.tags.startValue))!;
        for (var l = 0; l < lookCount(t); l++) {
          var most = 0;
          for (final s in _states(t)) {
            final why = _where(t, l, s);
            final n = _live(t, l, s);
            most = math.max(most, _triangles(n));
            if (_opens(t, s)) {
              final far = _swept(t, l);
              final b = visibleBounds(n)!;
              for (var i = 0; i < 3; i++) {
                final low = math.min(shut[i], far[i]);
                final high = math.max(shut[i + 3], far[i + 3]);
                // (What sinks stops at the floor.)
                expect(
                  b[i],
                  greaterThan((i == 1 ? math.max(low, 0) : low) - 0.02),
                  reason: why,
                );
                expect(b[i + 3], lessThan(high + 0.02), reason: why);
              }
              continue;
            }
            final b = visibleBounds(n)!;
            // (Its footprint: about its middle; a wall thing's from the
            // wall's face out.)
            final hw = t.w * RoomDesign.cell / 2;
            final hd = t.d * RoomDesign.cell / 2;
            final wall = t.mount == RoomMount.wall;
            const over = 0.06;
            expect(b[0], greaterThanOrEqualTo(-hw - over), reason: why);
            expect(b[3], lessThanOrEqualTo(hw + over), reason: why);
            expect(
              b[2],
              greaterThanOrEqualTo(wall ? 0 : -hd - over),
              reason: why,
            );
            expect(
              b[5],
              lessThanOrEqualTo((wall ? 2 * hd : hd) + over),
              reason: why,
            );
            switch (t.mount) {
              case RoomMount.floor:
                expect(b[1], inInclusiveRange(-0.01, 0.02), reason: why);
                expect(b[4], lessThan(t.height + 0.15), reason: why);
              case RoomMount.wall:
                expect(b[1], greaterThanOrEqualTo(-0.01), reason: why);
                expect(b[4], lessThan(t.height + 0.15), reason: why);
              case RoomMount.ceiling:
                expect(b[4], lessThanOrEqualTo(0.02), reason: why);
                expect(b[1], greaterThan(-t.height - 0.15), reason: why);
            }
          }
          counts.add('${workingLooks[l]} $most');
          expect(most, lessThanOrEqualTo(_most), reason: _where(t, l));
        }
        // ignore: avoid_print
        print('${t.id}: ${counts.join(', ')} triangles');
      });

      if (moving.isNotEmpty) {
        test('its moving parts are nodes on their pivots', () {
          for (final g in moving.keys) {
            for (var l = 0; l < lookCount(t); l++) {
              expect(
                _inLook(t, l).where((p) => p.group == g),
                isNotEmpty,
                reason: '${_where(t, l)} has no $g',
              );
            }
          }
          // (Built with every look, as the export builds it.)
          final m = buildRoomModel(_roomWith(t), allLooks: true);
          moving.forEach((g, how) {
            final part = _all(m.root).singleWhere((p) => p.name == 'it_$g');
            _checkMoves(t.id, g, how, part.extras);
            if (how.info['at'] case final Map at) {
              expect(
                at.keys.toSet(),
                t.tags.states.toSet(),
                reason: '${t.id} $g: a place for each state, and no others',
              );
              for (final v in at.values) {
                expect(v, isA<num>());
                expect(v as num, inInclusiveRange(0, 1), reason: '${t.id} $g');
              }
              // (Built at 0: the state it starts in must be there.)
              expect(
                at[t.tags.startValue],
                0,
                reason: '${t.id} $g starts in ${t.tags.startValue}',
              );
            }
          });
        });
      }

      test('all of it is in the exported .glb', () {
        final d = _roomWith(t);
        final g = _Glb(d);
        final obj = g.single('obj_it');
        final x = _Glb.extras(obj);
        expect(x['object'], t.id);
        expect(x['label'], t.label);
        if (t.tags.states.isEmpty) {
          expect(x.containsKey('states'), isFalse);
        } else {
          expect(x['states'], t.tags.states);
          expect(x['state'], t.tags.startValue);
        }
        // Its four finishes: each named, with the flags that show it, its
        // nodes there, the cave's showing and the rest hidden.
        final change = x['switch']! as Map;
        final looks = (change['looks']! as List).cast<Map>();
        expect(looks, hasLength(workingLooks.length));
        expect(change['lookNow'], 0);
        final nodes = g.under(obj).toList();
        for (var l = 0; l < workingLooks.length; l++) {
          expect(looks[l]['look'], l);
          expect(looks[l]['flags'], lookFlags(l));
          expect(looks[l]['node'], 'it_look_$l');
          final mine = nodes.where((n) => n['name'] == 'it_look_$l').toList();
          expect(mine, isNotEmpty, reason: '${_where(t, l)} is not in it');
          for (final n in mine) {
            expect(_Glb.extras(n)['look'], l);
            expect(_Glb.hidden(n), l != 0, reason: _where(t, l));
          }
        }
        // What moves: one node a part, standing on its pivot, saying how.
        moving.forEach((name, how) {
          final n = nodes.singleWhere((n) => n['name'] == 'it_$name');
          _checkMoves(t.id, name, how, _Glb.extras(n));
          final base = how.parent == null
              ? Vector3.zero()
              : moving[how.parent!]!.pivot;
          final at = n['translation'] as List? ?? const [0, 0, 0];
          for (var i = 0; i < 3; i++) {
            expect(
              at[i] as num,
              closeTo(how.pivot[i] - base[i], 1e-3),
              reason: '${t.id} $name stands off its pivot',
            );
          }
          expect(n['rotation'], isNull, reason: '${t.id} $name starts turned');
          // (Its parts are in it in every look.)
          for (var l = 0; l < workingLooks.length; l++) {
            expect(
              g.shown(n, l, t.tags.startValue, const []),
              greaterThan(0),
              reason: '${_where(t, l)} $name is empty',
            );
          }
        });
      });

      test('switched, the .glb shows what the room draws', () {
        final g = _Glb(_roomWith(t));
        final obj = g.single('obj_it');
        final glowIn =
            (_Glb.extras(obj)['switch']! as Map)['glowIn'] as List? ?? const [];
        final wrong = <String>[];
        for (var l = 0; l < lookCount(t); l++) {
          for (final s in _states(t)) {
            final file = g.shown(obj, l, s, glowIn);
            // (A gate, a door or a lid and its frame are in the file
            // whole, uncut by each other: open_state_test.dart.)
            if (_opens(t, 'open')) {
              expect(file, greaterThan(0), reason: _where(t, l, s));
              continue;
            }
            final live = _triangles(_live(t, l, s));
            if (file != live) {
              wrong.add('${_where(t, l, s)}: $file triangles, drawn $live');
            }
          }
        }
        expect(wrong, isEmpty);
      });
    });
  }

  // The builder moves a face lying on another clear of it; parts of
  // different finishes are never shown together, so a file with all four
  // has every finish exactly where it is drawn alone.
  test('a finish stands in the .glb where it is drawn', () {
    for (final t in dungeonWorkings) {
      final g = _Glb(_roomWith(t));
      final looks = [
        for (final n in g.under(g.single('obj_it')))
          if ('${n['name']}'.contains('_look_')) n,
      ];
      final sizes = [
        for (var l = 0; l < lookCount(t); l++)
          [
            for (final n in looks)
              if (_Glb.extras(n)['look'] == l) ...g.extents(n),
          ],
      ];
      for (var l = 1; l < sizes.length; l++) {
        expect(sizes[l].length, sizes[0].length, reason: _where(t, l));
        for (var i = 0; i < sizes[l].length; i++) {
          // (The same shape: nothing pushed out by the finish before it.)
          expect(
            sizes[l][i],
            closeTo(sizes[0][i], 1e-4),
            reason: '${_where(t, l)} is not where the cave finish is',
          );
        }
      }
    }
  });

  test('a moving part runs clear of what stands still', () {
    final bad = <String>[];
    for (final t in dungeonWorkings) {
      final k = t.shape();
      final parts = [
        for (final p in k.parts)
          if (p.inLooks?.contains(0) ?? true) p,
      ];
      for (final MapEntry(key: g, value: m) in k.moving.entries) {
        final still = [
          for (final p in parts)
            if (!k.moving.containsKey(p.group)) _Box(p),
        ];
        final sinks = (m.slide?.y ?? 0) < 0;
        for (final p in parts.where((p) => p.group == g)) {
          for (final b in still) {
            // (What sinks goes through the floor and what lies on it.)
            if (sinks && b.top < 0.1) continue;
            if (_Box(p).into(b) > 0.012) continue;
            var worst = 0.0;
            for (var i = -20; i <= 20; i++) {
              if (i < 0 && !m.info.containsKey('swings')) continue;
              final into = _Box(p, _posed(m, i / 20)).into(b);
              if (into > worst) worst = into;
            }
            if (worst > 0.012) {
              bad.add('${t.id} $g: ${(worst * 100).toStringAsFixed(1)} cm');
            }
          }
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('open, the ways through are as high as a door', () {
    for (final id in ['dwPortcullis', 'dwCellDoor', 'dwStoneDoor']) {
      final k = roomObjectType(id)!.shape();
      for (final p in k.parts) {
        final m = k.moving[p.group];
        final b = _Box(p, m == null ? null : _posed(m, 1));
        // (What is over the middle of the way, front to back.)
        final xs = b.corners.map((c) => c.x), ys = b.corners.map((c) => c.y);
        if (xs.every((x) => x > 0.35) || xs.every((x) => x < -0.35)) continue;
        expect(
          ys.every((y) => y > 2.08) || ys.every((y) => y < 0.06),
          isTrue,
          reason: '$id ${p.group}: $ys',
        );
      }
    }
  });

  test('the workings draw in order', () {
    final ids = {for (final t in dungeonWorkings) t.id};
    final bad = <String>[];
    void check(FlushSubject s) {
      final r = checkSubject(s);
      if (r.per10k > 5 || r.coplanar * 1e4 > 0.5) bad.add('$r');
      s.dispose?.call();
    }

    // (As the catalogue shows them: the cave finish.)
    for (final s in objectSubjects()) {
      final id = s.name.substring(4).split(RegExp('[:@]')).first;
      if (ids.contains(id)) check(s);
    }
    // (The other finishes, and every finish in each other state that
    // shows parts of its own or stands open.)
    for (final t in dungeonWorkings) {
      final stated = t.shape().parts.any((p) => p.inStates != null);
      for (var l = 0; l < lookCount(t); l++) {
        for (final s in [
          if (l > 0) t.tags.startValue,
          if (stated)
            for (final s in t.tags.states)
              if (s != t.tags.startValue) s,
          if (!stated && _opens(t, 'open')) 'open',
        ]) {
          final n = objectNode(
            t,
            state: {'on': true, ...lookFlags(l)},
            value: s,
          );
          check(
            FlushSubject(
              'obj:${t.id}/${workingLooks[l]}${s == null ? '' : ':$s'}',
              flushScene()..root.add(n),
              n,
            ),
          );
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
