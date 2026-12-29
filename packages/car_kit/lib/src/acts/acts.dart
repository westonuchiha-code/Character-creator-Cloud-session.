/// How a car acts: its feelings, its status effects and its moves in a
/// turn-based battle, played with nothing but its own parts (its springs,
/// wheels, lamps, lids, doors, wipers and exhaust) and vfx_kit's effects.
/// An act is the same on every body: what a body does not have (a
/// bonnet, a back door) it leaves out. `acts_export.dart` writes them
/// into a car's .glb as clips (EXPORTS.md, Cars: Feelings and moves).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';
import 'package:vfx_kit/vfx_kit.dart' as vfx;

import '../lights.dart';
import '../model.dart';
import '../mounts.dart' show CarSide, MountKind, PointMount;
import '../parts/kit.dart' show lampLidsId, lampWinkId;
import '../parts/wipers.dart' show ScreenPane, wiperIds;
import '../wheel_room.dart' show wheelRoom;

part 'acts_battle.dart';
part 'acts_feelings.dart';
part 'acts_first.dart';
part 'acts_stunts.dart';
part 'stance.dart';

/// How many poses a second an act is drawn with, in its GIFs and in the
/// files' clips: a tremble is as it was looked at.
const actRate = 20;

/// What an act asks of the car it is played on.
abstract interface class ActCar {
  /// Its front axle, ahead of its middle (metres).
  double get xF;

  /// Its wheels' (metres).
  double get radius;
}

/// How a key is come to from the one before it.
enum E {
  /// Evenly.
  lin,

  /// Slow away, fast in (a fall, a wind-up let go).
  inn,

  /// Fast away, slow in (thrown up, coming to rest).
  out,

  /// Slow at both ends.
  io,

  /// Past it and back (a door flung open).
  back,

  /// Held, then there at once.
  step,
}

typedef K = (double t, double v, E e);

double _ease(E e, double u) => switch (e) {
  E.lin => u,
  E.inn => u * u,
  E.out => 1 - (1 - u) * (1 - u),
  E.io => u * u * (3 - 2 * u),
  E.back => 1 + 2.4 * math.pow(u - 1, 3) + 1.4 * math.pow(u - 1, 2),
  E.step => u < 1 ? 0 : 1,
};

/// The value at [t] of a channel keyed by [ks] (in time order).
double key(double t, List<K> ks) {
  if (t <= ks.first.$1) return ks.first.$2;
  for (var i = 1; i < ks.length; i++) {
    final (t1, v1, e) = ks[i];
    if (t <= t1) {
      final (t0, v0, _) = ks[i - 1];
      return v0 + (v1 - v0) * _ease(e, (t - t0) / (t1 - t0));
    }
  }
  return ks.last.$2;
}

/// A thrown hop: up from 0 at [t0] to [high] and back down at [t0] + [dur].
double hop(double t, double t0, double dur, double high) {
  final u = (t - t0) / dur;
  return u <= 0 || u >= 1 ? 0 : high * 4 * u * (1 - u);
}

/// A spring let go at [t0]: swings [amp] at [hz], dying off by [damp].
/// Starts at 0 going the way of [amp].
double spring(double t, double t0, double amp, double hz, double damp) {
  final a = t - t0;
  return a <= 0
      ? 0
      : amp * math.exp(-damp * a) * math.sin(2 * math.pi * hz * a);
}

double _wave(double t, double period, [double phase = 0]) =>
    math.sin(2 * math.pi * (t / period + phase));

// ------------------------------------------------------------------ pose

/// What a car is doing at one moment.
class Pose {
  /// Where the whole car is on the ground (car space: nose +X, right +Z)
  /// and which way it is turned (radians, to its left is positive); how
  /// far it is off the ground, and tipped over sideways as one piece
  /// (radians, onto its right side is positive).
  double x = 0, z = 0, yaw = 0, y = 0, tip = 0;

  /// Stood up on its back wheels, which stay where they are: how far its
  /// nose is up (radians). A car goes no further than its tail has room
  /// for ([CarStance.standMost]), however far the act asks.
  double stand = 0;

  /// The body on its springs: how far it is up over the front axle and
  /// over the rear axle (metres, down is negative), and rolled (radians,
  /// right side down is positive).
  double front = 0, rear = 0, roll = 0;

  /// The front wheels: steered (to the left is positive), and each turned
  /// in toward the other ([toe] positive) or out.
  double steer = 0, toe = 0;

  /// How far the wheels have rolled (radians): front, rear.
  double spinF = 0, spinR = 0;

  /// What is open (0..1 by part id), the lamps, the pop-up lamps' lids.
  final open = <String, double>{};
  CarLights lights = const CarLights(beam: Beam.low);

  /// The sleeper's bubble (its radius, metres; 0 none).
  double bubble = 0;

  /// Each pop-up lamp's own lid (0 shut to 1 up; [lidL] the car's left).
  /// Null: both as [open] says.
  double? lidL, lidR;

  /// An emote bubble over its roof (vfx_kit's emotes), popped up 0..1.
  String? emote;
  double emoteK = 0;

  /// How far its fog lamps glow pink, its blush (0..1: only its own
  /// lamps; nothing is drawn on its face).
  double blush = 0;

  /// Strands holding it to the ground (0..1).
  double web = 0;

  /// The car's colour drained (0..1), then laid over with [tint] by
  /// [tintK].
  double grey = 0, tintK = 0;
  int tint = 0xFFFFFFFF;

  /// Seconds since its washers began (null: no wipers drawn).
  double? wash;

  /// How much of the rubber its driven wheels left is still there (0..1),
  /// laid from [marksFrom] on.
  double marks = 0, marksFrom = 0;

  /// The whole picture lightened (a hit's flash), 0..1.
  double flash = 0;

  /// Both axles together.
  set heave(double v) {
    front += v;
    rear += v;
  }

  /// Rolled on over the ground by [dx] metres (the wheels turn with it).
  void roll_(double dx, double radius) {
    spinF -= dx / radius;
    spinR -= dx / radius;
  }
}

/// A flipbook played once (or round and round) at a place.
class Fx {
  Fx(
    this.fx,
    this.at, {
    this.on = 'nose',
    this.off,
    this.scale = 1,
    this.tint = 0xFFFFFFFF,
    this.behind = false,
    this.drift,
    this.stay = false,
    this.until = double.infinity,
    this.rate = 1,
    this.inside = false,
    this.aim,
  });
  final vfx.VfxEffect fx;

  /// When it starts (seconds).
  final double at;

  /// The point of the car it starts at ('nose', 'roof', 'exhaust',
  /// 'rearWheel', 'mid', 'screen': the windscreen's middle; 'lampLeft',
  /// 'lampRight': its head lamps; 'ground': the ground under its middle), and how
  /// far from it (along the car as it stands, not as it is tipped).
  final String on;
  final Vector3? off;
  final double scale;
  final int tint;

  /// The car hides it where the car is in front of it.
  final bool behind;

  /// How it moves on after it starts (metres a second, world).
  final Vector3? drift;

  /// It stays on the car (stars round a roof) instead of where it began.
  final bool stay;
  final double until;

  /// In the cabin: seen through its windows only.
  final bool inside;

  /// Which way it points, along the car (an aimed effect, a flame out of
  /// a pipe).
  final Vector3? aim;

  /// How fast it plays.
  final double rate;
}

/// One mood: a car, how long, how it is seen, and the acting.
class Act {
  Act(
    this.name,
    this.body,
    this.paint,
    this.seconds,
    this.pose, {
    this.parts = const {},
    this.fx = const [],
    this.yaw = 0.82,
    this.pitch = -0.2,
    this.span = 3.7,
    this.target,
    this.dissolve = 0,
    this.release,
  });
  final String name, body;
  final int paint;
  final double seconds;
  final Map<String, String> parts;
  final void Function(Pose p, double t, ActCar r) pose;
  final List<Fx> fx;
  final double yaw, pitch, span;
  final Vector3? target;

  /// The last frames faded into the first (an act that does not come
  /// back to where it began).
  final int dissolve;

  /// When and from where (off its nose) what it sends out leaves it: the
  /// spell itself is the game's.
  final (double, Vector3)? release;

  /// `feeling`, `status`, `battle` or `stunt`.
  String get group => name.startsWith('battle_')
      ? 'battle'
      : name.startsWith('stunt_')
      ? 'stunt'
      : name.startsWith('status_') ||
            const {'poisoned', 'asleep', 'knocked_out'}.contains(name)
      ? 'status'
      : 'feeling';

  /// Its name in words: `status_burning` is "Burning".
  String get label {
    final words = name
        .replaceFirst(RegExp('^(status|battle|stunt)_'), '')
        .replaceAllMapped(RegExp('[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}')
        .replaceAll('_', ' ');
    return words[0].toUpperCase() + words.substring(1);
  }
}

/// Every feeling and status effect, with the attack, the hurt and the
/// knock-out they began with.
final feelingActs = <Act>[..._firstActs, ..._moreActs];

/// Every act a car has, in the order its file lists them: the feelings and
/// status effects, its moves in a turn-based battle, then its stunts.
final carActs = <Act>[...feelingActs, ...battleActs, ...stuntActs];

Vector3 _turn(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);

/// How far round something is at [t] after it starts, going over and back
/// [n] times, [dur] each (0..1).
double _sweep(double t, double dur, int n) =>
    t <= 0 || t >= dur * n ? 0 : 0.5 - 0.5 * math.cos(2 * math.pi * t / dur);

/// How far over the wipers are [age] seconds after the washers began (0
/// lying along the glass's foot to 1): over and back twice.
double wipedAt(double age) => _sweep(age - washerSoak, wipeEach, 2);

/// How long the washers spray before the wipers set off, and one wipe
/// over and back (seconds).
const washerSoak = 0.7, wipeEach = 0.9;

/// When the first of their water lies on the glass (seconds after they
/// began).
const washerWets = 0.12;

/// Where the sleeper's bubble comes out of the car, off its nose.
final bubbleFrom = Vector3(-0.02, -0.1, 0.36);
