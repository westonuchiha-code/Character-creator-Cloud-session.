// Rooms with heights in them (pits, pools, ledges joined by stairs, tall
// halls), as a game sees them: each .glb read back and drawn by the GPU
// renderer (VIEW=game) or the room as the creator draws it, Classic and
// GPU. One PNG a view.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/heights_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _w = int.fromEnvironment('W', defaultValue: 640);
const _only = String.fromEnvironment('ONLY');

/// `yard`: the Castle yard; else the Sunken hall. TIME: a time of day.
const _yard = String.fromEnvironment('ROOM') == 'yard';
const _time = String.fromEnvironment('TIME');

/// WALLS: `rough` or `crumbled` in place of whole ones.
const _walls = String.fromEnvironment('WALLS');

Camera _look(List<double> from, List<double> to, [double fov = 58]) {
  final a = Vector3(from[0], from[1], from[2]);
  final dd = Vector3(to[0], to[1], to[2]) - a;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.05,
  )..position = a;
}

Future<void> _save(ui.Image img, String name) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

const _yardViews = <String, (List<double>, List<double>)>{
  'player': ([-1.0, 2.6, 10.6], [0.5, 2.6, -4]),
  'child_eye': ([0.5, 1.1, 7.0], [-3, 4.5, -9]),
  'walk': ([-8.0, 8.0, -1.0], [2, 5.4, -10.2]),
  'top': ([8.6, 11.0, 10.4], [-3, 0, -4]),
  'outside': ([-17, 13.0, 19], [0, 4, 0]),
  'walls': ([6.0, 9.6, -9.8], [-8.8, 7.0, 10]),
  'pit_edge': ([1.6, 1.9, -1.0], [-0.6, -5, -5.5]),
  'gate': ([1.0, 1.7, 3.5], [-1.2, 2.2, 11]),
};

const _views = <String, (List<double>, List<double>)>{
  // (Behind a child of 1.3 m running in from the door.)
  'player': ([-0.4, 3.0, 9.4], [0.8, 0.9, -2]),
  'child_eye': ([0.0, 1.1, 4.4], [-0.3, 0.1, -4]),
  'pit_edge': ([-0.3, 1.9, 3.6], [-0.2, -5, -1.5]),
  'pool': ([-1.8, 2.6, 7.2], [-5.6, -0.6, 0]),
  'ledges': ([-2.5, 3.0, 5.5], [6.0, 2.2, -4]),
  'top': ([-6.0, 7.0, -8.0], [1.5, -2.0, 2.0]),
  'down_pit': ([0.0, 3.2, 1.2], [-0.2, -9, -1.8]),
  'in_pit': ([0.8, -7.4, 1.2], [-1.6, -1.0, -4]),
  'under_water': ([-5.6, -1.6, 0.5], [-5.6, -0.4, 5]),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GpuRenderer.prepare);
  test('heights sheet', () async {
    var d = _yard ? castleYardSample : sunkenHallSample;
    if (_walls == 'rough') d = repairRoom(d.copyWith(rough: true));
    if (_walls == 'crumbled') d = repairRoom(d.copyWith(crumbled: true));
    if (_time.isNotEmpty) d = withTimeOfDay(d, DayTime.values.byName(_time));
    // ignore: avoid_print
    print(
      '${d.pits.length} pits, ${d.decks.length} decks, stairs '
      '${[for (final k in d.decks) k.stairs.length]} pool '
      '${[for (final p in d.pits) p.stairs.length]}, ${d.objects.length} things',
    );
    final bytes = exportRoomGlb(d);
    final file = (await loadGltfModel(bytes)).node;
    final view = await instantiateRoom(buildRoomModel(d));
    final real = await instantiateRoom(
      buildRoomModel(d.copyWith(style: RoomStyle.realistic)),
    );
    for (final (kind, root, lights, renderer, options) in [
      ('file', file, const <PointLight>[], GpuRenderer(), RenderOptions.clean),
      ('gpu', view.root, view.lights, GpuRenderer(), RenderOptions()),
      ('classic', view.root, view.lights, Renderer(), RenderOptions()),
      ('real', real.root, real.lights, GpuRenderer(), RenderOptions.clean),
    ]) {
      if (_only.isNotEmpty && !_only.split(',').contains(kind)) continue;
      final s = Scene(
        sky: 0xFF101014,
        ambient: roomAmbient,
        sunDirection: roomSunDirection,
        sunColor: roomSunColour,
        fogNear: 60,
        fogFar: 90,
      );
      if (d.hasSky) roomSkyOn(s, d);
      s.root.add(root);
      s.lights.addAll(lights);
      for (final e in (_yard ? _yardViews : _views).entries) {
        final eye = Vector3(e.value.$1[0], e.value.$1[1], e.value.$1[2]);
        if (kind == 'gpu' || kind == 'classic') {
          view.skyAt(eye, options.drawDistance);
        } else if (kind == 'real') {
          real.skyAt(eye, options.drawDistance);
        }
        await _save(
          await renderer.renderImage(
            s,
            _look(e.value.$1, e.value.$2),
            options,
            width: _w,
            height: _w * 5 ~/ 8,
          ),
          '${kind}_${e.key}',
        );
      }
      s.root.children.remove(root);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
