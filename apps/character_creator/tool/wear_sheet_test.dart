// Pieces worn, on several bodies: a row a piece (or several, joined with
// +), a column a view or a move's frame.
//
//   flutter test tool/wear_sheet_test.dart --dart-define=OUT=/some/dir
//     --dart-define=WEAR=neck:neck_scarf_stars,waist:belt_potions+top:tee_long_pocket
//     [BODIES=slim,kid] [HAIR=bob] [LOOK=ps1] [NAME=wear] [ZOOM=1]
//     [LIFT=0] (how far up the body the middle is, of its height)
//     [SHOTS=stand:0:0,run:0.25:180] (move:share:degrees round it)
//     [WAY=0] (the colourway)
// A row may bring its own body, hair and hair colour before an =:
// lean/afro/FFB03A2E=top:... .
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:character_creator/src/graphics_safety.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

const _out = String.fromEnvironment('OUT', defaultValue: '.');
const _wear = String.fromEnvironment('WEAR');
const _bodies = String.fromEnvironment('BODIES', defaultValue: 'slim');
const _hair = String.fromEnvironment('HAIR');
const _look = String.fromEnvironment('LOOK', defaultValue: 'ps1');
const _name = String.fromEnvironment('NAME', defaultValue: 'wear');
const _zoom = String.fromEnvironment('ZOOM', defaultValue: '1');
const _lift = String.fromEnvironment('LIFT', defaultValue: '0.52');
const _way = int.fromEnvironment('WAY');
const _shots = String.fromEnvironment(
  'SHOTS',
  defaultValue:
      'idle:0:20,idle:0:-90,idle:0:180,run:0.25:30,run:0.5:180,jumpBig:0.5:30',
);
const _w = int.fromEnvironment('W', defaultValue: 260);
const _h = int.fromEnvironment('H', defaultValue: 340);

/// [d] wearing [what] ("slot:id" joined with +, or an outfit's id).
CharacterDesign wearing(CharacterDesign d, String what) {
  for (final o in [...wardrobeOutfits, ...streetJpOutfits, ...wizardOutfits]) {
    if (o.id == what) return o.on(d);
  }
  var out = d;
  for (final w in what.split('+')) {
    final [slot, id, ...way] = w.split(':');
    final n = way.isEmpty ? _way : int.parse(way.first);
    if (slot == 'jacket') {
      final p = FacetParts.find(PartSlot.top, id)!;
      out = out.copyWith(outer: id, outerOpen: true);
      if (p.colorways.isNotEmpty) {
        final way = p.colorways[n % p.colorways.length];
        // (Worn over a top that shows: in colours of its own.)
        out = (p as TopPart).overTop
            ? out.copyWith(
                colors: {
                  ...out.colors,
                  for (final e in way.colors.entries)
                    ColorScope.key(ColorScope.outer, e.key): e.value,
                },
              )
            : out.withColorway(way);
      }
      continue;
    }
    final s = PartSlot.values.byName(slot);
    final p = FacetParts.find(s, id)!;
    out = switch (s) {
      PartSlot.top => out.copyWith(top: id),
      PartSlot.bottom => out.copyWith(bottom: id),
      PartSlot.shoes => out.copyWith(shoes: id),
      PartSlot.socks => out.copyWith(socks: id),
      _ => out.copyWith(accessories: {...out.accessories, s: id}),
    };
    if (p.colorways.isNotEmpty) {
      out = out.withColorway(p.colorways[n % p.colorways.length]);
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('worn', () async {
    final look = FacetLook.values.byName(_look);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    final shots = [for (final s in _shots.split(',')) s.split(':')];
    var row = 0;
    for (final item in _wear.split(',')) {
      final who = item.contains('=') ? item.split('=').first.split('/') : null;
      final what = item.split('=').last;
      for (final body in who == null ? _bodies.split(',') : [who[0]]) {
        var d = facetBaseDesigns.firstWhere(
          (d) => d.body == body,
          orElse: () => junoDesign.copyWith(body: body),
        );
        // (Its clothes' and hair's shades are worked out again from what it
        // is given to wear.)
        d = d.copyWith(
          colors: {
            for (final e in d.colors.entries)
              if (e.key.startsWith('skin') ||
                  !RegExp(r'(Shade|Light)$').hasMatch(e.key))
                e.key: e.value,
          },
        );
        if (_hair.isNotEmpty) d = d.copyWith(hair: _hair);
        if (who != null && who.length > 1) d = d.copyWith(hair: who[1]);
        if (who != null && who.length > 2) {
          d = d.copyWith(
            colors: {...d.colors, 'hair': int.parse(who[2], radix: 16)},
          );
        }
        final spec = wearing(d, what).toSpec();
        final c = await instantiateFacet(FacetModel.build(spec, look));
        final rig = Character(
          'human',
          c.root,
          c.joints,
          c.rest,
          c.hipsY,
          liftRef: FacetCharacter.liftRef,
        );
        final tall = spec.chinY + spec.head.height * 1.5;
        for (final (col, [move, share, yaw]) in shots.indexed) {
          final clip = buildClip(moveById(move)!, rig);
          restPose(rig);
          clip.apply(clip.duration * double.parse(share));
          c.animate(0);
          final span = tall * 1.15 / double.parse(_zoom);
          const fov = 22.0;
          final cam = Camera(
            yaw: double.parse(yaw) * math.pi / 180,
            pitch: -0.12,
            fov: fov,
          );
          // (It goes with the hips, so a jump stays in the picture.)
          var up = 0.0;
          c.root.visit(Matrix4.identity(), (n, w) {
            if (identical(n, c.joints['hips'])) {
              up = w.getTranslation().y - spec.hipsY;
            }
          });
          final at = Vector3(0, tall * double.parse(_lift) + up, 0);
          cam.position =
              at - cam.forward * (span / 2 / math.tan(fov * math.pi / 360));
          final scene = Scene(sky: 0xFFB8C4CC, fogNear: 50, fogFar: 90)
            ..root.add(c.root);
          final r = Renderer();
          final img = await r.renderImage(
            scene,
            cam,
            GraphicsSafety.stage(look),
            width: _w,
            height: _h,
          );
          scene.root.children.remove(c.root);
          r.clearCache();
          canvas.drawImage(
            img,
            ui.Offset(col * _w.toDouble(), row * _h.toDouble()),
            ui.Paint(),
          );
        }
        c.dispose();
        row++;
      }
    }
    final img = await rec.endRecording().toImage(_w * shots.length, _h * row);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$_name.png').writeAsBytesSync(png!.buffer.asUint8List());
  }, timeout: const Timeout(Duration(minutes: 20)));
}
