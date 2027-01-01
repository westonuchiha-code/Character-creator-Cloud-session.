// The Room Creator's street rows for the road system (master list 10j2,
// step 1): a road type in one go, lanes each way, lane width, median,
// traffic side, speed class; laying a street in pieces (straights and
// curves, lanes changing by a piece's end) and back through points; all
// of it in the .glb's road data. Step 2: a piece's climb and a bridge
// under it; a street made a slip road (off- or on-ramp) of another.
// Step 3: a roundabout, guardrails, lining a street with lamps, a
// building's paved lot. Step 10j4: wet after rain (the streets' wet
// look and the puddles).
import 'dart:math' as math;

import 'package:car_kit/car_kit.dart' show carBodies;
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:character_creator/src/rows.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _area = RoomDesign(
  name: 'Roads',
  width: 200,
  depth: 200,
  floor: 'phGrass',
  outdoor: true,
  streets: [
    RoomStreet(id: 'street1', points: [(100, 10), (100, 90)]),
  ],
);

void main() {
  final page = roomCategories.firstWhere((x) => x.id == 'room');
  List<PageRow> rows(RoomController c) =>
      page.rows(RoomCtx(c, onHold: (_) {}, rooms: const []));
  T row<T extends PageRow>(RoomController c, String id) =>
      rows(c).firstWhere((r) => r.id == id) as T;
  Choice choice(RoomController c, String id, String label) =>
      row<ChoiceRow>(c, id).choices.firstWhere((x) => x.label == label);
  RoomStreet street(RoomController c) => c.design.streets.single;

  test('road type, lanes, lane width, median, side, speed', () {
    final c = RoomController(_area);
    choice(c, 'streetType:street1', 'Divided highway, 6 lanes').pick();
    var s = street(c);
    expect((s.forward, s.backward, s.median, s.laneWidth), (3, 3, 3.0, 3.5));
    expect(s.width, 24);
    expect(s.edges, isTrue);
    expect(s.speedClass, RoadSpeed.highway);
    row<NumberRow>(c, 'streetBack:street1').onChanged(0);
    expect(street(c).backward, 0);
    row<NumberRow>(c, 'streetLane:street1').onChanged(3.0);
    expect(street(c).laneWidth, closeTo(3.0, 1e-9));
    choice(c, 'streetDrive:street1', 'Left').pick();
    expect(street(c).drive, DriveSide.left);
    choice(c, 'streetSpeed:street1', 'Town (50 km/h)').pick();
    expect(street(c).speed, RoadSpeed.town);
    // Every row's id is unique.
    final ids = [
      for (final r in rows(c))
        if (r.selectable) r.id,
    ];
    expect(ids.toSet().length, ids.length);
  });

  test('laid in pieces: added, changed, back to points; in the .glb', () {
    final c = RoomController(_area);
    choice(c, 'streetLaid:street1', 'In pieces (straights and curves)').pick();
    var s = street(c);
    expect(s.byPieces, isTrue);
    expect(s.heading, 0);
    expect(s.pieces.single.length, closeTo(40, 1e-9));
    row<ActionRow>(c, 'addRoadPiece:street1:curve45.0').run(_NoContext());
    row<ActionRow>(c, 'addRoadPiece:street1:straight45.0').run(_NoContext());
    expect(street(c).pieces, hasLength(3));
    row<NumberRow>(c, 'roadLanesf:street1:2').onChanged(2);
    row<NumberRow>(c, 'roadMedian:street1:2').onChanged(2);
    s = street(c);
    expect(s.pieces[2].forward, 2);
    expect(s.pieces[2].median, 2);
    row<NumberRow>(c, 'roadLanesf:street1:2').onChanged(-1);
    expect(street(c).pieces[2].forward, isNull);
    final roads =
        (glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List;
    expect(((roads.single as Map)['pieces'] as List), hasLength(3));
    row<ActionRow>(c, 'removeRoadPiece:street1:1').run(_NoContext());
    expect(street(c).pieces, hasLength(2));
    choice(c, 'streetLaid:street1', 'Through points').pick();
    s = street(c);
    expect(s.byPieces, isFalse);
    expect(s.points, hasLength(2));
  });

  test('a curve banked, and how it eases; in the .glb', () {
    final c = RoomController(
      _area.copyWith(
        streets: const [
          RoomStreet(
            id: 'r',
            points: [(150, 10)],
            pieces: [
              RoadPiece(length: 10),
              RoadPiece(kind: RoadPieceKind.curve, radius: 40, angle: 90),
            ],
          ),
        ],
      ),
    );
    // (Only a curve banks; its ease only once it does.)
    bool has(String id) => rows(c).any((r) => r.id == id);
    expect(has('roadBank:r:0'), isFalse);
    expect(has('roadBankEase:r:1'), isFalse);
    row<NumberRow>(c, 'roadBank:r:1').onChanged(9);
    row<NumberRow>(c, 'roadBankEase:r:1').onChanged(20);
    expect(street(c).pieces[1].bank, 9);
    expect(street(c).pieces[1].bankEase, 20);
    final r =
        ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
                .single
            as Map;
    expect((r['bank'] as Map)['most'], closeTo(9, 0.05));
    expect(((r['pieces'] as List)[1] as Map)['bankEase'], 20);
    row<NumberRow>(c, 'roadBank:r:1').onChanged(0);
    expect(street(c).pieces[1].toJson().containsKey('bank'), isFalse);
  });

  test('a fork: chosen, its side and place, in the export', () {
    const pieces = [
      RoadPiece(length: 60),
      RoadPiece(kind: RoadPieceKind.curve, radius: 120, angle: -30),
    ];
    final c = RoomController(
      _area.copyWith(
        streets: const [
          RoomStreet(id: 'a', points: [(150, 10)], walk: 0, pieces: pieces),
          RoomStreet(
            id: 'r',
            points: [(20, 10)],
            walk: 0,
            pieces: [
              RoadPiece(kind: RoadPieceKind.curve, radius: 120, angle: 30),
            ],
          ),
        ],
      ),
    );
    RoomStreet it() => c.design.streets.last;
    row<ChoiceRow>(
      c,
      'streetSlip:r',
    ).choices.firstWhere((x) => x.label.startsWith('Fork: splits off')).pick();
    expect(it().fork, const RoadFork(street: 'a'));
    row<NumberRow>(c, 'streetForkAt:r').onChanged(58);
    choice(c, 'streetForkSide:r', 'Left').pick();
    expect(it().fork, const RoadFork(street: 'a', at: 58, right: false));
    choice(c, 'streetForkSide:r', 'Right of the way that road is laid').pick();
    final roads =
        ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
            .cast<Map>();
    expect((roads.last['fork'] as Map)['street'], 'a');
    expect((roads.first['forks'] as List).single, containsPair('street', 'r'));
    choice(c, 'streetSlip:r', 'From its own start').pick();
    expect(it().fork, isNull);
  });

  test('a crest and a jump: chosen, their height, in the export', () {
    final c = RoomController(
      _area.copyWith(
        streets: const [
          RoomStreet(
            id: 'r',
            points: [(150, 10)],
            walk: 0,
            pieces: [RoadPiece(length: 60)],
          ),
        ],
      ),
    );
    choice(c, 'roadCrest:r:0', 'A jump, the way it is laid').pick();
    final high = row<NumberRow>(c, 'crestHigh:r:0');
    expect(high.max, closeTo(4.2, 1e-9));
    high.onChanged(4);
    expect(street(c).pieces.single.crest, const RoadCrest.jump(height: 4));
    final r =
        ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
                .single
            as Map;
    final j = (r['crests'] as List).single as Map;
    expect((j['kind'], j['height']), ('jump', 4));
    choice(c, 'roadCrest:r:0', 'None').pick();
    expect(street(c).pieces.single.toJson().containsKey('crest'), isFalse);
  });

  test('a mountain road piece: its choices, saved and in the export', () {
    final c = RoomController(
      _area.copyWith(
        streets: const [
          RoomStreet(
            id: 'r',
            points: [(150, 10)],
            walk: 0,
            pieces: [RoadPiece(length: 40), RoadPiece(length: 30)],
          ),
        ],
      ),
    );
    bool has(String id) => rows(c).any((r) => r.id == id);
    expect(has('hillUp:r:0'), isFalse);
    choice(
      c,
      'roadBridge:r:0',
      'A mountain road: cut into the hill, a drop below',
    ).pick();
    expect(street(c).pieces.first.hill, const RoadHill());
    expect(has('hillHigh:r:0'), isFalse);
    choice(c, 'hillSide:r:0', 'Left').pick();
    row<NumberRow>(c, 'hillHigh:r:0').onChanged(8);
    choice(c, 'hillUp:r:0', 'Retaining wall').pick();
    row<NumberRow>(c, 'hillSlope:r:0').onChanged(45);
    row<SwitchRow>(c, 'hillRail:r:0').onChanged(false);
    // (The next piece takes after it.)
    choice(
      c,
      'roadBridge:r:1',
      'A mountain road: cut into the hill, a drop below',
    ).pick();
    expect(street(c).pieces[1].hill, street(c).pieces[0].hill);
    final r =
        ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
                .single
            as Map;
    final h = (r['hills'] as List).first as Map;
    expect((h['up'], h['slope'], h['high'], h['rail']), ('wall', 45, 8, false));
    final f = (r['faces'] as List).single as Map;
    expect((f['side'], f['kind']), ('left', 'wall'));
    expect((f['height'] as List).cast<num>().reduce(math.max), greaterThan(7));
    choice(c, 'roadBridge:r:0', 'The land (built up or cut away)').pick();
    expect(street(c).pieces.first.toJson().containsKey('hill'), isFalse);
  });

  test('a road\'s wall painted, murals on it: added, set, exported', () {
    final c = RoomController(
      _area.copyWith(
        streets: const [
          RoomStreet(
            id: 'r',
            points: [(150, 10)],
            walk: 0,
            pieces: [
              RoadPiece(length: 40, hill: RoadHill(side: HillSide.left)),
              RoadPiece(length: 40),
            ],
          ),
        ],
      ),
    );
    bool has(String id) => rows(c).any((r) => r.id == id);
    // (Rock has neither.)
    expect(has('hillWall:r:0'), isFalse);
    expect(has('muralAdd:r'), isFalse);
    choice(c, 'hillUp:r:0', 'Retaining wall').pick();
    row<ColourRow>(c, 'hillWall:r:0').onPick(0xFF3E8C94);
    expect(street(c).pieces.first.hill!.wallColour, 0xFF3E8C94);
    row<ActionRow>(c, 'muralAdd:r').run(_NoContext());
    final first = street(c).murals.single;
    // (On the wall there is, all of it.)
    expect(first.right, isFalse);
    expect(first.from, greaterThan(0));
    expect(first.to, lessThan(40));
    row<NumberRow>(c, 'muralFrom:r:0').onChanged(4);
    row<NumberRow>(c, 'muralLong:r:0').onChanged(10);
    row<NumberRow>(c, 'muralHigh:r:0').onChanged(3.5);
    row<NumberRow>(c, 'muralUp:r:0').onChanged(1);
    choice(c, 'muralArt:r:0', MuralArt.cats.label).pick();
    choice(c, 'muralColours:r:0', MuralColours.sea.label).pick();
    row<ColourRow>(c, 'muralBack:r:0').onPick(0xFFF2B632);
    // A second beside it, on what is still bare.
    row<ActionRow>(c, 'muralAdd:r').run(_NoContext());
    final second = street(c).murals.last;
    expect(second.from, greaterThanOrEqualTo(14));
    expect(second.right, isFalse);
    List<Map> out() => [
      for (final r
          in ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads']
                  as List)
              .cast<Map>())
        ...((r['murals'] as List?) ?? const []).cast<Map>(),
    ];
    final m = out();
    expect(m, hasLength(2));
    expect(
      (m[0]['from'], m[0]['to'], m[0]['high'], m[0]['up'], m[0]['side']),
      (4, 14, 3.5, 1, 'left'),
    );
    expect(
      (m[0]['art'], m[0]['colours'], m[0]['back']),
      ('cats', 'sea', '#F2B632'),
    );
    row<ActionRow>(c, 'muralClose:r:1').run(_NoContext());
    row<ActionRow>(c, 'muralClose:r:0').run(_NoContext());
    expect(street(c).murals, isEmpty);
    expect(out(), isEmpty);
  });

  for (final (name, bend) in const [
    (
      'the steepest bank',
      RoadPiece(kind: RoadPieceKind.curve, radius: 40, angle: 90, bank: 12),
    ),
    (
      'a banked hairpin 15 m round, climbing',
      RoadPiece(
        kind: RoadPieceKind.curve,
        radius: 15,
        angle: -180,
        bank: 9,
        rise: 4,
      ),
    ),
    ('a jump', RoadPiece(length: 60, crest: RoadCrest.jump(height: 4))),
    ('a sharp little jump', RoadPiece(length: 20, crest: RoadCrest.jump())),
    ('a big jump', RoadPiece(length: 100, crest: RoadCrest.jump(height: 6))),
    (
      'the shortest jump there is',
      RoadPiece(length: 14, crest: RoadCrest.jump(height: 6)),
    ),
    ('a crest', RoadPiece(length: 30, crest: RoadCrest(height: 6))),
    ('a short crest', RoadPiece(length: 14, crest: RoadCrest(height: 6))),
  ]) {
    test('all nine cars on $name: four wheels down, clear underneath', () {
      final d = _area.copyWith(
        streets: [
          RoomStreet(
            id: 'r',
            points: const [(100, 10)],
            walk: 0,
            pieces: [
              RoadPiece(length: 15, rise: bend.rise / 4),
              bend.fitted,
              RoadPiece(length: 15, rise: bend.rise / 4),
            ],
          ).withLanes(forward: 1, backward: 1, lane: 3.5),
        ],
      );
      final net = streetNetOf(d);
      expect(carBodies, hasLength(9));
      for (final b in carBodies) {
        for (final o in const [-1.75, 1.75]) {
          for (var s = 3.0; s < net.length(0) - 3; s += 0.5) {
            double y(double ds, double dO) =>
                streetSurfaceAt(d, net, 0, s + ds, o + dO);
            final w = b.wheelbase / 2, f = b.trackF / 2, r = b.trackR / 2;
            // (How far one wheel hangs with the other three down: under
            // what any of their springs give.)
            final front = (y(w, f) - y(w, -f)) / b.trackF;
            final back = (y(-w, r) - y(-w, -r)) / b.trackR;
            expect(
              ((front - back) * b.trackF).abs(),
              lessThan(0.09),
              reason: '${b.id} at $s',
            );
            // (The road never rises to its belly between the wheels.)
            final belly = (y(w, 0) + y(-w, 0)) / 2 + b.clearance;
            expect(belly - y(0, 0), greaterThan(0.08), reason: '${b.id} at $s');
          }
        }
      }
    });
  }

  test('a piece in a tunnel, its mouths and lamps; every car body passes '
      'under its lamps; in the .glb', () {
    final c = RoomController(
      _area.copyWith(
        streets: const [
          RoomStreet(
            id: 'r',
            points: [(150, 10)],
            walk: 0,
            pieces: [
              RoadPiece(length: 14),
              RoadPiece(kind: RoadPieceKind.curve, radius: 40, angle: 60),
              RoadPiece(length: 14),
            ],
          ),
        ],
      ),
    );
    bool has(String id) => rows(c).any((r) => r.id == id);
    expect(has('tunnelMouth:r'), isFalse);
    const inTunnel = 'In a tunnel: the land closed over it';
    choice(c, 'roadBridge:r:1', 'A bridge: a deck on piers').pick();
    choice(c, 'roadBridge:r:1', inTunnel).pick();
    expect(
      (street(c).pieces[1].tunnel, street(c).pieces[1].bridge),
      (true, false),
    );
    choice(c, 'tunnelMouth:r', 'Cut rock').pick();
    choice(c, 'tunnelLight:r', 'Green').pick();
    expect(
      street(c).tunnel,
      const TunnelLook(mouth: TunnelMouth.rock, light: TunnelLight.green),
    );
    final r =
        ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
                .single
            as Map;
    final t = (r['tunnels'] as List).single as Map;
    expect((t['mouth'], t['light']), ('rock', '#8CF0A0'));
    expect(carBodies, hasLength(9));
    for (final b in carBodies) {
      // (With as much again on its roof as the tallest load.)
      expect(b.height + 1, lessThan(t['clearance'] as num), reason: b.id);
    }
    choice(c, 'roadBridge:r:1', 'The land (built up or cut away)').pick();
    expect(street(c).pieces[1].toJson().containsKey('tunnel'), isFalse);
    expect(has('tunnelMouth:r'), isFalse);
  });

  test('climbs, bridges and slip roads; in the .glb', () {
    final c = RoomController(
      _area.copyWith(
        streets: [
          RoomStreet(
            id: 'hw',
            points: const [(100, 4)],
            walk: 0,
            pieces: const [RoadPiece(length: 90)],
          ).withLanes(forward: 2, backward: 2, lane: 3.5, median: 3),
          const RoomStreet(
            id: 'ramp',
            points: [(20, 20)],
            pieces: [RoadPiece(length: 30), RoadPiece(length: 20)],
          ),
        ],
      ),
    );
    RoomStreet ramp() => c.design.streets.firstWhere((s) => s.id == 'ramp');
    row<NumberRow>(c, 'roadRise:ramp:0').onChanged(2);
    expect(ramp().pieces[0].rise, closeTo(2, 1e-9));
    // (No steeper than the limit.)
    row<NumberRow>(c, 'roadRise:ramp:1').onChanged(50);
    expect(ramp().pieces[1].rise, closeTo(RoadPiece.maxRiseFor(20), 1e-9));
    choice(c, 'roadBridge:ramp:1', 'A bridge: a deck on piers').pick();
    expect(ramp().pieces[1].bridge, isTrue);
    choice(c, 'streetSlip:ramp', 'Off-ramp of street 1').pick();
    expect(ramp().slip?.street, 'hw');
    expect(ramp().slip?.kind, SlipKind.off);
    expect((ramp().forward, ramp().backward), (1, 0));
    // Its start comes from the highway: no start rows.
    expect(rows(c).where((r) => r.id == 'streetX:ramp:0'), isEmpty);
    row<NumberRow>(c, 'streetSlipAt:ramp').onChanged(12);
    choice(c, 'streetSlipSide:ramp', 'Left').pick();
    expect(ramp().slip, const RoadSlip(street: 'hw', at: 12, right: false));
    choice(c, 'streetSlip:ramp', 'On-ramp to street 1').pick();
    expect((ramp().forward, ramp().backward), (0, 1));
    final roads =
        ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
            .cast<Map>();
    final r = roads.firstWhere((x) => x['id'] == 'ramp');
    expect((r['slip'] as Map)['kind'], 'on');
    expect((r['bridges'] as List), hasLength(1));
    final lane = (r['lanes'] as List).single as Map;
    expect(lane['mergesInto'], 'hw_b1');
    // Its bridge as a viaduct, its lamps.
    expect(rows(c).where((r) => r.id.startsWith('viaductL')), isEmpty);
    choice(c, 'viaduct:ramp', 'Viaduct: round piers, solid barriers').pick();
    expect(ramp().viaduct, const ViaductLook());
    choice(c, 'viaductLight:ramp', 'Blue').pick();
    row<SwitchRow>(c, 'viaductUnderLamps:ramp').onChanged(false);
    row<SwitchRow>(c, 'viaductLit:ramp').onChanged(true);
    expect(
      ramp().viaduct,
      const ViaductLook(underLamps: false, light: TunnelLight.blue, lit: true),
    );
    final deck =
        (((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
                        .cast<Map>()
                        .firstWhere((x) => x['id'] == 'ramp')['bridges']
                    as List)
                .single
            as Map;
    expect((deck['viaduct'] as Map)['colour'], '#86B8FF');
    choice(c, 'viaduct:ramp', 'Plain bridge').pick();
    expect(ramp().viaduct, isNull);
    // How far it runs beside the highway first.
    expect(ramp().slip!.beside, 0);
    row<NumberRow>(c, 'streetSlipBeside:ramp').onChanged(18);
    expect(ramp().slip!.beside, 18);
    final again =
        ((glbJson(exportRoomGlb(c.design))['extras']! as Map)['roads'] as List)
            .cast<Map>()
            .firstWhere((x) => x['id'] == 'ramp');
    expect((again['slip'] as Map)['beside'], 18);
    choice(c, 'streetSlip:ramp', 'From its own start').pick();
    expect(ramp().slip, isNull);
  });

  test('roundabout, guardrails, lamps along it, a paved lot', () {
    final c = RoomController(_area);
    row<ActionRow>(c, 'addRoundabout').run(_NoContext());
    final ring = c.design.streets.last;
    expect(ring.byPieces, isTrue);
    expect((ring.forward, ring.backward), (1, 0));
    expect(streetNetOf(c.design).loop(1), isTrue);
    choice(c, 'streetRails:street1', 'Both sides').pick();
    expect(c.design.streets.first.rails, StreetRails.both);
    // A gap in its rails, moved, on one side, exported, closed again.
    row<ActionRow>(c, 'railGapAdd:street1').run(_NoContext());
    row<NumberRow>(c, 'railGapFrom:street1:0').onChanged(10);
    row<NumberRow>(c, 'railGapLong:street1:0').onChanged(12);
    choice(c, 'railGapSide:street1:0', 'Left side').pick();
    expect(c.design.streets.first.railGaps, const [
      RailGap(10, 22, StreetRails.left),
    ]);
    final gapped = glbJson(exportRoomGlb(c.design))['extras']! as Map;
    final sides = [
      for (final r in ((gapped['railRuns'] as Map)['runs'] as List).cast<Map>())
        if (r['street'] == 'street1') r['side'],
    ];
    expect(sides.where((s) => s == 'left').length, greaterThan(1));
    row<ActionRow>(c, 'railGapClose:street1:0').run(_NoContext());
    expect(c.design.streets.first.railGaps, isEmpty);
    row<ActionRow>(c, 'streetLine:street1:sfLampTall').run(_NoContext());
    final lamps = c.design.objects.where((o) => o.type == 'sfLampTall');
    expect(lamps, isNotEmpty);
    expect(lamps.every((o) => o.flag('on')), isTrue);
    final j = glbJson(exportRoomGlb(c.design));
    final roads = ((j['extras']! as Map)['roads'] as List).cast<Map>();
    final s1 = roads.firstWhere((x) => x['id'] == 'street1');
    expect(s1['rails'] as List, hasLength(2));
    expect(roads.firstWhere((x) => x['id'] == ring.id)['loop'], isTrue);
    // A building's lot paved, on the Buildings page.
    final bp = roomCategories.firstWhere((x) => x.id == 'buildings');
    List<PageRow> brows() =>
        bp.rows(RoomCtx(c, onHold: (_) {}, rooms: const []));
    final add = brows().firstWhere((r) => r.id == 'addBuilding') as ChoiceRow;
    add.choices.first.pick();
    (brows().firstWhere((r) => r.id == 'buildingPaving') as NumberRow)
        .onChanged(3);
    expect(c.design.buildings.single.paving, 3);
    (brows().firstWhere((r) => r.id == 'buildingPavingFront') as SwitchRow)
        .onChanged(true);
    expect(c.design.buildings.single.pavingFront, isTrue);
    final b = (glbJson(exportRoomGlb(c.design))['extras']! as Map);
    final saved = ((b['design'] as Map)['buildings'] as List).single as Map;
    expect((saved['paving'], saved['pavingFront']), (3, true));
  });

  test('after rain: wet streets and puddles, in the .glb', () {
    final c = RoomController(_area);
    choice(c, 'wet', 'Wet, puddles').pick();
    expect(c.design.wet, 1);
    expect(c.design.rainy, isTrue);
    final j = glbJson(exportRoomGlb(c.design));
    final weather = (j['extras'] as Map)['weather'] as Map;
    expect(weather['wet'], 1);
    expect((weather['wetMaterials'] as Map), isNotEmpty);
    choice(c, 'wet', 'Dry').pick();
    expect(c.design.wet, 0);
    // Under snow it is not offered.
    choice(c, 'snow', 'Snowy').pick();
    expect(rows(c).any((r) => r.id == 'wet'), isFalse);
  });

  test('time of day: the sky, light and lamps; every time exported', () {
    final c = RoomController(_area);
    choice(c, 'time', 'Dusk').pick();
    expect(c.design.time, DayTime.dusk);
    expect(c.design.sky, DayTime.dusk.sky);
    final j = glbJson(exportRoomGlb(c.design));
    expect(((j['extras'] as Map)['timeOfDay'] as Map)['now'], 'dusk');
    expect(roomTimesJob((c.design.toJson(), 0)).keys, hasLength(3));
    // A sky picked by hand: no time any more.
    choice(c, 'sky', 'Clear day').pick();
    expect(c.design.time, isNull);
  });
}

class _NoContext extends Fake implements BuildContext {}
