// Before/after pictures of three looks of the outdoor areas (master list
// 10j9): the hill a road tunnels through, the floodlights' pools seen
// from a car, and where a road or a path meets the ground beside it;
// every outdoor sample area, each read back from its exported .glb and
// drawn by the GPU renderer, the camera low behind a kei car.
//   SET=forest,works,townedge,townstreets,roads,track,meadow,beach,snow
//   (or all); one PNG a view into OUT.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/outdoor_looks_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'beach_sheet_test.dart' as beach show beachTown;
import 'snow_sheet_test.dart' as snow show snowTown;

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _set = String.fromEnvironment('SET', defaultValue: 'all');

Map<String, Object?> _json(Uint8List glb) {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

Vector3 _v(List p) => Vector3(
  (p[0] as num).toDouble(),
  (p[1] as num).toDouble(),
  (p[2] as num).toDouble(),
);

Uint8List? _carGlb;

Future<Node> _car(Vector3 at, double yaw) async {
  final glb = _carGlb ??= exportCarGlb(
    buildCarModel(
      CarKit.repair(
        const CarDesign(
          name: 'kei',
          parts: {'body': 'hotHatch'},
          colors: {'paint': 0xFFE23A5A},
        ),
      ),
    ),
  );
  final n = (await loadGltfModel(glb, name: 'kei')).node;
  n.position = at;
  n.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
  return n;
}

Camera _look(Vector3 from, Vector3 to, double fov) {
  final dd = to - from;
  return Camera(
    yaw: math.atan2(-dd.x, -dd.z),
    pitch: math.asin(dd.y / dd.length),
    fov: fov,
    near: 0.1,
  )..position = from;
}

final _renderer = GpuRenderer();

const _drawDistance = 260.0;
const _skyOnly = bool.fromEnvironment('SKY');

Future<ui.Image> _shot(Scene s, Camera cam, double w, double h) =>
    _renderer.renderImage(
      s,
      cam,
      const RenderOptions(drawDistance: _drawDistance),
      width: w.round(),
      height: h.round(),
    );

/// A scene lit and skied as [d] is (its time of day), haze in the
/// distance.
Scene _sceneOf(RoomDesign d) {
  final s = Scene(
    sky: d.sky,
    sunDirection: Vector3(-0.4, -1, -0.3),
    fogNear: 35,
    fogFar: 190,
  );
  roomSkyOn(s, d);
  return s;
}

List<PointLight> _lightsOf(Map<String, Object?> j) {
  final out = <PointLight>[];
  for (final n in (j['nodes']! as List).cast<Map>()) {
    final e = n['extras'];
    if (e is! Map || e['logic'] is! Map) continue;
    final l = (e['logic'] as Map)['light'];
    if (l is! Map) continue;
    if ((e['flags'] as Map?)?['on'] == false) continue;
    final t = ((n['translation'] as List?) ?? const [0, 0, 0]).cast<num>();
    final r = ((n['rotation'] as List?) ?? const [0, 0, 0, 1]).cast<num>();
    final q = Quaternion(
      r[0].toDouble(),
      r[1].toDouble(),
      r[2].toDouble(),
      r[3].toDouble(),
    );
    final hex = (l['colour'] as String).substring(1);
    out.add(
      PointLight(
        position: _v(t) + q.rotated(_v(l['glow'] as List)),
        color: 0xFF000000 | int.parse(hex, radix: 16),
        range: (l['range'] as num).toDouble(),
        intensity: 2.0,
      ),
    );
  }
  return out;
}

/// One picture: its file's name, the eye, what it looks at, whether at
/// night, and the cars in it (place, yaw).
class _View {
  _View(
    this.id,
    this.eye,
    this.to, {
    this.fov = 62,
    this.night = false,
    DayTime? time,
  }) : time = time ?? (night ? DayTime.night : null);
  final String id;
  final Vector3 eye, to;
  final double fov;
  final bool night;

  /// The time of day it is set to (null: as the area is).
  final DayTime? time;

  /// After rain: the area wet, its puddles and shine showing.
  bool wet = false;
  final cars = <(Vector3, double)>[];
}

/// The chase view from ([x], [z]) looking along ([fx], [fz]): a car
/// there, the camera low behind it.
_View _chaseAt(
  RoomDesign d,
  String id,
  double x,
  double z,
  double fx,
  double fz, {
  bool night = false,
  double behind = 6.5,
  double up = 2.3,
  bool car = true,
}) {
  final y = groundHeight(d, x, z);
  final ex = x - fx * behind, ez = z - fz * behind;
  final v = _View(
    id,
    Vector3(ex, math.max(groundHeight(d, ex, ez), y) + up, ez),
    Vector3(
      x + fx * 14,
      groundHeight(d, x + fx * 14, z + fz * 14) + 1.6,
      z + fz * 14,
    ),
    night: night,
  );
  if (car) v.cars.add((Vector3(x, y, z), math.atan2(fx, fz)));
  return v;
}

/// The chase view [s] metres along [d]'s street [street], the car in
/// its lane ([side] metres left of the middle).
_View _chase(
  RoomDesign d,
  String id,
  String street,
  double s, {
  bool night = false,
  bool back = false,
  double side = 1.6,
  double up = 2.3,
}) {
  final net = streetNetOf(d);
  final i = net.streets.indexWhere((x) => x.id == street);
  var (x, z, fx, fz) = net.frameAt(i, s);
  if (back) (fx, fz) = (-fx, -fz);
  return _chaseAt(
    d,
    id,
    x + fz * side,
    z - fx * side,
    fx,
    fz,
    night: night,
    up: up,
  );
}

Future<void> _shots(String area, RoomDesign d, List<_View> views) async {
  if (views.isEmpty) return;
  // (SKY=true: the sky's views only, from the first view's place: the
  // day's, up at its sun, dawn's and dusk's toward their suns, the
  // night's toward its moon.)
  if (_skyOnly) {
    final eye = views.first.eye;
    _View sky(String id, DayTime t, double turn, double height) =>
        _View('sky_$id', eye, eye + skyDirection(turn, height) * 20, time: t);
    views = [
      sky('day', DayTime.day, 20, 14),
      sky('day_sun', DayTime.day, 149, 40),
      sky('dawn', DayTime.dawn, 80, 12),
      sky('dusk', DayTime.dusk, 262, 12),
      sky('night', DayTime.night, 24, 22),
    ];
  }
  // (Each look asked for, built once: its time, dry or wet.)
  final built = <(DayTime?, bool), (RoomDesign, Node, Map<String, Object?>)>{};
  var size = 0;
  Directory(_out).createSync(recursive: true);
  for (final v in views) {
    var look = built[(v.time, v.wet)];
    if (look == null) {
      var at = v.wet ? d.copyWith(wet: 1) : d;
      if (v.time case final t?) at = withTimeOfDay(at, t);
      final g = exportRoomGlb(at);
      if (v.time == null && !v.wet) size = g.length;
      look = built[(v.time, v.wet)] = (
        at,
        (await loadGltfModel(g, name: 'area')).node,
        _json(g),
      );
    }
    final (at, shown, j) = look;
    final s = _sceneOf(at);
    if (v.time?.lightsOn ?? false) s.lights.addAll(_lightsOf(j));
    s.root.add(shown);
    // (The sky round the camera, as a game keeps it: its dome inside
    // how far the view draws.)
    for (final n in (j['nodes']! as List).cast<Map>()) {
      if (n['name'] != skyNode) continue;
      final r = ((n['extras'] as Map)['radius'] as num).toDouble();
      void place(Node node) {
        if (node.name == skyNode) {
          node
            ..position = v.eye.clone()
            ..scale = Vector3.all(_drawDistance * skyDomeFar / r);
        }
        node.children.forEach(place);
      }

      place(shown);
    }
    for (final (at, yaw) in v.cars) {
      s.root.add(await _car(at, yaw));
    }
    final im = await _shot(s, _look(v.eye, v.to, v.fov), 880, 520);
    final png = await im.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/${area}_${v.id}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
    s.root.children.clear();
  }
  // ignore: avoid_print
  print('$area: ${size ~/ 1024} KB');
}

/// [v] after rain, its file's name ending `_wet`.
_View _wet(_View v) {
  final w = _View('${v.id}_wet', v.eye, v.to, fov: v.fov, night: v.night)
    ..wet = true;
  w.cars.addAll(v.cars);
  return w;
}

bool _want(String s) => _set == 'all' || _set.split(',').contains(s);

void main() {
  testWidgets('outdoor looks', (tester) async {
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      if (_want('forest')) {
        final f = forestSample;
        await _shots('forest', f, [
          _chase(f, 'hump_day', 'pass', 36),
          _chase(f, 'hump_night', 'pass', 36, night: true),
          _chase(f, 'hump_high', 'pass', 26, up: 9),
          _chase(f, 'hump_far', 'pass', 66, back: true),
          () {
            final net = streetNetOf(f);
            final (ax, az, _, _) = net.frameAt(0, 24);
            final (bx, bz, _, _) = net.frameAt(0, 49);
            return _View(
              'hump_top',
              Vector3(ax, groundHeight(f, ax, az) + 17, az),
              Vector3(bx, groundHeight(f, bx, bz) + 7, bz),
            );
          }(),
          _chase(f, 'edge_bend', 'pass', 20),
          _chase(f, 'edge_chute_top', 'pass', 4),
          _chase(f, 'edge_chute_foot', 'pass', 146),
          _chase(f, 'edge_chute_back', 'pass', 158, back: true),
          _chase(f, 'edge_shrine', 'pass', 104),
          _chase(f, 'edge_shrine_night', 'pass', 104, night: true),
          _wet(_chase(f, 'edge_shrine_night', 'pass', 104, night: true)),
          _wet(_chase(f, 'edge_shrine', 'pass', 104)),
        ]);
      }
      if (_want('works')) {
        final w = industrialSample;
        final masts = [
          for (final l in _lightsOf(
            _json(exportRoomGlb(withTimeOfDay(w, DayTime.night))),
          ))
            if (l.position.y > 7) l.position,
        ];
        final net = streetNetOf(w);
        final views = <_View>[];
        for (final (k, st) in const ['works', 'dock'].indexed) {
          final i = net.streets.indexWhere((x) => x.id == st);
          var n = 0;
          for (var s = 10.0; s < net.length(i) - 4 && n < 2; s += 1) {
            final (x, z, _, _) = net.frameAt(i, s);
            if (masts.any(
              (m) => (m.x - x) * (m.x - x) + (m.z - z) * (m.z - z) < 36,
            )) {
              views.add(_chase(w, 'flood_${st}_$n', st, s - 9, night: true));
              views.add(_chase(w, 'floodday_${st}_$n', st, s - 9));
              n++;
              s += 12;
            }
          }
          if (k == 0) {
            views.add(_chase(w, 'night_pipe', st, 34, night: true));
          }
        }
        views.add(
          _View(
            'flood_top',
            Vector3(0, 80, 52),
            Vector3(0, 0, 4),
            fov: 52,
            night: true,
          ),
        );
        views.add(_chase(w, 'edge_yard', 'works', 20));
        views.add(_wet(_chase(w, 'edge_yard', 'works', 20)));
        views.add(_wet(_chase(w, 'night_pipe', 'works', 34, night: true)));
        views.add(_chase(w, 'night_dock', 'dock', 14, night: true));
        views.add(_wet(_chase(w, 'night_dock', 'dock', 14, night: true)));
        await _shots('works', w, views);
      }
      if (_want('townedge')) {
        final d = townEdgeSample;
        await _shots('townedge', d, [
          _chase(d, 'edge_a', 'street1', 10),
          _chase(d, 'edge_b', 'street1', 40, back: true),
          _chase(d, 'night', 'street1', 10, night: true),
          _chase(d, 'night_b', 'street1', 40, night: true, back: true),
          _wet(_chase(d, 'edge_a', 'street1', 10)),
          _wet(_chase(d, 'night', 'street1', 10, night: true)),
          _wet(_chase(d, 'night_b', 'street1', 40, night: true, back: true)),
        ]);
      }
      if (_want('townstreets')) {
        final d = townStreetsSample;
        await _shots('townstreets', d, [
          _chase(d, 'edge_west', 'west', 8),
          _chase(d, 'edge_south', 'south', 8),
          _chase(d, 'night_east', 'east', 8, night: true),
          _chase(d, 'night_west', 'west', 8, night: true),
          _wet(_chase(d, 'edge_south', 'south', 8)),
          _wet(_chase(d, 'night_east', 'east', 8, night: true)),
          _wet(_chase(d, 'night_west', 'west', 8, night: true)),
          _chase(d, 'day_east', 'east', 8),
          _wet(_chase(d, 'day_east', 'east', 8)),
        ]);
      }
      if (_want('roads')) {
        final d = roadSample;
        await _shots('roads', d, [
          _chase(d, 'edge_hw', 'hw', 30),
          _chase(d, 'edge_hw_side', 'hw', 60, side: 6.5),
          _chase(d, 'edge_main', 'main', 16),
          _chase(d, 'night_hw', 'hw', 30, night: true),
          _chase(d, 'night_main', 'main', 16, night: true),
          _chase(d, 'night_town', 'town', 12, night: true),
          _wet(_chase(d, 'night_hw', 'hw', 30, night: true)),
          _wet(_chase(d, 'night_town', 'town', 12, night: true)),
          _wet(_chase(d, 'edge_main', 'main', 16)),
        ]);
        final x = interchangeSample;
        await _shots('interchange', x, [
          _chase(x, 'edge_hw', 'hw', 20),
          _chase(x, 'edge_slip', 'nb_off', 14, side: 0.5),
          _chase(x, 'night_hw', 'hw', 20, night: true),
          _chase(x, 'night_cross', 'cross', 16, night: true),
        ]);
      }
      if (_want('track')) {
        final d = trackSample;
        final l = trackLinesOf(d).first;
        final views = <_View>[];
        for (final (k, i) in const [4, 60, 140].indexed) {
          final a = l.samples[i % l.samples.length];
          final b = l.samples[(i + 2) % l.samples.length];
          final (ax, _, az) = a.at(-a.width / 2 + 2.2);
          final (bx, _, bz) = b.at(-b.width / 2 + 2.2);
          final len = math.sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
          views.add(
            _chaseAt(d, 'edge_$k', ax, az, (bx - ax) / len, (bz - az) / len),
          );
          views.add(
            _chaseAt(
              d,
              'night_$k',
              ax,
              az,
              (bx - ax) / len,
              (bz - az) / len,
              night: true,
            ),
          );
        }
        await _shots('track', d, views);
      }
      if (_want('meadow')) {
        final d = meadowHollowSample;
        await _shots('meadow', d, [
          _chaseAt(d, 'edge_trail', -6, 4, 0.5, -0.86, car: false),
          _chaseAt(d, 'edge_gravel', -8, -10, 0, -1, car: false),
        ]);
      }
      if (_want('beach')) {
        final d = beach.beachTown();
        await _shots('beach', d, [
          _chase(d, 'edge_a', 'street1', 10),
          _chase(d, 'edge_b', 'street1', 40, back: true),
          _chase(d, 'night', 'street1', 10, night: true),
        ]);
      }
      if (_want('snow')) {
        final d = snow.snowTown();
        await _shots('snow', d, [
          _chase(d, 'edge_a', 'street1', 8),
          _chase(d, 'night', 'street1', 8, night: true),
        ]);
      }
    });
    // (Every area at every time: longer than a test's ten minutes.)
  }, timeout: const Timeout(Duration(minutes: 45)));
}
