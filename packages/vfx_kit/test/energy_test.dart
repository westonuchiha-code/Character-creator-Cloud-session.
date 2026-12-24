// The energy attack files, read back as a game gets them: every piece's
// .glb and sidecar, the texture page, the colourways and the attack
// table.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:vfx_kit/vfx_kit.dart';

Map<String, Object?> _glbJson(Uint8List b) {
  final d = ByteData.sublistView(b);
  expect(d.getUint32(0, Endian.little), 0x46546C67);
  final n = d.getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(b.sublist(20, 20 + n))) as Map<String, Object?>;
}

void main() {
  late Directory dir;
  setUpAll(() {
    dir = Directory.systemTemp.createTempSync('energy_test');
    exportEnergy(dir.path);
  });
  tearDownAll(() => dir.deleteSync(recursive: true));

  Map<String, Object?> read(String name) =>
      jsonDecode(File('${dir.path}/$name').readAsStringSync())
          as Map<String, Object?>;

  test('every piece: glb and sidecar agree, small, four materials', () {
    final pieces = energyPieces();
    expect(
      {for (final p in pieces) p.name},
      {
        'energy_charge',
        'energy_ball',
        'energy_ball_flame',
        'energy_beam_thin',
        'energy_beam_medium',
        'energy_beam_wave',
        'energy_impact_small',
        'energy_impact_medium',
        'energy_impact_big',
      },
    );
    for (final p in pieces) {
      final side = read('${p.name}.energy.json');
      final glb = _glbJson(File('${dir.path}/${p.name}.glb').readAsBytesSync());
      expect(side['format'], 'energy-piece/1');
      expect(glb['extras'], side, reason: p.name);
      expect(side['triangles'], lessThan(900), reason: p.name);
      final nodes = [for (final n in glb['nodes']! as List) (n as Map)['name']];
      for (final b in side['billboards']! as List) {
        expect(nodes, contains(b), reason: p.name);
      }
      expect(
        {for (final m in glb['materials']! as List) (m as Map)['name']},
        energyMaterialNames.values.toSet(),
        reason: p.name,
      );
      for (final m in (glb['materials']! as List).cast<Map>()) {
        final additive = m['name'] != 'energy_core';
        expect(m['alphaMode'], additive ? 'BLEND' : isNot('BLEND'));
        expect((m['extras'] as Map)['blend'], additive ? 'additive' : 'opaque');
      }
      // Its animations, by name and length.
      final anims = side['animations']! as Map;
      expect(
        {for (final a in glb['animations']! as List) (a as Map)['name']},
        anims.keys.toSet(),
        reason: p.name,
      );
      expect(anims.keys, switch (p.kind) {
        'charge' => containsAll(['gather', 'hold', 'release']),
        'ball' => contains('fly'),
        'beam' => containsAll(['flow', 'end']),
        _ => contains('burst'),
      }, reason: p.name);
      // What a real-time game moves and hits with.
      if (p.kind == 'beam') {
        final stretch = side['stretch']! as Map;
        expect(nodes, containsAll([stretch['body'], stretch['head']]));
        expect(side['extendSpeed'], greaterThan(0));
        expect((side['hit']! as Map)['shape'], 'capsule');
      } else if (p.kind != 'charge') {
        expect((side['hit']! as Map)['shape'], 'sphere');
      }
      if (p.kind == 'ball') expect(side['speed'], greaterThan(0));
    }
  });

  test('the texture page and the colourways', () {
    final png = File('${dir.path}/energy_page.png').readAsBytesSync();
    expect(png.sublist(1, 4), 'PNG'.codeUnits);
    final ways = read('energy_colourways.json')['colourways']! as Map;
    expect(ways.keys, energyColourways.keys);
    for (final e in ways.entries) {
      final c = EnergyColours.fromJson((e.value as Map).cast());
      final own = energyColourways[e.key]!;
      expect([c.core, c.glow, c.aura], [own.core, own.glow, own.aura]);
    }
  });

  test('the attack table: real-time data and a turn-based sequence', () {
    final table = read('energy_attacks.json');
    expect(table['format'], 'energy-attacks/1');
    expect(table['origins'], energyOriginNames);
    expect((table['poses']! as Map).keys, energyOriginNames);
    final attacks = (table['attacks']! as List).cast<Map>();
    expect(
      [for (final a in attacks) a['id']],
      ['ball', 'flame_ball', 'beam_thin', 'beam_medium', 'beam_wave'],
    );
    for (final a in attacks) {
      final id = a['id'];
      // Every piece it names is a file, with the animation asked for.
      Map<String, Object?> side(Object? piece) {
        expect(File('${dir.path}/$piece.glb').existsSync(), isTrue);
        return read('$piece.energy.json');
      }

      for (final p in (a['pieces']! as Map).values) {
        side(p);
      }
      for (final o in a['suits']! as List) {
        expect(energyOriginNames, contains(o), reason: '$id');
      }
      final real = a['realtime']! as Map;
      final beam = a['kind'] == 'beam';
      expect(real[beam ? 'extendSpeed' : 'speed'], greaterThan(0));
      expect(real['range'], greaterThan(0));
      expect((real['hit']! as Map)['radius'], greaterThan(0));
      expect(
        ((real['impact']! as Map)['hit']! as Map)['radius'],
        greaterThan(0),
      );
      final least = (real['chargeSeconds']! as Map)['least'] as num;
      expect((real['chargeSeconds']! as Map)['full'], greaterThan(least));
      // The sequence: steps one after the other, adding up.
      final turn = a['turnBased']! as Map;
      final steps = (turn['sequence']! as List).cast<Map>();
      expect(
        [for (final s in steps) s['step']],
        beam
            ? ['charge', 'fire', 'travel', 'sustain', 'end', 'hit']
            : ['charge', 'fire', 'travel', 'hit'],
        reason: '$id',
      );
      var t = 0.0;
      for (final s in steps) {
        expect(s['at'], closeTo(t, 2e-3), reason: '$id ${s['step']}');
        expect(s['seconds'], greaterThan(0));
        t += (s['seconds'] as num).toDouble();
        final anims = side(s['piece'])['animations']! as Map;
        expect(anims.keys, contains(s['play']), reason: '$id ${s['step']}');
        expect(
          ['charge', 'fire', 'hold', 'recoil'],
          contains(s['pose']),
          reason: '$id',
        );
      }
      expect(turn['seconds'], closeTo(t, 5e-3));
      final travel = steps.firstWhere((s) => s['step'] == 'travel');
      final speed = (real[beam ? 'extendSpeed' : 'speed'] as num).toDouble();
      expect(
        travel['seconds'],
        closeTo((turn['distance'] as num) / speed, 2e-3),
      );
    }
  });
}
