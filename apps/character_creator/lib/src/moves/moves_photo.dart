// Model poses: standing, leaning and sitting poses to show a character
// in (and to test a body on), each held with a little life in it (the
// breath, a small shift of the weight), looping, as the moods' poses are
// (moves_emotion.dart: the same score, the same hands laid on the
// figure's own surface by hand_place.dart, the same feet kept on the
// floor). The one-sided ones have a mirrored twin (`<id>Mirror`).
//
// A pose is written facing the way the body does and then turned
// ([_st]'s yaw) to how it is shown from the front: three-quarters away
// with the head turned back, side on, and so on.
part of 'moves_emotion.dart';

const _pHipX = 0.076, _pHipDrop = 0.04, _pHipsY = 0.865;
const _pAnkleY = 0.105, _pTip = 0.22, _pHeel = 0.07;
const _pReach = 0.365 + 0.355 - 0.0025;
const _pRad = math.pi / 180;

/// One foot of a pose, from where it stands, in the body's own
/// directions: [x] to its left, [z] forward, [y] up (off the floor if
/// more than 0), the toes turned [out], pitched [p] (toes down), the
/// knee turned [k] out.
class _F {
  const _F({
    this.x = 0,
    this.z = 0,
    this.y = 0,
    this.out = 0,
    this.p = 0,
    this.k = 0,
  });
  final double x, z, y, out, p, k;
}

/// A pose's pelvis and feet as moves_body.dart's tracks: the body turned
/// [yaw] to its left, the pelvis moved ([px] to its left, [pz] forward,
/// [py] down from as high as the legs let it stand), pitched [pp] and
/// rolled [pr], the feet [l] and [r]. The pelvis is set as low as it
/// takes for both legs to reach their feet.
Map<String, double> _st({
  double yaw = 0,
  double px = 0,
  double pz = 0,
  double py = 0,
  double pp = 0,
  double pr = 0,
  _F l = const _F(),
  _F r = const _F(),
  bool seated = false,
}) {
  final c = math.cos(yaw * _pRad), s = math.sin(yaw * _pRad);
  (double, double) turn(double x, double z) => (x * c + z * s, -x * s + z * c);
  final out = <String, double>{};
  final ankles = <Vector3>[];
  for (final (n, side, f) in [('l', 1.0, l), ('r', -1.0, r)]) {
    final (wx, wz) = turn(side * _pHipX + f.x, f.z);
    // (as moves_body.dart: the track's yaw turns the left foot to the
    // left and the right foot to the right)
    final track = side * yaw + f.out;
    // A pitched foot rolls over its toe tip or its heel there; one in
    // the air is put where it is asked for.
    final a = f.p * _pRad;
    final (up, along) = f.p >= 0
        ? (
            _pAnkleY * math.cos(a) + _pTip * math.sin(a) - _pAnkleY,
            _pAnkleY * math.sin(a) - _pTip * math.cos(a) + _pTip,
          )
        : (
            _pAnkleY * math.cos(a) - _pHeel * math.sin(a) - _pAnkleY,
            _pAnkleY * math.sin(a) + _pHeel * math.cos(a) - _pHeel,
          );
    final w = side * track * _pRad;
    // ([_F.x] and [_F.z] say where the ankle is, rolled or not)
    final air = f.y > 0;
    out['${n}x'] = wx - side * _pHipX - along * math.sin(w);
    out['${n}z'] = wz - along * math.cos(w);
    out['${n}y'] = f.y - (air ? up : 0);
    out['${n}p'] = f.p;
    out['${n}yaw'] = track;
    out['${n}k'] = f.k - side * yaw;
    ankles.add(Vector3(wx, _pAnkleY + f.y + (air ? 0 : up), wz));
  }
  final (hx, hz) = turn(px, pz);
  final pelvis = Matrix4.rotationY(yaw * _pRad)
    ..rotateX(pp * _pRad)
    ..rotateZ(pr * _pRad);
  // As high as both legs reach from.
  var drop = 0.0;
  if (!seated) {
    bool reach(double d) {
      for (final (i, side) in [1.0, -1.0].indexed) {
        final hip =
            Vector3(hx, _pHipsY - d, hz) +
            pelvis.transformed3(Vector3(side * _pHipX, -_pHipDrop, 0));
        if ((ankles[i] - hip).length > _pReach) return false;
      }
      return true;
    }

    while (drop < 0.5 && !reach(drop)) {
      drop += 0.002;
    }
  }
  out['px'] = hx;
  out['pz'] = hz;
  out['py'] = -drop - py;
  out['pp'] = pp;
  out['pyaw'] = yaw;
  out['pr'] = pr;
  return out;
}

/// A sway of the body turned [yaw]: [x] to its left, [z] forward.
Map<String, double> _swayOf(double yaw, {double x = 0, double z = 0}) {
  final c = math.cos(yaw * _pRad), s = math.sin(yaw * _pRad);
  return {'px': x * c + z * s, 'pz': -x * s + z * c};
}

const _hipArms = <String, (double, double, double)>{
  'upperArmL': (10, 0, 40),
  'upperArmR': (10, 0, -40),
  'lowerArmL': (-80, 0, 0),
  'lowerArmR': (-80, 0, 0),
};

/// A model pose: [e] (its id in `pose`), whether it has a mirrored twin,
/// the wall it leans on ('L' or 'R'), the feet that stand on the floor
/// while it sits there.
class _P {
  const _P(this.e, {this.twin = true, this.wall, this.seat, this.mood});
  final _E e;
  final bool twin;
  final String? wall, seat;
  final Mood? mood;
}

final _poses = <_P>[
  // 1
  _P(
    _E(
      null,
      'Pose: hands on hips, turned away, looking back (held, loop)',
      4.4,
      pose: 'poseHipsBack',
      p: _st(
        yaw: 140,
        px: -0.045,
        pz: -0.012,
        pr: -5,
        l: const _F(z: 0.12, x: -0.02, p: 9, out: 8),
        r: const _F(z: -0.03, out: 14),
        py: 0.006,
      ),
      j: {
        ..._hipArms,
        'spine': (-2, -8, 4),
        'chest': (-5, -12, 2),
        'neck': (0, -28, 0),
        'head': (2, -50, -5),
      },
      pw: _swayOf(140, x: 0.008),
      jw: {'head': (0, 3, 2), 'chest': (0, 2, 0)},
      touch: const [EmotionTouch('L', Spot.hip), EmotionTouch('R', Spot.hip)],
      hands: _Hands.touch,
    ),
  ),
  // 2
  _P(
    _E(
      null,
      'Pose: hands on hips, a hip out, legs crossed (held, loop)',
      4.4,
      pose: 'poseHipsCross',
      p: _st(
        px: 0.05,
        pz: 0.045,
        pr: 7,
        l: const _F(out: 6),
        r: const _F(x: 0.18, z: 0.07, p: 24, out: -6, k: -4),
        py: 0.001,
      ),
      j: {
        ..._hipArms,
        'spine': (0, 0, -7),
        'chest': (-4, 0, -4),
        'neck': (0, 0, 2),
        'head': (-3, 0, 5),
      },
      pw: _swayOf(0, x: 0.007),
      jw: {'head': (0, 4, 0), 'chest': (0, 0, 1.5)},
      touch: const [EmotionTouch('L', Spot.hip), EmotionTouch('R', Spot.hip)],
      hands: _Hands.touch,
    ),
  ),
  // 3
  _P(
    _E(
      null,
      'Pose: lookout, a knee raised, a hand shading the eyes (held, loop)',
      4.0,
      pose: 'poseLookout',
      p: _st(
        yaw: 78,
        px: 0.062,
        pz: -0.015,
        pr: -5,
        l: const _F(out: 8),
        r: const _F(z: 0.34, y: 0.38, p: 38, x: 0.01),
        py: 0.001,
      ),
      j: {
        'spine': (-2, 0, 4),
        'chest': (-4, 0, 2),
        'neck': (-2, 0, 0),
        'head': (-6, 0, 0),
        'upperArmL': (-70, 0, 40),
        'lowerArmL': (-110, 0, 0),
        'upperArmR': (10, 0, -40),
        'lowerArmR': (-80, 0, 0),
      },
      pw: _swayOf(78, x: 0.004),
      jw: {'head': (0, 6, 0), 'neck': (0, 3, 0)},
      touch: const [EmotionTouch('L', Spot.brow), EmotionTouch('R', Spot.hip)],
      hands: _Hands.touch,
      breath: 0.8,
    ),
  ),
  // 4
  _P(
    _E(
      null,
      'Pose: sitting on the floor leaning back on the hands, a leg kicked '
      'up (held, loop)',
      4.0,
      pose: 'poseSitBack',
      p: _st(
        yaw: -32,
        py: 0.745,
        pp: -30,
        seated: true,
        l: const _F(x: 0.04, z: 0.4, out: 4),
        r: const _F(x: -0.1, z: 0.4, y: 0.565, p: -95),
      ),
      j: {
        'spine': (-8, 0, 0),
        'chest': (-6, 0, 0),
        'neck': (14, 0, 0),
        'head': (16, 8, 0),
        'upperArmL': (40, 0, 14),
        'upperArmR': (40, 0, -14),
        'lowerArmL': (0, 0, 0),
        'lowerArmR': (0, 0, 0),
      },
      ps: {'ry': 0.02},
      jw: {'head': (0, 4, 2)},
      breath: 0.8,
    ),
    seat: 'L',
  ),
  // 5
  _P(
    _E(
      null,
      'Pose: a shoulder on a wall, ankles crossed, hand to the forehead '
      '(held, loop)',
      4.8,
      pose: 'poseWallLean',
      p: _st(
        px: 0.115,
        pz: 0.035,
        pr: -11,
        l: const _F(out: 4),
        r: const _F(x: 0.19, z: 0.06, p: 32, out: 4),
        py: 0.001,
      ),
      j: {
        'spine': (0, 0, -3),
        'chest': (0, 0, -2),
        'neck': (0, 0, 4),
        'head': (-4, -6, 6),
        'upperArmL': (-60, 0, 70),
        'lowerArmL': (-120, 0, 0),
        'upperArmR': (2, 0, -4),
        'lowerArmR': (-10, 0, 0),
      },
      jw: {'head': (1.5, 3, 0)},
      touch: const [
        // (the elbow forward and up, along the wall, not into it)
        EmotionTouch('L', Spot.forehead, backOf: true, pole: (0.2, 0.5, 1)),
      ],
      breath: 0.9,
    ),
    wall: 'L',
  ),
  // 6: ten standing fashion poses
  _P(
    _E(
      null,
      'Pose: looking back over the shoulder, arms down (held, loop)',
      4.4,
      pose: 'poseOverShoulder',
      p: _st(
        yaw: 142,
        px: -0.03,
        pr: -3,
        l: const _F(z: 0.05, p: 8, out: 6),
        r: const _F(out: 10),
        py: 0.001,
      ),
      j: {
        'spine': (-2, -10, 0),
        'chest': (-4, -18, 0),
        'neck': (2, -26, 0),
        'head': (6, -44, -6),
        'upperArmL': (2, 0, 7),
        'upperArmR': (-4, 0, -7),
      },
      pw: _swayOf(142, x: 0.007),
      jw: {'head': (0, 3, 0)},
    ),
  ),
  _P(
    _E(
      null,
      'Pose: a hand in the hair (held, loop)',
      4.2,
      pose: 'poseHandInHair',
      p: _st(
        yaw: -14,
        px: 0.04,
        pz: 0.025,
        pr: 5,
        l: const _F(out: 6),
        r: const _F(x: -0.03, z: 0.06, p: 12, out: 12),
        py: 0.001,
      ),
      j: {
        'spine': (0, 4, -5),
        'chest': (-1, 6, -3),
        'neck': (0, 4, 0),
        'head': (-2, 10, -9),
        'upperArmR': (-60, 0, -100),
        'lowerArmR': (-130, 0, 0),
        'upperArmL': (2, 0, 8),
      },
      pw: _swayOf(-14, x: 0.007),
      jw: {'head': (0, 0, 3)},
      touch: const [
        EmotionTouch(
          'R',
          Spot.temple,
          lift: 0.03,
          rub: 0.012,
          pole: (1, 0.45, 0.2),
        ),
      ],
    ),
  ),
  _P(
    _E(
      null,
      'Pose: hands behind the head, elbows out (held, loop)',
      4.4,
      pose: 'poseHandsBehindHead',
      p: _st(
        px: -0.035,
        pz: 0.02,
        pr: -5,
        l: const _F(x: 0.03, z: 0.04, p: 10, out: 10),
        r: const _F(out: 8),
        py: 0.001,
      ),
      j: {
        'spine': (-1, 0, 5),
        'chest': (-4, 0, 3),
        'neck': (0, 0, 0),
        'head': (-3, 0, -3),
        'upperArmL': (-40, 0, 120),
        'upperArmR': (-40, 0, -120),
        'lowerArmL': (-130, 0, 0),
        'lowerArmR': (-130, 0, 0),
      },
      pw: _swayOf(0, x: 0.008),
      jw: {'chest': (0, 3, 0), 'head': (0, -2, 0)},
      touch: const [
        EmotionTouch('L', Spot.backHead, pole: (1, 0.1, -0.05)),
        EmotionTouch('R', Spot.backHead, pole: (1, 0.1, -0.05)),
      ],
      hands: _Hands.touch,
    ),
    twin: false,
  ),
  _P(
    _E(
      null,
      'Pose: a hand on the hip, looking to the side (held, loop)',
      4.2,
      pose: 'poseHipLookAside',
      p: _st(
        yaw: -10,
        px: -0.04,
        pr: -6,
        l: const _F(x: 0.04, z: 0.05, p: 8, out: 14),
        r: const _F(out: 8),
        py: 0.001,
      ),
      j: {
        'spine': (0, 4, 6),
        'chest': (-4, 8, 3),
        'neck': (0, 18, 0),
        'head': (-5, 34, 0),
        'upperArmR': (10, 0, -40),
        'lowerArmR': (-80, 0, 0),
        'upperArmL': (2, 0, 8),
      },
      pw: _swayOf(-10, x: 0.007),
      jw: {'head': (0, 4, 0)},
      touch: const [EmotionTouch('R', Spot.hip)],
    ),
  ),
  _P(
    _E(
      null,
      'Pose: leaning forward, a hand on the thigh (held, loop)',
      4.2,
      pose: 'poseLeanThigh',
      p: _st(
        yaw: -18,
        pp: 20,
        pz: -0.05,
        px: 0.01,
        l: const _F(x: 0.03, z: 0.12, out: 8, k: 4),
        r: const _F(x: -0.04, z: -0.06, out: 12),
        py: 0.03,
      ),
      j: {
        'spine': (8, 0, 0),
        'chest': (2, 6, 0),
        'neck': (-10, 0, 0),
        'head': (-16, 8, 4),
        'upperArmL': (-30, 0, 10),
        'lowerArmL': (-30, 0, 0),
        'upperArmR': (8, 0, -40),
        'lowerArmR': (-80, 0, 0),
      },
      pw: _swayOf(-18, z: 0.006),
      jw: {'head': (0, 3, 0)},
      touch: const [
        EmotionTouch('L', Spot.knee, lift: 0.05),
        EmotionTouch('R', Spot.hip),
      ],
      hands: _Hands.touch,
    ),
  ),
  _P(
    _E(
      null,
      'Pose: hands together low in front (held, loop)',
      4.4,
      pose: 'poseHandsFront',
      p: _st(
        yaw: 12,
        px: 0.035,
        pr: 4,
        l: const _F(out: 6),
        r: const _F(x: 0.03, z: 0.05, p: 12, out: 4, k: -6),
        py: 0.001,
      ),
      j: {'spine': (0, -4, -4), 'chest': (-3, -6, -2), 'head': (2, -6, 8)},
      pw: _swayOf(12, x: 0.008),
      jw: {'head': (0, 0, 3), 'chest': (0, 2, 0)},
      hands: _Hands.low,
    ),
    twin: false,
  ),
  _P(
    _E(
      null,
      'Pose: an arm across, holding the other elbow (held, loop)',
      4.4,
      pose: 'poseHoldElbow',
      p: _st(
        yaw: 8,
        px: -0.035,
        pr: -5,
        l: const _F(x: 0.03, z: 0.06, p: 10, out: 10),
        r: const _F(out: 8),
        py: 0.001,
      ),
      j: {
        'spine': (0, 0, 5),
        'chest': (-2, 0, 3),
        'head': (2, -8, -6),
        'upperArmL': (-14, 0, 3),
        'lowerArmL': (-14, 0, 0),
        'upperArmR': (-20, 0, -8),
        'lowerArmR': (-90, 0, 0),
      },
      pw: _swayOf(8, x: 0.007),
      jw: {'head': (0, 0, 3)},
      touch: const [EmotionTouch('R', Spot.elbow)],
      hands: _Hands.touch,
    ),
  ),
  _P(
    _E(
      null,
      'Pose: a foot forward, a turned hip, arms relaxed (held, loop)',
      4.2,
      pose: 'poseStep',
      p: _st(
        yaw: 20,
        px: 0.03,
        pz: -0.02,
        pr: 4,
        l: const _F(z: -0.04, out: 14),
        r: const _F(x: 0.06, z: 0.2, out: -4, p: 6),
        py: 0.001,
      ),
      j: {
        'spine': (-2, -8, -4),
        'chest': (-3, -12, -2),
        'neck': (0, -4, 0),
        'head': (-3, -8, 3),
        'upperArmL': (6, 0, 8),
        'upperArmR': (-6, 0, -8),
        'lowerArmL': (-12, 0, 0),
        'lowerArmR': (-8, 0, 0),
      },
      pw: _swayOf(20, x: 0.007),
      jw: {'head': (0, 3, 0), 'upperArmL': (2, 0, 0), 'upperArmR': (-2, 0, 0)},
    ),
  ),
  _P(
    _E(
      null,
      'Pose: hands on the belt, elbows back, feet wide (held, loop)',
      4.4,
      pose: 'poseBelt',
      p: _st(
        l: const _F(x: 0.1, out: 14),
        r: const _F(x: -0.1, out: 14),
        py: 0.001,
      ),
      j: {
        'spine': (-3, 0, 0),
        'chest': (-7, 0, 0),
        'neck': (-2, 0, 0),
        'head': (-5, 0, 0),
        'upperArmL': (24, 0, 24),
        'upperArmR': (24, 0, -24),
        'lowerArmL': (-80, 0, 0),
        'lowerArmR': (-80, 0, 0),
      },
      pw: _swayOf(0, x: 0.01),
      jw: {'head': (0, 5, 0)},
      touch: const [EmotionTouch('L', Spot.belt), EmotionTouch('R', Spot.belt)],
      hands: _Hands.touch,
    ),
    twin: false,
  ),
  _P(
    _E(
      null,
      'Pose: side on, arms folded (held, loop)',
      4.4,
      pose: 'poseArmsFolded',
      p: _st(
        yaw: 78,
        px: 0.03,
        pz: -0.02,
        pr: 3,
        l: const _F(z: -0.03, out: 8),
        r: const _F(z: 0.1, p: 6, out: 6),
        py: 0.001,
      ),
      j: {
        'spine': (-2, -6, 0),
        'chest': (-3, -10, 0),
        'neck': (0, -20, 0),
        'head': (0, -34, -3),
      },
      pw: _swayOf(78, x: 0.006),
      jw: {'head': (0, 3, 0)},
      hands: _Hands.folded,
    ),
  ),
  // 7
  _P(
    _E(
      null,
      'Pose: a foot kicked up behind, hands at the hem, looking down over '
      'the shoulder (held, loop)',
      3.6,
      pose: 'poseHemKick',
      p: _st(
        yaw: -24,
        px: 0.06,
        pz: 0.01,
        pr: 4,
        l: const _F(out: 6),
        r: const _F(z: -0.27, y: 0.4, p: 112, x: 0.02),
        py: 0.001,
      ),
      j: {
        'spine': (2, 6, -4),
        'chest': (0, 10, -2),
        'neck': (8, 20, 0),
        'head': (12, 34, 6),
      },
      pw: _swayOf(-24, x: 0.004),
      jw: {'head': (0, 3, 2), 'chest': (0, 2, 0)},
      hands: _Hands.low,
      bounce: 0.004,
      bounces: 1,
    ),
    mood: Mood.contentment,
  ),
  // 8
  _P(
    _E(
      null,
      'Pose: power stance, a leg out to the side, chin up (held, loop)',
      4.4,
      pose: 'posePower',
      p: _st(
        px: -0.05,
        pr: 6,
        l: const _F(x: 0.27, out: 50, k: -30),
        r: const _F(x: -0.05, out: 16, k: 6),
      ),
      j: {
        'spine': (-2, 0, -6),
        'chest': (-6, -6, -2),
        'neck': (-4, -12, 0),
        'head': (-10, -24, 0),
        'upperArmL': (4, 0, 12),
        'upperArmR': (-2, 0, -10),
        'lowerArmL': (-10, 0, 0),
        'lowerArmR': (-14, 0, 0),
      },
      pw: _swayOf(0, x: 0.006),
      jw: {'head': (0, 3, 0)},
      breath: 1.2,
    ),
  ),
  // 9
  _P(
    _E(
      null,
      'Pose: a fore arm on the head, a thumb in the pocket, chin up '
      '(held, loop)',
      4.4,
      pose: 'poseArmOnHead',
      p: _st(
        px: 0.03,
        pr: 4,
        l: const _F(x: 0.06, out: 10),
        r: const _F(x: -0.08, out: 16),
        py: 0.001,
      ),
      j: {
        'spine': (-2, 0, -4),
        'chest': (-6, 0, -2),
        'neck': (-4, 0, 0),
        'head': (-9, -6, 3),
        'upperArmR': (-30, 0, -130),
        'lowerArmR': (-110, 0, 0),
        'upperArmL': (10, 0, 22),
        'lowerArmL': (-50, 0, 0),
      },
      pw: _swayOf(0, x: 0.007),
      jw: {'head': (0, 3, 0)},
      touch: const [
        EmotionTouch('R', Spot.crown),
        EmotionTouch('L', Spot.pocket),
      ],
      hands: _Hands.touch,
    ),
  ),
];

String _flip(String k) => k.endsWith('L')
    ? '${k.substring(0, k.length - 1)}R'
    : k.endsWith('R')
    ? '${k.substring(0, k.length - 1)}L'
    : k;

Map<String, (double, double, double)> _mirrorJ(
  Map<String, (double, double, double)> j,
) => {
  for (final e in j.entries)
    _flip(e.key): (e.value.$1, -e.value.$2, -e.value.$3),
};

Map<String, double> _mirrorP(Map<String, double> p) => {
  for (final e in p.entries)
    switch (e.key) {
      'px' || 'pyaw' || 'pr' => e.key,
      final k when k.startsWith('l') => 'r${k.substring(1)}',
      final k when k.startsWith('r') => 'l${k.substring(1)}',
      final k => k,
    }: switch (e.key) {
      'px' || 'pyaw' || 'pr' || 'lx' || 'rx' => -e.value,
      _ => e.value,
    },
};

/// [p] as seen in a mirror: left and right changed over.
_P _mirrored(_P p) {
  final e = p.e;
  return _P(
    _E(
      null,
      e.label.replaceFirst(' (held, loop)', ', mirrored (held, loop)'),
      e.d,
      pose: '${e.pose}Mirror',
      p: _mirrorP(e.p),
      ps: _mirrorP(e.ps),
      pw: _mirrorP(e.pw),
      j: _mirrorJ({..._armsDown, ...e.j}),
      js: _mirrorJ(e.js),
      jw: _mirrorJ(e.jw),
      beats: e.beats,
      breath: e.breath,
      bounce: e.bounce,
      bounces: e.bounces,
      tremble: e.tremble,
      touch: [
        for (final t in e.touch)
          EmotionTouch(
            t.side == 'L' ? 'R' : 'L',
            t.spot,
            across: t.across,
            out: t.out,
            lift: t.lift,
            rub: t.rub,
            rubs: t.rubs,
            backOf: t.backOf,
            pole: t.pole,
          ),
      ],
      hands: e.hands,
      apart: e.apart,
      palmsUp: e.palmsUp,
    ),
    twin: false,
    wall: p.wall == null ? null : (p.wall == 'L' ? 'R' : 'L'),
    seat: p.seat == null ? null : _flipSides(p.seat!),
    mood: p.mood,
  );
}

String _flipSides(String s) =>
    [for (final c in s.split('')) c == 'L' ? 'R' : 'L'].join();

/// Every model pose, each one-sided one followed by its mirrored twin.
final _allPoses = <_P>[
  for (final p in _poses) ...[p, if (p.twin) _mirrored(p)],
];

final _photo = <_E>[for (final p in _allPoses) p.e];

final _photoMoods = <String, Mood>{for (final p in _allPoses) p.e.id: ?p.mood};

/// The model poses as played, in the Moves page's order.
final photoPoses = <Move>[for (final e in _photo) _held(e)];

/// The model poses' ids (the mirrored twins too).
final photoPoseIds = [for (final e in _photo) e.id];

/// Each one-sided pose and its mirrored twin, both ways round. The game
/// set of an export holds the poses as made; the twins go in with "all
/// moves", and both name each other in the file (EXPORTS.md).
final photoTwin = <String, String>{
  for (final p in _poses)
    if (p.twin) ...{p.e.id: '${p.e.id}Mirror', '${p.e.id}Mirror': p.e.id},
};

/// The mirrored twins' ids.
final photoMirrorIds = <String>{
  for (final p in _poses)
    if (p.twin) '${p.e.id}Mirror',
};

/// The poses that lean on a wall: the side of the body the wall is on
/// ('L' or 'R'). The wall is not part of the move: an export says where
/// it stands for the character (EXPORTS.md).
final photoWall = <String, String>{for (final p in _allPoses) p.e.id: ?p.wall};

/// The standing poses: the feet that are on the floor ('L', 'R' or
/// 'LR'), flat or up on their toes. hand_place.dart stands each on the
/// floor as that figure's own leg and shoe are made.
final photoStand = <String, String>{
  for (final p in _allPoses)
    if (p.seat == null)
      p.e.id: [
        if ((p.e.p['ly'] ?? 0) < 0.05) 'L',
        if ((p.e.p['ry'] ?? 0) < 0.05) 'R',
      ].join(),
};

/// The poses that sit on the floor leaning back on the hands: the feet
/// that stand on it ('L', 'R', 'LR' or none).
final photoSeat = <String, String>{for (final p in _allPoses) p.e.id: ?p.seat};
