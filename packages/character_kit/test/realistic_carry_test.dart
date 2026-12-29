// What a non-anime character carries, read back from its exported file:
// the design, the hands closed round it, and its size by the hands as they
// are drawn, on small, average and big men and women.
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:flutter_test/flutter_test.dart';

Uint8List _glb(RealisticDesign d) =>
    exportRealisticBody(d, picture: 256, faces: false).glb;

Map<String, Object?> _file(RealisticDesign d) => glbJson(_glb(d))!;

Map _node(Map file, String name) =>
    (file['nodes']! as List).cast<Map>().firstWhere((n) => n['name'] == name);

/// How wide the hand mesh [name] of [glb] is across the knuckles, by the
/// corners the hand alone moves.
double _wide(Uint8List glb, String name) {
  final file = glbJson(glb)!;
  final data = ByteData.sublistView(glb);
  final bin = 20 + data.getUint32(12, Endian.little) + 8;
  final node = _node(file, name);
  final mesh = (file['meshes']! as List)[node['mesh'] as int] as Map;
  final attrs =
      ((mesh['primitives'] as List).first as Map)['attributes'] as Map;
  final joints =
      ((file['skins']! as List)[node['skin'] as int] as Map)['joints'] as List;
  final names = (file['nodes']! as List).cast<Map>();
  (Map, int, int) of(String k, int size) {
    final a = (file['accessors']! as List)[attrs[k] as int] as Map;
    final v = (file['bufferViews']! as List)[a['bufferView'] as int] as Map;
    return (
      a,
      bin + (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0),
      v['byteStride'] as int? ?? size,
    );
  }

  final (a, pos, ps) = of('POSITION', 12);
  final (ja, _, _) = of('JOINTS_0', 0);
  final wide = ja['componentType'] == 5123;
  final (_, jo, js) = of('JOINTS_0', wide ? 8 : 4);
  final (wa, _, _) = of('WEIGHTS_0', 0);
  final real = wa['componentType'] == 5126;
  final (_, we, ws) = of(
    'WEIGHTS_0',
    real
        ? 16
        : wa['componentType'] == 5123
        ? 8
        : 4,
  );
  final own = <Vector3>[];
  for (var i = 0; i < (a['count'] as int); i++) {
    var hand = true;
    for (var k = 0; k < 4; k++) {
      final w = real
          ? data.getFloat32(we + i * ws + k * 4, Endian.little)
          : wa['componentType'] == 5123
          ? data.getUint16(we + i * ws + k * 2, Endian.little) / 65535
          : data.getUint8(we + i * ws + k) / 255;
      if (w < 0.01) continue;
      final j = wide
          ? data.getUint16(jo + i * js + k * 2, Endian.little)
          : data.getUint8(jo + i * js + k);
      if (!'${names[joints[j] as int]['name']}'.startsWith('hand'))
        hand = false;
    }
    if (!hand) continue;
    double at(int k) => data.getFloat32(pos + i * ps + k * 4, Endian.little);
    own.add(Vector3(at(0), at(1), at(2)));
  }
  expect(own.length, greaterThan(8), reason: name);
  // (Across the knuckles, front to back: the end by the wrist begins as
  // wide as the arm it runs on from.)
  final down = [for (final p in own) p.y]..sort();
  final half = (down.first + down.last) / 2;
  final z = [
    for (final p in own)
      if (p.y < half) p.z,
  ]..sort();
  return z.last - z.first;
}

void main() {
  test('taking something in the hand changes nothing else of a design', () {
    final d = RealisticDesign.dressed(sex: RealisticSex.female).copyWith(
      pictures: const {'bottom': 'finer_denim'},
      colors: const {'hair': 0xff884422},
      stubble: 0.4,
    );
    final gun = WeaponDesign.fromJson(const {'type': 'pistol'});
    for (final armed in [
      d.withWeapon(WeaponCarry.rightHand, gun),
      d.withLeftHand(gun),
      d.withWeapon(WeaponCarry.rightHand, gun).emptyHanded,
    ]) {
      final got = armed.toJson(), was = d.toJson();
      for (final k in was.keys) {
        expect(got[k], was[k], reason: k);
      }
      expect(armed.pictures, d.pictures);
    }
  });

  const gun = WeaponDesign('pistol');
  final sizes = {
    'small': (0.86, -1.0),
    'average': (1.0, 0.0),
    'big': (1.14, 1.0),
  };

  test('its skin marks stay when it takes a thing up or puts it down', () {
    final marked = RealisticDesign.dressed(sex: RealisticSex.female).copyWith(
      skinMarks: [SkinMark(SkinMarkKind.values.first, SkinMarkArea.all.first)],
    );
    final armed = marked
        .withWeapon(WeaponCarry.rightHand, gun)
        .withLeftHand(gun);
    expect(armed.toJson()['skinMarks'], marked.toJson()['skinMarks']);
    expect(armed.emptyHanded.toJson(), marked.toJson());
    final back = realisticGlbDesign(_glb(armed))!;
    expect(back.toJson(), armed.toJson());
  });

  test('saved with it, read back from the save and the file', () {
    final d = RealisticDesign.dressed(sex: RealisticSex.female)
        .withWeapon(WeaponCarry.rightHand, gun)
        .withLeftHand(gun);
    final back = RealisticDesign.fromJson(d.toJson());
    expect(back.rightHand, gun);
    expect(back.leftHand, gun);
    final Uint8List glb = exportRealisticBody(
      d,
      picture: 256,
      faces: false,
    ).glb;
    expect(realisticGlbDesign(glb)!.toJson(), d.toJson());

    // A shield and a left hand's thing take each other's place.
    const shield = WeaponDesign('roundShield');
    final guarded = d.withWeapon(WeaponCarry.leftForearm, shield);
    expect(guarded.leftHand, isNull);
    expect(guarded.withLeftHand(gun).leftArm, isNull);
    expect(guarded.emptyHanded.toJson().containsKey('weapons'), isFalse);
    // A thing where it is not carried is left out.
    final odd = {
      ...d.toJson(),
      'weapons': {'right': shield.toJson()},
    };
    expect(RealisticDesign.fromJson(odd).rightHand, isNull);
  });

  test('the file shows the hands that hold them and says what they are', () {
    final d = RealisticDesign.dressed(sex: RealisticSex.male)
        .withWeapon(WeaponCarry.rightHand, gun)
        .withWeapon(WeaponCarry.leftForearm, const WeaponDesign('roundShield'));
    final file = _file(d);
    final x = file['extras']! as Map;
    expect((x['hands'] as Map)['default'], {'L': 'open', 'R': 'trigger'});
    final carried = x['carried'] as Map;
    expect(carried.keys, ['rightHand', 'leftArm']);
    expect(carried['rightHand'], {
      'attach': 'grip_R',
      'gear': gearName(gun),
      'type': 'pistol',
      'weaponKind': 'gun',
      'hand': 'trigger',
    });
    expect((carried['leftArm'] as Map)['attach'], 'shield_L');
    bool hidden(String n) =>
        ((_node(file, n)['extensions'] as Map?)?['KHR_node_visibility']
            as Map?)?['visible'] ==
        false;
    expect(hidden('mesh_hand_R_trigger'), isFalse);
    expect(hidden('mesh_hand_R_open'), isTrue);
    expect(hidden('mesh_hand_L_open'), isFalse);
    // Empty-handed: as ever.
    final bare = _file(d.emptyHanded);
    expect((bare['extras']! as Map).containsKey('carried'), isFalse);
    expect(((bare['extras']! as Map)['hands'] as Map)['default'], {
      'L': 'open',
      'R': 'open',
    });
  });

  test('a thing is as big in every hand', () {
    for (final sex in RealisticSex.values) {
      final ratios = <String, double>{};
      for (final MapEntry(key: name, value: (height, hands)) in sizes.entries) {
        final glb = _glb(
          RealisticDesign.dressed(sex: sex)
              .copyWith(
                proportions: Proportions(height: height),
                tweaks: BodyTweaks(hands: hands),
              )
              .withWeapon(WeaponCarry.rightHand, gun),
        );
        final grip = _node(glbJson(glb)!, 'grip_R');
        final scale = ((grip['extras'] as Map)['gearScale'] as num).toDouble();
        ratios[name] = scale / _wide(glb, 'mesh_hand_R_fist');
      }
      for (final e in ratios.entries) {
        expect(
          e.value / ratios['average']!,
          closeTo(1, 0.005),
          reason: '${sex.name} ${e.key}',
        );
      }
    }
  });
}
