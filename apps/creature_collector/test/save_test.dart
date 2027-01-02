import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:app_shell/app_shell.dart' show AppStorage;
import 'package:creature_collector/src/battle/battle.dart';
import 'package:creature_collector/src/battle/monsters.dart';
import 'package:creature_collector/src/battle/moves.dart';
import 'package:creature_collector/src/game/input.dart';
import 'package:creature_collector/src/game/save_file.dart';
import 'package:creature_collector/src/scene/world_view.dart' show placeFiles;
import 'package:creature_collector/src/world/boxes.dart';
import 'package:creature_collector/src/world/clock.dart';
import 'package:creature_collector/src/world/place.dart';
import 'package:creature_collector/src/world/warden.dart';
import 'package:creature_collector/src/world/world.dart';
import 'package:creature_collector/src/world/words.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/files.dart';
import 'support/player.dart';
import 'support/stand_in.dart';

void main() {
  late Map<String, Place> places;
  late Directory dir;
  late SaveFile file;
  var now = DateTime(2030, 5, 1, 7, 10);

  setUpAll(() async {
    if (!haveExports) return;
    places = {
      for (final id in placeFiles)
        id: Place.read(id, await exported('$id.glb')),
    };
  });
  setUp(() {
    dir = Directory.systemTemp.createTempSync('creature_save_test');
    file = SaveFile(AppStorage(dir));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  World fresh() => World(places, clock: GameClock(now: () => now))
    ..people.add(standIn())
    ..keeps = file.write;

  /// One press, and on until something is asked or nothing goes on.
  Future<void> press(World w, Wish wish) async {
    w.advance(1 / 30, wish);
    for (var i = 0; i < 300; i++) {
      if (!w.acting && (w.box is! Saying || (w.box! as Saying).whole)) break;
      await Future<void>.delayed(const Duration(milliseconds: 1));
      w.advance(1 / 30, const Wish());
    }
    expect(w.acting, false);
  }

  Future<void> pick(World w, String word) async {
    final b = w.box! as Choosing;
    b.chosen = b.choices.indexOf(word);
    expect(b.chosen, isNot(-1), reason: '$word in ${b.choices}');
    await press(w, const Wish(use: true));
  }

  Future<void> save(World w) async {
    await press(w, const Wish(menu: true));
    await pick(w, World.saves);
    await pick(w, 'Yes');
  }

  /// Everything there is, but the time (it runs on while you save).
  String all(World w) => jsonEncode({...w.toKeep(), 'played': 0});

  /// Saved, closed, opened again: the game as it then is.
  Future<World> reopened(World w) async {
    for (var i = 0; w.black > 0 && i < 60; i++) {
      w.advance(1 / 30, const Wish());
    }
    final before = all(w);
    await save(w);
    expect((w.box! as Saying).pages, [
      gameSaved.single.replaceAll('{you}', w.story.you),
    ]);
    final read = await file.read(places.keys);
    expect(read.broken, false);
    final n = fresh()..open(read.saved);
    expect((n.black, n.box is Choosing), (1, true));
    await pick(n, 'Continue');
    expect(n.box, isNull);
    expect(all(n), before);
    expect(n.ringing != null, w.ringing != null);
    expect(n.follower?.kind, w.team.mine.firstOrNull?.kindId);
    expect(n.rivalsOwn?.kind, w.rivalsOwn?.kind);
    for (var i = 0; i < 30; i++) {
      n.advance(1 / 30, const Wish());
    }
    // Nothing has happened to you by it.
    expect((n.black, n.box, n.acting, n.fight), (0, null, false, null));
    expect(all(n), before);
    return n;
  }

  void run(World w, List<Do> todo) {
    final p = Player(w, todo);
    var was = const Asked();
    while (!p.done && w.fight == null) {
      now = now.add(const Duration(milliseconds: 33));
      final a = p.play(1 / 30);
      w.advance(
        1 / 30,
        Wish(
          x: a.x,
          z: a.z,
          run: a.back,
          use: a.use && !was.use,
          up: a.z < -0.5 && was.z >= -0.5,
          down: a.z > 0.5 && was.z <= 0.5,
          left: a.x < -0.5 && was.x >= -0.5,
          right: a.x > 0.5 && was.x <= 0.5,
        ),
      );
      was = a;
    }
  }

  test(
    'saved, closed and opened at every step, the story goes on as it was',
    () async {
      for (final (n, mine) in partners.indexed) {
        var w = fresh()..begin();
        Future<void> step(List<Do> todo) async {
          run(w, todo);
          w = await reopened(w);
        }

        await step([
          Read(), Pick('My own'), Spell('Nico'), Read(), Pick('Dex'), //
          Read(), Rest(1),
        ]);
        expect((w.story.you, w.story.rival), ('Nico', 'Dex'));
        await step([
          Go(-0.4, -2.3), Go(0.7, -2.5), LookAt('clock'), Read(), //
          SetTo(8, 5), Pick('Yes'), Read(),
        ]);
        expect(w.clock.time.hour, 8);
        // Down the stairs, the phone ringing; and in the doorway it keeps
        // you from.
        await step([Go(-0.6, -1.5), Go(-1.6, 2.4), Go(-0.7, 2.5), Rest(1)]);
        expect(w.ringing, isNotNull);
        await step([
          Go(0.2, -3), Go(-0.8, -1.6), Go(-0.5, 2), Go(-0.5, 3.6), Read(), //
        ]);
        await step([
          Go(-0.5, 2), Go(-0.8, -1.6), Go(0.2, -3), Go(0.6, -2.8), //
          LookAt('phone'), Read(), Rest(1),
        ]);
        expect((w.ringing, w.story.momCalled), (null, true));
        await step([
          Go(0.2, -3), Go(-0.8, -1.6), Go(-0.5, 2), Go(-0.5, 3.6), Rest(1), //
        ]);
        expect(w.place.id, 'town');
        await step([Go(-23, 18.9), Go(-23, 14.5), Go(-12, 13)]);
        w.goTo('lab_inside', 'start_0');
        await step([Go(1, 1.4), Go(1, -1.9)]);
        await step([TalkTo('professor'), Read()]);
        expect(w.story.offered, true);
        await step([
          Go(1, 1.4), Go((n - 1) * 2.0, 1.2), //
          LookAt('partner_${n + 1}'), Read(), Pick('Yes'), Read(), //
          Pick('No'), Read(),
        ]);
        expect((w.story.partner, w.story.rivals), (mine, beats(mine)));
        // Your rival stops you, and it is fought out.
        run(w, [Go(0, 1.6), Go(0, 3), Read()]);
        for (var i = 0; i < 60 && w.fight == null; i++) {
          w.advance(1 / 30, const Wish());
        }
        final f = w.fight!;
        final b = Battle(f.mine, f.theirs, team: w.team.mine, seed: n);
        while (!b.over) {
          b.turn(b.usable(Side.mine).first);
        }
        w.fought(b);
        await step([Read()]);
        expect((w.story.won, w.rivalsOwn), (b.won == Side.mine, null));
        await step([Go(0, 1.6), Go(0, 4), Rest(1)]);
        expect(w.place.id, 'town');
      }
    },
    skip: haveExports ? false : noExports,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('all you have and all it has been through', () async {
    var w = fresh()
      ..story.you = 'Nico'
      ..story.momCalled = true
      ..story.clockSet = true
      ..story.potionFound = true
      ..goTo('lab_inside', 'start_0')
      ..picked('waterCrab')
      ..story.won = false
      ..story.journal = true
      ..journal.saw('thornyGiant');
    final m = w.team.mine.single;
    // (Fought for: grown, a move learnt for another, worn and ill.)
    for (var i = 0; i < 12; i++) {
      m.learn(400, kinds['fireCat']!);
      while (m.rise()) {
        for (final id in m.news) {
          m.take(id, m.moveIds.length < Monster.movesMost ? null : 0);
        }
      }
    }
    m
      ..left[0] = 1
      ..hp = 3
      ..status = Status.poisoned;
    for (var i = 0; i < 8; i++) {
      w.team.add(
        Monster(kinds.keys.elementAt(i % kinds.length), 3 + i, born: i * 4099)
          ..called = i.isEven ? 'Soot' : null
          ..hp = i,
      );
    }
    w.team
      ..money = 1234
      ..put('potion', 99)
      ..put('ball', 7);
    (w.people.last as Warden)
      ..beaten = true
      ..x = -3
      ..z = -11;
    w.goTo('town', 'home_door_out');
    run(w, [Go(-23, 18.9), Go(-23, 14)]);
    w = await reopened(w);
    expect(w.team.storage, hasLength(3));
    expect(w.story.journal, true);
    expect(w.journal.seen, {'waterCrab', 'thornyGiant'});
    expect(w.journal.caught, {'waterCrab'});
    expect((w.people.last as Warden).beaten, true);
    // Each number, not only as it is written.
    final n = w.team.mine.first;
    expect(
      (
        n.level,
        n.maxHp,
        n.attack,
        n.hp,
        n.status,
        n.learnt,
        n.moveIds,
        n.left,
      ).toString(),
      (
        m.level,
        m.maxHp,
        m.attack,
        m.hp,
        m.status,
        m.learnt,
        m.moveIds,
        m.left,
      ).toString(),
    );
    // And it is no other's: what happens now does not touch the old one.
    n.rest();
    expect(m.hp, 3);
  }, skip: haveExports ? false : noExports);

  World some(String name) => fresh()
    ..story.you = name
    ..black = 0;

  test('whatever happens to the file, a save is left', () async {
    final w = some('Nico');
    for (var i = 0; w.black > 0 && i < 60; i++) {
      w.advance(1 / 30, const Wish());
    }
    await save(w);
    w
      ..box = null
      ..team.money = 1;
    await save(w);
    final f = file.storage.file(SaveFile.name);
    final whole = f.readAsBytesSync(), rnd = math.Random(3);
    Future<int?> money() async =>
        (await file.read(places.keys)).saved?.team.money;
    expect(await money(), 1);
    // Cut off anywhere while the new one is written: the last one stands.
    for (var i = 0; i < 40; i++) {
      File('${f.path}.tmp')
          .writeAsBytesSync(whole.sublist(0, rnd.nextInt(whole.length)));
      expect(await money(), 1);
    }
    // The file itself cut short or gone: the one before it.
    for (var i = 0; i < 40; i++) {
      f.writeAsBytesSync(whole.sublist(0, rnd.nextInt(whole.length)));
      expect(await money(), 3000);
    }
    f.deleteSync();
    expect(await money(), 3000);
    // All of them: it says so, and is not written over unasked.
    for (final n in ['', '.bak', '.tmp']) {
      File('${f.path}$n').writeAsStringSync('{"version":1}');
    }
    final (:saved, :broken) = await file.read(places.keys);
    expect((saved, broken), (null, true));
  }, skip: haveExports ? false : noExports);

  test('another game is not written over without being asked', () async {
    final w = some('Nico')..black = 0;
    await save(w);
    final n = fresh()..open((await file.read(places.keys)).saved);
    await pick(n, 'New game');
    run(n, [Read(), Pick('Max'), Read(), Pick('Vince'), Read(), Rest(1)]);
    // Till it is saved the old one is there.
    expect((await file.read(places.keys)).saved!.story.you, 'Nico');
    await save(n);
    await pick(n, 'No');
    expect(n.box, isNull);
    expect((await file.read(places.keys)).saved!.story.you, 'Nico');
    await save(n);
    await pick(n, 'Yes');
    expect((await file.read(places.keys)).saved!.story.you, 'Max');
    // Asked once, not again.
    n.box = null;
    await save(n);
    expect(n.box, isA<Saying>());
  }, skip: haveExports ? false : noExports);

  test('it says so when it could not be saved', () async {
    final w = some('Nico')
      ..keeps = (_) async => throw const FileSystemException();
    await save(w);
    expect((w.box! as Saying).pages, notSaved);
  }, skip: haveExports ? false : noExports);

  test('the menu opens only when you are free, and closes again', () async {
    final w = some('Nico')..black = 0;
    await press(w, const Wish(menu: true));
    expect((w.box! as Choosing).choices, contains(World.saves));
    await press(w, const Wish(menu: true));
    expect(w.box, isNull);
    await press(w, const Wish(menu: true));
    await press(w, const Wish(back: true));
    expect(w.box, isNull);
    await press(w, const Wish(menu: true));
    await pick(w, World.closes);
    expect(w.box, isNull);
    w.say(['Something.']);
    await press(w, const Wish(menu: true));
    expect(w.box, isA<Saying>());
  }, skip: haveExports ? false : noExports);
}
