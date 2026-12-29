// A track's barriers meet corner to corner: where two lengths join, on a
// curve, a crest or where the style changes, no corner of one stands a
// few millimetres off the other's, which shows as a thin line. Read from
// the exported file: the sample circuit, and every style that runs along
// (guardrail, concrete wall, fence) round both sides of tight curves.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

/// Every corner of the meshes of nodes called [name]... in [glb].
List<(double, double, double)> _corners(Uint8List glb, String name) {
  final json = glbJson(glb), data = ByteData.sublistView(glb);
  final bin = 20 + data.getUint32(12, Endian.little) + 8;
  final acc = (json['accessors']! as List).cast<Map>();
  final out = <(double, double, double)>{};
  for (final n in (json['nodes']! as List).cast<Map>()) {
    if (!'${n['name']}'.contains(name) || n['mesh'] == null) continue;
    // (Tyre stacks: each on its own, a painted top 2 mm over the tyre.)
    if ('${n['name']}'.contains('rubber')) continue;
    final mesh = (json['meshes']! as List)[n['mesh'] as int] as Map;
    for (final p in (mesh['primitives'] as List).cast<Map>()) {
      final a = acc[(p['attributes'] as Map)['POSITION'] as int];
      final v = (json['bufferViews']! as List)[a['bufferView'] as int] as Map;
      final at =
          bin + (v['byteOffset'] as int? ?? 0) + (a['byteOffset'] as int? ?? 0);
      for (var i = 0; i < (a['count'] as int); i++) {
        double f(int c) => data.getFloat32(at + i * 12 + c * 4, Endian.little);
        out.add((f(0), f(1), f(2)));
      }
    }
  }
  return out.toList();
}

/// The corners in [all] that stand from half a millimetre to a centimetre
/// off another.
List<String> _nearMisses(List<(double, double, double)> all) {
  final near = <(int, int, int), List<(double, double, double)>>{};
  (int, int, int) cell((double, double, double) p) =>
      ((p.$1 * 50).floor(), (p.$2 * 50).floor(), (p.$3 * 50).floor());
  for (final p in all) {
    near.putIfAbsent(cell(p), () => []).add(p);
  }
  final out = <String>[];
  for (final p in all) {
    final (a, b, c) = cell(p);
    for (var k = 0; k < 27; k++) {
      final key = (a + k % 3 - 1, b + k ~/ 3 % 3 - 1, c + k ~/ 9 - 1);
      for (final q in near[key] ?? const <(double, double, double)>[]) {
        final d = math.sqrt(
          math.pow(p.$1 - q.$1, 2) +
              math.pow(p.$2 - q.$2, 2) +
              math.pow(p.$3 - q.$3, 2),
        );
        if (d > 0.0005 && d < 0.01) out.add('$p $q');
      }
    }
  }
  return out;
}

void main() {
  test('the sample circuit', () {
    // (Without its marker posts: posts on their own, no lengths that
    // join; their black band stands 2 mm proud of the white.)
    TrackSide? no(TrackSide? s) => s == TrackSide.posts ? TrackSide.none : s;
    final d = trackSample.copyWith(
      tracks: [
        for (final t in trackSample.tracks)
          t.copyWith(
            pieces: [
              for (final p in t.pieces)
                p.copyWith(left: () => no(p.left), right: () => no(p.right)),
            ],
          ),
      ],
    );
    final all = _corners(exportRoomGlb(d), '_barriers');
    expect(all, isNotEmpty);
    expect(_nearMisses(all), isEmpty);
  });

  for (final side in const [
    TrackSide.guardrail,
    TrackSide.concrete,
    TrackSide.fence,
  ]) {
    test('${side.label}: round curves both ways, over a crest, next to '
        'every other style', () {
      final pieces = <TrackPiece>[
        for (final other in TrackSide.values)
          if (other != TrackSide.posts) ...[
            TrackPiece(
              kind: TrackPieceKind.curve,
              radius: 14,
              angle: 60,
              left: side,
              right: side,
            ),
            TrackPiece(length: 8, rise: 1, left: side, right: side),
            TrackPiece(length: 8, rise: -1, left: other, right: other),
            TrackPiece(
              kind: TrackPieceKind.curve,
              radius: 14,
              angle: -60,
              left: side,
              right: side,
            ),
          ],
      ];
      final d = RoomDesign(
        name: 'joints',
        width: 360,
        depth: 360,
        outdoor: true,
        tracks: [
          RoomTrack(
            id: 't',
            x: 60,
            z: 40,
            heading: 45,
            closed: false,
            pieces: pieces,
          ),
        ],
      );
      final all = _corners(exportRoomGlb(d), '_barriers');
      expect(all.length, greaterThan(500));
      expect(_nearMisses(all), isEmpty);
    });
  }
}
