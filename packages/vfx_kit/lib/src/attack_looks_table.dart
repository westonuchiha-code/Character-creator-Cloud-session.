// The attack looks there are (attack_looks.dart says what a look is). Each
// is named for what it shows. Weak ones are over in about a second, the
// strongest take about two and a half.
import 'attack_looks.dart';

const _aM = AttackPlace.attackerMouth, _aB = AttackPlace.attackerBody;
const _aF = AttackPlace.attackerFeet, _aH = AttackPlace.attackerHead;
const _tB = AttackPlace.targetBody, _tF = AttackPlace.targetFeet;
const _tH = AttackPlace.targetHead, _tM = AttackPlace.targetMouth;
const _mid = AttackPlace.field;

// Colours the white effects are given.
const _fire = 0xFFFF8838, _water = 0xFF58A8FF, _spark = 0xFFFFE848;
const _leaf = 0xFF68D048, _ice = 0xFFA8ECFF, _venom = 0xFFB458E8;
const _earth = 0xFFC89858, _stone = 0xFFB4A890, _air = 0xFFE4F4FF;
const _mind = 0xFFFF78C8, _bug = 0xFFB8D838, _ghost = 0xFF8868D8;
const _old = 0xFF6878F8, _dark = 0xFF584870, _iron = 0xFFC4CCDC;
const _bone = 0xFFFFF0D8, _blood = 0xFFE84830, _gold = 0xFFFFD050;
const _mud = 0xFF8A6A48, _sick = 0xFFB8E060, _rose = 0xFFFF88A8;
const _night = 0xFF303048;

// The attacker's own clips, the best first.
const _claws = ['clawSwipe', 'legScythe', 'capSwat', 'attack'];
const _bites = ['attack'];
const _slams = ['bodySlam', 'pounce', 'attack'];
const _pounces = ['pounce', 'bodySlam', 'attack'];
const _stings = ['sting', 'legSpear', 'legJab', 'attack'];
const _jabs = ['legJab', 'legSpear', 'sting', 'attack'];
const _lashes = ['lash', 'whirl', 'capSpin', 'attack'];
const _whirls = ['whirl', 'capSpin', 'lash', 'attack'];
const _spits = ['toxicSpray', 'venomSpray', 'castMagic'];
const _calls = [
  'bark', 'meow', 'clackCall', 'drumCall', 'stampCall', 'callPack', //
  'threat', 'castMagic',
];
const _drums = ['drumCall', 'stampCall', 'clackCall', 'quake', 'castMagic'];
const _threats = ['threat', 'irritated', 'castMagic'];
const _quakes = ['quake', 'stampCall', 'bodySlam', 'attack'];
const _casts = ['castMagic'];
const _guards = ['guard'];
const _splashes = ['splash', 'castMagic'];
const _swells = ['swellUp', 'sprout', 'castMagic'];
const _spores = ['sleepSpores', 'filthShake', 'capSpin', 'castMagic'];
const _grooms = ['groom', 'happy', 'castMagic'];
const _sleeps = ['sleep', 'rest', 'lie', 'guard'];
const _whets = ['scratch', 'stretch', 'threat', 'castMagic'];
const _cowers = ['scared', 'nervous'];

/// A step on the target that is only shown if the attack lands.
AttackStep _on(
  double at,
  String fx, {
  AttackPlace place = _tB,
  double size = 1.3,
  int tint = 0xFFFFFFFF,
  double up = 0,
  double shake = 0,
  double hold = 0,
  double? lasts,
  bool eachHit = false,
  bool lands = true,
}) => AttackStep(
  at,
  fx,
  from: place,
  size: size,
  tint: tint,
  up: up,
  shake: shake,
  hold: hold,
  lasts: lasts,
  eachHit: eachHit,
  lands: lands,
);

/// A step on the attacker itself.
AttackStep _me(
  double at,
  String fx, {
  AttackPlace place = _aB,
  double size = 1.3,
  int tint = 0xFFFFFFFF,
  double up = 0,
  double shake = 0,
  double? lasts,
}) => AttackStep(
  at,
  fx,
  from: place,
  size: size,
  tint: tint,
  up: up,
  shake: shake,
  lasts: lasts,
);

/// A loop that flies from the attacker to the target in [travel] seconds.
AttackStep _fly(
  double at,
  String fx,
  double travel, {
  AttackPlace from = _aM,
  AttackPlace to = _tB,
  double size = 1.1,
  int tint = 0xFFFFFFFF,
  double arc = 0,
  (double, double) along = (0.04, 1),
  bool eachHit = false,
}) => AttackStep(
  at,
  fx,
  from: from,
  to: to,
  along: along,
  travel: travel,
  arc: arc,
  size: size,
  tint: tint,
  eachHit: eachHit,
);

/// A jet, beam or breath from the attacker that reaches the target.
AttackStep _jet(
  double at,
  String fx, {
  AttackPlace from = _aM,
  AttackPlace to = _tB,
  double size = 1.3,
  int tint = 0xFFFFFFFF,
  double shake = 0,
}) => AttackStep(
  at,
  fx,
  from: from,
  to: to,
  along: const (0, 0),
  size: size,
  sizeOf: AttackSize.gap,
  tint: tint,
  shake: shake,
);

/// A mark left flat on the ground.
AttackStep _mark(
  double at,
  String fx, {
  AttackPlace place = _tF,
  double size = 1.5,
  int tint = 0xFFFFFFFF,
  double hold = 0,
  bool lands = true,
}) => AttackStep(
  at,
  fx,
  from: place,
  size: size,
  tint: tint,
  flat: true,
  hold: hold,
  lands: lands,
);

/// Something that covers the whole field.
AttackStep _over(
  double at,
  String fx, {
  double size = 1.5,
  double up = 0,
  int tint = 0xFFFFFFFF,
  double? lasts,
  double shake = 0,
}) => AttackStep(
  at,
  fx,
  from: _mid,
  size: size,
  sizeOf: AttackSize.gap,
  up: up,
  tint: tint,
  lasts: lasts,
  shake: shake,
);

/// It goes up to the other and does it there. [p] 0 (weak) to 1 (the
/// strongest); [wait]: what it does first, where it stands. [steps] are
/// given the moment it lands.
AttackLook _touch(
  String name,
  String about,
  List<String> clips,
  double p,
  List<AttackStep> Function(double t) steps, {
  AttackGo go = AttackGo.run,
  double wait = 0,
  double gap = 0,
  double stay = 0,
  List<(double, double)> Function(double t)? lift,
  (double, double)? Function(double t)? gone,
}) {
  final arrive = wait + 0.28 + 0.1 * p;
  final t = arrive + 0.24;
  final leave = t + 0.2 + 0.45 * p + stay;
  return AttackLook(
    name,
    about,
    seconds: _r(leave + 0.28),
    clips: clips,
    actAt: _r(t),
    hitGap: gap,
    move: AttackMove(go, wait, _r(arrive), _r(leave), _r(leave + 0.28)),
    lift: lift?.call(_r(t)) ?? const [],
    gone: gone?.call(_r(t)),
    steps: steps(_r(t)),
  );
}

/// It sends something across from where it stands. [steps] are given the
/// moment it lets go and the moment it lands, [fly] seconds later.
AttackLook _send(
  String name,
  String about,
  List<String> clips,
  double p,
  double fly,
  List<AttackStep> Function(double c, double t) steps, {
  double wait = 0,
  double gap = 0,
  AttackView view = AttackView.side,
}) {
  final c = wait + 0.3 + 0.08 * p;
  final t = c + fly;
  return AttackLook(
    name,
    about,
    seconds: _r(t + 0.42 + 0.6 * p),
    clips: clips,
    actAt: _r(c),
    strikeAt: _r(t),
    hitGap: gap,
    view: view,
    steps: steps(_r(c), _r(t)),
  );
}

/// It does something where it stands, to itself, the other or the field.
AttackLook _stand(
  String name,
  String about,
  List<String> clips,
  double seconds,
  List<AttackStep> steps, {
  double act = 0.3,
  double? strike,
  AttackView view = AttackView.attacker,
  List<String> targetClips = const [],
  List<(double, double)> lift = const [],
  (double, double)? gone,
  bool staysGone = false,
  AttackMove? move,
}) => AttackLook(
  name,
  about,
  seconds: seconds,
  clips: clips,
  actAt: act,
  strikeAt: strike,
  view: view,
  move: move,
  targetClips: targetClips,
  lift: lift,
  gone: gone,
  staysGone: staysGone,
  steps: steps,
);

double _r(double v) => (v * 100).round() / 100;

/// Every look, by name.
final attackLooks = <AttackLook>[
  // ---- Claws, teeth and weight ----
  _touch(
    'claw_rake',
    'Runs up and rakes three claws down it.',
    _claws,
    0,
    (t) => [_on(t, 'claw_light_white', tint: _bone, shake: 0.3)],
  ),
  _touch(
    'pincer_nip',
    'Runs up; a pincer snaps shut on it.',
    _claws,
    0,
    (t) => [_on(t, 'pincer_snap', size: 1.1, tint: _bone, shake: 0.3)],
  ),
  _touch(
    'body_thump',
    'Throws its weight at it: a blunt burst and dust.',
    ['attack'],
    0,
    (t) => [
      _on(t, 'blunt_heavy_white', size: 1.1, tint: _bone, shake: 0.4),
      _on(t + 0.05, 'landing_dust', place: _tF, size: 1.2),
    ],
  ),
  _touch(
    'pounce_drop',
    'Leaps high and comes down on it in dust.',
    _pounces,
    0.35,
    (t) => [
      _on(t, 'blunt_heavy_white', tint: _bone, shake: 0.5),
      _on(t, 'dive_dust', place: _tF, size: 1.8),
    ],
    go: AttackGo.leap,
  ),
  _touch(
    'vise_hold',
    'Pincers shut on it and stay shut; it is squeezed.',
    _claws,
    0.35,
    (t) => [
      _on(t, 'pincer_snap', size: 1.5, tint: _bone, shake: 0.3, hold: 0.35),
      _on(t + 0.3, 'critical_flash', size: 1.2, shake: 0.4),
    ],
    stay: 0.3,
  ),
  _touch(
    'quick_dash',
    'Is there before you look: a streak and a spark.',
    _claws,
    0,
    (t) => [
      AttackStep(0.0, 'speed_lines_side', from: _aF, size: 1.6, lasts: 0.3),
      _on(t, 'hit_spark', size: 1.2, shake: 0.3),
    ],
    go: AttackGo.dash,
  ),
  _touch(
    'rake_flurry',
    'Rake after rake, a claw mark for each.',
    _claws,
    0.1,
    (t) => [
      _on(
        t,
        'claw_light_white',
        size: 1.0,
        tint: _bone,
        shake: 0.25,
        eachHit: true,
      ),
      _on(t + 0.08, 'hit_spark', size: 0.7, up: 0.15, eachHit: true),
    ],
    gap: 0.3,
  ),
  _touch(
    'head_ram',
    'Head first into it: a burst, and stars.',
    ['attack'],
    0.45,
    (t) => [
      _on(t, 'blunt_heavy_white', size: 1.2, tint: _bone, shake: 0.5),
      _on(t + 0.1, 'stun_stars', place: _tH, size: 0.9, lasts: 0.6),
    ],
    go: AttackGo.dash,
  ),
  _touch(
    'body_flop',
    'Leaps, lands flat on it; the ground cracks.',
    _slams,
    0.6,
    (t) => [
      _on(t, 'blunt_heavy_white', size: 1.5, tint: _bone, shake: 0.7),
      _on(t, 'dive_dust', place: _tF, size: 2.2),
      _mark(t, 'crack_ground', size: 1.8, tint: _night),
    ],
    go: AttackGo.leap,
    stay: 0.25,
  ),
  _touch(
    'wild_charge',
    'Does not brake: lines of speed, a great burst, and it reels too.',
    _slams,
    0.9,
    (t) => [
      AttackStep(0.25, 'speed_lines_side', from: _aF, size: 2.2, lasts: 0.45),
      _me(0.0, 'landing_dust', place: _aF, size: 1.4),
      _on(t, 'blunt_heavy_white', size: 1.8, tint: _bone, shake: 0.9),
      _on(t + 0.05, 'critical_flash', size: 1.6),
      _on(t, 'dive_dust', place: _tF, size: 2.4),
      _me(t + 0.2, 'stun_stars', place: _aH, size: 0.9, lasts: 0.5),
    ],
    go: AttackGo.dash,
    wait: 0.3,
  ),
  _touch(
    'soft_spot_slash',
    'One long cut across it, and a flash where it is soft.',
    _claws,
    0.45,
    (t) => [
      _on(t, 'claw_heavy_white', size: 1.5, tint: _bone, shake: 0.4),
      _on(t + 0.1, 'critical_flash', size: 1.0, up: 0.1),
    ],
  ),
  _touch(
    'fond_nuzzle',
    'Runs up glowing and butts it, warm light round both.',
    ['attack'],
    0.4,
    (t) => [
      _me(0.0, 'vape_heal', size: 1.1, tint: _rose),
      _on(t, 'blunt_heavy_white', size: 1.2, tint: _rose, shake: 0.4),
      _on(t + 0.05, 'kiss_mark', place: _tH, size: 0.7, tint: _rose),
    ],
    wait: 0.2,
  ),
  _touch(
    'pulled_swipe',
    'A claw drawn back at the last moment: a light scratch.',
    _claws,
    0.1,
    (t) => [
      _on(t, 'claw_light_white', size: 0.8, tint: _air, shake: 0.15),
      _on(t + 0.1, 'miss_whiff', size: 1.0),
    ],
  ),
  _touch(
    'fang_halve',
    'Great jaws shut on it from above and below.',
    _bites,
    0.55,
    (t) => [
      _on(t, 'bite_heavy_white', size: 1.7, tint: _bone, shake: 0.6),
      _on(t + 0.12, 'spit_splat_white', size: 1.0, tint: _blood),
    ],
  ),
  _touch(
    'all_at_once',
    'Gathers everything, bursts on it, and sags.',
    _slams,
    1,
    (t) => [
      _me(0.0, 'gather_in', size: 1.6, tint: _gold),
      _me(0.5, 'critical_flash', size: 1.8, shake: 0.3),
      _on(t, 'blast_medium', place: _tF, size: 2.4, shake: 1),
      _on(t + 0.05, 'blunt_heavy_white', size: 2.0, tint: _gold),
      _mark(t, 'crack_ground', size: 2.4, tint: _night),
      _me(t + 0.6, 'smoke_puff', place: _aH, size: 1.0),
    ],
    wait: 0.75,
    stay: 0.2,
  ),
  _touch(
    'squeeze_coil',
    'Roots of itself wind round it and pull tight.',
    _lashes,
    0.1,
    (t) => [
      _on(t, 'roots_up', place: _tF, size: 1.5, tint: _bone, shake: 0.3),
      _on(t + 0.35, 'hit_spark', size: 0.8),
    ],
    stay: 0.35,
  ),

  // ---- Looks and noises (nothing is hurt) ----
  _stand(
    'hiss_breath',
    'Hisses a thin breath at it; it shrinks back.',
    _threats,
    1.0,
    [
      _jet(0.3, 'vape_wind', size: 0.9, tint: _bone),
      _on(0.55, 'debuff_down', place: _tH, size: 0.9, tint: _blood),
    ],
    strike: 0.55,
    view: AttackView.side,
    targetClips: _cowers,
  ),
  _stand(
    'cold_stare',
    'An eye opens over it and will not look away.',
    _threats,
    1.5,
    [
      _me(0.1, 'hit_spark', place: _aH, size: 0.5),
      _on(0.3, 'eye_open', place: _tH, size: 1.0, up: 0.1),
    ],
    strike: 0.6,
    view: AttackView.target,
    targetClips: _cowers,
  ),
  _stand(
    'hackles_up',
    'Every hair on end: spikes stand out all round it.',
    _threats,
    1.0,
    [
      _me(0.25, 'spike_burst', size: 1.5, tint: _bone),
      _me(0.35, 'buff_up', place: _aF, size: 1.0, tint: _blood),
    ],
  ),
  _stand(
    'silt_kick',
    'Kicks a fan of silt along the ground into its eyes.',
    _whirls,
    1.0,
    [
      AttackStep(
        0.3,
        'spray_low',
        from: _aF,
        to: _tF,
        along: (0, 0),
        size: 1.15,
        sizeOf: AttackSize.gap,
        tint: _earth,
      ),
      _on(0.6, 'smoke_puff', place: _tH, size: 0.9, tint: _earth),
    ],
    strike: 0.6,
    view: AttackView.side,
    targetClips: _cowers,
  ),
  _stand(
    'cellar_reek',
    'Breathes a foul green cloud over it.',
    _spits,
    1.5,
    [
      _jet(0.3, 'poison_breath', size: 1.35),
      _on(0.9, 'debuff_down', place: _tH, size: 0.9, tint: _sick),
    ],
    strike: 0.7,
    view: AttackView.side,
    targetClips: ['sick', 'scared'],
  ),
  _stand(
    'strut_taunt',
    'Struts; arrows go round the other\'s head till it sees red.',
    ['happy', 'threat', 'castMagic'],
    1.5,
    [
      _me(0.2, 'crit_star_burst', place: _aH, size: 0.8, tint: _gold),
      _on(0.5, 'loop_arrows', place: _tH, size: 0.9, up: 0.3, tint: _blood),
      _on(0.8, 'confuse_swirl', place: _tH, size: 0.9, lasts: 0.6),
    ],
    strike: 0.6,
    view: AttackView.target,
    targetClips: ['irritated', 'threat'],
  ),
  _stand(
    'piercing_shriek',
    'A scream: jagged lines fly out of its mouth and through the other.',
    _calls,
    1.3,
    [
      _me(0.3, 'scream_lines', place: _aM, size: 1.8, shake: 0.5),
      _on(0.55, 'scream_lines', size: 1.1, tint: _blood),
      _on(0.7, 'shield_break', size: 1.2),
    ],
    strike: 0.55,
    view: AttackView.side,
    targetClips: _cowers,
  ),
  _stand(
    'shed_weight',
    'Shakes itself light: dust drops off it, wind runs up it.',
    ['filthShake', 'stretch', 'whirl', 'castMagic'],
    1.1,
    [
      _me(0.2, 'landing_dust', place: _aF, size: 1.3),
      _me(0.35, 'status_haste', place: _aF, size: 1.4, lasts: 0.7),
    ],
  ),
  _stand(
    'whet_claws',
    'Works on its claws: sparks, then a glint.',
    _whets,
    1.2,
    [
      _me(0.2, 'hit_spark', place: _aF, size: 0.6, up: 0.15),
      _me(0.45, 'hit_spark', place: _aF, size: 0.7, up: 0.15, tint: _gold),
      _me(0.7, 'crit_star_burst', size: 1.0, tint: _iron),
    ],
  ),
  _stand(
    'blur_shape',
    'Goes hard to make out: copies of it slide apart.',
    ['dodge', 'whirl', 'castMagic'],
    1.1,
    [
      _me(0.15, 'miss_whiff', size: 1.4),
      _me(0.35, 'double_shade', place: _aF, size: 1.1, tint: _air),
      _me(0.45, 'miss_whiff', size: 1.6, tint: _air),
    ],
  ),
  _stand(
    'brace_wall',
    'Sets itself: a hard shell of light snaps round it.',
    _guards,
    0.9,
    [
      _me(0.15, 'guard_up', size: 1.6),
      _me(0.25, 'landing_dust', place: _aF, size: 1.2),
    ],
  ),
  _stand(
    'lick_wounds',
    'Licks itself over; the sore places close.',
    _grooms,
    1.5,
    [
      _me(0.25, 'tongue_lick', size: 1.1, tint: _rose),
      _me(0.7, 'vape_heal', size: 1.3),
    ],
  ),
  _stand(
    'drive_off_howl',
    'Howls: ring after ring rolls over the other and pushes it back.',
    _calls,
    1.6,
    [
      _me(0.3, 'roar_ring', place: _aM, size: 2.4, shake: 0.5),
      _on(0.75, 'dive_dust', place: _tF, size: 1.6),
    ],
    strike: 0.75,
    view: AttackView.side,
    targetClips: _cowers,
  ),
  _stand(
    'do_it_again',
    'Arrows chase each other round the other\'s head.',
    _calls,
    1.4,
    [
      _me(0.25, 'hit_spark', place: _aH, size: 0.5, tint: _gold),
      _on(0.4, 'loop_arrows', place: _tH, size: 1.1, up: 0.3, tint: _gold),
    ],
    strike: 0.5,
    view: AttackView.target,
  ),
  _stand(
    'hush_mouth',
    'A hush falls on the other\'s mouth.',
    _threats,
    1.3,
    [
      _me(0.25, 'gather_in', place: _aM, size: 0.7, tint: _night),
      _on(0.5, 'status_silence', place: _tM, size: 0.9, lasts: 0.8),
    ],
    strike: 0.5,
    view: AttackView.target,
  ),
  _stand(
    'big_wet_eyes',
    'Two great wet eyes open at the other.',
    ['beg', 'happy', 'sit', 'castMagic'],
    1.5,
    [
      _me(0.25, 'eye_open', place: _aH, size: 0.8, up: 0.4, tint: _rose),
      _on(0.7, 'kiss_mark', place: _tH, size: 0.6, up: 0.3, tint: _rose),
    ],
    strike: 0.7,
    view: AttackView.side,
    targetClips: ['happy', 'nervous'],
  ),
  _stand(
    'stand_in_shape',
    'Gives of itself: a rough double is built up in front of it.',
    _swells,
    1.5,
    [
      _me(0.2, 'spit_splat_white', size: 0.9, tint: _blood),
      AttackStep(
        0.4,
        'double_shade',
        from: _aF,
        to: _tF,
        along: (0.25, 0.25),
        size: 1.3,
        tint: _bone,
      ),
    ],
  ),
  _stand(
    'long_look',
    'An eye opens behind the other; rings close on it.',
    _threats,
    1.6,
    [
      _on(0.3, 'eye_open', place: _tH, size: 1.5, up: 0.7, tint: _ghost),
      _on(0.6, 'aim_mark', size: 1.5, tint: _ghost),
    ],
    strike: 0.6,
    view: AttackView.target,
    targetClips: _cowers,
  ),
  _stand(
    'take_aim',
    'Looks long and hard: a mark closes on the other\'s soft place.',
    ['sniff', 'threat', 'castMagic'],
    1.2,
    [
      _me(0.15, 'hit_spark', place: _aH, size: 0.4),
      _on(0.3, 'aim_mark', size: 1.1, tint: _blood, lands: false),
    ],
    view: AttackView.target,
  ),
  _stand(
    'clear_chime',
    'A clear note: rings of light run out over its side of the field.',
    _calls,
    1.5,
    [
      _mark(
        0.3,
        'drum_rings',
        place: _aF,
        size: 2.0,
        tint: _gold,
        lands: false,
      ),
      _me(0.45, 'vape_holy', place: _aF, size: 1.4),
    ],
  ),
  _stand(
    'war_drum',
    'Beats itself like a drum: the ground rings, and it swells red.',
    _drums,
    1.7,
    [
      _mark(
        0.25,
        'drum_rings',
        place: _aF,
        size: 2.0,
        tint: _blood,
        lands: false,
      ),
      _me(0.5, 'spit_splat_white', size: 0.9, tint: _blood, shake: 0.4),
      _me(0.9, 'buff_up', place: _aF, size: 1.5, tint: _blood),
      _me(1.0, 'critical_flash', size: 1.4),
    ],
  ),
  _stand(
    'wrong_lullaby',
    'Sings; slow rings drift over the other and its eyes close.',
    _calls,
    1.7,
    [
      _jet(0.3, 'smoke_rings', size: 1.1, tint: _ghost),
      _on(0.95, 'sleep_zzz', place: _tH, size: 1.0, lasts: 0.7),
    ],
    strike: 0.95,
    view: AttackView.side,
  ),
  _stand(
    'wet_kiss',
    'A tongue, then the print of a mouth on the other\'s face.',
    ['happy', 'groom', 'castMagic'],
    1.4,
    [
      _on(0.3, 'tongue_lick', place: _tH, size: 0.9, tint: _rose),
      _on(0.55, 'kiss_mark', place: _tH, size: 0.9, tint: _blood),
      _on(0.8, 'confuse_swirl', place: _tH, size: 0.9, up: 0.2, lasts: 0.55),
    ],
    strike: 0.55,
    view: AttackView.target,
  ),
  _stand(
    'moon_bathe',
    'A thin moon stands over it; cold motes fall on it and mend it.',
    ['rest', 'sit', 'castMagic'],
    1.9,
    [
      _me(0.1, 'moon_crescent', place: _aH, size: 1.5, up: 0.6, tint: _ice),
      _me(0.9, 'vape_heal', size: 1.2, tint: _ice),
    ],
  ),

  // ---- Fire ----
  _send(
    'ember_spit',
    'Spits a small ball of fire that bursts on it.',
    _spits,
    0,
    0.3,
    (c, t) => [
      _fly(c, 'fly_ember', 0.3, size: 0.9),
      _on(t, 'vape_fire_small', size: 1.0, shake: 0.3),
    ],
  ),
  _touch(
    'fur_flare',
    'Runs in and all its fur goes up at once round both.',
    ['filthShake', 'whirl', 'attack'],
    0.45,
    (t) => [
      _me(t - 0.1, 'fire_ring', place: _aF, size: 1.6, lasts: 0.6),
      _on(t, 'vape_fire', size: 1.5, shake: 0.5),
      _mark(t + 0.1, 'scorch_ground', size: 1.5),
    ],
  ),
  _send(
    'stove_breath',
    'A long breath of fire out of its mouth over the other.',
    _spits,
    0.75,
    0.35,
    (c, t) => [
      _jet(c, 'fire_breath', size: 1.45, shake: 0.3),
      _on(t, 'vape_fire', size: 1.5, shake: 0.5),
      _on(t + 0.4, 'vape_fire_small', size: 1.0, up: 0.2),
      _mark(t + 0.1, 'scorch_ground', size: 1.7, hold: 0.3),
    ],
  ),
  _stand(
    'sky_fire',
    'The sky opens: fire comes down on the other, again and again.',
    _casts,
    2.5,
    [
      _me(0.1, 'gather_in', place: _aH, size: 1.2, up: 0.3, tint: _fire),
      AttackStep(
        0.6,
        'fly_ember',
        from: _tH,
        to: _tF,
        along: (0, 1),
        travel: 0.3,
        up: 2.2,
        size: 1.6,
      ),
      _on(0.9, 'vape_fire_big', size: 2.0, shake: 0.9),
      AttackStep(
        1.0,
        'fly_ember',
        from: _tH,
        to: _tF,
        along: (0, 1),
        travel: 0.3,
        up: 2.2,
        size: 1.3,
      ),
      _on(1.3, 'vape_fire', size: 1.6, up: 0.15, shake: 0.7),
      _on(1.6, 'blast_medium', place: _tF, size: 2.2, shake: 0.8),
      _mark(0.95, 'scorch_ground', size: 2.4, hold: 0.8),
    ],
    act: 0.5,
    strike: 0.9,
    view: AttackView.target,
  ),
  _touch(
    'red_hot_paw',
    'One paw, red hot: a burning claw mark and a scorched patch.',
    _claws,
    0.5,
    (t) => [
      _me(0.05, 'vape_fire_small', place: _aF, size: 0.8, up: 0.2),
      _on(t, 'claw_heavy_white', size: 1.4, tint: _fire, shake: 0.5),
      _on(t + 0.08, 'vape_fire_small', size: 1.1),
      _mark(t + 0.1, 'scorch_ground', size: 1.3),
    ],
    wait: 0.15,
  ),
  _send(
    'fire_fence',
    'Throws fire that closes round the other in a ring.',
    _casts,
    0.15,
    0.3,
    (c, t) => [
      _fly(c, 'fly_ember', 0.3, size: 0.8, to: _tF, arc: 0.25),
      _on(t, 'fire_ring', place: _tF, size: 1.9, lasts: 0.9, shake: 0.3),
      _mark(t + 0.2, 'scorch_ground', size: 1.6, hold: 0.2),
    ],
  ),
  _stand(
    'hard_sun',
    'A hard sun climbs over the field; the air shakes with heat.',
    _casts,
    2.1,
    [
      _over(0.2, 'sun_disc', size: 0.5, up: 0.38),
      _over(0.6, 'heat_shimmer', size: 1.6, lasts: 1.3),
    ],
    view: AttackView.side,
  ),

  // ---- Water ----
  _stand(
    'shell_tuck',
    'Tucks itself in: a shell of water closes over it.',
    _guards,
    1.0,
    [
      _me(0.15, 'wall_panes', size: 1.2, tint: _water),
      _me(0.3, 'splash_small', place: _aF, size: 1.4, tint: _water),
    ],
  ),
  _send(
    'salt_jet',
    'A hard thin jet of water, straight into it.',
    _splashes,
    0,
    0.12,
    (c, t) => [
      _jet(c, 'beam_straight', size: 1.1, tint: _water),
      _on(t, 'vape_water_small', size: 1.1, shake: 0.3),
    ],
  ),
  _send(
    'cling_foam',
    'Blows foam that sticks all over the other.',
    _spits,
    0,
    0.4,
    (c, t) => [
      _fly(c, 'fly_bubbles', 0.4, size: 1.4, tint: _air, arc: 0.1),
      _on(t, 'catch_bubbles', place: _tF, size: 1.5),
    ],
  ),
  _stand(
    'under_tow',
    'Water runs along the ground and pulls the other\'s feet away.',
    _splashes,
    1.6,
    [
      _me(0.2, 'splash_small', place: _aF, size: 1.4, tint: _water),
      AttackStep(
        0.35,
        'wave_crash',
        from: _aF,
        to: _tF,
        along: (0.25, 0.85),
        travel: 0.45,
        size: 1.3,
        tint: _water,
      ),
      _on(0.8, 'vape_water', size: 1.3, shake: 0.5),
      _mark(0.85, 'puddle_ground', size: 1.6, tint: _water),
    ],
    strike: 0.8,
    view: AttackView.side,
  ),
  _send(
    'bubble_swarm',
    'More bubbles than you can count, bursting all over it.',
    _spits,
    0.4,
    0.4,
    (c, t) => [
      _fly(c, 'fly_bubbles', 0.4, size: 1.8, tint: _water),
      _fly(c + 0.12, 'fly_bubbles', 0.4, size: 1.5, tint: _air, arc: 0.15),
      _fly(c + 0.24, 'fly_bubbles', 0.4, size: 1.6, tint: _water, arc: -0.08),
      _on(t, 'vape_water_small', size: 1.0, up: 0.1, shake: 0.3),
      _on(t + 0.12, 'vape_water_small', size: 1.2, up: -0.1),
      _on(t + 0.24, 'vape_water_small', size: 1.0, up: 0.2, shake: 0.3),
    ],
  ),
  _stand(
    'wave_break',
    'A wave where there was no sea rolls over the field and breaks on it.',
    _splashes,
    2.0,
    [
      _me(0.15, 'splash_small', place: _aF, size: 1.8, tint: _water),
      AttackStep(
        0.35,
        'wave_crash',
        from: _aF,
        to: _tF,
        along: (0.1, 0.95),
        travel: 0.55,
        size: 2.2,
        tint: _water,
      ),
      _on(0.9, 'vape_water', size: 1.7, shake: 0.7),
      _on(1.05, 'splash_small', place: _tF, size: 2.0, tint: _water),
      _mark(1.0, 'puddle_ground', size: 2.0, tint: _water, hold: 0.2),
    ],
    strike: 0.9,
    view: AttackView.side,
  ),
  _stand(
    'deluge',
    'All of it at once: a flood runs across the field and a wall of water comes down on the other.',
    _splashes,
    2.5,
    [
      _me(0.1, 'gather_in', size: 1.5, tint: _water),
      AttackStep(
        0.5,
        'wave_crash',
        from: _aF,
        to: _tF,
        along: (0.1, 0.9),
        travel: 0.5,
        size: 2.4,
        tint: _water,
        shake: 0.4,
      ),
      _on(
        0.95,
        'water_fall',
        place: _tF,
        size: 2.2,
        tint: _water,
        shake: 1,
        lands: false,
      ),
      _on(
        1.3,
        'water_fall',
        place: _tF,
        size: 2.6,
        tint: _air,
        shake: 0.7,
        lands: false,
      ),
      _on(1.25, 'vape_water_small', size: 1.3),
      _mark(1.2, 'puddle_ground', size: 2.8, tint: _water, hold: 0.4),
    ],
    act: 0.5,
    strike: 1.1,
    view: AttackView.side,
  ),
  _touch(
    'great_clamp',
    'The big claw shuts on it; water flies.',
    _claws,
    0.75,
    (t) => [
      _me(0.05, 'splash_small', place: _aF, size: 1.2, tint: _water),
      _on(t, 'pincer_snap', size: 2.0, tint: _water, shake: 0.7, hold: 0.15),
      _on(t + 0.12, 'vape_water_small', size: 1.4),
      _on(t + 0.15, 'critical_flash', size: 1.3),
    ],
    wait: 0.2,
  ),
  _stand(
    'whirl_pool',
    'Water goes round and round the other and will not let it out.',
    _splashes,
    1.7,
    [
      _me(0.15, 'splash_small', place: _aF, size: 1.2, tint: _water),
      _on(
        0.4,
        'whirlpool',
        place: _tF,
        size: 2.4,
        tint: _water,
        lasts: 1.1,
        shake: 0.3,
      ),
      _on(0.9, 'vape_water_small', size: 1.0),
    ],
    strike: 0.6,
    view: AttackView.target,
  ),
  _stand(
    'rain_call',
    'A cloud gathers over the field and it rains.',
    _calls,
    2.1,
    [
      _over(0.15, 'rain_cloud', size: 0.8, up: 0.36),
      _over(0.6, 'rain_heavy', size: 1.1, up: 0.16, tint: _water, lasts: 1.3),
    ],
    view: AttackView.side,
  ),

  // ---- Lightning ----
  _send(
    'fur_spark',
    'A spark jumps off its fur to the other.',
    _casts,
    0,
    0.18,
    (c, t) => [
      _me(c - 0.15, 'hit_spark', size: 0.7, tint: _spark),
      _fly(c, 'fly_bolt', 0.18, from: _aB, size: 0.8, tint: _spark),
      _on(t, 'vape_lightning_small', place: _tF, size: 1.1, shake: 0.3),
    ],
  ),
  _stand(
    'stiff_air',
    'The air goes stiff: a dome of crackle sits over the other.',
    _casts,
    1.5,
    [
      _me(0.15, 'hit_spark', place: _aH, size: 0.6, tint: _spark),
      _on(0.4, 'lightning_dome', size: 1.6, lasts: 0.9),
      _on(0.8, 'stun_stars', place: _tH, size: 0.8, lasts: 0.5),
    ],
    strike: 0.5,
    view: AttackView.target,
  ),
  _touch(
    'humming_run',
    'Runs at it humming, crackling all over, and goes off.',
    ['attack'],
    0.4,
    (t) => [
      _me(0.0, 'lightning_dome', size: 1.3, lasts: 0.5),
      _on(t, 'vape_lightning_small', place: _tF, size: 1.4, shake: 0.5),
      _on(t + 0.05, 'blunt_heavy_white', size: 1.1, tint: _spark),
    ],
    go: AttackGo.dash,
    wait: 0.15,
  ),
  _send(
    'forked_bolts',
    'Two bolts, one high, one low, meet on it.',
    _casts,
    0.7,
    0.2,
    (c, t) => [
      _me(c - 0.25, 'gather_in', size: 1.0, tint: _spark),
      _fly(c, 'fly_bolt', 0.2, from: _aB, size: 1.2, tint: _spark, arc: 0.35),
      _fly(c, 'fly_bolt', 0.2, from: _aB, size: 1.2, tint: _air, arc: -0.12),
      _on(t, 'vape_lightning', place: _tF, size: 1.7, shake: 0.7),
      _on(t + 0.3, 'lightning_dome', size: 1.3, lasts: 0.4),
    ],
    wait: 0.15,
  ),
  _stand(
    'sky_bolt',
    'Dark gathers overhead; one great bolt comes down, then more.',
    _casts,
    2.4,
    [
      _over(0.1, 'rain_cloud', size: 0.7, up: 0.4, tint: _night),
      _me(0.2, 'hit_spark', place: _aH, size: 0.7, tint: _spark),
      _on(0.8, 'lightning_strike', place: _tF, size: 2.4, shake: 1),
      _on(0.95, 'vape_lightning_big', place: _tF, size: 2.0, shake: 0.6),
      _on(1.5, 'lightning_dome', size: 1.6, lasts: 0.5),
      _mark(0.9, 'scorch_ground', size: 1.8, hold: 0.5),
    ],
    act: 0.6,
    strike: 0.8,
    view: AttackView.target,
  ),

  // ---- Growing things ----
  _stand(
    'root_down',
    'Roots go down from it and grip the ground.',
    _swells,
    1.2,
    [
      _me(0.2, 'roots_up', place: _aF, size: 1.5, tint: _mud),
      _me(0.45, 'buff_up', place: _aF, size: 1.0, tint: _leaf),
    ],
  ),
  _touch(
    'creeper_whip',
    'Whips a thorny creeper across it.',
    _lashes,
    0,
    (t) => [_on(t, 'whip_light_white', size: 1.4, tint: _leaf, shake: 0.3)],
  ),
  _touch(
    'sap_sip',
    'A creeper finds it and drinks; green runs back.',
    _stings,
    0.1,
    (t) => [
      _on(t, 'stab_heavy_white', size: 0.9, tint: _leaf, shake: 0.2),
      AttackStep(
        t + 0.1,
        'catch_mote',
        from: _tB,
        to: _aB,
        along: (0, 1),
        travel: 0.35,
        size: 0.6,
        tint: _leaf,
        lands: true,
      ),
      _me(t + 0.45, 'vape_heal', size: 0.9),
    ],
    stay: 0.2,
  ),
  _stand(
    'sweet_dust',
    'Shakes out heavy sweet dust; the other nods off under it.',
    _spores,
    1.7,
    [
      AttackStep(
        0.3,
        'spore_cloud',
        from: _aB,
        to: _tF,
        along: (0.5, 0.95),
        travel: 0.6,
        size: 1.6,
        tint: _rose,
      ),
      _on(1.0, 'sleep_zzz', place: _tH, size: 1.0, lasts: 0.6),
    ],
    strike: 1.0,
    view: AttackView.side,
  ),
  _touch(
    'thorn_hedge',
    'A whole hedge of thorns swung through it.',
    _lashes,
    0.5,
    (t) => [
      _on(t - 0.05, 'whip_heavy_white', size: 1.9, tint: _leaf, shake: 0.5),
      _on(t + 0.1, 'spike_burst', size: 1.5, tint: _leaf),
    ],
  ),
  _send(
    'leaf_razor',
    'Thin spinning leaves fly at it and cut.',
    _whirls,
    0.2,
    0.25,
    (c, t) => [
      _fly(c, 'fly_leaf', 0.25, size: 1.0, tint: _leaf),
      _fly(c + 0.08, 'fly_leaf', 0.25, size: 0.8, tint: _leaf, arc: 0.12),
      _on(t, 'claw_light_white', size: 1.1, tint: _leaf, shake: 0.3),
      _on(t + 0.1, 'critical_flash', size: 0.9),
    ],
  ),
  _stand(
    'deep_roots',
    'Roots come up under the other, hold it and drink.',
    _swells,
    1.7,
    [
      _me(0.15, 'landing_dust', place: _aF, size: 1.0),
      _on(0.45, 'roots_up', place: _tF, size: 1.8, tint: _leaf, shake: 0.5),
      AttackStep(
        0.75,
        'drain_life_white',
        from: _tB,
        to: _aB,
        along: (0, 0),
        size: 1.0,
        sizeOf: AttackSize.gap,
        tint: _leaf,
        lasts: 0.6,
        lands: true,
      ),
      _me(1.2, 'vape_heal', size: 1.1),
    ],
    strike: 0.5,
    view: AttackView.side,
  ),
  _stand(
    'take_in_light',
    'Light is drawn in to it from all round.',
    _swells,
    1.4,
    [
      _me(0.1, 'sun_disc', place: _aH, size: 0.9, up: 0.9),
      _me(0.25, 'gather_in', size: 1.8, tint: _gold),
      _me(0.8, 'gather_in', size: 1.4, tint: _leaf),
    ],
  ),
  _send(
    'sun_lance',
    'Lets the light go: a white beam through the other, and a burst.',
    _casts,
    1,
    0.1,
    (c, t) => [
      _me(c - 0.3, 'gather_in', place: _aM, size: 1.0, tint: _gold),
      _jet(c, 'beam_straight', size: 1.25, tint: _gold, shake: 0.5),
      _jet(c + 0.1, 'beam_straight', size: 1.3, tint: _leaf),
      _on(t, 'vape_holy', place: _tF, size: 1.9, shake: 0.9),
      _on(t + 0.2, 'critical_flash', size: 1.8),
      _mark(t + 0.1, 'scorch_ground', size: 1.8, hold: 0.4),
    ],
    wait: 0.35,
  ),
  _send(
    'seed_in',
    'Throws a seed; it takes root in the other and sprouts.',
    _spits,
    0,
    0.4,
    (c, t) => [
      _fly(c, 'spit_blob_white', 0.4, size: 0.6, tint: _leaf, arc: 0.3),
      _on(t, 'roots_up', size: 0.9, tint: _leaf),
      _on(t + 0.3, 'catch_leaves', size: 0.8, tint: _leaf),
    ],
  ),
  _stand(
    'joint_dust',
    'Dry yellow dust drifts over the other and gets in its joints.',
    _spores,
    1.6,
    [
      AttackStep(
        0.3,
        'spore_cloud',
        from: _aB,
        to: _tF,
        along: (0.5, 0.95),
        travel: 0.55,
        size: 1.5,
        tint: _spark,
      ),
      _on(0.95, 'stun_stars', place: _tH, size: 0.8, lasts: 0.5),
      _on(0.95, 'vape_lightning_small', place: _tF, size: 0.9),
    ],
    strike: 0.95,
    view: AttackView.side,
  ),
  _stand(
    'sun_bathe',
    'Opens itself to a sun overhead and mends.',
    ['stretch', 'rest', 'sprout', 'castMagic'],
    1.9,
    [
      _me(0.1, 'sun_disc', place: _aH, size: 1.4, up: 0.8),
      _me(0.8, 'vape_heal', size: 1.3, tint: _gold),
    ],
  ),
  _stand(
    'sick_spores',
    'A cloud of spores rolls over the other and it turns green.',
    _spores,
    1.6,
    [
      AttackStep(
        0.3,
        'spore_cloud',
        from: _aB,
        to: _tF,
        along: (0.5, 0.95),
        travel: 0.55,
        size: 1.7,
        tint: _sick,
      ),
      _on(0.95, 'poison_hit', size: 1.0),
    ],
    strike: 0.95,
    view: AttackView.side,
  ),

  // ---- Cold ----
  _stand(
    'pond_snap',
    'The ground under it freezes over all at once.',
    _casts,
    1.1,
    [
      _mark(0.35, 'frost_ground', size: 1.7, tint: _ice),
      _on(0.4, 'vape_ice_small', size: 1.1, shake: 0.3),
    ],
    strike: 0.4,
    view: AttackView.target,
  ),
  _send(
    'door_draft',
    'A cold draft with snow in it blows over the other.',
    _casts,
    0.2,
    0.3,
    (c, t) => [
      _jet(c, 'vape_wind', size: 1.2, tint: _ice),
      _fly(c + 0.05, 'fly_shards', 0.3, size: 0.7, tint: _ice, arc: 0.08),
      _on(t, 'vape_ice_small', size: 1.0, shake: 0.2),
      _on(t + 0.2, 'debuff_down', place: _tH, size: 0.8, tint: _ice),
    ],
  ),
  _send(
    'cold_beam',
    'Blue, and very straight: it leaves ice where it ends.',
    _casts,
    0.75,
    0.1,
    (c, t) => [
      _me(c - 0.25, 'gather_in', place: _aM, size: 0.8, tint: _ice),
      _jet(c, 'beam_straight', size: 1.25, tint: _ice, shake: 0.3),
      _jet(c + 0.3, 'beam_straight', size: 1.3, tint: _air, shake: 0.3),
      _on(t + 0.35, 'vape_ice_small', size: 1.3, shake: 0.6),
      _mark(t + 0.1, 'frost_ground', size: 1.8, tint: _ice, hold: 0.3),
    ],
    wait: 0.2,
  ),
  _stand(
    'white_out',
    'Snow drives across the whole field; ice bursts on the other.',
    _casts,
    2.5,
    [
      _over(0.15, 'blizzard', size: 1.3, up: 0.2, lasts: 2.1),
      _jet(0.5, 'ice_breath', size: 1.4, from: _aB),
      _on(1.0, 'vape_ice_big', size: 2.0, shake: 0.9),
      _on(1.4, 'vape_ice', size: 1.5, up: 0.2, shake: 0.5),
      _mark(1.1, 'frost_ground', size: 2.6, tint: _ice, hold: 0.7),
    ],
    act: 0.5,
    strike: 1.0,
    view: AttackView.side,
  ),
  _stand(
    'clear_air',
    'A clean wind goes through the field and takes everything with it.',
    _casts,
    1.5,
    [
      _mark(
        0.2,
        'drum_rings',
        place: _mid,
        size: 1.6,
        tint: _ice,
        lands: false,
      ),
      _me(0.35, 'vape_wind', size: 1.2, tint: _air),
      _on(0.5, 'teleport_out', place: _tF, size: 1.2, tint: _ice, lands: false),
      _me(0.5, 'teleport_out', place: _aF, size: 1.2, tint: _ice),
    ],
    view: AttackView.side,
  ),

  // ---- Fists and feet ----
  _touch(
    'two_kicks',
    'One kick, and then the other.',
    _jabs,
    0.1,
    (t) => [_on(t, 'kick_impact', size: 1.2, shake: 0.35, eachHit: true)],
    gap: 0.35,
  ),
  _touch(
    'hurl_down',
    'Takes hold, throws it down: dust and a cracked floor.',
    _slams,
    0.4,
    (t) => [
      _on(t, 'energy_slash', size: 1.4, tint: _bone),
      _on(t + 0.2, 'dive_dust', place: _tF, size: 1.9, shake: 0.7),
      _mark(t + 0.2, 'crack_ground', size: 1.5, tint: _night),
    ],
    stay: 0.25,
  ),
  _touch(
    'double_chop',
    'Both at once: two cuts cross on it.',
    _claws,
    0.8,
    (t) => [
      _me(0.05, 'crit_star_burst', place: _aH, size: 0.7, tint: _blood),
      _on(t, 'heavy_slash', size: 1.7, shake: 0.6),
      _on(t + 0.06, 'claw_heavy_white', size: 1.7, tint: _blood, shake: 0.5),
      _on(t + 0.15, 'critical_flash', size: 1.5),
    ],
    wait: 0.25,
  ),
  _touch(
    'high_kick',
    'Leaps and kicks down from high up.',
    _jabs,
    0.65,
    (t) => [
      _on(t, 'kick_impact', size: 1.7, up: 0.15, shake: 0.7),
      _on(t + 0.05, 'energy_slash', size: 1.5, tint: _blood),
      _on(t + 0.1, 'landing_dust', place: _tF, size: 1.5),
    ],
    go: AttackGo.leap,
  ),

  // ---- Poison ----
  _touch(
    'small_prick',
    'A small prick; a bead of poison where it went in.',
    _stings,
    0,
    (t) => [
      _on(t, 'stab_heavy_white', size: 0.8, tint: _venom, shake: 0.2),
      _on(t + 0.12, 'spit_splat_white', size: 0.5, tint: _venom),
    ],
  ),
  _send(
    'old_sludge',
    'Spits a blob of old sludge that splats on it and runs down.',
    _spits,
    0.4,
    0.35,
    (c, t) => [
      _fly(c, 'spit_blob_white', 0.35, size: 1.1, tint: _venom, arc: 0.18),
      _on(t, 'spit_splat_white', size: 1.5, tint: _venom, shake: 0.4),
      _mark(t + 0.15, 'puddle_ground', size: 1.3, tint: _venom),
    ],
  ),
  _send(
    'bile_bomb',
    'Lobs all of it high; it bursts over the other and pools.',
    _spits,
    0.75,
    0.5,
    (c, t) => [
      _me(c - 0.25, 'gather_in', place: _aM, size: 0.8, tint: _sick),
      _fly(c, 'spit_blob_white', 0.5, size: 1.6, tint: _sick, arc: 0.55),
      _on(t, 'blast_small', place: _tF, size: 1.8, tint: _sick, shake: 0.7),
      _on(t + 0.05, 'spit_splat_white', size: 1.9, tint: _sick),
      _mark(t + 0.1, 'puddle_ground', size: 2.0, tint: _sick, hold: 0.5),
    ],
    wait: 0.2,
  ),
  _touch(
    'slow_fangs',
    'Bites and holds; the poison creeps out from the bite.',
    _bites,
    0.3,
    (t) => [
      _on(
        t,
        'bite_light_white',
        size: 1.2,
        tint: _venom,
        shake: 0.3,
        hold: 0.3,
      ),
      _on(t + 0.3, 'poison_hit', size: 1.0),
      _on(t + 0.5, 'poison_hit', size: 1.4, up: 0.15),
    ],
    stay: 0.45,
  ),
  _send(
    'acid_spit',
    'A thin squirt of acid; it eats at what it hits.',
    _spits,
    0,
    0.25,
    (c, t) => [
      _fly(c, 'fly_needle', 0.25, size: 0.8, tint: _sick),
      _on(t, 'acid_splash', size: 1.2, shake: 0.3),
    ],
  ),

  // ---- Ground ----
  _stand(
    'mud_slap',
    'Slaps mud up off the ground into its eyes.',
    _whirls,
    1.0,
    [
      AttackStep(
        0.3,
        'spray_low',
        from: _aF,
        to: _tF,
        along: (0, 0),
        size: 1.15,
        sizeOf: AttackSize.gap,
        tint: _mud,
      ),
      _on(
        0.6,
        'spit_splat_white',
        place: _tH,
        size: 0.9,
        tint: _mud,
        shake: 0.25,
      ),
    ],
    strike: 0.6,
    view: AttackView.side,
  ),
  _stand(
    'dig_in',
    'Digs: earth flies, and it is gone.',
    ['scratch', 'attack'],
    1.0,
    [
      _me(0.1, 'dive_dust', place: _aF, size: 1.6),
      _me(0.35, 'stomp_stones', place: _aF, size: 1.4, shake: 0.3),
      _mark(
        0.5,
        'crack_ground',
        place: _aF,
        size: 1.1,
        tint: _night,
        lands: false,
      ),
    ],
    gone: (0.5, 1.0),
    staysGone: true,
  ),
  _stand(
    'burst_up_under',
    'The ground under the other breaks and it comes up through it.',
    _slams,
    1.5,
    [
      _mark(0.1, 'crack_ground', size: 1.5, tint: _night, lands: false),
      _on(0.4, 'stomp_stones', place: _tF, size: 2.0, shake: 0.7, lands: false),
      _on(0.45, 'blunt_heavy_white', size: 1.3, tint: _earth),
      _on(0.5, 'dive_dust', place: _tF, size: 1.8),
    ],
    act: 0.45,
    view: AttackView.target,
    gone: (0, 0.4),
    lift: [(0.4, -0.6), (0.5, 0.25), (0.65, 0)],
    move: AttackMove(AttackGo.dash, 0, 0.1, 1.1, 1.4),
  ),
  _stand(
    'street_tremor',
    'The whole street feels it: the ground heaves from it to the other.',
    _quakes,
    2.1,
    [
      _me(0.3, 'stomp_stones', place: _aF, size: 1.8, shake: 0.8),
      _mark(
        0.35,
        'crack_ground',
        place: _mid,
        size: 0.9,
        tint: _night,
        lands: false,
      ),
      AttackStep(
        0.5,
        'stomp_stones',
        from: _aF,
        to: _tF,
        along: (0.5, 0.5),
        size: 1.5,
        shake: 0.6,
      ),
      _on(0.75, 'stomp_stones', place: _tF, size: 2.2, shake: 1),
      _on(0.8, 'vape_earth', place: _tF, size: 1.6),
      _mark(0.8, 'crack_ground', size: 2.2, tint: _night, hold: 0.3),
    ],
    strike: 0.75,
    view: AttackView.side,
  ),
  _stand(
    'ground_thorns',
    'Thorns come up out of the ground on the other side and stay.',
    _swells,
    1.8,
    [
      _me(0.2, 'landing_dust', place: _aF, size: 1.0),
      _on(0.4, 'thorn_ring', place: _tF, size: 1.8, tint: _earth, lands: false),
    ],
    view: AttackView.target,
  ),

  // ---- Wings ----
  _touch(
    'peck',
    'A sharp little peck.',
    _jabs,
    0,
    (t) => [
      _on(t, 'stab_heavy_white', size: 0.7, tint: _bone, shake: 0.2),
      _on(t + 0.05, 'catch_leaves', size: 0.6),
    ],
  ),
  _send(
    'wing_gust',
    'Beats up a wind that carries dust into it.',
    _whirls,
    0,
    0.3,
    (c, t) => [
      _jet(c, 'vape_wind', size: 1.25),
      _on(t, 'landing_dust', place: _tF, size: 1.5, shake: 0.3),
    ],
  ),
  _touch(
    'wing_turn',
    'Spreads wide and turns: a curved blade of air.',
    _whirls,
    0.3,
    (t) => [
      _on(t, 'energy_slash', size: 1.6, tint: _air, shake: 0.4),
      _on(t + 0.05, 'catch_leaves', size: 1.0),
    ],
  ),
  _send(
    'unseen_cut',
    'You do not see it go by: a line across the other, then the wind.',
    _whirls,
    0.3,
    0.08,
    (c, t) => [
      _fly(c, 'fly_crescent', 0.08, size: 1.0, tint: _air),
      _on(t, 'sword_slash', size: 1.3, shake: 0.4),
      _on(t + 0.2, 'miss_whiff', size: 1.4),
    ],
  ),
  _stand(
    'fly_up',
    'Goes straight up and out of sight.',
    ['fly', 'pounce', 'attack'],
    0.9,
    [
      _me(0.15, 'landing_dust', place: _aF, size: 1.4),
      _me(0.3, 'catch_leaves', size: 1.0),
    ],
    lift: [(0.2, 0), (0.7, 5)],
    gone: (0.7, 0.9),
    staysGone: true,
  ),
  _stand(
    'swoop_down',
    'Comes down out of the sky on to it.',
    _pounces,
    1.3,
    [
      AttackStep(
        0.2,
        'speed_lines_side',
        from: _tH,
        size: 1.5,
        up: 0.6,
        lasts: 0.3,
      ),
      _on(0.45, 'claw_heavy_white', size: 1.5, tint: _air, shake: 0.6),
      _on(0.5, 'dive_dust', place: _tF, size: 1.9),
      _on(0.55, 'catch_leaves', size: 1.1),
    ],
    act: 0.45,
    view: AttackView.target,
    gone: (0, 0.25),
    lift: [(0.25, 4), (0.45, 0)],
    move: AttackMove(AttackGo.dash, 0, 0.1, 0.95, 1.25),
  ),

  // ---- The mind ----
  _stand(
    'hum_behind_eyes',
    'Rings close on the other\'s head; it sways.',
    _casts,
    1.2,
    [
      _me(0.15, 'hit_spark', place: _aH, size: 0.5, tint: _mind),
      _on(0.4, 'aim_mark', place: _tH, size: 1.0, tint: _mind),
      _on(
        0.55,
        'vape_holy_small',
        place: _tF,
        size: 1.2,
        tint: _mind,
        shake: 0.3,
      ),
    ],
    strike: 0.55,
    view: AttackView.target,
  ),
  _stand(
    'thought_press',
    'Something leans on the other from above; the ground gives.',
    _casts,
    1.9,
    [
      _me(0.15, 'gather_in', place: _aH, size: 0.9, tint: _mind),
      _on(
        0.5,
        'eye_open',
        place: _tH,
        size: 1.6,
        up: 0.8,
        tint: _mind,
        lands: false,
      ),
      _on(0.8, 'vape_holy', place: _tF, size: 1.7, tint: _mind, shake: 0.8),
      _mark(0.85, 'crack_ground', size: 1.6, tint: _night),
    ],
    strike: 0.8,
    view: AttackView.target,
  ),
  _send(
    'odd_beam',
    'A beam of a color there is no word for.',
    _casts,
    0.45,
    0.1,
    (c, t) => [
      _jet(c, 'beam_straight', size: 1.2, tint: _mind),
      _jet(c + 0.08, 'beam_straight', size: 1.25, tint: _leaf),
      _jet(c + 0.16, 'beam_straight', size: 1.2, tint: _old),
      _on(t, 'vape_holy_small', place: _tF, size: 1.3, tint: _mind, shake: 0.4),
      _on(t + 0.3, 'confuse_swirl', place: _tH, size: 0.8, lasts: 0.4),
    ],
  ),
  _stand(
    'sleep_eye',
    'An eye opens in front of the other; it cannot help looking.',
    _casts,
    1.8,
    [
      AttackStep(
        0.25,
        'eye_open',
        from: _aH,
        to: _tH,
        along: (0.55, 0.55),
        size: 1.4,
        tint: _mind,
      ),
      _on(0.95, 'sleep_zzz', place: _tH, size: 1.0, lasts: 0.7),
    ],
    strike: 0.95,
    view: AttackView.side,
  ),
  _stand(
    'sleep_it_off',
    'Lies down and sleeps; light closes over it.',
    _sleeps,
    1.8,
    [
      _me(0.2, 'sleep_zzz', place: _aH, size: 1.0, lasts: 1.4),
      _me(0.7, 'vape_heal', size: 1.3, tint: _mind),
    ],
  ),
  _stand(
    'glass_wall',
    'Panes stand up in front of it, one after the other.',
    _casts,
    1.4,
    [
      AttackStep(
        0.25,
        'wall_panes',
        from: _aB,
        to: _tB,
        along: (0.22, 0.22),
        size: 1.5,
        tint: _air,
      ),
    ],
  ),
  _stand(
    'light_veil',
    'A thin curtain of light comes down round it.',
    _casts,
    1.5,
    [_me(0.2, 'veil_curtain', size: 1.6, tint: _gold)],
  ),
  _stand(
    'go_quiet',
    'Goes very quiet inside: rings draw in to it and it steadies.',
    ['sit', 'rest', 'guard'],
    1.3,
    [
      _me(0.15, 'gather_in', size: 1.5, tint: _mind),
      _me(0.7, 'guard_up', size: 1.2, tint: _mind),
    ],
  ),
  _stand(
    'light_feet',
    'Hardly touches the ground: it hangs a hand high, wind under it.',
    ['castMagic'],
    1.2,
    [
      _me(0.2, 'status_haste', place: _aF, size: 1.2, tint: _mind, lasts: 0.8),
      _mark(
        0.3,
        'drum_rings',
        place: _aF,
        size: 1.2,
        tint: _mind,
        lands: false,
      ),
    ],
    lift: [(0.2, 0), (0.45, 0.35), (0.9, 0.35), (1.15, 0)],
  ),

  // ---- Small crawling things ----
  _send(
    'leg_thread',
    'Shoots thread that winds round the other\'s legs.',
    _spits,
    0,
    0.3,
    (c, t) => [
      _jet(c, 'web_shot', size: 1.3),
      _on(t, 'web_left', place: _tF, size: 1.2, up: 0.2, lasts: 0.55),
    ],
  ),
  _touch(
    'leech_hold',
    'Holds on and drinks; red runs back to it.',
    _bites,
    0.1,
    (t) => [
      _on(t, 'bite_light_white', size: 0.9, tint: _bug, shake: 0.2, hold: 0.3),
      AttackStep(
        t + 0.15,
        'drain_life_white',
        from: _tB,
        to: _aB,
        along: (0, 0),
        size: 1.0,
        sizeOf: AttackSize.gap,
        tint: _blood,
        lasts: 0.5,
        lands: true,
      ),
      _me(t + 0.55, 'vape_heal', size: 0.8, tint: _bug),
    ],
    stay: 0.5,
  ),
  _touch(
    'fury_cuts',
    'Two quick crossed cuts, harder each time.',
    _claws,
    0.15,
    (t) => [
      _on(t, 'sword_slash', size: 1.1, tint: _bug, shake: 0.3),
      _on(t + 0.14, 'claw_light_white', size: 1.2, tint: _bug, shake: 0.3),
    ],
    stay: 0.1,
  ),
  _touch(
    'twin_sting',
    'Two stings, left and right.',
    _stings,
    0.15,
    (t) => [
      _on(
        t,
        'stab_heavy_white',
        size: 1.0,
        tint: _bug,
        shake: 0.3,
        eachHit: true,
      ),
      _on(t + 0.1, 'poison_hit', size: 0.6, up: 0.1, eachHit: true),
    ],
    gap: 0.32,
  ),
  _touch(
    'huge_horn',
    'Gets its horn under the other and heaves.',
    _stings,
    0.8,
    (t) => [
      _me(0.05, 'landing_dust', place: _aF, size: 1.3),
      _on(t, 'stab_heavy_white', size: 2.0, tint: _bug, shake: 0.8),
      _on(t + 0.08, 'critical_flash', size: 1.6),
      _on(t + 0.1, 'stomp_stones', place: _tF, size: 1.8, shake: 0.5),
    ],
    go: AttackGo.dash,
    wait: 0.25,
    stay: 0.1,
  ),
  _stand(
    'web_trap',
    'Thread on every way out: webs hang all round the other.',
    _spits,
    1.8,
    [
      _jet(0.3, 'web_shot', size: 1.2),
      _on(0.6, 'web_left', size: 1.6, lasts: 1.0),
      _on(
        0.75,
        'web_left',
        place: _tF,
        size: 1.2,
        up: 0.9,
        tint: _iron,
        lasts: 0.85,
      ),
    ],
    strike: 0.6,
    view: AttackView.target,
  ),

  // ---- Stone ----
  _send(
    'rock_toss',
    'Throws whatever lies about: one rock, in an arc.',
    _lashes,
    0.2,
    0.4,
    (c, t) => [
      _fly(c, 'fly_rock', 0.4, size: 1.0, tint: _stone, arc: 0.3),
      _on(t, 'blunt_heavy_white', size: 1.1, tint: _stone, shake: 0.4),
      _on(t + 0.05, 'landing_dust', place: _tF, size: 1.2),
    ],
  ),
  _stand(
    'wall_fall',
    'A good part of a wall comes down on the other.',
    _quakes,
    1.7,
    [
      _me(0.25, 'stomp_stones', place: _aF, size: 1.2, shake: 0.3),
      _on(0.45, 'rock_fall', place: _tF, size: 2.0, tint: _stone, lands: false),
      _on(0.8, 'blunt_heavy_white', size: 1.4, tint: _stone, shake: 0.7),
      _on(0.9, 'stun_stars', place: _tH, size: 0.8, lasts: 0.5),
    ],
    strike: 0.8,
    view: AttackView.target,
  ),
  _touch(
    'rolling_on',
    'Rolls at it in its own dust and goes through.',
    ['whirl', 'capSpin', 'bodySlam', 'attack'],
    0.25,
    (t) => [
      AttackStep(0.0, 'dust_devil', from: _aF, size: 1.2, lasts: 0.5),
      _on(t, 'blunt_heavy_white', size: 1.2, tint: _stone, shake: 0.5),
      _on(t, 'stomp_stones', place: _tF, size: 1.3),
    ],
    go: AttackGo.dash,
  ),
  _stand(
    'old_stone',
    'Old stones rise out of the ground round it and are thrown.',
    _quakes,
    1.8,
    [
      _me(0.15, 'stomp_stones', place: _aF, size: 1.6, shake: 0.4),
      _fly(0.5, 'fly_rock', 0.35, from: _aB, size: 1.3, tint: _stone, arc: 0.3),
      _fly(
        0.62,
        'fly_rock',
        0.35,
        from: _aB,
        size: 1.0,
        tint: _earth,
        arc: 0.5,
      ),
      _on(0.85, 'blunt_heavy_white', size: 1.4, tint: _stone, shake: 0.6),
      _on(0.97, 'vape_earth', place: _tF, size: 1.3, shake: 0.4),
    ],
    act: 0.5,
    strike: 0.85,
    view: AttackView.side,
  ),
  _stand(
    'grit_wind',
    'A wind full of grit gets up and does not stop.',
    _whirls,
    2.1,
    [
      _me(0.15, 'dust_devil', place: _aF, size: 1.4, lasts: 0.8),
      _over(0.5, 'sandstorm', size: 1.3, up: 0.2, lasts: 1.5),
    ],
    view: AttackView.side,
  ),

  // ---- Ghosts ----
  _stand(
    'cold_lick',
    'A tongue from nowhere drags up the other.',
    _threats,
    1.2,
    [
      _on(0.3, 'tongue_lick', size: 1.5, tint: _ghost, shake: 0.3),
      _on(0.6, 'vape_dark_small', size: 0.9),
    ],
    strike: 0.4,
    view: AttackView.target,
  ),
  _stand(
    'cold_grip',
    'Two hands out of nowhere close on the other.',
    _casts,
    1.6,
    [
      _me(0.15, 'vape_dark_small', size: 0.8),
      _on(0.35, 'hands_grab', size: 1.7, tint: _ghost),
      _on(0.55, 'vape_dark', size: 1.2, shake: 0.6),
    ],
    strike: 0.55,
    view: AttackView.target,
  ),
  _send(
    'hole_thrown',
    'A ball of dark, thrown; where it lands the light goes out.',
    _casts,
    0.6,
    0.4,
    (c, t) => [
      _me(c - 0.25, 'gather_in', place: _aM, size: 0.9, tint: _ghost),
      _fly(c, 'fly_orb', 0.4, size: 1.3, tint: _ghost),
      _on(t, 'vape_dark', size: 1.6, shake: 0.6),
      _on(t + 0.25, 'shadow_mist', size: 1.3, lands: true),
    ],
    wait: 0.15,
  ),
  _stand(
    'odd_light',
    'A small light bobs about the other\'s head; it follows it.',
    _casts,
    1.7,
    [
      AttackStep(
        0.25,
        'catch_wisp',
        from: _aH,
        to: _tH,
        along: (0.1, 1),
        travel: 0.5,
        arc: 0.25,
        size: 0.7,
        tint: _ice,
      ),
      AttackStep(
        0.75,
        'catch_wisp',
        from: _tH,
        to: _tB,
        along: (0, 1),
        travel: 0.3,
        arc: 0.6,
        size: 0.7,
        tint: _ice,
        lands: true,
      ),
      _on(1.0, 'confuse_swirl', place: _tH, size: 1.0, lasts: 0.6),
    ],
    strike: 0.75,
    view: AttackView.side,
  ),

  // ---- Old things ----
  _send(
    'old_breath',
    'A breath older than the hills: pale fire and crackle.',
    _spits,
    0.4,
    0.3,
    (c, t) => [
      _jet(c, 'fire_breath', size: 1.4, tint: _old, shake: 0.3),
      _on(
        t,
        'vape_lightning_small',
        place: _tF,
        size: 1.3,
        tint: _old,
        shake: 0.4,
      ),
      _on(t + 0.15, 'stun_stars', place: _tH, size: 0.8, lasts: 0.4),
    ],
  ),
  _touch(
    'old_rage',
    'Goes at it blind: cut, burst, fire, all at once.',
    _claws,
    0.8,
    (t) => [
      _me(0.0, 'roar_ring', place: _aM, size: 1.8, shake: 0.4),
      _on(t, 'claw_heavy_white', size: 1.7, tint: _old, shake: 0.7),
      _on(t + 0.15, 'blunt_heavy_white', size: 1.6, tint: _old, shake: 0.6),
      _on(t + 0.3, 'vape_fire', size: 1.6, tint: _old, shake: 0.7),
    ],
    wait: 0.4,
    stay: 0.2,
  ),

  // ---- The dark ----
  _touch(
    'sudden_teeth',
    'Teeth, out of nowhere.',
    _bites,
    0.25,
    (t) => [
      _on(t - 0.12, 'vape_dark_small', size: 0.9),
      _on(t, 'bite_light_white', size: 1.3, tint: _dark, shake: 0.4),
    ],
  ),
  _touch(
    'crunch_through',
    'Jaws shut right through it; something breaks.',
    _bites,
    0.65,
    (t) => [
      _on(t, 'bite_heavy_white', size: 1.8, tint: _dark, shake: 0.7),
      _on(t + 0.15, 'shield_break', size: 1.4),
      _on(t + 0.2, 'vape_dark_small', size: 1.2),
    ],
  ),
  _touch(
    'blind_side',
    'Is gone, and strikes from behind it.',
    _claws,
    0.3,
    (t) => [
      _me(0.05, 'teleport_out', place: _aF, size: 1.1, tint: _dark),
      _on(
        t - 0.1,
        'teleport_in',
        place: _tF,
        size: 1.1,
        tint: _dark,
        lands: false,
      ),
      _on(t, 'claw_heavy_white', size: 1.3, tint: _dark, shake: 0.5),
    ],
    go: AttackGo.dash,
    gone: (t) => (0.15, t - 0.12),
  ),

  // ---- Iron ----
  _touch(
    'gate_tail',
    'A tail like a gate swung into it: sparks and a ring.',
    _lashes,
    0.8,
    (t) => [
      _on(t - 0.05, 'whip_heavy_white', size: 2.0, tint: _iron, shake: 0.8),
      _on(t, 'parry_clang', size: 1.5),
      _on(t + 0.1, 'shield_break', size: 1.3),
    ],
    wait: 0.2,
  ),
  _touch(
    'plate_edge',
    'The edge of a plate, drawn straight down it.',
    _claws,
    0.45,
    (t) => [
      _on(t, 'heavy_slash', size: 1.5, tint: _iron, shake: 0.5),
      _on(t + 0.08, 'parry_clang', size: 0.9),
    ],
  ),
  _touch(
    'ringing_claws',
    'Claws that ring as they cut.',
    _claws,
    0.2,
    (t) => [
      _on(t, 'claw_light_white', size: 1.2, tint: _iron, shake: 0.35),
      _on(t + 0.05, 'parry_clang', size: 0.8, up: 0.1),
    ],
  ),

  // ---- When it has nothing else ----
  _touch(
    'flail',
    'Throws itself at it anyhow.',
    ['attack'],
    0.1,
    (t) => [
      _on(t, 'hit_spark', size: 1.3, shake: 0.4),
      _me(t + 0.1, 'hit_spark', size: 0.9),
    ],
    go: AttackGo.dash,
  ),
];

/// [attackLooks] by name.
final attackLooksByName = {for (final l in attackLooks) l.name: l};
