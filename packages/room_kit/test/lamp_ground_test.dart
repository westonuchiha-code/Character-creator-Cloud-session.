// The ground near lamps, by day: its brighter copy (`<name>_lit`) shows
// the very colour the ground itself has there, in an area's file, a
// world's tiles and a region's, in both looks.
import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetLook;
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_files.dart';

double _srgb(double v) => v <= 0.0031308
    ? v * 12.92
    : 1.055 * math.pow(v, 1 / 2.4).toDouble() - 0.055;

/// How many lit corners [meshes] have, each checked: no brighter than
/// the ground's own picture, and the ground's own colour wherever the
/// ground has the same corner. [gains]: each lit node's.
int _check(List<ReadMesh> meshes, Map<String, double> gains, String why) {
  var n = 0;
  final plain = <String, Map<String, List<double>>>{};
  String key(ReadMesh m, int i) => [
    for (var k = 0; k < 3; k++) (m.positions[i * 3 + k] * 1000).round(),
    for (var k = 0; k < 3; k++) (m.normals[i * 3 + k] * 100).round(),
    for (var k = 0; k < 2; k++) (m.uvs[i * 2 + k] * 1000).round(),
  ].join(',');
  List<double> colour(ReadMesh m, int i) => [
    for (var k = 0; k < 3; k++) _srgb(m.colours[i * 4 + k] / 65535),
  ];
  for (final m in meshes) {
    if (gains.containsKey(m.node)) continue;
    final at = plain[m.node] = {};
    for (final i in m.indices.toSet()) {
      at[key(m, i)] = colour(m, i);
    }
  }
  for (final m in meshes) {
    final gain = gains[m.node];
    if (gain == null) continue;
    final ground = plain[m.node.substring(0, m.node.length - 4)];
    for (final i in m.indices.toSet()) {
      n++;
      final shown = [for (final v in colour(m, i)) v * gain];
      for (var k = 0; k < 3; k++) {
        expect(shown[k], lessThan(1.004), reason: '$why ${m.node} corner $i');
      }
      final own = ground?[key(m, i)];
      if (own == null) continue;
      for (var k = 0; k < 3; k++) {
        expect(
          shown[k],
          closeTo(own[k], 0.006),
          reason: '$why ${m.node} corner $i beside its ground',
        );
      }
    }
  }
  return n;
}

Map<String, double> _gains(Iterable<Map> nodes) => {
  for (final n in nodes)
    if (n['extras'] case final Map x when x['litOf'] != null)
      n['name']! as String: (x['gain']! as num).toDouble(),
};
Iterable<Map> _nodes(Map<String, Object?> json) =>
    (json['nodes']! as List).cast<Map>();

void main() {
  for (final name in [
    'Town streets',
    'Cedar pass',
    'Roadside camp',
    'Town square',
    'Castle yard',
  ]) {
    final d = withTimeOfDay(
      roomSamples.firstWhere((d) => d.name == name),
      DayTime.day,
    );
    for (final look in [FacetLook.ps1, FacetLook.clean]) {
      test('$name, ${look.name}: by day the ground near its lamps matches', () {
        final glb = exportRoomGlb(d, look: look);
        final n = _check(
          readMeshes(glb),
          _gains(_nodes(worldGlbParts(glb).$1)),
          name,
        );
        expect(n, greaterThan(0));
        if (!d.outdoor) return;
        final w = WorldFiles(d, look: look, tileSize: 32, times: const []);
        var tiles = 0;
        for (final t in w.tiles) {
          final id = t['id']! as String;
          tiles += _check(
            w.meshes(id),
            _gains([
              ..._nodes(worldGlbParts(w.glb(id)).$1),
              if (w.wet(id) case final f?) ..._nodes(worldGlbParts(f).$1),
            ]),
            '$name tile $id',
          );
        }
        expect(tiles, greaterThan(0));
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }

  test('at night the lamps still lift the ground past its picture', () {
    final d = withTimeOfDay(
      roomSamples.firstWhere((d) => d.name == 'Town streets'),
      DayTime.night,
    );
    final glb = exportRoomGlb(d);
    final gains = _gains(_nodes(worldGlbParts(glb).$1));
    var top = 0.0;
    for (final m in readMeshes(glb)) {
      final gain = gains[m.node];
      if (gain == null) continue;
      for (final i in m.indices) {
        top = math.max(top, _srgb(m.colours[i * 4 + 1] / 65535) * gain);
      }
    }
    expect(top, greaterThan(1.05));
  });
}
