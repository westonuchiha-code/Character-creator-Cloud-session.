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

import 'shown_bodies.dart';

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

  // What the painted cloths went on first.
  const first = {
    'low_jeans_bootcut': 'jeans_dark',
    'low_jeans_flared': 'jeans_dark',
    'low_jeans_relaxed': 'jeans_mid',
    'low_jeans_worn': 'jeans_light',
    'low_jeans_black': 'jeans_black',
    'low_cargos_twill': 'cargo',
    'low_track_striped': 'track',
    'low_trousers_leather': 'leather',
  };

  test('clothes come in our own cloth, every painted cloth is a choice', () {
    expect(lowParts.where((p) => p.picture != null), isEmpty);
    expect(first.values.toSet(), LowCloths.names.keys.toSet());
    for (final e in first.entries) {
      for (final sex in RealisticSex.values) {
        final d = design(sex, 0, e.key).copyWith(pictures: const {});
        _Glb shown(Map<String, String> pictures) {
          final back = RealisticDesign.fromJson(
            jsonDecode(jsonEncode(d.copyWith(pictures: pictures).toJson()))
                as Map<String, dynamic>,
          );
          return _Glb(
            exportRealisticBody(back, faces: false, picture: 512).glb,
          );
        }

        final name = 'wear_${e.key}';
        expect(shown(const {}).node(name), isNull, reason: e.key);
        final chosen = shown({'bottom': e.value});
        expect(chosen.node(name), isNotNull, reason: e.key);
        expect(
          chosen.picture(name).toUint8List(),
          isNot(
            shown({'bottom': e.value == 'cargo' ? 'track' : 'cargo'})
                .picture(name)
                .toUint8List(),
          ),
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
        // (And in the middle of each triangle: a long one's rows are far
        // apart.)
        final idx = g.read(g.piece(name)['indices'] as int).cast<int>();
        for (var t = 0; t < idx.length; t += 3) {
          var u = 0.0, v = 0.0, x = 0.0;
          for (final i in idx.skip(t).take(3)) {
            u += uv[i * 2] / 3;
            v += uv[i * 2 + 1] / 3;
            x += pos[i * 3] / 3;
          }
          if (v > 0.75) continue;
          final c = made.getPixel(
            (u * made.width).floor().clamp(0, made.width - 1),
            (v * made.height).floor().clamp(0, made.height - 1),
          );
          if (c.r > c.b * 3 && c.r > 90) {
            red++;
            expect(x, lessThan(0.005), reason: part.id);
          }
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

  // The top's template painted: grey, blue on her right half in front, red on
  // the left sleeve in front, a green opening when [open].
  Uint8List top({bool open = false}) {
    final p = img.decodePng(LowTopStrip.template())!;
    for (final c in p) {
      if (!LowTopStrip.isCloth(c)) continue;
      final d = c.x - LowPanels.frontX;
      c.setRgb(150, 150, 150);
      if (c.x < LowPanels.width / 2) {
        if (d > -120 && d < -60) c.setRgb(0, 0, 200);
        if (d > 215) c.setRgb(200, 0, 0);
        if (open && d.abs() < 50) c.setRgb(0, 255, 0);
      }
    }
    return img.encodePng(p);
  }

  for (final sex in RealisticSex.values) {
    test('every top takes a picture, ${sex.name}', () {
      final picture = LowTopStrip.pack(top())!;
      final all = FacetParts.lowIn(PartSlot.top)
          .cast<LowPart>()
          .where(lowTopTakesPicture)
          .toList();
      expect(all.length, greaterThan(50));
      for (final part in all) {
        final d0 = design(sex, 0, 'low_jeans_bootcut');
        final d = onShown(
          d0.copyWith(
            clothes: {...d0.clothes, 'top': part.id},
            pictures: {...d0.pictures, 'top': picture},
          ),
        );
        // As many triangles as painted on the figure: only cut off it.
        final plain = RealisticBody.build(
          d.copyWith(pictures: {'bottom': d.pictures['bottom']!}),
        );
        final body = RealisticBody.build(d);
        final piece = body.topPiece!;
        expect(plain.topPiece, isNull);
        int skin(bool top) => body.ps2!.part(body.spec, top: top).triangles;
        expect(
          skin(false) + piece.triangles,
          skin(true),
          reason: '${part.id}: a hole or a doubled square',
        );
        // The picture's front is in front of it, her right on her right,
        // the sleeves on the arms.
        for (var i = 0; i < piece.count; i++) {
          final x = piece.uv[i * 2] * LowPanels.width;
          final y = piece.uv[i * 2 + 1] * LowPanels.height;
          final back = x > LowPanels.width / 2;
          final m = x - (back ? LowPanels.backX : LowPanels.frontX);
          expect(x, inInclusiveRange(0, LowPanels.width), reason: part.id);
          expect(y, inInclusiveRange(40, 970), reason: part.id);
          if (m.abs() > 40) {
            expect(
              piece.pos[i * 3] * m * (back ? -1 : 1),
              greaterThan(0),
              reason: '${part.id} $x $y',
            );
          }
          if (y > 330 && m.abs() < 100) {
            expect(
              piece.nor[i * 3 + 2] * (back ? -1 : 1),
              greaterThan(0),
              reason: '${part.id} $x $y',
            );
          }
        }
      }
    });
  }

  test(
    'a top in a picture is in the .glb, a jacket open where it is green',
    () {
      for (final (id, open) in [
        ('low_tee_comet', false),
        ('low_hoodie_raglan', false),
        ('low_jacket_varsity', true),
        ('low_jacket_leather', true),
      ]) {
        final d0 = design(RealisticSex.female, 0, 'low_jeans_bootcut');
        final d = d0.copyWith(
          clothes: {...d0.clothes, 'top': id},
          pictures: {'top': LowTopStrip.pack(top(open: open))!},
          colors: {ColorChannel.top: 0xFF30A050},
        );
        final glb = exportRealisticBody(d, faces: false, picture: 512).glb;
        expect(realisticGlbDesign(glb)!.pictures, d.pictures);
        final g = _Glb(glb);
        expect((g.node('wear_$id')!['extras'] as Map)['template'], 'top');
        final made = g.picture('wear_$id');
        img.Pixel at(double x, double y) => made.getPixel(
          (x / LowPanels.width * made.width).floor(),
          (y / LowPanels.height * made.height).floor(),
        );
        final cloth = at(LowPanels.frontX - 150, 600);
        expect(cloth.g, greaterThan(cloth.r * 1.5), reason: id);
        final blue = at(LowPanels.frontX - 90, 600);
        expect(blue.b, greaterThan(100), reason: id);
        expect(blue.g, lessThan(40), reason: id);
        // The gap: what is under it, no green of the picture's and no cloth.
        // (Right to its edges: nor the jacket as it is painted on its own.)
        for (final x in const [-43, 0, 43]) {
          final gap = at(LowPanels.frontX + x, 600);
          if (open) {
            expect(gap.g, lessThan(math.max(gap.r, gap.b) + 12), reason: id);
          } else {
            expect(gap.g, greaterThan(gap.r * 1.5), reason: id);
          }
        }
      }
    },
  );

  for (final sex in RealisticSex.values) {
    test('every pair of shoes takes a picture, ${sex.name}', () {
      final all = FacetParts.lowIn(PartSlot.shoes)
          .cast<LowPart>()
          .where(lowShoeTakesPicture)
          .toList();
      expect(all.length, greaterThan(20));
      for (final part in all) {
        final tall = ((part.cut as LowShoeCut).shape?.shaft ?? 0) > 0.2;
        // Red on the outer side, blue on the inner, grey soles.
        final p = img.decodePng(LowShoeStrip.template(tall: tall))!;
        final ground = LowShoeStrip.plain(tall: tall).ground;
        for (final c in p) {
          if (!LowTopStrip.isCloth(c)) continue;
          c.y > ground - 30
              ? c.setRgb(120, 120, 120)
              : c.x < p.width / 2
              ? c.setRgb(200, 0, 0)
              : c.setRgb(0, 0, 200);
        }
        final d0 = design(sex, 0, 'low_shorts_studded');
        final d = onShown(
          d0.copyWith(
            clothes: {...d0.clothes, 'shoes': part.id},
            pictures: {'shoes': LowShoeStrip.pack(img.encodePng(p))!},
          ),
        );
        final body = RealisticBody.build(d);
        final piece = body.shoePiece!;
        int skin(bool shoes) =>
            body.ps2!.part(body.spec, shoes: shoes).triangles;
        expect(
          skin(false) + piece.triangles,
          skin(true),
          reason: '${part.id}: a hole or a doubled square',
        );
        final glb = exportRealisticBody(d, faces: false, picture: 512).glb;
        expect(realisticGlbDesign(glb)!.pictures, d.pictures);
        final g = _Glb(glb);
        final name = 'wear_${part.id}';
        expect(
          (g.node(name)!['extras'] as Map)['template'],
          tall ? 'boot' : 'shoe',
        );
        // Outer sides red, inner sides blue, on both feet.
        final a = g.piece(name)['attributes'] as Map;
        final nor = g.read(a['NORMAL'] as int);
        final joints = g.read(a['JOINTS_0'] as int);
        final nodes = g.json['nodes'] as List;
        final skin0 = ((g.json['skins'] as List)[0] as Map)['joints'] as List;
        final uv = g.read(a['TEXCOORD_0'] as int);
        final made = g.picture(name);
        var red = 0, blue = 0;
        for (var i = 0; i < nor.length ~/ 3; i++) {
          final u = uv[i * 2] * LowPanels.width;
          final v = uv[i * 2 + 1] * LowPanels.height;
          if (v > ground - 40) continue;
          // (By the foot it moves with: wide shoes come over the middle.)
          final bone = nodes[skin0[joints[i * 4].toInt()] as int] as Map;
          final left = (bone['name'] as String).endsWith('L');
          final outward = nor[i * 3] * (left ? 1 : -1);
          if (outward.abs() < 0.75) continue;
          expect(u < p.width / 2, outward > 0, reason: '${part.id} $u $v');
          final c = made.getPixel(
            (uv[i * 2] * made.width).floor(),
            (uv[i * 2 + 1] * made.height).floor(),
          );
          if (c.r > 90 && c.b < 60) red++;
          if (c.b > 90 && c.r < 60) blue++;
        }
        expect(red, greaterThan(3), reason: part.id);
        expect(blue, greaterThan(3), reason: part.id);
      }
    });
  }

  test('a painted cloth changes no shape', () {
    final own = RealisticDesign(
      sex: RealisticSex.female,
      outfit: ROutfit.of(RealisticSex.female),
    );
    for (final MapEntry(key: id, value: cloth) in first.entries) {
      final d = onShown(own.copyWith(clothes: {'bottom': id}));
      final plain = RealisticBody.build(d);
      expect(plain.trousers, isNull, reason: id);
      final piece = RealisticBody.build(d.copyWith(pictures: {'bottom': cloth}))
          .trousers!;
      final at = plain.ps2!
          .part(plain.spec, shape: d.shape, tweaks: d.tweaks)
          .pos;
      for (var i = 0; i < piece.count; i++) {
        var near = 1.0;
        for (var j = 0; j < at.length; j += 3) {
          near = math.min(
            near,
            (at[j] - piece.pos[i * 3]).abs() +
                (at[j + 1] - piece.pos[i * 3 + 1]).abs() +
                (at[j + 2] - piece.pos[i * 3 + 2]).abs(),
          );
        }
        expect(near, lessThan(1e-5), reason: '$id corner $i');
      }
    }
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
