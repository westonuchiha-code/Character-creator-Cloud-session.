part of 'build.dart';

// The shine of a wet street (master list 10j9, wet roads): after rain a
// road throws the sky and every light back, most where it is seen at a
// low angle, far down the road. Each street surface has a film lying a
// hair over it (`<part>_shine`, material `wetshine`: engine3d's glowing
// clear surface, its colours added to the road under it, a little seen
// from above and in full seen along the road; black adds nothing). Its
// colours are what the road throws back at each corner: the sky's
// colour, and the colour of the lights near (lamps, lit windows and
// shop fronts, signs: whatever glows), each drawn out into a streak
// along the road, as a light's reflection runs toward whoever drives
// along it, and tinted by its light: a red sign's streak is red. The
// film is its street's own mesh (the same corners, faces and all, only
// its colours its own, so the file holds them once), set
// [wetShineLift] over it. A puddle has its own mirror
// (puddle_build.dart). In the model and the file dry or wet, shown
// when it is wet ([RoomDesign.rainy]); no real reflections, as the PS1
// look has none. A game that wants none of it leaves the `wetShine`
// nodes hidden.

/// The wet film's material: unlit, its colours added to what is under
/// it, more the lower the angle it is seen at.
const wetShineMaterial = 'wetshine';

/// How engine3d draws a wet film: its own colour added, a third of it
/// seen from straight above and all of it seen along the ground.
/// It lies on the ground, so it is drawn before the shadows and whatever
/// else is see-through over it.
const wetShineClear = Clear(
  tint: 0,
  cover: 0.3,
  edge: 1,
  shine: 0,
  glow: true,
  ground: true,
);

/// How far over its street a wet film lies (metres), and a puddle's
/// mirror over its puddle.
const wetShineLift = 0.02, puddleShineLift = 0.014;

/// How much of the sky's colour a soaked road throws back.
const wetShineSky = 0.16;

/// How much of a light's colour a soaked road throws back under it.
const wetShineLight = 0.85;

/// The most a wet road adds of the lights over it, however many (0..255).
const wetShineMost = 215.0;

/// How much longer a light's streak on a wet road is along the road
/// than across it, and how wide it is, of its light's reach (a
/// far-reaching lamp's no wider than [wetShineReach] metres' would be).
const wetShineStretch = 4.0, wetShineWidth = 0.36, wetShineReach = 15.0;

/// How much deeper a streak's colour is than its light's: a warm lamp's
/// streak reads warm on a dark road, not white.
const wetShineDeepen = 1.6;

/// The films of [d]'s wet streets under [root] (each added beside its
/// street), and their names, for the weather's data.
List<String> _wetShineParts(
  RoomDesign d,
  RoomPart root,
  List<RoomLight> lights,
) {
  final net = streetNetOf(d);
  final level = d.rainy ? d.wet : 1.0;
  // (The sky a road throws back: its horizon's colour mostly, as a low
  // view of the road sees the low sky.)
  final horizon = d.skyFade?.horizon ?? d.sky;
  double sky(int s) =>
      ((d.sky >> s & 255) * 0.35 + (horizon >> s & 255) * 0.65) *
      wetShineSky *
      level;
  final skyR = sky(16), skyG = sky(8), skyB = sky(0);
  // (Which way the road runs at a spot, by the metre: kept.)
  final ways = <int, (double, double)>{};
  (double, double) way(double x, double z) {
    final key = (x.floor() + 4096) * 8192 + z.floor() + 4096;
    return ways[key] ??= () {
      if (net.streets.isEmpty) return (1.0, 0.0);
      // (In a big area at its middle, so a region of it is the same.)
      if (d.limits.big) {
        x = x.floor() + 0.5;
        z = z.floor() + 0.5;
      }
      final i = net.nearest(x, z);
      final (_, _, fx, fz) = net.frameAt(i, net.spot(i, x, z).s);
      return (fx, fz);
    }();
  }

  // (The lights by 8 m cells: each corner looks at those near it.)
  const cell = 8.0;
  int cellKey(int cx, int cz) => (cx + 4096) * 8192 + cz + 4096;
  Map<int, List<_Tint>> byCell(Iterable<_Tint> tints) {
    final near = <int, List<_Tint>>{};
    for (final t in tints) {
      if (t.signal != null) continue;
      final reach =
          math.min(t.range, wetShineReach) *
          wetShineWidth *
          wetShineStretch *
          5;
      final x0 = ((t.at.x - reach) / cell).floor(),
          x1 = ((t.at.x + reach) / cell).floor();
      final z0 = ((t.at.z - reach) / cell).floor(),
          z1 = ((t.at.z + reach) / cell).floor();
      for (var cx = x0; cx <= x1; cx++) {
        for (var cz = z0; cz <= z1; cz++) {
          (near[cellKey(cx, cz)] ??= []).add(t);
        }
      }
    }
    return near;
  }

  final now = byCell(_puddleTints(d, root, lights));

  // How much of light [t] the wet ground at ([x], [z]) throws back
  // (0..), the road running ([fx], [fz]) there.
  double reach(_Tint t, double x, double z, double fx, double fz) {
    final dx = x - t.at.x, dz = z - t.at.z;
    // (Along the road and across it: the streak long along it.)
    final along = (dx * fx + dz * fz) / wetShineStretch;
    final across = dx * fz - dz * fx;
    final range = math.min(t.range, wetShineReach) * wetShineWidth;
    // (Not a point under the light: a patch, so the corner nearest a lit
    // front is not a bright line along it.)
    final d2 = math.max(
      0.06,
      (along * along + across * across) / (range * range),
    );
    if (d2 > 6) return 0;
    // (To nothing at its end: no edge where a light stops counting.)
    return math.max(0, t.strength * (1 / (1 + d2 * 4) - 0.04));
  }

  // What the wet ground throws back at ([x], [z]): the sky and the
  // lights' streaks.
  int thrown(double x, double z) {
    var r = 0.0, g = 0.0, b = 0.0;
    final ts = now[cellKey((x / cell).floor(), (z / cell).floor())];
    if (ts != null) {
      final (fx, fz) = way(x, z);
      for (final t in ts) {
        final k = reach(t, x, z, fx, fz) * wetShineLight * level;
        if (k <= 0) continue;
        // (Its light's colour, deeper.)
        final cr = (t.colour >> 16 & 255).toDouble(),
            cg = (t.colour >> 8 & 255).toDouble(),
            cb = (t.colour & 255).toDouble();
        final top = math.max(cr, math.max(cg, cb));
        double deep(double v) =>
            top <= 0 ? 0 : top * math.pow(v / top, wetShineDeepen);
        r += deep(cr) * k;
        g += deep(cg) * k;
        b += deep(cb) * k;
      }
      // (Many lights together: brighter, never a white sheet; their
      // colour kept.)
      final most = math.max(r, math.max(g, b));
      if (most > 0) {
        final k = wetShineMost * (1 - math.exp(-most / wetShineMost)) / most;
        r *= k;
        g *= k;
        b *= k;
      }
    }
    int ch(double v) => v.round().clamp(0, 255);
    return 0xFF000000 | ch(r + skyR) << 16 | ch(g + skyG) << 8 | ch(b + skyB);
  }

  // [p]'s film: its own mesh, its colours what it throws back.
  RoomPart film(RoomPart p) {
    final m = p.mesh!;
    final n = m.vertexCount;
    final cols = Uint32List(n);
    for (var i = 0; i < n; i++) {
      cols[i] = thrown(
        p.position.x + m.positions[i * 3],
        p.position.z + m.positions[i * 3 + 2],
      );
    }
    return RoomPart(
      '${p.name}_shine',
      // (Its street's own lists: the file holds each once.)
      mesh: Mesh(
        positions: m.positions,
        normals: m.normals,
        uvs: m.uvs,
        indices: m.indices,
        colors: cols,
        sortOffsets: m.sortOffsets,
      ),
      material: wetShineMaterial,
      position: p.position + Vector3(0, wetShineLift, 0),
      rotation: p.rotation.clone(),
      // (Not on the ground's layer: over it, in front of every ground
      // layer under it, hidden by whatever stands on the street.)
      extras: {'wetShine': true, 'of': p.name},
    );
  }

  final names = <String>[];
  void walk(RoomPart parent) {
    final added = <RoomPart>[];
    for (final p in parent.children) {
      walk(p);
      final m = p.mesh;
      if (m == null || m.indices.isEmpty) continue;
      if (p.extras['street'] == null) continue;
      if (p.extras case {'dry': String _, 'wet': String _}) {
        final f = film(p);
        if (!d.rainy) f.extras['visible'] = false;
        added.add(f);
        names.add(f.name);
      }
    }
    parent.children.addAll(added);
  }

  walk(root);
  return names;
}
