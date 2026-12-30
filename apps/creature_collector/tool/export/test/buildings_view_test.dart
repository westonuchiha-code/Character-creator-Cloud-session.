// Every one of the town's buildings on its own, from its four corners,
// to check its windows and doors against its inside.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/buildings_view_test.dart --dart-define=OUT=<folder>
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:export_assets/town.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/buildings');
const _w = 520, _h = 380;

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
      double turn,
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
      final eye = Vector3(
        dist * math.sin(turn * math.pi / 2 + 0.7),
        up,
        dist * math.cos(turn * math.pi / 2 + 0.7),
      );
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
      const across = 4;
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
    final all = <(String, ui.Image)>[];
    for (final p in TownPlace.values) {
      final block = townLayout.firstWhere((s) => s.block.id == p.name).block;
      final w = (block.wide * 2).round(), deep = (block.deep * 2).round();
      final d = repairRoom(
        land(80).copyWith(
          buildings: [
            block.building!.copyWith(
              id: 'b',
              x: 40 - w ~/ 2,
              z: 40 - deep ~/ 2,
              width: w,
              depth: deep,
            ),
          ],
        ),
      );
      final size = math.max(
        math.max(block.wide, block.deep),
        block.building!.floors * 3.2,
      );
      for (var turn = 0; turn < 4; turn++) {
        final side = const [
          'front and right',
          'right and back',
          'back and left',
          'left and front',
        ][turn];
        all.add((
          '${p.label}: $side',
          await shot(
            d,
            7 + size * 1.15,
            4.5,
            block.building!.floors * 1.4,
            turn * 1.0,
          ),
        ));
      }
    }
    await sheet('buildings_round', all);
  }, timeout: const Timeout(Duration(minutes: 9)));
}
