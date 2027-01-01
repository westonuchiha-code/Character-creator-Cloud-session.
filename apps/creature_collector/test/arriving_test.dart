// Each place is read as you come to it: what is there when, what is let go,
// and that nobody is missing where you are put down.
import 'dart:convert';
import 'dart:io';

import 'package:creature_collector/src/exports/glb.dart' show Json;
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/session.dart';
import 'package:creature_collector/src/scene/world_view.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';

void main() {
  if (!haveExports) {
    test('arriving', () {}, skip: noExports);
    return;
  }
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the marks are those of the files', () async {
    for (final id in placeFiles) {
      final whole = Place.read(id, await exported('$id.glb'));
      final marks = jsonDecode(
        File('assets/exports/$id.marks.json').readAsStringSync(),
      );
      // (Else tool/export has to write them again: ONLY=marks.)
      expect(marks, jsonDecode(jsonEncode(whole.marks)), reason: id);
      expect(Place.marked(id, marks as Json).marks, whole.marks);
    }
  });

  group('walking', () {
    late Session s;
    late WorldView v;
    World w() => s.world;

    /// Longest black, seconds of the clock on the wall.
    var longest = Duration.zero;
    Future<void> on(double dt, [Asked a = const Asked()]) async {
      s.advance(dt, a);
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }

    /// Goes through the way to [to], as the game does.
    Future<void> through(
      String to,
      void Function() go, [
      Asked Function()? asks,
    ]) async {
      go();
      final t = Stopwatch()..start();
      for (var i = 0; w().place.id != to || w().black > 0; i++) {
        await on(1 / 30, asks?.call() ?? const Asked());
        expect(
          t.elapsed,
          lessThan(const Duration(seconds: 60)),
          reason:
              '$to, in ${w().place.id} ${w().you.x} ${w().you.z} ${w().box} ${w().leads}',
        );
        if (w().black < 1) _whole(v, w());
      }
      if (t.elapsed > longest) longest = t.elapsed;
      // ignore: avoid_print
      print('$to after ${t.elapsedMilliseconds} ms; read: ${v.read.join(' ')}');
    }

    /// Stands still until all that is near has been read.
    Future<void> rest() async {
      for (var i = 0; i < 2000 && (v.busy || i < 5); i++) {
        await on(1 / 30);
      }
      // (And what is left behind is let go.)
      await on(1 / 30);
      await on(1 / 30);
    }

    setUpAll(() async {
      v = await WorldView.open(exported);
      await v.fetch('home_bedroom');
      s = Session(v);
      w()
        ..story.clockSet = true
        ..story.momCalled = true;
      expect(v.read, ['home_bedroom']);
      while (w().black > 0) {
        await on(1 / 30);
      }
    });

    test('every place, and back', () async {
      await rest();
      // Your house and the street before it, before you are there.
      expect(v.read.toSet(), {'home_bedroom', 'home_downstairs', 'town'});
      for (final (to, at) in const [
        ('home_downstairs', 'start_1'), ('town', 'home_door_out'), //
        ('lab_inside', 'start_0'), ('town', 'lab_door_out'),
      ]) {
        await through(to, () => w().goTo(to, at));
        await rest();
      }
      // Away from all doors, only the town itself.
      expect(v.read, contains('town'));
      // The professor runs after you, and brings you in.
      var i = 0;
      await through('lab_inside', () => w().goTo('town', 'exit_0'), () {
        return Asked(use: i++ % 10 == 0);
      });
      while (w().box != null || w().acting) {
        await on(1 / 30, Asked(use: i++ % 10 == 0));
      }
      w()
        ..box = null
        ..picked('fireCat')
        ..story.won = true;
      w().team.first!.hp = 0; // (Nothing wild comes for one who cannot fight.)
      // Up the road: the town is let go once it is well behind.
      await through('road_1', () => w().goTo('town', 'exit_0'));
      await rest();
      w().you
        ..x = w().place.spot('npc_0')!.x
        ..z = 0;
      await rest();
      expect(v.read, ['road_1']);
      await through('town_2', () => w().goTo('road_1', 'exit_1'));
      await rest();
      await through('heal_inside', () => w().goTo('heal_inside', 'start_0'));
      await rest();
      expect(v.read.toSet(), {'heal_inside', 'town_2'});
      // Put down somewhere far off: black until it is there.
      await through('home_downstairs', () {
        w()
          ..black = 1
          ..goTo('home_downstairs', 'start_1');
        expect(w().place.id, 'heal_inside');
      });
      await rest();
      expect(v.read, isNot(contains('town_2')));
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}

/// Everyone who is where you are is seen, and the place too.
void _whole(WorldView v, World w) {
  if (!v.read.contains(w.place.id)) fail('${w.place.id} is not there');
  for (final p in w.people) {
    if (p.place == w.place.id && !v.shows(p.looks)) fail('${p.looks} is not');
  }
}
