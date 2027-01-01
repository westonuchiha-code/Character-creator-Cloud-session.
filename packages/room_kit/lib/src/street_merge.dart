/// Lighter streets for files in the clean look.
///
/// A street is built in half-metre squares, which the PS1 look needs: its
/// pictures warp and its light is worked out at each corner. The clean
/// look has neither, and most of those corners say nothing: the road is
/// flat there, its picture runs straight on, and the lamps' light and the
/// wet film's streaks fall evenly across. [mergeStreets] takes such
/// corners out. A corner goes only when what is left is the same without
/// it: the surface within half a millimetre, the picture in its place,
/// and the light and the film within [mergeLightStep] steps of 255.
///
/// An area with a time of day is weighed at every one of them, whichever
/// the file is for: so every time's file has the same meshes, corner for
/// corner.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'build.dart';
import 'design.dart';
import 'mesh_tags.dart';
import 'glb_export.dart' show roomLitGainOf, roomLitReach;
import 'room_sky.dart' show DayTime, outdoorLight, outdoorNight;
import 'time_of_day.dart';

/// The most the light on a street (and its wet film's colour) may differ
/// from what it was, in steps of 255, at any corner taken out.
const mergeLightStep = 2.0;

/// The longest side a merged triangle has (metres).
const mergeLongest = 4.0;

/// Which corners and triangles each street of an area keeps, by its
/// node's name.
/// ([from]: which triangle each one left was).
typedef StreetPlan =
    Map<String, (List<int> keep, Uint32List indices, List<int> from)>;

/// [m] with its streets merged (and their wet films, corner for corner
/// the same). [m] is not changed.
RoomModel mergeStreets(RoomModel m) {
  final d = m.design;
  if (!d.outdoor || d.streets.isEmpty) return m;
  // (Every time's file must have the same streets. The last area's plan
  // is kept: its other times' files follow it.)
  final weighed = streetPlanDesign(d);
  final json = jsonEncode(weighed.toJson());
  final g = m.region;
  final key = g == null ? json : '$json ${g.x0} ${g.z0} ${g.x1} ${g.z1}';
  if (_planned?.$1 != key) {
    final w = identical(weighed, d) || jsonEncode(d.toJson()) == json
        ? m
        : buildRoomModel(weighed, allLooks: true, region: g);
    _planned = (key, planStreets(w, w.root.children));
  }
  final root = m.root;
  return RoomModel(
    d,
    RoomPart(
      root.name,
      mesh: root.mesh,
      material: root.material,
      position: root.position,
      rotation: root.rotation,
      extras: root.extras,
      layer: root.layer,
      children: applyStreetPlan(root.children, _planned!.$2),
    ),
    m.textures,
    m.lights,
    items: m.items,
    region: g,
  );
}

/// The area [planStreets] weighs [d]'s streets on: with a time of day, at
/// night with every lamp on, whichever time [d] is at; else [d] itself.
RoomDesign streetPlanDesign(RoomDesign d) =>
    d.time == null ? d : withTimeOfDay(d, DayTime.night);

(String, StreetPlan)? _planned;

/// The street mesh [p] follows: its own, or the one it is the film of.
String _streetOf(RoomPart p) =>
    p.extras['wetShine'] == true ? '${p.extras['of'] ?? p.name}' : p.name;

bool _street(RoomPart p) =>
    p.mesh != null &&
    p.mesh!.indices.isNotEmpty &&
    p.extras['street'] != null &&
    p.position.length2 == 0 &&
    (p.rotation.w - 1).abs() < 1e-12;

/// [parts] with the streets [plan] names (and their films) holding only
/// what it keeps.
List<RoomPart> applyStreetPlan(List<RoomPart> parts, StreetPlan plan) {
  final streets = {
    for (final p in parts)
      if (plan.containsKey(p.name)) p.name: p.mesh!,
  };
  RoomPart lighter(RoomPart p) {
    final (keep, ix, from) = plan[_streetOf(p)]!;
    final a = streets[_streetOf(p)] ?? p.mesh!;
    Float32List pick(Float32List l, int w) {
      final out = Float32List(keep.length * w);
      for (var k = 0; k < keep.length; k++) {
        for (var c = 0; c < w; c++) {
          out[k * w + c] = l[keep[k] * w + c];
        }
      }
      return out;
    }

    final cols = identical(a, p.mesh) ? a.colors : _filmOn(a, p.mesh!);
    final mesh = Mesh(
      positions: pick(a.positions, 3),
      normals: pick(a.normals, 3),
      uvs: pick(a.uvs, 2),
      indices: ix,
      colors: cols == null
          ? null
          : Uint32List.fromList([for (final k in keep) cols[k]]),
    );
    if (MeshTags.on(p.mesh) case final tags?) {
      MeshTags.put(
        mesh,
        MeshTags(
          Int32List.fromList([for (final t in from) tags.of[t]]),
          tags.at,
        ),
      );
    }
    return RoomPart(
      p.name,
      mesh: mesh,
      material: p.material,
      position: p.position,
      rotation: p.rotation,
      children: p.children,
      extras: p.extras,
      layer: p.layer,
      visible: p.visible,
    );
  }

  return [
    for (final p in parts)
      p.mesh != null && plan.containsKey(_streetOf(p)) ? lighter(p) : p,
  ];
}

/// The colours of [film] at each corner of its [street]: its own list
/// where the two are corner for corner the same, else (a tile's, each cut
/// by itself) found by where each corner is.
Uint32List _filmOn(Mesh street, Mesh film) {
  final cols = film.colors!, a = street.positions, b = film.positions;
  var same = identical(a, b);
  if (!same && a.length == b.length) {
    same = true;
    for (var i = 0; same && i < a.length; i++) {
      same = a[i] == b[i];
    }
  }
  if (same) return cols;
  final at = <(double, double, double), int>{
    for (var v = 0; v < film.vertexCount; v++)
      (b[v * 3], b[v * 3 + 1], b[v * 3 + 2]): cols[v],
  };
  return Uint32List.fromList([
    for (var v = 0; v < street.vertexCount; v++)
      at[(a[v * 3], a[v * 3 + 1], a[v * 3 + 2])]!,
  ]);
}

// (Light as the file blends it between corners: linear, not sRGB.)
double _lin(double v) =>
    v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
double _step(double v) =>
    255 * (v <= 0.0031308 ? v * 12.92 : 1.055 * math.pow(v, 1 / 2.4) - 0.055);

/// What the streets among [parts] keep: [m]'s own parts, or a tile's of
/// a world ([tile] metres a side, its middle at [at], [parts] in its own
/// metres). [m] is built from [streetPlanDesign].
///
/// A tile's corners on its edges all stay, so the tiles beside it meet it
/// corner for corner, and its streets come out the same whether the whole
/// world was built or only a region round it (big enough to hold every
/// light that reaches it: four times the farthest one's range). So do
/// all those of a region itself on its edges and past them.
StreetPlan planStreets(
  RoomModel m,
  List<RoomPart> parts, {
  Vector3? at,
  double? tile,
}) {
  // (By name: a region's parts can come in another order than the whole
  // world's, and what is taken out goes by the order they are weighed in.)
  final streets = [
    for (final p in parts)
      if (_street(p)) p,
  ]..sort((a, b) => a.name.compareTo(b.name));
  if (streets.isEmpty) return const {};
  return _Merge(streets, parts, m, at ?? Vector3.zero(), tile).run();
}

class _Merge {
  _Merge(this.parts, List<RoomPart> all, RoomModel m, this.at, double? tile)
    : skies = [
        if (m.design.time == null)
          m.design
        else
          for (final t in DayTime.values) withTimeOfDay(m.design, t),
      ] {
    _tones = skies.length * 6;
    final own = {for (final p in parts) p.name: p.mesh!};
    final films = <String, Uint32List>{
      for (final p in all)
        if (p.extras['wetShine'] == true && p.mesh?.colors != null)
          if (own[_streetOf(p)] case final street?)
            _streetOf(p): _filmOn(street, p.mesh!),
    };
    final wet = [for (final s in skies) _film(m.design, s)];
    var n = 0, t = 0;
    for (final p in parts) {
      first.add(n);
      n += p.mesh!.vertexCount;
      t += p.mesh!.indices.length ~/ 3;
    }
    first.add(n);
    // (After the corners, the middle of each triangle: what it said there
    // is held to as well.)
    corners = n;
    n += t;
    pos = Float64List(n * 3);
    nor = Float64List(n * 3);
    uv = Float64List(n * 2);
    lit = Float64List(n * _tones);
    part = Int32List(n);
    weld = Int32List(corners);
    tri = Int32List(t * 3);
    // (Corners within half a millimetre are in one place: two squares'
    // cuts of one line can be a quarter apart, and a corner taken out of
    // one side only would leave the other's standing in it.)
    final placed = <(int, int, int), int>{};
    int? spot(double x, double y, double z) {
      const g = 1000.0;
      for (final kx in {(x * g - 0.5).floor(), (x * g + 0.5).floor()}) {
        for (final ky in {(y * g - 0.5).floor(), (y * g + 0.5).floor()}) {
          for (final kz in {(z * g - 0.5).floor(), (z * g + 0.5).floor()}) {
            final v = placed[(kx, ky, kz)];
            if (v != null &&
                (pos[v * 3] - x).abs() < 5e-4 &&
                (pos[v * 3 + 1] - y).abs() < 5e-4 &&
                (pos[v * 3 + 2] - z).abs() < 5e-4) {
              return v;
            }
          }
        }
      }
      return null;
    }

    var k = 0;
    for (final (i, p) in parts.indexed) {
      final e = p.mesh!, o = first[i];
      final film = films[p.name];
      for (var v = 0; v < e.vertexCount; v++) {
        for (var c = 0; c < 3; c++) {
          pos[(o + v) * 3 + c] = e.positions[v * 3 + c];
          nor[(o + v) * 3 + c] = e.normals[v * 3 + c];
        }
        uv[(o + v) * 2] = e.uvs[v * 2];
        uv[(o + v) * 2 + 1] = e.uvs[v * 2 + 1];
        part[o + v] = i;
        final x = pos[(o + v) * 3],
            y = pos[(o + v) * 3 + 1],
            z = pos[(o + v) * 3 + 2];
        final there = spot(x, y, z);
        weld[o + v] = there ?? o + v;
        if (there == null) {
          placed[((x * 1000).floor(), (y * 1000).floor(), (z * 1000).floor())] =
              o + v;
        }
        if (film != null) {
          for (final (i, of) in wet.indexed) {
            final tone = of(film[v]);
            for (var c = 0; c < 3; c++) {
              lit[(o + v) * _tones + skies.length * 3 + i * 3 + c] = _lin(
                tone[c] / 255,
              );
            }
          }
        }
      }
      for (final v in e.indices) {
        tri[k++] = o + v;
      }
    }
    _light(m);
    alive = List.filled(t, true);
    seen = List.generate(t, (i) => [corners + i]);
    around = List.generate(corners, (_) => const []);
    lifted = List.filled(t, false);
    tag = [
      for (final p in parts)
        ...MeshTags.on(p.mesh)?.of ??
            Iterable.generate(p.mesh!.triangleCount, (_) => -1),
    ];
    for (var i = 0; i < t; i++) {
      final mid = corners + i;
      part[mid] = part[tri[i * 3]];
      for (final (l, w) in [(pos, 3), (nor, 3), (uv, 2)]) {
        for (var c = 0; c < w; c++) {
          l[mid * w + c] =
              (l[tri[i * 3] * w + c] +
                  l[tri[i * 3 + 1] * w + c] +
                  l[tri[i * 3 + 2] * w + c]) /
              3;
        }
      }
      lifted[i] = _lifts(tri[i * 3], tri[i * 3 + 1], tri[i * 3 + 2]);
      for (var c = 0; c < _tones; c++) {
        final top = _top(mid, lifted[i], c);
        for (var k = 0; k < 3; k++) {
          lit[mid * _tones + c] +=
              math.min(top, lit[tri[i * 3 + k] * _tones + c]) / 3;
        }
      }
      for (var c = 0; c < 3; c++) {
        final w = weld[tri[i * 3 + c]];
        if (around[w].isEmpty) around[w] = [];
        around[w].add(i);
      }
    }
    // (Corners the ground, a bridge or a roadside beside the streets
    // meets them at stay: its own side runs from corner to corner.)
    void others(RoomPart p) {
      if (p.mesh case final e? when p.layer < 0 && !_street(p)) {
        for (var v = 0; v < e.vertexCount; v++) {
          final x = e.positions[v * 3] + p.position.x;
          final y = e.positions[v * 3 + 1] + p.position.y;
          final z = e.positions[v * 3 + 2] + p.position.z;
          if (spot(x, y, z) case final w?) held.add(w);
        }
      }
    }

    all.forEach(others);
    // (And those on a tile's edges, or on a region's and past them: what
    // is beside it has them too.)
    final g = m.region;
    for (var v = 0; v < corners; v++) {
      final x = pos[v * 3], z = pos[v * 3 + 2];
      if (tile != null
          ? (x.abs() - tile / 2).abs() < 1e-4 ||
                (z.abs() - tile / 2).abs() < 1e-4
          : g != null &&
                (x < g.x0 + 1e-4 ||
                    x > g.x1 - 1e-4 ||
                    z < g.z0 + 1e-4 ||
                    z > g.z1 - 1e-4)) {
        held.add(weld[v]);
      }
    }
  }

  final List<RoomPart> parts;

  /// The middle of what [parts] are in, in the area.
  final Vector3 at;

  /// The area at each time it is weighed at, and how many tones are kept
  /// of a corner: its colour at each, then its wet film's.
  final List<RoomDesign> skies;
  late final int _tones;

  /// What a wet film's colour in [from] (as its film is baked) is at the
  /// same corner in [to]: its lights' part taken back to before many
  /// lights are held under [wetShineMost], as strong as [to]'s night is,
  /// over [to]'s own sky (wet_shine_build.dart).
  static List<double> Function(int colour) _film(
    RoomDesign from,
    RoomDesign to,
  ) {
    List<double> split(int c) => [
      for (final s in const [16, 8, 0]) (c >> s & 255).toDouble(),
    ];
    if (identical(from, to)) return split;
    List<double> sky(RoomDesign d) {
      final h = split(d.skyFade?.horizon ?? d.sky), t = split(d.sky);
      final level = wetShineSky * (d.rainy ? d.wet : 1.0);
      return [for (var c = 0; c < 3; c++) (t[c] * 0.35 + h[c] * 0.65) * level];
    }

    final under = sky(from), over = sky(to);
    final k = to.time!.lightsOn
        ? outdoorNight(to) / math.max(1e-6, outdoorNight(from))
        : 0.0;
    return (colour) {
      final f = split(colour);
      for (var c = 0; c < 3; c++) {
        f[c] = math.max(0, f[c] - under[c]);
      }
      final held = f.reduce(math.max);
      var by = 0.0;
      if (held > 0) {
        final free =
            -wetShineMost * math.log(1 - math.min(held / wetShineMost, 0.999));
        by = wetShineMost * (1 - math.exp(-free * k / wetShineMost)) / held;
      }
      return [for (var c = 0; c < 3; c++) math.min(255, f[c] * by + over[c])];
    };
  }

  final first = <int>[];
  final held = <int>{};

  /// Each corner's place, facing, picture place, tones ([_tones],
  /// linear), street and the corner that
  /// stands for all in its place.
  late final Float64List pos, nor, uv, lit;
  late final Int32List part, weld, tri;
  late final List<bool> alive;

  /// How many corners there are (the triangles' middles follow them).
  late final int corners;

  /// The corners under a strong light, and the triangles with one: the
  /// file draws those in their ground's brighter twin (roomLitReach), the
  /// rest no brighter than by day, and each stays as it was.
  late final List<bool> strong, lifted;

  /// Which piece of its street each triangle is ([MeshTags]): two pieces
  /// stay two, each no larger or smaller than it was.
  late final List<int> tag;

  /// How bright each street's lit twin can show it (linear; 1: by day).
  final gains = <double>[];

  /// The most the file can hold of tone [c] on corner [v]'s street, in a
  /// triangle that is [up] in its lit twin or not.
  double _top(int v, bool up, int c) =>
      up && c < skies.length * 3 ? gains[part[v]] : 1;
  bool _lifts(int a, int b, int c) => strong[a] || strong[b] || strong[c];

  /// The spots of what was that lie in each triangle, and the triangles
  /// round each place.
  late final List<List<int>> seen, around;

  /// The lamps' light at each corner, all on at full night, over the
  /// dark's own (the export's bake, as one number).
  void _light(RoomModel m) {
    for (final p in parts) {
      final t = m.textures[p.material];
      gains.add(t == null ? 1 : _lin(roomLitGainOf(t.$2)));
    }
    // (Each sky's light on a corner, and how strongly it shows the lamps.)
    final sun = -roomSunDirection.normalized();
    final light = [for (final d in skies) (outdoorLight(d), outdoorNight(d))];
    double chan(int c, int k) => (c >> (16 - 8 * k) & 255) / 255;
    const cell = 16.0;
    final near = <(int, int), List<RoomLight>>{};
    for (final l in m.lights) {
      final r = 4 * l.tag.range;
      for (
        var x = ((l.position.x - r) / cell).floor();
        x <= ((l.position.x + r) / cell).floor();
        x++
      ) {
        for (
          var z = ((l.position.z - r) / cell).floor();
          z <= ((l.position.z + r) / cell).floor();
          z++
        ) {
          (near[(x, z)] ??= []).add(l);
        }
      }
    }
    strong = List.filled(corners, false);
    for (var v = 0; v < corners; v++) {
      final ground = parts[part[v]].layer < 0;
      final x = pos[v * 3] + at.x,
          y = pos[v * 3 + 1] + at.y,
          z = pos[v * 3 + 2] + at.z;
      var sum = 0.0;
      final lamps = Float64List(skies.length * 3);
      for (final l
          in near[((x / cell).floor(), (z / cell).floor())] ??
              const <RoomLight>[]) {
        final r = l.tag.range;
        final dx = l.position.x - x,
            dy = l.position.y - y,
            dz = l.position.z - z;
        final d2 = dx * dx + dy * dy + dz * dz;
        if (d2 > 16 * r * r) continue;
        final dist = math.sqrt(d2) + 1e-6;
        final k =
            math.max(
              0.0,
              (nor[v * 3] * dx + nor[v * 3 + 1] * dy + nor[v * 3 + 2] * dz) /
                  dist,
            ) *
            RoomView.lightIntensity *
            l.tag.power *
            l.tag.beamAt(dy / dist) /
            (1 + d2 / (r * r) * 4);
        sum += k;
        if (!l.on) continue;
        for (final (i, (_, night)) in light.indexed) {
          for (var c = 0; c < 3; c++) {
            lamps[i * 3 + c] += chan(l.tag.colour, c) * k * night;
          }
        }
      }
      strong[v] = ground && sum > roomLitReach;
      final facing = math.max(
        0.0,
        nor[v * 3] * sun.x + nor[v * 3 + 1] * sun.y + nor[v * 3 + 2] * sun.z,
      );
      final cols = parts[part[v]].mesh!.colors;
      final own = cols == null ? 0xFFFFFFFF : cols[v - first[part[v]]];
      for (final (i, ((ambient, sunColour), _)) in light.indexed) {
        for (var c = 0; c < 3; c++) {
          lit[v * _tones + i * 3 + c] = _lin(
            // (The day's own light no further than the picture, as the
            // export bakes it: only the lamps go past.)
            math.min(
                  1.0,
                  chan(own, c) *
                      (chan(ambient, c) + chan(sunColour, c) * facing),
                ) +
                chan(own, c) * lamps[i * 3 + c],
          );
        }
      }
    }
  }

  double _dist(int a, int b) {
    final x = pos[a * 3] - pos[b * 3],
        y = pos[a * 3 + 1] - pos[b * 3 + 1],
        z = pos[a * 3 + 2] - pos[b * 3 + 2];
    return math.sqrt(x * x + y * y + z * z);
  }

  /// The way triangle [a] [b] [c] faces, as long as twice its area.
  (double, double, double) _face(int a, int b, int c) {
    final ux = pos[b * 3] - pos[a * 3],
        uy = pos[b * 3 + 1] - pos[a * 3 + 1],
        uz = pos[b * 3 + 2] - pos[a * 3 + 2];
    final vx = pos[c * 3] - pos[a * 3],
        vy = pos[c * 3 + 1] - pos[a * 3 + 1],
        vz = pos[c * 3 + 2] - pos[a * 3 + 2];
    return (uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx);
  }

  /// Whether corners [a] and [b] (in one place) are one corner of their
  /// street: facing alike, their picture in one place.
  bool _same(int a, int b) =>
      part[a] == part[b] &&
      (uv[a * 2] - uv[b * 2]).abs() < 1e-3 &&
      (uv[a * 2 + 1] - uv[b * 2 + 1]).abs() < 1e-3 &&
      nor[a * 3] * nor[b * 3] +
              nor[a * 3 + 1] * nor[b * 3 + 1] +
              nor[a * 3 + 2] * nor[b * 3 + 2] >
          0.99999;

  /// How much of each corner of [a] [b] [c] is at corner [v] (null: it
  /// is not in the triangle, or over half a millimetre off it).
  (double, double, double)? _within(int v, int a, int b, int c) {
    final (nx, ny, nz) = _face(a, b, c);
    final n2 = nx * nx + ny * ny + nz * nz;
    if (n2 < 1e-16) return null;
    final px = pos[v * 3] - pos[a * 3],
        py = pos[v * 3 + 1] - pos[a * 3 + 1],
        pz = pos[v * 3 + 2] - pos[a * 3 + 2];
    final len = math.sqrt(n2);
    if ((px * nx + py * ny + pz * nz).abs() / len > 5e-4) return null;
    double share(int p, int q) {
      final (x, y, z) = _face(p, q, v);
      return (x * nx + y * ny + z * nz) / n2;
    }

    final ka = share(b, c), kb = share(c, a), kc = share(a, b);
    // (Outside by less than half a millimetre is on its side.)
    if (ka * len / _dist(b, c) < -5e-4 ||
        kb * len / _dist(c, a) < -5e-4 ||
        kc * len / _dist(a, b) < -5e-4) {
      return null;
    }
    return (ka, kb, kc);
  }

  /// Whether triangle [a] [b] [c] says at corner [v] what [v] said (null:
  /// [v] is not in it).
  bool? _says(int v, int a, int b, int c, bool up) {
    final w = _within(v, a, b, c);
    if (w == null) return null;
    final (ka, kb, kc) = w;
    double mix(Float64List l, int n, int i) =>
        l[a * n + i] * ka + l[b * n + i] * kb + l[c * n + i] * kc;
    for (var i = 0; i < 2; i++) {
      if ((mix(uv, 2, i) - uv[v * 2 + i]).abs() > 1e-3) return false;
    }
    for (var i = 0; i < 3; i++) {
      if ((mix(nor, 3, i) - nor[v * 3 + i]).abs() > 5e-3) return false;
    }
    for (var i = 0; i < _tones; i++) {
      final top = _top(v, up, i);
      double tone(int v) => math.min(top, lit[v * _tones + i]);
      final was = tone(v), now = tone(a) * ka + tone(b) * kb + tone(c) * kc;
      if (was == now) continue;
      if ((_step(was) - _step(now)).abs() > mergeLightStep) return false;
    }
    return true;
  }

  /// Takes out the corner at [w], its triangles running on to a corner
  /// beside it, if nothing changes by it.
  bool _take(int w, double longest) {
    final ts = around[w];
    if (ts.isEmpty || held.contains(w)) return false;
    // Each side running out from it: its triangles.
    final sides = <int, List<int>>{};
    int own(int t) {
      for (var c = 0; c < 3; c++) {
        if (weld[tri[t * 3 + c]] == w) return tri[t * 3 + c];
      }
      throw StateError('not its triangle');
    }

    for (final t in ts) {
      for (var c = 0; c < 3; c++) {
        final u = weld[tri[t * 3 + c]];
        if (u != w) (sides[u] ??= []).add(t);
      }
    }
    // (A side two streets, two facings or two pictures meet along, or
    // that nothing meets at: it can only run on along itself.)
    final seams = <int>[];
    for (final e in sides.entries) {
      if (e.value.length > 2) return false;
      if (e.value.length == 1 ||
          lifted[e.value[0]] != lifted[e.value[1]] ||
          tag[e.value[0]] != tag[e.value[1]] ||
          !_same(own(e.value[0]), own(e.value[1]))) {
        seams.add(e.key);
      }
    }
    if (seams.isNotEmpty && seams.length != 2) return false;
    final to = seams.isEmpty ? sides.keys.toList() : seams;
    double far(int u) =>
        sides.keys.fold(0.0, (f, o) => o == u ? f : math.max(f, _dist(u, o)));
    final reach = {for (final u in to) u: far(u)};
    to.sort((a, b) => reach[a]!.compareTo(reach[b]!));
    for (final u in to) {
      if (reach[u]! > longest) break;
      if (_move(w, u, ts, sides, own)) return true;
    }
    return false;
  }

  bool _move(
    int w,
    int u,
    List<int> ts,
    Map<int, List<int>> sides,
    int Function(int t) own,
  ) {
    // (Only the sides both share may join them.)
    final beside = {
      for (final t in around[u])
        for (var c = 0; c < 3; c++) weld[tri[t * 3 + c]],
    };
    var shared = 0;
    for (final o in sides.keys) {
      if (o != u && beside.contains(o)) shared++;
    }
    if (shared != sides[u]!.length) return false;
    // The triangles left, each with its new corner.
    final moved = <int, (int, int, int)>{};
    for (final t in ts) {
      final c = [tri[t * 3], tri[t * 3 + 1], tri[t * 3 + 2]];
      if (c.any((v) => weld[v] == u)) continue;
      final mine = own(t);
      // (The same street's corner there whose picture runs on.)
      int? corner;
      for (final s in around[u]) {
        for (var k = 0; k < 3; k++) {
          final v = tri[s * 3 + k];
          if (weld[v] != u || part[v] != part[mine] || corner == v) continue;
          if (nor[v * 3] * nor[mine * 3] +
                  nor[v * 3 + 1] * nor[mine * 3 + 1] +
                  nor[v * 3 + 2] * nor[mine * 3 + 2] <
              0.99999) {
            continue;
          }
          final q = [for (final x in c) x == mine ? v : x];
          if (_says(mine, q[0], q[1], q[2], lifted[t]) == false) continue;
          corner ??= v;
        }
      }
      if (corner == null) return false;
      final q = [for (final x in c) x == mine ? corner : x];
      final (ax, ay, az) = _face(c[0], c[1], c[2]);
      final (bx, by, bz) = _face(q[0], q[1], q[2]);
      final la = math.sqrt(ax * ax + ay * ay + az * az);
      final lb = math.sqrt(bx * bx + by * by + bz * bz);
      // (Not turned over, not out of its plane, not a sliver.)
      if (_lifts(q[0], q[1], q[2]) != lifted[t]) return false;
      if (lb < 1e-5 || ax * bx + ay * by + az * bz < 0.99999 * la * lb) {
        return false;
      }
      moved[t] = (q[0], q[1], q[2]);
    }
    // What the corners taken out said, this one among them.
    // (Each with whether it was under a strong light.)
    final said = <(int, bool, int)>{};
    for (final t in ts) {
      said.add((own(t), lifted[t], tag[t]));
      for (final v in seen[t]) {
        said.add((v, lifted[t], tag[t]));
      }
    }
    final into = <int, List<int>>{for (final t in moved.keys) t: []};
    for (final (v, up, of) in said) {
      int? home;
      for (final e in moved.entries) {
        final (a, b, c) = e.value;
        if (part[a] != part[v] ||
            lifted[e.key] != up ||
            tag[e.key] != of ||
            nor[a * 3] * nor[v * 3] +
                    nor[a * 3 + 1] * nor[v * 3 + 1] +
                    nor[a * 3 + 2] * nor[v * 3 + 2] <
                0.9) {
          continue;
        }
        if (_says(v, a, b, c, up) == true) {
          home = e.key;
          break;
        }
      }
      if (home == null) return false;
      into[home]!.add(v);
    }
    // Done.
    for (final t in ts) {
      if (moved[t] case (final a, final b, final c)) {
        tri[t * 3] = a;
        tri[t * 3 + 1] = b;
        tri[t * 3 + 2] = c;
        seen[t] = into[t]!;
        around[u].add(t);
      } else {
        alive[t] = false;
        seen[t] = const [];
        for (var c = 0; c < 3; c++) {
          final o = weld[tri[t * 3 + c]];
          if (o != w) around[o].remove(t);
        }
      }
    }
    around[w] = const [];
    return true;
  }

  StreetPlan run() {
    final places = [
      for (var v = 0; v < weld.length; v++)
        if (weld[v] == v) v,
    ];
    // (Short sides first, so the pieces stay well shaped.)
    for (final longest in const [1.0, 2.0, mergeLongest, mergeLongest]) {
      for (final w in places) {
        _take(w, longest);
      }
    }
    final ix = [for (final _ in parts) <int>[]];
    final from = [for (final _ in parts) <int>[]];
    // (Each street's first triangle.)
    final start = <int>[];
    var n = 0;
    for (final p in parts) {
      start.add(n);
      n += p.mesh!.triangleCount;
    }
    for (var t = 0; t < alive.length; t++) {
      if (!alive[t]) continue;
      final i = part[tri[t * 3]];
      from[i].add(t - start[i]);
      for (var c = 0; c < 3; c++) {
        ix[i].add(tri[t * 3 + c] - first[i]);
      }
    }
    return {
      for (final (i, p) in parts.indexed)
        p.name: () {
          final to = List.filled(p.mesh!.vertexCount, -1);
          final keep = <int>[];
          final out = Uint32List(ix[i].length);
          for (final (k, v) in ix[i].indexed) {
            if (to[v] < 0) {
              to[v] = keep.length;
              keep.add(v);
            }
            out[k] = to[v];
          }
          return (keep, out, from[i]);
        }(),
    };
  }
}
