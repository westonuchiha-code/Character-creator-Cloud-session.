// A gun part on every gun: each gun with the part, drawn from its exported
// file, the gun as it comes at the head of each column.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gun_parts_sheet_test.dart --dart-define=OUT=/some/dir \
//     --dart-define=PARTS=barrel.spinning,magazine.pan [--dart-define=SIDE=left] \
//     [--dart-define=YAW=90 (hundredths)] [--dart-define=SPAN=420 (mm)]
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/guns');
const _parts = String.fromEnvironment('PARTS');
const _side = String.fromEnvironment('SIDE', defaultValue: 'left');
const _bg = 0xFF9A9CA2;

/// How far round the camera stands (radians) and what it sees across (mm).
const _yaw = int.fromEnvironment('YAW', defaultValue: 35) / 100;
const _span = int.fromEnvironment('SPAN', defaultValue: 420) / 1000;

/// Instead: these mixes, large, three a row:
/// `GUNS=revolver@grape:barrel.fan+stock.hooked;pistol@melon:...`.
const _guns = String.fromEnvironment('GUNS');
const _pitch = int.fromEnvironment('PITCH', defaultValue: -12) / 100;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the parts sheet', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    const mixed = _guns != '';
    const w = mixed ? 620 : 380, h = mixed ? 420 : 250;
    final mixes = [
      for (final m in _guns.split(';'))
        if (m.isNotEmpty) m,
    ];
    final guns = [
      if (!mixed)
        ...weaponTypesOf(WeaponKind.gun)
      else
        for (var i = 0; i < 3; i++) weaponTypesOf(WeaponKind.gun).first,
    ];
    final rows = [
      if (mixed)
        for (var i = 0; i < (mixes.length / 3).ceil(); i++) '$i'
      else ...[
        '',
        for (final p in _parts.split(','))
          if (p.isNotEmpty) p,
      ],
    ];
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawColor(const ui.Color(_bg), ui.BlendMode.src);
    // The muzzle to the picture's left shows the gun's left side.
    final left = _side == 'left';
    for (final (y, row) in rows.indexed) {
      for (final (x, type) in guns.indexed) {
        var d = WeaponDesign(type.id, type.colourways[0].id);
        var made = row;
        if (mixed) {
          final i = y * 3 + x;
          if (i >= mixes.length) continue;
          final [gun, parts] = mixes[i].split(':');
          final [id, colours] = gun.split('@');
          d = WeaponDesign(id, colours);
          made = parts;
        }
        for (final one in made.split('+')) {
          if (one.isEmpty) continue;
          // (`magazine.cartridge~shape=3~glass=2`: with its options.)
          final [name, ...options] = one.split('~');
          final [slot, id] = name.split('.');
          final s = WeaponSlot.values.byName(slot);
          final part = weaponPartsOf(s).firstWhere((p) => p.id == id);
          d = d.withPart(part);
          for (final [option, value] in options.map((o) => o.split('='))) {
            d = d.withOption(s, part.option(option)!, double.parse(value));
          }
        }
        final glb = exportGearGlb(d)!;
        final gun = (await loadGltfModel(glb, name: type.id)).node;
        final stand = Node(
          rotation:
              Quaternion.axisAngle(
                Vector3(0, 1, 0),
                (left ? -1 : 1) * math.pi / 2,
              ) *
              Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat - math.pi / 2),
          children: [gun],
        );
        const fov = 22.0;
        final cam = Camera(yaw: left ? _yaw : -_yaw, pitch: _pitch, fov: fov)
          ..near = 0.02;
        cam.position =
            Vector3((left ? -1 : 1) * 0.06, 0.04, 0) -
            cam.forward * (_span / 2 / math.tan(fov / 2 * math.pi / 180));
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(stand);
        final img = await r.renderImage(
          scene,
          cam,
          FacetLook.clean.render.copyWith(fog: false),
          width: w,
          height: h,
        );
        canvas.drawImage(img, ui.Offset(x * w * 1.0, y * h * 1.0), ui.Paint());
        r.clearCache();
      }
    }
    final out = await rec.endRecording().toImage(
      w * guns.length,
      h * rows.length,
    );
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/parts_$_side.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
