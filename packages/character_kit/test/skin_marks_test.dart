// Skin marks on the non-anime figures: kept in the design, laid on the
// skin of both bodies whatever their sliders, seen on every skin, and in
// the exported file (its picture, one side alone, and its extras).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

typedef _Glb = ({Map<String, Object?> json, Uint8List bin});

_Glb _read(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  final n = d.getUint32(12, Endian.little);
  return (
    json: jsonDecode(
      utf8.decode(glb.sublist(20, 20 + n)),
    ) as Map<String, Object?>,
    bin: glb.sublist(28 + n),
  );
}

Uint8List _view(_Glb g, int view) {
  final v = (g.json['bufferViews']! as List)[view] as Map;
  final at = (v['byteOffset'] as int?) ?? 0;
  return g.bin.sublist(at, at + (v['byteLength'] as int));
}

img.Image _body(_Glb g) {
  final i = (g.json['images']! as List).cast<Map>().firstWhere(
    (i) => i['name'] == 'body',
  );
  return img.decodePng(_view(g, i['bufferView'] as int))!;
}

Map _extras(_Glb g) {
  final own = g.json['extras'];
  if (own is Map && own.containsKey('design')) return own;
  return (g.json['asset']! as Map)['extras']! as Map;
}

SkinMark _m(SkinMarkKind k, String area) => SkinMark(k, SkinMarkArea.of(area)!);

SkinMarkPlaces _on(RealisticDesign d) =>
    SkinMarkPlaces.of(d, RealisticBody.build(d).ps2!)!;

double _len(V3 a, V3 b) => math.sqrt(
  math.pow(a.$1 - b.$1, 2) +
      math.pow(a.$2 - b.$2, 2) +
      math.pow(a.$3 - b.$3, 2),
);

void main() {
  test('the sheet holds 16 marks, clear round them', () {
    expect(SkinMarkKind.values, hasLength(16));
    for (final k in SkinMarkKind.values) {
      final t = SkinMarkArt.sheet.tile(k);
      var solid = 0, edge = 0;
      for (var i = 0; i < 64 * 64; i++) {
        if (t[i * 4 + 3] > 60) solid++;
        final x = i % 64, y = i ~/ 64;
        if ((x == 0 || y == 0 || x == 63 || y == 63) && t[i * 4 + 3] > 40) {
          edge++;
        }
      }
      expect(solid, greaterThan(15), reason: k.name);
      expect(edge, 0, reason: '${k.name} is cut off at its cell');
    }
  });

  test('kept in the design; one of a later version is left out', () {
    final d = RealisticDesign.dressed().copyWith(
      skinMarks: [
        SkinMark(
          SkinMarkKind.wineStain,
          SkinMarkArea.of('forearmR')!,
          x: 0.4,
          y: -0.25,
          size: 1.5,
          turn: -60,
          mirror: true,
          heaviness: 0.8,
        ),
        _m(SkinMarkKind.moles, 'chin'),
      ],
    );
    final j = jsonDecode(jsonEncode(d.toJson())) as Map<String, Object?>;
    expect(RealisticDesign.fromJson(j).skinMarks, d.skinMarks);
    (j['skinMarks']! as List).insert(0, {'mark': 'tail', 'area': 'chin'});
    (j['skinMarks']! as List).add('nonsense');
    expect(RealisticDesign.fromJson(j).skinMarks, d.skinMarks);
    expect(
      RealisticDesign.dressed().toJson().containsKey('skinMarks'),
      isFalse,
      reason: 'nobody has one to begin with',
    );
    expect(
      SkinMarkArea.all.map((a) => a.id).toSet(),
      hasLength(SkinMarkArea.all.length),
    );
  });

  test('every mark is seen on every skin; pigment loss is lighter', () {
    for (final sex in RealisticSex.values) {
      for (var tone = 0; tone < RFaceArt.tones; tone++) {
        final skin = RFacePainter.of(RFaceLook(head: 0, tone: tone), sex).skin;
        for (final k in SkinMarkKind.values) {
          expect(
            markContrast(k.on(skin), skin),
            greaterThanOrEqualTo(SkinMarkKind.least * 0.95),
            reason: '${k.name} on skin $tone $skin',
          );
        }
        double l((double, double, double) c) => c.$1 + c.$2 + c.$3;
        expect(l(SkinMarkKind.pigmentLoss.on(skin)), greaterThan(l(skin)));
        expect(l(SkinMarkKind.moles.on(skin)), lessThan(l(skin)));
      }
    }
  });

  // The regular one, a slim one and a heavy one.
  final figures = <(Proportions, BodyTweaks)>[
    (const Proportions(), const BodyTweaks()),
    (Proportions.fromJson(const {'build': 0.9}), const BodyTweaks()),
    (
      Proportions.fromJson(const {'build': 1.1}),
      const BodyTweaks().withValue('belly', 0.6),
    ),
  ];

  for (final sex in RealisticSex.values) {
    test('${sex.name}: in its own area on every figure, as big on '
        'its skin as it says', () {
      final shares = <String, List<double>>{};
      for (final (i, (p, t)) in figures.indexed) {
        final d = RealisticDesign.dressed(sex: sex).copyWith(
          face: RFaceLook(head: i * 9),
          proportions: p,
          tweaks: t,
          skinMarks: [
            for (final a in SkinMarkArea.all) SkinMark(SkinMarkKind.rash, a),
          ],
        );
        final low = RealisticBody.build(d).ps2!;
        final on = SkinMarkPlaces.of(d, low)!;
        expect(on.marks, hasLength(SkinMarkArea.all.length));
        final by = {for (final m in on.marks) m.mark.area.id: m};
        for (final m in on.marks) {
          final id = m.mark.area.id;
          // On the skin itself.
          final near = on.at.map((c) => _len(c, m.at)).reduce(math.min);
          expect(near, lessThan(0.09 * d.spec.height / 1.7), reason: id);
          // Its right, its up and the way out are square to each other.
          double dot(V3 a, V3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
          expect(dot(m.right, m.up).abs(), lessThan(1e-6), reason: id);
          expect(dot(m.right, m.out).abs(), lessThan(1e-6), reason: id);
          expect(dot(m.up, m.up), closeTo(1, 1e-6), reason: id);
          // Left is the left, and the right one its mirror.
          if (id.endsWith('L') &&
              by['${id.substring(0, id.length - 1)}R'] != null) {
            final r = by['${id.substring(0, id.length - 1)}R']!;
            expect(m.at.$1, greaterThan(0.01), reason: id);
            expect(
              _len(m.at, (-r.at.$1, r.at.$2, r.at.$3)),
              lessThan(0.02),
              reason: id,
            );
          }
        }
        // As much skin under it as its picture covers, however the body is
        // drawn out there: the same share of its square on every figure.
        const wide = SkinMarkKind.wineStain;
        for (final id in ['cheekL', 'belly', 'upperBackR', 'thighL']) {
          final one = _on(d.copyWith(skinMarks: [_m(wide, id)]));
          final m = one.marks.single;
          var area = 0.0;
          for (final sh in low.sheets) {
            if (!const {'trunk', 'leg', 'head'}.contains(sh.name)) continue;
            final t = low.triangles(sh, one.at);
            for (var i = 0; i < t.length; i += 3) {
              final [a, b, c] = [
                for (var k = 0; k < 3; k++) one.at[sh.ids[t[i + k]]],
              ];
              if (_len(a, m.at) > 0.4) continue;
              V3 to(V3 p) => (p.$1 - a.$1, p.$2 - a.$2, p.$3 - a.$3);
              final u = to(b), v = to(c);
              final n = (
                u.$2 * v.$3 - u.$3 * v.$2,
                u.$3 * v.$1 - u.$1 * v.$3,
                u.$1 * v.$2 - u.$2 * v.$1,
              );
              final l = _len(n, (0, 0, 0));
              if (l < 1e-12) continue;
              const cut = 24;
              for (var x = 0; x < cut; x++) {
                for (var y = 0; y < cut - x; y++) {
                  final p = (x + 1 / 3) / cut, q = (y + 1 / 3) / cut;
                  final on = one.on(
                    (
                      a.$1 + u.$1 * p + v.$1 * q,
                      a.$2 + u.$2 * p + v.$2 * q,
                      a.$3 + u.$3 * p + v.$3 * q,
                    ),
                    (n.$1 / l, n.$2 / l, n.$3 / l),
                    (0.8, 0.6, 0.5),
                  );
                  if (on != null) area += l / cut / cut;
                }
              }
            }
          }
          final share = area / m.across / m.across;
          (shares[id] ??= []).add(share);
        }
        // From the top down, and front and back.
        double y(String id) => by[id]!.at.$2;
        expect(y('forehead'), greaterThan(y('nose')));
        expect(y('nose'), greaterThan(y('chin')));
        expect(y('chin'), greaterThan(y('neck')));
        expect(y('neck'), greaterThan(y('chestL')));
        expect(y('chestL'), greaterThan(y('belly')));
        expect(y('belly'), greaterThan(y('thighL')));
        expect(y('kneeL'), greaterThan(y('shinL')));
        for (final id in [
          'forehead',
          'nose',
          'neck',
          'chestL',
          'belly',
          'shinR',
        ]) {
          expect(by[id]!.out.$3, greaterThan(0.3), reason: id);
        }
        for (final id in ['neckBack', 'upperBackL', 'lowerBack', 'calfR']) {
          expect(by[id]!.out.$3, lessThan(-0.3), reason: id);
        }
      }
      final own = SkinMarkArt.sheet.tile(SkinMarkKind.wineStain);
      var solid = 0;
      for (var i = 3; i < own.length; i += 4) {
        if (own[i] > 0) solid++;
      }
      final drawn = solid / 4096;
      for (final e in shares.entries) {
        for (final s in e.value) {
          expect(
            s / drawn,
            inInclusiveRange(0.75, 1.3),
            reason: '${e.key} on each figure: ${e.value}, drawn $drawn',
          );
        }
      }
    });
  }

  test('every mark shows in the finished picture, on a light and a very '
      'dark skin', () {
    for (final tone in const [0, 25]) {
      final d = RealisticDesign.dressed(sex: RealisticSex.female)
          .copyWith(face: RFaceLook(head: 0, tone: tone));
      final low = RealisticBody.build(d).ps2!;
      final plain = Ps2Picture.of(low, d.face).rgba;
      for (final k in SkinMarkKind.values) {
        final on = _on(d.copyWith(skinMarks: [_m(k, 'cheekL')]));
        final p = Ps2Picture.of(low, d.face, marks: on).rgba;
        var seen = 0;
        for (var i = 0; i < p.length; i += 4) {
          final far = [
            for (var c = 0; c < 3; c++) (p[i + c] - plain[i + c]).abs(),
          ].reduce(math.max);
          // (A dark skin's own steps are smaller.)
          if (far > (tone == 0 ? 20 : 12)) seen++;
        }
        expect(seen, greaterThan(12), reason: '${k.name} on skin $tone');
      }
    }
  });

  test('each mark has its own heaviness: as painted in the middle, soft at '
      'every one, and the faintest still seen on dark skin', () {
    final area = SkinMarkArea.of('cheekL')!;
    SkinMark at(double h, [SkinMarkKind k = SkinMarkKind.wineStain]) =>
        SkinMark(k, area, heaviness: h);
    const skin = (0.8, 0.6, 0.5);
    for (var a = 0.0; a <= 1; a += 0.05) {
      expect(at(0.5).cover(a), closeTo(a, 1e-9), reason: 'as painted');
      for (var h = 0.0; h < 0.95; h += 0.1) {
        expect(
          at(h + 0.1).cover(a),
          greaterThanOrEqualTo(at(h).cover(a) - 1e-9),
        );
      }
      // (Never a jump: a soft edge is at most a little over twice as
      // steep at the heaviest.)
      for (final h in [0.0, 0.5, 1.0]) {
        final up = at(h).cover(math.min(1, a + 0.05)) - at(h).cover(a);
        expect(up, inInclusiveRange(-1e-9, 0.05 * 2.3), reason: '$h at $a');
      }
      expect(at(1).cover(a), inInclusiveRange(0, 1));
    }
    expect(at(0.5).colour(skin), SkinMarkKind.wineStain.on(skin));

    for (final tone in const [0, 25]) {
      final d = RealisticDesign.dressed(sex: RealisticSex.female)
          .copyWith(face: RFaceLook(head: 0, tone: tone));
      final low = RealisticBody.build(d).ps2!;
      final plain = Ps2Picture.of(low, d.face).rgba;
      for (final k in SkinMarkKind.values) {
        final sum = <int>[];
        for (final h in const [0.0, 0.5, 1.0]) {
          final p = Ps2Picture.of(
            low,
            d.face,
            marks: _on(d.copyWith(skinMarks: [at(h, k)])),
          ).rgba;
          var all = 0, seen = 0;
          for (var i = 0; i < p.length; i += 4) {
            var far = 0;
            for (var c = 0; c < 3; c++) {
              far = math.max(far, (p[i + c] - plain[i + c]).abs());
            }
            all += far;
            if (far > 6) seen++;
          }
          sum.add(all);
          expect(seen, greaterThan(12), reason: '${k.name} at $h on $tone');
        }
        expect(sum[1], greaterThan(sum[0] * 1.3), reason: '${k.name} $sum');
        expect(sum[2], greaterThan(sum[1] * 1.12), reason: '${k.name} $sum');
      }
    }

    // Two of a kind on one character, each its own, in the file.
    final d = RealisticDesign.dressed().copyWith(
      skinMarks: [
        at(0.2),
        SkinMark(
          SkinMarkKind.wineStain,
          SkinMarkArea.of('cheekR')!,
          heaviness: 0.9,
        ),
      ],
    );
    final x = _extras(
      _read(exportRealisticBody(d, picture: 256, faces: false).glb),
    );
    expect((x['skinMarks'] as List).map((m) => (m as Map)['heaviness']), [
      0.2,
      0.9,
    ]);
    expect(
      RealisticDesign.fromJson((x['design'] as Map).cast<String, Object?>())
          .skinMarks,
      d.skinMarks,
    );
  });

  test('no marks: the file is as it was; with: in its picture and extras, '
      'an arm\'s on that arm alone', () {
    for (final sex in RealisticSex.values) {
      final d = RealisticDesign.dressed(sex: sex);
      Uint8List file(List<SkinMark> marks, {bool top = true}) =>
          exportRealisticBody(
            d.copyWith(
              skinMarks: marks,
              clothes: {if (!top) 'top': LowWear.bare},
            ),
            picture: 256,
            faces: false,
          ).glb;
      final plain = _read(file(const []));
      final bare = _body(_read(file(const [], top: false)));
      expect(_body(plain).width, 256);
      expect(_extras(plain).containsKey('skinMarks'), isFalse);

      // Under the clothes: not on them.
      final under = _body(_read(file([_m(SkinMarkKind.wineStain, 'belly')])));
      final own = _body(plain);
      var most = 0;
      for (var y = 0; y < 256; y++) {
        for (var x = 0; x < 256; x++) {
          most = math.max(
            most,
            (under.getPixel(x, y).r - own.getPixel(x, y).r).abs().round(),
          );
        }
      }
      if (sex == RealisticSex.male) expect(most, 0, reason: 'on its clothes');

      final marks = [
        _m(SkinMarkKind.wineStain, 'upperArmR'),
        _m(SkinMarkKind.wineStain, 'cheekL'),
      ];
      final glb = _read(file(marks, top: false));
      final pic = _body(glb);
      // (Both sides beside each other: only the right half's arm has it.)
      expect((pic.width, pic.height), (512, 256));
      final a = PAtlas.arm;
      int changed(int from) {
        var n = 0;
        for (var y = a.y ~/ 2; y < (a.y + a.h) ~/ 2; y++) {
          for (var x = a.x ~/ 2; x < (a.x + a.w) ~/ 2; x++) {
            final p = pic.getPixel(from + x, y), q = bare.getPixel(x, y);
            if ((p.r - q.r).abs() + (p.g - q.g).abs() + (p.b - q.b).abs() >
                24) {
              n++;
            }
          }
        }
        return n;
      }

      expect(changed(0), 0, reason: 'the left arm has none');
      expect(changed(256), greaterThan(60), reason: 'the right arm has it');

      final x = _extras(glb);
      expect((x['texture'] as Map)['size'], [512, 256]);
      expect((x['texture'] as Map)['rightSide'], 256);
      final list = (x['skinMarks'] as List).cast<Map>();
      expect(list.map((m) => m['mark']), ['wineStain', 'wineStain']);
      expect(list.first['joint'], 'upperArmR');
      expect((list.first['at'] as List).first, lessThan(-0.1));
      expect(list.last['joint'], 'head');
      expect(
        RealisticDesign.fromJson((x['design'] as Map).cast<String, Object?>())
            .skinMarks,
        marks,
      );

      // Every corner of the skin is on its own side's half.
      final img0 = (glb.json['images']! as List).indexWhere(
        (i) => (i as Map)['name'] == 'body',
      );
      final acc = (glb.json['accessors']! as List).cast<Map>();
      var left = 0, right = 0;
      for (final mesh in (glb.json['meshes']! as List).cast<Map>()) {
        for (final prim in (mesh['primitives'] as List).cast<Map>()) {
          final mat =
              (glb.json['materials']! as List)[prim['material'] as int] as Map;
          final tex =
              ((mat['pbrMetallicRoughness'] as Map?)?['baseColorTexture']
                  as Map?)?['index'];
          if (tex == null) continue;
          final src =
              ((glb.json['textures']! as List)[tex as int] as Map)['source'];
          if (src != img0) continue;
          final at = (prim['attributes'] as Map);
          final uvA = acc[at['TEXCOORD_0'] as int];
          if (uvA['componentType'] != 5126) continue;
          final uv = _view(glb, uvA['bufferView'] as int);
          final d = ByteData.sublistView(uv, (uvA['byteOffset'] as int?) ?? 0);
          for (var i = 0; i < (uvA['count'] as int); i++) {
            final u = d.getFloat32(i * 8, Endian.little);
            expect(u, inInclusiveRange(0, 1));
            u < 0.5 ? left++ : right++;
          }
        }
      }
      expect(left, greaterThan(right));
      expect(right, greaterThan(50));
    }
  });

  test('a mark on the face is on its moving faces too', () {
    final d = RealisticDesign.dressed(sex: RealisticSex.female);
    final marked = d.copyWith(
      skinMarks: [_m(SkinMarkKind.wineStain, 'cheekL')],
    );
    final a = Ps2FacePictures.of(RealisticBody.build(d).ps2!, d.face);
    final b = Ps2FacePictures.of(
      RealisticBody.build(marked).ps2!,
      d.face,
      marks: _on(marked),
    );
    final face = RFacePainter.of(d.face, d.sex);
    for (final open in [
      RFaceParts.rest,
      const RFaceParts(eyeR: 3, eyeL: 3, blush: 1),
    ]) {
      final f = face.picture(open), p = a.picture(f), q = b.picture(f);
      var n = 0;
      for (var i = 0; i < p.length; i++) {
        if ((p[i] - q[i]).abs() > 16) n++;
      }
      expect(n, greaterThan(100));
    }
  });
}
