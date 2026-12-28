// The realistic heads' export, read back: the face is its own piece
// with every expression and speech picture in the file, a look (the
// head it starts from, its parts, its tone) is carried and changes the
// file, each whole head has its own outline, and the skin is one from
// the jaw down the neck (no pale ring).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

class _Glb {
  _Glb(Uint8List glb) {
    final d = ByteData.sublistView(glb);
    final len = d.getUint32(12, Endian.little);
    json = jsonDecode(
      utf8.decode(glb.sublist(20, 20 + len)),
    ) as Map<String, Object?>;
    bin = Uint8List.sublistView(glb, 20 + len + 8);
  }
  late final Map<String, Object?> json;
  late final Uint8List bin;

  List<Map> get nodes => (json['nodes']! as List).cast<Map>();
  List<Map> get images => (json['images']! as List).cast<Map>();
  List<Map> get materials => (json['materials']! as List).cast<Map>();
  Map get extras => json['extras']! as Map;
  Map get faces => extras['faces'] as Map;

  Map? node(String name) {
    for (final n in nodes) {
      if (n['name'] == name) return n;
    }
    return null;
  }

  Map primitive(Map node) =>
      (((json['meshes']! as List)[node['mesh'] as int] as Map)['primitives']
                  as List)
              .first
          as Map;

  String materialOf(Map node) =>
      materials[primitive(node)['material'] as int]['name'] as String;

  List<double> floats(int accessor) {
    final a = (json['accessors']! as List)[accessor] as Map;
    final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
    final n = (a['count'] as int) * const {'VEC2': 2, 'VEC3': 3}[a['type']]!;
    final at = (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
    final d = ByteData.sublistView(bin);
    return [
      for (var i = 0; i < n; i++) d.getFloat32(at + i * 4, Endian.little),
    ];
  }

  Uint8List imageBytes(int image) {
    final v =
        (json['bufferViews']! as List)[images[image]['bufferView'] as int]
            as Map;
    final at = v['byteOffset'] as int? ?? 0;
    return Uint8List.sublistView(bin, at, at + (v['byteLength'] as int));
  }

  img.Image picture(int image) => img.decodePng(imageBytes(image))!;

  int imageNamed(String name) => images.indexWhere((i) => i['name'] == name);
}

final _made = <String, _Glb>{};
_Glb _export(RealisticDesign d) => _made.putIfAbsent(
  '${d.sex.name} ${d.face.key}',
  () => _Glb(
    exportRealisticBody(d, picture: 256, fine: 1, faceSets: FaceSets.small).glb,
  ),
);

RealisticDesign _man([RFaceLook? face]) =>
    RealisticDesign(name: 'Man', sex: RealisticSex.male, face: face);
RealisticDesign _woman([RFaceLook? face]) =>
    RealisticDesign(name: 'Woman', sex: RealisticSex.female, face: face);

typedef _Corner = ({
  double h,
  double x,
  double z,
  double deg,
  List<double> c,
  String of,
  double u,
  double v,
});

List<double>? Function(String of, double u, double v)? _colourAt;

void main() {
  test('the face is its own piece, with every expression in the file', () {
    for (final d in [_man(), _woman()]) {
      final g = _export(d);
      final face = g.node('body_face')!;
      expect(g.materialOf(face), 'face');
      final f = g.faces;
      expect(f['node'], 'body_face');
      expect(f['material'], 'face');
      final textures = (f['textures'] as Map).cast<String, int>();
      // Every name the cartoon characters' faces have, in this set.
      for (final (name, _) in realisticFaceList(FaceSets.small)) {
        expect(textures, contains(name));
      }
      expect(textures, contains('face_neutral'));
      for (final n in realisticEyeNames) {
        expect(textures, contains('eyes_$n'));
      }
      for (final n in realisticMouthNames) {
        expect(textures, contains('mouth_$n'));
      }
      expect(textures.keys.where((k) => k.startsWith('en_')).length, 16);
      expect(textures.keys.where((k) => k.startsWith('ja_')).length, 16);
      // Each is a picture of the face's size, and they are not all one.
      final seen = <int>{};
      for (final name in [
        'face_neutral', 'face_blink', 'eyes_surprise', 'mouth_laugh', //
        'en_${textures.keys.firstWhere((k) => k.startsWith('en_')).substring(3)}',
      ]) {
        final p = g.picture(textures[name]!);
        expect((p.width, p.height), (RFaceArt.tile, RFaceArt.tile));
        seen.add(textures[name]!);
      }
      expect(seen.length, greaterThanOrEqualTo(4));
      // The layers, for a game that lays eyes and mouths itself.
      final layers = ((f['layers'] as Map)['textures'] as Map)
          .cast<String, int>();
      expect(
        layers.keys,
        containsAll([
          'layer_bare', 'layer_brows', 'atlas_eyes', 'atlas_mouths', //
          'atlas_en', 'atlas_ja',
        ]),
      );
      final atlas = g.picture(layers['atlas_eyes']!);
      expect(atlas.width, RFaceArt.tile * 4);
    }
  });

  test('a man has his own mouths in the file: thinner lips, less pink', () {
    // How far the mouth's picture is from the bare face's: how much of it
    // is lips, and how pink they are.
    ({int texels, double pink}) lips(_Glb g, String atlas, int tile) {
      final layers = ((g.faces['layers'] as Map)['textures'] as Map)
          .cast<String, int>();
      final p = g.picture(layers[atlas]!);
      const n = RFaceArt.tile;
      var texels = 0;
      var pink = 0.0;
      for (var y = 0; y < n; y++) {
        for (var x = 0; x < n; x++) {
          final c = p.getPixel(tile % 4 * n + x, tile ~/ 4 * n + y);
          if (c.a < 200) continue;
          texels++;
          pink += (c.b - c.g) / math.max(1, c.r);
        }
      }
      return (texels: texels, pink: pink / texels);
    }

    final man = _export(_man()), woman = _export(_woman());
    for (final atlas in ['atlas_mouths', 'atlas_en', 'atlas_ja']) {
      for (var i = 0; i < 16; i++) {
        final m = lips(man, atlas, i), w = lips(woman, atlas, i);
        expect(m.texels, greaterThan(100), reason: '$atlas $i');
        expect(m.texels, lessThan(w.texels), reason: '$atlas $i');
        // (The tongue put out is most of its picture, and as pink on both.)
        if (atlas == 'atlas_mouths' && realisticMouthNames[i] == 'tongueOut') {
          continue;
        }
        expect(m.pink, lessThan(w.pink), reason: '$atlas $i');
      }
    }
  });

  test('a man passes through halfway faces, his eyes one width', () {
    final g = _export(_man()), f = g.faces;
    final textures = (f['textures'] as Map).cast<String, int>();
    final half = f['halfway'] as Map;
    for (final (set, names) in [
      ('eyes', realisticEyeNames),
      ('mouths', realisticMouthNames),
    ]) {
      final at = (half[set] as Map).cast<String, String>();
      expect(at.keys, names);
      for (final n in names.skip(1)) {
        // In the file, and neither the full picture nor the one at rest.
        final full = (f[set] as Map)[n] as String;
        expect(textures, contains(at[n]), reason: n);
        final here = textures[at[n]!]!;
        expect(here, isNot(textures[full]), reason: '$set $n: full');
        expect(here, isNot(textures['face_neutral']), reason: '$set $n: rest');
        expect(
          base64.encode(g.imageBytes(here)) ==
              base64.encode(g.imageBytes(textures[full]!)),
          isFalse,
          reason: '$set $n: as the full one',
        );
      }
    }
    // The white and the iris of an open eye are as wide in every
    // expression (they used to grow with the surprised ones).
    int width(int tile) {
      const n = RFaceArt.tile;
      final src = RFaceArt.of(RFaceSheet.menEyes, tile);
      int? a, b;
      for (var x = 38; x < 80; x++) {
        for (var y = 62; y < 88; y++) {
          final o = (y * n + x) * 4;
          final r = src.px[o], c = src.px[o + 2];
          if (src.px[o + 3] > 0.5 && (r - c < 0.2 && r > 0.45)) {
            a ??= x;
            b = x;
          }
        }
      }
      return b! - a!;
    }

    for (final n in ['surprise', 'fear', 'lookLeft', 'lookRight']) {
      expect(
        (width(realisticEyeNames.indexOf(n)) - width(0)).abs(),
        lessThanOrEqualTo(3),
        reason: n,
      );
    }
    // A woman's file has hers too.
    final w = _export(_woman());
    final at = (w.faces['textures'] as Map).cast<String, int>();
    expect(
      base64.encode(w.imageBytes(at['mouth_laugh@50']!)),
      isNot(base64.encode(w.imageBytes(at['mouth_laugh']!))),
    );
  });

  test('a look round trips, and is in the file with its beard and glasses', () {
    const look = RFaceLook(
      head: 27,
      tone: 4,
      eyes: 9,
      nose: 15,
      lips: 3,
      brows: 40,
      ears: 31,
      beard: RBeard.circle,
      moustache: true,
      glasses: true,
    );
    expect(RFaceLook.fromJson(look.toJson()), look);
    const bare = RFaceLook(face: 12, tone: 30, eyes: 2);
    expect(RFaceLook.fromJson(bare.toJson()), bare);
    final d = _man(look);
    expect(RealisticDesign.fromJson(d.toJson()).face, look);
    final g = _export(d);
    expect(RFaceLook.fromJson((g.extras['design'] as Map)['face']), look);
    // The head's age is a marker in the file (head 27 reads older; the
    // bodies' own heads are young ones).
    expect((g.faces['head'] as Map)['index'], 27);
    expect((g.faces['head'] as Map)['age'], 'older');
    expect((_export(_man()).faces['head'] as Map)['age'], 'young');
    expect((_export(_woman()).faces['head'] as Map)['age'], 'young');
    expect(RFaceArt.headAges.length, RFaceArt.heads);
    expect(g.node('gear_glasses'), isNotNull);
    final plain = _export(_man());
    expect(plain.node('gear_glasses'), isNull);
    // A beard is painted on the face (no piece of its own): every style
    // is in the file's design, on the face's own picture and in its
    // bare layer (under the mouth's tiles); a moustache is the layer
    // over them.
    expect(g.node('gear_beard'), isNull);
    expect(
      RFaceLook.fromJson({'head': 20, 'beard': true}).beard,
      RBeard.goatee,
    );
    expect(RFaceLook.fromJson({'head': 20}).beard, RBeard.none);
    int dark(_Glb f, String name) {
      // (How many pixels of the chin's part of the picture are hair.)
      final p = f.picture(f.imageNamed(name));
      final q = plain.picture(plain.imageNamed(name));
      var n = 0;
      for (var y = p.height * 7 ~/ 10; y < p.height; y++) {
        for (var x = 0; x < p.width; x++) {
          if ((p.getPixel(x, y).r - q.getPixel(x, y).r).abs() > 24) n++;
        }
      }
      return n;
    }

    expect(plain.imageNamed('layer_over'), -1);
    final hair = <RBeard, int>{};
    for (final b in RBeard.values) {
      final f = _export(_man(RFaceLook.man.copyWith(beard: b)));
      expect(RFaceLook.fromJson((f.extras['design'] as Map)['face']).beard, b);
      expect(f.imageNamed('layer_over'), -1, reason: b.name);
      hair[b] = dark(f, 'layer_bare');
    }
    expect(hair[RBeard.none], 0);
    expect(hair[RBeard.soulPatch]!, greaterThan(20));
    expect(hair[RBeard.goatee]!, greaterThan(hair[RBeard.soulPatch]! * 2));
    expect(hair[RBeard.circle]!, greaterThan(hair[RBeard.goatee]! + 60));
    final tash = _export(_man(RFaceLook.man.copyWith(moustache: true)));
    expect(tash.imageNamed('layer_over'), isNot(-1));
  });

  test('a part, a tone or a head changed changes the pictures', () {
    Uint8List neutral(RFaceLook l) {
      final g = _export(_man(l));
      return g.imageBytes((g.faces['textures'] as Map)['face_neutral'] as int);
    }

    final own = neutral(const RFaceLook(head: 20));
    for (final l in const [
      RFaceLook(head: 20, eyes: 5),
      RFaceLook(head: 20, nose: 22),
      RFaceLook(head: 20, lips: 30),
      RFaceLook(head: 20, brows: 12),
      RFaceLook(head: 20, tone: 25),
      RFaceLook(head: 23),
    ]) {
      expect(neutral(l), isNot(own), reason: l.key);
    }
    // (Another head's ears are on the skin's picture, not the face's.)
    Uint8List skin(RFaceLook l) {
      final g = _export(_man(l));
      return g.imageBytes(g.imageNamed('skin'));
    }

    expect(
      skin(const RFaceLook(head: 20, ears: 31)),
      isNot(skin(const RFaceLook(head: 20))),
    );
  });

  test('each whole head has its own outline', () {
    double halfWidth(int head) {
      final g = _export(_man(RFaceLook(head: head)));
      final at = g.floats(
        (g.primitive(g.node('body_face')!)['attributes'] as Map)['POSITION']
            as int,
      );
      var w = 0.0;
      for (var i = 0; i < at.length; i += 3) {
        if (at[i].abs() > w) w = at[i].abs();
      }
      return w;
    }

    // (Head 31 is the broad one, 23 a narrow one.)
    expect(halfWidth(31), greaterThan(halfWidth(23) * 1.12));
  });

  test('the skin is one from the jaw down the neck: no pale ring', () {
    for (final d in [
      _man(),
      _woman(),
      _man(const RFaceLook(head: 31)),
      _man(const RFaceLook(head: 20, tone: 25)),
      _woman(const RFaceLook(head: 10)),
      _man(const RFaceLook(face: 40)),
    ]) {
      final g = _export(d);
      final skin = g.picture(g.imageNamed('skin'));
      final s = d.spec;
      final chin = s.height - s.head.height, k = s.head.height;
      // How light the skin is by height, from the jaw's corner down to
      // the collar, behind and at the sides (the throat has the chin's
      // shadow on it): bands a twentieth of the head's height tall.
      const bands = 12;
      final sum = List<double>.filled(bands, 0), n = List<int>.filled(bands, 0);
      for (final node in g.nodes) {
        if (node['mesh'] == null || g.materialOf(node) != 'skin') continue;
        final a = g.primitive(node)['attributes'] as Map;
        final at = g.floats(a['POSITION'] as int);
        final uv = g.floats(a['TEXCOORD_0'] as int);
        for (var i = 0; i < at.length ~/ 3; i++) {
          final h = (at[i * 3 + 1] - chin) / k;
          final b = ((0.2 - h) / 0.05).floor();
          if (b < 0 || b >= bands) continue;
          if (at[i * 3 + 2] > 0.02 * k || at[i * 3].abs() > 0.3 * k) continue;
          final p = skin.getPixel(
            (uv[i * 2] * (skin.width - 1)).round(),
            (uv[i * 2 + 1] * (skin.height - 1)).round(),
          );
          sum[b] += 0.3 * p.r + 0.59 * p.g + 0.11 * p.b;
          n[b]++;
        }
      }
      final light = [
        for (var b = 0; b < bands; b++)
          if (n[b] > 0) sum[b] / n[b],
      ];
      expect(light.length, greaterThanOrEqualTo(6), reason: d.face.key);
      for (var b = 1; b < light.length; b++) {
        // No step from one band to the next...
        expect(
          light[b] / light[b - 1],
          inInclusiveRange(0.86, 1.16),
          reason: '${d.sex.name} ${d.face.key}: $light',
        );
        // ...and none lighter than both the bands beside it (a ring).
        if (b + 1 < light.length) {
          expect(
            light[b],
            lessThan(
              1.05 *
                  (light[b - 1] > light[b + 1] ? light[b - 1] : light[b + 1]),
            ),
            reason: '${d.sex.name} ${d.face.key}: $light',
          );
        }
      }
    }
  });

  // Every corner of the head and neck in the file: where it is on the
  // head (its height above the chin and how far out of the head's
  // upright line, shares of the head's height; degrees round from the
  // front) and its colour in its own picture.
  List<_Corner> corners(RealisticDesign d) {
    final g = _export(d);
    final f = RForm.of(d.sex, d.face.outline).f;
    final pictures = <String, img.Image>{
      'skin': g.picture(g.imageNamed('skin')),
      'face': g.picture(
        ((g.json['textures']! as List)[(g.faces['textures']
                        as Map)['face_neutral']
                    as int]
                as Map)['source']
            as int,
      ),
    };
    List<double>? colour(img.Image p, double u, double v) {
      // (The colour about the place, not one texel's grain.)
      final c = [0.0, 0.0, 0.0];
      var n = 0;
      final px = u * (p.width - 1), py = v * (p.height - 1);
      for (var dy = -2; dy <= 2; dy++) {
        for (var dx = -2; dx <= 2; dx++) {
          final q = p.getPixel(
            (px + dx).round().clamp(0, p.width - 1),
            (py + dy).round().clamp(0, p.height - 1),
          );
          if (q.a < 250) continue;
          c[0] += q.r;
          c[1] += q.g;
          c[2] += q.b;
          n++;
        }
      }
      return n == 0 ? null : [c[0] / n, c[1] / n, c[2] / n];
    }

    _colourAt = (of, u, v) => colour(pictures[of]!, u, v);
    final out = <_Corner>[];
    for (final node in g.nodes) {
      if (node['mesh'] == null) continue;
      final name = node['name'] as String;
      if (name.contains('ear') || !name.startsWith('body_')) continue;
      final p = pictures[g.materialOf(node)];
      if (p == null) continue;
      final a = g.primitive(node)['attributes'] as Map;
      final at = g.floats(a['POSITION'] as int);
      final uv = g.floats(a['TEXCOORD_0'] as int);
      for (var i = 0; i < at.length ~/ 3; i++) {
        final h = (at[i * 3 + 1] - f.chinY) / f.headH;
        if (h < -0.5 || h > 1.01) continue;
        final x = at[i * 3] / f.headH, z = (at[i * 3 + 2] - f.headZ) / f.headH;
        // (Not the ears: they are their own pieces of the picture.)
        if (g.materialOf(node) == 'skin' &&
            uv[i * 2] > RAtlas.earFront.$1 / RAtlas.size &&
            uv[i * 2] < (RAtlas.earBack.$1 + RAtlas.earBack.$3) / RAtlas.size &&
            uv[i * 2 + 1] < RAtlas.earFront.$4 / RAtlas.size) {
          continue;
        }
        final c = colour(p, uv[i * 2], uv[i * 2 + 1]);
        if (c == null) continue;
        out.add((
          h: h,
          x: x,
          z: z,
          deg: math.atan2(x.abs(), z) * 180 / math.pi,
          c: c,
          of: g.materialOf(node),
          u: uv[i * 2],
          v: uv[i * 2 + 1],
        ));
      }
    }
    return out;
  }

  test('the head is in one light: no edge of the face round it', () {
    for (final d in [_man(), _woman()]) {
      final all = corners(d);
      // Round the head at the eyes, the cheeks, the jaw and the neck
      // (past the eyes, the nose and the fold under the lip, which are
      // darker by right), from
      // the front to the back: no step in how light the skin is, nor
      // in its colour.
      for (final (name, lo, hi, from) in const [
        ('eyes', 0.5, 0.54, 48.0),
        ('cheeks', 0.37, 0.41, 28.0),
        ('jaw', 0.11, 0.14, 18.0),
        ('neck', -0.05, -0.02, 0.0),
      ]) {
        final ring =
            all
                .where(
                  (p) => p.h > lo && p.h < hi && p.x >= -1e-6 && p.deg >= from,
                )
                .toList()
              ..sort((a, b) => a.deg.compareTo(b.deg));
        // The path: each picture's corners in turn, and the skin half
        // way between each two of them (so no edge can hide between
        // corners).
        final path = <({double deg, List<double> c})>[];
        for (final of in const ['face', 'skin']) {
          final own = ring.where((p) => p.of == of).toList();
          for (final (i, p) in own.indexed) {
            if (i > 0) {
              final q = own[i - 1];
              if ((p.u - q.u).abs() + (p.v - q.v).abs() < 0.2 &&
                  p.deg - q.deg > 2) {
                final c = _colourAt!(of, (p.u + q.u) / 2, (p.v + q.v) / 2);
                if (c != null) path.add((deg: (p.deg + q.deg) / 2, c: c));
              }
            }
            path.add((deg: p.deg, c: p.c));
          }
        }
        path.sort((a, b) => a.deg.compareTo(b.deg));
        // (The back's middle is in the picture twice, at its two edges:
        // once here.)
        for (var i = path.length - 1; i > 0; i--) {
          if (path[i].deg - path[i - 1].deg < 0.2) path.removeAt(i);
        }
        expect(path.length, greaterThanOrEqualTo(12));
        double lum(List<double> c) => 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2];
        for (var i = 1; i < path.length; i++) {
          final a = path[i - 1], b = path[i];
          final why =
              '${d.sex.name} $name ${a.deg.round()}-${b.deg.round()} deg: '
              '${a.c.map((v) => v.round())} ${b.c.map((v) => v.round())}';
          expect(lum(b.c) / lum(a.c), inInclusiveRange(0.9, 1.11), reason: why);
          expect(
            (b.c[0] / b.c[1]) / (a.c[0] / a.c[1]),
            inInclusiveRange(0.95, 1.05),
            reason: why,
          );
          expect(
            (b.c[2] / b.c[1]) / (a.c[2] / a.c[1]),
            inInclusiveRange(0.93, 1.07),
            reason: why,
          );
        }
        // (The same pair of corners is in both pictures where the
        // face's piece ends: they agree there.)
        for (var i = 1; i < ring.length; i++) {
          if (ring[i].deg - ring[i - 1].deg > 2) continue;
          if ((ring[i].h - ring[i - 1].h).abs() > 1e-4) continue;
          expect(
            lum(ring[i].c) / lum(ring[i - 1].c),
            inInclusiveRange(0.9, 1.11),
            reason: '${d.sex.name} $name, the face piece\'s edge',
          );
        }
      }
    }
  });

  test('the jaw runs into the neck smoothly: no lumps, no steps', () {
    for (final d in [_man(), _woman()]) {
      final all = corners(d).where((p) => p.h < 0.32 && p.h > -0.22).toList();
      // The rows of corners from the skull's base down to the collar.
      final rows = <int, List<_Corner>>{};
      for (final p in all) {
        (rows[(p.h * 400).round()] ??= []).add(p);
      }
      final hs = rows.keys.toList()..sort((a, b) => b.compareTo(a));
      // Seen from behind (how wide it is at each height) and from the
      // side (its nape's line, and its throat's under the chin).
      final wide = <(double, double)>[], nape = <(double, double)>[];
      for (final k in hs) {
        final r = rows[k]!;
        if (r.length < 8) continue;
        final h = k / 400;
        wide.add((h, r.map((p) => p.x.abs()).reduce(math.max)));
        nape.add((h, r.map((p) => p.z).reduce(math.min)));
      }
      expect(wide.length, greaterThanOrEqualTo(10));
      for (final (name, line) in [('width', wide), ('nape', nape)]) {
        // The line's turn at each row (its slope's change): it goes in
        // to the neck's narrowest and out again once, with no bump on
        // the way and no sharp step.
        final slope = [
          for (var i = 1; i < line.length; i++)
            (line[i].$2 - line[i - 1].$2) / (line[i - 1].$1 - line[i].$1),
        ];
        // (A turn: the line coming back by more than a millimetre or
        // so, 0.006 of the head's height.)
        var turns = 0, way = 0;
        var far = line.first.$2;
        for (final (_, v) in line) {
          if (way >= 0 && v > far || way <= 0 && v < far) {
            if (way == 0 && v != far) way = v > far ? 1 : -1;
            far = v;
          } else if ((v - far).abs() > 0.006) {
            turns++;
            way = -way;
            far = v;
          }
        }
        final why =
            '${d.sex.name} $name: '
            '${line.map((p) => '${p.$1.toStringAsFixed(2)}:${p.$2.toStringAsFixed(3)}').join(' ')}';
        expect(turns, lessThanOrEqualTo(1), reason: why);
        for (var i = 1; i < slope.length; i++) {
          expect(
            (math.atan(slope[i]) - math.atan(slope[i - 1])).abs() *
                180 /
                math.pi,
            lessThan(40),
            reason: 'a step at ${line[i].$1.toStringAsFixed(2)}; $why',
          );
        }
      }
    }
  });
}
