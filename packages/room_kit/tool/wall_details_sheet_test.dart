// A sheet of the walls' details: a lower band, skirtings, cornices, one
// wall different; in both looks. OUT=folder.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const out = String.fromEnvironment('OUT', defaultValue: 'build/walls');

/// An L-shaped room with a door, windows, a poster and a deck.
RoomDesign trimmed(
  WallTrim t, {
  String walls = 'mint',
  String floor = 'oak',
  double height = 3.6,
  bool vaulted = false,
  bool rough = false,
  bool deck = false,
}) => repairRoom(
  RoomDesign(
    name: 'Walls',
    width: 16,
    depth: 12,
    height: height,
    walls: walls,
    floor: floor,
    vaulted: vaulted,
    rough: rough,
    trim: t,
    cut: vaulted
        ? const {}
        : {
            for (var x = 0; x < 4; x++)
              for (var z = 0; z < 5; z++) (x, z),
          },
    openings: [
      RoomOpening.of(
        'w',
        openingStyle(height > 3.4 ? 'tallPointed' : 'round'),
        RoomWall.back,
        10,
      ),
      const RoomOpening(
        id: 'd',
        kind: OpeningKind.door,
        wall: RoomWall.right,
        at: 6,
        width: 2,
      ),
    ],
    decks: [
      if (deck)
        const RoomDeck(
          id: 'k',
          x: 13,
          z: 0,
          width: 3,
          depth: 5,
          height: 1.4,
          rail: 'banister',
          stairs: [RoomStair(id: 's', at: 13, width: 2)],
        ),
    ],
    objects: const [
      PlacedObject(id: 'p', type: 'poster', x: 6, z: 0),
      PlacedObject(id: 's', type: 'sofa', x: 0, z: 9, turn: 1),
    ],
  ),
);

final wallSheet = <(String, RoomDesign, bool)>[
  (
    'band, board, cove',
    trimmed(const WallTrim(band: 'oak', skirting: 'board', cornice: 'cove')),
    true,
  ),
  (
    'one wall, tall, stepped',
    trimmed(
      const WallTrim(
        wall: RoomWall.back,
        wallFinish: 'stripes',
        skirting: 'tall',
        cornice: 'stepped',
        colour: 0xFFF04C98,
      ),
      walls: 'white',
      floor: 'checker',
    ),
    false,
  ),
  (
    'stone, blocks',
    trimmed(
      const WallTrim(
        band: 'dgRuinBlocks',
        bandHeight: 1.4,
        skirting: 'stone',
        cornice: 'blocks',
        wall: RoomWall.right,
        wallFinish: 'dgRuinRose',
        colour: 0xFF3CA8A0,
      ),
      walls: 'dgRuinCourses',
      floor: 'dgRuinFlags',
      deck: true,
      height: 4.4,
    ),
    true,
  ),
  (
    'vault',
    trimmed(
      const WallTrim(
        band: 'dgSewerTile',
        bandHeight: 1.2,
        skirting: 'stone',
        cornice: 'stepped',
      ),
      walls: 'dgSewerBrick',
      floor: 'dgRuinFlags',
      vaulted: true,
      height: 4.4,
    ),
    false,
  ),
  (
    'small',
    trimmed(
      const WallTrim(
        band: 'pkKitchen',
        bandHeight: 0.8,
        skirting: 'board',
        cornice: 'cove',
        colour: 0xFFE0B040,
      ),
      walls: 'cream',
      floor: 'pkLinoleum',
      height: 2.6,
    ),
    true,
  ),
  (
    'cave',
    trimmed(
      const WallTrim(
        band: 'dgCaveCrystal',
        skirting: 'stone',
        cornice: 'stepped',
      ),
      walls: 'dgCaveRock',
      floor: 'dgCaveDirt',
      rough: true,
    ),
    false,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('walls', () async {
    await GpuRenderer.prepare();
    final r = GpuRenderer.enabled ? GpuRenderer() : Renderer();
    const w = 760, h = 520;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (final (i, (_, d, clean)) in wallSheet.indexed) {
      final v = await instantiateRoom(buildRoomModel(d));
      final scene = Scene(
        sky: 0xFF2A2834,
        ambient: 0xFF6A6C74,
        sunDirection: Vector3(-0.3, -1, -0.5),
        sunColor: 0xFFE8E2D6,
        fogNear: 60,
        fogFar: 90,
      )..root.add(v.root);
      final at = Vector3(-1.6, 1.7, 2.6);
      final cam = Camera(yaw: -0.35, pitch: 0.04, fov: 74, near: 0.05)
        ..position = at;
      v.cutawayAt(at);
      final img = await r.renderImage(
        scene,
        cam,
        clean ? RenderOptions.clean : const RenderOptions(fog: false),
        width: w,
        height: h,
      );
      canvas.drawImage(
        img,
        ui.Offset((i % 2) * w + 0.0, (i ~/ 2) * h + 0.0),
        ui.Paint(),
      );
      v.dispose();
    }
    final img = await rec.endRecording().toImage(2 * w, 3 * h);
    final b = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/walls.png').writeAsBytesSync(Uint8List.sublistView(b!));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
