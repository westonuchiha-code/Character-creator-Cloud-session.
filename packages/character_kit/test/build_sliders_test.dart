// The bust, belly and muscle sliders (BodyTweaks): what each does to a
// body's rings, on the base set's characters and the realistic bodies
// alike, and that an exported .glb carries both the sliders (its design)
// and the changed shape.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

/// The corners of every mesh of a .glb (x, y, z each), and its extras.
(List<List<double>>, Map) _read(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  final len = d.getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + len))) as Map;
  final bin = ByteData.sublistView(glb, 20 + len + 8);
  final out = <List<double>>[];
  final seen = <int>{};
  for (final m in (json['meshes'] as List).cast<Map>()) {
    for (final p in (m['primitives'] as List).cast<Map>()) {
      final i = (p['attributes'] as Map)['POSITION'] as int;
      if (!seen.add(i)) continue;
      final a = (json['accessors'] as List)[i] as Map;
      final v = (json['bufferViews'] as List)[a['bufferView'] as int] as Map;
      final at =
          (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
      final step = v['byteStride'] as int? ?? 12;
      for (var k = 0; k < (a['count'] as int); k++) {
        out.add([
          for (var c = 0; c < 3; c++)
            bin.getFloat32(at + k * step + c * 4, Endian.little),
        ]);
      }
    }
  }
  return (out, json['extras'] as Map);
}

/// The furthest forward, the furthest back and the widest of the corners
/// between two heights, within [reach] of the body's middle line (a
/// low-poly chest is flat between corners well out from the middle).
({double front, double back, double wide}) _band(
  List<List<double>> at,
  double from,
  double to, {
  double reach = 0.13,
}) {
  var front = -9.0, back = 9.0, wide = 0.0;
  for (final p in at) {
    if (p[1] < from || p[1] > to) continue;
    if (p[0].abs() > wide) wide = p[0].abs();
    if (p[0].abs() > reach) continue;
    if (p[2] > front) front = p[2];
    if (p[2] < back) back = p[2];
  }
  return (front: front, back: back, wide: wide);
}

void main() {
  test('the three sliders are sliders like the others', () {
    for (final id in ['bust', 'belly', 'muscle']) {
      expect(BodyTweaks.ids, contains(id));
      expect(BodyTweaks.labels[id], isNotNull);
      final t = const BodyTweaks().withValue(id, 0.6);
      expect(t[id], 0.6);
      expect(t.toJson(), {id: 0.6});
      expect(BodyTweaks.fromJson(t.toJson())[id], 0.6);
      expect(BodyTweaks.fromJson({id: 5})[id], BodyTweaks.max);
    }
    expect(const BodyTweaks().isIdentity, isTrue);
    expect(const BodyTweaks(belly: 0.1).isIdentity, isFalse);
    // A design made before them reads as it was.
    expect(BodyTweaks.fromJson({'hips': 0.5}).values, {
      ...const BodyTweaks().values,
      'hips': 0.5,
    });
  });

  final bodies = <String, (FacetSpec, FacetSpec Function(BodyTweaks))>{
    for (final d in facetBaseDesigns)
      'base set ${d.body}': (d.toSpec(), (t) => d.copyWith(tweaks: t).toSpec()),
    for (final sex in RealisticSex.values)
      'realistic ${sex.name}': (
        realisticBase(sex),
        (t) => RealisticDesign(sex: sex, tweaks: t).spec,
      ),
  };

  for (final MapEntry(key: name, value: (base, of)) in bodies.entries) {
    test('$name: each slider changes its own part of the rings', () {
      TorsoRing near(FacetSpec s, double y) =>
          s.torso.reduce((a, b) => (a.y - y).abs() <= (b.y - y).abs() ? a : b);
      int at(double y) => base.torso.indexOf(near(base, y));
      final chest = at(base.chestY + 0.37 * (base.shoulderY - base.chestY));
      final belly = at(base.hipsY + 0.3 * (base.chestY - base.hipsY));
      final none = of(const BodyTweaks());
      for (var i = 0; i < base.torso.length; i++) {
        expect(none.torso[i].front, closeTo(base.torso[i].front, 1e-12));
      }

      // The bust: the chest's front out and in, its back and width kept.
      final more = of(const BodyTweaks(bust: 1));
      final less = of(const BodyTweaks(bust: -1));
      expect(
        more.torso[chest].front,
        greaterThan(base.torso[chest].front * 1.15),
      );
      expect(less.torso[chest].front, lessThan(base.torso[chest].front * 0.95));
      expect(more.torso[chest].back, closeTo(base.torso[chest].back, 1e-9));
      expect(more.torso[chest].w, closeTo(base.torso[chest].w, 1e-9));
      expect(more.torso.first.front, closeTo(base.torso.first.front, 1e-9));

      // The belly: its front and width out and in; the shoulders kept.
      final big = of(const BodyTweaks(belly: 1));
      final flat = of(const BodyTweaks(belly: -1));
      expect(
        big.torso[belly].front,
        greaterThan(base.torso[belly].front * 1.25),
      );
      expect(big.torso[belly].w, greaterThan(base.torso[belly].w * 1.05));
      expect(flat.torso[belly].front, lessThan(base.torso[belly].front));
      expect(flat.torso[belly].w, lessThan(base.torso[belly].w));
      expect(big.torso.last.front, closeTo(base.torso.last.front, 1e-9));
      expect(big.shoulderX, closeTo(base.shoulderX, 1e-9));

      // The muscle: arms, thighs, chest, neck and shoulders; the wrists,
      // the ankles and the joints' heights kept.
      final strong = of(const BodyTweaks(muscle: 1));
      final slight = of(const BodyTweaks(muscle: -1));
      int nearT(List<LimbRing> rings, double t) {
        var best = 0;
        for (var i = 1; i < rings.length; i++) {
          if ((rings[i].t - t).abs() < (rings[best].t - t).abs()) best = i;
        }
        return best;
      }

      final upper = nearT(base.arm, 0.5);
      expect(strong.arm[upper].rx, greaterThan(base.arm[upper].rx * 1.15));
      expect(slight.arm[upper].rx, lessThan(base.arm[upper].rx * 0.85));
      expect(strong.arm.last.rx, closeTo(base.arm.last.rx, 1e-9));
      final thigh = nearT(base.leg, 0.4);
      expect(strong.leg[thigh].rx, greaterThan(base.leg[thigh].rx * 1.08));
      final ankle = nearT(base.leg, 2);
      expect(strong.leg[ankle].rx, lessThan(base.leg[ankle].rx * 1.05));
      expect(strong.torso[chest].w, greaterThan(base.torso[chest].w * 1.04));
      expect(strong.neckR, greaterThan(base.neckR * 1.05));
      expect(strong.shoulderX, greaterThan(base.shoulderX));
      // (The height the body stands at with no slider moved: a build
      // slider never changes it.)
      expect(strong.height, closeTo(of(const BodyTweaks()).height, 1e-9));
      expect(strong.kneeY, closeTo(base.kneeY, 1e-9));
    });
  }

  test('a base set character\'s .glb carries the sliders and the shape', () {
    for (final design in [junoDesign, keiDesign, boDesign]) {
      final s = design.toSpec();
      List<List<double>> corners(BodyTweaks t) {
        final d = design.copyWith(tweaks: t);
        final glb = exportFacetGlb(
          FacetModel.build(d.toSpec()),
          design: d.toJson(),
          faces: false,
        );
        final (at, extras) = _read(glb);
        expect(
          CharacterDesign.fromJson(
            (extras['design'] as Map).cast<String, Object?>(),
          ).tweaks.values,
          t.values,
          reason: design.name,
        );
        return at;
      }

      final base = corners(const BodyTweaks());
      final chest = (s.spineY + 0.02, s.shoulderY - 0.02);
      final waist = (s.hipsY - 0.03, s.spineY + 0.3 * (s.chestY - s.spineY));
      final busty = _band(
        corners(const BodyTweaks(bust: 1)),
        chest.$1,
        chest.$2,
      );
      final round = _band(
        corners(const BodyTweaks(belly: 1)),
        waist.$1,
        waist.$2,
      );
      expect(
        busty.front,
        greaterThan(_band(base, chest.$1, chest.$2).front + 0.008),
        reason: design.name,
      );
      expect(
        busty.back,
        closeTo(_band(base, chest.$1, chest.$2).back, 0.004),
        reason: design.name,
      );
      expect(
        round.front,
        greaterThan(_band(base, waist.$1, waist.$2).front + 0.012),
        reason: design.name,
      );
      // (The muscle: the upper arms out to the sides are thicker, so the
      // chest's band is wider at the arms.)
      final strong = _band(
        corners(const BodyTweaks(muscle: 1)),
        chest.$1 - 0.1,
        chest.$2,
      );
      expect(
        strong.wide,
        greaterThan(_band(base, chest.$1 - 0.1, chest.$2).wide + 0.004),
        reason: design.name,
      );
    }
  });

  test('a realistic body\'s .glb carries the sliders and the shape', () {
    for (final sex in RealisticSex.values) {
      final s = realisticBase(sex);
      List<List<double>> corners(BodyTweaks t) {
        final d = RealisticDesign(sex: sex, tweaks: t);
        final glb = exportRealisticBody(
          d,
          faces: false,
          picture: 256,
          fine: 1,
        ).glb;
        expect(realisticGlbDesign(glb)!.tweaks.values, t.values);
        return _read(glb).$1;
      }

      final base = corners(const BodyTweaks());
      final chest = (s.spineY + 0.02, s.shoulderY - 0.02);
      final waist = (s.hipsY - 0.03, s.spineY + 0.3 * (s.chestY - s.spineY));
      final b0 = _band(base, chest.$1, chest.$2);
      final w0 = _band(base, waist.$1, waist.$2);
      final busty = _band(
        corners(const BodyTweaks(bust: 1)),
        chest.$1,
        chest.$2,
      );
      final flat = _band(
        corners(const BodyTweaks(bust: -1)),
        chest.$1,
        chest.$2,
      );
      final round = _band(
        corners(const BodyTweaks(belly: 1)),
        waist.$1,
        waist.$2,
      );
      expect(busty.front, greaterThan(b0.front + 0.015), reason: sex.name);
      expect(flat.front, lessThan(b0.front - 0.004), reason: sex.name);
      expect(busty.back, closeTo(b0.back, 0.003), reason: sex.name);
      expect(round.front, greaterThan(w0.front + 0.025), reason: sex.name);
      expect(round.back, closeTo(w0.back, 0.008), reason: sex.name);
    }
  });

  test("the woman's head starts at 91%, her body as it was", () {
    final base = realisticBase(RealisticSex.female);
    final s = const RealisticDesign(sex: RealisticSex.female).spec;
    expect(s.head.height, closeTo(base.head.height * 0.91, 1e-9));
    // (Only the head: she is shorter by what it lost, nothing else moved.)
    expect(s.height, closeTo(base.height - base.head.height * 0.09, 1e-9));
    expect(s.hipsY, closeTo(base.hipsY, 1e-9));
    expect(s.shoulderY, closeTo(base.shoulderY, 1e-9));
    expect(s.shoulderX, closeTo(base.shoulderX, 1e-9));
    // The head slider still goes either side of it.
    final big = const RealisticDesign(
      sex: RealisticSex.female,
      proportions: Proportions(head: 1.1),
    ).spec;
    expect(big.head.height, closeTo(base.head.height * 0.91 * 1.1, 1e-9));
    // The man is as he was.
    final man = const RealisticDesign().spec;
    final manBase = realisticBase(RealisticSex.male);
    expect(man.head.height, manBase.head.height);
    expect(man.height, manBase.height);
  });
}
