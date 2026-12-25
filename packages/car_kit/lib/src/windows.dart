/// The side windows that wind down: each door's glass is a part of its
/// own (`window.<door>`, on its door), which slides down into the door
/// between its skin and its card, as far as the door is deep. Made from
/// the built pieces, so every body's doors get it the same way, whatever
/// built them. Pure: no Flutter.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart' show Mesh, Quaternion, Vector3;

import 'bodies/body.dart';
import 'body_mounts.dart';
import 'design.dart' show Drive;
import 'model.dart';
import 'mounts.dart';

/// A window's part id from its door's ('door.right' -> 'window.door.right').
String windowIdOf(String door) => 'window.$door';

/// Whether [mover] is a window that winds down.
bool isWindowId(String? mover) => mover != null && mover.startsWith('window.');

/// The door a window's part is on ('window.door.right' -> 'door.right').
String doorOfWindow(String window) => window.substring('window.'.length);

/// How far inside the door's card and skin a wound-down pane stays, how
/// far above the door's bottom edge it stops, and how much of it stays
/// up in the seal when it is as far down as it goes.
const _cardGap = 0.006, _skinGap = 0.012, _footGap = 0.03, _lip = 0.004;

/// A side window that winds down.
class CarWindow {
  CarWindow({
    required this.id,
    required this.door,
    required this.mover,
    required this.corners,
    required this.height,
    required this.drop,
    required this.out,
    required this.rise,
    this.inCabin = 0,
  });

  /// Its part ('window.door.right') and the door it is on.
  final String id, door;
  final CarMover mover;

  /// The pane's corners as built (car space, shut): its bottom edge's
  /// two ends front first, then its top edge's back and front ends.
  final List<Vector3> corners;

  /// How tall the pane is (up its own plane), and how far down it it
  /// has gone when fully open (metres; less than [height]: the door is
  /// not deep enough to take all of it).
  final double height, drop;

  /// Out of the car through it (unit, level).
  final Vector3 out;

  /// Up the pane, square to its bottom edge (unit).
  final Vector3 rise;

  /// How far in front of the door's card (in the cabin) the pane's foot
  /// passes on its way down, at most (metres; 0: it goes straight into
  /// the door's hollow). On a body whose glass stands in from the door's
  /// card at the belt.
  final double inCabin;

  /// It goes all the way down.
  bool get full => drop >= height - _lip - 1e-6;

  /// The opening it leaves when fully open: the top of where the pane
  /// was, [drop] tall (car space; bottom edge front first, then the top
  /// edge back and front).
  List<Vector3> get opening {
    // (Each end's foot: [drop] down the pane from its top, no lower than
    // the belt.)
    Vector3 foot(Vector3 low, Vector3 high) {
      final edge = high - low;
      final tall = math.max(edge.dot(rise), 1e-6);
      return low + edge * (1 - drop / tall).clamp(0.0, 1.0);
    }

    return [
      foot(corners[0], corners[3]),
      foot(corners[1], corners[2]),
      corners[2],
      corners[3],
    ];
  }

  /// The opening's width (along the car, the narrower of its edges) and
  /// height (up the pane).
  (double, double) get openingSize {
    final o = opening;
    return (
      math.min((o[1] - o[0]).length, (o[2] - o[3]).length),
      math.min((o[3] - o[0]).dot(rise), (o[2] - o[1]).dot(rise)),
    );
  }
}

/// [pieces] with each door's glass (and what is stuck on it) riding a
/// window part of its own, and those parts ([movers]: the car's others,
/// for the doors' hinges).
(List<CarPiece>, List<CarWindow>) fitWindows(
  List<CarPiece> pieces,
  List<CarMover> movers,
) {
  final out = [...pieces];
  final windows = <CarWindow>[];
  for (final door in movers) {
    if (!door.id.startsWith('door')) continue;
    final at = out.indexWhere(
      (p) => p.name == 'glass.${door.id}' && p.mover == door.id,
    );
    final shell = out
        .where((p) => p.name == door.id && p.mover == door.id)
        .firstOrNull;
    if (at < 0 || shell == null) continue;
    // (A gullwing door's pane in the roof stays in its frame.)
    final (side, roof) = _split(out[at]);
    if (side == null) continue;
    final w = _fit(door.id, side, shell);
    if (w == null) continue;
    out[at] = side.on(w.id);
    if (roof != null) {
      out.insert(at + 1, roof.named('glass.${door.id}.roof'));
    }
    for (var i = 0; i < out.length; i++) {
      final p = out[i];
      if (p.mover == door.id && p.name.startsWith('sticker.window.')) {
        out[i] = p.on(w.id);
      }
    }
    windows.add(w);
  }
  return (out, windows);
}

/// [glass] as the pane in the door's side and the pane in the roof (a
/// gullwing door's), either null if there is none of it.
(CarPiece?, CarPiece?) _split(CarPiece glass) {
  final m = glass.mesh;
  final side = <int>[], roof = <int>[];
  for (var t = 0; t < m.triangleCount; t++) {
    final n = _normal(m, t);
    (n.y.abs() > 0.7 ? roof : side).add(t);
  }
  if (roof.isEmpty) return (glass, null);
  if (side.isEmpty) return (null, glass);
  return (glass.withMesh(_pick(m, side)), glass.withMesh(_pick(m, roof)));
}

Vector3 _at(Mesh m, int v) =>
    Vector3(m.positions[v * 3], m.positions[v * 3 + 1], m.positions[v * 3 + 2]);

Vector3 _normal(Mesh m, int t) {
  final a = _at(m, m.indices[t * 3]);
  final b = _at(m, m.indices[t * 3 + 1]);
  final c = _at(m, m.indices[t * 3 + 2]);
  final n = (b - a).cross(c - a);
  return n.length2 < 1e-18 ? n : n.normalized();
}

/// [m]'s triangles [tris] as a mesh of their own.
Mesh _pick(Mesh m, List<int> tris) {
  final map = <int, int>{};
  final idx = <int>[];
  for (final t in tris) {
    for (var k = 0; k < 3; k++) {
      idx.add(map.putIfAbsent(m.indices[t * 3 + k], () => map.length));
    }
  }
  final p = Float32List(map.length * 3), n = Float32List(map.length * 3);
  final uv = Float32List(map.length * 2);
  final col = m.colors == null ? null : Uint32List(map.length);
  map.forEach((from, to) {
    for (var k = 0; k < 3; k++) {
      p[to * 3 + k] = m.positions[from * 3 + k];
      n[to * 3 + k] = m.normals[from * 3 + k];
    }
    uv[to * 2] = m.uvs[from * 2];
    uv[to * 2 + 1] = m.uvs[from * 2 + 1];
    col?[to] = m.colors![from];
  });
  Float32List? sort;
  if (m.sortOffsets case final s?) {
    sort = Float32List(tris.length * 3);
    for (final (i, t) in tris.indexed) {
      for (var k = 0; k < 3; k++) {
        sort[i * 3 + k] = s[t * 3 + k];
      }
    }
  }
  return Mesh(
    positions: p,
    normals: n,
    uvs: uv,
    indices: Uint32List.fromList(idx),
    colors: col,
    sortOffsets: sort,
  );
}

/// The window of [door] from its pane [glass] and the door's own piece
/// [shell] (null: no room in the door for it to go down at all).
CarWindow? _fit(String door, CarPiece glass, CarPiece shell) {
  final pts = [
    for (var v = 0; v < glass.mesh.vertexCount; v++)
      _at(glass.mesh, v) + glass.position,
  ];
  if (pts.length < 3) return null;
  final mid = pts.fold(Vector3.zero(), (s, v) => s + v) / pts.length.toDouble();
  final side = mid.z >= 0 ? 1.0 : -1.0;
  final outward = Vector3(0, 0, side);
  // The pane's plane: its normal out of the car, up it, along it.
  var n = _normal(glass.mesh, 0);
  if (n.z * side < 0) n = -n;
  var along = Vector3(0, 1, 0).cross(n)..normalize();
  if (along.x < 0) along = -along;
  var up = n.cross(along)..normalize();
  if (up.y < 0) up = -up;
  // Its bottom edge: the two corners lowest up the plane, front first
  // (a belt may rise along the car); its top edge above them.
  double h(Vector3 v) => (v - mid).dot(up);
  double a(Vector3 v) => (v - mid).dot(along);
  final uniq = <Vector3>[];
  for (final v in pts) {
    if (!uniq.any((u) => (u - v).length2 < 1e-10)) uniq.add(v);
  }
  if (uniq.length < 4) return null;
  final front = uniq.where((v) => a(v) > 0).toList()
    ..sort((p, q) => h(p).compareTo(h(q)));
  final back = uniq.where((v) => a(v) <= 0).toList()
    ..sort((p, q) => h(p).compareTo(h(q)));
  if (front.length < 2 || back.length < 2) return null;
  final b0 = front.first, b1 = back.first, t0 = front.last, t1 = back.last;
  final axis = (b0 - b1).normalized();
  final pivot = (b0 + b1) / 2.0;
  // (Up the pane, square to its bottom edge.)
  var rise = n.cross(axis)..normalize();
  if (rise.y < 0) rise = -rise;
  // (As tall as its taller end: all of it goes under the belt.)
  final height = math.max((t0 - b0).dot(rise), (t1 - b1).dot(rise));
  if (height < 0.05) return null;
  // The door under the belt: its card's side of the hollow, its skin's,
  // its bottom edge.
  final sm = shell.mesh;
  final belt = math.min(b0.y, b1.y);
  var foot = double.infinity, card = double.infinity;
  final skin = <(double, double)>[];
  for (var v = 0; v < sm.vertexCount; v++) {
    final q = _at(sm, v) + shell.position;
    foot = math.min(foot, q.y);
    if (q.y < belt - 0.02) card = math.min(card, q.z * side);
  }
  for (var v = 0; v < sm.vertexCount; v++) {
    final q = _at(sm, v) + shell.position;
    if (q.y <= belt + 0.01 && q.z * side > card + 0.02) {
      skin.add((q.y, q.z * side));
    }
  }
  if (!card.isFinite || skin.isEmpty) return null;
  // How far down: all of it but a lip in the seal, or as deep as the
  // door is.
  final slope = -rise.z * side / rise.y; // in, a metre up
  final deep = belt - foot - _footGap;
  if (deep < 0.05) return null;
  final drop = math.min(height - _lip, deep / rise.y);
  final dropY = drop * rise.y;
  // (The skin's nearest reach at each height, down to there: it may
  // tuck in under the door.)
  final levels = <double, double>{};
  for (final (y, z) in skin) {
    final k = (y * 500).round() / 500;
    levels[k] = math.min(levels[k] ?? double.infinity, z);
  }
  final line = levels.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  double skinAt(double y) {
    if (y <= line.first.key) return line.first.value;
    for (var i = 0; i + 1 < line.length; i++) {
      final a = line[i], b = line[i + 1];
      if (y <= b.key) {
        return a.value + (b.value - a.value) * (y - a.key) / (b.key - a.key);
      }
    }
    return line.last.value;
  }

  final lo = card + _cardGap;
  if (skinAt(belt - 0.02) - _skinGap <= lo) return null;
  // How it goes down: its bottom edge straight to its place in the
  // door's hollow, the pane tipping upright about that edge as it goes
  // if it leans too much to fit. Of every such way, the one that keeps
  // it clearest of the card and the skin all the way down (the least
  // tipped, then the least moved across, of those that clear both).
  final seal = pivot.z * side, lean0 = math.atan(slope);
  // (Which way round its bottom edge tips its top out.)
  final tip =
      Quaternion.axisAngle(
                axis,
                0.1,
              ).asRotationMatrix().transformed(rise.clone()).z *
              side >
          rise.z * side
      ? 1.0
      : -1.0;
  // (How far into the card or the skin the pane is at its worst, under
  // the belt, on the way down: 0 or less, clear. Its own four corners
  // moved, and along its edges and across it between them.)
  final own = [b0 - pivot, b1 - pivot, t1 - pivot, t0 - pivot];
  (double, double) worst(double turn, double footZ) {
    var inCard = -double.infinity, inSkin = -double.infinity;
    final by = Vector3(0, -dropY, (footZ - seal) * side);
    for (var t = 0.1; t <= 1.0001; t += 0.1) {
      final m = Quaternion.axisAngle(axis, tip * turn * t).asRotationMatrix();
      final at = [
        for (final c in own) m.transformed(c.clone()) + pivot + by * t,
      ];
      for (var i = 0; i < 4; i++) {
        for (var j = i + 1; j < 4; j++) {
          for (var k = 0; k <= 8; k++) {
            final v = at[i] + (at[j] - at[i]) * (k / 8);
            if (v.y > belt - 0.012) continue;
            inCard = math.max(inCard, lo - v.z * side);
            inSkin = math.max(inSkin, v.z * side - (skinAt(v.y) - _skinGap));
          }
        }
      }
    }
    return (inCard, inSkin);
  }

  final hi = line.map((e) => e.value).reduce(math.max) - _skinGap;
  var turn = 0.0, footZ = seal.clamp(lo, hi), best = double.infinity;
  search:
  for (var i = 0; i <= 12; i++) {
    final a = math.max(0.0, lean0) * i / 12;
    for (final z in [
      for (var k = 0; k <= 24; k++) lo + (hi - lo) * k / 24,
    ]..sort((p, q) => (p - seal).abs().compareTo((q - seal).abs()))) {
      final (c, sk) = worst(a, z);
      // (Never out through the skin, whatever else: then clear of the
      // card, or as little in front of it as can be.)
      final score = sk > 0 ? 1 + sk : math.max(c, 0.0);
      if (score < best - 1e-9) (turn, footZ, best) = (a, z, score);
      if (score <= 0) break search;
    }
  }
  // (Where the glass stands in from the card at the belt, it is in
  // front of the card's top as it starts down: by this much.)
  final inCabin = math.max(0.0, worst(turn, footZ).$1 - _cardGap);
  final angle = turn > 1e-4 ? tip * turn : 0.0;
  final slide = Vector3(0, -dropY, (footZ - seal) * side);
  return CarWindow(
    id: windowIdOf(door),
    door: door,
    mover: CarMover(
      windowIdOf(door),
      pivot,
      axis,
      angle,
      slide: slide,
      on: door,
      // (What is under the belt is inside the door.)
      sill: outward.cross(axis).y > 0
          ? (outward.cross(axis)..normalize())
          : (axis.cross(outward)..normalize()),
    ),
    corners: [b0, b1, t1, t0],
    height: height,
    drop: drop,
    out: outward,
    rise: rise,
    inCabin: inCabin,
  );
}

/// [mesh] (at [at] in its window part's space: the part's pivot is the
/// origin) with the window [open] (0..1) on [mover]: what of it is under the
/// door's belt cut away, as it is to be drawn where nothing hides the
/// inside of the door. The mesh itself when shut; null: nothing of it is
/// left in sight.
Mesh? windowMeshAt(Mesh mesh, CarMover mover, double open, {Vector3? at}) {
  final sill = mover.sill;
  if (sill == null || open <= 0) return mesh;
  final turn = Quaternion.axisAngle(
    mover.axis,
    mover.angle * open,
  ).asRotationMatrix();
  final by = (mover.slide ?? Vector3.zero()) * open;
  final place = at ?? Vector3.zero();
  // How far over the belt each corner is once the part has moved.
  final over = Float64List(mesh.vertexCount);
  for (var v = 0; v < mesh.vertexCount; v++) {
    over[v] = (turn.transformed(_at(mesh, v) + place) + by).dot(sill);
  }
  final p = <double>[], n = <double>[], uv = <double>[];
  final col = <int>[], idx = <int>[], sort = <double>[];
  void add(int a, int b, double t) {
    for (var k = 0; k < 3; k++) {
      final pa = mesh.positions[a * 3 + k], pb = mesh.positions[b * 3 + k];
      p.add(pa + (pb - pa) * t);
      final na = mesh.normals[a * 3 + k], nb = mesh.normals[b * 3 + k];
      n.add(na + (nb - na) * t);
    }
    for (var k = 0; k < 2; k++) {
      final ua = mesh.uvs[a * 2 + k], ub = mesh.uvs[b * 2 + k];
      uv.add(ua + (ub - ua) * t);
    }
    if (mesh.colors case final c?) col.add(t < 0.5 ? c[a] : c[b]);
  }

  for (var t = 0; t < mesh.triangleCount; t++) {
    final tri = [for (var k = 0; k < 3; k++) mesh.indices[t * 3 + k]];
    final poly = <int>[];
    for (var k = 0; k < 3; k++) {
      final a = tri[k], b = tri[(k + 1) % 3];
      if (over[a] >= 0) {
        add(a, a, 0);
        poly.add(p.length ~/ 3 - 1);
      }
      if ((over[a] >= 0) != (over[b] >= 0)) {
        add(a, b, over[a] / (over[a] - over[b]));
        poly.add(p.length ~/ 3 - 1);
      }
    }
    for (var k = 1; k + 1 < poly.length; k++) {
      idx.addAll([poly[0], poly[k], poly[k + 1]]);
      if (mesh.sortOffsets case final s?) {
        sort.addAll([s[t * 3], s[t * 3 + 1], s[t * 3 + 2]]);
      }
    }
  }
  if (idx.isEmpty) return null;
  return Mesh(
    positions: Float32List.fromList(p),
    normals: Float32List.fromList(n),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(idx),
    colors: mesh.colors == null ? null : Uint32List.fromList(col),
    sortOffsets: mesh.sortOffsets == null ? null : Float32List.fromList(sort),
  );
}

/// The parts of the side windows [body] has, in the order they are
/// built ('window.door.right'...): a door with glass in it has one.
List<String> windowIdsFor(CarBody body) => [
  for (final m in mountsFor(body, Drive.rhd).of(MountKind.door))
    if (m is DoorMount && m.glass.isNotEmpty && m.id.startsWith('door'))
      windowIdOf(m.id),
];

/// A window's name on a page ('window.door.front.right': "Front right").
String windowLabel(String id) {
  final words = doorOfWindow(id).split('.').skip(1).join(' ');
  return words.isEmpty ? id : words[0].toUpperCase() + words.substring(1);
}
