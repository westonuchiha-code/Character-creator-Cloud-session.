/// The derby parts of derby.dart, built: stood on the finished car as it
/// is (the weapons' probes from above, the side and the front), so one
/// builder serves every body.
part of 'weapons_build.dart';

/// The derby parts on a car as built.
class DerbyBuild {
  const DerbyBuild(this.pieces, this.movers, this.fit);
  final List<CarPiece> pieces;

  /// The car's parts that open: a lid with stacks on it only as far as
  /// they clear the rest.
  final List<CarMover> movers;
  final DerbyFit fit;
}

/// The derby parts [s] on the finished car [car] ([lift] over its mounts
/// [m]) with the parts [movers]; [number] on the board in [colors] (the
/// ground, the numerals).
DerbyBuild buildDerby(
  DerbySpec s,
  CarMounts m, {
  required String body,
  required List<CarPiece> car,
  required List<CarMover> movers,
  required double lift,
  required String number,
  required List<int> colors,
}) {
  if (s.isEmpty) return DerbyBuild(const [], movers, DerbyFit.none);
  final b = _Derby(
    _Build(m, car, {
      for (final v in movers)
        if (v.on == null) v.id,
    }, lift),
    body,
    'tex:${registerDerbyTexture()}',
  );
  b.stacks(s.stacks);
  b.board(s.board, number, colors);
  b.chains(s.chains);
  // (A stand-in for a gun: what is on a lid says how far it opens.)
  final rig = _Rig(
    'derby.stacks',
    s.stacks.name,
    s.stacks.label,
    BonnetStacks.slot,
    Vector3.zero(),
    Vector3.zero(),
    on: b.stacksOn,
  );
  return DerbyBuild(
    b.pieces,
    [
      for (final v in movers)
        b.stacksOn == v.id ? _lidClear(v, [rig], b.pieces, car) : v,
    ],
    DerbyFit(
      mouths: b.mouths,
      stacksOn: b.stacksOn,
      stacksPart: b.stacksPart,
      chainsOn: b.chainsOn,
    ),
  );
}

/// What of the car [m] its derby part with the nodes [stem] stands
/// through, by the pieces' names.
List<String> derbyInto(CarModel m, String stem) {
  final on = m.derby.stacksOn;
  return [
    for (final n in weaponInto(
      m,
      MountedWeapon(
        id: stem,
        kind: stem,
        label: stem,
        slot: stem,
        pivots: const {},
        muzzles: const [],
        ejects: const [],
        rockets: const [],
        pieces: const [],
      ),
    ))
      // (Stacks come up through their own panel: that is what they are.)
      if (stem != 'derby.stacks' ||
          !(on == null
              ? n == 'panel.front'
              : m.pieces.any((p) => p.name == n && p.mover == on && !p.extra)))
        n,
  ];
}

class _Derby {
  _Derby(this.b, this.body, this.room);
  final _Build b;
  final String body, room;
  final pieces = <CarPiece>[];
  final mouths = <PipeMouth>[];
  String? stacksOn, stacksPart;
  String? chainsOn;

  void _add(String name, Facets f, String part, {String? mover, int? tint}) {
    if (f.isEmpty) return;
    final mesh = f.build();
    if (tint != null) {
      final c = mesh.colors!;
      for (var i = 0; i < c.length; i++) {
        int ch(int s) => ((c[i] >> s) & 255) * ((tint >> s) & 255) ~/ 255;
        c[i] = 0xFF000000 | ch(16) << 16 | ch(8) << 8 | ch(0);
      }
    }
    pieces.add(
      CarPiece(
        name,
        mesh,
        room: room,
        extra: true,
        mover: mover,
        damagePart: part,
      ),
    );
  }

  /// The bounds of the lid [id]'s own panel (null: no such lid).
  List<double>? _panel(String id) {
    List<double>? out;
    for (final p in b.car) {
      if (p.mover != id || p.glass || p.mesh.vertexCount == 0) continue;
      final q = p.mesh.bounds, o = p.position;
      final v = [
        q[0] + o.x, q[1] + o.y, q[2] + o.z, //
        q[3] + o.x, q[4] + o.y, q[5] + o.z,
      ];
      if (out == null ||
          (v[3] - v[0]) * (v[5] - v[2]) >
              (out[3] - out[0]) * (out[5] - out[2])) {
        out = v;
      }
    }
    return out;
  }

  // ---- the stacks.
  void stacks(BonnetStacks s) {
    if (s == BonnetStacks.none) return;
    final f = Facets(page: weaponPage);
    final bay = b.m.of(MountKind.engineBay).whereType<BoxMount>().firstOrNull;
    final behind =
        bay?.place == EnginePlace.mid || bay?.place == EnginePlace.rear;
    final lid = behind && _panel('engineCover') != null
        ? 'engineCover'
        : 'bonnet';
    final panel = _panel(lid);
    final big = s == BonnetStacks.two;
    final r = big ? 0.075 : 0.028, tall = big ? 0.44 : 0.28;
    if (panel == null) {
      stacksPart = 'bonnet';
      _nose(f, s, r, tall);
    } else {
      final long = panel[3] - panel[0], cx = (panel[0] + panel[3]) / 2;
      // (Rows run back along a long panel, across a short one.)
      const step = 0.09;
      final at = switch (s) {
        BonnetStacks.two => [(cx, -0.2), (cx, 0.2)],
        _ when long < 0.42 => [
          for (final m
              in s == BonnetStacks.four ? const [0.0] : const [-0.3, 0.3])
            for (var i = 0; i < 4; i++) (cx, m + step * (i - 1.5)),
        ],
        _ => [
          for (final z
              in s == BonnetStacks.four ? const [0.0] : const [-0.19, 0.19])
            for (var i = 0; i < 4; i++) (cx + step * (i - 1.5), z),
        ],
      };
      stacksOn = b.opens.contains(lid) ? lid : null;
      stacksPart = lid == 'bonnet' ? 'bonnet' : 'boot';
      // (Leant back a little, rows leant out from each other.)
      for (final (x, z) in at) {
        final out = s == BonnetStacks.eight ? 0.2 * z.sign : 0.0;
        _pipe(f, x, z, Vector3(-0.1, 1, out).normalized(), r, tall, big);
      }
    }
    _add('derby.stacks.pipes', f, stacksPart!, mover: stacksOn);
  }

  Tex _skin(bool big) => big ? pipeBright : pipeRust;

  /// A pipe up out of the panel at ([x], [z]), a weld round its foot that
  /// follows the panel.
  void _pipe(
    Facets f,
    double x,
    double z,
    Vector3 way,
    double r,
    double tall,
    bool big,
  ) {
    const n = 8;
    final y = b.top.at(x, z) ?? 0.8;
    List<Vector3> foot(double k) => [
      for (var i = 0; i < n; i++)
        () {
          final a = (i + 0.5) * 2 * math.pi / n;
          final px = x + math.cos(a) * r * k, pz = z + math.sin(a) * r * k;
          return Vector3(px, (b.top.at(px, pz) ?? y) + flushGap, pz);
        }(),
    ];
    final low = foot(1.55),
        high = [for (final p in foot(1.08)) p + Vector3(0, 0.016, 0)];
    _band(f, low, high, weld);
    final a = Vector3(x, y, z) + way * 0.02, e = a + way * tall;
    _cyl(f, a, e, r, r, n, _skin(big), capB: pipeMouth);
    mouths.add(PipeMouth(e, way, r * 1.6));
  }

  /// A cab-over's: out of its nose panel under the windscreen, then up.
  void _nose(Facets f, BonnetStacks s, double r, double tall) {
    final big = s == BonnetStacks.two;
    final y = b._screenFoot() - 0.12;
    const step = 0.09;
    final zs = switch (s) {
      BonnetStacks.two => [-0.5, 0.5],
      BonnetStacks.four => [for (var i = 0; i < 4; i++) step * (i - 1.5)],
      _ => [
        for (final m in const [-0.36, 0.36])
          for (var i = 0; i < 4; i++) m + step * (i - 1.5),
      ],
    };
    for (final z in zs) {
      final x = b.front.at(y, z) ?? 1.6;
      final from = Vector3(x + flushGap, y, z);
      final turn = Vector3(x + r + 0.05, y + 0.03, z);
      final way = Vector3(big ? -0.06 : 0.06, 1, 0).normalized();
      final e = turn + way * (big ? tall + 0.12 : tall);
      _cyl(
        f,
        from,
        from + Vector3(0.012, 0, 0),
        r * 1.5,
        r * 1.3,
        8,
        weld,
        capB: steel,
      );
      _cyl(f, from + Vector3(0.012, 0, 0), turn, r, r, 8, steel, capB: steel);
      _cyl(
        f,
        turn - way * r * 0.9,
        e,
        // (Well outside the stub it bends from.)
        r * 1.12,
        r * 1.12,
        8,
        _skin(big),
        capA: steel,
        capB: pipeMouth,
      );
      mouths.add(PipeMouth(e, way, r * 1.6));
    }
  }

  // ---- the number board.
  void board(NumberBoard s, String text, List<int> colors) {
    if (s == NumberBoard.none) return;
    final roof = b.m.find(MountKind.roof);
    if (roof is! PanelMount) return;
    final xs = roof.outline.map((p) => p.x);
    final xr = xs.reduce(math.min), xf = xs.reduce(math.max);
    final cx = (xr + xf) / 2;
    final art = _numerals(text);
    // (Numerals a hand and a half high; the board as wide as they need.)
    final cell = math.min(0.2 / art.h, 0.4 / art.w);
    final nw = art.w * cell, nh = art.h * cell;
    final eight = s == NumberBoard.octagon;
    final w = math.min(math.max(nw + 0.14, 0.36), xf - xr) / 2;
    final h = (nh + 0.13) / 2;
    final metal = Facets(page: weaponPage);
    final ground = Facets(page: weaponPage), ink = Facets(page: weaponPage);
    // (Well proud of the paint: closer, they flicker from far off.)
    const proud = 0.01;
    final frame = s == NumberBoard.frame;
    final roofY = b._over(cx - w, cx + w, -0.2, 0.2, 1.4);
    final low = roofY + (frame ? 0.035 : 0.09);
    // (Two numerals fill an octagon's corners less than its middle.)
    final cut = eight ? math.min(h * 0.62, w - nw / 2 + 0.03) : 0.0;
    for (final side in const [1.0, -1.0]) {
      final lean = frame ? 0.38 : 0.0;
      final up = Vector3(0, math.cos(lean), -side * math.sin(lean));
      final out = Vector3(0, math.sin(lean), side * math.cos(lean));
      final right = Vector3(side, 0, 0);
      final mid = frame
          ? Vector3(
              cx,
              low + h * math.cos(lean),
              side * (0.012 + h * math.sin(lean)),
            )
          : Vector3(cx, low + h, side * 0.009);
      Vector3 at(double u, double v, [double o = 0]) =>
          mid + right * u + up * v + out * o;
      List<(double, double)> ring(double g) {
        final a = w - g, c = h - g;
        final k = cut == 0 ? 0.0 : math.max(0.0, cut - g * 0.6);
        return cut == 0
            ? [(-a, -c), (a, -c), (a, c), (-a, c)]
            : [
                (-a + k, -c), (a - k, -c), (a, -c + k), (a, c - k), //
                (a - k, c), (-a + k, c), (-a, c - k), (-a, -c + k),
              ];
      }

      Cover paint() => Mapped((p) {
        final d = p - mid;
        return (
          boardPaint.x + 0.5 + (d.dot(right) / w + 1) / 2 * (boardPaint.w - 1),
          boardPaint.y + 0.5 + (1 - d.dot(up) / h) / 2 * (boardPaint.h - 1),
        );
      });
      final rim = ring(0), line = ring(0.012), inner = ring(0.026);
      ground.face([for (final (u, v) in rim) at(u, v)], paint(), toward: out);
      // A line round it, then the numerals, just proud of the board.
      for (var i = 0; i < line.length; i++) {
        final j = (i + 1) % line.length;
        ink.face(
          [
            for (final (u, v) in [line[i], line[j], inner[j], inner[i]])
              at(u, v, proud),
          ],
          paint(),
          toward: out,
        );
      }
      for (final (x0, y0, x1, y1) in _blocks(art)) {
        double u(int x) => (x - art.w / 2) * cell;
        double v(int y) => (art.h / 2 - y) * cell;
        ink.face(
          [
            at(u(x0), v(y1), proud),
            at(u(x1), v(y1), proud),
            at(u(x1), v(y0), proud),
            at(u(x0), v(y0), proud),
          ],
          paint(),
          toward: out,
        );
      }
      // Its edge (a leant one's back too).
      final back = frame ? 0.014 : 0.009;
      for (var i = 0; i < rim.length; i++) {
        final j = (i + 1) % rim.length;
        final (u0, v0) = rim[i];
        final (u1, v1) = rim[j];
        final m = right * (u0 + u1) + up * (v0 + v1);
        metal.face(
          [at(u0, v0), at(u1, v1), at(u1, v1, -back), at(u0, v0, -back)],
          _steel,
          toward: m,
        );
      }
      if (frame) {
        metal.face(
          [for (final (u, v) in rim) at(u, v, -back)],
          _dark,
          toward: -out,
        );
        for (final u in [-w + 0.05, w - 0.05]) {
          b._leg(
            metal,
            cx + u,
            side * (0.012 + 2 * h * math.sin(lean) + 0.004),
            low + 0.004,
          );
        }
      }
    }
    if (!frame) {
      // Two feet, a stay each way from each.
      final u = w - cut - 0.04;
      for (final sx in const [1.0, -1.0]) {
        final x = cx + sx * math.max(0.06, u);
        b._leg(metal, x, 0, low);
        for (final sz in const [1.0, -1.0]) {
          final z = sz * 0.13;
          final y = b._over(x - 0.02, x + 0.02, z - 0.02, z + 0.02, roofY);
          metal.box(
            Vector3(x - 0.022, y + flushGap, z - 0.022),
            Vector3(x + 0.022, y + 0.012, z + 0.022),
            _steel,
            skip: const {'-y'},
          );
          metal.bar(
            Vector3(x, y + 0.012, z),
            Vector3(x, low + 0.03, sz * 0.014),
            0.012,
            _steel,
          );
        }
      }
    }
    _add('derby.board.frame', metal, 'roofGear');
    _add('derby.board.ground', ground, 'roofGear', tint: colors[0]);
    _add('derby.board.number', ink, 'roofGear', tint: colors[1]);
  }

  /// Plain block numerals, their strokes two texels thick (anything else:
  /// the arcade font's).
  static const _block = {
    '0': '011110 110011 110011 110011 110011 110011 110011 110011 011110',
    '1': '001100 011100 111100 001100 001100 001100 001100 001100 111111',
    '2': '111110 000011 000011 000011 011110 110000 110000 110000 111111',
    '3': '111110 000011 000011 000011 011110 000011 000011 000011 111110',
    '4': '110011 110011 110011 110011 111111 000011 000011 000011 000011',
    '5': '111111 110000 110000 110000 111110 000011 000011 000011 111110',
    '6': '011111 110000 110000 110000 111110 110011 110011 110011 011110',
    '7': '111111 000011 000011 000110 000110 001100 001100 001100 001100',
    '8': '011110 110011 110011 110011 011110 110011 110011 110011 011110',
    '9': '011110 110011 110011 110011 011111 000011 000011 000011 111110',
  };
  static Decal _numerals(String text) {
    final all = [for (final c in text.split('')) _block[c]?.split(' ')];
    if (all.isEmpty || all.contains(null)) return arcadeNumerals(text);
    final d = Decal(all.length * 8 - 2, 9);
    for (final (g, rows) in all.indexed) {
      for (var y = 0; y < 9; y++) {
        for (var x = 0; x < 6; x++) {
          if (rows![y][x] == '1') d.px[y * d.w + g * 8 + x] = 0xFF000000;
        }
      }
    }
    return d;
  }

  /// [art]'s texels as few rectangles (x0, y0, x1, y1).
  static List<(int, int, int, int)> _blocks(Decal art) {
    final done = List.filled(art.w * art.h, false);
    bool on(int x, int y) => art.px[y * art.w + x] != 0 && !done[y * art.w + x];
    final out = <(int, int, int, int)>[];
    for (var y = 0; y < art.h; y++) {
      for (var x = 0; x < art.w; x++) {
        if (!on(x, y)) continue;
        var x1 = x;
        while (x1 < art.w && on(x1, y)) {
          x1++;
        }
        var y1 = y + 1;
        while (y1 < art.h &&
            [for (var i = x; i < x1; i++) on(i, y1)].every((v) => v)) {
          y1++;
        }
        for (var j = y; j < y1; j++) {
          done.fillRange(j * art.w + x, j * art.w + x1, true);
        }
        out.add((x, y, x1, y1));
      }
    }
    return out;
  }

  // ---- the chains.
  void chains(BonnetChains s) {
    if (s == BonnetChains.none) return;
    final f = Facets(page: weaponPage), bolts = Facets(page: weaponPage);
    final panel = _panel('bonnet');

    /// The car's side at ([x], [y]), a hand down from the bonnet's edge.
    Vector3 flank(double x, double y, double k) =>
        Vector3(x, y, (b._sides[k]!.at(x, y) ?? k * 0.7) + k * 0.012);
    if (panel == null) {
      // (Over a cab-over's nose panel, from its foot to the pillars; under
      // any pipes out of it.)
      final top = b._screenFoot() - 0.05;
      final doors = b.m.of(MountKind.door).whereType<DoorMount>();
      final hinge = doors.expand((d) => d.cut).map((p) => p.x).reduce(math.max);
      for (final k in const [1.0, -1.0]) {
        final y = top - 0.42;
        final a = Vector3((b.front.at(y, k * 0.2) ?? 1.65) + 0.012, y, k * 0.2);
        _chain(
          f,
          bolts,
          a,
          flank(hinge + 0.05, top - (mouths.isEmpty ? 0.06 : 0.3), k),
          b.front,
          0,
        );
      }
      if (s == BonnetChains.three) {
        final y = top - (mouths.isEmpty ? 0.13 : 0.24);
        _chain(
          f,
          bolts,
          flank(hinge + 0.05, y, 1),
          flank(hinge + 0.05, y, -1),
          b.front,
          0,
        );
      }
    } else {
      final long = panel[3] - panel[0];
      final half = panel[5];
      final edge = b.top.at(panel[3] - 0.04, 0.3) ?? panel[1];
      for (final k in const [1.0, -1.0]) {
        final z = k * half * 0.42, y = edge - 0.15;
        final a = Vector3((b.front.at(y, z) ?? panel[3]) + 0.012, y, z);
        final x = panel[3] - math.min(0.42, long * 0.72);
        final side = (b.top.at(x, k * (half - 0.03)) ?? edge) - 0.15;
        _chain(f, bolts, a, flank(x, side, k), b.top, 1);
      }
      if (s == BonnetChains.three) {
        // (Behind any stacks, as near its back edge as it can.)
        final back = [
          if (stacksOn == 'bonnet')
            for (final p in mouths) p.at.x - p.bore * 0.6,
        ];
        final x = back.isEmpty
            ? panel[0] + long * 0.42
            : math.max(panel[0] + 0.03, back.reduce(math.min) - 0.05);
        final y = (b.top.at(x, half - 0.03) ?? edge) - 0.15;
        _chain(f, bolts, flank(x, y, 1), flank(x, y, -1), b.top, 1);
      }
      if (b.opens.contains('bonnet')) chainsOn = 'bonnet';
    }
    // (The links go up with a bonnet that opens, their ends off the bolts,
    // which stay on the car.)
    _add('derby.chains.links', f, 'bonnet', mover: chainsOn);
    _add('derby.chains.bolts', bolts, 'bonnet');
  }

  /// A chain pulled tight from [a] to [e] over what [skin] (which looks
  /// along [axis]) finds between them, bolted down at each end.
  void _chain(
    Facets f,
    Facets bolts,
    Vector3 a,
    Vector3 e,
    _Skin skin,
    int axis,
  ) {
    double high(Vector3 p) => axis == 1 ? p.y : p.x;
    Vector3 flat(Vector3 p) =>
        axis == 1 ? Vector3(p.x, 0, p.z) : Vector3(0, p.y, p.z);
    final out = axis == 1 ? Vector3(0, 1, 0) : Vector3(1, 0, 0);
    final span = flat(e) - flat(a), run = span.length, along = span / run;
    final line = <(double, double)>[(0, high(a))];
    const n = 48;
    for (var i = 1; i < n; i++) {
      final p = flat(a) + span * (i / n);
      final y = axis == 1 ? skin.at(p.x, p.z) : skin.at(p.y, p.z);
      if (y != null) line.add((run * i / n, y + 0.016));
    }
    line.add((run, high(e)));
    // (Tight: the outer edge of the car's own section between its ends.)
    final hull = <(double, double)>[];
    for (final p in line) {
      while (hull.length > 1) {
        final (ax, ay) = hull[hull.length - 2];
        final (bx, by) = hull.last;
        if ((bx - ax) * (p.$2 - ay) - (by - ay) * (p.$1 - ax) < 0) break;
        hull.removeLast();
      }
      hull.add(p);
    }
    final path = [for (final (s, y) in hull) flat(a) + along * s + out * y];
    final cross = along.cross(out).normalized();
    var total = 0.0;
    for (var i = 1; i < path.length; i++) {
      total += (path[i] - path[i - 1]).length;
    }
    Vector3 walk(double d) {
      for (var i = 1; i < path.length; i++) {
        final l = (path[i] - path[i - 1]).length;
        if (d <= l || i == path.length - 1) {
          return path[i - 1] + (path[i] - path[i - 1]) * (d / l);
        }
        d -= l;
      }
      return path.last;
    }

    final count = math.max(4, (total / 0.1).round()), step = total / count;
    for (var i = 0; i < count; i++) {
      final p = walk(step * i), q = walk(step * (i + 1));
      final d = (q - p).normalized();
      var up = cross.cross(d).normalized();
      if (up.dot(out) < 0) up = -up;
      _link(f, (p + q) / 2.0, d, up, cross, step * 0.7, i.isEven);
    }
    for (final (p, q) in [
      (path.first, path[1]),
      (path.last, path[path.length - 2]),
    ]) {
      final d = (q - p).normalized();
      var up = cross.cross(d).normalized();
      if (up.dot(out) < 0) up = -up;
      final o = p - up * 0.01;
      List<Vector3> ring(double h) => [
        for (final (x, y) in const [(-1, -1), (1, -1), (1, 1), (-1, 1)])
          o + d * (0.034 * x) + cross * (0.034 * y) + up * h,
      ];
      bolts.loft([ring(0), ring(0.012)], const Whole(coatPlate), open: 'first');
    }
  }

  /// A link lying [flat] or on its edge, [half] its length, [up] off the
  /// car, [side] across the chain.
  void _link(
    Facets f,
    Vector3 c,
    Vector3 d,
    Vector3 up,
    Vector3 side,
    double half,
    bool flat,
  ) {
    const w = 0.041, t = 0.0145;
    final wide = flat ? side : up, thick = flat ? up : side;
    final m = c + up * 0.016;
    List<Vector3> ring(double o) => [
      for (final (x, y) in const [
        (-1.0, 0.0), (-0.6, -1.0), (0.6, -1.0), (1.0, 0.0), (0.6, 1.0), //
        (-0.6, 1.0),
      ])
        m + d * (half * x) + wide * (w * y) + thick * o,
    ];
    final cover = Mapped((p) {
      final v = p - m;
      return (
        chainLink.x + 16 + v.dot(d) / half * 15.4,
        chainLink.y + 8 + v.dot(wide) / w * 7.4,
      );
    });
    final a = ring(t), z = ring(-t);
    f.face(a, cover, toward: thick);
    if (!flat) f.face(z, cover, toward: -thick);
    for (var i = 0; i < 6; i++) {
      final j = (i + 1) % 6;
      // (An upright link's lower edges are in the paint.)
      if (!flat && i < 3) continue;
      f.face(
        [a[i], a[j], z[j], z[i]],
        const Whole(chainEdge),
        toward: (a[i] + a[j]) / 2.0 - (m + thick * t),
      );
    }
  }
}
