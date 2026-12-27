part of 'build.dart';

/// The battle set-up's parts (battle.dart): an empty node for each spot
/// (`battle_party_<i>`, `battle_enemy_<i>`, `battle_vehicle_<i>`:
/// standing on the ground, turned to face the other side; a parked
/// vehicle faces the enemies as the party does) and the camera (`battle_camera`:
/// looking down its -z at its aim, as a glTF camera does), the closer one
/// where the set-up has it (`battle_camera_close`), and outdoors
/// the far backdrop (`battle_backdrop`). The spots and the camera have
/// no mesh: a game puts its people and its view there.
List<RoomPart> _battleParts(RoomDesign d, RoomBattle b) {
  final parts = <RoomPart>[];
  void spots(List<BattleSpot> list, String side, bool party) {
    for (final (i, s) in list.indexed) {
      final (x, y, z) = battleSpotAt(d, s);
      final turn = battleFacing(b, s, party: party);
      parts.add(
        RoomPart(
          'battle_${side}_$i',
          position: Vector3(x, y, z),
          rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
          extras: {
            'battle': side,
            'index': i,
            'facing': [
              (math.sin(turn) * 1000).round() / 1000,
              (math.cos(turn) * 1000).round() / 1000,
            ],
          },
        ),
      );
    }
  }

  spots(b.party, 'party', true);
  spots(b.enemies, 'enemy', false);
  // (The one huge enemy's spot, `battle_huge`, and where vehicles stand
  // parked, `battle_vehicle_<i>`: turned the way they face.)
  if (b.huge case final h?) {
    final (x, y, z) = battleSpotAt(d, h);
    final turn = battleFacing(b, h, party: false);
    parts.add(
      RoomPart(
        'battle_huge',
        position: Vector3(x, y, z),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
        extras: {
          'battle': 'huge',
          'facing': [
            (math.sin(turn) * 1000).round() / 1000,
            (math.cos(turn) * 1000).round() / 1000,
          ],
        },
      ),
    );
  }
  for (final (i, v) in b.vehicles.indexed) {
    final (x, y, z) = battleSpotAt(d, v);
    final turn = battleSideFacing(b, v, BattleSide.vehicles);
    parts.add(
      RoomPart(
        'battle_vehicle_$i',
        position: Vector3(x, y, z),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
        extras: {
          'battle': 'vehicle',
          'index': i,
          'facing': [
            (math.sin(turn) * 1000).round() / 1000,
            (math.cos(turn) * 1000).round() / 1000,
          ],
          if (v is BattleParking) ...{
            'turn': v.turn,
            'room': [v.width, v.length],
          },
        },
      ),
    );
  }
  for (final (name, cam) in [
    ('battle_camera', battleCameraOf(d, b)),
    if (b.closeCamera case final c?) ('battle_camera_close', c),
  ]) {
    final (yaw, pitch) = cam.yawPitch;
    parts.add(
      RoomPart(
        name,
        position: Vector3(cam.position.$1, cam.position.$2, cam.position.$3),
        rotation:
            Quaternion.axisAngle(Vector3(0, 1, 0), yaw) *
            Quaternion.axisAngle(Vector3(1, 0, 0), pitch),
        extras: {
          'battle': name == 'battle_camera' ? 'camera' : 'closeCamera',
          'aim': [cam.aim.$1, cam.aim.$2, cam.aim.$3],
          'fov': cam.fov,
          'framed': name == 'battle_camera' && b.camera == null,
        },
      ),
    );
  }
  if (d.outdoor && b.backdrop != BattleBackdrop.none) {
    parts.add(_backdrop(d, b.backdrop));
  }
  return parts;
}

/// How far out the backdrop's treeline and hills stand from the middle
/// (metres): past the area's corners.
(double, double) backdropRadii(RoomDesign d) {
  final corner = math.sqrt(d.widthM * d.widthM + d.depthM * d.depthM) / 2;
  return (corner + 12, corner + 34);
}

/// The far backdrop: a skirt of ground from the area's edge out under
/// it, then a treeline and/or far hills standing round it as
/// silhouettes in the haze (their colours already part way to the sky's,
/// more the farther; darker under a dark sky). Unlit, not fogged: the
/// haze is in its colours.
RoomPart _backdrop(RoomDesign d, BattleBackdrop kind) {
  // (The haze the colour the sky has at the horizon.)
  final sky = d.skyFade?.horizon ?? d.sky;
  final (rTrees, rHills) = backdropRadii(d);
  final lo = math.min(0.0, d.terrain?.span.$1 ?? 0);
  // (Its rows stand on the skirt, not down through it: see the area's
  // backdrop.)
  final base = lo - 0.06;
  // (A dark sky darkens the land: night, dusk.)
  int luma(int c) =>
      ((c >> 16 & 255) * 3 + (c >> 8 & 255) * 6 + (c & 255)) ~/ 10;
  final dark = (luma(sky) / luma(RoomDesign.defaultSky)).clamp(0.3, 1.0);
  int shade(int c, double k) => _bdMix(0xFF000000, c, k * dark);
  final ground = roomFinish(d.floor, FinishUse.floor).colour | 0xFF000000;
  final m = _TerrainMesh();
  const n = 160;
  double angle(int i) => i / n * 2 * math.pi;

  // (The skirt: from the area's edge out past the hills, flat.)
  final skirtY = lo - 0.06;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final outer = rHills + 6;
  for (var i = 0; i < n; i++) {
    final a0 = angle(i), a1 = angle(i + 1);
    (double, double) edge(double a) {
      final cx = math.cos(a), sz = math.sin(a);
      final k = math.min(
        cx.abs() < 1e-9 ? double.infinity : hw / cx.abs(),
        sz.abs() < 1e-9 ? double.infinity : hd / sz.abs(),
      );
      return (cx * k, sz * k);
    }

    final (ix0, iz0) = edge(a0);
    final (ix1, iz1) = edge(a1);
    final near = shade(_bdMix(ground, sky, 0.12), 0.8);
    final far = _bdMix(shade(ground, 0.7), sky, 0.7);
    final v = m._n;
    m
      .._vert(ix0, skirtY, iz0, 0, 1, 0, 0, 0, near)
      .._vert(ix1, skirtY, iz1, 0, 1, 0, 0, 0, near)
      .._vert(
        math.cos(a0) * outer,
        skirtY,
        math.sin(a0) * outer,
        0,
        1,
        0,
        0,
        0,
        far,
      )
      .._vert(
        math.cos(a1) * outer,
        skirtY,
        math.sin(a1) * outer,
        0,
        1,
        0,
        0,
        0,
        far,
      )
      .._tri(v, v + 2, v + 1)
      .._tri(v + 1, v + 2, v + 3);
  }

  // (A band standing round at radius [r]: its top through [outline]'s
  // points (angle, height) once round, from [base]; [low] and [high]
  // its colours at the foot and the top.)
  void ring(double r, List<(double, double)> outline, int low, int high) {
    for (var i = 0; i + 1 < outline.length; i++) {
      final (a0, h0) = outline[i];
      final (a1, h1) = outline[i + 1];
      final c0 = math.cos(a0), s0 = math.sin(a0);
      final c1 = math.cos(a1), s1 = math.sin(a1);
      final v = m._n;
      m
        .._vert(c0 * r, base, s0 * r, -c0, 0, -s0, 0, 0, low)
        .._vert(c1 * r, base, s1 * r, -c1, 0, -s1, 0, 0, low)
        .._vert(c0 * r, h0, s0 * r, -c0, 0, -s0, 0, 0, high)
        .._vert(c1 * r, h1, s1 * r, -c1, 0, -s1, 0, 0, high)
        .._tri(v, v + 1, v + 2)
        .._tri(v + 1, v + 3, v + 2);
    }
  }

  // (A band standing round at radius [r]: its top at height [top](a),
  // from [base]; [low] and [high] its colours at the foot and the top.)
  void band(
    double r,
    double Function(double a) top,
    int low,
    int high,
    int steps,
  ) => ring(
    r,
    [
      for (var i = 0; i <= steps; i++)
        (i / steps * 2 * math.pi, top(i / steps * 2 * math.pi)),
    ],
    low,
    high,
  );

  // (Smooth bumps round the ring: landscape's noise, wrapped round.)
  double fbm(double a, int seed, double scale) {
    var sum = 0.0, amp = 1.0, norm = 0.0;
    for (var o = 0; o < 4; o++) {
      final f = scale * (1 << o);
      sum += amp * noise(math.cos(a) * f, math.sin(a) * f, seed + o);
      norm += amp;
      amp *= 0.5;
    }
    return sum / norm;
  }

  final hills =
      kind == BattleBackdrop.hills || kind == BattleBackdrop.hillsAndTrees;
  final trees =
      kind == BattleBackdrop.treeline || kind == BattleBackdrop.hillsAndTrees;
  if (hills) {
    // (Two rows: the far one taller and hazier.)
    final h = 5 + rHills * 0.12;
    final farHill = _bdMix(shade(0xFF5E7A6A, 1), sky, 0.62);
    band(
      rHills + 10,
      (a) => lo + h * 1.3 * (0.45 + 0.55 * (0.5 + fbm(a, 71, 1.3))),
      farHill,
      _bdMix(farHill, sky, 0.2),
      n,
    );
    final nearHill = _bdMix(
      shade(_bdMix(ground, 0xFF3C5A3C, 0.5), 1),
      sky,
      0.45,
    );
    band(
      rHills,
      (a) => lo + h * (0.25 + 0.75 * (0.5 + fbm(a, 23, 1.8))),
      nearHill,
      _bdMix(nearHill, sky, 0.12),
      n,
    );
  }
  if (trees) {
    // (A treeline: two rows of trees of uneven widths and heights, most
    // of them pointed firs in tiers, some round-topped; the back row
    // taller and hazier.)
    final tree = shade(0xFF2C4A2E, 1);
    final h = 4.5 + rTrees * 0.03;
    List<(double, double)> tops(double r, int seed, double tall) {
      final rnd = math.Random(seed);
      final pts = <(double, double)>[];
      var a = 0.0;
      while (a < 2 * math.pi) {
        final w = (2.2 + rnd.nextDouble() * 2.8) / r;
        final th =
            tall *
            (0.85 + 0.3 * (0.5 + fbm(a, 9, 2.0))) *
            (0.6 + 0.4 * rnd.nextDouble());
        void at(double f, double k) => pts.add((a + w * f, lo + th * k));
        if (rnd.nextDouble() < 0.28) {
          // (Round-topped: a crown of bumps.)
          at(0, 0.2);
          for (var k = 1; k < 10; k++) {
            final x = k / 10;
            final dome = math.sqrt(1 - (2 * x - 1) * (2 * x - 1));
            at(x, 0.3 + 0.7 * dome * (0.88 + 0.12 * rnd.nextDouble()));
          }
        } else {
          // (A fir: tiers of branches up to its point.)
          at(0, 0.3);
          at(0.12, 0.42);
          at(0.2, 0.38);
          at(0.3, 0.64);
          at(0.36, 0.6);
          at(0.44, 0.86);
          at(0.5, 1);
          at(0.56, 0.86);
          at(0.64, 0.6);
          at(0.7, 0.64);
          at(0.8, 0.38);
          at(0.88, 0.42);
        }
        a += w;
      }
      final (_, first) = pts.first;
      return [
        for (final p in pts)
          if (p.$1 < 2 * math.pi) p,
        (2 * math.pi, first),
      ];
    }

    final back = _bdMix(tree, sky, 0.48);
    ring(
      rTrees + 7,
      tops(rTrees + 7, 31, h * 1.15),
      back,
      _bdMix(back, sky, 0.1),
    );
    final front = _bdMix(tree, sky, 0.3);
    ring(
      rTrees,
      tops(rTrees, 17, h),
      shade(front, 0.8),
      _bdMix(front, sky, 0.06),
    );
  }
  return RoomPart(
    'battle_backdrop',
    mesh: m.build(),
    material: 'backdrop',
    layer: -3,
    extras: {'battle': 'backdrop', 'backdrop': kind.name},
  );
}

/// [a] toward [b] by [t] (0..1), opaque.
int _bdMix(int a, int b, double t) {
  int ch(int s) {
    final x = a >> s & 255, y = b >> s & 255;
    return (x + (y - x) * t).round().clamp(0, 255);
  }

  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// The marked spots' parts (marks.dart): an empty node for each,
/// `mark_<kind>_<n>` (its name, [markNames]), standing on the ground (or
/// a deck), turned the way it faces; extras `mark` (its kind), `index`,
/// `facing` ([sin, cos] of its turn: the way it faces in x, z) and an
/// exit's `to`. No mesh: a game puts its people, chests and doorways
/// there.
List<RoomPart> _markParts(RoomDesign d) {
  final names = markNames(d.marks);
  return [
    for (final (i, m) in d.marks.indexed)
      () {
        final (x, y, z) = markAt(d, m);
        final turn = m.facing * math.pi / 180;
        final n = names[i];
        return RoomPart(
          'mark_$n',
          position: Vector3(x, y, z),
          rotation: Quaternion.axisAngle(Vector3(0, 1, 0), turn),
          extras: {
            'mark': m.kind.name,
            'name': n,
            'index': int.parse(n.substring(n.lastIndexOf('_') + 1)),
            'facing': [
              (math.sin(turn) * 1000).round() / 1000,
              (math.cos(turn) * 1000).round() / 1000,
            ],
            if (m.kind == MarkKind.exit && m.to.isNotEmpty) 'to': m.to,
          },
        );
      }(),
  ];
}
