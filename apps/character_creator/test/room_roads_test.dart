// The Room Creator's street rows for the road system (master list 10j2,
// step 1): a road type in one go, lanes each way, lane width, median,
// traffic side, speed class; laying a street in pieces (straights and
// curves, lanes changing by a piece's end) and back through points; all
// of it in the .glb's road data. Step 2: a piece's climb and a bridge
// under it; a street made a slip road (off- or on-ramp) of another.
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
    choice(c, 'streetSlip:ramp', 'From its own start').pick();
    expect(ramp().slip, isNull);
  });
}

class _NoContext extends Fake implements BuildContext {}
