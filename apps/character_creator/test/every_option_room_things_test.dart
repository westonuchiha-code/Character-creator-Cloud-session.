// Every option of the Room Creator's Objects, Place and Logic pages
// reaches the files a game loads: every object, saved item and wrecked
// car put down, every colourway, state and look of every object, the
// links, contents and texts. Each is chosen on its own, exported, and
// the files compared with those of the row's other choices.
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'every_option_common.dart' show glbHead;
import 'every_option_rooms.dart';

const _state = 'extras.logic: its state';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final things = RoomOptions(
    (p) => const {'objects', 'place', 'logic'}.contains(p),
    thingBases(),
    more: [for (final t in roomObjects) ?alone(t.id)],
    looks: {
      // (Which objects Add shows; each says its own.)
      'objectStyle': (
        'picks which are listed; each node says its style',
        // (The empty room it is first picked in has nothing to say it.)
        (_) =>
            '${glbHead(roomFiles(thingBases()[1].d.toJson())['.glb']!)['nodes']}'
                .contains('style: cartoon'),
      ),
      // (Which thing the rows below it are about.)
      'logic:pick': (
        'picks a thing; each is a node of its own',
        (f) => '${f['nodes']}'.contains('obj_'),
      ),
    },
    // What only a game reads (EXPORTS.md, "Room: `<name>.glb`" and "Room
    // object states").
    data: {
      'link': 'the thing: extras.logic.links',
      'act:*': 'the thing: extras.logic.links, their actions',
      'unlink:*': 'the thing: extras.logic.links',
      'put': 'the thing: extras.logic.contents',
      'putTyped': 'the thing: extras.logic.contents',
      'count:*': 'the thing: extras.logic.contents, their counts',
      'out:*': 'the thing: extras.logic.contents',
      'text': 'the thing: extras.logic.text',
      // States that look the same, in the file as in the creator: which
      // one it is, is in the thing's extras.
      'state = Off': _state,
      'state = Broken': _state,
      'state = Closed': _state,
      'state = Locked': _state,
      'state = Open': _state,
      'state = Empty': _state,
      for (final t in ['tv', 'skCrt'])
        for (final s in ['On', 'Static']) 'state [$t] = $s': _state,
      // (No part of it moves and none lights up.)
      for (final t in [
        ...['lgButton', 'lgLever', 'rdCar', ...stillBoxes],
        for (final c in ['Cream', 'Mint', 'Mustard', 'Pink']) 'rdKart$c',
      ])
        'state [$t]': _state,
      for (final t in drivenByGame)
        // (These are drawn anew: what is lit or not, a wall whole or not.)
        if (!const {
          'dwCrystalSwitch', 'dwCrackedWall', 'dwFlameJet', 'dwWarpPlate', //
          'dwTorch', 'dwBrazier',
        }.contains(t))
          'state [$t]': _state,
      // (Colourways that come out the same on this piece.)
      for (final t in ['cbBarrier', 'cbBarrierBoard'])
        for (final w in ['Original', 'Orange and white'])
          'colourway [$t] = $w': 'extras.colourway: it is made orange',
      for (final w in ['Mint', 'Bubblegum'])
        'colourway [fcPicketPost] = $w pickets, white posts':
            'extras.colourway: a post alone is white in both',
    },
  );
  for (var p = 0; p < things.pages.length; p++) {
    test(
      things.pages[p],
      () => things.check(p),
      timeout: const Timeout(Duration(minutes: 15)),
    );
  }
  test('no rule is out of date', () => expect(things.staleRules, isEmpty));
  tearDownAll(things.close);
}
