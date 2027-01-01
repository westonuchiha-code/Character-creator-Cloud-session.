// The GPU renderer. Without Flutter GPU (plain `flutter test`) it must
// draw with the Classic renderer; with it (`flutter test
// --enable-impeller --enable-flutter-gpu test/gpu_renderer_test.dart`)
// its depth buffer, look and picture are checked.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

Future<Uint8List> _pixels(
  Renderer r,
  Scene scene,
  Camera cam,
  RenderOptions o, {
  int w = 160,
  int h = 120,
}) async {
  final rec = ui.PictureRecorder();
  r.paint(ui.Canvas(rec), ui.Size(w.toDouble(), h.toDouble()), scene, cam, o);
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  pic.dispose();
  final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  img.dispose();
  return data.buffer.asUint8List();
}

/// A lit box on a textured floor, a tall box behind it, fog far away.
Future<(Scene, Camera)> _scene() async {
  final tex = await checkerTexture(0xFFFF0000, 0xFF0000FF, size: 32);
  final scene = Scene(sky: 0xFF202020, fogNear: 50, fogFar: 60);
  scene.root
    ..add(
      Node(
        mesh: boxMesh(1, 1, 1),
        material: Surface(texture: tex),
        position: Vector3(-0.8, 0.5, 0),
      ),
    )
    ..add(
      Node(
        mesh: boxMesh(1, 2, 1),
        material: Surface(color: 0xFF40C040),
        position: Vector3(0.8, 1, -1),
      ),
    )
    ..add(
      Node(
        mesh: planeMesh(8, 8, split: 4),
        material: Surface(color: 0xFF808080),
        layer: -1,
      ),
    );
  final cam = Camera(fov: 50)
    ..position = Vector3(0, 1.5, 4)
    ..pitch = -0.2;
  return (scene, cam);
}

/// How far apart two pictures are: the mean difference per channel and
/// the share of pixels far apart.
(double, double) _diff(Uint8List a, Uint8List b) {
  var diff = 0, far = 0;
  for (var i = 0; i < a.length; i += 4) {
    var d = 0;
    for (var k = 0; k < 3; k++) {
      d += (a[i + k] - b[i + k]).abs();
    }
    diff += d;
    if (d > 90) far++;
  }
  final pixels = a.length ~/ 4;
  return (diff / pixels / 3, far / pixels);
}

/// Expects the GPU's picture of [scene] to match the Classic one's.
Future<void> _sameAsClassic(
  Scene scene,
  Camera cam,
  String what, {
  List<RenderOptions> looks = const [
    RenderOptions.clean,
    RenderOptions(lowRes: 120),
  ],
  double mean = 12,
  double share = 0.06,
}) async {
  for (final o in looks) {
    final a = await _pixels(GpuRenderer(), scene, cam, o);
    final b = await _pixels(Renderer(), scene, cam, o);
    final (d, far) = _diff(a, b);
    expect(d, lessThan(mean), reason: '$what, lowRes ${o.lowRes}: mean $d');
    expect(far, lessThan(share), reason: '$what, lowRes ${o.lowRes}: $far');
  }
}

/// A tube [h] tall standing on the origin, [rings] rings high.
Mesh _tube(double r, double h, {int rings = 8, int segments = 10}) {
  final b = MeshBuilder();
  for (var j = 0; j <= rings; j++) {
    for (var i = 0; i <= segments; i++) {
      final th = i / segments * 2 * 3.14159265;
      final x = math.cos(th), z = math.sin(th);
      b.vertex(x * r, j * h / rings, z * r, x, 0, z, i / segments, j / rings);
    }
  }
  for (var j = 0; j < rings; j++) {
    for (var i = 0; i < segments; i++) {
      final a = j * (segments + 1) + i, c = a + segments + 1;
      b.triangle(a, c, a + 1);
      b.triangle(a + 1, c, c + 1);
    }
  }
  return b.build();
}

/// A skinned tube on two joints (the upper half follows the second) and
/// a clip that bends it to and fro.
(Node, AnimationClip) _bendingTube({int rings = 8, int segments = 10}) {
  const h = 1.6;
  final mesh = _tube(0.18, h, rings: rings, segments: segments);
  final root = Node(name: 'arm');
  final lower = root.add(Node(name: 'lower'));
  final upper = lower.add(Node(name: 'upper', position: Vector3(0, h / 2, 0)));
  final n = mesh.vertexCount;
  final joints = Uint16List(n * 4), weights = Float32List(n * 4);
  for (var i = 0; i < n; i++) {
    final y = mesh.positions[i * 3 + 1];
    final w = ((y - h * 0.4) / (h * 0.2)).clamp(0.0, 1.0);
    joints[i * 4 + 1] = 1;
    weights[i * 4] = 1 - w;
    weights[i * 4 + 1] = w;
  }
  final skinNode = root.add(
    Node(name: 'skin', mesh: mesh, material: Surface(color: 0xFFE08040)),
  );
  skinNode.skin = Skin(
    joints: [lower, upper],
    inverseBind: [
      Matrix4.identity(),
      Matrix4.translation(Vector3(0, -h / 2, 0)),
    ],
    jointIndices: joints,
    weights: weights,
    mesh: mesh,
  );
  Float32List q(double a) {
    final r = Quaternion.axisAngle(Vector3(0, 0, 1), a);
    return Float32List.fromList([r.x, r.y, r.z, r.w]);
  }

  final clip = AnimationClip('bend', [
    Channel(
      upper,
      AnimPath.rotation,
      Float32List.fromList([0, 0.5, 1]),
      Float32List.fromList([...q(0), ...q(1.2), ...q(0)]),
    ),
  ]);
  return (root, clip);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('draws (on the GPU, or with the Classic renderer)', () async {
    final ok = await GpuRenderer.prepare();
    expect(GpuRenderer.available, ok);
    // (CI runs it with REQUIRE_GPU: there it must start.)
    if (const bool.fromEnvironment('REQUIRE_GPU')) {
      expect(ok, isTrue, reason: '${GpuRenderer.unavailableReason}');
    }
    expect(ok || GpuRenderer.unavailableReason != null, isTrue);
    final (scene, cam) = await _scene();
    final r = GpuRenderer();
    await _pixels(r, scene, cam, RenderOptions.clean);
    expect(r.onGpu, ok);
    expect(r.stats.triangles, greaterThan(20));
    expect(r.stats.width, 160);
    // The PS1 look's low resolution.
    await _pixels(r, scene, cam, const RenderOptions(lowRes: 60));
    expect(r.stats.height, 60);
    r.dispose();
  });

  test('a cut-out picture: no dark line along its cut edges', () async {
    if (!await GpuRenderer.prepare()) return;
    // One colour all over; in stripes whole, half see-through (kept) and
    // nearly gone (left out). Its pixels are stored times their alpha.
    const size = 16, c = [200, 150, 100];
    int texel(int alpha) =>
        alpha << 24 |
        c[0] * alpha ~/ 255 << 16 |
        c[1] * alpha ~/ 255 << 8 |
        c[2] * alpha ~/ 255;
    final cut = Uint32List(size * size), whole = Uint32List(size * size);
    for (var i = 0; i < size * size; i++) {
      cut[i] = texel(const [255, 160, 40, 200][(i % size) ~/ 2 % 4]);
      whole[i] = texel(255);
    }
    Future<Uint8List> shot(Uint32List px) async {
      final scene = Scene(sky: 0xFFFFFFFF, fogNear: 50, fogFar: 60);
      scene.root.add(
        Node(
          mesh: planeMesh(2, 2),
          material: Surface(
            texture: await imageFromArgb(px, size, size),
            lit: false,
            doubleSided: true,
          ),
        ),
      );
      final cam = Camera(fov: 50)
        ..position = Vector3(0, 3, 0.01)
        ..pitch = -math.pi / 2 + 0.01;
      final r = GpuRenderer();
      final out = await _pixels(r, scene, cam, RenderOptions.clean);
      r.dispose();
      if (const String.fromEnvironment('OUT') case final dir when dir != '') {
        File('$dir/cutout_${identical(px, cut) ? 'cut' : 'whole'}.rgba')
            .writeAsBytesSync(out);
      }
      return out;
    }

    final a = await shot(whole), b = await shot(cut);
    var kept = 0, gone = 0;
    for (var i = 0; i < a.length; i += 4) {
      if (a[i] > 240 && a[i + 1] > 240) continue; // (The sky.)
      if (b[i] > 240 && b[i + 1] > 240) {
        gone++;
        continue;
      }
      kept++;
      // What is kept has the picture's own colour, as where it is whole.
      for (var k = 0; k < 3; k++) {
        expect((b[i + k] - a[i + k]).abs(), lessThan(12), reason: '${i ~/ 4}');
      }
    }
    expect(kept, greaterThan(500));
    expect(gone, greaterThan(100));
  });

  test('the depth buffer: what is nearer wins, whatever the order', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // Near red drawn first, far green after (Classic would sort them).
    final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 60);
    scene.root
      ..add(
        Node(
          mesh: planeMesh(1, 1, split: 1),
          material: Surface(color: 0xFFFF0000, lit: false),
          position: Vector3(0, 0, -2),
          rotation: Quaternion.axisAngle(Vector3(1, 0, 0), 1.5708),
        ),
      )
      ..add(
        Node(
          mesh: planeMesh(4, 4, split: 1),
          material: Surface(color: 0xFF00FF00, lit: false),
          position: Vector3(0, 0, -4),
          rotation: Quaternion.axisAngle(Vector3(1, 0, 0), 1.5708),
        ),
      );
    final cam = Camera(fov: 60)..position = Vector3(0, 0, 0);
    final px = await _pixels(GpuRenderer(), scene, cam, RenderOptions.clean);
    int at(int x, int y) => (y * 160 + x) * 4;
    final c = at(80, 60), edge = at(80, 30);
    expect(px[c], greaterThan(200), reason: 'red in the middle');
    expect(px[c + 1], lessThan(40));
    expect(px[edge + 1], greaterThan(200), reason: 'green around it');
  });

  test('more than 8 point lights: each lights as with Classic', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // A dark floor lit by 12 coloured lamps in a row: the last ones light
    // it too.
    final scene = Scene(
      sky: 0xFF000000,
      ambient: 0xFF101010,
      sunColor: 0xFF000000,
      fogNear: 50,
      fogFar: 60,
      lights: [
        for (var i = 0; i < 12; i++)
          PointLight(
            position: Vector3(-3.3 + i * 0.6, 0.4, 0),
            color: i.isEven ? 0xFFFF4020 : 0xFF2040FF,
            range: 1.2,
          ),
      ],
    );
    scene.root.add(
      Node(
        mesh: planeMesh(8, 4, split: 16),
        material: Surface(color: 0xFFC0C0C0),
      ),
    );
    final cam = Camera(fov: 60)
      ..position = Vector3(0, 4, 2.5)
      ..pitch = -1.0;
    await _sameAsClassic(scene, cam, '12 lights');
  });

  test('switched off (enabled = false): the Classic renderer draws', () async {
    final (scene, cam) = await _scene();
    final r = GpuRenderer();
    GpuRenderer.enabled = false;
    try {
      await _pixels(r, scene, cam, RenderOptions.clean);
      expect(r.onGpu, isFalse);
      final img = await r.renderImage(
        scene,
        cam,
        RenderOptions.clean,
        width: 64,
        height: 48,
      );
      expect(r.onGpu, isFalse);
      img.dispose();
    } finally {
      GpuRenderer.enabled = true;
    }
    await _pixels(r, scene, cam, RenderOptions.clean);
    expect(r.onGpu, GpuRenderer.available);
  });

  test('looks like the Classic renderer', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    final (scene, cam) = await _scene();
    for (final o in [RenderOptions.clean, const RenderOptions(lowRes: 120)]) {
      final a = await _pixels(GpuRenderer(), scene, cam, o);
      final b = await _pixels(Renderer(), scene, cam, o);
      var diff = 0, far = 0;
      for (var i = 0; i < a.length; i += 4) {
        var d = 0;
        for (var k = 0; k < 3; k++) {
          d += (a[i + k] - b[i + k]).abs();
        }
        diff += d;
        if (d > 90) far++;
      }
      final pixels = a.length ~/ 4;
      // (Edges and texels land a pixel apart here and there.)
      expect(diff / pixels / 3, lessThan(12), reason: 'lowRes ${o.lowRes}');
      expect(far / pixels, lessThan(0.06), reason: 'lowRes ${o.lowRes}');
    }
  });

  test('clear plastic: tint, cover and glint, like the Classic one', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    final (scene, cam) = await _scene();
    // A green see-through box and a glass ball in front of the others,
    // overlapping each other.
    scene.root
      ..add(
        Node(
          mesh: boxMesh(1.2, 1.2, 0.6),
          material: Surface(
            color: 0xFF40E060,
            clear: Clear.plastic,
            doubleSided: true,
          ),
          position: Vector3(-0.3, 0.8, 1.2),
        ),
      )
      ..add(
        Node(
          mesh: sphereMesh(0.45),
          material: Surface(color: 0xFF8080FF, clear: Clear.glass),
          position: Vector3(0.5, 0.9, 1.6),
        ),
      );
    await _sameAsClassic(scene, cam, 'clear');
    // Over a fading sky, and over none (a thumbnail's): what shows through
    // is tinted all the same.
    scene.skyHorizon = 0xFFC0D0E0;
    await _sameAsClassic(scene, cam, 'clear, fading sky');
    scene
      ..skyHorizon = null
      ..sky = 0x00000000;
    await _sameAsClassic(scene, cam, 'clear, no sky');
    scene.sky = 0xFF202020;
    // (The box behind shows through, tinted: not the sky, not solid green.)
    final px = await _pixels(GpuRenderer(), scene, cam, RenderOptions.clean);
    final i = (60 * 160 + 62) * 4;
    expect(px[i + 1], greaterThan(px[i]), reason: 'tinted green');
  });

  /// [n] see-through things of every kind (glows, glass, plastic, thin
  /// films) in one another's way, some reaching behind the camera.
  Scene seeThrough(int n, {bool apart = false}) {
    final rnd = math.Random(5);
    final scene = Scene(sky: 0xFF202830, fogNear: 20, fogFar: 40);
    final films = [
      Clear.plastic,
      Clear.glass,
      const Clear(glow: true, tint: 0, cover: 0.3, edge: 0, shine: 0),
      const Clear(glow: true, tint: 0, cover: 0.15, edge: 0, shine: 0),
      const Clear(tint: 0.4, cover: 0, edge: 0, shine: 0),
    ];
    for (var i = 0; i < n; i++) {
      final kind = i % films.length;
      scene.root.add(
        Node(
          mesh: i.isEven
              ? boxMesh(0.5, 0.9, 0.4)
              : sphereMesh(0.3 + rnd.nextDouble() * 0.3),
          material: Surface(
            color: 0xFF000000 | rnd.nextInt(0xFFFFFF),
            clear: films[kind],
            lit: kind != 2,
            doubleSided: i % 3 == 0,
          ),
          position: Vector3(
            (rnd.nextDouble() * 8 - 4) * (apart ? 3 : 1),
            rnd.nextDouble() * 2.5,
            4.6 - rnd.nextDouble() * 12,
          ),
        ),
      );
    }
    scene.root.add(
      Node(
        mesh: planeMesh(30, 30, split: 6),
        material: Surface(color: 0xFF707860),
        layer: -1,
      ),
    );
    return scene;
  }

  test('see-through runs drawn together: the same picture to the last '
      'pixel, in far fewer draws', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    final scene = seeThrough(20, apart: true);
    final cam = Camera(fov: 60)
      ..position = Vector3(0, 1.4, 4)
      ..pitch = -0.1;
    addTearDown(() => GpuRenderer.mergeClear = true);
    for (final sky in [0xFF202830, 0x00000000]) {
      scene.sky = sky;
      for (final o in [const RenderOptions(), RenderOptions.clean]) {
        for (final yaw in [0.0, 0.7, 2.4]) {
          cam.yaw = yaw;
          final r = GpuRenderer();
          GpuRenderer.mergeClear = false;
          final a = await _pixels(r, scene, cam, o, w: 320, h: 240);
          final (calls, tris) = (r.stats.drawCalls, r.stats.triangles);
          GpuRenderer.mergeClear = true;
          final b = await _pixels(r, scene, cam, o, w: 320, h: 240);
          expect(r.stats.triangles, tris);
          // ignore: avoid_print
          print('see-through: $calls draws -> ${r.stats.drawCalls}');
          expect(r.stats.drawCalls, lessThan(calls * 0.7));
          var off = 0, most = 0;
          for (var i = 0; i < a.length; i++) {
            final d = (a[i] - b[i]).abs();
            if (d > 0) off++;
            most = math.max(most, d);
          }
          expect(off, 0, reason: 'yaw $yaw: $off differ, by up to $most');
          r.dispose();
        }
      }
    }
  });

  test('a frame with megabytes of passing data: its memory is used '
      'again, not added to', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // Skinned tubes that never hold still pass their corners each frame.
    final scene = Scene(sky: 0xFF202020);
    final arms = [
      for (var i = 0; i < 24; i++) _bendingTube(rings: 60, segments: 30),
    ];
    for (final (arm, _) in arms) {
      scene.root.add(arm);
    }
    final cam = Camera(fov: 50)..position = Vector3(0, 0.9, 4);
    final r = GpuRenderer();
    var early = 0;
    for (var f = 0; f < 60; f++) {
      for (final (_, clip) in arms) {
        clip.apply(0.01 * f);
      }
      // (On screen: a picture taken apart keeps corners of its own.)
      await _pixels(r, scene, cam, const RenderOptions());
      if (f == 9) early = r.frameBytes;
    }
    // ignore: avoid_print
    print('passing data held: $early after 10 frames, ${r.frameBytes} at 60');
    expect(early, greaterThan(8 << 20), reason: 'over a block a frame');
    expect(r.frameBytes, early);
    // Little to pass: the blocks no longer needed are let go.
    scene.root.children.clear();
    for (var f = 0; f < 600; f++) {
      await _pixels(r, scene, cam, const RenderOptions(), w: 16, h: 12);
    }
    expect(r.frameBytes, lessThan(early ~/ 2));
    r.dispose();
  });

  test('depthBias: a flat piece on a surface wins on the GPU too', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // A red patch on a grey wall, sunk 2 mm into it (as glasses into a
    // face), seen at a slant: its bias brings it out.
    final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 60);
    final up = Quaternion.axisAngle(Vector3(1, 0, 0), 1.5708);
    scene.root
      ..add(
        Node(
          mesh: planeMesh(1, 1, split: 1),
          material: Surface(color: 0xFFFF0000, lit: false),
          position: Vector3(0, 0, -3.002),
          rotation: up,
          depthBias: 0.02,
          sortGroup: 1,
        ),
      )
      ..add(
        Node(
          mesh: planeMesh(4, 4, split: 1),
          material: Surface(color: 0xFF808080, lit: false),
          position: Vector3(0, 0, -3),
          rotation: up,
          sortGroup: 1,
        ),
      );
    final cam = Camera(fov: 60, yaw: 1.0)..position = Vector3(2.2, 0, -1.3);
    cam.yaw = 0.9;
    final px = await _pixels(GpuRenderer(), scene, cam, RenderOptions.clean);
    var red = 0;
    for (var i = 0; i < px.length; i += 4) {
      if (px[i] > 200 && px[i + 1] < 40) red++;
    }
    final classic = await _pixels(Renderer(), scene, cam, RenderOptions.clean);
    var classicRed = 0;
    for (var i = 0; i < classic.length; i += 4) {
      if (classic[i] > 200 && classic[i + 1] < 40) classicRed++;
    }
    expect(classicRed, greaterThan(200));
    expect(red, greaterThan(classicRed * 0.97), reason: 'the patch whole');
    await _sameAsClassic(scene, cam, 'depthBias');
  });

  test('a skinned mesh playing a clip matches the Classic one, and its '
      'corners go to the card only when they move', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    final (arm, clip) = _bendingTube();
    final scene = Scene(sky: 0xFF202020, fogNear: 50, fogFar: 60)
      ..root.add(arm);
    final cam = Camera(fov: 50)..position = Vector3(0, 0.9, 4);
    final gpu = GpuRenderer();
    await _pixels(gpu, scene, cam, RenderOptions.clean);
    for (final t in [0.2, 0.45, 0.7]) {
      final sent = gpu.vertexUploads;
      clip.apply(t);
      await _pixels(gpu, scene, cam, RenderOptions.clean);
      expect(gpu.vertexUploads, sent + 1, reason: 'a new pose at $t');
      await _sameAsClassic(scene, cam, 'skinned at $t');
    }
    // Held still: nothing more is sent.
    final sent = gpu.vertexUploads;
    for (var k = 0; k < 4; k++) {
      await _pixels(gpu, scene, cam, RenderOptions.clean);
    }
    expect(gpu.vertexUploads, sent);
    gpu.dispose();
  });

  test('only a mesh with a skin keeps copies of its corners; one that gets '
      'its skin later moves all the same', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    final (arm, clip) = _bendingTube();
    final tube = arm.children.firstWhere((n) => n.mesh != null);
    final skin = tube.skin!;
    final box = boxMesh(0.4, 0.4, 0.4);
    final scene = Scene(sky: 0xFF202020, fogNear: 50, fogFar: 60)
      ..root.add(arm)
      ..root.add(
        Node(
          mesh: box,
          material: Surface(color: 0xFF40C040),
          position: Vector3(-0.9, 0.5, 0),
        ),
      );
    final cam = Camera(fov: 50)..position = Vector3(0, 0.9, 4);
    final n = tube.mesh!.vertexCount;
    // Both stand still: nothing is kept, on screen or in a picture apart.
    tube.skin = null;
    final gpu = GpuRenderer();
    await _pixels(gpu, scene, cam, RenderOptions.clean);
    (await gpu.renderImage(
      scene,
      cam,
      RenderOptions.clean,
      width: 64,
      height: 48,
    )).dispose();
    expect(GpuRenderer.copyBytes(tube.mesh!), 0);
    expect(GpuRenderer.copyBytes(box), 0);
    // It gets its skin: drawn as it stands, moving, still again and in a
    // picture apart, as with the Classic renderer.
    tube.skin = skin;
    await _sameAsClassic(scene, cam, 'skinned later, not moved yet');
    for (final t in [0.2, 0.45]) {
      clip.apply(t);
      await _sameAsClassic(scene, cam, 'skinned later, at $t');
      await _sameAsClassic(scene, cam, 'skinned later, held at $t');
    }
    // (Corners of 12 numbers, and 3 + 3 to compare, 4 bytes each.)
    expect(GpuRenderer.copyBytes(tube.mesh!), n * 18 * 4);
    expect(GpuRenderer.copyBytes(box), 0);
    clip.apply(0.5);
    final apart = await gpu.renderImage(
      scene,
      cam,
      RenderOptions.clean,
      width: 160,
      height: 120,
    );
    final a = (await apart.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    apart.dispose();
    final b = await _pixels(Renderer(), scene, cam, RenderOptions.clean);
    final (mean, far) = _diff(a.buffer.asUint8List(), b);
    expect(mean, lessThan(12));
    expect(far, lessThan(0.06));
    gpu.dispose();
  });

  test(
    'ground on layers -1/-2 under a low camera: no gaps, road on top',
    () async {
      if (!await GpuRenderer.prepare()) {
        markTestSkipped('no Flutter GPU here');
        return;
      }
      // Big squares reaching far behind a camera 40 cm up (their depth is
      // nudged for their layers): grass on -2, a road on -1 in the same
      // plane.
      final scene = Scene(sky: 0xFFFF00FF, fogNear: 500, fogFar: 600);
      scene.root
        ..add(
          Node(
            mesh: planeMesh(200, 200, split: 24),
            material: Surface(color: 0xFF20A020, lit: false),
            layer: -2,
          ),
        )
        ..add(
          Node(
            mesh: planeMesh(6, 200, split: 24),
            material: Surface(color: 0xFF505050, lit: false),
            layer: -1,
          ),
        );
      final cam = Camera(fov: 60, near: 0.05)
        ..position = Vector3(3.4, 0.4, 0)
        ..yaw = 0.9
        ..pitch = -0.3;
      const w = 160, h = 240;
      final r = GpuRenderer();
      for (final o in [RenderOptions.clean, const RenderOptions(lowRes: 120)]) {
        final img = await r.renderImage(scene, cam, o, width: w, height: h);
        final px = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!
            .buffer
            .asUint8List();
        const out = String.fromEnvironment('OUT');
        if (out.isNotEmpty) {
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/low_ground_${o.lowRes}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        }
        img.dispose();
        var sky = 0, road = 0, grass = 0;
        for (var y = h * 6 ~/ 10; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final i = (y * w + x) * 4;
            final (cr, cg, cb) = (px[i], px[i + 1], px[i + 2]);
            if (cr > 200 && cg < 60 && cb > 200) sky++;
            if (cg > cr + 40 && cg > cb + 40) grass++;
            if ((cr - cg).abs() < 30 && cg < 120 && cb < 140) road++;
          }
        }
        expect(sky, 0, reason: 'no sky through the ground (${o.lowRes})');
        // The road on -1 over the grass on -2, both in view.
        expect(road, greaterThan(1500), reason: 'road (${o.lowRes})');
        expect(grass, greaterThan(1500), reason: 'grass (${o.lowRes})');
      }
      r.dispose();
    },
  );

  test('a far backdrop on a ground layer keeps its windows whole: what '
      'stands a little nearer hides what is behind it', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // A wall 130 m off with windows 0.4 m nearer, in one mesh on layer
    // -3 (a skyline's), beside the same windows without their wall.
    Mesh mesh({required bool wall}) {
      final p = <double>[], n = <double>[], uv = <double>[], c = <int>[];
      final idx = <int>[];
      void quad(double x, double y, double w, double h, double z, int col) {
        final v = p.length ~/ 3;
        for (final (dx, dy) in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
          p.addAll([x + dx * w, y + dy * h, z]);
          n.addAll([0, 0, 1]);
          uv.addAll([0, 0]);
          c.add(col);
        }
        idx.addAll([v, v + 1, v + 2, v + 1, v + 3, v + 2]);
      }

      if (wall) quad(-30, -2, 60, 70, -130, 0xFF20C020);
      for (var i = 0; i < 12; i++) {
        for (var j = 0; j < 12; j++) {
          quad(-28.0 + i * 4.8, 3 + j * 5.2, 2.6, 2.4, -129.6, 0xFFE02020);
        }
      }
      return Mesh(
        positions: Float32List.fromList(p),
        normals: Float32List.fromList(n),
        uvs: Float32List.fromList(uv),
        indices: Uint32List.fromList(idx),
        colors: Uint32List.fromList(c),
      );
    }

    final r = GpuRenderer();
    const w = 320, h = 240;
    for (final (x, yaw, pitch) in [
      (0.0, 0.0, 0.2),
      (11.5, 0.12, 0.16),
      (-7.3, -0.2, 0.1),
    ]) {
      final cam = Camera(fov: 52, near: 0.05)
        ..position = Vector3(x, 5, 21)
        ..yaw = yaw
        ..pitch = pitch;
      for (final low in [0, 240]) {
        final o = RenderOptions(
          lowRes: low,
          wobble: low > 0,
          drawDistance: 400,
        );
        Future<int> red(bool wall) async {
          final s = Scene(sky: 0xFF000000, fogNear: 900, fogFar: 1000);
          s.root.add(
            Node(
              mesh: mesh(wall: wall),
              material: Surface(
                color: 0xFFFFFFFF,
                lit: false,
                doubleSided: true,
              ),
              layer: -3,
            ),
          );
          final img = await r.renderImage(s, cam, o, width: w, height: h);
          final px = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!
              .buffer
              .asUint8List();
          img.dispose();
          var count = 0;
          for (var i = 0; i < px.length; i += 4) {
            if (px[i] > 120 && px[i + 1] < 90) count++;
          }
          return count;
        }

        final alone = await red(false), onWall = await red(true);
        expect(alone, greaterThan(500));
        expect(
          onWall / alone,
          greaterThan(0.97),
          reason: 'from ($x, $yaw), low res ${o.lowRes}: $onWall of $alone',
        );
      }
    }
    r.dispose();
  });

  test('PS1 look: a road on layer -1 over grass on -2 holds far off '
      '(no grass speckling through it)', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // Two ground layers in one plane, cut differently (their corners
    // snap to the low-res pixels each its own way), seen from eye
    // height down a long straight road.
    Scene scene({required bool grass}) {
      final s = Scene(sky: 0xFFFF00FF, fogNear: 500, fogFar: 600);
      if (grass) {
        s.root.add(
          Node(
            mesh: planeMesh(300, 300, split: 7),
            material: Surface(color: 0xFF20C020, lit: false),
            layer: -2,
          ),
        );
      }
      s.root.add(
        Node(
          mesh: planeMesh(8, 280, split: 23),
          material: Surface(color: 0xFF505050, lit: false),
          layer: -1,
        ),
      );
      return s;
    }

    final r = GpuRenderer();
    const w = 240, h = 180;
    var worst = 0;
    for (final (x, yaw, pitch) in [
      (0.0, 0.0, -0.05),
      (1.5, 0.08, -0.12),
      (-2.0, -0.1, 0.0),
      (0.7, 0.03, -0.25),
    ]) {
      final cam = Camera(fov: 60, near: 0.05)
        ..position = Vector3(x, 1.6, 120)
        ..yaw = yaw
        ..pitch = pitch;
      for (final low in [120, 240]) {
        final o = RenderOptions(lowRes: low);
        Future<Uint8List> shot(bool grass) async {
          final img = await r.renderImage(
            scene(grass: grass),
            cam,
            o,
            width: w,
            height: h,
          );
          final px = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!
              .buffer
              .asUint8List();
          const out = String.fromEnvironment('OUT');
          if (out.isNotEmpty) {
            final png = await img.toByteData(format: ui.ImageByteFormat.png);
            File('$out/far_road_${x}_${low}_$grass.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
          }
          img.dispose();
          return px;
        }

        // The road alone: where it is drawn (inside it: its outline's
        // pixels are shared with what lies beyond it); then with the
        // grass, any grass in those pixels came through it.
        final road = await shot(false), both = await shot(true);
        bool isRoad(int x, int y) {
          final i = (y * w + x) * 4;
          return !(road[i] > 200 && road[i + 1] < 60);
        }

        var through = 0, roadPx = 0;
        for (var y = 1; y < h - 1; y++) {
          for (var x = 1; x < w - 1; x++) {
            if (!isRoad(x, y) ||
                !isRoad(x - 1, y) ||
                !isRoad(x + 1, y) ||
                !isRoad(x, y - 1) ||
                !isRoad(x, y + 1)) {
              continue;
            }
            roadPx++;
            final i = (y * w + x) * 4;
            if (both[i + 1] > both[i] + 40 && both[i + 1] > both[i + 2] + 40) {
              through++;
            }
          }
        }
        expect(roadPx, greaterThan(200), reason: 'the road in view');
        worst = math.max(worst, through);
      }
    }
    expect(worst, 0, reason: 'grass pixels through the road');
    r.dispose();
  });

  test('renderImage many times in a row: each picture is its own scene '
      '(nothing overwritten while the card still draws it)', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // Scenes of skinned figures and many small parts (each its own
    // uniforms), drawn back to back faster than the card draws them, as a
    // sheet does: the pictures are only read afterwards. Each must match
    // the same scene drawn on its own. (Uniforms used to be overwritten
    // while queued: other figures' colours and matrices, split figures.)
    Scene make(int i) {
      final scene = Scene(sky: 0xFF202020, fogNear: 50, fogFar: 60);
      for (var j = 0; j < 12; j++) {
        final (arm, clip) = _bendingTube(
          rings: 6 + (i + j) % 7,
          segments: 8 + j % 5,
        );
        arm.position = Vector3(
          -1.5 + (j % 6) * 0.6,
          (j ~/ 6) * -1.0,
          -2.0 * (j % 3),
        );
        clip.apply(0.1 + 0.03 * (i + j));
        scene.root.add(arm);
        for (var q = 0; q < 20; q++) {
          final c = (i * 77 + j * 13 + q * 5) * 2654435761 & 0xFFFFFF;
          scene.root.add(
            Node(
              mesh: boxMesh(0.1, 0.1, 0.1),
              material: Surface(color: 0xFF000000 | c),
              position: Vector3(-2 + q * 0.2, 1.2 + j * 0.05, -1),
            ),
          );
        }
      }
      return scene;
    }

    Future<Uint8List> bytes(ui.Image img) async =>
        (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer
            .asUint8List();
    final r = GpuRenderer();
    final cam = Camera(fov: 50)..position = Vector3(0, 0.9, 4);
    const o = RenderOptions(lowRes: 120);
    const n = 80;
    final kept = [
      for (var i = 0; i < n; i++)
        await r.renderImage(make(i), cam, o, width: 160, height: 120),
    ];
    for (var i = 0; i < n; i++) {
      final alone = await r.renderImage(
        make(i),
        cam,
        o,
        width: 160,
        height: 120,
      );
      final a = await bytes(kept[i]), b = await bytes(alone);
      var off = 0;
      for (var k = 0; k < a.length; k += 4) {
        if ((a[k] - b[k]).abs() +
                (a[k + 1] - b[k + 1]).abs() +
                (a[k + 2] - b[k + 2]).abs() >
            30) {
          off++;
        }
      }
      expect(off, 0, reason: 'picture $i of $n: $off pixels differ');
      kept[i].dispose();
      alone.dispose();
    }
    r.dispose();
  });

  test('renderImage: a picture of its own, like the Classic one', () async {
    final ok = await GpuRenderer.prepare();
    final (scene, cam) = await _scene();
    final r = GpuRenderer();
    Future<Uint8List> bytes(ui.Image img) async =>
        (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer
            .asUint8List();
    for (final o in [RenderOptions.clean, const RenderOptions(lowRes: 60)]) {
      final img = await r.renderImage(scene, cam, o, width: 160, height: 120);
      expect(r.onGpu, ok);
      expect((img.width, img.height), (160, 120));
      final gpu = await bytes(img);
      // Pictures painted since do not change it.
      for (var k = 0; k < 4; k++) {
        await _pixels(r, Scene(sky: 0xFFFF00FF), cam, o);
      }
      expect(await bytes(img), gpu);
      final classic = await Renderer().renderImage(
        scene,
        cam,
        o,
        width: 160,
        height: 120,
      );
      final (d, far) = _diff(gpu, await bytes(classic));
      expect(d, lessThan(12), reason: 'lowRes ${o.lowRes}');
      expect(far, lessThan(0.06), reason: 'lowRes ${o.lowRes}');
      img.dispose();
      classic.dispose();
    }
    // A see-through background stays see-through (thumbnails).
    scene.sky = 0x00000000;
    final img = await r.renderImage(
      scene,
      cam,
      RenderOptions.clean,
      width: 160,
      height: 120,
    );
    final px = await bytes(img);
    expect(px[3], 0, reason: 'the corner is background');
    img.dispose();
    r.dispose();
  });

  test('a soft picture on a see-through surface keeps its colour', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // White smoke, 40% there all over, as every decoded picture is (its
    // colour stored times its alpha), over a mid grey sky and glowing.
    const alpha = 102;
    final soft = await imageFromArgb(
      Uint32List(64)..fillRange(0, 64, 0x66666666),
      8,
      8,
    );
    addTearDown(() => releaseImage(soft));
    final cam = Camera(fov: 50)..position = Vector3(0, 0, 3);
    for (final (clear, want) in [
      // (White over 0x60, 40% of the way.)
      (
        const Clear(tint: 0, cover: 1, edge: 0, shine: 0),
        (0x60 + (255 - 0x60) * alpha / 255),
      ),
      // (40% white added to it.)
      (
        const Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: true),
        0x60 + 102.0,
      ),
      // (Filtered by white: as it was.)
      (const Clear(tint: 1, cover: 0, edge: 0, shine: 0), 0x60 * 1.0),
    ]) {
      final scene = Scene(sky: 0xFF606060, ambient: 0xFFFFFFFF)
        ..root.add(
          Node(
            mesh: boxMesh(8, 8, 0.1),
            material: Surface(texture: soft, lit: false, clear: clear),
          ),
        );
      for (final (name, r) in [
        ('GPU', GpuRenderer()),
        ('Classic', Renderer()),
      ]) {
        final px = await _pixels(r, scene, cam, RenderOptions.clean);
        final mid = (60 * 160 + 80) * 4;
        expect(
          px[mid],
          closeTo(want, 4),
          reason: '$name, tint ${clear.tint}, glow ${clear.glow}',
        );
      }
    }
  });

  test('a film on the ground is drawn under a shadow, wherever the camera '
      'is', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // (A wet road's film in big triangles and a small shadow over it: by
    // the triangles' middles alone either could come first.)
    final scene = Scene(sky: 0xFF000000, ambient: 0xFFFFFFFF);
    void flat(double size, double y, Surface s) => scene.root.add(
      Node(
        mesh: planeMesh(size, size),
        material: s,
        position: Vector3(0, y, 0),
      ),
    );
    flat(20, 0, Surface(color: 0xFF404040, lit: false, fogged: false));
    flat(
      20,
      0.02,
      Surface(
        color: 0xFF606060,
        lit: false,
        fogged: false,
        clear: const Clear(
          tint: 0,
          cover: 1,
          edge: 0,
          shine: 0,
          glow: true,
          ground: true,
        ),
      ),
    );
    flat(
      2,
      0.05,
      Surface(
        color: 0xFF808080,
        lit: false,
        fogged: false,
        clear: const Clear(tint: 1, cover: 0, edge: 0, shine: 0),
      ),
    );
    for (var k = 0; k < 8; k++) {
      final a = k * math.pi / 4;
      final cam = Camera(
        position: Vector3(math.sin(a) * 4, 4, math.cos(a) * 4),
        yaw: a,
        pitch: -math.pi / 4,
      );
      final px = await _pixels(GpuRenderer(), scene, cam, RenderOptions.clean);
      final mid = px[(60 * 160 + 80) * 4];
      // (Road and film together, halved: 0x40 + 0x60 = 0xA0, to 0x50.)
      expect(mid, closeTo(0x50, 3), reason: 'seen from ${k * 45} degrees');
    }
  });

  test('textures: let go after clearCache, made again when drawn', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    final (scene, cam) = await _scene();
    final r = GpuRenderer();
    final a = await _pixels(r, scene, cam, RenderOptions.clean);
    r.clearCache();
    final b = await _pixels(r, scene, cam, RenderOptions.clean);
    expect(r.stats.textures, 1);
    expect(_diff(a, b).$1, lessThan(0.5));
    r.dispose();
  });

  // The clean look, "Dreamcast 2": what it adds to the old clean one.
  const oldClean = RenderOptions(
    lowRes: 0,
    wobble: false,
    smoothTextures: true,
    drawDistance: 120,
  );

  test('clean look: point light worked out per pixel', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // One big square (two triangles) with a lamp close over its middle:
    // per corner the lamp barely reaches the far corners; per pixel the
    // middle lights up.
    final scene = Scene(
      sky: 0xFF000000,
      ambient: 0xFF101010,
      sunColor: 0xFF000000,
      fogNear: 50,
      fogFar: 60,
      lights: [
        PointLight(
          position: Vector3(0, 0.4, 0),
          color: 0xFFFFFFFF,
          range: 1.5,
          intensity: 2,
        ),
      ],
    );
    scene.root.add(
      Node(
        mesh: planeMesh(8, 8, split: 1),
        material: Surface(color: 0xFFFFFFFF),
      ),
    );
    final cam = Camera(fov: 50, pitch: -1.2)..position = Vector3(0, 5, 2);
    final r = GpuRenderer();
    final pixel = await _pixels(r, scene, cam, RenderOptions.clean);
    final corner = await _pixels(r, scene, cam, oldClean);
    int middle(Uint8List px) {
      // The brightest pixel near the middle of the picture.
      var best = 0;
      for (var y = 40; y < 80; y++) {
        for (var x = 60; x < 100; x++) {
          best = math.max(best, px[(y * 160 + x) * 4]);
        }
      }
      return best;
    }

    expect(middle(pixel), greaterThan(200), reason: 'a pool of light');
    expect(middle(corner), lessThan(120), reason: 'per corner: dim');
    r.dispose();
  });

  test('clean look: more point lights than per corner', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // A row of 40 small red lamps over a long floor, each its own pool.
    final scene = Scene(
      sky: 0xFF000000,
      ambient: 0xFF000000,
      sunColor: 0xFF000000,
      fogNear: 500,
      fogFar: 600,
      lights: [
        for (var i = 0; i < 40; i++)
          PointLight(
            position: Vector3(-11.7 + i * 0.6, 0.05, 0),
            color: 0xFFFF0000,
            range: 0.1,
            intensity: 3,
          ),
      ],
    );
    scene.root.add(
      Node(
        mesh: planeMesh(25, 2, split: 100),
        material: Surface(color: 0xFFFFFFFF),
      ),
    );
    final cam = Camera(fov: 70, pitch: -math.pi / 2 + 0.001)
      ..position = Vector3(0, 9, 0);
    final px = await _pixels(
      GpuRenderer(),
      scene,
      cam,
      RenderOptions.clean,
      w: 960,
      h: 120,
    );
    // Lit pools along the middle row, counted from one end to the other.
    var pools = 0, inPool = false;
    for (var x = 0; x < 960; x++) {
      final lit = px[(60 * 960 + x) * 4] > 60;
      if (lit && !inPool) pools++;
      inPool = lit;
    }
    expect(pools, 40);
  });

  test('clean look: far textures blend their smaller copies', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    if (!GpuRenderer.mipmapsAvailable) {
      markTestSkipped('no mip levels on this card');
      return;
    }
    // A floor of one-texel red and blue checks running far away: without
    // mip levels the far part is a speckle of red and blue; with them it
    // settles to their mix.
    final tex = await checkerTexture(
      0xFFFF0000,
      0xFF0000FF,
      size: 64,
      cells: 64,
    );
    final scene = Scene(sky: 0xFF000000, fogNear: 500, fogFar: 600);
    scene.root.add(
      Node(
        mesh: planeMesh(40, 80, split: 8, tile: 0.25),
        material: Surface(texture: tex, lit: false),
      ),
    );
    final cam = Camera(fov: 60, pitch: -0.25)..position = Vector3(0, 1.5, 38);
    final r = GpuRenderer();
    // (The first frame starts the copy with mip levels.)
    await r.renderImage(scene, cam, RenderOptions.clean, width: 8, height: 8);
    (double, int) speckle(Uint8List px) {
      // How far the top band's pixels are from an even red-blue mix.
      var sum = 0.0, n = 0;
      for (var y = 30; y < 50; y++) {
        for (var x = 0; x < 160; x++) {
          final i = (y * 160 + x) * 4;
          if (px[i] + px[i + 2] < 60) continue;
          sum += (px[i] - px[i + 2]).abs();
          n++;
        }
      }
      return (n == 0 ? 0 : sum / n, n);
    }

    final mipped = await _pixels(r, scene, cam, RenderOptions.clean);
    final plain = await _pixels(r, scene, cam, oldClean);
    expect(speckle(plain).$1, greaterThan(40), reason: 'no mips: speckled');
    expect(speckle(mipped).$2, greaterThan(1000), reason: 'the floor seen');
    expect(speckle(mipped).$1, lessThan(15), reason: 'mips: an even mix');
    r.dispose();
  });

  test('clean look: smooth edges (anti-aliasing)', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    if (!GpuRenderer.antiAliasAvailable) {
      markTestSkipped('no multisampling on this card');
      return;
    }
    // A white box turned on black: anti-aliased, its edges get grey steps.
    final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 60);
    scene.root.add(
      Node(
        mesh: boxMesh(1, 1, 1),
        material: Surface(color: 0xFFFFFFFF, lit: false),
        rotation: Quaternion.axisAngle(Vector3(0, 0, 1), 0.3),
      ),
    );
    final cam = Camera(fov: 50)..position = Vector3(0, 0, 3);
    int greys(Uint8List px) {
      var n = 0;
      for (var i = 0; i < px.length; i += 4) {
        if (px[i] > 30 && px[i] < 225) n++;
      }
      return n;
    }

    final r = GpuRenderer();
    final smooth = await _pixels(r, scene, cam, RenderOptions.clean);
    final hard = await _pixels(r, scene, cam, oldClean);
    expect(greys(hard), lessThan(5));
    expect(greys(smooth), greaterThan(100));
    // Pictures drawn apart too.
    final img = await r.renderImage(
      scene,
      cam,
      RenderOptions.clean,
      width: 160,
      height: 120,
    );
    final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    img.dispose();
    expect(greys(data.buffer.asUint8List()), greaterThan(100));
    r.dispose();
  });

  test('crisp surfaces keep their texels in the clean look', () async {
    if (!await GpuRenderer.prepare()) {
      markTestSkipped('no Flutter GPU here');
      return;
    }
    // A 4x4 red/blue checker filling the view: smooth, its cells blend
    // at their borders; crisp, every pixel is pure red or blue.
    final tex = await checkerTexture(0xFFFF0000, 0xFF0000FF, size: 4, cells: 4);
    Future<int> blended(bool crisp) async {
      final scene = Scene(sky: 0xFF000000, fogNear: 50, fogFar: 60);
      scene.root.add(
        Node(
          mesh: planeMesh(2, 2, split: 1, tile: 2),
          material: Surface(texture: tex, lit: false, crisp: crisp),
          rotation: Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
        ),
      );
      final cam = Camera(fov: 50)..position = Vector3(0, 0, 1.6);
      final px = await _pixels(GpuRenderer(), scene, cam, RenderOptions.clean);
      var n = 0;
      for (var i = 0; i < px.length; i += 4) {
        if (px[i] > 40 && px[i + 2] > 40) n++;
      }
      return n;
    }

    expect(await blended(false), greaterThan(500));
    // (Only the edges' smoothing against the black may mix.)
    expect(await blended(true), lessThan(60));
  });
}
