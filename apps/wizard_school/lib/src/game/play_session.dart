/// One place being played, frame by frame. No widgets: the page shows
/// it, tests and review pictures run it as it is.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../feel/tuning.dart';
import '../scene/coins_view.dart';
import '../scene/hero_view.dart';
import '../scene/person_view.dart';
import '../scene/place_view.dart';
import '../sim/hero.dart';
import '../sim/pickups.dart';
import '../sim/talk.dart';
import 'chase_camera.dart';
import 'input.dart';
import 'yard_story.dart';

class PlaySession {
  PlaySession(
    this.place,
    this.girl,
    this.coins,
    this.coinsView,
    this.teacher, {
    this.tuning = const Tuning(),
    double fallenBelow = -2.2,
  }) : hero = Hero(place.data.solids, tuning: tuning, fallenBelow: fallenBelow),
       camera = ChaseCamera(place.data.solids, tuning: tuning) {
    place.light(scene);
    scene.root
      ..add(place.root)
      ..add(girl.root)
      ..add(coinsView.root)
      ..add(teacher.root);
    final p = teacher.root.position;
    hero.others.add((p.x, p.z, 0.3));
    toStart();
  }

  final PlaceView place;
  final HeroView girl;
  final Pickups coins;
  final CoinsView coinsView;
  final PersonView teacher;

  /// Plays a sound of the library by its name.
  void Function(String name) play = (_) {};

  /// What is being said (null: nobody talks).
  Talk? talk;
  bool _met = false, _talkHeld = false, _jumpHeld = false;

  /// In reach of the teacher, on her feet.
  bool get canTalk {
    if (talk != null || !hero.grounded) return false;
    final p = teacher.root.position;
    final dx = p.x - hero.x, dz = p.z - hero.z;
    return dx * dx + dz * dz < 1.9 * 1.9 && (p.y - hero.y).abs() < 0.6;
  }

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
    // (The jump button moves the talk on too: the one most pressed.)
    final talks = a.talk && !_talkHeld;
    final jumps = a.jump && !_jumpHeld;
    _talkHeld = a.talk;
    _jumpHeld = a.jump;
    if (talk case final Talk t) {
      if (talks || jumps) {
        if (t.whole) play('ui_text_next');
        t.press();
      }
      t.advance(dt, () => play('ui_text_low'));
      if (t.done) {
        talk = null;
        camera.release();
        // (Held on from the last press: not a jump.)
        _swallow = true;
      }
      a = const Asked();
    } else if (talks && canTalk) {
      _begin();
      a = const Asked();
    }
    if (_swallow) {
      if (_jumpHeld && talk == null) {
        a = Asked(x: a.x, y: a.y, lookX: a.lookX, lookY: a.lookY);
      } else {
        _swallow = talk != null;
      }
    }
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

  bool _swallow = false;

  void _begin() {
    final p = teacher.root.position;
    final dx = p.x - hero.x, dz = p.z - hero.z;
    final d = math.max(0.01, math.sqrt(dx * dx + dz * dz));
    final ux = dx / d, uz = dz / d;
    hero.facing = math.atan2(dx, dz);
    teacher.root.rotation = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      math.atan2(-dx, -dz),
    );
    // Over her shoulder, close, the teacher's face in the upper half.
    camera.hold(
      Vector3(
        hero.x - ux * 1.15 + uz * 0.75,
        hero.y + 1.75,
        hero.z - uz * 1.15 - ux * 0.75,
      ),
      Vector3(p.x, p.y + teacher.height * 0.68, p.z),
    );
    talk = Talk(teacherSays(left: coins.left, met: _met));
    _met = true;
  }

  void _show(double dt, Asked a) {
    final s = _owed / Hero.step;
    double between(double from, double to) => from + (to - from) * s;
    final x = between(_px, hero.x), z = between(_pz, hero.z);
    // (A step up is eased in the picture: hero.stepped.)
    final y = hero.grounded ? hero.y : between(_py, hero.y);
    girl.pose(hero, x, y, z, dt);
    if (hero.state != HeroState.fallen) {
      coins.advance(
        x,
        y + 0.8,
        z,
        dt,
        (c) => play(c.kind == 'coinRare' ? 'ui_pickup_rare_dry' : 'ui_coin'),
      );
    }
    coinsView.advance(dt);
    final t = talk;
    teacher.advance(
      dt,
      move: t == null || t.whole ? 'idle' : t.line.move,
      talking: t != null && !t.whole,
    );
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
    if (camera.distance < 0.55 && talk == null) girl.root.visible = false;
    place.follow(camera.camera);
  }
}
