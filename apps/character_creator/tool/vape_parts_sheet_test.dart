// Vape parts sheet: the newer wand parts from the owner's cartridge,
// tank and throwaway photos, each in a few colourways close up, then the
// new bodies held by every body type (Juno, Kei, Bo) as made and at the
// size slider's ends. Each held cell's label gives how deep the wand's
// grip goes into the fore arm that holds it (0: clear).
//
//   cd apps/character_creator && flutter test tool/vape_parts_sheet_test.dart --dart-define=OUT=../../review/vape_parts
//
// Options (--dart-define=...):
//   OUT=dir      where the sheets go (bodies.png, carts.png, tips.png,
//                held.png)
//   SET=all      all, or one of bodies, carts, tips, held
//   CELL=200     a cell's width
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _out = String.fromEnvironment('OUT', defaultValue: 'vape_parts');
const _set = String.fromEnvironment('SET', defaultValue: 'all');
// (HELD=type,type...: the ready-made wands held; default the new ones)
const _held = String.fromEnvironment('HELD');
const _cell = int.fromEnvironment('CELL', defaultValue: 200);
const _bg = 0xFF3A3F47;
const _perRow = 6;
// (The held shots' camera: its turn round the figure and its tilt.)
final _heldYaw = double.parse(
  const String.fromEnvironment('YAW', defaultValue: 'NaN'),
);
final _heldPitch = double.parse(
  const String.fromEnvironment('PITCH', defaultValue: '-0.2'),
);

WeaponDesign _v(
  String type,
  Map<String, String> parts,
  Map<String, double> o, [
  String colours = '',
]) => WeaponDesign(type, colours, '', parts, o).normalized;

const newBodies = ['pill', 'tallSquare', 'slimFlat', 'pod'];
const newCarts = ['clearo', 'bubble', 'rebuild', 'caged'];
const newTips = ['wood', 'knurled', 'ceramic', 'slim'];
const newPresets = ['goldPill', 'fadeTower', 'whiteStick', 'pastelPod'];

String _label(WeaponSlot s, String id) =>
    weaponPartsOf(s).firstWhere((p) => p.id == id).label;

/// The ready-made all-in-ones and pod each in every colourway, and with
/// a clear body: (label, design, close on: 'all', 'top' (the
/// cartridge), 'tip').
List<(String, WeaponDesign, String)> _bodies() => [
  for (final id in newPresets) ...[
    for (final c in weaponType(id)!.colourways)
      ('${weaponType(id)!.label}, ${c.label}', WeaponDesign(id, c.id), 'all'),
    (
      '${weaponType(id)!.label}, clear body',
      WeaponDesign(id, '', '', const {}, const {
        'body.material': 14,
      }).normalized,
      'all',
    ),
  ],
];

// (The plain pen's own colourways: steel, gunmetal, gold rush, Y2K pearl.)
List<(String, WeaponDesign, String)> _carts() => [
  for (final id in newCarts) ...[
    (
      _label(WeaponSlot.cart, id),
      _v('steelPen', {'cart': id}, {}, 'steel'),
      'top',
    ),
    (
      '${_label(WeaponSlot.cart, id)}, atomic purple, rainbow fittings',
      _v(
        'steelPen',
        {'cart': id, 'tip': 'drip'},
        {'cart.glass': 7, 'cart.metalFinish': 1},
        'gunmetal',
      ),
      'top',
    ),
    (
      '${_label(WeaponSlot.cart, id)}, amber, gold rush',
      _v(
        'steelPen',
        {'cart': id, 'tip': 'knurled'},
        {'cart.glass': 5, 'cart.fill': 0.45},
        'gold',
      ),
      'top',
    ),
    (
      '${_label(WeaponSlot.cart, id)}, strawberry, pearl',
      _v(
        'steelPen',
        {'cart': id, 'tip': 'ceramic'},
        {'cart.glass': 11},
        'pearl',
      ),
      'top',
    ),
  ],
];

List<(String, WeaponDesign, String)> _tips() => [
  for (final id in newTips) ...[
    for (final (c, label) in const [
      ('steel', 'steel'),
      ('pearl', 'Y2K pearl'),
      ('gold', 'gold rush'),
    ])
      (
        '${_label(WeaponSlot.tip, id)}, $label',
        _v('steelPen', {'tip': id, 'cart': 'tube'}, {'cart.glass': 7}, c),
        'tip',
      ),
    for (final (f, label) in const [(1.0, 'rainbow'), (2.0, 'resin swirl')])
      (
        '${_label(WeaponSlot.tip, id)}, $label',
        _v('steelPen', {'tip': id, 'cart': 'tube'}, {'tip.finish': f}, 'pearl'),
        'tip',
      ),
  ],
  for (final (c, label) in const [
    ('steel', 'steel'),
    ('pearl', 'Y2K pearl'),
    ('gold', 'gold rush'),
    ('gunmetal', 'gunmetal'),
  ])
    (
      'Wide drip, resin swirl, $label',
      _v('steelPen', {'tip': 'drip', 'cart': 'tube'}, {'tip.finish': 2}, c),
      'tip',
    ),
];

TextPainter _text(String s, double size) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Label',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: _cell - 6.0);

/// How deep (metres) the wand [w]'s grip goes into the fore arm of the
/// hand holding it, in [c]'s current pose.
double foreArmDepth(FacetCharacter c, Weapon w) {
  final ws = <Node, Matrix4>{};
  c.root.visit(Matrix4.identity(), (n, m) => ws[n] = m.clone());
  final hand = ws[c.joints['handR']!]!.getTranslation();
  final elbow = ws[c.joints['lowerArmR']!]!.getTranslation();
  final r = foreArmRadius(c.model.spec) * 0.9;
  final k = c.model.spec.height / junoDesign.toSpec().height;
  final mesh = w.node.mesh!;
  final world = ws[w.node]!;
  var worst = 0.0;
  for (var v = 0; v < mesh.vertexCount; v++) {
    final p = world.transformed3(
      Vector3(
        mesh.positions[v * 3],
        mesh.positions[v * 3 + 1],
        mesh.positions[v * 3 + 2],
      ),
    );
    if ((p - hand).length >= 0.16 * k) continue;
    final ab = hand - elbow;
    final u = ((p - elbow).dot(ab) / ab.length2).clamp(0.0, 1.0);
    worst = math.max(worst, r - (p - (elbow + ab * u)).length);
  }
  return worst;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('vape parts sheet', () async {
    final l = FontLoader('Label');
    for (final path in const [
      'C:/Windows/Fonts/segoeui.ttf',
      '/usr/share/fonts/truetype/crosextra/Carlito-Regular.ttf',
      '/opt/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();
    Directory(_out).createSync(recursive: true);
    final r = Renderer();
    final look = FacetLook.named('ps1');
    final o = look.render.copyWith(fog: false);
    final cellH = (_cell * 1.5).round();

    Future<ui.Image> shot(Scene scene, Camera cam) async {
      final pr = ui.PictureRecorder();
      r.paint(ui.Canvas(pr), ui.Size(_cell * 2.0, cellH * 2.0), scene, cam, o);
      final pic = pr.endRecording();
      final img = await pic.toImage(_cell * 2, cellH * 2);
      pic.dispose();
      r.clearCache();
      return img;
    }

    Camera camera(Vector3 at, double span, double yaw, [double pitch = -0.1]) {
      final cam = Camera(yaw: yaw, pitch: pitch, fov: 26);
      cam.position =
          at - cam.forward * (span / 2 / math.tan(13 * math.pi / 180));
      return cam;
    }

    Future<void> sheet(String name, List<(ui.Image, String)> cells) async {
      final rows = (cells.length / _perRow).ceil();
      final width = _perRow * (_cell + 4) + 4;
      final height = rows * (cellH + 4) + 4;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      for (final (i, (img, label)) in cells.indexed) {
        final x = 4.0 + (i % _perRow) * (_cell + 4);
        final y = 4.0 + (i ~/ _perRow) * (cellH + 4);
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, img.width + 0.0, img.height + 0.0),
          ui.Rect.fromLTWH(x, y, _cell + 0.0, cellH + 0.0),
          ui.Paint()..filterQuality = ui.FilterQuality.medium,
        );
        final t = _text(label, 12);
        canvas.drawRect(
          ui.Rect.fromLTWH(x, y, _cell + 0.0, t.height + 4),
          ui.Paint()..color = const ui.Color(0xB01C1F24),
        );
        t.paint(canvas, ui.Offset(x + 3, y + 2));
      }
      final pic = rec.endRecording();
      final img = await pic.toImage(width, height);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      img.dispose();
      pic.dispose();
      for (final (i, _) in cells) {
        i.dispose();
      }
    }

    Future<void> alone(
      String name,
      List<(String, WeaponDesign, String)> items,
    ) async {
      final cells = <(ui.Image, String)>[];
      for (final (label, d, close) in items) {
        final model = buildWeaponModel(d)!;
        final w = await instantiateWeapon(model);
        w.node.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
        final b = model.mesh.bounds;
        final mid = Vector3(
          (b[0] + b[3]) / 2,
          (b[2] + b[5]) / 2,
          -(b[1] + b[4]) / 2,
        );
        var span =
            math.max(b[5] - b[2], math.max(b[4] - b[1], b[3] - b[0]) * 1.5) *
            1.15;
        if (close == 'top') {
          mid.y = b[5] - (b[5] - b[2]) * 0.24;
          span = (b[5] - b[2]) * 0.5;
        } else if (close == 'tip') {
          mid.y = b[5] - (b[5] - b[2]) * 0.1;
          span = (b[5] - b[2]) * 0.24;
        }
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(w.node);
        cells.add((
          await shot(scene, camera(mid, span, math.pi / 2 - 0.5)),
          '$label (${model.triangleCount})',
        ));
        w.dispose();
      }
      await sheet(name, cells);
    }

    if (_set == 'all' || _set == 'bodies') await alone('bodies', _bodies());
    if (_set == 'all' || _set == 'carts') await alone('carts', _carts());
    if (_set == 'all' || _set == 'tips') await alone('tips', _tips());
    if (_set == 'all' || _set == 'held') {
      final cells = <(ui.Image, String)>[];
      final report = StringBuffer();
      for (final type in _held.isEmpty ? newPresets : _held.split(',')) {
        final id = weaponType(type) == null
            ? type
            : WeaponDesign(type).normalized.partAt(WeaponSlot.body)?.id ?? type;
        for (final who in facetBaseDesigns) {
          for (final size in const [0.7, 1.0, 1.4, 2.2]) {
            final d = _v(type, {}, {'body.size': size});
            final c = await instantiateFacet(
              FacetModel.holding(who.toSpec(), look, right: true),
            );
            final w = await instantiateWeapon(buildWeaponModel(d)!);
            attachWeapon(c, w);
            final m = moveById('idle')!;
            final rig = Character(
              'human',
              c.root,
              c.joints,
              c.rest,
              c.hipsY,
              liftRef: FacetCharacter.liftRef,
            );
            buildClip(m, rig).apply(m.duration * 0.3);
            c.animate(0);
            final depth = foreArmDepth(c, w);
            report.writeln(
              '$id ${who.name} x$size: ${(depth * 100).toStringAsFixed(2)} cm',
            );
            final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
              ..root.add(c.root);
            final worlds = <Node, Matrix4>{};
            c.root.visit(Matrix4.identity(), (n, mm) => worlds[n] = mm.clone());
            final hand = worlds[c.joints['handR']!]!.getTranslation();
            final h = c.model.spec.height;
            // Seen side on: the camera turned so it looks across the
            // wand's length (from the figure's front side), framed on the
            // fist and the wand.
            final ww = worlds[w.node]!;
            final axis =
                (ww.transformed3(Vector3(0, 0, 1)) - ww.getTranslation())
                    .normalized();
            var best = 0.0, bestDot = 2.0;
            for (var k = 0; k < 72; k++) {
              final yaw = -math.pi + k * math.pi / 36;
              final cam = Camera(yaw: yaw, pitch: _heldPitch, fov: 26);
              // (from the figure's front half: it faces +z)
              if (-cam.forward.z < 0.1) continue;
              final d = cam.forward.dot(axis).abs();
              if (d < bestDot) {
                bestDot = d;
                best = yaw;
              }
            }
            // Framed on the whole wand and the fist.
            final lo = hand.clone(), hi = hand.clone();
            w.node.visit(Matrix4.identity(), (n, _) {
              final p = n.mesh?.positions, mm = worlds[n];
              if (p == null || mm == null) return;
              for (var i = 0; i < p.length; i += 3) {
                final v = mm.transformed3(Vector3(p[i], p[i + 1], p[i + 2]));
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
            // (the span is the shot's height; the cell is 2:3)
            final span = math.max(h * 0.2, (hi - lo).length * 1.6);
            cells.add((
              await shot(
                scene,
                camera(
                  (lo + hi) * 0.5,
                  span,
                  _heldYaw.isNaN ? best : _heldYaw,
                  _heldPitch,
                ),
              ),
              '${_label(WeaponSlot.body, id)}, ${who.name}, size ${(size * 100).round()}%: '
                  'arm ${(depth * 100).toStringAsFixed(1)} cm',
            ));
            w.dispose();
            c.dispose();
          }
        }
      }
      File('$_out/held.txt').writeAsStringSync(report.toString());
      await sheet('held', cells);
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
