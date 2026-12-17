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

/// One piece of the world's floor: the road and the grass either side
/// of it, for one area's length (x from -50 to 50, the area's own
/// place), as one level surface with no piece lying on another. The
/// lines and any chequered band are pieces of the road itself, the
/// grass meets the road's edges corner to corner, and every square is
/// small near the road. (Layers laid a few centimetres over each other
/// fought in the depth test: grass showed through the road.)
///
/// [bands]: the middles of chequered bands across the road in this
/// piece (its own x).
class RoadSurfaces {
  RoadSurfaces({
    required this.asphalt,
    required this.asphaltMetres,
    required this.paint,
    required this.grass,
    required this.chequer,
  });
  final Surface asphalt, paint, grass, chequer;
  final double asphaltMetres;

  /// Grass squares this many metres across in the texture.
  static const grassTile = 4.0;

  /// Across the road (lanes): the edge lines and the middle line are
  /// pieces of their own.
  static const _lanes = [
    -4.0, -3.8, -3.65, -3.0, -2.0, -1.0, -0.07, //
    0.07, 1.0, 2.0, 3.0, 3.65, 3.8, 4.0,
  ];

  /// Out from the road's middle (metres, straight across +Z or -Z): the
  /// grass's rows beyond the edge, small near the road.
  static const _out = [
    6.0, 8.0, 10.0, 12.0, 15.0, 18.0, 22.0, 27.0, 33.0, 40.0, //
    50.0, 65.0, 85.0, 110.0, 140.0, 180.0, 240.0,
  ];

  Node build(List<double> bands) {
    const half = ChaseRoad.width / 2;
    // Stops along: every metre, and each band's two sides.
    final xs = <double>{for (var x = -50; x <= 50; x++) x.toDouble()};
    for (final b in bands) {
      for (final e in [b - 0.6, b + 0.6]) {
        if (e > -50 && e < 50) xs.add(e);
      }
    }
    final along = xs.toList()..sort();
    final road = MeshBuilder(), lines = MeshBuilder(), band = MeshBuilder();
    final grass = MeshBuilder();

    // A triangle, wound counter-clockwise seen from above.
    void tri(MeshBuilder b, int i, int j, int k, List<Vector3> p) {
      final e1 = p[1] - p[0], e2 = p[2] - p[0];
      if (e1.z * e2.x - e1.x * e2.z >= 0) {
        b.triangle(i, j, k);
      } else {
        b.triangle(i, k, j);
      }
    }

    void quad(
      MeshBuilder b,
      Vector3 a,
      Vector3 c,
      Vector3 d,
      Vector3 e,
      (double, double) Function(Vector3 p, int corner) uv,
    ) {
      int v(Vector3 p, int n) {
        final (u, w) = uv(p, n);
        return b.vertex(p.x, 0, p.z, 0, 1, 0, u, w);
      }

      final i0 = v(a, 0), i1 = v(c, 1), i2 = v(d, 2), i3 = v(e, 3);
      tri(b, i0, i1, i2, [a, c, d]);
      tri(b, i1, i3, i2, [c, e, d]);
    }

    double? bandAt(double x) {
      for (final b in bands) {
        if (x > b - 0.6 && x < b + 0.6) return b;
      }
      return null;
    }

    for (var s = 0; s + 1 < along.length; s++) {
      final x0 = along[s], x1 = along[s + 1], xm = (x0 + x1) / 2;
      final onBand = bandAt(xm);
      final dash = (xm + 50) % 10 < 4;
      for (var q = 0; q + 1 < _lanes.length; q++) {
        final l0 = _lanes[q], l1 = _lanes[q + 1], lm = (l0 + l1) / 2;
        final MeshBuilder b;
        (double, double) Function(Vector3, int) uv;
        if (onBand != null) {
          b = band;
          final bb = onBand;
          uv = (p, n) => (
            (n.isEven ? l0 : l1) / 2 + 2,
            ((n < 2 ? x0 : x1) - bb + 0.6) / 2,
          );
        } else if (lm.abs() > 3.65 && lm.abs() < 3.8 ||
            lm.abs() < 0.07 && dash) {
          b = lines;
          uv = (p, n) => (0, 0);
        } else {
          b = road;
          uv = (p, n) => (
            ((n.isEven ? l0 : l1) + half) / asphaltMetres,
            ((n < 2 ? x0 : x1) + 50) / asphaltMetres,
          );
        }
        quad(
          b,
          ChaseRoad.at(x0, l0),
          ChaseRoad.at(x0, l1),
          ChaseRoad.at(x1, l0),
          ChaseRoad.at(x1, l1),
          uv,
        );
      }
      // The grass either side, from the road's edge out.
      for (final side in [-1.0, 1.0]) {
        Vector3 ring(double x, int r) => r == 0
            ? ChaseRoad.at(x, side * half)
            : Vector3(x, 0, ChaseRoad.centreZ(x) + side * _out[r - 1]);
        for (var r = 0; r < _out.length; r++) {
          quad(
            grass,
            ring(x0, r),
            ring(x0, r + 1),
            ring(x1, r),
            ring(x1, r + 1),
            (p, n) => (p.x / grassTile, p.z / grassTile),
          );
        }
      }
    }
    final root = Node(name: 'road and grass');
    for (final (name, b, m) in [
      ('grass', grass, this.grass),
      ('road', road, asphalt),
      ('road lines', lines, paint),
      ('line', band, chequer),
    ]) {
      final mesh = b.build();
      if (mesh.indices.isEmpty) continue;
      // (Layer 0: the depth nudge of layers -1 and -2 loses the parts of
      // a triangle that reaches behind the camera; nothing lies under
      // these, so they need none.)
      root.add(Node(name: name, mesh: mesh, material: m));
    }
    return root;
  }
}

/// A chequered banner over the road at [x] (a start or a finish line,
/// the band across the road being part of the road's own surface): two
/// posts and a chequered banner, no words.
Node chequerGantry(double x, Surface chequer) {
  const half = ChaseRoad.width / 2;
  final root = Node(name: 'gantry');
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
  return root;
}

/// The world: the sky, the road and its grass (pieces made as the
/// camera reaches them), the Room Creator areas' trees and things (laid
/// end to end; [follow] keeps the four round the camera in place; their
/// own ground is left out, the road's grass is the ground), and the
/// start and finish gantries.
class ChaseWorld {
  ChaseWorld._(this.scene, this._areas, this._floor, this._lines);
  final Scene scene;
  final List<RoomView> _areas;
  final RoadSurfaces _floor;
  final List<double> _lines;
  final _pieces = <int, Node>{};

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
    Future<Surface> finish(String id) async {
      final f = roomFinish(id, FinishUse.floor);
      return Surface(texture: await imageFromArgb(f.pixels(), f.size, f.size));
    }

    const n = 16;
    final px = Uint32List(n * n);
    for (var j = 0; j < n; j++) {
      for (var i = 0; i < n; i++) {
        px[j * n + i] = ((i ~/ 2) + (j ~/ 2)).isEven ? 0xFFF0EEE6 : 0xFF18181C;
      }
    }
    final chequer = Surface(texture: await imageFromArgb(px, n, n));
    final floor = RoadSurfaces(
      asphalt: await finish('asphalt'),
      asphaltMetres: roomFinish('asphalt', FinishUse.floor).metres * 2,
      paint: Surface(color: 0xFFE6E4DA),
      grass: await finish('phMeadow'),
      chequer: chequer,
    );
    final views = <RoomView>[];
    for (var i = 0; i < areas; i++) {
      final v = await instantiateRoom(
        buildRoomModel(roadsideArea(i, seed: seed)),
      );
      // (The road's grass is the ground.)
      for (final c in v.root.children) {
        if (c.name == 'floor') c.visible = false;
      }
      scene.root.add(v.root);
      views.add(v);
    }
    for (final x in lines) {
      scene.root.add(chequerGantry(x, chequer));
    }
    return ChaseWorld._(scene, views, floor, lines);
  }

  /// Puts the world round [eye] (the camera): the areas' things for the
  /// area it is in, one behind and two ahead; the road and grass two
  /// areas either way.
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
    for (final p in _pieces.values) {
      p.visible = false;
    }
    for (var i = k - 2; i <= k + 2; i++) {
      final p = _pieces.putIfAbsent(i, () {
        final at = i * ChaseRoad.period;
        final piece = _floor.build([
          for (final x in _lines)
            if ((x - at).abs() < 51) x - at,
        ])..position = Vector3(at, 0, 0);
        return scene.root.add(piece);
      });
      p.visible = true;
    }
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
