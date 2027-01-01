// The realistic people's shaped beards: in the exported file on both
// bodies, over everything worn on the chest, clear of the mouth, and in the
// hair's colour or one of their own.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart' show Quaternion, Vector3;
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

final _beards = FacetParts.lowIn(PartSlot.beard);

/// Every place any mouth there is, of a mood or a word, is drawn: to the
/// side of the face's middle and over the chin (shares of the head's
/// height).
final _mouths = () {
  final p = RFacePainter.of(RFaceLook.man, RealisticSex.male);
  const n = RFacePainter.size;
  final at = <(int, int)>{};
  for (final set in RMouthSet.values) {
    if (set == RMouthSet.own) continue;
    final px = p.atlas(mouths: set);
    for (var y = 0; y < n * 4; y++) {
      for (var x = 0; x < n * 4; x++) {
        if (px[(y * n * 4 + x) * 4 + 3] > 100 && x.isEven && y.isEven) {
          at.add((x % n, y % n));
        }
      }
    }
  }
  return [
    for (final (x, y) in at)
      (
        (x + 0.5 - RFaceMap.midX) / RFaceMap.scale,
        (RFaceMap.chinY - y - 0.5) / RFaceMap.scale,
      ),
  ];
}();

RealisticDesign _on(
  RealisticSex sex,
  String beard, {
  Map<String, String> worn = const {},
  Map<String, int> colors = const {},
  Proportions size = const Proportions(),
  RFaceLook? face,
}) => RealisticDesign(
  sex: sex,
  outfit: ROutfit.of(sex),
  proportions: size,
  colors: colors,
  face: face,
  clothes: {'beard': beard, ...worn},
);

/// The front of [part] at [x], [y], and how much it faces the front there
/// (1 straight at it, 0 side on), or null.
(double, double)? _front(RPart part, double x, double y) {
  (double, double)? best;
  final p = part.pos;
  for (var i = 0; i < part.idx.length; i += 3) {
    final a = part.idx[i] * 3, b = part.idx[i + 1] * 3, c = part.idx[i + 2] * 3;
    final d =
        (p[b + 1] - p[c + 1]) * (p[a] - p[c]) +
        (p[c] - p[b]) * (p[a + 1] - p[c + 1]);
    if (d.abs() < 1e-10) continue;
    final u =
        ((p[b + 1] - p[c + 1]) * (x - p[c]) + (p[c] - p[b]) * (y - p[c + 1])) /
        d;
    final v =
        ((p[c + 1] - p[a + 1]) * (x - p[c]) + (p[a] - p[c]) * (y - p[c + 1])) /
        d;
    if (u < 0 || v < 0 || u + v > 1) continue;
    final z = p[a + 2] * u + p[b + 2] * v + p[c + 2] * (1 - u - v);
    if (best != null && z <= best.$1) continue;
    (double, double, double) side(int q) =>
        (p[q] - p[a], p[q + 1] - p[a + 1], p[q + 2] - p[a + 2]);
    final m = side(b), n = side(c);
    final nx = m.$2 * n.$3 - m.$3 * n.$2, ny = m.$3 * n.$1 - m.$1 * n.$3;
    final nz = m.$1 * n.$2 - m.$2 * n.$1;
    best = (z, nz.abs() / math.sqrt(nx * nx + ny * ny + nz * nz));
  }
  return best;
}

/// Where its chin is and how high its head, at its own size.
(double, double) _chinOf(RealisticDesign d, Ps2Model low) {
  final (at, _) = low.place(d.spec);
  final head = low.sheets.firstWhere((s) => s.name == 'head');
  double y(int row) => at[head.at(row, Ps2Model.headCols ~/ 2)].$2;
  return (y(1), (y(4) - y(1)) / 0.26);
}

/// How high the edge of its beard is on the cheek, [deg] round.
double _edge(RealisticDesign d, double deg) {
  final line = (d.wear!.at(PartSlot.beard)!.cut as LowBeardCut).shape.line;
  for (var i = 2; i < line.length; i += 2) {
    if (deg > line[i]) continue;
    final t = (deg - line[i - 2]) / (line[i] - line[i - 2]);
    return line[i - 1] + (line[i + 1] - line[i - 1]) * t;
  }
  return line.last;
}

/// The most of what is behind the character that is seen shut in between
/// its beard and its face, from any side, from the chin up to under the
/// ears (square millimetres). As it is drawn: a face seen from behind is not there,
/// unless the file says its piece is drawn from both sides ([both]).
double _light(RealisticDesign d, {required bool both}) {
  final body = RealisticBody.build(d), low = body.ps2!;
  final (chin, headH) = _chinOf(d, low);
  final beard = body.headgear.firstWhere((p) => p.page == RPage.beard);
  final skin = low.part(d.spec, hands: false, shape: d.shape, tweaks: d.tweaks);
  const step = 0.0015, w = 240, h = 48;
  final y0 = chin - 0.04 * headH, z0 = low.f.headZ;
  var worst = 0;
  for (var yaw = -75; yaw <= 75; yaw += 25) {
    final a = yaw * math.pi / 180;
    final full = Uint8List(w * h);
    for (final p in [skin, beard]) {
      final at = [
        for (var i = 0; i < p.count; i++)
          (
            (p.pos[i * 3] * math.cos(a) +
                        (p.pos[i * 3 + 2] - z0) * math.sin(a)) /
                    step +
                w / 2,
            (p.pos[i * 3 + 1] - y0) / step,
          ),
      ];
      for (var i = 0; i < p.idx.length; i += 3) {
        final (ax, ay) = at[p.idx[i]];
        final (bx, by) = at[p.idx[i + 1]];
        final (cx, cy) = at[p.idx[i + 2]];
        // (Over 0: it is seen from its front.)
        final n = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
        if (n.abs() < 1e-9 || n < 0 && !(both && p == beard)) continue;
        final x0 = math.max(0, [ax, bx, cx].reduce(math.min).floor());
        final x1 = math.min(w - 1, [ax, bx, cx].reduce(math.max).ceil());
        final t0 = math.max(0, [ay, by, cy].reduce(math.min).floor());
        final t1 = math.min(h - 1, [ay, by, cy].reduce(math.max).ceil());
        for (var y = t0; y <= t1; y++) {
          for (var x = x0; x <= x1; x++) {
            final u = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / n;
            final v = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / n;
            if (u >= 0 && v >= 0 && u + v <= 1) full[y * w + x] = 1;
          }
        }
      }
    }
    // (What is round the character, from the picture's edges in.)
    final todo = <int>[
      for (var x = 0; x < w; x++) ...[x, (h - 1) * w + x],
      for (var y = 0; y < h; y++) ...[y * w, y * w + w - 1],
    ];
    while (todo.isNotEmpty) {
      final c = todo.removeLast();
      if (full[c] != 0) continue;
      full[c] = 2;
      final x = c % w, y = c ~/ w;
      if (x > 0) todo.add(c - 1);
      if (x < w - 1) todo.add(c + 1);
      if (y > 0) todo.add(c - w);
      if (y < h - 1) todo.add(c + w);
    }
    worst = math.max(worst, full.where((v) => v == 0).length);
  }
  return worst * step * step * 1e6;
}

/// How far what it wears comes out through the front of its beard (metres).
double _through(RealisticDesign d) {
  final body = RealisticBody.build(d), low = body.ps2!;
  final gear = body.headgear;
  final (chin, headH) = _chinOf(d, low);
  final beard = gear.firstWhere((p) => p.page == RPage.beard);
  final rest = [
    low.part(d.spec, hands: false, shape: d.shape, tweaks: d.tweaks),
    for (final p in gear)
      if (p.slot == 'neck') p,
  ];
  var x1 = 0.0, y0 = 1e9, y1 = -1e9;
  for (var i = 0; i < beard.count; i++) {
    x1 = math.max(x1, beard.pos[i * 3].abs());
    y0 = math.min(y0, beard.pos[i * 3 + 1]);
    y1 = math.max(y1, beard.pos[i * 3 + 1]);
  }
  // (Under the chin: over it the beard grows out of the face.)
  final top = y0 + (y1 - y0) * 0.55;
  var worst = 0.0;
  for (var y = y0 + 0.01; y < top; y += 0.012) {
    for (var x = -x1; x <= x1; x += 0.012) {
      final b = _front(beard, x, y);
      if (b == null) continue;
      // (Its own edge is set into the cheek: that strip is left out.)
      final deg = math.atan2(x, b.$1 - low.f.headZ).abs() * 180 / math.pi;
      final h = (y - chin) / headH;
      if (h > _edge(d, deg) - 0.03) continue;
      for (final p in rest) {
        final z = _front(p, x, y);
        // (Square to it: a cheek runs nearly straight back.)
        if (z != null) worst = math.max(worst, (z.$1 - b.$1) * z.$2);
      }
    }
  }
  return worst;
}

void main() {
  for (final sex in RealisticSex.values) {
    test('${sex.label}: every beard is in the exported file', () {
      expect(_beards, isNotEmpty);
      for (final p in _beards) {
        for (final own in const [null, 0xFF8B8C8E]) {
          final d = _on(
            sex,
            p.id,
            colors: {ColorChannel.hair: 0xFFB0562A, ColorChannel.beard: ?own},
          );
          final glb = exportRealisticBody(d, faces: false, picture: 256).glb;
          final back = realisticGlbDesign(glb)!;
          expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()));
          expect(back.wear!.at(PartSlot.beard), same(p));

          final j = _json(glb);
          final nodes = (j['nodes']! as List).cast<Map>();
          final node = nodes.singleWhere(
            (n) => (n['extras'] as Map?)?['wear'] == p.id,
          );
          expect(node['name'], 'beard');
          expect((node['extras'] as Map)['slot'], 'beard');
          expect(node['skin'], isNotNull);
          final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
          final prim = (mesh['primitives'] as List).first as Map;
          final mat = (j['materials']! as List)[prim['material'] as int] as Map;
          expect(mat['name'], 'beard');
          expect(mat['alphaMode'], 'MASK');
          expect(
            (j['images']! as List).cast<Map>().map((i) => i['name']),
            contains('beard'),
          );
          final clothes = ((j['extras']! as Map)['clothes'] as List)
              .cast<Map>()
              .singleWhere((c) => c['slot'] == 'beard');
          expect(
            '${(clothes['colors'] as Map)['beard']}'.toUpperCase(),
            contains(own == null ? 'B0562A' : '8B8C8E'),
          );
          final part = RealisticBody.build(d).headgear
              .firstWhere((q) => q.page == RPage.beard);
          expect(part.triangles, lessThanOrEqualTo(700), reason: p.id);
        }
      }
    });

    test('${sex.label}: nothing worn comes through a beard', () {
      final bad = <String>[];
      for (final b in _beards) {
        for (final (slot, id) in [
          for (final slot in const [PartSlot.top, PartSlot.neck])
            for (final p in FacetParts.lowIn(slot)) (slot.name, p.id),
        ]) {
          final out = _through(_on(sex, b.id, worn: {slot: id}));
          if (out > 0.002) bad.add('${b.id} $id ${(out * 1000).round()} mm');
        }
      }
      expect(bad, isEmpty);
    });

    test('${sex.label}: nothing behind shows between it and the face', () {
      final bad = <String>[];
      for (final b in _beards) {
        final file = _json(
          exportRealisticBody(_on(sex, b.id), faces: false, picture: 256).glb,
        );
        final both =
            (file['materials']! as List)
                .cast<Map<String, Object?>>()
                .firstWhere((m) => m['name'] == 'beard')['doubleSided'] ==
            true;
        for (var head = 0; head < 40; head++) {
          final d = _on(sex, b.id, face: RFaceLook(head: head));
          final mm = _light(d, both: both);
          if (mm > 5) bad.add('${b.id} head $head ${mm.round()} mm2');
        }
      }
      expect(bad, isEmpty);
    });

    test('${sex.label}: on every head and size, and clear of the mouth', () {
      final bad = <String>[];
      for (final b in _beards) {
        for (final (why, d) in [
          for (var head = 0; head < 40; head++)
            ('head $head', _on(sex, b.id, face: RFaceLook(head: head))),
          for (final (h, k) in const [(0.6, 1.3), (0.75, 1.15), (1.15, 0.95)])
            (
              'size $h',
              _on(
                sex,
                b.id,
                size: Proportions(height: h, head: k),
              ),
            ),
        ]) {
          final out = _through(d);
          if (out > 0.002) bad.add('${b.id} $why ${(out * 1000).round()} mm');
          final body = RealisticBody.build(d), low = body.ps2!;
          final beard = body.headgear.firstWhere((p) => p.page == RPage.beard);
          // (Where every face and every word of its mouth is drawn.)
          final (chin, k) = _chinOf(d, low);
          for (final (x, h) in _mouths) {
            if (_front(beard, x * k, chin + h * k) != null) {
              bad.add('${b.id} $why over the mouth at $x $h');
              break;
            }
          }
        }
      }
      expect(bad, isEmpty);
    });
  }

  test('a moustache goes with it, in its colour, and the face is as saved', () {
    final grey = _on(
      RealisticSex.male,
      'low_beard_long',
      colors: {ColorChannel.beard: 0xFFB9BABC},
      face: RFaceLook.man.copyWith(moustache: true, beard: RBeard.circle),
    );
    expect(grey.paintedFace.roots, 0xFFB9BABC);
    expect(grey.paintedFace.moustache, isTrue);
    expect(grey.face.toJson(), isNot(contains('roots')));
    expect(RealisticDesign.fromJson(grey.toJson()).face.key, grey.face.key);
    // Its brown is grey in the picture, and is gone with no moustache.
    List<int> lip(RealisticDesign d) {
      final p = RFacePainter.of(d.paintedFace, d.sex);
      final px = p.picture(RFaceParts.rest);
      final o = (112 * RFacePainter.size + 80) * 4;
      return px.sublist(o, o + 3);
    }

    final on = lip(grey);
    expect((on[0] - on[2]).abs(), lessThan(25));
    final none = lip(grey.copyWith(face: grey.face.copyWith(moustache: false)));
    expect(none[0] - none[2], greaterThan(30));
    // And without the beard the face is painted as it always was.
    final bare = grey.copyWith(clothes: const {});
    expect(bare.paintedFace.key, bare.face.key);
  });

  test('a move that puts an arm through a beard is marked in the file', () {
    // A figure standing with its fore arms up in front of its chin, and the
    // same with them hanging.
    FacetClip clip(String name, double arm, double fore, double inward) {
      List<double> q(String j) {
        final side = j.endsWith('L') ? 1.0 : -1.0;
        final t = j.startsWith('upperArm')
            ? Quaternion.axisAngle(Vector3(1, 0, 0), -arm)
            : j.startsWith('lowerArm')
            ? Quaternion.axisAngle(Vector3(0, 1, 0), -side * inward) *
                  Quaternion.axisAngle(Vector3(1, 0, 0), -fore)
            : Quaternion.identity();
        return [t.x, t.y, t.z, t.w];
      }

      return FacetClip(
        name: name,
        times: Float32List.fromList([0, 1]),
        rotations: {
          for (final j in facetJoints)
            j: Float32List.fromList([...q(j), ...q(j)]),
        },
        hips: Float32List.fromList([0, 1, 0, 0, 1, 0]),
        extras: {'label': name},
      );
    }

    for (final sex in RealisticSex.values) {
      Map<String, Object?> extras(String? beard) =>
          _json(
                exportRealisticBody(
                  RealisticDesign(
                    sex: sex,
                    outfit: ROutfit.of(sex),
                    clothes: {'beard': ?beard},
                  ),
                  clips: [
                    clip('hanging', 0, 0, 0),
                    for (var i = 0; i < 6; i++)
                      clip('crossed$i', 0.2 + i * 0.12, 1.5, 1.2),
                  ],
                  faces: false,
                  picture: 256,
                ).glb,
              )['extras']!
              as Map<String, Object?>;
      final e = extras('low_beard_long');
      final file = (e['fitMarkers']! as Map)['beard'] as Map;
      expect(file['beard'], 'low_beard_long');
      expect(file['blocks'], false);
      final clips = e['clips']! as Map;
      expect((clips['hanging'] as Map)['label'], 'hanging');
      expect(((clips['hanging'] as Map)['beardFit'] as Map)['marker'], 'green');
      final marked = (file['clips'] as Map).keys.toSet();
      expect(marked, isNotEmpty);
      expect(marked, isNot(contains('hanging')));
      for (final c in marked) {
        final fit = (clips[c] as Map)['beardFit'] as Map;
        expect(fit['marker'], isNot('green'));
        final hit = (fit['conflicts'] as List).single as Map;
        expect(hit['into'], 'beard');
        expect(hit['mm'], greaterThan(10));
      }
      // (None without one.)
      final none = extras(null);
      expect((none['fitMarkers'] as Map?)?['beard'], isNull);
      expect(((none['clips']! as Map)['crossed3'] as Map)['beardFit'], isNull);
    }
  });

  test('a moustache in any colour stays hair on her, not lips', () {
    // (Her lips are made up by what is redder than skin: a ginger moustache
    // is too.) Her upper lip with it against his.
    (double, double, double) under(RealisticSex sex) {
      final own = sex == RealisticSex.male ? RFaceLook.man : RFaceLook.woman;
      final d = RealisticDesign(
        sex: sex,
        outfit: ROutfit.of(sex),
        face: own.copyWith(moustache: true),
        colors: const {'beard': 0xFFB0562A},
        clothes: const {'beard': 'low_beard_big'},
      );
      final low = RealisticBody.build(d).ps2!;
      final pic = Ps2Picture.of(low, d.paintedFace, size: 512);
      const box = Ps2Model.faceBox;
      final k = 512 / PAtlas.size;
      var r = 0.0, g = 0.0, b = 0.0, n = 0;
      // (The most ginger of the texels about the mouth.)
      final found = <(double, double, double)>[];
      for (var y = (box.y * k).round(); y < (box.y + box.w) * k; y++) {
        for (var x = (box.x * k).round(); x < (box.x + box.w) * k; x++) {
          final i = (y * pic.width + x) * 4;
          final c = (
            pic.whole[i] + 0.0,
            pic.whole[i + 1] + 0.0,
            pic.whole[i + 2] + 0.0,
          );
          final fx = (x - box.x * k) / (box.w * k);
          final fy = (y - box.y * k) / (box.w * k);
          if ((fx - 0.5).abs() > 0.1 || fy < 0.25 || fy > 0.55) continue;
          found.add(c);
        }
      }
      found.sort((a, b) => (b.$1 - b.$3).compareTo(a.$1 - a.$3));
      for (final c in found.take(40)) {
        r += c.$1;
        g += c.$2;
        b += c.$3;
        n++;
      }
      return (r / n, g / n, b / n);
    }

    final his = under(RealisticSex.male), hers = under(RealisticSex.female);
    // ignore: avoid_print
    print('ZZ $his $hers');
    // (Ginger: far more red than blue, on both.)
    expect(hers.$1 - hers.$3, closeTo(his.$1 - his.$3, 25));
    expect(hers.$2 - hers.$3, closeTo(his.$2 - his.$3, 15));
  });
}
