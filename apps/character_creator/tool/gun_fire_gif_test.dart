// Each of the Weapon Creator's guns fired, played from its exported file
// alone (`extras.gun.shot`), the way a game does: its parts move, a flash,
// the smoke and the shot start at `muzzle`, the empty case (item_kit's
// model, from its own file) flies out of `eject`, and it kicks. Writes the
// frames; make the GIF with ffmpeg.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/gun_fire_gif_test.dart --dart-define=OUT=/some/dir \
//     [--dart-define=TYPES=pistol] [--dart-define=SLOW=2]
//     [--dart-define=ROUND=electric]
//     [--dart-define=PARTS=barrel.spinning+magazine.pan]
//   ffmpeg -framerate 30 -i pistol_%03d.png pistol.gif
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:item_kit/item_kit.dart' as items;
import 'package:vfx_kit/vfx_kit.dart' as fx;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/gun_fire');
const _types = String.fromEnvironment('TYPES');
const _round = String.fromEnvironment('ROUND');
const _parts = String.fromEnvironment('PARTS');

/// Gun [id], with the parts PARTS names (`barrel.spinning+magazine.pan`).
WeaponDesign _gun(String id) {
  var d = WeaponDesign(id);
  for (final one in _parts.split('+')) {
    if (one.isEmpty) continue;
    final [slot, part] = one.split('.');
    final all = weaponPartsOf(WeaponSlot.values.byName(slot));
    d = d.withPart(all.firstWhere((p) => p.id == part));
  }
  return d;
}

const _slow = int.fromEnvironment('SLOW', defaultValue: 1);
const _bg = 0xFF3A3D48;
const _w = 560, _h = 320;

Vector3 _v(Object? l) {
  final v = [for (final x in l! as List) (x as num).toDouble()];
  return Vector3(v[0], v[1], v[2]);
}

double _d(Object? n) => (n! as num).toDouble();

/// How far a part has moved at [t], from its times in the file.
double _at(List keys, double t) {
  final k = [for (final e in keys.cast<List>()) (_d(e[0]), _d(e[1]))];
  if (t <= k.first.$1) return k.first.$2;
  for (var i = 1; i < k.length; i++) {
    if (t < k[i].$1) {
      final f = (t - k[i - 1].$1) / (k[i].$1 - k[i - 1].$1);
      return k[i - 1].$2 + (k[i].$2 - k[i - 1].$2) * f;
    }
  }
  return k.last.$2;
}

Iterable<Node> _all(Node n) sync* {
  yield n;
  for (final c in n.children) {
    yield* _all(c);
  }
}

final _flips = <String, List<ui.Image>>{};

/// The pictures of an effect, as its exported sheet has them.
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

/// The exported model of the empty case [id].
Future<Node> _case(String id) async {
  final kind = items.plainKinds.firstWhere((k) => k.id == id);
  final d = items.ItemKit.repair(
    items.GameItemDesign(
      name: kind.label,
      family: kind.family,
      parts: {
        '${kind.family}Kind': id,
        '${kind.family}Way': '$id.${kind.ways.first.id}',
      },
    ),
  );
  final glb = items.exportItemGlb(items.buildItemModel(d));
  return (await loadGltfModel(glb, name: id)).node;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the guns fired', () async {
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();
    Directory(_out).createSync(recursive: true);
    final library = {for (final e in fx.vfxLibrary) e.name: e};
    for (final type in weaponTypesOf(WeaponKind.gun)) {
      if (_types.isNotEmpty && !_types.split(',').contains(type.id)) continue;
      final glb = exportGearGlb(_gun(type.id))!;
      final json = glbJson(glb)!;
      final gun = (json['extras']! as Map)['gun'] as Map;
      final shot = gun['shot'] as Map, moves = gun['parts'] as Map;
      final node = (await loadGltfModel(glb, name: type.id)).node;
      final parts = {
        for (final n in _all(node))
          if (moves.containsKey(n.name)) n.name: n,
      };
      final rest = {for (final e in parts.entries) e.key: e.value.position};
      final marks = {
        for (final n in (json['nodes']! as List).cast<Map>())
          if (n['translation'] != null) n['name']: _v(n['translation']),
      };
      final casing = shot['casing'] as Map?;
      final shell = casing?['when'] == 'shot'
          ? await _case(casing!['item'] as String)
          : null;

      // The gun stood up, its muzzle to the picture's right.
      final stand =
          Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2) *
          Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat - math.pi / 2);
      final kick = Node(children: [node]);
      final turn = Matrix4.compose(Vector3.zero(), stand, Vector3.all(1));
      final aim = turn.transformed3(_v(gun['aim']));
      final muzzle = marks['muzzle']!;
      final reach = muzzle.length;
      final span = 0.5 + reach * 1.1;
      final target = Vector3(reach * 0.75, 0.09, 0);
      const fov = 22.0;
      final cam = Camera(fov: fov, near: 0.02);
      cam.position =
          target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
      final ppm = _h / span;

      final auto = shot['auto'] == true;
      final gap = auto ? _d(shot['every']) : math.max(_d(shot['every']), 0.55);
      final fires = [for (var i = 0; i < (auto ? 9 : 3); i++) 0.2 + i * gap];
      final flash = shot['flash'] as Map, kicks = shot['recoil'] as Map;
      final pick = (flash['pick'] as List).cast<String>();
      final special = (shot['special'] as Map)[_round] as Map?;
      final frames = ((fires.last + 1.1) * 30 * _slow).round();
      for (var f = 0; f < frames; f++) {
        final t = f / 30 / _slow;
        // ---- the kick and the parts
        var climb = 0.0, back = 0.0;
        for (final s in fires) {
          final a = t - s, up = _d(kicks['up']), end = _d(kicks['settle']);
          if (a < 0 || a > end) continue;
          final k = a < up
              ? math.sin(a / up * math.pi / 2)
              : 0.5 + 0.5 * math.cos((a - up) / (end - up) * math.pi);
          climb = math.max(climb, k * _d(kicks['climbDegrees']));
          back = math.max(back, k * _d(kicks['backMetres']));
        }
        for (final e in (shot['parts'] as Map).entries) {
          final how = moves[e.key] as Map;
          var k = 0.0;
          for (final s in fires) {
            final x = _at(e.value as List, t - s);
            k = how['round'] == true ? k + x : math.max(k, x);
          }
          final p = parts[e.key]!, axis = _v(how['axis']);
          if (how['move'] == 'turn') {
            p.rotation = Quaternion.axisAngle(
              axis,
              k * _d(how['degrees']) * math.pi / 180,
            );
          } else {
            p.position = rest[e.key]! + axis * (k * _d(how['metres']));
          }
        }
        kick
          ..rotation =
              Quaternion.axisAngle(Vector3(0, 0, 1), climb * math.pi / 180) *
              stand
          ..position = aim * -back;
        final held = Matrix4.compose(
          kick.position,
          kick.rotation,
          Vector3.all(1),
        );
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(kick);
        // ---- the cases in the air
        if (shell != null) {
          final v = turn.transformed3(_v(casing!['velocity']));
          final from = turn.transformed3(marks['eject']!);
          for (final s in fires) {
            final a = t - s - _d(casing['at']);
            if (a < 0 || a > 0.7) continue;
            final fall = _d(casing['gravity']) / 2 * a * a;
            scene.root.add(
              Node(
                position: from + v * a - Vector3(0, fall, 0),
                rotation: Quaternion.axisAngle(
                  Vector3(0.3, 0.2, 1).normalized(),
                  a * _d(casing['turnsPerSecond']) * 2 * math.pi,
                ),
                children: [shell],
              ),
            );
          }
        }
        final img = await r.renderImage(
          scene,
          cam,
          FacetLook.clean.render.copyWith(fog: false),
          width: _w,
          height: _h,
        );
        scene.root.children.clear();

        // ---- the effects, at the muzzle
        final record = ui.PictureRecorder();
        final c = ui.Canvas(record)..drawImage(img, ui.Offset.zero, ui.Paint());
        Future<void> play(
          String name,
          double age, {
          double scale = 1,
          double thickness = 1,
          bool flip = false,
          bool still = true,
        }) async {
          final e = library[name]!;
          final i = (age * e.fps).floor();
          if (age < 0 || i >= e.frames) return;
          final im = (await _flip(e))[i];
          final side = e.frameMetres * ppm * scale;
          final p = (still ? turn : held).transformed3(muzzle);
          c
            ..save()
            ..translate(
              _w / 2 + (p.x - target.x) * ppm,
              _h / 2 - (p.y - target.y) * ppm,
            );
          if (!still) c.rotate(-climb * math.pi / 180);
          c.scale(1, flip ? -thickness : thickness);
          c
            ..drawImageRect(
              im,
              ui.Rect.fromLTWH(0, 0, im.width * 1.0, im.height * 1.0),
              ui.Rect.fromLTWH(
                -e.framePivotX * side,
                -e.framePivotY * side,
                side,
                side,
              ),
              ui.Paint(),
            )
            ..restore();
        }

        final trail = ((shot['tracer'] as Map)['shot'] as List).first as String;
        for (final (i, s) in fires.indexed) {
          final age = t - s;
          if (shot['smoke'] case final Map m) {
            await play(m['shot'] as String, age, scale: 0.6);
          }
          await play(
            (special?['shot'] ?? trail) as String,
            age,
            thickness: special == null
                ? _d((shot['tracer'] as Map)['thickness'])
                : 1,
          );
          await play(
            (special?['flash'] ?? pick[(i * 5 + 2) % pick.length]) as String,
            age,
            scale: _d(flash['scale']),
            flip: i.isOdd,
            still: false,
          );
        }
        final out = await record.endRecording().toImage(_w, _h);
        final png = await out.toByteData(format: ui.ImageByteFormat.png);
        File('$_out/${type.id}_${'$f'.padLeft(3, '0')}.png')
            .writeAsBytesSync(png!.buffer.asUint8List());
        r.clearCache();
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
