// Energy attacks in a character's .glb (glb_moves.dart bakes the clips):
// where each energy clip's attack starts, key by key, as the
// `energy_origin` node's own animation, the cues a game starts the
// effects at, and whether the pose came out right on this body with
// what it carries (a marker, not a lock). EXPORTS.md, "Energy attacks".
import 'dart:typed_data';

import 'package:character_kit/energy.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';

export 'package:character_kit/energy.dart' show facetEnergyOriginNode;

import 'moves/gear_moves.dart' show Loadout;
import 'moves/moves_energy.dart';
import 'moves/moves_remix.dart' show rigSpecs;
import 'moves/moves_vape.dart' show cuePoint;
import 'moves/rig.dart';

double _r(double v) => (v * 10000).round() / 10000;

/// Follows where an energy clip's attack starts while the clip is baked:
/// [sample] at every key, with the rig posed.
class EnergyOriginTrack {
  EnergyOriginTrack._(
    this.id,
    this.use,
    this.rig,
    this.loadout,
    this._anchors,
    int n,
  ) : translations = Float32List(n * 3),
      rotations = Float32List(n * 4),
      _lips = use.origin == 'mouth' ? cuePoint('mouth', rig) : null;

  /// For move [id] baked on [rig] over [keys] keys; none for a move that
  /// is not an energy move, or a rig that is not a facet character's.
  static EnergyOriginTrack? of(
    String id,
    Character rig,
    int keys,
    Loadout loadout,
  ) {
    final use = energyUse[id];
    final spec = rigSpecs[rig];
    if (use == null || spec == null) return null;
    return EnergyOriginTrack._(id, use, rig, loadout, {
      for (final a in facetEnergyAnchors(spec)) a.name: a,
    }, keys);
  }

  final String id;
  final EnergyUse use;
  final Character rig;
  final Loadout loadout;
  final Map<String, AttachPoint> _anchors;
  final Vector3? _lips;

  /// The origin node's position (x, y, z) and turn (x, y, z, w) per key,
  /// in the hips' own axes (the node is the hips' child).
  final Float32List translations, rotations;
  Quaternion? _prev;
  final _why = <String>{};

  double get _size => rig.hipsY / rig.liftRef;

  /// Anchor [name]'s place and its +z in the character's space, the rig
  /// as posed.
  (Vector3, Vector3) _anchor(String name, Map<String, Matrix4> worlds) {
    final a = _anchors[name]!;
    final w =
        worlds[a.joint]! *
        Matrix4.compose(a.offset, a.rotation, Vector3.all(1));
    return (w.getTranslation(), w.getRotation().transformed(Vector3(0, 0, 1)));
  }

  /// Where the attack starts and the way it goes, the rig as posed.
  (Vector3, Vector3) origin() {
    final worlds = <String, Matrix4>{};
    rig.root.visit(Matrix4.identity(), (n, w) => worlds[n.name] = w.clone());
    final spec = rigSpecs[rig]!;
    switch (use.origin) {
      case 'palms':
        // Half way between the palms; as they turn to face the same way
        // it moves out ahead of them, clear of the hands.
        final (pl, zl) = _anchor('palm_L', worlds);
        final (pr, zr) = _anchor('palm_R', worlds);
        final sum = zl + zr;
        final k = (sum.length / 2).clamp(0.0, 1.0);
        final way = (sum * k + Vector3(0, 0, 1) * (1 - k)).normalized();
        return ((pl + pr) * 0.5 + way * (spec.handLen * 0.6 * k * k), way);
      case 'palm_R':
        final (p, z) = _anchor('palm_R', worlds);
        return (p + z * (spec.handLen * 0.55), z);
      case 'fingertip_R':
        final (p, z) = _anchor('fingertip_R', worlds);
        return (p + z * (spec.handLen * 0.25), z);
      case 'mouth':
        final head = worlds['head']!;
        final z = head.getRotation().transformed(Vector3(0, 0, 1));
        return (head.transformed3(_lips!.clone()) + z * (0.07 * _size), z);
      default:
        return _anchor('chest_core', worlds);
    }
  }

  /// Key [k], the rig posed for it.
  void sample(int k, double t) {
    final (at, way) = origin();
    // (the node hangs on the hips: keyed in the hips' own axes)
    final hips = Matrix4.identity();
    rig.root.visit(Matrix4.identity(), (n, w) {
      if (n.name == 'hips') hips.setFrom(w);
    });
    final toHips = Matrix4.inverted(hips);
    final p = toHips.transformed3(at.clone());
    translations.setAll(k * 3, [p.x, p.y, p.z]);
    // (+z the way it goes, +y as near up as that leaves)
    var up = Vector3(0, 1, 0);
    if (way.dot(up).abs() > 0.97) up = Vector3(0, 0, -1);
    final x = up.cross(way)..normalize();
    final y = way.cross(x);
    final frame = Matrix4(
      x.x,
      x.y,
      x.z,
      0, //
      y.x,
      y.y,
      y.z,
      0,
      way.x,
      way.y,
      way.z,
      0,
      0,
      0,
      0,
      1,
    );
    final q = Quaternion.fromRotation((toHips * frame).getRotation())
      ..normalize();
    final prev = _prev;
    if (prev != null &&
        prev.x * q.x + prev.y * q.y + prev.z * q.z + prev.w * q.w < 0) {
      q
        ..x = -q.x
        ..y = -q.y
        ..z = -q.z
        ..w = -q.w;
    }
    _prev = q;
    rotations.setAll(k * 4, [q.x, q.y, q.z, q.w]);
    // The pose, checked while it is held.
    final from = use.from, to = use.to;
    if (from != null && to != null && t >= from - 1e-6 && t <= to + 1e-6) {
      _check(way);
    }
  }

  void _check(Vector3 way) {
    final worlds = <String, Matrix4>{};
    rig.root.visit(Matrix4.identity(), (n, w) => worlds[n.name] = w.clone());
    final spec = rigSpecs[rig]!;
    if (use.origin == 'palms') {
      final (pl, zl) = _anchor('palm_L', worlds);
      final (pr, zr) = _anchor('palm_R', worlds);
      final gap = (pl - pr).length;
      if (use.role == 'charge') {
        // Cupped: the palms face each other across the ball.
        if (zl.dot(zr) > -0.5) _why.add('palmsNotFacing');
        if (gap > 0.5 * _size) _why.add('palmsApart');
      } else if (use.role != 'recoil') {
        // Pushed: both palms at the enemy, the heels of the hands close.
        if (zl.z < 0.7 || zr.z < 0.7) _why.add('palmsNotForward');
        if (gap > 1.6 * spec.handLen) _why.add('palmsApart');
      }
    } else if (use.origin == 'palm_R' || use.origin == 'fingertip_R') {
      if (use.release != null && way.z < 0.7) _why.add('handNotForward');
    } else if (way.z < 0.5) {
      _why.add('notForward');
    }
  }

  /// What the hands carry that this origin needs empty: with it the clip
  /// is marked.
  String? get _full => switch (use.origin) {
    'palms' => loadout == Loadout.unarmed ? null : 'handsFull',
    'palm_R' ||
    'fingertip_R' => loadout == Loadout.unarmed ? null : 'rightHandFull',
    _ => null,
  };

  /// The clip's `energy` extras.
  Map<String, Object?> get extras {
    final why = [?_full, ..._why];
    return {
      'origin': use.origin,
      'node': facetEnergyOriginNode,
      'role': use.role,
      // Seconds into the clip (none: not in this clip).
      'gatherAt': ?use.gather,
      'releaseAt': ?use.release,
      if (use.from != null) 'hold': [use.from, use.to],
      'endAt': ?use.end,
      'poseAt': use.held,
      // How big the effects are made on this character (1: Juno's size).
      'scale': _r(_size),
      'fits': why.isEmpty,
      if (why.isNotEmpty) 'why': why,
    };
  }

  /// The clip's cues, as the other effects' ([vapeEvents]): what starts
  /// when, at the origin node.
  List<Map<String, Object?>> get events => [
    if (use.gather case final t?)
      {'t': t, 'effect': 'energyGather', 'at': facetEnergyOriginNode},
    if (use.release case final t?)
      {'t': t, 'effect': 'energyRelease', 'at': facetEnergyOriginNode},
    if (use.end case final t?)
      {'t': t, 'effect': 'energyEnd', 'at': facetEnergyOriginNode},
  ];
}

/// The energy clips an attack is played with, by origin: the chain for
/// both hands, and the one clip for each of the others (`quick`: the
/// short blast off the same origin). Written into a character's .glb
/// (`extras.clipSet.energy`) and matched by vfx_kit's attack table
/// (`energy_attacks.json`, `poses`).
const energyClipSet = <String, Map<String, String>>{
  'palms': {
    'charge': 'energyCharge',
    'fire': 'energyFire',
    'hold': 'energyHold',
    'recoil': 'energyRecoil',
  },
  'palm_R': {'attack': 'energyHand', 'quick': 'energyBlast'},
  'fingertip_R': {'attack': 'energyFinger'},
  'chest_core': {'attack': 'energyChest'},
  'mouth': {'attack': 'energyMouth'},
};
