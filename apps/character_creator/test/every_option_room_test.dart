// Every option of the Room Creator's Room page reaches the files a game
// loads: each is chosen on its own, exported, and the files compared
// with those of the row's other choices.
import 'package:flutter_test/flutter_test.dart';

import 'every_option_rooms.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rooms = RoomOptions(
    (p) => p == 'room',
    placeBases(),
    looks: {
      'inside': (
        'the camera goes inside; the ceiling is in the file',
        (f) => '${f['nodes']}'.contains('ceiling'),
      ),
    },
    data: const {
      // (Indoor lamps are not baked: a game lights them, and can switch
      // them.)
      'lampBrightness': 'each lamp node: extras.logic.light.power',
      'lampReach': 'each lamp node: extras.logic.light.range',
      // What only a game reads, all in the area's extras (EXPORTS.md,
      // "Room: `<name>.glb`").
      'glow': 'extras.skyFade: the game draws the sky',
      'glowSide': 'extras.skyFade: the game draws the sky',
      'streetDrive:street1': 'extras.roads: the side traffic keeps to',
      'streetSpeed:street1': 'extras.roads: speedClass and speedKmh',
      'pathShortcut:path1': 'extras.shortcuts: its road ends and its way',
      'trackLaps:track1': 'extras.tracks: the laps of a race',
      'arenaStarts:arena1': 'extras.arenas: the start places',
      'arenaWallWay:arena1 = As made':
          'the same wall: "As made" is its first colourway, "Original"',
      'arenaWallWay:arena1 = Original':
          'the same wall: "As made" is its first colourway, "Original"',
      'arenaGateWay:arena1 = As made':
          'the same arch: "As made" is its first colourway, "Original"',
      'arenaGateWay:arena1 = Original':
          'the same arch: "As made" is its first colourway, "Original"',
      'fenceColours:street1 = As made':
          'the same piece: "As made" is its first colourway, "Original"',
      'fenceColours:street1 = Original':
          'the same piece: "As made" is its first colourway, "Original"',
      'closureColours:street1 = As made':
          'the same piece: "As made" is its first colourway, "Original"',
      'closureColours:street1 = Original':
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
