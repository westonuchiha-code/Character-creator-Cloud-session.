// Fences that break (lib/src/fences.dart, fence_props.dart): every fence
// in every state builds, stands on the ground, draws in order and leaves
// a gap a car fits through when broken; runs follow streets (curves and
// slopes), lots (with their gate) and drawn lines; and everything a game
// needs is in the exported .glb, read back here.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'flush_subjects.dart';

const _panels = [
  'fcPicket',
  'fcFarm',
  'fcMetal',
  'fcMetalGate',
  'fcChain',
  'fcChainGate',
];

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

/// The world-space bounds of what [n] shows.
(Vector3, Vector3) _bounds(Node n) {
  final lo = Vector3(1e9, 1e9, 1e9), hi = Vector3(-1e9, -1e9, -1e9);
  void walk(Node n, Matrix4 m) {
    if (!n.visible) return;
    final w = m * n.local;
    final mesh = n.mesh;
    if (mesh != null) {
      final ps = mesh.positions;
      for (var i = 0; i < ps.length; i += 3) {
        final p = w.transform3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
        lo.x = math.min(lo.x, p.x);
        lo.y = math.min(lo.y, p.y);
        lo.z = math.min(lo.z, p.z);
        hi.x = math.max(hi.x, p.x);
        hi.y = math.max(hi.y, p.y);
        hi.z = math.max(hi.z, p.z);
      }
    }
    for (final c in n.children) {
      walk(c, w);
    }
  }

  walk(n, Matrix4.identity());
  return (lo, hi);
}

/// The highest point anything shown reaches within [x0]..[x1] (local x).
double _topIn(Node n, double x0, double x1) {
  var top = 0.0;
  void walk(Node n, Matrix4 m) {
    if (!n.visible) return;
    final w = m * n.local;
    final mesh = n.mesh;
    if (mesh != null) {
      final pos = mesh.positions, ix = mesh.indices;
      Vector3 at(int i) =>
          w.transform3(Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]));
      for (var t = 0; t + 2 < ix.length; t += 3) {
        final ps = [at(ix[t]), at(ix[t + 1]), at(ix[t + 2])];
        final cx = (ps[0].x + ps[1].x + ps[2].x) / 3;
        if (cx > x0 && cx < x1) {
          for (final p in ps) {
            top = math.max(top, p.y);
          }
        }
      }
    }
    for (final c in n.children) {
      walk(c, w);
    }
  }

  walk(n, Matrix4.identity());
  return top;
}

RoomDesign _area({List<RoomFence> fences = const [], RoomTerrain? t}) {
  final base = RoomDesign(
    name: 'f',
    width: 80,
    depth: 60,
    floor: 'phGrass',
    outdoor: true,
  );
  return base.copyWith(
    terrain: () => t ?? RoomTerrain.flat(base),
    fenceRuns: fences,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the fences are in the catalogue with states, colourways and '
      'break data', () {
    for (final id in _panels) {
      final t = roomObjectType(id)!;
      final states = fenceGates.contains(id) ? gateStates : fenceStates;
      expect(t.tags.stateList, states, reason: id);
      final b = t.tags.breaks!;
      expect(b.stages.map((s) => s.state), [
        'leaning',
        'leaningFront',
        'broken',
        'flat',
        'flatFront',
      ], reason: id);
      // (Each harder hit than the one before, from either side; each
      // stage reached from the ones before it.)
      final speed = {for (final s in b.stages) s.state: s.speed};
      for (final side in ['', 'Front']) {
        expect(speed['broken'], greaterThan(speed['leaning$side']!));
        expect(speed['flat$side'], greaterThan(speed['broken']!));
      }
      for (final s in b.stages) {
        expect(s.from, contains('intact'), reason: '$id ${s.state}');
      }
      expect(b.speed, b.stages.first.speed);
      expect(b.mass, greaterThan(0));
      expect(b.pieces, isNotEmpty);
      for (final p in b.pieces) {
        expect(roomObjectType(p.object), isNotNull, reason: p.object);
        expect(p.mass, greaterThan(0));
      }
      // (Its chunks make up the whole panel: posts, and the infill from
      // post to post, the middle ones flying when it is broken through,
      // the ends staying as its stubs; each with its middle.)
      expect(b.pieces.where((p) => p.goneIn.contains('broken')), isNotEmpty);
      final len = fenceDefaultLength(id);
      final infill = b.pieces.where((p) => p.part != 'post').toList();
      for (final p in b.pieces) {
        expect(p.centre, isNotNull, reason: '$id ${p.object}');
        expect(p.centre!.$2, greaterThan(0.02), reason: '$id ${p.object}');
      }
      expect(b.pieces.where((p) => p.part == 'post'), hasLength(2));
      final cx = [for (final p in infill) p.centre!.$1];
      expect(cx.reduce(math.min), lessThan(-len / 2 + 0.9), reason: id);
      expect(cx.reduce(math.max), greaterThan(len / 2 - 0.9), reason: id);
      if (!fenceGates.contains(id)) {
        expect(infill.where((p) => p.goneIn.isEmpty), isNotEmpty);
      }
      var m = 0.0;
      for (final p in infill) {
        m += p.mass;
      }
      expect(b.mass, closeTo(m, 0.1), reason: id);
      final ways = colourwaysOf(t);
      expect(ways.length, inInclusiveRange(4, 5));
    }
    for (final t in fenceObjects) {
      expect(t.tags.breaks, isNotNull, reason: t.id);
    }
  });

  test('every fence in every state stands on the ground and breaks open '
      'wide enough for a car', () {
    for (final id in _panels) {
      final t = roomObjectType(id)!;
      final len = fenceDefaultLength(id);
      for (final s in t.tags.stateList!) {
        final n = objectNode(t, value: s);
        final (lo, hi) = _bounds(n);
        expect(lo.y, closeTo(0, 0.01), reason: '$id $s on the ground');
        expect(hi.x - lo.x, lessThan(len + 1.6), reason: '$id $s');
        if (s == 'intact') {
          expect(hi.y, greaterThan(0.9), reason: '$id $s height');
        }
        if (s.startsWith('flat')) {
          // (Only the posts still stand; between them it lies low.)
          expect(
            _topIn(n, -len / 2 + 0.6, len / 2 - 0.6),
            lessThan(0.25),
            reason: '$id $s lies flat',
          );
        }
        if (s == 'broken' && !fenceGates.contains(id)) {
          // (A car-wide gap: nothing but low splinters in the middle.)
          expect(
            _topIn(n, -len / 2 + 0.6, len / 2 - 0.6),
            lessThan(0.05),
            reason: '$id broken gap',
          );
        }
      }
    }
  });

  test('every fence in every state draws in order', () {
    final bad = <String>[];
    for (final t in fenceObjects) {
      for (final s in t.tags.stateList ?? const ['intact']) {
        final n = objectNode(t, value: s);
        final r = checkSubject(
          FlushSubject('obj:${t.id}:$s', flushScene()..root.add(n), n),
        );
        if (r.per10k > 5 || r.coplanar * 1e4 > 0.5) bad.add('$r');
      }
    }
    expect(bad, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('runs follow a curving, climbing street and a lot with a gate', () {
    final base = _area();
    var t = RoomTerrain.flat(base);
    for (var i = 0; i < 5; i++) {
      t = t.brush(TerrainTool.raise, 60, 24, 14, 6) ?? t;
    }
    final d =
        _area(
          t: t,
          fences: const [
            RoomFence(id: 'a', kind: FenceKind.farm, street: 'r'),
            RoomFence(id: 'b', kind: FenceKind.metal, building: 'h'),
            RoomFence(
              id: 'c',
              kind: FenceKind.picket,
              points: [(4, 4), (14, 4), (14, 12)],
            ),
          ],
        ).copyWith(
          streets: const [
            RoomStreet(
              id: 'r',
              points: [(6, 40)],
              heading: 90,
              walk: 2,
              pieces: [
                RoadPiece(length: 20),
                RoadPiece(kind: RoadPieceKind.curve, radius: 20, angle: -60),
                RoadPiece(length: 16, rise: 1.2),
              ],
            ),
          ],
          buildings: const [
            AreaBuilding(id: 'h', x: 24, z: 14, width: 12, depth: 10),
          ],
        );
    final runs = fenceLayout(d);
    expect(runs, hasLength(3));
    for (final r in runs) {
      expect(r.panels, isNotEmpty, reason: r.fence.id);
      for (final p in r.panels) {
        // (Each post on the ground where it stands.)
        for (final e in [p.a, p.b]) {
          expect(e.$2, closeTo(groundHeight(d, e.$1, e.$3), 0.05));
        }
      }
      // (Each panel starts where the one before it ended, but at a
      // gateway: a gate's width open, or the gate itself.)
      var openings = 0;
      for (var i = 1; i < r.panels.length; i++) {
        final a = r.panels[i - 1].b, b = r.panels[i].a;
        final gap = math.sqrt(
          math.pow(a.$1 - b.$1, 2) + math.pow(a.$3 - b.$3, 2),
        );
        if (gap > 1e-6) {
          openings++;
          if (r.fence.street == null) {
            expect(gap, closeTo(gateLength, 0.01), reason: r.fence.id);
          }
        }
      }
      if (r.fence.street == null) {
        expect(
          openings + r.panels.where((p) => p.gate).length,
          1,
          reason: '${r.fence.id}: one way in',
        );
      }
    }
    // (Both sides of the street, the right one facing the road; the
    // curve's panels turn with it.)
    final street = runs.first.panels;
    final yaws = {for (final p in street) (p.turn * 10).round()};
    expect(yaws.length, greaterThan(3));
    // (The steel lot's way in is its gate; the picket's an opening.)
    expect(runs[1].panels.where((p) => p.gate), hasLength(1));
    expect(runs[2].panels.where((p) => p.gate), isEmpty);
  });

  test('a lot fence goes round its building, never through it: every '
      'form, every facing, with wings, next to another building', () {
    final bad = <String>[];
    for (final form in BuildingForm.values) {
      for (final facing in BuildingFacing.values) {
        for (final wings in [false, true]) {
          for (final kind in FenceKind.values) {
            final d =
                _area(
                  fences: [
                    RoomFence(id: 'a', kind: kind, building: 'b', yard: 0.5),
                    RoomFence(id: 'n', kind: kind, building: 'n', yard: 0.5),
                  ],
                ).copyWith(
                  buildings: [
                    AreaBuilding(
                      id: 'b',
                      x: 40,
                      z: 40,
                      width: 18,
                      depth: 14,
                      form: form,
                      facing: facing,
                      wings: wings
                          ? const [
                              BuildingWing(
                                part: AreaBuilding(
                                  id: 'w',
                                  x: 0,
                                  z: 0,
                                  width: 8,
                                  depth: 8,
                                ),
                              ),
                              BuildingWing(
                                side: WingSide.left,
                                part: AreaBuilding(
                                  id: 'w2',
                                  x: 0,
                                  z: 0,
                                  width: 6,
                                  depth: 10,
                                ),
                              ),
                            ]
                          : const [],
                    ),
                    // (A neighbour close by: neither fence may run into it.)
                    const AreaBuilding(
                      id: 'n',
                      x: 82,
                      z: 44,
                      width: 14,
                      depth: 12,
                    ),
                  ],
                );
            final runs = fenceLayout(d);
            if (runs.first.panels.length < 8) {
              bad.add('$form $facing wings $wings $kind: no ring');
            }
            for (final r in runs) {
              for (final p in r.panels) {
                for (var t = 0.0; t <= 1.0001; t += 0.05) {
                  final x = p.a.$1 + (p.b.$1 - p.a.$1) * t;
                  final z = p.a.$3 + (p.b.$3 - p.a.$3) * t;
                  for (final b in d.buildings) {
                    final v = buildingInsideAny(d, b, x, z);
                    if (v > -0.25) {
                      bad.add(
                        '$form $facing wings $wings $kind: ${p.id} '
                        'in ${b.id} by $v',
                      );
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
    expect(bad.take(10), isEmpty);
  });

  test('a lot fence\'s way in is in front of the door, wings or none, '
      'whichever way the building faces', () {
    for (final facing in BuildingFacing.values) {
      for (final ground in [GroundFloor.house, GroundFloor.shop]) {
        for (final side in [null, WingSide.left, WingSide.right]) {
          for (final kind in FenceKind.values) {
            final d =
                _area(
                  fences: [
                    RoomFence(id: 'a', kind: kind, building: 'b', yard: 2),
                  ],
                ).copyWith(
                  buildings: [
                    AreaBuilding(
                      id: 'b',
                      x: 60,
                      z: 60,
                      width: 18,
                      depth: 14,
                      ground: ground,
                      facing: facing,
                      wings: [
                        if (side != null)
                          BuildingWing(
                            side: side,
                            part: const AreaBuilding(
                              id: 'w',
                              x: 0,
                              z: 0,
                              width: 8,
                              depth: 6,
                            ),
                          ),
                      ],
                    ),
                  ],
                );
            final b = d.buildings.single;
            final o = buildingDoors(b).first;
            final (dx, _, dz) = buildingToRoom(d, b, 0, o.x, 0, o.z);
            // Along the front, how far the door is from the opening's
            // middle: the two posts the panels leave nearest the door.
            final alongX =
                facing == BuildingFacing.front || facing == BuildingFacing.back;
            double al((double, double, double) p) => alongX ? p.$1 : p.$3;
            double off((double, double, double) p) => alongX ? p.$3 : p.$1;
            final at = alongX ? dx : dz, out = alongX ? dz : dx;
            final sign =
                facing == BuildingFacing.front || facing == BuildingFacing.right
                ? 1
                : -1;
            final front = [
              for (final p in fenceLayout(d).single.panels)
                if (!p.gate &&
                    (off(p.a) - off(p.b)).abs() < 0.01 &&
                    (off(p.a) - out) * sign > 0)
                  p,
            ];
            final ends = [
              for (final p in front) ...[al(p.a), al(p.b)],
            ];
            final lo = ends.where((e) => e < at).reduce(math.max);
            final hi = ends.where((e) => e > at).reduce(math.min);
            final why = '$facing $ground wing $side $kind';
            expect(hi - lo, closeTo(gateLength, 0.01), reason: why);
            expect((lo + hi) / 2, closeTo(at, 0.01), reason: why);
          }
        }
      }
    }
  });

  test('fences round-trip through the design JSON and stay outdoors', () {
    final d = _area(
      fences: const [
        RoomFence(
          id: 'a',
          kind: FenceKind.metal,
          colourway: 'racing',
          points: [(2, 2), (20, 2)],
          gate: false,
        ),
        RoomFence(id: 'b', kind: FenceKind.farm, building: 'x', yard: 3),
      ],
    );
    final back = RoomDesign.fromJson(d.toJson())!;
    expect(back.fenceRuns, d.fenceRuns);
    expect(back, d);
    final indoor = repairRoom(d.copyWith(outdoor: false));
    expect(indoor.fenceRuns, isEmpty);
  });

  test('the export carries every state, the loose pieces and the break '
      'data', () async {
    final d = _area(
      fences: [
        for (final (i, k) in FenceKind.values.indexed)
          RoomFence(
            id: 'f$i',
            kind: k,
            points: [(4, 6 + i * 8), (30, 6 + i * 8)],
          ),
      ],
    );
    final glb = exportRoomGlb(d);
    final j = _json(glb);
    final ex = j['extras']! as Map;
    final fr = ex['fenceRuns']! as Map;
    final runs = (fr['runs']! as List).cast<Map>();
    expect(runs, hasLength(FenceKind.values.length));
    final nodes = (j['nodes']! as List).cast<Map>();
    Map? node(String name) => nodes.where((n) => n['name'] == name).firstOrNull;
    final breakables = (ex['breakables']! as List).cast<Map>();
    var gates = 0;
    for (final r in runs) {
      final ps = (r['panels']! as List).cast<Map>();
      expect(ps, isNotEmpty);
      for (final p in ps) {
        expect(p['state'], 'intact');
        // (Its neighbours name it back.)
        final byNode = {for (final q in ps) q['node']: q};
        if (p['prev'] case final String prev) {
          expect(byNode[prev]!['next'], p['node']);
        }
        if (p['next'] case final String next) {
          expect(byNode[next]!['prev'], p['node']);
        }
        final n = node(p['node']! as String);
        expect(n, isNotNull, reason: '${p['node']}');
        // (A node for every state, shown in its own, only 'intact' shown.)
        final kids = [
          for (final c in (n!['children'] as List? ?? const []))
            nodes[c as int],
        ];
        final stated = <String>{};
        void walk(Map m) {
          final e = m['extras'] as Map?;
          final shown = (e?['shownIn'] as List?)?.cast<String>();
          if (shown != null) {
            stated.addAll(shown);
            final vis =
                ((m['extensions'] as Map?)?['KHR_node_visibility']
                    as Map?)?['visible'];
            expect(
              vis != false,
              shown.contains('intact'),
              reason: '${m['name']}',
            );
          }
          for (final c in (m['children'] as List? ?? const [])) {
            walk(nodes[c as int]);
          }
        }

        kids.forEach(walk);
        expect(stated, containsAll(p['states']! as List));
        if (fenceGates.contains(p['object'])) gates++;
        final b = breakables.firstWhere((b) => b['node'] == p['node']);
        expect(
          (b['stages'] as List).map((s) => (s as Map)['state']),
          containsAll(['leaning', 'broken', 'flat']),
        );
        expect(b['pieces'], isNotEmpty);
        expect(b['mass'], greaterThan(0));
      }
    }
    expect(gates, FenceKind.values.where((k) => k.gateObject != null).length);
    // (The loose pieces: one hidden node each, in each colourway used.)
    final pieces = (fr['pieces']! as Map).cast<String, Object?>();
    for (final id in [
      'fcPicketSection',
      'fcFarmRail',
      'fcMetalSection',
      'fcGateLeaf',
    ]) {
      final name = pieces.keys.firstWhere((k) => k.contains(id));
      expect(node(name), isNotNull, reason: name);
    }
    final holder = node('fence_pieces')!;
    expect(
      ((holder['extensions'] as Map)['KHR_node_visibility'] as Map)['visible'],
      isFalse,
    );
    // (And it loads.)
    final m = await loadGltfModel(glb, name: 'f');
    expect(m.node.children, isNotEmpty);
  });
}
