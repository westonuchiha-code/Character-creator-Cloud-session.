// What a realistic thing's pieces hide in each other is cut away
// (real_carve.dart), and nothing that shows is.
import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:room_kit/room_kit.dart';
import 'package:room_kit/src/real_kit.dart';

ShapeKit _made(void Function(RealKit r) make) {
  final k = ShapeKit();
  realShape(make)(k);
  return k;
}

/// The area of [k]'s part of [colour].
double _area(ShapeKit k, int colour) {
  var a = 0.0;
  for (final p in k.parts.where((p) => p.colour == colour)) {
    final m = p.mesh.positions;
    Vector3 at(int i) => Vector3(m[i * 3], m[i * 3 + 1], m[i * 3 + 2]);
    for (var i = 0; i < m.length ~/ 3; i += 3) {
      a += (at(i + 1) - at(i)).cross(at(i + 2) - at(i)).length / 2;
    }
  }
  return a;
}

void main() {
  void post(RealKit r) =>
      r.block(-.1, 0, -.1, .1, 1, .1, 1, 'rl_wood', r: 0.0001);
  void rail(RealKit r) =>
      r.block(-.5, .4, -.02, .5, .44, .02, 2, 'rl_wood', r: 0.0001);

  test('a rail through a post stops at its faces; the post stays whole', () {
    final k = _made((r) {
      post(r);
      rail(r);
    });
    expect(_area(k, 1), closeTo(_area(_made(post), 1), 1e-6));
    // (Its four sides are as much shorter as the post is wide.)
    expect(_area(k, 2), closeTo(_area(_made(rail), 2) - 4 * .04 * .2, 2e-4));
    for (final p in k.parts.where((p) => p.colour == 2)) {
      final m = p.mesh.positions;
      for (var i = 0; i < m.length; i += 3) {
        expect(m[i].abs(), greaterThan(.0999));
      }
    }
  });

  test('pieces side by side are left as they are', () {
    final k = _made((r) {
      post(r);
      r.block(.1, 0, -.1, .3, 1, .1, 2, 'rl_wood', r: 0.0001);
    });
    expect(_area(k, 1) + _area(k, 2), greaterThan(1.75));
  });

  test('a see-through thing and one open in front keep what is in them', () {
    void bulb(RealKit r) =>
        r.block(-.02, .5, -.02, .02, .54, .02, 2, 'rl_wood', r: 0.0001);
    for (final round in <void Function(RealKit r)>[
      (r) => r.as('clear', () => post(r)),
      (r) => r.block(-.1, 0, -.1, .1, 1, .1, 1, 'rl_wood', but: {'z+'}),
    ]) {
      final k = _made((r) {
        round(r);
        bulb(r);
      });
      expect(_area(k, 2), closeTo(_area(_made(bulb), 2), 1e-6));
    }
  });

  test('a piece built inside out, or all out of sight, is refused', () {
    List<Vector3> square(double z) => [
      Vector3(-.1, 0, z),
      Vector3(.1, 0, z),
      Vector3(.1, .2, z),
      Vector3(-.1, .2, z),
    ];
    _made(
      (r) => r.loft(
        [square(0), square(.1)],
        1,
        'rl_wood',
        first: true,
        last: true,
      ),
    );
    expect(
      () => _made(
        (r) => r.loft(
          [square(.1), square(0)],
          1,
          'rl_wood',
          first: true,
          last: true,
        ),
      ),
      throwsStateError,
    );
    expect(
      () => _made((r) {
        post(r);
        r.block(-.02, .5, -.02, .02, .54, .02, 2, 'rl_wood');
      }),
      throwsA(isA<AssertionError>()),
    );
  });
}
