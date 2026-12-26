// The Room Creator's Battle page: setting up a battle, the number of
// spots, moving a spot with the cursor, the battle camera (framed, from
// a view, framed again), the backdrop, the page's rows, and the camera
// looking through the battle camera.
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/rooms/room_stage.dart';
import 'package:character_creator/src/rooms/room_tabs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _field = RoomDesign(
  name: 'Field',
  width: 40,
  depth: 30,
  floor: 'grass',
  outdoor: true,
);

void main() {
  test('set up, more and fewer spots, take it away', () {
    final c = RoomController(_field);
    expect(c.battleCamera, isNull);
    c.setUpBattle();
    expect(c.design.battle!.party, hasLength(4));
    expect(c.design.battle!.enemies, hasLength(3));
    c.setSpots(6, party: false);
    expect(c.design.battle!.enemies, hasLength(6));
    c.setSpots(9, party: true);
    expect(c.design.battle!.party, hasLength(RoomBattle.maxParty));
    c.setSpots(1, party: true);
    expect(c.design.battle!.party, hasLength(1));
    c.dropBattle();
    expect(c.design.battle, isNull);
    c.undo();
    expect(c.design.battle, isNotNull);
  });

  test('set up among things and buildings: nothing on a spot, and the '
      'page warns of what is put there', () {
    for (final d in roomSamples) {
      final c = RoomController(d)..setUpBattle();
      expect(c.blockedSpots, 0, reason: d.name);
    }
    final c = RoomController(_field)..setUpBattle();
    final d = c.design;
    c.set(d.copyWith(buildings: [BuildingType.house.make('b1', 20, 14)]));
    expect(c.design.buildings, hasLength(1));
    expect(c.blockedSpots, greaterThan(0));
  });

  test('a spot is picked up and put down with the cursor', () {
    final c = RoomController(_field)..setUpBattle();
    final s = c.design.battle!.party[0];
    // (The cursor on the spot's cell.)
    c
      ..cursorX = ((s.x + c.design.widthM / 2) / RoomDesign.cell).floor()
      ..cursorZ = ((s.z + c.design.depthM / 2) / RoomDesign.cell).floor();
    expect(c.spotHere, (true, 0));
    expect(c.spotAction(), isTrue);
    expect(c.heldSpot, (true, 0));
    c
      ..cursorX = 4
      ..cursorZ = 26;
    expect(c.spotAction(), isTrue);
    expect(c.heldSpot, isNull);
    final (x, z) = c.design.cellCentre(4, 26);
    expect(c.design.battle!.party[0], BattleSpot(x, z));
    // (Nothing there: refused; onto another spot: refused.)
    c
      ..cursorX = 20
      ..cursorZ = 2;
    expect(c.spotAction(), isFalse);
    expect(c.problem, 'No spot here');
    final e = c.design.battle!.enemies[0];
    c
      ..cursorX = 4
      ..cursorZ = 26
      ..spotAction()
      ..cursorX = ((e.x + c.design.widthM / 2) / RoomDesign.cell).floor()
      ..cursorZ = ((e.z + c.design.depthM / 2) / RoomDesign.cell).floor();
    expect(c.spotAction(), isFalse);
    expect(c.problem, 'Another spot is there');
  });

  test('the battle camera: framed, from a view, framed again', () {
    final c = RoomController(_field)..setUpBattle();
    final framed = c.battleCamera!;
    expect(c.design.battle!.camera, isNull);
    c.battleCameraFrom((0, 6, 14), (0, -0.5, -0.866), 50);
    final set = c.design.battle!.camera!;
    expect(set.position, (0.0, 6.0, 14.0));
    expect(set.fov, 50);
    // (It looks at the ground ahead.)
    expect(set.aim.$2, closeTo(0.8, 0.05));
    expect(c.battleCamera, set);
    c.setBattleCamera(null);
    expect(c.battleCamera, framed);
    c.setBackdrop(BattleBackdrop.treeline);
    expect(c.design.battle!.backdrop, BattleBackdrop.treeline);
  });

  test('the Battle page: set one up, then its rows', () {
    final page = roomCategories.firstWhere((x) => x.id == 'battle');
    final c = RoomController(_field);
    List<String> ids() => [
      for (final r in page.rows(
        RoomCtx(
          c,
          onHold: (_) {},
          onSpots: () {},
          onBattleView: () {},
          onBattleCameraHere: () {},
        ),
      ))
        if (r.selectable) r.id,
    ];
    expect(ids(), ['setUpBattle']);
    c.setUpBattle();
    expect(ids(), [
      'moveSpots',
      'partySpots',
      'enemySpots',
      'battleView',
      'battleCameraHere',
      'battleFramed',
      'backdrop',
      'dropBattle',
    ]);
    // (Indoors: no backdrop.)
    final r = RoomController(const RoomDesign(name: 'Hall', width: 20))
      ..setUpBattle();
    expect([
      for (final row in page.rows(RoomCtx(r, onHold: (_) {})))
        if (row.selectable) row.id,
    ], isNot(contains('backdrop')));
  });

  test('the camera looks through the battle camera until it is moved', () {
    final c = RoomController(_field)..setUpBattle();
    final cam = RoomCam()..battlePose = () => c.battleCamera;
    cam.go('battle');
    expect(cam.battleView, isTrue);
    final b = c.battleCamera!;
    final seen = cam.camera;
    expect(seen.position.x, b.position.$1);
    expect(seen.position.z, b.position.$3);
    expect(seen.fov, b.fov);
    cam.drag(10, 0);
    expect(cam.battleView, isFalse);
    // (No battle: the corner shot.)
    final none = RoomCam()..battlePose = () => null;
    none.go('battle');
    expect(none.battleView, isFalse);
    expect(none.shot, 'corner');
  });
}
