import 'dart:io';

import 'package:app_shell/app_shell.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/items/item_controller.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_creator/src/monsters/monster_controller.dart';
import 'package:character_creator/src/rides/ride_controller.dart';
import 'package:character_creator/src/rooms/room_controller.dart';
import 'package:character_creator/src/saved_library.dart';
import 'package:character_creator/src/vehicles/vehicle_controller.dart';
import 'package:character_creator/src/weapons/weapon_controller.dart';
import 'package:character_kit/facet.dart' show junoDesign;
import 'package:flutter_test/flutter_test.dart';

/// Nothing in a saves file is ever lost by the app reading it: what it
/// can't read stays in the file, and a save made while the file is still
/// being read adds to it.
void main() {
  late Directory dir;
  late AppStorage storage;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('creator_keep');
    storage = AppStorage(dir);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  final libraries = <String, SavedLibrary<Object> Function(AppStorage)>{
    'characters': CharacterLibrary.new,
    'rides': RideLibrary.new,
    'weapons': WeaponLibrary.new,
    'items': ItemLibrary.new,
    'vehicles': VehicleLibrary.new,
    'cars': CarLibrary.new,
    'monsters': MonsterLibrary.new,
    'rooms': RoomLibrary.new,
  };
  final starts = <String, Object>{
    'characters': junoDesign,
    'rides': RideController().design,
    'weapons': WeaponController().design,
    'items': ItemController().design,
    'vehicles': VehicleController().design,
    'cars': CarController().design,
    'monsters': MonsterController().design,
    'rooms': RoomController().design,
  };

  Future<List<Object?>> saved(String key) async =>
      ((await storage.readJson('$key.json'))! as Map)[key] as List;

  for (final key in libraries.keys) {
    test('$key: entries it cannot read stay in the file', () async {
      final make = libraries[key]!;
      final good = make(storage).encode(starts[key]!);
      final odd = <Object?>[
        {...good, 'name': 7, 'id': 'broken1'},
        {'kind': 'from a later version', 'version': 99, 'id': 'later1'},
      ];
      await storage.writeJson('$key.json', {
        'version': 1,
        key: [
          {...good, 'id': 'one'},
          ...odd,
          {...good, 'id': 'two'},
        ],
      });
      final lib = make(storage);
      await lib.load();
      expect(lib.loaded, isTrue);
      final ids = lib.items.map(lib.idOf).toList();
      expect(ids, containsAll(['one', 'two']));
      await lib.save(starts[key]!);
      await lib.delete(lib.items.firstWhere((d) => lib.idOf(d) == 'one'));
      final after = [for (final e in await saved(key)) (e! as Map)['id']];
      expect(after, containsAll(['two', 'broken1', 'later1']));
      expect(after, isNot(contains('one')));
    });

    test('$key: a save made before the file is read adds to it', () async {
      final make = libraries[key]!;
      final first = make(storage);
      await first.save(starts[key]!);
      final again = make(storage);
      final reading = again.load();
      await again.save(starts[key]!);
      await reading;
      expect(again.items.length, 2);
      expect((await saved(key)).length, 2);
      // Never asked to read it at all: the same.
      final third = make(storage);
      await third.save(starts[key]!);
      expect((await saved(key)).length, 3);
    });
  }

  test('saves made at once all land', () async {
    final lib = WeaponLibrary(storage);
    await lib.load();
    await Future.wait([
      for (var i = 0; i < 12; i++)
        lib.save(startWeapon.copyWith(name: 'W$i'), thumb: [i]),
    ]);
    expect((await saved('weapons')).length, 12);
  });
}
