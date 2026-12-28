// Review sheets of the weapons (parts/weapons.dart): every body a row, a
// column each option.
//   SLOT=roofWeapon (default) | bonnetWeapon | sideWeapon | weaponFinish.
//     derby: every derby part (parts/derby.dart), a column each (CHAINS=three:
//     the third chain on the damage sheet).
//     hood: the bonnet's chains (CHAINS=), the bonnet up a bit more each column.
//   VIEW=front (default) | back | side | top | close (nearer the weapon).
//   DAMAGE=true: a column each stage, one weapon of each slot fitted.
//   OPEN=true: every door and lid open.
//   AIM=1 | -1: turned and tilted as far as the file's limits say (left and
//     up; right and down).
//   KIT=true: the bodies kitted (test/export_designs.dart's kittedCar).
//   TOP=open: with that top. FINISH=olive: in that finish.
//   FILE=true: read back from the exported .glb.
//   BODIES=hotHatch,keiTruck: only those. BIG=2: cells twice the size.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/weapons_sheet_test.dart --dart-define=OUT=/some/dir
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

class _Read {
  _Read(this.root);
  final Node root;
}

Future<_Read> _read(CarDesign d) async {
  final glb = exportCarGlb(buildCarModel(d));
  final root = (await loadGltfModel(glb, name: d.name)).node;
  _blend(root);
  await CarGlbSwitches(root, glb).loadLayers();
  return _Read(root);
}

Future<void> _save(
  ui.PictureRecorder rec,
  double w,
  double h,
  String name,
) async {
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$out/$name').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const kit = bool.fromEnvironment('KIT');
  const file = bool.fromEnvironment('FILE');
  const open = bool.fromEnvironment('OPEN');
  const damage = bool.fromEnvironment('DAMAGE');
  const aim = int.fromEnvironment('AIM');
  const view = String.fromEnvironment('VIEW', defaultValue: 'front');
  const text = String.fromEnvironment('NUMBER', defaultValue: '35');
  const only = String.fromEnvironment('BODIES');
  const slot = String.fromEnvironment('SLOT', defaultValue: RoofWeapon.slot);
  const isHood = slot == 'hood';
  const isDerbySheet = slot == 'derby' || isHood;
  const topId = String.fromEnvironment('TOP');
  const finish = String.fromEnvironment('FINISH');
  CarDesign design(String b) {
    final d = kit ? kittedCar(b) : plainCar(b);
    final ways = CarKit.colorwaysFor(b);
    final i = carBodies.indexWhere((x) => x.id == b);
    var out = ways[i % ways.length].applyTo(d);
    for (final s in CarKit.weaponSlots) {
      out = out.withPart(s.id, s.start);
    }
    out = out.copyWith(texts: {...out.texts, 'number': text});
    if (isDerbySheet) {
      out = out.copyWith(
        colors: {...out.colors, 'number1': 0xFFF2F0E8, 'number2': 0xFFB82A2A},
      );
    }
    if (topId.isNotEmpty) out = out.withPart(CarTop.slot, topId);
    if (finish.isNotEmpty) out = out.withPart(WeaponFinish.slot, finish);
    return CarKit.repair(out);
  }

  setUpAll(GpuRenderer.prepare);

  test('weapons sheet', () async {
    await _fonts();
    const big = int.fromEnvironment('BIG', defaultValue: 1);
    const cw = 420.0 * big, ch = 280.0 * big, head = 60.0, left = 120.0;
    final bodies = [
      for (final b in carBodies)
        if (only.isEmpty || only.split(',').contains(b.id)) b,
    ];
    final s = CarKit.slots.firstWhere(
      (s) => s.id == (isDerbySheet ? BonnetStacks.slot : slot),
    );
    // (Each column: what is fitted, the stage, its name.)
    const one = {
      RoofWeapon.slot: 'heavyGun',
      BonnetWeapon.slot: 'minigun',
      SideWeapon.slot: 'doorGuns',
    };
    const derby = {
      BonnetStacks.slot: 'two',
      NumberBoard.slot: 'flat',
      BonnetChains.slot: String.fromEnvironment(
        'CHAINS',
        defaultValue: 'corners',
      ),
      RaceNumber.slot: 'sprayed',
    };
    const rough = [
      (BonnetStacks.slot, 'two'),
      (BonnetStacks.slot, 'four'),
      (BonnetStacks.slot, 'eight'),
      (NumberBoard.slot, 'flat'),
      (NumberBoard.slot, 'frame'),
      (NumberBoard.slot, 'octagon'),
      (BonnetChains.slot, 'corners'),
      (BonnetChains.slot, 'three'),
      (RaceNumber.slot, 'sprayed'),
    ];
    const lifts = [0.0, 0.12, 0.4, 1.0];
    final cols = <(Map<String, String>, DamageStage, String)>[
      if (isHood)
        for (final up in lifts)
          (
            {BonnetChains.slot: derby[BonnetChains.slot]!},
            DamageStage.good,
            'bonnet ${(up * 100).round()}% open',
          )
      else if (damage)
        for (final st in DamageStage.values)
          (isDerbySheet ? derby : one, st, st.label)
      else if (isDerbySheet)
        for (final (k, v) in rough) ({k: v}, DamageStage.good, v)
      else
        for (final o in s.options)
          if (o.id != 'none')
            (
              {if (s.id == WeaponFinish.slot) ...one, s.id: o.id},
              DamageStage.good,
              o.label,
            ),
    ];
    final w = left + cw * cols.length, h = head + bodies.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    for (final (col, c) in cols.indexed) {
      _text(canvas, c.$3, left + col * cw + 8, head - 26, size: 18);
    }
    final yaw = switch (view) {
      'back' => -3 * math.pi / 4,
      'side' => 0.0,
      _ => math.pi / 4,
    };
    for (final (row, b) in bodies.indexed) {
      final y = head + row * ch;
      _text(canvas, b.label, 10, y + ch / 2 - 8, size: 14);
      for (final (col, (parts, stage, _)) in cols.indexed) {
        var d = design(b.id);
        d = CarKit.repair(d.copyWith(parts: {...d.parts, ...parts}));
        final clock = Stopwatch()..start();
        final m = buildCarModel(damageAll(d, stage));
        final ms = clock.elapsedMilliseconds;
        final lim = {for (final g in m.weapons) g: weaponLimits(m, g)};
        Car? car;
        Node root;
        if (file) {
          root = (await _read(d)).root;
        } else {
          car = await instantiateCar(m);
          root = car.root;
          if (open) car.pose = CarPose.allOpen;
          if (isHood) car.pose = CarPose({'bonnet': lifts[col]});
        }
        if (aim != 0) {
          for (final g in m.weapons) {
            final (r, l) = lim[g]!.yaw;
            final (down, up) = lim[g]!.pitch;
            final turn = aim > 0 ? math.min(l, 2.2) : math.max(r, -2.2);
            root.find('${g.id}.yaw')!.rotation = Quaternion.axisAngle(
              Vector3(0, 1, 0),
              turn,
            );
            root.find('${g.id}.pitch')!.rotation = Quaternion.axisAngle(
              file ? Vector3(-1, 0, 0) : Vector3(0, 0, 1),
              aim > 0 ? up : down,
            );
          }
        }
        // ignore: avoid_print
        print(
          '${b.id} ${parts[slot] ?? stage.name}: '
          '${[for (final g in m.weapons) '${g.id} on ${g.on} yaw '
                '${lim[g]!.yaw.$1.toStringAsFixed(2)}..${lim[g]!.yaw.$2.toStringAsFixed(2)} '
                'pitch ${lim[g]!.pitch.$1.toStringAsFixed(2)}..'
                '${lim[g]!.pitch.$2.toStringAsFixed(2)} into ${weaponInto(m, g)}'].join('; ')} '
          'built in $ms ms, triangles ${m.pieces.where((p) => isWeapon(p.name) || isDerby(p.name)).fold(0, (a, p) => a + p.mesh.triangleCount)}',
        );
        final part = [
          for (final p in m.pieces)
            if (isDerby(p.name)) p,
        ];
        final at = part.isNotEmpty
            ? part.fold(Vector3.zero(), (a, p) {
                    final q = p.mesh.bounds;
                    return a +
                        Vector3(q[0] + q[3], q[1] + q[4], q[2] + q[5]) / 2.0;
                  }) /
                  part.length.toDouble()
            : isDerbySheet
            ? Vector3(0.1, b.height * 0.35, b.width / 2)
            : m.weapons.isEmpty
            ? Vector3(0, b.height * 0.45, 0)
            : m.weapons.fold(Vector3.zero(), (a, g) => a + g.pivots['yaw']!) /
                  m.weapons.length.toDouble();
        final close = view == 'close';
        await _draw(
          canvas,
          root,
          left + col * cw,
          y,
          cw - 2,
          ch - 2,
          yaw,
          b.height,
          file: file,
          pitch: view == 'top' ? -0.9 : -0.3,
          span: close ? 1.25 : 2.85,
          target: close
              ? at + Vector3(0.15, 0, 0)
              : Vector3(
                  0,
                  b.height * (slot == RoofWeapon.slot ? 0.62 : 0.5),
                  0,
                ),
        );
        car?.dispose();
      }
    }
    await _save(
      rec,
      w,
      h,
      '${damage ? 'damage' : slot}_$view${kit ? '_kitted' : ''}'
      '${topId.isEmpty ? '' : '_$topId'}${open ? '_open' : ''}'
      '${finish.isEmpty ? '' : '_$finish'}'
      '${aim == 0
          ? ''
          : aim > 0
          ? '_aimLeftUp'
          : '_aimRightDown'}'
      '${file ? '_glb' : ''}.png',
    );
  }, timeout: Timeout.none);
}
