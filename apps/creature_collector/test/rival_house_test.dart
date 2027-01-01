// Your rival's house: in at the door, the sister at the table, up to the
// bedroom and out again.
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Session s;
  setUpAll(() async {
    if (!haveExports) return;
    s = Session(await WorldView.load(exported))
      ..shape(const Size(412, 612), () => const []);
    s.world.story
      ..clockSet = true
      ..momCalled = true
      ..you = 'Nico'
      ..rival = 'Dex';
  });
  void run(List<Do> what) {
    final p = Player(s.world, what);
    for (var i = 0; !p.done; i++) {
      expect(i, lessThan(60 * 60), reason: '${s.world.you.x} ${s.world.you.z}');
      s.advance(1 / 60, asPushed(p.play(1 / 60), s));
    }
  }

  test('in, a word with the sister, upstairs, down and out', () {
    final w = s.world..goTo('town', 'rival_door_out');
    final door = w.place.spot('rival_door')!;
    run([Go(door.x, door.z), Rest(1.5)]);
    expect(w.place.id, 'rival_house');
    final she = w.people.firstWhere((p) => p.id == 'rival_sister');
    // To the table's front, over it from her.
    run([Go(she.x, she.z + 1.55), LookAt('table')]);
    final (x, z, facing) = (she.x, she.z, she.facing);
    expect((w.box! as Saying).pages, [
      for (final l in sisterBefore)
        l.replaceAll('{rival}', 'Dex').replaceAll('{you}', w.story.you),
    ]);
    run([Rest(1), Read()]);
    expect((she.x, she.z, she.facing), (x, z, facing));
    final up = w.place.spots.firstWhere((s) => s.to == "Your rival's bedroom");
    expect(w.places.values.map((p) => p.called), contains(up.to));
    w.goTo('rival_house', 'start_0');
    run([Go(up.x, up.z), Rest(1.5)]);
    expect(w.place.id, 'rival_bedroom');
    final down = w.place.spots.firstWhere((s) => s.to != null);
    run([Go(down.x, down.z), Rest(1.5)]);
    expect(w.place.id, 'rival_house');
    // The clock on the wall keeps the time; it is not yours to set.
    w.goTo('rival_house', 'start_0');
    run([Go(-0.5, -2.8), LookAt('clock')]);
    expect((w.box! as Saying).pages, ["It's ${w.clock.said}."]);
    run([Read()]);
    expect(w.box, null);
    w.goTo('rival_house', 'start_1');
    final out = w.place.spots.firstWhere((s) => s.to == 'First town');
    run([Go(out.x, out.z), Rest(1.5)]);
    expect(w.place.id, 'town');
  }, skip: haveExports ? false : noExports);
}
