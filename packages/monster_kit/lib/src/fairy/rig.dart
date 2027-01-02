/// The fairy's skeleton: the characters' own (hips here called `body`,
/// as every monster's root is), with two joints a wing, feelers and a
/// tail; and how a pose turns it.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show Proportions;
import 'package:character_kit/realistic.dart' show realisticBindTurn;
import 'package:engine3d/engine3d.dart';

import '../design.dart';
import 'figure.dart';
import 'paint.dart' show fairySkirtOf;
import 'parts.dart';
import 'shape.dart';

/// What a fairy is made to: her choices, and her figure.
class FairySpec {
  FairySpec(this.design, {this.bodyTriangles = 1560}) {
    final t = fairyType;
    String part(String id) => t.slot(id)!.valueIn(design);
    double size(String id) => t.slider(id)!.valueIn(design);
    face = part('face');
    eyes = part('eyes');
    ears = part('ears');
    hair = part('hair');
    crown = part('crown');
    wings = part('wings');
    torn = part('wingWear') == 'torn';
    sheer = part('wingSkin') == 'sheer';
    clothTorn = part('clothWear') == 'torn';
    neck = part('neck');
    belt = part('belt');
    skin = part('skin');
    finish = part('finish');
    clothes = part('clothes');
    final own = part('skirt');
    skirt = own == 'match' ? fairySkirtOf[clothes]! : own;
    hands = part('hands');
    legs = part('legs');
    tail = part('tail');
    crownSize = size('crown');
    wingSize = size('wings');
    height = size('size');
    colors = {for (final c in t.channels) c.id: c.valueIn(design)};
    figure = FairyFigure.build(
      head: switch (face) {
        'sharp' || 'beast' || 'mantis' => 6,
        'hollow' || 'skull' => 3,
        'crone' || 'hag' => 13,

        _ => 14,
      },
      // (Her own hair pieces are all cut from the one bob.)
      hair: hasHair ? 'low_hair_block_bob' : 'low_hair_shaved',
      triangles: bodyTriangles,
      hand: hands == 'soft' ? 'relaxed' : 'spread',
      proportions: Proportions(
        head: size('head'),
        legs: size('legs'),
        build: size('build'),
      ),
    );
    k = height / figure.spec.height;
    shape = FairyShape(this);
  }

  final MonsterDesign design;

  /// How many triangles her own figure is thinned to.
  final int bodyTriangles;
  late final String face, eyes, ears, hair, crown, wings;
  late final String skin, clothes, hands, legs, tail;

  /// What she is painted as over her own look ('none': her own).
  late final String finish;

  /// Her skirt: the one chosen, or the one her top brings.
  late final String skirt;

  /// What is round her neck and shoulders, and on her belt.
  late final String neck, belt;

  /// Her wings and her clothes torn; her wings see-through.
  late final bool torn, clothTorn, sheer;
  late final double crownSize, wingSize, height;
  late final Map<String, int> colors;
  late final FairyFigure figure;

  /// Her figure and joints as her face, arms and legs reshape them.
  late final FairyShape shape;

  /// Metres of hers for one of the full-sized figure's.
  late final double k;

  /// Tails that swing through every move, and what of her is furred.
  bool get swayTail => const {'fox', 'newt', 'plume'}.contains(tail);
  bool get furred =>
      hands == 'fur' ||
      face == 'beast' ||
      const {'faun', 'bird'}.contains(legs);
  bool get hasHair => const {'bob', 'long', 'ragged'}.contains(hair);

  /// How far out her arms hang more (radians), clear of a wide skirt.
  double get armRoom => switch (skirt) {
    'web' => 0.27,
    'cap' || 'bell' => 0.15,
    'plumes' || 'patch' || 'plates' => 0.08,
    _ => 0,
  };

  /// How high her feet are over the ground as she hovers.
  double get flyHeight => height * 0.55;
}

/// One arm: [out] from her side (0 hanging, half a turn straight up),
/// [fwd] swung forward, [twist] about itself (its elbow then bends
/// inward), [elbow] and [wrist] bent the same way; [palm] turns her
/// forearm (a quarter turn: palm down, held forward) and [open] bends her
/// hand back from the palm. Radians.
class FairyArm {
  const FairyArm({
    this.out = 0.35,
    this.fwd = 0,
    this.twist = 0,
    this.elbow = 0.3,
    this.wrist = 0,
    this.palm = 0,
    this.open = 0,
  });
  final double out, fwd, twist, elbow, wrist, palm, open;
  FairyArm to(FairyArm b, double t) => FairyArm(
    out: out + (b.out - out) * t,
    fwd: fwd + (b.fwd - fwd) * t,
    twist: twist + (b.twist - twist) * t,
    elbow: elbow + (b.elbow - elbow) * t,
    wrist: wrist + (b.wrist - wrist) * t,
    palm: palm + (b.palm - palm) * t,
    open: open + (b.open - open) * t,
  );
}

/// One leg: [lift] forward (back below 0), [spread] outward, [knee] bent
/// and [toe] pointed.
class FairyLeg {
  const FairyLeg({this.lift = 0, this.spread = 0, this.knee = 0, this.toe = 0});
  final double lift, spread, knee, toe;
  FairyLeg to(FairyLeg b, double t) => FairyLeg(
    lift: lift + (b.lift - lift) * t,
    spread: spread + (b.spread - spread) * t,
    knee: knee + (b.knee - knee) * t,
    toe: toe + (b.toe - toe) * t,
  );
}

/// The wings (both sides alike): [back] swept behind her (0 spread), the
/// lower pair a beat behind by [lag] of it, [lift] raised, [bend] at the
/// tips.
class FairyWings {
  const FairyWings({
    this.back = 0.3,
    this.lag = 0,
    this.lift = 0,
    this.bend = 0,
  });
  final double back, lag, lift, bend;
  FairyWings to(FairyWings b, double t) => FairyWings(
    back: back + (b.back - back) * t,
    lag: lag + (b.lag - lag) * t,
    lift: lift + (b.lift - lift) * t,
    bend: bend + (b.bend - bend) * t,
  );
}

/// How she is at one moment. [at]: her body's place from where it is at
/// rest; [pitch] tips her forward.
class FairyPose {
  FairyPose({
    Vector3? at,
    this.yaw = 0,
    this.pitch = 0,
    this.roll = 0,
    this.waist = 0,
    this.chest = 0,
    this.chestYaw = 0,
    this.headPitch = 0,
    this.headYaw = 0,
    this.headRoll = 0,
    this.left = const FairyArm(),
    this.right = const FairyArm(),
    this.legL = const FairyLeg(),
    this.legR = const FairyLeg(),
    this.wings = const FairyWings(),
    this.feelers = 0,
    this.tailCurl = 0,
    this.tailSway = 0,
    this.tailWave = const [0, 0, 0],
  }) : at = at ?? Vector3.zero();
  Vector3 at;
  double yaw, pitch, roll, waist, chest, chestYaw;
  double headPitch, headYaw, headRoll;
  FairyArm left, right;
  FairyLeg legL, legR;
  FairyWings wings;
  double feelers, tailCurl, tailSway;

  /// A wave down her tail, over its sway: each joint's turn more.
  List<double> tailWave;

  /// The way from this to [b], [t] of it.
  FairyPose to(FairyPose b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    return FairyPose(
      at: at + (b.at - at) * t,
      yaw: l(yaw, b.yaw),
      pitch: l(pitch, b.pitch),
      roll: l(roll, b.roll),
      waist: l(waist, b.waist),
      chest: l(chest, b.chest),
      chestYaw: l(chestYaw, b.chestYaw),
      headPitch: l(headPitch, b.headPitch),
      headYaw: l(headYaw, b.headYaw),
      headRoll: l(headRoll, b.headRoll),
      left: left.to(b.left, t),
      right: right.to(b.right, t),
      legL: legL.to(b.legL, t),
      legR: legR.to(b.legR, t),
      wings: wings.to(b.wings, t),
      feelers: l(feelers, b.feelers),
      tailCurl: l(tailCurl, b.tailCurl),
      tailSway: l(tailSway, b.tailSway),
    );
  }
}

final _x = Vector3(1, 0, 0), _y = Vector3(0, 1, 0), _z = Vector3(0, 0, 1);

Quaternion _turn(Vector3 axis, double a) => Quaternion.axisAngle(axis, a);

/// [q] as it is on the other side.
Quaternion _other(Quaternion q) => Quaternion(q.x, -q.y, -q.z, q.w);

/// The joints, named and placed (metres, standing on the ground).
class FairyRig {
  FairyRig(this.spec) {
    final b = spec.shape.bind;
    void add(String j, String? up, Vector3 at) {
      joints.add(j);
      parent[j] = up;
      bind[j] = at * spec.k;
    }

    Vector3 of(String j) => b[j]!;
    add('body', null, of('hips'));
    add('spine', 'body', of('spine'));
    add('chest', 'spine', of('chest'));
    add('neck', 'chest', of('neck'));
    add('head', 'neck', of('head'));
    for (final s in const ['L', 'R']) {
      add('upperArm$s', 'chest', of('upperArm$s'));
      add('lowerArm$s', 'upperArm$s', of('lowerArm$s'));
      add('hand$s', 'lowerArm$s', of('hand$s'));
    }
    for (final s in const ['L', 'R']) {
      add('upperLeg$s', 'body', of('upperLeg$s'));
      add('lowerLeg$s', 'upperLeg$s', of('lowerLeg$s'));
      add('foot$s', 'lowerLeg$s', of('foot$s'));
    }
    final chest = of('chest');
    for (final (w, up) in const [('wing', 0.045), ('hindWing', -0.035)]) {
      final z = spec.figure.backAt(chest.y + up) + 0.012;
      for (final (s, side) in const [('L', 1.0), ('R', -1.0)]) {
        final root = Vector3(side * 0.018, chest.y + up, z);
        add('$w$s', 'chest', root);
        final out = wingAlong * (0.5 * spec.wingSize);
        add('${w}Tip$s', '$w$s', root + Vector3(side * out.x, out.y, out.z));
      }
    }
    final head = of('head'), top = spec.figure.top;
    for (final (s, side) in const [('L', 1.0), ('R', -1.0)]) {
      add('feeler$s', 'head', Vector3(side * 0.03, top - 0.035, head.z + 0.05));
    }
    final hip = of('hips');
    final seat = Vector3(0, hip.y - 0.005, spec.figure.backAt(hip.y) + 0.015);
    add('tail1', 'body', seat);
    add('tail2', 'tail1', seat + Vector3(0, -0.12, -0.14));
    add('tail3', 'tail2', seat + Vector3(0, -0.3, -0.2));
  }

  final FairySpec spec;
  final joints = <String>[];
  final parent = <String, String?>{};
  final bind = <String, Vector3>{};

  /// The way a left wing lies out from her at rest: a little behind her.
  static final wingAlong = Vector3(math.cos(0.38), 0, -math.sin(0.38));

  static final _armDir = Vector3(
    math.sin(realisticBindTurn),
    -math.cos(realisticBindTurn),
    0,
  );
  static final _armBend = Vector3(
    math.cos(realisticBindTurn),
    math.sin(realisticBindTurn),
    0,
  );

  Map<String, Quaternion> _arm(FairyArm a) => {
    'upperArm':
        _turn(_x, -a.fwd) *
        _turn(_z, a.out - realisticBindTurn) *
        _turn(_armDir, a.twist),
    'lowerArm': _turn(_armBend, -a.elbow) * _turn(_armDir, a.palm),
    'hand': _turn(_armBend, -a.wrist) * _turn(_z, a.open),
  };

  Map<String, Quaternion> _leg(FairyLeg l) => {
    'upperLeg': _turn(_z, l.spread) * _turn(_x, -l.lift),
    'lowerLeg': _turn(_x, l.knee),
    'foot': _turn(_x, l.toe * (spec.shape.legShape?.swing ?? 1)),
  };

  Map<String, Quaternion> _wings(FairyWings w) => {
    'wing': _turn(_y, w.back) * _turn(_z, w.lift),
    'wingTip': _turn(_y, w.bend),
    'hindWing': _turn(_y, w.back - w.lag) * _turn(_z, w.lift * 0.7),
    'hindWingTip': _turn(_y, w.bend * 0.8),
  };

  /// Her body's place, and every joint's turn against its parent.
  (Vector3, Map<String, Quaternion>) local(FairyPose p) {
    final out = <String, Quaternion>{
      'body': _turn(_y, p.yaw) * _turn(_x, p.pitch) * _turn(_z, p.roll),
      'spine': _turn(_x, p.waist),
      'chest': _turn(_y, p.chestYaw) * _turn(_x, p.chest),
      'neck': _turn(_y, p.headYaw * 0.4) * _turn(_x, p.headPitch * 0.4),
      'head':
          _turn(_y, p.headYaw * 0.6) *
          _turn(_x, p.headPitch * 0.6) *
          _turn(_z, p.headRoll),
      'feelerL': _turn(_x, p.feelers) * _turn(_z, -p.feelers * 0.4),
      'tail1': _turn(_y, p.tailSway + p.tailWave[0]) * _turn(_x, p.tailCurl),
      'tail2':
          _turn(_y, p.tailSway * 0.8 + p.tailWave[1]) *
          _turn(_x, p.tailCurl * 0.8),
      'tail3':
          _turn(_y, p.tailSway * 0.8 + p.tailWave[2]) *
          _turn(_x, p.tailCurl * 0.8),
    };
    out['feelerR'] = _other(out['feelerL']!);
    final w = _wings(p.wings);
    for (final (s, a, l) in [('L', p.left, p.legL), ('R', p.right, p.legR)]) {
      for (final e in {..._arm(a), ..._leg(l), ...w}.entries) {
        out['${e.key}$s'] = s == 'L' ? e.value : _other(e.value);
      }
    }
    return (bind['body']! + p.at * spec.height, out);
  }

  /// Every joint's world matrix in [p].
  Map<String, Matrix4> world(FairyPose p) {
    final (at, turns) = local(p);
    final out = <String, Matrix4>{};
    for (final j in joints) {
      final up = parent[j];
      final m = Matrix4.compose(
        up == null ? at : bind[j]! - bind[up]!,
        turns[j] ?? Quaternion.identity(),
        Vector3.all(1),
      );
      out[j] = up == null ? m : out[up]! * m;
    }
    return out;
  }
}
