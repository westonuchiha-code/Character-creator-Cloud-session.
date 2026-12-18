import 'package:engine3d/engine3d.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Node model() {
    final root = Node(name: 'model');
    root.add(
      Node(name: 'body', mesh: sphereMesh(1, segments: 12, rings: 20))
        ..position = Vector3(0, 1, 0),
    );
    return root;
  }

  final edge = Surface(color: 0xFFFFFFFF, lit: false);

  test('bottom up: nothing, then the lower part with a band, then all', () {
    final root = model();
    final body = root.find('body')!;
    final whole = body.mesh!;
    final d = Dissolve(root, key: (h, out, r, depth) => h);
    expect(d.meshCount, 1);

    d.apply(front: 0, band: 0.1, edge: edge);
    expect(body.mesh!.triangleCount, 0);
    expect(body.find('dissolveEdge'), isNull);

    d.apply(front: 0.5, band: 0.1, edge: edge);
    final shown = body.mesh!.triangleCount;
    final band = body.find('dissolveEdge')!;
    expect(band.visible, isTrue);
    expect(shown, greaterThan(0));
    expect(shown, lessThan(whole.triangleCount));
    expect(band.material, same(edge));
    // The band shares the mesh's corners (it follows a skin).
    expect(band.mesh!.positions, same(whole.positions));
    // Everything shown sits lower than everything in the band.
    double maxY(Mesh m) {
      var y = -double.infinity;
      for (final i in m.indices) {
        y = y > m.positions[i * 3 + 1] ? y : m.positions[i * 3 + 1];
      }
      return y;
    }

    double minMid(Mesh m) {
      var y = double.infinity;
      for (var t = 0; t < m.triangleCount; t++) {
        var s = 0.0;
        for (var k = 0; k < 3; k++) {
          s += m.positions[m.indices[t * 3 + k] * 3 + 1];
        }
        y = y < s / 3 ? y : s / 3;
      }
      return y;
    }

    expect(minMid(band.mesh!), greaterThanOrEqualTo(minMid(body.mesh!)));
    expect(maxY(body.mesh!), lessThanOrEqualTo(maxY(whole)));

    d.apply(front: 1.2, band: 0.1, edge: edge);
    expect(body.mesh, same(whole));
    expect(band.visible, isFalse);

    d.restore();
    expect(body.mesh, same(whole));
    expect(body.find('dissolveEdge'), isNull);
  });

  test('keys see height, distance out, depth and a fixed random number', () {
    final root = model();
    final hs = <double>[], outs = <double>[], rs = <double>[];
    final ds = <double>[];
    Dissolve(
      root,
      key: (h, out, r, depth) {
        hs.add(h);
        outs.add(out);
        rs.add(r);
        ds.add(depth);
        return h;
      },
    );
    expect(ds.reduce((a, b) => a < b ? a : b), closeTo(0, 1e-6));
    expect(ds.reduce((a, b) => a > b ? a : b), closeTo(1, 1e-6));
    for (final l in [hs, outs, rs, ds]) {
      expect(l.every((v) => v >= 0 && v <= 1), isTrue);
    }
    expect(hs.reduce((a, b) => a < b ? a : b), closeTo(0, 1e-6));
    expect(hs.reduce((a, b) => a > b ? a : b), closeTo(1, 1e-6));
    expect(rs.toSet().length, greaterThan(rs.length ~/ 2));
    // The same model keys the same way again.
    final again = <double>[];
    Dissolve(
      model(),
      key: (h, out, r, depth) {
        again.add(r);
        return h;
      },
    );
    expect(again, rs);
  });
}
