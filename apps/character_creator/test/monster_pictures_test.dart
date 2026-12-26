// A monster's pictures and icons (EXPORTS.md, "A monster's pictures"): the
// files its export writes beside the .glb, for every kind in both looks,
// and their framing at the ends of every slider.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_creator/src/monsters/monster_pictures.dart';
import 'package:character_creator/src/monsters/monster_render.dart';
import 'package:character_kit/facet.dart' show FacetLook, glbJson;
import 'package:engine3d/engine3d.dart' show Node;
import 'package:flutter_test/flutter_test.dart';
import 'package:monster_kit/monster_kit.dart';

/// How solid each pixel is (0 to 255), row by row.
Future<(int, int, Uint8List)> _alpha(Uint8List png) async {
  final img = (await (await ui.instantiateImageCodec(
    png,
  )).getNextFrame()).image;
  final px = (await img.toByteData())!.buffer.asUint8List();
  return (
    img.width,
    img.height,
    Uint8List.fromList([for (var i = 3; i < px.length; i += 4) px[i]]),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final type in MonsterKit.types.values) {
    test('${type.id}: its picture and icons in both looks', () async {
      for (final d in [type.presets.first, type.presets.last]) {
        final files = await monsterPictures(
          d,
          build: (d, look) async => buildMonsterModel(d, look),
        );
        expect(files.keys, [
          '.picture_ps1.png',
          '.icon_ps1.png',
          '.icon32_ps1.png',
          '.picture_clean.png',
          '.icon_clean.png',
          '.icon32_clean.png',
        ]);
        for (final p in monsterPictureList()) {
          final what = '${type.id} ${d.name} ${p['suffix']}';
          final (w, h, a) = await _alpha(files[p['suffix']]!);
          expect((w, h), (p['size'], p['size']), reason: what);
          expect(a[0], 0, reason: '$what: the ground is clear');
          expect(a[w - 1], 0, reason: '$what: the ground is clear');
          final solid = a.fold(0, (s, v) => s + v) / 255 / (w * h);
          // (An icon more than a picture: it has to read small.)
          expect(
            solid,
            inInclusiveRange(p['kind'] == 'picture' ? 0.12 : 0.25, 0.9),
            reason: '$what: something is in it',
          );
          if (p['kind'] == 'picture') {
            for (var i = 0; i < w; i++) {
              expect(a[i], 0, reason: '$what: clear of the top');
              expect(a[i * w], 0, reason: '$what: clear of the left');
              expect(a[i * w + w - 1], 0, reason: '$what: clear of the right');
            }
          }
        }
        // The two looks are two pictures.
        expect(files['.icon_ps1.png'], isNot(files['.icon_clean.png']));
      }
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('${type.id}: its .glb names its pictures', () {
      final json = glbJson(
        monsterGlbJob((type.start.toJson(), FacetLook.ps1.index)),
      )!;
      final list = ((json['extras']! as Map)['pictures']! as List).cast<Map>();
      expect(list, monsterPictureList());
      expect(
        [for (final p in list) '${p['kind']} ${p['look']} ${p['size']}'],
        [
          'picture ps1 256',
          'icon ps1 128',
          'icon32 ps1 32',
          'picture clean 256',
          'icon clean 128',
          'icon32 clean 32',
        ],
      );
    });

    test('${type.id}: framed right at the ends of every slider', () async {
      MonsterDesign ends(double Function(MonsterSlider s) at) {
        var d = type.start;
        for (final s in type.sliders) {
          d = s.setIn(d, at(s));
        }
        return d;
      }

      final designs = {
        'all small': ends((s) => s.min),
        'all big': ends((s) => s.max),
        for (final s in type.sliders) ...{
          '${s.id} min': s.setIn(type.start, s.min),
          '${s.id} max': s.setIn(type.start, s.max),
        },
        for (var i = 1; i <= 6; i++)
          'mix $i': MonsterKit.shuffle(type.start, null, i * 17),
      };
      for (final e in designs.entries) {
        final d = MonsterKit.repair(e.value);
        for (final kind in const ['picture', 'icon']) {
          final what = '${type.id} ${e.key} $kind';
          final shown = monsterPictured(d, kind);
          final model = buildMonsterModel(shown, FacetLook.ps1);
          final m = await instantiateMonster(model);
          final stand = Node(children: [m.root]);
          addTearDown(m.dispose);
          final views = monsterViews(shown, kind);
          final cam = frameMonster(m, stand, views);
          // An icon: its middle whole. A picture: nothing over its top or
          // sides that shows above its bottom edge.
          final core = views.last.core;
          final t = math.tan(cam.fov / 2 * math.pi / 180);
          for (final (piece, corners) in monsterCorners(m, stand)) {
            if (core != null && !core.contains(piece.name)) continue;
            for (final c in corners) {
              final z = cam.position.z - c.z;
              final x = (c.x - cam.position.x) / (t * z);
              final y = (c.y - cam.position.y) / (t * z);
              expect(z, greaterThan(0), reason: what);
              if (core == null && y < -1) continue;
              expect(x.abs(), lessThan(1), reason: '$what ${piece.name}');
              expect(y, lessThan(1), reason: '$what ${piece.name}');
              if (core != null) {
                expect(y, greaterThan(-1), reason: '$what ${piece.name}');
              }
            }
          }
          if (kind == 'icon') {
            final img = await monsterImage(model, kind, size: 128);
            final px = (await img.toByteData(
              format: ui.ImageByteFormat.rawStraightRgba,
            ))!.buffer.asUint8List();
            img.dispose();
            final small = shrinkPicture(px, 128, 32);
            final solid =
                small.fold(0, (s, v) => s + (v >>> 24)) / 255 / small.length;
            expect(solid, greaterThan(0.24), reason: '$what at 32 pixels');
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  }

  test('the 32-pixel icon keeps its colour at the edge', () {
    // Half solid red, half clear (black under it): red still, half solid.
    final px = Uint8List(4 * 4 * 4);
    for (var y = 0; y < 4; y++) {
      for (var x = 0; x < 2; x++) {
        px[(y * 4 + x) * 4] = 200;
        px[(y * 4 + x) * 4 + 3] = 255;
      }
    }
    expect(shrinkPicture(px, 4, 1).single, 0x80C80000);
  });
}
