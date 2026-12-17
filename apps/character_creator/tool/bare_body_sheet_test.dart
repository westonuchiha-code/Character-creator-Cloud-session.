// Review sheets of the bare body (equip plan, build step 1): underclothes
// and bare feet on every body at small, its own and big size and on a
// character with every slider at its end, front / side / back standing
// and crouched; every option on every body; the skin's zones in colour; and a close-up of the bare
// belly next to a crop top's midriff (the same skin), drawn 2x for a
// phone.
//
//   flutter test tool/bare_body_sheet_test.dart --dart-define=OUT=/some/dir
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves_picker.dart';
import 'package:character_creator/src/render.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');

const _bg = 0xFF3A3F47;
const _gap = 10, _head = 64, _rowLabel = 120;

Future<ui.Image> _draw(Node root, Camera cam, int w, int h) async {
  final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)..root.add(root);
  final r = Renderer();
  final img = await r.renderImage(
    scene,
    cam,
    GraphicsSafety.stage(FacetLook.ps1),
    width: w,
    height: h,
  );
  scene.root.children.remove(root);
  r.clearCache();
  return img;
}

Camera _cam(double y, double span, double yaw, {double pitch = -0.05}) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov);
  cam.position = Vector3(0, y, 0) - cam.forward * dist;
  return cam;
}

void _label(
  ui.Canvas c,
  String text,
  double x,
  double y,
  double w, {
  double size = 22,
  bool centre = true,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        fontWeight: FontWeight.bold,
        color: const Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(centre ? x + (w - tp.width) / 2 : x, y));
}

void _pose(FacetCharacter c, String? move) {
  c.restPose();
  if (move == null) {
    relaxArms(c);
    return;
  }
  final m = moveById(move)!;
  Animator({m.id: buildClip(m, rigOf(c))})
    ..play(m.id, fade: 0, from: m.duration * 0.95)
    ..update(0);
}

/// Every body at three sizes, and one with every slider at its end.
final _columns = <(String, CharacterDesign)>[
  for (final (body, name) in const [
    ('slim', 'Small frame'),
    ('lean', 'Large frame'),
    ('kid', 'Mini frame'),
  ])
    for (final (size, p) in const [
      ('small', Proportions(height: 0.88, build: 0.88)),
      ('', Proportions()),
      ('big', Proportions(height: 1.1, build: 1.15)),
    ])
      (
        size.isEmpty ? name : '$name, $size',
        facetBaseDesigns
            .firstWhere((d) => d.body == body)
            .copyWith(proportions: p),
      ),
  (
    'Extreme sliders',
    keiDesign.copyWith(
      proportions: const Proportions(
        height: Proportions.max,
        head: Proportions.min,
        legs: Proportions.max,
        shoulders: Proportions.max,
        build: Proportions.min,
      ),
      tweaks: const BodyTweaks(
        torsoWidth: 1,
        torsoLength: 1,
        hips: -1,
        armWidth: -1,
        armLength: 1,
        hands: 1,
        legWidth: -1,
        feet: 1,
        neckLength: 1,
        neckWidth: -1,
      ),
    ),
  ),
];

Future<void> _save(ui.PictureRecorder rec, int w, int h, String name) async {
  final pic = rec.endRecording();
  final img = await pic.toImage(w, h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory(_out).createSync(recursive: true);
  File('$_out/$name').writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
  pic.dispose();
  // ignore: avoid_print
  print('wrote $_out/$name');
}

/// A colour for each zone (left and right the same).
const _zoneColours = {
  'neck': 0xFFFF8080,
  'chest': 0xFFFFD040,
  'belly': 0xFF80E060,
  'hips': 0xFF60C8FF,
  'upperArmTop': 0xFFFF70D8,
  'upperArmBottom': 0xFFB080FF,
  'foreArm': 0xFF40E0C0,
  'hand': 0xFFFFA040,
  'thigh': 0xFF3070FF,
  'shinTop': 0xFF8090FF,
  'shinBottom': 0xFFFF6060,
  'foot': 0xFFC0FF60,
};

String _zoneKind(String zone) =>
    bareTrunkZones.contains(zone) ? zone : zone.substring(0, zone.length - 1);

/// [c] with its body drawn in [zones] instead, each tinted its colour.
Future<List<Node>> _zoneNodes(
  FacetCharacter c,
  FacetModel model,
  Map<String, FacetMesh> zones,
) async {
  final page = await imageFromArgb(
    model.bodyPage,
    model.pageSize,
    model.pageSize,
  );
  final at = model.bindJoints;
  final ordered = [for (final n in facetJoints) c.joints[n]!];
  final inverse = [for (final n in facetJoints) Matrix4.translation(-at[n]!)];
  final out = <Node>[];
  for (final e in zones.entries) {
    final fm = e.value;
    final mesh = Mesh(
      positions: Float32List.fromList(fm.mesh.positions),
      normals: Float32List.fromList(fm.mesh.normals),
      uvs: fm.mesh.uvs,
      indices: fm.mesh.indices,
      colors: fm.mesh.colors,
      sortOffsets: fm.mesh.sortOffsets,
    );
    out.add(
      Node(
          name: 'zone:${e.key}',
          mesh: mesh,
          sortGroup: facetSortGroup,
          material: Surface(
            texture: page,
            color: _zoneColours[_zoneKind(e.key)]!,
            lit: false,
            name: e.key,
          ),
        )
        ..skin = Skin(
          joints: ordered,
          inverseBind: inverse,
          jointIndices: fm.joints,
          weights: fm.weights,
          mesh: mesh,
        ),
    );
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final w in ['Bold', 'Regular']) {
      final l = FontLoader('Inter');
      final f = File('/usr/share/fonts/opentype/inter/Inter-$w.otf');
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
      await l.load();
    }
  });

  // Standing front / side / back, then crouched from the front and the
  // side: sets of underclothes on every body, and the bra next to
  // braless.
  for (final (title, file, columns) in [
    for (final (under, file) in const [
      (Underclothes.braAndUnderwear, 'bare_body_bra_underwear.png'),
      (Underclothes.boxerShorts, 'bare_body_boxers.png'),
      (Underclothes.vestAndShorts, 'bare_body_vest_shorts.png'),
    ])
      (
        '${under.label}, barefoot',
        file,
        [for (final (name, d) in _columns) (name, bareBodyDesign(d, under))],
      ),
    (
      'Bra and braless (with underwear), barefoot',
      'bare_body_bra_braless.png',
      [
        for (final (name, d) in _columns.take(9)) ...[
          ('$name: bra', bareBodyDesign(d, Underclothes.braAndUnderwear)),
          ('$name: braless', bareBodyDesign(d, Underclothes.underwear)),
        ],
      ],
    ),
  ]) {
    test('bare body: $title', () async {
      const pw = 220, ph = 400;
      const views = [
        ('Front', null, 0.0),
        ('Side', null, math.pi / 2),
        ('Back', null, math.pi),
        ('Crouch, front', 'crouch', 0.35),
        ('Crouch, side', 'crouch', math.pi / 2),
      ];
      final shots = <List<ui.Image>>[];
      for (final (name, bare) in columns) {
        final problems = bare.validate();
        // ignore: avoid_print
        print('$name: ${problems.isEmpty ? 'ok' : problems.join('; ')}');
        final spec = bare.toSpec();
        final model = FacetModel.build(spec, FacetLook.ps1);
        final c = await instantiateFacet(model);
        final h = spec.height;
        final col = <ui.Image>[];
        for (final (_, move, yaw) in views) {
          _pose(c, move);
          final low = move != null;
          col.add(
            await _draw(
              c.root,
              _cam(h * (low ? 0.36 : 0.53), h * (low ? 0.85 : 1.12), yaw),
              pw,
              low ? ph * 3 ~/ 4 : ph,
            ),
          );
        }
        shots.add(col);
        c.dispose();
      }
      final w = _rowLabel + columns.length * (pw + _gap) + _gap;
      final rowH = [for (final img in shots.first) img.height + _gap];
      final hh = _head + rowH.fold<int>(0, (a, b) => a + b) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _label(canvas, 'Bare body: $title', 12, 6, 900, size: 26, centre: false);
      var y = (_head + _gap).toDouble();
      for (final (r, (label, _, _)) in views.indexed) {
        _label(
          canvas,
          label,
          8,
          y + 8,
          _rowLabel - 12.0,
          size: 18,
          centre: false,
        );
        y += rowH[r];
      }
      for (final (k, col) in shots.indexed) {
        final x = (_rowLabel + _gap + k * (pw + _gap)).toDouble();
        _label(canvas, columns[k].$1, x, 30, pw.toDouble(), size: 16);
        var y = (_head + _gap).toDouble();
        for (final img in col) {
          canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
          y += img.height + _gap;
          img.dispose();
        }
      }
      await _save(rec, w, hh, file);
    });
  }

  // Every option on every body and size: one row a body, front and back
  // of each set of underclothes.
  test('bare body: all options', () async {
    const pw = 150, ph = 280;
    const sets = Underclothes.values;
    final rows = <List<ui.Image>>[];
    for (final (name, d) in _columns) {
      final row = <ui.Image>[];
      for (final under in sets) {
        final bare = bareBodyDesign(d, under);
        final problems = bare.validate();
        // ignore: avoid_print
        print(
          '$name, ${under.label}: '
          '${problems.isEmpty ? 'ok' : problems.join('; ')}',
        );
        final spec = bare.toSpec();
        final c = await instantiateFacet(FacetModel.build(spec, FacetLook.ps1));
        final h = spec.height;
        for (final yaw in const [0.0, math.pi]) {
          _pose(c, null);
          row.add(await _draw(c.root, _cam(h * 0.53, h * 1.12, yaw), pw, ph));
        }
        c.dispose();
      }
      rows.add(row);
    }
    const setW = 2 * pw + _gap + 2 * _gap;
    final w = _rowLabel + sets.length * setW + _gap;
    final hh = _head + 24 + rows.length * (ph + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _label(
      canvas,
      'Bare body: every option on every body (front, back)',
      12,
      6,
      1400,
      size: 26,
      centre: false,
    );
    for (final (k, under) in sets.indexed) {
      final x = (_rowLabel + _gap + k * setW).toDouble();
      _label(canvas, under.label, x, 42, setW - 2.0 * _gap, size: 18);
    }
    for (final (r, row) in rows.indexed) {
      final y = (_head + 24 + _gap + r * (ph + _gap)).toDouble();
      _label(
        canvas,
        _columns[r].$1,
        8,
        y + 8,
        _rowLabel - 12.0,
        size: 16,
        centre: false,
      );
      for (final (i, img) in row.indexed) {
        final x = (_rowLabel + _gap + (i ~/ 2) * setW + (i % 2) * (pw + _gap))
            .toDouble();
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        img.dispose();
      }
    }
    await _save(rec, w, hh, 'bare_body_all_options.png');
  });

  // The zones a game hides under clothes, in colour: front and back
  // standing, and crouched, one body a column.
  test('bare body zones', () async {
    const pw = 220, ph = 400;
    final picks = [
      for (final k in [1, 4, 7, 9]) _columns[k],
    ];
    const sets = [
      Underclothes.braAndUnderwear,
      Underclothes.boxerShorts,
      Underclothes.vestAndShorts,
      Underclothes.boxerShorts,
    ];
    const views = [
      ('Front', null, 0.0),
      ('Back', null, math.pi),
      ('Crouch', 'crouch', 0.6),
    ];
    final shots = <List<ui.Image>>[];
    for (final (k, (_, d)) in picks.indexed) {
      final bare = bareBodyDesign(d, sets[k]);
      final spec = bare.toSpec();
      final model = FacetModel.build(spec, FacetLook.ps1);
      final c = await instantiateFacet(model);
      final body = c.root.children.firstWhere((n) => n.name == 'skin:body');
      c.root.children.remove(body);
      for (final n in await _zoneNodes(c, model, bareBodyZones(spec))) {
        c.root.add(n);
      }
      final h = spec.height;
      final col = <ui.Image>[];
      for (final (_, move, yaw) in views) {
        _pose(c, move);
        final low = move != null;
        col.add(
          await _draw(
            c.root,
            _cam(h * (low ? 0.36 : 0.53), h * (low ? 0.85 : 1.12), yaw),
            pw,
            low ? ph * 3 ~/ 4 : ph,
          ),
        );
      }
      shots.add(col);
      c.dispose();
    }
    const legend = 260;
    final w = _rowLabel + picks.length * (pw + _gap) + _gap + legend;
    final rowH = [for (final img in shots.first) img.height + _gap];
    final hh = _head + rowH.fold<int>(0, (a, b) => a + b) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _label(
      canvas,
      'Bare body: skin zones (each its own mesh)',
      12,
      6,
      900,
      size: 26,
      centre: false,
    );
    var y = (_head + _gap).toDouble();
    for (final (r, (label, _, _)) in views.indexed) {
      _label(
        canvas,
        label,
        8,
        y + 8,
        _rowLabel - 12.0,
        size: 18,
        centre: false,
      );
      y += rowH[r];
    }
    for (final (k, col) in shots.indexed) {
      final x = (_rowLabel + _gap + k * (pw + _gap)).toDouble();
      _label(canvas, picks[k].$1, x, 38, pw.toDouble(), size: 18);
      var y = (_head + _gap).toDouble();
      for (final img in col) {
        canvas.drawImage(img, ui.Offset(x, y), ui.Paint());
        y += img.height + _gap;
        img.dispose();
      }
    }
    // The legend.
    final lx = (w - legend).toDouble();
    var ly = (_head + _gap).toDouble();
    for (final e in _zoneColours.entries) {
      canvas.drawRect(
        ui.Rect.fromLTWH(lx, ly + 4, 22, 22),
        ui.Paint()..color = ui.Color(e.value),
      );
      _label(
        canvas,
        e.key,
        lx + 30,
        ly + 2,
        legend - 40.0,
        size: 18,
        centre: false,
      );
      ly += 32;
    }
    _label(
      canvas,
      '(arms and legs: L and R each)',
      lx,
      ly + 6,
      legend - 10.0,
      size: 15,
      centre: false,
    );
    await _save(rec, w, hh, 'bare_body_zones.png');
  });

  // Close-up of the belly, drawn 2x: the bare body next to a crop top
  // over the same underwear (its midriff: the skin the bare body
  // matches).
  test('bare body midriff close-up', () async {
    const cell = 300, scale = 2;
    final picks = [
      for (final k in [1, 4, 7]) _columns[k],
    ];
    final cols = [
      ('Bra and underwear', Underclothes.braAndUnderwear, null),
      ('Braless, boxer shorts', Underclothes.boxerShorts, null),
      ('Crop top (same skin)', Underclothes.braAndUnderwear, 'top_tube'),
    ];
    final shots = <List<ui.Image>>[];
    for (final (_, d) in picks) {
      final row = <ui.Image>[];
      for (final (_, under, top) in cols) {
        var bare = bareBodyDesign(d, under);
        if (top != null) bare = bare.copyWith(top: top);
        final spec = bare.toSpec();
        final model = FacetModel.build(spec, FacetLook.ps1);
        final c = await instantiateFacet(model);
        relaxArms(c);
        final mid = (spec.chestY + spec.hipsY) / 2;
        row.add(
          await _draw(
            c.root,
            _cam(mid, (spec.neckY - spec.legTopY) * 1.25, 0.3),
            cell,
            cell,
          ),
        );
        c.dispose();
      }
      shots.add(row);
    }
    const big = cell * scale;
    final w = _rowLabel + cols.length * (big + _gap) + _gap;
    final hh = _head + picks.length * (big + _gap) + _gap;
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec)
      ..drawRect(
        ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
        ui.Paint()..color = const ui.Color(0xFF1C1F24),
      );
    _label(
      canvas,
      'Bare skin vs the midriff skin (2x)',
      12,
      6,
      900,
      size: 26,
      centre: false,
    );
    for (final (k, (label, _, _)) in cols.indexed) {
      _label(
        canvas,
        label,
        _rowLabel + _gap + k * (big + _gap).toDouble(),
        38,
        big.toDouble(),
        size: 20,
      );
    }
    for (final (r, row) in shots.indexed) {
      final y = (_head + _gap + r * (big + _gap)).toDouble();
      _label(
        canvas,
        picks[r].$1,
        8,
        y + 8,
        _rowLabel - 12.0,
        size: 20,
        centre: false,
      );
      for (final (k, img) in row.indexed) {
        final x = (_rowLabel + _gap + k * (big + _gap)).toDouble();
        canvas.drawImageRect(
          img,
          ui.Rect.fromLTWH(0, 0, cell.toDouble(), cell.toDouble()),
          ui.Rect.fromLTWH(x, y, big.toDouble(), big.toDouble()),
          ui.Paint()..filterQuality = ui.FilterQuality.none,
        );
        img.dispose();
      }
    }
    await _save(rec, w, hh, 'bare_body_midriff_2x.png');
  });
}
