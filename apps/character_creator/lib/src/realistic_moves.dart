// The moves on a realistic body (character_kit's realistic style): its
// skeleton is every character's (the same 17 joints), so every move is
// baked for it exactly as for the base set's characters (glb_moves.dart:
// the move files are only read), on its own skinned shape, so the moves
// that give the arms room from the body and place the hands measure this
// body and not a cartoon's.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:character_kit/facet.dart';
import 'package:character_kit/realistic.dart';
import 'package:engine3d/engine3d.dart';

import 'gear_floor.dart';
import 'glb_moves.dart';
import 'moves/realistic_stand.dart';
import 'moves/gear_moves.dart' show gearMove;
import 'moves/moves_everyday.dart'
    show everydayById, everydayFirstMove, phoneHands;
import 'moves/moves_gun.dart'
    show firstPersonOf, gunHoldOf, gunLeftShapes, isGunReload;
import 'moves/moves.dart' show Move, moveById;
import 'moves/moves_remix.dart' show climbIds, platformHeld, rigSpecs;
import 'moves/rig.dart';
import 'moves/skin_bones.dart';
import 'moves/spacing.dart' show measureClosely;
import 'moves/moves_crawl.dart' show crawlHands, crawlIds;
import 'moves/hand_place.dart' show trousersSeenTo;
import 'moves/moves_ground.dart';
import 'realistic_arms.dart';

/// Hangs a loaded figure's arms, [degrees] out from its sides, without a
/// clip. (The clips turn the shoulders' helper bones with the arms. A pose
/// set by hand must too: left behind, they crush the cloth in the armpit.)
void hangArms(Node figure, num degrees) {
  for (final (arm, side) in const [('upperArmL', 1), ('upperArmR', -1)]) {
    for (final (bone, share) in [
      (arm, 1.0),
      ('bend_${arm}_50', 0.5),
      ('bend_${arm}_75', 0.75),
    ]) {
      figure.find(bone)?.rotation = Quaternion.axisAngle(
        Vector3(0, 0, 1),
        side * share * degrees * math.pi / 180,
      );
    }
  }
}

/// [skin] of [body] with its joints ([at]) as they stand at rest, the arms
/// straight down: its points, their ways and what each follows.
({
  Float32List pos,
  Float32List nor,
  ({Uint16List joints, Float32List weights}) bent,
})
_hungSkin(RealisticBody body, Map<String, Vector3> at, RealisticSkin skin) {
  final bind = realisticBind(body.spec);
  final down = [
    for (final j in facetJoints)
      Matrix4.translation(at[j]!)..multiply(Matrix4.fromList(bind[j]!.inverse)),
    for (final b in legBends)
      Matrix4.translation(realisticBendAt(body.spec, b))
        ..multiply(realisticBendInverse(body.spec, b)),
  ];
  final bent = realisticBentSkin(skin.joints, skin.weights);
  final pos = Float32List(skin.pos.length);
  final nor = Float32List(skin.nor.length);
  for (var v = 0; v < pos.length ~/ 3; v++) {
    final p = Vector3(
      skin.pos[v * 3],
      skin.pos[v * 3 + 1],
      skin.pos[v * 3 + 2],
    );
    final n = Vector3(
      skin.nor[v * 3],
      skin.nor[v * 3 + 1],
      skin.nor[v * 3 + 2],
    );
    final q = Vector3.zero(), m = Vector3.zero();
    for (var k = v * 4; k < v * 4 + 4; k++) {
      final w = bent.weights[k];
      if (w == 0) continue;
      final turn = down[bent.joints[k]];
      q.add(turn.transformed3(p.clone()) * w);
      m.add(turn.rotated3(n.clone()) * w);
    }
    m.normalize();
    pos.setAll(v * 3, [q.x, q.y, q.z]);
    nor.setAll(v * 3, [m.x, m.y, m.z]);
  }
  return (pos: pos, nor: nor, bent: bent);
}

/// The points of [body]'s cup hand on [side] (`L`, `R`), from the hand's
/// joint.
List<Vector3> _cupHand(
  RealisticBody body,
  Map<String, Vector3> at,
  String side,
) {
  final (:pos, nor: _, :bent) = _hungSkin(
    body,
    at,
    body.skinWith({side: 'cup'}),
  );
  final hand = facetJoints.indexOf('hand$side'), wrist = at['hand$side']!;
  return [
    for (var v = 0; v < pos.length ~/ 3; v++)
      if ([
            for (var k = v * 4; k < v * 4 + 4; k++)
              if (bent.joints[k] == hand) bent.weights[k],
          ].fold(0.0, (a, b) => a + b) >
          0.9)
        Vector3(pos[v * 3], pos[v * 3 + 1], pos[v * 3 + 2]) - wrist,
  ];
}

/// A skeleton of [body]'s joints with its skin on it (one mesh,
/// `skin:body`, as the base set's rigs have theirs), for the moves to be
/// played on.
///
/// [hands]: the hand shape it has on each side (`L`, `R`; the straight
/// one otherwise), so a fist laid on the chest is measured as a fist.
///
/// [worn]: with its hat, glasses, bag and bangles too, a mesh each
/// (`skin:hair ...` on the head, `skin:gear ...` elsewhere), to measure
/// them (the moves themselves are made round the body alone).
Character realisticRig(
  RealisticBody body, {
  Map<String, String> hands = const {},
  bool worn = false,
}) {
  final at = facetBindJoints(body.spec);
  final root = Node(name: 'actor');
  attachPointsOf[root] = realisticAttachPoints(
    body.spec,
    body.design.sex,
    body.design.face.outline,
    body.ps2,
  );
  cupHandOf[root] = (side) => _cupHand(body, at, side);
  final joints = <String, Node>{};
  for (final name in facetJoints) {
    final up = realisticJointParents[name];
    final n = Node(
      name: name,
      position: up == null ? at[name]! : at[name]! - at[up]!,
    );
    (up == null ? root : joints[up]!).add(n);
    joints[name] = n;
  }
  // The skin as one mesh. It is made with the arms out in an A (its
  // shoulders and hips are shaped so); the joints here stand as every
  // character's do, arms straight down, so a move's turns mean on it
  // what they mean on any other. The moves measure the body as it is
  // bound (how long a hand is, where its palm lies, how thick an arm):
  // so it is bound here as the joints stand, not in the A.
  final skin = body.skinWith(hands);
  final bones = [
    for (final j in facetJoints) joints[j]!,
    ...addRealisticBends(joints),
  ];
  Node bound(String name, RealisticSkin skin) {
    final (:pos, :nor, :bent) = _hungSkin(body, at, skin);
    final mesh = Mesh(
      positions: pos,
      normals: nor,
      uvs: skin.uv,
      indices: skin.idx,
    );
    return Node(name: name, mesh: mesh)
      ..skin = Skin(
        joints: bones,
        inverseBind: [
          for (final j in facetJoints) Matrix4.translation(-at[j]!),
          for (final b in legBends)
            Matrix4.translation(-realisticBendAt(body.spec, b)),
        ],
        jointIndices: bent.joints,
        weights: bent.weights,
        mesh: mesh,
      );
  }

  root.add(bound('skin:body', skin));
  if (worn) {
    for (final p in body.headgear) {
      final gear = p.page == RPage.gear;
      root.add(
        bound('skin:${gear ? 'gear' : 'hair'} ${p.name}', (
          pos: Float32List.fromList(p.pos),
          nor: Float32List.fromList(p.nor),
          uv: Float32List.fromList(p.uv),
          idx: Uint32List.fromList(p.idx),
          joints: Uint16List.fromList(p.joints),
          weights: Float32List.fromList(p.weights),
        )),
      );
    }
  }
  final rig = Character(
    'human',
    root,
    joints,
    const {},
    body.spec.hipsY,
    liftRef: FacetCharacter.liftRef,
  );
  rigSpecs[rig] = body.spec;
  measureClosely(root);
  trousersSeenTo[root] = body.ps2?.trousersSeenTo;
  _bodyOf[rig] = body;
  return rig;
}

final _bodyOf = Expando<RealisticBody>();

/// The rigs of a figure with its hands closed, by their shapes.
final _handed = Expando<Map<String, Character>>();

/// What a closing hand closes to in move [id]: round a rung, a rope or a
/// handle, over an edge or a thing given, a fist otherwise.
String _closedHand(String id) => switch (id) {
  'ladderClimb' || 'ladderClimbTop' || 'ropeClimb' => 'grip',
  'glideHang' => 'grip',
  'doorOpen' || 'doorPull' => 'grip',
  'wallClimb' || 'giveItem' || 'receiveItem' || 'swimOut' => 'grab',
  _ when id.startsWith('ledge') => 'grab',
  _ => 'fist',
};

/// How far a hand is closed ('fistL' / 'fistR', 0 to 1) as one of its
/// shapes: these figures' hands are swapped, never squashed.
String _handAt(double closed, String id) => switch (closed) {
  >= 0.5 => _closedHand(id),
  >= 0.3 => 'relaxed',
  _ => 'open',
};

/// The shapes [m]'s hands take as it plays: at its start, and each change
/// after it.
({Map<String, String> first, List<HandChange> then}) _handsIn(Move m) {
  final first = <String, String>{};
  final then = <HandChange>[];
  for (final side in const ['L', 'R']) {
    final at = [for (final k in m.keys) (k.$1, k.$2['fist$side']?.$1 ?? 0)];
    if (at.every((k) => k.$2 == 0)) continue;
    var was = first[side] = _handAt(at.first.$2, m.id);
    for (var i = 1; i < at.length; i++) {
      final (a, from) = at[i - 1];
      final (b, to) = at[i];
      final n = math.max(1, ((b - a) * glbClipFps).round());
      for (var k = 1; k <= n; k++) {
        final now = _handAt(from + (to - from) * k / n, m.id);
        if (now == was) continue;
        was = now;
        then.add((at: a + (b - a) * k / n, hand: side, shape: now));
      }
    }
  }
  then.sort((a, b) => a.at.compareTo(b.at));
  return (first: first, then: then);
}

/// [m] without the squashing of its hands ('fistL', 'fistR').
Move _unsquashed(Move m) => Move(
  m.id,
  m.label,
  m.duration,
  [
    for (final (t, pose) in m.keys)
      (
        t,
        {
          for (final e in pose.entries)
            if (e.key != 'fistL' && e.key != 'fistR') e.key: e.value,
        },
      ),
  ],
  loop: m.loop,
  rig: m.rig,
  levelFeet: m.levelFeet,
  grounded: m.grounded,
  floorSlack: m.floorSlack,
);

/// [rig] with [gun] in its right fist.
Character _armed(Character rig, WeaponModel gun, RealisticBody body) {
  rig.joints['handR']!.add(
    Node(
      name: 'weapon ${gun.type.id}',
      mesh: gun.mesh,
      position: swordGripOffset(body.spec),
      rotation: Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat),
      scale: Vector3.all(ps2HeldScale(body.ps2!, body.spec)),
    ),
  );
  // (Between the eyes: where the first-person camera is.)
  rig.joints['head']!.add(
    Node(name: 'eye', position: realisticEye(body.design, body.spec)),
  );
  return rig;
}

/// Between [d]'s eyes, from its head joint.
Vector3 realisticEye(RealisticDesign d, FacetSpec s) =>
    realisticAttachPoints(
      s,
      d.sex,
      d.face.outline,
    ).firstWhere((a) => a.name == 'face').offset -
    Vector3(0, 0, 0.02);

/// Move [id] baked for [rig] (a [realisticRig]) as a named animation, as
/// every character's are (`bakeGlbClip`).
///
/// Its hands close by taking another shape (EXPORTS.md, Hands): each clip
/// says which it starts with (`hands`) and when it changes
/// (`handChanges`), and is posed with the hand it closes to.
FacetClip bakeRealisticClip(String id, Character rig) {
  final body = _bodyOf[rig];
  // (A hand that carries something stays closed round it.)
  final held = body?.ps2 == null
      ? const <String, String>{}
      : body!.design.heldHands;
  final own = _handsIn(gearMove(moveById(id)!));
  final hands = (
    first: {
      if ((id == 'idle' || groundStands.containsKey(id)) && body?.ps2 != null)
        ...realisticIdleHands,
      ...own.first,
      ...?crawlHands[id],
      ...?everydayById[id]?.shapes,
      // (round a phone's handset)
      ...?phoneHands[id],
      // (the left hand on a gun)
      if (gunHoldOf(id) != null &&
          body?.design.leftArm == null &&
          body?.design.leftHand == null)
        'L': gunLeftShapes(id).first.$2,
      ...held,
    },
    then: [
      for (final h in own.then)
        if (!held.containsKey(h.hand)) h,
      // (a reload: the left hand opens and closes on its way)
      if (isGunReload(id) && !held.containsKey('L'))
        for (final (at, shape) in gunLeftShapes(id).skip(1))
          (at: at, hand: 'L', shape: shape),
    ],
  );
  var on = rig;
  if (hands.first.isNotEmpty && body?.ps2 != null) {
    // (Posed with the most closed shape it takes.)
    int closed(String s) => const ['open', 'relaxed'].indexOf(s) % 3;
    final shapes = {...hands.first};
    for (final h in hands.then) {
      if (closed(h.shape) > closed(shapes[h.hand]!)) shapes[h.hand] = h.shape;
    }
    on = (_handed[rig] ??= {})['$shapes'] ??= realisticRig(
      body!,
      hands: shapes,
    );
  }
  // (A gun's own move: the gun in the fist, as its file hangs it there.)
  final gun = gunHoldOf(id) != null ? body?.design.rightHand : null;
  if (gun != null && body!.ps2 != null) {
    // (Kept: measuring a figure takes far longer than posing it.)
    on = (_handed[rig] ??= {})['gun ${hands.first}'] ??= _armed(
      realisticRig(body, hands: hands.first),
      buildWeaponModel(gun)!,
      body,
    );
  }
  final clip = bakeGlbClip(
    id,
    on,
    sword: gun != null,
    use: clipUse(id),
    ready: body?.ps2 == null ? null : (m) => _unsquashed(realisticMove(m)),
    handShapes: body?.ps2 == null
        ? null
        : {'L': 'open', 'R': 'open', ...hands.first},
    handChanges: body?.ps2 == null ? const [] : hands.then,
    settle: groundStands.containsKey(id)
        ? (body?.ps2 == null ? null : (clip) => hangAtEase(clip, on))
        : firstPersonOf.containsKey(id) ||
              everydayFirstMove(id) != null ||
              climbIds.contains(id) ||
              groundGaits.containsKey(id) ||
              crawlIds.contains(id) ||
              platformHeld(id) ||
              id.startsWith('ledge') ||
              id.startsWith('ride')
        ? null
        : (clip) => keptOnFloor(
            // (The low-poly body's arms are folded against the wall, lying
            // on each other: hand_place.dart.)
            armsPassIn.contains(id) && !(id == 'leanWall' && body?.ps2 != null)
                ? armsApart(clip, on)
                : id == 'idle' && body?.ps2 != null
                ? hangAtEase(clip, on)
                : clip,
            on,
          ),
  );
  return body?.ps2 == null ? clip : gearOffFloor(clip, on, _heldIn(body!));
}

/// What [body] holds in its hands, where its file hangs it.
List<HeldThing> _heldIn(RealisticBody body) => _things[body] ??= [
  for (final (side, d) in [
    ('R', body.design.rightHand),
    ('L', body.design.leftHand),
  ])
    if (d != null)
      if (buildWeaponModel(d) case final w?)
        HeldThing(
          side,
          w.mesh,
          swordGripOffset(body.spec, left: side == 'L'),
          Quaternion.axisAngle(Vector3(1, 0, 0), swordSeat),
          ps2HeldScale(body.ps2!, body.spec),
        ),
];
final _things = Expando<List<HeldThing>>();

/// [clip] with nothing of the figure under the floor. The moves keep feet
/// and knees on it by a shoe and a knee guessed from the ankle; this
/// figure's own shoes, back, hands and head reach a few centimetres
/// further. Read off its own skin, picture by picture: the hips go up as
/// far as the lowest of it needs (into the lift and out of it over a few
/// pictures, never in one), and a figure lying down or on its hands is
/// first tipped by the few degrees that lay both its ends on the floor.
/// (Not hanging from a ledge, nor on a board: those have no floor here.)
AnimationClip keptOnFloor(AnimationClip clip, Character rig) {
  final skinned = rig.root.children.firstWhere((n) => n.skin != null);
  final skin = skinned.skin!, mesh = skinned.mesh!;
  final hips = rig.joints['hips']!;
  final d = clip.duration;
  final n = math.max(2, (d * glbClipFps).ceil() + 1);
  final times = Float32List.fromList([
    for (var k = 0; k < n; k++) math.min(d, k / glbClipFps),
  ]);
  // Which end of the figure each corner is at.
  const upper = {
    'chest', 'neck', 'head', //
    'upperArmL', 'lowerArmL', 'handL', 'upperArmR', 'lowerArmR', 'handR',
  };
  const lower = {'lowerLegL', 'lowerLegR', 'footL', 'footR'};
  final count = mesh.vertexCount, per = skin.jointIndices.length ~/ count;
  final end = Uint8List(count);
  for (var v = 0; v < count; v++) {
    var best = 0;
    for (var k = 1; k < per; k++) {
      if (skin.weights[v * per + k] > skin.weights[v * per + best]) best = k;
    }
    final j = boneAt(skin, v * per + best).name;
    end[v] = upper.contains(j) ? 1 : (lower.contains(j) ? 2 : 0);
  }
  final was = {
    for (final e in rig.joints.entries) e.key: e.value.rotation.clone(),
  };
  final at = hips.position.clone();
  Map<Node, Matrix4> pose() {
    final w = <Node, Matrix4>{};
    for (final c in rig.root.children) {
      c.visit(Matrix4.identity(), (n, m) => w[n] = m.clone());
    }
    skin.update(mesh, w[skinned]!, w);
    return w;
  }

  // The lowest of each end ([1] upper, [2] lower) and of it all ([0]).
  List<Vector3> lows() {
    final out = [for (var i = 0; i < 3; i++) Vector3(0, double.infinity, 0)];
    final p = mesh.positions;
    for (var v = 0; v < count; v++) {
      final y = p[v * 3 + 1];
      if (y < out[0].y) out[0] = Vector3(p[v * 3], y, p[v * 3 + 2]);
      final e = end[v];
      if (e > 0 && y < out[e].y) out[e] = Vector3(p[v * 3], y, p[v * 3 + 2]);
    }
    return out;
  }

  final loop = clip.loop && n > 8;
  // At least [v] everywhere, and no corner sharper than a few pictures.
  List<double> soft(List<double> v) {
    final m = loop ? n - 1 : n;
    double get(List<double> a, int k) =>
        a[loop ? (k % m + m) % m : k.clamp(0, m - 1)];
    final most = [
      for (var k = 0; k < m; k++)
        [for (var j = -3; j <= 3; j++) get(v, k + j)].reduce(math.max),
    ];
    final out = [
      for (var k = 0; k < m; k++)
        [for (var j = -3; j <= 3; j++) get(most, k + j)]
                .reduce((a, b) => a + b) /
            7,
    ];
    return [...out, if (loop) math.max(out.first, v.last)];
  }

  const slack = 0.003;
  final hipsAt = <Vector3>[], hipsTurn = <Quaternion>[];
  final tips = List.filled(n, 0.0), axes = List.filled(n, Vector3.zero());
  for (var k = 0; k < n; k++) {
    clip.apply(math.min(times[k], d - 1e-7));
    hipsAt.add(hips.position.clone());
    hipsTurn.add(hips.rotation.clone());
    final w = pose();
    // Lying down or on its hands: the trunk near level.
    final up = w[rig.joints['chest']!]!.getColumn(1).xyz..normalize();
    final level = ((0.55 - up.y.abs()) / 0.2).clamp(0.0, 1.0);
    if (level <= 0) continue;
    final low = lows();
    final a = low[1], b = low[2];
    if (a.y >= -slack && b.y >= -slack || a.y > 0.03 || b.y > 0.03) continue;
    final across = Vector3(a.x - b.x, 0, a.z - b.z);
    final far = across.length;
    if (far < 0.4) continue;
    axes[k] = across.cross(Vector3(0, 1, 0))..normalize();
    tips[k] = math.atan2(b.y - a.y, far) * level;
  }
  final tipped = tips.any((t) => t != 0);
  if (tipped) {
    // (one way round: about the axis of the most)
    var most = 0;
    for (var k = 0; k < n; k++) {
      if (tips[k].abs() > tips[most].abs()) most = k;
    }
    final axis = axes[most];
    final signed = [
      for (var k = 0; k < n; k++) axes[k].dot(axis) < 0 ? -tips[k] : tips[k],
    ];
    for (var k = 0; k < n; k++) {
      var sum = 0.0;
      for (var j = -3; j <= 3; j++) {
        sum += signed[(k + j).clamp(0, n - 1)];
      }
      hipsTurn[k] = (Quaternion.axisAngle(axis, sum / 7) * hipsTurn[k])
        ..normalize();
    }
  }
  final need = List.filled(n, 0.0);
  for (var k = 0; k < n; k++) {
    clip.apply(math.min(times[k], d - 1e-7));
    hips.rotation = hipsTurn[k];
    pose();
    need[k] = math.max(0, -lows()[0].y - slack);
  }
  for (final e in was.entries) {
    rig.joints[e.key]!.rotation = e.value;
  }
  hips.position = at;
  if (!tipped && need.every((v) => v == 0)) return clip;
  final lift = soft(need);
  final travel = Float32List(n * 3), turn = Float32List(n * 4);
  for (var k = 0; k < n; k++) {
    final p = hipsAt[k];
    travel.setAll(k * 3, [p.x, p.y + lift[k], p.z]);
    var q = hipsTurn[k];
    if (k > 0) {
      final o = turn.sublist(k * 4 - 4, k * 4);
      if (q.x * o[0] + q.y * o[1] + q.z * o[2] + q.w * o[3] < 0) {
        q = Quaternion(-q.x, -q.y, -q.z, -q.w);
      }
    }
    turn.setAll(k * 4, [q.x, q.y, q.z, q.w]);
  }
  return AnimationClip(
    clip.name,
    [
      for (final c in clip.channels)
        if (c.target != hips ||
            c.path != AnimPath.translation &&
                (!tipped || c.path != AnimPath.rotation))
          c,
      Channel(hips, AnimPath.translation, times, travel),
      if (tipped) Channel(hips, AnimPath.rotation, times, turn),
    ],
    duration: d,
    loop: clip.loop,
  );
}
