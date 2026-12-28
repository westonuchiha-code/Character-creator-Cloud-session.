// What the acts draw on a car's windows and on the road: water that its
// wipers clear, a fire inside, and the marks its driven wheels leave.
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
}

/// How far round the wipers are at [t] after they start (0 lying along
/// the foot to 1), going over and back [n] times, [dur] each.
double _sweep(double t, double dur, int n) =>
    t <= 0 || t >= dur * n ? 0 : 0.5 - 0.5 * math.cos(2 * math.pi * t / dur);

/// How far over the wipers are [age] seconds after the washers began.
double _wiped(double age) => _sweep(age - _wipeFrom, _wipeEach, 2);
const _wipeFrom = 0.7, _wipeEach = 0.9;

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

/// Water on the windscreen, cleared where the wipers have been. [age]:
/// seconds since the washers began.
void _drawWater(ui.Canvas canvas, Rig rig, _Project project, double age) {
  final s = rig.screen;
  final now = _wiped(age);
  final pane = ScreenPane.of(rig.car.model.pieces)!;
  final plans = WiperPlan.of(pane, rig.car.model.mounts.cabin.driverSide);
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
      final on = s.at(u, v) - pane.foot;
      for (final w in plans) {
        final dx = w.side * (w.z - on.z), dy = on.dot(pane.up) - w.v;
        final r = math.sqrt(dx * dx + dy * dy);
        if (r > w.to || r < w.from) continue;
        final a = (math.atan2(dy, dx) - w.parked) / w.sweep;
        if (a > 1.02) continue;
        reached = true;
        if (age - _wipeFrom > _wipeEach / 2 || now >= a) gone = true;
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
}

/// The washers' two jets, up off the bonnet and onto the glass.
void _drawJets(ui.Canvas canvas, Rig rig, _Project project, double age) {
  const spray = 0.75, fly = 0.22;
  if (age <= 0 || age >= spray + fly) return;
  final s = rig.screen;
  final (_, _, depth) = project(rig.onBody(s.at(0.5, 0.5)));
  final m = _h / 2 / math.tan(_fov * math.pi / 360) / depth;
  for (final w in rig.car.model.pieces) {
    if (!w.name.startsWith('washer.')) continue;
    final b = w.mesh.bounds;
    final nozzle =
        Vector3((b[0] + b[3]) / 2, b[4], (b[2] + b[5]) / 2) + w.position;
    final u = 0.5 + nozzle.z / s.wide;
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

/// A little arrow of fire, a letter a pixel (y yellow, o orange, r red).
const _flameArrow = [
  '...y...',
  '..yyy..',
  '.yyoyy.',
  'yoooooy',
  '..ooo..',
  '..oro..',
  '..rrr..',
  '...r...',
  '..r....',
];

/// Three little arrows of fire licking up out of the exhaust's flame, one
/// after another, [age] seconds after the first.
void _drawFlameArrows(ui.Canvas canvas, Rig rig, _Project project, double age) {
  const life = 0.75;
  for (final (i, (back, high)) in const [
    (0.8, 0.55),
    (1.15, 0.45),
    (0.95, 0.7),
  ].indexed) {
    final u = (age - i * 0.28) / life;
    if (u <= 0 || u >= 1) continue;
    final at = Vector3(
      -back + 0.03 * math.sin(u * 9 + i),
      0.08 + high * (1 - (1 - u) * (1 - u)),
      0,
    );
    final (x, y, depth) = project(rig.at('exhaust', at));
    final m = _h / 2 / math.tan(_fov * math.pi / 360) / depth;
    final px = 0.03 * m * (u < 0.15 ? 0.6 + 2.7 * u : 1);
    for (final (r, row) in _flameArrow.indexed) {
      // (Its tail burns away from the bottom as it goes.)
      if (r > 8 - 5 * math.max(0, u - 0.35)) continue;
      for (var c = 0; c < row.length; c++) {
        final colour = switch (row[c]) {
          'y' => 0xFFFFE070,
          'o' => 0xFFFF9A2C,
          'r' => 0xFFE8481C,
          _ => 0,
        };
        if (colour == 0) continue;
        canvas.drawRect(
          ui.Rect.fromLTWH(x + (c - 3.5) * px, y + (r - 4.5) * px, px, px),
          ui.Paint()
            ..isAntiAlias = false
            ..color = ui.Color(colour)
                .withValues(alpha: 0.9 * math.min(1, (1 - u) * 2.5)),
        );
      }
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
