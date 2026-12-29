// A grenade thrown or a mine put down, played from the exported files: a
// realistic person's .glb with the clip, the item's own .glb where the
// clip says it is held, what comes off it (`pin`, `lever`) at the clip's
// own moments, and the effects its file names where it lands. Writes the
// frames of each.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/thrown_sheet_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=WHO=woman,man]
//     [--dart-define=ITEMS=smokeGrenade.pink,stepMine.rust]
//     [--dart-define=FIRST=true]  (the first-person file, through its eye)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/first_person.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' as items;
import 'package:vfx_kit/vfx_kit.dart' as fx;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/thrown');
const _who = String.fromEnvironment('WHO', defaultValue: 'woman,man');
const _items = String.fromEnvironment(
  'ITEMS',
  defaultValue: 'smokeGrenade.pink,stepMine.rust',
);
const _first = bool.fromEnvironment('FIRST');
const _w = 640, _h = 360, _fps = 25, _bg = 0xFF9A9CA2;

double _d(Object? n) => (n! as num).toDouble();

Iterable<Node> _all(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _all(c);
  }
}

Node? _named(Node root, String name) =>
    _all(root).where((n) => n.name == name).firstOrNull;

/// Shows hand shape [shape] on [side] (EXPORTS.md, Hands).
void _hand(Node root, String side, String shape) {
  final from = _all(root)
      .firstWhere((n) => n.skin != null && !n.name.startsWith('mesh_hand_'))
      .skin!;
  for (final n in _all(root)) {
    if (!n.name.startsWith('mesh_hand_${side}_')) continue;
    n.visible = n.name == 'mesh_hand_${side}_$shape';
    final old = n.skin;
    if (!n.visible || old == null) continue;
    if (identical(old.inverseBind, from.inverseBind)) continue;
    final now = Skin(
      joints: from.joints,
      inverseBind: from.inverseBind,
      jointIndices: old.jointIndices,
      weights: old.weights,
      mesh: n.mesh!,
    );
    now.bindPositions.setAll(0, old.bindPositions);
    now.bindNormals.setAll(0, old.bindNormals);
    n.skin = now;
  }
}

Matrix4 _world(Node root, Node to) {
  Matrix4? walk(Node n, Matrix4 m) {
    final here = m * n.local;
    if (identical(n, to)) return here;
    for (final c in n.children) {
      final f = walk(c, here);
      if (f != null) return f;
    }
    return null;
  }

  return walk(root, Matrix4.identity())!;
}

final _flips = <String, List<ui.Image>>{};

Future<List<ui.Image>> _flip(fx.VfxEffect e) async {
  if (_flips[e.name] case final had?) return had;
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

void main() {
  testWidgets('things thrown and put down', (tester) async {
    await tester.runAsync(() async {
      await GpuRenderer.prepare();
      final r = GpuRenderer();
      Directory(_out).createSync(recursive: true);
      for (final who in _who.split(',')) {
        for (final one in _items.split(',')) {
          await _film(r, who, one);
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}

Future<void> _film(GpuRenderer r, String who, String item) async {
  final [id, way] = item.split('.');
  final kind = items.plainKind(id)!;
  final glb = items.exportItemGlb(
    items.buildItemModel(
      items.ItemKit.repair(
        items.GameItemDesign(
          name: kind.label,
          family: kind.family,
          parts: {'${kind.family}Kind': id, '${kind.family}Way': '$id.$way'},
        ),
      ),
    ),
  );
  final told = glbJson(glb)!['extras']! as Map;
  final throws = told['use'] == 'throw';
  final clip = _first
      ? (throws ? 'fpThrow' : 'fpPlace')
      : (throws ? 'grenadeThrow' : 'minePlace');

  final design = RealisticDesign.dressed(
    sex: who == 'woman' ? RealisticSex.female : RealisticSex.male,
  );
  final Uint8List person;
  if (_first) {
    // (A gun in hand: only then is there such a file. It is put away.)
    final d = design.withWeapon(
      WeaponCarry.rightHand,
      const WeaponDesign('pistol'),
    );
    person = realisticFirstPersonJob((d.toJson(), 512))!;
  } else {
    final rig = realisticRig(RealisticBody.build(design));
    person = exportRealisticBody(
      design,
      picture: 512,
      faces: false,
      clips: [bakeRealisticClip(clip, rig)],
    ).glb;
  }
  final m = await loadGltfModel(person, name: who);
  final e =
      ((glbJson(person)!['animations']! as List).cast<Map>().firstWhere(
            (a) => a['name'] == clip,
          )['extras'])
          as Map;
  final play = e['everyday'] as Map? ?? e;
  final held = ((play['held'] as List).first as Map);
  final cues = {
    for (final c in (play['cues'] as List).cast<Map>())
      c['name'] as String: _d(c['at']),
  };
  final release = _d(held['release']);
  final thing = (await loadGltfModel(glb, name: id)).node;
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
    ..root.add(m.node)
    ..root.add(thing);
  final hold = _named(thing, 'grip')!.position.clone();
  final pin = _named(thing, 'pin'), lever = _named(thing, 'lever');
  final glow = _named(thing, 'glow');
  final pinAt = pin?.position.clone(), leverAt = lever?.position.clone();

  // (Which way up it is held: its own two directions along the hand's.)
  Quaternion inHand(Quaternion hand) {
    if (told['holdUp'] == null) return hand;
    Vector3 v(String k) =>
        Vector3.array([for (final x in told[k] as List) _d(x)]);
    final up = v('holdUp'), side = v('holdSide');
    final mid = up.cross(side);
    // (Its rows: the way back from those directions to the hand's own.)
    final own = Matrix4(
      side.x,
      mid.x,
      up.x,
      0, //
      side.y,
      mid.y,
      up.y,
      0, //
      side.z,
      mid.z,
      up.z,
      0, //
      0,
      0,
      0,
      1, //
    );
    return hand * (Quaternion.fromRotation(own.getRotation())..normalize());
  }

  final gripR = _named(m.node, 'grip_R')!, gripL = _named(m.node, 'grip_L')!;
  final tall = design.spec.height;
  // (Wide enough for a short throw, or for the mine and a step back.)
  final span = throws ? 2.7 : 2.1;
  const fov = _first ? firstPersonFov : 24.0;
  final cam = Camera(
    yaw: _first ? 0 : -math.pi / 2,
    pitch: _first ? 0 : -0.1,
    fov: fov,
    near: 0.02,
  );
  if (_first && cam.forward.z < 0) cam.yaw = math.pi;
  final tan = math.tan(fov / 2 * math.pi / 180);
  final eye = _first ? _named(m.node, 'eye')!.position.clone() : null;
  cam.position =
      eye ??
      Vector3(0, tall * (throws ? 0.62 : 0.52), throws ? 1.25 : 0.5) -
          cam.forward * (span / 2 / tan);
  final right = cam.forward.cross(Vector3(0, 1, 0)).normalized();
  final up = right.cross(cam.forward).normalized();
  (double, double, double) seen(Vector3 p) {
    final v = p - cam.position;
    final ppm = _h / (2 * v.dot(cam.forward) * tan);
    return (_w / 2 + v.dot(right) * ppm, _h / 2 - v.dot(up) * ppm, ppm);
  }

  final duration = m.animations[clip]!.duration;
  const land = _first ? 5.0 : 2.7, flight = _first ? 0.8 : 0.62;
  // (A mine is only put down: nobody is near when it goes off.)
  final boom = throws ? release + flight + 0.45 : double.infinity;
  final library = {for (final x in fx.vfxLibrary) x.name: x};
  final effects = (told['effects'] as List).cast<String>();
  final end = !throws
      ? duration + 0.4
      : boom + (told['lastsSeconds'] == null ? 1.0 : 1.6);
  Vector3? from;
  final frames = (end * _fps).round();
  for (var f = 0; f < frames; f++) {
    final now = f / _fps, t = math.min(now, duration - 1e-4);
    m.animations[clip]!.apply(t);
    final hands = {...e['hands'] as Map};
    for (final c in (e['handChanges'] as List? ?? const []).cast<Map>()) {
      if (_d(c['at']) <= t + 1e-6) hands[c['hand']] = c['shape'];
    }
    for (final s in ['L', 'R']) {
      _hand(m.node, s, hands[s] as String);
    }
    updateSkins(m.node);
    final hr = _world(m.node, gripR), hl = _world(m.node, gripL);
    void at(Vector3 p, Quaternion q) => thing
      ..rotation = q
      ..position = p - q.rotated(hold);
    if (throws) {
      if (now < release) {
        at(
          hr.getTranslation(),
          inHand(Quaternion.fromRotation(hr.getRotation())..normalize()),
        );
        from = hr.getTranslation();
      } else {
        final u = ((now - release) / flight).clamp(0.0, 1.0);
        final low = 0.034, a = from!;
        at(
          Vector3(
            a.x * (1 - u),
            a.y + (low - a.y) * u + 4 * 0.35 * u * (1 - u),
            a.z + (land - a.z) * u,
          ),
          Quaternion.axisAngle(Vector3(1, 0, 0), u * 4.5 * math.pi),
        );
      }
      if (pin != null) {
        final k = now - cues['pinOut']!;
        // (Off in the left hand, then dropped.)
        pin.visible = k < 0;
        pin.position = pinAt!;
      }
      if (lever != null) {
        lever.visible = now < release + 0.04;
        lever.position = leverAt!;
      }
    } else {
      final low = Vector3(0, hold.y, _d((held['to'] as List?)?[2] ?? 0));
      if (now < release) {
        final mid = (hr.getTranslation() + hl.getTranslation()) * 0.5;
        at(mid, Quaternion.identity());
        // (A mine with a handle is held by its rim: over its middle.)
        thing.position = mid - Vector3(0, 0.03, 0);
      } else if (!_first) {
        thing
          ..rotation = Quaternion.identity()
          ..position = Vector3(low.x, 0, low.z);
      }
    }
    glow?.visible = true;
    final gone = now >= boom && told['lastsSeconds'] == null;
    thing.visible = !gone;
    final img = await r.renderImage(
      scene,
      cam,
      FacetLook.clean.render.copyWith(fog: false),
      width: _w,
      height: _h,
    );
    r.clearCache();
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
    if (now >= boom) {
      final tint = told['smokeColour'] as String?;
      for (final name in effects) {
        final x = library[name]!;
        final n = ((now - boom) * x.fps).floor();
        if (n >= x.frames && !x.loop) continue;
        final im = (await _flip(x))[n % x.frames];
        final (px, py, ppm) = seen(Vector3(0, 0.05, land));
        final side = x.frameMetres * ppm;
        c.drawImageRect(
          im,
          ui.Rect.fromLTWH(0, 0, im.width * 1.0, im.height * 1.0),
          ui.Rect.fromLTWH(
            px - x.framePivotX * side,
            py - x.framePivotY * side,
            side,
            side,
          ),
          ui.Paint()
            ..colorFilter = tint == null
                ? null
                : ui.ColorFilter.mode(
                    ui.Color(
                      0xFF000000 | int.parse(tint.substring(1), radix: 16),
                    ),
                    ui.BlendMode.modulate,
                  ),
        );
      }
    }
    final done = await rec.endRecording().toImage(_w, _h);
    final png = await done.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/${id}_${who}_${'$f'.padLeft(3, '0')}.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }
}
