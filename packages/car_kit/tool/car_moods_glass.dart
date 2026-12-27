// What the acts draw on a car's windows and on the road: fog over the
// windscreen, water and wipers, a fire inside, and the marks its driven
// wheels leave.
//
// Only here, not in the cars: no wiper is modelled on them, so the blades
// are drawn flat on the glass.
part of 'car_moods_gif_test.dart';

/// The windscreen as a slope: across it ([at] u, 0 the car's left to 1)
/// and up it (v, 0 its foot to 1), in the car's space.
class _Screen {
  _Screen(CarModel m) {
    final p = m.pieces.firstWhere((p) => p.name == 'glass.windscreen');
    final ps = p.mesh.positions;
    final all = [
      for (var i = 0; i + 2 < ps.length; i += 3)
        p.position + Vector3(ps[i], ps[i + 1], ps[i + 2]),
    ];
    double most(double Function(Vector3) f) => all.map(f).reduce(math.max);
    final y1 = most((v) => v.y), y0 = -most((v) => -v.y), w = most((v) => v.z);
    Vector3 corner(double z, double up) => all.reduce((a, b) {
      double k(Vector3 v) => v.z / w * z + (v.y - y0) / (y1 - y0) * 2 * up;
      return k(a) >= k(b) ? a : b;
    });
    _foot = (corner(-1, -1), corner(1, -1));
    _top = (corner(-1, 1), corner(1, 1));
    wide = (_foot.$2 - _foot.$1).length;
    tall = ((_top.$1 + _top.$2) - (_foot.$1 + _foot.$2)).length / 2;
    out = (_foot.$2 - _foot.$1).cross(_top.$1 - _foot.$1)..normalize();
    if (out.x < 0) out = -out;
  }
  late final (Vector3, Vector3) _foot, _top;
  late final double wide, tall;

  /// Which way it faces.
  late Vector3 out;

  Vector3 at(double u, double v, [double off = 0]) {
    final a = _foot.$1 + (_foot.$2 - _foot.$1) * u;
    final b = _top.$1 + (_top.$2 - _top.$1) * u;
    return a + (b - a) * v + out * off;
  }

  /// How far a blade reaches (metres), and where the two turn (u).
  double get reach => math.min(tall * 0.9, wide * 0.45);
  static const pivots = [0.07, 0.5];
}

/// How far round the wipers are at [t] after they start (0 lying along
/// the foot to 1), going over and back [n] times, [dur] each.
double _sweep(double t, double dur, int n) =>
    t <= 0 || t >= dur * n ? 0 : 0.5 - 0.5 * math.cos(2 * math.pi * t / dur);

/// The wipers' turn at their furthest (radians from lying down).
const _wiperTurn = 1.85;

final _still = math.Random(7);
final _spots = [
  for (var i = 0; i < 700; i++)
    (_still.nextDouble(), _still.nextDouble(), _still.nextDouble()),
];

extension on Rig {
  /// [v] of the car's space, as posed.
  Vector3 onBody(Vector3 v) =>
      stage.position +
      _turn(stage.rotation, _turn(sprung.rotation, v) + sprung.position);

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

typedef _Project = (double, double, double) Function(Vector3);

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

/// Fog over the whole windscreen, [k] thick: dark, rolling, a paler
/// billow through it.
void _drawFog(ui.Canvas canvas, Rig rig, _Project project, double t, double k) {
  const cols = 46, rows = 28;
  final s = rig.screen;
  double roll(double u, double v) {
    var n = 0.0;
    for (final (i, (a, b, c)) in _spots.take(46).indexed) {
      // (Each billow goes round whole times in the act.)
      final way = 2 * math.pi * ((1 + i % 2) * t / _t4 + c);
      final du = u - (a + 0.1 * math.cos(way));
      final dv = (v - (b + 0.13 * math.sin(way))) * 0.7;
      n += math.exp(-(du * du + dv * dv) * 95);
    }
    return n;
  }

  ui.Offset at(double u, double v) {
    final (x, y, _) = project(rig.onBody(s.at(u, v, 0.01)));
    return ui.Offset(x, y);
  }

  for (var j = -1; j <= rows; j++) {
    for (var i = -1; i <= cols; i++) {
      final n = roll((i + 0.5) / cols, (j + 0.5) / rows);
      // (Smoke-grey with a little of the blinding's purple in it, in steps.)
      final deep = ((n / 2.6).clamp(0.0, 1.0) * 6).round() / 6;
      final c = _mix(0xFF34303E, 0xFFB4AEC2, deep);
      final a = at(i / cols, j / rows), b = at((i + 1) / cols, j / rows);
      final d = at(i / cols, (j + 1) / rows);
      final e = at((i + 1) / cols, (j + 1) / rows);
      canvas.drawPath(
        ui.Path()..addPolygon([a, b, e, d], true),
        ui.Paint()
          ..isAntiAlias = false
          ..color = ui.Color(c).withValues(alpha: 0.94 * k),
      );
    }
  }
}

/// The fog standing off the glass: billows that rise out of it and thin.
void _drawBillows(ui.Canvas canvas, Rig rig, _Project project, double t) {
  final s = rig.screen;
  for (final (i, (a, b, c)) in _spots.take(22).indexed) {
    final u = (t / _t4 * 2 + i / 22) % 1.0;
    final off = s.at(0.06 + 0.88 * a, 0.12 + 0.6 * b + 0.3 * u, 0.02 + 0.2 * u);
    final (x, y, depth) = project(rig.onBody(off));
    final m = _h / 2 / math.tan(_fov * math.pi / 360) / depth;
    final r = (0.09 + 0.12 * c) * (0.6 + 0.7 * u) * m;
    // (Pixels, as the flipbooks are.)
    const px = 3.0;
    final fade = math.sin(math.pi * u);
    for (var j = -(r / px).ceil(); j <= r / px; j++) {
      for (var k = -(r / px).ceil(); k <= r / px; k++) {
        final d = math.sqrt(j * j + k * k) * px / r;
        if (d > 1 || fade * (1.25 - d) < 0.3 + 0.35 * ((j + k) & 1)) continue;
        canvas.drawRect(
          ui.Rect.fromLTWH(
            ((x + k * px) / px).floor() * px,
            ((y + j * px) / px).floor() * px,
            px,
            px,
          ),
          ui.Paint()
            ..isAntiAlias = false
            ..color = ui.Color(_mix(0xFF5C566C, 0xFFC2BCD0, c))
                .withValues(alpha: 0.6),
        );
      }
    }
  }
}

/// Water on the windscreen and the wipers going over it. [age]: seconds
/// since the washers began (before 0: only the wipers, lying down).
void _drawWater(ui.Canvas canvas, Rig rig, _Project project, double age) {
  final s = rig.screen;
  const from = 0.7, each = 0.9;
  final now = _sweep(age - from, each, 2);
  ui.Offset at(double u, double v, [double off = 0.012]) {
    final (x, y, _) = project(rig.onBody(s.at(u, v, off)));
    return ui.Offset(x, y);
  }

  final (_, _, depth) = project(rig.onBody(s.at(0.5, 0.5)));
  final m = _h / 2 / math.tan(_fov * math.pi / 360) / depth;
  if (age > 0) {
    for (final (u, v, r) in _spots) {
      final landed = 0.12 + 0.55 * r;
      if (age < landed) continue;
      // (Under a blade's sweep it goes as the blade gets there.)
      var gone = false, reached = false;
      for (final p in _Screen.pivots) {
        final dx = (u - p) * s.wide, dy = v * s.tall;
        if (math.sqrt(dx * dx + dy * dy) > s.reach) continue;
        reached = true;
        final a = math.atan2(dy, dx) / _wiperTurn;
        if (age - from > each / 2 || now >= a) gone = true;
      }
      if (gone) continue;
      // (Past the blades it runs down and dries.)
      final left = reached ? 1.0 : (1 - (age - 1.2) / 1.1).clamp(0.0, 1.0);
      if (left <= 0) continue;
      final run = v - 0.12 * math.max(0, age - landed) * r;
      final c = at(u, run);
      final size = (0.03 + 0.045 * r) * m;
      canvas.drawRect(
        ui.Rect.fromCenter(center: c, width: size, height: size * 1.2),
        ui.Paint()
          ..isAntiAlias = false
          ..color = ui.Color(
            r > 0.75
                ? 0xFFFFFFFF
                : r > 0.4
                ? 0xFFBFE6FF
                : 0xFF7CC4F4,
          ).withValues(alpha: 0.85 * left),
      );
    }
  }
  // The blades, on their arms.
  for (final p in _Screen.pivots) {
    final a = 0.05 + now * _wiperTurn;
    ui.Offset out(double d, double turn) => at(
      p + math.cos(turn) * d / s.wide,
      0.02 + math.sin(turn) * d / s.tall,
      0.02,
    );
    final dark = ui.Paint()..color = const ui.Color(0xFF14141A);
    canvas
      ..drawLine(
        out(0, a),
        out(s.reach * 0.66, a + 0.03),
        dark..strokeWidth = math.max(1.6, 0.022 * m),
      )
      ..drawLine(
        out(s.reach * 0.2, a),
        out(s.reach, a),
        dark..strokeWidth = math.max(2.6, 0.035 * m),
      );
  }
}

/// The washers' two jets, up off the bonnet and onto the glass.
void _drawJets(ui.Canvas canvas, Rig rig, _Project project, double age) {
  const spray = 0.75, fly = 0.22;
  if (age <= 0 || age >= spray + fly) return;
  final s = rig.screen;
  final (_, _, depth) = project(rig.onBody(s.at(0.5, 0.5)));
  final m = _h / 2 / math.tan(_fov * math.pi / 360) / depth;
  for (final u in const [0.27, 0.73]) {
    final nozzle = s.at(u, -0.05) + Vector3(0.2, 0.02, 0);
    for (final (i, (a, b, c)) in _spots.take(64).indexed) {
      final born = spray * i / 64, k = (age - born) / fly;
      if (k <= 0 || k >= 1) continue;
      final to = s.at(u + (a - 0.5) * 0.42, 0.4 + 0.55 * b);
      final p =
          nozzle +
          (to - nozzle) * k +
          Vector3(0.05, 0.42, 0) * (4 * k * (1 - k) * 0.5);
      final (x, y, _) = project(rig.onBody(p));
      final size = (0.045 + 0.04 * c) * m;
      canvas.drawRect(
        ui.Rect.fromCenter(
          center: ui.Offset(x, y),
          width: size,
          height: size * 1.4,
        ),
        ui.Paint()
          ..isAntiAlias = false
          ..color = ui.Color(c > 0.6 ? 0xFFFFFFFF : 0xFFA8DCFF),
      );
    }
  }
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
