// First-design sheets of the forest and the industrial district (room_kit's
// forest_props.dart, industrial_props.dart, forest_sample.dart and
// industrial_sample.dart; master list step 10j8), everything read back
// from the exported area .glb and drawn by the GPU renderer with a kei car
// (from its own .glb) for scale.
//   MODE=forest | industrial | all; PART=pieces | area | all.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/forest_industrial_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/forest_sample.dart';
import 'package:room_kit/src/industrial_sample.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'all');
const _part = String.fromEnvironment('PART', defaultValue: 'all');

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 13,
  double width = 1800,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(ui.ParagraphConstraints(width: width));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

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

Future<ui.Image> _shot(Scene s, Camera cam, double w, double h) =>
    _renderer.renderImage(
      s,
      cam,
      const RenderOptions(drawDistance: 260),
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

/// A flat yard with [things] (type, x, z in metres from its back left
/// corner: its middle; turn, colourway) on it.
RoomDesign _yard(
  String name,
  int w,
  int dp,
  String floor,
  List<(String, double, double, int, String?)> things,
) {
  final base = RoomDesign(
    name: name,
    width: w,
    depth: dp,
    floor: floor,
    outdoor: true,
    sky: 0xFF8CC0EC,
  );
  var d = base.copyWith(terrain: () => RoomTerrain.flat(base));
  for (final (type, x, z, turn, way) in things) {
    final (fw, fd) = roomObjectType(type)!.footprint(turn);
    final (next, why) = placeObject(
      d,
      type,
      (x * 2 - fw / 2).round(),
      (z * 2 - fd / 2).round(),
      turn,
    );
    if (next == null) {
      // ignore: avoid_print
      print('NOT PLACED $type: $why');
      continue;
    }
    d = next;
    if (way != null) {
      d = d.withObject(d.objects.last.copyWith(colourway: () => way));
    }
  }
  return d;
}

/// One picture: its label, the eye, what it looks at, the field of
/// view, whether at night, and the cars in it (x, y, z, yaw).
class _View {
  _View(this.label, this.eye, this.to, {this.fov = 62, this.night = false});
  final String label;
  final Vector3 eye, to;
  final double fov;
  final bool night;
  final cars = <(Vector3, double)>[];

  /// From above: no haze.
  bool top = false;
}

/// The chase view [s] metres along [d]'s street [street]: a car in its
/// lane, the camera low behind it looking down the road ([back]: the
/// other way along it).
_View _chase(
  RoomDesign d,
  String street,
  double s,
  String label, {
  bool night = false,
  bool back = false,
  double behind = 6.5,
  double up = 2.3,
}) {
  final net = streetNetOf(d);
  final i = net.streets.indexWhere((x) => x.id == street);
  var (x, z, fx, fz) = net.frameAt(i, s);
  if (back) (fx, fz) = (-fx, -fz);
  // (The car in the lane on its own left of the middle.)
  final cx = x + fz * 1.6, cz = z - fx * 1.6;
  final y = groundHeight(d, cx, cz);
  final ex = cx - fx * behind, ez = cz - fz * behind;
  final v = _View(
    label,
    Vector3(ex, math.max(groundHeight(d, ex, ez), y) + up, ez),
    Vector3(
      cx + fx * 14,
      groundHeight(d, cx + fx * 14, cz + fz * 14) + 1.6,
      cz + fz * 14,
    ),
    night: night,
  );
  v.cars.add((Vector3(cx, y, cz), math.atan2(fx, fz)));
  return v;
}

Future<void> _sheet(
  String file,
  String title,
  List<(RoomDesign, List<_View>)> groups, {
  int cols = 2,
  double vw = 900,
  double vh = 520,
}) async {
  final n = groups.fold<int>(0, (a, g) => a + g.$2.length);
  final rows = (n / cols).ceil();
  final w = cols * vw, h = 70 + rows * (vh + 30.0);
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF2E3036),
  );
  _text(c, title, 12, 10, width: w - 24, size: 15);
  var i = 0;
  for (final (d, views) in groups) {
    final glb = exportRoomGlb(d);
    final j = _json(glb);
    final node = (await loadGltfModel(glb, name: 'area')).node;
    final nightD = withTimeOfDay(d, DayTime.night);
    Node? nightNode;
    Map<String, Object?>? nightJ;
    for (final v in views) {
      Scene s;
      Node shown;
      if (v.night) {
        if (nightNode == null) {
          final g = exportRoomGlb(nightD);
          nightJ = _json(g);
          nightNode = (await loadGltfModel(g, name: 'night')).node;
        }
        shown = nightNode;
        s = _sceneOf(nightD)..lights.addAll(_lightsOf(nightJ!));
      } else {
        shown = node;
        s = _sceneOf(d);
      }
      if (v.top) {
        s
          ..fogNear = 400
          ..fogFar = 900;
      }
      s.root.add(shown);
      for (final (at, yaw) in v.cars) {
        s.root.add(await _car(at, yaw));
      }
      final x = (i % cols) * vw, y = 70 + (i ~/ cols) * (vh + 30.0);
      final im = await _shot(s, _look(v.eye, v.to, v.fov), vw - 8, vh);
      c.drawImage(im, ui.Offset(x + 4, y + 22), ui.Paint());
      _text(c, v.label, x + 6, y + 2, width: vw - 12);
      s.root.children.clear();
      i++;
    }
    // ignore: avoid_print
    print(
      '${d.name}: ${d.objects.length} objects, '
      '${(j['nodes']! as List).length} nodes, ${glb.length ~/ 1024} KB',
    );
  }
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$file').writeAsBytesSync(png!.buffer.asUint8List());
}

_View _top(String label, {double height = 118, bool night = false}) => _View(
  label,
  Vector3(0, height, 52),
  Vector3(0, 0, 4),
  fov: 52,
  night: night,
)..top = true;

void main() {
  testWidgets('forest and industrial areas', (tester) async {
    await tester.runAsync(() async {
      await _fonts();
      await GpuRenderer.prepare();
      final pieces = _part != 'area', area = _part != 'pieces';
      if (_mode != 'industrial') {
        if (pieces) {
          final p = _yard('Forest pieces', 140, 60, 'phGrass', const [
            ('ntfCedarWall', 6.0, 8.0, 0, null),
            ('ntfCedarWall', 14.0, 8.0, 0, null),
            ('ntfVerge', 6.0, 11.0, 0, null),
            ('ntfVerge', 14.0, 11.0, 0, null),
            ('ntfCedarGrove', 23.0, 8.0, 0, null),
            ('ntfRockFace', 32.0, 8.0, 0, null),
            ('ntfRockFaceShort', 38.0, 8.0, 0, null),
            ('rdTunnelMouth', 48.0, 12.0, 0, null),
            ('rdTunnelBore', 48.0, 7.0, 0, null),
            ('ntfCedar', 55.5, 9.0, 0, null),
            ('ntfCedarStand', 60.5, 7.0, 0, null),
            ('ntfCedarGiant', 65.5, 15.0, 0, null),
            ('frShrine', 60.0, 16.0, 0, null),
            ('ntfLog', 61.0, 20.0, 0, null),
          ]);
          final a = _View(
            'Cedar wall with undergrowth, cedar grove, cut rock face',
            Vector3(-14, 4.5, 9),
            Vector3(-13, 5.5, -22),
            fov: 66,
          )..cars.add((Vector3(-22, 0, -11), 1.57));
          final b = _View(
            'Tunnel mouth and section; cedar, stand of three, great cedar; '
            'shrine, log',
            Vector3(18, 4.5, 14),
            Vector3(19, 5.5, -22),
            fov: 66,
          )..cars.add((Vector3(13, 0, -13), 0.0));
          // (Linings: along a road's bend and along a line of cells.)
          const lane = RoomDesign(
            name: 'Linings',
            width: 120,
            depth: 110,
            floor: 'phMeadow',
            outdoor: true,
            sky: 0xFF8CC0EC,
          );
          final bend = repairRoom(
            lane.copyWith(
              terrain: () => RoomTerrain.flat(lane),
              streets: [
                const RoomStreet(
                  id: 'lane',
                  points: [(30, 0)],
                  walk: 0,
                  style: StreetStyle.plain,
                  edges: true,
                  crossings: false,
                  pieces: [
                    RoadPiece(length: 14),
                    RoadPiece(
                      kind: RoadPieceKind.curve,
                      radius: 14,
                      angle: -90,
                    ),
                    RoadPiece(length: 22),
                  ],
                ).withLanes(forward: 1, backward: 1, lane: 3.25),
              ],
              linings: const [
                RoomLining(id: 'a', street: 'lane', right: true),
                RoomLining(
                  id: 'b',
                  kind: LiningKind.rock,
                  street: 'lane',
                  from: 0.1,
                  to: 0.9,
                ),
                RoomLining(
                  id: 'c',
                  colourway: 'goldLarch',
                  points: [(96, 100), (70, 84), (40, 92)],
                ),
              ],
            ),
          );
          final c = _View(
            'Linings follow a road round its bend: cedars outside, cut rock '
            'inside',
            Vector3(-15.5, 2.6, -24),
            Vector3(-12, 2.2, -4),
            fov: 70,
          )..cars.add((Vector3(-13.4, 0, -16), 0.0));
          final e = _View(
            'From above: both, and a wall of gold cedars along a line of '
            'cells',
            Vector3(4, 58, 34),
            Vector3(2, 0, -2),
            fov: 58,
          )..top = true;
          await _sheet(
            'forest_pieces.png',
            'FOREST PIECES (step 10j8), read back from the exported .glb, a '
                'kei car for scale.',
            [
              (p, [a, b]),
              (bend, [c, e]),
            ],
          );
        }
        if (area) {
          final f = forestSample;
          // ignore: avoid_print
          print(
            forestSampleMissed.map(
              (k, v) => MapEntry(k, v.length > 300 ? v.substring(0, 300) : v),
            ),
          );
          final counts = <String, int>{};
          for (final o in f.objects) {
            counts[o.type] = (counts[o.type] ?? 0) + 1;
          }
          // ignore: avoid_print
          print(counts);
          await _sheet(
            'forest_area.png',
            'CEDAR PASS (step 10j8): the forest sample area, read back from '
                'its exported .glb (the night row from the same design\'s '
                'night export). Chase views down the road, then from above.',
            [
              (
                f,
                [
                  _chase(f, 'pass', 20, 'Into the first bend'),
                  _chase(f, 'pass', 36, 'The tunnel through the rock spur'),
                  _chase(f, 'pass', 49, 'In the tunnel'),
                  _chase(f, 'pass', 66, 'Out of the tunnel into the hairpin'),
                  _chase(f, 'pass', 104, 'Under the cut rock face'),
                  _chase(f, 'pass', 150, 'Down to the bridge'),
                  _chase(f, 'pass', 36, 'Night: the tunnel', night: true),
                  _chase(
                    f,
                    'pass',
                    104,
                    'Night: the rock face and the shrine',
                    night: true,
                  ),
                  _chase(
                    f,
                    'pass',
                    150,
                    'Up the pass from the bridge',
                    back: true,
                  ),
                  _top('From above (the back edge at the top)'),
                ],
              ),
            ],
          );
        }
      }
      if (_mode != 'forest') {
        if (pieces) {
          final p = _yard('Industrial pieces', 140, 60, 'phConcrete', const [
            ('inCrane', 8.0, 6.0, 0, null),
            ('inTank', 18.0, 8.0, 0, null),
            ('inTank', 22.5, 8.0, 0, 'coral'),
            ('inContainer', 27.5, 6.0, 0, null),
            ('inContainer', 31.0, 6.0, 0, 'teal'),
            ('inYardLight', 34.0, 9.0, 0, null),
            ('inChimney', 38.0, 6.0, 0, null),
            ('inPipeBridge', 49.0, 9.0, 0, null),
            ('inWall', 44.0, 13.0, 0, null),
            ('inWall', 48.0, 13.0, 0, null),
            ('inWall', 52.0, 13.0, 0, 'teal'),
            ('inBarrier', 58.0, 13.0, 0, null),
            ('inBarrier', 60.0, 13.0, 0, null),
            ('inBarrier', 62.0, 13.0, 0, 'hazard'),
            ('inPipeRun', 20.0, 15.0, 0, null),
            ('inDock', 30.0, 17.0, 0, null),
            ('inDuct', 56.0, 9.0, 0, null),
            ('inCabinet', 58.0, 9.0, 0, null),
            ('inWallLamp', 60.0, 9.0, 0, null),
            ('inDuct', 62.0, 9.0, 0, 'coral'),
            ('inCabinet', 64.0, 9.0, 0, 'plum'),
            ('sfUtilityPole', 44.0, 20.0, 0, null),
            ('sfUtilityPole', 62.0, 20.0, 0, null),
          ]).copyWith(wires: true);
          final a = _View(
            'Gantry crane, tanks, containers, floodlight mast, chimney, '
            'pipe run, loading dock',
            Vector3(-14, 6, 20),
            Vector3(-13, 5, -18),
            fov: 70,
          )..cars.add((Vector3(-25, 0, -9), 0.0));
          final b = _View(
            'Chimney, pipe bridge, yard wall, barriers; wall duct, '
            'switchgear, wall lamp; wires from pole to pole',
            Vector3(18, 4.5, 14),
            Vector3(18, 4.5, -20),
            fov: 70,
          )..cars.add((Vector3(24, 0, -12), 1.57));
          await _sheet(
            'industrial_pieces.png',
            'INDUSTRIAL PIECES (step 10j8), read back from the exported '
                '.glb, a kei car for scale.',
            [
              (p, [a, b]),
            ],
          );
        }
        if (area) {
          final w = industrialSample;
          // ignore: avoid_print
          print(industrialSampleMissed);
          await _sheet(
            'industrial_area.png',
            'THE WORKS (step 10j8): the industrial sample area, read back '
                'from its exported .glb (the night row from the same '
                'design\'s night export). Chase views down its roads, then '
                'from above.',
            [
              (
                w,
                [
                  _chase(w, 'works', 6, 'In at the back gate'),
                  _chase(w, 'works', 34, 'Under the pipe bridge'),
                  _chase(w, 'works', 70, 'Under the crane to the harbour end'),
                  _chase(w, 'dock', 12, 'The dock road'),
                  _chase(w, 'dock', 62, 'The dock road past the crossing'),
                  _chase(
                    w,
                    'dock',
                    62,
                    'The dock road, the other way',
                    back: true,
                  ),
                  _chase(w, 'works', 34, 'Night: the pipe bridge', night: true),
                  _chase(w, 'dock', 62, 'Night: the dock road', night: true),
                  _chase(w, 'works', 70, 'Night: under the crane', night: true),
                  _top('From above (the back edge at the top)'),
                  _top(
                    'Night from above: the floodlights\' pools on the roads',
                    height: 80,
                    night: true,
                  ),
                ],
              ),
            ],
          );
        }
      }
    });
  });
}
