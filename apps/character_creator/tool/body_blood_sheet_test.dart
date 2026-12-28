// Blood on characters, read back from their exported files, and the
// prints their shoes leave.
//
//   flutter test tool/body_blood_sheet_test.dart --dart-define=OUT=/dir
//       (--dart-define=WHAT=levels | places | prints
//        --dart-define=COLOUR=red --dart-define=DRIED=true)
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/blood_layer.dart';
import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:character_kit/src/facet/wardrobe/pixel_font.dart'
    show pixelLine;
import 'package:engine3d/engine3d.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vfx_kit/vfx_kit.dart'
    show bloodColour, bodyDamages, renderSpatter;

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _what = String.fromEnvironment('WHAT', defaultValue: 'levels');
const _colour = String.fromEnvironment('COLOUR', defaultValue: 'red');
const _dried = bool.fromEnvironment('DRIED');

Uint8List _file(Object who, String look, [double opacity = 1]) {
  final worn = BloodWear(
    look,
    colour: _colour,
    dried: _dried,
    opacity: opacity,
  );
  if (who is RealisticDesign) {
    return bloodyGlb(
      exportRealisticBody(who, faces: false, picture: 512).glb,
      worn: worn,
    );
  }
  final d = who as CharacterDesign;
  return bloodyGlb(
    exportFacetGlb(FacetModel.build(d.toSpec()), design: d.toJson()),
    worn: worn,
  );
}

Future<ui.Image> _shot(
  Uint8List glb,
  double turn,
  int w,
  int h,
  bool face,
) async {
  final m = await loadGltfModel(glb);
  final scene = Scene(sky: 0xFF8E9298, fogNear: 200, fogFar: 400);
  scene.root.add(m.node);
  var top = 1.0;
  m.node.visit(Matrix4.identity(), (n, _) {
    final p = n.mesh?.positions;
    if (p == null) return;
    for (var i = 1; i < p.length; i += 3) {
      top = math.max(top, p[i]);
    }
  });
  final span = face ? top * 0.42 : top * 1.1;
  final y = face ? top * 0.82 : top * 0.5;
  final c = Camera(yaw: turn, pitch: -0.05, fov: 24, near: 0.02);
  c.position =
      Vector3(0, y, 0) - c.forward * (span / 2 / math.tan(12 * math.pi / 180));
  return Renderer().renderImage(
    scene,
    c,
    RenderOptions.clean,
    width: w,
    height: h,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('sheet', () async {
    final people = <Object>[
      ...facetBaseDesigns,
      for (final s in RealisticSex.values) RealisticDesign.dressed(sex: s),
    ];
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    void label(String t, double x, double y, [int k = 3]) {
      final (glyphs, _) = pixelLine(pixelText(t));
      for (final (g, at) in glyphs) {
        for (var i = 0; i < g.d.length; i++) {
          if (g.d[i] == 0) continue;
          canvas.drawRect(
            Rect.fromLTWH(
              x + (at + i % g.w) * k,
              y + i ~/ g.w * k,
              0.0 + k,
              0.0 + k,
            ),
            Paint()..color = const Color(0xFFFFE34A),
          );
        }
      }
    }

    var wide = 0.0, high = 0.0;
    canvas.drawColor(const Color(0xFF26262C), BlendMode.src);
    if (_what == 'prints') {
      final soles = <(String, FootSole)>[
        for (final d in facetBaseDesigns)
          for (final p in FacetParts.fitting(PartSlot.shoes, d.body))
            (d.body, facetSole(d.copyWith(shoes: p.id).toSpec())),
        for (final s in RealisticSex.values) ...[
          (
            s.name,
            realisticSole(RealisticBody.build(RealisticDesign.dressed(sex: s))),
          ),
          (s.name, realisticSole(RealisticBody.build(RealisticDesign(sex: s)))),
          for (final a in RAccessory.all.where((a) => a.slot == 'shoes'))
            (
              s.name,
              realisticSole(
                RealisticBody.build(
                  RealisticDesign(sex: s, accessories: {'shoes': a.id}),
                ),
              ),
            ),
        ],
      ];
      final only = const String.fromEnvironment('BODY').split(',').toSet();
      var k = 0;
      for (final (body, sole) in soles) {
        if (only.first.isNotEmpty && !only.contains(body)) continue;
        final pr = printsOf(sole);
        final img = renderSpatter(
          pr.picture,
          bloodColour(_colour),
          dried: _dried,
        );
        final done = await imageFromArgb(
          Uint32List.fromList([
            for (var i = 0; i < img.rgba.length; i += 4)
              img.rgba[i + 3] < 128
                  ? 0xFF8A8A84
                  : 0xFF000000 |
                        img.rgba[i] << 16 |
                        img.rgba[i + 1] << 8 |
                        img.rgba[i + 2],
          ]),
          img.width,
          img.height,
        );
        final x = 10.0 + k % 3 * 620, y = 10.0 + k ~/ 3 * 400;
        canvas.drawImage(done, Offset(x, y + 34), Paint());
        if (k < 3) {
          label('left foot', x + 440, y + 80, 2);
          label('right foot', x + 440, y + 220, 2);
        }
        label(
          '${k + 1}  ${sole.label}  ${(sole.length * 100).toStringAsFixed(0)} cm',
          x,
          y,
        );
        wide = math.max(wide, x + 620);
        high = math.max(high, y + 400);
        k++;
      }
    } else {
      final small = [for (final b in bodyDamages) b.id];
      final looks = _what == 'fade'
          ? [
              for (final l in ['shots', 'wiped_shirt']) ...List.filled(4, l),
            ]
          : _what == 'damage'
          ? small
          : _what == 'levels'
          ? const ['light', 'medium', 'heavy', 'drenched']
          : const [
              'hands', 'face', 'head_wound', 'nose', 'chest', 'belly', //
              'back', 'arms', 'legs', 'feet',
            ];
      const w = 230, h = 420;
      final who = _what == 'levels' ? people : [people[1], people[3]];
      final back = _what == 'levels';
      for (final (r, d) in who.indexed) {
        for (final (c, look) in looks.indexed) {
          final glb = _file(
            d,
            look,
            _what == 'fade' ? bloodFadeSteps[c % 4] : 1,
          );
          for (final (t, turn) in [
            if (look == 'back' || look == 'shot_back')
              math.pi - 0.4
            else if (const {
              'shot_arm', 'specks', 'stab_side', 'knuckles', //
            }.contains(look))
              -0.9
            else if (look == 'head_wound')
              -0.5
            else if (look == 'face')
              0.0
            else if (look == 'cut_arm')
              0.9
            else
              0.35,
            if (back) math.pi + 0.35,
          ].indexed) {
            final face = const {
              'face', 'head_wound', 'nose', 'cut_cheek', //
              'split_lip', 'cough',
            }.contains(look);
            final img = await _shot(glb, turn, w, h, face);
            final x = (c % 11 * (back ? 2 : 1) + t) * (w + 6.0) + 6;
            final y = (r + c ~/ 11 * who.length) * (h + 40.0) + 40;
            canvas.drawImage(img, Offset(x, y), Paint());
            if (t == 0)
              label('${c + 1} ${look.replaceAll('_', ' ')}', x, y - 30);
            wide = math.max(wide, x + w + 6);
            high = math.max(high, y + h + 6);
          }
        }
      }
    }
    final img = await rec.endRecording().toImage(wide.ceil(), high.ceil());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_out/body_blood_$_what.png')
        .writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
