part of 'build.dart';

// Puddles after rain (master list step 10j4, part 1): each of
// [streetPuddles] built as a flat ragged pool lying a hair over the
// street, pavement or lot it is on, its colours baked (no real
// reflections: the PS1 look): the sky it shows, darker at its rim, a
// sheen in its middle, and the colour of the lights near it (lamps,
// lit signs, shop fronts, traffic lights: whatever glows), stronger the
// darker it is. Shown when the area is wet ([RoomDesign.rainy]), in the
// model and the file either way.

/// A light the puddles take a tint from: where, its colour, reach and
/// strength, and whose (the node it is part of).
typedef _Tint = ({
  Vector3 at,
  int colour,
  double range,
  double strength,
  String owner,
  String? signal,
});

/// What tints the puddles of [d]: its lights that are on
/// ([lights]: their pools, as strongly as it is night), and every part
/// that glows in [root] (signs, lit windows, screens, lamp heads, signal
/// lamps), gathered in 2 m cells, a little even by day.
List<_Tint> _puddleTints(RoomDesign d, RoomPart root, List<RoomLight> lights) {
  final night = outdoorNight(d);
  final out = <_Tint>[
    if (night > 0)
      for (final l in lights)
        if (l.on)
          (
            at: l.position,
            colour: l.tag.colour,
            range: l.tag.range,
            strength: night * 1.1 * l.tag.power,
            owner: 'obj_${l.objectId}',
            signal: null,
          ),
  ];
  // (By day a glow hardly shows in the water; at night it does.)
  final glowK = 0.12 + 0.88 * night;
  // (Each 2 m cell's sum of glowing points: x, y, z, r, g, b, count.)
  final cells = <String, List<double>>{};
  final owners = <String, String>{};
  void walk(RoomPart p, Matrix4 parent, String owner) {
    if (!p.visible || p.extras['visible'] == false) return;
    final at = parent.multiplied(
      Matrix4.compose(p.position, p.rotation, Vector3.all(1)),
    );
    // (A traffic light's lens: not lit here (the game lights it), but
    // where it is and its colour, for the puddles' data.)
    if (p.extras['signal'] case final String g) {
      final v = at.transform3(Vector3.zero());
      out.add((
        at: v,
        colour: switch (g) {
          'red' => 0xFFE83A2A,
          'amber' => 0xFFF0A020,
          _ => 0xFF2AC86A,
        },
        range: 4,
        strength: 0.9,
        owner: p.name,
        signal: g,
      ));
    }
    final m = p.mesh;
    final glows =
        p.material == 'glow' ||
        p.material.startsWith('glow:') ||
        (p.extras['glow'] == true && !p.material.startsWith('dim'));
    if (glows && m != null && m.vertexCount > 0) {
      final pos = m.positions, cols = m.colors;
      for (var i = 0; i < m.vertexCount; i++) {
        final v = at.transform3(
          Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]),
        );
        final key =
            '${(v.x / 2).floor()},${(v.y / 2).floor()},${(v.z / 2).floor()}';
        final c = cols == null ? 0xFFFFE6B0 : cols[i];
        final s = cells[key] ??= List.filled(7, 0);
        s[0] += v.x;
        s[1] += v.y;
        s[2] += v.z;
        s[3] += (c >> 16 & 255).toDouble();
        s[4] += (c >> 8 & 255).toDouble();
        s[5] += (c & 255).toDouble();
        s[6] += 1;
        owners[key] = owner;
      }
    }
    for (final c in p.children) {
      walk(c, at, owner);
    }
  }

  for (final c in root.children) {
    // (Not the puddles themselves, nor the ground.)
    if (c.name.startsWith('puddle_') || c.layer < 0) continue;
    walk(c, Matrix4.identity(), c.name);
  }
  for (final e in cells.entries) {
    final s = e.value;
    final n = s[6];
    int ch(double v) => (v / n).round().clamp(0, 255);
    out.add((
      at: Vector3(s[0] / n, s[1] / n, s[2] / n),
      colour: 0xFF000000 | ch(s[3]) << 16 | ch(s[4]) << 8 | ch(s[5]),
      range: 3.5,
      strength: glowK * 0.9,
      owner: owners[e.key]!,
      signal: null,
    ));
  }
  return out;
}

/// How dark a puddle is seen from straight above, of the colour it
/// throws back, and how much of that colour its mirror adds seen low
/// across it.
const puddleDeep = 0.42, puddleMirror = 0.9;

int _scaled(int c, double k) {
  int ch(int s) => ((c >> s & 255) * k).round().clamp(0, 255);
  return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
}

/// [d]'s puddles as parts (`puddle_<n>`, material `puddle`: unlit, its
/// light in its colours), on the ground's layer over the streets.
List<RoomPart> _puddleParts(
  RoomDesign d,
  RoomPart root,
  List<RoomLight> lights, [
  RoomRegion? only,
]) {
  final puddles = [
    for (final p in streetPuddles(d))
      if (only == null ||
          only.holds(p.x, p.z, math.max(p.along, p.across) + 0.1))
        p,
  ];
  if (puddles.isEmpty) return const [];
  final all = _puddleTints(d, root, lights);
  const c = RoomDesign.cell;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final night = outdoorNight(d);
  // (The sky it shows: the area's, darker; darker still at night.)
  int mixC(int a, int b, double t) {
    int ch(int s) =>
        ((a >> s & 255) + ((b >> s & 255) - (a >> s & 255)) * t).round();
    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  final sky = mixC(0xFF14171D, d.skyFade?.horizon ?? d.sky, 0.55);
  final parts = <RoomPart>[];
  for (final p in puddles) {
    // (The lights that can reach any of it.)
    final wide = math.max(p.along, p.across) + 0.5;
    final tints = [
      for (final t in all)
        if ((t.at.x - p.x).abs() <= 2 * t.range + wide &&
            (t.at.z - p.z).abs() <= 2 * t.range + wide)
          t,
    ];
    double y(double x, double z) =>
        landAtGrid(d, (x + hw) / c, (z + hd) / c) +
        math.max(streetLift, streetRaise(d, x, z)) +
        0.012;
    final ax = math.sin(p.yaw), az = math.cos(p.yaw);
    // (Its ragged edge: a radius for each of 14 points round it.)
    const n = 14;
    final rag = [
      for (var k = 0; k < n; k++) 0.78 + 0.22 * ((p.seed >> (k % 24)) & 7) / 7,
    ];
    final pos = <double>[], cols = <int>[];
    // (Each light's pull on the puddle's middle: its data.)
    final pull = <_Tint, double>{};
    double reach(_Tint t, Vector3 w) {
      final d2 = (t.at - w).length2;
      if (d2 > 4 * t.range * t.range) return 0;
      final k = t.strength / (1 + d2 / (t.range * t.range) * 4);
      return k < 0.03 ? 0 : k;
    }

    void vertex(double a, double b, double shade, double sheen) {
      // (a along its long way, b across.)
      final x = p.x + ax * a + az * b, z = p.z + az * a - ax * b;
      final wy = y(x, z);
      pos.addAll([x, wy, z]);
      var r = (sky >> 16 & 255) * shade,
          g = (sky >> 8 & 255) * shade,
          bl = (sky & 255) * shade;
      r += (0xD8 - r) * sheen;
      g += (0xE0 - g) * sheen;
      bl += (0xEA - bl) * sheen;
      // (The lights near it: their colours mixed, the nearest and
      // brightest counting most, added over the sky's as strongly as
      // they reach and darker toward the rim: a red sign makes a red
      // puddle, not a white one.)
      final w = Vector3(x, wy, z);
      var kk = 0.0, k2 = 0.0, tr = 0.0, tg = 0.0, tb = 0.0;
      for (final t in tints) {
        if (t.signal != null) continue;
        final k = reach(t, w);
        if (k == 0) continue;
        kk += k;
        k2 += k * k;
        tr += (t.colour >> 16 & 255) * k * k;
        tg += (t.colour >> 8 & 255) * k * k;
        tb += (t.colour & 255) * k * k;
      }
      if (kk > 0) {
        final add = 0.72 * shade * (1 - math.exp(-1.3 * kk));
        r = r * (1 - add * 0.5) + tr / k2 * add;
        g = g * (1 - add * 0.5) + tg / k2 * add;
        bl = bl * (1 - add * 0.5) + tb / k2 * add;
      }
      cols.add(
        0xFF000000 |
            r.round().clamp(0, 255) << 16 |
            g.round().clamp(0, 255) << 8 |
            bl.round().clamp(0, 255),
      );
    }

    {
      final mid = Vector3(p.x, y(p.x, p.z), p.z);
      for (final t in tints) {
        // (Its edge's nearest point counts too: a long puddle.)
        final k = reach(t, mid);
        if (k > 0) pull[t] = (pull[t] ?? 0) + k;
      }
    }

    // The middle (a sheen), a ring halfway, the rim (darker).
    vertex(0, 0, 1.0, 0.18 * (1 - night * 0.6));
    for (final (f, shade) in const [(0.55, 0.95), (1.0, 0.72)]) {
      for (var k = 0; k < n; k++) {
        final t = k * 2 * math.pi / n;
        vertex(
          math.cos(t) * p.along * rag[k] * f,
          math.sin(t) * p.across * rag[k] * f,
          shade,
          f < 1 ? 0.06 * (1 - night * 0.6) : 0,
        );
      }
    }
    final idx = <int>[];
    for (var k = 0; k < n; k++) {
      final a = 1 + k, b = 1 + (k + 1) % n;
      // (Facing up: its points run clockwise seen from above, as its
      // long way and across make a mirror of x and z.)
      idx.addAll([0, a, b]);
      final oa = 1 + n + k, ob = 1 + n + (k + 1) % n;
      idx.addAll([a, ob, b, a, oa, ob]);
    }
    final vn = pos.length ~/ 3;
    final mesh = Mesh(
      positions: Float32List.fromList(pos),
      normals: Float32List.fromList([
        for (var i = 0; i < vn; i++) ...[0.0, 1.0, 0.0],
      ]),
      uvs: Float32List(vn * 2),
      indices: Uint32List.fromList(idx),
      // (Seen from above: dark water, the ground showing under it.)
      colors: Uint32List.fromList([
        for (final c in cols) _scaled(c, puddleDeep),
      ]),
    );
    // (Its mirror: what it throws back of the sky and the lights, added
    // over it, hardly from above and in full seen low across it; inside
    // it, shown and hidden with it. wet_shine_build.dart.)
    final lifted = Float32List.fromList(pos);
    for (var i = 1; i < lifted.length; i += 3) {
      lifted[i] += puddleShineLift;
    }
    final mirror = RoomPart(
      '${p.id}_shine',
      mesh: Mesh(
        positions: lifted,
        normals: mesh.normals,
        uvs: mesh.uvs,
        indices: mesh.indices,
        colors: Uint32List.fromList([
          for (final c in cols) _scaled(c, puddleMirror),
        ]),
      ),
      material: wetShineMaterial,
      extras: {'wetShine': true, 'of': p.id},
    );
    parts.add(
      RoomPart(
        p.id,
        mesh: mesh,
        material: 'puddle',
        layer: -1,
        children: [mirror],
        extras: {
          'puddle': p.id,
          'kind': p.kind,
          'onStreet': ?p.street,
          'onBuilding': ?p.building,
          'centre': [round4(p.x), round4(y(p.x, p.z)), round4(p.z)],
          'size': [round4(p.along * 2), round4(p.across * 2)],
          'yaw': round4(p.yaw * 180 / math.pi),
          // (Its colour in the middle: what it throws back, seen low.)
          'tint': _hex(cols.first),
          // (What tints it, nearest first: whose light, its colour and
          // its pull (0..1) on the middle; a game turning a light off or
          // a signal to red can tint it again from these.)
          'lights': [
            for (final e
                in (pull.entries.where((e) => e.key.signal == null).toList()
                  ..sort((a, b) => b.value.compareTo(a.value))))
              {
                'of': e.key.owner,
                'colour': _hex(e.key.colour),
                'pull': round4(math.min(1, e.value)),
              },
          ],
          if (pull.keys.any((t) => t.signal != null))
            'signals': [
              for (final e in pull.entries)
                if (e.key.signal case final g?)
                  {
                    'of': e.key.owner,
                    'signal': g,
                    'colour': _hex(e.key.colour),
                    'pull': round4(math.min(1, e.value)),
                  },
            ],
          if (!d.rainy) 'visible': false,
        },
      ),
    );
  }
  return parts;
}

String _hex(int c) =>
    '#${(c & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
