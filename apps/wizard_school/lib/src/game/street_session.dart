/// The street being played: she runs from her door to the next street,
/// toast in her mouth, past the dogs, the cars, the cat and the man with
/// the monitors.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine3d/engine3d.dart';

import '../exports/glb.dart';
import '../feel/tuning.dart';
import '../scene/coins_view.dart';
import '../scene/effects_view.dart';
import '../scene/hero_view.dart';
import '../scene/place_view.dart';
import '../scene/see_past.dart';
import '../scene/shadow_view.dart';
import '../scene/street_view.dart';
import '../sim/bell_run.dart' show Grade;
import '../sim/hero.dart';
import '../sim/pickups.dart';
import '../sim/street_life.dart';
import '../sim/street_run.dart';
import '../sim/traffic.dart';
import 'chase_camera.dart';
import 'hud.dart';
import 'input.dart';
import 'playing.dart';
import 'street_story.dart';

/// What each knock costs her, out of 100.
const _costs = {'car': 35, 'dog': 20, 'cat': 15, 'man': 20};

/// Everything the street needs, loaded.
Future<(StreetSession, Hud)> loadStreet(
  Future<Uint8List> Function(String path) file,
) async {
  final street = await file('street.glb');
  final place = await PlaceView.load(street);
  final coins = Pickups(streetCoins(place.data.solids));
  final things = await loadGltf(await file('things.glb'), name: 'things');
  final toast = await file('toast.glb');
  final slice = Node(name: 'toast', children: [await loadGltf(toast)]);
  final (girl, coinsView, effects, hud, cars, dogs, cat, man) = await (
    (
      file('girl.glb'),
      file('wand.glb'),
    ).wait.then((f) => HeroView.load(f.$1, f.$2, tuning: Tuning.late)),
    file('coin.glb').then((f) => CoinsView.load({'coin': f}, coins.all)),
    EffectsView.load(const ['blunt_heavy_clean', 'landing_dust'], file),
    Hud.load(file),
    Future.wait([
      for (var i = 1; i <= 5; i++)
        (
          file('car$i.glb'),
          file('driver$i.glb'),
        ).wait.then((f) => CarView.load(f.$1, f.$2)),
    ]),
    Future.wait([
      for (var i = 1; i <= 3; i++)
        file('dog$i.glb').then((f) => AnimalView.load(f, once: ['attack'])),
    ]),
    file('cat.glb').then((f) => AnimalView.load(f, once: ['pounce'])),
    file('carrier.glb')
        .then((f) => CarrierView.load(f, things.find('obj_sgMonitor1')!)),
  ).wait;
  return (
    StreetSession(
      place,
      girl,
      coins,
      coinsView,
      effects,
      cars,
      dogs,
      cat,
      man,
      slice,
      GlbFile.parse(toast).extras['inMouth']! as Json,
      shadow: await ShadowView.make(),
      seePast: SeePast(GlbFile.parse(street), place.root),
    ),
    hud,
  );
}

class StreetSession implements Playing {
  StreetSession(
    this.place,
    this.girl,
    this.coins,
    this.coinsView,
    this.effects,
    this.carViews,
    this.dogViews,
    this.catView,
    this.manView,
    this.toast,
    this._inMouth, {
    this.tuning = Tuning.late,
    this.shadow,
    this.seePast,
  }) : hero = Hero(place.data.solids, tuning: tuning, fallenBelow: -12),
       camera = ChaseCamera(place.data.solids, tuning: tuning) {
    place.light(scene);
    scene.root
      ..add(place.root)
      ..add(girl.root)
      ..add(coinsView.root)
      ..add(catView.root)
      ..add(manView.root)
      ..add(effects.root);
    if (shadow case final ShadowView s) scene.root.add(s.root);
    for (final v in carViews) {
      scene.root.add(v.root);
    }
    for (final v in dogViews) {
      scene.root.add(v.root);
    }
    seePast?.movers.add(_manFades);
    girl.wandOut = false;
    hero
      ..pullUp = girl.pullUp
      ..tumbles = girl.tumbles;
    man.moves = manView.tumbles;
    place.data.solids.moving.addAll(traffic.cars.map((c) => c.box));
    again();
  }

  final PlaceView place;
  final HeroView girl;
  final Pickups coins;
  final CoinsView coinsView;
  final EffectsView effects;
  final List<CarView> carViews;
  final List<AnimalView> dogViews;
  final AnimalView catView;
  final CarrierView manView;

  /// Her slice of toast, and how it lies between her lips.
  final Node toast;
  final Json _inMouth;
  final Tuning tuning;
  final Hero hero;

  /// The shadow under her (null: none).
  final ShadowView? shadow;

  /// What fades before the camera (null: nothing).
  final SeePast? seePast;
  late final _manFades = Fading(manView.root, Bounds());

  late final Traffic traffic = streetTraffic(place.data, [
    for (final v in carViews) v.height,
  ]);
  late final DogPack dogs = streetDogs();
  late final RoofCat cat = streetCat(place.data.solids);
  late final Carrier man = streetCarrier(place.data.solids);
  late final SchoolDoors goal = streetEnd(place.data);

  StreetRun run = StreetRun();

  /// The best run since the game was opened.
  StreetRun? best;

  /// What knocked her down last, for as long as she is safe after it.
  double _safe = 0;

  @override
  final ChaseCamera camera;
  @override
  final Scene scene = Scene();
  @override
  final RenderOptions options = clearSight;
  @override
  void Function(String name) play = (_) {};
  @override
  bool get over => run.over;
  @override
  bool get canTalk => false;
  @override
  bool get talking => false;
  @override
  bool get casts => false;

  double _owed = 0, _px = 0, _py = 0, _pz = 0, _time = 0;
  bool _behindHeld = false, _swallow = false, _air = false;

  /// The dropped toast on its way to the ground (null: in her mouth).
  Loose? _dropped;
  Quaternion _held = Quaternion.identity();

  @override
  void again() {
    run = StreetRun();
    traffic.reset();
    dogs.reset();
    cat.reset();
    man.reset();
    coins.reset();
    _safe = 0;
    if (_dropped != null) scene.root.children.remove(toast);
    if (_dropped != null || !_bitten) girl.bite(toast, _inMouth);
    _bitten = true;
    _dropped = null;
    final d = place.data;
    hero
      ..tumble = null
      ..placeAt(d.startX, d.startZ, from: 1.5, face: d.startFacing);
    _px = hero.x;
    _py = hero.y;
    _pz = hero.z;
    _owed = 0;
    camera.snap(hero.x, hero.y, hero.z, hero.facing);
    _show(0, const Asked());
  }

  bool _bitten = false;

  @override
  void swallowJump() => _swallow = true;

  bool get _open => _safe <= 0 && !run.over && hero.state != HeroState.down;

  /// How far off something is heard.
  bool _near(double x, double z, double far) {
    final dx = x - hero.x, dz = z - hero.z;
    return dx * dx + dz * dz < far * far;
  }

  void _knocked(String by, double fromX, double fromZ, {double far = 0}) {
    if (!_open) return;
    final had = run.toast;
    run.knocked(_costs[by]!);
    // (Whatever it is, down she goes: the time it takes is what it costs.)
    hero.knock(fromX, fromZ, far: far, keepWay: true);
    _safe = hero.tumbles.whole + 1.3;
    play('body_land_heavy');
    effects.play(
      'blunt_heavy_clean',
      Vector3(
        hero.x + math.sin(hero.facing) * 0.3,
        hero.y + 1.1,
        hero.z + math.cos(hero.facing) * 0.3,
      ),
    );
    if (had) _dropToast();
  }

  /// The car's knock, from ([x], [z]): for the tools' pictures.
  void knockForPicture(double x, double z) => _knocked('car', x, z);

  void _dropToast() {
    girl.letGo(toast);
    final at = toast.position;
    _held = toast.rotation.clone();
    scene.root.add(toast);
    // (Up and over to one side, where she will not lie on it.)
    final sn = math.sin(hero.facing), cs = math.cos(hero.facing);
    _dropped = Loose(
      at.x,
      at.y,
      at.z,
      cs * 1.1 + sn * 0.4,
      3.4,
      -sn * 1.1 + cs * 0.4,
      hero.facing + 0.8,
    );
  }

  void _step(double dt, HeroWish wish) {
    final h = hero;
    traffic.advance(
      dt,
      (x: h.x, y: h.y, z: h.z, open: _open),
      others: [(man.x, man.z)],
      tell: _carTells,
      struck: (c) {
        play('car_bump');
        final v = c.speed;
        _knocked(
          'car',
          h.x - math.sin(c.facing),
          h.z - math.cos(c.facing),
          far: v * v / (2 * StreetCar.stops) + 1.5,
        );
      },
    );
    final wasZ = h.z;
    h.advance(wish);
    if (h.state != HeroState.down) {
      final z = dogs.hold(h.x, wasZ, h.z, h.y);
      if (z != h.z) {
        h.z = z;
        // (Still on her way up she keeps her run, and it takes her over.)
        if (h.grounded || h.vy <= 0) h.vz = 0;
      }
    }
    dogs.advance(
      dt,
      h.x,
      h.y,
      h.z,
      open: _open,
      tell: (what, d) => play('creature_dog_growl'),
      bitten: (d) => _knocked('dog', d.x, d.z),
    );
    cat.advance(
      dt,
      place.data.solids,
      (x: h.x, y: h.y, z: h.z, vx: h.vx, vz: h.vz, open: _open),
      wakes: catSees,
      tell: (what) {
        switch (what) {
          case 'meow':
            play('creature_cat_meow');
          case 'leap':
            play('creature_cat_hiss');
          case 'land':
            play('body_land');
            effects.play(
              'landing_dust',
              Vector3(cat.x, cat.y + 0.02, cat.z),
              size: 0.8,
            );
        }
      },
      struck: () => _knocked(
        'cat',
        h.x + (cat.homeX - h.x) * 0.1,
        h.z + (cat.homeZ - h.z) * 0.1,
      ),
    );
    if (!man.going && carrierGoes(h.x, h.z)) man.going = true;
    man.advance(dt, (what) {
      if (what == 'smash') play('world_glass_break');
      if (what == 'step' && _near(man.x, man.z, 14)) play('body_gear_rattle');
    });
    final dx = man.x - h.x, dz = man.z - h.z;
    if (_open &&
        !man.upset &&
        dx * dx + dz * dz < math.pow(tuning.radius + Carrier.wide, 2) &&
        (h.y - man.y).abs() < 1.6) {
      man.knock(h.x, h.z);
      _knocked('man', man.x + dx, man.z + dz);
    }
    h.others
      ..clear()
      ..addAll([if (man.fall == null) (man.x, man.z, 0.3)]);
    _dropped?.advance(
      dt,
      (place.data.solids.floorBelow(_dropped!.x, _dropped!.z, 1.5)?.y ?? 0) +
          0.004,
    );
  }

  void _carTells(String what, StreetCar c) {
    switch (what) {
      case 'horn':
        play(c == traffic.cars[1] ? 'car_horn_small' : 'car_horn');
      case 'brake':
        play('car_brake_squeal');
      case 'start':
        play('car_engine_start');
        play('car_horn_small');
    }
  }

  @override
  void advance(double dt, Asked a) {
    if (run.over) a = const Asked();
    if (_swallow) {
      if (a.jump) {
        a = Asked(x: a.x, y: a.y, lookX: a.lookX, lookY: a.lookY);
      } else {
        _swallow = false;
      }
    }
    if (!run.going && (a.x != 0 || a.y != 0 || a.jump)) {
      run.going = true;
    }
    _runOn(dt);
    if (a.behind && !_behindHeld) camera.behind(hero.facing);
    _behindHeld = a.behind;
    if (nearDrive(hero.x, hero.z)) {
      traffic.comeOut(traffic.cars.last, _carTells);
    }
    final k = a.walk ? 0.5 : 1.0;
    final sin = math.sin(camera.yaw), cos = math.cos(camera.yaw);
    final wish = HeroWish(
      x: (a.x * cos - a.y * sin) * k,
      z: (-a.x * sin - a.y * cos) * k,
      jump: a.jump,
    );
    _safe -= dt;
    _time += dt;
    _owed = math.min(_owed + dt, 0.1);
    while (_owed >= Hero.step) {
      _owed -= Hero.step;
      _px = hero.x;
      _py = hero.y;
      _pz = hero.z;
      final jumps = hero.jumps;
      _step(Hero.step, wish);
      if (hero.jumps > jumps) _air = true;
      if (_air && hero.grounded) {
        _air = false;
        play('body_land');
      }
    }
    _show(dt, a);
  }

  void _runOn(double dt) {
    if (run.over) return;
    run.advance(
      dt,
      (what) => play(switch (what) {
        'beep' => 'ui_count_beep',
        'bell' => 'thing_phone_ring_real',
        _ => 'ui_error',
      }),
    );
    if (run.beaten && hero.state != HeroState.down) {
      run.over = true;
      play('ui_error');
    }
    if (goal.reached(hero)) {
      run.arrive(coins.worth + coins.coming);
      play(switch (run.grade) {
        Grade.a => 'ui_level_up',
        Grade.b || Grade.c => 'ui_quest_done',
        _ => 'ui_error',
      });
    }
    if (run.over) {
      final b = best;
      if (run.arrived &&
          (b == null ||
              run.grade.index < b.grade.index ||
              run.grade == b.grade && run.points > b.points)) {
        best = run;
      }
    }
  }

  void _show(double dt, Asked a) {
    final s = _owed / Hero.step;
    double between(double from, double to) => from + (to - from) * s;
    final x = between(_px, hero.x), z = between(_pz, hero.z);
    final y = hero.grounded ? hero.y : between(_py, hero.y);
    girl.pose(hero, x, y, z, dt);
    shadow?.put(
      place.data.solids,
      x,
      y,
      z,
      shown: hero.state != HeroState.fallen,
    );
    place.show();
    coins.advance(
      x,
      y + 0.8,
      z,
      dt,
      (_) => play('ui_coin'),
      open: !run.over && hero.state != HeroState.down,
    );
    coinsView.advance(dt, camera.camera.yaw);
    for (final (i, c) in traffic.cars.indexed) {
      carViews[i].show(c, _time);
    }
    for (final (i, d) in dogs.dogs.indexed) {
      final v = dogViews[i]..put(d.x, _dogsY, d.z, d.facing);
      // (Each starts its barking in its own time.)
      v.advance(
        dt,
        switch (d.does) {
          DogDoes.waits => 'idle',
          DogDoes.barks => d.time < 0 ? 'idle' : 'bark',
          DogDoes.growls => i == 2 ? 'bark' : 'threat',
          DogDoes.bites => 'attack',
        },
        fade: d.does == DogDoes.bites ? 0.06 : 0.18,
        cue: () {
          if (d.does == DogDoes.bites) return;
          play(i == 1 ? 'creature_dog_bark_small' : 'creature_dog_bark');
        },
      );
    }
    catView
      ..put(cat.x, cat.y, cat.z, cat.facing, cat.dives)
      ..advance(
        dt,
        switch (cat.does) {
          CatDoes.sits || CatDoes.gone => 'sit',
          CatDoes.stalks => cat.time < 0.35 ? 'meow' : 'creep',
          CatDoes.leaps || CatDoes.bounces || CatDoes.landed => 'pounce',
          CatDoes.runs => 'run',
        },
        fade: cat.does == CatDoes.leaps ? 0.05 : 0.15,
        from: cat.does == CatDoes.leaps ? _leapFrom : 0,
        rate: cat.does == CatDoes.runs ? 1.6 : 1,
      );
    manView.show(man, dt);
    if (_dropped case final Loose t) {
      // (Over once from how she held it, and flat, face up.)
      final flat =
          Quaternion.axisAngle(Vector3(0, 1, 0), t.facing) *
          Quaternion.axisAngle(Vector3(1, 0, 0), t.lies ? 0 : t.tip * 4);
      toast
        ..position = Vector3(t.x, t.y, t.z)
        ..rotation = slerp(_held, flat, math.min(1, t.tip * 2));
    }
    // (The doors are lower than it stands: it stays out on the path and
    // sees her in.)
    final door = goal.at(hero, _door);
    if (door != _door) {
      if (door == null) {
        camera.release();
      } else {
        final (sx, sz) = (math.sin(door.facing), math.cos(door.facing));
        camera.hold(
          Vector3(door.x + sx * 5, door.y + 2.1, door.z + sz * 5),
          Vector3(door.x, door.y + 1.1, door.z),
        );
      }
      _door = door;
    }
    camera.follow(
      x,
      y,
      z,
      grounded: hero.grounded || hero.state == HeroState.down,
      dt: dt,
      lookX: a.lookX,
      lookY: a.lookY,
      // (Down or finding her feet, it leaves her be.)
      vx: _steady ? hero.vx : 0,
      vz: _steady ? hero.vz : 0,
      sprint: tuning.sprintSpeed > tuning.runSpeed
          ? (hero.speed - tuning.runSpeed) /
                (tuning.sprintSpeed - tuning.runSpeed)
          : 0,
    );
    // (The man with all he carries.)
    _manFades.box
      ..min.setValues(man.x - 0.4, man.y, man.z - 0.4)
      ..max.setValues(man.x + 0.4, man.y + 1.9, man.z + 0.4);
    seePast?.look(camera.camera, x, y, z, dt);
    if (camera.distance < 0.55) girl.root.visible = false;
    effects.advance(dt, camera.camera);
    place.follow(camera.camera);
  }

  /// The school doors the camera waits outside of (null: none yet).
  Doorway? _door;

  bool get _steady =>
      hero.stumbling <= 0 &&
      (hero.grounded ||
          hero.state == HeroState.rising ||
          hero.state == HeroState.falling);

  /// Where in its pounce the cat leaves the ground.
  static const _leapFrom = 0.55;
  late final double _dogsY = place.data.solids
      .floorBelow(dogs.dogs.first.x, dogs.dogs.first.z, 1)!
      .y;
}
