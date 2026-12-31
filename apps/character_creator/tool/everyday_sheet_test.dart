// Everyday moves sheets (moves_everyday.dart): each move's frames on
// several bodies (the three frames, both extreme sliders, a realistic
// body), with its furniture standing where the move's own data (what a
// game export says) puts it and what it holds drawn in the hand.
//
//   cd apps/character_creator && flutter test tool/everyday_sheet_test.dart
//     --dart-define=OUT=/some/dir [--dart-define=MOVES=stoolSit,bedGetIn]
//     [--dart-define=VIEWS=side,front,quarter] [--dart-define=FRAMES=7]
//     [--dart-define=TIMES=0,1.2] [--dart-define=ROWS=0;2]
//     [--dart-define=CLOTHES=1]
//   --dart-define=GROUP=<a group's name on the Moves page> makes one sheet
//   of the whole group: a row a move, each on another body.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/moves_everyday.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/moves/stack_prop.dart';
import 'package:character_creator/src/realistic_moves.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

import '../test/equip_fit_common.dart' show equipBases;

const _out = String.fromEnvironment('OUT', defaultValue: 'build/everyday');
const _only = String.fromEnvironment('MOVES');
const _views = String.fromEnvironment('VIEWS', defaultValue: 'quarter');
const _clothes = String.fromEnvironment('CLOTHES') == '1';
const _cell = int.fromEnvironment('CELL', defaultValue: 210);
const _frames = int.fromEnvironment('FRAMES', defaultValue: 7);
const _rows = String.fromEnvironment('ROWS');
const _times = String.fromEnvironment('TIMES');
const _zoom = String.fromEnvironment('ZOOM');
const _group = String.fromEnvironment('GROUP');
const _gap = 4, _head = 34, _label = 22;
const _bg = 0xFF3A3F47;

const _bodies = [
  'Small frame',
  'Large frame',
  'Mini frame',
  'Extreme sliders, tall',
  'Extreme sliders, short',
  'Realistic man',
  'Realistic woman',
  'Large frame, big',
  'Small frame, small',
];

const _yaws = {
  'side': -math.pi / 2,
  'front': 0.0,
  'quarter': -0.85,
  'back': 2.5,
  'top': -0.4,
};

Mesh _disc(double r, [int n = 28]) {
  final b = MeshBuilder();
  final c = b.vertex(0, 0, 0, 0, 1, 0, 0, 0);
  for (var i = 0; i <= n; i++) {
    final a = 2 * math.pi * i / n;
    b.vertex(math.cos(a) * r, 0, -math.sin(a) * r, 0, 1, 0, 0, 0);
  }
  for (var i = 0; i < n; i++) {
    b.triangle(c, c + 2 + i, c + 1 + i);
  }
  return b.build();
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
)..layout(maxWidth: _cell - 6.0);

final _r = Renderer();

CharacterDesign _dressed(CharacterDesign d, int row) {
  if (!_clothes) return d;
  bool fits(PartSlot slot, String id) =>
      FacetParts.fitting(slot, d.body).any((p) => p.id == id);
  return switch (row % 3) {
    0 when fits(PartSlot.top, 'coat_long') => d.copyWith(
      outer: 'coat_long',
      outerOpen: false,
    ),
    1 when fits(PartSlot.bottom, 'skirt_long_flowy') => d.copyWith(
      bottom: 'skirt_long_flowy',
    ),
    _ when fits(PartSlot.bottom, 'armour_tassets') => d.copyWith(
      bottom: 'armour_tassets',
    ),
    _ => d,
  };
}

Node _box(double x, double y, double z, double w, double h, double d, int c) =>
    Node(
      mesh: boxMesh(w, h, d, split: 1),
      material: Surface(color: c),
      position: Vector3(x, y, z),
    );

/// The furniture of a move as its clip's extras say it (what a game
/// reads: metres for this figure): a slab at each top on thin legs (a
/// back behind a sofa, a pillow on a bed), so the body is seen through
/// it.
List<Node> _furniture(Map<String, Object> extras, double k) {
  final out = <Node>[];
  for (final f in (extras['everyday'] as Map)['furniture'] as List) {
    final at = (f as Map)['at'] as List, size = f['size'] as List;
    final x = at[0] as double, top = at[1] as double, z = at[2] as double;
    final w = size[0] as double, d = size[1] as double;
    final colour = switch (f['kind']) {
      'counter' || 'bench' || 'table' => 0xFF8A5A3A,
      'stool' => 0xFFB04A40,
      'sofa' => 0xFF4F7A68,
      'bed' => 0xFFB9B6A8,
      _ => 0xFF7C7F88,
    };
    const slab = 0.035;
    if (f['kind'] == 'hatch') {
      // (the opening's rim, flush with the deck: four bars round it, and
      // the deck's own edge behind, where she stands)
      const bar = 0.05;
      const back = 0.6;
      for (final e in [-1, 1]) {
        out.add(
          _box(
            x + e * (w / 2 + bar / 2 * k),
            top - slab / 2 * k,
            z,
            bar * k,
            slab * k,
            d,
            0xFF6F7F5A,
          ),
        );
      }
      out
        ..add(
          _box(
            x,
            top - slab / 2 * k,
            z + d / 2 + bar / 2 * k,
            w + 2 * bar * k,
            slab * k,
            bar * k,
            0xFF6F7F5A,
          ),
        )
        ..add(
          _box(
            x,
            top - slab / 2 * k,
            z - d / 2 - back / 2 * k,
            w + 2 * bar * k,
            slab * k,
            back * k,
            0xFF6F7F5A,
          ),
        );
      continue;
    }
    if (f['kind'] == 'vehicleUnderside') {
      // (what is over the body: a slab from its underside up)
      // (drawn as its outline, so the body under it shows)
      const bar = 0.05;
      for (final e in [-1, 1]) {
        out.add(
          _box(
            x + e * w / 2,
            top + bar / 2 * k,
            z,
            bar * k,
            bar * k,
            d,
            0xFF55606E,
          ),
        );
        out.add(
          _box(
            x,
            top + bar / 2 * k,
            z + e * d / 2,
            w,
            bar * k,
            bar * k,
            0xFF55606E,
          ),
        );
      }
      continue;
    }
    out.add(_box(x, top - slab / 2 * k, z, w, slab * k, d, colour));
    if (f['kind'] == 'creeper') continue;
    for (final sx in [-1, 1]) {
      for (final sz in [-1, 1]) {
        out.add(
          _box(
            x + sx * (w / 2 - 0.03 * k),
            (top - slab * k) / 2,
            z + sz * (d / 2 - 0.03 * k),
            0.03 * k,
            top - slab * k,
            0.03 * k,
            0xFF2A2C31,
          ),
        );
      }
    }
    if (f['kind'] == 'stool') {
      // (its foot rest)
      out.add(
        _box(
          x,
          0.19 * k,
          z + d / 2 + 0.005 * k,
          w,
          0.025 * k,
          0.03 * k,
          0xFF2A2C31,
        ),
      );
    }
    if (f['kind'] == 'sofa') {
      out.add(
        _box(
          x,
          top + 0.2 * k,
          z - d / 2 - 0.05 * k,
          w,
          0.5 * k,
          0.1 * k,
          0xFF3F6455,
        ),
      );
    }
    if (f['kind'] == 'bed') {
      out.add(
        _box(
          x - w / 2 + 0.2 * k,
          top + 0.03 * k,
          z,
          0.34 * k,
          0.06 * k,
          d * 0.7,
          0xFFE8E6DC,
        ),
      );
    }
  }
  return out;
}

/// How a held thing is drawn: a stick along the fist (how thick, how
/// far it runs past the fist on the thumb's side and on the little
/// finger's side) and a head at one end (wide, tall, at which end: +1
/// the thumb's, -1 the other, 0 none).
const _things = <String, (double, double, double, (double, double, double))>{
  'glass': (0.06, 0.055, 0.055, (0, 0, 0)),
  'wrench': (0.022, 0.17, 0.05, (0.05, 0.02, 1)),
  'hammer': (0.025, 0.2, 0.07, (0.1, 0.035, 1)),
  'weldingTorch': (0.03, 0.2, 0.06, (0, 0, 0)),
  'weldingMask': (0.02, 0.1, 0.05, (0.2, 0.26, 1)),
  'goods': (0.07, 0.06, 0.06, (0, 0, 0)),
  'cloth': (0.05, 0.03, 0.03, (0, 0, 0)),
  'pan': (0.025, 0.17, 0.05, (0.26, 0.26, 1)),
  'spoon': (0.02, 0.2, 0.05, (0, 0, 0)),
  'radio': (0.045, 0.1, 0.05, (0, 0, 0)),
  'thrown': (0.06, 0.03, 0.03, (0, 0, 0)),
  'broom': (0.025, 0.42, 0.93, (0.3, 0.07, -1)),
};

/// What [e] holds, drawn in the hand it is attached to (or standing
/// where it is taken from and put down) at [t].
List<Node> _held(
  Everyday e,
  double k,
  double t,
  Node root,
  Map<String, Node> joints,
) {
  final out = <Node>[];
  for (final h in e.held) {
    // (the two monitors are drawn as themselves: StackProp)
    if (e.stack != null) continue;
    final inHand =
        (h.take == null || t >= h.take!) &&
        (h.release == null || t <= h.release!);
    final (thick, up, down, head) =
        _things[h.item] ?? (0.05, 0.08, 0.08, (0.0, 0.0, 0.0));
    if (h.size case (final w, final tall, final deep)?) {
      // A thing held between the hands: drawn midway between them,
      // turned as the line from one to the other; or standing where it
      // is put down.
      if (!inHand) {
        final at = t < (h.take ?? 0) ? h.from : h.to;
        if (at == null) continue;
        out.add(
          _box(
            at.$1 * k,
            (at.$2 + tall / 2) * k,
            at.$3 * k,
            w * k,
            tall * k,
            math.max(deep, 0.01) * k,
            0xFFC9A26B,
          ),
        );
        continue;
      }
      Vector3 grip(String side) {
        Matrix4? m;
        root.visit(Matrix4.identity(), (n, w) {
          if (identical(n, joints['hand$side'])) m = w.clone();
        });
        final r = m!.getRotation();
        final s = side == 'L' ? 1.0 : -1.0;
        return m!.getTranslation() +
            (r.getColumn(0)..normalize()) * (-s * 0.045 * k) +
            (r.getColumn(1)..normalize()) * (-0.07 * k);
      }

      final l = grip('L'), r = grip('R');
      final across = l - r;
      final flat = h.item == 'map';
      out.add(
        Node(
          mesh: boxMesh(
            (w - 0.05) * k,
            (flat ? 0.01 : tall) * k,
            (flat ? tall : deep) * k,
            split: 1,
          ),
          material: Surface(color: 0xFFC9A26B),
          position:
              (l + r) / 2 + Vector3(0, (h.item == 'box' ? 0.05 : 0) * k, 0),
          rotation:
              Quaternion.axisAngle(
                Vector3(0, 1, 0),
                math.atan2(-across.z, across.x),
              ) *
              Quaternion.axisAngle(Vector3(1, 0, 0), flat ? -0.8 : 0),
        ),
      );
      continue;
    }
    if (!inHand) {
      final at = t < (h.take ?? 0) ? h.from : h.to;
      if (at == null) continue;
      out.add(
        _box(
          at.$1 * k,
          (at.$2 + (up + down) / 2) * k,
          at.$3 * k,
          thick * k,
          (up + down) * k,
          thick * k,
          0xFFBFE3F2,
        ),
      );
      continue;
    }
    final side = h.hand == 'left' ? 'L' : 'R';
    final s = side == 'L' ? 1.0 : -1.0;
    final hand = joints['hand$side']!;
    Matrix4? world;
    root.visit(Matrix4.identity(), (n, m) {
      if (identical(n, hand)) world = m.clone();
    });
    // (a closed fist is a scaled hand: its own turn and place, unscaled)
    final scaled = world!;
    final rot = scaled.getRotation();
    final cx = rot.getColumn(0)..normalize();
    final cy = rot.getColumn(1);
    cy
      ..sub(cx * cy.dot(cx))
      ..normalize();
    final turn = Quaternion.fromRotation(
      scaled.getRotation()
        ..setColumn(0, cx)
        ..setColumn(1, cy)
        ..setColumn(2, cx.cross(cy)),
    );
    final m = Matrix4.compose(scaled.getTranslation(), turn, Vector3.all(1));
    // (the middle of the grip, in the hand's own space; its thumb's side
    // is +z on the right hand, as hand_everyday.dart turns it)
    final grip = Vector3(-s * 0.045 * k, -0.07 * k, 0);
    final axis = s < 0 ? 1.0 : 1.0;
    out.add(
      Node(
        mesh: boxMesh(thick * k, thick * k, (up + down) * k, split: 1),
        material: Surface(color: 0xFFBFE3F2),
        position: m.transformed3(
          grip + Vector3(0, 0, axis * (up - down) / 2 * k),
        ),
        rotation: turn,
      ),
    );
    if (head.$3 != 0) {
      out.add(
        Node(
          mesh: boxMesh(thick * 0.6 * k, head.$1 * k, head.$2 * k, split: 1),
          material: Surface(color: 0xFFE0A040),
          position: m.transformed3(
            grip +
                Vector3(
                  0,
                  0,
                  axis *
                      (head.$3 > 0
                          ? up + head.$2 / 2 - 0.02
                          : -down - head.$2 / 2 + 0.02) *
                      k,
                ),
          ),
          rotation: turn,
        ),
      );
    }
  }
  return out;
}

Future<List<ui.Image>> _shoot(
  String body,
  int row,
  Everyday e,
  List<double> times,
  double yaw,
  bool top,
) async {
  final look = FacetLook.ps1;
  FacetCharacter? c;
  final Character rig;
  final double h;
  if (body.startsWith('Realistic')) {
    final d = RealisticDesign(
      name: body,
      sex: body.endsWith('woman') ? RealisticSex.female : RealisticSex.male,
    );
    rig = realisticRig(RealisticBody.build(d));
    h = d.spec.height;
    for (final n in rig.root.children) {
      if (n.mesh != null) n.material = Surface(color: 0xFFC9A58C);
    }
  } else {
    final design = _dressed(equipBases.firstWhere((b) => b.$1 == body).$2, row);
    c = await instantiateFacet(FacetModel.build(design.toSpec(), look));
    rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: FacetCharacter.liftRef,
    );
    h = c.model.spec.height;
  }
  final k = everydayScale(rig);
  final clip = buildClip(moveById(e.id)!, rig);
  final extras = everydayExtras(e.id, rig)!;
  final out = <ui.Image>[];
  final stack = StackProp();
  // What the picture takes in: the figure and its furniture.
  var minX = -0.45 * k, maxX = 0.45 * k, minZ = -0.3 * k, maxZ = 0.3 * k;
  for (final f in e.furniture) {
    minX = math.min(minX, (f.x - f.w / 2) * k);
    maxX = math.max(maxX, (f.x + f.w / 2) * k);
    minZ = math.min(minZ, (f.z - f.d / 2) * k);
    maxZ = math.max(maxZ, (f.z + f.d / 2) * k);
  }
  final wide = math.max(maxX - minX, maxZ - minZ);
  for (final t in times) {
    restPose(rig);
    clip.apply(math.min(t, clip.duration - 1e-4));
    if (c != null) {
      c.animate(0);
    } else {
      updateSkins(rig.root);
    }
    final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
      ..root.add(
        Node(
          mesh: _disc(2.2),
          material: Surface(color: 0xFF5A6070, lit: false),
          position: Vector3(0, -0.003, 0),
          layer: -1,
        ),
      )
      ..root.add(rig.root);
    final extra = [
      ..._furniture(extras, k),
      ..._held(e, k, t, rig.root, rig.joints),
    ];
    for (final n in extra) {
      scene.root.add(n);
    }
    if (stack.place(clip, rig.root, t)) scene.root.add(stack.root);
    final target = Vector3((minX + maxX) / 2, h * 0.45, (minZ + maxZ) / 2);
    var span = math.max(h * 1.2, wide * 1.15);
    for (final f in e.furniture) {
      if (f.kind != 'hatch') continue;
      // (she stands on the deck behind it too: all of that in the picture)
      final top = f.top * k + h;
      final back = (f.z - f.d / 2 - 0.75) * k;
      target.setValues(target.x, top * 0.48, (back + maxZ) / 2);
      span = math.max(span, math.max(top, maxZ - back) * 1.12);
    }
    if (_zoom.isNotEmpty) {
      final z = [for (final v in _zoom.split(',')) double.parse(v)];
      target.setValues(h * z[0], h * z[1], h * z[2]);
      span = h * z[3];
    }
    const fov = 26.0;
    final cam = Camera(yaw: yaw, pitch: top ? -0.75 : -0.12, fov: fov);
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
    out.add(await pic.toImage(_cell * 2, _cell * 2));
    pic.dispose();
    scene.root.children.remove(rig.root);
  }
  _r.clearCache();
  c?.dispose();
  return out;
}

Future<void> _sheet(Everyday e, String view) async {
  final times = _times.isNotEmpty
      ? [for (final t in _times.split(',')) double.parse(t)]
      : [
          for (var i = 0; i < _frames; i++)
            e.duration * i / (e.loop ? _frames : _frames - 1),
        ];
  final bodies = _rows.isEmpty
      ? _bodies.sublist(0, 6)
      : [
          for (final r in _rows.split(';'))
            switch (int.tryParse(r)) {
              null => r,
              final i when i >= 0 && i < _bodies.length => _bodies[i],
              final i => throw ArgumentError(
                'ROWS: there is no body $i. Use 0 to ${_bodies.length - 1}: '
                '${[for (final (n, b) in _bodies.indexed) '$n $b'].join(', ')}',
              ),
            },
        ];
  final cols = times.length, rows = bodies.length;
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text('${e.label} (${e.id}, ${e.duration} s; $view)', 18)
    ..layout(maxWidth: width - 10.0)
    ..paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (r, name) in bodies.indexed) {
    final imgs = await _shoot(name, r, e, times, _yaws[view]!, view == 'top');
    keep.addAll(imgs);
    for (final (i, img) in imgs.indexed) {
      final x = _gap + i * (_cell + _gap) + 0.0;
      final y = _head + r * (_cell + _label + _gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(
        '${i == 0 ? '$name  ' : ''}${times[i].toStringAsFixed(2)} s',
        12,
      ).paint(canvas, ui.Offset(x + 3, y + _cell + 3.0));
    }
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File('$_out/everyday_${e.id}_$view${_clothes ? '_clothes' : ''}.png')
      .writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

/// One sheet of a whole group: a row a move, each on another body.
Future<void> _groupSheet(String name, List<String> ids) async {
  const bodies = [
    'Small frame',
    'Large frame',
    'Mini frame',
    'Realistic man',
    'Extreme sliders, tall',
    'Large frame, big',
    'Realistic woman',
    'Extreme sliders, short',
    'Small frame, small',
  ];
  final view = _views.split(',').first;
  final cols = _frames, rows = ids.length;
  final width = _gap + cols * (_cell + _gap);
  final height = _head + rows * (_cell + _label + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(name, 18)
    ..layout(maxWidth: width - 10.0)
    ..paint(canvas, const ui.Offset(8, 7));
  final keep = <ui.Image>[];
  for (final (r, id) in ids.indexed) {
    final e = everydayById[id]!;
    final body = bodies[r % bodies.length];
    final times = [
      for (var i = 0; i < cols; i++)
        e.duration * i / (e.loop ? cols : cols - 1),
    ];
    final imgs = await _shoot(body, r, e, times, _yaws[view]!, view == 'top');
    keep.addAll(imgs);
    for (final (i, img) in imgs.indexed) {
      final x = _gap + i * (_cell + _gap) + 0.0;
      final y = _head + r * (_cell + _label + _gap) + 0.0;
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cell * 2.0, _cell * 2.0),
        ui.Rect.fromLTWH(x, y, _cell + 0.0, _cell + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      (_text(
        i == 0
            ? e.label.split(' (').first
            : i == cols - 1
            ? '${times[i].toStringAsFixed(1)} s  ($body)'
            : '${times[i].toStringAsFixed(1)} s',
        12,
      )..layout(maxWidth: _cell - 6.0)).paint(
        canvas,
        ui.Offset(x + 3, y + _cell + 3.0),
      );
    }
  }
  final sheet = await rec.endRecording().toImage(width, height);
  final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
  final file = name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
  File('$_out/$file.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  sheet.dispose();
  for (final i in keep) {
    i.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('everyday sheets', () async {
    final l = FontLoader('Sheet');
    for (final f in [
      File(r'C:\Windows\Fonts\arial.ttf'),
      File('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'),
      File('/usr/share/fonts/truetype/fonts-japanese-gothic.ttf'),
    ]) {
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
        break;
      }
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    if (_group.isNotEmpty) {
      final (name, ids) = everydayGroups.firstWhere((g) => g.$1 == _group);
      await _groupSheet(name, ids);
      return;
    }
    final ids = _only.isEmpty ? everydayIds : _only.split(',');
    for (final id in ids) {
      for (final view in _views.split(',')) {
        await _sheet(everydayById[id]!, view);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 60)));
}
