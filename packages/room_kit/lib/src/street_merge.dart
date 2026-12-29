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
typedef StreetPlan = Map<String, (List<int> keep, Uint32List indices)>;

/// [m] with its streets merged (and their wet films, corner for corner
/// the same). [m] is not changed.
RoomModel mergeStreets(RoomModel m) {
  final d = m.design;
  if (!d.outdoor || d.streets.isEmpty) return m;
  if (d.time == null) return applyStreetPlan(m, planStreets([m]));
  // (Every time's file must have the same streets: weighed at them all.
  // The last area's plan is kept: its other times' files follow it.)
  final key = jsonEncode(withTimeOfDay(d, DayTime.day).toJson());
  if (_planned?.$1 != key) {
    final now = jsonEncode(d.toJson());
    RoomModel at(DayTime t) {
      final o = withTimeOfDay(d, t);
      return jsonEncode(o.toJson()) == now
          ? m
          : buildRoomModel(o, allLooks: true);
    }

    final dusk = at(DayTime.dusk);
    _planned = (
      key,
      planStreets([
        at(DayTime.day),
        dusk,
        at(DayTime.night),
        // (Dawn: dusk's lamps, a little dimmer, under its own sky.)
        RoomModel(
          withTimeOfDay(d, DayTime.dawn),
          dusk.root,
          dusk.textures,
          dusk.lights,
        ),
      ]),
    );
  }
  return applyStreetPlan(m, _planned!.$2);
}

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

/// [m] with the streets [plan] names (and their films) holding only what
/// it keeps.
RoomModel applyStreetPlan(RoomModel m, StreetPlan plan) {
  RoomPart lighter(RoomPart p) {
    final (keep, ix) = plan[_streetOf(p)]!;
    final a = p.mesh!;
    Float32List pick(Float32List l, int w) {
      final out = Float32List(keep.length * w);
      for (var k = 0; k < keep.length; k++) {
        for (var c = 0; c < w; c++) {
          out[k * w + c] = l[keep[k] * w + c];
        }
      }
      return out;
    }

    final cols = a.colors;
    return RoomPart(
      p.name,
      mesh: Mesh(
        positions: pick(a.positions, 3),
        normals: pick(a.normals, 3),
        uvs: pick(a.uvs, 2),
        indices: ix,
        colors: cols == null
            ? null
            : Uint32List.fromList([for (final k in keep) cols[k]]),
      ),
      material: p.material,
      position: p.position,
      rotation: p.rotation,
      children: p.children,
      extras: p.extras,
      layer: p.layer,
      visible: p.visible,
    );
  }

  final root = m.root;
  return RoomModel(
    m.design,
    RoomPart(
      root.name,
      mesh: root.mesh,
      material: root.material,
      position: root.position,
      rotation: root.rotation,
      extras: root.extras,
      layer: root.layer,
      children: [
        for (final p in root.children)
          p.mesh != null && plan.containsKey(_streetOf(p)) ? lighter(p) : p,
      ],
    ),
    m.textures,
    m.lights,
    items: m.items,
  );
}

// (Light as the file blends it between corners: linear, not sRGB.)
double _lin(double v) =>
    v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
double _step(double v) =>
    255 * (v <= 0.0031308 ? v * 12.92 : 1.055 * math.pow(v, 1 / 2.4) - 0.055);

/// What the streets of an area keep: [skies] is the area as each sky it
/// is weighed under has it (the same streets, corner for corner).
StreetPlan planStreets(List<RoomModel> skies) {
  final parts = [
    for (final p in skies.first.root.children)
      if (_street(p)) p,
  ];
  if (parts.isEmpty) return const {};
  return _Merge(parts, skies).run();
}

class _Merge {
  _Merge(this.parts, this.skies) : _tones = skies.length * 6 {
    final m = skies.first;
    final films = [
      for (final s in skies)
        {
          for (final p in s.root.children)
            if (p.extras['wetShine'] == true && p.mesh?.colors != null)
              _streetOf(p): p.mesh!.colors!,
        },
    ];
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
    // (Corners within a fifth of a millimetre are in one place.)
    final at = <(int, int, int), int>{};
    int? spot(double x, double y, double z) {
      const g = 2500.0;
      for (final kx in {(x * g - 0.5).floor(), (x * g + 0.5).floor()}) {
        for (final ky in {(y * g - 0.5).floor(), (y * g + 0.5).floor()}) {
          for (final kz in {(z * g - 0.5).floor(), (z * g + 0.5).floor()}) {
            final v = at[(kx, ky, kz)];
            if (v != null &&
                (pos[v * 3] - x).abs() < 2e-4 &&
                (pos[v * 3 + 1] - y).abs() < 2e-4 &&
                (pos[v * 3 + 2] - z).abs() < 2e-4) {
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
      final film = [for (final f in films) f[p.name]];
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
          at[((x * 2500).floor(), (y * 2500).floor(), (z * 2500).floor())] =
              o + v;
        }
        for (final (i, film) in film.indexed) {
          if (film == null) continue;
          for (var c = 0; c < 3; c++) {
            lit[(o + v) * _tones + skies.length * 3 + i * 3 + c] = _lin(
              (film[v] >> (16 - 8 * c) & 255) / 255,
            );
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

    m.root.children.forEach(others);
  }

  final List<RoomPart> parts;

  /// The area under each sky it is weighed under, and how many tones are
  /// kept of a corner: its colour under each, then its wet film's.
  final List<RoomModel> skies;
  final int _tones;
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
    final light = [
      for (final s in skies)
        (
          outdoorLight(s.design),
          outdoorNight(s.design),
          {
            for (final l in s.lights)
              if (l.on) l.objectId,
          },
        ),
    ];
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
      final x = pos[v * 3], y = pos[v * 3 + 1], z = pos[v * 3 + 2];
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
        for (final (i, (_, night, on)) in light.indexed) {
          if (night == 0 || !on.contains(l.objectId)) continue;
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
      for (final (i, ((ambient, sunColour), _, _)) in light.indexed) {
        for (var c = 0; c < 3; c++) {
          lit[v * _tones + i * 3 + c] = _lin(
            chan(own, c) *
                (chan(ambient, c) +
                    chan(sunColour, c) * facing +
                    lamps[i * 3 + c]),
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
    final said = <(int, bool)>{};
    for (final t in ts) {
      said.add((own(t), lifted[t]));
      for (final v in seen[t]) {
        said.add((v, lifted[t]));
      }
    }
    final into = <int, List<int>>{for (final t in moved.keys) t: []};
    for (final (v, up) in said) {
      int? home;
      for (final e in moved.entries) {
        final (a, b, c) = e.value;
        if (part[a] != part[v] ||
            lifted[e.key] != up ||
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
    for (var t = 0; t < alive.length; t++) {
      if (!alive[t]) continue;
      final i = part[tri[t * 3]];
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
          return (keep, out);
        }(),
    };
  }
}
