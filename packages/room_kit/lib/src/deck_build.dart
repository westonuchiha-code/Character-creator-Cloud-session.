part of 'build.dart';

// A deck's dressed parts ([RoomDeck.columns], [RoomDeck.arches],
// [RoomDeck.rail]): sturdier columns, arches between them along its open
// edges, and a banister or an iron rail in the solid parapet's place,
// down its stairs too. All in the deck's own stone ([RoomDeck.trim]). A
// deck with none of them is built as it always was (build.dart).

const _trimTex = 'dg_concrete', _ironTex = 'dg_steel';

/// What the dressed parts are drawn into: triangles in room space, a
/// mesh a colour and picture.
class _Trim {
  final by = <(int, String), MeshBuilder>{};

  MeshBuilder of(int colour, [String tex = _trimTex]) =>
      by[(colour, tex)] ??= MeshBuilder();

  void quad(
    MeshBuilder b,
    Vector3 p,
    Vector3 q,
    Vector3 r,
    Vector3 s,
    Vector3 want,
  ) {
    final n = (q - p).cross(r - p);
    if (n.length2 < 1e-14) return;
    n.normalize();
    if (n.dot(want) < 0) n.negate();
    _tri(b, p, q, r, n);
    _tri(b, p, r, s, n);
  }

  /// A box round ([x], [z]) from [y0] to [y1], [w] along x, [d] along z
  /// ([foot]: its underside shows).
  void box(
    MeshBuilder b,
    double x,
    double z,
    double y0,
    double y1,
    double w,
    double d, {
    bool foot = true,
  }) =>
      lathe(b, x, z, [(1, y0), (1, y1)], 4, foot: foot, across: (w / 2, d / 2));

  /// A turned post at ([x], [z]): its half width and height at each
  /// point of [line], [sides] flat faces, turned [twist] radians a metre.
  void lathe(
    MeshBuilder b,
    double x,
    double z,
    List<(double, double)> line,
    int sides, {
    double twist = 0,
    bool foot = true,
    (double, double) across = (1, 1),
  }) {
    // (Its half width is to a face, not to a corner.)
    final k = 1 / math.cos(math.pi / sides);
    Vector3 at(int i, int j) {
      final (r, y) = line[i];
      final a = (j + 0.5) * 2 * math.pi / sides + twist * (y - line.first.$2);
      return Vector3(
        x + math.cos(a) * r * k * across.$1,
        y,
        z + math.sin(a) * r * k * across.$2,
      );
    }

    for (var i = 0; i + 1 < line.length; i++) {
      for (var j = 0; j < sides; j++) {
        final p = at(i, j), q = at(i, j + 1);
        final r = at(i + 1, j + 1), s = at(i + 1, j);
        final mid = (p + q + r + s) / 4;
        final (r0, y0) = line[i];
        final (r1, y1) = line[i + 1];
        if ((y1 - y0).abs() < 1e-9) {
          quad(b, p, q, r, s, Vector3(0, r1 < r0 ? 1 : -1, 0));
        } else {
          quad(b, p, q, r, s, Vector3(mid.x - x, 0, mid.z - z));
        }
      }
    }
    for (final (i, up) in [(0, -1.0), (line.length - 1, 1.0)]) {
      if (i == 0 && !foot) continue;
      for (var j = 1; j + 1 < sides; j++) {
        _tri(b, at(i, 0), at(i, j), at(i, j + 1), Vector3(0, up, 0));
      }
    }
  }

  /// A bar from [p] to [q], [w] wide and [h] high.
  void bar(MeshBuilder b, Vector3 p, Vector3 q, double w, double h) {
    final along = (q - p)..normalize();
    var side = along.cross(Vector3(0, 1, 0));
    side = side.length2 < 1e-6 ? Vector3(1, 0, 0) : side.normalized();
    final up = side.cross(along)..normalize();
    final s = side * (w / 2), u = up * (h / 2);
    for (final (a, c, n) in [
      (s + u, -s + u, up),
      (s - u, -s - u, -up),
      (s + u, s - u, side),
      (-s + u, -s - u, -side),
    ]) {
      quad(b, p + a, p + c, q + c, q + a, n);
    }
    quad(b, p + s + u, p - s + u, p - s - u, p + s - u, -along);
    quad(b, q + s + u, q - s + u, q - s - u, q + s - u, along);
  }

  /// Its parts, named [name] ([shape]: how each mesh is bent to where it
  /// is).
  List<RoomPart> parts(String name, [Mesh Function(Mesh)? shape]) {
    final kit = ShapeKit();
    for (final MapEntry(key: (colour, tex), value: b) in by.entries) {
      final m = b.build();
      kit.mesh(
        shape == null ? m : shape(m),
        colour,
        tex: tex,
        map: const TexMap(1, 1),
      );
    }
    return kit.parts.isEmpty ? const [] : _kitParts(name, kit.parts);
  }
}

/// How high the shaft of a column of deck [k] goes with arches between
/// them (metres; where they spring), for arches [clear] metres wide at
/// most.
double _springing(RoomDeck k, double clear) {
  final top = k.height - RoomDeck.slab - _archCrown;
  final rise = clear / 2 * (k.arches == 'low' ? 0.4 : 1.0);
  // (Room to walk under them where there is under the deck.)
  final least = top > 1.75 ? 1.5 : top * 0.5;
  return math.max(least, top - rise);
}

/// The stone over an arch's crown, how deep the arches are, and how wide
/// the piece over a column between two of them (metres).
const _archCrown = 0.12, _archDeep = 0.24, _archPost = 0.36;

/// A column of [style] at ([x], [z]) from the floor to [top].
void _dressedColumn(
  _Trim t,
  String? style,
  int stone,
  double x,
  double z,
  double top,
) {
  final plain = t.of(stone), pale = t.of(shade(stone, 1.08));
  final dark = t.of(shade(stone, 0.86));
  final foot = math.min(0.22, top * 0.16), cap = math.min(0.14, top * 0.12);
  switch (style) {
    case 'pier':
      t.box(dark, x, z, 0, foot, 0.48, 0.48, foot: false);
      t.box(plain, x, z, foot, top - cap, 0.36, 0.36, foot: false);
      t.box(pale, x, z, top - cap, top, 0.48, 0.48);
    case 'round':
      t.box(dark, x, z, 0, foot * 0.6, 0.48, 0.48, foot: false);
      t.lathe(
        plain,
        x,
        z,
        [
          (0.22, foot * 0.6),
          (0.22, foot),
          (0.18, foot * 1.25),
          (0.16, top - cap * 2.2),
        ],
        8,
        foot: false,
      );
      t.lathe(pale, x, z, [
        (0.19, top - cap * 2.2),
        (0.17, top - cap * 1.8),
        (0.22, top - cap),
      ], 8);
      t.box(pale, x, z, top - cap, top, 0.46, 0.46);
    case 'twisted':
      t.box(dark, x, z, 0, foot, 0.48, 0.48, foot: false);
      final from = foot, to = top - cap, n = math.max(4, (to - from) ~/ 0.22);
      t.lathe(
        plain,
        x,
        z,
        [for (var i = 0; i <= n; i++) (0.16, from + (to - from) * i / n)],
        4,
        // (Whole turns, so it stands square at both ends.)
        twist:
            (math.max(1, ((to - from) * 1.1).round())) * math.pi / (to - from),
        foot: false,
      );
      t.box(pale, x, z, top - cap, top, 0.48, 0.48);
    case 'blocks':
      // (Uneven stones, wide and narrow, each a shade apart.)
      final n = math.max(2, (top / 0.42).round());
      for (var i = 0; i < n; i++) {
        final wide = i.isEven || i == n - 1;
        t.box(
          [plain, dark, pale][(i * 2 + (i ~/ 3)) % 3],
          x,
          z,
          top * i / n,
          top * (i + 1) / n,
          wide ? 0.46 : 0.36,
          wide ? 0.46 : 0.36,
          foot: i > 0,
        );
      }
    default:
      t.box(plain, x, z, 0, top, 0.3, 0.3, foot: false);
  }
}

/// The dressed columns and arches of deck [k] ([open]: whether the deck's
/// edge on a side is free at a cell, no stairs there).
void _deckColumns(
  _Trim t,
  RoomDesign d,
  RoomDeck k,
  bool Function(RoomWall side, int a) open,
) {
  const c = RoomDesign.cell;
  final stone = k.trim ?? deckTrimColour;
  final y0 = k.height - RoomDeck.slab;
  final cells = deckColumnCells(d, k);
  // The gaps between neighbours along each open edge.
  final gaps = <(RoomWall, int, int, int)>[];
  if (k.arches != null) {
    for (final side in RoomWall.values) {
      final l = k.edgeLine(side);
      final row = side == RoomWall.back || side == RoomWall.left ? l : l - 1;
      final along = [
        for (final (x, z) in cells)
          if ((side.alongX ? z : x) == row) side.alongX ? x : z,
      ]..sort();
      for (var i = 0; i + 1 < along.length; i++) {
        final (a, b) = (along[i], along[i + 1]);
        if (b - a < 2) continue;
        if ([for (var n = a; n <= b; n++) open(side, n)].every((v) => v)) {
          gaps.add((side, row, a, b));
        }
      }
    }
  }
  final widest = gaps.fold(
    0.0,
    (w, g) => math.max(w, (g.$4 - g.$3) * c - _archPost),
  );
  final spring = gaps.isEmpty ? y0 : _springing(k, widest);
  final posts = {
    for (final (side, row, a, b) in gaps)
      for (final n in [a, b]) side.alongX ? (n, row) : (row, n),
  };
  for (final cell in cells) {
    final (x, z) = d.cellCentre(cell.$1, cell.$2);
    final carries = posts.contains(cell);
    _dressedColumn(t, k.columns, stone, x, z, carries ? spring : y0);
    if (carries) {
      t.box(t.of(stone), x, z, spring, y0, _archPost, _archPost);
    }
  }
  for (final (side, row, a, b) in gaps) {
    final (x0, z0) = side.alongX ? d.cellCentre(a, row) : d.cellCentre(row, a);
    final len = (b - a) * c, half = (len - _archPost) / 2, m = len / 2;
    final rise = math.min(
      y0 - _archCrown - spring,
      half * (k.arches == 'low' ? 0.4 : 1.0),
    );
    Vector3 at(double u, double y, double w) =>
        side.alongX ? Vector3(x0 + u, y, z0 + w) : Vector3(x0 + w, y, z0 + u);
    // (The curve, from its right over the top; low and round ones an
    // arc, a pointed one drawn up to its middle.)
    const n = 12;
    final arc = [
      for (var i = 0; i <= n; i++)
        () {
          final v = math.cos(math.pi * i / n);
          final round = math.sqrt(math.max(0.0, 1 - v * v));
          return (
            m + half * v,
            spring +
                rise *
                    (k.arches == 'pointed'
                        ? 0.5 * round + 0.5 * (1 - v.abs())
                        : round),
          );
        }(),
    ];
    final ring = _outward(arc, 0.1);
    final body = t.of(shade(stone, 0.86)), pale = t.of(shade(stone, 1.08));
    const e = _archDeep / 2, proud = 0.03;
    final outward = side.alongX ? Vector3(0, 0, 1) : Vector3(1, 0, 0);
    for (var i = 0; i < n; i++) {
      final (ax, ay) = arc[i];
      final (bx, by) = arc[i + 1];
      final (px, py) = ring[i];
      final (qx, qy) = ring[i + 1];
      final inward = at(m, spring, 0) - at((ax + bx) / 2, (ay + by) / 2, 0);
      for (final s in const [-1.0, 1.0]) {
        final w = e * s, v = (e + proud) * s;
        t.quad(
          body,
          at(ax, ay, w),
          at(bx, by, w),
          at(bx, y0, w),
          at(ax, y0, w),
          outward * s,
        );
        // (Its band of stones, standing out of it.)
        final stoneOf = i.isEven ? pale : t.of(stone);
        t.quad(
          stoneOf,
          at(ax, ay, v),
          at(bx, by, v),
          at(qx, qy, v),
          at(px, py, v),
          outward * s,
        );
        t.quad(
          stoneOf,
          at(px, py, v),
          at(qx, qy, v),
          at(qx, qy, w),
          at(px, py, w),
          -inward,
        );
      }
      t.quad(
        body,
        at(ax, ay, -e - proud),
        at(bx, by, -e - proud),
        at(bx, by, e + proud),
        at(ax, ay, e + proud),
        inward,
      );
    }
  }
}

/// A banister's baluster at ([x], [z]), [y0] to [y1].
void _baluster(
  _Trim t,
  MeshBuilder b,
  double x,
  double z,
  double y0,
  double y1,
) {
  final h = y1 - y0;
  t.lathe(
    b,
    x,
    z,
    [(0.028, y0), (0.055, y0 + h * 0.34), (0.022, y0 + h * 0.8), (0.036, y1)],
    4,
    foot: false,
  );
}

/// The banister or iron rail of deck [k] along [spans] of its edges and
/// down its stairs.
void _deckRail(
  _Trim t,
  RoomDesign d,
  RoomDeck k,
  List<(RoomWall, int, int)> spans,
) {
  const c = RoomDesign.cell;
  final iron = k.rail == 'iron';
  final stone = k.trim ?? (iron ? _ironColour : deckTrimColour);
  final tex = iron ? _ironTex : _trimTex;
  final body = t.of(stone, tex), pale = t.of(shade(stone, 1.1), tex);
  final h = k.height;
  final hw = d.widthM / 2, hd = d.depthM / 2;
  final postW = iron ? 0.07 : 0.17, inset = postW / 2 + 0.005;
  const top = RoomDeck.parapet, into = 0.05;
  final placed = <(int, int)>{};
  void post(double x, double z, double y) {
    if (!placed.add(((x * 50).round(), (z * 50).round()))) return;
    t.box(body, x, z, y, y + top - 0.05, postW, postW, foot: false);
    t.box(pale, x, z, y + top - 0.05, y + top, postW + 0.05, postW + 0.05);
  }

  // Uprights and their handrail from [p] to [q] (feet), [foot] the floor
  // under a point [f] of the way.
  void run(Vector3 p, Vector3 q, double Function(double f) foot) {
    final len = math.sqrt(math.pow(q.x - p.x, 2) + math.pow(q.z - p.z, 2));
    if (len < 0.1) return;
    final up = Vector3(0, top - 0.1, 0);
    t.bar(pale, p + up, q + up, iron ? 0.05 : 0.12, iron ? 0.04 : 0.08);
    final under = top - (iron ? 0.12 : 0.14);
    final level = (p.y - q.y).abs() < 1e-6;
    if (level) {
      final low = Vector3(0, iron ? 0.09 : 0.04, 0);
      t.bar(body, p + low, q + low, iron ? 0.03 : 0.12, iron ? 0.03 : 0.08);
    }
    if (iron && level) {
      // (Zigzags from rail to rail, an upright at each turn.)
      final n = math.max(1, (len / 0.42).round());
      for (var i = 0; i < n; i++) {
        Vector3 at(double f, double y) => p + (q - p) * f + Vector3(0, y, 0);
        final a = i / n, b = (i + 1) / n;
        t.bar(
          body,
          at(a, i.isEven ? 0.1 : under),
          at(b, i.isEven ? under : 0.1),
          0.022,
          0.022,
        );
        if (i > 0) t.bar(body, at(a, 0.1), at(a, under), 0.022, 0.022);
      }
      return;
    }
    final n = math.max(2, (len / (iron ? 0.3 : 0.28)).round());
    for (var i = 1; i < n; i++) {
      final f = i / n, o = p + (q - p) * f;
      final y0 = level ? o.y + 0.08 : foot(f), y1 = o.y + under;
      if (iron) {
        t.bar(body, Vector3(o.x, y0, o.z), Vector3(o.x, y1, o.z), 0.022, 0.022);
      } else {
        _baluster(t, body, o.x, o.z, y0, y1);
      }
    }
  }

  Vector3 edge(RoomWall side, double u, double y, [double out = 0]) {
    final l = k.edgeLine(side) * c - (side.alongX ? hd : hw);
    final w = switch (side) {
      RoomWall.back || RoomWall.left => l + inset - out,
      RoomWall.front || RoomWall.right => l - inset + out,
    };
    return side.alongX ? Vector3(u, y, w) : Vector3(w, y, u);
  }

  // (Down its stairs, one two cells wide or more, but for a side along a
  // wall.)
  bool railed(RoomStair s) => s.width >= 2;
  for (final (side, a, b) in spans) {
    final o = side.alongX ? hw : hd;
    // (By a flight with a rail of its own: the post on that rail's line.)
    double end(int cell, double inward) =>
        cell * c -
        o +
        inward *
            (k.stairs.any(
                  (s) =>
                      s.side == side &&
                      railed(s) &&
                      (cell == s.at || cell == s.at + s.width),
                )
                ? -into
                : inset);
    final u0 = end(a, 1), u1 = end(b, -1);
    final n = math.max(1, ((u1 - u0) / 2.6).ceil());
    for (var i = 0; i <= n; i++) {
      final p = edge(side, u0 + (u1 - u0) * i / n, h);
      post(p.x, p.z, h);
      if (i < n) run(p, edge(side, u0 + (u1 - u0) * (i + 1) / n, h), (_) => h);
    }
  }
  for (final s in k.stairs) {
    if (!railed(s)) continue;
    final rise = s.riseOf(k);
    final len = s.length(rise) * c, o = s.side.alongX ? hw : hd;
    final l = k.edgeLine(s.side);
    for (final (cell, inward) in [(s.at, 1), (s.at + s.width, -1)]) {
      // (Against a wall: none.)
      final beside = inward == 1 ? cell - 1 : cell;
      final out = s.side == RoomWall.back || s.side == RoomWall.left
          ? l - 1
          : l;
      if (!(s.side.alongX ? d.isFloor(beside, out) : d.isFloor(out, beside))) {
        continue;
      }
      final u = cell * c - o + inward * into;
      double floor(double w) {
        if (w <= 0) return h;
        if (s.ramp) return s.base + rise * (1 - w / len);
        final j = (w / s.run(rise)).floor().clamp(0, s.steps(rise) - 1);
        return h - j * s.rise(rise);
      }

      final foot = len + inset - 0.12;
      final p = edge(s.side, u, h), q = edge(s.side, u, 0, foot);
      post(p.x, p.z, h);
      post(q.x, q.z, floor(len - 0.12));
      q.y = floor(len - 0.12);
      run(p, q, (f) => floor(foot * f - inset));
    }
  }
}
