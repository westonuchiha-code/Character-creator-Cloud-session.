// The school's things for review, a sheet for each group, every tile read
// back from an exported .glb and drawn by the GPU renderer: every look of
// each, a few colourways, and the pieces standing together in a room.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/school_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/school');
const _tw = 480, _th = 400;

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

Future<ui.Image> _shot(
  RoomDesign d,
  Vector3 from,
  Vector3 to, {
  double fov = 40,
  int w = _tw,
  int h = _th,
  bool dark = false,
}) async {
  final room = (await loadGltfModel(
    exportRoomGlb(d, look: FacetLook.ps1),
    name: 'room',
  )).node;
  final s = Scene(
    sky: 0xFF2A2C3C,
    ambient: dark ? 0xFF6C6884 : 0xFFBCB4C0,
    sunColor: dark ? 0xFF3C3C50 : 0xFF807868,
    sunDirection: Vector3(-0.4, -0.8, -0.6),
    fogNear: 60,
    fogFar: 200,
  )..root.add(room);
  return _renderer.renderImage(
    s,
    _look(from, to, fov),
    RenderOptions.clean,
    width: w,
    height: h,
  );
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf');
  if (f.existsSync()) {
    l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await l.load();
}

Future<void> _sheet(
  String name,
  List<(String, ui.Image)> tiles,
  int across, [
  ui.Image? wide,
]) async {
  final rows = (tiles.length / across).ceil();
  final w = _tw * across, top = wide?.height ?? 0;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawColor(const ui.Color(0xFF14161E), ui.BlendMode.src);
  if (wide != null) c.drawImage(wide, ui.Offset.zero, ui.Paint());
  for (final (i, (label, img)) in tiles.indexed) {
    final x = i % across * _tw * 1.0, y = top + i ~/ across * (_th + 26.0);
    c.drawImage(img, ui.Offset(x, y + 26), ui.Paint());
    final p =
        (ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Inter', fontSize: 13),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFFFF6E0)))
              ..addText(label))
            .build()
          ..layout(const ui.ParagraphConstraints(width: _tw - 12.0));
    c.drawParagraph(p, ui.Offset(x + 8, y + 4));
  }
  final img = await rec.endRecording().toImage(w, top + rows * (_th + 26));
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png')
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

/// A hall 12 x 10 m with [things] (type, cell, turn, look, colourway).
RoomDesign _hall(
  List<(String, int, int, int, int, String?)> things, {
  bool on = true,
  int depth = 20,
  double height = 3.6,
}) {
  var d = RoomDesign(
    name: 'School',
    width: 24,
    depth: depth,
    height: height,
    floor: 'dgRuinFlags',
    walls: 'phPaperLilac',
  );
  for (final (i, (type, x, z, turn, look, way)) in things.indexed) {
    final (n, why) = placeObject(d, type, x, z, turn, id: 'o$i');
    if (n == null) throw StateError('$type at $x, $z: $why');
    d = n;
    final o = d.object('o$i')!;
    d = d.withObject(
      o.copyWith(
        colourway: () => way,
        value: () => o.value == null ? null : (on ? 'on' : 'off'),
        state: {
          ...o.state,
          'alt': look == 1,
          if (look > 1) 'look': look - 1,
          if (o.state.containsKey('on')) 'on': on,
        },
      ),
    );
  }
  return d;
}

Future<List<(String, ui.Image)>> _each(List<String> ids) async {
  final out = <(String, ui.Image)>[];
  for (final id in ids) {
    final t = roomObjectType(id)!;
    final wall = t.mount == RoomMount.wall;
    final x = 12 - (t.w + 1) ~/ 2, z = wall ? 0 : 9 - t.d ~/ 2;
    final cx = (x + t.w / 2 - 12) * 0.5, cz = (z + t.d / 2 - 10) * 0.5;
    final names = ['', t.tags.swap, ...?t.tags.looks];
    final shots = [
      for (var i = 0; i < names.length; i++)
        if (names[i] != null) (names[i]!, i, null as String?),
      for (final w in colourwaysOf(t).skip(1).take(2)) (w.label, 0, w.id),
    ];
    for (final (name, look, way) in shots) {
      final low = wall && t.height < 2.5 ? 1.5 : t.height * 0.45;
      final r = wall
          ? math.max(t.w * 0.25, 0.4)
          : math.max(math.max(t.w, t.d) * 0.25, t.height * 0.5);
      final far = 0.5 + r * 2.7;
      out.add((
        name.isEmpty ? t.label : '${t.label}: $name',
        await _shot(
          _hall([
            (id, x, z, id == 'scLectern' && look == 1 ? 2 : 0, look, way),
          ]),
          t.cover
              ? Vector3(cx + 0.2, r * 2.4, cz + r * 1.9)
              : Vector3(
                  cx + far * 0.45,
                  low + far * (wall ? 0.1 : 0.35),
                  cz + far * 0.9,
                ),
          Vector3(cx, low, cz),
        ),
      ));
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  const long = Timeout(Duration(minutes: 10));

  // Everything together, in one classroom with its library corner.
  test('all', timeout: long, () async {
    await _sheet(
      'school_all',
      const [],
      4,
      await _shot(
        _hall(
          [
            ('scFrameSquare', 0, 0, 0, 0, null),
            ('scFrameTall', 1, 0, 0, 2, null),
            ('scBoardWall', 4, 0, 0, 1, null),
            ('scFrameWide', 10, 0, 0, 3, null),
            ('scFrameRound', 13, 0, 0, 2, null),
            for (var i = 0; i < 4; i++)
              ('scBookcase', 16 + i * 2, 0, 0, const [0, 2, 3, 0][i], null),
            ('scLadder', 19, 1, 0, 0, null),
            ('scBoardStand', 0, 3, 0, 2, 'mint'),
            ('scTeacherDesk', 5, 3, 0, 0, null),
            ('scLectern', 10, 3, 0, 1, null),
            ('scPupilDesk2', 1, 8, 2, 0, null),
            ('scPupilDesk', 5, 8, 2, 0, 'grape'),
            ('scPupilDesk', 8, 8, 2, 0, 'cherry'),
            ('scPupilDesk2', 1, 11, 2, 0, 'mint'),
            ('scPupilDesk', 5, 11, 2, 0, null),
            ('scPupilDesk', 8, 11, 2, 0, 'mint'),
            ('scCauldron', 13, 4, 0, 0, null),
            ('scCauldronFire', 21, 4, 0, 2, null),
            ('scCauldron', 12, 12, 0, 3, 'grape'),
            ('scRingL', 15, 6, 0, 0, null),
          ],
          depth: 40,
          height: 5.4,
        ),
        Vector3(1.0, 4.4, 1.0),
        Vector3(0.1, 0.55, -6.9),
        fov: 56,
        w: _tw * 4,
        h: 1080,
      ),
    );
  });

  test('boards', timeout: long, () async {
    await _sheet(
      'school_boards',
      await _each(['scBoardWall', 'scBoardStand']),
      3,
    );
  });

  test('desks', timeout: long, () async {
    final wide = await _shot(
      _hall([
        ('scBoardWall', 9, 0, 0, 1, null),
        ('scTeacherDesk', 9, 3, 0, 0, null),
        ('scLectern', 15, 4, 0, 1, null),
        ('scFrameWide', 4, 0, 0, 0, null),
        ('scFrameTall', 17, 0, 0, 0, null),
        for (var i = 0; i < 3; i++) ...[
          ('scPupilDesk2', 5 + i * 5, 9, 2, 0, null),
          (
            'scPupilDesk',
            5 + i * 5,
            12,
            2,
            0,
            const ['grape', 'cherry', 'mint'][i],
          ),
        ],
      ]),
      Vector3(3.2, 2.7, 4.4),
      Vector3(-0.4, 0.7, -2.6),
      fov: 52,
      w: _tw * 3,
      h: 800,
    );
    await _sheet(
      'school_desks',
      await _each([
        'scLectern',
        'scTeacherDesk',
        'scPupilDesk',
        'scPupilDesk2',
      ]),
      3,
      wide,
    );
  });

  test('library', timeout: long, () async {
    final wide = await _shot(
      _hall([
        for (var i = 0; i < 6; i++)
          ('scBookcase', 6 + i * 2, 0, 0, const [0, 2, 3, 0, 1, 2][i], null),
        ('scLadder', 11, 1, 0, 0, null),
      ]),
      Vector3(1.9, 1.9, -0.4),
      Vector3(-0.2, 1.15, -4.6),
      fov: 52,
      w: _tw * 3,
      h: 800,
    );
    await _sheet(
      'school_library',
      await _each(['scBookcase', 'scLadder']),
      3,
      wide,
    );
  });

  test('frames', timeout: long, () async {
    await _sheet(
      'school_frames',
      await _each([
        'scFrameSquare',
        'scFrameTall',
        'scFrameWide',
        'scFrameRound',
      ]),
      6,
    );
  });

  test('cauldrons', timeout: long, () async {
    await _sheet(
      'school_cauldrons',
      await _each(['scCauldron', 'scCauldronFire']),
      6,
    );
  });

  test('rings', timeout: long, () async {
    final tiles = await _each(['scRingS', 'scRingM', 'scRingL', 'scRingXL']);
    tiles.add((
      'Turned off',
      await _shot(
        _hall([('scRingM', 9, 7, 0, 0, null)], on: false),
        Vector3(0, 2.6, 2.2),
        Vector3(-0.25, 0, -0.25),
      ),
    ));
    await _sheet('school_rings', tiles, 5);
  });
}
