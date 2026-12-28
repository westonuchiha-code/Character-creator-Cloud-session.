/// The soft shadow a monster stands in, from the blots every moving
/// thing uses (lighting_kit's shadow.dart, `shadow_blots.png` in every
/// game pack): a wide soft one under all of it, and for a big one a firm
/// one under each hand and foot it stands on, following them as it
/// moves. Its measures are in every monster's facts (`game.shadow` in
/// its .glb: [monsterShadowFacts]), so a game lays the same shadow;
/// [MonsterShadow] lays it in an engine3d scene.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:lighting_kit/lighting_kit.dart';

import 'model.dart';

/// How dark the wide blot and the firm ones are (0 to 1).
const monsterShadowSoft = 0.8, monsterShadowFirm = 0.75;

/// The joints a big monster's weight stands on, by rig (a small one's
/// feet are inside its one soft blot).
const _standsOn = {
  'junkApe': ['fist_L', 'fist_R', 'foot_L', 'foot_R'],
  'junkBird': ['foot_L', 'foot_R'],
  'junkCat': ['pawF_L', 'pawF_R', 'pawH_L', 'pawH_R'],
};

/// The shadow [m] stands in, at rest: `under` the joint its wide blot
/// follows, its `width`, `depth` and its middle's place from that joint
/// (`dx`, `dz`), `strength` and `blot`; and in `contacts` the firm blots
/// under what it stands on, each following its `joint` and faded out by
/// the time it is `gone` metres off the ground.
Map<String, Object?> monsterShadowFacts(MonsterModel m) {
  double r(double v) => (v * 1000).round() / 1000;
  final (lo, hi) = m.bounds;
  final root = m.joints.first;
  Map<String, Object?> contact(String joint) {
    // What hangs from the joint and is near the ground at rest.
    final under = {joint};
    for (final j in m.joints) {
      if (under.contains(j.parent)) under.add(j.name);
    }
    var x0 = double.infinity, x1 = -double.infinity;
    var z0 = double.infinity, z1 = -double.infinity;
    for (final p in m.pieces) {
      if (!under.contains(p.joint)) continue;
      final at = m.joint(p.joint).bind, pos = p.mesh.positions;
      for (var i = 0; i + 2 < pos.length; i += 3) {
        if (pos[i + 1] + at.y > 0.6) continue;
        x0 = math.min(x0, pos[i] + at.x);
        x1 = math.max(x1, pos[i] + at.x);
        z0 = math.min(z0, pos[i + 2] + at.z);
        z1 = math.max(z1, pos[i + 2] + at.z);
      }
    }
    final b = m.joint(joint).bind;
    return {
      'joint': joint,
      'width': r((x1 - x0) * 1.5),
      'depth': r((z1 - z0) * 1.5),
      'dx': r((x0 + x1) / 2 - b.x),
      'dz': r((z0 + z1) / 2 - b.z),
      'rest': r(b.y),
      'gone': 3.0,
    };
  }

  final contacts = _standsOn[m.facts['rig']] ?? const <String>[];
  return {
    'under': root.name,
    'width': r((hi.x - lo.x) * 1.25),
    'depth': r((hi.z - lo.z) * 1.25),
    'dx': r((lo.x + hi.x) / 2 - root.bind.x),
    'dz': r((lo.z + hi.z) / 2 - root.bind.z),
    'strength': monsterShadowSoft,
    'blot': ShadowBlot.roundSoft.name,
    if (contacts.isNotEmpty) ...{
      'contactStrength': monsterShadowFirm,
      'contactBlot': ShadowBlot.roundFirm.name,
      'contacts': [for (final c in contacts) contact(c)],
    },
  };
}

/// A monster's shadow in a scene: [root] goes beside the monster's own
/// node (the same place and turn); [update] after each move of it.
class MonsterShadow {
  /// [blots]: the picture (lighting_kit's `shadowImage`, shared).
  MonsterShadow(this.monster, ui.Image blots) {
    final f = monster.model.facts['shadow']! as Map<String, Object?>;
    Node blot(Map<String, Object?> b, Object? strength, Object? kind) {
      final n = shadowNode(
        blots,
        ShadowPlace(
          width: b['width']! as double,
          depth: b['depth']! as double,
          dx: b['dx']! as double,
          dz: b['dz']! as double,
          strength: strength! as double,
          blot: ShadowBlot.values.byName(kind! as String),
        ),
      );
      root.add(n);
      return n;
    }

    _parts.add((
      f['under']! as String,
      0,
      0,
      blot(f, f['strength'], f['blot']),
    ));
    for (final c in (f['contacts'] as List?) ?? const []) {
      final b = (c as Map).cast<String, Object?>();
      _parts.add((
        b['joint']! as String,
        b['rest']! as double,
        b['gone']! as double,
        blot(b, f['contactStrength'], f['contactBlot']),
      ));
    }
    update();
  }

  final Monster monster;
  final root = Node(name: 'shadow');
  final _parts = <(String, double, double, Node)>[];

  /// Lays it under the monster as it stands now, [lift] over the ground.
  void update({double lift = 0.03}) {
    root
      ..position = monster.root.position.clone()
      ..rotation = monster.root.rotation;
    // (Each joint's place in the monster's own space.)
    final at = <Node, Matrix4>{};
    for (final c in monster.root.children) {
      c.visit(Matrix4.identity(), (n, w) => at[n] = w);
    }
    for (final (joint, rest, gone, node) in _parts) {
      final p = at[monster.joints[joint]]?.getTranslation();
      if (p == null) continue;
      node.position = Vector3(p.x, lift, p.z);
      if (gone > 0) {
        // (Smaller as it lifts, away by [gone].)
        final k = 1 - ((p.y - rest) / gone).clamp(0.0, 1.0);
        node.visible = k > 0.02;
        node.scale = Vector3(k, 1, k);
      }
    }
  }
}
