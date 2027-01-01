// The window looks (window_looks.dart) for review, in the realistic look:
// a house's window, a round one and a shop's curved front in each look,
// by day and lit at night; then each look on a whole house.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/window_looks_sheet_test.dart --dart-define=OUT=<folder>
//   (SCENE=inside: only a room's own windows, square, arched, round and
//   long, from inside)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/window_looks');
const _scene = String.fromEnvironment('SCENE');
const _w = 480, _h = 400;

void main() {
  test('window looks', () async {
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
      AreaBuilding b,
      Vector3 eye,
      Vector3 at, {
      required bool night,
    }) async {
      final d = RoomDesign(
        name: 'windows',
        width: 60,
        depth: 60,
        floor: 'phGrass',
        outdoor: true,
        style: RoomStyle.realistic,
        buildings: [b.copyWith(lit: night)],
      );
      final view = await instantiateRoom(
        buildRoomModel(d, look: FacetLook.clean),
      );
      final s = Scene(
        sky: night ? 0xFF20262C : 0xFFB4B8B8,
        ambient: night ? 0xFF3C444C : 0xFF90969A,
        sunDirection: Vector3(-0.5, -1, -0.6),
        sunColor: night ? 0xFF20242A : 0xFF706C60,
        fogNear: 200,
        fogFar: 400,
      );
      s.root.add(view.root);
      final v = (at - eye).normalized();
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

    Future<void> sheet(
      String name,
      int across,
      List<(String, ui.Image)> all, {
      int wide = _w,
    }) async {
      final down = (all.length / across).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, (label, img)) in all.indexed) {
        final at = ui.Offset(i % across * wide * 1.0, i ~/ across * _h * 1.0);
        c.drawImage(img, at, ui.Paint());
        final b =
            ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Label', fontSize: 20),
              )
              ..pushStyle(
                ui.TextStyle(
                  color: const ui.Color(0xFFFFFFFF),
                  shadows: const [ui.Shadow(blurRadius: 4)],
                ),
              )
              ..addText(label);
        c.drawParagraph(
          b.build()..layout(const ui.ParagraphConstraints(width: 470)),
          at + const ui.Offset(8, 6),
        );
      }
      final img = await rec.endRecording().toImage(wide * across, _h * down);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    BuildingWindows only(WindowLook k) => BuildingWindows(looks: [k], share: 1);
    const house = AreaBuilding(
      id: 'h',
      x: 20,
      z: 20,
      width: 18,
      depth: 16,
      wallColour: 0xFF8A8472,
      trim: 0xFFB8AE94,
      roof: BuildingRoof.pitched,
    );
    final shop = house.copyWith(
      form: BuildingForm.rounded,
      ground: GroundFloor.shop,
      upper: UpperFloors.portholes,
      roof: BuildingRoof.round,
      wall: WallFinish.tiles,
      wallColour: () => 0xFF5E6E68,
      width: 24,
      depth: 13,
    );
    // A room's own windows in each look, by day and at night.
    final rooms = <(String, ui.Image)>[];
    for (final k in WindowLook.values) {
      for (final night in const [false, true]) {
        final pane = InsideWindow(
          k,
          night: night,
          cloth: k == WindowLook.curtains ? 0xFF9A5A4C : 0xFFB9A88C,
          boards: k == WindowLook.dirty,
        );
        RoomOpening w(String id, int at, {String? style, int width = 2}) =>
            RoomOpening(
              id: id,
              kind: OpeningKind.window,
              wall: RoomWall.back,
              at: at,
              width: openingStyle(style)?.cells ?? width,
              style: style,
              pane: pane,
            );
        final d = RoomDesign(
          name: 'inside',
          width: 20,
          depth: 16,
          style: RoomStyle.realistic,
          openings: [
            w('a', 1),
            w('b', 4, style: 'arch'),
            w('c', 7, style: 'round'),
            w('d', 10, width: 5),
            w('e', 16, style: 'taped'),
          ],
        );
        final view = await instantiateRoom(
          buildRoomModel(d, look: FacetLook.clean),
        );
        final s = Scene(
          sky: 0xFF101214,
          ambient: night ? 0xFF6A6058 : 0xFF9A9A96,
          sunDirection: Vector3(-0.3, -1, -0.6),
          sunColor: night ? 0xFF4A4034 : 0xFF6A6862,
          fogNear: 200,
          fogFar: 400,
        );
        s.root.add(view.root);
        final c = Camera(pitch: -0.02, fov: 40, near: 0.1)
          ..position = Vector3(0, 1.55, 3.2);
        late ui.Image img;
        for (var i = 0; i < 2; i++) {
          img = await r.renderImage(
            s,
            c,
            RenderOptions.clean.copyWith(drawDistance: 300),
            width: _w * 2,
            height: _h,
          );
        }
        rooms.add(('${k.label}${night ? ', night' : ''}', img));
      }
    }
    await sheet('inside', 2, rooms, wide: _w * 2);
    if (_scene == 'inside') return;
    // (An upper front window close up; the shop from its corner.)
    final near = <(String, ui.Image)>[], far = <(String, ui.Image)>[];
    for (final k in WindowLook.values) {
      for (final night in const [false, true]) {
        final name = '${k.label}${night ? ', night' : ''}';
        final b = house.copyWith(windows: only(k));
        near.add((
          name,
          await shot(
            b,
            Vector3(-2.2, 4.3, 6.6),
            Vector3(-3, 4.4, 0),
            night: night,
          ),
        ));
        far.add((
          name,
          await shot(
            shop.copyWith(windows: only(k)),
            Vector3(9, 2, 12),
            Vector3(1.5, 2.6, 0),
            night: night,
          ),
        ));
      }
    }
    await sheet('close', 4, near);
    await sheet('shop', 4, far);
    final mixed = BuildingWindows(
      looks: const [WindowLook.curtains, WindowLook.glow, WindowLook.blinds],
      cloth: 0xFF9A5A4C,
      picks: const {
        0: WindowPick(boards: true),
        3: WindowPick(look: WindowLook.dirty, boards: true),
      },
    );
    await sheet('mixed', 2, [
      for (final night in const [false, true])
        (
          'a mix, two boarded over${night ? ', night' : ''}',
          await shot(
            house.copyWith(windows: mixed),
            Vector3(8, 1.7, 14),
            Vector3(0, 3, 0),
            night: night,
          ),
        ),
    ]);
  }, timeout: const Timeout(Duration(minutes: 10)));
}
