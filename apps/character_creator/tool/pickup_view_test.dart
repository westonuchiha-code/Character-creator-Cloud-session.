// The pickups as a first person game shows them, from the exported files
// alone: the character's own first-person arms with a gun, and each pickup
// where its `pickup` data says (EXPORTS.md, "Pickups").
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//       tool/pickup_view_test.dart --dart-define=OUT=/some/dir
//       [--dart-define=WALK=true]  (frames of a walk past them, floating
//                                   and turning, each taken in turn)
//       [--dart-define=ITEMS=aidKit.green,ammoCrate.wood]
//       [--dart-define=REAL=true]  (real size, not `scaleToSee`)
//
// Writes floor.png, or walk_000.png and on.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/first_person.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' as items;
import 'package:vfx_kit/vfx_kit.dart' as fx;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/pickups');
const _walk = bool.fromEnvironment('WALK');
const _real = bool.fromEnvironment('REAL');
const _items = String.fromEnvironment(
  'ITEMS',
  defaultValue:
      'healthCanister.mint,healthCase.orange,armorHelmet.white,'
      'armorPlate.cobalt,armorVest.olive,ammoBag.denim,powerRing.gold,'
      'powerSneaker.sunset,powerShades.violet,powerMedal.silver,'
      'powerFlame.ember',
);
const _bg = 0xFF9A9CA2;

Node? _named(Node n, String name) {
  if (n.name == name) return n;
  for (final c in n.children) {
    if (_named(c, name) case final Node found) return found;
  }
  return null;
}

/// A pickup read from its file, over its own middle.
class _Pickup {
  _Pickup(this.node, this.data);
  final Node node;
  final Map data;

  double get scale => _real ? 1 : (data['scaleToSee'] as num).toDouble();
  double get height => (data['height'] as num) * scale;

  static Future<_Pickup> load(String id) async {
    final [kind, way] = id.split('.');
    final k = items.plainKinds.firstWhere((k) => k.id == kind);
    final glb = items.exportItemGlb(
      items.buildItemModel(
        items.ItemKit.repair(
          items.GameItemDesign(
            name: k.label,
            family: k.family,
            parts: {'${k.family}Kind': kind, '${k.family}Way': id},
          ),
        ),
      ),
    );
    final json = glbJson(glb)!;
    expect(way, (json['extras'] as Map)['colourway']);
    final node = (await loadGltfModel(glb, name: id)).node;
    return _Pickup(node, (json['extras'] as Map)['pickup'] as Map);
  }

  /// Lying where it lies, or floating with its middle [lift] up, its face
  /// to the front, turned by [turn].
  Node put(Vector3 at, {double? lift, double turn = 0}) {
    if (lift == null) {
      return Node(
        position: at,
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
        scale: Vector3.all(scale),
        children: [node],
      );
    }
    final m = [for (final v in data['middle'] as List) (v as num).toDouble()];
    return Node(
      position: at + Vector3(0, lift, 0),
      scale: Vector3.all(scale),
      rotation:
          Quaternion.axisAngle(Vector3(0, 1, 0), turn) *
          Quaternion.axisAngle(
            Vector3(1, 0, 0),
            (data['faceUpDegrees'] as num) * math.pi / 180,
          ),
      children: [
        Node(position: -Vector3(m[0], m[1], m[2]), children: [node]),
      ],
    );
  }
}

final _flips = <String, List<ui.Image>>{};

Future<List<ui.Image>> _flip(fx.VfxEffect e) async {
  final had = _flips[e.name];
  if (had != null) return had;
  final out = <ui.Image>[];
  for (final f in fx.renderFrames(e, size: fx.drawnFrameSize(e), room: true)) {
    final b = await ui.ImmutableBuffer.fromUint8List(
      Uint8List.fromList(fx.encodePng(f)),
    );
    final d = await ui.ImageDescriptor.encoded(b);
    out.add((await (await d.instantiateCodec()).getNextFrame()).image);
  }
  return _flips[e.name] = out;
}

/// The effect [name], [age] seconds in, standing at [at].
Future<Node?> _effect(String name, double age, Vector3 at, double size) async {
  final e = fx.vfxLibrary.firstWhere((e) => e.name == name);
  var n = (age * e.fps).floor();
  if (e.loop) n %= e.frames;
  if (n >= e.frames) return null;
  final im = (await _flip(e))[n], side = e.frameMetres * size;
  final b = MeshBuilder();
  // (The eye looks along +Z: +X is to its left.)
  for (final (u, v) in const [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]) {
    b.vertex(
      at.x - (u - e.framePivotX) * side,
      at.y - (v - e.framePivotY) * side,
      at.z,
      0,
      0,
      -1,
      u,
      v,
    );
  }
  b
    ..triangle(0, 1, 2)
    ..triangle(0, 2, 3);
  return Node(
    mesh: b.build(),
    material: Surface(
      texture: im,
      lit: false,
      doubleSided: true,
      fogged: false,
      crisp: true,
    ),
  );
}

Future<ui.Image> _slab(int colour) async {
  final rec = ui.PictureRecorder();
  final r = math.Random(colour);
  final c = ui.Canvas(rec)..drawColor(ui.Color(colour), ui.BlendMode.src);
  for (var i = 0; i < 500; i++) {
    c.drawRect(
      ui.Rect.fromLTWH(r.nextInt(64) * 1.0, r.nextInt(64) * 1.0, 1, 1),
      ui.Paint()
        ..color = r.nextBool()
            ? const ui.Color(0x14FFFFFF)
            : const ui.Color(0x18000000),
    );
  }
  c.drawRect(
    const ui.Rect.fromLTWH(0.5, 0.5, 63, 63),
    ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..color = const ui.Color(0x50000000),
  );
  return rec.endRecording().toImage(64, 64);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the pickups in first person', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final all = [for (final id in _items.split(',')) await _Pickup.load(id)];

    // The arms and the gun.
    const gun = WeaponDesign('pistol', 'melon');
    final d = RealisticDesign.dressed(sex: RealisticSex.female)
        .withWeapon(WeaponCarry.rightHand, gun);
    final glb = realisticFirstPersonJob((d.toJson(), 512))!;
    final arms = await loadGltfModel(glb, name: 'arms');
    final json = glbJson(glb)!;
    final grip = (json['nodes']! as List).cast<Map>().firstWhere(
      (n) => n['name'] == 'grip_R',
    );
    _named(arms.node, 'grip_R')!.add(
      (await loadGltfModel(exportGearGlb(gun)!, name: 'gun')).node
        ..scale = Vector3.all(
          ((grip['extras'] as Map)['gearScale'] as num).toDouble(),
        ),
    );
    final clip = (json['animations']! as List).cast<Map>().firstWhere(
      (a) => a['name'] == 'fpIdle',
    );
    final hands = (clip['extras'] as Map)['hands'] as Map;
    void shape(Node n) {
      if (n.name.startsWith('mesh_hand_')) {
        n.visible =
            n.name == 'mesh_hand_L_${hands['L']}' ||
            n.name == 'mesh_hand_R_${hands['R']}';
      }
      n.children.forEach(shape);
    }

    shape(arms.node);
    final slabs = [
      for (final c in const [0xFF7C7F88, 0xFF70737D]) await _slab(c),
    ];

    final eye = _named(arms.node, 'eye')!.position.clone();
    Future<void> shoot(
      String name,
      List<Node> things, {
      required double t,
      required double gone,
      required int w,
      required int h,
      double down = 0.24,
    }) async {
      arms.animations['fpIdle']!.apply(t % arms.animations['fpIdle']!.duration);
      updateSkins(arms.node);
      final floor = [
        for (final (k, im) in slabs.indexed)
          () {
            final b = MeshBuilder();
            var n = 0;
            for (var i = -5; i < 5; i++) {
              for (var j = 0; j < 16; j++) {
                final row = j + gone.floor();
                if ((i + row) % 2 != k) continue;
                final z = row - gone;
                for (final (u, v) in const [
                  (0.0, 0.0),
                  (1.0, 0.0),
                  (1.0, 1.0),
                  (0.0, 1.0),
                ]) {
                  b.vertex(i + u, 0, z + v, 0, 1, 0, u, v);
                }
                b
                  ..triangle(n, n + 2, n + 1)
                  ..triangle(n, n + 3, n + 2);
                n += 4;
              }
            }
            return Node(
              mesh: b.build(),
              material: Surface(texture: im, lit: false, doubleSided: true),
              layer: -1,
            );
          }(),
      ];
      // (Looking down by [down]: the world is turned up round the eye, the
      // arms stay before it.)
      final scene = Scene(sky: _bg, fogColor: _bg, fogNear: 7, fogFar: 15)
        ..root.add(arms.node)
        ..root.add(
          Node(
            position: eye,
            rotation: Quaternion.axisAngle(Vector3(1, 0, 0), -down),
            children: [
              Node(position: -eye, children: [...floor, ...things]),
            ],
          ),
        );
      final cam = Camera(yaw: 0, pitch: 0, fov: 60, near: 0.02);
      if (cam.forward.z < 0) cam.yaw = math.pi;
      cam.position = eye.clone();
      final img = await r.renderImage(
        scene,
        cam,
        FacetLook.clean.render,
        width: w,
        height: h,
      );
      scene.root.children.clear();
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      r.clearCache();
    }

    if (!_walk) {
      // Resting on the floor, two rows.
      final per = (all.length / 2).ceil();
      await shoot(
        'floor',
        [
          for (final (i, p) in all.indexed)
            p.put(
              Vector3(
                // (Clear of the gun.)
                i < per
                    ? 1.3 - i * 0.6 - (i > 2 ? 0.65 : 0)
                    : ((per - 1) / 2 - i % per) * 0.95,
                0,
                i < per ? 2.15 : 3.4,
              ),
              turn: math.pi + 0.35,
            ),
        ],
        t: 0,
        gone: 0,
        w: 1280,
        h: 800,
        down: 0.42,
      );
      return;
    }

    // Walking past them, each taken as it is reached.
    const fps = 12.5, speed = 1.5, apart = 1.35, first = 3.2;
    final taken = <int, double>{};
    final frames = (((all.length - 1) * apart + first + 0.6) / speed * fps)
        .round();
    for (var f = 0; f < frames; f++) {
      final t = f / fps, gone = t * speed;
      final things = <Node>[];
      for (final (i, p) in all.indexed) {
        final x = i.isEven ? 0.5 : 0.02;
        final at = Vector3(x, 0, first + i * apart - gone);
        if (at.z > 9) continue;
        final lift = 0.62 + 0.04 * math.sin(t * 2.4 + i);
        final effects = p.data['effects'] as Map;
        if (at.z < 1.25) taken.putIfAbsent(i, () => t);
        if (taken[i] case final double when_) {
          // (The effects stay before the eye.)
          for (final e in effects['taken'] as List) {
            final n = await _effect(
              e as String,
              t - when_,
              Vector3(x, lift, 1.3),
              0.6,
            );
            if (n != null) things.add(n);
          }
          continue;
        }
        things.add(p.put(at, lift: lift, turn: math.pi + t * 1.7 + i));
        final n = await _effect(
          effects['idle'] as String,
          t + i * 0.3,
          at + Vector3(0, lift + 0.12, -0.25),
          0.7,
        );
        if (n != null) things.add(n);
      }
      await shoot(
        'walk_${'$f'.padLeft(3, '0')}',
        things,
        t: t,
        gone: gone,
        w: 480,
        h: 320,
      );
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
