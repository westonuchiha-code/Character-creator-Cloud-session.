// Review sheets of the interior's condition (parts/interior_wear.dart),
// every picture read back from the car's one exported .glb with engine3d's
// glTF reader and switched there (CarGlbSwitches.interiorWear):
//   MODE=early: three bodies at every stage, in through the driver's open
//     door and from above with the roof off.
//   MODE=covers: every seat cover at every stage, the Hot Hatch's
//     driver's seat close up.
//   MODE=final: all nine bodies wrecked, both views.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/interior_wear_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=MODE=early
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' show glbJson, turnNoseXToZ;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

final _renderer = GpuRenderer();
final _floorNode = Node(
  name: 'floor',
  mesh: planeMesh(60, 60, split: 30),
  material: Surface(color: _floor, lit: false, fogged: false),
  layer: -1,
);

/// A car read back from its .glb, with its switches.
class _Car {
  _Car(this.model, this.root, this.switches, this.json);
  final CarModel model;
  final Node root;
  final CarGlbSwitches switches;
  final Map json;

  final _named = <String, Node>{};
  Node? node(String name) {
    if (_named.isEmpty) {
      void walk(Node n) {
        _named.putIfAbsent(n.name, () => n);
        n.children.forEach(walk);
      }

      walk(root);
    }
    return _named[name];
  }

  /// Opens the part [id] as far as it goes (as the file's node says).
  void open(String id) {
    for (final n in json['nodes'] as List) {
      if ((n as Map)['name'] != id) continue;
      final e = n['extras'] as Map? ?? const {};
      final node = this.node(id);
      if (node == null || e['opens'] != true) continue;
      if (e['slide'] case final List s) {
        node.position =
            node.position +
            Vector3(
              (s[0] as num).toDouble(),
              (s[1] as num).toDouble(),
              (s[2] as num).toDouble(),
            );
      } else {
        final a = (e['axis'] as List).cast<num>();
        node.rotation = Quaternion.axisAngle(
          Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble()),
          (e['openAngle'] as num).toDouble(),
        );
      }
    }
  }

  /// Shows only the nodes [keep] takes (and what is above and under
  /// them).
  void only(bool Function(String name) keep) {
    bool walk(Node n) {
      if (keep(n.name)) return true;
      var any = false;
      for (final c in n.children) {
        final k = walk(c);
        if (!k) c.visible = false;
        any |= k;
      }
      return any;
    }

    walk(root);
  }

  /// Hides every node (and what is under it) whose name [hide] takes.
  void hide(bool Function(String name) hide) {
    void walk(Node n) {
      for (final c in n.children) {
        if (hide(c.name)) {
          c.visible = false;
        } else {
          walk(c);
        }
      }
    }

    walk(root);
  }
}

Future<_Car> _read(CarDesign d) async {
  final m = buildCarModel(d);
  final glb = exportCarGlb(m);
  final root = (await loadGltfModel(glb, name: d.name)).node;
  void sort(Node n) {
    n
      ..sortGroup = carSortGroup
      ..sortSlack = carSortSlack;
    n.children.forEach(sort);
  }

  sort(root);
  return _Car(m, root, CarGlbSwitches(root, glb), glbJson(glb)!);
}

Future<void> _draw(
  ui.Canvas canvas,
  Node root,
  double x,
  double y,
  double w,
  double h,
  Camera cam,
) async {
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

/// A camera from [yaw] (file space: nose +Z) at [pitch], [span] metres
/// across at [target].
Camera _cam(double yaw, double pitch, double span, Vector3 target) {
  const fov = 14.0;
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.2);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  return cam;
}

Vector3 _file(Vector3 v) {
  final f = turnNoseXToZ(v.x, v.y, v.z);
  return Vector3(f[0], f[1], f[2]);
}

/// In through the driver's open door, and down from above (the roof, its
/// lining and the glass left out).
Camera _doorCam(CarModel m) {
  final c = m.mounts.cabin, hip = c.driverSeat.hip;
  final side = c.driverSide.sign;
  final t = _file(Vector3(hip.x + 0.1, hip.y + m.lift + 0.15, hip.z * 0.2));
  return _cam((side > 0 ? -0.62 : math.pi + 0.62) - math.pi / 2, -0.34, 1.7, t);
}

Camera _topCam(CarModel m) {
  final c = m.mounts.cabin;
  final mid = (c.driverSeat.hip.x + c.rearX) / 2 + 0.15;
  final t = _file(Vector3(mid, c.floorY + m.lift + 0.35, 0));
  return _cam(math.pi / 4 - math.pi / 2, -1.05, m.body.length * 0.55, t);
}

bool _roof(String n) =>
    n == 'roof' ||
    n.startsWith('roof.') ||
    n.startsWith('headliner') ||
    n.startsWith('glass') ||
    n.startsWith('light.roof') ||
    n.startsWith('sunroof') ||
    n.startsWith('rack') ||
    n.startsWith('cage') ||
    n.endsWith('.lit');

const _doors = [
  'door.right',
  'door.left',
  'door.front.right',
  'door.front.left',
];

Future<void> _save(
  ui.PictureRecorder rec,
  double w,
  double h,
  String path,
) async {
  final img = await rec.endRecording().toImage(w.round(), h.round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

/// [body] in seat colours that show wear (a mid grey cloth and a tan),
/// as [cover].
CarDesign _car(String body, {SeatCover? cover, (int, int, int)? k}) =>
    CarKit.repair(
      CarDesign(
        name: body,
        parts: {'body': body, 'seatCover': ?cover?.name},
        colors: {
          if (k != null) ...{'seat': k.$1, 'seat2': k.$2, 'seat3': k.$3},
        },
      ),
    );

/// The covers' colours (as the seat cover sheet's).
const _colours = <SeatCover, (int, int, int)>{
  SeatCover.plain: (0xFF2A2C30, 0xFF777A82, 0xFFF4ECD2),
  SeatCover.velour: (0xFF5A3E78, 0xFFC8B4E4, 0xFFF4ECD2),
  SeatCover.corduroy: (0xFF54565C, 0xFF777A82, 0xFFF4ECD2),
  SeatCover.quilted: (0xFF8C5A3A, 0xFFC8553A, 0xFFF4ECD2),
  SeatCover.check: (0xFF2E4A8C, 0xFFE0D8C8, 0xFFF4ECD2),
  SeatCover.leather: (0xFF141416, 0xFF2A2C30, 0xFFF4ECD2),
  SeatCover.pleated: (0xFFB87A48, 0xFFB87A48, 0xFFF4ECD2),
  SeatCover.tufted: (0xFF6E3A26, 0xFF8C5A3A, 0xFFF4ECD2),
  SeatCover.suede: (0xFF1E6E64, 0xFF3A8CA8, 0xFFF4ECD2),
  SeatCover.boucle: (0xFF8C5A3A, 0xFFF4ECD2, 0xFFE07890),
  SeatCover.shag: (0xFFF4ECD2, 0xFFF4ECD2, 0xFFF4ECD2),
  SeatCover.sportCloth: (0xFF2A2C30, 0xFF2E4A8C, 0xFF3A8CA8),
  SeatCover.tweed: (0xFF54565C, 0xFF777A82, 0xFFE0D8C8),
  SeatCover.tartan: (0xFF1E6E64, 0xFFB8A888, 0xFFC8553A),
  SeatCover.zebra: (0xFF54565C, 0xFFE0D8C8, 0xFF2E4A8C),
  SeatCover.harlequin: (0xFF54565C, 0xFFE0D8C8, 0xFF141416),
  SeatCover.stripes: (0xFFA8DCC8, 0xFFF2B8C8, 0xFFF4ECD2),
  SeatCover.motifs: (0xFFA8C8E8, 0xFFF2B8C8, 0xFFF2D640),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  const mode = String.fromEnvironment('MODE', defaultValue: 'early');

  /// Rows of stages (or bodies), each cell [views] of one car.
  Future<void> stagesSheet(
    String title,
    String sub,
    List<(String, CarDesign)> cars,
    List<InteriorWear> stages,
    String file,
  ) async {
    await _fonts();
    const cw = 360.0, ch = 300.0, label = 22.0, head = 60.0, side = 110.0;
    final cols = cars.length * 2;
    final w = side + cw * cols, h = head + stages.length * ch;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(canvas, title, 12, 8, size: 18);
    _text(canvas, sub, 12, 34);
    for (final (i, (name, d)) in cars.indexed) {
      final car = await _read(d);
      for (final dr in _doors) {
        car.open(dr);
      }
      for (final (row, s) in stages.indexed) {
        car.switches.interiorWear = s;
        final y = head + row * ch;
        if (i == 0) _text(canvas, s.label, 10, y + ch / 2, size: 15);
        // In through the open door.
        car.hide((_) => false);
        await _draw(
          canvas,
          car.root,
          side + (i * 2) * cw,
          y + label,
          cw - 2,
          ch - label - 2,
          _doorCam(car.model),
        );
        _text(canvas, '$name: in at the door', side + i * 2 * cw + 6, y + 2);
        // From above, the roof off.
        final hidden = <Node>[];
        void walk(Node n) {
          for (final c in n.children) {
            if (_roof(c.name) && c.visible) {
              c.visible = false;
              hidden.add(c);
            } else {
              walk(c);
            }
          }
        }

        walk(car.root);
        await _draw(
          canvas,
          car.root,
          side + (i * 2 + 1) * cw,
          y + label,
          cw - 2,
          ch - label - 2,
          _topCam(car.model),
        );
        for (final n in hidden) {
          n.visible = true;
        }
        _text(
          canvas,
          '$name: from above, roof off',
          side + (i * 2 + 1) * cw + 6,
          y + 2,
        );
      }
    }
    await _save(rec, w, h, '$out/$file');
  }

  test(
    'interior wear sheet: early',
    () async {
      await stagesSheet(
        'Interior condition: every stage (read back from the exported .glb, '
            'switched there)',
        'Like new, used, worn, wrecked. Grey cloth seats, the Hot Hatch '
            'in tartan.',
        [
          (
            'Hot Hatch',
            _car(
              'hotHatch',
              cover: SeatCover.tartan,
              k: _colours[SeatCover.tartan],
            ),
          ),
          ('Kei Truck', _car('keiTruck')),
          (
            'Kei Van',
            _car(
              'keiVan',
              cover: SeatCover.velour,
              k: _colours[SeatCover.velour],
            ),
          ),
        ],
        InteriorWear.values,
        'early.png',
      );
    },
    skip: mode != 'early',
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'interior wear sheet: final',
    () async {
      final covers = SeatCover.values;
      await _fonts();
      const cw = 360.0, ch = 300.0, label = 22.0, head = 60.0;
      const per = 3;
      final rows = (carBodies.length / per).ceil();
      final w = cw * per * 2, h = head + rows * ch;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF3A3A40),
      );
      _text(
        canvas,
        'Every body wrecked inside (read back from the exported .glb)',
        12,
        8,
        size: 18,
      );
      _text(
        canvas,
        'In at the driver\'s open door, and from above with the roof off.',
        12,
        34,
      );
      for (final (i, b) in carBodies.indexed) {
        final cover = covers[(i * 5) % covers.length];
        final car = await _read(_car(b.id, cover: cover, k: _colours[cover]));
        for (final dr in _doors) {
          car.open(dr);
        }
        car.switches.interiorWear = InteriorWear.wrecked;
        final x = (i % per) * 2 * cw, y = head + (i ~/ per) * ch;
        await _draw(
          canvas,
          car.root,
          x,
          y + label,
          cw - 2,
          ch - label - 2,
          _doorCam(car.model),
        );
        _text(canvas, '${b.label} (${cover.label})', x + 6, y + 2);
        car.hide(_roof);
        await _draw(
          canvas,
          car.root,
          x + cw,
          y + label,
          cw - 2,
          ch - label - 2,
          _topCam(car.model),
        );
        _text(canvas, 'from above', x + cw + 6, y + 2);
      }
      await _save(rec, w, h, '$out/final.png');
    },
    skip: mode != 'final',
    timeout: const Timeout(Duration(minutes: 10)),
  );

  test(
    'interior wear sheet: covers',
    () async {
      await _fonts();
      const cw = 240.0, ch = 240.0, label = 22.0, head = 60.0, per = 2;
      final covers = SeatCover.values;
      final stages = InteriorWear.values;
      final cols = per * stages.length;
      final rows = (covers.length / per).ceil();
      final w = cw * cols, h = head + rows * ch;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF3A3A40),
      );
      _text(
        canvas,
        'Every seat cover at every stage (read back from the exported .glb)',
        12,
        8,
        size: 18,
      );
      _text(
        canvas,
        "The Hot Hatch's driver's seat (its door left out): like new, used, "
        'worn, wrecked.',
        12,
        34,
      );
      for (final (i, c) in covers.indexed) {
        final car = await _read(_car('hotHatch', cover: c, k: _colours[c]));
        final m = car.model;
        final hip = m.mounts.cabin.driverSeat.hip;
        final t = _file(Vector3(hip.x - 0.05, hip.y + m.lift + 0.18, hip.z));
        // Only the driver's seat and what is round it.
        for (final (j, s) in stages.indexed) {
          car.switches.interiorWear = s;
          car.only(
            (n) =>
                (n.startsWith('seat.front.right') ||
                n.startsWith('seatback.front.right') ||
                n.startsWith('seatbase.front.right') ||
                n.startsWith('cabin') ||
                n.startsWith('mats') ||
                n.startsWith('wheel') ||
                n.startsWith('tyre')),
          );
          final x = ((i % per) * stages.length + j) * cw;
          final y = head + (i ~/ per) * ch;
          await _draw(
            canvas,
            car.root,
            x,
            y + label,
            cw - 2,
            ch - label - 2,
            _cam(-math.pi * 0.12, -0.45, 1.15, t),
          );
          _text(canvas, '${c.label}: ${s.label}', x + 6, y + 2, size: 11);
        }
      }
      await _save(rec, w, h, '$out/covers.png');
    },
    skip: mode != 'covers',
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
