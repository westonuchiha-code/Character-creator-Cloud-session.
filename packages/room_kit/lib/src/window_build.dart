part of 'build.dart';

// Real glass windows (window_view.dart, [OpeningStyle.glass]): one
// window seen from both sides. A building's has a shallow piece of room
// behind it, a room's has the outlook past it, and both are the same
// frame, bars, glass and things on it, built here once in the window's
// own space: x to the right seen from outside with 0 its middle, y up
// from its floor, z out of the building with 0 at the glass.
//
// The piece of room is unlit triangles with its light in their colours
// (lit, and as it is unlit; one shown), so it looks the same in any game
// and costs a phone next to nothing: the sun and a game's lamps never
// reach into it through the walls.

/// A window's hole: its shape, its width, its sill and top.
typedef _Hole = ({HoleShape shape, double w, double y0, double y1});

/// How far the frame stands in from the hole, how thick it is, how wide
/// its bars are.
const _frameW = 0.05, _frameD = 0.045, _barW = 0.045;

/// A hole's outline, counter-clockwise seen from outside, [inset] in
/// from its edge.
List<(double, double)> _holeLine(_Hole h, [double inset = 0]) {
  final r = h.w / 2;
  switch (h.shape) {
    case HoleShape.round:
      return _arc((0, (h.y0 + h.y1) / 2), r - inset, 0, 360, 16);
    case HoleShape.arch:
      return [
        (-r + inset, h.y0 + inset),
        (r - inset, h.y0 + inset),
        ..._arc((0, h.y1 - r), r - inset, 0, 180, 8, closed: false),
      ];
    case HoleShape.square:
      return [
        (-r + inset, h.y0 + inset),
        (r - inset, h.y0 + inset),
        (r - inset, h.y1 - inset),
        (-r + inset, h.y1 - inset),
      ];
  }
}

/// How high the hole is at [x] (its top, [inset] in).
double _holeTop(_Hole h, double x, [double inset = 0]) {
  if (h.shape == HoleShape.square) return h.y1 - inset;
  final r = h.w / 2, c = r - inset;
  return h.y1 - r + math.sqrt(math.max(0, c * c - x * x));
}

/// The frame and bars of [h] in [colour] and its glass: as a building's
/// window has them (an upright bar in one wider than 1.1 m, every 1.5 m
/// along a band; a crossbar in a tall square one).
List<RoomPart> _windowGlass(String name, _Hole h, int colour) {
  final k = ShapeKit();
  k.mesh(
    _ring(_holeLine(h), _holeLine(h, _frameW), -_frameD / 2, _frameD / 2),
    colour,
    tex: 'worn',
    map: _worn,
  );
  void bar(double x0, double y0, double x1, double y1, double thick) => k.box(
    x1 - x0,
    y1 - y0,
    thick,
    colour,
    (x0 + x1) / 2,
    (y0 + y1) / 2,
    0,
    tex: 'worn',
    map: _worn,
  );
  if (h.shape != HoleShape.round) {
    final n = h.w > 2.4 ? (h.w / 1.5).round() : (h.w > 1.1 ? 2 : 1);
    for (var i = 1; i < n; i++) {
      final x = -h.w / 2 + h.w * i / n;
      bar(
        x - _barW / 2,
        h.y0 + _frameW - 0.004,
        x + _barW / 2,
        _holeTop(h, x.abs() + _barW / 2, _frameW) + 0.002,
        _frameD - 0.012,
      );
    }
    if (h.shape == HoleShape.square && h.w <= 2.4 && h.y1 - h.y0 > 1) {
      final y = h.y0 + (h.y1 - h.y0) * 0.62;
      final edges = [
        -h.w / 2 + _frameW - 0.004,
        for (var i = 1; i < n; i++) ...[
          -h.w / 2 + h.w * i / n - _barW / 2,
          -h.w / 2 + h.w * i / n + _barW / 2,
        ],
        h.w / 2 - _frameW + 0.004,
      ];
      for (var i = 0; i < edges.length; i += 2) {
        bar(
          edges[i],
          y - _barW / 2,
          edges[i + 1],
          y + _barW / 2,
          _frameD - 0.016,
        );
      }
    }
  }
  final glass = MeshBuilder();
  final line = _holeLine(h, _frameW - 0.004);
  final my = (h.y0 + h.y1) / 2;
  for (var i = 0; i < line.length; i++) {
    final a = line[i], b = line[(i + 1) % line.length];
    _tri(
      glass,
      Vector3(0, my, 0),
      Vector3(a.$1, a.$2, 0),
      Vector3(b.$1, b.$2, 0),
      Vector3(0, 0, 1),
    );
  }
  return [
    ..._kitParts('${name}_frame', k.parts),
    RoomPart(
      '${name}_glass',
      mesh: _coloured(glass.build(), 0xFF9FB4B8),
      material: 'glass',
    ),
  ];
}

/// Boards nailed over [h] from outside, their backs at [z]: old planks,
/// no two alike, with gaps the light comes through, one across the rest.
List<ShapePart> _windowBoards(_Hole h, double z, int seed) {
  double rnd(int i, int j) => (_seedOf('$seed:$i:$j') % 1000) / 1000;
  final out = <ShapePart>[];
  void plank(
    double x,
    double y,
    double long,
    double wide,
    double turn,
    double at,
    int i,
  ) {
    final k = ShapeKit();
    const greys = [0xFF7C6C58, 0xFF6C5E4E, 0xFF87765F, 0xFF62564A];
    realShape((r) {
      r.block(
        -long / 2,
        -wide / 2,
        0,
        long / 2,
        wide / 2,
        0.022,
        greys[_seedOf('$seed:$i') % greys.length],
        'rl_boards',
        r: 0.004,
      );
      for (final e in [-1.0, 1.0]) {
        for (final s in [-0.27, 0.27]) {
          r.turned(
            Vector3(e * (long / 2 - 0.045 - 0.02 * rnd(i, 7)), s * wide, 0.022),
            Vector3(0, 0, 1),
            const [(0, 0.006), (0.002, 0.005)],
            0xFF4A4038,
            'rl_steel',
            sides: 5,
            first: false,
          );
        }
      }
    })(k);
    final put =
        Matrix4.translation(Vector3(x, y, at)) * Matrix4.rotationZ(turn);
    out.addAll([
      for (final p in k.parts)
        ShapePart(
          p.group,
          p.mesh,
          p.colour,
          put * p.transform,
          tex: p.tex,
          map: p.map,
        ),
    ]);
  }

  var y = h.y0 - 0.05, i = 0;
  while (y < h.y1 - 0.06) {
    final wide = 0.14 + 0.06 * rnd(i, 1);
    final mid = y + wide / 2;
    // (As long as the hole is wide there, and a hand over each side.)
    final up = math.max(0.0, mid - (h.y1 - h.w / 2));
    final half = h.shape == HoleShape.square
        ? h.w / 2
        : h.shape == HoleShape.arch
        ? math.sqrt(math.max(0.09, h.w * h.w / 4 - up * up * 0.8))
        : h.w / 2;
    final long = half * 2 + 0.2 + 0.12 * rnd(i, 2);
    final turn = (rnd(i, 3) - 0.5) * 0.05;
    plank(0.04 * (rnd(i, 4) - 0.5), mid, long, wide, turn, z, i);
    // (The tilt eats into the gap on one side.)
    y += wide + 0.045 + 0.05 * rnd(i, 5) + long * 0.012;
    i++;
  }
  plank(
    0.03,
    (h.y0 + h.y1) / 2 - 0.04,
    math.sqrt(h.w * h.w + 0.75),
    0.15,
    0.52,
    z + 0.0235,
    99,
  );
  return out;
}

/// What is [on] window [h], from both sides: [outer] the wall's outside
/// face, [inner] its inside one (metres from the glass).
List<RoomPart> _windowThings(
  String name,
  _Hole h,
  List<WindowThing> on,
  double outer,
  double inner,
  int seed,
) => [
  for (final w in on)
    RoomPart(
      '${name}_${w.name}',
      extras: {'on': w.name},
      children: _kitParts('${name}_${w.name}_wood', switch (w) {
        WindowThing.boards => _windowBoards(h, outer + 0.028, seed),
      }),
    ),
];

/// A real glass window from the inside, its hole [l] wide from [y0] to
/// [y1], in the opening's space (x along the wall from the hole's end,
/// z 0 the room's face of the wall).
List<RoomPart> _insideWindow(RoomOpening o, double l, double y0, double y1) {
  final h = (shape: o.hole, w: l, y0: y0, y1: y1);
  final c = o.trim ?? RoomOpening.plainTrim;
  const t = wallThickness;
  // (The glass a little back from the wall's middle, toward the room.)
  const inner = 0.055, outer = t - inner;
  final name = 'window_${o.id}';
  // (The trim round the hole on both faces, and the sill inside.)
  final k = ShapeKit();
  final line = _holeLine(h), wide = _holeLine(h, -_trimW);
  for (final z in [outer + 0.002, -inner - 0.002 - _trimD]) {
    k.mesh(
      _ring(wide, line, z, z + _trimD),
      shade(c, 0.94),
      tex: 'worn',
      map: _worn,
    );
  }
  if (h.shape != HoleShape.round) {
    k.box(
      l + 0.16,
      0.03,
      0.13,
      c,
      0,
      y0 + 0.0155,
      -inner - 0.029,
      tex: 'worn',
      map: _worn,
    );
  }
  final view = o.view;
  return [
    RoomPart(
      '${name}_window',
      position: Vector3(l / 2, 0, -inner),
      rotation: Quaternion.axisAngle(Vector3(0, 1, 0), math.pi),
      children: [
        ..._windowGlass(name, h, c),
        ..._kitParts('${name}_trim', k.parts),
        ..._windowThings(name, h, o.on, outer, inner, _seedOf(o.id)),
        if (view != null)
          RoomPart(
            '${name}_outlook',
            mesh: _outlook(h, outer),
            material: 'glow:${view.picture}',
            extras: {'outlook': view.name},
          ),
      ],
    ),
  ];
}

/// The sheet window [h]'s outlook is on: curved round the outside of it,
/// facing the glass, far enough out that it moves behind the bars as
/// someone walks by, and tall enough to fill the glass from up close.
Mesh _outlook(_Hole h, double outer) {
  const n = 10, out = 1.7;
  final half = h.w / 2 + 0.9;
  final lo = h.y0 - 1.2, hi = h.y1 + 1.1, z0 = outer + 0.04;
  final b = MeshBuilder();
  (double, double) at(int i) {
    final a = math.pi * i / n;
    return (-half * math.cos(a), z0 + out * math.pow(math.sin(a), 0.7));
  }

  final long = [0.0];
  for (var i = 1; i <= n; i++) {
    final (x0, a0) = at(i - 1);
    final (x1, a1) = at(i);
    long.add(
      long.last + math.sqrt((x1 - x0) * (x1 - x0) + (a1 - a0) * (a1 - a0)),
    );
  }
  for (var i = 0; i < n; i++) {
    final (x0, a0) = at(i);
    final (x1, a1) = at(i + 1);
    final u0 = long[i] / long.last, u1 = long[i + 1] / long.last;
    final p = Vector3(x0, lo, a0), q = Vector3(x1, lo, a1);
    final r = Vector3(x1, hi, a1), s = Vector3(x0, hi, a0);
    final face = Vector3(0, (lo + hi) / 2, 0) - (p + r) * 0.5;
    _tri(b, p, q, r, face, uv: [(u0, 1), (u1, 1), (u1, 0)]);
    _tri(b, p, r, s, face, uv: [(u0, 1), (u1, 0), (u0, 0)]);
    // (The ground and the fog overhead, back to the wall.)
    for (final (y, v, up) in [(lo, 0.995, 1.0), (hi, 0.005, -1.0)]) {
      _tri(
        b,
        Vector3(x0, y, a0),
        Vector3(x1, y, a1),
        Vector3(0, y, z0),
        Vector3(0, up, 0),
        uv: [(u0, v), (u1, v), (0.5, v)],
      );
    }
  }
  return b.build();
}

/// Window [h] of a building with real glass, set [dd] back in the wall:
/// its frame in [trim], what is on it, and the piece of room [v] behind
/// it, from [left] to [right] of its middle, [deep] metres at most and
/// [tall] high, [lit] or not now.
RoomPart _roomWindow(
  RoomDesign d,
  String name,
  String key,
  _Hole h,
  WindowView v, {
  required double dd,
  required double left,
  required double right,
  required double deep,
  required double tall,
  required int trim,
  required bool lit,
}) {
  final depth = math.min(v.depth, deep);
  final parts = <(Mesh, String)>[];
  final lamps = <(Vector3, int, double)>[];
  // (Its walls, floor and ceiling, cut fine enough for its light.)
  final k = ShapeKit();
  realShape((r) {
    void wall(Vector3 o, Vector3 u, Vector3 w, int c, String tex) {
      final nu = math.max(1, (u.length / 0.4).round());
      final nw = math.max(1, (w.length / 0.4).round());
      Vector3 at(int i, int j) => o + u * (i / nu) + w * (j / nw);
      for (var i = 0; i < nu; i++) {
        for (var j = 0; j < nw; j++) {
          r.quad(
            at(i, j),
            at(i + 1, j),
            at(i + 1, j + 1),
            at(i, j + 1),
            c,
            tex,
          );
        }
      }
    }

    const z = -0.03;
    final x = Vector3(right - left, 0, 0), y = Vector3(0, tall, 0);
    final out = Vector3(0, 0, depth + z);
    final back = Vector3(left, 0, -depth), far = Vector3(right, 0, -depth);
    wall(back, x, y, v.walls, 'rl_plaster');
    wall(back, out, x, v.floor, 'rl_boards');
    wall(back + y, x, out, shade(v.walls, 1.12), 'rl_plaster');
    wall(back, y, out, v.walls, 'rl_plaster');
    wall(far, out, y, v.walls, 'rl_plaster');
  })(k);
  for (final p in _kitParts('shell', k.parts)) {
    parts.add((p.mesh!, p.material));
  }
  // (What stands in it, each as the room itself would build it.)
  var top = 0.0;
  for (final item in v.things) {
    final t = roomObjectType(item.type);
    if (t == null) continue;
    final y = item.on ? top : 0.0;
    top = y + (t.tags.surfaceTop ?? t.height);
    var o = PlacedObject(
      id: 'x',
      type: t.id,
      x: 0,
      z: 0,
      turn: 0,
      state: {...t.tags.startState},
      colourway: item.colourway,
    );
    if (t.tags.states.contains(item.value)) o = o.withValue(item.value);
    var part = _object(t, o);
    if (d.realistic) part = _realisticThing(part, t.id);
    final at =
        Matrix4.translation(Vector3(item.x, y, -item.back)) *
        Matrix4.rotationY(item.turn * math.pi / 180);
    void gather(RoomPart p, Matrix4 up) {
      if (!p.visible || p.extras['visible'] == false) return;
      final m = up * Matrix4.compose(p.position, p.rotation, Vector3.all(1));
      if (p.mesh case final mesh?) parts.add((_moved(mesh, m), p.material));
      for (final c in p.children) {
        gather(c, m);
      }
    }

    for (final c in part.children) {
      gather(c, at);
    }
    if (t.tags.light case final l? when startedObject(t, o).flag('on')) {
      lamps.add((
        at.transformed3(Vector3(l.x, l.y, l.z)),
        l.colour,
        0.9 * l.power,
      ));
    }
  }
  // (With no lamp of its own on, its light hangs from the ceiling; a
  // screen's comes from low at one side.)
  final light = v.light;
  if (lamps.isEmpty && light.power > 0) {
    lamps.add((
      light == WindowLight.screen
          ? Vector3(right - 0.2, 0.9, -depth * 0.6)
          : Vector3(0, tall - 0.35, -depth * 0.6),
      light.colour,
      light.power * 1.1,
    ));
  }
  final merged = <String, List<Mesh>>{};
  for (final (m, material) in parts) {
    (merged[material] ??= []).add(m);
  }
  RoomPart room(bool on) {
    final now = on && light.power > 0;
    return RoomPart(
      '${name}_room_${on ? 'lit' : 'unlit'}',
      extras: {'state': 'lit', 'litWhen': on, if (on != lit) 'visible': false},
      children: [
        for (final MapEntry(key: material, value: meshes) in merged.entries)
          RoomPart(
            '${name}_room_${on ? 'lit' : 'unlit'}_'
            '${material.replaceAll(':', '_')}',
            mesh: _windowLit(
              meshes,
              now ? lamps : const [],
              light,
              glow: now && _glowPart(material),
            ),
            material: material == 'glass' || material == 'clear'
                ? material
                : material.contains(':')
                ? 'glow:${material.split(':').last}'
                : 'glow',
            extras: {if (on != lit) 'visible': false},
          ),
      ],
    );
  }

  final person = v.person;
  return RoomPart(
    name,
    extras: {
      'window': {
        'key': key,
        'shape': h.shape.name,
        'width': round4(h.w),
        'sill': round4(h.y0),
        'top': round4(h.y1),
        'depth': round4(depth),
        ...v.toJson()..remove('depth'),
      },
    },
    children: [
      ..._windowGlass(name, h, trim),
      ..._windowThings(name, h, v.on, dd, 0.1, _seedOf(name)),
      room(true),
      room(false),
      if (person != null)
        RoomPart(
          '${name}_person',
          position: Vector3(person.x, 0, -person.back),
          rotation: Quaternion.axisAngle(
            Vector3(0, 1, 0),
            person.turn * math.pi / 180,
          ),
          extras: {
            'person': {
              'pose': person.seat > 0 ? 'sit' : 'stand',
              if (person.seat > 0) 'seat': person.seat,
              // (What lights them: a game's own light, or their colours.)
              'light': {
                'colour': colourHex(
                  light.power == 0 || lamps.isEmpty
                      ? WindowLight.none.colour
                      : lamps.first.$2,
                ),
                'power': light.power,
              },
            },
          },
        ),
    ],
  );
}

/// [m] moved by [at].
Mesh _moved(Mesh m, Matrix4 at) {
  final pos = Float32List(m.positions.length);
  final nor = Float32List(m.normals.length);
  for (var i = 0; i < m.vertexCount; i++) {
    final p = at.transformed3(_v3(m.positions, i));
    final n = at.rotated3(_v3(m.normals, i));
    pos.setAll(i * 3, [p.x, p.y, p.z]);
    nor.setAll(i * 3, [n.x, n.y, n.z]);
  }
  return Mesh(
    positions: pos,
    normals: nor,
    uvs: m.uvs,
    indices: m.indices,
    colors: m.colors,
  );
}

/// [meshes] as one with the light of [lamps] (where, colour, how strong)
/// in their colours ([glow]: as they are, lit themselves), and what
/// little comes in at the glass.
Mesh _windowLit(
  List<Mesh> meshes,
  List<(Vector3, int, double)> lamps,
  WindowLight light, {
  required bool glow,
}) {
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final col = <int>[], idx = <int>[];
  for (final m in meshes) {
    final from = pos.length ~/ 3;
    pos.addAll(m.positions);
    nor.addAll(m.normals);
    uv.addAll(m.uvs);
    idx.addAll([for (final i in m.indices) i + from]);
    for (var i = 0; i < m.vertexCount; i++) {
      final c = m.colors?[i] ?? 0xFFFFFFFF;
      if (glow) {
        col.add(c);
        continue;
      }
      final p = _v3(m.positions, i), n = _v3(m.normals, i);
      // (The dusk outside, a little of it as far in as the glass lets.)
      final near = (1 + p.z / 1.6).clamp(0.0, 1.0);
      final day = 0.1 + 0.16 * near * (0.6 + 0.4 * n.z.clamp(0.0, 1.0));
      var r = day * 0.78, g = day * 0.9, b = day;
      for (final (at, colour, power) in lamps) {
        final to = at - p, far = to.length;
        final face = far < 1e-6 ? 1.0 : (n.dot(to) / far).clamp(-1.0, 1.0);
        final k =
            power *
            (0.24 + 0.76 * math.max(0.0, face * 0.8 + 0.2)) *
            1.25 /
            (1 + 0.75 * far * far);
        r += k * (colour >> 16 & 255) / 255;
        g += k * (colour >> 8 & 255) / 255;
        b += k * (colour & 255) / 255;
      }
      int ch(int s, double k) =>
          ((c >> s & 255) * math.min(k, 1.15)).round().clamp(0, 255);
      col.add(c & 0xFF000000 | ch(16, r) << 16 | ch(8, g) << 8 | ch(0, b));
    }
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(idx),
    colors: Uint32List.fromList(col),
  );
}
