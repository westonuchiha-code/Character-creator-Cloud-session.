/// What batch A's catching things are built with ([Ct]): textured boxes,
/// shaped pieces (audio_geo.dart's outlines, rings and lathes), clear
/// plastic that is clear in a thing's own look, and the moves they share.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart';
import 'catalogue.dart';
import 'catch_things.dart';
import 'photo_tiles.dart' show photoTexId;

/// A builder on a [ShapeKit], every picture at hand size.
class Ct {
  Ct(this.k);
  final ShapeKit k;
  static const map = TexMap(0.05, 0.05);
  static const rep = 0.05;

  void box(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z, {
    String group = 'body',
    String? tex,
    double turnX = 0,
    double turnY = 0,
    double turnZ = 0,
    bool inside = false,
  }) => k.box(
    w,
    h,
    d,
    c,
    x,
    y,
    z,
    group: group,
    turnX: turnX,
    turnY: turnY,
    turnZ: turnZ,
    tex: tex == null ? null : photoTexId(tex),
    map: map,
    inside: inside,
  );

  /// A shaped piece, built facing +z and placed by [m].
  void geo(
    AgGeo g,
    int c, {
    Matrix4? m,
    String group = 'body',
    String? tex,
    bool inside = false,
  }) => k.mesh(
    g.build(m ?? Matrix4.identity()),
    c,
    group: group,
    tex: tex == null ? null : photoTexId(tex),
    map: tex == null ? null : const TexMap.mesh(),
    inside: inside,
  );

  /// A box of clear plastic in the thing's own look (tinted [c], which
  /// must be in no colour slot to stay clear in every colourway).
  void clearBox(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z, {
    String group = 'clear',
    double turnX = 0,
  }) => k.parts.add(
    ShapePart(
      group,
      boxMesh(w, h, d),
      c,
      Matrix4.compose(
        Vector3(x, y, z),
        Quaternion.axisAngle(Vector3(1, 0, 0), turnX),
        Vector3.all(1),
      ),
      half: Vector3(w / 2, h / 2, d / 2),
      clear: group != 'clear',
    ),
  );

  /// A shaped piece of clear plastic in the thing's own look.
  void clearGeo(AgGeo g, int c, {Matrix4? m, String group = 'clear'}) =>
      k.parts.add(
        ShapePart(
          group,
          g.build(m ?? Matrix4.identity()),
          c,
          Matrix4.identity(),
          clear: group != 'clear',
        ),
      );

  /// A round stud or disc facing +z from [z0] to [z1] (closed behind).
  void disc(
    double x,
    double y,
    double r,
    double z0,
    double z1,
    int c, {
    int seg = 10,
    double bevel = 0,
    Matrix4? m,
    String group = 'body',
    String? tex,
    bool inside = false,
  }) => geo(
    agPrism(
      agCircle(x, y, r, seg: seg),
      z0,
      z1,
      bevel: bevel,
      back: true,
      rep: rep,
    ),
    c,
    m: m,
    group: group,
    tex: tex,
    inside: inside,
  );
}

/// A cap over [o] at [z] facing back (-z): the closed back of a ring.
AgGeo ctBack(List<AgP> o, double z) {
  final g = AgGeo();
  agCap(g, agCcw(o), z, Vector3(0, 0, -1), null, Ct.rep);
  return g;
}

/// Both of [a] and [b].
AgGeo ctJoin(AgGeo a, AgGeo b) => AgGeo()
  ..tris.addAll(a.tris)
  ..tris.addAll(b.tris);

/// A solid with outline [o] from [z0] to [z1], closed at both ends.
AgGeo ctSolid(List<AgP> o, double z0, double z1, {double bevel = 0}) =>
    agPrism(o, z0, z1, bevel: bevel, back: true, rep: Ct.rep);

/// A plate with outline [outer] and a hole [inner] (point for point),
/// from [z0] to [z1], closed behind but for the hole's own depth
/// ([zIn]: how far down the hole's wall goes).
AgGeo ctHoled(
  List<AgP> outer,
  List<AgP> inner,
  double z0,
  double zIn,
  double z1,
) => agRing(outer, inner, z0, zIn, z1, rep: Ct.rep);

/// Facing up: local x right, local y back, local z up, at ([x], [y], [z]).
Matrix4 ctUp(double x, double y, double z) =>
    Matrix4.translation(Vector3(x, y, z)) * Matrix4.rotationX(-math.pi / 2);

/// Facing the back.
Matrix4 ctRear(double x, double y, double z) =>
    Matrix4.translation(Vector3(x, y, z)) * Matrix4.rotationY(math.pi);

/// Facing +x (right) or -x (left).
Matrix4 ctSide(double x, double y, double z, {bool left = false}) =>
    Matrix4.translation(Vector3(x, y, z)) *
    Matrix4.rotationY(left ? -math.pi / 2 : math.pi / 2);

/// In the hand: a slow breath.
CatchClip ctHeld({double lean = 3}) => CatchClip(catchHeld, 1.6, {
  catchBody: [
    const CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
    CatchKey(0.8, at: const [0, 0.002, 0], turn: [0, lean, lean], ease: true),
    const CatchKey(1.6, at: [0, 0, 0], turn: [0, 0, 0], ease: true),
  ],
}, loop: true);

/// Thrown: spun [spin] degrees (x, y, z) until it lands, a hop, a settle.
CatchClip ctThrown(List<double> spin, {double hop = 0.012, double slow = 1}) {
  double s(double t) => t * slow;
  return CatchClip(
    catchThrown,
    s(0.86),
    {
      catchBody: [
        const CatchKey(0, at: [0, 0, 0], turn: [0, 0, 0]),
        CatchKey(s(0.6), at: const [0, 0, 0], turn: spin),
        CatchKey(
          s(0.68),
          at: [0, hop, 0],
          turn: [spin[0], spin[1] + 8, spin[2]],
        ),
        CatchKey(s(0.76), at: const [0, 0, 0], turn: spin),
        CatchKey(s(0.8), at: [0, hop * 0.25, 0], turn: spin),
        CatchKey(s(0.86), at: const [0, 0, 0], turn: spin),
      ],
    },
    marks: {'land': s(0.6)},
  );
}

/// Set down: lowered from the hand, a press and a settle.
CatchClip ctSetDown({double slow = 1}) {
  double s(double t) => t * slow;
  return CatchClip(
    catchSetDown,
    s(0.9),
    {
      catchBody: [
        const CatchKey(0, at: [0, 0.05, 0], turn: [0, -30, 8]),
        CatchKey(s(0.5), at: const [0, 0.004, 0], turn: [0, 0, 3], ease: true),
        CatchKey(s(0.62), at: const [0, 0, 0], turn: [0, 0, -2]),
        CatchKey(s(0.74), at: const [0, 0.001, 0], turn: [0, 0, 1]),
        CatchKey(s(0.9), at: const [0, 0, 0], turn: [0, 0, 0], ease: true),
      ],
    },
    marks: {'land': s(0.62)},
  );
}
