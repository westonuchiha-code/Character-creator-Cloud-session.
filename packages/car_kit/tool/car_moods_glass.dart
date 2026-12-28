// What the acts draw on a car's windows and on the road: water that its
// wipers clear, a fire inside, and the marks its driven wheels leave.
part of 'car_moods_gif_test.dart';

extension on Rig {
  /// Its glass (or its windscreen alone) in one flat colour, everything
  /// else as it is: where that colour shows is glass that can be seen.
  Future<ui.Image> glassMask(Camera cam, {bool screenOnly = false}) async {
    final was = <Node, Surface?>{};
    car.root.visit(Matrix4.identity(), (n, _) {
      if (n.mesh == null) return;
      if (screenOnly
          ? n.name == 'glass.windscreen'
          : n.name.startsWith('glass.')) {
        was[n] = n.material;
        n.material = Surface(
          color: _key,
          lit: false,
          fogged: false,
          doubleSided: true,
        );
      }
    });
    final px = await _shot([stage], cam, sky: 0xFF000000);
    for (final e in was.entries) {
      e.key.material = e.value!;
    }
    final m = Uint8List(px.length);
    for (var i = 0; i < px.length; i += 4) {
      m[i + 3] = px[i] > 240 && px[i + 1] < 16 && px[i + 2] > 240 ? 255 : 0;
    }
    return _toImage(m);
  }
}

/// Runs [paint], and keeps only what lands where [mask] is.
void _inside(ui.Canvas canvas, ui.Image mask, void Function() paint) {
  canvas.saveLayer(
    ui.Rect.fromLTWH(0, 0, _w.toDouble(), _h.toDouble()),
    ui.Paint(),
  );
  paint();
  canvas
    ..drawImage(
      mask,
      ui.Offset.zero,
      ui.Paint()..blendMode = ui.BlendMode.dstIn,
    )
    ..restore();
}

final _markSkins = <int, Surface>{};

/// The rubber its driven wheels have left from [from] to [t] (seconds of
/// the act), [k] of it still there: skid_kit's burnout marks for its tyre.
Future<Node> _marks(
  Rig rig,
  Pose Function(double) poseAt,
  double from,
  double t,
  double k,
) async {
  final out = Node(name: 'marks');
  final level = (k * 8).round();
  if (level == 0 || t <= from) return out;
  final set = skid.skidSets.firstWhere((s) => s.id == 'rubber');
  var skin = _markSkins[level];
  if (skin == null) {
    final strip = skid.paintSkidStrip(
      set,
      skid.treadPatterns.first,
      skid.SkidMark.burnout,
      1,
    );
    final px = Uint32List(strip.length);
    for (var i = 0; i < px.length; i++) {
      final a = (strip[i] >>> 24) / 255 * level / 8;
      px[i] = a < 0.03 ? 0 : _mix(_floor, strip[i] | 0xFF000000, a);
    }
    skin = _markSkins[level] = Surface(
      texture: await imageFromArgb(px, skid.skidPiece, set.strip),
      lit: false,
      fogged: false,
      doubleSided: true,
      crisp: true,
    );
  }
  const wide = 0.17;
  final long = wide * skid.skidPiece / skid.skidTyre;
  for (final (n, side) in const [-1.0, 1.0].indexed) {
    final pos = <double>[], uv = <double>[], ix = <int>[];
    Vector3? last;
    var run = 0.0;
    final steps = ((t - from) * 60).ceil();
    for (var i = 0; i <= steps; i++) {
      final at = math.min(t, from + i / 60);
      final p = poseAt(at);
      final hub = Vector3(rig.xR, 0, side * rig.track / 2);
      final q = Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw);
      final c = Vector3(p.x, 0, p.z) + _turn(q, hub);
      final gone = last == null ? 0.0 : (c - last).length;
      if (last != null && gone < 0.02) continue;
      run += gone;
      last = c;
      // (A tyre slid sideways leaves a mark as wide as it is long there.)
      final out = _turn(
        Quaternion.axisAngle(Vector3(0, 1, 0), p.yaw),
        Vector3(0, 0, wide / 2),
      );
      final next = poseAt(at + 1 / 60);
      final ahead =
          Vector3(next.x, 0, next.z) +
          _turn(Quaternion.axisAngle(Vector3(0, 1, 0), next.yaw), hub) -
          c;
      final across = ahead.length < 0.002
          ? out
          : (Vector3(-ahead.z, 0, ahead.x)..normalize()) * (wide / 2);
      for (final s in const [-1.0, 1.0]) {
        final v = c + across * s;
        pos.addAll([v.x, 0.0014 + n * 0.0002, v.z]);
        uv.addAll([run / long, s < 0 ? 0 : 1]);
      }
      final b = pos.length ~/ 3 - 4;
      if (b >= 0) ix.addAll([b, b + 1, b + 2, b + 1, b + 3, b + 2]);
    }
    if (ix.isEmpty) continue;
    out.add(
      Node(
        name: 'mark.$n',
        mesh: Mesh(
          positions: Float32List.fromList(pos),
          normals: Float32List.fromList([
            for (var i = 0; i < pos.length ~/ 3; i++) ...[0, 1, 0],
          ]),
          uvs: Float32List.fromList(uv),
          indices: Uint32List.fromList(ix),
        ),
        material: skin,
        layer: -1,
      ),
    );
  }
  return out;
}
