/// Cheeses as a few plain models ([cheeseObjects]), from the owner's
/// photos: a wheel with a wedge cut out, a loose wedge, a whole wheel
/// lying flat and a whole wheel standing on its edge.
///
/// Their options: the look (the rind and the paste together, as the
/// pictures in cheese_art.dart: orange rind, black wax, red wax, woven
/// rind, pepper flecked and a hard cheese drum: [cheeseLookNames]) and
/// the colourway, which turns the rind another colour (green wax, a
/// wine-soaked purple, an ash-grey coat, gold wax) and keeps the paste
/// ([cheeseSlots], [cheeseColourways]: colourways.dart reads them). No
/// words or marks: the pressed patterns are plain dots, rays and weave.
///
/// True size: a wheel 240 mm across and 100 mm tall, its side bulging a
/// little and its edges rounded; the wedge a sixth of it (60°), the cut
/// one missing that sixth. The cut faces show the rind as a 3 mm band
/// round the paste. Lying wheels and the wedge stand on y = 0 with their
/// bottoms left out; the wheel on its edge is closed all round and
/// touches the floor along its bulge.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'audio_geo.dart' show AgGeo, AgP, agTop;
import 'catalogue.dart';
import 'cheese_art.dart';
import 'colourways.dart';

/// The parts are white: the pictures carry the colour.
const _pic = 0xFFFFFFFF;

/// The paste's tint (white too, kept out of the rind's slot).
const _pasteTint = 0xFFFEFEFE;

const _r = 0.12, _h = 0.10, _rind = 0.003, _rep = 0.04;

/// The paste's pictures repeat every 80 mm (the rind's every 40).
const _pasteRep = 0.08;

/// The side's profile: (radius, height), bottom to top.
const _prof = [
  (_r - 0.007, 0.0),
  (_r - 0.002, 0.003),
  (_r, 0.010),
  (_r + 0.003, 0.05),
  (_r, 0.090),
  (_r - 0.002, 0.097),
  (_r - 0.007, _h),
];

/// The pieces of a cheese: rind side, rind top (and bottom) and paste.
class _Cheese {
  final side = AgGeo(), top = AgGeo(), paste = AgGeo();
}

Vector3 _at(double t, double r, double y) =>
    Vector3(r * math.cos(t), y, r * math.sin(t));

/// The side between angles [a0] and [a1] in [n] steps, the top over it
/// (a fan from the middle) and, if [bottom], the bottom too.
void _wheel(_Cheese c, double a0, double a1, int n, {bool bottom = false}) {
  AgP planar(Vector3 v) => ((v.x + _r) / (2 * _r), (v.z + _r) / (2 * _r));
  for (var i = 0; i < n; i++) {
    final t0 = a0 + (a1 - a0) * i / n, t1 = a0 + (a1 - a0) * (i + 1) / n;
    final tm = (t0 + t1) / 2;
    final out = Vector3(math.cos(tm), 0, math.sin(tm));
    final u0 = t0 * _r / _rep, u1 = t1 * _r / _rep;
    for (var j = 0; j + 1 < _prof.length; j++) {
      final (ra, ya) = _prof[j];
      final (rb, yb) = _prof[j + 1];
      c.side.quad(
        _at(t0, ra, ya),
        _at(t1, ra, ya),
        _at(t1, rb, yb),
        _at(t0, rb, yb),
        (u0, (_h - ya) / _rep),
        (u1, (_h - ya) / _rep),
        (u1, (_h - yb) / _rep),
        (u0, (_h - yb) / _rep),
        out,
      );
    }
    for (final (y, r, dir) in [
      (_h, _prof.last.$1, 1.0),
      if (bottom) (0.0, _prof.first.$1, -1.0),
    ]) {
      final m = Vector3(0, y, 0);
      final a = _at(t0, r, y), b = _at(t1, r, y);
      c.top.tri(m, a, b, planar(m), planar(a), planar(b), Vector3(0, dir, 0));
    }
  }
}

/// A cut face at angle [t], facing [side] (+1: toward larger angles):
/// the rind as a band round the outside, top and bottom, the paste
/// inside it.
void _cut(_Cheese c, double t, double side) {
  final d = Vector3(math.cos(t), 0, math.sin(t));
  final out = Vector3(-math.sin(t), 0, math.cos(t)) * side;
  Vector3 p(double r, double y) => d * r + Vector3(0, y, 0);
  AgP uv(double r, double y) => (r / _rep, (_h - y) / _rep);
  AgP puv(double r, double y) => (r / _pasteRep, (_h - y) / _pasteRep);
  final inner = [
    for (final (r, y) in _prof) (r - _rind, y.clamp(_rind, _h - _rind)),
  ];
  void quad(AgGeo g, List<(double, double)> q) => g.quad(
    p(q[0].$1, q[0].$2),
    p(q[1].$1, q[1].$2),
    p(q[2].$1, q[2].$2),
    p(q[3].$1, q[3].$2),
    uv(q[0].$1, q[0].$2),
    uv(q[1].$1, q[1].$2),
    uv(q[2].$1, q[2].$2),
    uv(q[3].$1, q[3].$2),
    out,
  );
  // (The band round the side.)
  for (var j = 0; j + 1 < _prof.length; j++) {
    quad(c.side, [_prof[j], _prof[j + 1], inner[j + 1], inner[j]]);
  }
  // (Across the top and the bottom to the middle.)
  quad(c.side, [_prof.last, (0, _h), (0, _h - _rind), inner.last]);
  quad(c.side, [_prof.first, (0, 0), (0, _rind), inner.first]);
  // (The paste: convex, a fan.)
  final poly = [(0.0, _rind), ...inner, (0.0, _h - _rind)];
  for (var i = 1; i + 1 < poly.length; i++) {
    final (ar, ay) = poly[0];
    final (br, by) = poly[i];
    final (cr, cy) = poly[i + 1];
    c.paste.tri(
      p(ar, ay),
      p(br, by),
      p(cr, cy),
      puv(ar, ay),
      puv(br, by),
      puv(cr, cy),
      out,
    );
  }
}

/// The rind's pictures in each look, then the paste's.
final _sides = [for (final l in cheeseLookPics) l.$1];
final _tops = [for (final l in cheeseLookPics) l.$2];
final _pastes = [for (final l in cheeseLookPics) l.$3];

void _add(ShapeKit k, _Cheese c, Matrix4 m) {
  for (final (g, texes, tint) in [
    (c.side, _sides, _pic),
    (c.top, _tops, _pic),
    (c.paste, _pastes, _pasteTint),
  ]) {
    if (g.tris.isEmpty) continue;
    k.mesh(
      g.build(m),
      tint,
      tex: texes[0],
      alt: texes[1],
      looks: texes.sublist(2),
      map: const TexMap.mesh(),
    );
  }
}

/// A sixth (60°) of the wheel.
const _gap = math.pi / 3;

/// The wheel with a wedge cut out, the gap toward the front right.
void _wheelCut(ShapeKit k) {
  const t1 = math.pi / 2 - 0.85, t2 = t1 + _gap;
  final c = _Cheese();
  _wheel(c, t2, t1 + 2 * math.pi, 34);
  _cut(c, t2, -1);
  _cut(c, t1, 1);
  _add(k, c, Matrix4.identity());
}

/// The loose wedge, standing as it stood in the wheel, its point to the
/// left, centred on its spot.
void _wedge(ShapeKit k) {
  final c = _Cheese();
  _wheel(c, -_gap / 2, _gap / 2, 8);
  _cut(c, -_gap / 2, -1);
  _cut(c, _gap / 2, 1);
  final m =
      Matrix4.rotationY(0.35) *
      Matrix4.translation(Vector3(-(_r + 0.003) / 2, 0, 0));
  _add(k, c, m);
}

/// The whole wheel lying flat.
void _wheelFlat(ShapeKit k) {
  final c = _Cheese();
  _wheel(c, 0, 2 * math.pi, 40);
  _add(k, c, Matrix4.identity());
}

/// The whole wheel standing on its edge, its faces to the front and
/// back.
void _wheelEdge(ShapeKit k) {
  final c = _Cheese();
  _wheel(c, 0, 2 * math.pi, 40, bottom: true);
  // (Turned so two points of the bulge rest on the floor together.)
  const step = 2 * math.pi / 40;
  final m =
      Matrix4.translation(Vector3(0, (_r + 0.003) * math.cos(step / 2), 0)) *
      Matrix4.rotationX(math.pi / 2) *
      Matrix4.rotationY(math.pi / 2 + step / 2) *
      Matrix4.translation(Vector3(0, -_h / 2, 0));
  _add(k, c, m);
}

// ------------------------------------------------------------ catalogue

RoomObjectType _type(String id, String label, void Function(ShapeKit k) f) =>
    RoomObjectType(
      id,
      label,
      'Small things',
      1,
      1,
      agTop(f),
      f,
      small: true,
      tags: RoomTags(
        swap: cheeseLookNames[1],
        looks: cheeseLookNames.sublist(2),
      ),
    );

/// The cheeses.
final cheeseObjects = <RoomObjectType>[
  _type('chWheelCut', 'Cheese wheel, wedge cut out', _wheelCut),
  _type('chWedge', 'Cheese wedge', _wedge),
  _type('chWheel', 'Cheese wheel', _wheelFlat),
  _type('chWheelEdge', 'Cheese wheel on its edge', _wheelEdge),
];

/// Their one slot: the rind (`body`, every look's rind pictures).
final cheeseSlots = <String, List<ColourSlot>>{
  for (final t in cheeseObjects)
    t.id: [
      ColourSlot('body', const [_pic], textures: {..._sides, ..._tops}),
    ],
};

/// Their colourways: the rind turned another colour, the paste kept.
final cheeseColourways = <String, List<RoomColourway>>{
  for (final t in cheeseObjects)
    t.id: const [
      RoomColourway('greenWax', 'Green wax', colours: {'body': 0xFF3C8C3A}),
      RoomColourway('wine', 'Wine purple', colours: {'body': 0xFF6E2C62}),
      RoomColourway('ash', 'Ash grey', colours: {'body': 0xFF5A5A60}),
      RoomColourway('goldWax', 'Gold wax', colours: {'body': 0xFFE0B020}),
    ],
};
