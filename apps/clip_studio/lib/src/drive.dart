/// Cars on the move, for chase movies: a long two-lane road through
/// Room Creator outdoor areas (room_kit, laid end to end and moved on
/// ahead of the camera), Car Creator cars (car_kit) driving it on
/// timed speed and lane keys, Character Creator people (character_kit)
/// sat in them with faces that change on cues and heads that turn.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:car_kit/car_kit.dart';
import 'package:character_kit/facet.dart' as ck;
import 'package:engine3d/engine3d.dart';
import 'package:room_kit/room_kit.dart';

// --- The road ---------------------------------------------------------------

/// A two-lane road along +X that winds [sway] metres either side of
/// z = 0 over each [period] metres (one Room Creator area's length, so
/// every area carries the same piece of road). Lanes: an offset across
/// it, + to the right of a car heading +X.
class ChaseRoad {
  static const period = 100.0, sway = 3.0, width = 8.0;

  /// The middle of the road at [x].
  static double centreZ(double x) => sway * math.sin(2 * math.pi * x / period);

  static double _slope(double x) =>
      sway * 2 * math.pi / period * math.cos(2 * math.pi * x / period);

  /// The point [lane] metres right of the middle, at [x] along.
  static Vector3 at(double x, double lane, [double y = 0]) {
    final s = _slope(x), l = math.sqrt(1 + s * s);
    return Vector3(x - s / l * lane, y, centreZ(x) + lane / l);
  }

  /// The way the road runs at [x] (+X onwards), as a heading (radians,
  /// as a car's: 0 along +X, + turning left).
  static double heading(double x) => math.atan2(-_slope(x), 1);
}

/// One Room Creator outdoor area the road runs through: 100 m along, 80 m
/// across, meadow, things set either side of the road (none within 6 m
/// of its middle). [variant] picks what grows there.
RoomDesign roadsideArea(int variant, {int seed = 1}) {
  final r = math.Random(seed * 31 + variant);
  const w = 200, d = 160;
  var room = RoomDesign(
    name: 'Coast road ${variant + 1}',
    width: w,
    depth: d,
    outdoor: true,
    floor: 'phMeadow',
  );
  // What grows on each side (left: -Z, right: +Z), with how far out.
  final (left, right) = switch (variant) {
    0 => (
      ['ntTreePalm', 'ntTreePalm', 'ntBushRound', 'ntTulips', 'ntGrassTall'],
      ['ntTreePalm', 'ntTreePalm', 'ntRockFlat', 'ntGrassTuft', 'bench'],
    ),
    1 => (
      ['ntTreePine', 'ntTreePine', 'ntRockBoulder', 'ntRockMossy', 'ntFern'],
      ['ntTreePine', 'ntTreeTall', 'ntRockTall', 'ntRockPile', 'ntGrassTall'],
    ),
    2 => (
      ['ntTreeRound', 'ntTreeSpread', 'ntHedge', 'ntBushWide', 'ntDaisies'],
      ['ntTreeRound', 'ntBushBerry', 'ntBushCone', 'bench', 'ntSunflower'],
    ),
    _ => (
      ['ntTreeCypress', 'ntTreePalm', 'ntSunflower', 'ntGrassTall', 'ntReeds'],
      ['ntTreePalm', 'ntTreeCypress', 'ntRockSmall', 'ntGrassTuft', 'ntFern'],
    ),
  };
  for (final (side, kinds) in [(-1, left), (1, right)]) {
    // Two rows: a near one by the verge (trees, every 9 to 15 m) and
    // smaller things further out.
    for (var row = 0; row < 2; row++) {
      var x = 2.0 + r.nextDouble() * 6;
      while (x < 98) {
        final type = row == 0
            ? kinds[r.nextInt(2)]
            : kinds[2 + r.nextInt(kinds.length - 2)];
        final wx = x - 50;
        final out = row == 0
            ? 7.5 + r.nextDouble() * 3
            : 12 + r.nextDouble() * 18;
        final wz = ChaseRoad.centreZ(wx) + side * out;
        final cx = ((wx + 50) / RoomDesign.cell).floor();
        final cz = ((wz + 40) / RoomDesign.cell).floor();
        final turn = type == 'bench' ? (side < 0 ? 0 : 2) : r.nextInt(4);
        final (next, _) = placeObject(room, type, cx, cz, turn);
        if (next != null) room = next;
        x += row == 0 ? 9 + r.nextDouble() * 6 : 5 + r.nextDouble() * 7;
      }
    }
  }
  return room;
}

/// The road's pieces for one area's length (x from -50 to 50): asphalt,
/// the white edge lines and the dashed middle line.
List<Node> roadPieces(Surface asphalt, double asphaltMetres, Surface paint) {
  final road = MeshBuilder(), lines = MeshBuilder();
  const step = 1.0, half = ChaseRoad.width / 2;
  void strip(
    MeshBuilder b,
    double x0,
    double x1,
    double a,
    double c, {
    double y = 0.02,
    bool textured = false,
  }) {
    // (Squares of about a metre: the renderer leaves out a triangle that
    // reaches behind the camera, so none is big.)
    final across = math.max(1, (c - a).round());
    double u(double lane) => textured ? (lane + half) / asphaltMetres : 0;
    double v(double xx) => textured ? (xx + 50) / asphaltMetres : 0;
    for (var x = x0; x < x1 - 1e-6; x += step) {
      final xe = math.min(x + step, x1);
      for (var q = 0; q < across; q++) {
        final l0 = a + (c - a) * q / across,
            l1 = a + (c - a) * (q + 1) / across;
        final p = [
          ChaseRoad.at(x, l0, y),
          ChaseRoad.at(x, l1, y),
          ChaseRoad.at(xe, l0, y),
          ChaseRoad.at(xe, l1, y),
        ];
        final i0 = b.vertex(p[0].x, y, p[0].z, 0, 1, 0, u(l0), v(x));
        final i1 = b.vertex(p[1].x, y, p[1].z, 0, 1, 0, u(l1), v(x));
        final i2 = b.vertex(p[2].x, y, p[2].z, 0, 1, 0, u(l0), v(xe));
        final i3 = b.vertex(p[3].x, y, p[3].z, 0, 1, 0, u(l1), v(xe));
        // Counter-clockwise seen from above.
        b.triangle(i0, i1, i2);
        b.triangle(i1, i3, i2);
      }
    }
  }

  strip(road, -50, 50, -half, half, textured: true);
  for (final s in [-1.0, 1.0]) {
    final (a, c) = (s * (half - 0.35), s * (half - 0.2));
    strip(lines, -50, 50, math.min(a, c), math.max(a, c), y: 0.035);
  }
  // The middle: 4 m dashes every 10 m.
  for (var x = -50.0; x < 50; x += 10) {
    strip(lines, x, x + 4, -0.07, 0.07, y: 0.035);
  }
  return [
    Node(name: 'road', mesh: road.build(), material: asphalt, layer: -1),
    Node(name: 'road lines', mesh: lines.build(), material: paint, layer: -1),
  ];
}

/// A chequered band across the road at [x] (a start or a finish line),
/// and a gantry over it: two posts and a chequered banner, no words.
Future<Node> chequerGantry(double x, {bool banner = true}) async {
  const n = 16;
  final px = Uint32List(n * n);
  for (var j = 0; j < n; j++) {
    for (var i = 0; i < n; i++) {
      px[j * n + i] = ((i ~/ 2) + (j ~/ 2)).isEven ? 0xFFF0EEE6 : 0xFF18181C;
    }
  }
  final chequer = Surface(texture: await imageFromArgb(px, n, n));
  final root = Node(name: 'gantry');
  final band = MeshBuilder();
  const half = ChaseRoad.width / 2;
  final a = ChaseRoad.at(x - 0.6, -half, 0.04),
      b = ChaseRoad.at(x - 0.6, half, 0.04),
      c = ChaseRoad.at(x + 0.6, -half, 0.04),
      e = ChaseRoad.at(x + 0.6, half, 0.04);
  final i0 = band.vertex(a.x, a.y, a.z, 0, 1, 0, 0, 0);
  final i1 = band.vertex(b.x, b.y, b.z, 0, 1, 0, 4, 0);
  final i2 = band.vertex(c.x, c.y, c.z, 0, 1, 0, 0, 0.6);
  final i3 = band.vertex(e.x, e.y, e.z, 0, 1, 0, 4, 0.6);
  band
    ..triangle(i0, i1, i2)
    ..triangle(i1, i3, i2);
  root.add(
    Node(name: 'line', mesh: band.build(), material: chequer, layer: -1),
  );
  if (banner) {
    final post = Surface(color: 0xFF8A8C90);
    for (final s in [-1.0, 1.0]) {
      final at = ChaseRoad.at(x, s * (half + 0.8));
      root.add(
        Node(
          name: 'post',
          mesh: boxMesh(0.2, 5.2, 0.2),
          material: post,
          position: at + Vector3(0, 2.6, 0),
        ),
      );
    }
    final mid = ChaseRoad.at(x, 0);
    root.add(
      Node(
        name: 'banner',
        mesh: boxMesh(0.08, 0.9, ChaseRoad.width + 1.8, uvPerUnit: 0.5),
        material: chequer,
        position: mid + Vector3(0, 4.7, 0),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), ChaseRoad.heading(x)),
      ),
    );
  }
  return root;
}

/// The world: the sky, ground to the fog, the road's areas (laid end to
/// end; [follow] keeps the four round the camera in place), and the
/// lines and gantries.
class ChaseWorld {
  ChaseWorld._(this.scene, this._areas, this._ground, this._near);
  final Scene scene;
  final List<RoomView> _areas;
  final Node _ground, _near;

  static const groundTile = 4.0;

  static Future<ChaseWorld> build({
    int areas = 4,
    int seed = 1,
    required List<double> lines,
  }) async {
    // Late afternoon going gold: a low sun ahead of the cars.
    final scene = Scene(
      sky: 0xFF5E86C4,
      skyHorizon: 0xFFF0B888,
      ambient: 0xFF707684,
      sunDirection: Vector3(-0.8, -0.45, 0.35),
      sunColor: 0xFFF4D8B0,
      fogColor: 0xFFE8BC98,
      fogNear: 70,
      fogFar: 135,
    );
    Future<Surface> finish(String id, {double scale = 1}) async {
      final f = roomFinish(id, FinishUse.floor);
      return Surface(texture: await imageFromArgb(f.pixels(), f.size, f.size));
    }

    final meadow = await finish('phMeadow');
    final ground = scene.root.add(
      Node(
        name: 'far ground',
        mesh: planeMesh(400, 400, split: 50, tile: groundTile),
        material: meadow,
        layer: -2,
        position: Vector3(0, -0.06, 0),
      ),
    );
    // Under the areas' ground (its squares are big, and one reaching
    // behind a low camera is left out): small squares round the camera.
    final near = scene.root.add(
      Node(
        name: 'near ground',
        mesh: planeMesh(60, 60, split: 120, tile: groundTile),
        material: meadow,
        layer: -2,
        position: Vector3(0, -0.02, 0),
      ),
    );
    final asphaltFinish = roomFinish('asphalt', FinishUse.floor);
    final asphalt = await finish('asphalt');
    final paint = Surface(color: 0xFFE6E4DA);
    final views = <RoomView>[];
    for (var i = 0; i < areas; i++) {
      final v = await instantiateRoom(
        buildRoomModel(roadsideArea(i, seed: seed)),
      );
      for (final n in roadPieces(asphalt, asphaltFinish.metres * 2, paint)) {
        v.root.add(n);
      }
      scene.root.add(v.root);
      views.add(v);
    }
    for (final x in lines) {
      scene.root.add(await chequerGantry(x));
    }
    return ChaseWorld._(scene, views, ground, near);
  }

  /// Puts the areas round [x] (the camera's place along the road): the
  /// one it is in, one behind and two ahead.
  void follow(Vector3 eye) {
    final k = ((eye.x + 50) / ChaseRoad.period).floor();
    for (final v in _areas) {
      v.root.visible = false;
    }
    for (var i = k - 1; i <= k + 2; i++) {
      final v = _areas[i % _areas.length];
      v.root
        ..visible = true
        ..position = Vector3(i * ChaseRoad.period, 0, 0);
    }
    // (In whole tiles, so the grass never slides.)
    final gx = (eye.x / groundTile).round() * groundTile;
    final gz = (eye.z / groundTile).round() * groundTile;
    _ground.position = Vector3(gx, -0.06, gz);
    _near.position = Vector3(gx, -0.02, gz);
  }

  void dispose() {
    for (final v in _areas) {
      v.dispose();
    }
  }
}

// --- Timed keys -------------------------------------------------------------

/// Values at times, eased from one to the next (smoothstep); held before
/// the first and after the last.
class Keys {
  Keys(this.keys) : assert(keys.isNotEmpty);
  final List<(double, double)> keys;

  double at(double t) {
    if (t <= keys.first.$1) return keys.first.$2;
    for (var i = 0; i + 1 < keys.length; i++) {
      final (t0, v0) = keys[i];
      final (t1, v1) = keys[i + 1];
      if (t <= t1) {
        final u = ((t - t0) / (t1 - t0)).clamp(0.0, 1.0);
        return v0 + (v1 - v0) * u * u * (3 - 2 * u);
      }
    }
    return keys.last.$2;
  }
}

/// Speed keys (m/s, straight lines between them) and the distance they
/// add up to from [start].
class SpeedKeys {
  SpeedKeys(this.keys, {this.start = 0}) {
    var x = start;
    for (var i = 0; i <= _n; i++) {
      _x.add(x);
      x += speed(i / _rate) / _rate;
    }
  }
  final List<(double, double)> keys;
  final double start;
  static const _rate = 240.0;
  static const _n = 240 * 120;
  final _x = <double>[];

  double speed(double t) {
    if (t <= keys.first.$1) return keys.first.$2;
    for (var i = 0; i + 1 < keys.length; i++) {
      final (t0, v0) = keys[i];
      final (t1, v1) = keys[i + 1];
      if (t <= t1) return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
    return keys.last.$2;
  }

  /// How far along (x) at [t].
  double at(double t) {
    final f = (t * _rate).clamp(0.0, _n - 1.0);
    final i = f.floor();
    return _x[i] + (_x[i + 1] - _x[i]) * (f - i);
  }
}

// --- People in cars ---------------------------------------------------------

/// A face cue: from [time], [mood] at [amount] (null: neutral), the
/// mouth going (shouting, laughing) if [talk].
typedef FaceCue = ({double time, String? mood, double amount, bool talk});

/// A Character Creator person sat in a car: their face follows [faces]
/// (each change eased over 0.2 s; blinks between), the head turns to
/// [looks] (degrees, + to their left) over 0.3 s.
class Rider {
  Rider._(this.name, this.who, this.seat, this._neck, this._head);
  final String name;
  final ck.FacetCharacter who;
  final CarSeat seat;
  final Quaternion _neck, _head;
  List<FaceCue> faces = [];
  Keys looks = Keys([(0, 0)]);
  late final double _blinkOffset = name.length * 0.71;

  static const _ease = 0.2, _blinkEvery = 3.3;
  static const _talk = [
    ck.Viseme.a,
    ck.Viseme.o,
    ck.Viseme.e,
    ck.Viseme.a,
    ck.Viseme.i,
    ck.Viseme.o,
  ];

  static ck.FaceState _mood(String? m, double k) {
    final mood = m == null
        ? null
        : ck.Mood.values.where((x) => x.name == m).firstOrNull;
    if (m != null && mood == null) throw FormatException('No mood "$m"');
    return mood == null
        ? ck.FaceState.neutral
        : ck.FaceState.mood(mood, k.clamp(0.0, 1.0).toDouble());
  }

  /// The face at [t].
  ck.FaceState faceAt(double t) {
    var i = -1;
    for (var k = 0; k < faces.length; k++) {
      if (faces[k].time <= t) i = k;
    }
    if (i < 0) return _mood(null, 0).blinking(_blink(t));
    final c = faces[i];
    var f = _mood(c.mood, c.amount);
    final since = t - c.time;
    if (since < _ease) {
      final was = i > 0
          ? _mood(faces[i - 1].mood, faces[i - 1].amount)
          : ck.FaceState.neutral;
      f = was.lerp(f, (since / _ease * 4).floor() / 4);
      return f;
    }
    if (c.talk) return f.say(_talk[(t * 7).floor() % _talk.length]);
    return f.blinking(_blink(t));
  }

  double _blink(double t) => ck.blinkOpen((t + _blinkOffset) % _blinkEvery);

  /// Every face the cues can show (painted before the video).
  Set<ck.FaceState> allFaces() {
    final out = <ck.FaceState>{};
    var was = ck.FaceState.neutral;
    out.addAll([was, for (final l in ck.blinkLevels) was.blinking(l)]);
    for (final c in faces) {
      final f = _mood(c.mood, c.amount);
      for (var s = 0; s < 4; s++) {
        out.add(was.lerp(f, s / 4));
      }
      out
        ..add(f)
        ..addAll([for (final l in ck.blinkLevels) f.blinking(l)]);
      if (c.talk) out.addAll([for (final v in _talk) f.say(v)]);
      was = f;
    }
    return out;
  }

  /// Poses the head and face for [t].
  void show(double t) {
    final yaw = looks.at(t) * math.pi / 180;
    // (The neck takes a third of a turn, the head the rest.)
    who.joints['neck']!.rotation =
        _neck * Quaternion.axisAngle(Vector3(0, 1, 0), yaw / 3);
    who.joints['head']!.rotation =
        _head * Quaternion.axisAngle(Vector3(0, 1, 0), yaw * 2 / 3);
    who.animate(t);
    final f = faceAt(t);
    if (who.faceState.key != f.key) who.showFace(f);
  }
}

/// A car on the road with its riders: where it is comes from its
/// distance along ([along], x) and its lane ([lane]) at each time.
/// [reverse]: it drives the other way (towards -X).
class ChaseCar {
  ChaseCar._(this.name, this.car, this.riders);
  final String name;
  final Car car;
  final List<Rider> riders;

  late double Function(double t) along;
  late Keys lane;
  bool reverse = false;

  /// The engine's shake while it waits, until [launch].
  double launch = 0;

  /// Builds [design] and sits [crew] (Character Creator designs) in it:
  /// the first drives, the next takes the front passenger seat, then the
  /// back seats.
  static Future<ChaseCar> build(
    String name,
    CarDesign design,
    List<ck.CharacterDesign> crew,
  ) async {
    final model = buildCarModel(CarKit.repair(design));
    final car = await instantiateCar(model);
    final seats = [model.driverSeat, ...model.seats.where((s) => !s.driver)];
    final riders = <Rider>[];
    for (final (i, d) in crew.indexed) {
      if (i >= seats.length) break;
      final seat = seats[i];
      final spec = d.toSpec();
      final who = await ck.instantiateFacet(
        ck.FacetModel.holding(
          spec,
          ck.FacetLook.ps1,
          left: seat.driver,
          right: seat.driver,
        ),
      );
      seatCharacter(who, car, seat);
      riders.add(
        Rider._(
          d.name,
          who,
          seat,
          who.joints['neck']!.rotation.clone(),
          who.joints['head']!.rotation.clone(),
        ),
      );
    }
    return ChaseCar._(name, car, riders);
  }

  Rider rider(String name) => riders.firstWhere((r) => r.name == name);

  Vector3 _at(double t) => ChaseRoad.at(along(t), lane.at(t));

  /// Its speed at [t] (m/s).
  double speed(double t) => (_at(t + 0.02) - _at(t - 0.02)).length / 0.04;

  double _heading(double t) {
    final d = _at(t + 0.05) - _at(t - 0.05);
    if (d.length < 0.02) {
      return ChaseRoad.heading(along(t)) + (reverse ? math.pi : 0);
    }
    return math.atan2(-d.z, d.x);
  }

  double _wrap(double a) {
    while (a > math.pi) {
      a -= 2 * math.pi;
    }
    while (a < -math.pi) {
      a += 2 * math.pi;
    }
    return a;
  }

  /// Where it is now (its root), its heading.
  Vector3 position = Vector3.zero();
  double heading = 0;

  /// Puts the car and its riders where they are at [t].
  void place(double t) {
    const h = 0.1;
    final p = _at(t);
    heading = _heading(t);
    final v = speed(t);
    final yawRate = _wrap(_heading(t + h) - _heading(t - h)) / (2 * h);
    final accel = (speed(t + h) - speed(t - h)) / (2 * h);
    // Leans: out of a turn, back under power, down under brakes.
    final roll = (-0.01 * v * yawRate).clamp(-0.06, 0.06);
    final pitch = (0.004 * accel).clamp(-0.035, 0.035);
    var lift = 0.0;
    if (t < launch) {
      // (The engine running: a fine shake.)
      lift = 0.003 * math.sin(t * 173) * math.sin(t * 61);
    }
    position = p..y = lift;
    car.root
      ..position = position.clone()
      ..rotation =
          Quaternion.axisAngle(Vector3(0, 1, 0), heading) *
          Quaternion.axisAngle(Vector3(0, 0, 1), pitch) *
          Quaternion.axisAngle(Vector3(1, 0, 0), roll);
    final wheelR = car.model.body.wheelRadius;
    final dist = (along(t) - along(0)).abs();
    car.roll(-dist / wheelR);
    final wb = car.model.body.wheelbase;
    car.steer(
      v < 1 ? 0 : math.atan(wb * yawRate / v).clamp(-0.45, 0.45).toDouble(),
    );
    for (final r in riders) {
      r.show(t);
    }
  }

  /// [local] (car space: +X ahead, +Y up, +Z to its right) in the world.
  Vector3 point(Vector3 local) =>
      car.root.rotation.asRotationMatrix().transformed(local) + position;

  /// [r]'s head in the world.
  Vector3 head(Rider r) {
    Vector3? at;
    final head = r.who.joints['head']!;
    car.root.visit(Matrix4.identity(), (n, w) {
      if (identical(n, head)) at = w.getTranslation();
    });
    return (at ?? position) + Vector3(0, 0.1, 0);
  }

  Future<void> prepareFaces() async {
    for (final r in riders) {
      await r.who.prepareFaces(r.allFaces());
    }
  }

  void dispose() {
    for (final r in riders) {
      r.who.dispose();
    }
    car.dispose();
  }
}

/// A camera at [eye] looking at [target].
void aimCamera(Camera cam, Vector3 eye, Vector3 target, double fov) {
  final d = target - eye;
  cam
    ..position = eye
    ..yaw = math.atan2(-d.x, -d.z)
    ..pitch = math.asin((d.y / d.length).clamp(-1.0, 1.0))
    ..fov = fov;
}

/// Pixels of [img] as RGBA.
Future<Uint8List> imageBytes(ui.Image img) async =>
    (await img.toByteData())!.buffer.asUint8List();
