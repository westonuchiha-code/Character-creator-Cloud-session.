// The sky tracks for review: the sample (sky_track_sample.dart) in each
// look, by day and by night, from the side, from below and from the
// driver's seat; every colourway; what holds it up; rain, snow and the
// realistic look.
//
//   flutter test --no-pub --enable-impeller --enable-flutter-gpu \
//     tool/sky_track_sheet_test.dart --dart-define=OUT=<dir> \
//     --dart-define=MODE=looks,colours,supports,weather
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/sky');
const _mode = String.fromEnvironment('MODE', defaultValue: 'looks');
const _w = 760, _h = 500;

RoomDesign _with(TrackSky sky, {DayTime? time, RoomDesign? base}) {
  final d = (base ?? skyTrackSample).copyWith(
    tracks: [sampleSkyTrack.copyWith(sky: sky)],
  );
  return time == null ? d : withTimeOfDay(d, time);
}

TrackSky _sky(
  TrackSkyLook look, [
  int colours = 0,
  TrackSupport support = TrackSupport.balloons,
]) {
  final c = trackSkyColourways[look]![colours];
  return TrackSky(
    look: look,
    deck: c.deck,
    second: c.second,
    edge: c.edge,
    support: support,
    height: 33,
  );
}

/// A camera at [from] looking at [to].
Camera _look(Vector3 from, Vector3 to, double fov) {
  final f = (to - from).normalized();
  final c = Camera(
    yaw: 0,
    pitch: math.asin(f.y.clamp(-1.0, 1.0)),
    fov: fov,
    near: 0.2,
  );
  // (Its yaw by trying: whichever way the engine turns.)
  var best = -2.0, yaw = 0.0;
  for (var k = 0; k < 7200; k++) {
    c.yaw = k * math.pi / 3600;
    final d = c.forward.dot(f);
    if (d > best) {
      best = d;
      yaw = c.yaw;
    }
  }
  c
    ..yaw = yaw
    ..position = from;
  return c;
}

Camera _view(RoomDesign d, String v) {
  final l = trackLinesOf(d).single;
  Vector3 on(double s, double o, double up) {
    final (x, y, z) = l.sampleAt(s).at(o);
    return Vector3(x, y + up, z);
  }

  return switch (v) {
    'side' => _look(Vector3(88, 40, 78), Vector3(0, 13, -4), 42),
    'below' => _look(Vector3(6, 2.5, 20), Vector3(20, 22, -30), 62),
    'drive' => _look(on(108, 0, 2.6), on(132, 0, 0.4), 62),
    'start' => _look(on(8, 0, 3.4), on(44, 0, 0), 58),
    'close' => _look(on(40, 13, 2.2), on(52, 0, -0.6), 55),
    _ => _look(on(200, 16, 5), on(226, 0, 0), 60),
  };
}

final _r = GpuRenderer();

Future<ui.Image> _shot(RoomDesign d, String view, RenderOptions o) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final (ambient, sun) = outdoorLight(d);
  final cam = _view(d, view);
  v.skyAt(cam.position, 900);
  final scene = Scene(
    sky: d.sky,
    ambient: ambient,
    sunDirection: roomSunDirection,
    sunColor: sun,
    fogColor: d.skyFade?.horizon ?? d.sky,
    fogNear: 260,
    fogFar: 900,
  )..root.add(v.root);
  v.light(scene);
  final img = await _r.renderImage(scene, cam, o, width: _w, height: _h);
  v.dispose();
  return img;
}

Future<void> _sheet(
  String name,
  List<(String, RoomDesign, String, RenderOptions)> shots,
  int cols,
) async {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec)
    ..drawColor(const ui.Color(0xFF26262C), ui.BlendMode.src);
  for (final (i, (label, d, view, o)) in shots.indexed) {
    final img = await _shot(d, view, o);
    final x = (i % cols) * (_w + 6.0), y = (i ~/ cols) * (_h + 30.0);
    c.drawImage(img, ui.Offset(x, y), ui.Paint());
    final p =
        (ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'S', fontSize: 18))
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF4F0E4)))
              ..addText(label))
            .build()
          ..layout(const ui.ParagraphConstraints(width: _w + 0.0));
    c.drawParagraph(p, ui.Offset(x + 6, y + _h + 3));
  }
  final img = await rec.endRecording().toImage(
    cols * (_w + 6) - 6,
    ((shots.length + cols - 1) ~/ cols) * (_h + 30),
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  test('sky track sheets', () async {
    final f = File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf');
    if (f.existsSync()) {
      await ui.loadFontFromList(f.readAsBytesSync(), fontFamily: 'S');
    }
    expect(await GpuRenderer.prepare(), isTrue);
    final clean = RenderOptions.clean.copyWith(drawDistance: 320);
    final modes = _mode.split(',');
    if (modes.contains('looks')) {
      for (final k in TrackSkyLook.values) {
        await _sheet(k.name, [
          for (final (t, tn) in [
            (DayTime.day, 'day'),
            (DayTime.night, 'night'),
          ])
            for (final v in ['side', 'drive', 'below', 'close'])
              ('${k.label}, $tn', _with(_sky(k), time: t), v, clean),
        ], 4);
      }
    }
    if (modes.contains('colours')) {
      await _sheet('colours', [
        for (final k in TrackSkyLook.values)
          for (final (i, c) in trackSkyColourways[k]!.indexed)
            (
              '${k.label}: ${c.label}',
              _with(_sky(k, i), time: DayTime.day),
              'close',
              clean,
            ),
      ], 5);
    }
    if (modes.contains('supports')) {
      await _sheet('supports', [
        for (final (i, s) in TrackSupport.values.indexed)
          (
            s.label,
            _with(_sky(TrackSkyLook.values[i], 0, s), time: DayTime.day),
            'side',
            clean,
          ),
      ], 2);
    }
    if (modes.contains('weather')) {
      final snow = skyTrackSample.copyWith(snow: 0.8);
      final rain = skyTrackSample.copyWith(wet: 0.8);
      final real = skyTrackSample.copyWith(style: RoomStyle.realistic);
      await _sheet('weather', [
        for (final (n, b) in [
          ('snow', snow),
          ('rain', rain),
          ('realistic', real),
        ])
          for (final k in TrackSkyLook.values)
            (
              '${k.label}, $n',
              _with(_sky(k), time: DayTime.day, base: b),
              'close',
              clean,
            ),
        for (final k in TrackSkyLook.values)
          (
            '${k.label}, PS1 look',
            _with(_sky(k), time: DayTime.dusk),
            'side',
            const RenderOptions(drawDistance: 320),
          ),
      ], 4);
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
