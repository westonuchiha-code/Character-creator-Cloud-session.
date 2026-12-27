/// Builds the junkyard snake: a row of tyres on a jointed shaft that
/// thins to car wheels and a rattle of hub caps, bonnets for the scales
/// down its back, doors for its hood, a bonnet and bumpers for its head,
/// headlamps for eyes. Every piece is a piece of its own on a joint of
/// its own, so its death lets each one go: they drop, the tyres and
/// wheels roll away and fall over, and all of it stays lying there.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart' show FacetLook, facetShade;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import '../model.dart';
import 'bits.dart';
import 'moves.dart';
import 'rig.dart';

const junkSnakePaint = 0xFF19B5A5;
const junkSnakePaint2 = 0xFFFF6B4A;
const junkSnakePaint3 = 0xFFF6E3B4;

/// What each of its slots starts as.
const junkSnakeSlotStarts = <String, String>{
  'wear': 'scratched',
  'hood': 'doors',
  'tail': 'rattle',
};

/// One thing on it: [geo] (and [glass]) placed by [at] in the space of
/// body joint [joint], on a joint of its own. A [round] one (a tyre, a
/// wheel) rolls: its axle is its own x (or z: [axleZ]).
class _Item {
  _Item(
    this.name,
    this.joint,
    this.geo,
    this.at, {
    this.glass,
    this.extra,
    this.round = 0,
    this.axleZ = false,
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
}

JunkAt _in(double x, double y, double z) =>
    JunkAt(vec(x, y, z), Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1));

/// A shape made round the x axis stood on end along z.
JunkAt _along(double z) =>
    JunkAt(vec(0, 0, z), vec(0, 0, 1), vec(0, 1, 0), vec(-1, 0, 0));

/// A flat round disc facing +z at the origin, [r] wide and [h] deep.
JunkGeo _disc(double r, double h, JunkSw sw, {double inner = 0.6}) {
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

void _add(JunkGeo to, JunkGeo g) {
  final first = to.p.length ~/ 3;
  to.p.addAll(g.p);
  to.n.addAll(g.n);
  to.uv.addAll(g.uv);
  to.idx.addAll([for (final i in g.idx) i + first]);
}

/// A tapering spike through [pts] from [r0] thick to a point.
JunkGeo _spike(List<Vector3> pts, double r0, JunkSw sw) {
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

/// Everything it is made of, each in the space of the joint it is on.
List<_Item> _layout(JunkBin bin, String Function(String slot) opt) {
  final out = <_Item>[];
  void part(
    String name,
    String joint,
    String kind,
    int paint,
    JunkAt at, {
    double round = 0,
  }) {
    final (solid, glass) = bin.part(kind, paint);
    out.add(
      _Item(
        name,
        joint,
        solid,
        at,
        glass: glass.isEmpty ? null : glass,
        round: round,
        axleZ: kind == 'wheel',
      ),
    );
  }

  void made(String name, String joint, JunkGeo g, JunkAt at, {JunkGeo? lit}) =>
      out.add(_Item(name, joint, g, at, extra: lit));

  final n = snakeSegments.length;
  for (final (i, s) in snakeSegments.indexed) {
    final joint = 'seg_$i', r = snakeRadius(s);
    final gap = i + 1 < n ? snakeSegments[i + 1] - s : 0.46;
    if (r > 0.42) {
      // A tyre, a length of shaft through to the next one, and a bonnet
      // over its back like a scale, the back edge lifted over the next.
      out.add(
        _Item('tyre_$i', joint, junkTyre(r, r * 0.52), _along(0), round: r),
      );
      made(
        'shaft_$i',
        joint,
        junkBar(vec(0, 0, 0.1), vec(0, 0, -gap - 0.05), r * 0.5, JunkSw.frame),
        _in(0, 0, 0),
      );
      final band = i % 4;
      part(
        'scale_$i',
        joint,
        'bonnet',
        band == 3 ? 1 : (band == 1 ? 2 : 0),
        topY(
          vec(0, r + 0.1, -0.05 * r),
          vec(0, 1, -0.1),
          vec(0, 0.1, 1),
          r * 1.62,
        ),
      );
      // Up the front of the neck: bonnets for its pale belly scales.
      if (s < snakeNeck * 0.7) {
        part(
          'belly_$i',
          joint,
          'bonnet',
          2,
          topY(
            vec(0, -r - 0.06, 0),
            vec(0, -1, 0.14),
            vec(0, -0.14, -1),
            r * 1.3,
          ),
        );
      }
      // Every other one: a wing down each flank, over the tyre's shoulder.
      if (i.isOdd && i > snakeHoodSegment + 2) {
        for (final sx in [1.0, -1.0]) {
          part(
            'flank_${i}_${sx > 0 ? 'L' : 'R'}',
            joint,
            sx > 0 ? 'wingL' : 'wing',
            band == 3 ? 0 : 1,
            facingZ(
              vec(sx * (r + 0.06), r * 0.3, 0),
              vec(-1, sx * -0.35, 0),
              vec(0, 1, 0),
              r * 1.45,
            ),
          );
        }
      }
    } else if (i < n - 6) {
      // Then whole car wheels, a bumper bent over each.
      part(
        'wheel_$i',
        joint,
        'wheel',
        0,
        JunkAt(
          vec(0, 0, 0),
          vec(1, 0, 0),
          vec(0, 1, 0),
          vec(0, 0, 1),
          r / 0.266,
        ),
        round: r,
      );
      made(
        'shaft_$i',
        joint,
        junkBar(vec(0, 0, 0.1), vec(0, 0, -gap - 0.05), r * 0.42, JunkSw.steel),
        _in(0, 0, 0),
      );
      part(
        'scale_$i',
        joint,
        'bonnet',
        i.isEven ? 0 : 1,
        topY(vec(0, r + 0.06, 0), vec(0, 1, -0.1), vec(0, 0.1, 1), r * 1.6),
      );
    } else {
      // The rattle: hub caps on a rod, smaller and smaller.
      if (opt('tail') == 'rattle') {
        made('cap_$i', joint, _disc(r, 0.12, JunkSw.chrome), _in(0, 0, 0));
      }
      made(
        'shaft_$i',
        joint,
        i == n - 1
            ? _spike(
                [vec(0, 0, 0.1), vec(0, 0.1, -0.7), vec(0, 0.35, -1.5)],
                0.09,
                JunkSw.steel,
              )
            : junkBar(vec(0, 0, 0.1), vec(0, 0, -gap), 0.09, JunkSw.steel),
        _in(0, 0, 0),
      );
    }
  }

  // The hood: car doors, their outsides to the front and their windows
  // outward, over a pair of wings.
  for (final sx in [1.0, -1.0]) {
    final side = sx > 0 ? 'L' : 'R', joint = 'hood_$side';
    if (opt('hood') == 'none') continue;
    for (final (k, (z, x, s, tip)) in [
      (0.72, 0.62, 1.25, 0.32),
      (-0.45, 0.78, 1.45, 0.0),
      (-1.7, 0.5, 1.15, -0.4),
    ].indexed) {
      part(
        'hood_${k}_$side',
        joint,
        opt('hood') == 'bonnets' ? 'bonnet' : 'door',
        k == 1 ? 1 : 0,
        opt('hood') == 'bonnets'
            ? topY(
                vec(sx * (x + 0.02), -0.12 - 0.08 * k, z),
                vec(sx * 0.2, -1, 0),
                vec(sx, 0, tip),
                s * 1.1,
              )
            : facingZ(
                vec(sx * (x + 0.02), -0.12 - 0.08 * k, z),
                vec(sx * 0.2, -1, 0),
                vec(sx, 0, tip),
                s,
              ),
      );
    }
  }

  // The head. The skull and the inside of the jaw are dark frame.
  made(
    'skull',
    'head',
    junkLoft([
      (vec(0, 0.05, -0.35), 0.5, 0.42),
      (vec(0, 0.14, 0.7), 0.82, 0.46),
      (vec(0, 0.08, 1.7), 0.72, 0.32),
      (vec(0, 0.02, 2.35), 0.5, 0.22),
    ]),
    _in(0, 0, 0),
  );
  part(
    'crown',
    'head',
    'bonnet',
    0,
    topY(vec(0, 0.65, 0.66), vec(0, 1, -0.2), vec(0, 0.2, 1), 1.72),
  );
  part(
    'snout',
    'head',
    'bonnet',
    0,
    topY(vec(0, 0.43, 1.72), vec(0, 1, 0.08), vec(0, -0.08, 1), 1.18),
  );
  part(
    'lip',
    'head',
    'bumper',
    1,
    facingX(vec(0, 0.08, 2.2), vec(0, 0, 1), vec(0, 1, 0), 1.12),
  );
  for (final sx in [1.0, -1.0]) {
    final side = sx > 0 ? 'L' : 'R';
    part(
      'cheek_$side',
      'head',
      'quarter',
      1,
      facingZ(vec(sx * 0.84, -0.02, 0.62), vec(sx, 0, 0.1), vec(0, 1, 0), 1.2),
    );
    // A round headlamp, its bulb lit, a wiper blade for the slit.
    final lamp = _disc(0.34, 0.12, JunkSw.chrome, inner: 0.86);
    final slit = junkBar(
      vec(0, -0.23, 0.17),
      vec(0, 0.23, 0.17),
      0.045,
      JunkSw.rubber,
    );
    _add(lamp, slit);
    final bulb = _disc(0.27, 0.14, JunkSw.glow, inner: 0.8);
    made(
      'eye_$side',
      'head',
      lamp,
      facingFront(
        vec(sx * 0.8, 0.36, 1.42),
        vec(sx * 0.8, 0, 0.62),
        vec(0, 1, 0),
      ),
      lit: bulb,
    );
    // Fangs: bent exhaust tips.
    made(
      'fang_$side',
      'head',
      _spike(
        [vec(0, 0.1, 0), vec(0, -0.35, 0.06), vec(0, -0.8, -0.12)],
        0.11,
        JunkSw.chrome,
      ),
      _in(sx * 0.42, -0.08, 2.05),
    );
    // The lower jaw's sides.
    part(
      'jaw_side_$side',
      'jaw',
      side == 'L' ? 'wingL' : 'wing',
      0,
      facingZ(vec(sx * 0.6, -0.16, 0.85), vec(-1, 0, 0), vec(0, 1, 0), 1.15),
    );
  }
  made(
    'jaw_bone',
    'jaw',
    junkLoft([
      (vec(0, -0.16, -0.2), 0.42, 0.14),
      (vec(0, -0.2, 0.9), 0.6, 0.12),
      (vec(0, -0.16, 1.85), 0.42, 0.1),
    ]),
    _in(0, 0, 0),
  );
  part(
    'jaw_lip',
    'jaw',
    'bumperR',
    2,
    facingX(vec(0, -0.14, 1.86), vec(0, 0, 1), vec(0, 1, 0), 0.92),
  );
  // Its tongue: a red battery lead, forked.
  final tongue = junkBar(
    vec(0, 0.02, 0.5),
    vec(0, 0.04, 2.3),
    0.055,
    JunkSw.red,
  );
  for (final x in [-0.22, 0.22]) {
    _add(
      tongue,
      junkBar(vec(0, 0.04, 2.25), vec(x, 0.12, 2.75), 0.045, JunkSw.red),
    );
  }
  made('tongue', 'jaw', tongue, _in(0, 0, 0));
  return out;
}

double _hash(int a, int b) {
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
class _Loose {
  _Loose(
    this.name,
    this.joint,
    this.parent,
    this.rest,
    this.corners,
    this.thin,
    this.round,
  );
  final String name, joint, parent;
  final Vector3 rest;
  final List<Vector3> corners;
  final Vector3 thin;
  final double round;
}

/// [d] as plain data (pure: run it with `runInBackground`). [moves]
/// false leaves its clips out (a quick build for a thumbnail).
MonsterModel buildJunkSnakeModel(
  MonsterDesign d, [
  FacetLook look = FacetLook.ps1,
  bool moves = true,
]) {
  int colour(String id, int start) => 0xFF000000 | (d.colors[id] ?? start);
  String opt(String slot) =>
      d.parts[slot] ?? junkSnakeSlotStarts[slot] ?? (throw ArgumentError(slot));
  final bin = JunkBin([
    colour('paint', junkSnakePaint),
    colour('paint2', junkSnakePaint2),
    colour('paint3', junkSnakePaint3),
  ], opt('wear'));
  final items = _layout(bin, opt);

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
  final lamp = colour('lamps', junkSwatches[JunkSw.glow]!);
  for (final s in JunkSw.values) {
    final c = s == JunkSw.glow ? lamp : junkSwatches[s]!;
    final ox = cp + (s.index % 4) * cell, oy = cp + (s.index ~/ 4) * cell;
    for (var y = 0; y < cell; y++) {
      page.fillRange((oy + y) * size + ox, (oy + y) * size + ox + cell, c);
    }
  }

  // It rests as it first stands in its battle idle.
  final bind = snakeFrame(junkSnakeMove('battleIdle')!.pose(0));
  final joints = <MonsterJoint>[
    for (final (j, up) in junkSnakeJoints) MonsterJoint(j, up, bind.at[j]!),
  ];
  final pieces = <MonsterPiece>[];
  final loose = <_Loose>[];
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
      _Loose(it.name, joint, it.joint, origin, corners, thin, it.round),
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
    if (moves)
      for (final mv in junkSnakeMoves) _bake(bind, mv, loose),
  ];

  MonsterAttach on(String id, String joint, double x, double y, double z) =>
      MonsterAttach(id, joint, quatTurn(bind.turn[joint]!, vec(x, y, z)));
  final mid = snakeSegments.indexWhere((s) => s > snakeNeck + 2);
  final last = snakeSegments.length - 1;
  final attach = <MonsterAttach>[
    on('core', 'seg_5', 0, 0, 0),
    on('chest', 'seg_3', 0, -0.9, 0),
    on('back', 'seg_$mid', 0, 1.2, 0),
    on('head', 'head', 0, 0.2, 1),
    on('head_top', 'head', 0, 1.0, 0.8),
    on('mouth', 'head', 0, -0.2, 2.4),
    on('castPoint', 'head', 0, -0.2, 3.0),
    on('tail', 'seg_$last', 0, 0, 0),
    MonsterAttach('feet', 'root', Vector3.zero()),
  ];

  final model = MonsterModel(
    design: d,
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
    'rig': 'junkSnake',
    'boss': true,
    'height': hi.y,
    'width': hi.x - lo.x,
    'length': hi.z - lo.z,
    'sizeClass': 'huge',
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

/// Whether [mv] lets every piece go.
bool _falls(SnakeMove mv) => mv.id == 'ko';

/// One piece's fall, worked out key by key: its middle and its turn.
typedef _Path = List<(Vector3, Quaternion)>;

double _under(_Loose l, Quaternion q) {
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

/// When piece [l] lets go: the hood and the fangs first, then the neck
/// and the body one after the other down to the tail; the head as it hits
/// the ground.
double _letGo(_Loose l, int k) {
  final j = l.parent, h = _hash(k, 1);
  if (j.startsWith('hood')) return 0.62 + 0.3 * h;
  if (l.name.startsWith('fang')) return 0.7 + 0.15 * h;
  // (The head thumps down whole, and bursts.)
  if (j == 'head' || j == 'jaw') return 1.5 + 0.12 * h;
  final i = int.parse(j.substring(4)) / (snakeSegments.length - 1);
  final by = 0.95 + 1.75 * i;
  // (The scale slides off, then the tyre rolls out, then the shaft.)
  return l.name.startsWith('scale')
      ? by + 0.1 * h
      : l.name.startsWith('shaft')
      ? by + 0.3 + 0.1 * h
      : by + 0.16 + 0.12 * h;
}

/// How every piece falls: dropped, thrown a little, bounced, and laid on
/// the ground clear of the others; a round one lands on its tread, rolls
/// off to one side, slows, and falls over.
Map<_Loose, _Path> _fall(SnakeMove mv, SnakeFrame bind, List<_Loose> loose) {
  final n = (mv.duration * monsterClipFps).ceil();
  final go = <double>[], from = <(Vector3, Quaternion)>[], to = <Vector3>[];
  final wide = <double>[];
  for (final (k, l) in loose.indexed) {
    final t = _letGo(l, k);
    go.add(t);
    final f = snakeFrame(mv.pose(t));
    final (p, q) = _held(bind, l, f, lift: true);
    from.add((p, q));
    final a = _hash(k, 3) * math.pi * 2;
    final far = l.round > 0 ? 2.6 + 4.4 * _hash(k, 5) : 0.5 + 1.3 * _hash(k, 5);
    Vector3 out;
    if (l.round > 0) {
      // (Across its axle, to alternate sides.)
      final ax = quatTurn(q, l.thin);
      out = vec(ax.z, 0, -ax.x);
      if (out.length < 0.25) out = vec(math.cos(a), 0, math.sin(a));
      out.normalize();
      if (int.parse(l.parent.substring(4)).isOdd) out = -out;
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

  final out = <_Loose, _Path>{};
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
      final flatAxle = _hash(k, 7) < 0.5 ? 1.0 : -1.0;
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
          Quaternion.axisAngle(vec(0, 1, 0), (_hash(k, 6) - 0.5) * 2) * flat
            ..normalize();
      final low1 = 0.02 - _under(l, q1);
      final pop = l.name.startsWith('fang') ? 0.0 : 1.2 + 1.6 * _hash(k, 8);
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
  SnakeFrame bind,
  _Loose l,
  SnakeFrame f, {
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

MonsterClip _bake(SnakeFrame bind, SnakeMove mv, List<_Loose> loose) {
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

  final falling = _falls(mv) ? _fall(mv, bind, loose) : null;
  for (var i = 0; i <= n; i++) {
    final t = mv.duration * i / n;
    times[i] = t;
    // (A loop's last key is its first.)
    final pose = mv.pose(mv.loop && i == n ? 0 : t);
    final f = snakeFrame(pose);
    place.setAll(i * 3, [pose.root.x, pose.root.y, pose.root.z]);
    // Each joint's turn from how it rests.
    final turn = {
      for (final (j, _) in junkSnakeJoints)
        j: (f.turn[j]! * bind.turn[j]!.conjugated())..normalize(),
    };
    for (final (j, up) in junkSnakeJoints) {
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
      final (at, q) = t <= _letGo(l, k)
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
