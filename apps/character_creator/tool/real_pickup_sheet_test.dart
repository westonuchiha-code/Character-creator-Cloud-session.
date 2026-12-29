// The pickups made for the realistic characters, drawn from their exported
// files: turned round, and on the floor beside a realistic person for
// their size.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//       tool/real_pickup_sheet_test.dart --dart-define=OUT=/some/dir
//       [--dart-define=ONLY=medicBag]  [--dart-define=WAYS=true]
//       [--dart-define=WHO=woman]
//
// Writes turns.png (four views each, or every colourway), scale.png,
// sheet.png (both together) and page_<kind>.png (its painted page).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' as items;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/pickups');
const _only = String.fromEnvironment('ONLY');
const _ways = bool.fromEnvironment('WAYS');
const _who = String.fromEnvironment('WHO', defaultValue: 'man');
const _bg = 0xFF9A9CA2;

items.ItemModel _model(items.PlainKind k, items.PlainWay w) =>
    items.buildItemModel(
      items.ItemKit.repair(
        items.GameItemDesign(
          name: k.label,
          family: k.family,
          parts: {'${k.family}Kind': k.id, '${k.family}Way': '${k.id}.${w.id}'},
        ),
      ),
      FacetLook.clean,
    );

Future<void> _save(ui.Image img, String name) async {
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the realistic pickups', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final kinds = [
      for (final k in items.plainKindsOf('pickup'))
        if (k.realistic && (_only.isEmpty || _only.split(',').contains(k.id)))
          k,
    ];
    const w = 520, h = 440;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    const views = [(0.5, -0.32), (0.0, -0.12), (0.35, -0.95), (3.7, -0.32)];
    for (final (row, k) in kinds.indexed) {
      for (final (col, (yaw, pitch)) in views.indexed) {
        if (_ways && col >= k.ways.length) continue;
        final m = _model(k, _ways ? k.ways[col] : k.ways.first);
        if (col == 0) {
          File('$_out/page_${k.id}.png').writeAsBytesSync(
            argbToPng(items.straightPage(m), m.pageSize, m.pageSize),
          );
        }
        final node = (await loadGltfModel(
          items.exportItemGlb(m),
          name: k.id,
        )).node;
        final (lo, hi) = m.info.bounds;
        final size = hi - lo, mid = (lo + hi) / 2;
        final span =
            math.max(size.y, math.max(size.x, size.z)) * (_ways ? 1.35 : 1.3);
        final (y, p) = _ways ? views.first : (yaw, pitch);
        final img = await r.renderImage(
          Scene(sky: _bg)..root.add(node),
          items.ItemShot(mid, span, p, y).camera(),
          FacetLook.clean.render.copyWith(fog: false),
          width: w,
          height: h,
        );
        canvas.drawImage(
          img,
          ui.Offset(col * w * 1.0, row * h * 1.0),
          ui.Paint(),
        );
        r.clearCache();
      }
    }
    await _save(
      await rec.endRecording().toImage(w * views.length, h * kinds.length),
      'turns',
    );

    // Beside a person, all on one floor.
    final d = RealisticDesign.dressed(
      sex: _who == 'woman' ? RealisticSex.female : RealisticSex.male,
    );
    final rig = realisticRig(RealisticBody.build(d));
    final e = exportRealisticBody(
      d,
      picture: 512,
      faces: false,
      clips: [bakeRealisticClip('idle', rig)],
    );
    final person = await loadGltfModel(e.glb, name: _who);
    person.animations['idle']?.apply(0);
    updateSkins(person.node);
    final scene = Scene(sky: _bg)
      ..root.add(person.node..position = Vector3(0, 0, -0.1));
    final b = MeshBuilder();
    for (final (x, z) in const [
      (-4.0, -4.0),
      (-4.0, 4.0),
      (4.0, 4.0),
      (4.0, -4.0),
    ]) {
      b.vertex(x, 0, z, 0, 1, 0, 0, 0);
    }
    b
      ..triangle(0, 1, 2)
      ..triangle(0, 2, 3);
    scene.root.add(
      Node(
        mesh: b.build(),
        material: Surface(color: 0xFF7F8288, lit: false, doubleSided: true),
        layer: -1,
      ),
    );
    // (Four or fewer in one row; more: the tall ones behind.)
    const few = [(-0.8, 0.24), (-0.42, 0.12), (0.42, 0.12), (0.8, 0.24)];
    const many = [
      (-0.42, 0.34),
      (-0.78, 0.34),
      (-0.47, -0.12),
      (0.40, 0.34),
      (0.80, 0.34),
      (-0.93, -0.15),
      (0.62, -0.2),
    ];
    final spots = kinds.length > 4 ? many : few;
    for (final (i, k) in kinds.indexed) {
      final (x, z) = spots[i % spots.length];
      final node = (await loadGltfModel(
        items.exportItemGlb(_model(k, k.ways.first)),
        name: k.id,
      )).node;
      scene.root.add(
        Node(
          position: Vector3(x, 0, z),
          rotation: Quaternion.axisAngle(Vector3(0, 1, 0), x < 0 ? 0.3 : -0.3),
          children: [node],
        ),
      );
    }
    final cam = Camera(yaw: 0, pitch: -0.16, fov: 30, near: 0.02);
    cam.position = Vector3(0, 0.88, 0) - cam.forward * 3.9;
    final beside = await r.renderImage(
      scene,
      cam,
      FacetLook.clean.render.copyWith(fog: false),
      width: 1500,
      height: 1240,
    );
    await _save(beside, 'scale');

    // Both on one picture: the person, and each thing close by.
    final all = ui.PictureRecorder();
    final c = ui.Canvas(all)
      ..drawColor(const ui.Color(_bg), ui.BlendMode.src)
      ..drawImage(beside, ui.Offset.zero, ui.Paint());
    for (final (i, k) in kinds.indexed) {
      final m = _model(k, k.ways.first);
      final node = (await loadGltfModel(
        items.exportItemGlb(m),
        name: k.id,
      )).node;
      final (lo, hi) = m.info.bounds;
      final size = hi - lo;
      final near = await r.renderImage(
        Scene(sky: _bg)..root.add(node),
        items.ItemShot(
          (lo + hi) / 2,
          math.max(size.y * 1.3, math.max(size.x, size.z) * 1.36),
          -0.32,
          0.45,
        ).camera(),
        FacetLook.clean.render.copyWith(fog: false),
        width: 750,
        height: 620,
      );
      c.drawImage(
        near,
        ui.Offset(i % 2 * 750.0, 1240 + i ~/ 2 * 620.0),
        ui.Paint(),
      );
      r.clearCache();
    }
    await _save(
      await all.endRecording().toImage(
        1500,
        1240 + (kinds.length + 1) ~/ 2 * 620,
      ),
      'sheet',
    );
  }, timeout: const Timeout(Duration(minutes: 10)));
}
