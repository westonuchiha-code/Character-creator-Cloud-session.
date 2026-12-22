// Equipment sheet: each base character with a hat and glasses as the
// Creator builds them (left), and as a game puts them together (right):
// the character exported without them, the hat and glasses read back
// out of their own .glb files and parented to its `head_top` and `face`
// nodes. Head turned, three-quarters view.
//
//   cd packages/character_kit && flutter test tool/equip_sheet_test.dart
//     --dart-define=OUT=/some/dir
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/equip-sheet');
const _cell = 360, _gap = 4, _head = 34, _label = 24;

const _worn = {
  PartSlot.head: 'hat_beanie_cuff',
  PartSlot.face: 'face_round_wood',
};

/// The linear shade in a .glb's COLOR_0 back to the sRGB the engine
/// multiplies by.
int _srgb(int l, int max) {
  final v = l / max;
  final s = v <= 0.0031308 ? 12.92 * v : 1.055 * math.pow(v, 1 / 2.4) - 0.055;
  return (s * 255).round().clamp(0, 255);
}

/// The pieces of an equipment .glb as engine nodes, each with the name
/// of the attach node it goes on.
Future<List<(String, Node)>> _pieces(Uint8List glb) async {
  final bd = ByteData.sublistView(glb);
  final len = bd.getUint32(12, Endian.little);
  final json = jsonDecode(
    utf8.decode(glb.sublist(20, 20 + len)),
  ) as Map<String, Object?>;
  final bin = 20 + len + 8;
  List<num> read(int i) {
    final acc = (json['accessors'] as List)[i] as Map;
    final view = (json['bufferViews'] as List)[acc['bufferView'] as int] as Map;
    final at = bin + (view['byteOffset'] as int);
    final n =
        (acc['count'] as int) *
        switch (acc['type']) {
          'SCALAR' => 1,
          'VEC2' => 2,
          'VEC3' => 3,
          _ => 4,
        };
    return switch (acc['componentType']) {
      5126 => [
        for (var k = 0; k < n; k++) bd.getFloat32(at + k * 4, Endian.little),
      ],
      5123 => [
        for (var k = 0; k < n; k++) bd.getUint16(at + k * 2, Endian.little),
      ],
      5125 => [
        for (var k = 0; k < n; k++) bd.getUint32(at + k * 4, Endian.little),
      ],
      _ => [for (var k = 0; k < n; k++) glb[at + k]],
    };
  }

  final image = (json['images'] as List).first as Map;
  final view = (json['bufferViews'] as List)[image['bufferView'] as int] as Map;
  final png = img.decodePng(
    glb.sublist(
      bin + (view['byteOffset'] as int),
      bin + (view['byteOffset'] as int) + (view['byteLength'] as int),
    ),
  )!;
  final argb = Uint32List(png.width * png.height);
  for (final p in png) {
    argb[p.y * png.width + p.x] =
        (p.a.toInt() << 24) |
        (p.r.toInt() << 16) |
        (p.g.toInt() << 8) |
        p.b.toInt();
  }
  final texture = await imageFromArgb(argb, png.width, png.height);
  final out = <(String, Node)>[];
  for (final n in (json['nodes'] as List).cast<Map>()) {
    if (n['mesh'] == null) continue;
    final mesh = (json['meshes'] as List)[n['mesh'] as int] as Map;
    for (final p in (mesh['primitives'] as List).cast<Map>()) {
      final a = p['attributes'] as Map;
      final pos = read(a['POSITION'] as int);
      final count = pos.length ~/ 3;
      final col = read(a['COLOR_0'] as int);
      // COLOR_0 is 16 bits (5123) or 8 bits (5121) per channel.
      final colMax =
          ((json['accessors'] as List)[a['COLOR_0'] as int]
                  as Map)['componentType'] ==
              5123
          ? 65535
          : 255;
      final uv = a['TEXCOORD_0'] == null
          ? List<num>.filled(count * 2, 0)
          : read(a['TEXCOORD_0'] as int);
      out.add((
        (n['extras'] as Map)['attach'] as String,
        Node(
          mesh: Mesh(
            positions: Float32List.fromList([
              for (final v in pos) v.toDouble(),
            ]),
            normals: Float32List.fromList([
              for (final v in read(a['NORMAL'] as int)) v.toDouble(),
            ]),
            uvs: Float32List.fromList([for (final v in uv) v.toDouble()]),
            indices: Uint32List.fromList([
              for (final v in read(p['indices'] as int)) v.toInt(),
            ]),
            colors: Uint32List.fromList([
              for (var i = 0; i < count; i++)
                0xFF000000 |
                    (_srgb(col[i * 4].toInt(), colMax) << 16) |
                    (_srgb(col[i * 4 + 1].toInt(), colMax) << 8) |
                    _srgb(col[i * 4 + 2].toInt(), colMax),
            ]),
          ),
          material: Surface(texture: texture, lit: false, doubleSided: true),
          // (This renderer sorts triangles, no depth buffer: it sorts
          // them as the Creator sorts its hat and glasses pieces.)
          depthBias: attachBias[(n['extras'] as Map)['attach']] ?? 0.02,
        ),
      ));
    }
  }
  return out;
}

const attachBias = {'head_top': 0.045, 'face': 0.025};

final _r = Renderer();

Future<ui.Image> _shoot(CharacterDesign base, {required bool apart}) async {
  final d = base.copyWith(accessories: {...base.accessories, ..._worn});
  final look = FacetLook.ps1;
  final model = FacetModel.build(d.toSpec(), look);
  late final FacetCharacter c;
  if (!apart) {
    c = await instantiateFacet(model);
  } else {
    final out = exportFacetWithEquipment(model, slots: _worn.keys.toSet());
    final bare = model.without(_worn.keys.toSet());
    // (A hat is on: the hair as pressed under it, not the free hair.)
    bare.parts.remove('hairFree');
    c = await instantiateFacet(bare);
    // The attach nodes, read from the bare character's own .glb.
    final nodes = {
      for (final n in (out.character.json['nodes'] as List).cast<Map>())
        n['name'] as String: n,
    };
    for (final item in out.items) {
      for (final (attach, piece) in await _pieces(item.bytes)) {
        final t = (nodes[attach]!['translation'] as List).cast<num>();
        c.joints[facetAttachJoint[attach]!]!.add(
          Node(
            position: Vector3(
              t[0].toDouble(),
              t[1].toDouble(),
              t[2].toDouble(),
            ),
          )..add(piece),
        );
      }
    }
  }
  c.joints['neck']!.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), 0.15);
  c.joints['head']!.rotation = Quaternion.axisAngle(
    Vector3(0.25, 1, 0.2).normalized(),
    0.75,
  );
  c.animate(0);
  final scene = Scene(sky: 0xFF3A3F47, fogNear: 50, fogFar: 90)
    ..root.add(c.root);
  final h = model.spec.height;
  final target = Vector3(0, h - model.spec.head.height * 0.45, 0);
  final span = model.spec.head.height * 2.6;
  const fov = 26.0;
  final cam = Camera(yaw: -0.55, pitch: -0.12, fov: fov);
  cam.position =
      target - cam.forward * (span / 2 / math.tan(fov / 2 * math.pi / 180));
  final pr = ui.PictureRecorder();
  _r.paint(
    ui.Canvas(pr),
    const ui.Size(_cell * 2.0, _cell * 2.0),
    scene,
    cam,
    look.render.copyWith(fog: false),
  );
  final pic = pr.endRecording();
  final image = await pic.toImage(_cell * 2, _cell * 2);
  pic.dispose();
  _r.clearCache();
  c.dispose();
  return image;
}

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Sheet',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell * 2.0);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('equipment sheet', () async {
    final l = FontLoader('Sheet');
    final f = File(r'C:\Windows\Fonts\arial.ttf');
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final cast = facetBaseDesigns;
    const cols = 2;
    final width = _gap + cols * (_cell + _gap);
    final height = _head + cast.length * (_cell + _label + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _text(
      'Baked (Creator)  |  separated hat + glasses re-attached',
      16,
    ).paint(canvas, const ui.Offset(8, 8));
    for (final (row, d) in cast.indexed) {
      for (final apart in [false, true]) {
        final image = await _shoot(d, apart: apart);
        final x = _gap + (apart ? 1 : 0) * (_cell + _gap) + 0.0;
        final y = _head + row * (_cell + _label + _gap) + 0.0;
        canvas.drawImageRect(
          image,
          ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
          ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        _text(
          '${d.name}: ${apart ? 'from its .glb files' : 'baked'}',
          14,
        ).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
        image.dispose();
      }
    }
    final sheet = await rec.endRecording().toImage(width, height);
    final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/progress.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    sheet.dispose();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
