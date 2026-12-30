/// One drive: a car in an area, with everything that goes on each frame
/// (the physics, the drawn car, the camera, the skid marks, the lap
/// clock and putting the car back on the road). No widgets: the page
/// shows it, tests and review pictures run it as it is.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';

import '../scene/area_view.dart';
import '../scene/car_lamps.dart';
import '../scene/car_view.dart';
import '../scene/rail_breaks.dart';
import '../scene/skid_marks.dart';
import '../scene/tyre_smoke.dart';
import '../sim/car_body.dart';
import '../sim/controls.dart';
import '../sim/driving_sim.dart';
import '../sim/ground.dart';
import '../sim/tuning.dart';
import '../sim/vec.dart';
import '../world/tracks.dart';
import '../world/world.dart';
import 'drive_place.dart';
import 'follow_camera.dart';
import 'lap_timer.dart';
import 'stuck_watch.dart';
import 'world_place.dart';

class DriveSession {
  /// A drive in one exported area.
  DriveSession(
    AreaView area,
    CarView view, {
    DrivingTuning tuning = const DrivingTuning(),
    SmokeKit? smoke,
  }) : this.inPlace(AreaPlace(area), view, tuning: tuning, smoke: smoke);

  /// A drive in any place (an area, or a big world).
  DriveSession.inPlace(
    this.place,
    this.view, {
    DrivingTuning tuning = const DrivingTuning(),
    SmokeKit? smoke,
  }) : skids = SkidMarks(place.skidInfo, place.skidPictures) {
    sim = DrivingSim(place.ground, tuning: tuning);
    car = sim.addCar(view.spec);
    camera = FollowCamera(place.ground);
    track = place.track;
    if (track case final Track t) {
      laps = LapTimer(t.length, open: !t.closed);
    }
    place.lightScene(scene);
    lamps = CarLampLights(view.lampsThere);
    view.light(_onThings);
    scene.root
      ..add(place.root)
      ..add(skids.root)
      ..add(view.shadow)
      ..add(view.root);
    breaks = RailBreaks(place.rails, pieces: place.railPieces, effects: smoke);
    scene.root.add(breaks.root);
    if (smoke != null) {
      this.smoke = TyreSmoke(smoke, view.tyreSeats);
      scene.root.add(this.smoke!.root);
    }
    options = RenderOptions.clean.copyWith(drawDistance: place.drawDistance);
    toStart();
  }

  /// Where the drive is.
  final DrivePlace place;

  /// The area and its world, when the drive is in one exported area.
  AreaView get area => (place as AreaPlace).view;
  World get world => (place as AreaPlace).world;

  final CarView view;
  final SkidMarks skids;

  /// The tyres' smoke (null: its files were not given).
  TyreSmoke? smoke;
  late final DrivingSim sim;
  late final CarBody car;
  late final FollowCamera camera;

  /// (Its own light is plain white: the world's is baked in its colours,
  /// and only lamps light it further.)
  final Scene scene = Scene(ambient: 0xFFFFFFFF, sunColor: 0xFF000000);

  /// Guardrails breaking, as it is seen.
  late final RailBreaks breaks;

  /// The light the car's lamps throw, and how much ([LampTuning]).
  late final CarLampLights lamps;

  /// Whether the lamps light the world: with a graphics card only (the
  /// Classic renderer would work every corner out on the processor).
  bool beams = GpuRenderer.enabled && GpuRenderer.available;

  /// The street lamps are on, by the world's clock (an area: as it was
  /// exported): the car's lamps come on with them.
  bool get dark => switch (place) {
    WorldPlace(:final streamer) => streamer.blend.lightsOn,
    AreaPlace(:final view) => view.lightsOn,
    _ => false,
  };

  /// The hour's light on things.
  int get _onThings => switch (place) {
    WorldPlace(:final streamer) => streamer.blend.onThings,
    AreaPlace(:final view) => view.onThings,
    _ => 0xFFFFFFFF,
  };

  void _lightUp(Vec3 at, Quat turned, double kmh) {
    final on = beams && dark;
    lamps.shine(
      scene,
      on: on,
      brake: view.braking,
      reverse: view.reversing,
      at: at,
      turned: turned,
      kmh: kmh,
      onThings: _onThings,
    );
    if (on == _takingLight) return;
    _takingLight = on;
    switch (place) {
      case WorldPlace(:final streamer):
        streamer.takingLight = on;
      case AreaPlace(:final view):
        view.takingLight = on;
    }
    smoke?.takingLight = on;
  }

  bool _takingLight = false;

  /// The clean look, seeing right across the area.
  late final RenderOptions options;

  /// The race track here (null: streets only) and its clock.
  Track? track;
  LapTimer? laps;
  int _nearTrack = 0;

  /// Times the car was put back by itself (it fell off the area's edge).
  int falls = 0;

  /// Notices a car that cannot go on (`stuck.after`: how long it lies
  /// still first), and how often it was put back for that.
  final stuck = StuckWatch();
  int rescues = 0;

  /// Frames the car stood still for ground that was not loaded yet (a
  /// big world on a slow disk).
  int held = 0;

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
    final s = place.startSpot();
    if (s != null) _put(s.position, s.yaw);
  }

  /// Back on the road nearest the car, going the way it was going.
  void backOnRoad() {
    final s = place.resetSpot(car.origin, facing: car.forward);
    if (s != null) _put(s.position, s.yaw);
  }

  void _put(Vec3 at, double yaw) {
    car.placeOn(place.ground, at.x, at.z, yaw, below: at.y + 0.5);
    _lastGround = car.origin;
    skids.lift();
    smoke?.clear();
    stuck.clear();
    camera.snap();
    _nearTrack = -1;
    _pose(0);
  }

  final _under = GroundHit();

  /// It went over the edge of the ground, or has no ground under it:
  /// put back on a road a little way in from there, as soon as it is
  /// well under where it left; the lane that leads in when there is one
  /// beside it. A car with ground under it is left to fall however far
  /// (off a mountain road onto the road below): it lands and drives on.
  void _catchFall() {
    if (car.wheelsOnGround > 0) {
      _lastGround = car.origin;
      return;
    }
    final at = car.origin;
    final gone = place.gone(at);
    if (!gone && place.ground.surfaceBelow(at.x, at.z, at.y + 1.5, _under)) {
      return;
    }
    if (at.y > _lastGround.y - (gone ? 1.5 : 12)) return;
    final middle = place.middle;
    final inward = Vec3(
      middle.x - _lastGround.x,
      0,
      middle.z - _lastGround.z,
    ).normalized(Vec3.unitZ);
    final s = place.resetSpot(_lastGround + inward * 14, facing: inward);
    if (s == null) return;
    falls++;
    _put(s.position, s.yaw);
  }

  /// None of its wheels that touch anything is on a road.
  bool _offRoad() =>
      car.wheels.every((w) => !w.contact || !(w.surface?.road ?? false));

  /// Stuck: back on the road, as the button does it.
  void _catchStuck(double dt) {
    if (!stuck.step(car, dt, _offRoad)) return;
    stuck.clear();
    rescues++;
    backOnRoad();
  }

  /// Moves everything on by [dt] seconds with [controls] held.
  void advance(double dt, CarControls controls) {
    car.controls = controls;
    if (!place.before(dt, car)) {
      // (Held: nothing moves until the ground ahead is here.)
      held++;
      _pose(0);
      return;
    }
    sim.advance(dt);
    skids.follow(car);
    breaks.follow(car, place.ground, dt);
    _catchFall();
    _catchStuck(dt);
    _lap(dt);
    _pose(dt);
  }

  void _pose(double dt) {
    final (at, turned) = car.drawn(sim.alpha);
    final kmh = car.speedKmh.abs();
    view
      ..lightsOn = dark
      ..highBeam = lamps.highOf(kmh)
      ..pose(car, sim.alpha, place.ground);
    _lightUp(at, turned, kmh);
    camera.follow(car, at, turned, dt);
    smoke?.follow(car, at - car.origin, dt);
  }

  /// Hides what the camera cannot see in a view [aspect] times as wide
  /// as high (before drawing).
  /// Turns the smoke to it.
  void cull(double aspect) => seenFrom(camera.camera, aspect);

  /// The same for another camera (a picture from beside the car).
  void seenFrom(Camera from, double aspect) {
    place.show(scene, from, aspect, view);
    breaks.show(from, view.lightNow, takesLight: _takingLight);
    smoke
      ?..light(view.lightNow)
      ..face(from);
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
      if (!all && !t.closed && (_nearTrack + k < 0 || _nearTrack + k >= n)) {
        continue;
      }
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
    if (!t.closed) {
      // A run from start to finish: metres from the start line, less than 0
      // before it, more than its length past the finish.
      final a = line[math.max(0, best - 1)],
          b = line[math.min(n - 1, best + 1)];
      final along = (b - a).normalized(Vec3.unitZ);
      final s = best * t.length / (n - 1) + (o - line[best]).dot(along);
      laps!.update(s, dt);
      trackDistance = s.clamp(0.0, t.length);
      return;
    }
    // How far past that point, along the line there.
    final a = line[(best - 1) % n], b = line[(best + 1) % n];
    final along = (b - a).normalized(Vec3.unitZ);
    final each = t.length / n;
    trackDistance = (best * each + (o - line[best]).dot(along)) % t.length;
    laps!.update(trackDistance, dt);
  }
}
