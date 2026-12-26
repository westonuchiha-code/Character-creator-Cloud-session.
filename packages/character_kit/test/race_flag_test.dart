// The race flag: a chequered cloth on a thin pole, held in the right fist
// like a sword. It builds in every colourway and at its options' ends,
// its cloth is checks of its two cloth colours, it is carried by every
// base character, and all of it is in the exported file.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

WeaponDesign _flag([Map<String, double> options = const {}, String cw = '']) =>
    WeaponDesign('raceFlag', cw, '', const {}, options);

/// The .glb's JSON and its binary chunk.
(Map<String, Object?>, Uint8List) _chunks(Uint8List glb) {
  final d = ByteData.sublistView(glb);
  final n = d.getUint32(12, Endian.little);
  final json = jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
  final at = 20 + n;
  final m = d.getUint32(at, Endian.little);
  return (json.cast(), glb.sublist(at + 8, at + 8 + m));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('it is a held item of its own, black and white first', () {
    final t = weaponType('raceFlag')!;
    expect(t.carry, WeaponCarry.rightHand);
    expect(t.kind, WeaponKind.sword);
    expect(t.colourways.first.id, 'chequered');
    expect(t.colourways.length, greaterThanOrEqualTo(5));
    expect({for (final c in t.colourways) c.id}.length, t.colourways.length);
    // (Its checks: near white and near black.)
    int light(int c) => ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255);
    expect(light(t.colourways.first.main), greaterThan(680));
    expect(light(t.colourways.first.second), lessThan(110));
    expect(const WeaponDesign('raceFlag').label, 'Chequered race flag');
    expect(_flag().normalized.partAt(WeaponSlot.blade)!.id, 'flag');
  });

  test('a thin pole about as tall as its bearer, the cloth at its top', () {
    final m = buildWeaponModel(_flag())!;
    final b = m.mesh.bounds;
    // The pole runs along +z from the fist (the origin) to its knob.
    expect(b[5], inInclusiveRange(1.35, 1.6));
    final info = flagInfo(_flag())!;
    expect(info['poleLength'], closeTo(1.42, 1e-9));
    expect(info['checks'], [8, 6]);
    // The cloth: its pieces are the blade's 'cloth', and they fall to -y
    // from the pole's upper part; nothing of it past the pole's other
    // side or below the middle of the pole.
    final p = m.mesh.positions, ix = m.mesh.indices;
    var cloth = 0;
    var lowY = 0.0, highY = -double.infinity, lowZ = double.infinity;
    for (var t = 0; t < ix.length ~/ 3; t++) {
      final piece = m.pieces[m.trianglePieces[t]];
      if (piece.role != 'cloth') continue;
      cloth++;
      for (var k = 0; k < 3; k++) {
        final i = ix[t * 3 + k] * 3;
        lowY = math.min(lowY, p[i + 1]);
        highY = math.max(highY, p[i + 1]);
        lowZ = math.min(lowZ, p[i + 2]);
      }
    }
    // (Each check both sides, two triangles a side; and its rim along
    // the top, the foot and the fly end.)
    expect(cloth, 8 * 6 * 4 + (8 + 8 + 6) * 2);
    expect(highY, lessThan(0));
    expect(lowY, inInclusiveRange(-0.95, -0.4));
    expect(lowZ, greaterThan(b[5] * 0.25));
    expect(m.triangleCount, lessThan(700));
  });

  test('every colourway and every option at its ends builds', () {
    final t = weaponType('raceFlag')!;
    final part = weaponPart(WeaponSlot.blade, 'flag')!;
    for (final c in t.colourways) {
      expect(buildWeaponModel(_flag(const {}, c.id)), isNotNull, reason: c.id);
    }
    for (final o in part.options) {
      if (o.isChoice) continue;
      for (final v in [o.min, o.max]) {
        final m = buildWeaponModel(_flag({'blade.${o.id}': v}))!;
        final why = '${o.id} $v';
        expect(m.mesh.positions.every((x) => x.isFinite), isTrue, reason: why);
        final b = m.mesh.bounds;
        for (var k = 0; k < 3; k++) {
          expect(b[k + 3] - b[k], lessThan(2.2), reason: why);
        }
        expect(m.triangleCount, lessThan(1000), reason: why);
      }
    }
    // Hanging limp, the cloth is drawn in to the pole and sags; flying,
    // it stands out from it.
    double reach(double fly) {
      final b = buildWeaponModel(_flag({'blade.fly': fly}))!.mesh.bounds;
      return -b[1];
    }

    expect(reach(1), greaterThan(reach(0) + 0.25));
    expect(flagInfo(_flag({'blade.checks': 4}))!['checks'], [6, 4]);
    expect(flagInfo(const WeaponDesign('longSword')), isNull);
  });

  test('every base character carries it in the right fist', () async {
    for (final d in facetBaseDesigns) {
      final c = await instantiateFacet(
        FacetModel.holding(d.toSpec(), FacetLook.ps1, right: true),
      );
      final w = await instantiateWeapon(buildWeaponModel(_flag())!);
      attachWeapon(c, w);
      c.animate(0);
      Matrix4? at, hand;
      c.root.visit(Matrix4.identity(), (n, world) {
        if (identical(n, w.node)) at = world.clone();
        if (identical(n, c.joints['handR'])) hand = world.clone();
      });
      expect(at, isNotNull, reason: d.name);
      // Its grip is in the fist: within a hand's width of the hand joint.
      final off = at!.getTranslation() - hand!.getTranslation();
      expect(off.length, lessThan(0.16), reason: d.name);
      w.dispose();
      c.dispose();
    }
  });

  test('the exported file holds the flag, its cloth and its design', () {
    for (final cw in ['chequered', 'papaya']) {
      final d = _flag({'blade.fly': 0.2, 'blade.checks': 5}, cw);
      final m = buildWeaponModel(d)!;
      final (json, bin) = _chunks(exportGearGlb(d)!);
      final extras = json['extras'] as Map;
      expect(extras['type'], 'raceFlag');
      expect(extras['weaponKind'], 'sword');
      expect(extras['carry'], 'rightHand');
      expect(extras['holdNode'], 'grip');
      expect(extras['triangles'], m.triangleCount);
      // Its design reads back as the same flag.
      expect(WeaponDesign.fromJson((extras['design'] as Map).cast()), d);
      final flag = extras['flag'] as Map;
      expect(flag['fly'], closeTo(0.2, 1e-9));
      expect(flag['checks'], [7, 5]);
      expect(flag['poleAlong'], '+Z');
      // A grip node to hold it by.
      final nodes = (json['nodes'] as List).cast<Map>();
      expect(
        nodes.any((n) => (n['extras'] as Map?)?['attach'] == 'grip_R'),
        isTrue,
      );
      // Every triangle is in the file, and it reaches as far as the
      // built flag does (the pole along +Z).
      final acc = (json['accessors'] as List).cast<Map>();
      final views = (json['bufferViews'] as List).cast<Map>();
      final prims =
          ((json['meshes'] as List).first as Map)['primitives'] as List;
      var tris = 0;
      var top = 0.0;
      for (final p in prims.cast<Map>()) {
        tris += (acc[p['indices'] as int]['count'] as int) ~/ 3;
        final pos = acc[(p['attributes'] as Map)['POSITION'] as int];
        top = math.max(top, ((pos['max'] as List)[2] as num).toDouble());
        final v = views[pos['bufferView'] as int];
        expect(
          (v['byteOffset'] as int? ?? 0) + (v['byteLength'] as int),
          lessThanOrEqualTo(bin.length),
        );
      }
      expect(tris, m.triangleCount);
      expect(top, closeTo(m.mesh.bounds[5], 1e-4));
      // The picture page (the colourway's colours) is in it.
      expect((json['images'] as List).length, 1);
    }
  });
}
