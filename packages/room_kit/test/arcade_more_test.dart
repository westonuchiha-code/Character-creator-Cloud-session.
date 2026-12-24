// The arcade's and the lobby's other machines (the cash machine, the bill
// changer, the light-gun cabinets, the claw machines, the tray bin, the
// brick pillar, the uprights, the drivers, the twin racer, the cockpit
// sim, the car-back racers and the kiddie rides): each in the catalogue
// with its tags, and read back
// from a room's exported .glb: its node, states, seats, moving parts and
// their data, lit and unlit parts, the attract look, its art slots.
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

const _plain = ['acAtm', 'acBillChanger', 'acTrayBin', 'acBrickPillar'];
const _families = [
  'acGunPlain',
  'acClawGlass',
  'acUprightWide',
  'acOffroad',
  'acGunTall',
  'acClawCandy',
  'acClawSquat',
  'acClawTwin',
  'acUprightSlim',
  'acCandyCab',
  'acUprightDriver',
  'acBucketDriver',
  'acTwinRacer',
  'acCockpitSim',
];

List<String> _ids() => [
  ..._plain,
  for (final f in _families)
    for (final s in arcadeArtSets) '$f${s[0].toUpperCase()}${s.substring(1)}',
  for (final t in roomObjects)
    if (t.id.startsWith('acCarBack') || t.id.startsWith('acKiddie')) t.id,
];

/// The .glb of a room with one [id] in it (in state [value], look
/// [alt]), as its JSON.
Map<String, Object?> _export(String id, {String? value, bool alt = false}) {
  final t = roomObjectType(id)!;
  final (d, why) = placeObject(
    RoomDesign(name: 'One', width: t.w + 4, depth: t.d + 4),
    id,
    2,
    2,
    0,
  );
  expect(why, isNull, reason: id);
  // (A state's value sets its flags: on while it glows.)
  var o = d!.objects.single;
  if (value != null) o = o.withValue(value);
  if (alt) o = o.copyWith(state: {...o.state, 'alt': true});
  final room = d.copyWith(objects: [o]);
  final glb = exportRoomGlb(room, look: FacetLook.clean);
  final len = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + len)))
      as Map<String, Object?>;
}

List<Map<String, Object?>> _nodes(Map<String, Object?> json) =>
    (json['nodes']! as List).cast<Map<String, Object?>>();

Map<String, Object?> _extras(Map<String, Object?> json, String name) =>
    _nodes(json).firstWhere((n) => n['name'] == name)['extras']!
        as Map<String, Object?>;

Set<String> _images(Map<String, Object?> json) => {
  for (final i in (json['images'] as List? ?? const []).cast<Map>())
    '${i['name']}'.replaceFirst('tex:', ''),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every new machine is in the catalogue, within its cells', () {
    final ids = _ids();
    // (A car-back racer of each art set and a kiddie ride for each paint:
    // the roadster's three, two each of the others'.)
    expect(
      ids.where((i) => i.startsWith('acCarBack')).length,
      carBackColourways.length * arcadeArtSets.length,
    );
    expect(carBackColourways.map((c) => c.$3).toSet(), {
      'roadster',
      'hotHatch',
      'retroCoupe',
    });
    expect(
      ids.where((i) => i.startsWith('acKiddie')).length,
      kiddieColourways.length,
    );
    expect(kiddieColourways.map((c) => c.$3).toSet(), {
      'roadster',
      'kei4x4',
      'keiTruck',
    });
    for (final id in ids) {
      final t = roomObjectType(id);
      expect(t, isNotNull, reason: id);
      expect(t!.group, 'Arcade', reason: id);
      final k = t.shape();
      expect(k.parts, isNotEmpty, reason: id);
      for (final s in t.tags.seats) {
        if (s.part != null) {
          expect(k.moving.containsKey(s.part), isTrue, reason: id);
        }
      }
    }
  });

  test('colourways: bold ones and at most one muted, each changing it', () {
    for (final id in _ids()) {
      final t = roomObjectType(id)!;
      final ways = colourwaysOf(t);
      if (id.startsWith('acCarBack') || id.startsWith('acKiddie')) {
        // (A car's paint is its own colourway: a type each.)
        expect(colourSlotsOf(t), isEmpty, reason: id);
        continue;
      }
      expect(ways.length, 5, reason: id);
      expect(ways.where((w) => w.muted).length, 1, reason: id);
      final slots = {for (final s in colourSlotsOf(t)) s.name};
      final own = t.shape();
      int tint(ShapeKit k) => Object.hashAll([
        for (final p in k.parts) Object.hash(p.colour, p.tex),
      ]);
      for (final w in ways.skip(1)) {
        expect(w.colours.keys.toSet(), slots, reason: '$id ${w.id}');
        final k = colouredShape(t, w.id);
        expect(k.parts.length, own.parts.length, reason: id);
        expect(tint(k), isNot(tint(own)), reason: '$id ${w.id}');
        for (final p in k.parts) {
          if (p.tex != null) {
            expect(roomTexture(p.tex!), isNotNull, reason: '$id ${p.tex}');
          }
        }
      }
    }
  });

  test('the .glb carries every machine: node, states, seats, art', () {
    for (final id in _ids()) {
      final t = roomObjectType(id)!;
      final json = _export(id);
      final o = _nodes(json)
          .firstWhere((n) => (n['extras'] as Map?)?['object'] == id);
      final e = o['extras']! as Map<String, Object?>;
      expect(e['label'], t.label, reason: id);
      if (t.tags.states.isNotEmpty) {
        expect(e['states'], t.tags.states, reason: id);
      }
      final logic = e['logic']! as Map;
      if (t.tags.seats.isNotEmpty) {
        expect(
          ((logic['seat']! as Map)['spots']! as List).length,
          t.tags.seats.length,
          reason: id,
        );
      }
      final sw = e['switch'] as Map?;
      if (t.tags.light != null || t.tags.ride != null) {
        expect(sw?['glowIn'], isNotEmpty, reason: id);
      }
      if (t.tags.swap != null) {
        final looks = (sw!['looks']! as List).cast<Map>();
        expect([for (final l in looks) l['name']], ['original', 'attract']);
        final names = {for (final n in _nodes(json)) n['name']};
        for (final l in looks) {
          expect(names, contains(l['node']), reason: id);
        }
      }
    }
  });

  test('art slots: the screens, attract screens, marquees and sides', () {
    final gun = _images(_export('acGunPlainBlank', value: 'on'));
    expect(
      gun,
      containsAll([
        'ac_gun_screen_blank',
        'ac_gun_attract_blank',
        'ac_gun_marquee_blank',
        'ac_gun_panel_blank',
        'ac_gun_side_blank',
      ]),
    );
    expect(
      _images(_export('acGunPlainBlank', value: 'broken')),
      contains('ac_gun_broken_blank'),
    );
    expect(
      _images(_export('acUprightWideBlank', value: 'on')),
      containsAll(['ac_uw_screen_blank', 'ac_uw_attract_blank']),
    );
    expect(
      _images(_export('acOffroadBlank', value: 'on')),
      containsAll(['ac_or_screen_blank', 'ac_or_marquee_blank']),
    );
    expect(
      _images(_export('acClawGlassBlank', value: 'on')),
      containsAll([
        'ac_clg_marquee_blank',
        'ac_clg_front_blank',
        'ac_clg_side_blank',
        'ac_led_party',
      ]),
    );
    expect(_images(_export('acAtm', value: 'on')), contains('ac_atm_sign'));
    expect(
      _images(_export('acAtm', value: 'broken')),
      contains('ac_atm_broken_blank'),
    );
    expect(_images(_export('acBrickPillar')), contains('ac_brick'));
    final back = _images(_export('acCarBackTangerineBlank', value: 'on'));
    expect(back, contains('ac_cb_screen_blank'));
    expect(back.where((i) => i.startsWith('ac_car_roadster_')), isNotEmpty);
    // (Each car body's own pages go with its machines.)
    for (final (id, body) in [
      ('acCarBackHatchGrapeBlank', 'hotHatch'),
      ('acCarBackCoupeLemonBlank', 'retroCoupe'),
      ('acKiddieJeepTangerine', 'kei4x4'),
      ('acKiddieTruckMint', 'keiTruck'),
    ]) {
      expect(
        _images(_export(id)).where((i) => i.startsWith('ac_car_${body}_')),
        isNotEmpty,
        reason: id,
      );
    }
    for (final (id, slot) in [
      ('acGunTallBlank', 'ac_gt'),
      ('acUprightSlimBlank', 'ac_us'),
      ('acCandyCabBlank', 'ac_cc'),
      ('acUprightDriverBlank', 'ac_ud'),
      ('acBucketDriverBlank', 'ac_bd'),
      ('acTwinRacerBlank', 'ac_tw'),
      ('acCockpitSimBlank', 'ac_ckp'),
    ]) {
      expect(
        _images(_export(id, value: 'on')),
        containsAll([
          '${slot}_screen_blank',
          '${slot}_attract_blank',
          '${slot}_marquee_blank',
        ]),
        reason: id,
      );
      expect(
        _images(_export(id, value: 'broken')),
        contains('${slot}_broken_blank'),
        reason: id,
      );
    }
    for (final slot in ['ac_cnd', 'ac_sqt', 'ac_twn']) {
      final id = switch (slot) {
        'ac_cnd' => 'acClawCandyBlank',
        'ac_sqt' => 'acClawSquatBlank',
        _ => 'acClawTwinBlank',
      };
      expect(
        _images(_export(id, value: 'on')),
        containsAll(['${slot}_marquee_blank', '${slot}_front_blank']),
        reason: id,
      );
    }
  });

  test('the gun on its cable, its pump; the claw; the wheels', () {
    var json = _export('acGunPlainBlank', value: 'on');
    final id =
        (_nodes(json).firstWhere(
              (n) => (n['extras'] as Map?)?['object'] == 'acGunPlainBlank',
            )['extras']!
            as Map)['id'];
    final gun = _extras(json, '${id}_gun');
    expect(gun['part'], 'gun');
    expect(gun['pivot'], hasLength(3));
    final pump = _extras(json, '${id}_pump');
    expect(pump['parent'], 'gun');
    expect(pump['slide'], [-0.06, 0, 0]);
    // (The pump's node is the gun's child: it goes where the gun goes.)
    final nodes = _nodes(json);
    final gi = nodes.indexWhere((n) => n['name'] == '${id}_gun');
    final pi = nodes.indexWhere((n) => n['name'] == '${id}_pump');
    expect(nodes[gi]['children'], contains(pi));
    final cable = _extras(json, '${id}_cable');
    expect(cable['to'], 'gun');
    expect(cable['length'], 1.6);
    expect(cable['plug'], hasLength(3));

    json = _export('acClawGlassBlank', value: 'on');
    final claw =
        _nodes(json)
                .firstWhere((n) => '${n['name']}'.endsWith('_claw'))['extras']!
            as Map;
    expect(claw['part'], 'claw');
    expect(claw['travel'], hasLength(4));
    expect(claw['drop'], greaterThan(0));

    // The tall cabinet's two guns, the second turned round: its pump
    // slides the other way.
    json = _export('acGunTallBlank', value: 'on');
    final names = {for (final n in _nodes(json)) '${n['name']}'};
    for (final (n, slide) in [('', -0.06), ('2', 0.06)]) {
      final g = names.firstWhere((x) => x.endsWith('_gun$n'));
      expect(_extras(json, g)['part'], 'gun$n');
      final p = _extras(json, names.firstWhere((x) => x.endsWith('_pump$n')));
      expect(p['parent'], 'gun$n');
      expect(p['slide'], [slide, 0, 0]);
      final c = _extras(json, names.firstWhere((x) => x.endsWith('_cable$n')));
      expect(c['to'], 'gun$n');
      expect(c['length'], 1.6);
    }

    // Each crane's claws, each within its own bay.
    for (final (type, claws) in [
      ('acClawCandyBlank', ['claw']),
      ('acClawSquatBlank', ['claw']),
      ('acClawTwinBlank', ['claw', 'claw2']),
    ]) {
      json = _export(type, value: 'on');
      final spans = <List<num>>[];
      for (final c in claws) {
        final e =
            _nodes(
                  json,
                ).firstWhere((n) => '${n['name']}'.endsWith('_$c'))['extras']!
                as Map;
        expect(e['part'], c, reason: type);
        expect(e['drop'], greaterThan(0), reason: type);
        final travel = (e['travel']! as List).cast<num>();
        expect(travel, hasLength(4), reason: type);
        expect(travel[0], lessThan(travel[2]), reason: type);
        expect(travel[1], lessThan(travel[3]), reason: type);
        final pivot = (e['pivot']! as List).cast<num>();
        expect(pivot[0], inInclusiveRange(travel[0], travel[2]), reason: type);
        spans.add(travel);
      }
      if (spans.length == 2) expect(spans[0][2], lessThan(spans[1][0]));
    }

    for (final (type, wheels) in [
      ('acOffroadBlank', ['wheel']),
      ('acBucketDriverBlank', ['wheel']),
      ('acUprightDriverBlank', ['wheel']),
      ('acCockpitSimBlank', ['wheel']),
      ('acTwinRacerBlank', ['wheel', 'wheel2']),
      ('acCarBackTangerineBlank', ['wheel', 'wheel2']),
      ('acCarBackHatchGrapeBlank', ['wheel', 'wheel2']),
      ('acCarBackCoupeLemonBlank', ['wheel', 'wheel2']),
    ]) {
      json = _export(type, value: 'on');
      for (final w in wheels) {
        final e =
            _nodes(
                  json,
                ).firstWhere((n) => '${n['name']}'.endsWith('_$w'))['extras']!
                as Map;
        expect(e['axis'], hasLength(3), reason: '$type $w');
        expect(e['openAngle'], closeTo(2.36, 0.01), reason: '$type $w');
      }
    }
  });

  test('the seats: where a player sits, and which way', () {
    // (Facing 0: toward +z, the cabinet before the seat; the low
    // cabinet's stool stands before it, its player facing back.)
    for (final (id, n, facing) in [
      ('acOffroadBlank', 1, 0.0),
      ('acBucketDriverBlank', 1, 0.0),
      ('acTwinRacerBlank', 2, 0.0),
      ('acCockpitSimBlank', 1, 0.0),
      ('acCandyCabBlank', 1, 3.1416),
      ('acCarBackHatchGrapeBlank', 2, 0.0),
      ('acCarBackCoupeLemonBlank', 2, 0.0),
    ]) {
      final json = _export(id, value: 'on');
      final e =
          _nodes(json).firstWhere(
                (n) => (n['extras'] as Map?)?['object'] == id,
              )['extras']!
              as Map;
      final spots = (((e['logic']! as Map)['seat']! as Map)['spots']! as List)
          .cast<Map>();
      expect(spots, hasLength(n), reason: id);
      for (final s in spots) {
        expect(s['facing'] ?? 0, closeTo(facing, 0.001), reason: id);
      }
    }
  });

  test('every kiddie ride: off and running, the car rocking, its seat', () {
    for (final t in roomObjects.where((t) => t.id.startsWith('acKiddie'))) {
      _kiddie(t);
    }
  });

  test('lit and unlit: each glow part is in the file both ways', () {
    for (final id in [
      'acGunPlainBlank',
      'acClawGlassBlank',
      'acAtm',
      'acGunTallBlank',
      'acClawTwinBlank',
      'acTwinRacerBlank',
      'acCockpitSimBlank',
      'acOffroadBlank',
    ]) {
      for (final v in ['on', 'off']) {
        final nodes = _nodes(_export(id, value: v));
        final names = {for (final n in nodes) '${n['name']}'};
        final glow = names.where((n) => n.contains('_glow')).toSet();
        expect(glow, isNotEmpty, reason: '$id $v');
        expect(glow.where((n) => n.endsWith('_off')), isNotEmpty, reason: id);
        expect(glow.where((n) => !n.endsWith('_off')), isNotEmpty, reason: id);
        // (On: the lit ones shown, their dark copies hidden; off: the
        // other way round.)
        for (final n in nodes) {
          final name = '${n['name']}';
          if (!name.contains('_glow') || n['mesh'] == null) continue;
          final hidden = (n['extras'] as Map?)?['visible'] == false;
          expect(
            hidden,
            name.endsWith('_off') ? v == 'on' : v == 'off',
            reason: '$id $v $name',
          );
        }
      }
    }
  });
}

void _kiddie(RoomObjectType t) {
  {
    expect(t.tags.states, ['off', 'running']);
    expect(t.tags.seats.single.part, 'ride');
    final json = _export(t.id, value: 'running');
    final e =
        _nodes(json).firstWhere(
              (n) => (n['extras'] as Map?)?['object'] == t.id,
            )['extras']!
            as Map;
    expect((e['logic']! as Map)['ride'], containsPair('kind', 'kiddie'));
    final part = (e['rideParts']! as List).cast<Map>().single;
    expect(part['part'], 'ride');
    expect(part['axis'], [1, 0, 0]);
    expect(part['rock'], kiddieRock);
    expect(part['rate'], kiddieRate);
    expect(part['bob'], kiddieBob);
    expect(part['rider'], 'child');
    expect((e['switch']! as Map)['runningIn'], ['running']);
  }
}
