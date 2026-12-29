// The finer denim (`LowCloths.finer`, a design's choice beside the plain
// paint), read back from the .glb a game loads: the plain one stays what a
// design without the choice has, the finer is paint only (the mesh is the same to the byte), it is in the
// exported picture, it keeps the pair's light and shade and its colour
// whatever colour is chosen, and no other pair's picture changes.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'shown_bodies.dart';

const _fine = 'low_jeans_flared';

class _Glb {
  _Glb(Uint8List glb) {
    final d = ByteData.sublistView(glb);
    final len = d.getUint32(12, Endian.little);
    json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
    bin = Uint8List.sublistView(glb, 20 + len + 8);
  }
  late final Map json;
  late final Uint8List bin;

  Uint8List view(int i) {
    final v = (json['bufferViews'] as List)[i] as Map;
    final at = v['byteOffset'] as int? ?? 0;
    return Uint8List.sublistView(bin, at, at + (v['byteLength'] as int));
  }

  /// The body's picture, as the file has it.
  Uint8List get picture {
    final i = (json['images'] as List).cast<Map>().firstWhere(
      (m) => m['name'] == 'body',
    );
    return view(i['bufferView'] as int);
  }

  /// Every mesh's corners, weights and triangles, one after the other.
  List<int> get mesh => [
    for (final m in (json['meshes'] as List).cast<Map>())
      for (final p in (m['primitives'] as List).cast<Map>())
        for (final a in [...(p['attributes'] as Map).values, p['indices']])
          ...view(
            ((json['accessors'] as List)[a as int] as Map)['bufferView'] as int,
          ),
  ];
}

RealisticDesign _design(
  String bottom,
  String? cloth, {
  RealisticSex sex = RealisticSex.female,
  int? colour,
}) => RealisticDesign.fromJson({
  'kind': 'character',
  'version': 2,
  'model': 'realistic',
  'body': sex.name,
  'outfit': 'cropTank',
  'face': {'head': 0, 'age': 0.2},
  'hair': 'none',
  'head': 'none',
  'top': 'low_tank_ribbed',
  'bottom': bottom,
  'shoes': 'low_shoe_canvas',
  ...shownBodies[sex]!,
  'colors': {'bottom': ?colour},
  if (cloth != null) 'pictures': {'bottom': cloth},
});

_Glb _export(
  String bottom, {
  bool fine = true,
  RealisticSex sex = RealisticSex.female,
  int? colour,
}) => _Glb(
  exportRealisticBody(
    _design(
      bottom,
      fine ? LowCloths.finer : LowCloths.plain,
      sex: sex,
      colour: colour,
    ),
    faces: false,
  ).glb,
);

void main() {
  test('only the low flared jeans have a finer denim', () {
    expect(
      [
        for (final p in FacetParts.lowIn(PartSlot.bottom))
          if (p.hasFiner) p.id,
      ],
      [_fine],
    );
  });

  test('it is the design\'s choice, saved with it; plain without', () {
    // (One after the other in one run: neither is given the other's.)
    final made = <String?, _Glb>{};
    for (final cloth in [LowCloths.finer, null, LowCloths.plain]) {
      final d = _design(_fine, cloth);
      expect(d.wear!.finer, cloth == LowCloths.finer);
      expect(d.toJson()['pictures'], cloth == null ? null : {'bottom': cloth});
      final glb = exportRealisticBody(d, faces: false).glb;
      made[cloth] = _Glb(glb);
      final back = realisticGlbDesign(glb)!;
      expect(back.pictures, d.pictures, reason: 'the design in the file');
      expect(back.wear!.finer, d.wear!.finer);
      expect(back.wear!.paintKey, d.wear!.paintKey);
      expect(
        _Glb(exportRealisticBody(back, faces: false).glb).picture,
        made[cloth]!.picture,
        reason: 'made again from the file',
      );
    }
    expect(made[null]!.picture, made[LowCloths.plain]!.picture);
    expect(made[null]!.picture, isNot(made[LowCloths.finer]!.picture));
    // The choice is painted on the figure: no trousers of their own.
    final d = _design(_fine, LowCloths.finer);
    expect(LowCloths.isOwn(LowCloths.finer), isFalse);
    expect(RealisticBody.build(d).trousers, isNull);
    // Kept when another pair is put on, which has its own paint.
    final other = d.copyWith(clothes: {...d.clothes, 'bottom': 'none'});
    expect(other.wear!.finer, isFalse);
    expect(other.pictures, d.pictures);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('finer denim is paint only, and in the exported picture', () {
    for (final sex in RealisticSex.values) {
      final was = _export(_fine, fine: false, sex: sex);
      final now = _export(_fine, sex: sex);
      expect(now.mesh, was.mesh, reason: '${sex.name}: the mesh');
      expect(now.picture, isNot(was.picture), reason: '${sex.name}: picture');
      expect(
        img.decodePng(now.picture)!.width,
        img.decodePng(was.picture)!.width,
        reason: 'no bigger a picture',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('no other pair is painted differently', () {
    for (final (sex, id) in [
      (RealisticSex.female, 'low_jeans_relaxed'),
      (RealisticSex.female, 'low_jeans_bootcut'),
      (RealisticSex.female, 'low_track_striped'),
      (RealisticSex.female, 'low_trousers_leather'),
      (RealisticSex.male, 'low_jeans_baggy_cuffed'),
      (RealisticSex.male, 'low_trousers_pleated'),
    ]) {
      final was = _export(id, fine: false, sex: sex);
      final now = _export(id, sex: sex);
      expect(now.picture, was.picture, reason: '$id: its picture');
      expect(now.mesh, was.mesh, reason: '$id: its mesh');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('the light and shade and the colour stay, in any colour', () {
    for (final (name, colour) in [
      ('its own blue', null),
      ('dark', 0xFF1E2A44),
      ('light', 0xFFA9C4E0),
      ('red', 0xFF8A2F2A),
    ]) {
      final was = img.decodePng(
        _export(_fine, fine: false, colour: colour).picture,
      )!;
      final now = img.decodePng(_export(_fine, colour: colour).picture)!;
      // The jeans' texels: those that changed, in blocks of eight a side
      // (a block all jeans: broad light and shade, none of the detail).
      const n = 8;
      var blocks = 0, sum = 0.0, worst = 0.0;
      final mean = [0.0, 0.0, 0.0], old = [0.0, 0.0, 0.0];
      for (var by = 0; by + n <= now.height; by += n) {
        for (var bx = 0; bx + n <= now.width; bx += n) {
          var changed = 0;
          final a = [0.0, 0.0, 0.0], b = [0.0, 0.0, 0.0];
          for (var y = by; y < by + n; y++) {
            for (var x = bx; x < bx + n; x++) {
              final p = now.getPixel(x, y), q = was.getPixel(x, y);
              if (p.r != q.r || p.g != q.g || p.b != q.b) changed++;
              a[0] += p.r / 255;
              a[1] += p.g / 255;
              a[2] += p.b / 255;
              b[0] += q.r / 255;
              b[1] += q.g / 255;
              b[2] += q.b / 255;
            }
          }
          if (changed < n * n * 0.9) continue;
          blocks++;
          double light(List<double> c) =>
              (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]) / (n * n);
          final d = (light(a) - light(b)).abs();
          sum += d;
          if (d > worst) worst = d;
          for (var ch = 0; ch < 3; ch++) {
            mean[ch] += a[ch] / (n * n);
            old[ch] += b[ch] / (n * n);
          }
        }
      }
      // ignore: avoid_print
      print(
        '$name: $blocks blocks, light off by ${(sum / blocks).toStringAsFixed(3)} '
        '(worst ${worst.toStringAsFixed(3)}), colour '
        '${[for (final c in mean) (c / blocks).toStringAsFixed(3)]} was '
        '${[for (final c in old) (c / blocks).toStringAsFixed(3)]}',
      );
      expect(blocks, greaterThan(500), reason: '$name: the jeans are found');
      expect(sum / blocks, lessThan(0.03), reason: '$name: the light');
      expect(worst, lessThan(0.15), reason: '$name: the light, anywhere');
      for (var ch = 0; ch < 3; ch++) {
        expect(
          mean[ch] / blocks,
          closeTo(old[ch] / blocks, 0.03),
          reason: '$name: the colour',
        );
      }
      if (name == 'red') {
        expect(mean[0], greaterThan(mean[2] * 1.5), reason: 'red stays red');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
