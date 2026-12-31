// Every colour a piece of non-anime clothing offers changes something on it,
// read back from the exported file's pictures (IDS: only those).
import 'dart:convert';
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:flutter_test/flutter_test.dart';

const _ids = String.fromEnvironment('IDS');

// The file's pictures and flat colours, without the design noted in it.
String _look(Uint8List glb) {
  final data = ByteData.sublistView(glb);
  final n = data.getUint32(12, Endian.little);
  final j = jsonDecode(utf8.decode(glb.sublist(20, 20 + n))) as Map;
  final bin = 20 + n + 8;
  final views = j['bufferViews'] as List;
  final out = StringBuffer();
  for (final i in (j['images'] as List? ?? const []).cast<Map>()) {
    final v = views[i['bufferView'] as int] as Map;
    final at = bin + (v['byteOffset'] as int? ?? 0);
    var h = 17;
    for (final b in glb.sublist(at, at + (v['byteLength'] as int))) {
      h = (h * 31 + b) & 0x3fffffffffff;
    }
    out.write('$h ');
  }
  for (final m in (j['materials'] as List).cast<Map>()) {
    out.write((m['pbrMetallicRoughness'] as Map?)?['baseColorFactor']);
  }
  return '$out';
}

void main() {
  test('every colour offered shows', () {
    final only = _ids.isEmpty ? null : _ids.split(',').toSet();
    final idle = <String>[];
    for (final p in lowParts) {
      if (!p.listed || only != null && !only.contains(p.id)) continue;
      // (Trousers would hide what is on the legs, or under them.)
      final bare = p.slot == PartSlot.socks || p.slot == PartSlot.shoes;
      final under = p.slot == PartSlot.underpants || p.slot == PartSlot.bra;
      RealisticDesign d(Map<String, int> own) => RealisticDesign(
        sex: RealisticSex.female,
        outfit: ROutfit.of(RealisticSex.female),
        clothes: {
          if (bare) 'bottom': 'low_shorts_wings',
          if (under) ...{'bottom': LowWear.bare, 'top': LowWear.bare},
          'wrists': LowWear.bare,
          p.slot.name: p.id,
        },
        colors: own,
      );
      String look(Map<String, int> own) =>
          _look(exportRealisticBody(d(own), faces: false, picture: 256).glb);
      final as = look(p.own);
      for (final ch in p.own.keys) {
        final other = p.own[ch]! ^ 0x00B08050;
        if (look({...p.own, ch: other}) == as) {
          idle.add('${p.slot.name} ${p.id}: ${p.names[ch] ?? ch}');
          // ignore: avoid_print
          print('IDLE ${idle.last}');
        }
      }
    }
    expect(idle, isEmpty);
  }, timeout: const Timeout(Duration(hours: 1)));
}
