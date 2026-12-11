// A see-through shield's back is drawn from the front too (the face is
// seen with the back through it). The engine sorts triangles without a
// depth buffer, so the back must sort behind the face from the front and
// in front of it from behind; when it did not, plain glass shards of the
// back drew across the painted face. Every shape with a wide and a narrow
// rim, with and without a boss, is drawn the engine's way at angles round
// the front and the back, and the pixels where the back is drawn over a
// nearer piece of the face (or the face over a nearer piece of the back)
// are counted.
//
//   flutter test test/shield_glass_test.dart
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:character_kit/weapon_check.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = 200;
const _limit = int.fromEnvironment('LIMIT', defaultValue: 80);

/// Pixels where a see-through back is drawn over a nearer piece of the
/// see-through face, or the face over a nearer piece of the back.
int _crossed(WeaponModel m, Renderer r, Node node) {
  final n = _size * _size;
  final near = Float64List(n)..fillRange(0, n, -double.infinity);
  final who = Int32List(n)..fillRange(0, n, -1);
  final clear = Uint8List(m.triangleCount);
  for (final (start, count, _) in m.clear) {
    clear.fillRange(start, start + count, 1);
  }
  // 1: the face, 2: the back, 0: anything else.
  int layer(int t) {
    if (clear[t] == 0) return 0;
    final s = m.pieces[m.trianglePieces[t]].slot;
    final back = m.mesh.normals[m.mesh.indices[t * 3] * 3] < 0;
    if (s == WeaponSlot.face && !back) return 1;
    if (s == WeaponSlot.shape && back) return 2;
    return 0;
  }

  var bad = 0;
  for (final t in r.lastOrder) {
    if (!identical(t.node, node)) continue;
    final me = layer(t.triangle);
    final xy = t.xy, z = t.z;
    final ax = xy[0], ay = xy[1], bx = xy[2], by = xy[3], cx = xy[4];
    final cy = xy[5];
    final area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay);
    if (area.abs() < 1e-9) continue;
    final x0 = math.max(0, math.min(ax, math.min(bx, cx)).floor());
    final x1 = math.min(_size - 1, math.max(ax, math.max(bx, cx)).ceil());
    final y0 = math.max(0, math.min(ay, math.min(by, cy)).floor());
    final y1 = math.min(_size - 1, math.max(ay, math.max(by, cy)).ceil());
    final iza = 1 / z[0], izb = 1 / z[1], izc = 1 / z[2];
    for (var y = y0; y <= y1; y++) {
      final py = y + 0.5;
      for (var x = x0; x <= x1; x++) {
        final px = x + 0.5;
        final w0 = ((bx - px) * (cy - py) - (cx - px) * (by - py)) / area;
        final w1 = ((cx - px) * (ay - py) - (ax - px) * (cy - py)) / area;
        final w2 = 1 - w0 - w1;
        if (w0 < -1e-9 || w1 < -1e-9 || w2 < -1e-9) continue;
        final zz = 1 / (w0 * iza + w1 * izb + w2 * izc);
        final i = y * _size + x;
        if (me != 0 && zz < near[i] - 0.004) {
          final under = who[i] < 0 ? 0 : layer(who[i]);
          if (under != 0 && under != me) bad++;
        }
        if (zz > near[i]) {
          near[i] = zz;
          who[i] = t.triangle;
        }
      }
    }
  }
  return bad;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a see-through shield back never draws over its face', () async {
    final shapes = weaponPartsOf(WeaponSlot.shape);
    final material = shapes.first.options.firstWhere((o) => o.id == 'material');
    final glass = material.labels.indexOf('Clear plastic').toDouble();
    expect(glass, greaterThan(0));
    final checker = WeaponChecker(size: _size);
    final r = Renderer()..keepOrder = true;
    // Round the front (up to well past 3/4) and the back; not edge on.
    final views = [
      for (final yaw in [0.0, 0.5, -0.5, 0.9, -0.9])
        FitView(math.pi + yaw, -0.1, Quaternion.identity()),
      FitView(math.pi + 0.6, 0.6, Quaternion.identity()),
      for (final yaw in [0.0, 0.6, -0.9])
        FitView(yaw, -0.1, Quaternion.identity()),
    ];
    final problems = <String>[];
    for (final shape in shapes) {
      for (final rim in ['broad', 'hide']) {
        for (final boss in ['none', 'dome']) {
          final d = WeaponDesign(
            'beastFace',
            '',
            '',
            {'shape': shape.id, 'rim': rim, 'boss': boss, 'face': 'chevron'},
            {'shape.material': glass},
          ).normalized;
          final model = buildWeaponModel(d)!;
          final weapon = await instantiateWeapon(model);
          final node = weapon.node;
          var worst = 0;
          for (final v in views) {
            final (scene, cam, _) = checker.sceneFor(model, v, node: node);
            final rec = ui.PictureRecorder();
            r.draw(
              ui.Canvas(rec),
              _size.toDouble(),
              _size.toDouble(),
              scene,
              cam,
              const RenderOptions().copyWith(fog: false),
            );
            rec.endRecording().dispose();
            worst = math.max(worst, _crossed(model, r, node));
          }
          weapon.dispose();
          // (A few pixels where two facets meet at a slant; before the
          // back was cut in the face's rings, up to 3500.)
          if (worst > _limit) {
            problems.add('${shape.id}/$rim/$boss: $worst px');
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
