import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:character_creator/src/realistic/realistic_jobs.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart' show RealisticDesign;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<Node> _all(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _all(c);
  }
}

void _show(Node root, String side, String shape) {
  final hands = [
    for (final n in _all(root))
      if (n.name.startsWith('mesh_hand_${side}_')) n,
  ];
  final own = hands.firstWhere((n) => n.name == 'mesh_hand_${side}_open');
  for (final n in hands) {
    final on = n.name == 'mesh_hand_${side}_$shape';
    n.visible = on;
    if (on && !identical(n, own)) {
      final from = _all(own).firstWhere((x) => x.skin != null).skin!;
      final m = _all(n).firstWhere((x) => x.skin != null);
      m.skin = Skin(joints: from.joints, inverseBind: from.inverseBind, jointIndices: m.skin!.jointIndices, weights: m.skin!.weights, mesh: m.mesh!);
    }
  }
}

// (move, seconds shown)
const shows = <String, List<(String, double)>>{
  'dance1': [('chainAlley', 9.6)],
  'dance2': [('chainBlock', 9.6)],
  'poses': [('posePower', 1.6), ('poseHipsCross', 1.6), ('emoTriumph', 1.6), ('poseArmsFolded', 1.6), ('poseHandsBehindHead', 1.6), ('poseHipsBack', 1.6)],
  'battle': [('battleIdle', 1.2), ('attack', 1.3), ('battleIdle', 0.4), ('castMagic', 1.9), ('hit', 0.9), ('battleIdle', 0.5), ('special', 1.8), ('battleIdle', 0.4), ('guard', 1.2)],
  'spin': [('standEasy', 9.6)],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('x', () async {
    const out = String.fromEnvironment('OUT');
    const only = String.fromEnvironment('ONLY');
    const fps = int.fromEnvironment('FPS', defaultValue: 12);
    const every = int.fromEnvironment('EVERY', defaultValue: 1);
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    final j = (jsonDecode(File(const String.fromEnvironment('DESIGN')).readAsStringSync()) as Map).cast<String, Object?>();
    for (final MapEntry(key: name, value: list) in shows.entries) {
      if (only.isNotEmpty && !only.split(',').contains(name)) continue;
      Directory('$out/$name').createSync(recursive: true);
      final glb = realisticGlbJob((j, {for (final s in list) s.$1}.toList(), false, 512));
      final m = await loadGltfModel(glb, name: name);
      if (name == 'battle') {
        _show(m.node, 'R', 'fist');
        final swords = weaponTypesOf(WeaponKind.sword).where((t) => t.carry == WeaponCarry.rightHand || true).toList(); double len(String id) { final b = buildWeaponModel(WeaponDesign(id))!.mesh.positions; var z = 0.0; for (var q = 2; q < b.length; q += 3) { z = math.max(z, b[q]); } return z; } for (final t in swords) { print('SWORD ${t.id} ${len(t.id).toStringAsFixed(2)}'); } swords.sort((x, y) => (len(x.id) - 0.85).abs().compareTo((len(y.id) - 0.85).abs())); final sword = swords.first;
        final g = await loadGltfModel(exportGearGlb(WeaponDesign(sword.id), look: FacetLook.clean)!, name: 'sword');
        final k = weaponScale(RealisticDesign.fromJson(j).spec);
        _all(m.node).firstWhere((n) => n.name == 'grip_R').add(Node(name: 'held', scale: Vector3(k, k, k), children: [g.node]));
      }
      final a = Animator(m.animations);
      final frames = (9.6 * fps).round();
      var i = -1;
      var next = 0.0;
      for (var f = 0; f < frames; f++) {
        final t = f / fps;
        while (i + 1 < list.length && t >= next - 1e-6) {
          i++;
          next += list[i].$2;
          final key = m.animations.keys.firstWhere((k) => k == list[i].$1 || k.startsWith('${list[i].$1}|'), orElse: () => throw '${list[i].$1} not in ${m.animations.keys}');
          a.play(key, fade: f == 0 ? 0 : 0.22);
        }
        a.update(f == 0 ? 0 : 1 / fps);
        if (f % every != 0) continue;
        final yaw = switch (name) { 'spin' => 2 * math.pi * t / 4.8, 'battle' => 0.7, _ => 0.0 };
        const fov = 12.0, tall = 2.15, w = 360, h = 520;
        final cam = Camera(yaw: yaw, pitch: -0.03, fov: fov, near: 0.5);
        cam.position = Vector3(0, 0.95, 0) - cam.forward * (tall / 2 / math.tan(fov / 2 * math.pi / 180));
        final img = await r.renderImage(Scene(sky: 0xFFB9BDC6, fogNear: 500, fogFar: 900)..root.add(m.node), cam, FacetLook.clean.render.copyWith(fog: false), width: w, height: h);
        File('$out/$name/${f.toString().padLeft(4, '0')}.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        if (f % 24 == 0) r.clearCache();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
