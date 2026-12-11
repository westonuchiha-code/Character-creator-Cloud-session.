// Weapon texture cells: every weapon's first design (and a few materials)
// alone, turned 3/4, in the PS1 look and the clean one, each saved as its
// own picture (for before/after sheets of the weapons' finishes).
//
//   cd apps/character_creator && flutter test tool/weapon_texture_cells_test.dart --dart-define=OUT=/some/dir
//
// OUT gets <n>_<look>.png per cell and labels.txt (one label a line).
// HELD=true: also each one in Juno's hand (the size it is seen at).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _outPath = String.fromEnvironment('OUT', defaultValue: 'cells');
const _cellW = 300, _swordH = 520, _shieldH = 360;
const _bg = 0xFF3A3F47;

Camera _camera(Vector3 target, double span, double yaw) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: -0.08, fov: fov);
  cam.position = target - cam.forward * dist;
  return cam;
}

/// The designs shown: each weapon as made, then some materials.
List<(String, WeaponDesign)> _designs() {
  WeaponDesign mat(WeaponDesign d, WeaponSlot slot, String id, String m) {
    final o = d.partAt(slot)!.option(id)!;
    final i = weaponMaterials.indexWhere((x) => x.id == m);
    return d.withOption(slot, o, i.toDouble());
  }

  const long = WeaponDesign('longSword');
  const round = WeaponDesign('roundShield');
  return [
    for (final t in weaponTypes) (t.label, WeaponDesign(t.id)),
    for (final m in ['gold', 'obsidian', 'bone', 'wood', 'jade', 'glass'])
      ('Long sword, $m blade', mat(long, WeaponSlot.blade, 'material', m)),
    ('Long sword, gold grip', mat(long, WeaponSlot.grip, 'material', 'gold')),
    for (final m in ['wood', 'gold', 'steel'])
      ('Round shield, $m body', mat(round, WeaponSlot.shape, 'material', m)),
    (
      'Long sword, purple plastic blade',
      () {
        final o = long.partAt(WeaponSlot.blade)!.option('material')!;
        return long.withOption(
          WeaponSlot.blade,
          o,
          o.clearIndex(clearTint('plastic.purple')!).toDouble(),
        );
      }(),
    ),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('weapon texture cells', () async {
    final dir = Directory(_outPath)..createSync(recursive: true);
    final r = Renderer();
    final labels = <String>[];
    var n = 0;
    for (final (label, d) in _designs()) {
      final model = buildWeaponModel(d)!;
      final sword = model.type.kind == WeaponKind.sword;
      final cellH = sword ? _swordH : _shieldH;
      final b = model.mesh.bounds;
      final Vector3 mid;
      final double span;
      if (sword) {
        final h = b[5] - b[2], w = math.max(b[3] - b[0], b[4] - b[1]);
        mid = Vector3(0, (b[5] + b[2]) / 2, -(b[4] + b[1]) / 2);
        span = math.max(h, w * 2.2) * 1.05;
      } else {
        final h = b[4] - b[1], w = math.max(b[5] - b[2], b[3] - b[0]);
        mid = Vector3((b[0] + b[3]) / 2, (b[4] + b[1]) / 2, (b[5] + b[2]) / 2);
        span = math.max(h, w) * 1.12;
      }
      for (final look in [FacetLook.ps1, FacetLook.clean]) {
        final w = await instantiateWeapon(model);
        if (sword) {
          w.node.rotation = Quaternion.axisAngle(
            Vector3(1, 0, 0),
            -math.pi / 2,
          );
        }
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(w.node);
        final cam = _camera(
          mid,
          span,
          sword ? -(math.pi / 2 - 0.55) : math.pi / 2 - 0.5,
        );
        final pr = ui.PictureRecorder();
        r.paint(
          ui.Canvas(pr),
          ui.Size(_cellW * 2.0, cellH * 2.0),
          scene,
          cam,
          look.render.copyWith(fog: false),
        );
        final pic = pr.endRecording();
        final img = await pic.toImage(_cellW * 2, cellH * 2);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('${dir.path}/${n}_${look.name}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        img.dispose();
        pic.dispose();
        r.clearCache();
        w.dispose();
      }
      labels.add('$label (${model.triangleCount} tris)');
      n++;
    }
    File('${dir.path}/labels.txt').writeAsStringSync(labels.join('\n'));
    // ignore: avoid_print
    print('$n weapons -> ${dir.path}');
  }, timeout: const Timeout(Duration(minutes: 15)));
}
