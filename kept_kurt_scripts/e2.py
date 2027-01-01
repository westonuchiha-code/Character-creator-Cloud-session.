import re
def edit(p,rs):
    s=open(p).read()
    for a,b in rs:
        assert s.count(a)==1,(p,a[:70],s.count(a))
        s=s.replace(a,b)
    open(p,'w').write(s)
edit('lib/src/openings.dart',[
("""  final top = math.min(o.top, h - (o.roll ? 0.32 : 0.08));
""","""  final top = math.min(o.top, h - (o.roll ? 0.32 : 0.08));
  if (o.styleInfo?.tall case final shape?) {
    // (As tall as the wall takes, its sill lower before it is squat.)
    final top = math.min(o.top, h - 0.15);
    final bottom = math.max(
      RoomOpening.minSill,
      math.min(o.bottom, top - RoomOpening.minTall),
    );
    if (shape != TallShape.round) return (bottom, top);
    final across = math.min(l, h - 0.15 - RoomOpening.minSill);
    final y0 = math.max(RoomOpening.minSill, math.min(bottom, top - across));
    return (y0, y0 + across);
  }
"""),
("""  double y1,
) {
  switch (o.style) {
    case 'round':""","""  double y1,
) {
  if (o.styleInfo?.tall case final t? when t != TallShape.rect) {
    return tallOutline(t, a, l, y0, y1);
  }
  switch (o.style) {
    case 'round':"""),
("""    final poly = _holeShape(o, 0, l, y0, y1);
    _window(frame, s.id, l, y0, y1, poly);
""","""    if (s.tall case final shape?) {
      final line = tallOutline(shape, 0, l, y0, y1);
      _tallFrame(frame, shape, l, y0, y1, line);
      children.add(_tallGlass(o, shape, l, y0, y1, line));
    } else {
      final poly = _holeShape(o, 0, l, y0, y1);
      _window(frame, s.id, l, y0, y1, poly);
    }
"""),
("""      'top': round4(y1),
    };
  }
""","""      'top': round4(y1),
      if (s.tall != null) ...{
        'shape': s.tall!.name,
        'glass': o.glassPattern,
        'tint': o.glassTint,
      },
    };
  }
  var frameParts = _kitParts('opening_${o.id}_frame', frame.parts);
  if (o.shines) frameParts = _litPanes(o, frameParts);
"""),
("""    children: [..._kitParts('opening_${o.id}_frame', frame.parts), ...children],
""","""    children: [...frameParts, ...children],
"""),
])
edit('lib/src/build.dart',[
("import 'vault.dart';\n","import 'vault.dart';\nimport 'windows.dart';\n"),
("part 'wet_shine_build.dart';\n","part 'wet_shine_build.dart';\npart 'window_build.dart';\n"),
("""  const RoomLight(this.objectId, this.position, this.tag, {this.on = true});
  final String objectId;""","""  const RoomLight(
    this.objectId,
    this.position,
    this.tag, {
    this.on = true,
    this.direction,
    this.inner = 0,
    this.outer = 0,
  });

  /// The object it is of (a window's light: the window).
  final String objectId;"""),
("""  /// switched on: [RoomView.setLight]).
  final bool on;
""","""  /// switched on: [RoomView.setLight]).
  final bool on;

  /// A window's soft light: the way it shines, whole within [inner]
  /// degrees of it, gone at [outer] (null: a lamp, all round).
  final Vector3? direction;
  final double inner, outer;
"""),
("""  // The decks with their stairs and ramps.
  for (final k in d.decks) {
    root.children.add(_deck(d, k, floor));
  }

  // The objects.
  final lights = <RoomLight>[];
""","""  // The decks with their stairs and ramps.
  for (final k in d.decks) {
    root.children.add(_deck(d, k, floor));
  }

  final lights = <RoomLight>[];
  // (The light windows throw in: window_build.dart.)
  if (!d.outdoor) {
    for (final o in d.openings) {
      final thrown = _windowLight(d, o, (run, m) => _onWallFace(d, run, m));
      if (thrown == null) continue;
      for (final (part, run) in thrown.$1) {
        (fullWalls[run?.name] ?? root).children.add(part);
      }
      lights.add(thrown.$2);
    }
  }

  // The objects.
"""),
("""          final inset = o.style == null ? 0.0 : openingInset;
          return (o, math.min(a, b) + inset, math.max(a, b) - inset);""","""          final inset = openingInsetOf(o);
          return (o, math.min(a, b) + inset, math.max(a, b) - inset);"""),
("""        : openingSpan(o, u1 - u0, h);
    final shape = _holeShape""","""        : openingSpan(o, u1 - u0, _roomOver(d, run, o, u0, u1));
    final shape = _holeShape"""),
("""        top: shape == null || o.style == 'arch',""","""        top:
            shape == null ||
            o.style == 'arch' ||
            (o.styleInfo?.tall ?? TallShape.round) != TallShape.round,"""),
("""          : _styledOpening(o, u0, u1, h, doorSwingLimit(d, o)),
""","""          : _styledOpening(
              o,
              u0,
              u1,
              _roomOver(d, run, o, u0, u1),
              doorSwingLimit(d, o),
            ),
"""),
("""            : openingSpan(o, b - a, h);
        return (a, b, y0, y1);
      }(),
  ];
  Mesh onGround(Mesh m) => drape
      ? _fenceOnGround(m, d, f.at, f.turn)
      : d.outdoor
      ? m
      : d.crumbled
      // (Broken down first, along the run as it was; then roughened.)
      ? (d.rough
            ? _roughWall(_crumbledWall(m, d, f, holes), d, f, holes)
            : _crumbledWall(m, d, f, holes))
      : d.rough
      ? _roughWall(m, d, f, holes)
      : m;
""","""            : openingSpan(o, b - a, _roomOver(d, run, o, a, b));
        return (a, b, y0, y1);
      }(),
  ];
  Mesh onGround(Mesh m) => drape
      ? _fenceOnGround(m, d, f.at, f.turn)
      : _weathered(m, d, f, holes);
"""),
("""/// A door's leaf on its hinges, or a window's glass and sill, in the gap
""","""/// Wall mesh [m] (wall space) as a ruin's or a rock's is, clear of its
/// [holes] (a whole smooth wall, or a fence: as it is).
Mesh _weathered(
  Mesh m,
  RoomDesign d,
  ({Vector3 at, double turn, double len, double Function(int) u}) f,
  List<(double, double, double, double)> holes,
) => d.outdoor
    ? m
    : d.crumbled
    // (Broken down first, along the run as it was; then roughened.)
    ? (d.rough
          ? _roughWall(_crumbledWall(m, d, f, holes), d, f, holes)
          : _crumbledWall(m, d, f, holes))
    : d.rough
    ? _roughWall(m, d, f, holes)
    : m;

/// [m], lying on the wall of [run] in room space, in that wall's own
/// space, following the wall where it is rough or broken down.
Mesh _onWallFace(RoomDesign d, WallRun run, Mesh m) {
  final f = _wallFrame(d, run);
  final back = Matrix4.inverted(
    Matrix4.compose(
      f.at,
      Quaternion.axisAngle(Vector3(0, 1, 0), f.turn),
      Vector3.all(1),
    ),
  );
  final pos = Float32List(m.positions.length);
  final nor = Float32List(m.normals.length);
  final o = back.getTranslation();
  for (var i = 0; i + 2 < pos.length; i += 3) {
    pos.setAll(i, back.transformed3(_v3(m.positions, i ~/ 3)).storage);
    nor.setAll(i, (back.transformed3(_v3(m.normals, i ~/ 3)) - o).storage);
  }
  return _weathered(
    Mesh(
      positions: pos,
      normals: nor,
      uvs: m.uvs,
      indices: m.indices,
      colors: m.colors,
    ),
    d,
    f,
    [
      for (final w in d.openings)
        if (d.runOf(w) == run)
          if (_holeOf(d, w) case final g?) (g.u0, g.u1, g.y0, g.y1),
    ],
  );
}

/// A door's leaf on its hinges, or a window's glass and sill, in the gap
"""),
("""    for (final n in _named['${id}_halo'] ?? const <Node>[]) {
      n.visible = on;
    }
""","""    for (final n in _named['${id}_halo'] ?? const <Node>[]) {
      n.visible = on;
    }
    // (A window's: what it casts goes with it.)
    if (i >= 0 && model.lights[i].direction != null) {
      for (final e in _named.entries) {
        if (!e.key.startsWith('${id}_cast')) continue;
        for (final n in e.value) {
          n.visible = on;
        }
      }
    }
"""),
("""        'glow' => Surface(texture: img, lit: false, name: material),
""","""        // (A window's light: its picture added to what it falls on.)
        'cast' => Surface(
          texture: img,
          lit: false,
          clear: castClear,
          doubleSided: true,
          name: material,
        ),
        'glow' => Surface(texture: img, lit: false, name: material),
"""),
("""  final lights = [
    for (final l in m.lights)
      PointLight(
""","""  final lights = [
    for (final l in m.lights)
      if (l.direction case final to?)
        SpotLight(
          position: l.position,
          direction: to,
          color: l.tag.colour,
          range: l.tag.range,
          intensity: l.on ? RoomView.lightIntensity * l.tag.power : 0,
          inner: l.inner,
          outer: l.outer,
        )
      else
      PointLight(
"""),
])
edit('lib/src/skater_art.dart',[("RoomTexture? roomTexture(String id) => roomTextures[id] ?? realisticTexture(id);","""RoomTexture? roomTexture(String id) =>
    roomTextures[id] ?? windowGlassTexture(id) ?? realisticTexture(id);""")])
edit('lib/src/realistic_look.dart',[("""  final from = roomTextures[id.substring(3)];
""","""  // (A tall window's glass: painted glass in both looks.)
  if (windowGlassTexture(id.substring(3)) case final glass?) return glass;
  final from = roomTextures[id.substring(3)];
""")])
edit('lib/src/realistic_build.dart',[("""    material == 'puddle' ||
    _glowPart""","""    material == 'puddle' ||
    material.startsWith(castMaterial) ||
    _glowPart""")])
edit('lib/src/glb_export.dart',[
("""  double chan(int c, int s)""","""  // (Indoors, the soft light round each window that throws some
  // (window_build.dart), always baked: the room's own light.)
  final windows = [
    for (final l in m.lights)
      if (l.on && l.direction != null) l,
  ];
  double chan(int c, int s)"""),
("""            p.material != 'puddle' &&
""","""            p.material != 'puddle' &&
            !p.material.startsWith(castMaterial) &&
"""),
("""            kb += chan(l.tag.colour, 0) * k;
          }
        }
""","""            kb += chan(l.tag.colour, 0) * k;
          }
        }
        if (windows.isNotEmpty && at != null) {
          final w = at.transform3(
            Vector3(
              mesh.positions[i * 3],
              mesh.positions[i * 3 + 1],
              mesh.positions[i * 3 + 2],
            ),
          );
          for (final l in windows) {
            final v = l.position - w;
            final dist = v.length + 1e-6, r = l.tag.range;
            final k =
                math.max(0.0, nn.dot(v) / dist) *
                RoomView.lightIntensity *
                l.tag.power *
                lightCone(l, -v.x / dist, -v.y / dist, -v.z / dist) /
                (1 + dist * dist / (r * r) * 4);
            kr += chan(l.tag.colour, 16) * k;
            kg += chan(l.tag.colour, 8) * k;
            kb += chan(l.tag.colour, 0) * k;
          }
        }
"""),
("""          name == skyGlowMaterial ||
          name == shadowMaterial)
        'alphaMode': 'BLEND',""","""          name == skyGlowMaterial ||
          name.startsWith(castMaterial) ||
          name == shadowMaterial)
        'alphaMode': 'BLEND',"""),
("""          name == skyMaterial ||
          name == skyGlowMaterial)
        'doubleSided': true,""","""          name.startsWith(castMaterial) ||
          name == skyMaterial ||
          name == skyGlowMaterial)
        'doubleSided': true,"""),
("""          name == wetShineMaterial ||
          name == skyGlowMaterial)
        'extras': {""","""          name.startsWith(castMaterial) ||
          name == wetShineMaterial ||
          name == skyGlowMaterial)
        'extras': {"""),
("""              name == haloMaterial
                  ? haloClear""","""              name.startsWith(castMaterial)
                  ? castClear
                  : name == haloMaterial
                  ? haloClear"""),
("""            // (At night: the pools of the lights on, baked into COLOR_0 as
""","""            // (The windows that throw light: their casts, switched by a
            // game, their colours and the soft light baked round each;
            // the same room with them dark is a file beside it.)
            if (windowLightData(m) case final ws when ws.isNotEmpty)
              'windowLights': {'windows': ws, 'darkFile': windowsDarkSuffix},
            // (At night: the pools of the lights on, baked into COLOR_0 as
"""),
("""  final now = d.time;
  if (now == null || !d.outdoor) return const {};
""","""  // (Indoors: the room with its windows dark, if any throws light.)
  if (!d.outdoor && d.openings.any((o) => o.shines)) {
    return {windowsDarkSuffix: exportRoomGlb(withWindowsDark(d), look: look)};
  }
  final now = d.time;
  if (now == null || !d.outdoor) return const {};
"""),
("""/// An outdoor area set to a time""","""/// The end of the name of the file beside a room's whose windows throw
/// light: the same room, its windows dark.
const windowsDarkSuffix = '.windowsdark.glb';

/// An outdoor area set to a time"""),
])
edit('lib/src/rules.dart',[
("""    if (style != null && style.cells > len - 2) continue;
    final width = style?.cells ?? o.width.clamp(1, len - 2);""","""    // (A tall window is as wide as it is made, as its style allows.)
    final tall = style?.tall != null;
    if (style != null && (tall ? style.minCells : style.cells) > len - 2) {
      continue;
    }
    final width = tall
        ? o.width.clamp(style!.minCells, math.min(style.maxCells, len - 2))
        : style?.cells ?? o.width.clamp(1, len - 2);"""),
("""      line: () => line == out.outerLine(o.wall) ? null : line,
    );
    final clash""","""      line: () => line == out.outerLine(o.wall) ? null : line,
      tall: () => !tall || o.tall == null
          ? null
          : _step(o.tall!, RoomOpening.minTall, RoomOpening.maxTall),
      sillAt: () => !tall || o.sillAt == null
          ? null
          : _step(o.sillAt!, RoomOpening.minSill, RoomOpening.maxSill),
      glass: () => tall && windowGlass.any((g) => g.$1 == o.glass)
          ? o.glass
          : null,
      tint: () => tall && windowTints.any((t) => t.$1 == o.tint) ? o.tint : null,
      light: () => (style?.kind ?? o.kind) == OpeningKind.window && !out.outdoor
          ? o.light
          : null,
      power: o.light == null
          ? 1
          : o.power.clamp(RoomOpening.minPower, RoomOpening.maxPower),
    );
    final clash"""),
("""/// How far (cells) past an area's edge a street's points may lie.
""","""/// [v] metres in whole steps of 0.2, in [lo]..[hi].
double _step(double v, double lo, double hi) =>
    (v.clamp(lo, hi) * 5).round() / 5;

/// How far (cells) past an area's edge a street's points may lie.
"""),
])
s=open('lib/src/design.dart').read()
s=s.replace("""      other.locked == locked &&
      other.line == line;
""","""      other.locked == locked &&
      other.line == line &&
      other.tall == tall &&
      other.sillAt == sillAt &&
      other.glass == glass &&
      other.tint == tint &&
      other.light == light &&
      other.power == power;
""",1)
s=s.replace("""    lift,
    locked,
    line,
  );
}""","""    lift,
    locked,
    line,
    Object.hash(tall, sillAt, glass, tint, light, power),
  );
}""",1)
open('lib/src/design.dart','w').write(s)
