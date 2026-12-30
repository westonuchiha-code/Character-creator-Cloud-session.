/// One place being played, frame by frame. No widgets: the page shows
/// it, tests and review pictures run it as it is.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../feel/tuning.dart';
import '../scene/coins_view.dart';
import '../scene/effects_view.dart';
import '../scene/hero_view.dart';
import '../scene/person_view.dart';
import '../scene/place_view.dart';
import '../sim/bell_run.dart';
import '../sim/hero.dart';
import '../sim/moving.dart';
import '../sim/pickups.dart';
import '../sim/spell.dart';
import '../sim/talk.dart';
import 'chase_camera.dart';
import 'input.dart';
import 'playing.dart';
import 'yard_story.dart';

/// The effects used here, by the creators' names.
const gameEffects = [
  _jet, _puff, 'crit_star_burst', 'landing_dust', 'splash_small', //
];
const _jet = 'smoke_jet_violet', _puff = 'smoke_burst_hand_violet';

/// A spot to get to: its middle, on the ground there.
class Goal {
  const Goal(this.x, this.y, this.z, {this.near = 1.5});
  final double x, y, z, near;

  bool reached(Hero h) {
    final dx = h.x - x, dz = h.z - z;
    return h.grounded &&
        (h.y - y).abs() < 0.5 &&
        dx * dx + dz * dz < near * near;
  }
}

class PlaySession implements Playing {
  PlaySession(
    this.place,
    this.girl,
    this.coins,
    this.coinsView,
    this.teacher,
    this.effects, {
    this.goal,
    this.tuning = const Tuning(),
    double fallenBelow = -12,
  }) : hero = Hero(place.data.solids, tuning: tuning, fallenBelow: fallenBelow),
       camera = ChaseCamera(place.data.solids, tuning: tuning) {
    place.light(scene);
    scene.root
      ..add(place.root)
      ..add(girl.root)
      ..add(coinsView.root)
      ..add(teacher.root)
      ..add(effects.root);
    final p = teacher.root.position;
    hero.others.add((p.x, p.z, 0.3));
    hero.drops.addAll(place.data.drops);
    workings.tell = _happened;
    hero.pullUp = girl.pullUp;
    toStart();
  }

  final PlaceView place;
  final HeroView girl;
  final Pickups coins;
  final CoinsView coinsView;
  final PersonView teacher;
  final EffectsView effects;

  /// Her spell, and the crates it breaks.
  late final caster = Caster(place.data.solids, [
    for (final b in place.data.breakables) Castable(b.node, b.x, b.y, b.z),
  ]);

  /// The crates to push, plates and gates.
  late final workings = workingsOf(place.data);

  /// Where she must get to (null: nowhere), and the run there against
  /// the bell.
  final Goal? goal;
  BellRun run = BellRun();

  /// The best run since the game was opened.
  BellRun? best;

  @override
  bool get over => run.over;
  @override
  bool get talking => talk != null;
  @override
  bool get casts => true;

  @override
  void quiet() {
    hush('magic_charge_loop');
    hush('world_push_loop');
  }

  /// Back at the start, everything as it was.
  @override
  void again() {
    hush('magic_charge_loop');
    hush('world_push_loop');
    workings.reset();
    place.mend();
    coins.reset();
    caster.reset();
    talk = null;
    aim = null;
    run = BellRun();
    _falls = hero.falls;
    toStart();
  }

  void _runOn(double dt, Asked a) {
    if (goal == null || run.over) return;
    if (a.x != 0 || a.y != 0 || a.jump || a.cast) run.start();
    run.advance(dt, (what) => play(_runSounds[what]!));
    if (goal!.reached(hero)) {
      // (With those still flying to her.)
      run.arrive(coins.worth + coins.coming);
      play(switch (run.grade) {
        Grade.a => 'ui_level_up',
        Grade.b || Grade.c => 'ui_quest_done',
        _ => 'ui_error',
      });
    }
    if (run.over) {
      hush('magic_charge_loop');
      hush('world_push_loop');
      final b = best;
      if (run.arrived &&
          (b == null ||
              run.grade.index < b.grade.index ||
              run.grade == b.grade && run.points > b.points)) {
        best = run;
      }
    }
  }

  static const _runSounds = {
    'beep': 'ui_count_beep',
    'bell': 'thing_phone_ring_real',
    'shut': 'ui_error',
  };

  /// What a spell cast now would go to.
  Castable? aim;
  bool _castHeld = false;
  double _trail = 0;

  /// Plays a sound of the library by its name.
  @override
  void Function(String name) play = (_) {};

  /// Ends a looping one.
  @override
  void Function(String name) hush = (_) {};

  /// What is being said (null: nobody talks).
  Talk? talk;
  bool met = false;
  bool _talkHeld = false, _jumpHeld = false;

  /// In reach of the teacher, on her feet.
  @override
  bool get canTalk {
    if (talk != null || !hero.grounded) return false;
    final p = teacher.root.position;
    final dx = p.x - hero.x, dz = p.z - hero.z;
    return dx * dx + dz * dz < 1.9 * 1.9 && (p.y - hero.y).abs() < 0.6;
  }

  final Tuning tuning;
  final Hero hero;
  @override
  final ChaseCamera camera;
  @override
  final Scene scene = Scene();

  /// The clean look (`RenderOptions.clean`: full resolution, smooth
  /// textures and edges), seeing across the place: no fog.
  @override
  final RenderOptions options = const RenderOptions(
    lowRes: 0,
    wobble: false,
    smoothTextures: true,
    pixelLighting: true,
    mipmaps: true,
    antiAlias: true,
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

  @override
  void advance(double dt, Asked a) {
    if (run.over) a = const Asked();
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
    if (talk == null) _runOn(dt, a);
    if (run.over) a = const Asked();
    if (a.cast && !_castHeld && !caster.busy && hero.grounded && talk == null) {
      caster.begin();
      play('magic_charge_loop');
    }
    _castHeld = a.cast;
    aim = talk == null && hero.grounded && (caster.busy || !canTalk)
        ? caster.target(hero.x, hero.y + 1.1, hero.z, hero.facing)
        : null;
    if (caster.busy) {
      // She stands to cast, and turns to what it is meant for.
      if (aim case final Castable c) {
        final to = math.atan2(c.x - hero.x, c.z - hero.z);
        hero.facing += wrap(to - hero.facing) * (1 - math.exp(-12 * dt));
      } else if (a.x != 0 || a.y != 0) {
        final to = math.atan2(
          a.x * math.cos(camera.yaw) - a.y * math.sin(camera.yaw),
          -a.x * math.sin(camera.yaw) - a.y * math.cos(camera.yaw),
        );
        hero.facing += wrap(to - hero.facing) * (1 - math.exp(-6 * dt));
      }
      a = Asked(lookX: a.lookX, lookY: a.lookY, behind: a.behind);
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
      workings.advance(Hero.step, hero, wish);
      final was = hero.falls;
      final climbs = hero.climbs;
      hero.advance(wish);
      if (hero.climbs > climbs) play('body_grab');
      if (hero.falls > was && (hero.into?.water ?? false)) _splash();
    }
    if (hero.falls > _falls && hero.state != HeroState.fallen) {
      _falls = hero.falls;
      _arrive();
      return;
    }
    _show(dt, a);
  }

  bool _swallow = false;

  /// The jump button held now does nothing till it is let go.
  @override
  void swallowJump() => _swallow = _jumpHeld = true;

  void _splash() {
    play('body_splash');
    final at = Vector3(hero.x, hero.into!.y + 0.8, hero.z);
    effects.play('splash_small', at, size: 2.2);
  }

  void _happened(String what, MovingBox at) {
    switch (what) {
      case 'push':
        play('world_push_loop');
      case 'pushed':
        hush('world_push_loop');
        effects.play('landing_dust', Vector3(at.x, at.bottom + 0.02, at.z));
      case 'plate':
        play('world_button_floor');
      case 'shake':
        effects.play('landing_dust', Vector3(at.x, at.bottom - 0.05, at.z));
      case 'gate':
        play('world_gate');
    }
  }

  Bolt _blow() {
    final from = girl.lips;
    final c = aim;
    final to = c == null
        ? Vector3(math.sin(hero.facing), 0, math.cos(hero.facing))
        : (Vector3(c.x, c.y, c.z) - from).normalized();
    hush('magic_charge_loop');
    effects.play(_jet, from, size: caster.big ? 1.2 : 0.8, way: to);
    play(caster.big ? 'magic_cast' : 'magic_wind_cast');
    return Bolt(from.x, from.y, from.z, to.x, to.y, to.z, big: caster.big);
  }

  void _cast(double dt) {
    if (hero.grounded || caster.step == CastStep.blow) {
      caster.advance(dt, down: _castHeld, blow: _blow);
    }
    // (It is seen as the puffs it leaves behind.)
    _trail += dt;
    if (_trail > 0.045) {
      _trail = 0;
      for (final b in caster.bolts) {
        effects.play(_puff, Vector3(b.x, b.y, b.z), size: b.big ? 0.7 : 0.4);
      }
    }
    caster.fly(
      dt,
      hit: (c, b) => _smash(c),
      lost: (b) =>
          effects.play(_puff, Vector3(b.x, b.y, b.z), size: b.big ? 1.2 : 0.8),
    );
    effects.advance(dt, camera.camera);
  }

  void _smash(Castable c) {
    final b = place.data.breakables.firstWhere((b) => b.node == c.id);
    place.smash(b);
    play('world_crate_break');
    final at = Vector3(c.x, c.y, c.z);
    final floor = place.data.solids.floorBelow(c.x, c.z, c.y + 0.5)?.y ?? 0;
    effects
      ..play('crit_star_burst', at)
      ..play(_puff, at, size: 1.3)
      ..play('landing_dust', Vector3(c.x, floor + 0.02, c.z), size: 1.5);
    final mine = coins.all.where((p) => p.inside == c.id).toList();
    for (final (i, p) in mine.indexed) {
      final a = hero.facing + math.pi / 2 + i * math.pi;
      p.throwOut(math.sin(a) * 1.3, math.cos(a) * 1.3, floor + 0.75);
    }
  }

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
    talk = Talk(teacherSays(left: coins.left, met: met));
    met = true;
  }

  void _show(double dt, Asked a) {
    final s = _owed / Hero.step;
    double between(double from, double to) => from + (to - from) * s;
    final x = between(_px, hero.x), z = between(_pz, hero.z);
    // (A step up is eased in the picture: hero.stepped.)
    final y = hero.grounded ? hero.y : between(_py, hero.y);
    girl.pose(
      hero,
      x,
      y,
      z,
      dt,
      cast: caster.step,
      pushed: workings.against?.box,
    );
    place.show();
    if (hero.state != HeroState.fallen) {
      coins.advance(
        x,
        y + 0.8,
        z,
        dt,
        (c) => play(c.kind == 'coinRare' ? 'ui_pickup_rare_dry' : 'ui_coin'),
        open: !run.over,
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
    _cast(dt);
    place.follow(camera.camera);
  }
}
