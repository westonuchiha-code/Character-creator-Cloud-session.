/// Puts a junkyard monster together from its pieces: every piece a piece
/// of its own on a joint of its own under a body joint, its moves baked,
/// and its death worked out: each piece lets go, drops, bounces (a round
/// one rolls off and falls over) and stays lying clear of the others.
/// (The junkyard snake's way, for any body.)
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, facetShade;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../junk_snake/bits.dart';
import '../junk_snake/rig.dart' show SnakeFrame, quatTurn, snakeBetween;
import '../model.dart';

/// Where every body joint is: its place and its turn.
typedef JunkFrame = SnakeFrame;

/// A move: where every body joint is at any time from 0 to [duration]
/// seconds. One that [falls] lets every piece go.
class JunkMove {
  const JunkMove(
    this.id,
    this.label,
    this.duration,
    this.frame, {
    this.loop = true,
    this.group = 'battle',
    this.events = const [],
    this.rootSpeed,
    this.falls = false,
  });
  final String id, label;
  final double duration;
  final bool loop, falls;

  /// 'field' (moving about) or 'battle'.
  final String group;

  /// Cues for a game: (time, what, where: an attach point).
  final List<(double, String, String)> events;

  /// Metres a second a game moves it forward while this plays.
  final double? rootSpeed;
  final JunkFrame Function(double t) frame;
}

/// [g] stretched by [by] along its own x, y and z.
JunkGeo junkStretch(JunkGeo g, Vector3 by) {
  final o = JunkGeo()
    ..uv.addAll(g.uv)
    ..idx.addAll(g.idx);
  for (var i = 0; i + 2 < g.p.length; i += 3) {
    o.p.addAll([g.p[i] * by.x, g.p[i + 1] * by.y, g.p[i + 2] * by.z]);
    final n = Vector3(g.n[i] / by.x, g.n[i + 1] / by.y, g.n[i + 2] / by.z)
      ..normalize();
    o.n.addAll([n.x, n.y, n.z]);
  }
  return o;
}

/// [g] and its own mirror image under it (across y, or z), so a thin
/// panel is painted on both sides.
JunkGeo junkBothSides(JunkGeo g, {required bool acrossY}) {
  final o = JunkGeo();
  junkAdd(o, g);
  final m = JunkGeo()..uv.addAll(g.uv);
  for (var i = 0; i + 2 < g.p.length; i += 3) {
    final y = acrossY ? -1.0 : 1.0;
    m.p.addAll([g.p[i], g.p[i + 1] * y, g.p[i + 2] * -y]);
    m.n.addAll([g.n[i], g.n[i + 1] * y, g.n[i + 2] * -y]);
  }
  for (var i = 0; i + 2 < g.idx.length; i += 3) {
    m.idx.addAll([g.idx[i], g.idx[i + 2], g.idx[i + 1]]);
  }
  junkAdd(o, m);
  return o;
}

/// One thing on it: [geo] (and [glass]) placed by [at] in the space of
/// body joint [joint], on a joint of its own. A [round] one (a tyre, a
/// wheel) rolls: its axle is its own x (or z: [axleZ]).
class JunkItem {
  JunkItem(
    this.name,
    this.joint,
    this.geo,
    this.at, {
    this.glass,
    this.extra,
    this.round = 0,
    this.axleZ = false,
    this.quiet = false,
  });
  final String name, joint;
  final JunkGeo geo;
  final JunkGeo? glass;

  /// Lit all over (a lamp).
  final JunkGeo? extra;
  final JunkAt at;

  /// Its radius if it rolls (in the monster's metres), else 0.
  final double round;
  final bool axleZ;

  /// Drops straight down as it lets go (nothing over it to clear).
  final bool quiet;
}

JunkAt junkIn(double x, double y, double z) =>
    JunkAt(vec(x, y, z), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1));

/// A shape made round the x axis stood on end along z.
JunkAt junkAlong(double z) =>
    JunkAt(vec(0, 0, z), vec(0, 0, 1), vec(0, 1, 0), vec(-1, 0, 0));

/// A flat round disc facing +z at the origin, [r] wide and [h] deep.
JunkGeo junkDisc(double r, double h, JunkSw sw, {double inner = 0.6}) {
  final g = JunkGeo(), at = junkSw(sw);
  const k = 10;
  final mid = vec(0, 0, 0);
  Vector3 p(double rr, double z, int i) {
    final a = i * math.pi * 2 / k;
    return vec(math.cos(a) * rr, math.sin(a) * rr, z);
  }

  for (var i = 0; i < k; i++) {
    g.face([p(r, -h, i), p(r, -h, i + 1), p(r, 0, i + 1), p(r, 0, i)], mid, at);
    g.face(
      [p(r, 0, i), p(r, 0, i + 1), p(r * inner, h, i + 1), p(r * inner, h, i)],
      mid,
      at,
    );
  }
  g.face([for (var i = 0; i < k; i++) p(r * inner, h, i)], mid, at);
  g.face([for (var i = 0; i < k; i++) p(r, -h, i)], mid, at);
  return g;
}

void junkAdd(JunkGeo to, JunkGeo g) {
  final first = to.p.length ~/ 3;
  to.p.addAll(g.p);
  to.n.addAll(g.n);
  to.uv.addAll(g.uv);
  to.idx.addAll([for (final i in g.idx) i + first]);
}

/// A tapering spike through [pts] from [r0] thick to a point.
JunkGeo junkSpike(List<Vector3> pts, double r0, JunkSw sw) {
  final g = junkLoft([
    for (final (i, p) in pts.indexed)
      (
        p,
        r0 * (1 - 0.88 * i / (pts.length - 1)),
        r0 * (1 - 0.88 * i / (pts.length - 1)),
      ),
  ]);
  final (u, v) = junkSw(sw);
  for (var i = 0; i + 1 < g.uv.length; i += 2) {
    g.uv[i] = u;
    g.uv[i + 1] = v;
  }
  return g;
}

double junkHash(int a, int b) {
  final v = math.sin(a * 127.1 + b * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}

/// The turn from direction [a] to direction [b], the short way.
Quaternion _arc(Vector3 a, Vector3 b) {
  final d = a.dot(b);
  if (d > 0.9999) return Quaternion.identity();
  if (d < -0.9999) {
    final side = squareTo(
      a.x.abs() < 0.9 ? Vector3(1, 0, 0) : Vector3(0, 0, 1),
      a,
    );
    return Quaternion.axisAngle(side, math.pi);
  }
  return Quaternion.axisAngle(a.cross(b)..normalize(), math.acos(d));
}

/// A piece as its death needs it: the body joint it hangs from, where it
/// rests from there, its corners round its own middle (as it rests), the
/// way it is thinnest, and its radius if it rolls ([thin] its axle).
class JunkLoose {
  JunkLoose(
    this.name,
    this.joint,
    this.parent,
    this.rest,
    this.corners,
    this.thin,
    this.round,
    this.quiet,
  );
  final String name, joint, parent;
  final Vector3 rest;
  final List<Vector3> corners;
  final Vector3 thin;
  final double round;
  final bool quiet;
}

/// The model of [items] on [bodyJoints] (parents first) as they stand in
/// [bind]. [letGo] says when a falling move lets a piece go.
MonsterModel assembleJunk({
  required MonsterDesign design,
  required FacetLook look,
  required JunkBin bin,
  required int lamp,
  required List<JunkItem> items,
  required List<(String, String?)> bodyJoints,
  required JunkFrame bind,
  required List<JunkMove> moves,
  required double Function(JunkLoose l, int k) letGo,
  required List<(String, String, Vector3)> attachAt,
  required Map<String, Object?> facts,
}) {
  // The page: the three cars' pages and a corner of swatches.
  final cp = bin.carPage, size = cp * 2;
  final page = Uint32List(size * size);
  for (var q = 0; q < 3; q++) {
    final src = bin.cars[q].page!;
    final ox = (q % 2) * cp, oy = (q ~/ 2) * cp;
    for (var y = 0; y < cp; y++) {
      page.setRange(
        (oy + y) * size + ox,
        (oy + y) * size + ox + cp,
        src,
        y * cp,
      );
    }
  }
  final cell = cp ~/ 4;

  for (final s in JunkSw.values) {
    final c = s == JunkSw.glow ? lamp : junkSwatches[s]!;
    final ox = cp + (s.index % 4) * cell, oy = cp + (s.index ~/ 4) * cell;
    for (var y = 0; y < cell; y++) {
      page.fillRange((oy + y) * size + ox, (oy + y) * size + ox + cell, c);
    }
  }

  final joints = <MonsterJoint>[
    for (final (j, up) in bodyJoints) MonsterJoint(j, up, bind.at[j]!),
  ];
  final pieces = <MonsterPiece>[];
  final loose = <JunkLoose>[];
  Mesh mesh(JunkGeo g, JunkAt at, Vector3 origin, {bool bright = false}) {
    final n = g.p.length ~/ 3;
    final pos = Float32List(n * 3), nor = Float32List(n * 3);
    final col = Uint32List(n);
    for (var i = 0; i < n; i++) {
      final p =
          at.point(vec(g.p[i * 3], g.p[i * 3 + 1], g.p[i * 3 + 2])) - origin;
      final nn = at.dir(vec(g.n[i * 3], g.n[i * 3 + 1], g.n[i * 3 + 2]))
        ..normalize();
      pos.setAll(i * 3, [p.x, p.y, p.z]);
      nor.setAll(i * 3, [nn.x, nn.y, nn.z]);
      final shade = bright
          ? 255
          : (facetShade(nn).clamp(0.0, 1.0) * 255).round();
      col[i] = 0xFF000000 | (shade << 16) | (shade << 8) | shade;
    }
    return Mesh(
      positions: pos,
      normals: nor,
      uvs: Float32List.fromList(g.uv),
      indices: Uint32List.fromList(g.idx),
      colors: col,
    );
  }

  for (final it in items) {
    final q = bind.turn[it.joint]!;
    final base = JunkAt(
      bind.at[it.joint]!,
      quatTurn(q, vec(1, 0, 0)),
      quatTurn(q, vec(0, 1, 0)),
      quatTurn(q, vec(0, 0, 1)),
    );
    final at = base.then(it.at);
    final (lo, hi) = it.geo.box;
    final origin = it.round > 0 ? at.pos : at.point((lo + hi) / 2.0);
    final joint = 'p_${it.name}';
    joints.add(MonsterJoint(joint, it.joint, origin));
    final ext = hi - lo;
    final thin = it.round > 0
        ? (it.axleZ ? at.ez : at.ex)
        : ext.x <= ext.y && ext.x <= ext.z
        ? at.ex
        : ext.y <= ext.z
        ? at.ey
        : at.ez;
    // (Every corner it really has: a round one never digs in as it
    // rolls, a plate lies on its own edges.)
    final seen = <String>{};
    final corners = <Vector3>[];
    for (var i = 0; i + 2 < it.geo.p.length; i += 3) {
      final c =
          at.point(vec(it.geo.p[i], it.geo.p[i + 1], it.geo.p[i + 2])) - origin;
      final key =
          '${(c.x * 50).round()},${(c.y * 50).round()},${(c.z * 50).round()}';
      if (seen.add(key)) corners.add(c);
    }
    loose.add(
      JunkLoose(
        it.name,
        joint,
        it.joint,
        origin,
        corners,
        thin,
        it.round,
        it.quiet,
      ),
    );
    pieces.add(MonsterPiece(it.name, joint, mesh(it.geo, at, origin)));
    if (it.extra case final g?) {
      pieces.add(
        MonsterPiece(
          '${it.name}_lit',
          joint,
          mesh(g, at, origin, bright: true),
        ),
      );
    }
    if (it.glass case final g?) {
      pieces.add(
        MonsterPiece(
          '${it.name}_glass',
          joint,
          mesh(g, at, origin),
          clear: true,
        ),
      );
    }
  }

  final clips = <MonsterClip>[
    for (final mv in moves) _bake(bodyJoints, bind, mv, loose, letGo),
  ];

  final attach = <MonsterAttach>[
    for (final (id, joint, at) in attachAt)
      MonsterAttach(id, joint, quatTurn(bind.turn[joint]!, at)),
  ];
  final model = MonsterModel(
    design: design,
    look: look,
    joints: joints,
    pieces: pieces,
    page: page,
    pageSize: size,
    clips: clips,
    attach: attach,
    facts: {},
  );
  final (lo, hi) = model.bounds;
  model.facts.addAll({
    ...facts,
    'height': hi.y,
    'width': hi.x - lo.x,
    'length': hi.z - lo.z,
    // (What its death lets go: a game can also drop them one by one.)
    'loosePieces': [for (final l in loose) l.joint],
    // (Those that roll when they are let go.)
    'rollingPieces': [
      for (final l in loose)
        if (l.round > 0) l.joint,
    ],
  });
  return model;
}

/// One piece's fall, worked out key by key: its middle and its turn.
typedef _Path = List<(Vector3, Quaternion)>;

double _under(JunkLoose l, Quaternion q) {
  var y = double.infinity;
  for (final c in l.corners) {
    y = math.min(y, quatTurn(q, c).y);
  }
  return y;
}

double _soft(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// How every piece falls: dropped, thrown a little, bounced, and laid on
/// the ground clear of the others; a round one lands on its tread, rolls
/// off to one side, slows, and falls over.
Map<JunkLoose, _Path> _fall(
  JunkMove mv,
  JunkFrame bind,
  List<JunkLoose> loose,
  double Function(JunkLoose l, int k) letGo,
) {
  final n = (mv.duration * monsterClipFps).ceil();
  final go = <double>[], from = <(Vector3, Quaternion)>[], to = <Vector3>[];
  final wide = <double>[];
  for (final (k, l) in loose.indexed) {
    final t = letGo(l, k);
    go.add(t);
    final f = mv.frame(t);
    final (p, q) = _held(bind, l, f, lift: true);
    from.add((p, q));
    final a = junkHash(k, 3) * math.pi * 2;
    final far = l.round > 0
        ? 2.6 + 4.4 * junkHash(k, 5)
        : 0.5 + 1.3 * junkHash(k, 5);
    Vector3 out;
    if (l.round > 0) {
      // (Across its axle, to alternate sides.)
      final ax = quatTurn(q, l.thin);
      out = vec(ax.z, 0, -ax.x);
      if (out.length < 0.25) out = vec(math.cos(a), 0, math.sin(a));
      out.normalize();
      if (k.isOdd) out = -out;
    } else {
      out = vec(math.cos(a), 0, math.sin(a));
    }
    to.add(vec(p.x, 0, p.z) + out * far);
    var w = 0.0;
    for (final c in l.corners) {
      w = math.max(w, c.length);
    }
    wide.add(w * (l.round > 0 ? 0.98 : 0.62));
  }
  // (Pushed apart until none lies in another.)
  for (var r = 0; r < 220; r++) {
    for (var a = 0; a < to.length; a++) {
      for (var b = a + 1; b < to.length; b++) {
        final d = to[b] - to[a];
        final need = wide[a] + wide[b], len = d.length;
        if (len >= need) continue;
        final way = len > 1e-4 ? d / len : vec(1, 0, 0);
        final by = way * ((need - len) * 0.25);
        to[a] = to[a] - by;
        to[b] = to[b] + by;
      }
    }
  }

  final out = <JunkLoose, _Path>{};
  for (final (k, l) in loose.indexed) {
    final (p0, q0) = from[k];
    final path = <(Vector3, Quaternion)>[];
    final end = to[k];
    final trip = vec(end.x - p0.x, 0, end.z - p0.z), dist = trip.length;
    final dir = dist > 1e-4 ? trip / dist : vec(1, 0, 0);
    const g = 11.0;
    if (l.round > 0) {
      // Stood up on its tread, its axle across the way it goes.
      final axle0 = quatTurn(q0, l.thin);
      var axle1 = vec(dir.z, 0, -dir.x);
      if (axle1.dot(axle0) < 0) axle1 = -axle1;
      final up = _arc(axle0, axle1) * q0;
      final r = l.round;
      final drop = math.max(0.0, p0.y - r);
      final air = math.max(0.22, math.sqrt(2 * drop / g));
      final roll = 0.9 + 0.28 * dist, over = 0.55;
      // (Rolling forward over the ground turns it about the axle.)
      final spin = vec(0, 1, 0).cross(dir);
      final flatAxle = junkHash(k, 7) < 0.5 ? 1.0 : -1.0;
      for (var i = 0; i <= n; i++) {
        final t = i / monsterClipFps - go[k];
        final gone = air + roll;
        // (Fast at first, then slowing to a stop.)
        final u = (t / gone).clamp(0.0, 1.0);
        final along = dist * (1 - (1 - u) * (1 - u));
        final stand = _soft(t / air);
        var q =
            Quaternion.axisAngle(spin, along / r) * snakeBetween(q0, up, stand);
        // A wobble as it slows, then over on its side.
        final tip = ((t - gone + 0.1) / over).clamp(0.0, 1.0);
        final wob =
            0.12 * math.sin(t * 11) * _soft((u - 0.55) / 0.35) * (1 - tip);
        q =
            Quaternion.axisAngle(
              dir,
              flatAxle * (math.pi / 2 * tip * tip) + wob,
            ) *
            q;
        // (A last small rock as it lands on its side.)
        final since = t - gone + 0.1 - over;
        if (since > 0 && since < 0.35) {
          q =
              Quaternion.axisAngle(
                dir,
                -flatAxle * 0.13 * math.sin(math.pi * since / 0.35),
              ) *
              q;
        }
        q.normalize();
        final low = 0.02 - _under(l, q);
        var y = low;
        if (t < air) y = math.max(low, p0.y - g / 2 * t * t);
        final b = t - air;
        if (drop > 0.4 && b > 0 && b < 0.34) {
          y = low + 4 * 0.16 * math.min(drop, 2) * (b / 0.34) * (1 - b / 0.34);
        }
        final at = vec(p0.x + dir.x * along, y, p0.z + dir.z * along);
        path.add((at, q));
      }
    } else {
      final thin = quatTurn(q0, l.thin);
      final flat = _arc(thin, vec(0, thin.y >= 0 ? 1 : -1, 0)) * q0;
      final q1 =
          Quaternion.axisAngle(vec(0, 1, 0), (junkHash(k, 6) - 0.5) * 2) * flat
            ..normalize();
      final low1 = 0.02 - _under(l, q1);
      final pop = l.quiet ? 0.0 : 1.2 + 1.6 * junkHash(k, 8);
      final drop = math.max(0.0, p0.y - low1);
      final air = (pop + math.sqrt(pop * pop + 2 * g * drop)) / g;
      final hop = 0.3, turnBy = vec(-dir.z, 0, dir.x);
      for (var i = 0; i <= n; i++) {
        final t = i / monsterClipFps - go[k];
        final u = (t / (air + hop + 0.25)).clamp(0.0, 1.0);
        final along = dist * (1 - (1 - u) * (1 - u));
        var q = snakeBetween(q0, q1, _soft(t / air));
        var y = p0.y + pop * t - g / 2 * t * t;
        final b = t - air;
        if (b > 0) {
          final s = (b / hop).clamp(0.0, 1.0);
          q = Quaternion.axisAngle(turnBy, 0.22 * math.sin(math.pi * s)) * q;
          y = 0.3 * 4 * s * (1 - s) * math.min(1, drop / 2);
        }
        q.normalize();
        final low = 0.02 - _under(l, q);
        y = b > 0 ? low + y : math.max(low, y);
        path.add((vec(p0.x + dir.x * along, y, p0.z + dir.z * along), q));
      }
    }
    out[l] = path;
  }
  return out;
}

/// Where piece [l] is held in frame [f], and turned how (from its rest);
/// [lift]: up on the ground if that is under it.
(Vector3, Quaternion) _held(
  JunkFrame bind,
  JunkLoose l,
  JunkFrame f, {
  bool lift = false,
}) {
  final q = (f.turn[l.parent]! * bind.turn[l.parent]!.conjugated())
    ..normalize();
  final at = f.at[l.parent]! + quatTurn(q, l.rest - bind.at[l.parent]!);
  if (lift) {
    final low = at.y + _under(l, q);
    if (low < 0.02) at.y += 0.02 - low;
  }
  return (at, q);
}

MonsterClip _bake(
  List<(String, String?)> bodyJoints,
  JunkFrame bind,
  JunkMove mv,
  List<JunkLoose> loose,
  double Function(JunkLoose l, int k) letGo,
) {
  final n = (mv.duration * monsterClipFps).round();
  final times = Float32List(n + 1);
  final rot = <String, Float32List>{}, places = <String, Float32List>{};
  final place = Float32List((n + 1) * 3);
  final prev = <String, Quaternion>{};
  void key(String j, int i, Vector3 p, Quaternion q) {
    final was = prev[j];
    if (was != null &&
        was.x * q.x + was.y * q.y + was.z * q.z + was.w * q.w < 0) {
      q = Quaternion(-q.x, -q.y, -q.z, -q.w);
    }
    prev[j] = q;
    (rot[j] ??= Float32List((n + 1) * 4)).setAll(i * 4, [q.x, q.y, q.z, q.w]);
    (places[j] ??= Float32List((n + 1) * 3)).setAll(i * 3, [p.x, p.y, p.z]);
  }

  final falling = mv.falls ? _fall(mv, bind, loose, letGo) : null;
  for (var i = 0; i <= n; i++) {
    final t = mv.duration * i / n;
    times[i] = t;
    // (A loop's last key is its first.)
    final f = mv.frame(mv.loop && i == n ? 0 : t);
    place.setAll(i * 3, [0, 0, 0]);
    // Each joint's turn from how it rests.
    final turn = {
      for (final (j, _) in bodyJoints)
        j: (f.turn[j]! * bind.turn[j]!.conjugated())..normalize(),
    };
    for (final (j, up) in bodyJoints) {
      if (up == null) {
        (rot[j] ??= Float32List((n + 1) * 4)).setAll(i * 4, [0, 0, 0, 1]);
        continue;
      }
      final inv = turn[up]!.conjugated();
      key(
        j,
        i,
        quatTurn(inv, f.at[j]! - f.at[up]!),
        (inv * turn[j]!)..normalize(),
      );
    }
    if (falling == null) continue;
    for (final (k, l) in loose.indexed) {
      final (at, q) = t <= letGo(l, k)
          ? _held(bind, l, f, lift: true)
          : falling[l]![i];
      final inv = turn[l.parent]!.conjugated();
      key(
        l.joint,
        i,
        quatTurn(inv, at - f.at[l.parent]!),
        (inv * q)..normalize(),
      );
    }
  }
  return MonsterClip(
    id: mv.id,
    label: mv.label,
    duration: mv.duration,
    loop: mv.loop,
    group: mv.group,
    times: times,
    rotations: rot,
    rootPlace: place,
    events: mv.events,
    rootSpeed: mv.rootSpeed,
    places: places,
  );
}
