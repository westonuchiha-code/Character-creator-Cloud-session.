// Arenas (arena.dart): the floor, banks and gates worked into the
// terrain; the ring wall and gates; what the .glb and a world's folder say
// of them; and the two samples.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

const _flat = RoomDesign(
  name: 'arena',
  width: 160,
  depth: 160,
  floor: 'phGrass',
  outdoor: true,
);

RoomDesign _with(RoomArena a, [RoomDesign d = _flat]) =>
    repairRoom(d.copyWith(terrain: () => RoomTerrain.flat(d), arenas: [a]));

double _far(List<Object?> a, List<Object?> b) => math.sqrt(
  math.pow((a[0]! as num) - (b[0]! as num), 2) +
      math.pow((a[2]! as num) - (b[2]! as num), 2),
);

const _arena = RoomArena(
  id: 'a',
  x: 80,
  z: 80,
  width: 44,
  length: 34,
  bumps: 0,
);

void main() {
  test('saved, read back, and the land under it kept', () {
    final d = _with(
      _arena.copyWith(
        outline: ArenaOutline.drawn,
        points: [(40, 50), (110, 46), (120, 100), (50, 110)],
        patches: 'phMud',
        wall: ArenaWall.blocks,
        wallColourway: () => 'candy',
        gate: ArenaGate.shut,
        middle: ArenaMiddle.crater,
      ),
    );
    final back = RoomDesign.fromJson(
      jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>,
    );
    expect(back, d);
    expect(back!.arenas, d.arenas);
    expect(repairRoom(d), d);
    // The brush's land is as it was; the ground is the arena's.
    expect(d.sculpted, RoomTerrain.flat(_flat));
    expect(d.terrain, isNot(d.sculpted));
    expect(d.copyWith(arenas: []).terrain, d.sculpted);
    // (No terrain, no arena; and none indoors.)
    expect(repairRoom(d.copyWith(terrain: () => null)).arenas, isEmpty);
  });

  test('every outline: a level floor, banks all round, gates cut through', () {
    for (final o in ArenaOutline.values) {
      if (o == ArenaOutline.drawn) continue;
      for (final (level, bank) in const [(0.0, 2.0), (-3.0, 3.0), (1.0, 0.0)]) {
        final d = _with(
          _arena.copyWith(outline: o, level: level, bank: bank, gates: 3),
        );
        final s = arenaShapesOf(d).single;
        final why = '${o.name} $level $bank';
        expect(arenaProblem(d, s.arena), isNull, reason: why);
        expect(groundHeight(d, s.cx, s.cz), closeTo(level, 0.01), reason: why);
        // (In a gate's way in, or on the slope beside it.)
        bool byGate(double x, double z) => s.gates.any((g) {
          final e = g.edge;
          final u = (x - e.x) * e.nx + (z - e.z) * e.nz;
          final v = ((x - e.x) * -e.nz + (z - e.z) * e.nx).abs();
          return u > -2 && u < g.reach + 3 && v < g.width / 2 + 3;
        });
        for (final e in s.edge) {
          // (Out and in are what they say.)
          expect(s.outside(e.x + e.nx, e.z + e.nz), greaterThan(0));
          expect(s.outside(e.x - e.nx, e.z - e.nz), lessThan(0));
          final out = s.arena.bankWidth + s.arena.crest / 2;
          final x = e.x + e.nx * out, z = e.z + e.nz * out;
          if (byGate(x, z)) continue;
          // (Where another side is nearer the bank is that one's.)
          if ((s.outside(x, z) - out).abs() > 0.3) continue;
          expect(
            groundHeight(d, x, z),
            closeTo(level + bank, 0.3),
            reason: '$why at ${e.s}',
          );
        }
        // Down each gate a car drives, no step over a hand's height a
        // metre more than the way in's own slope.
        for (final g in s.gates) {
          final e = g.edge;
          double y(double u) => groundHeight(d, e.x + e.nx * u, e.z + e.nz * u);
          for (var u = -1.0; u < g.reach; u += 0.5) {
            expect((y(u + 0.5) - y(u)).abs(), lessThan(0.2), reason: why);
          }
          expect(y(g.reach + 3), closeTo(0, 0.15), reason: why);
        }
      }
    }
  });

  test('every wall runs on without a gap but at the gates', () {
    for (final w in ArenaWall.values) {
      if (w == ArenaWall.none) continue;
      for (final foot in const [false, true]) {
        final d = _with(_arena.copyWith(wall: w, wallAtFoot: foot));
        final s = arenaShapesOf(d).single;
        expect(s.wallRuns, hasLength(2), reason: w.name);
        for (final run in s.wallRuns) {
          for (var i = 0; i + 1 < run.length; i++) {
            final a = run[i], b = run[i + 1];
            final gap = math.sqrt(
              math.pow(b.x - a.x, 2) + math.pow(b.z - a.z, 2),
            );
            // (Never a car's width between two pieces.)
            expect(gap - w.length, lessThan(0.7), reason: w.name);
            expect(gap - w.length, greaterThan(-0.7), reason: w.name);
          }
        }
        // No thing of it stands off the ground, and each gate is open to
        // its own width.
        for (final (_, things) in arenaThings(d)) {
          for (final t in things.where((t) => t.part == ArenaPart.wall)) {
            expect(t.y, lessThan(groundHeight(d, t.x, t.z) + 0.02));
            for (final g in s.gates) {
              final e = g.edge;
              final u = (t.x - e.x) * e.nx + (t.z - e.z) * e.nz;
              final v = ((t.x - e.x) * -e.nz + (t.z - e.z) * e.nx).abs();
              if (u.abs() > 12) continue;
              expect(v - w.length / 2, greaterThan(g.width / 2 - 0.4));
            }
          }
        }
      }
    }
    final open = _with(_arena.copyWith(gates: 0));
    expect(arenaShapesOf(open).single.wallRuns, hasLength(1));
  });

  group('the samples', () {
    test('everything they ask for is placed and keeps the rules', () {
      expect(arenaSamplesMissed, isEmpty);
      for (final d in [bangerSample, drainedPoolSample]) {
        expect(repairRoom(d), d, reason: d.name);
        expect(roomSamples, contains(d));
        final s = arenaShapesOf(d).single;
        expect(arenaProblem(d, s.arena), isNull);
        // (60 to 90 m across, its bank and all.)
        expect(s.arena.width + 2 * s.rim, inInclusiveRange(60, 90));
      }
    });

    for (final d in [bangerSample, drainedPoolSample]) {
      test('${d.name}: its .glb says and holds all of it', () {
        final glb = exportRoomGlb(d);
        final j = _json(glb);
        final ex = j['extras']! as Map;
        final all = ex['arenas']! as Map;
        final a = (all['arenas'] as List).single as Map;
        final names = {
          for (final n in j['nodes']! as List) (n as Map)['name'] as String,
        };
        final s = arenaShapesOf(d).single;
        // Lines round it, each outside the last.
        for (final k in const ['edge', 'crest', 'limit']) {
          expect(a[k] as List, hasLength((s.edge.length / 2).ceil()));
        }
        for (final p in (a['limit'] as List).cast<List<Object?>>()) {
          expect(
            s.outside((p[0]! as num) + 0.0, (p[2]! as num) + 0.0),
            greaterThan(s.arena.bankWidth * 0.6),
          );
        }
        // Eight cars or more, facing in, apart, on the ground.
        final starts = (a['starts'] as List).cast<Map>();
        expect(starts.length, s.arena.starts);
        expect(starts.length, greaterThanOrEqualTo(8));
        final respawns = (a['respawns'] as List).cast<Map>();
        expect(respawns.length, greaterThanOrEqualTo(8));
        for (final list in [starts, respawns]) {
          for (final (i, p) in list.indexed) {
            final at = (p['position'] as List).cast<Object?>();
            final f = p['forward'] as List;
            final x = (at[0]! as num) + 0.0, z = (at[2]! as num) + 0.0;
            expect(arenaClear(d, s, x, z), isTrue);
            expect(at[1], closeTo(groundHeight(d, x, z), 1e-3));
            // (Nearer the middle a metre on.)
            expect(
              math.sqrt(
                math.pow(x + (f[0] as num) - s.cx, 2) +
                    math.pow(z + (f[2] as num) - s.cz, 2),
              ),
              lessThan(
                math.sqrt(math.pow(x - s.cx, 2) + math.pow(z - s.cz, 2)),
              ),
            );
            expect(
              p['yaw'],
              closeTo(
                (math.atan2(f[0] as num, f[2] as num) * 180 / math.pi + 360) %
                    360,
                0.05,
              ),
            );
            for (final q in list.skip(i + 1)) {
              expect(
                _far(at, (q['position'] as List).cast<Object?>()),
                greaterThan(2.9),
              );
            }
          }
        }
        // Every node it names is in the file; what breaks is a breakable,
        // and the loose chunks it throws are there to copy.
        final broken = {
          for (final b in (ex['breakables'] as List?) ?? const [])
            (b as Map)['node']: b,
        };
        for (final w in (a['walls'] as List).cast<Map>()) {
          expect(names, containsAll(w['nodes'] as List));
          expect(
            w['points'] as List,
            hasLength((w['nodes'] as List).length + 1),
          );
          if (w['breaks'] == true) {
            expect(broken.keys, containsAll(w['nodes'] as List));
          }
        }
        expect(broken.keys, containsAll(a['breakables'] as List));
        expect(a['gates'] as List, hasLength(s.arena.gates));
        for (final g in (a['gates'] as List).cast<Map>()) {
          expect(names, contains(g['arch']));
          expect(
            _far(g['left'] as List, g['right'] as List),
            closeTo(s.arena.gateWidth, 0.01),
          );
          // (Driving in goes from its outside to its inside.)
          final f = g['forward'] as List;
          final from = g['outside'] as List, to = g['inside'] as List;
          expect(
            ((to[0] as num) - (from[0] as num)) * (f[0] as num) +
                ((to[2] as num) - (from[2] as num)) * (f[2] as num),
            greaterThan(5),
          );
        }
        expect(names, containsAll((all['pieces'] as Map).keys));
        expect(a['skidSet'], roomGroundSkidSet(d, s.arena.floor));
        // Light: the whole area, its cars' backdrop and all.
        expect(ex['triangles'] as int, lessThan(130000));
        // (After rain: puddles on its floor.)
        final weather = ex['weather']! as Map;
        expect(weather['puddles'] as List, isNotEmpty);
        // The design in the file makes the same area again.
        final again = RoomDesign.fromJson(
          (ex['design']! as Map).cast<String, Object?>(),
        );
        expect(repairRoom(again!), d);
      }, timeout: const Timeout(Duration(minutes: 5)));

      test('${d.name}: as a world of tiles', () {
        final files = <String, Uint8List>{};
        final map = exportRoomWorld(
          d,
          write: (path, bytes) => files[path] = bytes,
          read: (path) => files[path]!,
        );
        final whole = _json(exportRoomGlb(d))['extras']! as Map;
        final a = (map['arenas']! as Map)['arenas'] as List;
        // The map file says just what the .glb does.
        expect(jsonDecode(jsonEncode(a)), (whole['arenas']! as Map)['arenas']);
        // Each piece of it is in one tile, and what breaks is in that
        // tile's own list.
        final tileOf = <String, int>{};
        final breaks = <String>{};
        for (final e in files.entries) {
          if (!e.key.startsWith('tiles/') || !e.key.endsWith('.glb')) continue;
          final j = _json(e.value);
          for (final n in j['nodes']! as List) {
            final name = (n as Map)['name'];
            if (name is! String || !name.startsWith('obj_')) continue;
            tileOf[name] = (tileOf[name] ?? 0) + 1;
          }
          for (final b
              in ((j['extras']! as Map)['breakables'] as List?) ?? const []) {
            breaks.add((b as Map)['node'] as String);
          }
        }
        final named = [
          for (final w in ((a.single as Map)['walls'] as List).cast<Map>())
            ...(w['nodes'] as List).cast<String>(),
        ];
        expect(named, isNotEmpty);
        for (final n in named) {
          expect(tileOf[n], 1, reason: n);
        }
        expect(breaks, containsAll((a.single as Map)['breakables'] as List));
        // The loose chunks its wall throws are in the pieces file.
        final chunks = ((whole['arenas']! as Map)['pieces'] as Map).keys;
        if (chunks.isNotEmpty) {
          final pieces = {
            for (final n in _json(files['pieces.glb']!)['nodes']! as List)
              (n as Map)['name'],
          };
          expect(pieces, containsAll(chunks));
        }
      }, timeout: const Timeout(Duration(minutes: 8)));
    }
  });

  group('a big mud bowl, 210 by 170 m, in a world on a hillside', () {
    const plain = RoomDesign(
      name: 'Bowl',
      width: 600,
      depth: 520,
      floor: 'phGrass',
      outdoor: true,
    );
    // (The land falls from 34 m at the back to 20 at the front.)
    final d = repairRoom(
      plain.copyWith(
        terrain: () =>
            terrainFrom(plain, (x, z) => 27 - z / 130 * 7, (x, z) => 'phGrass'),
        arenas: const [
          RoomArena(
            id: 'bowl',
            x: 300,
            z: 260,
            width: 210,
            length: 170,
            level: 22,
            bank: 5,
            bankWidth: 14,
            crest: 6,
            floor: 'phMud',
            patches: 'phDirt',
            rim: 'phDirt',
            gateTurn: 0,
            gateWidth: 8,
            drops: 3,
            dropTurn: 30,
            dropWidth: 16,
            dropLow: 0.4,
            starts: 12,
          ),
        ],
      ),
    );
    final s = arenaShapesOf(d).single;
    final a = s.arena;

    test('keeps its size; the rim a level road all round it', () {
      expect((a.width, a.length, a.level), (210, 170, 22));
      expect(arenaProblem(d, a), isNull);
      final data = arenaGameData(d).single;
      final rim = data['rim']! as Map;
      expect(rim['road'], isTrue);
      expect(rim['surface'], 'phDirt');
      expect(rim['width'], 6);
      final line = (rim['line']! as List).cast<List<double>>();
      // (Drivable all the way: the climbs into the gates and the lowered
      // openings too.)
      for (var i = 0; i < line.length; i++) {
        final p = line[i], q = line[(i + 1) % line.length];
        final rise = (p[1] - q[1]).abs() / _far(p, q);
        expect(rise, lessThan(0.5), reason: '$i');
        expect(groundFinishHere(d, p[0], p[2]), 'phDirt', reason: '$i');
      }
      expect(
        line.where((p) => (p[1] - 27).abs() < 0.2).length,
        greaterThan(line.length * 0.5),
      );
      expect(data['starts'], hasLength(12));
    });

    test('its openings: no wall, the rim lowered, the bank still a bank', () {
      final data = arenaGameData(d).single;
      final drops = (data['drops']! as List).cast<Map>();
      expect(drops, hasLength(3));
      expect(data['walls'], hasLength(5));
      for (final g in drops) {
        final c = (g['centre'] as List).cast<double>();
        expect(g['height'], 3);
        expect(c[1], closeTo(25, 0.3));
        for (final (_, things) in arenaThings(d)) {
          for (final t in things.where((t) => t.part == ArenaPart.wall)) {
            expect(_far([t.x, 0.0, t.z], c), greaterThan(8));
          }
        }
        // (In over it: down to the floor with no step.)
        final f = (g['forward'] as List).cast<num>();
        var last = c[1];
        for (var m = 0.5; m < 18; m += 0.5) {
          final y = groundHeight(d, c[0] + f[0] * m, c[2] + f[2] * m);
          expect((last - y).abs(), lessThan(0.4));
          last = y;
        }
        expect(last, closeTo(22, 0.3));
      }
    });

    test('the bank is steeper the higher a car goes', () {
      final e = s.edgeAt(s.around * 0.09);
      double at(double o) => groundHeight(d, e.x + e.nx * o, e.z + e.nz * o);
      expect(at(4) - at(1), lessThan(at(9) - at(6)));
      expect(at(9) - at(6), lessThan(at(13) - at(10)));
    });

    test('a piece at a time, the same walls as whole; a world of tiles', () {
      Set<String> walls(RoomPart root) => {
        for (final p in root.children)
          if (p.name.startsWith('obj_bowl_')) p.name,
      };
      final whole = walls(buildRoomModel(d).root);
      expect(whole.length, greaterThan(100));
      const part = RoomRegion(0, 0, 96, 96);
      final some = walls(buildRoomModel(d, region: part).root);
      expect(some.length, lessThan(whole.length));
      expect(whole, containsAll(some));
      for (final (_, things) in arenaThings(d)) {
        for (final t in things) {
          if (part.holds(t.x, t.z)) expect(some, contains(t.node));
        }
      }
      final files = <String, Uint8List>{};
      final map = exportRoomWorld(
        d,
        write: (p, b) => files[p] = b,
        read: (p) => files[p]!,
      );
      final got = map['arenas']! as Map;
      expect(jsonEncode(got['arenas']), jsonEncode(arenaGameData(d)));
      expect(got['pieces'], isNotEmpty);
      final nodes = <String>{
        for (final e in files.entries)
          if (e.key.endsWith('.glb'))
            for (final n in (_json(e.value)['nodes']! as List).cast<Map>())
              '${n['name']}',
      };
      expect(nodes, containsAll(whole));
    });
  });

  test('a four-way ramp is jumped from each of its sides', () {
    final d = drainedPoolSample;
    final o = d.objects.firstWhere((o) => o.type == 'arRamp');
    final rs = [
      for (final r in rampGameData(d))
        if (r['node'] == 'obj_${o.id}') r,
    ];
    expect(rs.map((r) => r['side']), [0, 1, 2, 3]);
    expect(rs.map((r) => (r['yaw']! as double).round() % 360).toSet(), {
      0,
      90,
      180,
      270,
    });
    for (final r in rs) {
      // (Up from its foot at the floor to its lip.)
      final foot = r['foot']! as List, lip = r['lip']! as List;
      expect((lip[1] as num) - (foot[1] as num), greaterThan(1));
    }
  });

  test('bright ground has no lamp-lit copy: no pale sheet on the pool', () {
    Set<String> lit(RoomDesign d) {
      final glb = exportRoomGlb(withTimeOfDay(d, DayTime.night));
      return {
        for (final m in (_json(glb)['materials']! as List).cast<Map>())
          if ('${m['name']}' case final n
              when n.endsWith('~lit') &&
                  (n.startsWith('ground:') || n.startsWith('terrain:')))
            n,
      };
    }

    expect(lit(drainedPoolSample), isEmpty);
    // (Dirt and mud are dark enough for the towers to lift.)
    expect(lit(bangerSample), isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('times, rain and snow: the same arena, its grounds under snow', () {
    final d = withTimeOfDay(bangerSample, DayTime.night);
    expect(
      d.objects.where((o) => o.type == 'arTower' && o.flag('on')),
      isNotEmpty,
    );
    final m = buildRoomModel(d);
    expect(m.lights.where((l) => l.on), hasLength(6));
    final snowy = bangerSample.copyWith(snow: 0.8);
    expect(roomGroundSkidSet(snowy, 'phMud'), 'snow');
    expect(arenaGameData(snowy).single['edge'], isNotEmpty);
    expect(buildRoomModel(snowy).root.children, isNotEmpty);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
