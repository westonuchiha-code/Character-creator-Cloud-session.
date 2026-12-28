// Review sheets of the armour (parts/armour.dart): every body a row, a
// column an option.
//   MODE=doors | bonnet | screen | sides | rear | ram | tyres | finish |
//     sets (each set, front, side and back) | new (its pieces) |
//     shields (the shield set, closer) | close (its bonnet and door) |
//     arms (each coat of arms) | materials |
//     setdamage (a set a body, at each stage) |
//     damage (all of it, at each stage) | open (all of it, everything
//     open) | full (one armoured car a body, front and back; default).
//   KIT=true: on the bodies kitted (test/export_designs.dart).
//   FILE=true: read back from the exported .glb.
//   BODIES=hotHatch,keiTruck: only those.   BIG=2: cells twice the size.
//
// (All of them environment variables: one build of the test for every
// sheet.)
//
//   OUT=/some/dir MODE=doors flutter test --enable-impeller \
//     --enable-flutter-gpu tool/armour_sheet_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test/export_designs.dart';

const _bg = 0xFF8C8C90, _floor = 0xFF76767C;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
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

/// The blended materials of a read-back file drawn see-through, sorted as
/// the creator sorts a car's.
void _blend(Node n) {
  n
    ..sortGroup = carSortGroup
    ..sortSlack = carSortSlack;
  for (final s in [n.material, ...?n.parts?.map((p) => p.$3)]) {
    if (s == null) continue;
    final clear = switch (s.name) {
      'glass' => carGlass,
      'lens' => carLens,
      'film' => carFilm,
      'plastic' => Clear.plastic,
      _ => null,
    };
    if (clear != null) {
      s
        ..clear = clear
        ..doubleSided = true
        ..color = s.color | 0xFF000000;
    }
  }
  for (final c in n.children) {
    _blend(c);
  }
}

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// [root] (a car read from its file: nose +Z) drawn into the cell at
/// ([x], [y]), seen from [yaw] (0: its front right corner... as the
/// creator's 'full' shot).
Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  double x,
  double y,
  double w,
  double h,
  double yaw,
  double height, {
  double span = 2.5,
  Vector3? target,
  bool file = true,
  double pitch = -0.3,
}) async {
  final scene =
      Scene(
          sky: _bg,
          fogNear: 150,
          fogFar: 200,
          ambient: 0xFF9098A0,
          sunDirection: Vector3(-0.5, -1, -0.45),
        )
        ..root.add(_floorNode)
        ..root.add(root);
  const fov = 14.0;
  // (The file's nose is +Z: a quarter turn from the creator's.)
  final cam = Camera(
    yaw: file ? yaw - math.pi / 2 : yaw,
    pitch: pitch,
    fov: fov,
    near: 0.4,
  );
  final t = target ?? Vector3(0, height * 0.45, 0);
  cam.position =
      t - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final img = await _renderer.renderImage(
    scene,
    cam,
    const RenderOptions(fog: false),
    width: w.round(),
    height: h.round(),
  );
  canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
  scene.root.children.clear();
}

Future<void> _save(
  ui.PictureRecorder rec,
  double w,
  double h,
  String name,
) async {
  final out = Platform.environment['OUT'] ?? '.';
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
}

typedef _Col = (String, Map<String, String>, double yaw, bool open, String?);

const _all = {
  'armourDoors': 'bolted',
  'armourBonnet': 'slotted',
  'armourScreen': 'mesh',
  'armourSides': 'slats',
  'armourRear': 'bars',
  'armourRam': 'scoop',
  'armourTyres': 'both',
};

/// The armoured cars of the full sheet, one a body.
final List<Map<String, String>> _full = [
  {..._all, 'armourFinish': 'steel'},
  {
    ..._all,
    'armourDoors': 'scrap',
    'armourScreen': 'slit',
    'armourSides': 'mesh',
    'armourRam': 'cage',
    'armourFinish': 'rust',
  },
  {
    ..._all,
    'armourDoors': 'spiked',
    'armourScreen': 'slats',
    'armourSides': 'slit',
    'armourFinish': 'olive',
  },
  {
    ..._all,
    'armourScreen': 'bars',
    'armourSides': 'bars',
    'armourRear': 'mesh',
    'armourRam': 'cage',
    'armourFinish': 'black',
  },
  {..._all, 'armourDoors': 'spiked', 'armourFinish': 'paint'},
];

/// The middle of the bonnet (a cab-over's nose), or of the front door.
Vector3 _on(CarModel m, bool door, bool open) {
  final p = m.pieces.firstWhere(
    (p) => door
        ? p.name.startsWith('armour.whole.door.') && p.name.endsWith('right')
        : p.name == 'armour.whole.bonnet',
  );
  final b = p.mesh.bounds;
  return (Vector3(b[0], b[1], b[2]) + Vector3(b[3], b[4], b[5])) / 2.0 +
      p.position +
      Vector3(0, open ? 0.25 : 0, 0);
}

final _wall = armourSets.firstWhere((v) => v.id == 'shieldWall').parts;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final mode = Platform.environment['MODE'] ?? 'full';
  final kit = Platform.environment['KIT'] == 'true';
  final file = Platform.environment['FILE'] == 'true';
  final only = Platform.environment['BODIES'] ?? '';
  // The sets to show (SETS=knight,samurai; none: all of them).
  final sets = [
    for (final v in (Platform.environment['SETS'] ?? '').split(','))
      if (v.isNotEmpty) v,
  ];
  final big = int.parse(Platform.environment['BIG'] ?? '1');
  const front = 2.4, back = -0.62, side = 0.0;

  setUpAll(GpuRenderer.prepare);

  test('armour sheet', () async {
    await _fonts();
    List<_Col> of(String slot, List<double> yaws) => [
      for (final o in CarKit.slot(slot)!.options)
        if (o.id != 'none')
          for (final y in yaws) (o.label, {slot: o.id}, y, false, null),
    ];
    final bodies = [
      for (final b in carBodies)
        if (only.isEmpty || only.split(',').contains(b.id)) b,
    ];
    List<_Col> cols(int i) => switch (mode) {
      'doors' => of('armourDoors', [front, side]),
      'bonnet' => of('armourBonnet', [front, 1.75]),
      'screen' => of('armourScreen', [front]),
      'sides' => of('armourSides', [0.35]),
      'rear' => of('armourRear', [back]),
      'ram' => of('armourRam', [front, side]),
      'tyres' => of('armourTyres', [0.35, 1.25]),
      'sets' => [
        for (final v in armourSets)
          if (sets.isEmpty || sets.contains(v.id))
            for (final y in [if (sets.isEmpty) front else 1.9, side, back])
              (v.label, v.parts, y, false, null),
      ],
      'new' => [
        ('Riveted doors', {'armourDoors': 'riveted'}, side, false, null),
        ('Riveted bonnet', {'armourBonnet': 'riveted'}, front, false, null),
        ('Girders', {'armourBumpers': 'riveted'}, front, false, null),
        ('Girders, rear', {'armourBumpers': 'riveted'}, back, false, null),
        (
          'Shield doors, round shields',
          {'armourDoors': 'shields', 'armourWheels': 'shields'},
          side,
          false,
          null,
        ),
        ('Shield bonnet', {'armourBonnet': 'shields'}, 1.75, false, null),
      ],
      'shields' => [
        for (final y in [1.6, front, side])
          ('Shield wall', _wall, y, false, null),
      ],
      'close' => [
        for (final id in sets.isEmpty ? ['shieldWall'] : sets)
          for (final (l, y, open) in [
            ('Bonnet', 1.5, false),
            ('Door', side, false),
            if (sets.length < 2) ('Bonnet open', 1.9, true),
          ])
            (l, armourSets.firstWhere((v) => v.id == id).parts, y, open, null),
      ],
      'arms' => [
        for (final v in CoatOfArms.values)
          (v.label, {..._wall, 'armourArms': v.name}, 1.75, false, null),
      ],
      'materials' => [
        for (final v in ArmourFinish.values)
          (
            v.label,
            {..._wall, 'armourFinish': v.name, 'armourTrim': 'match'},
            front,
            false,
            null,
          ),
      ],
      'finish' => [
        for (final o in CarKit.slot('armourFinish')!.options)
          (o.label, {..._all, 'armourFinish': o.id}, front, false, null),
      ],
      // (Each set on a body of its own, at each stage.)
      'setdamage' => [
        for (final s in DamageStage.values)
          (
            '${armourSets[i % armourSets.length].label}: ${s.label}',
            armourSets[i % armourSets.length].parts,
            front,
            false,
            s.name,
          ),
      ],
      'damage' => [
        for (final s in DamageStage.values)
          (s.label, _full[i % _full.length], front, false, s.name),
      ],
      'open' => [
        ('Front', _full[i % _full.length], front, true, null),
        ('Back', _full[i % _full.length], back, true, null),
      ],
      _ => [
        ('Front', _full[i % _full.length], front, false, null),
        ('Back', _full[i % _full.length], back, false, null),
      ],
    };
    final cw = 460.0 * big, ch = 320.0 * big;
    const head = 30.0, left = 110.0;
    final w = left + cw * cols(0).length, h = head + bodies.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF35353A),
      );
    for (final (i, b) in bodies.indexed) {
      final n = carBodies.indexWhere((x) => x.id == b.id);
      _text(canvas, b.label, 8, head + i * ch + ch / 2);
      final ways = CarKit.colorwaysFor(b.id);
      for (final (j, (label, parts, yaw, open, stage)) in cols(n).indexed) {
        if (i == 0) _text(canvas, label, left + j * cw + 8, 8);
        var d = ways[n % ways.length].applyTo(
          kit ? kittedCar(b.id) : plainCar(b.id),
        );
        d = CarKit.repair(d.copyWith(parts: {...d.parts, ...parts}));
        if (stage != null) d = damageAll(d, DamageStage.of(stage));
        final m = buildCarModel(d);
        final Node root;
        Car? car;
        if (file) {
          root = (await loadGltfModel(exportCarGlb(m), name: d.name)).node;
          _blend(root);
        } else {
          car = await instantiateCar(m);
          if (open) {
            car.pose = CarPose({for (final v in m.movers) v.id: 1.0});
          }
          root = car.root;
        }
        await _draw(
          canvas,
          root,
          left + j * cw,
          head + i * ch,
          cw,
          ch,
          yaw,
          b.height,
          file: file,
          span: mode == 'close' ? (open ? 2.0 : 1.35) : (open ? 3.8 : 2.9),
          pitch: mode == 'close' && !open && j % 2 == 0 ? -0.62 : -0.3,
          target: mode == 'close' ? _on(m, j % 2 == 1, open) : null,
        );
      }
    }
    await _save(
      rec,
      w,
      h,
      'car_armour_$mode${kit ? '_kit' : ''}'
      '${file ? '_file' : ''}.png',
    );
  }, timeout: Timeout.none);
}
