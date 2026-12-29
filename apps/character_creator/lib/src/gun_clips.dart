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
    if (gunHoldOf(id) == null || hand == null) return null;
    return GunTrack._(
      gunMoveOf(id),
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
  final _gun = <Matrix4>[], _left = <Matrix4>[];

  // How far the left hand is from its place in the clip as it came out
  // (the arms are given room from the body after they are put there):
  // standing ready, aiming, and on an empty gun. (Not in a shot: at the top
  // of a rocket's kick it gives by a few centimetres for a moment.)
  double get _leftOff {
    final spot = gun.second;
    final holds =
        const {'gunReady', 'gunAim', 'gunEmpty'}.contains(id) || isGunHit(id);
    if (spot == null || !holds) return 0;
    final fist = Vector3(-gun.grip.x, gun.grip.y, gun.grip.z);
    var most = 0.0;
    for (final (k, held) in _gun.indexed) {
      final off =
          held.transformed3(spot / gun.scale) -
          _left[k].transformed3(fist.clone());
      most = math.max(most, off.length);
    }
    return most;
  }

  bool get leftOn => solve?.leftOn ?? false;

  void sample(int k, double t) {
    final hand = Matrix4.identity(), left = Matrix4.identity();
    rig.root.visit(Matrix4.identity(), (n, w) {
      if (n.name == 'handR') hand.setFrom(w);
      if (n.name == 'handL') left.setFrom(w);
    });
    final held =
        hand * Matrix4.compose(gun.grip, gun.seat, Vector3.all(gun.scale));
    _aim.add(
      (held as Matrix4).getRotation().transformed(gun.aim.clone())..normalize(),
    );
    _gun.add(held.clone());
    _left.add(left);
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
    if (isGunReload(id)) {
      final own = gun.info == null
          ? const <String, List<(double, double)>>{}
          : gunReloadParts(id, gun.info!);
      return {
        for (final e in own.entries)
          e.key: [
            for (final (t, k) in e.value) [_r(t), k],
          ],
      };
    }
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

  /// What is loose in a reload (or leaves with a shot), key by key in the gun's own axes: a thing
  /// the left hand carries goes as the hand does, held as it is when it
  /// comes to the gun.
  List<Map<String, Object?>> get _things {
    if (gun.info == null) return const [];
    final out = <Map<String, Object?>>[];
    for (final thing in gunThings(id, gun.info!)) {
      Matrix4? held;
      if (thing.given case final given?) {
        final k = times.lastIndexWhere((t) => t <= given + 1e-6);
        held =
            Matrix4.inverted(_left[k]) * _gun[k] * thing.at(times[k])
                as Matrix4;
      }
      final keys = <(double, Vector3, Quaternion)>[];
      for (final (k, t) in times.indexed) {
        if (!thing.seen.any((s) => t >= s.$1 - 0.034 && t <= s.$2 + 0.034)) {
          continue;
        }
        final m = held != null && t >= thing.taken! - 0.034 && t < thing.given!
            ? Matrix4.inverted(_gun[k]) * _left[k] * held as Matrix4
            : thing.at(t);
        var q = Quaternion.fromRotation(m.getRotation())..normalize();
        if (keys.isNotEmpty) {
          final p = keys.last.$3;
          if (p.x * q.x + p.y * q.y + p.z * q.z + p.w * q.w < 0) {
            q = Quaternion(-q.x, -q.y, -q.z, -q.w);
          }
        }
        keys.add((t, m.getTranslation(), q));
      }
      // (One that never moves: one key.)
      final still = keys.every(
        (k) =>
            (k.$2 - keys.first.$2).length < 1e-5 &&
            (k.$3.x - keys.first.$3.x).abs() +
                    (k.$3.y - keys.first.$3.y).abs() +
                    (k.$3.z - keys.first.$3.z).abs() <
                1e-5,
      );
      out.add({
        'node': ?thing.node,
        'item': ?thing.item,
        'show': [
          for (final (a, b) in thing.seen) [_r(a), _r(b)],
        ],
        'keys': [
          for (final (t, p, q) in still ? keys.take(1) : keys)
            [
              for (final v in [t, p.x, p.y, p.z, q.x, q.y, q.z, q.w]) _r(v),
            ],
        ],
      });
    }
    return out;
  }

  /// Whether it is pointed straight ahead.
  bool get _aims => id != 'gunReady' && !isGunReload(id) && !isGunHit(id);

  /// The clip's `gun` extras.
  Map<String, Object?> get extras {
    final s = solve;
    // (How far off straight ahead it points when it is to be aimed.)
    final off = !_aims
        ? 0.0
        : math.acos(_aim.first.z.clamp(-1.0, 1.0)) * 180 / math.pi;
    final why = [
      if (gun.info == null) 'noGun',
      if (s != null && !s.leftOn) 'leftHandFull',
      if (s != null && s.rightOff > 0.02) 'armShort',
      if (s != null && s.leftOn && math.max(s.leftOff, _leftOff) > 0.02)
        'secondHandOff',
      if (off > 3) 'aimOff',
    ];
    final m = _muzzle.first;
    return {
      'tool': 'muzzle',
      'hands': leftOn ? 2 : 1,
      'aims': _aims,
      // (From the root, at the start: where a line of fire begins.)
      'muzzleAt': [_r(m.x), _r(m.y), _r(m.z)],
      if (shots.isNotEmpty) 'shots': shots,
      if (id == 'gunFireHold') 'every': gunHoldEvery,
      if (_parts.isNotEmpty) 'parts': _parts,
      if (_things.isNotEmpty) 'things': _things,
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
    if (isGunReload(id) && gun.info != null) {
      final r = gun.info!.reload;
      return [
        for (final (t, what) in gunReloadCues(id, gun.info!))
          {
            't': t,
            'event': what,
            // (What a game lets fall there, as a thing of its own.)
            ...switch (what) {
              'magazineOut' => {'drop': r.spent ?? 'magazine'},
              'casesOut' => {
                'drop': gun.info!.shot.casing?.item,
                'count': r.rounds == 2 ? 2 : 6,
                'from': r.rounds == 2 ? 'tipping' : 'cylinder',
              },
              'loaderOut' => {'drop': r.spent},
              _ => const <String, Object?>{},
            },
          },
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
  // (In the order they are played; `gunReloadShell` once a round.)
  'reload': gunReloadIds[gun.reload.kind],
  'hit': 'gunHit',
  'hitHeavy': 'gunHitHeavy',
  'hurt': 'gunHurt',
  'knockedBack': 'gunKnockedBack',
};
