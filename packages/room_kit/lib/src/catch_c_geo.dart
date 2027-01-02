/// Shapes and moves shared by the keepsake catching things
/// (catch_batch_c.dart): outlines pushed up from the table, shallow
/// trays and their lids, lathes standing up, and the moves of a thing
/// with a hinged lid ([lidClips]).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart';
import 'catalogue.dart';
import 'catch_things.dart';
import 'photo_tiles.dart' show photoTexId;

const ccSmall = TexMap(0.05, 0.05);

/// Local z up (an outline drawn in plan: x right, y toward the back).
final _up = Matrix4.rotationX(-math.pi / 2);

/// Local z down (x right, y toward the front).
final _down = Matrix4.rotationX(math.pi / 2);

/// A plan outline (x, z) as [_up]'s local one.
List<AgP> _planUp(List<AgP> o) => [for (final (x, z) in o) (x, -z)];

/// Adds shapes to a [ShapeKit] with a colour and a photo tile.
class Ck {
  Ck(this.k);
  final ShapeKit k;

  void geo(
    AgGeo g,
    int c,
    String? tile, {
    String group = 'body',
    bool inside = false,
    Matrix4? m,
  }) => k.mesh(
    g.build(m ?? Matrix4.identity()),
    c,
    group: group,
    tex: tile == null ? null : photoTexId(tile),
    map: tile == null ? null : const TexMap.mesh(),
    inside: inside,
  );

  void box(
    double w,
    double h,
    double d,
    int c,
    String? tile,
    double x,
    double y,
    double z, {
    String group = 'body',
    bool inside = false,
    double turnX = 0,
    double turnY = 0,
    double turnZ = 0,
  }) => k.box(
    w,
    h,
    d,
    c,
    x,
    y,
    z,
    group: group,
    inside: inside,
    turnX: turnX,
    turnY: turnY,
    turnZ: turnZ,
    tex: tile == null ? null : photoTexId(tile),
    map: ccSmall,
  );

  /// Plan outline [plan] (x, z) pushed up from [y0] to [y1], its top
  /// edge bevelled ([down]: built upside down, the bevel underneath).
  void slab(
    List<AgP> plan,
    double y0,
    double y1,
    int c,
    String? tile, {
    String group = 'body',
    bool inside = false,
    double bevel = 0,
    bool down = false,
    Matrix4? m,
  }) => geo(
    down
        ? agPrism(plan, -y1, -y0, bevel: bevel, back: true, rep: 0.05)
        : agPrism(_planUp(plan), y0, y1, bevel: bevel, back: true, rep: 0.05),
    c,
    tile,
    group: group,
    inside: inside,
    m: (m ?? Matrix4.identity()) * (down ? _down : _up),
  );

  /// A shallow tray of plan [plan]: a floor [floor] thick from [y0], a
  /// wall [wall] thick up to [y1]. [lid]: upside down, the roof at [y1]
  /// and the wall down to [y0].
  void tray(
    List<AgP> plan,
    double y0,
    double y1,
    double wall,
    double floor,
    int c,
    String? tile, {
    String group = 'body',
    bool lid = false,
    double bevel = 0,
    Matrix4? m,
  }) {
    final t = (m ?? Matrix4.identity()) * (lid ? _down : _up);
    final o = agCcw(lid ? plan : _planUp(plan));
    final inner = agInset(o, wall);
    if (lid) {
      geo(
        agPrism(o, -y1, -(y1 - floor), back: true, rep: 0.05),
        c,
        tile,
        group: group,
        m: t,
      );
      geo(
        agRing(o, inner, -(y1 - floor), -(y1 - floor), -y0, rep: 0.05),
        c,
        tile,
        group: group,
        m: t,
      );
    } else {
      geo(
        agPrism(o, y0, y0 + floor, back: true, rep: 0.05),
        c,
        tile,
        group: group,
        m: t,
      );
      geo(
        agRing(o, inner, y0 + floor, y0 + floor, y1, rep: 0.05),
        c,
        tile,
        group: group,
        m: t,
      );
    }
  }

  /// A raised rim between [plan] and the same [band] in, from [y0] up to
  /// [y1] (its inside wall down to [yIn]).
  void rim(
    List<AgP> plan,
    double band,
    double y0,
    double y1,
    int c,
    String? tile, {
    double? yIn,
    List<AgP>? innerPlan,
    String group = 'body',
    bool inside = false,
    bool down = false,
    Matrix4? m,
  }) {
    final o = agCcw(down ? plan : _planUp(plan));
    final i = innerPlan == null
        ? agInset(o, band)
        : agCcw(down ? innerPlan : _planUp(innerPlan));
    geo(
      down
          ? agRing(o, i, -y1, -(yIn ?? y1), -y0, rep: 0.05)
          : agRing(o, i, y0, yIn ?? y0, y1, rep: 0.05),
      c,
      tile,
      group: group,
      inside: inside,
      m: (m ?? Matrix4.identity()) * (down ? _down : _up),
    );
  }

  /// A lathe standing up at ([x], [z]): [profile] of (y, r) from the
  /// bottom up (and back down inside, for a hollow one), [seg] sides.
  void lathe(
    List<AgP> profile,
    int c,
    String? tile, {
    int seg = 8,
    double x = 0,
    double z = 0,
    double a0 = 0,
    String group = 'body',
    bool inside = false,
    Matrix4? m,
  }) => geo(
    agLathe(profile, seg: seg, rep: 0.05, a0: a0),
    c,
    tile,
    group: group,
    inside: inside,
    m: (m ?? Matrix4.identity()) * Matrix4.translation(Vector3(x, 0, z)) * _up,
  );

  /// A tube of radius [r] along [path].
  void tube(
    List<Vector3> path,
    double r,
    int c,
    String? tile, {
    double? r2,
    int sides = 5,
    Vector3? up,
    String group = 'body',
    bool inside = false,
    Matrix4? m,
  }) => geo(
    agTube(path, r, r2: r2, sides: sides, up: up, rep: 0.05),
    c,
    tile,
    group: group,
    inside: inside,
    m: m,
  );

  /// An outline (x, y) facing +z pushed out from [z0] to [z1].
  void plate(
    List<AgP> o,
    double z0,
    double z1,
    int c,
    String? tile, {
    String group = 'body',
    bool inside = false,
    double bevel = 0,
    Matrix4? m,
  }) => geo(
    agPrism(o, z0, z1, bevel: bevel, back: true, rep: 0.05),
    c,
    tile,
    group: group,
    inside: inside,
    m: m,
  );
}

/// A closed loop of [n] points of radius [r] round ([cx], [cy], [cz]) in
/// the plane of [ax] and [ay], for [Ck.tube] (its last point its first).
List<Vector3> ccLoop(
  Vector3 centre,
  Vector3 ax,
  Vector3 ay,
  double r, {
  int n = 8,
  double? r2,
}) => [
  for (var i = 0; i <= n; i++)
    centre +
        ax * (r * math.cos(2 * math.pi * i / n)) +
        ay * ((r2 ?? r) * math.sin(2 * math.pi * i / n)),
];

/// A regular polygon in plan, [n] sides, a flat side to the front.
List<AgP> ccPoly(double rx, double rz, int n, {double cx = 0, double cz = 0}) =>
    [
      for (var i = 0; i < n; i++)
        (
          cx + rx * math.cos(2 * math.pi * (i + 0.5) / n),
          cz + rz * math.sin(2 * math.pi * (i + 0.5) / n),
        ),
    ];

// ---------------------------------------------------------------- moves

CatchKey ck(
  double t, {
  double? o,
  List<double>? at,
  List<double>? turn,
  bool e = false,
}) => CatchKey(t, open: o, at: at, turn: turn, ease: e);

/// The moves of a thing with a hinged [lid], but for its shakes
/// ([shakes]: its own three).
///
/// [before]: parts that must flip out of the way first (a latch, a
/// strap); [after]: parts that stand up once the lid is open (a pop-up).
/// [slow]: times everything by it (a heavier lid). [u]: its size, metres
/// (how far it hops). [thrown]: tumbles in and lands, else is set down.
/// [heldTracks]: what its parts do in the hand; [spin]: degrees it
/// turns about y and z when thrown. [leanOut]: how it tips (degrees
/// about x, then z) to let the creature out.
List<CatchClip> lidClips({
  required String lid,
  required List<CatchClip> shakes,
  List<String> before = const [],
  List<String> after = const [],
  double slow = 1,
  double u = 0.05,
  bool thrown = true,
  Map<String, List<CatchKey>> heldTracks = const {},
  List<double> spin = const [540, -720],
  List<double> leanOut = const [-10, 0],
  double lidBurst = 1.2,
  double afterBurst = 1.1,
}) {
  double s(double t) => t * slow;
  final hop = u * 0.5;
  return [
    CatchClip(catchHeld, 1.6, {
      catchBody: [
        ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
        ck(0.8, at: [0, u * 0.04, 0], turn: [2, 0, 3], e: true),
        ck(1.6, at: [0, 0, 0], turn: [0, 0, 0], e: true),
      ],
      ...heldTracks,
    }, loop: true),
    if (thrown)
      CatchClip(
        catchThrown,
        s(0.85),
        {
          catchBody: [
            ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
            ck(s(0.6), at: [0, 0, 0], turn: [0, spin[0], spin[1]]),
            ck(s(0.68), at: [0, hop * 0.5, 0], turn: [6, spin[0], spin[1]]),
            ck(s(0.76), at: [0, 0, 0], turn: [-3, spin[0], spin[1]]),
            ck(s(0.85), at: [0, 0, 0], turn: [0, spin[0], spin[1]], e: true),
          ],
          lid: [
            ck(0, o: 0),
            ck(s(0.6), o: 0),
            ck(s(0.66), o: 0.07),
            ck(s(0.74), o: 0),
          ],
        },
        marks: {'land': s(0.6)},
      )
    else
      CatchClip(
        catchSetDown,
        s(0.9),
        {
          catchBody: [
            ck(0, at: [0, u * 1.1, 0], turn: [14, -25, 8]),
            ck(s(0.45), at: [0, u * 0.12, 0], turn: [8, -6, 4], e: true),
            ck(s(0.58), at: [0, 0, 0], turn: [-3, 0, -2]),
            ck(s(0.7), at: [0, u * 0.03, 0], turn: [2, 0, 1]),
            ck(s(0.9), at: [0, 0, 0], turn: [0, 0, 0], e: true),
          ],
          lid: [
            ck(0, o: 0),
            ck(s(0.58), o: 0),
            ck(s(0.64), o: 0.06),
            ck(s(0.72), o: 0),
          ],
        },
        marks: {'land': s(0.58)},
      ),
    CatchClip(catchOpen, s(0.6), {
      for (final b in before)
        b: [
          ck(0, o: 0),
          ck(s(0.04), o: -0.08),
          ck(s(0.14), o: 1.15),
          ck(s(0.22), o: 1),
        ],
      lid: [
        ck(0, o: 0),
        ck(s(before.isEmpty ? 0.02 : 0.14), o: 0),
        ck(s(before.isEmpty ? 0.1 : 0.2), o: -0.03),
        ck(s(0.4), o: 1.09, e: true),
        ck(s(0.5), o: 0.96),
        ck(s(0.6), o: 1, e: true),
      ],
      for (final a in after)
        a: [
          ck(0, o: 0),
          ck(s(0.3), o: 0),
          ck(s(0.48), o: 1.12, e: true),
          ck(s(0.6), o: 1, e: true),
        ],
      catchBody: [
        ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
        ck(s(0.1), at: [0, 0, 0], turn: [2, 0, 0]),
        ck(s(0.4), at: [0, hop * 0.12, 0], turn: [-4, 0, 0]),
        ck(s(0.6), at: [0, 0, 0], turn: [0, 0, 0], e: true),
      ],
    }),
    CatchClip(
      catchTakeIn,
      s(1.15),
      {
        for (final b in before)
          b: [
            ck(0, o: 1),
            ck(s(0.92), o: 1),
            ck(s(1.02), o: -0.1),
            ck(s(1.15), o: 0),
          ],
        lid: [
          ck(0, o: 1),
          ck(s(0.2), o: 1.04),
          ck(s(0.4), o: 0.97),
          ck(s(0.55), o: 1.06),
          ck(s(0.66), o: 1.1, e: true),
          ck(s(0.82), o: 0),
          ck(s(0.88), o: 0.09),
          ck(s(0.96), o: 0),
        ],
        for (final a in after)
          a: [
            ck(0, o: 1),
            ck(s(0.5), o: 1.06),
            ck(s(0.55), o: 1),
            ck(s(0.72), o: 0, e: true),
          ],
        catchBody: [
          ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(s(0.2), turn: [0, 0, 3]),
          ck(s(0.4), turn: [0, 0, -3]),
          ck(s(0.55), at: [0, 0, 0], turn: [-5, 0, 4]),
          ck(s(0.82), at: [0, 0, 0], turn: [4, 0, 0]),
          ck(s(0.9), at: [0, hop * 0.2, 0], turn: [-2, 0, 0]),
          ck(s(1.02), at: [0, 0, 0], turn: [0, 0, 0]),
          ck(s(1.15), at: [0, 0, 0], turn: [0, 0, 0]),
        ],
      },
      marks: {'in': s(0.55), 'snap': s(0.82)},
    ),
    ...shakes,
    CatchClip(
      catchHold,
      0.6,
      {
        lid: [ck(0, o: 0), ck(0.1, o: 0.07), ck(0.18, o: -0.02), ck(0.3, o: 0)],
        for (final b in before)
          b: [ck(0, o: 0), ck(0.12, o: 0.25), ck(0.2, o: -0.1), ck(0.32, o: 0)],
        catchBody: [
          ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(0.1, at: [0, hop * 0.1, 0], turn: [-2, 0, 0]),
          ck(0.18, at: [0, 0, 0], turn: [2, 0, 0]),
          ck(0.3, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(0.6, at: [0, 0, 0], turn: [0, 0, 0]),
        ],
      },
      marks: const {'snap': 0.18},
    ),
    CatchClip(
      catchBreakOpen,
      s(0.95),
      {
        for (final b in before)
          b: [
            ck(0, o: 0),
            ck(s(0.05), o: -0.1),
            ck(s(0.12), o: 1.4),
            ck(s(0.3), o: 1.1),
            ck(s(0.95), o: 1.2, e: true),
          ],
        lid: [
          ck(0, o: 0),
          ck(s(0.06), o: -0.04),
          ck(s(0.18), o: lidBurst + 0.12),
          ck(s(0.32), o: lidBurst - 0.18),
          ck(s(0.46), o: lidBurst + 0.04),
          ck(s(0.95), o: lidBurst, e: true),
        ],
        for (final a in after)
          a: [
            ck(0, o: 0),
            ck(s(0.1), o: 0),
            ck(s(0.2), o: afterBurst + 0.15),
            ck(s(0.34), o: afterBurst - 0.1),
            ck(s(0.95), o: afterBurst, e: true),
          ],
        catchBody: [
          ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(s(0.06), at: [0, 0, 0], turn: [3, 0, 0]),
          ck(s(0.2), at: [0, hop * 1.1, -u * 0.15], turn: [-16, 24, -8]),
          ck(s(0.4), at: [0, 0, -u * 0.25], turn: [-4, 40, 0]),
          ck(s(0.5), at: [0, hop * 0.25, -u * 0.28], turn: [3, 46, 2]),
          ck(s(0.62), at: [0, 0, -u * 0.3], turn: [0, 50, 0]),
          ck(s(0.95), at: [0, 0, -u * 0.3], turn: [0, 50, 0]),
        ],
      },
      marks: {'burst': s(0.12), 'out': s(0.2)},
    ),
    CatchClip(
      catchLetOut,
      s(1.45),
      {
        for (final b in before)
          b: [
            ck(0, o: 0),
            ck(s(0.1), o: 0),
            ck(s(0.3), o: 1, e: true),
            ck(s(1.45), o: 1),
          ],
        lid: [
          ck(0, o: 0),
          ck(s(0.3), o: 0),
          ck(s(0.5), o: 0.22, e: true),
          ck(s(0.64), o: 0.18),
          ck(s(0.9), o: 1.05, e: true),
          ck(s(1.05), o: 1, e: true),
          ck(s(1.45), o: 1),
        ],
        for (final a in after)
          a: [
            ck(0, o: 0),
            ck(s(0.7), o: 0),
            ck(s(0.86), o: 1.2),
            ck(s(0.96), o: 0.92),
            ck(s(1.06), o: 1.04),
            ck(s(1.16), o: 1),
            ck(s(1.45), o: 1),
          ],
        catchBody: [
          ck(0, at: [0, 0, 0], turn: [0, 0, 0]),
          ck(s(0.3), at: [0, 0, 0], turn: [0, 0, 0]),
          ck(
            s(0.64),
            at: [0, hop * 0.15, 0],
            turn: [leanOut[0] * 0.4, 0, leanOut[1] * 0.4],
            e: true,
          ),
          ck(
            s(0.9),
            at: [0, hop * 0.3, 0],
            turn: [leanOut[0], 0, leanOut[1]],
            e: true,
          ),
          ck(
            s(1.0),
            at: [0, hop * 0.36, 0],
            turn: [leanOut[0] * 1.25, 0, leanOut[1] * 1.25],
          ),
          ck(s(1.45), at: [0, 0, 0], turn: [0, 0, 0], e: true),
        ],
      },
      marks: {'out': s(0.9)},
    ),
  ];
}

/// A part chattering: out to [by] and back [n] times from [t0], every
/// [gap] seconds, each smaller.
List<CatchKey> ccChatter(
  double t0,
  int n,
  double by, {
  double gap = 0.1,
  double fade = 0.7,
}) => [
  ck(0, o: 0),
  if (t0 > 0) ck(t0, o: 0),
  for (var i = 0; i < n; i++) ...[
    ck(t0 + gap * (i + 0.5), o: by * math.pow(fade, i)),
    ck(t0 + gap * (i + 1), o: 0),
  ],
];
