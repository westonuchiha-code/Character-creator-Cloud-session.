import 'dart:convert';
import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/saves.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';

/// Saves are kept by id, not by name: two things with one name never
/// overwrite each other.
void main() {
  late Directory dir;
  late AppStorage storage;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('creator_ids');
    storage = AppStorage(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  final mine = junoDesign.copyWith(name: 'Juno');
  final theirs = CharacterDesign.random(41).copyWith(name: 'Juno');

  test('two characters with one name both survive saving', () async {
    final lib = CharacterLibrary(storage);
    final a = await lib.save(mine, thumb: [1]);
    final b = await lib.save(theirs, thumb: [2]);
    expect(a, isNot(b));
    final again = CharacterLibrary(storage);
    await again.load();
    expect(again.items.map((c) => c.name), ['Juno', 'Juno']);
    expect(again.items.map((c) => c.toJson()), [
      theirs.toJson(),
      mine.toJson(),
    ]);
    expect(again.items.map(again.idOf), [b, a]);
    // A picture each.
    expect(await again.thumb(again.items.first), [2]);
    expect(await again.thumb(again.items.last), [1]);
  });

  test(
    'a new character (Randomise, an Origin) never replaces a save',
    () async {
      final lib = CharacterLibrary(storage);
      await lib.save(mine);
      // Loaded from My characters: the id comes with it...
      final loaded = lib.items.single;
      expect(lib.savedIdOf(loaded), isNotNull);
      // ...but Randomise everything starts a new one (no id), name kept.
      final random = CharacterDesign.random(9).copyWith(name: loaded.name);
      expect(lib.savedIdOf(random), isNull);
      await lib.save(random);
      expect(lib.items.length, 2);
      expect(lib.items.last.toJson(), mine.toJson(), reason: 'the owner kept');
    },
  );

  test('load, edit and save replaces just that one', () async {
    final lib = CharacterLibrary(storage);
    final a = await lib.save(mine);
    final b = await lib.save(theirs);
    final again = CharacterLibrary(storage);
    await again.load();
    final picked = again.items.firstWhere((c) => again.idOf(c) == a);
    final id = again.savedIdOf(picked);
    expect(id, a);
    final edited = picked.copyWith(name: 'Juno prime');
    expect(await again.save(edited, id: id, thumb: [7]), a);
    expect(again.items.length, 2);
    expect(again.items.first.name, 'Juno prime');
    expect(again.idOf(again.items.last), b);
    expect(again.items.last.toJson(), theirs.toJson(), reason: 'untouched');
    // Saved twice from the same unchanged design: still two saves.
    await again.save(again.items.last, id: b);
    expect(again.items.length, 2);
    // Deleted by id: the other one with its name stays.
    await again.delete(again.items.firstWhere((c) => c.name == 'Juno prime'));
    expect(again.items.single.toJson(), theirs.toJson());
    expect(await storage.readBytes('thumb_c_id_$a.png'), isNull);
  });

  test('old saves (no ids) load, get ids and keep them', () async {
    await storage.writeJson('characters.json', {
      'version': 1,
      'characters': [mine.toJson()],
    });
    final oldThumb = savedThumbFile('c', 'Juno');
    await storage.writeBytes(oldThumb, [5, 5]);
    final lib = CharacterLibrary(storage);
    await lib.load();
    final id = lib.idOf(lib.items.single);
    expect(lib.items.single.toJson(), mine.toJson());
    expect(await lib.thumb(lib.items.single), [5, 5], reason: 'moved over');
    expect(await storage.exists(oldThumb), isFalse);
    final file = await storage.readJson('characters.json');
    expect(((file! as Map)['characters'] as List).single['id'], id);
    // The same id next time, and saving it again replaces it.
    final again = CharacterLibrary(storage);
    await again.load();
    expect(again.idOf(again.items.single), id);
    await again.save(again.items.single.copyWith(name: 'Juno 2'), id: id);
    expect(again.items.single.name, 'Juno 2');
    // A new same-named one is still a second save.
    await again.save(mine);
    expect(again.items.map((c) => c.name), ['Juno', 'Juno 2']);
  });

  test('bad or repeated ids in the file get fresh ones', () async {
    await storage.writeJson('characters.json', {
      'version': 1,
      'characters': [
        {...mine.toJson(), 'id': '../x'},
        {...mine.toJson(), 'id': 'abc'},
        {...theirs.toJson(), 'id': 'abc'},
      ],
    });
    final lib = CharacterLibrary(storage);
    await lib.load();
    final ids = lib.items.map(lib.idOf).toList();
    expect(ids.toSet().length, 3);
    expect(ids[1], 'abc');
    expect(jsonEncode(ids), isNot(contains('/')));
  });

  test('weapons with one name both survive too', () async {
    final lib = WeaponLibrary(storage);
    const a = WeaponDesign('longSword', 'sunforge', 'Dawn');
    const b = WeaponDesign('roundShield', 'hornet', 'Dawn');
    await lib.save(a);
    await lib.save(b);
    // (The same design saved new twice: two saves.)
    await lib.save(a);
    final again = WeaponLibrary(storage);
    await again.load();
    expect(again.items, [a, b, a]);
    expect(again.items.map(again.idOf).toSet().length, 3);
  });
}
