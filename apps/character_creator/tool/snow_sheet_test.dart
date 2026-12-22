// Review sheets: the snowy mountain town (master list step 10c, the
// owner's 19 snow photos). MODE picks the sheet:
//   town      the lakeside edge of town with no snow and with snow, by
//             day and by night (lit windows, lamps on)
//   buildings snow on every building type (its roof kind and finish)
//   things    snow on the street, beach and nature objects and the trees
//   ground    every ground under snow, the snow grounds of their own,
//             a frozen lake
//   winter    the winter objects (with Juno for scale, each colourway)
//   scene     a small snowy town at eye height
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/snow_sheet_test.dart --dart-define=MODE=town \
//     --dart-define=OUT=/some/dir   (ONLY=id,id: just those)
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/rooms/room_stage.dart' show roomScene;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart' show visibleBounds;
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'outdoor_fix_sheet_test.dart' show labelFont;
import 'terrain_sheet_test.dart' show sheet;

const _mode = String.fromEnvironment('MODE', defaultValue: 'town');
const _only = String.fromEnvironment('ONLY');

/// The night sky (the Room Creator's "Night").
const nightSky = 0xFF1E2448;

Camera look(Vector3 from, Vector3 at, {double fov = 50}) {
  final f = at - from;
  final flat = math.sqrt(f.x * f.x + f.z * f.z);
  return Camera(
    yaw: math.atan2(-f.x, -f.z),
    pitch: math.atan2(f.y, flat),
    fov: fov,
    near: 0.05,
  )..position = from;
}

/// [d] at night: a night sky, every building's windows lit and every
/// light switched on.
RoomDesign atNight(RoomDesign d) => d.copyWith(
  sky: nightSky,
  buildings: [for (final b in d.buildings) b.copyWith(lit: true)],
  objects: [
    for (final o in d.objects)
      roomObjectType(o.type)?.tags.light != null ? o.withState('on', true) : o,
  ],
);

/// [d] drawn from [cam] ([w] × [h]), Juno (if given) at ([jx], [jz]) on
/// its ground, turned [jt].
Future<ui.Image> shot(
  GpuRenderer r,
  RoomDesign d,
  Camera cam,
  FacetCharacter? juno, {
  double jx = 0,
  double jz = 0,
  double jt = math.pi,
  int w = 720,
  int h = 480,
}) async {
  final v = await instantiateRoom(buildRoomModel(d));
  final scene = roomScene()
    ..fogNear = 4000
    ..fogFar = 5000;
  roomSkyOn(scene, d);
  scene.root.add(v.root);
  v.light(scene);
  if (juno != null) {
    juno.root.position = Vector3(jx, groundHeight(d, jx, jz), jz);
    juno.root.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), jt);
    scene.root.add(juno.root);
  }
  final img = await r.renderImage(
    scene,
    cam,
    RenderOptions.clean,
    width: w,
    height: h,
  );
  if (juno != null) scene.root.children.remove(juno.root);
  v.dispose();
  return img;
}

/// The town sheet: the lakeside edge of town from over the lake and
/// along its street, with no snow and with each depth, by day and night.
Future<void> _townSheet(GpuRenderer r, FacetCharacter juno) async {
  final pics = <(String, ui.Image)>[];
  final town = townEdgeSample;
  final views = [
    ('over the lake', look(Vector3(-4, 9, 24), Vector3(0, 2, -2))),
    ('along the street', look(Vector3(-20, 3.2, 10), Vector3(2, 3, 2))),
    ('from the hill', look(Vector3(16, 14, 26), Vector3(-4, 3, -10))),
  ];
  for (final (vl, cam) in views) {
    for (final night in [false, true]) {
      for (final (label, level) in const [
        ('no snow', 0.0),
        ('Dusting', 0.35),
        ('Deep', 1.0),
      ]) {
        var d = town.copyWith(snow: level);
        if (night) d = atNight(d);
        pics.add((
          'Town $vl, ${night ? 'night' : 'day'}: $label',
          await shot(r, d, cam, juno, jx: -14, jz: 9, jt: 2.2),
        ));
      }
    }
  }
  await sheet('snow_town.png', pics, cols: 3, cw: 720, ch: 480);
}

/// An open snowy plot [cells] square (grass), flat.
RoomDesign plot({int cells = 60, double snow = 1}) {
  var d = RoomDesign(
    name: 'Snowy plot',
    width: cells,
    depth: cells,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFF8CC0EC,
    snow: snow,
  );
  return d.copyWith(terrain: () => RoomTerrain.flat(d));
}

/// A camera at [yaw] round ([x], [z]) and [pitch] down, far enough to see
/// a box [span] across and [tall] high standing at [y].
Camera frame(
  double x,
  double y,
  double z,
  double span,
  double tall,
  double yaw,
  double pitch, {
  double fov = 40,
}) {
  final size = math.max(tall, span) * 0.62;
  final dist = size / math.tan(fov / 2 * math.pi / 180) + span * 0.3;
  final mid = Vector3(x, y + tall / 2, z);
  final dir = Vector3(
    math.sin(yaw) * math.cos(pitch),
    math.sin(-pitch),
    math.cos(yaw) * math.cos(pitch),
  );
  return look(mid + dir * dist, mid, fov: fov);
}

/// Every building type, no snow then deep, from the front-left above.
Future<void> _buildingsSheet(GpuRenderer r) async {
  final pics = <(String, ui.Image)>[];
  for (final type in BuildingType.values) {
    if (_only.isNotEmpty && !_only.split(',').contains(type.name)) continue;
    final base = plot(cells: 80);
    final b0 = type.make('b1', 0, 0);
    final (cx, cz) = b0.cells;
    final b = b0.copyWith(x: 40 - cx ~/ 2, z: 40 - cz ~/ 2);
    final d = repairRoom(base.copyWith(buildings: [b]));
    final m = buildRoomModel(d);
    final part = m.root.all.firstWhere((p) => p.name == 'building_b1');
    final rect = (part.extras['rect'] as List).cast<double>();
    final h = (part.extras['height'] as num).toDouble();
    final span = math.max(rect[2] - rect[0], rect[3] - rect[1]);
    final cam = frame(
      (rect[0] + rect[2]) / 2,
      (part.extras['base'] as num).toDouble(),
      (rect[1] + rect[3]) / 2,
      span,
      h,
      0.6,
      -0.38,
    );
    for (final level in const [0.0, 1.0]) {
      pics.add((
        '${type.label}: ${level == 0 ? 'no snow' : 'deep snow'}',
        await shot(r, d.copyWith(snow: level), cam, null, w: 480, h: 400),
      ));
    }
  }
  await sheet('snow_buildings.png', pics, cols: 4, cw: 480, ch: 400);
}

/// The objects snow is tried on: the street's, the beach's, the nature
/// set's.
List<RoomObjectType> thingTypes() {
  if (_only.isNotEmpty) {
    return [for (final id in _only.split(',')) roomObjectType(id)!];
  }
  return [
    ...streetObjects,
    ...beachObjects,
    for (final t in roomObjects)
      if (t.id.startsWith('nt')) t,
  ];
}

/// Each object alone on a deep snowy plot, from the front-left above.
Future<void> _thingsSheet(GpuRenderer r) async {
  final pics = <(String, ui.Image)>[];
  for (final t in thingTypes()) {
    final b = visibleBounds(objectNode(t))!;
    final span = math.max(b[3] - b[0], b[5] - b[2]);
    final tall = b[4] - math.min(0, b[1]);
    var d = plot(cells: 40);
    final (next, _) = placeObject(d, t.id, 20 - t.w ~/ 2, 20 - t.d ~/ 2, 0);
    if (next == null) {
      pics.add((
        '${t.label}: no room',
        await shot(
          r,
          d,
          look(Vector3(0, 2, 5), Vector3.zero()),
          null,
          w: 300,
          h: 300,
        ),
      ));
      continue;
    }
    d = next;
    final o = d.objects.first;
    final (x, y, z, _) = objectPlacement(d, o);
    final flat = tall < span * 0.5;
    final cam = frame(
      x,
      y + math.min(0, b[1]),
      z,
      span,
      tall,
      0.55,
      flat ? -0.7 : -0.35,
    );
    pics.add((t.label, await shot(r, d, cam, null, w: 300, h: 300)));
  }
  await sheet('snow_things.png', pics, cols: 8, cw: 300, ch: 300);
}

/// Each winter object in each of its colourways on a snowy plot, Juno
/// beside it for scale; the lights by night too.
Future<void> _winterSheet(GpuRenderer r, FacetCharacter juno) async {
  final pics = <(String, ui.Image)>[];
  for (final t in winterObjects) {
    if (_only.isNotEmpty && !_only.split(',').contains(t.id)) continue;
    final b = visibleBounds(objectNode(t))!;
    final span = math.max(b[3] - b[0], b[5] - b[2]) + 1.4;
    final tall = math.max(b[4], 1.75);
    final (placed, problem) = placeObject(
      plot(
        cells: 30,
        snow: double.parse(
          const String.fromEnvironment('SNOW', defaultValue: '0.7'),
        ),
      ),
      t.id,
      15 - t.w ~/ 2,
      15 - t.d ~/ 2,
      0,
    );
    expect(placed, isNotNull, reason: '${t.id}: $problem');
    final base = placed!;
    final o = base.objects.last;
    final (x, y, z, _) = objectPlacement(base, o);
    final jx = x + (b[3] - b[0]) / 2 + 0.55;
    final cam = frame(x + 0.35, y, z, span, tall, 0.45, -0.22);
    final ways = colourwaysOf(t);
    for (final w in ways.take(4)) {
      final d = base.withObject(o.copyWith(colourway: () => w.id));
      pics.add((
        '${t.label}: ${w.label}',
        await shot(r, d, cam, juno, jx: jx, jz: z, jt: 0.4, w: 360, h: 300),
      ));
    }
    if (t.tags.light != null) {
      pics.add((
        '${t.label}: night',
        await shot(
          r,
          atNight(base),
          cam,
          juno,
          jx: jx,
          jz: z,
          jt: 0.4,
          w: 360,
          h: 300,
        ),
      ));
    }
  }
  await sheet('snow_winter.png', pics, cols: 4, cw: 360, ch: 300);
}

/// [f]'s picture tiled two by two.
Future<ui.Image> _tiled(RoomFinish f) {
  final px = f.pixels(), n = f.size;
  final out = Uint32List(n * n * 4);
  for (var y = 0; y < n * 2; y++) {
    for (var x = 0; x < n * 2; x++) {
      out[y * n * 2 + x] = px[(y % n) * n + x % n];
    }
  }
  return imageFromArgb(out, n * 2, n * 2);
}

/// The grounds: each outdoor ground plain, under a dusting, under deep
/// snow, and as a bank's side; the snow grounds of their own; the slushy
/// road at each depth; ice.
Future<void> _groundSheet() async {
  final pics = <(String, ui.Image)>[];
  for (final id in groundFirst) {
    if (snowGroundIds.contains(id)) continue;
    final f = groundFinish(id);
    pics.add((f.label, await _tiled(f)));
    pics.add(('${f.label}: Dusting', await _tiled(snowyGround(id, 0.35))));
    pics.add(('${f.label}: Deep', await _tiled(snowyGround(id, 1))));
    pics.add((
      '${f.label}: bank, deep',
      await _tiled(snowyGround(id, 1, side: true)),
    ));
  }
  for (final f in snowFinishes) {
    pics.add((f.label, await _tiled(f)));
  }
  for (final (name, v) in RoomDesign.snowLevels.skip(1)) {
    pics.add(('Slushy road: $name', await _tiled(slushRoadFinish(v))));
  }
  pics.add(('Frozen lake', await _tiled(iceFinish(0xFF3A7AA8))));
  await sheet('snow_ground.png', pics, cols: 8, cw: 220, ch: 220);
}

/// A small snowy mountain town, made with the outdoor editor's own tools
/// (35 × 35 m): a slushy street across the middle, a log cabin, a house,
/// an inn and a corner shop along its back, pine hills behind, a frozen
/// pond in front with a snowman, and the winter things about.
RoomDesign snowTown() {
  var d = const RoomDesign(
    name: 'Snowy mountain town',
    width: 70,
    depth: 70,
    floor: 'phGrass',
    outdoor: true,
    sky: 0xFFA8C4E0,
    snow: 0.7,
  );
  var t = RoomTerrain.flat(d);
  double px(double x) => x + d.widthM / 2;
  double pz(double z) => z + d.depthM / 2;
  for (var i = 0; i < 5; i++) {
    for (final (x, r) in const [(-12.0, 7.0), (0.0, 6.0), (12.0, 7.0)]) {
      t = t.brush(TerrainTool.raise, px(x), pz(-16), r, 7, base: d.floor) ?? t;
    }
  }
  t = t.eroded(seed: 3);
  d = d.copyWith(terrain: () => t);
  d = repairRoom(
    d.copyWith(
      streets: const [
        RoomStreet(id: 'street1', points: [(0, 40), (69, 40)]),
      ],
      waters: const [
        RoomWater(
          id: 'pond1',
          points: [(22, 60)],
          width: 9,
          length: 5,
          depth: 0.8,
          frozen: true,
        ),
      ],
    ),
  );
  final row = <AreaBuilding>[];
  var x = 1;
  for (final type in const [
    BuildingType.cabin,
    BuildingType.house,
    BuildingType.inn,
    BuildingType.shop,
  ]) {
    final b = type.make('building${row.length + 1}', 0, 0);
    final (cx, cz) = b.cells;
    if (x + cx > d.width - 1) break;
    row.add(b.copyWith(x: x, z: 31 - cz));
    x += cx + 2;
  }
  d = repairRoom(d.copyWith(buildings: row));
  final rnd = math.Random(7);
  void put(String type, double x, double z, [int turn = 0]) {
    for (var i = 0; i < 8; i++) {
      final ox = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 1.6 * i;
      final oz = i == 0 ? 0.0 : (rnd.nextDouble() - 0.5) * 1.6 * i;
      final cx = (px(x + ox) / RoomDesign.cell).floor();
      final cz = (pz(z + oz) / RoomDesign.cell).floor();
      final (next, _) = placeObject(d, type, cx, cz, turn);
      if (next != null) {
        d = next;
        return;
      }
    }
  }

  for (var i = 0; i < 14; i++) {
    put(
      'ntTreePine',
      -16 + rnd.nextDouble() * 32,
      -16.5 + (rnd.nextDouble() - 0.5) * 3,
    );
  }
  for (final (x, z) in const [(-15.0, 13.0), (15.0, 14.0), (-4.0, 16.0)]) {
    put('ntTreePine', x, z);
  }
  for (final (x, z) in const [(-12.0, 6.6), (0.0, 6.6), (12.0, 6.6)]) {
    put('sfLampPost', x, z);
  }
  put('wnSnowman', -14, 11.5);
  put('wnSnowKid', -12.8, 13);
  put('wnSled', -0.5, 10.5, 1);
  put('wnFirewood', -11.5, -3.6);
  put('wnStovePipe', -14.5, -2.5);
  put('wnSkiRack', 6.5, 6.4);
  put('wnStringLights', -3, 7.2);
  put('wnDriftBank', 12, 10.5);
  put('wnDrift', 5, 14);
  put('wnLogPile', 14.5, 16);
  put('wnSnowmanBig', 9, 12.5, 3);
  return d;
}

/// The snowy town at eye height: down the street, by the pond, across
/// the street, at the cabin, by day and by night.
Future<void> _sceneSheet(GpuRenderer r, FacetCharacter juno) async {
  final pics = <(String, ui.Image)>[];
  final town = snowTown();
  final views = [
    (
      'down the street',
      look(Vector3(-15, 1.6, 7), Vector3(4, 1.8, 2)),
      -10.0,
      6.0,
      1.9,
    ),
    (
      'by the pond',
      look(Vector3(2, 1.6, 15.5), Vector3(-6, 2.2, 2)),
      -1.0,
      12.5,
      2.4,
    ),
    (
      'across the street',
      look(Vector3(13, 1.6, 15), Vector3(-6, 3.5, -12)),
      9.5,
      11.0,
      0.6,
    ),
    (
      'at the cabin',
      look(Vector3(-7.5, 1.6, 4.5), Vector3(-14, 1.8, -5)),
      -11.0,
      1.5,
      2.6,
    ),
  ];
  for (final (vl, cam, jx, jz, jt) in views) {
    for (final night in [false, true]) {
      final d = night ? atNight(town) : town;
      pics.add((
        'Snowy town $vl, ${night ? 'night' : 'day'}',
        await shot(r, d, cam, juno, jx: jx, jz: jz, jt: jt),
      ));
    }
  }
  await sheet('snow_scene.png', pics, cols: 2, cw: 720, ch: 480);
}

void main() {
  testWidgets('snow sheet', (tester) async {
    await tester.runAsync(() async {
      await labelFont();
      await GpuRenderer.prepare();
      final r = GpuRenderer();
      final juno = await instantiateFacet(
        FacetModel.build(junoDesign.toSpec()),
      );
      switch (_mode) {
        case 'buildings':
          await _buildingsSheet(r);
        case 'things':
          await _thingsSheet(r);
        case 'ground':
          await _groundSheet();
        case 'winter':
          await _winterSheet(r, juno);
        case 'scene':
          await _sceneSheet(r, juno);
        default:
          await _townSheet(r, juno);
      }
    });
  }, timeout: const Timeout(Duration(minutes: 40)));
}
