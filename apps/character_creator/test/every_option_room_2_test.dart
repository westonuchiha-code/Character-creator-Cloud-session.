// Every option of the Room Creator's pages that shape a place (all but
// Room, Objects, Platforms, Place and Logic, which have tests of their own; a new
// page is checked here) reaches the files a game loads.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart' show MarkKind;

import 'every_option_rooms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rooms = RoomOptions(
    (p) =>
        !const {'room', 'objects', 'platforms', 'place', 'logic'}.contains(p),
    placeBases(),
    more: builtAreas(),
    looks: {
      'building': (
        'picks a building; each is a node of its own',
        (f) => '${f['nodes']}'.contains('building_'),
      ),
      for (final of in ['building', 'wing0'])
        '$of:window': (
          "picks a window; its own choices are in its building's `windows`",
          (f) => '$f'.contains('windows: {looks: '),
        ),
      'lining': (
        'picks a wall along the area; each is a node of its own',
        (f) => '${f['nodes']}'.contains('lining_'),
      ),
      'chosenMark': (
        'picks a spot; each is a node of its own',
        (f) =>
            RegExp('(${MarkKind.values.map((k) => k.name).join('|')})_0')
                .hasMatch('${f['nodes']}'),
      ),
      'battleView': (
        'the camera goes to the battle camera, which is in the file',
        (f) => '${f['nodes']}'.contains('battle_camera'),
      ),
    },
    data: const {
      'buildingRoom:*': 'the door node: extras.room, the room it leads to',
      'markTo': 'the exit node: extras.to, the room it leads to',
      'seaLevelKind':
          'the same sea: "Set" starts at the height it has from the land, and '
          'its Height row moves it',
      'fenceColours:building1 = As made':
          'the same piece: "As made" is its first colourway, "Original"',
      'fenceColours:building1 = Original':
          'the same piece: "As made" is its first colourway, "Original"',
    },
  );
  for (var p = 0; p < rooms.pages.length; p++) {
    test(
      rooms.pages[p],
      () => rooms.check(p),
      timeout: const Timeout(Duration(minutes: 15)),
    );
  }
  test('no rule is out of date', () => expect(rooms.staleRules, isEmpty));
  tearDownAll(rooms.close);
}
