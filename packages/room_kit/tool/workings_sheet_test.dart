// The dungeon workings (dungeon_workings.dart), drawn with engine3d's
// renderer: dungeon_workings.png, one row a piece. Its cave finish beside
// Juno (for scale), then its ruin, sewer and factory finishes from the
// front three-quarters, the cave's from behind, the cave's with every
// moving part at the end of its travel, then one cell for each other
// state that looks different (a torch out, a crystal lit).
//
//   flutter test tool/workings_sheet_test.dart --dart-define=OUT=/some/dir
//   (--dart-define=ONLY=dwPlate,dwPushBlock: just those)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/flush_check.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _only = String.fromEnvironment('ONLY');
const _bg = 0xFF2A2638, _ink = 0xFFF4EEDC, _soft = 0xFFB8B0C8;
const _cell = 300.0, _head = 30.0;

/// Where a ceiling piece hangs from in the pictures (metres).
const _ceiling = 3.0;

void _text(
  ui.Canvas c,
  String s,
  double x,
  double y, {
  double size = 14,
  int colour = _ink,
  bool bold = false,
}) {
  final pb =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            fontFamily: 'Sheet',
            fontSize: size,
            fontWeight: bold ? ui.FontWeight.bold : ui.FontWeight.normal,
          ),
        )
        ..pushStyle(ui.TextStyle(color: ui.Color(colour)))
        ..addText(s);
  final p = pb.build()..layout(const ui.ParagraphConstraints(width: 2400));
  c.drawParagraph(p, ui.Offset(x, y));
}

Future<void> _fonts() async {
  final l = FontLoader('Sheet');
  for (final path in [
    'C:/Windows/Fonts/arial.ttf',
    'C:/Windows/Fonts/arialbd.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
  ]) {
    final f = File(path);
    if (f.existsSync()) {
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
  }
  await l.load();
}

Scene _scene() => Scene(
  sky: _bg,
  ambient: 0xFF6A6C74,
  sunDirection: Vector3(-0.3, -1, -0.5),
  sunColor: 0xFFE8E2D6,
  fogNear: 60,
  fogFar: 90,
);

final _renderer = Renderer();

/// What shows of [n], in triangles.
int _triangles(Node n) {
  var t = 0;
  n.visit(Matrix4.identity(), (m, _) => t += m.mesh?.triangleCount ?? 0);
  return t;
}

/// [t] in look [look] and state [value] (null: the one it starts in),
/// glowing as that state has it; a ceiling piece hung up high.
Node _piece(RoomObjectType t, int look, {String? value}) {
  final v = value ?? t.tags.startValue;
  final n = objectNode(
    t,
    state: {'on': v != null && PlacedObject.glows(v), ...lookFlags(look)},
    value: v,
  );
  if (t.mount == RoomMount.ceiling) n.position = Vector3(0, _ceiling, 0);
  return n;
}

/// Every moving part of [n] (a [t]) at the end of its travel.
void _toEnd(RoomObjectType t, Node n) {
  final moving = t.shape().moving;
  moving.forEach((g, m) {
    final part = n.find('x_$g');
    if (part == null) return;
    final base = m.parent == null
        ? Vector3.zero()
        : moving[m.parent!]?.pivot ?? Vector3.zero();
    if (m.axis != null) {
      part.rotation = Quaternion.axisAngle(m.axis!, m.angle);
    }
    part.position = m.pivot - base + (m.slide ?? Vector3.zero());
  });
}

/// The states drawn in cells of their own: those other than the one it
/// starts in, for a piece whose look changes with its state.
List<String> _otherStates(RoomObjectType t) {
  final parts = t.shape().parts;
  final changes = parts.any(
    (p) => p.inStates != null || p.lit || p.group == 'glow',
  );
  return [
    if (changes)
      for (final s in t.tags.states)
        if (s != t.tags.startValue) s,
  ];
}

/// Draws [root] at ([x], [y]), one cell, from [yaw].
void _shoot(
  ui.Canvas c,
  Node root,
  double x,
  double y,
  double yaw,
  String label, {
  double pitch = -0.32,
}) {
  final scene = _scene()..root.add(root);
  final cam = flushCamera(visibleBounds(root)!, yaw, pitch);
  const s = _cell - 4;
  c.save();
  c.translate(x, y);
  c.clipRect(const ui.Rect.fromLTWH(0, 0, s, s));
  _renderer.paint(c, const ui.Size(s, s), scene, cam, RenderOptions.clean);
  c.restore();
  _renderer.clearCache();
  _text(c, label, x + 8, y + s - 22, size: 14, bold: true);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT', defaultValue: 'sheets');
  test('dungeon workings sheet', () async {
    await _fonts();
    final ids = _only.isEmpty ? null : _only.split(',').toSet();
    final types = [
      for (final t in dungeonWorkings)
        if (ids == null || ids.contains(t.id)) t,
    ];
    expect(types, isNotEmpty, reason: 'ONLY=$_only names no piece');
    final juno = await instantiateFacet(FacetModel.build(junoDesign.toSpec()));
    final jb = visibleBounds(juno.root)!;
    final tall = (jb[4] - jb[1]).toStringAsFixed(2);
    final cols = 6 + types.map((t) => _otherStates(t).length).reduce(math.max);
    final w = cols * _cell, h = types.length * (_cell + _head);
    final rec = ui.PictureRecorder();
    final c = ui.Canvas(rec);
    c.drawRect(
      ui.Rect.fromLTWH(0, 0, w, h),
      ui.Paint()..color = const ui.Color(_bg),
    );
    for (final (i, t) in types.indexed) {
      final top = i * (_cell + _head), y = top + _head;
      c.drawRect(
        ui.Rect.fromLTWH(0, top, w, 1),
        ui.Paint()..color = const ui.Color(0x60FFFFFF),
      );
      const front = 0.55;
      final tris = <int>[];
      for (var l = 0; l < lookCount(t); l++) {
        final n = _piece(t, l);
        tris.add(_triangles(n));
        if (l == 0) {
          // (Juno to its right, a little forward, turned to it.)
          final b = visibleBounds(n)!;
          final both = Node(children: [n, juno.root]);
          juno.root
            ..position = Vector3(b[3] + 0.5, 0, (b[2] + b[5]) / 2 + 0.2)
            ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), 0.3);
          _shoot(c, both, 0, y, front, '${workingLooks[l]}, Juno $tall m');
          both.children.remove(juno.root);
        } else {
          _shoot(c, n, l * _cell, y, front, workingLooks[l]);
        }
      }
      var x = lookCount(t) * _cell;
      _shoot(c, _piece(t, 0), x, y, 3.7, 'cave, behind');
      x += _cell;
      if (t.shape().moving.isNotEmpty) {
        final n = _piece(t, 0);
        _toEnd(t, n);
        _shoot(c, n, x, y, front, 'cave, end of travel');
      } else {
        _text(c, 'nothing moves', x + 8, y + 8, colour: _soft);
      }
      x += _cell;
      for (final s in _otherStates(t)) {
        _shoot(c, _piece(t, 0, value: s), x, y, front, 'cave, "$s"');
        x += _cell;
      }
      final states = t.tags.states;
      _text(
        c,
        '${t.label}  (${t.id})   triangles: '
        '${[for (final (l, n) in tris.indexed) '${workingLooks[l]} $n'].join(', ')}'
        '   height ${t.height} m'
        '${states.isEmpty ? '' : '   states: ${states.join(', ')}'}',
        8,
        top + 6,
        size: 16,
        bold: true,
      );
    }
    final img = await rec.endRecording().toImage(w.round(), h.round());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$out/dungeon_workings.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
