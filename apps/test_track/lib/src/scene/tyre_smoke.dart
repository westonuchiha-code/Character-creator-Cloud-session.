/// The smoke off the tyres, and what they throw up off soft ground: the creators' own tyre smoke (EXPORTS.md,
/// Effects: Racing rigs), laid on each tyre's seat (Cars: Racing seats).
/// A drift's smoke builds with it: a wisp, then rolls, then clouds, so
/// the player sees how much of a push it holds. A burnout, a locked
/// wheel and a tail that stepped out smoke too; ordinary driving never.
/// On dirt, sand, grass, gravel and snow the wheels throw up what they
/// are on (the creators' tyre spray rigs), more the faster the car goes
/// and the more it slides, and dirt and snow hang behind it as a cloud.
/// Grass is quieter (the owner's word): a short puff at a back tyre now
/// and then as it rolls, more only off a tyre that spins or slides.
///
/// Every card is a node of a fixed pool showing one of the flipbook's
/// frames, a square made once a frame of it: driving, nothing but where
/// each stands is sent to the graphics card, and there are never more
/// than [TyreSmoke.mostCards].
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../exports/effects_export.dart';
import '../sim/car_body.dart';
import '../sim/drift.dart';
import '../sim/ground.dart';
import '../sim/vec.dart';
import 'rail_breaks.dart' show flipbookSquare;

/// The smoke's files, read once and shared by every drive.
class SmokeKit {
  SmokeKit._(this.books, this.pictures, this.rigs);

  /// From the exported files: [text] and [bytes] read one by name.
  static Future<SmokeKit> load({
    required List<String> effects,
    required List<String> rigs,
    required Future<String> Function(String file) text,
    required Future<Uint8List> Function(String file) bytes,
  }) async {
    final books = {
      for (final e in effects) e: Flipbook.parse(await text('$e.vfx.json')),
    };
    return SmokeKit._(
      books,
      {
        for (final b in books.values)
          b.name: await imageFromBytes(await bytes(b.image)),
      },
      {
        for (final r in rigs)
          r: RacingRigFile.parse(await text('$r.racingrig.json')),
      },
    );
  }

  final Map<String, Flipbook> books;
  final Map<String, ui.Image> pictures;
  final Map<String, RacingRigFile> rigs;

  void dispose() => pictures.values.forEach(releaseImage);
}

/// A tyre's seat in the car's own space, from its export.
class TyreSeat {
  const TyreSeat(this.origin, this.out, this.back);
  final Vec3 origin, out, back;
}

class TyreSmoke {
  TyreSmoke(this.kit, this.seats);

  final SmokeKit kit;

  /// Each wheel's seat, in the wheels' order.
  final List<TyreSeat> seats;

  final Node root = Node(name: 'tyre smoke');

  /// The most cards at once, and the most clumps left on the road.
  static const mostCards = 90, mostClumps = 50;

  // How it looks here.
  /// How quickly one strength fades into the next, and smoke dies when
  /// its cause ends (1/s).
  static const _fadeIn = 5.0, _fadeOut = 3.2;

  /// Clumps are dropped this many times further apart than the rig says:
  /// enough to join up, few enough to see the car through.
  static const _apart = 1.8;

  /// Clumps are this much bigger than the rig says, and this strong: they
  /// join into one trail that thins.
  static const _bigger = 1.5, _clumpStrength = 0.6;

  /// The drift's build (0..1) where the middle and the heavy smoke begin.
  static const _middle = 0.22, _heavy = 0.72;

  // What soft ground throws up. How hard a wheel throws (0 nothing, 1 as
  // hard as it gets): its share of the car's speed (a m/s), and of how
  // fast the tyre slides over the ground.
  static const _bySpeed = 0.030, _bySlide = 0.065;

  /// How hard the light, the middle and the heavy spray begin, and how
  /// far under that they hold on (so they do not flicker).
  static const _throws = [0.10, 0.34, 0.62], _holds = 0.05;

  /// Grass: how fast a tyre slides over it (m/s) before it throws the
  /// light spray and the middle one (rolling, at full gas or braking it
  /// is under half a metre a second, on full lock about two). Never the
  /// heavy one, which stands over a low car's roof.
  static const _grassSlides = [4.0, 7.0], _grassHolds = 1.0;

  /// Rolling on grass: from this speed (m/s) a back tyre puffs for so
  /// long, so long apart (at least, at most; s).
  static const _grassFrom = 6.0, _grassPuff = 0.22, _grassWait = (1.4, 3.2);

  /// How strong the clumps hanging behind it are, by the spray's
  /// strength: thinner than smoke, for the road is seen through them.
  static const _dust = [0.4, 0.55, 0.7];

  static const _strengths = ['light', 'medium', 'heavy'];

  /// The smoke's four rigs, then three for each of [sprayedGrounds].
  late final _rigs = [
    for (final s in _strengths) kit.rigs['racing_rig_tyre_smoke_$s'],
    kit.rigs['racing_rig_tyre_burnout'],
    for (final g in sprayedGrounds)
      for (final s in _strengths) kit.rigs['racing_rig_tyre_spray_${g}_$s'],
  ];

  /// How many of the car's wheels leave a cloud behind (the ones that do
  /// not steer: the front ones' would lie under the car).
  int _leave = 2;

  double _time = 0;
  final _random = math.Random(5);
  late final _wheels = [
    for (final _ in seats)
      _WheelSmoke(_rigs.length)..puff = _wait() * _random.nextDouble(),
  ];
  final _clumps = <_Clump>[];
  final _cards = <_Card>[];
  final _pool = <Node>[];
  final _squares = <(String, int, bool), Mesh>{};
  final _surfaces = <(String, int), Surface>{};

  /// How many strengths a card is drawn at between nothing and full.
  static const _levels = 6;

  /// Cards drawn last, for tests and the speed numbers.
  int cards = 0;

  /// How hard the wheel at [i] smokes: 0 none, 1 light .. 3 heavy, 4 a
  /// burnout.
  int strengthOf(int i) => _wheels[i].asked < 4 ? _wheels[i].asked + 1 : 0;

  /// What the wheel at [i] throws up now (one of [sprayedGrounds]), and
  /// how hard: 1 light .. 3 heavy. Null: nothing.
  (String, int)? sprayOf(int i) {
    final k = _wheels[i].asked - 4;
    return k < 0 ? null : (sprayedGrounds[k ~/ 3], k % 3 + 1);
  }

  /// What a kind of ground is thrown up as (its place in
  /// [sprayedGrounds]; null: nothing of it). Sand and mud are the kit's
  /// dirt, slush its snow.
  static int? _sprayed(SurfaceKind kind) => switch (kind) {
    SurfaceKind.mud || SurfaceKind.sand || SurfaceKind.wetSand => 0,
    SurfaceKind.gravel => 1,
    SurfaceKind.turf => 2,
    SurfaceKind.snow || SurfaceKind.slush => 3,
    SurfaceKind.hard || SurfaceKind.slick => null,
  };

  /// Which spray a wheel on soft ground throws now (-1: none).
  int _askSpray(CarBody car, WheelState w, _WheelSmoke s, double dt) {
    final ground = _sprayed(w.surface!.kind);
    if (ground == null) return -1;
    final slides = math.sqrt(w.slipLong * w.slipLong + w.slipLat * w.slipLat);
    if (ground == _grass) return _askGrass(car, w, s, slides, dt);
    final hard = car.velocity.length * _bySpeed + slides * _bySlide;
    final was = s.asked < 4 ? -1 : (s.asked - 4) % 3;
    var k = 2;
    while (k >= 0 && hard < _throws[k] - (k <= was ? _holds : 0)) {
      k--;
    }
    return k < 0 ? -1 : 4 + ground * 3 + k;
  }

  static final _grass = sprayedGrounds.indexOf('grass');

  double _wait() {
    final (least, most) = _grassWait;
    return least + (most - least) * _random.nextDouble();
  }

  int _askGrass(
    CarBody car,
    WheelState w,
    _WheelSmoke s,
    double slides,
    double dt,
  ) {
    final light = 4 + _grass * 3;
    // (A tyre with little weight on it, the inside one in a bend, spins
    // without digging.)
    slides *= (w.load / (w.staticLoad * 0.6)).clamp(0.0, 1.0);
    double from(int k) => _grassSlides[k] - (s.thrown > k ? _grassHolds : 0);
    s.thrown = slides >= from(1)
        ? 2
        : slides >= from(0)
        ? 1
        : 0;
    // (What a front tyre throws goes up past the car's side: light only.)
    if (s.thrown > 0) return s.thrown > 1 && !w.spec.steers ? light + 1 : light;
    if (w.spec.steers || car.velocity.length < _grassFrom) return -1;
    s.puff -= dt;
    if (s.puff < -_grassPuff) {
      s.puff = _wait();
    }
    return s.puff < 0 ? light : -1;
  }

  void clear() {
    for (final w in _wheels) {
      w.level.fillRange(0, w.level.length, 0);
      w.asked = -1;
      w.was = null;
      w.thrown = 0;
    }
    _clumps.clear();
  }

  /// Which smoke or spray a wheel makes now, by its place in [_rigs] (-1:
  /// none).
  int _ask(CarBody car, WheelState w, _WheelSmoke s, double dt) {
    if (!w.contact) return -1;
    if (w.surface!.kind != SurfaceKind.hard) {
      s.spun = s.locked = 0;
      return _askSpray(car, w, s, dt);
    }
    final v = car.velocity.length;
    // (A burnout's cloud is for standing and spinning, not for pulling
    // away with a chirp.)
    s.spun = w.slip == WheelSlip.spinning && v < 5 ? s.spun + dt : 0;
    s.locked = w.slip == WheelSlip.locked && v > 5 ? s.locked + dt : 0;
    if (s.spun > 0.12) return s.spun > 1.2 ? 3 : (s.spun > 0.35 ? 1 : 0);
    // (The tail's tyres: the front ones point the way it goes.)
    if (car.drifting && !w.spec.steers) {
      final smoked = s.asked >= 0 && s.asked < 4;
      if (car.slideAngle.abs() < 0.12 && !smoked) return -1;
      if (car.drift.pushes && car.drift.mode == DriftMode.slide) return 0;
      final built = car.drift.strength;
      return built >= _heavy
          ? 2
          : built >= _middle
          ? 1
          : 0;
    }
    if (car.drift.mode == DriftMode.spin && !w.spec.steers) return 1;
    return s.locked > 0.1 ? 0 : -1;
  }

  /// [dt] seconds on: [car] as it is now, its model drawn [moved] off
  /// where its last step left it.
  void follow(CarBody car, Vec3 moved, double dt) {
    _time += dt;
    _cards.clear();
    _clumps.removeWhere((c) => _time - c.from >= c.book.seconds);
    final turned = car.orientation;
    _leave = car.wheels.where((w) => !w.spec.steers).length;
    for (final (i, w) in car.wheels.indexed) {
      final s = _wheels[i];
      final asked = s.asked = _ask(car, w, s, dt);
      var any = false;
      for (var k = 0; k < s.level.length; k++) {
        final to = k == asked ? 1.0 : 0.0;
        final rate = (to > 0 ? _fadeIn : _fadeOut) * dt;
        s.level[k] += (to - s.level[k]).clamp(-rate, rate);
        any |= s.level[k] > 0;
      }
      if (!any) {
        s.was = null;
        continue;
      }
      // The seat under the wheel now: thrown back along the road, the
      // way the tyre came, or the export's own way standing still.
      final seat = seats[i];
      final n = w.contactNormal;
      final v = car.velocity;
      final still = turned.rotate(seat.back);
      var back = v.length > 3 ? v * -1 : still;
      back = (back - n * back.dot(n)).normalized(still);
      var out = n.cross(back);
      if (out.dot(turned.rotate(seat.out)) < 0) out = out * -1;
      final at = w.contactPoint + moved;
      Vec3 place(Vec3 p) => at + out * p.x + n * p.y + back * p.z;

      // As the drift builds each strength grows into the next.
      final built = !car.drift.pushes || car.drift.mode == DriftMode.button
          ? car.drift.strength
          : 0.5;
      for (var k = 0; k < s.level.length; k++) {
        final level = s.level[k];
        final rig = _rigs[k];
        if (level <= 0 || rig == null) continue;
        final grown = k >= 3 ? 1.0 : 0.82 + 0.3 * built;
        for (final c in rig.cards) {
          final book = kit.books[c.effect];
          if (book == null) continue;
          _cards.add(
            _Card(
              book,
              place(c.at),
              (out * c.dir.x + n * c.dir.y + back * c.dir.z),
              c.facing,
              book.metres * c.scale * grown,
              (c.frame + i * 5 + (_time * book.fps).floor()) % book.frames,
              c.opacity * level,
              false,
            ),
          );
        }
      }

      // The clumps left on the road.
      final rig = asked < 0 ? null : _rigs[asked];
      final was = s.was;
      s.was = at;
      if (rig == null || was == null || rig.trails.isEmpty) continue;
      final trail = rig.trails.first;
      final book = kit.books[trail.effect];
      if (book == null) continue;
      final spray = asked >= 4;
      if (spray && w.spec.steers) continue;
      s.gone += (at - was).length;
      var apart = trail.every * _apart;
      if (spray) {
        // (As far apart as lets every clump thin away by itself: none is
        // taken off the road for a new one while it still shows.)
        apart = math.max(
          apart,
          car.velocity.length * book.seconds * _leave / (mostClumps - 4),
        );
      }
      if (s.gone < apart) continue;
      s.gone = 0;
      final j = trail.jitter * 2;
      if (_clumps.length >= mostClumps) _clumps.removeAt(0);
      _clumps.add(
        _Clump(
          book,
          place(trail.at) +
              Vec3(
                (_random.nextDouble() - 0.5) * j,
                0,
                (_random.nextDouble() - 0.5) * j,
              ),
          _time,
          book.metres *
              trail.scale *
              _bigger *
              (0.85 + 0.3 * _random.nextDouble()),
          _random.nextBool(),
          spray ? _dust[(asked - 4) % 3] : _clumpStrength,
        ),
      );
    }
    for (final c in _clumps) {
      _cards.add(
        _Card(
          c.book,
          c.at,
          Vec3.unitZ,
          CardFacing.upright,
          c.size,
          ((_time - c.from) * c.book.fps).floor().clamp(0, c.book.frames - 1),
          c.strength,
          c.mirrored,
        ),
      );
    }
  }

  /// Turns every card to [camera] (before drawing).
  void face(Camera camera) {
    final eye = Vec3(camera.position.x, camera.position.y, camera.position.z);
    var used = 0;
    // (Over the budget the oldest clumps, last in the list's order of
    // need, are the ones left out.)
    for (final c in _cards) {
      if (used >= mostCards) break;
      final to = eye - c.at;
      final flat = Vec3(to.x, 0, to.z);
      final far = flat.length;
      final toward = flat.normalized(Vec3.unitZ);
      // To the camera's right, facing it.
      var right = Vec3(toward.z, 0, -toward.x);
      const up = Vec3.unitY;
      var seen = c.opacity;
      if (c.facing == CardFacing.side) {
        // Standing along its own way, its aim along it.
        final along = Vec3(c.dir.x, 0, c.dir.z).normalized(Vec3.unitZ);
        right = along * math.cos(c.book.aimDegrees * math.pi / 180);
        // (Nearly edge on it would be a streak: it goes before that, and
        // its end-on cards have taken over.)
        final edge = along.dot(toward).abs();
        seen *= ((0.94 - edge) / 0.3).clamp(0.0, 1.0);
      } else if (c.facing == CardFacing.end) {
        final along = Vec3(c.dir.x, 0, c.dir.z).normalized(Vec3.unitZ);
        final cos = along.dot(toward);
        seen *= cos * cos;
      }
      // What the camera drives through fades before it fills the view.
      seen *= ((far - c.size * 0.35) / 2.2).clamp(0.0, 1.0);
      final step = (seen * _levels).round();
      if (step == 0) continue;
      final node = _node(used++);
      final turn = Quat.fromUpForward(up, right.cross(up));
      node
        ..mesh = _square(c.book, c.frame, c.mirrored)
        ..material = _surface(c.book, step)
        ..position = Vector3(c.at.x, c.at.y, c.at.z)
        ..rotation = Quaternion(turn.x, turn.y, turn.z, turn.w)
        ..scale = Vector3.all(c.size)
        ..visible = true;
    }
    for (var i = used; i < _pool.length; i++) {
      _pool[i].visible = false;
    }
    cards = used;
  }

  Node _node(int i) {
    while (_pool.length <= i) {
      final n = Node(name: 'smoke');
      _pool.add(n);
      root.add(n);
    }
    return _pool[i];
  }

  Mesh _square(Flipbook book, int frame, bool mirrored) =>
      _squares[(book.name, frame, mirrored)] ??= flipbookSquare(
        book,
        frame,
        mirrored: mirrored,
      );

  int _light = 0xFFFFFFFF;

  /// The light it is in: its pictures' colours multiplied by [multiply]
  /// (ARGB), as the car's are (EXPORTS.md, Light on added things:
  /// `onThings`). Smoke and dust only: what shines by itself (fire,
  /// sparks) is never dimmed. Only the few surfaces change.
  void light(int multiply) {
    final now = multiply | 0xFF000000;
    if (now == _light) return;
    _light = now;
    for (final s in _surfaces.values) {
      s.color = now;
    }
  }

  bool _takingLight = false;

  /// Whether lamps light it too (smoke and dust in a beam).
  set takingLight(bool on) {
    if (on == _takingLight) return;
    _takingLight = on;
    for (final s in _surfaces.values) {
      s.lit = on;
    }
  }

  Surface _surface(Flipbook book, int step) =>
      _surfaces[(book.name, step)] ??= Surface(
        color: _light,
        texture: kit.pictures[book.name],
        lit: _takingLight,
        doubleSided: true,
        clear: Clear(tint: 0, cover: step / _levels, edge: 0, shine: 0),
        name: '${book.name} $step',
      );
}

class _WheelSmoke {
  _WheelSmoke(int rigs) : level = Float64List(rigs);
  final Float64List level;
  int asked = -1;
  double spun = 0, locked = 0, gone = 0;

  /// On grass: what it throws for sliding (0 to 2), and the time to its
  /// next puff as it rolls (under 0: puffing).
  int thrown = 0;
  double puff = 0;
  Vec3? was;
}

class _Clump {
  _Clump(
    this.book,
    this.at,
    this.from,
    this.size,
    this.mirrored,
    this.strength,
  );
  final Flipbook book;
  final Vec3 at;
  final double from, size, strength;
  final bool mirrored;
}

class _Card {
  _Card(
    this.book,
    this.at,
    this.dir,
    this.facing,
    this.size,
    this.frame,
    this.opacity,
    this.mirrored,
  );
  final Flipbook book;
  final Vec3 at, dir;
  final CardFacing facing;
  final double size, opacity;
  final int frame;
  final bool mirrored;
}
