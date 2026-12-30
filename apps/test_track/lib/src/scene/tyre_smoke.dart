/// The smoke off the tyres: the creators' own tyre smoke (EXPORTS.md,
/// Effects: Racing rigs), laid on each tyre's seat (Cars: Racing seats).
/// A drift's smoke builds with it: a wisp, then rolls, then clouds, so
/// the player sees how much of a push it holds. A burnout, a locked
/// wheel and a tail that stepped out smoke too; ordinary driving never.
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

  static const _strengths = ['light', 'medium', 'heavy', 'burnout'];

  late final _rigs = [
    for (final s in _strengths)
      kit.rigs[s == 'burnout'
          ? 'racing_rig_tyre_burnout'
          : 'racing_rig_tyre_smoke_$s'],
  ];

  double _time = 0;
  final _random = math.Random(5);
  late final _wheels = [for (final _ in seats) _WheelSmoke()];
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
  int strengthOf(int i) => _wheels[i].asked + 1;

  void clear() {
    for (final w in _wheels) {
      w.level.fillRange(0, 4, 0);
      w.asked = -1;
      w.was = null;
    }
    _clumps.clear();
  }

  /// Which smoke a wheel makes now (-1: none).
  int _ask(CarBody car, WheelState w, _WheelSmoke s, double dt) {
    if (!w.contact || w.surface!.kind != SurfaceKind.hard) return s.asked = -1;
    final v = car.velocity.length;
    // (A burnout's cloud is for standing and spinning, not for pulling
    // away with a chirp.)
    s.spun = w.slip == WheelSlip.spinning && v < 5 ? s.spun + dt : 0;
    s.locked = w.slip == WheelSlip.locked && v > 5 ? s.locked + dt : 0;
    if (s.spun > 0.12) return s.spun > 1.2 ? 3 : (s.spun > 0.35 ? 1 : 0);
    // (The tail's tyres: the front ones point the way it goes.)
    if (car.drifting && !w.spec.steers) {
      if (car.slideAngle.abs() < 0.12 && s.asked < 0) return -1;
      if (car.drift.mode == DriftMode.slide) return 0;
      final built = car.drift.built;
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
    for (final (i, w) in car.wheels.indexed) {
      final s = _wheels[i];
      final asked = s.asked = _ask(car, w, s, dt);
      var any = false;
      for (var k = 0; k < 4; k++) {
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
      final built = car.drift.mode == DriftMode.button ? car.drift.built : 0.5;
      for (var k = 0; k < 4; k++) {
        final level = s.level[k];
        final rig = _rigs[k];
        if (level <= 0 || rig == null) continue;
        final grown = k == 3 ? 1.0 : 0.82 + 0.3 * built;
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
      s.gone += (at - was).length;
      if (s.gone < trail.every * _apart) continue;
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
          _clumpStrength,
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

  /// [book]'s frame [frame] as a square a metre across, its pivot at the
  /// middle of its space, to the right along +X.
  Mesh _square(Flipbook book, int frame, bool mirrored) =>
      _squares[(book.name, frame, mirrored)] ??= () {
        final l = -book.pivotX, r = 1 - book.pivotX;
        final t = book.pivotY, b = book.pivotY - 1;
        final column = frame % book.columns, row = frame ~/ book.columns;
        var u0 = (column + 0.004) / book.columns;
        var u1 = (column + 0.996) / book.columns;
        final v0 = (row + (row == 0 ? 0 : 0.004)) / book.rows;
        final v1 = (row + (row == book.rows - 1 ? 1 : 0.996)) / book.rows;
        if (mirrored) (u0, u1) = (u1, u0);
        return Mesh(
          positions: Float32List.fromList([l, t, 0, r, t, 0, l, b, 0, r, b, 0]),
          normals: Float32List.fromList([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1]),
          uvs: Float32List.fromList([u0, v0, u1, v0, u0, v1, u1, v1]),
          indices: Uint32List.fromList([0, 2, 1, 1, 2, 3]),
          // (Both halves sort where the square's middle is.)
          sortOffsets: Float32List.fromList([
            for (final side in [1.0, -1.0]) ...[side / 6, -side / 6, 0],
          ]),
        );
      }();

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
  final level = Float64List(4);
  int asked = -1;
  double spun = 0, locked = 0, gone = 0;
  Vec3? was;
}

class _Clump {
  _Clump(this.book, this.at, this.from, this.size, this.mirrored);
  final Flipbook book;
  final Vec3 at;
  final double from, size;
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
