// Weapon sheet: each weapon (character_kit's weapons.dart) alone in every
// colourway (its flat side, then the default from a 3/4 view), then
// carried by a few base characters, standing and in a move (the swords in
// the sword cut; the shields with the short sword, the arm raised to block),
// in the PS1 look and the clean one.
//
//   cd apps/character_creator && /opt/flutter/bin/flutter test tool/weapon_sheet_test.dart --dart-define=OUT=/some/dir/sheet.png
//
// Options (all --dart-define=...):
//   OUT=path.png        where the sheet goes (default weapons.png)
//   CAST=Juno,Kei,Bo    base characters (the default)
//   LOOKS=ps1,clean     FacetLook names (the default)
//   BLOCK=false        the shields on the run instead of in a block pose
//   ONLY=roundShield,kiteShield   just these weapons
//   AT=0.45             how far through the move (0 to 1)
//   MODE=shields        instead: every shield large, flat on and at 3/4
//                       (PER_ROW=3 a row), in its first colourway
//   MODE=swords         the same for the swords (PER_ROW=4)
//   MODE=pose           Juno carrying a few of them (PAIRS=sword+shield,...)
//                       standing and in the sword stance
//   CW=2                with MODE=shields/swords: that colourway (index)
//   ZOOM=100            with HILT: the camera stops this many mm above the grip's
//                       middle, so the hilt fills the cell
//   MODE=parts          instead: OUT is a folder, and it gets a sheet per
//                       part list (blades on one hilt, guards, grips,
//                       pommels; shield shapes, faces, rims, bosses,
//                       extras), the options' ranges (options_swords.png,
//                       options_shields.png), random mixes (mixes.png) and
//                       the giant fork and spoon on other hilts, their
//                       options and see-through (utensils.png)
//   SHEETS=blades,mixes with MODE=parts: just those sheets
//   HILT=new_guards,new_grips,new_pommels,grips_fix
//                       with MODE=parts: instead, the hilt pass's sheets:
//                       each of its parts on a plain blade in two
//                       colourways, flat on and at 3/4 (the last cell in a
//                       see-through material); grips_fix is the grips that
//                       were fine-tuned, for a before/after
//   SHIELDS=new_shapes,new_faces,new_rims,new_bosses,new_extras
//                       with MODE=parts: instead, the shield pass's sheets:
//                       each of its parts a row, on a round shield in two
//                       colourways, flat on and at 3/4, then on a tall one
//   CELL=340            a parts sheet's cell width (bigger: more readable)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Action;

const _outPath = String.fromEnvironment('OUT', defaultValue: 'weapons.png');
const _cast = String.fromEnvironment('CAST', defaultValue: 'Juno,Kei,Bo');
const _looks = String.fromEnvironment('LOOKS', defaultValue: 'ps1,clean');
const _block = bool.fromEnvironment('BLOCK', defaultValue: true);
const _only = String.fromEnvironment('ONLY');
const _at = String.fromEnvironment('AT', defaultValue: '0.45');
const _mode = String.fromEnvironment('MODE');
const _sheets = String.fromEnvironment('SHEETS');
const _hilt = String.fromEnvironment('HILT');
const _shields = String.fromEnvironment('SHIELDS');
const _cell = int.fromEnvironment('CELL', defaultValue: 340);
const _perRow = int.fromEnvironment('PER_ROW');
const _zoom = int.fromEnvironment('ZOOM') / 1000;
const _cw = int.fromEnvironment('CW');
const _pairs = String.fromEnvironment(
  'PAIRS',
  defaultValue:
      'twinFang+gunShield,katana+beastFace,glassPaddle+hideOval,'
      'sevenBranch+towerShield',
);

const _cellW = 240, _cellH = 320, _gap = 4, _head = 26, _side = 120;
const _bg = 0xFF3A3F47;

Camera _camera(Vector3 target, double span, double yaw, {double fov = 26}) {
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: -0.08, fov: fov);
  cam.position = target - cam.forward * dist;
  return cam;
}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('weapon sheet', () async {
    // (Without a real font the labels are blocks: Inter on Linux, else
    // a Windows one.)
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

    if (_mode == 'parts') {
      if (_shields.isNotEmpty) {
        await _shieldSheets();
      } else {
        await (_hilt.isEmpty ? _partSheets() : _hiltSheets());
      }
      return;
    }
    if (_mode.isNotEmpty) {
      await _gallery();
      return;
    }
    final cast = _cast.split(',');
    final types = [
      for (final t in weaponTypes)
        if (_only.isEmpty || _only.split(',').contains(t.id)) t,
    ];
    final looks = [for (final n in _looks.split(',')) FacetLook.named(n)];
    final most = weaponTypes.map((t) => t.colourways.length).reduce(math.max);
    final cols = most + 1 + cast.length * 2;
    final rows = types.length * looks.length;
    final width = _side + cols * (_cellW + _gap);
    final height = _head + rows * (_cellH + _gap);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    final r = Renderer();
    final keep = <ui.Image>[];

    Future<void> shot(
      Scene scene,
      Camera cam,
      RenderOptions o,
      int col,
      int row,
    ) async {
      final pr = ui.PictureRecorder();
      r.paint(
        ui.Canvas(pr),
        const ui.Size(_cellW * 2.0, _cellH * 2.0),
        scene,
        cam,
        o,
      );
      final pic = pr.endRecording();
      final img = await pic.toImage(_cellW * 2, _cellH * 2);
      pic.dispose();
      keep.add(img);
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, _cellW * 2.0, _cellH * 2.0),
        ui.Rect.fromLTWH(
          _side + col * (_cellW + _gap) + 0.0,
          _head + row * (_cellH + _gap) + 0.0,
          _cellW + 0.0,
          _cellH + 0.0,
        ),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    }

    void label(String s, int col, int row) => _text(s, 12).paint(
      canvas,
      ui.Offset(
        _side + col * (_cellW + _gap) + 4.0,
        _head + row * (_cellH + _gap) + 3.0,
      ),
    );

    final at = double.parse(_at);
    var row = 0;
    for (final type in types) {
      final sword = type.carry == WeaponCarry.rightHand;
      for (final look in looks) {
        final o = look.render.copyWith(fog: false);
        _text(
          '${type.label}\n${look.label}',
          15,
          maxWidth: _side - 8.0,
        ).paint(canvas, ui.Offset(6, _head + row * (_cellH + _gap) + 8.0));
        // Alone: every colourway flat on, then the default at 3/4.
        var col = 0;
        for (final (i, cw) in [
          ...type.colourways,
          type.colourways.first,
        ].indexed) {
          final model = buildWeaponModel(WeaponDesign(type.id, cw.id))!;
          final w = await instantiateWeapon(model);
          final turned = i == type.colourways.length;
          // A sword stands on its pommel, the blade up.
          if (sword) {
            w.node.rotation = Quaternion.axisAngle(
              Vector3(1, 0, 0),
              -math.pi / 2,
            );
          }
          final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
            ..root.add(w.node);
          final (mid, span) = _frame(model, sword);
          await shot(
            scene,
            _camera(
              mid,
              span,
              (sword ? -1 : 1) * (turned ? math.pi / 2 - 0.75 : math.pi / 2),
            ),
            o,
            col,
            row,
          );
          label(
            turned
                ? '${cw.label}, turned (${model.triangleCount} tris)'
                : cw.label,
            col,
            row,
          );
          col++;
          r.clearCache();
          w.dispose();
        }
        col = most + 1;
        for (final who in cast) {
          final design = facetBaseDesigns.firstWhere((d) => d.name == who);
          for (final moving in [false, true]) {
            final armed = sword || moving;
            final c = await instantiateFacet(
              FacetModel.holding(design.toSpec(), look, right: armed),
            );
            final carried = <Weapon>[
              await instantiateWeapon(buildWeaponModel(WeaponDesign(type.id))!),
              if (!sword && moving)
                await instantiateWeapon(
                  buildWeaponModel(const WeaponDesign('shortSword'))!,
                ),
            ];
            for (final w in carried) {
              attachWeapon(c, w);
            }
            final String what;
            if (moving && !sword && _block) {
              // A block: the upper arm forward and turned in, the fore
              // arm raised across the body.
              c.joints['upperArmL']!.rotation =
                  Quaternion.axisAngle(Vector3(0, 1, 0), -1.25) *
                  Quaternion.axisAngle(Vector3(1, 0, 0), -0.4);
              c.joints['lowerArmL']!.rotation = Quaternion.axisAngle(
                Vector3(1, 0, 0),
                -1.75,
              );
              what = 'block';
            } else if (moving) {
              final m = moveById(sword ? 'swordCut' : 'run')!;
              final rig = Character(
                'human',
                c.root,
                c.joints,
                c.rest,
                c.hipsY,
                liftRef: FacetCharacter.liftRef,
              );
              buildClip(m, rig).apply(m.duration * at);
              what = m.label;
            } else {
              relaxArms(c);
              what = 'standing';
            }
            c.animate(0);
            final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
              ..root.add(c.root);
            final h = c.model.spec.height;
            await shot(
              scene,
              _camera(Vector3(0, h * 0.56, 0), h * 1.3, sword ? -0.6 : 0.6),
              o,
              col,
              row,
            );
            label('$who, $what', col, row);
            col++;
            r.clearCache();
            for (final w in carried) {
              w.dispose();
            }
            c.dispose();
          }
        }
        row++;
      }
    }
    final pic = rec.endRecording();
    final sheet = await pic.toImage(width, height);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    final out = File(_outPath);
    out.parent.createSync(recursive: true);
    out.writeAsBytesSync(png!.buffer.asUint8List());
    for (final i in keep) {
      i.dispose();
    }
    sheet.dispose();
    pic.dispose();
    // ignore: avoid_print
    print('$rows rows -> ${out.path}');
  }, timeout: const Timeout(Duration(minutes: 15)));
}

/// Where a weapon alone is (its middle) and how much to show round it,
/// a sword stood on its pommel.
(Vector3, double) _frame(WeaponModel m, bool sword) {
  final b = m.mesh.bounds;
  if (sword) {
    // (Turned blade up: z becomes y.)
    final h = b[5] - b[2], w = math.max(b[3] - b[0], b[4] - b[1]);
    return (
      Vector3(0, (b[5] + b[2]) / 2, -(b[4] + b[1]) / 2),
      math.max(h, w * 2.2) * 1.08,
    );
  }
  final h = b[4] - b[1], w = math.max(b[5] - b[2], b[3] - b[0]);
  return (
    Vector3((b[0] + b[3]) / 2, (b[4] + b[1]) / 2, (b[5] + b[2]) / 2),
    math.max(h, w) * 1.12,
  );
}

/// The pictures for a phone: every shield or sword big, or Juno armed.
Future<void> _gallery() async {
  final r = Renderer();
  final keep = <ui.Image>[];
  final look = FacetLook.named(_looks.split(',').first);
  final o = look.render.copyWith(fog: false);
  final pose = _mode == 'pose';
  final kind = _mode == 'swords' ? WeaponKind.sword : WeaponKind.shield;
  final types = [
    for (final t in weaponTypesOf(kind))
      if (_only.isEmpty || _only.split(',').contains(t.id)) t,
  ];
  final pairs = [
    for (final p in _pairs.split(','))
      [for (final id in p.split('+')) WeaponDesign(id)],
  ];
  final perRow = pose
      ? 4
      : _perRow > 0
      ? _perRow
      : (kind == WeaponKind.sword ? 4 : 3);
  final cellW = pose ? 300 : (kind == WeaponKind.sword ? 220 : 330);
  final cellH = pose ? 440 : (kind == WeaponKind.sword ? 520 : 360);
  final items = pose ? pairs.length * 2 : types.length * 2;
  final cols = pose ? perRow : perRow * 2;
  final rows = (items / cols).ceil();
  const head = 40, lab = 30;
  final width = cols * (cellW + _gap) + _gap;
  final height = head + rows * (cellH + lab + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(
    pose
        ? 'Juno, armed (${look.label})'
        : '${kind == WeaponKind.sword ? 'Swords' : 'Shields'}: flat on, then '
              'turned (${look.label})',
    20,
  ).paint(canvas, const ui.Offset(10, 8));

  Future<void> shot(Scene scene, Camera cam, int i, String label) async {
    final col = i % cols, row = i ~/ cols;
    final x = _gap + col * (cellW + _gap),
        y = head + row * (cellH + lab + _gap);
    final pr = ui.PictureRecorder();
    r.paint(ui.Canvas(pr), ui.Size(cellW * 2.0, cellH * 2.0), scene, cam, o);
    final pic = pr.endRecording();
    final img = await pic.toImage(cellW * 2, cellH * 2);
    pic.dispose();
    keep.add(img);
    canvas.drawImageRect(
      img,
      ui.Rect.fromLTWH(0, 0, cellW * 2.0, cellH * 2.0),
      ui.Rect.fromLTWH(x + 0.0, y + 0.0, cellW + 0.0, cellH + 0.0),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    _text(
      label,
      17,
      maxWidth: cellW - 8.0,
    ).paint(canvas, ui.Offset(x + 4.0, y + cellH + 4.0));
    r.clearCache();
  }

  var i = 0;
  if (pose) {
    final design = facetBaseDesigns.firstWhere((d) => d.name == 'Juno');
    for (final pair in pairs) {
      for (final stance in [false, true]) {
        final c = await instantiateFacet(
          FacetModel.holding(design.toSpec(), look, right: true),
        );
        final carried = [
          for (final d in pair) await instantiateWeapon(buildWeaponModel(d)!),
        ];
        for (final w in carried) {
          attachWeapon(c, w);
        }
        final m = moveById(stance ? 'swordStance' : 'idle')!;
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
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(c.root);
        final h = c.model.spec.height;
        await shot(
          scene,
          _camera(Vector3(0, h * 0.55, 0), h * 1.32, stance ? 0.5 : 0.38),
          i++,
          '${[for (final d in pair) d.weaponTypeOf!.label].join(' + ')}'
          '${stance ? ', stance' : ''}',
        );
        for (final w in carried) {
          w.dispose();
        }
        c.dispose();
      }
    }
  } else {
    final sword = kind == WeaponKind.sword;
    for (final type in types) {
      final cw = type.colourways[_cw.clamp(0, type.colourways.length - 1)];
      final model = buildWeaponModel(WeaponDesign(type.id, cw.id))!;
      final (mid, span) = _frame(model, sword);
      for (final turned in [false, true]) {
        final w = await instantiateWeapon(model);
        if (sword) {
          w.node.rotation = Quaternion.axisAngle(
            Vector3(1, 0, 0),
            -math.pi / 2,
          );
        }
        final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
          ..root.add(w.node);
        final yaw =
            (sword ? -1 : 1) * (turned ? math.pi / 2 - 0.75 : math.pi / 2);
        final at = sword ? Vector3(mid.x, mid.y, mid.z) : mid;
        await shot(
          scene,
          _camera(at, span, yaw),
          i++,
          turned
              ? '${model.triangleCount} tris'
              : '${type.label} (${cw.label})',
        );
        w.dispose();
      }
    }
  }
  final pic = rec.endRecording();
  final sheet = await pic.toImage(width, height);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  final out = File(_outPath);
  out.parent.createSync(recursive: true);
  out.writeAsBytesSync(png!.buffer.asUint8List());
  for (final i in keep) {
    i.dispose();
  }
  sheet.dispose();
  pic.dispose();
  // ignore: avoid_print
  print('$_mode -> ${out.path}');
}

/// One cell of a parts sheet: a weapon, what it is, and whether to show
/// only its hilt (a sword's grip, guard and pommel, close).
typedef _Cell = (String label, WeaponDesign design, bool hilt);

/// The parts sheets (MODE=parts): each part list on one weapon, the
/// options' ranges and random mixes, four big cells a row.
Future<void> _partSheets() async {
  final dir = Directory(_outPath)..createSync(recursive: true);
  final look = FacetLook.named(_looks.split(',').first);
  const sword = WeaponDesign('shortSword');
  const hiltOf = WeaponDesign('longSword');
  List<_Cell> each(WeaponDesign base, WeaponSlot slot, {bool hilt = false}) => [
    for (final p in weaponPartsOf(slot))
      (
        p.label,
        slot == WeaponSlot.extras && base.extras.contains(p)
            ? base
            : base.withPart(p),
        hilt,
      ),
  ];
  WeaponDesign opt(WeaponDesign d, WeaponSlot slot, String id, double v) =>
      d.withOption(slot, d.partAt(slot)!.option(id)!, v);
  List<_Cell> range(
    WeaponDesign d,
    WeaponSlot slot,
    String id,
    List<double> values, {
    bool hilt = false,
  }) {
    final o = d.partAt(slot)!.option(id)!;
    return [
      for (final v in values)
        (
          '${d.partAt(slot)!.label}: ${o.label} ${o.format(v)}',
          opt(d, slot, id, v),
          hilt,
        ),
    ];
  }

  final paddle = sword.withPart(weaponPart(WeaponSlot.blade, 'paddle')!);
  final mat = weaponMaterials.indexWhere((m) => m.id == 'obsidian');
  final r = math.Random(3);
  T pick<T>(List<T> l) => l[r.nextInt(l.length)];
  WeaponDesign mix(WeaponKind kind) {
    final t = pick(weaponTypesOf(kind));
    var d = WeaponDesign(t.id, pick(t.colourways).id);
    for (final slot in weaponSlotsOf(kind)) {
      if (slot == WeaponSlot.extras) {
        for (final e in [...d.extras]) {
          d = d.withPart(e);
        }
        for (final e in weaponPartsOf(slot)) {
          if (r.nextDouble() < 0.3) d = d.withPart(e);
        }
      } else {
        d = d.withPart(pick(weaponPartsOf(slot)));
      }
    }
    return d;
  }

  String mixLabel(WeaponDesign d) => [
    for (final slot in weaponSlotsOf(d.weaponTypeOf!.kind))
      if (slot == WeaponSlot.extras)
        if (d.extras.isNotEmpty)
          d.extras.map((e) => e.label).join('+')
        else
          null
      else
        d.partAt(slot)!.label,
  ].nonNulls.join(' · ');

  const plainShield = WeaponDesign('crossHeater');
  const bossed = WeaponDesign('bossedRound');
  final bare = const WeaponDesign('mosaicRound');
  final sheets = <String, List<_Cell>>{
    'blades': each(sword, WeaponSlot.blade),
    'guards': each(hiltOf, WeaponSlot.guard, hilt: true),
    'grips': [
      for (final (l, d, h) in each(hiltOf, WeaponSlot.grip, hilt: true))
        (l, d, h),
      for (final g in weaponPartsOf(WeaponSlot.grip))
        if (g.option('bands') != null)
          (
            '${g.label}, 6 bands, short',
            opt(
              opt(hiltOf.withPart(g), WeaponSlot.grip, 'bands', 6),
              WeaponSlot.grip,
              'length',
              0.09,
            ),
            true,
          ),
    ],
    'pommels': each(hiltOf, WeaponSlot.pommel, hilt: true),
    'shapes': each(plainShield, WeaponSlot.shape),
    'faces': each(plainShield, WeaponSlot.face),
    'rims': each(bossed, WeaponSlot.rim),
    'bosses': each(bossed, WeaponSlot.boss),
    'extras': [
      ...each(bare, WeaponSlot.extras),
      (
        'All of them',
        [for (final e in weaponPartsOf(WeaponSlot.extras)) e]
            .fold<WeaponDesign>(bare, (d, e) => d.withPart(e)),
        false,
      ),
      for (final s in ['kite', 'round', 'tower'])
        (
          'Bars, spokes, barrel on ${weaponPart(WeaponSlot.shape, s)!.label}',
          [
            for (final e in ['bars', 'spokes', 'barrel'])
              weaponPart(WeaponSlot.extras, e)!,
          ].fold<WeaponDesign>(
            bare
                .withPart(weaponPart(WeaponSlot.shape, s)!)
                .withPart(weaponPart(WeaponSlot.boss, 'dome')!),
            (d, e) => d.withPart(e),
          ),
          false,
        ),
    ],
    'options_swords': [
      ...range(paddle, WeaponSlot.blade, 'teeth', [0, 3, 5, 10]),
      ...range(paddle, WeaponSlot.blade, 'toothShape', [0, 1, 2, 3, 4]),
      ...range(paddle, WeaponSlot.blade, 'toothMaterial', [
        0,
        mat.toDouble(),
        weaponMaterials.indexWhere((m) => m.id == 'bone').toDouble(),
        14,
      ]),
      ...range(paddle, WeaponSlot.blade, 'toothSize', [0.5, 1.6]),
      ...range(paddle, WeaponSlot.blade, 'carving', [0, 1, 2]),
      ...range(sword, WeaponSlot.blade, 'length', [0.6, 1, 1.5]),
      ...range(sword, WeaponSlot.blade, 'width', [0.6, 1.6]),
      ...range(
        sword.withPart(weaponPart(WeaponSlot.blade, 'katana')!),
        WeaponSlot.blade,
        'curve',
        [-1, 0, 1],
      ),
      ...range(
        sword.withPart(weaponPart(WeaponSlot.blade, 'hook')!),
        WeaponSlot.blade,
        'spikes',
        [0, 4],
      ),
      ...range(
        sword.withPart(weaponPart(WeaponSlot.blade, 'sevenBranch')!),
        WeaponSlot.blade,
        'branches',
        [2, 8],
      ),
      ...range(sword, WeaponSlot.blade, 'material', [
        weaponMaterials.indexWhere((m) => m.id == 'gold').toDouble(),
        mat.toDouble(),
      ]),
      ...range(hiltOf, WeaponSlot.guard, 'width', [0.5, 1.8], hilt: true),
      ...range(hiltOf, WeaponSlot.pommel, 'size', [0.6, 1.6], hilt: true),
    ],
    'options_shields': [
      ...range(bossed, WeaponSlot.shape, 'size', [0.6, 1.35]),
      ...range(bossed, WeaponSlot.shape, 'width', [0.75, 1.3]),
      ...range(bossed, WeaponSlot.shape, 'curve', [0, 3]),
      ...range(bossed, WeaponSlot.rim, 'band', [0.04, 0.22]),
      ...range(bossed, WeaponSlot.rim, 'studs', [0, 24]),
      ...range(bossed, WeaponSlot.boss, 'height', [0.4, 3]),
      ...range(bossed, WeaponSlot.boss, 'size', [0.5, 1.8]),
      ...range(const WeaponDesign('gunShield'), WeaponSlot.boss, 'tip', [
        weaponMaterials.indexWhere((m) => m.id == 'gem').toDouble(),
      ]),
      for (final v in [0.5, 3.0])
        (
          'Gun barrel: length ${(v * 100).round()}%',
          const WeaponDesign('gunShield').withOption(
            WeaponSlot.extras,
            weaponPart(WeaponSlot.extras, 'barrel')!.option('barrel')!,
            v,
          ),
          false,
        ),
      ...range(const WeaponDesign('kiteShield'), WeaponSlot.shape, 'size', [
        0.6,
        1.35,
      ]),
      ...range(plainShield, WeaponSlot.face, 'swap', [1]),
    ],
    'mixes': [
      for (var i = 0; i < 8; i++)
        () {
          final d = mix(WeaponKind.sword);
          return (mixLabel(d), d, false);
        }(),
      for (var i = 0; i < 8; i++)
        () {
          final d = mix(WeaponKind.shield);
          return (mixLabel(d), d, false);
        }(),
    ],
    'utensils': [
      for (final id in ['giantFork', 'giantSpoon']) ...[
        (weaponType(id)!.label, WeaponDesign(id), false),
        for (final (guard, grip, pommel) in const [
          ('basket', 'wrapped', 'spike'),
          ('knuckleBow', 'plain', 'hook'),
          ('ringCollar', 'dark', 'ring'),
        ])
          () {
            final d = WeaponDesign(id)
                .withPart(weaponPart(WeaponSlot.guard, guard)!)
                .withPart(weaponPart(WeaponSlot.grip, grip)!)
                .withPart(weaponPart(WeaponSlot.pommel, pommel)!);
            return (mixLabel(d), d, false);
          }(),
      ],
      ...range(const WeaponDesign('giantFork'), WeaponSlot.blade, 'tines', [
        2,
        3,
        5,
      ]),
      ...range(const WeaponDesign('giantFork'), WeaponSlot.blade, 'width', [
        0.7,
      ]),
      ...range(const WeaponDesign('giantSpoon'), WeaponSlot.blade, 'depth', [
        0.3,
        2,
      ]),
      ...range(const WeaponDesign('giantSpoon'), WeaponSlot.blade, 'bowl', [
        1,
        2,
      ]),
      for (final (id, cw) in const [
        ('giantFork', 'sorbet'),
        ('giantFork', 'voltage'),
        ('giantSpoon', 'blueberry'),
        ('giantSpoon', 'bubblegum'),
      ])
        for (final tint in [
          clearTint('plastic.purple')!,
          clearTint('glass.ruby')!,
        ])
          () {
            final blade = weaponPart(
              WeaponSlot.blade,
              id == 'giantFork' ? 'fork' : 'spoon',
            )!;
            final m = blade.option('material')!;
            return (
              '${weaponType(id)!.label}, $cw: ${tint.label}',
              WeaponDesign(
                id,
                cw,
              ).withOption(WeaponSlot.blade, m, m.clearIndex(tint).toDouble()),
              false,
            );
          }(),
    ],
  };
  final wanted = _sheets.split(',');
  for (final e in sheets.entries) {
    if (_sheets.isNotEmpty && !wanted.contains(e.key)) continue;
    await _sheet(
      '${dir.path}/${e.key}.png',
      '${e.key[0].toUpperCase()}${e.key.substring(1).replaceAll('_', ' ')} '
          '(${look.label})',
      e.value,
      look,
    );
  }
}

/// The hilt pass's parts, by sheet: the new guards, grips and pommels
/// (from the owner's hilt and pommel photos) and the grips that were
/// fine-tuned (grips_fix: the same sheet before and after, for a
/// before/after).
const _hiltPass = <String, (WeaponSlot, List<String>)>{
  'new_guards': (
    WeaponSlot.guard,
    [
      'sweptHilt',
      'shellBow',
      'scrollCross',
      'flaredCross',
      'boatGuard',
      'crescentDisc',
      'lugCross',
      'knotCross',
    ],
  ),
  'new_grips': (
    WeaponSlot.grip,
    ['wire', 'twisted', 'scales', 'leather', 'turned'],
  ),
  'new_pommels': (
    WeaponSlot.pommel,
    [
      'wheel',
      'lobed',
      'brazilNut',
      'melon',
      'scentStopper',
      'ringBall',
      'clawOrb',
    ],
  ),
  'grips_fix': (WeaponSlot.grip, ['plain', 'banded', 'wrapped', 'dark']),
};

/// The hilt pass's sheets (HILT=...): a row a part, on the long sword's
/// hilt: two colourways flat on, then both at 3/4, the last in a
/// see-through material.
/// With ZOOM: the pommel sheets look at the pommel end and the guard sheets at the guard,
/// not the whole hilt.
bool _lowFocus = false, _highFocus = false;

Future<void> _hiltSheets() async {
  final dir = Directory(_outPath)..createSync(recursive: true);
  final look = FacetLook.named(_looks.split(',').first);
  const cws = [('knight', 'Knight'), ('sunforge', 'Sunforge')];
  final tint = clearTint('plastic.green')!;
  for (final key in _hilt.split(',')) {
    final (slot, ids) = _hiltPass[key]!;
    _lowFocus = _zoom > 0 && slot == WeaponSlot.pommel;
    _highFocus = _zoom > 0 && slot == WeaponSlot.guard;
    final cells = <_Cell>[], yaws = <double>[];
    for (final id in ids) {
      final p = weaponPart(slot, id);
      if (p == null) continue;
      WeaponDesign on(String cw) {
        var d = WeaponDesign('longSword', cw).withPart(p);
        final len = d.partAt(WeaponSlot.grip)!.option('length');
        if (len != null) d = d.withOption(WeaponSlot.grip, len, 0.11);
        return d;
      }

      final m = p.option('material');
      final clear = m == null
          ? on(cws[1].$1)
          : on(cws[1].$1).withOption(slot, m, m.clearIndex(tint).toDouble());
      cells.addAll([
        ('${p.label} · ${cws[0].$2}', on(cws[0].$1), true),
        ('${p.label} · ${cws[1].$2}', on(cws[1].$1), true),
        ('${p.label} · ${cws[0].$2}, 3/4', on(cws[0].$1), true),
        ('${p.label} · ${cws[1].$2}, ${tint.label}, 3/4', clear, true),
      ]);
      yaws.addAll([0, 0, 0.75, 0.75]);
    }
    await _sheet(
      '${dir.path}/$key.png',
      '${key[0].toUpperCase()}${key.substring(1).replaceAll('_', ' ')} '
          '(${look.label})',
      cells,
      look,
      yaws: yaws,
    );
  }
}

/// The shield pass's parts, by sheet: the new shapes, faces, rims,
/// bosses and extras (from the owner's shield photos).
const _shieldPass = <String, (WeaponSlot, List<String>)>{
  'new_shapes': (
    WeaponSlot.shape,
    [
      'castle',
      'horned',
      'scalloped',
      'leaf',
      'legion',
      'gothic',
      'flaredHeater',
    ],
  ),
  'new_faces': (
    WeaponSlot.face,
    [
      'knotwork',
      'quartered',
      'triskele',
      'chevrons',
      'wyrm',
      'radial',
      'patchwork',
    ],
  ),
  'new_rims': (WeaponSlot.rim, ['scrolled', 'strapped', 'gilt']),
  'new_bosses': (
    WeaponSlot.boss,
    ['wingedCross', 'gemStar', 'skull', 'starburst'],
  ),
  'new_extras': (WeaponSlot.extras, ['chains', 'sideStraps']),
  // (A close-up of the wyrm's head: the whole face, then the head big.)
  'wyrm_closeup': (WeaponSlot.face, ['wyrm']),
  // (Every shape's back: straps and battens, straight rear and 3/4.)
  'backs': (WeaponSlot.shape, []),
};

/// Where the wyrm's head is on a round shield's face (the disc, size
/// 100%): the camera's target and how much to show round it.
final _wyrmHead = (Vector3(0.03, -0.01, -0.13), 0.2);

/// The shield pass's sheets (SHIELDS=...): a row a part, on a round
/// shield in two colourways flat on, then at 3/4, then on a tall one.
Future<void> _shieldSheets() async {
  final dir = Directory(_outPath)..createSync(recursive: true);
  final look = FacetLook.named(_looks.split(',').first);
  for (final key in _shields.split(',')) {
    final (slot, ids) = _shieldPass[key]!;
    // The other parts round it: a round shield and a tall one.
    final (round, tall) = switch (slot) {
      WeaponSlot.shape => (
        {'face': 'cross', 'rim': 'metal', 'boss': 'none'},
        {'face': 'rings', 'rim': 'studded', 'boss': 'dome'},
      ),
      WeaponSlot.face => (
        {'shape': 'disc', 'rim': 'metal', 'boss': 'none'},
        {'shape': 'heater', 'rim': 'metal', 'boss': 'none'},
      ),
      WeaponSlot.rim => (
        {'shape': 'disc', 'face': 'rings', 'boss': 'dome'},
        {'shape': 'heater', 'face': 'cross', 'boss': 'none'},
      ),
      WeaponSlot.boss => (
        {'shape': 'disc', 'face': 'rings', 'rim': 'studded'},
        {'shape': 'heater', 'face': 'plain', 'rim': 'metal'},
      ),
      _ => (
        {'shape': 'disc', 'face': 'plain', 'rim': 'metal', 'boss': 'dome'},
        {'shape': 'tower', 'face': 'framed', 'rim': 'studded', 'boss': 'dome'},
      ),
    };
    final cells = <_Cell>[], yaws = <double>[];
    final focus = <(Vector3, double)?>[];
    if (key == 'backs') {
      for (final p in weaponPartsOf(WeaponSlot.shape)) {
        final back = p.option('back')!;
        for (final (style, name) in const [(0.0, 'straps'), (1.0, 'battens')]) {
          // (With a jewel boss and a studded rim: nothing of the front
          // may show through the back.)
          final d = WeaponDesign('roundShield', 'crest', '', {
            'shape': p.id,
            'face': 'plain',
            'rim': 'studded',
            'boss': 'jewel',
          }).withOption(WeaponSlot.shape, back, style);
          cells.addAll([
            ('${p.label} · $name, rear', d, false),
            ('${p.label} · $name, 3/4 rear', d, false),
          ]);
          yaws.addAll([math.pi, math.pi - 0.75]);
          focus.addAll([null, null]);
        }
      }
    }
    for (final id in ids) {
      final p = weaponPart(slot, id);
      if (p == null) continue;
      WeaponDesign on(Map<String, String> base, String cw) => WeaponDesign(
        'roundShield',
        cw,
        '',
        {...base, slot.name: id},
      ).normalized;
      if (key == 'wyrm_closeup') {
        for (final (cw, close) in const [
          ('crest', false),
          ('crest', true),
          ('plum', true),
          ('lagoon', true),
        ]) {
          cells.add((
            '${p.label} · $cw${close ? ', the head' : ''}',
            on(round, cw),
            false,
          ));
          yaws.add(0);
          focus.add(close ? _wyrmHead : null);
        }
        continue;
      }
      cells.addAll([
        ('${p.label} · Crest', on(round, 'crest'), false),
        ('${p.label} · Plum', on(round, 'plum'), false),
        ('${p.label} · Crest, 3/4', on(round, 'crest'), false),
        ('${p.label} · on a tall shield, Lagoon', on(tall, 'lagoon'), false),
      ]);
      yaws.addAll([0, 0, 0.75, 0]);
      focus.addAll([null, null, null, null]);
    }
    await _sheet(
      '${dir.path}/$key.png',
      '${key[0].toUpperCase()}${key.substring(1).replaceAll('_', ' ')} '
          '(${look.label})',
      cells,
      look,
      yaws: yaws,
      focus: focus,
    );
  }
}

/// A sheet of [cells], four a row, each its weapon alone ([yaws]: each
/// cell's turn from flat on, for a 3/4 view; [focus]: a cell's own
/// camera target and span, for a close-up).
Future<void> _sheet(
  String path,
  String title,
  List<_Cell> cells,
  FacetLook look, {
  List<double>? yaws,
  List<(Vector3, double)?>? focus,
}) async {
  final r = Renderer();
  final o = look.render.copyWith(fog: false);
  const perRow = 4, head = 44, lab = 44, cellW = _cell;
  final rows = (cells.length / perRow).ceil();
  // (A row of whole swords is tall; hilts and shields are square-ish.)
  final heights = [
    for (var row = 0; row < rows; row++)
      cells
              .skip(row * perRow)
              .take(perRow)
              .any((c) => !c.$3 && c.$2.weaponTypeOf!.kind == WeaponKind.sword)
          ? cellW * 640 ~/ 340
          : cellW * 400 ~/ 340,
  ];
  final width = perRow * (cellW + _gap) + _gap;
  final height =
      head + heights.fold<int>(0, (a, h) => a + h + lab + _gap) + _gap;
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFF1C1F24),
    );
  _text(title, 22).paint(canvas, const ui.Offset(10, 10));
  final keep = <ui.Image>[];
  var y = head;
  for (var row = 0; row < rows; row++) {
    final cellH = heights[row];
    for (var col = 0; col < perRow; col++) {
      final i = row * perRow + col;
      if (i >= cells.length) break;
      final (label, d, hilt) = cells[i];
      final model = buildWeaponModel(d)!;
      final sword = model.type.kind == WeaponKind.sword;
      final w = await instantiateWeapon(model);
      if (sword) {
        w.node.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi / 2);
      }
      final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(w.node);
      var (mid, span) = _frame(model, sword);
      if (hilt) {
        // (The grip's middle is the origin; the blade goes up.)
        final b = model.mesh.bounds;
        final lo = b[2], hi = math.min(b[5], _zoom > 0 ? _zoom : 0.2);
        mid = Vector3(0, (lo + hi) / 2, 0);
        span = (hi - lo) * (_zoom > 0 ? 1.0 : 1.1);
        if (_highFocus) {
          mid = Vector3(0, 0.06, 0);
          span = 0.25;
        }
        if (_lowFocus) {
          mid = Vector3(0, lo + 0.065, 0);
          span = 0.13;
        }
      }
      if (focus != null && focus[i] != null) {
        mid = focus[i]!.$1;
        span = focus[i]!.$2;
      }
      final aspect = cellW / cellH;
      final turn = yaws == null ? 0.0 : yaws[i];
      final cam = _camera(
        mid,
        sword && !hilt ? span : span / math.min(1.0, aspect),
        (sword ? -(math.pi / 2 - 0.4) : math.pi / 2 - 0.4) + turn,
      );
      final x = _gap + col * (cellW + _gap);
      final pr = ui.PictureRecorder();
      r.paint(ui.Canvas(pr), ui.Size(cellW * 2.0, cellH * 2.0), scene, cam, o);
      final pic = pr.endRecording();
      final img = await pic.toImage(cellW * 2, cellH * 2);
      pic.dispose();
      keep.add(img);
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, cellW * 2.0, cellH * 2.0),
        ui.Rect.fromLTWH(x + 0.0, y + 0.0, cellW + 0.0, cellH + 0.0),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      _text(
        '$label (${model.triangleCount} tris)',
        15,
        maxWidth: cellW - 8.0,
      ).paint(canvas, ui.Offset(x + 4.0, y + cellH + 4.0));
      r.clearCache();
      w.dispose();
    }
    y += cellH + lab + _gap;
  }
  final pic = rec.endRecording();
  final sheet = await pic.toImage(width, height);
  final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  for (final i in keep) {
    i.dispose();
  }
  sheet.dispose();
  pic.dispose();
  // ignore: avoid_print
  print('$title -> $path');
}
