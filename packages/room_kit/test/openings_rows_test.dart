// A wall's pieces round a window are cut at the whole wall's heights, so
// the strip over a round window is as light as the wall beside it
// (shaded by its corners in the Realistic look). Checked in the file.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

void main() {
  test('every corner of a wall is at one of its heights or an edge', () {
    for (final style in [
      null,
      for (final s in openingStyles)
        if (s.kind == OpeningKind.window) s.id,
    ]) {
      RoomDesign room(List<RoomOpening> o) => RoomDesign(
        name: 'rows',
        width: 14,
        depth: 10,
        style: RoomStyle.realistic,
        openings: o,
      );
      final o = RoomOpening(
        id: 'w',
        kind: OpeningKind.window,
        wall: RoomWall.back,
        at: 4,
        width: openingStyle(style)?.cells ?? 5,
        style: style,
      );
      final plain = _heights(room(const []));
      final cut = _heights(room([o]));
      expect(plain.length, greaterThan(3));
      // (The hole's own only from its bottom to its top: the strips under
      // and over it have none but the wall's.)
      final (low, top) = style == null
          ? (o.bottom, o.top)
          : openingSpan(
              o,
              o.width * RoomDesign.cell - 2 * openingInset,
              room(const []).height,
            );
      final own = cut.where((y) => !plain.any((p) => (p - y).abs() < 0.006));
      expect(own, isNotEmpty);
      expect(
        own.where((y) => y < low - 0.006 || y > top + 0.006),
        isEmpty,
        reason: '$style: $own',
      );
    }
  });
}

/// The file's second chunk.
Uint8List glbBin(Uint8List glb) {
  final json = ByteData.sublistView(glb).getUint32(12, Endian.little);
  return Uint8List.sublistView(glb, 28 + json);
}

/// The heights of the back wall's inside corners in [d]'s file, in cm.
Set<double> _heights(RoomDesign d) {
  final glb = exportRoomGlb(d);
  final j = glbJson(glb), bin = glbBin(glb);
  final node = (j['nodes']! as List).cast<Map>().firstWhere(
    (n) => n['name'] == 'wall_back_inside',
  );
  final out = <double>{};
  final mesh = (j['meshes']! as List)[node['mesh'] as int] as Map;
  for (final p in (mesh['primitives'] as List).cast<Map>()) {
    final a = (p['attributes'] as Map).cast<String, int>();
    final pos = _floats(j, bin, a['POSITION']!);
    for (var i = 0; i < pos.length; i += 3) {
      out.add((pos[i + 1] * 100).round() / 100);
    }
  }
  return out;
}

List<double> _floats(Map j, Uint8List bin, int accessor) {
  final a = (j['accessors']! as List)[accessor] as Map;
  final v = (j['bufferViews']! as List)[a['bufferView'] as int] as Map;
  final at = ((v['byteOffset'] ?? 0) as int) + ((a['byteOffset'] ?? 0) as int);
  final data = ByteData.sublistView(bin, at);
  final stride = (v['byteStride'] ?? 12) as int;
  return [
    for (var i = 0; i < (a['count'] as int); i++)
      for (var k = 0; k < 3; k++)
        data.getFloat32(i * stride + k * 4, Endian.little),
  ];
}
