// A garment in a picture painted elsewhere (`LowPanels`), read back from
// the .glb a game loads: the trousers are a piece of their own on the
// picture, front and back the right way round, seams meeting, on both
// bodies and at the sliders' ends; and the design keeps it.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

// Grey cloth on a white ground, moved and scaled as a painter's comes back;
// a red patch on the front's right, a green one on the back's right.
Uint8List _painted() {
  const k = 0.9, ox = 60.0, oy = 40.0;
  final p = img.Image(width: 1500, height: 1000);
  for (var y = 0; y < p.height; y++) {
    for (var x = 0; x < p.width; x++) {
      final tx = (x - ox) / k, ty = (y - oy) / k;
      final back = tx >= LowPanels.width / 2;
      final d = tx - (back ? LowPanels.backX : LowPanels.frontX);
      final cloth =
          ty >= LowPanels.beltY &&
          ty < LowPanels.floorY &&
          d.abs() <= LowPanels.side(ty) &&
          d.abs() >= LowPanels.inside(ty);
      if (!cloth) {
        p.setPixelRgb(x, y, 255, 255, 255);
      } else if (ty > 100 && ty < 170 && d > 60 && d < 160) {
        back ? p.setPixelRgb(x, y, 0, 220, 0) : p.setPixelRgb(x, y, 220, 0, 0);
      } else {
        p.setPixelRgb(x, y, 150, 150, 150);
      }
    }
  }
  return img.encodePng(p);
}

class _Glb {
  _Glb(Uint8List glb) {
    final d = ByteData.sublistView(glb);
    final len = d.getUint32(12, Endian.little);
    json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
    bin = Uint8List.sublistView(glb, 20 + len + 8);
  }
  late final Map json;
  late final Uint8List bin;

  Uint8List _view(int i, [int more = 0]) {
    final v = (json['bufferViews'] as List)[i] as Map;
    final at = (v['byteOffset'] as int? ?? 0) + more;
    return Uint8List.sublistView(bin, at, at + (v['byteLength'] as int) - more);
  }

  List<num> read(int accessor) {
    final a = (json['accessors'] as List)[accessor] as Map;
    final n =
        (a['count'] as int) *
        const {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]!;
    final d = ByteData.sublistView(
      _view(a['bufferView'] as int, a['byteOffset'] as int? ?? 0),
    );
    return [
      for (var i = 0; i < n; i++)
        a['componentType'] == 5126
            ? d.getFloat32(i * 4, Endian.little)
            : d.getUint16(i * 2, Endian.little),
    ];
  }

  Map? node(String name) => (json['nodes'] as List)
      .cast<Map>()
      .where((n) => n['name'] == name)
      .firstOrNull;

  Map piece(String name) =>
      (((json['meshes'] as List)[node(name)!['mesh'] as int]
                      as Map)['primitives']
                  as List)
              .first
          as Map;

  img.Image picture(String name) {
    final m = (json['materials'] as List)[piece(name)['material'] as int];
    final t =
        ((m as Map)['pbrMetallicRoughness'] as Map)['baseColorTexture'] as Map;
    final s = (json['textures'] as List)[t['index'] as int] as Map;
    final i = (json['images'] as List)[s['source'] as int] as Map;
    return img.decodePng(_view(i['bufferView'] as int))!;
  }
}

void main() {
  final packed = LowPanels.pack(_painted())!;

  RealisticDesign design(RealisticSex sex, double v, String id) =>
      RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        tweaks: v == 0
            ? const BodyTweaks()
            : BodyTweaks.fromJson({
                for (final k in const ['belly', 'muscle', 'legWidth']) k: v,
              }),
        shape: RBodyShape(waist: v, seat: v, thighs: v, calves: v),
        clothes: {'top': LowWear.bare, 'bottom': id},
        pictures: {'bottom': packed},
        colors: const {ColorChannel.bottom: 0xFF3050A0},
      );

  test('a picture that is no picture is refused', () {
    expect(LowPanels.pack(Uint8List.fromList([1, 2, 3])), isNull);
    expect(LowPanels.pack(LowPanels.template()), isNotNull);
  });

  test('none of the ground is left in a fitted picture', () {
    final p = LowPanels.fit(img.decodePng(LowPanels.template())!);
    for (final c in p) {
      expect(c.r - c.g, lessThan(3));
    }
  });

  test('every pair takes a picture, in tall boots too', () {
    for (final part in lowParts.where(lowTakesPicture)) {
      for (final shoe in [null, 'low_boot_knee']) {
        final d = design(RealisticSex.female, 0, part.id);
        final b = RealisticBody.build(
          shoe == null ? d : d.copyWith(clothes: {...d.clothes, 'shoes': shoe}),
        );
        expect(b.trousers!.idx.length, greaterThan(300), reason: part.id);
      }
    }
  });

  test('a pair made of a painted cloth exports it, and takes another', () {
    for (final part in lowParts.where((p) => p.picture != null)) {
      for (final sex in RealisticSex.values) {
        final d = design(sex, 0, part.id);
        Uint8List shown(Map<String, String> pictures) {
          final back = RealisticDesign.fromJson(
            jsonDecode(jsonEncode(d.copyWith(pictures: pictures).toJson()))
                as Map<String, dynamic>,
          );
          return _Glb(exportRealisticBody(back, faces: false, picture: 512).glb)
              .picture('wear_${part.id}')
              .toUint8List();
        }

        final own = shown(const {});
        expect(own, shown({'bottom': part.picture!}));
        expect(
          own,
          isNot(shown({'bottom': part.picture == 'cargo' ? 'track' : 'cargo'})),
        );
      }
    }
  });

  test('a shorts picture is found by its hem; white stays white', () {
    final p = img.decodePng(LowPanels.template())!;
    for (final c in p) {
      if (c.y >= 520) {
        c.setRgb(255, 0, 255);
      } else if (c.g > 0) {
        c.y > 480 ? c.setRgb(60, 60, 60) : c.setRgb(170, 170, 170);
        if (c.y > 120 && c.y < 170) c.setRgb(255, 255, 255);
      }
    }
    final d = design(
      RealisticSex.male,
      0,
      'low_shorts_studded',
    ).copyWith(pictures: {'bottom': LowPanels.pack(img.encodePng(p))!});
    final g = _Glb(exportRealisticBody(d, faces: false, picture: 512).glb);
    final made = g.picture('wear_low_shorts_studded');
    img.Pixel at(double x, double y) => made.getPixel(
      (x / LowPanels.width * made.width).floor(),
      (y / LowPanels.height * made.height).floor(),
    );
    // The dark band at the hem, cloth over it, the stripe not dyed.
    expect(at(230, 505).b, lessThan(at(230, 440).b * 0.7));
    final stripe = at(300, 145);
    expect((stripe.r - stripe.b).abs(), lessThan(20));
    expect(at(300, 300).b - at(300, 300).r, greaterThan(40));
  });

  for (final sex in RealisticSex.values) {
    for (final (v, id) in [
      (0.0, 'low_jeans_bootcut'),
      (-1.0, 'low_jeans_bootcut'),
      (1.0, 'low_jeans_bootcut'),
      (0.0, 'low_cargos_strings'),
      (0.0, 'low_jeans_relaxed'),
    ]) {
      test('$id with a picture on the ${sex.name} body, sliders at $v', () {
        final d = design(sex, v, id);
        final g = _Glb(exportRealisticBody(d, faces: false, picture: 512).glb);
        final bare = _Glb(
          exportRealisticBody(
            d.copyWith(pictures: const {'bottom': LowCloths.plain}),
            faces: false,
            picture: 512,
          ).glb,
        );
        expect(bare.node('wear_$id'), isNull);
        final extras = g.node('wear_$id')!['extras'] as Map;
        expect(extras['wear'], id);
        expect(extras['slot'], 'bottom');
        // Nothing of the figure is lost or there twice.
        final faces = g.read(g.piece('wear_$id')['indices'] as int).length;
        expect(faces, greaterThan(300));
        expect(
          g.read(g.piece('body')['indices'] as int).length + faces,
          bare.read(bare.piece('body')['indices'] as int).length,
        );

        final a = g.piece('wear_$id')['attributes'] as Map;
        final pos = g.read(a['POSITION'] as int).cast<double>();
        final uv = g.read(a['TEXCOORD_0'] as int).cast<double>();
        final idx = g.read(g.piece('wear_$id')['indices'] as int).cast<int>();
        for (final x in uv) {
          expect(x, inInclusiveRange(0, 1));
        }
        // Every face as it is painted: none mirrored, none crushed.
        var flipped = 0;
        for (var t = 0; t < idx.length; t += 3) {
          double u(int k) => uv[idx[t + k] * 2] * LowPanels.width;
          double w(int k) => uv[idx[t + k] * 2 + 1] * LowPanels.height;
          final area =
              (u(1) - u(0)) * (w(2) - w(0)) - (u(2) - u(0)) * (w(1) - w(0));
          // (Seen from outside a face runs anticlockwise; down is +v.)
          if (area > 1) flipped++;
        }
        expect(flipped, 0);
        // The seams: each corner on a panel's edge is on the other's too,
        // as far down.
        for (var i = 0; i < pos.length ~/ 3; i++) {
          final y = uv[i * 2 + 1] * LowPanels.height;
          final x = uv[i * 2] * LowPanels.width;
          final back = x > LowPanels.width / 2;
          final mid = back ? LowPanels.backX : LowPanels.frontX;
          if (((x - mid).abs() - LowPanels.side(y)).abs() > 0.5) continue;
          var met = false;
          for (var k = 0; k < pos.length ~/ 3 && !met; k++) {
            if ((uv[k * 2] > 0.5) == back) continue;
            var d2 = 0.0;
            for (var c = 0; c < 3; c++) {
              d2 += math.pow(pos[i * 3 + c] - pos[k * 3 + c], 2);
            }
            met =
                d2 < 1e-10 &&
                ((uv[k * 2 + 1] - uv[i * 2 + 1]) * LowPanels.height).abs() < 1;
          }
          expect(met, isTrue, reason: 'a seam at $x, $y');
        }

        // The picture: the red patch on the front's right as seen from in
        // front (+x), the green on the back's right as seen from behind.
        final p = g.picture('wear_$id');
        img.Pixel at(double x, double y) => p.getPixel(
          (x / LowPanels.width * p.width).floor(),
          (y / LowPanels.height * p.height).floor(),
        );
        final red = at(LowPanels.frontX + 110, 135);
        final green = at(LowPanels.backX + 110, 135);
        expect(red.r, greaterThan(red.g * 3));
        expect(green.g, greaterThan(green.r * 3));
        for (final (mid, front) in [
          (LowPanels.frontX, true),
          (LowPanels.backX, false),
        ]) {
          for (var i = 0; i < pos.length ~/ 3; i++) {
            final x = uv[i * 2] * LowPanels.width - mid;
            final y = uv[i * 2 + 1] * LowPanels.height;
            if (x < 40 || x > 200 || y > LowPanels.forkY) continue;
            expect(pos[i * 3] * (front ? 1 : -1), greaterThan(0));
            expect(pos[i * 3 + 2] * (front ? 1 : -1), greaterThan(-0.06));
          }
        }
        // Grey cloth in the garment's colour.
        final cloth = at(LowPanels.frontX - 110, 135);
        expect(cloth.b / cloth.r, closeTo(0xA0 / 0x30, 0.4));
      });
    }
  }

  for (final sex in RealisticSex.values) {
    test('every skirt takes a picture, ${sex.name}', () {
      // On its template: a red patch on her right of the front's middle, a
      // white stripe at the hem, a dark waistband.
      final p = img.decodePng(LowSkirtStrip.template())!;
      for (final c in p) {
        final x = c.x - LowSkirtStrip.left, y = c.y - LowSkirtStrip.top;
        if (c.g == 0) continue;
        c.setRgb(170, 170, 170);
        if (y < 40) c.setRgb(70, 70, 70);
        if (x > 520 && x < 660 && y > 180 && y < 300) c.setRgb(220, 0, 0);
        if (y > 420 && y < 460) c.setRgb(255, 255, 255);
      }
      final picture = LowSkirtStrip.pack(img.encodePng(p))!;
      for (final part in FacetParts.lowIn(
        PartSlot.bottom,
      ).cast<LowPart>().where((p) => (p.cut as LowBottomCut).skirt != null)) {
        final d = design(
          sex,
          0,
          part.id,
        ).copyWith(pictures: {LowCloths.skirt: picture, 'bottom': packed});
        final glb = exportRealisticBody(d, faces: false, picture: 512).glb;
        expect(realisticGlbDesign(glb)!.pictures, d.pictures);
        final g = _Glb(glb);
        final name = 'wear_${part.id}';
        expect((g.node(name)!['extras'] as Map)['template'], 'skirt');
        final a = g.piece(name)['attributes'] as Map;
        final pos = g.read(a['POSITION'] as int),
            nor = g.read(a['NORMAL'] as int);
        final uv = g.read(a['TEXCOORD_0'] as int);
        final made = g.picture(name);
        // (By where a corner is on the body, not where its picture is.)
        var red = 0, blue = 0;
        for (var i = 0; i < pos.length ~/ 3; i++) {
          final u = uv[i * 2], v = uv[i * 2 + 1] / 0.75;
          if (v > 1) continue;
          // The front's middle is the picture's; her right is left of it.
          if (u > 0.36 && u < 0.45) {
            expect(pos[i * 3], lessThan(0.005), reason: part.id);
            expect(nor[i * 3 + 2], greaterThan(0), reason: part.id);
          }
          final c = made.getPixel(
            (u * made.width).floor().clamp(0, made.width - 1),
            (v * 0.75 * made.height).floor().clamp(0, made.height - 1),
          );
          if (c.r > c.b * 3 && c.r > 90) red++;
          if (c.b > c.r * 1.5) blue++;
        }
        expect(red, greaterThan(0), reason: part.id);
        expect(blue, greaterThan(20), reason: part.id);
        // The stripe stays white, all of it whole.
        final stripe = made.getPixel(
          made.width ~/ 2,
          (440 / LowSkirtStrip.height * 0.75 * made.height).floor(),
        );
        expect((stripe.r - stripe.b).abs(), lessThan(20), reason: part.id);
        expect(stripe.r, greaterThan(170), reason: part.id);
      }
    });
  }

  test('a skirt strip moved and scaled is found, its ends meet', () {
    final p = img.Image(width: 1200, height: 800)
      ..clear(img.ColorRgb8(255, 0, 255));
    for (final c in p) {
      if (c.x < 90 || c.x >= 1100 || c.y < 200 || c.y >= 560) continue;
      final v = 100 + (c.x - 90) * 80 ~/ 1010;
      c.y < 230 ? c.setRgb(30, 30, 30) : c.setRgb(v, v, v);
    }
    final s = LowSkirtStrip.fit(p);
    for (final c in s) {
      expect(c.r - c.g, lessThan(3));
    }
    expect(s.getPixel(700, 20).g, lessThan(50));
    expect(s.getPixel(700, 60).g, greaterThan(90));
    final a = s.getPixel(0, 200).g, b = s.getPixel(s.width - 1, 200).g;
    expect((a - b).abs(), lessThan(4));
  });

  test('a design keeps its picture, in its file and in the .glb', () {
    final d = design(RealisticSex.female, 0, 'low_jeans_bootcut');
    final again = RealisticDesign.fromJson(
      (jsonDecode(jsonEncode(d.toJson())) as Map).cast(),
    );
    expect(again.pictures, d.pictures);
    final glb = exportRealisticBody(d, faces: false, picture: 512).glb;
    expect(realisticGlbDesign(glb)!.pictures, d.pictures);
    // A skirt has its own: trousers' is kept, not worn.
    final skirt = RealisticBody.build(
      d.copyWith(
        clothes: {
          'bottom': FacetParts.lowIn(PartSlot.bottom)
              .firstWhere((p) => p.id.contains('skirt'))
              .id,
        },
      ),
    );
    expect(skirt.trousers, isNull);
    expect(skirt.skirtPicture, isNull);
    expect(skirt.design.pictures, d.pictures);
  });
}
