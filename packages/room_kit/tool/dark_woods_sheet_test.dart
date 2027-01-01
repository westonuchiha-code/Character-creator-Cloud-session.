// The dark woods (dark_woods.dart) for review, in the realistic look
// under a grey sky: each piece, then a wood's edge and a field of deep
// grass walked up to, with a post 1.7 m high for scale.
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/dark_woods_sheet_test.dart --dart-define=OUT=<folder>
//   (ONLY=ntdPineTall: one piece, or SCENE=edge / SCENE=grass /
//   SCENE=steps: the three heights of grass side by side,
//   SCENE=young: the young pine's colours before a wood's edge, close to,
//   SCENE=bank: an earth bank along a rise, with its way up)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'build/dark_woods');
const _only = String.fromEnvironment('ONLY');
const _scene = String.fromEnvironment('SCENE');
const _w = 640, _h = 640;

void main() {
  test('pieces', () async {
    final l = FontLoader('Label')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
                .readAsBytesSync(),
          ),
        ),
      );
    await l.load();
    Directory(_out).createSync(recursive: true);
    expect(await GpuRenderer.prepare(), isTrue);
    final r = GpuRenderer();

    Future<ui.Image> shot(
      RoomDesign d,
      double dist,
      double up,
      double h, {
      List<Node> extra = const [],
    }) async {
      final view = await instantiateRoom(
        buildRoomModel(d, look: FacetLook.clean),
      );
      final s = Scene(
        sky: 0xFFB4B8B8,
        ambient: 0xFF90969A,
        sunDirection: Vector3(-0.5, -1, -0.6),
        sunColor: 0xFF706C60,
        fogNear: 200,
        fogFar: 400,
      );
      s.root.add(view.root);
      extra.forEach(s.root.add);
      final eye = Vector3(dist * 0.62, up, dist * 0.8);
      final v = (Vector3(0, h, 0) - eye).normalized();
      final c = Camera(
        yaw: math.atan2(-v.x, -v.z),
        pitch: math.asin(v.y),
        fov: 45,
        near: 0.1,
      )..position = eye;
      late ui.Image img;
      for (var i = 0; i < 2; i++) {
        img = await r.renderImage(
          s,
          c,
          RenderOptions.clean.copyWith(drawDistance: 300),
          width: _w,
          height: _h,
        );
      }
      return img;
    }

    Future<void> sheet(String name, List<(String, ui.Image)> all) async {
      const across = 3;
      final down = (all.length / across).ceil();
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec);
      for (final (i, (label, img)) in all.indexed) {
        final at = ui.Offset(i % across * _w * 1.0, i ~/ across * _h * 1.0);
        c.drawImage(img, at, ui.Paint());
        final b =
            ui.ParagraphBuilder(
                ui.ParagraphStyle(fontFamily: 'Label', fontSize: 20),
              )
              ..pushStyle(ui.TextStyle(color: const ui.Color(0xFF101010)))
              ..addText(label);
        c.drawParagraph(
          b.build()..layout(const ui.ParagraphConstraints(width: 470)),
          at + const ui.Offset(8, 6),
        );
      }
      final img = await rec.endRecording().toImage(_w * across, _h * down);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    RoomDesign land(int cells, {String floor = 'phGrass'}) => RoomDesign(
      name: 'piece',
      width: cells,
      depth: cells,
      floor: floor,
      outdoor: true,
      style: RoomStyle.realistic,
    );
    int triangles(RoomDesign d) {
      int of(RoomPart p) =>
          (p.mesh?.triangleCount ?? 0) +
          p.children.fold(0, (a, c) => a + of(c));
      return of(buildRoomModel(d, look: FacetLook.clean).root);
    }

    final bare = triangles(land(60));
    final all = <(String, ui.Image)>[];
    for (final k in roomObjects.where((t) => t.id.startsWith('ntd'))) {
      if (_scene != '' || _only != '' && _only != k.id) continue;
      final (d, why) = placeObject(
        land(60),
        k.id,
        30 - (k.w / 2).floor(),
        30 - (k.d / 2).floor(),
        0,
      );
      expect(d, isNotNull, reason: '${k.id}: $why');
      final size = math.max(k.height, k.w * 0.5);
      all.add((
        '${k.id}  ${triangles(d!) - bare} tris',
        await shot(d, size * 1.35 + 1, 1.7 + size * 0.1, k.height * 0.45),
      ));
    }
    if (all.isNotEmpty) await sheet('pieces', all);

    RoomDesign put(RoomDesign d, String type, int x, int z, [int turn = 0]) =>
        placeObject(d, type, x, z, turn).$1 ?? d;
    if (_only == '' && (_scene == '' || _scene == 'edge')) {
      var d = repairRoom(
        land(120).copyWith(
          linings: [
            const RoomLining(
              id: 'edge',
              kind: LiningKind.pines,
              points: [(16, 58), (40, 44), (64, 40), (104, 50)],
            ),
          ],
        ),
      );
      for (final (i, (x, z)) in const [
        (36, 56), (50, 50), (60, 54), (72, 48), (84, 56), (44, 64), //
      ].indexed) {
        d = put(
          d,
          const [
            'ntdPineTall', 'ntdDeadClaw', 'ntdPineBroad', //
            'ntdPineLean', 'ntdDeadForked', 'ntdDeadLean',
          ][i],
          x,
          z,
        );
      }
      await sheet('edge', [
        (
          '${triangles(d) - triangles(land(120))} tris',
          await shot(d, 20, 1.7, 4),
        ),
      ]);
    }
    if (_only == '' && (_scene == '' || _scene == 'young')) {
      var d = repairRoom(
        land(80).copyWith(
          linings: [
            const RoomLining(
              id: 'edge',
              kind: LiningKind.pines,
              points: [(12, 36), (68, 36)],
            ),
          ],
        ),
      );
      const ways = [null, 'rust', 'ashen', 'wine'];
      for (final (i, w) in ways.indexed) {
        final (next, why) = placeObject(
          d,
          'ntdPineYoung',
          32 + i * 4,
          42,
          0,
          id: 'young_$i',
        );
        expect(next, isNotNull, reason: why);
        d = next!.copyWith(
          objects: [
            for (final o in next.objects)
              o.id == 'young_$i' ? o.copyWith(colourway: () => w) : o,
          ],
        );
      }
      await sheet('young', [
        (
          'original, rust, ashen, wine; post 1.7 m',
          await shot(
            d,
            8,
            1.8,
            1.3,
            extra: [
              Node(
                mesh: boxMesh(0.1, 1.7, 0.1),
                material: Surface(color: 0xFFE8E0D0),
                position: Vector3(4.2, 0.85, 1.5),
              ),
            ],
          ),
        ),
      ]);
    }
    if (_only == '' && (_scene == '' || _scene == 'bank')) {
      // (Land that steps up 1.5 m, a slope built out to it at one end.)
      final flat = land(60);
      final (nx, nz) = RoomTerrain.pointsFor(60, 60);
      double ease(double v) {
        final t = v.clamp(0.0, 1.0);
        return t * t * (3 - 2 * t);
      }

      final t = RoomTerrain(
        nx: nx,
        nz: nz,
        heights: Float32List.fromList([
          for (var j = 0; j < nz; j++)
            for (var i = 0; i < nx; i++)
              () {
                final foot = 15 + math.sin(i / 4);
                final face = ease((foot - 0.2 - j) / 1.5);
                final slope = ((foot + 10 - j) / 11).clamp(0.0, 1.0);
                final on = 1 - ease(((i - 6).abs() - 3) / 3);
                return 1.5 * (face + (math.max(slope, face) - face) * on);
              }(),
        ]),
      );
      final d = repairRoom(
        flat.copyWith(
          terrain: () => t,
          linings: [
            RoomLining(
              id: 'bank',
              kind: LiningKind.bank,
              points: [
                for (var x = 9; x <= 29; x += 4)
                  (x * 2, ((15 + math.sin(x / 4)) * 2).round()),
              ],
            ),
          ],
        ),
      );
      await sheet('bank', [
        ('${triangles(d) - triangles(flat)} tris', await shot(d, 9, 2.2, 0.9)),
        ('from above it', await shot(d, 16, 7, 0.5)),
      ]);
    }
    if (_only == '' && (_scene == '' || _scene == 'steps')) {
      // (The three heights of grass side by side, a 1.7 m post in each.)
      var d = land(100);
      for (final (i, id) in const [
        'ntdGrassKnee', 'ntdGrassDeep', 'ntdGrassHead', //
      ].indexed) {
        d = put(d, id, 38 + i * 8, 46);
        d = put(d, '${id}2', 38 + i * 8, 38, 1);
      }
      await sheet('steps', [
        (
          'knee, waist, head; posts 1.7 m',
          await shot(
            d,
            11,
            1.7,
            0.8,
            extra: [
              for (final x in const [-4.0, 0.0, 4.0])
                Node(
                  mesh: boxMesh(0.1, 1.7, 0.1),
                  material: Surface(color: 0xFFE8E0D0),
                  position: Vector3(x, 0.85, 1.5),
                ),
            ],
          ),
        ),
      ]);
    }
    if (_only == '' && (_scene == '' || _scene == 'grass')) {
      var d = land(100);
      for (var x = 0; x < 5; x++) {
        for (var z = 0; z < 5; z++) {
          d = put(
            d,
            (x * 2 + z) % 3 == 0 ? 'ntdGrassDeep2' : 'ntdGrassDeep',
            30 + x * 8,
            22 + z * 8,
            (x + z * 3) % 4,
          );
        }
      }
      await sheet('grass', [
        (
          '${triangles(d) - triangles(land(100))} tris',
          await shot(d, 13, 1.7, 0.7),
        ),
        ('above', await shot(d, 14, 12, 0)),
      ]);
    }
  }, timeout: const Timeout(Duration(minutes: 9)));
}
