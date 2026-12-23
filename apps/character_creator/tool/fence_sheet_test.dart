// Review sheets of the fences that break (room_kit's fences.dart,
// fence_props.dart; master list step 10j5, step 1), everything read back
// from the exported area .glb and set to each state as a game would (its
// `<panel>_state_*` nodes shown by `shownIn`), drawn by the GPU renderer
// with a kei car (from its own .glb) for scale.
//   MODE=states: each fence (picket, farm, steel bars, the gate) in each
//     of its states, a short run on flat ground.
//   MODE=street: fences lining a curving, climbing street and its lots.
//   MODE=all: both.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/fence_sheet_test.dart --dart-define=OUT=/some/dir \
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GpuRenderer.prepare();
    await _fonts();
  });
  bool on(String m) => _mode == 'all' || _mode == m;

  test('states sheet', skip: !on('states'), () async {
    // (A short run of each fence across a flat area, x = 10..26 cells:
    // the steel one with its gate in the middle.)
    final rows = [
      (FenceKind.picket, false, 'Picket fence'),
      (FenceKind.farm, false, 'Farm fence'),
      (FenceKind.metal, false, 'Steel bar fence'),
      (FenceKind.metal, true, 'Steel double gate'),
    ];
    const cw = 400.0, ch = 300.0, head = 44.0, label = 22.0;
    final cols = gateStates.length;
    final w = cw * cols, h = head + (ch + label) * rows.length;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Fences that break, read back from the area export and set to each '
      'state as a game would; a kei hatch (3.3 m) for scale.',
      12,
      12,
      size: 18,
    );
    for (final (r, (kind, gate, name)) in rows.indexed) {
      final base = RoomDesign(
        name: 'f',
        width: 40,
        depth: 30,
        floor: 'phGrass',
        outdoor: true,
      );
      final d = base.copyWith(
        terrain: () => RoomTerrain.flat(base),
        fenceRuns: [
          RoomFence(
            id: 'f',
            kind: kind,
            gate: gate,
            points: gate
                ? const [(9, 15), (31, 15)]
                : const [(12, 15), (28, 15)],
          ),
        ],
      );
      final glb = exportRoomGlb(d);
      final runs =
          ((_json(glb)['extras']! as Map)['fenceRuns'] as Map)['runs'] as List;
      final panels = ((runs.first as Map)['panels'] as List).cast<Map>();
      final mid = gate
          ? panels.firstWhere((p) => p['object'] == 'fcMetalGate')
          : panels[panels.length ~/ 2];
      final states = (mid['states'] as List).cast<String>();
      final from = mid['from'] as List, to = mid['to'] as List;
      final centre = Vector3(
        ((from[0] as num) + (to[0] as num)) / 2,
        0.6,
        ((from[2] as num) + (to[2] as num)) / 2,
      );
      _text(c, name, 10, head + r * (ch + label) + 2, size: 15);
      for (var i = 0; i < cols; i++) {
        final x = i * cw, y = head + r * (ch + label) + label;
        if (i >= states.length) continue;
        final node = (await loadGltfModel(glb, name: 'f$r$i')).node;
        // (The middle panel, or the gate, in each state; the rest whole.)
        void walk(Node n) {
          if (n.name == mid['node']) {
            _setState(n, states[i]);
            return;
          }
          n.children.forEach(walk);
        }

        walk(node);
        final s = _scene(d)..root.add(node);
        // (The car in front of the fence, off to one side.)
        s.root.add(
          await _car(
            centre + Vector3(gate ? -4.2 : -3.6, -0.6, 1.6),
            math.pi / 2,
          ),
        );
        final img = await _shot(
          s,
          _look(
            centre + Vector3(1.4, 1.6, gate ? 5.0 : 4.0),
            centre + Vector3(-0.2, -0.3, -0.3),
            50,
          ),
          cw - 8,
          ch - 8,
        );
        c.drawImage(img, ui.Offset(x + 4, y + 4), ui.Paint());
        _text(c, states[i], x + 10, y + 8, size: 14);
      }
    }
    await _save(rec, w, h, 'fence_states.png');
  });

  test('street sheet', skip: !on('street'), () async {
    final base = RoomDesign(
      name: 'Fenced street',
      width: 160,
      depth: 120,
      floor: 'phGrass',
      outdoor: true,
    );
    var t = RoomTerrain.flat(base);
    // (A hill on the right for the street to climb.)
    for (var i = 0; i < 6; i++) {
      t = t.brush(TerrainTool.raise, 64, 34, 18, 6) ?? t;
    }
    final d = base.copyWith(
      terrain: () => t,
      streets: [
        RoomStreet(
          id: 'road',
          points: const [(10, 80)],
          heading: 90,
          walk: 2,
          pieces: const [
            RoadPiece(length: 30),
            RoadPiece(kind: RoadPieceKind.curve, radius: 30, angle: -60),
            RoadPiece(length: 24, rise: 1.5),
            RoadPiece(kind: RoadPieceKind.curve, radius: 22, angle: 50),
          ],
        ),
      ],
      buildings: const [
        AreaBuilding(id: 'house', x: 20, z: 40, width: 16, depth: 14),
        AreaBuilding(
          id: 'shop',
          x: 52,
          z: 34,
          width: 18,
          depth: 14,
          ground: GroundFloor.garage,
        ),
      ],
      fenceRuns: const [
        RoomFence(id: 'pk', kind: FenceKind.picket, building: 'house'),
        RoomFence(
          id: 'mt',
          kind: FenceKind.metal,
          building: 'shop',
          colourway: 'racing',
        ),
        RoomFence(
          id: 'fm',
          kind: FenceKind.farm,
          street: 'road',
          sides: FenceSides.right,
        ),
        RoomFence(
          id: 'fp',
          kind: FenceKind.picket,
          street: 'road',
          sides: FenceSides.left,
          colourway: 'mint',
        ),
      ],
    );
    final glb = exportRoomGlb(d);
    final ex = _json(glb)['extras']! as Map;
    final runs = ((ex['fenceRuns'] as Map)['runs'] as List).cast<Map>();
    final panels = [
      for (final r in runs) ...((r['panels'] as List).cast<Map>()),
    ];
    // (A few panels broken as a car would leave them.)
    const w = 1600.0, h = 1000.0;
    final rec = ui.PictureRecorder();
    final c = _start(rec, w, h);
    _text(
      c,
      'Fences lining a curving, climbing street and two lots, read back '
      'from the export (${panels.length} panels, ${runs.length} runs); some '
      'panels set broken, flat and leaning as cars would leave them.',
      12,
      10,
      size: 16,
    );
    // (Each view close on one run: the panel picked, the camera out in
    // front of it and back along it, a car on the road side.)
    Map pick(String run, double at) {
      final ps = [
        for (final p in panels)
          if ((p['id'] as String).startsWith('${run}_')) p,
      ];
      if (at < 0) return ps.firstWhere((p) => p['object'] == 'fcMetalGate');
      return ps[(ps.length * at).floor().clamp(0, ps.length - 1)];
    }

    final views = [
      ('Farm fence along the climbing curve', pick('fm', 0.55), 8.0, 3.4),
      ('Picket fence (mint) along the street', pick('fp', 0.35), 8.0, 3.4),
      (
        'Picket fence round the house lot, its front opening',
        pick('pk', 0),
        10.0,
        7.5,
      ),
      ('Steel fence round the shop lot, its gate', pick('mt', -1), 10.0, 7.5),
    ];
    Vector3 v(List l) => Vector3(
      (l[0] as num).toDouble(),
      (l[1] as num).toDouble(),
      (l[2] as num).toDouble(),
    );
    for (final (i, (label, p, dist, up)) in views.indexed) {
      final node = (await loadGltfModel(glb, name: 's$i')).node;
      // (Every fourth panel broken through, every seventh flat, every
      // fifth leaning, as cars would leave them.)
      for (final (k, q) in panels.indexed) {
        if (q['object'] == 'fcMetalGate') continue;
        final state = k % 4 == 1
            ? 'broken'
            : k % 7 == 3
            ? 'flat'
            : k % 5 == 2
            ? 'leaning'
            : 'intact';
        void walk(Node n) {
          if (n.name == q['node']) {
            _setState(n, state);
            return;
          }
          n.children.forEach(walk);
        }

        walk(node);
      }
      final s = _scene(d)..root.add(node);
      final at = v(p['from'] as List), al = v(p['along'] as List);
      final fr = v(p['front'] as List);
      s.root.add(await _car(at + fr * 3.2 + al * 2.0, math.atan2(al.x, al.z)));
      final img = await _shot(
        s,
        _look(
          at + fr * dist - al * (dist * 0.55) + Vector3(0, up, 0),
          at + al * 1.6 + Vector3(0, 0.3, 0),
          55,
        ),
        w / 2 - 8,
        (h - 40) / 2 - 8,
      );
      final ox = (i % 2) * w / 2 + 4, oy = 40 + (i ~/ 2) * (h - 40) / 2 + 4;
      c.drawImage(img, ui.Offset(ox, oy), ui.Paint());
      _text(c, label, ox + 8, oy + 6, size: 15);
    }
    await _save(rec, w, h, 'fence_street.png');
  });
}
