// Every node of a car's .glb has a name of its own, so a game can find it
// (or hide it) by name: the panel of a part that opens is
// `<part>.panel`, under the part's own node `<part>` at its hinge. Before,
// both were `door.right`: hiding the good door's panel by the name its
// damage list gives could hide the hinge with every stage under it.
import 'dart:convert';
import 'dart:typed_data';

import 'package:car_kit/car_kit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'export_designs.dart';

Map<String, Object?> _json(Uint8List glb) {
  final n = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return jsonDecode(utf8.decode(glb.sublist(20, 20 + n)))
      as Map<String, Object?>;
}

void main() {
  for (final b in carBodies) {
    test('${b.id}: a name each, and the damage lists name pieces', () {
      for (final d in [plainCar(b.id), kittedCar(b.id)]) {
        for (final damage in [true, false]) {
          final json = _json(exportCarGlb(buildCarModel(d), damage: damage));
          final nodes = (json['nodes']! as List).cast<Map>();
          final seen = <String, Map>{};
          final twice = <String>[];
          for (final n in nodes) {
            final name = n['name'] as String;
            if (seen.containsKey(name)) twice.add(name);
            seen[name] = n;
          }
          expect(twice, isEmpty, reason: '${d.name}, damage $damage');
          final parts =
              ((json['extras']! as Map)['damage'] as Map?)?['parts'] as Map?;
          expect(parts == null, !damage);
          for (final p in (parts ?? const {}).values.cast<Map>()) {
            for (final names in (p['nodes'] as Map).values.cast<List>()) {
              for (final n in names) {
                // A piece: its mesh and nothing under it.
                expect(seen[n]?['mesh'], isNotNull, reason: '${d.name}: $n');
                expect(seen[n]!['children'], isNull, reason: '${d.name}: $n');
              }
            }
          }
        }
      }
    });
  }
}
