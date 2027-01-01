// Pits in indoor floors, liquids standing in them, more and higher decks
// with flights between them, and tall rooms: saved, read back, made
// whole, placed round, walked, built and exported. In the exported file:
// what a game is told is solid is what is seen, no wall nobody sees and
// no hole anyone could see out through.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'seen_solid.dart';

/// A room 10 × 10 m, an L (its back right corner cut out), with a door.
RoomDesign _room({
  List<RoomPit> pits = const [],
  List<RoomDeck> decks = const [],
  double height = 4,
  bool rough = false,
  bool vaulted = false,
}) => RoomDesign(
  name: 'Pits',
  width: 20,
  depth: 20,
  height: height,
  rough: rough,
  vaulted: vaulted,
  floor: 'dgSewerGrime',
  walls: 'dgSewerBrick',
  cut: {
    for (var x = 14; x < 20; x++)
      for (var z = 0; z < 6; z++) (x, z),
  },
  openings: const [
    RoomOpening(
      id: 'door1',
      kind: OpeningKind.door,
      wall: RoomWall.front,
      at: 9,
      width: 2,
    ),
  ],
  decks: decks,
  pits: pits,
);

/// Pits in every place that matters: a bottomless one in the corner, one
/// with stairs in the middle, two against a wall opening into each other
/// (one wet), one round the inner corner.
const _pits = [
  RoomPit(id: 'dark', x: 0, z: 0, width: 5, depth: 6, bottomless: true),
  RoomPit(
    id: 'dry',
    x: 7,
    z: 2,
    width: 5,
    depth: 9,
    deep: 1.6,
    edge: PitEdge.kerb,
    stairs: [
      RoomStair(id: 'down', side: RoomWall.back, at: 8),
      RoomStair(id: 'ramp', ramp: true, side: RoomWall.front, at: 11, width: 1),
    ],
  ),
  RoomPit(
    id: 'pool',
    x: 14,
    z: 6,
    width: 6,
    depth: 5,
    deep: 2.5,
    liquid: PitLiquid.sewage,
    level: 0.5,
  ),
  RoomPit(
    id: 'shelf',
    x: 14,
    z: 11,
    width: 3,
    depth: 4,
    deep: 0.8,
    liquid: PitLiquid.sewage,
    level: 0.5,
    edge: PitEdge.none,
  ),
];

/// Three ledges, each reached from the one before.
const _decks = [
  RoomDeck(
    id: 'one',
    x: 0,
    z: 14,
    width: 8,
    depth: 6,
    height: 1.2,
    solid: true,
    stairs: [RoomStair(id: 's1', side: RoomWall.right, at: 14)],
  ),
  RoomDeck(
    id: 'two',
    x: 0,
    z: 8,
    width: 4,
    depth: 6,
    height: 2.2,
    solid: true,
    stairs: [
      RoomStair(id: 's2', side: RoomWall.front, at: 0, width: 2, base: 1.2),
    ],
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('kept', () {
    test('pits and flights between decks are saved and read back', () {
      final d = repairRoom(_room(pits: _pits, decks: _decks, height: 5));
      expect(d.pits.map((p) => p.id), ['dark', 'dry', 'pool', 'shelf']);
      expect(d.pit('dry')!.stairs.length, 2);
      expect(d.deck('two')!.stairs.single.base, 1.2);
      expect(RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson()))), d);
      expect(repairRoom(d), d, reason: 'whole already');
    });

    test('a room without any says nothing new', () {
      for (final r in roomSamples.where((r) => !hasHeights(r))) {
        final j = r.toJson();
        expect(j.containsKey('pits'), isFalse, reason: r.name);
      }
      final x = glbJson(exportRoomGlb(repairRoom(_room())))['extras'] as Map;
      expect(x.keys, isNot(containsAll(['pits'])));
      expect(x.containsKey('walk') || x.containsKey('solids'), isFalse);
    });

    test('numbers out of range come back in it', () {
      final d = repairRoom(
        _room(
          pits: const [
            RoomPit(id: 'a', x: 15, z: 15, width: 40, depth: 3, deep: 900),
            RoomPit(
              id: 'b',
              x: 1,
              z: 1,
              deep: 0.1,
              liquid: PitLiquid.water,
              level: 5,
            ),
          ],
        ),
      );
      final a = d.pit('a')!, b = d.pit('b')!;
      expect(a.x + a.width, lessThanOrEqualTo(20));
      expect(a.deep, RoomPit.maxDeep);
      expect(b.deep, RoomPit.minDeep);
      expect(b.level, lessThan(b.deep));
    });
  });

  group('where they go', () {
    test('not under a door, a ledge, stairs or another pit', () {
      final d = repairRoom(_room(decks: _decks, height: 5));
      RoomPit at(int x, int z, [int w = 2, int dp = 2]) =>
          RoomPit(id: 'p', x: x, z: z, width: w, depth: dp);
      expect(pitProblem(d, at(9, 18)), 'A door needs that space');
      expect(pitProblem(d, at(1, 15)), 'A solid ledge stands there');
      expect(pitProblem(d, at(9, 15)), 'Stairs stand there');
      expect(pitProblem(d, at(13, 0)), 'Off the floor');
      expect(pitProblem(d, at(10, 10)), isNull);
      expect(pitProblem(d, at(0, 0)), isNull, reason: 'in the corner');
      final two = d.copyWith(pits: [at(10, 10)]);
      expect(
        pitProblem(
          two,
          const RoomPit(id: 'q', x: 11, z: 11, width: 1, depth: 1),
        ),
        'Another pit is there',
      );
      expect(
        repairRoom(
          two.copyWith(
            pits: [
              at(9, 18),
              at(10, 10).copyWith(id: 'q'),
            ],
          ),
        ).pits.length,
        1,
      );
    });

    test('a liquid does not stand open in the side of a drier pit', () {
      final d = repairRoom(_room());
      const wet = RoomPit(
        id: 'wet',
        x: 4,
        z: 8,
        liquid: PitLiquid.water,
        level: 0.4,
      );
      const dry = RoomPit(id: 'dry', x: 8, z: 8);
      expect(pitProblem(d.copyWith(pits: const [wet]), dry), isNotNull);
      expect(
        pitProblem(
          d.copyWith(pits: const [wet]),
          dry.copyWith(liquid: () => PitLiquid.water, level: 0.4),
        ),
        isNull,
        reason: 'one sheet of water over both',
      );
    });

    test('nothing stands over a hole; beside one it does', () {
      final d = repairRoom(_room(pits: _pits));
      for (final t in ['dwBrazier', 'dgRubble', 'avChest', 'hlRunner']) {
        final (no, why) = placeObject(d, t, 8, 5, 0);
        expect(no, isNull, reason: t);
        expect(why, 'There is a pit there', reason: t);
      }
      final (yes, _) = placeObject(d, 'dwBrazier', 12, 5, 0);
      expect(yes, isNotNull);
      // Half over the edge is over the hole too.
      expect(placeObject(d, 'dwBrazier', 11, 5, 0).$1, isNull);
      // One standing there when a pit is dug: the repair says so by
      // taking it away, so the editor refuses.
      final (stood, _) = placeObject(repairRoom(_room()), 'avChest', 8, 5, 0);
      expect(repairRoom(stood!.copyWith(pits: _pits)).objects, isEmpty);
    });

    test('a flight joins the deck below, or is refused', () {
      final d = repairRoom(_room(decks: _decks, height: 5));
      final two = d.deck('two')!;
      final s = deckFlight(
        d,
        two,
        const RoomStair(id: 's2', side: RoomWall.front, at: 0),
      );
      expect(s!.base, 1.2);
      // The lower deck higher: the flight is shorter, still joined.
      final up = repairRoom(d.withDeck(d.deck('one')!.copyWith(height: 1.6)));
      expect(up.deck('two')!.stairs.single.base, 1.6);
      // Taken away: down to the floor.
      final gone = repairRoom(d.copyWith(decks: [two]));
      expect(gone.deck('two')!.stairs.single.base, 0);
    });

    test('many decks, far up, in a tall hall', () {
      final d = repairRoom(
        _room(
          height: 30,
          decks: [
            for (var i = 0; i < 9; i++)
              RoomDeck(
                id: 'k$i',
                x: (i % 3) * 4,
                z: 1 + (i ~/ 3) * 4,
                width: 2,
                depth: 2,
                height: 2.0 + i * 2.4,
              ),
          ],
        ),
      );
      expect(d.height, 30);
      expect(d.decks.length, 9);
      expect(d.decks.last.height, closeTo(21.2, 1e-9));
      final x = glbJson(exportRoomGlb(d))['extras'] as Map;
      expect((x['decks'] as List).length, 9);
    });
  });

  group('walked', () {
    test('down the stairs, not over the edge, not into deep water', () {
      final d = repairRoom(_room(pits: _pits));
      final w = WalkMap(d);
      (double, double) at(num x, num z) => (x / 2 - 5, z / 2 - 5);
      final (sx, sz) = at(9, 1);
      var (x, z, y) = (sx, sz, 0.0);
      for (var i = 0; i < 80; i++) {
        (x, z, y) = w.move(x, z, y, 0, 0.05);
      }
      expect(y, closeTo(-1.6, 1e-6), reason: 'on its floor');
      final (ex, ez) = at(13, 5);
      (x, z, y) = (ex, ez, 0.0);
      for (var i = 0; i < 80; i++) {
        (x, z, y) = w.move(x, z, y, -0.05, 0);
      }
      expect(y, 0, reason: 'stops at the edge');
      expect(x, greaterThan(at(12, 5).$1 - 0.01));
      final (px, pz) = at(17, 8);
      expect(w.surfaces(px, pz), isEmpty, reason: '2 m of water');
      final (qx, qz) = at(15, 13);
      expect(w.surfaces(qx, qz), [-0.8], reason: 'waded in');
      final (dx, dz) = at(2, 3);
      expect(w.surfaces(dx, dz), isEmpty, reason: 'bottomless');
    });

    test('from the floor up both ledges', () {
      final d = repairRoom(_room(decks: _decks, height: 5));
      final w = WalkMap(d);
      var (x, z, y) = (2.2, 2.5, 0.0);
      for (var i = 0; i < 80; i++) {
        (x, z, y) = w.move(x, z, y, -0.05, 0);
      }
      expect(y, closeTo(1.2, 1e-6));
      for (var i = 0; i < 42; i++) {
        (x, z, y) = w.move(x, z, y, 0, 0.05);
      }
      for (var i = 0; i < 55; i++) {
        (x, z, y) = w.move(x, z, y, -0.05, 0);
      }
      for (var i = 0; i < 90; i++) {
        (x, z, y) = w.move(x, z, y, 0, -0.05);
      }
      expect(y, closeTo(2.2, 1e-6));
    });
  });

  group('exported', () {
    test('what a game reads: pits, walk, solids', () {
      final d = repairRoom(_room(pits: _pits, decks: _decks, height: 5));
      final j = glbJson(exportRoomGlb(d));
      final x = j['extras'] as Map;
      final pits = {
        for (final p in (x['pits'] as List).cast<Map>()) p['pit']: p,
      };
      expect(pits.keys, ['dark', 'dry', 'pool', 'shelf']);
      expect(pits['dark']!['kind'], 'fall');
      expect(pits['dark']!['bottomless'], true);
      expect(pits['dark']!.containsKey('floorY'), isFalse);
      expect(pits['dry']!['kind'], 'floor');
      expect(pits['dry']!['floorY'], -1.6);
      final pool = pits['pool']!;
      expect(pool['kind'], 'water');
      expect((pool['liquid'] as Map)['surfaceY'], -0.5);
      expect((pool['liquid'] as Map)['depth'], 2);
      expect((pool['liquid'] as Map)['swim'], true);
      expect((pits['shelf']!['liquid'] as Map)['swim'], false);
      final names = {
        for (final n in (j['nodes'] as List).cast<Map>()) n['name'],
      };
      for (final p in d.pits) {
        expect(names, contains('pit_${p.id}'));
        final l = pits[p.id]!['liquid'] as Map?;
        if (l != null) expect(names, contains(l['node']));
      }
      final walk = (x['walk'] as List).cast<Map>();
      expect(walk.where((w) => w['of'] == 'pit_dark'), isEmpty);
      expect(walk.firstWhere((w) => w['of'] == 'pit_pool')['water'], -0.5);
      expect(
        {for (final w in walk) w['surface']},
        {'floor', 'deck', 'pit', 'stairs', 'ramp'},
      );
      // The floor to walk on is the plan less the holes and what stands
      // on it.
      var area = 0.0;
      for (final w in walk.where((w) => w['surface'] == 'floor')) {
        final b = (w['box'] as List).cast<num>();
        area += (b[2] - b[0]) * (b[3] - b[1]);
      }
      final free = [
        for (var a = 0; a < d.width; a++)
          for (var b = 0; b < d.depth; b++)
            if (d.isGround(a, b) &&
                d.deckAt(a, b) == null &&
                !stairCells(d).contains((a, b)))
              1,
      ].length;
      expect(area, closeTo(free * 0.25, 1e-6));
      expect(RoomDesign.fromJson(x['design']), d);
    });

    test('nothing solid unseen, nothing seen open: pits', () async {
      await seenIsSolid(repairRoom(_room(pits: _pits)));
    });
    test('nothing solid unseen, nothing seen open: decks', () async {
      await seenIsSolid(
        repairRoom(
          _room(
            height: 6,
            decks: [
              ..._decks,
              const RoomDeck(
                id: 'open',
                x: 12,
                z: 13,
                width: 8,
                depth: 7,
                height: 3,
                stairs: [RoomStair(id: 's3', side: RoomWall.back, at: 14)],
              ),
            ],
          ),
        ),
      );
    });
    test('nothing solid unseen, nothing seen open: the hall', () async {
      await seenIsSolid(sunkenHallSample, rays: 1500);
    });
    test('no hole to see out through in a rough cave', () async {
      final d = repairRoom(_room(pits: _pits, rough: true));
      final drawn = await drawnRoom(d);
      final rnd = math.Random(3);
      for (var i = 0; i < 1200; i++) {
        final p = _pits[i % 3];
        final o = Vector3(
          (p.x + p.width / 2) / 2 - 5,
          i.isEven ? 0.6 : -1,
          (p.z + p.depth / 2) / 2 - 5,
        );
        final dir = Vector3(
          rnd.nextDouble() * 2 - 1,
          rnd.nextDouble() * 2 - 1,
          rnd.nextDouble() * 2 - 1,
        )..normalize();
        expect(
          drawn.any((t) => rayHit(o, dir, t) != null),
          isTrue,
          reason: '$i: $o $dir',
        );
      }
    });

    test('darker the further down, never black where there is a floor', () {
      expect(pitLight(_pits[1], 0), greaterThan(pitLight(_pits[1], 1.9)));
      const deep = RoomPit(id: 'p', x: 0, z: 0, deep: 20);
      expect(pitLight(deep, 20), greaterThan(0.1));
      expect(
        pitLight(_pits[0], RoomPit.darkAt),
        lessThan(0.02),
        reason: 'bottomless: into the dark',
      );
    });

    test('in both looks, and each with the same places', () {
      final d = repairRoom(_room(pits: _pits, decks: _decks, height: 5));
      final a = glbJson(exportRoomGlb(d))['extras'] as Map;
      final b =
          glbJson(
                exportRoomGlb(d.copyWith(style: RoomStyle.realistic)),
              )['extras']
              as Map;
      for (final k in ['pits', 'walk', 'solids']) {
        expect(jsonEncode(b[k]), jsonEncode(a[k]), reason: k);
      }
    });
  });

  group('a walled yard', () {
    // (An L, walls one cell apart in one place, a door at each kind of
    // corner, a window, a pit, ledges.)
    RoomDesign yard({bool notch = false, bool rough = false}) => repairRoom(
      _room(height: 6, pits: _pits, decks: _decks, rough: rough).copyWith(
        openSky: true,
        cut: notch
            ? {for (var x = 9; x < 12; x++) (x, 0)}
            : {
                for (var x = 16; x < 20; x++)
                  for (var z = 16; z < 20; z++) (x, z),
              },
        openings: const [
          RoomOpening(
            id: 'gate',
            kind: OpeningKind.door,
            wall: RoomWall.right,
            at: 8,
            width: 3,
            style: 'archway',
          ),
          RoomOpening(
            id: 'win',
            kind: OpeningKind.window,
            wall: RoomWall.back,
            at: 14,
            width: 3,
          ),
        ],
      ),
    );

    test('saved, read back; what cannot be with it goes', () {
      final d = repairRoom(withTimeOfDay(yard(), DayTime.dusk));
      expect(d.openSky && d.hasSky && !d.outdoor, isTrue);
      expect(d.time, DayTime.dusk);
      final back = RoomDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
      expect(back, d);
      expect(back.hashCode, d.hashCode);
      expect(repairRoom(d), d);
      expect(repairRoom(d.copyWith(vaulted: true)).vaulted, isFalse);
      expect(repairRoom(d.copyWith(outdoor: true)).openSky, isFalse);
      final (hung, why) = placeObject(
        d,
        roomObjects.firstWhere((t) => t.mount == RoomMount.ceiling).id,
        10,
        2,
        0,
      );
      expect(hung, isNull);
      expect(why, contains('no ceiling'));
      final (_, indoors) = placeObject(
        repairRoom(d.copyWith(openSky: false)),
        roomObjects.firstWhere((t) => t.mount == RoomMount.ceiling).id,
        10,
        2,
        0,
      );
      expect(indoors, isNot(contains('no ceiling')));
    });

    test('a room that is not one says nothing new', () {
      final d = repairRoom(_room(height: 5));
      expect(jsonEncode(d.toJson()), isNot(contains('sky')));
      final x = glbJson(exportRoomGlb(d))['extras'] as Map;
      for (final k in ['openSky', 'sky', 'skyThings', 'wallThickness']) {
        expect(x.containsKey(k), isFalse, reason: k);
      }
      expect(roomWallDepth(d), wallThickness);
    });

    test('a deck reaches the walls\u2019 tops', () {
      const k = RoomDeck(
        id: 'k',
        x: 0,
        z: 0,
        width: 6,
        depth: 4,
        height: 6,
        solid: true, //
      );
      final d = _room(height: 6, decks: const [k]);
      expect(repairRoom(d).decks.single.height, 4);
      expect(
        repairRoom(d.copyWith(openSky: true)).decks.single.height,
        closeTo(6, 1e-9),
      );
    });

    test('walls as thick as there is room for', () {
      expect(roomWallDepth(yard()), yardWallThickness);
      final thin = _room(height: 6).copyWith(
        openSky: true,
        openings: const [],
        cut: {for (var z = 5; z < 15; z++) (10, z)},
      );
      expect(roomWallDepth(repairRoom(thin)), closeTo(0.24, 1e-9));
    });

    for (final (name, d) in [
      ('an L', yard()),
      ('a notch', yard(notch: true)),
      ('the castle yard', castleYardSample),
      ('crumbled', repairRoom(castleYardSample.copyWith(crumbled: true))),
    ]) {
      test('nothing solid unseen, nothing seen open: $name', () async {
        await seenIsSolid(d, rays: 1500);
        await seenIsSolid(d, rays: 1500, over: true);
      });
    }

    test('exported: sky, light, thick walls, no ceiling; every time', () {
      final d = castleYardSample;
      final bytes = exportRoomGlb(d);
      final j = glbJson(bytes);
      final x = j['extras'] as Map;
      expect(x['outdoor'], isFalse);
      expect(x['openSky'], isTrue);
      expect(x['sky'], colourHex(DayTime.day.sky));
      expect(x['skyFade'], isNotNull);
      expect(x['wallThickness'], yardWallThickness);
      expect((x['skyThings'] as Map)['node'], skyNode);
      expect((x['light'] as Map)['sunDirection'], hasLength(3));
      expect(x['pits'], hasLength(2));
      final names = [for (final n in j['nodes'] as List) (n as Map)['name']];
      expect(names, contains(skyNode));
      expect(names, isNot(contains('ceiling')));
      final solids = (x['solids'] as List).cast<Map>();
      expect(solids.map((s) => s['of']), isNot(contains('ceiling')));
      final tops = [
        for (final s in solids)
          if ('${s['of']}'.startsWith('wall_')) (s['max'] as List)[1],
      ];
      expect(tops, contains(d.height));
      for (final n in (j['nodes'] as List).cast<Map>()) {
        final e = n['extras'];
        if (e is Map && e['wall'] != null && e['line'] != null) {
          expect(e['thickness'], yardWallThickness);
          expect(e['height'], d.height);
        }
      }
      expect((x['timeOfDay'] as Map)['now'], 'day');
      final files = roomTimeOfDayFiles(d);
      expect(files.keys, containsAll(['.dawn.glb', '.dusk.glb', '.night.glb']));
      final night = glbJson(files['.night.glb']!)['extras'] as Map;
      expect(night['lightPools'], isNotNull);
      expect(jsonEncode(night['solids']), jsonEncode(x['solids']));
      final real =
          glbJson(
                exportRoomGlb(d.copyWith(style: RoomStyle.realistic)),
              )['extras']
              as Map;
      for (final k in ['sky', 'skyFade', 'pits', 'walk', 'solids', 'light']) {
        expect(jsonEncode(real[k]), jsonEncode(x[k]), reason: k);
      }
    });

    test('by day no paler floor round a lamp', () {
      // (Its lit twin's colours by its gain are the floor's own.)
      final j = glbJson(exportRoomGlb(castleYardSample));
      final lit = (j['nodes'] as List).cast<Map>().where(
        (n) => '${n['name']}'.endsWith('_lit') && n['extras'] != null,
      );
      expect(lit, isNotEmpty);
      for (final n in lit) {
        final gain = ((n['extras'] as Map)['gain'] as num).toDouble();
        final mesh = (j['meshes'] as List)[n['mesh'] as int] as Map;
        final top = _brightest(
          exportRoomGlb(castleYardSample),
          j,
          ((mesh['primitives'] as List).first as Map)['attributes'] as Map,
        );
        final one = math.pow(1 / gain, 2.2);
        expect(top, lessThan(one * 1.1), reason: '${n['name']}');
      }
    });

    test('its steps suit a jump of 1.9 m, a grab of 3.4, a gap of 5.6', () {
      for (final d in [castleYardSample, sunkenHallSample]) {
        final tops = [0.0, for (final k in d.decks) k.height]..sort();
        if (d.openSky) tops.add(d.height);
        for (var i = 1; i < tops.length; i++) {
          expect(tops[i] - tops[i - 1], lessThanOrEqualTo(3.4), reason: d.name);
        }
      }
      final a = castleYardSample.decks.firstWhere((k) => k.id == 'walk2');
      final b = castleYardSample.decks.firstWhere((k) => k.id == 'walk');
      final gap = (b.x - a.x - a.width) * RoomDesign.cell;
      expect(gap, inInclusiveRange(3, 5.6));
    });
  });
}

/// The brightest channel (0..1, linear) of a primitive's `COLOR_0`.
double _brightest(Uint8List glb, Map j, Map attributes) {
  final a = (j['accessors'] as List)[attributes['COLOR_0'] as int] as Map;
  final v = (j['bufferViews'] as List)[a['bufferView'] as int] as Map;
  final data = ByteData.sublistView(glb);
  final bin = 20 + data.getUint32(12, Endian.little) + 8;
  final at =
      bin + (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
  var top = 0.0;
  for (var i = 0; i < (a['count'] as int); i++) {
    for (var k = 0; k < 3; k++) {
      top = math.max(
        top,
        data.getUint16(at + i * 8 + k * 2, Endian.little) / 65535,
      );
    }
  }
  return top;
}
