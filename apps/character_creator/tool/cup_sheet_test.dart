// Cup sheet: close-ups of the cup hand (HandShape.cup, the action
// figure's C-grip for vape wands) next to the fist, a wand placed in each,
// from the front and at three-quarters, on each base character and on
// both hands.
//
//   cd apps/character_creator && flutter test tool/cup_sheet_test.dart --dart-define=OUT=C:/some/dir/cup.png
//
// Options (all --dart-define=...):
//   OUT=path.png          where the sheet goes (default cup.png)
//   CAST=Juno,Kei,Bo      base characters (the default)
//   HANDS=R,L             which hands (the default: both)
//   VAPES=steelPen,axeWand,twinSlot   the wands in the cup (the default)
//   SIZE=2.2, LENGTH=1.4  the wands made that big and that long (the default: 1)
//   LOOK=ps1              FacetLook name
//   CELL=300              a picture's size on the sheet (drawn at twice it)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: 'cup.png');
const _cast = String.fromEnvironment('CAST', defaultValue: 'Juno,Kei,Bo');
const _hands = String.fromEnvironment('HANDS', defaultValue: 'R,L');
const _vapes = String.fromEnvironment(
  'VAPES',
  defaultValue: 'steelPen,axeWand,twinSlot',
);
const _size = String.fromEnvironment('SIZE', defaultValue: '1');
const _length = String.fromEnvironment('LENGTH', defaultValue: '1');
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
const _cell = int.fromEnvironment('CELL', defaultValue: 300);
const _mode = String.fromEnvironment('MODE');

const _gap = 4, _head = 30, _side = 120;
const _bg = 0xFF3A3F47;

TextPainter _text(String s, double size, {double? maxWidth}) => TextPainter(
  text: TextSpan(
    text: s,
    style: TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      color: const Color(0xFFF2F2F4),
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout(maxWidth: maxWidth ?? double.infinity);

Vector3 _jointAt(FacetCharacter c, String name) {
  final want = c.joints[name]!;
  var at = Vector3.zero();
  c.root.visit(Matrix4.identity(), (n, world) {
    if (identical(n, want)) at = world.getTranslation();
  });
  return at;
}

class _Sheet {
  _Sheet(this.columns, this.rows)
    : width = _side + columns.length * (_cell + _gap),
      height = _head + rows * (_cell + _gap) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
    for (final (i, c) in columns.indexed) {
      _text(
        c,
        13,
        maxWidth: _cell - 8.0,
      ).paint(canvas, ui.Offset(_side + i * (_cell + _gap) + 4.0, 6));
    }
  }

  final List<String> columns;
  final int rows, width, height;
  final rec = ui.PictureRecorder();
  late final canvas = ui.Canvas(rec);
  final keep = <ui.Image>[];
  final r = Renderer();

  void label(int row, String s) => _text(
    s,
    14,
    maxWidth: _side - 8.0,
  ).paint(canvas, ui.Offset(4, _head + row * (_cell + _gap) + 8.0));

  Future<void> shot(
    int row,
    int col,
    Scene scene,
    Camera cam,
    RenderOptions o,
  ) async {
    final stage = _cell * 2;
    final pr = ui.PictureRecorder();
    r.paint(ui.Canvas(pr), ui.Size(stage + 0.0, stage + 0.0), scene, cam, o);
    final pic = pr.endRecording();
    final img = await pic.toImage(stage, stage);
    pic.dispose();
    keep.add(img);
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, stage + 0.0, stage + 0.0),
      ui.Rect.fromLTWH(
        _side + col * (_cell + _gap) + 0.0,
        _head + row * (_cell + _gap) + 0.0,
        _cell + 0.0,
        _cell + 0.0,
      ),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
  }

  Future<String> save(String path) async {
    final pic = rec.endRecording();
    final sheet = await pic.toImage(width, height);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    final out = File(path);
    out.parent.createSync(recursive: true);
    out.writeAsBytesSync(png!.buffer.asUint8List());
    for (final i in keep) {
      i.dispose();
    }
    sheet.dispose();
    pic.dispose();
    return out.path;
  }
}

Camera _aim(Vector3 target, double span, double yaw, double pitch) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov, near: 0.02);
  cam.position = target - cam.forward * dist;
  return cam;
}

/// [w] in the hand on [side] of [c] (1: the figure's left), where
/// attachWeapon puts a sword in the right.
void _hold(FacetCharacter c, Weapon w, double side) {
  if (side < 0) return attachWeapon(c, w);
  final s = c.model.spec;
  w.node.position = swordGripOffset(s, left: true);
  w.node.scale = Vector3.all(weaponScale(s));
  w.node.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat);
  c.joints['handL']!.children.add(w.node);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final l = FontLoader('Inter');
    for (final path in const [
      '/usr/share/fonts/opentype/inter/Inter-Regular.otf',
      'C:/Windows/Fonts/segoeui.ttf',
      'C:/Windows/Fonts/arial.ttf',
    ]) {
      final f = File(path);
      if (!f.existsSync()) continue;
      l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      break;
    }
    await l.load();
  });

  test('cup sheet', () async {
    final look = FacetLook.named(_look);
    final cast = _cast.split(',');
    final hands = _hands.split(',');
    final vapes = [for (final id in _vapes.split(',')) weaponType(id)!];
    final first = vapes.first;
    const views = ['front', '3/4', 'side'];
    // (what the hand is, the wand in it or null, the views of it)
    final cells = _mode == 'step'
        ? <(HandShape, String?, List<String>)>[
            (HandShape.open, null, ['front', '3/4']),
            (HandShape.cup, null, ['front', '3/4']),
            (HandShape.cup, first.id, ['front', '3/4']),
          ]
        : _mode == 'progress'
        ? <(HandShape, String?, List<String>)>[
            (HandShape.open, null, ['front']),
            (HandShape.fist, null, ['front']),
            (HandShape.fist, first.id, ['front', 'side']),
            (HandShape.cup, null, views),
            (HandShape.cup, first.id, views),
          ]
        : <(HandShape, String?, List<String>)>[
            (HandShape.fist, first.id, ['front']),
            (HandShape.cup, null, ['front']),
            for (final v in vapes) (HandShape.cup, v.id, views),
          ];
    final columns = [
      for (final (shape, vape, vs) in cells)
        for (final v in vs)
          '${shape.name}, ${vape == null ? 'empty' : weaponType(vape)!.label} ($v)',
    ];
    final sheet = _Sheet(columns, cast.length * hands.length);
    var row = 0;
    for (final who in cast) {
      final d = facetBaseDesigns.firstWhere((d) => d.name == who);
      for (final hand in hands) {
        final left = hand == 'L';
        final side = left ? 1.0 : -1.0;
        sheet.label(row, '$who\n${left ? 'left' : 'right'} hand');
        var col = 0;
        for (final (shape, vape, vs) in cells) {
          final model = FacetModel.holding(
            d.toSpec(),
            look,
            leftHand: left ? shape : HandShape.open,
            rightHand: left ? HandShape.open : shape,
          );
          final c = await instantiateFacet(model);
          relaxArms(c, 10);
          Weapon? w;
          if (vape != null) {
            w = await instantiateWeapon(
              buildWeaponModel(
                WeaponDesign(vape, '', '', {}, {
                  if (_size != '1') 'body.size': double.parse(_size),
                  if (_length != '1') 'body.length': double.parse(_length),
                }),
              )!,
            );
            _hold(c, w, side);
          }
          c.animate(0);
          final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
            ..root.add(c.root);
          final o = look.render.copyWith(fog: false);
          final s = model.spec;
          final at =
              _jointAt(c, left ? 'handL' : 'handR') +
              Vector3(0, -s.handLen * 0.5, 0.03);
          final span = s.handLen * 1.9;
          for (final v in vs) {
            final (yaw, pitch) = switch (v) {
              '3/4' => (side * 0.8, -0.35),
              'side' => (side * math.pi / 2, -0.15),
              _ => (0.0, -0.15),
            };
            await sheet.shot(row, col++, scene, _aim(at, span, yaw, pitch), o);
          }
          sheet.r.clearCache();
          w?.dispose();
          c.dispose();
        }
        row++;
      }
    }
    // ignore: avoid_print
    print(await sheet.save(_out));
  }, timeout: const Timeout(Duration(minutes: 20)));
}
