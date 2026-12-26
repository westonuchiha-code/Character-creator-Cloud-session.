// The dry-country pieces and grounds for review, each read back from an
// exported .glb and drawn by the GPU renderer: one numbered tile a piece
// (standing on hard-pan dirt) and a ground, then one wide view of them
// all together.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/wasteland_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/wasteland');
const _sky = 0xFFBCD4EC;
const _back = bool.fromEnvironment('BACK');
const _only = String.fromEnvironment('ONLY');
// (SET=camp: the camp and yard pieces instead.)
const _set = String.fromEnvironment('SET');
const _shore = _set == 'shore';
const _camp =
    _shore ||
    _set == 'grave' ||
    _set == 'rail' ||
    _set == 'lab' ||
    _set == 'camp' ||
    _set == 'village' ||
    _set == 'adventure' ||
    _set == 'dressing';
const _adventure = _set == 'adventure' || _set == 'dressing';
const _dressing = _set == 'dressing';
const _village = _set == 'village';
// (WAY=id: the single pieces in that colourway.)
const _way = String.fromEnvironment('WAY');

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.05,
  )..position = from;
}

final _renderer = GpuRenderer();

Future<ui.Image> _shot(Node area, Camera cam, int w, int h) {
  final s = Scene(
    sky: _sky,
    ambient: 0xFFC4BCC8,
    sunDirection: Vector3(-0.5, -1, -0.35),
    fogColor: _sky,
    fogNear: 60,
    fogFar: 200,
  )..root.add(area);
  return _renderer.renderImage(
    s,
    cam,
    RenderOptions.clean,
    width: w,
    height: h,
  );
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
  }
  await l.load();
}

void _text(ui.Canvas c, String s, double x, double y, {double size = 22}) {
  for (final (dx, dy, col) in [
    (1.5, 1.5, 0xFF1A1620),
    (0.0, 0.0, 0xFFFFF6E0),
  ]) {
    final pb =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
          )
          ..pushStyle(ui.TextStyle(color: ui.Color(col)))
          ..addText(s);
    final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2000));
    c.drawParagraph(p, ui.Offset(x + dx, y + dy));
  }
}

RoomDesign _area(String floor, int size, List<PlacedObject> objects) =>
    RoomDesign(
      name: 'Sheet',
      width: size,
      depth: size,
      floor: floor,
      outdoor: true,
      sky: _sky,
      objects: objects,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });

  test(
    'wasteland sheet',
    timeout: const Timeout(Duration(minutes: 20)),
    () async {
      const tw = 480, th = 360;
      final tiles = <(String, ui.Image)>[];
      final types = [
        for (final t
            in _set == 'lab'
                ? labObjects
                : _set == 'rail'
                ? railObjects
                : _set == 'grave'
                ? graveObjects
                : _shore
                ? shoreObjects
                : _dressing
                ? adventureObjects.skip(7)
                : _adventure
                ? adventureObjects.take(7)
                : _village
                ? villageObjects
                : _camp
                ? campObjects
                : wastelandObjects)
          if (_only.isEmpty || _only.contains(t.id)) t,
      ];
      for (final t in types) {
        const size = 40;
        final d = _area('wlHardpan', size, [
          PlacedObject(
            id: 'a',
            type: t.id,
            x: (size - t.w) ~/ 2,
            z: (size - t.d) ~/ 2,
            colourway: _way.isEmpty ? null : _way,
            state: const {'on': true, 'open': true},
          ),
        ]);
        final node = (await loadGltfModel(
          exportRoomGlb(d, look: FacetLook.clean),
          name: t.id,
        )).node;
        final reach = math.max(math.max(t.w, t.d) * 0.5, t.height);
        final dist = 1.2 + reach * 1.55;
        final eye = Vector3(dist * 0.62, t.height * 0.5 + dist * 0.42, dist);
        tiles.add((
          t.label,
          await _shot(
            node,
            _look(eye, Vector3(0, t.height * 0.42, 0), 38),
            tw,
            th,
          ),
        ));
        if (_back) {
          for (final (i, e) in [
            Vector3(-dist, t.height * 0.5 + dist * 0.42, -dist * 0.6),
            Vector3(-dist * 0.3, t.height * 0.5 + dist * 0.3, dist),
            Vector3(dist, t.height * 0.5 + dist * 0.42, -dist * 0.5),
          ].indexed) {
            final nn = (await loadGltfModel(
              exportRoomGlb(d, look: FacetLook.clean),
              name: '${t.id}$i',
            )).node;
            tiles.add((
              '${t.label} view ${i + 2}',
              await _shot(
                nn,
                _look(e, Vector3(0, t.height * 0.42, 0), 38),
                tw,
                th,
              ),
            ));
          }
        }
      }
      for (final f in _camp ? const <RoomFinish>[] : wastelandFinishes) {
        final d = _area(f.id, 40, const []);
        final node = (await loadGltfModel(
          exportRoomGlb(d, look: FacetLook.clean),
          name: f.id,
        )).node;
        tiles.add((
          '${f.label} (ground)',
          await _shot(
            node,
            _look(Vector3(1.4, 2.6, 3.4), Vector3(0, 0, 0), 38),
            tw,
            th,
          ),
        ));
      }

      // All together: pebbled sand with the pieces set about.
      const size = 56;
      var n = 0;
      PlacedObject at(
        String type,
        int x,
        int z, {
        int turn = 0,
        String? way,
        bool on = true,
      }) => PlacedObject(
        state: {'on': on, 'open': on},
        id: 'o${n++}',
        type: type,
        x: x,
        z: z,
        turn: turn,
        colourway: way,
      );
      final all = _area(_camp ? 'wlHardpan' : 'wlPebbleSand', size, [
        if (_dressing) ...[
          at('avHut', 22, 6),
          at('avHut', 34, 10, way: 'sky'),
          at('avRoundCounter', 10, 12),
          at('avCrystalBall', 18, 20),
          at('avCrystalBall', 20, 22, way: 'ebony'),
          at('avScaffold', 26, 22),
          at('avWarnPosts', 26, 27),
          at('avWarnPosts', 31, 27, way: 'red'),
          at('avWallTorch', 23, 22),
          at('avWallTorch', 32, 22, way: 'brass'),
          at('avLantern', 22, 27),
          at('avLantern', 36, 26, way: 'sea'),
          at('avLantern', 38, 28, way: 'violet'),
          at('avScaffold', 38, 20, turn: 1, way: 'red'),
        ] else if (_adventure) ...[
          at('avWell', 24, 12),
          at('avBanner', 20, 12, way: 'blue'),
          at('avBanner', 31, 12),
          at('avCampfire', 26, 24),
          at('avChest', 21, 24),
          at('avChest', 31, 25, way: 'royal', on: false),
          at('avChest', 34, 28, way: 'jade'),
          at('avBrazier', 18, 18),
          at('avBrazier', 35, 18, way: 'copper'),
          at('avHay', 12, 24),
          at('avHay', 9, 19, way: 'green'),
          at('avCart', 38, 22, turn: 1),
          at('avCart', 14, 30, way: 'blue'),
          at('avBanner', 40, 14, way: 'sun'),
        ] else if (_village) ...[
          at('vgArch', 24, 8),
          at('vgStall', 12, 16),
          at('vgStall', 18, 16, way: 'sky'),
          at('vgStall', 34, 14, way: 'sun'),
          at('vgSignpost', 27, 22),
          at('vgHangSign', 20, 26, way: 'sea'),
          at('vgNotice', 32, 24, way: 'wine'),
          at('vgBarrel', 24, 28),
          at('vgBarrel', 26, 29, way: 'ink'),
          at('vgBarrel', 14, 24, way: 'wine'),
          at('vgHeadstone', 38, 28),
          at('vgHeadstone', 41, 28, way: 'slate'),
          at('vgHeadstone', 38, 31, way: 'rose'),
          at('vgBrokenStone', 41, 31),
          at('vgArch', 6, 26, turn: 1, way: 'sand'),
        ] else if (_camp) ...[
          at('wcTent', 12, 8),
          at('wcTent', 34, 6, turn: 1, way: 'flame'),
          at('wcSandbags', 18, 30),
          at('wcSandbags', 23, 30, way: 'rose'),
          at('wcDrum', 26, 18),
          at('wcDrum', 28, 19, way: 'sun'),
          at('wcDrum', 26, 21, way: 'plum'),
          at('wcDrumTable', 31, 26, way: 'rust'),
          at('wcCrateTable', 36, 28),
          at('wcCrateTable', 40, 22, turn: 1, way: 'rice'),
          at('wcSacks', 20, 20),
          at('wcSacks', 14, 24, way: 'feed'),
          at('wcTyres', 32, 32),
          at('wcTyres', 34, 33, way: 'aqua'),
          at('wcTyres', 10, 30, way: 'red'),
        ] else ...[
          at('wlButte', 14, 10),
          at('wlMound', 30, 12),
          at('wlRuinWall', 20, 24),
          at('wlRuinFrame', 30, 26, turn: 1),
          at('wlRuinSlab', 36, 32),
          at('wlStones', 24, 32),
          at('wlStones', 40, 24, turn: 1),
          at('wlShrub', 18, 32),
          at('wlShrub', 34, 22, way: 'blue'),
          at('wlDryBush', 27, 34),
          at('wlDryBush', 14, 26, way: 'rust'),
          at('wlMound', 40, 6, way: 'dusk'),
          at('wlButte', 6, 18, way: 'ochre'),
        ],
      ]);
      final node = (await loadGltfModel(
        exportRoomGlb(all, look: FacetLook.clean),
        name: 'all',
      )).node;
      const cols = 4;
      final rows = (tiles.length / cols).ceil();
      final wide = await _shot(
        node,
        _look(Vector3(2, 6.5, 15), Vector3(0, 0.6, -1), 42),
        tw * cols,
        th * 2,
      );

      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      final w = tw * cols, h = th * rows + th * 2;
      c.drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1A1620),
      );
      for (final (i, (label, img)) in tiles.indexed) {
        final x = (i % cols) * tw.toDouble(), y = (i ~/ cols) * th.toDouble();
        c.drawImage(img, ui.Offset(x, y), ui.Paint());
        _text(c, '${i + 1}  $label', x + 10, y + 8);
      }
      c.drawImage(wide, ui.Offset(0, th * rows.toDouble()), ui.Paint());
      _text(
        c,
        _camp ? 'Together, on hard-pan dirt' : 'Together, on pebbled sand',
        10,
        th * rows + 8.0,
      );
      final img = await rec.endRecording().toImage(w, h);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File(
        '$_out/${_dressing
            ? 'dressing'
            : _adventure
            ? 'adventure'
            : _village
            ? 'village'
            : _camp
            ? 'camp'
            : 'wasteland'}_sheet.png',
      ).writeAsBytesSync(png!.buffer.asUint8List());
    },
  );
}
