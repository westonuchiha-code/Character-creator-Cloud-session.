/// Dungeon workings ([dungeonWorkings]): the things a player uses or
/// avoids in a dungeon. Switches (a wall lever, a floor lever, a
/// pressure plate, a crystal switch), things to push (a stone block, a
/// crate), ways through (a portcullis, a barred cell door, a sliding
/// stone door, a floor hatch, a ladder, a moving platform, a cracked
/// wall), traps (spikes, a swinging blade, a dart slot, a flame jet, a
/// crumbling tile), and fixtures (a warp plate, a torch, a brazier, a
/// hanging cage, a winch and an altar).
///
/// Each is one shape in four finishes, one for each dungeon kind
/// ([workingLooks]: the cave's, the ruin's, the sewer's, the factory's),
/// as the looks of one object: look 0 the cave's, the swap the ruin's,
/// the more looks the sewer's and the factory's. An export carries all
/// four.
///
/// What moves is a part of its own on its pivot ([Movable]): its node
/// says how it turns or slides (`openAngle` and `axis`, or `slide`: the
/// whole travel) and, in `at`, where along that travel each of the
/// object's states is (0: as built, 1: the whole travel). A game drives
/// it: how fast, what it hurts and what it opens are the game's.
///
/// Blocky and chunky after ROOM_STYLE.md: boxes pushed into each other
/// where they meet (the builder cuts what is inside), turned boxes and
/// cylinders standing clear, nothing under the floor.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import 'catalogue.dart';
import 'platforms.dart' show PlatformBuild, PlatformMade;

/// The dungeon kind each look is for, in the looks' order.
const workingLooks = ['cave', 'ruin', 'sewer', 'factory'];

/// A finish: what its stone, metal, painted trim and wood are, and the
/// colour of what glows.
class _Pal {
  const _Pal({
    required this.stone,
    required this.stoneDk,
    required this.stoneLt,
    required this.stoneTex,
    required this.metal,
    required this.metalDk,
    required this.metalTex,
    required this.trim,
    required this.trimTex,
    required this.wood,
    required this.woodTex,
    required this.glow,
    required this.gem,
  });
  final int stone, stoneDk, stoneLt, metal, metalDk, trim, wood, glow, gem;
  final String stoneTex, metalTex, trimTex, woodTex;
}

const _flame = 0xFFFF8A1F, _flameHot = 0xFFFFE070, _hole = 0xFF16141C;

const _pals = [
  // Cave: purple-grey limestone, rusted iron, crystal.
  _Pal(
    stone: 0xFF8A7C8C,
    stoneDk: 0xFF5E5262,
    stoneLt: 0xFFB4A8B0,
    stoneTex: 'nt_rock',
    metal: 0xFF6A5A56,
    metalDk: 0xFF3A3238,
    metalTex: 'dg_rust',
    trim: 0xFF9A6CE8,
    trimTex: 'dg_chip',
    wood: 0xFF8A6442,
    woodTex: 'dg_wood',
    glow: 0xFF3CE8D8,
    gem: 0xFFD2B8FF,
  ),
  // Ruin: sandstone, old bronze, rose inlay.
  _Pal(
    stone: 0xFFB4A88E,
    stoneDk: 0xFF847862,
    stoneLt: 0xFFD8CCB0,
    stoneTex: 'nt_rock',
    metal: 0xFFC89A4A,
    metalDk: 0xFF7A5A2A,
    metalTex: 'ph_brass',
    trim: 0xFFC8605A,
    trimTex: 'dg_chip',
    wood: 0xFFA87848,
    woodTex: 'dg_wood',
    glow: 0xFFFFC84A,
    gem: 0xFF4AD8B0,
  ),
  // Sewer: stained concrete, green painted iron, copper.
  _Pal(
    stone: 0xFF8E9082,
    stoneDk: 0xFF5A5E52,
    stoneLt: 0xFFB8BCA8,
    stoneTex: 'dg_grime',
    metal: 0xFF4E7A5E,
    metalDk: 0xFF2E4A3A,
    metalTex: 'dg_paint',
    trim: 0xFFC8743A,
    trimTex: 'ph_brass',
    wood: 0xFF6E5A44,
    woodTex: 'dg_wood',
    glow: 0xFF7CFF5A,
    gem: 0xFFE8F05A,
  ),
  // Factory: dock concrete, scratched steel, hazard yellow.
  _Pal(
    stone: 0xFFA8A49A,
    stoneDk: 0xFF6E6C68,
    stoneLt: 0xFFD0CCC0,
    stoneTex: 'dg_concrete',
    metal: 0xFF8C929C,
    metalDk: 0xFF3A3E48,
    metalTex: 'dg_steel',
    trim: 0xFFE8B830,
    trimTex: 'dg_paint',
    wood: 0xFFC49A62,
    woodTex: 'dg_cardboard',
    glow: 0xFFFF4A3A,
    gem: 0xFFFF9A2A,
  ),
];

const _map = TexMap(1, 1);

/// How a box's faces are cut: a long broad one in four (long faces sort
/// badly beside small pieces), a small one or a thin bar not at all.
int _split(double w, double h, double d) {
  final m = [w, h, d]..sort();
  return m[2] > 0.7 && m[1] > 0.15 ? 2 : 1;
}

/// A tapered post of [sides] sides standing on y = 0: radius [r0] at its
/// foot, [r1] at its top [h] up (0: it comes to a point), turned [turn]
/// about y; flat sides, closed at both ends unless [foot] or [top] is
/// off (an end that sits on another piece). A negative [h] hangs it
/// down from y = 0.
Mesh _taper(
  double r0,
  double r1,
  double h, {
  int sides = 4,
  double turn = 0,
  bool foot = true,
  bool top = true,
}) {
  final pos = <double>[], nor = <double>[], uv = <double>[];
  final idx = <int>[];
  void tri(Vector3 a, Vector3 b0, Vector3 c0) {
    // (Hanging down, its faces are seen from the other side.)
    final b = h < 0 ? c0 : b0, c = h < 0 ? b0 : c0;
    final n = (b - a).cross(c - a)..normalize();
    final i = pos.length ~/ 3;
    for (final v in [a, b, c]) {
      pos.addAll([v.x, v.y, v.z]);
      nor.addAll([n.x, n.y, n.z]);
      uv.addAll([v.x + v.z + 0.5, v.y]);
    }
    idx.addAll([i, i + 1, i + 2]);
  }

  Vector3 at(int i, double r, double y) {
    final t = turn + i / sides * 2 * math.pi;
    return Vector3(math.cos(t) * r, y, math.sin(t) * r);
  }

  final lo = Vector3(0, 0, 0), hi = Vector3(0, h, 0);
  for (var i = 0; i < sides; i++) {
    final a = at(i, r0, 0), b = at(i + 1, r0, 0);
    final c = at(i, r1, h), d = at(i + 1, r1, h);
    // (Counter-clockwise from outside.)
    if (r1 > 0) {
      tri(a, d, b);
      tri(a, c, d);
      if (top) tri(c, hi, d);
    } else {
      tri(a, hi, b);
    }
    if (foot && r0 > 0) tri(a, b, lo);
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList(idx),
  );
}

/// A round step, twelve-sided, [h] high: its side at [r], its top in to
/// [inner] (0: whole; [r]: none), its underside in to [under] (none if
/// null).
Mesh _tier(double r, double inner, double h, [double? under]) {
  const sides = 12;
  final pos = <double>[], nor = <double>[], uv = <double>[];
  Vector3 at(int i, double r, double y) {
    final t = i / sides * 2 * math.pi;
    return Vector3(math.cos(t) * r, y, math.sin(t) * r);
  }

  void tri(Vector3 a, Vector3 b, Vector3 c) {
    final n = (b - a).cross(c - a)..normalize();
    for (final v in [a, b, c]) {
      pos.addAll([v.x, v.y, v.z]);
      nor.addAll([n.x, n.y, n.z]);
      uv.addAll(n.y > 0.5 ? [v.x + 0.5, v.z + 0.5] : [v.x + v.z + 0.5, v.y]);
    }
  }

  for (var i = 0; i < sides; i++) {
    final a = at(i, r, 0), b = at(i + 1, r, 0);
    final c = at(i, r, h), d = at(i + 1, r, h);
    // (Counter-clockwise from outside.)
    tri(a, d, b);
    tri(a, c, d);
    if (under != null) {
      final u = at(i, under, 0), v = at(i + 1, under, 0);
      tri(a, b, v);
      if (under > 0) tri(a, v, u);
    }
    if (inner >= r) continue;
    if (inner > 0) {
      final e = at(i, inner, h), f = at(i + 1, inner, h);
      tri(c, f, d);
      tri(c, e, f);
    } else {
      tri(c, Vector3(0, h, 0), d);
    }
  }
  return Mesh(
    positions: Float32List.fromList(pos),
    normals: Float32List.fromList(nor),
    uvs: Float32List.fromList(uv),
    indices: Uint32List.fromList([for (var i = 0; i < pos.length ~/ 3; i++) i]),
  );
}

/// Builds one look of a working: every part it adds is in that look
/// only.
class _W {
  _W(this.k, this.look) : p = _pals[look];
  final ShapeKit k;
  final int look;
  final _Pal p;

  void _add(
    String g,
    Mesh m,
    int c,
    Matrix4 t, {
    Vector3? half,
    String? tex,
    bool lit = false,
    Set<String>? states,
    bool everyLook = false,
  }) {
    if (everyLook && look != 0) return;
    k.parts.add(
      ShapePart(
        g,
        m,
        c,
        t,
        half: half,
        tex: tex,
        map: tex == null ? null : _map,
        lit: lit,
        inLooks: everyLook ? null : {look},
        inStates: states,
      ),
    );
  }

  /// A box [w]×[h]×[d] whose middle is at ([x], [y], [z]).
  void box(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z, {
    String g = 'body',
    String? tex,
    double turnY = 0,
    double turnX = 0,
    double turnZ = 0,
    bool lit = false,
    Set<String>? states,
  }) => _add(
    g,
    boxMesh(w, h, d, split: _split(w, h, d)),
    c,
    Matrix4.compose(
      Vector3(x, y, z),
      Quaternion.axisAngle(Vector3(0, 1, 0), turnY) *
          Quaternion.axisAngle(Vector3(1, 0, 0), turnX) *
          Quaternion.axisAngle(Vector3(0, 0, 1), turnZ),
      Vector3.all(1),
    ),
    half: Vector3(w / 2, h / 2, d / 2),
    tex: tex,
    lit: lit,
    states: states,
  );

  /// A cylinder of radius [r], [h] long from ([x], [y], [z]) along
  /// [along] ('y' up, 'x' or 'z').
  void cyl(
    double r,
    double h,
    int c,
    double x,
    double y,
    double z, {
    String g = 'body',
    String? tex,
    String along = 'y',
    int seg = 8,
    bool lit = false,
    Set<String>? states,
  }) => _add(
    g,
    cylinderMesh(r, h, segments: seg),
    c,
    Matrix4.compose(Vector3(x, y, z), switch (along) {
      'x' => Quaternion.axisAngle(Vector3(0, 0, 1), -math.pi / 2),
      'z' => Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2),
      _ => Quaternion.identity(),
    }, Vector3.all(1)),
    tex: tex,
    lit: lit,
    states: states,
  );

  // (Shorthands: a block of the finish's stone, metal, trim or wood.)
  void stone(
    double w,
    double h,
    double d,
    double x,
    double y,
    double z, {
    String g = 'body',
    int? c,
    Set<String>? states,
  }) => box(
    w,
    h,
    d,
    c ?? p.stone,
    x,
    y,
    z,
    g: g,
    tex: p.stoneTex,
    states: states,
  );
  void metal(
    double w,
    double h,
    double d,
    double x,
    double y,
    double z, {
    String g = 'body',
    int? c,
    Set<String>? states,
    double turnX = 0,
    double turnY = 0,
    double turnZ = 0,
  }) => box(
    w,
    h,
    d,
    c ?? p.metal,
    x,
    y,
    z,
    g: g,
    tex: p.metalTex,
    states: states,
    turnX: turnX,
    turnY: turnY,
    turnZ: turnZ,
  );
  void trim(
    double w,
    double h,
    double d,
    double x,
    double y,
    double z, {
    String g = 'body',
    Set<String>? states,
    double turnX = 0,
    double turnY = 0,
  }) => box(
    w,
    h,
    d,
    p.trim,
    x,
    y,
    z,
    g: g,
    tex: p.trimTex,
    states: states,
    turnX: turnX,
    turnY: turnY,
  );
  void wood(
    double w,
    double h,
    double d,
    double x,
    double y,
    double z, {
    String g = 'body',
    int? c,
    Set<String>? states,
  }) =>
      box(w, h, d, c ?? p.wood, x, y, z, g: g, tex: p.woodTex, states: states);

  /// A tapered post ([_taper]) standing at ([x], [y], [z]).
  void taper(
    double r0,
    double r1,
    double h,
    int c,
    double x,
    double y,
    double z, {
    String g = 'body',
    String? tex,
    int sides = 4,
    double turn = math.pi / 4,
    bool foot = true,
    bool top = true,
    bool lit = false,
    Set<String>? states,
    bool everyLook = false,
  }) => _add(
    g,
    _taper(r0, r1, h, sides: sides, turn: turn, foot: foot, top: top),
    c,
    Matrix4.translationValues(x, y, z),
    tex: tex,
    lit: lit,
    states: states,
    everyLook: everyLook,
  );

  /// A step of a round dais or bowl on the object's middle: its side from [y0]
  /// up to [y1] at radius [r], its top a ring in to [inner] (0: whole;
  /// [r]: none), its underside a ring in to [under] (null: none).
  void tier(
    double r,
    double inner,
    double y1,
    int c,
    double y0,
    String? tex, {
    double? under,
    String g = 'body',
    bool lit = false,
  }) => _add(
    g,
    _tier(r, inner, y1 - y0, under),
    c,
    Matrix4.translationValues(0, y0, 0),
    tex: tex,
    lit: lit,
  );

  /// A flame over ([x], [y], [z]), [h] tall and [r] at its widest, shown
  /// in [states]: a lit teardrop in three stacked pieces, swelling from
  /// its root, hot through its middle, drawn up to a point; the same in
  /// every finish, so it is made once.
  void flame(
    double x,
    double y,
    double z,
    double h,
    Set<String> states, {
    double r = 0.16,
    String g = 'glow',
  }) {
    taper(
      r * 0.55,
      r,
      h * 0.2,
      _flame,
      x,
      y,
      z,
      g: g,
      sides: 6,
      turn: 0.3,
      foot: false,
      top: false,
      lit: true,
      states: states,
      everyLook: true,
    );
    taper(
      r,
      r * 0.62,
      h * 0.32,
      _flameHot,
      x,
      y + h * 0.2,
      z,
      g: g,
      sides: 6,
      turn: 0.3,
      foot: false,
      top: false,
      lit: true,
      states: states,
      everyLook: true,
    );
    taper(
      r * 0.62,
      0,
      h * 0.48,
      _flame,
      x,
      y + h * 0.52,
      z,
      g: g,
      sides: 6,
      turn: 0.3,
      foot: false,
      lit: true,
      states: states,
      everyLook: true,
    );
  }
}

/// A working: [make] run once for each look.
RoomObjectType _working(
  String id,
  String label,
  int w,
  int d,
  double height,
  void Function(_W b) make, {
  RoomMount mount = RoomMount.floor,
  List<String>? states,
  String? trigger,
  LightTag? light,
  double? surfaceTop,
  Map<String, Movable> moving = const {},
}) => RoomObjectType(
  id,
  label,
  'Dungeon',
  w,
  d,
  height,
  (k) {
    for (var l = 0; l < _pals.length; l++) {
      make(_W(k, l));
    }
    moving.forEach(k.movable);
  },
  mount: mount,
  tags: RoomTags(
    swap: 'Ruin finish',
    looks: const ['Sewer finish', 'Factory finish'],
    stateList: states,
    trigger: trigger,
    light: light,
    surfaceTop: surfaceTop,
  ),
);

/// The ladder's rail block: wood where the finish has wood ladders (the
/// cave's and the ruin's), metal in the sewer and the factory.
void Function(double, double, double, double, double, double) look4(
  _W b, {
  bool wood = false,
}) => b.look < 2 && wood
    ? (w, h, d, x, y, z) => b.wood(w, h, d, x, y, z)
    : (w, h, d, x, y, z) => b.trim(w, h, d, x, y, z);

/// Where along a part's travel each state is.
Map<String, Object?> _at(
  Map<String, double> at, [
  Map<String, Object?>? more,
]) => {'at': at, ...?more};

final _x = Vector3(1, 0, 0), _y = Vector3(0, 1, 0), _z = Vector3(0, 0, 1);

final dungeonWorkings = <RoomObjectType>[
  // ---------------------------------------------------------- switches
  // A lever on the wall: a stone plate, a metal slot between two cheeks,
  // the arm up and out with a painted knob; pulled, it swings down.
  _working(
    'dwWallLever',
    'Wall lever',
    1,
    1,
    1.6,
    (b) {
      b.stone(0.3, 0.56, 0.06, 0, 1.2, 0.04);
      b.stone(0.36, 0.06, 0.08, 0, 1.5, 0.05, c: b.p.stoneLt);
      b.stone(0.36, 0.06, 0.08, 0, 0.9, 0.05, c: b.p.stoneDk);
      b.metal(0.14, 0.4, 0.03, 0, 1.2, 0.08, c: b.p.metalDk);
      for (final x in const [-0.055, 0.055]) {
        b.metal(0.03, 0.12, 0.07, x, 1.2, 0.125);
      }
      // (The arm from its pivot, 0.6 rad out from straight up.)
      const a = 0.6, len = 0.34;
      b.metal(
        0.04,
        len,
        0.04,
        0,
        1.2 + math.cos(a) * (len / 2 + 0.03),
        0.13 + math.sin(a) * (len / 2 + 0.03),
        g: 'lever',
        turnX: a,
        c: b.p.metalDk,
      );
      b.trim(
        0.1,
        0.1,
        0.1,
        0,
        1.2 + math.cos(a) * (len + 0.09),
        0.13 + math.sin(a) * (len + 0.09),
        g: 'lever',
        turnX: a,
      );
    },
    mount: RoomMount.wall,
    trigger: 'lever',
    moving: {
      'lever': Movable(
        Vector3(0, 1.2, 0.13),
        axis: _x,
        angle: 1.9,
        info: _at({'off': 0, 'on': 1}),
      ),
    },
  ),
  // A lever on the floor: a stone housing with a slotted metal top, a
  // tall arm leaning back, a painted knob; thrown, it leans forward.
  _working(
    'dwFloorLever',
    'Floor lever',
    1,
    1,
    1.0,
    (b) {
      b.stone(0.44, 0.16, 0.36, 0, 0.08, 0);
      b.stone(0.36, 0.05, 0.28, 0, 0.185, 0, c: b.p.stoneLt);
      b.metal(0.1, 0.02, 0.24, 0, 0.22, 0, c: b.p.metalDk);
      for (final x in const [-0.07, 0.07]) {
        b.metal(0.03, 0.1, 0.1, x, 0.26, 0);
      }
      const a = -0.35, len = 0.5;
      b.metal(
        0.045,
        len,
        0.045,
        0,
        0.27 + math.cos(a) * (len / 2 + 0.03),
        math.sin(a) * (len / 2 + 0.03),
        g: 'lever',
        turnX: a,
        c: b.p.metalDk,
      );
      b.trim(
        0.12,
        0.12,
        0.12,
        0,
        0.27 + math.cos(a) * (len + 0.1),
        math.sin(a) * (len + 0.1),
        g: 'lever',
        turnX: a,
      );
    },
    trigger: 'lever',
    moving: {
      'lever': Movable(
        Vector3(0, 0.27, 0),
        axis: _x,
        angle: 0.7,
        info: _at({'off': 0, 'on': 1}),
      ),
    },
  ),
  // A pressure plate: a stone rim, the plate standing proud in it with a
  // painted mark; stood on, it sinks flush.
  _working(
    'dwPlate',
    'Pressure plate',
    2,
    2,
    0.1,
    (b) {
      for (final z in const [-0.42, 0.42]) {
        b.stone(0.96, 0.05, 0.12, 0, 0.025, z, c: b.p.stoneDk);
      }
      for (final x in const [-0.42, 0.42]) {
        b.stone(0.12, 0.05, 0.72, x, 0.025, 0, c: b.p.stoneDk);
      }
      b.box(0.7, 0.012, 0.7, _hole, 0, 0.006, 0);
      b.stone(0.68, 0.07, 0.68, 0, 0.051, 0, g: 'plate', c: b.p.stoneLt);
      b.trim(0.34, 0.012, 0.34, 0, 0.092, 0, g: 'plate', turnY: math.pi / 4);
      b.metal(0.14, 0.012, 0.14, 0, 0.105, 0, g: 'plate', c: b.p.metalDk);
    },
    trigger: 'button',
    moving: {
      'plate': Movable(
        Vector3(0, 0.016, 0),
        slide: Vector3(0, -0.04, 0),
        info: _at({'up': 0, 'down': 1}),
      ),
    },
  ),
  // A crystal switch: a stone pedestal with a metal collar, a crystal
  // standing in it that lights up while it is on.
  _working('dwCrystalSwitch', 'Crystal switch', 1, 1, 1.15, (b) {
    b.stone(0.44, 0.1, 0.44, 0, 0.05, 0, c: b.p.stoneDk);
    b.stone(0.32, 0.5, 0.32, 0, 0.35, 0);
    b.stone(0.42, 0.08, 0.42, 0, 0.64, 0, c: b.p.stoneLt);
    b.metal(0.26, 0.05, 0.26, 0, 0.705, 0);
    b.trim(0.34, 0.03, 0.06, 0, 0.45, 0.17);
    // (The crystal: six sides swelling to its shoulder, a point.)
    b.taper(
      0.075,
      0.1,
      0.24,
      b.p.glow,
      0,
      0.73,
      0,
      g: 'glow',
      sides: 6,
      turn: 0.3,
      top: false,
      lit: true,
    );
    b.taper(
      0.1,
      0,
      0.17,
      b.p.gem,
      0,
      0.97,
      0,
      g: 'glow',
      sides: 6,
      turn: 0.3,
      foot: false,
      lit: true,
    );
  }, trigger: 'switch'),
  // ------------------------------------------------------------ pushed
  // A stone block to push: a metre cube, a sunk panel with a painted
  // mark on each side, metal corners.
  _working(
    'dwPushBlock',
    'Push block',
    2,
    2,
    1.0,
    (b) {
      const g = 'block';
      b.stone(0.9, 0.96, 0.9, 0, 0.48, 0, g: g);
      b.stone(0.98, 0.1, 0.98, 0, 0.05, 0, g: g, c: b.p.stoneDk);
      b.stone(0.98, 0.1, 0.98, 0, 0.95, 0, g: g, c: b.p.stoneLt);
      for (final (x, z) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
        b.metal(0.12, 0.8, 0.12, x * 0.44, 0.5, z * 0.44, g: g);
      }
      // (The mark, proud of each side.)
      for (final s in const [-1.0, 1.0]) {
        b.trim(0.3, 0.3, 0.02, 0, 0.5, s * 0.455, g: g);
        b.trim(0.02, 0.3, 0.3, s * 0.455, 0.5, 0, g: g);
      }
    },
    moving: {
      'block': Movable(
        Vector3.zero(),
        slide: Vector3(0, 0, 1),
        info: {'pushed': true, 'step': 1.0, 'any': 'x or z, either way'},
      ),
    },
  ),
  // A crate to push: planks in a frame of corner posts and rails, a
  // metal cap on each post.
  _working(
    'dwPushCrate',
    'Push crate',
    2,
    2,
    1.0,
    (b) {
      const g = 'block';
      b.wood(0.88, 0.92, 0.88, 0, 0.5, 0, g: g);
      final dk = b.p.stoneDk;
      // (A post at each corner, a metal cap on it.)
      for (final (x, z) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
        b.wood(0.1, 0.96, 0.1, x * 0.44, 0.48, z * 0.44, g: g, c: b.p.trim);
        b.metal(0.12, 0.04, 0.12, x * 0.44, 0.98, z * 0.44, g: g);
      }
      // (Rails between the posts on every side, standing proud.)
      for (final s in const [-1.0, 1.0]) {
        for (final y in const [0.1, 0.9]) {
          b.wood(0.78, 0.12, 0.04, 0, y, s * 0.455, g: g, c: b.p.trim);
          b.wood(0.04, 0.12, 0.78, s * 0.455, y, 0, g: g, c: b.p.trim);
        }
      }
      b.wood(0.78, 0.03, 0.78, 0, 0.975, 0, g: g, c: dk);
      b.wood(0.78, 0.04, 0.78, 0, 0.02, 0, g: g, c: dk);
    },
    moving: {
      'block': Movable(
        Vector3.zero(),
        slide: Vector3(0, 0, 1),
        info: {'pushed': true, 'step': 1.0, 'any': 'x or z, either way'},
      ),
    },
  ),

  // ------------------------------------------------------ ways through
  // A portcullis: two stone posts, a lintel in two beams with the slot
  // between them, and the gate of bars in the slot; raised, it goes up
  // through the lintel.
  _working(
    'dwPortcullis',
    'Portcullis',
    3,
    1,
    2.45,
    (b) {
      for (final x in const [-0.62, 0.62]) {
        b.stone(0.22, 2.1, 0.34, x, 1.05, 0);
        b.stone(0.26, 0.12, 0.38, x, 0.06, 0, c: b.p.stoneDk);
      }
      for (final z in const [-0.12, 0.12]) {
        b.stone(1.46, 0.3, 0.1, 0, 2.25, z, c: b.p.stoneLt);
      }
      b.trim(0.3, 0.16, 0.02, 0, 2.25, 0.18);
      const g = 'gate';
      for (var i = 0; i < 5; i++) {
        b.metal(0.05, 2.0, 0.05, -0.4 + i * 0.2, 1.06, 0, g: g);
        // (Each bar's point.)
        b.taper(
          0.035,
          0,
          -0.05,
          b.p.metalDk,
          -0.4 + i * 0.2,
          0.06,
          0,
          g: g,
          foot: false,
        );
      }
      for (final y in const [0.45, 1.05, 1.65]) {
        b.metal(0.96, 0.06, 0.03, 0, y, -0.04, g: g, c: b.p.metalDk);
      }
    },
    states: const ['closed', 'open'],
    moving: {
      'gate': Movable(
        Vector3.zero(),
        slide: Vector3(0, 2.1, 0),
        info: _at({'closed': 0, 'open': 1}),
      ),
    },
  ),
  // A cell door: a metal frame, a door of bars on hinges at its left, a
  // painted lock plate; it swings open about its hinges.
  _working(
    'dwCellDoor',
    'Cell door',
    3,
    1,
    2.25,
    (b) {
      for (final x in const [-0.58, 0.58]) {
        b.metal(0.1, 2.14, 0.12, x, 1.07, 0, c: b.p.metalDk);
      }
      b.metal(1.26, 0.1, 0.12, 0, 2.19, 0, c: b.p.metalDk);
      // (Hinge blocks on the left post.)
      for (final y in const [0.4, 1.7]) {
        b.metal(0.07, 0.14, 0.06, -0.575, y, 0.085);
      }
      const g = 'door';
      for (var i = 0; i < 6; i++) {
        b.metal(0.04, 1.96, 0.04, -0.44 + i * 0.176, 1.07, 0, g: g);
      }
      for (final y in const [0.14, 1.07, 2.0]) {
        b.metal(1.0, 0.08, 0.03, 0, y, -0.035, g: g, c: b.p.metalDk);
      }
      b.trim(0.16, 0.24, 0.07, 0.36, 1.07, 0, g: g);
      b.box(0.04, 0.06, 0.012, _hole, 0.36, 1.05, 0.041, g: g);
    },
    states: const ['closed', 'open', 'locked'],
    moving: {
      'door': Movable(
        Vector3(-0.5, 0, 0),
        axis: _y,
        angle: -1.6,
        info: _at({'closed': 0, 'open': 1, 'locked': 0}),
      ),
    },
  ),
  // A stone door: two jambs and a lintel, the slab between them with a
  // painted sign and two metal bands; opened, it sinks into the floor.
  _working(
    'dwStoneDoor',
    'Sliding stone door',
    3,
    1,
    2.45,
    (b) {
      for (final x in const [-0.62, 0.62]) {
        b.stone(0.24, 2.1, 0.36, x, 1.05, 0, c: b.p.stoneDk);
      }
      b.stone(1.48, 0.32, 0.4, 0, 2.26, 0, c: b.p.stoneLt);
      b.trim(0.24, 0.14, 0.02, 0, 2.26, 0.21);
      const g = 'slab';
      b.stone(1.0, 2.08, 0.18, 0, 1.05, 0, g: g);
      for (final s in const [-1.0, 1.0]) {
        for (final y in const [0.5, 1.6]) {
          b.metal(1.0, 0.1, 0.02, 0, y, s * 0.1, g: g);
        }
        // (The sign: a square on its corner in a square.)
        b.trim(0.3, 0.3, 0.02, 0, 1.05, s * 0.1, g: g);
      }
      b.box(0.14, 0.14, 0.012, b.p.gem, 0, 1.05, 0.116, g: g, tex: b.p.trimTex);
    },
    states: const ['closed', 'open'],
    moving: {
      'slab': Movable(
        Vector3.zero(),
        slide: Vector3(0, -2.06, 0),
        info: _at({'closed': 0, 'open': 1}),
      ),
    },
  ),
  // A hatch in the floor: a stone rim, a planked lid with a ring, hinged
  // at the back; open, the dark shaft and the top of its ladder show.
  _working(
    'dwHatch',
    'Floor hatch',
    2,
    2,
    0.12,
    (b) {
      for (final z in const [-0.43, 0.43]) {
        b.stone(0.98, 0.07, 0.12, 0, 0.035, z);
      }
      for (final x in const [-0.43, 0.43]) {
        b.stone(0.12, 0.07, 0.74, x, 0.035, 0);
      }
      b.box(0.74, 0.012, 0.74, _hole, 0, 0.006, 0);
      // (The ladder's top under the lid: two rails and a rung.)
      for (final x in const [-0.2, 0.2]) {
        b.metal(0.05, 0.05, 0.05, x, 0.037, -0.3, c: b.p.metalDk);
      }
      b.metal(0.35, 0.03, 0.03, 0, 0.04, -0.3);
      const g = 'lid';
      b.wood(0.72, 0.045, 0.72, 0, 0.0925, 0, g: g);
      for (final x in const [-0.24, 0.24]) {
        b.metal(0.07, 0.012, 0.72, x, 0.121, 0, g: g);
      }
      b.trim(0.16, 0.02, 0.05, 0, 0.125, 0.22, g: g);
    },
    states: const ['closed', 'open'],
    moving: {
      'lid': Movable(
        // (Over the rim: the lid swings up clear of it.)
        Vector3(0, 0.082, -0.36),
        axis: _x,
        angle: -1.75,
        info: _at({'closed': 0, 'open': 1}, {'climb': 'down'}),
      ),
    },
  ),
  // A ladder against the wall, floor to a ledge: two rails, nine rungs,
  // feet and top hooks.
  _working('dwLadder', 'Wall ladder', 1, 1, 2.6, (b) {
    final rail = look4(b, wood: true);
    for (final x in const [-0.2, 0.2]) {
      rail(0.05, 2.5, 0.06, x, 1.25, 0.1);
      b.metal(0.07, 0.05, 0.11, x, 2.5, 0.065, c: b.p.metalDk);
      b.stone(0.1, 0.04, 0.12, x, 0.02, 0.1, c: b.p.stoneDk);
    }
    for (var i = 0; i < 9; i++) {
      b.metal(0.35, 0.03, 0.03, 0, 0.26 + i * 0.27, 0.1);
    }
  }, mount: RoomMount.wall),
  // A platform that moves: a base on the floor with a bright core, the
  // deck floating over it, framed in metal with a painted edge.
  _working(
    'dwPlatform',
    'Moving platform',
    2,
    2,
    0.36,
    (b) {
      b.stone(0.5, 0.06, 0.5, 0, 0.03, 0, c: b.p.stoneDk);
      b.box(0.2, 0.04, 0.2, b.p.glow, 0, 0.08, 0, tex: b.p.trimTex);
      const g = 'platform';
      b.stone(0.9, 0.1, 0.9, 0, 0.27, 0, g: g, c: b.p.stoneLt);
      for (final z in const [-0.455, 0.455]) {
        b.metal(0.98, 0.14, 0.07, 0, 0.27, z, g: g);
      }
      for (final x in const [-0.455, 0.455]) {
        b.trim(0.07, 0.14, 0.84, x, 0.27, 0, g: g);
      }
      b.box(0.3, 0.02, 0.3, b.p.glow, 0, 0.21, 0, g: g, tex: b.p.trimTex);
    },
    states: const ['low', 'high'],
    moving: {
      'platform': Movable(
        Vector3(0, 0.2, 0),
        slide: Vector3(0, 2.0, 0),
        info: _at(
          {'low': 0, 'high': 1},
          {'carries': true, 'any': 'a game may slide it any way'},
        ),
      ),
    },
  ),
  // A cracked wall that breaks: a pier each side with blocks toothed
  // into the gap, rubble at its foot, and between them the cracked
  // stretch, there while it is whole; broken, its blocks lie in a heap
  // low enough to step over.
  _working('dwCrackedWall', 'Cracked wall', 3, 1, 2.15, (b) {
    const whole = {'whole'}, broken = {'broken'};
    final tones = [b.p.stone, b.p.stoneDk, b.p.stoneLt];
    for (final s in const [-1.0, 1.0]) {
      b.stone(0.2, 2.1, 0.32, s * 0.6, 1.05, 0, c: b.p.stoneDk);
    }
    // (Courses of blocks: the piers' teeth by turns left and right,
    // the stretch between them in two blocks, their joint staggered.)
    for (var r = 0; r < 6; r++) {
      final y = 0.175 + r * 0.35;
      final xl = r.isEven ? -0.38 : -0.5, xr = r.isOdd ? 0.38 : 0.5;
      if (r.isEven) {
        b.stone(0.12, 0.335, 0.3, -0.44, y, 0, c: tones[r % 3]);
      } else {
        b.stone(0.12, 0.335, 0.3, 0.44, y, 0, c: tones[r % 3]);
      }
      final cut = r.isEven ? 0.1 : -0.12;
      b.stone(
        cut - xl - 0.008,
        0.335,
        0.28 + (r % 3 - 1) * 0.02,
        (xl + cut) / 2,
        y,
        0,
        states: whole,
        c: tones[(r + 1) % 3],
      );
      b.stone(
        xr - cut - 0.008,
        0.335,
        0.28 + ((r + 1) % 3 - 1) * 0.02,
        (xr + cut) / 2,
        y,
        0,
        states: whole,
        c: tones[(r + 2) % 3],
      );
    }
    // (The crack: dark lines standing just proud of both faces.)
    for (final s in const [-1.0, 1.0]) {
      for (final (x, y, t) in const [
        (0.02, 1.75, 0.25),
        (-0.08, 1.3, -0.3),
        (0.04, 0.85, 0.35),
        (-0.05, 0.4, -0.2),
      ]) {
        b.box(
          0.03,
          0.5,
          0.012,
          _hole,
          x,
          y,
          s * 0.162,
          turnZ: t,
          states: whole,
        );
      }
    }
    // (Fallen bits at its foot, front and back.)
    for (final (x, z, w, h) in const [
      (-0.44, 0.24, 0.18, 0.1),
      (0.3, 0.24, 0.12, 0.07),
      (0.42, -0.24, 0.16, 0.09),
      (-0.2, -0.24, 0.1, 0.06),
    ]) {
      b.stone(w, h, 0.11, x, h / 2, z, c: b.p.stoneLt);
    }
    // (Broken: the heap between the piers, a block on top.)
    for (final (x, y, w, h, d, c) in [
      (-0.2, 0.0, 0.3, 0.16, 0.3, b.p.stone),
      (0.14, 0.0, 0.34, 0.12, 0.34, b.p.stoneDk),
      (-0.12, 0.165, 0.22, 0.1, 0.2, b.p.stoneLt),
    ]) {
      b.stone(w, h, d, x, y + h / 2, 0, states: broken, c: c);
    }
  }, states: const ['whole', 'broken']),
  // -------------------------------------------------------------- traps
  // A spike floor: a stone rim round a metal plate of holes, nine spikes
  // standing out of it; they drop back into the floor.
  _working(
    'dwSpikes',
    'Spike floor',
    2,
    2,
    0.6,
    (b) {
      for (final z in const [-0.43, 0.43]) {
        b.stone(0.98, 0.06, 0.12, 0, 0.03, z, c: b.p.stoneDk);
      }
      for (final x in const [-0.43, 0.43]) {
        b.stone(0.12, 0.06, 0.74, x, 0.03, 0, c: b.p.stoneDk);
      }
      b.metal(0.74, 0.04, 0.74, 0, 0.02, 0, c: b.p.metalDk);
      for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 3; j++) {
          final x = -0.24 + i * 0.24, z = -0.24 + j * 0.24;
          b.box(0.11, 0.008, 0.11, _hole, x, 0.044, z);
          b.trim(0.085, 0.04, 0.085, x, 0.07, z, g: 'spikes');
          b.taper(
            0.05,
            0,
            0.46,
            b.p.metal,
            x,
            0.09,
            z,
            g: 'spikes',
            tex: b.p.metalTex,
            foot: false,
          );
        }
      }
    },
    states: const ['up', 'down'],
    moving: {
      'spikes': Movable(
        Vector3.zero(),
        slide: Vector3(0, -0.5, 0),
        info: _at({'up': 0, 'down': 1}, {'hazard': 'spikes'}),
      ),
    },
  ),
  // A swinging blade: two posts and a beam, an arm out from the beam's
  // middle, and on it a rod with a broad painted blade at its end; it
  // swings side to side in front of the posts, clear of them.
  _working(
    'dwBlade',
    'Swinging blade',
    4,
    2,
    2.75,
    (b) {
      for (final x in const [-0.9, 0.9]) {
        b.stone(0.2, 2.5, 0.26, x, 1.25, -0.16);
        b.stone(0.26, 0.12, 0.32, x, 0.06, -0.16, c: b.p.stoneDk);
      }
      b.stone(2.0, 0.2, 0.3, 0, 2.6, -0.16, c: b.p.stoneLt);
      b.metal(0.16, 0.16, 0.3, 0, 2.6, 0.13, c: b.p.metalDk);
      b.metal(0.1, 0.1, 0.1, 0, 2.48, 0.22);
      const g = 'blade';
      b.metal(0.05, 1.5, 0.05, 0, 1.62, 0.22, g: g, c: b.p.metalDk);
      b.metal(0.74, 0.3, 0.025, 0, 0.72, 0.22, g: g);
      b.trim(0.78, 0.07, 0.03, 0, 0.535, 0.22, g: g);
      b.metal(0.5, 0.1, 0.025, 0, 0.45, 0.22, g: g, c: b.p.stoneLt);
    },
    states: const ['still', 'swinging'],
    moving: {
      'blade': Movable(
        Vector3(0, 2.38, 0.22),
        axis: _z,
        angle: 0.95,
        info: _at(
          {'still': 0, 'swinging': 1},
          {'hazard': 'blade', 'swings': 'both ways from the middle'},
        ),
      ),
    },
  ),
  // A dart slot in the wall: a stone face with a dark mouth, three dart
  // tips in it; fired, the darts fly straight out.
  _working(
    'dwDartSlot',
    'Dart slot',
    1,
    1,
    1.45,
    (b) {
      b.stone(0.44, 0.44, 0.06, 0, 1.2, 0.04);
      b.stone(0.5, 0.07, 0.08, 0, 1.43, 0.05, c: b.p.stoneLt);
      b.stone(0.5, 0.07, 0.08, 0, 0.97, 0.05, c: b.p.stoneDk);
      b.trim(0.36, 0.16, 0.03, 0, 1.2, 0.075);
      b.box(0.3, 0.09, 0.012, _hole, 0, 1.2, 0.094);
      for (final x in const [-0.09, 0.0, 0.09]) {
        b.metal(0.03, 0.03, 0.06, x, 1.2, 0.132, g: 'darts');
        b.box(0.05, 0.05, 0.012, b.p.gem, x, 1.2, 0.108, g: 'darts');
      }
    },
    mount: RoomMount.wall,
    states: const ['ready', 'fired'],
    moving: {
      'darts': Movable(
        Vector3(0, 1.2, 0.1),
        slide: Vector3(0, 0, 6),
        info: _at({'ready': 0, 'fired': 1}, {'hazard': 'darts'}),
      ),
    },
  ),
  // A flame jet: a stone foot, a metal pipe with a painted collar and a
  // nozzle; on, a tall flame stands over it.
  _working(
    'dwFlameJet',
    'Flame jet',
    1,
    1,
    1.7,
    (b) {
      b.stone(0.44, 0.08, 0.44, 0, 0.04, 0, c: b.p.stoneDk);
      b.metal(0.24, 0.1, 0.24, 0, 0.13, 0);
      b.trim(0.3, 0.05, 0.3, 0, 0.205, 0);
      b.metal(0.18, 0.1, 0.18, 0, 0.28, 0, c: b.p.metalDk);
      b.box(0.11, 0.012, 0.11, _hole, 0, 0.336, 0);
      b.flame(0, 0.35, 0, 1.3, const {'on'}, r: 0.13);
    },
    states: const ['off', 'on'],
    light: const LightTag(0, 0.9, 0, colour: 0xFFFF9A40, range: 5),
  ),
  // A floor tile that crumbles: a stone rim, the tile in four cracked
  // pieces a little out of level; it drops away.
  _working(
    'dwCrumbleTile',
    'Crumbling tile',
    2,
    2,
    0.1,
    (b) {
      for (final z in const [-0.44, 0.44]) {
        b.stone(0.98, 0.05, 0.1, 0, 0.025, z, c: b.p.stoneDk);
      }
      for (final x in const [-0.44, 0.44]) {
        b.stone(0.1, 0.05, 0.78, x, 0.025, 0, c: b.p.stoneDk);
      }
      b.box(0.78, 0.01, 0.78, _hole, 0, 0.005, 0);
      // (Four pieces with dark gaps between them, each at its own
      // height.)
      for (final (x, z, w, d, h, c) in [
        (-0.2, -0.17, 0.34, 0.4, 0.05, b.p.stone),
        (0.19, -0.2, 0.36, 0.34, 0.062, b.p.stoneLt),
        (-0.17, 0.22, 0.4, 0.3, 0.066, b.p.stoneLt),
        (0.22, 0.17, 0.3, 0.4, 0.054, b.p.stone),
      ]) {
        b.stone(w, h, d, x, 0.012 + h / 2, z, g: 'tile', c: c);
      }
    },
    states: const ['whole', 'shaking', 'fallen'],
    moving: {
      'tile': Movable(
        Vector3.zero(),
        slide: Vector3(0, -3, 0),
        info: _at({'whole': 0, 'shaking': 0, 'fallen': 1}, {'hazard': 'fall'}),
      ),
    },
  ),
  // ----------------------------------------------------------- fixtures
  // A warp plate: a round stone dais, a painted ring, a core that lights
  // while it is on, four small posts with lit caps.
  _working('dwWarpPlate', 'Warp plate', 2, 2, 0.3, (b) {
    // (Each step a ring round the next: none lies hidden under another.)
    b.tier(0.48, 0.4, 0.06, b.p.stoneDk, 0, b.p.stoneTex);
    b.tier(0.4, 0.3, 0.09, b.p.trim, 0.06, b.p.trimTex);
    b.tier(0.3, 0.2, 0.11, b.p.stoneLt, 0.09, b.p.stoneTex);
    b.tier(0.2, 0, 0.122, b.p.glow, 0.11, null, g: 'glow', lit: true);
    for (final (x, z) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      b.metal(0.08, 0.2, 0.08, x * 0.42, 0.1, z * 0.42);
      b.box(
        0.06,
        0.05,
        0.06,
        b.p.glow,
        x * 0.42,
        0.225,
        z * 0.42,
        g: 'glow',
        lit: true,
      );
    }
  }, trigger: 'switch'),
  // A torch on the wall: a metal plate and arm, a cup, the torch in it
  // bound with a painted band; lit, its flame.
  _working(
    'dwTorch',
    'Wall torch',
    1,
    1,
    2.2,
    (b) {
      b.metal(0.14, 0.3, 0.03, 0, 1.45, 0.025, c: b.p.metalDk);
      b.metal(0.05, 0.05, 0.2, 0, 1.4, 0.14);
      b.metal(0.13, 0.1, 0.13, 0, 1.42, 0.27, c: b.p.metalDk);
      b.wood(0.07, 0.3, 0.07, 0, 1.62, 0.27);
      b.trim(0.09, 0.05, 0.09, 0, 1.56, 0.27);
      b.box(0.11, 0.07, 0.11, 0xFF2A2228, 0, 1.805, 0.27);
      b.flame(0, 1.84, 0.27, 0.34, const {'on'}, r: 0.07);
    },
    mount: RoomMount.wall,
    light: const LightTag(0, 1.95, 0.3, colour: 0xFFFFA850, range: 6),
  ),
  // A brazier: four legs, a ring, a broad bowl with a painted rim, coals
  // in it; lit, its fire.
  _working('dwBrazier', 'Brazier', 2, 2, 1.55, (b) {
    for (final (x, z) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      b.metal(0.06, 0.62, 0.06, x * 0.22, 0.31, z * 0.22, c: b.p.metalDk);
      b.stone(0.12, 0.04, 0.12, x * 0.22, 0.02, z * 0.22, c: b.p.stoneDk);
    }
    b.metal(0.5, 0.04, 0.5, 0, 0.3, 0, c: b.p.metalDk);
    // (The bowl widens in steps, each a ring past the one inside it.)
    b.tier(0.26, 0.26, 0.72, b.p.metal, 0.62, b.p.metalTex, under: 0);
    b.tier(0.36, 0.36, 0.84, b.p.metal, 0.72, b.p.metalTex, under: 0.26);
    b.tier(0.39, 0.3, 0.88, b.p.trim, 0.84, b.p.trimTex, under: 0.36);
    b.tier(0.3, 0, 0.91, 0xFF2A2228, 0.88, null);
    b.flame(0, 0.915, 0, 0.6, const {'on'}, r: 0.2);
  }, light: const LightTag(0, 1.3, 0, colour: 0xFFFFA850, range: 7)),
  // A cage hanging on a chain: a cap, eight bars, a floor, a painted
  // band round its middle; it is let down on its chain.
  _working(
    'dwCage',
    'Hanging cage',
    2,
    2,
    2.2,
    (b) {
      b.metal(0.2, 0.04, 0.2, 0, -0.02, 0, c: b.p.metalDk);
      const g = 'cage';
      // (Its chain: links turned on each other.)
      for (var i = 0; i < 6; i++) {
        b.metal(
          i.isEven ? 0.07 : 0.03,
          0.1,
          i.isEven ? 0.03 : 0.07,
          0,
          -0.095 - i * 0.1,
          0,
          g: g,
          c: b.p.metalDk,
        );
      }
      b.cyl(0.4, 0.06, b.p.metal, 0, -0.75, 0, g: g, tex: b.p.metalTex, seg: 8);
      b.cyl(
        0.4,
        0.06,
        b.p.metalDk,
        0,
        -2.2,
        0,
        g: g,
        tex: b.p.metalTex,
        seg: 8,
      );
      for (var i = 0; i < 8; i++) {
        final t = i * math.pi / 4;
        b.metal(
          0.04,
          1.38,
          0.04,
          0.35 * math.cos(t),
          -1.445,
          0.35 * math.sin(t),
          g: g,
        );
      }
      // (The band: a strip on each of its eight sides.)
      for (var i = 0; i < 8; i++) {
        final t = (i + 0.5) * math.pi / 4;
        b.trim(
          0.2,
          0.08,
          0.02,
          0.345 * math.cos(t),
          -1.45,
          0.345 * math.sin(t),
          g: g,
          turnY: math.pi / 2 - t,
        );
      }
    },
    mount: RoomMount.ceiling,
    states: const ['up', 'down'],
    moving: {
      'cage': Movable(
        Vector3(0, -0.04, 0),
        slide: Vector3(0, -0.9, 0),
        info: _at({'up': 0, 'down': 1}, {'holds': 'a prisoner or a prize'}),
      ),
    },
  ),
  // A winch: two stone cheeks, a drum wound with chain between them, a
  // crank with a painted grip, the chain going up from the drum.
  _working(
    'dwWinch',
    'Chain winch',
    2,
    1,
    1.6,
    (b) {
      for (final x in const [-0.3, 0.3]) {
        b.stone(0.14, 0.8, 0.4, x, 0.4, 0);
        b.stone(0.2, 0.1, 0.46, x, 0.05, 0, c: b.p.stoneDk);
      }
      const g = 'drum';
      b.cyl(
        0.16,
        0.44,
        b.p.metal,
        -0.22,
        0.55,
        0,
        g: g,
        tex: b.p.metalTex,
        along: 'x',
        seg: 10,
      );
      // (The crank: an arm outside the right cheek, a grip along x.)
      b.metal(0.04, 0.3, 0.06, 0.395, 0.67, 0, g: g, c: b.p.metalDk);
      b.trim(0.12, 0.06, 0.06, 0.475, 0.79, 0, g: g);
      // (The chain up from the drum's back.)
      for (var i = 0; i < 8; i++) {
        b.metal(
          i.isEven ? 0.07 : 0.03,
          0.1,
          i.isEven ? 0.03 : 0.07,
          0,
          0.78 + i * 0.1,
          -0.165,
          c: b.p.metalDk,
        );
      }
    },
    states: const ['stopped', 'turning'],
    moving: {
      'drum': Movable(
        Vector3(0, 0.55, 0),
        axis: _x,
        angle: 2 * math.pi,
        info: _at({'stopped': 0, 'turning': 1}, {'turns': 'on and on'}),
      ),
    },
  ),
  // An altar that holds one thing: a stepped foot, a column, a broad top
  // with a painted inlay and a bright square where the thing stands.
  _working(
    'dwAltar',
    'Item altar',
    2,
    2,
    1.0,
    (b) {
      b.stone(0.9, 0.1, 0.9, 0, 0.05, 0, c: b.p.stoneDk);
      b.stone(0.7, 0.1, 0.7, 0, 0.15, 0);
      b.stone(0.4, 0.56, 0.4, 0, 0.48, 0);
      for (final s in const [-1.0, 1.0]) {
        b.trim(0.2, 0.3, 0.02, 0, 0.5, s * 0.205);
        b.trim(0.02, 0.3, 0.2, s * 0.205, 0.5, 0);
      }
      b.stone(0.6, 0.1, 0.6, 0, 0.81, 0, c: b.p.stoneLt);
      b.metal(0.66, 0.06, 0.66, 0, 0.89, 0);
      b.stone(0.56, 0.08, 0.56, 0, 0.96, 0, c: b.p.stoneLt);
      b.box(0.3, 0.008, 0.3, b.p.glow, 0, 1.004, 0, tex: b.p.trimTex);
    },
    surfaceTop: 1.0,
    states: const ['empty', 'holding'],
  ),
];

/// A moving platform's shape (platforms.dart) in all four finishes: the
/// platform itself (group `platform`), its chains (`chain0`, `chain1`:
/// ones that swing) and what they hang from.
void platformShape(ShapeKit k, PlatformBuild s) {
  for (var l = 0; l < _pals.length; l++) {
    _platform(_W(k, l), s);
  }
}

/// [length] cut into about [each]-long pieces: each one's middle, and
/// how long they are.
(List<double>, double) _cut(double length, double each) {
  final n = math.max(1, (length / each).round());
  final one = length / n;
  return ([for (var i = 0; i < n; i++) (i + 0.5) * one - length / 2], one);
}

void _platform(_W b, PlatformBuild s) {
  const g = 'platform';
  final w = s.width, d = s.depth, top = s.top;
  // (The deck; what is thicker than it is a block under it.)
  final deck = s.made.thick;
  final under = s.thick - deck;
  final foot = top - deck;
  if (s.round) {
    _platformRound(b, s, foot, under);
    if (s.hung) _platformChains(b, s);
    return;
  }
  switch (s.made) {
    case PlatformMade.stone:
      // (Flagstones in a painted kerb.)
      const kerb = 0.12;
      final tones = [b.p.stoneLt, b.p.stone, b.p.stoneLt, b.p.stoneDk];
      final (xs, tw) = _cut(w - 2 * kerb, 0.75);
      final (zs, td) = _cut(d - 2 * kerb, 0.75);
      for (final (i, x) in xs.indexed) {
        for (final (j, z) in zs.indexed) {
          final c = tones[(i * 5 + j * 3 + i * j) % 4];
          // (A little under the kerb: no gap shows between them.)
          b.stone(
            tw + 0.03,
            deck,
            td + 0.03,
            x,
            top - deck / 2 - 0.004,
            z,
            g: g,
            c: c,
          );
        }
      }
      final (kx, kw) = _cut(w, 1);
      final (kz, kd) = _cut(d - 2 * kerb, 1);
      for (final e in const [-1.0, 1.0]) {
        for (final x in kx) {
          b.trim(kw, deck, kerb, x, top - deck / 2, e * (d - kerb) / 2, g: g);
        }
        for (final z in kz) {
          b.trim(kerb, deck, kd, e * (w - kerb) / 2, top - deck / 2, z, g: g);
        }
      }
    case PlatformMade.boards:
      // (Planks across on two bearers or more, an iron strap at each end.)
      const plank = 0.06, bearer = 0.12;
      final (zs, each) = _cut(d, 0.25);
      final (xs, long) = _cut(w, 1.2);
      final tones = [b.p.wood, _shade(b.p.wood, 0.88), _shade(b.p.wood, 1.1)];
      for (final (j, z) in zs.indexed) {
        for (final (i, x) in xs.indexed) {
          final c = tones[(j * 2 + i) % 3];
          b.wood(long, plank, each - 0.015, x, top - plank / 2, z, g: g, c: c);
        }
      }
      final n = math.max(2, (w / 1.5).round());
      final (bz, bl) = _cut(d - 0.04, 1.5);
      for (var i = 0; i < n; i++) {
        final x = (i / (n - 1) - 0.5) * (w - 0.3);
        for (final z in bz) {
          b.wood(
            0.14,
            bearer,
            bl,
            x,
            top - plank - bearer / 2,
            z,
            g: g,
            c: _shade(b.p.wood, 0.7),
          );
        }
        // (A bolted strap's head at each end, on the planks.)
        for (final e in const [-1.0, 1.0]) {
          b.metal(0.1, 0.016, 0.16, x, top - 0.004, e * (d / 2 - 0.1), g: g);
        }
      }
    case PlatformMade.grid:
      // (A frame, bars across it to see through, and a rib under them.)
      const rim = 0.1;
      final (xs, long) = _cut(w, 1);
      final (zs, deep) = _cut(d - 2 * rim, 1);
      for (final e in const [-1.0, 1.0]) {
        for (final x in xs) {
          b.trim(long, deck, rim, x, top - deck / 2, e * (d - rim) / 2, g: g);
        }
        for (final z in zs) {
          b.metal(rim, deck, deep, e * (w - rim) / 2, top - deck / 2, z, g: g);
        }
      }
      final (bars, _) = _cut(d - 2 * rim, 0.17);
      final (bx, bl) = _cut(w - 2 * rim, 1.5);
      for (final z in bars) {
        for (final x in bx) {
          b.metal(bl, 0.04, 0.08, x, top - 0.022, z, g: g);
        }
      }
      final (ribs, _) = _cut(w - 2 * rim, 0.5);
      for (final x in ribs) {
        for (final z in zs) {
          b.metal(0.05, 0.05, deep, x, top - 0.068, z, g: g, c: b.p.metalDk);
        }
      }
    case PlatformMade.magic:
      // (A pale slab in a metal rim, a bright ring let into its top and
      // crystals under it.)
      const rim = 0.08, ring = 0.05, lift = 0.006;
      final (xs, tw) = _cut(w - 2 * rim, 1);
      final (zs, td) = _cut(d - 2 * rim, 1);
      for (final x in xs) {
        for (final z in zs) {
          b.stone(
            tw + 0.03,
            deck,
            td + 0.03,
            x,
            top - deck / 2 - 0.004,
            z,
            g: g,
            c: b.p.stoneLt,
          );
        }
      }
      final (kx, kw) = _cut(w, 1);
      final (kz, kd) = _cut(d - 2 * rim, 1);
      for (final e in const [-1.0, 1.0]) {
        for (final x in kx) {
          b.metal(kw, deck, rim, x, top - deck / 2, e * (d - rim) / 2, g: g);
        }
        for (final z in kz) {
          b.metal(rim, deck, kd, e * (w - rim) / 2, top - deck / 2, z, g: g);
        }
      }
      // (Lit while it works.)
      void bright(double w, double d, double x, double z) => b.box(
        w,
        0.012,
        d,
        b.p.glow,
        x,
        top - 0.006 + lift,
        z,
        g: g,
        lit: true,
      );
      final rx = w - 0.44, rz = d - 0.44;
      final (gx, gw) = _cut(rx, 1);
      final (gz, gd) = _cut(rz - 2 * ring, 1);
      for (final e in const [-1.0, 1.0]) {
        for (final x in gx) {
          bright(gw, ring, x, e * (rz - ring) / 2);
        }
        for (final z in gz) {
          bright(ring, gd, e * (rx - ring) / 2, z);
        }
      }
      if (under < 0.02) {
        final (cx, _) = _cut(w - 0.3, 0.8);
        final (cz, _) = _cut(d - 0.3, 0.8);
        for (final (i, x) in cx.indexed) {
          for (final (j, z) in cz.indexed) {
            b.taper(
              0.11,
              0,
              // (Short enough to rest a hand over the floor.)
              -math.min(0.16 + 0.07 * ((i * 2 + j) % 3), foot - 0.01),
              b.p.gem,
              x,
              foot,
              z,
              g: g,
              foot: false,
              lit: true,
            );
          }
        }
      }
  }
  if (under >= 0.02) _platformBlock(b, s, foot, under);
  if (!s.hung) return;
  _platformChains(b, s);
}

/// The block under a thick platform's deck (a crusher's weight), from
/// [foot] down by [h]: courses of what it is made of, set in a little,
/// with a band of trim round its foot.
void _platformBlock(_W b, PlatformBuild s, double foot, double h) {
  const g = 'platform', inset = 0.06;
  final w = s.width - 2 * inset, d = s.depth - 2 * inset;
  final band = math.min(0.14, h / 3);
  final (xs, bw) = _cut(w, 1);
  final (zs, bd) = _cut(d, 1);
  final (ys, bh) = _cut(h - band, 0.6);
  for (final (i, x) in xs.indexed) {
    for (final (j, z) in zs.indexed) {
      for (final (r, y) in ys.indexed) {
        final at = foot - (h - band) / 2 + y;
        switch (s.made) {
          case PlatformMade.boards:
            b.wood(
              bw,
              bh,
              bd,
              x,
              at,
              z,
              g: g,
              c: _shade(b.p.wood, (i + j + r).isEven ? 0.95 : 0.8),
            );
          case PlatformMade.grid:
            b.metal(
              bw,
              bh,
              bd,
              x,
              at,
              z,
              g: g,
              c: (i + j + r).isEven ? b.p.metal : b.p.metalDk,
            );
          case PlatformMade.stone || PlatformMade.magic:
            b.stone(
              bw,
              bh,
              bd,
              x,
              at,
              z,
              g: g,
              c: (i + j + r).isEven ? b.p.stone : b.p.stoneDk,
            );
        }
      }
    }
  }
  final y = foot - h + band / 2;
  final (kx, kw) = _cut(s.width, 1);
  final (kz, kd) = _cut(s.depth, 1);
  for (final x in kx) {
    for (final z in kz) {
      b.trim(kw, band, kd, x, y, z, g: g);
    }
  }
}

/// A hung platform's chains, and what they hang from: plates on the
/// ceiling, or a bar on two posts at the ends of its footprint.
void _platformChains(_W b, PlatformBuild s) {
  final at = s.chainAt, high = s.pivot;
  final low = s.top + s.up;
  for (final (i, e) in const [(0, -1.0), (1, 1.0)]) {
    final z = e * at;
    // (An eye on the platform; a bridge's chains stay up, empty, when it
    // is let go.)
    b.metal(
      0.14,
      0.07,
      0.12,
      0,
      s.top + 0.035,
      z,
      g: 'platform',
      c: b.p.metalDk,
    );
    final (links, each) = _cut(high - low - 0.09, 0.13);
    for (final (j, y) in links.indexed) {
      b.metal(
        j.isEven ? 0.07 : 0.028,
        each + 0.012,
        j.isEven ? 0.028 : 0.07,
        0,
        (high + low + 0.05) / 2 + y,
        z,
        g: s.swings ? 'chain$i' : 'body',
        c: b.p.metalDk,
      );
    }
    if (s.ceiling) {
      b.metal(0.26, 0.04, 0.26, 0, high - 0.02, z);
    }
  }
  if (s.ceiling) return;
  final post = s.room / 2 - 0.08;
  for (final e in const [-1.0, 1.0]) {
    final (ys, h) = _cut(high - 0.16, 1);
    for (final y in ys) {
      b.metal(0.12, h, 0.12, 0, 0.08 + (high - 0.16) / 2 + y, e * post);
    }
    b.stone(0.5, 0.08, 0.16, 0, 0.04, e * post, c: b.p.stoneDk);
  }
  final (zs, bar) = _cut(s.room, 1);
  for (final z in zs) {
    b.trim(0.14, 0.16, bar, 0, high, z);
  }
}

/// [c] [k] times as bright.
int _shade(int c, double k) {
  int at(int s) => (((c >> s) & 0xFF) * k).round().clamp(0, 255) << s;
  return 0xFF000000 | at(16) | at(8) | at(0);
}

/// A slab [h] thick, its top at [top], with the corners [outline] (x, z;
/// none turning inward).
void _prism(
  _W b,
  List<(double, double)> outline,
  double top,
  double h,
  int c, {
  String? tex,
  bool lit = false,
}) {
  var area = 0.0;
  for (var i = 0; i < outline.length; i++) {
    final (x0, z0) = outline[i];
    final (x1, z1) = outline[(i + 1) % outline.length];
    area += z0 * x1 - x0 * z1;
  }
  final o = area < 0 ? outline.reversed.toList() : outline;
  final m = MeshBuilder();
  for (final up in const [1.0, -1.0]) {
    final y = up > 0 ? top : top - h;
    final at = [for (final (x, z) in o) m.vertex(x, y, z, 0, up, 0, x, z)];
    for (var i = 1; i + 1 < at.length; i++) {
      up > 0
          ? m.triangle(at[0], at[i], at[i + 1])
          : m.triangle(at[0], at[i + 1], at[i]);
    }
  }
  for (var i = 0; i < o.length; i++) {
    final (x0, z0) = o[i];
    final (x1, z1) = o[(i + 1) % o.length];
    if ((x1 - x0).abs() + (z1 - z0).abs() < 1e-4) continue;
    m.grid([x0, top - h, z0], [x1 - x0, 0, z1 - z0], [0, h, 0], 1, 1);
  }
  b._add('platform', m.build(), c, Matrix4.identity(), tex: tex, lit: lit);
}

/// A ring from [r0] to [r1] round the middle ([r0] 0: a whole disc), in
/// [n] pieces, each its own colour ([c]).
void _ring(
  _W b,
  double r0,
  double r1,
  int n,
  double top,
  double h,
  int Function(int i) c, {
  String? tex,
  bool lit = false,
}) {
  (double, double) at(double r, int i) {
    final a = 2 * math.pi * i / n;
    return (r * math.sin(a), r * math.cos(a));
  }

  for (var i = 0; i < n; i++) {
    _prism(
      b,
      [
        if (r0 > 0) ...[at(r0, i + 1), at(r0, i)] else (0, 0),
        at(r1, i),
        at(r1, i + 1),
      ],
      top,
      h,
      c(i),
      tex: tex,
      lit: lit,
    );
  }
}

/// A round platform's deck and the block under it: the same four
/// constructions as [_platform]'s.
void _platformRound(_W b, PlatformBuild s, double foot, double under) {
  final r = s.width / 2, top = s.top, deck = s.made.thick;
  // (Its rim's pieces, about half a metre each.)
  final n = (r * math.pi).round().clamp(4, 8) * 4;
  double half(double at) => math.sqrt(math.max(0, r * r - at * at));
  // (Stones in rings round a middle one.)
  void stones(double out, List<int> tones) {
    final mid = math.min(out * 0.4, 0.5);
    final rings = math.max(1, ((out - mid) / 0.8).round());
    final each = (out - mid) / rings;
    _ring(b, 0, mid, n, top - 0.004, deck, (_) => tones[0], tex: b.p.stoneTex);
    for (var k = 0; k < rings; k++) {
      _ring(
        b,
        mid + k * each,
        mid + (k + 1) * each,
        n,
        top - 0.004,
        deck,
        (i) => tones[(i ~/ (n ~/ 8) + k) % tones.length],
        tex: b.p.stoneTex,
      );
    }
  }

  switch (s.made) {
    case PlatformMade.stone:
      stones(r - 0.11, [b.p.stoneLt, b.p.stone, b.p.stoneDk, b.p.stone]);
      _ring(b, r - 0.12, r, n, top, deck, (_) => b.p.trim, tex: b.p.trimTex);
    case PlatformMade.boards:
      const plank = 0.06, bearer = 0.12;
      final (zs, each) = _cut(2 * r, 0.25);
      final tones = [b.p.wood, _shade(b.p.wood, 0.88), _shade(b.p.wood, 1.1)];
      for (final (j, z) in zs.indexed) {
        final z0 = z - each / 2 + 0.0075, z1 = z + each / 2 - 0.0075;
        final h0 = half(z0), h1 = half(z1);
        final inner = math.min(h0, h1), c = tones[j * 2 % 3];
        final (xs, long) = _cut(2 * inner, 1.2);
        for (final (i, x) in xs.indexed) {
          b.wood(
            long,
            plank,
            z1 - z0,
            x,
            top - plank / 2,
            z,
            g: 'platform',
            c: tones[(j * 2 + i) % 3],
          );
        }
        // (Its ends cut round.)
        for (final e in const [-1.0, 1.0]) {
          _prism(
            b,
            [
              (e * inner, z0),
              (e * inner, z1),
              h1 > h0 ? (e * h1, z1) : (e * h0, z0),
            ],
            top,
            plank,
            c,
            tex: b.p.woodTex,
          );
        }
      }
      // (An iron hoop round the bearers.)
      _ring(
        b,
        r - 0.07,
        r - 0.01,
        n,
        top - plank,
        0.05,
        (_) => b.p.metal,
        tex: b.p.metalTex,
      );
      final count = math.max(2, (2 * r / 1.5).round());
      for (var i = 0; i < count; i++) {
        final x = (i / (count - 1) - 0.5) * r * 1.3;
        final (bz, bl) = _cut(2 * half(x.abs() + 0.07) - 0.16, 1.5);
        for (final z in bz) {
          b.wood(
            0.14,
            bearer,
            bl,
            x,
            top - plank - bearer / 2,
            z,
            g: 'platform',
            c: _shade(b.p.wood, 0.7),
          );
        }
      }
    case PlatformMade.grid:
      const rim = 0.1;
      // (Its rim painted and bare by quarters.)
      bool painted(int i) => (i ~/ (n ~/ 4)).isEven;
      _ring(
        b,
        r - rim,
        r,
        n,
        top,
        deck,
        (i) => painted(i) ? b.p.trim : b.p.metal,
        tex: b.p.metalTex,
      );
      double inside(double at) =>
          math.sqrt(math.max(0, (r - 0.06) * (r - 0.06) - at * at));
      final (bars, _) = _cut(2 * (r - rim), 0.17);
      for (final z in bars) {
        final (xs, long) = _cut(2 * inside(z.abs() + 0.04), 1.5);
        for (final x in xs) {
          b.metal(long, 0.04, 0.08, x, top - 0.022, z, g: 'platform');
        }
      }
      final (ribs, _) = _cut(2 * (r - rim), 0.5);
      for (final x in ribs) {
        final (zs, deep) = _cut(2 * inside(x.abs() + 0.025), 1);
        for (final z in zs) {
          b.metal(
            0.05,
            0.05,
            deep,
            x,
            top - 0.068,
            z,
            g: 'platform',
            c: b.p.metalDk,
          );
        }
      }
    case PlatformMade.magic:
      stones(r - 0.07, [b.p.stoneLt]);
      _ring(b, r - 0.08, r, n, top, deck, (_) => b.p.metal, tex: b.p.metalTex);
      _ring(
        b,
        r - 0.27,
        r - 0.22,
        n,
        top + 0.006,
        0.012,
        (_) => b.p.glow,
        lit: true,
      );
      if (under < 0.02) {
        final (cs, _) = _cut(2 * r - 0.3, 0.8);
        for (final (i, x) in cs.indexed) {
          for (final (j, z) in cs.indexed) {
            if (x * x + z * z > (r - 0.15) * (r - 0.15)) continue;
            b.taper(
              0.11,
              0,
              -math.min(0.16 + 0.07 * ((i * 2 + j) % 3), foot - 0.01),
              b.p.gem,
              x,
              foot,
              z,
              g: 'platform',
              foot: false,
              lit: true,
            );
          }
        }
      }
  }
  if (under < 0.02) return;
  // (The block under it: courses, and a band round its foot.)
  final (c, tex) = switch (s.made) {
    PlatformMade.boards => (b.p.wood, b.p.woodTex),
    PlatformMade.grid => (b.p.metal, b.p.metalTex),
    _ => (b.p.stone, b.p.stoneTex),
  };
  final band = math.min(0.14, under / 3), body = under - band;
  final courses = math.max(1, (body / 0.6).round());
  for (var k = 0; k < courses; k++) {
    _ring(
      b,
      0,
      r - 0.06,
      n,
      foot - body * k / courses,
      body / courses,
      (i) => (i ~/ 2 + k).isEven ? c : _shade(c, 0.82),
      tex: tex,
    );
  }
  _ring(b, 0, r, n, foot - body, band, (_) => b.p.trim, tex: b.p.trimTex);
}
