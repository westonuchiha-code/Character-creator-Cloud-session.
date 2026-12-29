/// One place being played, frame by frame. No widgets: the page shows
/// it, tests and review pictures run it as it is.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../feel/tuning.dart';
import '../scene/hero_view.dart';
import '../scene/place_view.dart';
import '../sim/hero.dart';
import 'chase_camera.dart';
import 'input.dart';

class PlaySession {
  PlaySession(
    this.place,
    this.girl, {
    this.tuning = const Tuning(),
    double fallenBelow = -2.2,
  }) : hero = Hero(place.data.solids, tuning: tuning, fallenBelow: fallenBelow),
       camera = ChaseCamera(place.data.solids, tuning: tuning) {
    place.light(scene);
    scene.root
      ..add(place.root)
      ..add(girl.root);
    toStart();
  }

  final PlaceView place;
  final HeroView girl;
  final Tuning tuning;
  final Hero hero;
  final ChaseCamera camera;
  final Scene scene = Scene();

  /// The PS1 look, seeing across the place.
  final RenderOptions options = const RenderOptions(
    drawDistance: 160,
    fog: false,
  );

  double _owed = 0, _px = 0, _py = 0, _pz = 0;
  int _falls = 0;
  bool _behindHeld = false;

  void toStart() {
    final d = place.data;
    hero.placeAt(d.startX, d.startZ, face: d.startFacing);
    _arrive();
  }

  void _arrive() {
    _px = hero.x;
    _py = hero.y;
    _pz = hero.z;
    _owed = 0;
    camera.snap(hero.x, hero.y, hero.z, hero.facing);
    _show(0, const Asked());
  }

  void advance(double dt, Asked a) {
    if (a.behind && !_behindHeld) camera.behind(hero.facing);
    _behindHeld = a.behind;
    // The stick as the camera sees it.
    final k = a.walk ? 0.5 : 1.0;
    final sin = math.sin(camera.yaw), cos = math.cos(camera.yaw);
    final wish = HeroWish(
      x: (a.x * cos - a.y * sin) * k,
      z: (-a.x * sin - a.y * cos) * k,
      jump: a.jump,
    );
    _owed = math.min(_owed + dt, 0.1);
    while (_owed >= Hero.step) {
      _owed -= Hero.step;
      _px = hero.x;
      _py = hero.y;
      _pz = hero.z;
      hero.advance(wish);
    }
    if (hero.falls > _falls && hero.state != HeroState.fallen) {
      _falls = hero.falls;
      _arrive();
      return;
    }
    _show(dt, a);
  }

  void _show(double dt, Asked a) {
    final s = _owed / Hero.step;
    double between(double from, double to) => from + (to - from) * s;
    final x = between(_px, hero.x), z = between(_pz, hero.z);
    // (A step up is eased in the picture: hero.stepped.)
    final y = hero.grounded ? hero.y : between(_py, hero.y);
    girl.pose(hero, x, y, z, dt);
    if (hero.state != HeroState.fallen) {
      camera.follow(
        x,
        y,
        z,
        grounded: hero.grounded,
        dt: dt,
        lookX: a.lookX,
        lookY: a.lookY,
      );
    }
    // (Too close to see past her: she is left out.)
    if (camera.distance < 0.55) girl.root.visible = false;
    place.follow(camera.camera);
  }
}
