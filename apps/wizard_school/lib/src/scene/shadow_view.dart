/// A soft round shadow on the ground under somebody, drawn by the engine
/// as a film that darkens what it lies on. It stays on the ground while
/// they jump, a little smaller and fainter the higher they are, so a
/// landing can be judged.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../sim/solids.dart';

class ShadowView {
  ShadowView._(this.root, this._surface);

  /// How wide it is under her feet (from its middle), how dark at its
  /// middle, and how high over the ground it has gone at its faintest.
  static const wide = 0.46, dark = 0.58, faintAt = 3.0;

  static Future<ShadowView> make() async {
    // Light at its rim, dark in the middle: what is under it is multiplied
    // by this.
    const n = 32;
    final px = Uint32List(n * n);
    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        final dx = (i + 0.5) / n * 2 - 1, dy = (j + 0.5) / n * 2 - 1;
        final r = math.min(1.0, math.sqrt(dx * dx + dy * dy));
        final soft = 1 - r * r * (3 - 2 * r);
        final v = (255 * (1 - dark * soft)).round();
        px[j * n + i] = 0xFF000000 | v << 16 | v << 8 | v;
      }
    }
    final surface = Surface(
      texture: await imageFromArgb(px, n, n),
      lit: false,
      doubleSided: true,
      clear: _films.last,
    );
    final mesh = Mesh(
      positions: Float32List.fromList([
        -wide, 0, -wide, wide, 0, -wide, -wide, 0, wide, wide, 0, wide, //
      ]),
      normals: Float32List.fromList([0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0]),
      uvs: Float32List.fromList([0, 0, 1, 0, 0, 1, 1, 1]),
      indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
    );
    return ShadowView._(
      Node(name: 'shadow', mesh: mesh, material: surface),
      surface,
    );
  }

  /// From nothing to all of it.
  static final _films = [
    for (var i = 0; i <= 16; i++)
      Clear(tint: i / 16, cover: 0, edge: 0, shine: 0),
  ];

  final Node root;
  final Surface _surface;

  /// Where it lies now, and how high over it they are.
  double groundY = 0, over = 0;

  /// Under somebody whose feet are at ([x], [y], [z]).
  void put(Solids solids, double x, double y, double z, {bool shown = true}) {
    final f = shown ? solids.floorBelow(x, z, y + 0.3) : null;
    root.visible = f != null;
    if (f == null) return;
    groundY = f.y;
    over = math.max(0, y - f.y);
    final high = math.min(1.0, over / faintAt);
    _surface.clear = _films[(16 * (1 - 0.6 * high)).round()];
    // (Flat on the ground it lies on, whichever way that slopes.)
    final tilt = math.acos(f.ny.clamp(-1.0, 1.0));
    root
      ..position = Vector3(x + f.nx * 0.025, f.y + 0.025, z + f.nz * 0.025)
      ..rotation = tilt < 1e-4
          ? Quaternion.identity()
          : Quaternion.axisAngle(Vector3(f.nz, 0, -f.nx).normalized(), tilt)
      ..scale = Vector3.all(1 - 0.3 * high);
  }
}
