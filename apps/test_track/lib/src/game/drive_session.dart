/// One drive: a car in an area, with everything that goes on each frame
/// (the physics, the drawn car, the camera, the skid marks, the lap
/// clock and putting the car back on the road). No widgets: the page
/// shows it, tests and review pictures run it as it is.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart' show Json;
import '../scene/area_view.dart';
import '../scene/car_view.dart';
import '../scene/skid_marks.dart';
import '../scene/tyre_smoke.dart';
import '../sim/car_body.dart';
import '../sim/controls.dart';
import '../sim/driving_sim.dart';
import '../sim/tuning.dart';
import '../sim/vec.dart';
import '../world/tracks.dart';
import '../world/world.dart';
import 'follow_camera.dart';
import 'lap_timer.dart';

class DriveSession {
  DriveSession(
    this.area,
    this.view, {
    DrivingTuning tuning = const DrivingTuning(),
    SmokeKit? smoke,
  }) : world = World.single(area.area),
       skids = SkidMarks(
         area.area.extras['skidMarks'] as Json?,
         area.skidPictures,
       ) {
    sim = DrivingSim(world, tuning: tuning);
    car = sim.addCar(view.spec);
    camera = FollowCamera(world);
    track = area.area.tracks.firstOrNull;
    if (track case final Track t) laps = LapTimer(t.length);
    area.lightScene(scene);
    scene.root
      ..add(area.root)
      ..add(skids.root)
      ..add(view.shadow)
      ..add(view.root);
    if (smoke != null) {
      this.smoke = TyreSmoke(smoke, view.tyreSeats);
      scene.root.add(this.smoke!.root);
    }
    options = RenderOptions.clean.copyWith(drawDistance: area.reach * 1.3);
    toStart();
  }

  final AreaView area;
  final CarView view;
  final World world;
  final SkidMarks skids;

  /// The tyres' smoke (null: its files were not given).
  TyreSmoke? smoke;
  late final DrivingSim sim;
  late final CarBody car;
  late final FollowCamera camera;

  final Scene scene = Scene();

  /// The clean look, seeing right across the area.
  late final RenderOptions options;

  /// The race track here (null: streets only) and its clock.
  Track? track;
  LapTimer? laps;
  int _nearTrack = 0;

  /// Times the car was put back by itself (it fell off the area's edge).
  int falls = 0;

  /// Where the car last stood on ground.
  Vec3 _lastGround = Vec3.zero;

  /// On the start grid, or on the road nearest the area's middle.
  void toStart() {
    final grid = track?.grid ?? const [];
    if (grid.isNotEmpty) {
      final g = grid.first;
      _put(g.position, math.atan2(g.forward.x, g.forward.z));
      return;
    }
    final s = world.resetSpot(Vec3.zero);
    if (s != null) _put(s.position, s.yaw);
  }

  /// Back on the road nearest the car, going the way it was going.
  void backOnRoad() {
    final s = world.resetSpot(car.origin, facing: car.forward);
    if (s != null) _put(s.position, s.yaw);
  }

  void _put(Vec3 at, double yaw) {
    car.placeOn(world, at.x, at.z, yaw, below: at.y + 0.5);
    _lastGround = car.origin;
    skids.lift();
    smoke?.clear();
    camera.snap();
    _nearTrack = -1;
    _pose(0);
  }

  /// It went over the edge of the ground: put back on a road a little
  /// way in from there, as soon as it is well under where it left; the
  /// lane that leads in when there is one beside it.
  void _catchFall() {
    if (car.wheelsOnGround > 0) {
      _lastGround = car.origin;
      return;
    }
    final at = car.origin;
    final gone = world.areasAt(at.x, at.z).isEmpty;
    if (at.y > _lastGround.y - (gone ? 1.5 : 12)) return;
    final middle = (area.area.boundsMin + area.area.boundsMax) / 2;
    final inward = Vec3(
      middle.x - _lastGround.x,
      0,
      middle.z - _lastGround.z,
    ).normalized(Vec3.unitZ);
    final s = world.resetSpot(_lastGround + inward * 14, facing: inward);
    if (s == null) return;
    falls++;
    _put(s.position, s.yaw);
  }

  /// Moves everything on by [dt] seconds with [controls] held.
  void advance(double dt, CarControls controls) {
    car.controls = controls;
    sim.advance(dt);
    skids.follow(car);
    _catchFall();
    _lap(dt);
    _pose(dt);
  }

  void _pose(double dt) {
    view.pose(car, sim.alpha, world);
    final (at, turned) = car.drawn(sim.alpha);
    camera.follow(car, at, turned, dt);
    smoke?.follow(car, at - car.origin, dt);
  }

  /// Hides what the camera cannot see in a view [aspect] times as wide
  /// as high (before drawing).
  /// Turns the smoke to it.
  void cull(double aspect) => seenFrom(camera.camera, aspect);

  /// The same for another camera (a picture from beside the car).
  void seenFrom(Camera from, double aspect) {
    area.cull(from, aspect);
    smoke?.face(from);
  }

  /// How far round the track the car is, metres.
  double trackDistance = 0;

  void _lap(double dt) {
    final t = track;
    if (t == null) return;
    final line = t.centreLine;
    final n = line.length;
    if (n < 2) return;
    final o = car.origin;
    // The nearest point of the middle line, close to the last one (or
    // anywhere, after a reset).
    var best = 0;
    var bestD = double.infinity;
    final all = _nearTrack < 0;
    for (var k = all ? 0 : -8; k <= (all ? n - 1 : 8); k++) {
      final i = all ? k : (_nearTrack + k) % n;
      final p = line[i];
      final d = (p - o).length2;
      if (d < bestD) {
        bestD = d;
        best = i;
      }
    }
    if (!all && bestD > 20 * 20) {
      _nearTrack = -1;
      laps!.update(trackDistance, dt);
      return;
    }
    _nearTrack = best;
    // How far past that point, along the line there.
    final a = line[(best - 1) % n], b = line[(best + 1) % n];
    final along = (b - a).normalized(Vec3.unitZ);
    final each = t.length / n;
    trackDistance = (best * each + (o - line[best]).dot(along)) % t.length;
    laps!.update(trackDistance, dt);
  }
}
