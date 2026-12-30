/// The street being played: she runs from her door to the next street,
/// toast in her mouth, past the dogs, the cars, the cat and the man with
/// the monitors.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart' show GpuRenderer;

import '../feel/tuning.dart';
import '../scene/coins_view.dart';
import '../scene/effects_view.dart';
import '../scene/hero_view.dart';
import '../scene/place_view.dart';
import '../scene/shadows_view.dart';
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
import 'play_session.dart' show Goal;
import 'playing.dart';
import 'street_story.dart';

/// What each knock costs her, out of 100.
const _costs = {'car': 35, 'dog': 20, 'cat': 15, 'man': 20};

/// Everything the street needs, loaded.
Future<(StreetSession, Hud)> loadStreet(
  Future<Uint8List> Function(String path) file,
) async {
  final place = await PlaceView.load(await file('street.glb'));
  final coins = Pickups(streetCoins(place.data.solids));
  final things = await loadGltf(await file('things.glb'), name: 'things');
  final toast = _toast(things);
  final (girl, coinsView, effects, hud, cars, dogs, cat, man, shadows) = await (
    (
      file('girl.glb'),
      file('wand.glb'),
    ).wait.then((f) => HeroView.load(f.$1, f.$2)),
    file('coin.glb').then((f) => CoinsView.load({'coin': f}, coins.all)),
    EffectsView.load(const ['blunt_heavy', 'landing_dust'], file),
    Hud.load(file),
    Future.wait([
      for (var i = 1; i <= 5; i++) file('car$i.glb').then(CarView.load),
    ]),
    Future.wait([
      for (var i = 1; i <= 3; i++)
        file('dog$i.glb').then((f) => AnimalView.load(f, once: ['attack'])),
    ]),
    file('cat.glb').then((f) => AnimalView.load(f, once: ['pounce'])),
    file('carrier.glb')
        .then((f) => CarrierView.load(f, things.find('obj_sgMonitor1')!)),
    ShadowsView.load(file),
  ).wait;
  final picture = await _pictureOf(toast);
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
      toast,
      picture,
      shadows,
    ),
    hud,
  );
}

/// A small picture of [toast] itself, for the top of the screen.
Future<ui.Image> _pictureOf(Node toast) {
  final scene = Scene()..sky = 0;
  scene.root.add(
    copyNode(toast)..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), 0.5),
  );
  scene.ambient = 0xFFFFFFFF;
  const from = 0.85;
  return GpuRenderer().renderImage(
    scene,
    Camera(
      position: Vector3(0, math.sin(from), 0.095 + math.cos(from)),
      pitch: -from,
      fov: 15,
      near: 0.05,
    ),
    clearSight,
    width: 24,
    height: 24,
  );
}

/// One of the two slices of toast off its plate, as big as the joke needs
/// it: +Z its way out of her mouth, its near edge between her teeth.
Node _toast(Node things) {
  // (The slices lie 4.5 cm to either side of the plate's middle and 3 cm
  // before it, 1 to 3 cm up, each turned a little.)
  Mesh one(Mesh m) => Mesh(
    positions: m.positions,
    normals: m.normals,
    uvs: m.uvs,
    colors: m.colors,
    indices: Uint32List.fromList([
      for (var i = 0; i < m.indices.length; i += 3)
        if (m.positions[m.indices[i] * 3] < 0) ...m.indices.sublist(i, i + 3),
    ]),
  );
  Node half(Node n) => Node(
    name: n.name,
    mesh: n.mesh == null ? null : one(n.mesh!),
    material: n.material,
    position: n.position.clone(),
    rotation: n.rotation.clone(),
    scale: n.scale.clone(),
    children: [for (final c in n.children) half(c)],
  );
  return Node(
    name: 'toast',
    children: [
      Node(
        name: 'slice',
        position: Vector3(0, 0, 0.095),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), 0.15 + math.pi / 2),
        scale: Vector3.all(3),
        children: [
          for (final part in ['bk_crust', 'bk_cheese'])
            half(things.find('fdToast1_body_$part')!)
              ..position = Vector3(0.045, -0.019, -0.03),
        ],
      ),
    ],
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
    this.toastPicture,
    this.shadows, {
    this.tuning = const Tuning(),
  }) : hero = Hero(place.data.solids, tuning: tuning, fallenBelow: -12),
       camera = ChaseCamera(place.data.solids, tuning: tuning) {
    place.light(scene);
    scene.root
      ..add(place.root)
      ..add(girl.root)
      ..add(coinsView.root)
      ..add(catView.root)
      ..add(manView.root)
      ..add(shadows.root)
      ..add(effects.root);
    catView.grow(_catSize);
    for (final v in carViews) {
      scene.root.add(v.root);
    }
    for (final v in dogViews) {
      scene.root.add(v.root);
    }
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
  final Node toast;
  final ui.Image toastPicture;
  final ShadowsView shadows;
  final Tuning tuning;
  final Hero hero;

  late final Traffic traffic = streetTraffic(place.data, [
    for (final v in carViews) v.height,
  ]);
  late final DogPack dogs = streetDogs();
  late final RoofCat cat = streetCat(place.data.solids);
  late final Carrier man = streetCarrier(place.data.solids);
  late final Goal goal = streetEnd(place.data.solids);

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
  void Function(String name) hush = (_) {};
  @override
  bool get over => run.over;
  @override
  bool get canTalk => false;
  @override
  bool get talking => false;
  @override
  bool get casts => false;
  @override
  void quiet() => hush('place_city_loop');

  double _owed = 0, _px = 0, _py = 0, _pz = 0, _time = 0;
  bool _behindHeld = false, _swallow = false, _air = false;

  /// The dropped toast on its way to the ground (null: in her mouth).
  Loose? _dropped;

  @override
  void again() {
    run = StreetRun();
    traffic.reset();
    dogs.reset();
    cat.reset();
    man.reset();
    coins.reset();
    _safe = 0;
    _intro = _introLong;
    if (_dropped != null) scene.root.children.remove(toast);
    if (_dropped != null || !_bitten) girl.bite(toast);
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
    _faceShot(atOnce: true);
    _show(0, const Asked());
  }

  bool _bitten = false;

  /// First she comes out of her door, seen from the front, the toast in
  /// her mouth; the first press ends it.
  static const _introLong = 2.1;
  double _intro = 0;
  bool get introducing => _intro > 0;

  void _faceShot({bool atOnce = false}) {
    final a = hero.facing - 0.5;
    camera.hold(
      Vector3(
        hero.x + math.sin(a) * 1.5,
        hero.y + 1.42,
        hero.z + math.cos(a) * 1.5,
      ),
      Vector3(hero.x, hero.y + 1.38, hero.z),
      atOnce: atOnce,
    );
  }

  /// Seconds since she lost the toast (null: she has it).
  double? get toastLost => _dropped == null ? null : _lost;
  double _lost = 0;

  @override
  void swallowJump() => _swallow = true;

  bool get _open => _safe <= 0 && !run.over && hero.state != HeroState.down;

  /// How far off something is heard.
  bool _near(double x, double z, double far) {
    final dx = x - hero.x, dz = z - hero.z;
    return dx * dx + dz * dz < far * far;
  }

  void _knocked(
    String by,
    double fromX,
    double fromZ, {
    double far = 0,
    double up = 0,
  }) {
    if (!_open) return;
    final had = run.toast;
    run.knocked(_costs[by]!);
    hero.knock(fromX, fromZ, far: far, up: up);
    _safe = hero.tumbles.whole + 1.3;
    play('body_land_heavy');
    effects.play(
      'blunt_heavy',
      Vector3(
        hero.x + math.sin(hero.facing) * 0.4,
        hero.y + 1.0,
        hero.z + math.cos(hero.facing) * 0.4,
      ),
      size: 0.75,
    );
    if (had) _dropToast();
  }

  void _dropToast() {
    final at = girl.lips;
    girl.letGo(toast);
    scene.root.add(toast);
    // (Up and over to one side, where she will not lie on it.)
    final sn = math.sin(hero.facing), cs = math.cos(hero.facing);
    _lost = 0;
    _dropped = Loose(
      at.x,
      at.y,
      at.z,
      cs * 1.3 + sn * 0.9,
      3.8,
      -sn * 1.3 + cs * 0.9,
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
          far: v * v / (2 * StreetCar.stops) + 2.4,
          up: 3.4,
        );
      },
    );
    final wasZ = h.z;
    h.advance(wish);
    if (h.state != HeroState.down) {
      final z = dogs.hold(h.x, h.z, h.y);
      if (z != h.z) {
        // (Which side of their line she was on.)
        h
          ..z = wasZ >= dogs.line ? dogs.line + 0.95 : dogs.line - 0.95
          ..vz = 0;
      }
    }
    dogs.advance(
      dt,
      h.x,
      h.y,
      h.z,
      open: _open,
      tell: (what, d) =>
          play(what == 'bite' ? 'creature_snarl' : 'creature_dog_growl'),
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
        h.x - math.sin(cat.facing),
        h.z - math.cos(cat.facing),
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
          0.012,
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
    _lost += dt;
    if (_intro > 0) {
      _intro = a.any ? 0 : _intro - dt;
      if (_intro > 0) {
        // (Out of the door by herself, at a walk.)
        a = const Asked(y: 0.22);
        _faceShot();
      } else {
        camera.release();
      }
    }
    if (!run.going && _intro <= 0 && (a.x != 0 || a.y != 0 || a.jump)) {
      run.going = true;
      play('place_city_loop');
    }
    _runOn(dt);
    if (a.behind && !_behindHeld) camera.behind(hero.facing);
    _behindHeld = a.behind;
    if (run.going && nearDrive(hero.x, hero.z)) {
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
      quiet();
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
    girl
      ..turnBite(_intro > 0, dt)
      ..pose(hero, x, y, z, dt);
    place.show();
    coins.advance(
      x,
      y + 0.8,
      z,
      dt,
      (_) => play('ui_coin'),
      open: !run.over && hero.state != HeroState.down,
    );
    coinsView.advance(dt);
    for (final (i, c) in traffic.cars.indexed) {
      carViews[i].show(c, _time);
    }
    for (final (i, d) in dogs.dogs.indexed) {
      final v = dogViews[i]..put(d.atX, _dogsY + d.atY, d.atZ, d.facing);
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
    camera.glance = cat.does == CatDoes.stalks || cat.does == CatDoes.leaps
        ? Vector3(cat.x, cat.y, cat.z)
        : null;
    catView
      ..put(cat.x, cat.y, cat.z, cat.facing, cat.dives)
      ..advance(
        dt,
        switch (cat.does) {
          CatDoes.sits || CatDoes.gone => 'sit',
          CatDoes.stalks => cat.time < 0.35 ? 'meow' : 'creep',
          CatDoes.leaps ||
          CatDoes.clings ||
          CatDoes.bounces ||
          CatDoes.landed => 'pounce',
          CatDoes.runs => 'run',
        },
        fade: cat.does == CatDoes.leaps ? 0.05 : 0.15,
        from: cat.does == CatDoes.leaps ? _leapFrom : 0,
        rate: switch (cat.does) {
          CatDoes.runs => 1.6,
          CatDoes.leaps => 0.7,
          _ => 1,
        },
      );
    manView.show(man, dt);
    _shade(x, y, z);
    if (_dropped case final Loose t) {
      toast
        ..position = Vector3(t.x, t.y, t.z)
        ..rotation =
            Quaternion.axisAngle(Vector3(0, 1, 0), t.facing) *
            Quaternion.axisAngle(Vector3(1, 0, 0), t.lies ? 0 : t.tip * 4);
    }
    camera.follow(
      x,
      y,
      z,
      grounded: hero.grounded || hero.state == HeroState.down,
      dt: dt,
      lookX: a.lookX,
      lookY: a.lookY,
    );
    if (camera.distance < 0.55) girl.root.visible = false;
    effects.advance(dt, camera.camera);
    place.follow(camera.camera);
  }

  /// The cat is shown a good deal bigger than a cat.
  static const _catSize = 1.5;

  late final _hers = shadows.add(0.75, 0.75);
  late final _his = shadows.add(0.8, 0.8);
  late final _cats = shadows.add(0.6, 1.2);
  late final _dogShades = [for (final _ in dogs.dogs) shadows.add(0.65, 1.3)];
  late final _carShades = [
    for (final _ in carViews)
      shadows.add(2.1, StreetCar.long * 1.25, blot: 'boxSoft'),
  ];

  void _shade(double x, double y, double z) {
    double? floor(double x, double y, double z) =>
        place.data.solids.floorBelow(x, z, y + 0.3)?.y;
    final under = floor(x, y, z);
    _hers.put(x, under, z, 0, over: under == null ? 0 : y - under);
    _his.put(man.x, floor(man.x, man.y, man.z), man.z, 0);
    final below = floor(cat.x, cat.y, cat.z);
    _cats.put(
      cat.x,
      cat.does == CatDoes.gone ? null : below,
      cat.z,
      cat.facing,
      over: below == null ? 0 : (cat.y - below) * 0.4,
    );
    for (final (i, d) in dogs.dogs.indexed) {
      _dogShades[i].put(
        d.atX + math.sin(d.facing) * 0.3,
        _dogsY,
        d.atZ + math.cos(d.facing) * 0.3,
        d.facing,
      );
    }
    for (final (i, c) in traffic.cars.indexed) {
      _carShades[i].put(c.box.x, c.box.y, c.box.z, c.facing);
    }
  }

  /// Where in its pounce the cat leaves the ground.
  static const _leapFrom = 0.55;
  late final double _dogsY = place.data.solids
      .floorBelow(dogs.dogs.first.x, dogs.dogs.first.z, 1)!
      .y;
}
