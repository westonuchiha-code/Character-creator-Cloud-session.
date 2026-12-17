// Review sheet of the armour (owner, 2026-12-17: armour is clothing in
// the slots there are): each piece, over a top or worn as the top, on
// the 11 bases (three frames at three sizes, and the sliders at both
// ends), close up from the front and from behind, in the creator.
//
//   flutter test --enable-impeller --enable-flutter-gpu \
//     tool/armour_sheet_test.dart --dart-define=OUT=/some/dir
//   --dart-define=SET=tops (the default): the armour tops;
//   SET=bottoms: the tassets under them, chest to knees;
//   SET=legs: the greaves, hips to feet;
//   SET=arms: the vambraces;
//   SET=head: the sallet, front, side and back;
//   SET=glass: the glass armour (top, tassets and sallet) over a top,
//   and once on the bare chest.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/render.dart' show relaxArms;
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _set = String.fromEnvironment('SET', defaultValue: 'tops');

const _bg = 0xFF3A3F47;
const _pw = 200, _ph = 250, _gap = 6, _rowLabel = 170, _top = 60;

/// The 11 bases: every frame at three sizes, and the sliders at both
/// ends.
final _bases = <(String, String, Proportions, BodyTweaks)>[
  for (final (body, name) in const [
    ('slim', 'Small'),
    ('lean', 'Large'),
    ('kid', 'Mini'),
  ])
    for (final (size, p) in const [
      (', small', Proportions(height: 0.88, build: 0.88)),
      ('', Proportions()),
      (', big', Proportions(height: 1.1, build: 1.15)),
    ])
      ('$name$size', body, p, const BodyTweaks()),
  (
    'Sliders, large',
    'lean',
    const Proportions(
      height: Proportions.max,
      head: Proportions.min,
      legs: Proportions.max,
      shoulders: Proportions.max,
      build: Proportions.min,
    ),
    const BodyTweaks(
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
  (
    'Sliders, mini',
    'kid',
    const Proportions(
      height: Proportions.min,
      head: Proportions.max,
      legs: Proportions.min,
      shoulders: Proportions.min,
      build: Proportions.max,
    ),
    const BodyTweaks(
      torsoWidth: -1,
      torsoLength: -1,
      hips: 1,
      armWidth: 1,
      armLength: -1,
      hands: -1,
      legWidth: 1,
      feet: -1,
      neckLength: -1,
      neckWidth: 1,
    ),
  ),
];

Camera _cam(double y, double span, double yaw, {double pitch = -0.08}) {
  const fov = 26.0;
  final dist = span / 2 / math.tan(fov / 2 * math.pi / 180);
  final cam = Camera(yaw: yaw, pitch: pitch, fov: fov);
  cam.position = Vector3(0, y, 0) - cam.forward * dist;
  return cam;
}

void _label(ui.Canvas c, String text, double x, double y, double w) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Color(0xFFFFFFFF),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: w);
  tp.paint(c, ui.Offset(x, y));
}

/// Trousers or shoes made for every body (no underclothes).
String _every(PartSlot slot) => FacetParts.fitting(slot, 'slim')
    .map((p) => p.id)
    .where((id) => !id.startsWith('under_') && id != barefootId)
    .firstWhere(
      (id) => [
        'lean',
        'kid',
      ].every((b) => FacetParts.fitting(slot, b).any((p) => p.id == id)),
    );

/// [armour] over [top] (or worn as the top: [top] null) in its
/// colourway [way], the top in its own first one.
CharacterDesign _armoured(
  String? top,
  String armour,
  int way, {
  String? bottom,
  int bottomWay = 0,
  String? socks,
  int socksWay = 0,
  Map<PartSlot, (String, int)> wear = const {},
  String? glass,
}) {
  final worn = {
    for (final e in wear.entries)
      e.key: (FacetParts.find(e.key, e.value.$1)!, e.value.$2),
  };
  final sp = socks == null ? null : FacetParts.find(PartSlot.socks, socks)!;
  final bp = bottom == null ? null : FacetParts.find(PartSlot.bottom, bottom)!;
  final bWays = bp?.colorways ?? const <Colorway>[];
  final a = FacetParts.find(PartSlot.top, armour)!;
  final t = top == null ? null : FacetParts.top(top)!;
  final ways = a.colorways;
  final d = keiDesign.withoutOuter.copyWith(
    name:
        '${a.label}${t == null ? '' : ' over ${t.label}'}, '
        '${glass == null ? '' : '${clearTint(glass)!.label}, '}'
        '${ways[way % ways.length].name}'
        '${bp == null ? '' : '; ${bp.label}, ${bWays[bottomWay % bWays.length].name}'}'
        '${sp == null ? '' : '; ${sp.label}, ${sp.colorways[socksWay % sp.colorways.length].name}'}'
        '${[for (final (part, way) in worn.values) '; ${part.label}, ${part.colorways[way % part.colorways.length].name}'].join()}',
    top: top ?? armour,
    outer: top == null ? null : armour,
    outerOpen: false,
    bottom: bottom ?? _every(PartSlot.bottom),
    socks: socks ?? 'plain',
    accessories: {for (final e in wear.entries) e.key: e.value.$1},
    shoes: _every(PartSlot.shoes),
    colors: {
      // (Shades left to follow the colours, as the creator does.)
      for (final e in keiDesign.colors.entries)
        if (!e.key.endsWith('Shade')) e.key: e.value,
      if (t != null)
        for (final e in t.colorways.first.colors.entries)
          ColorScope.key(ColorScope.top, e.key): e.value,
      for (final e in ways[way % ways.length].colors.entries)
        ColorScope.key(t == null ? ColorScope.top : ColorScope.outer, e.key):
            e.value,
      if (bp != null)
        for (final e in bWays[bottomWay % bWays.length].colors.entries)
          ColorScope.key(ColorScope.bottom, e.key): e.value,
      if (sp != null)
        for (final e
            in sp.colorways[socksWay % sp.colorways.length].colors.entries)
          ColorScope.key(ColorScope.socks, e.key): e.value,
      for (final (part, way) in worn.values)
        for (final e
            in part.colorways[way % part.colorways.length].colors.entries)
          e.key: e.value,
    },
  );
  // (In glass: the armour top, the tassets and the sallet, all one glass.)
  final g = clearTint(glass);
  return glass == null
      ? d
      : d
            .withClear(CharacterDesign.outerClear, g)
            .withClear(CharacterDesign.bottomClear, g)
            .withClear(PartSlot.head.name, g);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('armour on the 11 bases', (t) async {
    await t.runAsync(() async {
      final l = FontLoader('Inter');
      final f = File('/usr/share/fonts/opentype/inter/Inter-Bold.otf');
      if (f.existsSync()) {
        l.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
      await l.load();
      expect(
        await GpuRenderer.prepare(),
        isTrue,
        reason: '${GpuRenderer.unavailableReason}',
      );
      final r = GpuRenderer();
      final outfits = switch (_set) {
        'bottoms' => [
          for (final (b, w, top, a, aw) in const [
            ('armour_tassets', 0, 'tee_long_pocket', 'armour_breastplate', 0),
            ('armour_tassets', 4, null, 'armour_breastplate_pauldrons', 4),
            (
              'armour_tassets_mail',
              0,
              'hoodie_two_tone',
              'armour_breastplate',
              0,
            ),
            ('armour_tassets_mail', 3, null, 'armour_breastplate_pauldrons', 5),
            (
              'armour_tassets_leather',
              0,
              'shirt_chambray_button',
              'armour_leather_cuirass',
              0,
            ),
            ('armour_tassets_leather', 2, null, 'armour_leather_cuirass', 1),
          ])
            _armoured(top, a, aw, bottom: b, bottomWay: w),
        ],
        'arms' => [
          for (final (top, a, aw, v, vw) in const [
            (
              'tee_long_pocket',
              'armour_breastplate_pauldrons',
              0,
              'armour_vambraces',
              0,
            ),
            (null, 'armour_breastplate_pauldrons', 2, 'armour_vambraces', 2),
            ('hoodie_two_tone', 'armour_breastplate', 4, 'armour_vambraces', 4),
            (
              'shirt_chambray_button',
              'armour_leather_cuirass',
              0,
              'armour_vambraces_short',
              3,
            ),
            (null, 'armour_half_plate', 5, 'armour_vambraces_short', 5),
            (null, 'armour_leather_cuirass', 1, 'armour_vambraces_short', 7),
          ])
            _armoured(top, a, aw, wear: {PartSlot.wrists: (v, vw)}),
        ],
        'head' => [
          for (final (a, aw, hw) in const [
            ('armour_breastplate_pauldrons', 0, 0),
            ('armour_breastplate', 2, 2),
            ('armour_leather_cuirass', 1, 1),
            ('armour_breastplate_pauldrons', 4, 4),
          ])
            _armoured(
              null,
              a,
              aw,
              wear: {PartSlot.head: ('armour_sallet', hw)},
            ),
        ],
        'legs' => [
          for (final (b, bw, top, a, aw, g) in const [
            ('armour_tassets', 0, null, 'armour_breastplate', 0, 0),
            (
              'armour_tassets_mail',
              3,
              null,
              'armour_breastplate_pauldrons',
              4,
              4,
            ),
            ('armour_tassets_leather', 1, null, 'armour_leather_cuirass', 0, 3),
            (null, 0, 'tee_long_pocket', 'armour_breastplate', 1, 1),
          ])
            _armoured(
              top,
              a,
              aw,
              bottom: b,
              bottomWay: bw,
              socks: 'armour_greaves',
              socksWay: g,
            ),
        ],
        'glass' => [
          for (final (top, a, aw, b, bw, glass) in const [
            (
              'tee_long_pocket',
              'armour_breastplate_glass',
              0,
              'armour_tassets',
              0,
              'glass.clear',
            ),
            (
              'hoodie_two_tone',
              'armour_breastplate_pauldrons_glass',
              1,
              'armour_tassets_mail',
              3,
              'glass.cobalt',
            ),
            (
              'shirt_chambray_button',
              'armour_half_plate_glass',
              2,
              'armour_tassets',
              3,
              'glass.emerald',
            ),
            (
              null,
              'armour_breastplate_pauldrons_glass',
              3,
              'armour_tassets',
              5,
              'glass.ruby',
            ),
          ])
            _armoured(
              top,
              a,
              aw,
              bottom: b,
              bottomWay: bw,
              wear: {PartSlot.head: ('armour_sallet', 0)},
              glass: glass,
            ),
        ],
        _ => [
          _armoured('tee_long_pocket', 'armour_breastplate', 0),
          _armoured(null, 'armour_breastplate', 4),
          _armoured('hoodie_two_tone', 'armour_breastplate_pauldrons', 2),
          _armoured(null, 'armour_breastplate_pauldrons', 6),
          _armoured('shirt_chambray_button', 'armour_leather_cuirass', 0),
          _armoured(null, 'armour_leather_cuirass', 1),
          _armoured(null, 'armour_half_plate', 5),
          _armoured(null, 'armour_half_plate', 1),
        ],
      };
      final views = [
        ('front', 0.45),
        if (_set == 'head') ('side', math.pi / 2),
        ('back', math.pi + 0.45),
      ];
      final rows = <(String, List<ui.Image>)>[];
      for (final o in outfits) {
        final pics = {for (final (v, _) in views) v: <ui.Image>[]};
        for (final (name, body, p, tw) in _bases) {
          final d = o.copyWith(body: body, proportions: p, tweaks: tw);
          final problems = d.validate();
          if (problems.isNotEmpty) {
            // ignore: avoid_print
            print('${o.name} on $name: ${problems.join('; ')}');
          }
          final spec = d.toSpec();
          final c = await instantiateFacet(
            FacetModel.build(spec, FacetLook.ps1),
          );
          c.restPose();
          relaxArms(c);
          final h = spec.height;
          for (final (v, yaw) in views) {
            final scene = Scene(sky: _bg, fogNear: 50, fogFar: 90)
              ..root.add(c.root);
            pics[v]!.add(
              await r.renderImage(
                scene,
                switch (_set) {
                  'bottoms' => _cam(h * 0.44, h * 0.66, yaw),
                  'legs' => _cam(h * 0.27, h * 0.6, yaw),
                  'glass' => _cam(h * 0.62, h * 0.82, yaw),
                  'head' => _cam(
                    spec.chinY + spec.head.height * 0.7,
                    spec.head.height * 2.4,
                    yaw,
                  ),
                  _ => _cam(h * 0.68, h * 0.62, yaw),
                },
                FacetLook.ps1.render,
                width: _pw,
                height: _ph,
              ),
            );
            scene.root.children.remove(c.root);
          }
          c.dispose();
        }
        for (final (v, _) in views) {
          rows.add(('${o.name}, $v', pics[v]!));
        }
      }
      final w = _rowLabel + _bases.length * (_pw + _gap) + _gap;
      final hh = _top + rows.length * (_ph + _gap) + _gap;
      final rec = ui.PictureRecorder();
      final canvas = ui.Canvas(rec)
        ..drawRect(
          ui.Rect.fromLTWH(0, 0, w.toDouble(), hh.toDouble()),
          ui.Paint()..color = const ui.Color(0xFF1C1F24),
        );
      _label(canvas, 'Armour: $_set, in the creator', 10, 8, w - 20);
      for (final (k, (name, _, _, _)) in _bases.indexed) {
        _label(
          canvas,
          name,
          (_rowLabel + k * (_pw + _gap)).toDouble(),
          34,
          _pw.toDouble(),
        );
      }
      for (final (i, (name, imgs)) in rows.indexed) {
        final y = (_top + i * (_ph + _gap)).toDouble();
        _label(canvas, name, 8, y + 8, _rowLabel - 14);
        for (final (k, img) in imgs.indexed) {
          canvas.drawImage(
            img,
            ui.Offset((_rowLabel + k * (_pw + _gap)).toDouble(), y),
            ui.Paint(),
          );
          img.dispose();
        }
      }
      final pic = rec.endRecording();
      final img = await pic.toImage(w, hh);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory(_out).createSync(recursive: true);
      File('$_out/armour_$_set.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
      // ignore: avoid_print
      print('wrote $_out/armour_$_set.png');
      img.dispose();
      pic.dispose();
    });
  });
}
