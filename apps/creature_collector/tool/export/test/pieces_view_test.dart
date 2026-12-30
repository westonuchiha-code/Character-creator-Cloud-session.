// Contact sheets of the Room Creator's pieces in the realistic look, to
// choose from: every kind of building, the trees, grasses and grounds.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/pieces_view_test.dart --dart-define=OUT=<folder>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/pieces');
const _w = 480, _h = 380;

void main() {
  test('pieces', () async {
    final l = FontLoader('Label')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
                .readAsBytesSync(),
          ),
        ),
      );
    await l.load();
    Directory(_out).createSync(recursive: true);
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();

    Future<ui.Image> shot(
      RoomDesign d,
      double dist,
      double up,
      double h,
    ) async {
      final view = await instantiateRoom(
        buildRoomModel(d, look: FacetLook.clean),
      );
      final s = Scene(
        sky: 0xFFB4B8B8,
        ambient: 0xFF90969A,
        sunDirection: Vector3(-0.5, -1, -0.6),
        sunColor: 0xFF706C60,
        fogNear: 200,
        fogFar: 400,
      );
      s.root.add(view.root);
      final eye = Vector3(dist * 0.62, up, dist * 0.8);
      final v = (Vector3(0, h, 0) - eye).normalized();
      final c = Camera(
        yaw: math.atan2(-v.x, -v.z),
        pitch: math.asin(v.y),
        fov: 45,
        near: 0.1,
      )..position = eye;
      late ui.Image img;
      for (var i = 0; i < 2; i++) {
        img = await r.renderImage(
          s,
          c,
          RenderOptions.clean.copyWith(drawDistance: 300),
          width: _w,
          height: _h,
        );
      }
      return img;
    }

    Future<void> sheet(String name, List<(String, ui.Image)> all) async {
      const across = 5;
      final down = (all.length / across).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, (label, img)) in all.indexed) {
        final at = ui.Offset(i % across * _w * 1.0, i ~/ across * _h * 1.0);
        c.drawImage(img, at, ui.Paint());
        final b =
            ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Label', fontSize: 20),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF101010)))
              ..addText(label);
        c.drawParagraph(
          b.build()..layout(const ui.ParagraphConstraints(width: 470)),
          at + const ui.Offset(8, 6),
        );
      }
      final img = await rec.endRecording().toImage(_w * across, _h * down);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    RoomDesign land(int cells, {String floor = 'phGrass'}) => RoomDesign(
      name: 'piece',
      width: cells,
      depth: cells,
      floor: floor,
      outdoor: true,
      style: RoomStyle.realistic,
    );
    final houses = <(String, ui.Image)>[];
    for (final t in BuildingType.values) {
      if (const {
        BuildingType.office,
        BuildingType.glassTower,
        BuildingType.screenBlock,
        BuildingType.cityBlock,
        BuildingType.nightBlock,
        BuildingType.fort,
      }.contains(t)) {
        continue;
      }
      final b = t.make('b', 0, 0);
      final (cx, cz) = b.cells;
      final d = repairRoom(
        land(80).copyWith(
          buildings: [b.copyWith(x: 40 - cx ~/ 2, z: 40 - cz ~/ 2)],
        ),
      );
      final size = math.max(cx, cz) * 0.5;
      houses.add((t.name, await shot(d, 9 + size * 1.25, 6, 2.6)));
    }
    await sheet('buildings', houses);

    final plants = <(String, ui.Image)>[];
    for (final (type, dist, h) in const [
      ('ntTreeRound', 7.0, 2.0),
      ('ntTreeSpread', 7.0, 2.0),
      ('ntTreeTall', 9.0, 2.8),
      ('ntTreePine', 8.0, 2.3),
      ('ntTreeCypress', 8.0, 2.4),
      ('ntfTreeThin', 11.0, 3.5),
      ('ntfCedar', 18.0, 6.5),
      ('ntfCedarStand', 20.0, 7.0),
      ('ntfCedarGiant', 24.0, 8.5),
      ('ntfCedarGrove', 22.0, 7.5),
      ('ntfCedarWall', 22.0, 7.5),
      ('ntfVerge', 9.0, 0.5),
      ('ntGrassTuft', 2.6, 0.2),
      ('ntGrassTall', 3.2, 0.45),
      ('ntGrassPatch', 2.6, 0.2),
      ('ntReeds', 3.8, 0.8),
      ('ntFern', 3.0, 0.2),
      ('ntBushWide', 3.6, 0.4),
      ('wlDryBush', 3.2, 0.3),
      ('ntfLog', 6.0, 0.4),
    ]) {
      final k = roomObjectType(type)!;
      final (d, why) = placeObject(
        land(60),
        type,
        30 - k.w ~/ 2,
        30 - k.d ~/ 2,
        0,
      );
      expect(d, isNotNull, reason: '$type: $why');
      plants.add((type, await shot(d!, dist, h * 1.2 + dist * 0.12, h)));
    }
    await sheet('plants', plants);

    final grounds = <(String, ui.Image)>[];
    for (final g in const [
      'phGrass', 'grass', 'phMeadow', 'phLitter', 'phEarth', //
      'phDirt', 'phGravel', 'phStones', 'phPebbles', 'wlHardpan',
      'wlCracked', 'wlCobbles', 'snowCobbles', 'phSlabs', 'dgRuinFlags',
      'dgRuinMoss', 'phAsphalt', 'phAsphaltGrey', 'dgFactoryCracked',
      'phConcrete',
    ]) {
      grounds.add((g, await shot(land(60, floor: g), 9, 1.7, 0)));
    }
    await sheet('grounds', grounds);
  }, timeout: const Timeout(Duration(minutes: 9)));
}
