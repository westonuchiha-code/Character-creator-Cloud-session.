import 'dart:math' as math;
import 'dart:convert';

import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a weapon design reads back as it was saved', () {
    for (final t in weaponTypes) {
      for (final c in t.colourways) {
        final d = WeaponDesign(t.id, c.id, 'My ${c.label}');
        final back = WeaponDesign.fromJson(jsonDecode(jsonEncode(d.toJson())));
        expect(back, d);
        expect(back!.label, 'My ${c.label}');
        expect(d.toJson()['kind'], WeaponDesign.kind);
      }
    }
    // Built-ins are named by their colourway and type.
    expect(const WeaponDesign('kiteShield', 'moss').label, 'Moss kite shield');
    // An old file without kind or name still reads; others do not.
    expect(
      WeaponDesign.fromJson({'type': 'shortSword', 'colourway': 'ember'}),
      const WeaponDesign('shortSword', 'ember'),
    );
    expect(WeaponDesign.fromJson({'type': 'axe'}), isNull);
    expect(
      WeaponDesign.fromJson({'kind': 'ride', 'type': 'shortSword'}),
      isNull,
    );
    for (final t in weaponTypes) {
      expect(buildWeaponModel(WeaponDesign(t.id)), isNotNull);
    }
  });

  test('the registry: kinds, ids, colourways and old saves', () {
    // The first saves' ids stay valid, in every colourway they had.
    for (final (id, cws) in const [
      ('shortSword', ['steel', 'ember', 'jade', 'candy']),
      ('longSword', ['knight', 'dusk', 'sunforge', 'glacier']),
      ('roundShield', ['crest', 'lagoon', 'plum', 'hornet']),
      ('kiteShield', ['royal', 'wildfire', 'orchid', 'moss']),
    ]) {
      for (final c in cws) {
        final d = WeaponDesign.fromJson({
          'kind': 'weapon',
          'type': id,
          'colourway': c,
          'name': 'Old',
        });
        expect(d, WeaponDesign(id, c, 'Old'));
        expect(d!.weaponTypeOf!.colourway(c).id, c);
      }
    }
    final ids = weaponTypes.map((t) => t.id).toList();
    expect(ids.toSet().length, ids.length, reason: 'ids are unique');
    final swords = weaponTypesOf(WeaponKind.sword);
    final shields = weaponTypesOf(WeaponKind.shield);
    expect(swords.length, greaterThanOrEqualTo(12));
    expect(shields.length, greaterThanOrEqualTo(15));
    final vapes = weaponTypesOf(WeaponKind.vape);
    final brushes = weaponTypesOf(WeaponKind.brush);
    final sticks = weaponTypesOf(WeaponKind.stick);
    final guns = weaponTypesOf(WeaponKind.gun);
    expect(guns.length, greaterThanOrEqualTo(5));
    expect(
      swords.length +
          shields.length +
          vapes.length +
          brushes.length +
          sticks.length +
          guns.length,
      weaponTypes.length,
    );
    for (final t in brushes) {
      expect(t.carry, WeaponCarry.rightHand, reason: t.id);
    }
    for (final t in swords) {
      expect(t.carry, WeaponCarry.rightHand, reason: t.id);
      expect(t.settles, isFalse, reason: t.id);
    }
    for (final t in shields) {
      expect(t.carry, WeaponCarry.leftForearm, reason: t.id);
    }
    expect(weaponType('kiteShield')!.settles, isTrue);
    expect(weaponType('pavise')!.settles, isTrue);
    for (final t in weaponTypes) {
      final cids = t.colourways.map((c) => c.id).toList();
      expect(cids.toSet().length, cids.length, reason: t.id);
      expect(t.colourways.length, greaterThanOrEqualTo(3), reason: t.id);
      for (final c in t.colourways) {
        final m = buildWeaponModel(WeaponDesign(t.id, c.id))!;
        // Small enough for the PS1 look, and every corner a number.
        // (A shield carries its straps or battens on the back.)
        expect(m.triangleCount, inInclusiveRange(40, 800), reason: t.id);
        expect(m.mesh.positions.every((v) => v.isFinite), isTrue);
        expect(m.mesh.uvs.every((v) => v >= 0 && v <= 1), isTrue, reason: t.id);
        expect(m.page.length, WeaponModel.pageW * WeaponModel.pageH);
      }
      // Colourways change the page, not the mesh.
      final a = buildWeaponModel(WeaponDesign(t.id, t.colourways[0].id))!;
      final b = buildWeaponModel(WeaponDesign(t.id, t.colourways[1].id))!;
      expect(a.mesh.positions, b.mesh.positions, reason: t.id);
      expect(a.page, isNot(b.page), reason: t.id);
    }
  });

  test('a shield is strapped to the fore arm, facing out from it', () async {
    final s = facetBaseDesigns.first.toSpec();
    final c = await instantiateFacet(FacetModel.holding(s, FacetLook.ps1));
    for (final id in ['roundShield', 'pavise']) {
      final w = await instantiateWeapon(buildWeaponModel(WeaponDesign(id))!);
      attachWeapon(c, w);
      c.animate(0);
      var worlds = <Node, Matrix4>{};
      c.root.visit(Matrix4.identity(), (n, m) => worlds[n] = m.clone());
      var normal = worlds[w.node]!.getRotation().transform(Vector3(1, 0, 0))
        ..normalize();
      // (The figure faces +z, its left is +x: the arm hangs, the outside
      // of the fore arm is to the left.)
      expect(normal.x, greaterThan(0.9), reason: '$id faces out to the side');
      // The fore arm turned so its outside is to the front (a guard):
      // the shield turns with it.
      final arm = c.joints['lowerArmL']!;
      arm.rotation = Quaternion.axisAngle(Vector3(0, 1, 0), -math.pi / 2);
      c.animate(0);
      worlds = <Node, Matrix4>{};
      c.root.visit(Matrix4.identity(), (n, m) => worlds[n] = m.clone());
      normal = worlds[w.node]!.getRotation().transform(Vector3(1, 0, 0))
        ..normalize();
      expect(normal.z, greaterThan(0.9), reason: '$id faces the front');
      arm.rotation = Quaternion.identity();
      c.animate(0);
      worlds = <Node, Matrix4>{};
      c.root.visit(Matrix4.identity(), (n, m) => worlds[n] = m.clone());
      if (id == 'pavise') {
        final down = worlds[w.node]!.getRotation().transform(Vector3(0, -1, 0))
          ..normalize();
        expect(down.y, lessThan(-0.8), reason: 'its point hangs down');
      }
      w.dispose();
    }
    c.dispose();
  });

  test('a character saves with and without weapons', () {
    final plain = facetBaseDesigns.first;
    final j = plain.toJson();
    expect(j.containsKey('weapons'), isFalse, reason: 'old files unchanged');
    final back = CharacterDesign.fromJson(jsonDecode(jsonEncode(j)));
    expect(back.rightHand, isNull);
    expect(back.leftArm, isNull);

    const sword = WeaponDesign('longSword', 'dusk', 'Night edge');
    const shield = WeaponDesign('roundShield', 'plum');
    final armed = plain
        .withWeapon(WeaponCarry.rightHand, sword)
        .withWeapon(WeaponCarry.leftForearm, shield);
    expect(armed.validate(), isEmpty);
    final read = CharacterDesign.fromJson(
      jsonDecode(jsonEncode(armed.toJson())),
    );
    expect(read.rightHand, sword);
    expect(read.leftArm, shield);
    expect(jsonEncode(read.toJson()), jsonEncode(armed.toJson()));

    // Changing something else keeps them; taking one off leaves the other.
    expect(armed.copyWith(hair: plain.hair).rightHand, sword);
    expect(armed.withoutOuter.leftArm, shield);
    final one = armed.withWeapon(WeaponCarry.rightHand, null);
    expect(one.rightHand, isNull);
    expect(one.leftArm, shield);

    // A shield in the hand is wrong (and is dropped when read).
    final wrong = plain.withWeapon(WeaponCarry.rightHand, shield);
    expect(wrong.validate(), isNotEmpty);
    expect(
      CharacterDesign.fromJson(jsonDecode(jsonEncode(wrong.toJson())))
          .rightHand,
      isNull,
    );
  });

  test('the ray gun is no weapon: old saves load, a desk toy remains', () {
    // (The owner, 2026-12-20: not a usable item.)
    expect(weaponType('rayGun'), isNull);
    expect(weaponTypes.map((t) => t.id), isNot(contains('rayGun')));
    expect(weaponPart(WeaponSlot.body, 'rayGun'), isNull);
    expect(WeaponDesign.fromJson({'kind': 'weapon', 'type': 'rayGun'}), isNull);
    // A character saved holding one loads with an empty hand.
    final plain = facetBaseDesigns.first;
    final j = plain.toJson()
      ..['weapons'] = {
        'right': {'kind': 'weapon', 'type': 'rayGun', 'colourway': 'candy'},
        'left': const WeaponDesign('roundShield', 'plum').toJson(),
      };
    final back = CharacterDesign.fromJson(jsonDecode(jsonEncode(j)));
    expect(back.rightHand, isNull);
    expect(back.leftArm, const WeaponDesign('roundShield', 'plum'));
    // A wand saved with its body builds with its own body.
    final pen = WeaponDesign.fromJson({
      'kind': 'weapon',
      'type': 'steelPen',
      'parts': {'body': 'rayGun'},
    })!;
    expect(pen.partAt(WeaponSlot.body)!.id, 'pen');
    expect(pen.normalized.parts, isEmpty);
    expect(
      buildWeaponModel(pen)!.triangleCount,
      buildWeaponModel(const WeaponDesign('steelPen'))!.triangleCount,
    );
    // The desk toy (item_kit) is the ray gun as it was made.
    for (final c in deskRayGunColourways) {
      final m = buildDeskRayGun(c.id);
      expect(m.colors.id, c.id);
      expect(m.triangleCount, greaterThan(200));
      expect(m.clear, isNotEmpty, reason: 'its glass barrel');
    }
    expect(buildDeskRayGun('nope').colors.id, deskRayGunColourways.first.id);
  });

  test('the newer vape glass, bodies and presets build and export', () {
    WeaponDesign v(Map<String, String> parts, Map<String, double> o) =>
        WeaponDesign('steelPen', '', '', parts, o).normalized;
    final designs = <String, WeaponDesign>{
      for (final c in const ['skull', 'heart', 'capsule', 'flask'])
        for (final n in const [1.0, 3.0])
          '$c x$n': v({'cart': c}, {'cart.count': n, 'cart.inside': 5}),
      for (final b in const ['cup', 'banana', 'guitar', 'boxSide', 'flip'])
        for (final n in const [1.0, 3.0])
          '$b x$n': v({'body': b, 'screen': 'large'}, {'cart.count': n}),
      'flip closed': v({'body': 'flip'}, {'body.lid': 1}),
      'hex buttons': v({'buttons': 'hex'}, {'buttons.count': 3}),
      'bar buttons': v({'buttons': 'bars'}, {'buttons.count': 2}),
      'flames': v({}, {'body.finish': 9}),
      for (final id in const ['bobaCup', 'axeWand', 'skullBox'])
        id: WeaponDesign(id),
      // The all-in-ones, pod, tanks and mouthpieces from the shop photos.
      for (final c in const ['clearo', 'bubble', 'rebuild', 'caged'])
        for (final n in const [1.0, 3.0])
          '$c x$n': v({'cart': c}, {'cart.count': n, 'cart.metalFinish': 1}),
      for (final b in const ['pill', 'tallSquare', 'slimFlat', 'pod'])
        for (final n in const [1.0, 3.0])
          '$b x$n': v({'body': b, 'screen': 'large'}, {'cart.count': n}),
      for (final t in const ['wood', 'knurled', 'ceramic', 'slim'])
        for (final f in const [0.0, 1.0, 2.0])
          '$t finish $f': v({'tip': t}, {'tip.finish': f}),
      'fade': v({}, {'body.finish': 10}),
      for (final id in const [
        'goldPill',
        'fadeTower',
        'whiteStick',
        'pastelPod',
      ])
        id: WeaponDesign(id),
    };
    for (final MapEntry(key: name, value: d) in designs.entries) {
      final m = buildWeaponModel(d)!;
      expect(m.triangleCount, greaterThan(40), reason: name);
      expect(m.mesh.positions.every((x) => x.isFinite), isTrue, reason: name);
      final glb = exportGearGlb(d);
      expect(glb, isNotNull, reason: name);
      final json = exportGearGlbInfo(d)!.json;
      final extras = json['extras'] as Map;
      // Held by its grip at the origin; its slots carried along.
      expect(extras['holdNode'], 'grip', reason: name);
      expect(
        extras['slots'],
        d.option(WeaponSlot.cart, vapeSlotsOption).round(),
      );
    }
    // The presets stay in the budget.
    for (final id in const [
      'bobaCup',
      'axeWand',
      'skullBox',
      'goldPill',
      'fadeTower',
      'whiteStick',
      'pastelPod',
    ]) {
      expect(
        buildWeaponModel(WeaponDesign(id))!.triangleCount,
        lessThanOrEqualTo(800),
        reason: id,
      );
    }
    // Every body with every cartridge, one to three of them, stays in the
    // budget: as they come, and with the heaviest choices besides
    // (ribbed glass with bubbles, a see-through body, every vent, ring
    // and button, the biggest tip, port and trim).
    final clearBody =
        weaponPartsOf(WeaponSlot.body).first.option('material')!.labels.length -
        1.0;
    for (final body in weaponPartsOf(WeaponSlot.body)) {
      for (final cart in weaponPartsOf(WeaponSlot.cart)) {
        for (final count in const [1.0, 2.0, 3.0]) {
          for (final heavy in const [false, true]) {
            final d = WeaponDesign(
              'steelPen',
              '',
              '',
              {
                'body': body.id,
                'cart': cart.id,
                if (heavy) ...{'tip': 'drip', 'port': 'barrel', 'trim': 'both'},
              },
              {
                'cart.count': count,
                if (heavy) ...{
                  'cart.surface': 2,
                  'cart.inside': 5,
                  'body.material': clearBody,
                  'body.vents': 6,
                  'body.rings': 4,
                  'body.cap': 2,
                  'buttons.count': 3,
                },
              },
            ).normalized;
            expect(
              buildWeaponModel(d)!.triangleCount,
              lessThanOrEqualTo(vapeTriangleBudget),
              reason: '${body.id} ${cart.id} x$count${heavy ? ' heavy' : ''}',
            );
          }
        }
      }
    }
    // An all-in-one holds its own oil: more slots hang nothing on it (the
    // slots stay the game's).
    for (final b in const ['pill', 'tallSquare', 'slimFlat', 'pod']) {
      expect(
        buildWeaponModel(designs['$b x3.0']!)!.triangleCount,
        buildWeaponModel(designs['$b x1.0']!)!.triangleCount,
        reason: b,
      );
      expect(vapeSlots(designs['$b x3.0']!), 3, reason: b);
    }
    // A closed flip-top hides its cartridge; open, it shows.
    expect(
      buildWeaponModel(designs['flip closed']!)!.triangleCount,
      lessThan(buildWeaponModel(designs['flip x1.0']!)!.triangleCount),
    );
  });
}
