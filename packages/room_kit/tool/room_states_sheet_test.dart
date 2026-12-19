// Review sheet of room objects' states in the .glb: each object in each
// of its states (a light on, off, broken; a swap; food looks), as the
// Room Creator draws it beside its .glb read back by engine3d's glTF
// reader. The file is exported once, the object in the state it starts
// in, and switched to every other state from what the file says alone:
// its look nodes shown or hidden (`<id>_look_<n>`, `switch.looks`), its
// glow parts given `materialOn` or `materialOff`, its parts of some
// states only (`<id>_state_<states>`, `shownIn`: a broken arcade
// cabinet's cracked screen) shown in those.
//
//   flutter test tool/room_states_sheet_test.dart --dart-define=OUT=/some/dir
//   (writes room_states_sheet.png)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _bg = 0xFF8C8C90;

void _text(ui.Canvas c, String s, double x, double y, {double size = 12}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(fontFamily: 'Inter', fontSize: size),
        )
        ..pushStyle(ui.TextStyle(color: const ui.Color(0xFFF2F2F4)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 1600));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Inter');
  for (final path in [
    '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
    'C:/Windows/Fonts/arial.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

/// A state of the sheet: its label, the object's state value (null:
/// unchanged) and its look.
typedef _State = ({String label, String? value, int look});

/// The objects and the states shown.
final _objects = <(String, List<_State>)>[
  (
    'floorLamp',
    [
      (label: 'on', value: 'on', look: 0),
      (label: 'off', value: 'off', look: 0),
      (label: 'broken', value: 'broken', look: 0),
    ],
  ),
  for (final type in [
    'acUprightBlank',
    'acDriverBurgundyBlank',
    'acPodBlueBlank',
    'acBikeYellowBlank',
    'acSimBlank',
  ])
    (
      type,
      [
        (label: 'on', value: 'on', look: 0),
        (label: 'off', value: 'off', look: 0),
        (label: 'broken', value: 'broken', look: 0),
      ],
    ),
  (
    'ctTv',
    [
      (label: 'original', value: null, look: 0),
      (label: 'alt: Snow', value: null, look: 1),
      (label: 'look 1: Colour bars', value: null, look: 2),
    ],
  ),
  (
    'fdBurger',
    [
      for (final (i, n) in const [
        'Cheeseburger',
        'Bacon and egg',
        'Fried filling',
        'Hot dog',
      ].indexed)
        (label: n, value: null, look: i),
    ],
  ),
  (
    'fdMenu',
    [
      (label: 'original', value: null, look: 0),
      (label: 'alt: Pages 3-4', value: null, look: 1),
    ],
  ),
  (
    'fdNoodles',
    [
      for (final (i, n) in const [
        'Ramen',
        'Soba in broth',
        'Zaru soba',
      ].indexed)
        (label: n, value: null, look: i),
    ],
  ),
];

/// The node named [name] under [n], and its parent.
(Node, Node)? _find(Node n, String name) {
  for (final c in n.children) {
    if (c.name == name) return (c, n);
    if (_find(c, name) case final f?) return f;
  }
  return null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: '.');
  test('room states sheet', () async {
    await _fonts();
    const cw = 220.0, ch = 200.0, label = 18.0, head = 70.0, left = 130.0;
    final most = _objects.map((o) => o.$2.length).reduce(math.max);
    final w = left + cw * 2 * most, h = head + ch * _objects.length;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(0xFF3A3A40),
    );
    _text(canvas, 'Room objects: every state in the .glb', 12, 8, size: 18);
    _text(
      canvas,
      'Each state: the Room Creator (left) and the .glb read back (right). '
      'The file is exported once, in the state the object starts in, and '
      'switched from its own extras.',
      12,
      36,
    );
    _text(
      canvas,
      'The .glb is drawn with its baked light (COLOR_0) by engine3d\'s '
      'sorted renderer, which has no depth buffer and the file no sort '
      'hints: a sliver of a case can show through a screen there, not in '
      'a game.',
      12,
      52,
    );
    final renderer = Renderer();
    const look = RenderOptions(fog: false);
    for (final (row, (type, states)) in _objects.indexed) {
      final t = roomObjectType(type)!;
      final y = head + row * ch;
      _text(canvas, t.label, 10, y + ch / 2 - 16, size: 11);
      _text(canvas, type, 10, y + ch / 2, size: 10);
      final base = placeObject(
        const RoomDesign(name: 'x', width: 10, depth: 10),
        type,
        2,
        2,
        0,
        id: 'o',
      ).$1!;
      // The file: exported as it starts, switched from its extras.
      final glb = exportRoomGlb(base);
      final json = glbJson(glb);
      final file = (await loadGltfModel(glb, name: 'file')).node;
      final gNodes = (json['nodes'] as List).cast<Map>();
      final gMats = (json['materials'] as List).cast<Map>();
      // Each loaded node by its glTF index (the reader adds a node's
      // mesh first, then its children in order).
      final byIndex = <int, Node>{};
      void pair(int i, Node n) {
        byIndex[i] = n;
        final kids = (gNodes[i]['children'] as List? ?? const []).cast<int>();
        final off = gNodes[i]['mesh'] != null ? 1 : 0;
        for (final (k, c) in kids.indexed) {
          pair(c, n.children[k + off]);
        }
      }

      final sceneRoot = ((json['scenes'] as List)[0] as Map)['nodes'] as List;
      pair(sceneRoot.single as int, file.children.single);
      // (The file's surfaces by material name, from what it draws.)
      final surfaces = <String, Surface>{};
      file.visit(Matrix4.identity(), (n, _) {
        if (n.material case final s?) surfaces[s.name] ??= s;
      });
      Surface surfaceOf(int i) {
        final m = gMats[i];
        final name = '${m['name']}';
        if (surfaces[name] case final s?) return s;
        // (One nothing draws yet: as the file says, on the lit one's
        // picture.)
        final f =
            ((m['pbrMetallicRoughness'] as Map)['baseColorFactor'] as List?)
                ?.cast<num>() ??
            const [1, 1, 1, 1];
        final lit = surfaces[name.replaceFirst('dim', 'glow')];
        // (Linear, as glTF has it.)
        int c(num v) => v <= 0
            ? 0
            : (255 *
                      (v <= 0.0031308
                          ? v * 12.92
                          : 1.055 * math.pow(v, 1 / 2.4) - 0.055))
                  .round()
                  .clamp(0, 255);
        return surfaces[name] = Surface(
          name: name,
          lit: false,
          texture: lit?.texture,
          color: 0xFF000000 | c(f[0]) << 16 | c(f[1]) << 8 | c(f[2]),
        );
      }

      final objIndex = gNodes.indexWhere((n) => n['name'] == 'obj_o');
      final sw = (gNodes[objIndex]['extras'] as Map)['switch'] as Map;
      final fileObj = _find(file, 'obj_o')!;
      fileObj.$2.children.remove(fileObj.$1);
      // (Sorted as the Creator sorts a room's things.)
      fileObj.$1.visit(Matrix4.identity(), (n, _) {
        n
          ..sortGroup = roomSortGroupOf(0)
          ..sortSlack = roomSortSlack;
      });

      for (final (col, s) in states.indexed) {
        var o = base.object('o')!;
        if (s.value != null) o = o.withValue(s.value);
        o = o.copyWith(state: {...o.state, ...lookFlags(s.look)});
        final d = base.withObject(o);
        // The creator's own picture.
        final view = await instantiateRoom(buildRoomModel(d));
        final mine = _find(view.root, 'obj_o')!;
        mine.$2.children.remove(mine.$1);
        // The file, switched: its looks, then its glow.
        for (var i = 0; i < gNodes.length; i++) {
          final name = '${gNodes[i]['name']}';
          if (name.startsWith('o_look_')) {
            byIndex[i]!.visible = name == 'o_look_${s.look}';
          }
          final x = gNodes[i]['extras'];
          // (Its parts of some states only: `shownIn`.)
          if (x is Map && x['shownIn'] is List) {
            byIndex[i]!.visible = (x['shownIn'] as List).contains(
              s.value ?? o.value,
            );
          }
          if (x is Map && x['glow'] == true) {
            final glowIn = (sw['glowIn'] as List).cast<String>();
            final value = s.value ?? o.value;
            final m = surfaceOf(
              x[glowIn.contains(value) ? 'materialOn' : 'materialOff'] as int,
            );
            byIndex[i]!.children.first.material = m;
          }
        }
        for (final (k, node) in [mine.$1, fileObj.$1].indexed) {
          final x = left + (col * 2 + k) * cw;
          // (The Room Creator's own light: room_stage.dart's roomScene.)
          final scene = Scene(
            sky: _bg,
            fogNear: 150,
            fogFar: 200,
            ambient: roomAmbient,
            sunDirection: roomSunDirection.clone(),
            sunColor: roomSunColour,
          )..root.add(node);
          // (Framed on what it really is: its meshes' box.)
          final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
          node.visit(Matrix4.identity(), (n, m) {
            final b = n.mesh?.bounds;
            if (b == null || !n.visible) return;
            for (var c = 0; c < 8; c++) {
              final v = m.transform3(
                Vector3(
                  b[c & 1 == 0 ? 0 : 3],
                  b[c & 2 == 0 ? 1 : 4],
                  b[c & 4 == 0 ? 2 : 5],
                ),
              );
              lo.setValues(
                math.min(lo.x, v.x),
                math.min(lo.y, v.y),
                math.min(lo.z, v.z),
              );
              hi.setValues(
                math.max(hi.x, v.x),
                math.max(hi.y, v.y),
                math.max(hi.z, v.z),
              );
            }
          });
          final size = (hi - lo).length;
          final at = (lo + hi) * 0.5;
          const fov = 24.0;
          final cam = Camera(yaw: 0.5, pitch: -0.35, fov: fov, near: 0.02);
          cam.position =
              at -
              cam.forward *
                  (size * 1.3 / 2 / math.tan(fov / 2 * math.pi / 180));
          canvas.save();
          canvas.translate(x, y + label);
          canvas.clipRect(ui.Rect.fromLTWH(0, 0, cw - 2, ch - label - 2));
          renderer.paint(
            canvas,
            ui.Size(cw - 2, ch - label - 2),
            scene,
            cam,
            look,
          );
          canvas.restore();
          renderer.clearCache();
          scene.root.children.clear();
          _text(
            canvas,
            k == 0 ? '${s.label}: Creator' : '${s.label}: .glb',
            x + 6,
            y + 2,
            size: 11,
          );
        }
        view.dispose();
      }
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(out).createSync(recursive: true);
    File('$out/room_states_sheet.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  });
}
