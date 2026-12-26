// The racing test drive, step 1: writes what a small racing game needs
// into OUT with the app's own export code (the game pack, the Game UI
// screen's export): every car body, two drivers, the track circuit at
// each time of day, a road network, a street with an auto shop, a garage
// with a lift, a racing HUD style. No effect is picked: the pack brings
// those its cars name. Step 2 (race_play_test.dart) loads it back.
//
//   cd apps/character_creator && flutter test
//     tool/test_drive/race_pack_test.dart --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart';
import 'package:car_kit/car_kit.dart';
import 'package:character_creator/src/cars/car_controller.dart';
import 'package:character_creator/src/game_pack/game_pack.dart';
import 'package:character_creator/src/library.dart';
import 'package:character_kit/facet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_ui_kit/game_ui_kit.dart' show allUiPieces, exportPiece;
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/race_drive');

RoomDesign _sample(String name) => RoomDesign.fromJson(
  (jsonDecode(
    File('../../packages/room_kit/samples/$name.room.json').readAsStringSync(),
  ) as Map).cast<String, Object?>(),
)!;

/// A street with an auto shop on it, its bays open.
RoomDesign _shopStreet() {
  final base = RoomDesign(
    name: 'Auto shop street',
    width: 64,
    depth: 44,
    floor: 'phGrass',
    outdoor: true,
    time: DayTime.day,
    streets: const [
      RoomStreet(id: 'main', points: [(0, 36), (63, 36)], width: 7),
    ],
    buildings: [
      BuildingType.autoShop
          .make('shop', 16, 4)
          .copyWith(shutter: ShutterState.open),
    ],
  );
  return repairRoom(base.copyWith(terrain: () => RoomTerrain.flat(base)));
}

/// A garage with the lift in the middle.
RoomDesign _garage() {
  var d = const RoomDesign(
    name: 'Race garage',
    width: 24,
    depth: 20,
    height: 3.9,
    floor: 'concrete',
    walls: 'brick',
    ceiling: 'concrete',
  );
  for (final (type, x, z) in [
    ('gtLift', 8, 8),
    ('gtOilDrain', 16, 10),
    ('gtBench', 1, 0),
    ('gtChest', 6, 0),
  ]) {
    final (next, problem) = placeObject(d, type, x, z, 0, id: 'g_$type');
    if (next == null) throw StateError('$type: $problem');
    d = next;
  }
  return d;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the racing pack', () async {
    final out = Directory(_out)..createSync(recursive: true);
    PackSource src(String kind, String name, List<int> b) =>
        (name: name, kind: kind, design: Uint8List.fromList(b));
    PackSource room(RoomDesign d) =>
        src('room', d.name, utf8.encode(jsonEncode(d.toJson())));
    final r = await writeGamePack(
      IoLockerFs(out),
      parent: '',
      name: 'Race',
      look: FacetLook.ps1,
      things: [
        for (final d in CarKit.presets) src('car', d.name, carBytes(d)),
        for (final d in [junoDesign, keiDesign])
          src('character', d.name, characterBytes(d)),
        room(_sample('track_kit_circuit').copyWith(time: () => DayTime.day)),
        room(_sample('road_network')),
        room(_shopStreet()),
        room(_garage()),
      ],
      onProgress: (d, of) {
        // ignore: avoid_print
        print('${DateTime.now().toIso8601String()} $d of $of');
      },
    );
    expect(r.failed, isEmpty);
    // The Game UI screen's "Export all": the racing HUD of two styles.
    for (final p in allUiPieces()) {
      if (p.id.startsWith('dash_') || p.id.startsWith('neon_')) {
        exportPiece(p, '$_out/Game UI');
      }
    }
    File('$_out/pack_at.txt').writeAsStringSync('${out.path}/${r.folder}');
  }, timeout: const Timeout(Duration(minutes: 60)));
}
