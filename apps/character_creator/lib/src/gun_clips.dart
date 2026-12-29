// Gun moves in a character's .glb (glb_moves.dart bakes the clips): when
// each clip's shots go off, how the gun's own parts move in it, where the
// gun points, and whether it came out right on this body with this gun (a
// marker, not a lock). EXPORTS.md, "Gun moves".
import 'dart:math' as math;

import 'package:character_kit/facet.dart'
    show CharacterDesign, GunInfo, gunInfo;
import 'package:engine3d/engine3d.dart';

import 'moves/moves_gun.dart';
import 'moves/rig.dart';

double _r(double v) => (v * 10000).round() / 10000;

/// The gun design [d] holds in its right hand (none: no gun there).
GunInfo? gunOf(CharacterDesign d) {
  final w = d.rightHand;
  return w == null ? null : gunInfo(w);
}

/// Follows the gun while a gun clip is baked: [sample] at every key, with
/// the rig posed.
class GunTrack {
  GunTrack._(this.id, this.rig, this.times, this.gun, this.solve);

  /// For move [id] baked on [rig] at [times]; none for a move that is not
  /// a gun's.
  static GunTrack? of(
    String id,
    Character rig,
    List<double> times,
    GunSolve? solve,
  ) {
    final hand = rig.joints['handR'];
    if (!gunHolds.containsKey(id) || hand == null) return null;
    return GunTrack._(
      id,
      rig,
      times,
      heldGun(hand, rig.hipsY / rig.liftRef),
      solve,
    );
  }

  final String id;
  final Character rig;
  final List<double> times;
  final HeldGun gun;
  final GunSolve? solve;
  final _aim = <Vector3>[], _muzzle = <Vector3>[];

  bool get leftOn => solve?.leftOn ?? false;

  void sample(int k, double t) {
    final hand = Matrix4.identity();
    rig.root.visit(Matrix4.identity(), (n, w) {
      if (n.name == 'handR') hand.setFrom(w);
    });
    final held =
        hand * Matrix4.compose(gun.grip, gun.seat, Vector3.all(gun.scale));
    _aim.add(
      (held as Matrix4).getRotation().transformed(gun.aim.clone())..normalize(),
    );
    _muzzle.add(held.transformed3(gun.info?.muzzle.clone() ?? gun.aim * 0.18));
  }

  /// When its shots go off.
  List<double> get shots => switch (id) {
    'gunFire' => const [gunFireAt],
    'gunFireHold' => [for (var i = 0; i < gunHoldShots; i++) i * gunHoldEvery],
    _ => const [],
  };

  /// The gun's parts through the clip, `[time, 0 to 1]`, as its own file's
  /// `shot.parts`: a game sets the gun's nodes by them.
  Map<String, Object?> get _parts {
    final own = gun.info?.shot.parts ?? const {};
    if (id == 'gunEmpty') {
      // (Only the trigger, and a hammer falling on nothing.)
      return {
        for (final e in own.entries)
          if (e.key == 'trigger' || e.key == 'hammer')
            e.key: [
              for (final (t, k) in e.value) [_r(t + gunClickAt), k],
            ],
      };
    }
    if (id == 'gunFire') {
      // (What a hammer does before the shot starts with the clip.)
      return {
        for (final e in own.entries)
          e.key: [
            for (final (t, k) in e.value) [_r(math.max(0, t + gunFireAt)), k],
          ],
      };
    }
    if (id != 'gunFireHold') return const {};
    // (The trigger held; the rest once a shot, starting over each time.)
    return {
      for (final e in own.entries)
        e.key: e.key == 'trigger'
            ? const [
                [0.0, 1.0],
              ]
            : [
                for (final (i, s) in shots.indexed) ...[
                  if (i > 0 && e.value.last.$2 != e.value.first.$2)
                    [_r(s), e.value.last.$2],
                  for (final (t, k) in e.value)
                    if (t < gunHoldEvery) [_r(s + math.max(0, t)), k],
                ],
              ],
    };
  }

  /// The clip's `gun` extras.
  Map<String, Object?> get extras {
    final s = solve;
    // (How far off straight ahead it points when it is to be aimed.)
    final off = id == 'gunReady'
        ? 0.0
        : math.acos(_aim.first.z.clamp(-1.0, 1.0)) * 180 / math.pi;
    final why = [
      if (gun.info == null) 'noGun',
      if (s != null && !s.leftOn) 'leftHandFull',
      if (s != null && s.rightOff > 0.02) 'armShort',
      if (s != null && s.leftOff > 0.02) 'secondHandOff',
      if (off > 3) 'aimOff',
    ];
    final m = _muzzle.first;
    return {
      'tool': 'muzzle',
      'hands': leftOn ? 2 : 1,
      'aims': id != 'gunReady',
      // (From the root, at the start: where a line of fire begins.)
      'muzzleAt': [_r(m.x), _r(m.y), _r(m.z)],
      if (shots.isNotEmpty) 'shots': shots,
      if (id == 'gunFireHold') 'every': gunHoldEvery,
      if (_parts.isNotEmpty) 'parts': _parts,
      'fits': why.isEmpty,
      if (why.isNotEmpty) 'why': why,
    };
  }

  /// The clip's cues: each shot (`shot`, at the gun's `muzzle`), its empty
  /// case out (`casing`, at `eject`; not a revolver's), and the `click` of
  /// an empty gun.
  List<Map<String, Object?>>? get events {
    if (id == 'gunEmpty') {
      return const [
        {'t': gunClickAt, 'event': 'click'},
      ];
    }
    if (shots.isEmpty) return null;
    final at = gun.info?.shot.casing?.at;
    return [
      for (final t in shots) ...[
        {'t': t, 'event': 'shot', 'at': 'muzzle'},
        if (at != null) {'t': _r(t + at), 'event': 'casing', 'at': 'eject'},
      ],
    ]..sort((a, b) => (a['t']! as double).compareTo(b['t']! as double));
  }
}

/// The gun clips by what they are for, as the file's `extras.clipSet.gun`
/// lists them for the gun carried.
Map<String, Object?> gunClipSet(GunInfo gun) => {
  'ready': 'gunReady',
  'aim': 'gunAim',
  'fire': 'gunFire',
  if (gun.shot.auto) 'fireHold': 'gunFireHold',
  'empty': 'gunEmpty',
};
