// Riding sheets (moves_ride.dart): each riding move over time on the
// bases, each figure on a board of the move's stance class (its own
// deck, placed under the feet as a game places it: ride_kit's
// rideUnderFeet), seen from the front (VIEW=front), the toe side at an
// angle (VIEW=angle) or along the board (VIEW=end).
//
//   cd apps/character_creator && flutter test tool/ride_moves_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=MOVES=rideStand,rideOllie@s80]
//     [--dart-define=VIEW=angle] [--dart-define=BODIES=all]
//     [--enable-impeller --enable-flutter-gpu --dart-define=GPU=1]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_remix.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;
import 'package:ride_kit/ride_kit.dart';

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/ride');
const _only = String.fromEnvironment('MOVES');
const _view = String.fromEnvironment('VIEW', defaultValue: 'angle');
const _allBodies = String.fromEnvironment('BODIES') == 'all';
const _cell = int.fromEnvironment('CELL', defaultValue: 200);
const _gap = 4, _head = 34, _label = 22;
const _bg = 0xFF3A3F47;

const _someBodies = [
  'Small frame',
  'Large frame, big',
  'Mini frame, small',
  'Mini frame',
  'Extreme sliders, tall',
  'Extreme sliders, short',
];

const _frames = <String, List<double>>{
  'rideStand': [0, 0.75, 1.5, 2.25],
  'ridePush': [0, 0.2, 0.4, 0.6, 0.8, 1.0],
  'rideCruise': [0, 0.6, 1.2, 1.8],
  'rideOllie': [0, 0.2, 0.3, 0.36, 0.45, 0.58, 0.7, 0.82, 0.95, 1.2],
};

double get _yaw => switch (_view) {
  'front' => math.pi,
  'end' => -math.pi / 2,
  'angle' => math.pi - 0.6,
  _ => double.parse(_view),
};

/// A board of [stance]'s class: the preset of one of its shapes if there
/// is one, else the start design with the shape.
ItemDesign boardFor(RideStance stance) {
  for (final p in skateboardPresets) {
    if (stance.shapes.contains(p.parts['shape'])) return p;
  }
  final d = skateboardType.start;
  return d.copyWith(parts: {...d.parts, 'shape': stance.shapes.first});
}

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 6.0);

/// GPU=1: drawn with the depth buffer (needs --enable-impeller
/// --enable-flutter-gpu); otherwise the sorted-triangle renderer.
const _gpu = String.fromEnvironment('GPU') == '1';
GpuRenderer? _g;
final _r = Renderer();

Future<List<ui.Image>> _shoot(
  CharacterDesign design,
  String id,
  List<double> times,
) async {
  final look = FacetLook.ps1;
  final c = await instantiateFacet(FacetModel.build(design.toSpec(), look));
  final rig = Character(
    'human',
    c.root,
    c.joints,
    c.rest,
    c.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  final clip = buildClip(moveById(id)!, rig);
  final fit = rideFitOf(clip)!;
  final ride = await instantiateRide(
    buildRideModel(boardFor(fit.stance), look),
  );
  final holder = Node(name: 'board')..add(ride.root);
  final h = c.model.spec.height;
  final span = math.max(h * 1.2, 0.95);
  final target = Vector3(0, h * 0.5 + 0.12, 0);
  final out = <ui.Image>[];
  for (final t in times) {
    restPose(rig);
    clip.apply(math.min(t, clip.duration - 1e-4));
    c.animate(0);
    final (lift, pitch) = fit.board(t);
    final (pos, turn) = rideUnderFeet(
      ride.attach,
      fit.front,
      fit.back,
      lift: lift,
      pitch: pitch,
    );
    holder
      ..position = pos
      ..rotation = turn;
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90);
    scene.root
      ..add(holder)
      ..add(c.root);
    const fov = 26.0;
    final cam = Camera(yaw: _yaw, pitch: -0.18, fov: fov);
    cam.position =
        target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
    final g = _g;
    if (g != null) {
      out.add(
        await g.renderImage(
          scene,
          cam,
          look.render.copyWith(fog: false),
          width: _cell * 2,
          height: _cell * 2,
        ),
      );
    } else {
      final pr = ui.PictureRecorder();
      _r.paint(
        ui.Canvas(pr),
        const ui.Size(_cell * 2.0, _cell * 2.0),
        scene,
        cam,
        look.render.copyWith(fog: false),
      );
      final pic = pr.endRecording();
      out.add(await pic.toImage(_cell * 2, _cell * 2));
      pic.dispose();
    }
    scene.root.children.clear();
  }
  _r.clearCache();
  c.dispose();
  ride.dispose();
  return out;
}

Future<void> _sheet(String id) async {
  final kind = id.split('@').first;
  final times = _frames[kind]!;
  final m = moveById(id)!;
  final bodies = _allBodies ? [for (final b in equipBases) b.$1] : _someBodies;
  final cols = times.length;
  final width = _gap + cols * (_cell + _gap);
  final height = _head + bodies.length * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text('${m.label} ($id, ${m.duration} s, $_view)', 18)
    ..layout(maxWidth: width - 10.0)
    ..paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (r, name) in bodies.indexed) {
    final d = equipBases.firstWhere((b) => b.$1 == name).$2;
    final imgs = await _shoot(d, id, times);
    keep.addAll(imgs);
    for (final (i, img) in imgs.indexed) {
      final x = _gap + i * (_cell + _gap) + 0.0;
      final y = _head + r * (_cell + _label + _gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(
        '${i == 0 ? '$name  ' : ''}${times[i].toStringAsFixed(2)} s',
        12,
      ).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
    }
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/${id.replaceAll('@', '_')}_$_view.png')
      .writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('riding sheets', () async {
    if (_gpu) {
      expect(await GpuRenderer.prepare(), isTrue);
      _g = GpuRenderer();
    }
    final l = FontLoader('Sheet');
    for (final f in [
      File(r'C:\Windows\Fonts\arial.ttf'),
      File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
    ]) {
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final ids = _only.isEmpty ? rideIds : _only.split(',');
    for (final id in ids) {
      await _sheet(id);
    }
  }, timeout: const Timeout(Duration(minutes: 40)));
}
