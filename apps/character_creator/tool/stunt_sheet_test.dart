// Review sheets of the ramps and road blocks (room_kit's stunt_props.dart,
// the chain-link fence in fence_props.dart, road_stunts.dart; master list
// step 10j5, step 3), everything read back from the exported area .glb and
// set to each state as a game would (`*_state_*` nodes by `shownIn`),
// drawn by the GPU renderer with a kei car (from its own .glb) for scale.
//   MODE=states: each ramp and road block in each of its states.
//   MODE=street: a street with a ramp, a closed road and a shortcut.
//   MODE=all: both.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/stunt_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=all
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

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _mode = String.fromEnvironment('MODE', defaultValue: 'all');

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

/// Shows each fence panel under [n] in [state] (its own `*_state_*`
/// nodes by the states in their names), as a game does.
void _setState(Node n, String state) {
  final i = n.name.indexOf('_state_');
  if (i > 0) {
    n.visible = n.name.substring(i + 7).split('+').contains(state);
  }
  for (final c in n.children) {
    _setState(c, state);
  }
}

Uint8List? _carGlb;

Future<Node> _car(Vector3 at, double yaw) async {
  final glb = _carGlb ??= exportCarGlb(
    buildCarModel(
      CarKit.repair(
        const CarDesign(
          name: 'kei',
          parts: {'body': 'hotHatch'},
          colors: {'paint': 0xFF2E5CC8},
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
      const RenderOptions(drawDistance: 200),
      width: w.round(),
      height: h.round(),
    );

Scene _scene(RoomDesign d) => Scene(
  sky: d.sky,
  ambient: 0xFFB0B4BC,
  sunDirection: Vector3(-0.4, -1, -0.3),
  fogColor: d.sky,
  fogNear: 70,
  fogFar: 220,
);

Future<void> _save(ui.PictureRecorder rec, double w, double h, String n) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$n').writeAsBytesSync(png!.buffer.asUint8List());
}

ui.Canvas _start(ui.PictureRecorder rec, double w, double h) {
  final c = ui.Canvas(rec);
  c.drawRect(
    ui.Rect.fromLTWH(0, 0, w, h),
    ui.Paint()..color = const ui.Color(0xFF2E3036),
  );
  return c;
}

/// The world-space bounds of what [n] shows.
(Vector3, Vector3) _bounds(Node n) {
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  n.visit(Matrix4.identity(), (m, w) {
    final mesh = m.mesh;
    if (mesh == null) return;
    final ps = mesh.positions;
    for (var i = 0; i < ps.length; i += 3) {
      final p = w.transformed3(Vector3(ps[i], ps[i + 1], ps[i + 2]));
      lo.setValues(
        math.min(lo.x, p.x),
        math.min(lo.y, p.y),
        math.min(lo.z, p.z),
      );
      hi.setValues(
        math.max(hi.x, p.x),
        math.max(hi.y, p.y),
        math.max(hi.z, p.z),
      );
    }
  });
  return (lo, hi);
}

List<Object?> pts0(Map<String, Object?> cut) => cut['points']! as List;

/// How far along shortcut [cut] its point [k] is (metres).
double _len(Map<String, Object?> cut, int k) {
  final ps = pts0(cut).cast<List>();
  var l = 0.0;
  for (var i = 0; i < k; i++) {
    final a = ps[i].cast<num>(), b = ps[i + 1].cast<num>();
    l += math.sqrt(math.pow(b[0] - a[0], 2) + math.pow(b[2] - a[2], 2));
  }
  return l;
}

Node? _find(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    final f = _find(c, name);
    if (f != null) return f;
  }
  return null;
}

RoomDesign _flat(String name) {
  final base = RoomDesign(
    name: name,
    width: 40,
    depth: 40,
    floor: 'phAsphalt',
    outdoor: true,
  );
  return base.copyWith(terrain: () => RoomTerrain.flat(base));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('states sheet', skip: !on('states'), () async {
    // (Each model alone in the middle of a flat lot, read back from the
    // export and set to each of its states.)
    final cells = <(String, String, String?, bool)>[];
    for (final (id, ramp) in const [
      ('rpPlank', true),
      ('rpSteel', true),
      ('rpDirt', true),
      ('rpRoadEnd', true),
      ('cbBarrier', false),
      ('cbHoarding', false),
      ('cbCrates', false),
    ]) {
      final t = roomObjectType(id)!;
      for (final s in t.tags.stateList ?? const <String?>[null]) {
        cells.add((id, t.label, s, ramp));
      }
    }
    for (final (id, s) in const [
      ('fcChain', 'intact'),
      ('fcChain', 'leaning'),
      ('fcChain', 'broken'),
      ('fcChainGate', 'intact'),
      ('fcChainGate', 'open'),
      ('fcChainGate', 'broken'),
    ]) {
      cells.add((id, roomObjectType(id)!.label, s, false));
    }
    const cols = 4, cw = 420.0, ch = 300.0, head = 44.0;
    final rows = (cells.length / cols).ceil();
    final w = cw * cols, h = head + ch * rows;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Ramps and road blocks, read back from the area export and set to '
      'each state as a game would; a kei hatch (3.3 m) for scale.',
      12,
      12,
      size: 18,
    );
    for (final (i, (id, label, state, ramp)) in cells.indexed) {
      final fence = id.startsWith('fc');
      final d = _flat('s')
          .copyWith(
            objects: fence
                ? const []
                : [PlacedObject(id: 'o', type: id, x: 34, z: 34)],
            fenceRuns: fence
                ? [
                    RoomFence(
                      id: 'f',
                      kind: FenceKind.chain,
                      gate: id == 'fcChainGate',
                      points: id == 'fcChainGate'
                          ? const [(28, 40), (52, 40)]
                          : const [(32, 40), (48, 40)],
                    ),
                  ]
                : const [],
          )
          .copyWith(width: 80, depth: 80);
      final glb = exportRoomGlb(d.copyWith(terrain: () => RoomTerrain.flat(d)));
      final node = (await loadGltfModel(glb, name: 'c$i')).node;
      String target = 'obj_o';
      if (fence) {
        final runs =
            ((_json(glb)['extras']! as Map)['fenceRuns'] as Map)['runs']
                as List;
        final panels = ((runs.first as Map)['panels'] as List).cast<Map>();
        final mid = id == 'fcChainGate'
            ? panels.firstWhere((p) => p['object'] == 'fcChainGate')
            : panels[panels.length ~/ 2];
        target = mid['node'] as String;
      }
      final obj = _find(node, target)!;
      if (state != null) _setState(obj, state);
      final (lo, hi) = _bounds(obj);
      final mid = (lo + hi)..scale(0.5);
      final size = (hi - lo).length;
      final s = _scene(d)..root.add(node);
      // (Ramps: the car lined up behind it to take the jump; road blocks
      // and fences: the car in front, about to drive through.)
      s.root.add(
        await _car(
          ramp
              ? Vector3(mid.x, 0, lo.z - 2.8)
              : Vector3(mid.x - 2.8, 0, hi.z + 2.4),
          math.pi / 2,
        ),
      );
      final dist = math.max(5.5, size * 1.15);
      // (Ramps from the side, their slope and lip showing.)
      final from = ramp
          ? Vector3(mid.x + dist * 1.1, 1.0 + dist * 0.3, mid.z - 0.6)
          : Vector3(
              mid.x + dist * 0.75,
              1.2 + dist * 0.35,
              mid.z + dist * 0.75,
            );
      final img = await _shot(
        s,
        _look(
          from,
          Vector3(
            mid.x - 0.6,
            lo.y + (hi.y - lo.y) * 0.35,
            ramp ? mid.z - 1.8 : mid.z,
          ),
          50,
        ),
        cw - 8,
        ch - 8,
      );
      final x = (i % cols) * cw, y = head + (i ~/ cols) * ch;
      c.drawImage(img, ui.Offset(x + 4, y + 4), ui.Paint());
      _text(
        c,
        '$label${state == null ? '' : ': $state'}',
        x + 10,
        y + 8,
        size: 14,
      );
    }
    await _save(rec, w, h, 'stunt_states.png');
  });

  test('street sheet', skip: !on('street'), () async {
    // (A street with a ramp on it, closed off past a house by a
    // builder's hoarding, and a shortcut off it through a farm fence and
    // the house, back onto the road beyond the hoarding.)
    final base = RoomDesign(
      name: 'street',
      width: 80,
      depth: 70,
      floor: 'phGrass',
      outdoor: true,
    );
    // (Repaired as the Creator holds it: each object in its start state.)
    final d = repairRoom(
      base.copyWith(
        terrain: () => RoomTerrain.flat(base),
        streets: const [
          RoomStreet(
            id: 'r',
            points: [(4, 46)],
            heading: 90,
            walk: 2,
            pieces: [RoadPiece(length: 36)],
          ),
        ],
        buildings: const [
          AreaBuilding(
            id: 'h',
            x: 44,
            z: 8,
            width: 16,
            depth: 12,
            breakWalls: BreakWalls.all,
          ),
        ],
        fenceRuns: const [
          RoomFence(id: 'f', kind: FenceKind.farm, points: [(4, 28), (76, 28)]),
        ],
        objects: const [
          PlacedObject(id: 'jump', type: 'rpSteel', x: 12, z: 46, turn: 1),
        ],
        closures: const [
          RoomClosure(
            id: 'shut',
            street: 'r',
            kind: ClosureKind.hoarding,
            at: 0.66,
            colourway: 'teal',
          ),
        ],
        paths: const [
          RoomPath(
            id: 'cut',
            points: [(34, 43), (34, 14), (66, 14), (66, 43)],
            width: 4,
            shortcut: true,
          ),
        ],
      ),
    );
    expect(d.objects, hasLength(1));
    final glb = exportRoomGlb(d);
    final ex = _json(glb)['extras']! as Map;
    final ramp = ((ex['ramps']! as List).single as Map).cast<String, Object?>();
    final cut = ((ex['shortcuts']! as List).single as Map)
        .cast<String, Object?>();
    final shut = (((ex['closures']! as Map)['closures'] as List).single as Map)
        .cast<String, Object?>();
    Vector3 v3(Object? l) {
      final p = (l! as List).cast<num>();
      return Vector3(p[0].toDouble(), p[1].toDouble(), p[2].toDouble());
    }

    final blocks = (cut['blocks']! as List).cast<Map>();
    // (A marker post: where the export says something is.)
    Node post(Vector3 at, int colour, [double h = 1.6]) => Node(
      name: 'marker',
      mesh: boxMesh(0.18, h, 0.18),
      material: Surface(color: colour, lit: false),
      position: Vector3(at.x, at.y + h / 2, at.z),
    );
    const w = 1600.0, ph = 820.0, head = 70.0;
    final rec = ui.PictureRecorder();
    const cw = w / 2, chh = 560.0;
    final c = _start(rec, w, head + ph * 2 + chh);
    _text(
      c,
      'A street read back from the area export: a steel ramp on the road, '
      'the road closed by a hoarding past the house, and a shortcut off it '
      'through the farm fence and the house. Posts from the export\'s data: '
      'magenta = where a car leaving the ramp lands (${rampSpeeds.map((v) => '${(v * 3.6).round()}').join('/')} km/h), '
      'yellow = the shortcut\'s line, white = its entry and exit on the '
      'road, red = what stands in its way.',
      12,
      10,
      size: 16,
      width: w - 24,
    );
    const jumpKmh = 72;
    final jump = (ramp['landings']! as List).cast<Map>().firstWhere(
      (l) => l['speedKmh'] == jumpKmh,
    );
    Scene? smashedScene;
    for (final (k, smashed) in const [(0, false), (1, true)]) {
      final node = (await loadGltfModel(glb, name: 'st$k')).node;
      if (smashed) {
        // (The road block smashed, the fence panels and the house walls
        // the shortcut runs through broken open, as a game would.)
        for (final n in (shut['nodes']! as List).cast<String>()) {
          _setState(_find(node, n)!, 'broken');
        }
        for (final b in blocks) {
          if (b['kind'] == 'fence') {
            _setState(_find(node, b['node']! as String)!, 'broken');
          }
          if (b['kind'] == 'building') {
            for (final wn in (b['walls']! as List).cast<String>()) {
              _setState(_find(node, wn)!, 'caved');
            }
          }
        }
      }
      final s = _scene(d)..root.add(node);
      for (final l in (ramp['landings']! as List).cast<Map>()) {
        if (l['clear'] == true) s.root.add(post(v3(l['at']), 0xFFE040C8));
      }
      for (final p in (cut['points']! as List)) {
        s.root.add(post(v3(p), 0xFFF2D034, 0.9));
      }
      for (final e in [cut['entry'], cut['exit']]) {
        s.root.add(post(v3((e! as Map)['road']), 0xFFF8F8F8, 2.4));
      }
      for (final b in blocks) {
        if (b['at'] != null) s.root.add(post(v3(b['at']), 0xFFE03030, 2.0));
      }
      final lip = v3(ramp['lip']), dir = v3(ramp['direction']);
      // (The top of the jump at 72 km/h: v² sin a cos a / g along it.)
      final v = (jumpKmh / 3.6), ang = (ramp['angle']! as num) * math.pi / 180;
      final air =
          lip + dir * (v * v * math.sin(ang) * math.cos(ang) / rampGravity);
      air.y = lip.y + (jump['peak']! as num).toDouble();
      final pts = (cut['points']! as List);
      final onCut = v3(pts[0]) + (v3(pts[1]) - v3(pts[0])) * 0.86;
      if (!smashed) {
        // (A car lined up to take the jump, one stopped at the hoarding.)
        s.root.add(await _car(v3(ramp['foot']) - dir * 3.2, math.pi / 2));
        s.root.add(
          await _car(v3(shut['at']) - v3(shut['way']) * 4.5, math.pi / 2),
        );
      } else {
        // (One in the air off the ramp at 72 km/h, at the top of its
        // jump; one through the broken hoarding; one on the shortcut
        // between the broken fence and the house.)
        s.root.add(await _car(air, math.pi / 2));
        s.root.add(
          await _car(v3(shut['at']) + v3(shut['way']) * 2.0, math.pi / 2),
        );
        s.root.add(await _car(onCut, 0));
        smashedScene = s;
      }
      final img = await _shot(
        s,
        _look(Vector3(-25, 14, 21), Vector3(1, 0, -1), 60),
        w - 8,
        ph - 8,
      );
      final y = head + ph * k;
      c.drawImage(img, ui.Offset(4, y + 4), ui.Paint());
      _text(
        c,
        smashed
            ? 'Smashed through: the hoarding, the fence panels and the house '
                  'walls on the shortcut set to broken / caved; a car in the '
                  'air off the ramp at 72 km/h (the top of its jump, from the '
                  'export\'s angle and peak).'
            : 'As built: everything intact. The shortcut is '
                  '${(-(cut['saves']! as num)).toStringAsFixed(0)} m longer '
                  'than the road between its ends, but the road is closed.',
        14,
        y + 12,
        size: 15,
        width: w - 40,
      );
    }
    // Close up at car height, smashed through: down the shortcut through
    // the broken fence to the house's caved wall; and the car in the air
    // off the ramp, seen from the roadside.
    final fence = blocks.firstWhere((b) => b['kind'] == 'fence');
    final fAt = v3(fence['at']);
    final house = blocks.firstWhere((b) => b['kind'] == 'building');
    final inAt =
        v3(pts0(cut)[1]) +
        (v3(pts0(cut)[2]) - v3(pts0(cut)[1])) *
            ((house['from']! as num).toDouble() - _len(cut, 1)) /
            (v3(pts0(cut)[2]) - v3(pts0(cut)[1])).length;
    final rampAt = v3(ramp['lip']);
    for (final (i, cam, label) in [
      (
        0,
        _look(
          Vector3(fAt.x - 1.6, 1.4, fAt.z + 3.5),
          Vector3(inAt.x, 1.0, inAt.z),
          66,
        ),
        'Down the shortcut: through the broken farm fence, past a car, to '
            'the caved wall where it goes into the house.',
      ),
      (
        1,
        _look(
          Vector3(rampAt.x + 5, 1.2, rampAt.z + 10),
          Vector3(rampAt.x + 5, 1.5, rampAt.z),
          70,
        ),
        'Off the ramp at 72 km/h: the car at the top of its jump.',
      ),
    ]) {
      // (Without the marker posts: the models alone.)
      for (final n in smashedScene!.root.children) {
        if (n.name == 'marker') n.visible = false;
      }
      final img = await _shot(smashedScene!, cam, cw - 8, chh - 8);
      final x = cw * i, y = head + ph * 2;
      c.drawImage(img, ui.Offset(x + 4, y + 4), ui.Paint());
      _text(c, label, x + 14, y + 12, size: 15, width: cw - 40);
    }
    await _save(rec, w, head + ph * 2 + chh, 'stunt_street.png');
  });
}
