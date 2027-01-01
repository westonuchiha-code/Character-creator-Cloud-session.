// Contact sheets of the furniture the town's insides could use, in the
// realistic look, to see which still look like a cartoon.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     test/inside_view_test.dart --dart-define=OUT=<folder>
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
      final eye = Vector3(dist * 0.5, up, dist * 0.85 - 2);
      final v = (Vector3(0, h, -2) - eye).normalized();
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

    RoomDesign room() => RoomDesign(
      name: 'piece',
      width: 14,
      depth: 14,
      style: RoomStyle.realistic,
    );
    const sheets = {
      'living': [
        'tv', 'skCrt', 'tvStand', 'sofa', 'inSofa', //
        'grSofa', 'armchair', 'hmCoffeeWood', 'rug', 'floorLamp',
        'tableLamp', 'shelf', 'inGlassCabinet', 'hmCurtainsShut',
        'hmWallClock', 'vtValveRadio', 'ctSlimPhone', 'plant',
        'hmRadiator', 'inScreen',
      ],
      'kitchen': [
        'ktRange', 'ktSink', 'ktFridge', 'ktKettle', 'fdPan', //
        'hmMicrowave', 'apKitchenette', 'apKitchenetteWood', 'table',
        'chair', 'ktWoodChair', 'skStool', 'inClothTable', 'ktJarShelves',
        'bench',
      ],
      'bedroom': [
        'bed', 'inBed', 'skBed', 'hmNightstand', 'inBedside', //
        'hmDresser', 'wardrobe', 'hmMirrorTall', 'desk', 'skDoorDesk',
        'skConsole', 'skGamepad', 'sgComputer', 'sgMonitor', 'apComputer',
        'skBeanbagLeather', 'skHoodie', 'crate', 'dwCage', 'apOfficeChair',
      ],
      'lab': [
        'lbTank', 'lbChamber', 'lbDesk', 'lbGenerators', 'lbWalkway', //
        'grWorkbench', 'wkMedCabinet', 'apFiler', 'vtScope', 'vtMeter',
        'ofWhiteboardStand', 'apBasin', 'apNoticeBoard', 'grLockers',
        'skWallShelf',
      ],
      'store': [
        'twGondola', 'twCooler', 'twCheckout', 'twMagRack', 'counter', //
        'grVending', 'hlFruitCrate', 'tvShelf', 'tvBottles', 'ofWaterCooler',
      ],
    };
    for (final MapEntry(key: name, value: types) in sheets.entries) {
      final all = <(String, ui.Image)>[];
      for (final type in types) {
        final k = roomObjectType(type)!;
        var (d, why) = placeObject(room(), type, 7 - k.w ~/ 2, 2, 0);
        if (d == null) {
          (d, why) = placeObject(room(), type, 7 - k.w ~/ 2, 0, 0);
        }
        if (d == null) {
          final (table, _) = placeObject(room(), 'table', 5, 2, 0);
          (d, why) = placeObject(table!, type, 6, 3, 0);
        }
        expect(d, isNotNull, reason: '$type: $why');
        final small = math.max(k.w, k.d) < 2;
        all.add((type, await shot(d!, small ? 1.6 : 3.4, 1.7, 0.7)));
      }
      await sheet(name, all);
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
