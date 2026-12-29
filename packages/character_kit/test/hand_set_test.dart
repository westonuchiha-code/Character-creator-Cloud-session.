// The hand set (HandShape): each shape does what it is for, on both hands
// of every base (three frames at three sizes, both extreme sliders):
//  * the cup hand really holds what is put in it: every vape wand of the
//    Weapon Creator, on the hand's grip point as a game puts it there,
//    lies in the cup's C, on it and not through it;
//  * the grip closes round a bar on that same point, all but touching it;
//  * the pinch leaves room for a thin thing between its tip and its thumb;
//  * a flat and a clasped hand have their palm on one plane, and two
//    clasped hands meet on it;
//  * the names: the gesture hands are the optional ones, and what older
//    files called a shape still finds one.
import 'dart:math' as math;

import 'package:character_kit/facet.dart';
import 'package:character_kit/src/facet/body.dart' show buildHand;
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

import 'hand_bases.dart';

typedef _Tri = (Vector3, Vector3, Vector3);

List<_Tri> _triangles(Mesh m, Vector3 Function(Vector3) to) {
  Vector3 at(int c) {
    final i = m.indices[c] * 3;
    return to(Vector3(m.positions[i], m.positions[i + 1], m.positions[i + 2]));
  }

  return [
    for (var t = 0; t < m.triangleCount; t++)
      (at(t * 3), at(t * 3 + 1), at(t * 3 + 2)),
  ];
}

/// The hand [shape] on [side], from the point a fist closes round.
List<_Tri> _hand(FacetSpec s, double side, HandShape shape) {
  final b = FacetBuilder(Tex.page.toDouble());
  buildHand(b, s, side, shape: shape);
  final g = fistGrip(s, side);
  return _triangles(b.build().mesh, (p) => p - g);
}

/// Points all over [tris], [n] steps along each edge.
Iterable<Vector3> _all(List<_Tri> tris, [int n = 6]) sync* {
  for (final (a, b, c) in tris) {
    for (var i = 0; i <= n; i++) {
      for (var j = 0; i + j <= n; j++) {
        yield a * (i / n) + b * (j / n) + c * ((n - i - j) / n);
      }
    }
  }
}

/// How far along the ray from [p] along [d] each of [tris] it meets is.
Iterable<double> _along(List<_Tri> tris, Vector3 p, Vector3 d) sync* {
  for (final (a, b, c) in tris) {
    final e1 = b - a, e2 = c - a, h = d.cross(e2);
    final det = e1.dot(h);
    if (det.abs() < 1e-14) continue;
    final o = p - a, u = o.dot(h) / det, q = o.cross(e1);
    final v = d.dot(q) / det;
    if (u < 0 || v < 0 || u + v > 1) continue;
    final t = e2.dot(q) / det;
    if (t > 0) yield t;
  }
}

/// How far [p] is from the triangle [t].
double _off(Vector3 p, _Tri t) {
  final (a, b, c) = t;
  double edge(Vector3 a, Vector3 b) {
    final ab = b - a;
    final k = ((p - a).dot(ab) / math.max(ab.length2, 1e-18)).clamp(0.0, 1.0);
    return p.distanceTo(a + ab * k);
  }

  final n = (b - a).cross(c - a);
  if (n.length2 > 1e-18) {
    n.normalize();
    final q = p - n * (p - a).dot(n);
    if ((b - a).cross(q - a).dot(n) >= 0 &&
        (c - b).cross(q - b).dot(n) >= 0 &&
        (a - c).cross(q - c).dot(n) >= 0) {
      return (p - q).length;
    }
  }
  return math.min(edge(a, b), math.min(edge(b, c), edge(c, a)));
}

void main() {
  for (final (base, d) in handBases()) {
    final s = d.toSpec();

    test('$base: every wand lies in the cup, on it and not through it', () {
      final hand = _hand(s, -1, HandShape.cup);
      final k = weaponScale(s);
      final m = Matrix4.compose(
        Vector3.zero(),
        Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat),
        Vector3.all(k),
      );
      // (the way out of the C: the finger tips' reach from the palm)
      final tips = hand
          .expand((t) => [t.$1, t.$2, t.$3])
          .where((p) => p.y < 0)
          .map((p) => p.x)
          .reduce(math.max);
      for (final type in weaponTypesOf(WeaponKind.vape)) {
        final near = [
          for (final p in _all(
            _triangles(
              buildWeaponModel(WeaponDesign(type.id))!.mesh,
              m.transformed3,
            ),
            4,
          ))
            if (p.z.abs() < s.handW * 0.5) p,
        ];
        expect(near, isNotEmpty, reason: '$base ${type.id}');
        var through = 0.0, nearest = 1.0, inMost = 1.0;
        for (final p in near) {
          final off = hand.map((t) => _off(p, t)).reduce(math.min);
          nearest = math.min(nearest, off);
          inMost = math.min(inMost, p.x);
          // (inside it: an odd number of faces on the way down, the hand
          // being closed but at the wrist)
          if (off > 0.001 &&
              _along(hand, p, Vector3(0.0113, -1, 0.0171)).length.isOdd) {
            through = math.max(through, off);
          }
        }
        expect(through, lessThan(0.003), reason: '$base ${type.id}: through');
        // (One mesh serves every hand, and a wand's size stops growing at a
        // hand 1.2 times the usual, so on the tallest extreme slider it
        // lies a little further off.)
        expect(
          nearest,
          lessThan(base == 'extreme, tall' ? 0.0105 : 0.0065),
          reason: '$base ${type.id}: off it',
        );
        expect(inMost, lessThan(tips), reason: '$base ${type.id}: out of it');
      }
    }, timeout: const Timeout(Duration(minutes: 5)));

    for (final (side, name) in const [(1.0, 'left'), (-1.0, 'right')]) {
      test('$base, $name hand: the grip closes round a bar', () {
        final r = gripBar(s.handW);
        final way = Vector3(0, -math.sin(swordSeat), math.cos(swordSeat));
        final round = <int>{};
        var least = 1.0;
        for (final p in _all(_hand(s, side, HandShape.grip), 12)) {
          final off = p - way * p.dot(way);
          least = math.min(least, off.length);
          if (off.length < r * 1.6) {
            final a = math.atan2(off.y, off.x * side);
            round.add(((a + math.pi) / (math.pi / 6)).floor() % 12);
          }
        }
        // Hollow for the bar, close to it, and most of the way round it.
        expect(least, greaterThan(r * 0.9));
        expect(least, lessThan(r * 1.15));
        expect(round.length, greaterThanOrEqualTo(10), reason: '$round');
      });

      test('$base, $name hand: the pinch holds a thin thing', () {
        // From the middle of what it holds, the tip one way and the thumb
        // the other, half the gap away, whatever the hand's size.
        final h = pinchHold(s, side);
        final at = h.at - fistGrip(s, side);
        final hand = _hand(s, side, HandShape.pinch);
        for (final way in [h.up, -h.up]) {
          final hits = _along(hand, at, way);
          expect(hits, isNotEmpty);
          expect(hits.reduce(math.min), closeTo(pinchGap / 2, 0.002));
        }
      });

      test('$base, $name hand: flat and clasped palms are one plane', () {
        final wrist = facetBindJoints(s)[side > 0 ? 'handL' : 'handR']!;
        final x = wrist.x - fistGrip(s, side).x;
        final plane = palmPlane(s.handW);
        double inward(Vector3 p) => (x - p.x) * side;
        for (final shape in const [HandShape.flat, HandShape.clasped]) {
          var most = -1.0, on = 0.0;
          for (final (a, b, c) in _hand(s, side, shape)) {
            most = math.max(most, [a, b, c].map(inward).reduce(math.max));
            if ([a, b, c].every((p) => (inward(p) - plane).abs() < 1e-4)) {
              on += (b - a).cross(c - a).length / 2;
            }
          }
          // Nothing past it (two clasped hands do not go into each other),
          // and a good part of the hand on it (they meet all along it).
          expect(most, closeTo(plane, 1e-4), reason: shape.name);
          expect(on, greaterThan(s.handW * s.handLen * 0.3));
        }
      });
    }

    test('$base: the right hand is the left one\'s mirror, facets few', () {
      for (final shape in facetHandShapes) {
        final l = _hand(s, 1, shape), r = _hand(s, -1, shape);
        expect(l.length, r.length, reason: shape.name);
        expect(l.length, lessThanOrEqualTo(shape.optional ? 100 : 60));
        for (final p in _all(l, 1)) {
          final q = Vector3(-p.x, p.y, p.z);
          expect(
            _all(r, 1).map((e) => e.distanceTo(q)).reduce(math.min),
            lessThan(1e-4),
            reason: shape.name,
          );
        }
      }
    });
  }

  test('a wand\'s own .glb has it where the cup holds it', () async {
    // The cases above seat the Creator's mesh; a game has the file.
    for (final type in weaponTypesOf(WeaponKind.vape)) {
      final design = WeaponDesign(type.id);
      final loaded = await loadGltfModel(exportGearGlb(design)!, name: 'w');
      final played = <Vector3>[];
      loaded.node.visit(Matrix4.identity(), (n, world) {
        final m = n.mesh;
        if (m == null) return;
        for (final (a, b, c) in _triangles(m, world.transformed3)) {
          played.addAll([a, b, c]);
        }
      });
      final made = [
        for (final (a, b, c) in _triangles(
          buildWeaponModel(design)!.mesh,
          (p) => p,
        )) ...[a, b, c],
      ];
      expect(played, isNotEmpty, reason: type.id);
      var off = 0.0;
      for (final p in made) {
        off = math.max(
          off,
          played.map((q) => q.distanceTo(p)).reduce(math.min),
        );
      }
      expect(off, lessThan(0.001), reason: type.id);
    }
  });

  test('names: the set, the optional hands, and what they used to be', () {
    expect(
      [
        for (final s in facetHandShapes)
          if (s.optional) s.name,
      ],
      ['point', 'peace', 'fingerGun', 'thumbsUp', 'trigger', 'middle'],
    );
    for (final s in HandShape.values) {
      expect(HandShape.named(s.name), s);
    }
    expect(HandShape.named('claw'), HandShape.cup);
    expect(HandShape.claw, HandShape.cup);
    // The waving hand with fingers is gone: a mitt, never a crash.
    expect([for (final s in HandShape.values) s.name], isNot(contains('wave')));
    expect(HandShape.named('wave'), HandShape.open);
    expect(HandShape.named('nothing known'), HandShape.open);
    expect(HandShape.named(null), HandShape.open);
  });
}
