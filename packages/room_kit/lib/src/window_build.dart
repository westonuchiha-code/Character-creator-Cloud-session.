part of 'build.dart';

// The tall windows ([OpeningStyle.tall], windows.dart) in their stone
// surrounds, and the light a window throws into the room
// ([RoomOpening.light]): its glass lit from outside, its own shape and
// glass cast in light on the floor, the decks and the walls it falls on
// (added to what is there, in parts of their own a game can switch), and
// a soft light round it, a lamp's own kind ([RoomLight]: the Creator
// lights with it, the .glb has it baked in).

/// The light a window casts: its picture in its colours, added to what
/// it falls on (`cast:<picture>`).
const castMaterial = 'cast:';

/// How engine3d draws it: all of its colour added, seen from any side.
const castClear = Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: true);

/// How steeply a window's light comes down (radians), and how much of
/// its colour the cast adds at strength 1.
const windowLightSlope = 50 * math.pi / 180, castStrength = 0.62;

/// How far the cast lies off what it is on (metres): over a rug on a
/// floor, over a wall's face.
const _castFloorLift = 0.022, _castWallLift = 0.006;

/// The cast and tall glass are cut this fine (metres): the PS1 look
/// bends a picture across a big triangle.
const _glassCut = 0.75;

/// The stone round a tall window, and its bars.
const _stoneColour = 0xFFE4D6BE, _ironColour = 0xFF3C3444;

/// How far opening [o]'s hole keeps in from the ends of its cells.
double openingInsetOf(RoomOpening o) => o.style == null
    ? 0
    : o.styleInfo?.tall == null
    ? openingInset
    : tallInset;

/// How high the wall of [run] is over the floor opening [o] is on
/// ([RoomDesign.floorOf]), its hole from [u0] to [u1]: the wall's
/// height; under the end of an arched ceiling, as high
/// as a tall window's own shape stays clear of the arch.
double _roomOver(
  RoomDesign d,
  WallRun run,
  RoomOpening o,
  double u0,
  double u1,
) {
  final foot = d.floorOf(o);
  final h = d.wallHeight - foot, shape = o.styleInfo?.tall;
  if (shape == null) return h;
  final (alongX, rise) = vaultRise(d);
  if (rise <= 0 || run.side.alongX == alongX) return h;
  final f = _wallFrame(d, run);
  final half = (alongX ? d.depthM : d.widthM) / 2;
  // (Across the arch, from its middle.)
  double arch(double u) {
    final a = alongX
        ? f.at.z - math.sin(f.turn) * u
        : f.at.x + math.cos(f.turn) * u;
    final s = (a / half).clamp(-1.0, 1.0);
    return h - rise + rise * math.sqrt(1 - s * s);
  }

  // (All of it over that floor: the arch springs that much lower.)

  for (var top = h; top > h - rise; top -= 0.05) {
    final (y0, y1) = openingSpan(o, u1 - u0, top);
    final (line, _) = tallOutline(shape, u0, u1 - u0, y0, y1);
    if (line.every((p) => p.$2 <= arch(p.$1) - 0.15)) return top;
  }
  return h - rise;
}

/// Opening [o]'s hole up the wall of [run] over the room's floor, its
/// bottom and top, from [u0] to [u1] along it.
(double, double) _spanOver(
  RoomDesign d,
  WallRun run,
  RoomOpening o,
  double u0,
  double u1,
) {
  final foot = d.floorOf(o);
  final (y0, y1) = o.style == null
      ? (o.bottom, o.top)
      : openingSpan(o, u1 - u0, _roomOver(d, run, o, u0, u1));
  return (foot + y0, foot + y1);
}

/// Opening [o]'s place: its run of wall and frame, its hole along the
/// wall and up it (null: not on a wall).
({
  WallRun run,
  ({Vector3 at, double turn, double len, double Function(int) u}) f,
  double u0,
  double u1,
  double y0,
  double y1,
})?
_holeOf(RoomDesign d, RoomOpening o) {
  final run = d.runOf(o);
  if (run == null) return null;
  final f = _wallFrame(d, run);
  final a = f.u(o.at), b = f.u(o.at + o.width), inset = openingInsetOf(o);
  final u0 = math.min(a, b) + inset, u1 = math.max(a, b) - inset;
  final (y0, y1) = _spanOver(d, run, o, u0, u1);
  return (run: run, f: f, u0: u0, u1: u1, y0: y0, y1: y1);
}

/// The hole of opening [id] of [d] as it is built (metres): its bottom
/// and top over the floor, and its width (null: no such opening).
({double bottom, double top, double width})? openingHole(
  RoomDesign d,
  String id,
) {
  final o = d.opening(id);
  final h = o == null ? null : _holeOf(d, o);
  return h == null ? null : (bottom: h.y0, top: h.y1, width: h.u1 - h.u0);
}

/// [line] (open, right to left over the top) moved out by [w].
List<(double, double)> _outward(List<(double, double)> line, double w) {
  (double, double) normal((double, double) p, (double, double) q) {
    final dx = q.$1 - p.$1, dy = q.$2 - p.$2;
    final l = math.sqrt(dx * dx + dy * dy);
    return (dy / l, -dx / l);
  }

  return [
    for (var i = 0; i < line.length; i++)
      () {
        // (Its feet stand on straight sides: out along the wall.)
        final a = i == 0 ? (1.0, 0.0) : normal(line[i - 1], line[i]);
        final b = i == line.length - 1
            ? (-1.0, 0.0)
            : normal(line[i], line[i + 1]);
        final sx = a.$1 + b.$1, sy = a.$2 + b.$2;
        final k = 2 * w / math.max(0.8, sx * sx + sy * sy);
        return (line[i].$1 + sx * k, line[i].$2 + sy * k);
      }(),
  ];
}

/// A tall window's surround and bars in the hole [l] wide, [y0] to [y1]
/// (from x = 0; [line]: its outline).
void _tallFrame(
  ShapeKit k,
  TallShape shape,
  double l,
  double y0,
  double y1,
  WindowOutline line, [
  double t = wallThickness,
]) {
  const w = tallInset, proud = 0.05;
  final (outline, c) = line;
  const stone = TexMap(1, 1);
  void block(
    double bw,
    double bh,
    double bd,
    int col,
    double x,
    double y,
    double z,
  ) => k.box(bw, bh, bd, col, x, y, z, tex: 'dg_concrete', map: stone);

  // The surround, on both faces of the wall.
  for (final inside in [true, false]) {
    final z0 = inside ? 0.002 : -t - 0.002 - proud;
    final z1 = z0 + proud, zc = (z0 + z1) / 2;
    if (shape == TallShape.round) {
      final r =
          (outline.first.$1 - c.$1) * (outline.first.$1 - c.$1) +
          (outline.first.$2 - c.$2) * (outline.first.$2 - c.$2);
      final k1 = (math.sqrt(r) + w) / math.sqrt(r);
      k.mesh(
        _ring(
          [
            for (final p in outline)
              (c.$1 + (p.$1 - c.$1) * k1, c.$2 + (p.$2 - c.$2) * k1),
          ],
          outline,
          z0,
          z1,
        ),
        _stoneColour,
        tex: 'dg_concrete',
        map: stone,
      );
      continue;
    }
    var ys = y1;
    if (shape == TallShape.rect) {
      block(l + 2 * w, w, proud, _stoneColour, l / 2, y1 + w / 2, zc);
    } else {
      final arc = outline.sublist(0, outline.length - 2);
      ys = c.$2;
      k.mesh(
        _ring(_outward(arc, w), arc, z0, z1, closed: false),
        _stoneColour,
        tex: 'dg_concrete',
        map: stone,
      );
    }
    for (final x in [-w / 2, l + w / 2]) {
      block(w, ys - y0, proud, shade(_stoneColour, 0.96), x, (ys + y0) / 2, zc);
    }
    // (The sill: a slab standing out, sloped by nothing.)
    block(
      l + 2 * w,
      0.09,
      inside ? 0.14 : 0.1,
      shade(_stoneColour, 1.06),
      l / 2,
      y0 - 0.045,
      inside ? 0.002 + 0.07 : -t - 0.002 - 0.05,
    );
  }

  // The bars, before and behind the glass: stone uprights, thin iron
  // across; a round one's hub and spokes.
  for (final front in [true, false]) {
    (double, double) deep(double d) =>
        front ? (-0.034, d) : (-0.046 - 0.034 - d, -0.046);
    if (shape == TallShape.round) {
      final r = math.sqrt(
        math.pow(outline.first.$1 - c.$1, 2) +
            math.pow(outline.first.$2 - c.$2, 2),
      );
      final hub = math.max(0.16, r * 0.3), bar = r > 0.8 ? 0.06 : 0.045;
      final (h0, h1) = deep(-0.004);
      k.mesh(
        _ring(
          _arc(c, hub + bar / 2, 15, 360, 12),
          _arc(c, hub - bar / 2, 15, 360, 12),
          h0,
          h1,
        ),
        _stoneColour,
        tex: 'dg_concrete',
        map: stone,
      );
      final n = r > 0.8 ? 8 : 4;
      final (s0, s1) = deep(-0.01);
      // (From in the hub's ring to in the wall round it.)
      final from = hub + bar * 0.2, to = r * math.cos(math.pi / 24) - 0.003;
      for (var i = 0; i < n; i++) {
        final a = (i + 0.5) * 2 * math.pi / n, m = (from + to) / 2;
        k.box(
          to - from,
          bar * 0.8,
          s1 - s0,
          shade(_stoneColour, 0.94),
          c.$1 + math.cos(a) * m,
          c.$2 + math.sin(a) * m,
          (s0 + s1) / 2,
          turnZ: a,
          tex: 'dg_concrete',
          map: stone,
        );
      }
      continue;
    }
    final up = math.max(0, (l / 1.05).round() - 1);
    final (m0, m1) = deep(-0.004);
    for (var i = 1; i <= up; i++) {
      final x = l * i / (up + 1);
      const bw = 0.06;
      // (As high as the head is at both its edges.)
      final tops = [
        for (final e in [x - bw / 2, x + bw / 2])
          outlineSpan(outline, e, up: true)?.$2 ?? y1,
      ];
      final top = math.min(tops[0], tops[1]) - 0.003;
      block(
        bw,
        top - y0,
        m1 - m0,
        shade(_stoneColour, 0.94),
        x,
        (top + y0) / 2,
        (m0 + m1) / 2,
      );
    }
    final across = math.max(1, ((y1 - y0) / 0.95).round());
    final (i0, i1) = deep(-0.016);
    for (var j = 1; j < across; j++) {
      final y = y0 + (y1 - y0) * j / across;
      final low = outlineSpan(outline, y - 0.0125);
      final high = outlineSpan(outline, y + 0.0125);
      if (low == null || high == null) continue;
      final a = math.max(low.$1, high.$1) + 0.003;
      final b = math.min(low.$2, high.$2) - 0.003;
      if (b - a < 0.15) continue;
      k.box(b - a, 0.025, i1 - i0, _ironColour, (a + b) / 2, y, (i0 + i1) / 2);
    }
  }
}

/// The flat convex [line] at [at] (its points to room or wall space),
/// facing [n], cut in squares [_glassCut] across, [uv] its picture.
void _cutSheet(
  MeshBuilder b,
  List<(double, double)> line,
  Vector3 Function((double, double)) at,
  Vector3 n,
  (double, double) Function((double, double)) uv,
) {
  if (line.length < 3) return;
  var x0 = double.infinity, x1 = -double.infinity;
  var y0 = double.infinity, y1 = -double.infinity;
  for (final (x, y) in line) {
    x0 = math.min(x0, x);
    x1 = math.max(x1, x);
    y0 = math.min(y0, y);
    y1 = math.max(y1, y);
  }
  for (var i = (x0 / _glassCut).floor(); i * _glassCut < x1 - 1e-6; i++) {
    for (var j = (y0 / _glassCut).floor(); j * _glassCut < y1 - 1e-6; j++) {
      final p = clipOutline(
        line,
        i * _glassCut,
        (i + 1) * _glassCut,
        j * _glassCut,
        (j + 1) * _glassCut,
      );
      for (var t = 1; t + 1 < p.length; t++) {
        _tri(
          b,
          at(p[0]),
          at(p[t]),
          at(p[t + 1]),
          n,
          uv: [uv(p[0]), uv(p[t]), uv(p[t + 1])],
        );
      }
    }
  }
}

/// A lit window's switch: as a lamp's glow part, lit or dark.
Map<String, Object?> _windowGlow(String tex) => {
  'glow': true,
  'glowIn': ['on'],
  'windowGlass': true,
  'materials': {'on': 'glow:$tex', 'off': 'dim:$tex'},
};

/// A tall window's glass: one sheet, both its faces, lit up if the
/// window throws light.
RoomPart _tallGlass(
  RoomOpening o,
  TallShape shape,
  double l,
  double y0,
  double y1,
  WindowOutline line,
) {
  final tex = windowGlassId(o.glassPattern, o.glassTint, shape, l, y1 - y0);
  final b = MeshBuilder();
  for (final (z, n) in [
    (-0.036, Vector3(0, 0, 1)),
    (-0.044, Vector3(0, 0, -1)),
  ]) {
    _cutSheet(
      b,
      line.$1,
      (p) => Vector3(p.$1, p.$2, z),
      n,
      (p) => (p.$1 / l, (y1 - p.$2) / (y1 - y0)),
    );
  }
  return RoomPart(
    o.shines ? '${o.id}_glow' : 'window_${o.id}_glass',
    mesh: b.build(),
    material: o.shines ? 'glow:$tex' : 'tex:$tex',
    extras: o.shines ? _windowGlow(tex) : null,
  );
}

/// [parts] of an older style's window [o] that throws light: its panes
/// lit up.
List<RoomPart> _litPanes(RoomOpening o, List<RoomPart> parts) => [
  for (final p in parts)
    if (p.material
        case 'tex:op_pane' || 'tex:op_pane_tape' || 'tex:op_glassblock')
      RoomPart(
        '${o.id}_glow',
        mesh: p.mesh,
        material: 'glow:${p.material.substring(4)}',
        extras: _windowGlow(p.material.substring(4)),
      )
    else
      p,
];

/// What a window's light falls on: the floor, a deck's top or a wall.
typedef _Lands = ({double y, WallRun? wall, double s});

/// The light window [o] throws: the parts it casts (room space; those on
/// a wall with the run they go with) and its soft light. Null: none.
(List<(RoomPart, WallRun?)>, RoomLight)? _windowLight(
  RoomDesign d,
  RoomOpening o,
  Mesh Function(WallRun run, Mesh m) onWall,
) {
  if (!o.shines) return null;
  final hole = _holeOf(d, o);
  if (hole == null) return null;
  const c = RoomDesign.cell;
  final (:run, :f, :u0, :u1, :y0, :y1) = hole;
  final l = u1 - u0, hh = y1 - y0;
  final tall = o.styleInfo?.tall;
  final shape =
      tall ??
      switch (o.style) {
        'round' => TallShape.round,
        'arch' => TallShape.arch,
        _ => TallShape.rect,
      };
  final (line, _) = tallOutline(shape, u0, l, y0, y1);
  final (cols, rows) = switch (o.style) {
    'taped' => (2, 3),
    'round' || 'slider' || null => (2, o.style == 'round' ? 2 : 1),
    'glassBlock' => (4, 4),
    'factory' => (3, 3),
    _ => (2, 2),
  };
  // (In one of the looks: plain panes' light, not its own glass's.)
  final tex = tall == null || o.pane != null
      ? windowPanesId(cols, rows, shape, l, hh)
      : windowGlassId(o.glassPattern, o.glassTint, shape, l, hh);
  final ux = math.cos(f.turn), uz = -math.sin(f.turn);
  final (ix, iz) = o.wall.inward;
  final fall = math.tan(windowLightSlope);

  // Each cell across the window: what the light coming in at each height
  // falls on, going in cell by cell: (from, to, what).
  final ends = <_Lands>[];
  int endOf(_Lands e) {
    final i = ends.indexWhere(
      (x) => x.y == e.y && x.s == e.s && x.wall == e.wall,
    );
    if (i >= 0) return i;
    ends.add(e);
    return ends.length - 1;
  }

  List<(double, double, int)> across(int a) {
    var left = [(y0, y1)];
    final out = <(double, double, int)>[];
    // (Takes [lo]..[hi] out of what is still in the air; [on]: lands.)
    void take(double lo, double hi, _Lands? on) {
      final next = <(double, double)>[];
      for (final (p, q) in left) {
        final m0 = math.max(p, lo), m1 = math.min(q, hi);
        if (m1 - m0 < 1e-6) {
          next.add((p, q));
          continue;
        }
        if (on != null) {
          final e = endOf(on);
          final i = out.indexWhere(
            (x) => x.$3 == e && (x.$2 - m0).abs() < 1e-6,
          );
          if (i >= 0) {
            out[i] = (out[i].$1, m1, e);
          } else {
            out.add((m0, m1, e));
          }
        }
        if (m0 - p > 1e-6) next.add((p, m0));
        if (q - m1 > 1e-6) next.add((m1, q));
      }
      left = next;
    }

    var (x, z) = run.insideCell(a);
    RoomDeck? on;
    RoomPit? pit;
    for (var n = 0; n < 200 && left.isNotEmpty; n++) {
      final s0 = n * c * fall, s1 = (n + 1) * c * fall;
      final floor = d.isFloor(x, z);
      final k = floor ? d.deckAt(x, z) : null;
      if (k != on) {
        // (A deck's edge and its parapet are in the light's way.)
        for (final e in [on, k]) {
          if (e == null || (e == k && n == 0)) continue;
          final low = e.solid ? 0.0 : e.height - RoomDeck.slab;
          // (Through a banister or a rail it goes on.)
          final wall = e.rail == null ? e.parapetHeight : 0.0;
          take(low + s0, e.height + wall + s0, null);
        }
      }
      on = k;
      // (Out of a pit: what is still under the floor falls on its side.)
      final p = floor && d.pits.isNotEmpty ? d.pitAt(x, z) : null;
      if (pit != null && p != pit) {
        take(double.negativeInfinity, s0, null);
      }
      pit = p;
      if (!floor) {
        final far = d.runAt(
          switch (o.wall) {
            RoomWall.back => RoomWall.front,
            RoomWall.front => RoomWall.back,
            RoomWall.left => RoomWall.right,
            RoomWall.right => RoomWall.left,
          },
          switch (o.wall) {
            RoomWall.back => z,
            RoomWall.front => z + 1,
            RoomWall.left => x,
            RoomWall.right => x + 1,
          },
          a,
        );
        if (far != null) {
          // (Not over a door or window there.)
          for (final w in d.openings) {
            if (d.runOf(w) != far || a < w.at || a >= w.at + w.width) continue;
            final g = _holeOf(d, w)!;
            take(g.y0 - 0.1 + s0, g.y1 + 0.1 + s0, null);
          }
          take(s0, double.infinity, (y: 0, wall: far, s: n * c));
        }
        break;
      }
      if (k != null) {
        take(k.height + s0, k.height + s1, (y: k.height, wall: null, s: 0));
      }
      if (p != null) {
        // (Down into it: on its floor, or on what stands in it.)
        if (!p.bottomless) {
          final y = p.wet ? -p.level : -p.deep;
          take(y + s0, y + s1, (y: y, wall: null, s: 0));
        }
      } else if (k == null || !k.solid) {
        take(s0, s1, (y: 0, wall: null, s: 0));
      }
      x += ix.toInt();
      z += iz.toInt();
    }
    return out;
  }

  // (Cells side by side that land the same go together.)
  final pieces = <(double, double, double, double, int)>[];
  List<(double, double, int)>? was;
  var from = 0.0, to = 0.0;
  void flush() {
    for (final (lo, hi, e) in was ?? const <(double, double, int)>[]) {
      pieces.add((from, to, lo, hi, e));
    }
  }

  final us = [
    for (var a = o.at; a < o.at + o.width; a++)
      (math.min(f.u(a), f.u(a + 1)), a),
  ]..sort((p, q) => p.$1.compareTo(q.$1));
  for (final (u, a) in us) {
    final now = across(a);
    final same =
        was != null &&
        was.length == now.length &&
        [
          for (var i = 0; i < now.length; i++)
            now[i].$3 == was[i].$3 &&
                (now[i].$1 - was[i].$1).abs() < 1e-6 &&
                (now[i].$2 - was[i].$2).abs() < 1e-6,
        ].every((v) => v);
    if (!same) {
      flush();
      from = u;
      was = now;
    }
    to = u + c;
  }
  flush();

  final light = o.light!;
  // (On what it falls on: more of its colour on pale stone, less on
  // dark.)
  int tint(int under, double far) {
    int ch(int s) {
      final albedo = 0.45 + 0.55 * (under >> s & 255) / 255;
      return ((light >> s & 255) * albedo * castStrength * o.power * far)
          .round()
          .clamp(0, 255);
    }

    return 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
  }

  final floorTint = tint(roomFinish(d.floor, FinishUse.floor).colour, 1);
  int wallTint(RoomWall side) => tint(wallFinishOf(d, side).colour, 0.8);
  final parts = <(RoomPart, WallRun?)>[];
  for (final (i, e) in ends.indexed) {
    final b = MeshBuilder();
    final wall = e.wall;
    final n = wall == null
        ? Vector3(0, 1, 0)
        : Vector3(-ix.toDouble(), 0, -iz.toDouble());
    Vector3 at((double, double) p) {
      final s = wall == null ? (p.$2 - e.y) / fall : e.s - _castWallLift;
      final y = wall == null ? e.y + _castFloorLift : p.$2 - e.s * fall;
      return Vector3(
        f.at.x + ux * p.$1 + ix * s,
        y,
        f.at.z + uz * p.$1 + iz * s,
      );
    }

    for (final (a, z, lo, hi, on) in pieces) {
      if (on != i) continue;
      _cutSheet(
        b,
        clipOutline(line, a, z, lo, hi),
        at,
        n,
        (p) => ((p.$1 - u0) / l, (y1 - p.$2) / hh),
      );
    }
    var mesh = b.build();
    if (mesh.indices.isEmpty) continue;
    mesh = _coloured(mesh, wall == null ? floorTint : wallTint(wall.side));
    parts.add((
      RoomPart(
        '${o.id}_cast${parts.isEmpty ? '' : '_${parts.length + 1}'}',
        mesh: wall == null ? mesh : onWall(wall, mesh),
        material: '$castMaterial$tex',
        // (In a pit: over its floor, under the room's.)
        layer: wall != null
            ? 0
            : e.y < 0
            ? pitLayer
            : -1,
        extras: {
          'windowLight': o.id,
          'on': wall != null
              ? 'wall'
              : e.y > 0
              ? 'deck'
              : e.y < 0
              ? 'pit'
              : 'floor',
          if (wall == null && e.y > 0) 'liesOnTop': true,
        },
      ),
      wall,
    ));
  }

  // (Its soft light: from just inside, down into the room, as far as the
  // window is big.)
  final um = (u0 + u1) / 2;
  final size = math.sqrt(l * hh);
  return (
    parts,
    RoomLight(
      o.id,
      Vector3(
        f.at.x + ux * um + ix * 0.3,
        y0 + hh * 0.55,
        f.at.z + uz * um + iz * 0.3,
      ),
      LightTag(
        0,
        0,
        0,
        colour: windowLightThrough(o),
        range: round4((1.2 + size * 0.9).clamp(1.5, 5.0)),
        power: round4(o.power * 0.7),
      ),
      direction: Vector3(ix * 0.8, -0.6, iz * 0.8)..normalize(),
      inner: 45,
      outer: 85,
    ),
  );
}

/// What a game needs of the windows of [m] that throw light: each one's
/// nodes (its window, its lit glass, its casts), its light's colour and
/// strength, and the soft light baked round it, to set a light of the
/// game's own there instead.
List<Map<String, Object?>> windowLightData(RoomModel m) {
  final casts = <String, List<String>>{};
  void walk(RoomPart p) {
    if (p.extras['windowLight'] case final String id) {
      (casts[id] ??= []).add(p.name);
    }
    p.children.forEach(walk);
  }

  walk(m.root);
  List<double> v3(Vector3 v) => [round4(v.x), round4(v.y), round4(v.z)];
  return [
    for (final l in m.lights)
      if (l.direction case final to?)
        if (m.design.opening(l.objectId) case final o?)
          {
            'opening': o.id,
            'node': 'window_${o.id}',
            if (o.style != null) 'glass': '${o.id}_glow',
            'casts': casts[o.id] ?? const <String>[],
            'colour': colourHex(o.light!),
            'strength': o.power,
            'soft': {
              'position': v3(l.position),
              'direction': v3(to),
              'colour': colourHex(l.tag.colour),
              'range': l.tag.range,
              'intensity': round4(l.tag.power * RoomView.lightIntensity),
              'inner': l.inner,
              'outer': l.outer,
              'baked': true,
            },
          },
  ];
}

/// [d] with no window throwing light (the same room, its windows dark).
RoomDesign withWindowsDark(RoomDesign d) => d.copyWith(
  openings: [for (final o in d.openings) o.copyWith(light: () => null)],
);

/// How much of [l]'s light goes the way (x, y, z) (from it, a unit
/// vector): all inside its cone, none past its edge, as engine3d's
/// spotlight has it; 1 for a light that shines all round.
double lightCone(RoomLight l, double x, double y, double z) {
  final to = l.direction;
  if (to == null) return 1;
  final co = math.cos(l.outer * math.pi / 180);
  final ci = math.cos(l.inner * math.pi / 180);
  return ((x * to.x + y * to.y + z * to.z - co) / (ci - co)).clamp(0.0, 1.0);
}
