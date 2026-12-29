import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';

import 'world_area.dart';

/// What of [m] touches [r]: every triangle by its part's name, each
/// corner's numbers, in order; and the parts with no shape.
Map<String, List<String>> _inside(RoomModel m, RoomRegion r) {
  final out = <String, List<String>>{};
  void walk(RoomPart p, Matrix4 parent) {
    final at = parent.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    final mesh = p.mesh;
    if (mesh == null) {
      if (p.children.isEmpty && m.root.children.contains(p)) {
        out['${p.name} (empty)'] = const [];
      }
    } else {
      final pts = [
        for (var i = 0; i < mesh.vertexCount; i++)
          at.transformed3(
            Vector3(
              mesh.positions[i * 3],
              mesh.positions[i * 3 + 1],
              mesh.positions[i * 3 + 2],
            ),
          ),
      ];
      final keep = <String>[];
      for (var t = 0; t < mesh.indices.length; t += 3) {
        final (a, b, c) = (
          mesh.indices[t],
          mesh.indices[t + 1],
          mesh.indices[t + 2],
        );
        final (pa, pb, pc) = (pts[a], pts[b], pts[c]);
        final x0 = math.min(pa.x, math.min(pb.x, pc.x));
        final x1 = math.max(pa.x, math.max(pb.x, pc.x));
        final z0 = math.min(pa.z, math.min(pb.z, pc.z));
        final z1 = math.max(pa.z, math.max(pb.z, pc.z));
        // (Reaching into it, or standing on its very edge: not what only
        // meets it there.)
        if (!r.touches(x0, z0, x1, z1)) continue;
        if (x1 > x0 && (x1 <= r.x0 || x0 >= r.x1)) continue;
        if (z1 > z0 && (z1 <= r.z0 || z0 >= r.z1)) continue;
        keep.add(
          [
            for (final v in [a, b, c]) ...[
              for (var k = 0; k < 3; k++) mesh.positions[v * 3 + k],
              for (var k = 0; k < 3; k++) mesh.normals[v * 3 + k],
              for (var k = 0; k < 2; k++) mesh.uvs[v * 2 + k],
              mesh.colors?[v].toRadixString(16),
            ],
            if (mesh.sortOffsets case final s?)
              for (var k = 0; k < 3; k++) s[t + k],
          ].join(' '),
        );
      }
      if (keep.isNotEmpty) {
        out['${p.name} (${p.material}, ${p.layer})'] = keep;
      }
    }
    for (final c in p.children) {
      walk(c, at);
    }
  }

  walk(m.root, Matrix4.identity());
  return out;
}

void _same(RoomModel whole, RoomDesign d, RoomRegion ask) {
  final part = buildRoomModel(d, region: ask);
  final r = part.region!;
  expect(r, ask.on(d));
  final a = _inside(whole, r), b = _inside(part, r);
  final lost = a.keys.toSet().difference(b.keys.toSet());
  final more = b.keys.toSet().difference(a.keys.toSet());
  expect(lost, isEmpty, reason: 'parts not built in $r');
  expect(more, isEmpty, reason: 'parts only in $r');
  for (final e in a.entries) {
    final x = e.value, y = b[e.key]!;
    expect(y.length, x.length, reason: '${e.key} in $r');
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) fail('${e.key} triangle $i in $r:\n${x[i]}\n${y[i]}');
    }
  }
  // Its lights, pictures and data are the whole's too.
  final lights = {for (final l in whole.lights) l.objectId: l.position};
  for (final l in part.lights) {
    expect(lights[l.objectId], l.position);
  }
  for (final l in whole.lights) {
    if (r.holds(l.position.x, l.position.z, 2 * l.tag.range)) {
      expect(part.lights.any((o) => o.objectId == l.objectId), isTrue);
    }
  }
  void uses(RoomPart p) {
    final t = whole.textures[p.material];
    if (t != null) expect(part.textures[p.material]?.$2, t.$2);
    p.children.forEach(uses);
  }

  part.root.children.forEach(uses);
}

/// A big area with some of everything an area can have.
RoomDesign _world() {
  final d = worldArea(420, 320, block: 130);
  final street = d.streets.firstWhere((s) => s.points.length > 2);
  return repairRoom(
    d.copyWith(
      wires: true,
      fence: 1.2,
      backdrop: AreaBackdrop.values[1],
      battle: () => RoomBattle.standard(d),
      objects: [
        ...d.objects,
        for (var k = 0; k < 6; k++)
          PlacedObject(
            id: 'pole$k',
            type: 'sfUtilityPole',
            x: 30 + k * 56,
            z: 180,
          ),
      ],
      landforms: const [
        RoomLandform(id: 'wall', x: 90, z: 210, width: 60, depth: 24),
        RoomLandform(
          id: 'bank',
          x: 310,
          z: 60,
          width: 30,
          depth: 40,
          edge: LandEdge.bank,
          kind: LandformKind.ramp,
          height: 3,
        ),
      ],
      linings: [
        RoomLining(id: 'cedars', street: street.id, out: 1.5, from: 0.2),
        const RoomLining(
          id: 'rock',
          kind: LiningKind.rock,
          points: [(250, 230), (300, 236), (350, 226)],
        ),
      ],
      closures: [
        for (final (i, k) in ClosureKind.values.indexed)
          RoomClosure(id: 'c$i', street: street.id, kind: k, at: 0.2 + i * 0.2),
      ],
      tracks: const [
        RoomTrack(
          id: 'track',
          x: 330,
          z: 120,
          closed: false,
          pieces: [
            TrackPiece(length: 30),
            TrackPiece(kind: TrackPieceKind.curve, radius: 14, angle: 90),
            TrackPiece(length: 20),
          ],
        ),
      ],
    ),
  );
}

void main() {
  const some = [
    // The middle, a corner of the area, its far edge, across tile lines,
    // off the 8 m steps.
    RoomRegion(-16, -16, 32, 24),
    RoomRegion(-105, -80, -57, -40),
    RoomRegion(60, 40, 200, 200),
    RoomRegion(-37.5, 3.2, -2.1, 41.7),
  ];

  test('a region of an area is what the whole build gives there', () {
    final d = _world();
    expect(d.limits.big, isTrue);
    expect(d.landforms, isNotEmpty);
    expect(d.linings, hasLength(2));
    expect(d.closures, isNotEmpty);
    expect(d.tracks, isNotEmpty);
    final whole = buildRoomModel(d);
    for (final r in some) {
      _same(whole, d, r);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('and wet at night', () {
    final d = _world().copyWith(wet: 1, sky: 0xFF05060C);
    expect(outdoorNight(d), greaterThan(0.5));
    final whole = buildRoomModel(d);
    expect(whole.root.extras['weather'], isNotNull);
    for (final r in some) {
      _same(whole, d, r);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('and under snow, and in the realistic look', () {
    final snow = _world().copyWith(snow: 0.8);
    final whole = buildRoomModel(snow);
    _same(whole, snow, some[0]);
    _same(whole, snow, some[3]);
    final real = _world().copyWith(style: RoomStyle.realistic);
    _same(buildRoomModel(real), real, some[1]);
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('an area up to 100 m a side is built whole whatever is asked', () {
    final d = worldArea(120, 100, block: 60);
    final m = buildRoomModel(d, region: const RoomRegion(0, 0, 8, 8));
    expect(m.region, isNull);
    expect(m.root.all.length, buildRoomModel(d).root.all.length);
  });
}
