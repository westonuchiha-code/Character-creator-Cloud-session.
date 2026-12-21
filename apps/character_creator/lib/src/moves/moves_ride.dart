// Riding a board (ride_kit's rides: the skateboard), the moves that
// stand on a ride:
//
//  * standing on it: sideways across the deck, the left foot forward
//    over the front bolts, the knees soft, looking over the nose;
//  * pushing: the front foot turned along the deck, the body turned to
//    the nose, the back foot kicking the ground beside the board, back
//    along it and swinging forward again (a loop: the ride rolls on);
//  * cruising: rolling in the stance, lower, the weight rocking heel to
//    toe, the arms out;
//  * an ollie: a crouch, the back foot on the tail, the pop (the deck
//    tips up about its back wheels), the jump with the knees tucked as
//    the deck comes up level under the feet, the landing and the soak.
//
// On a snowboard (a bound stance class: one per board length) the feet
// are strapped into its bindings at their angles: pushing, the front
// foot stays in its binding and the body turns less, the free back foot
// skating on the snow beside the wider board; an ollie pops off the tail
// (the board tips up about its tail's end) with both feet bound in.
//
// The moves are written as where the soles go (on the deck or on the
// ground beside it), how far the legs reach and how the body is held;
// the legs are put on each figure (fitRide, from buildClip): the soles
// flat on the deck at the figure's own stance width (stance.dart in
// ride_kit: the figure's stance inside the deck's foot zones, centred
// between its bolts), the hips as high as the legs reach. Every stance
// class (decks with their bolts about as far apart) has its own clips:
// `rideStand` for the usual deck (s37), `rideStand_s80` for a longboard
// and so on ('_' before the class: '@' is a loadout's); a ride's .glb
// names its class. The numbers a game needs to
// put the ride under the figure (`rideFeet`) and to move the deck in an
// ollie (`rideBoard`) are in the clip's extras (glb_moves.dart:
// rideExtras).
//
// In the clips the ride lies along X, its nose at +X (the figure's
// left: a regular stance), its deck top at [rideDeckY] (a snowboard's
// bindings' plates at its class's `deckY`) and the middle of its bolts
// (bindings) under the root.
part of 'moves_remix.dart';

/// How high the deck's top is in the clips (metres): a game moves the
/// ride (or the figure) by the difference to its own deck.
const rideDeckY = 0.1;

/// The stance class the plain ride ids are made for (the usual deck).
const rideBaseStance = 's37';

/// The riding moves' kinds, in the order the Moves page lists them.
const rideKinds = ['rideStand', 'ridePush', 'rideCruise', 'rideOllie'];

/// What goes between a riding move and its stance class in its id
/// (`rideStand_s80`; '@' is kept for loadouts).
const rideStanceSep = '_';

/// The ride move id of [kind] for stance class [stance].
String rideMoveId(String kind, String stance) =>
    stance == rideBaseStance ? kind : '$kind$rideStanceSep$stance';

/// Every riding move's id: the plain ones (the usual deck), then each
/// other stance class's.
final List<String> rideIds = [
  for (final s in [
    rideBaseStance,
    for (final c in rideStances)
      if (c.id != rideBaseStance) c.id,
  ])
    for (final k in rideKinds) rideMoveId(k, s),
];

/// The plain riding moves (the usual deck), as the Moves page lists them.
const ridePlainIds = rideKinds;

// ------------------------------------------------------------ the moves

/// A figure on a deck: its stance (metres between the soles' middles),
/// its size (to the base figure), its legs' length (hip to ankle) and
/// the stance class.
typedef _RideFig = ({double w, double s, double l, RideStance c});

/// Where a sole goes: [x] along the ride (+ the nose), [y] up from the
/// deck's top (a foot on the deck: [deck]) or from the ground, [z]
/// across it (+ the toe side), the toes turned [yaw] degrees towards the
/// nose (0: straight across).
typedef _RideSole = ({double x, double y, double z, double yaw, bool deck});

/// One moment of a riding move: the body above the legs, how far each
/// leg reaches (a share of its length; the hips go as high as the leg
/// that needs them lowest lets them), where the hips are over the feet
/// ([hx] along the ride from the middle of the stance, [hz] across from
/// the deck's middle line; metres for the base figure), the soles, and
/// the deck's lift and tip (nose up, degrees, about its back wheels).
typedef _RideKey = ({
  Pose body,
  double extL,
  double extR,
  double hx,
  double hz,
  _RideSole l,
  _RideSole r,
  double lift,
  double pitch,
});

const _legKeys = <String, (double, double, double)>{
  'upperLegL': (0, 0, 0),
  'lowerLegL': (0, 0, 0),
  'footL': (0, 0, 0),
  'upperLegR': (0, 0, 0),
  'lowerLegR': (0, 0, 0),
  'footR': (0, 0, 0),
  // (keys the hips' place: fitRide sets it)
  'lift': (0, 0, 0),
};

_RideSole _onDeck(double x, double yaw, {double y = 0}) =>
    (x: x, y: y, z: 0, yaw: yaw, deck: true);

double _sin(double t, double period, [double phase = 0]) =>
    math.sin(2 * math.pi * t / period + phase);

/// A smooth step from 0 at [a] to 1 at [b].
double _step(double t, double a, double b) {
  if (t <= a) return 0;
  if (t >= b) return 1;
  final x = (t - a) / (b - a);
  return x * x * (3 - 2 * x);
}

/// [a] to [b] by [k].
double _to(double a, double b, double k) => a + (b - a) * k;

// Standing on it (loop): a slow breath and a sway along the deck.
const _standD = 3.0;
_RideKey _standAt(double t, _RideFig f) {
  final b = _sin(t, _standD);
  return (
    body: {
      ..._legKeys,
      'hips': (0, 16, 0),
      'spine': (6 + b, 0, 0),
      'chest': (2, 14, 0),
      'neck': (2, 14, 0),
      'head': (8, 32 + 4 * b, 0),
      'upperArmL': (4, 0, 17 + 2 * b),
      'upperArmR': (4, 0, -17 - 2 * b),
      'lowerArmL': (-12, 0, 0),
      'lowerArmR': (-12, 0, 0),
    },
    extL: 0.89 + 0.008 * b,
    extR: 0.89 + 0.008 * b,
    hx: 0.008 * b * f.s,
    hz: -0.01 * f.s,
    l: _onDeck(f.w / 2, 15),
    r: _onDeck(-f.w / 2, 5),
    lift: 0,
    pitch: 0,
  );
}

// Cruising (loop): lower in the stance, rocking heel to toe, arms out.
const _cruiseD = 2.4;
_RideKey _cruiseAt(double t, _RideFig f) {
  final a = _sin(t, _cruiseD), p = _sin(t, _cruiseD / 2);
  return (
    body: {
      ..._legKeys,
      'hips': (0, 18, 3 * a),
      'spine': (10, 0, 0),
      'chest': (3, 14 + 3 * a, 0),
      'neck': (2, 14, 0),
      'head': (8, 28, -2 * a),
      'upperArmL': (-6 + 6 * a, 0, 30 + 6 * a),
      'upperArmR': (8 - 6 * a, 0, -26 + 6 * a),
      'lowerArmL': (-22, 0, 0),
      'lowerArmR': (-18, 0, 0),
    },
    extL: 0.82 + 0.012 * p,
    extR: 0.82 + 0.012 * p,
    hx: 0.01 * _sin(t, _cruiseD, 1) * f.s,
    hz: (-0.01 + 0.012 * a) * f.s,
    l: _onDeck(f.w / 2, 15),
    r: _onDeck(-f.w / 2, 5),
    lift: 0,
    pitch: 0,
  );
}

// Pushing (loop): the back foot down on the ground beside the board
// for the first half (going back along it as the ride rolls on), then
// swinging forward to the front foot again.
const _pushD = 1.2, _pushDown = 0.5;

/// Where the hips are pushing (along the ride), and the pushing foot's
/// way on the ground: put down at [xa], pushed back to [xb] (as far as
/// the leg reaches), [z] beside the board.
({double hx, double xa, double xb, double z}) _pushPath(_RideFig f) {
  final hx = f.w / 2 - 0.12 * f.s;
  return (
    hx: hx,
    xa: f.w / 2 - 0.06 * f.s,
    xb: hx - 0.62 * f.l,
    // (Beside a snowboard: it is wider.)
    z: (f.c.bound ? 0.2 : 0.13) + 0.05 * f.s,
  );
}

_RideKey _pushAt(double t, _RideFig f) {
  final u = (t / _pushD) % 1;
  final p = _pushPath(f);
  final double x, y;
  if (u < _pushDown) {
    x = _to(p.xa, p.xb, u / _pushDown);
    y = 0;
  } else {
    final k = (u - _pushDown) / (1 - _pushDown);
    x = _to(p.xb, p.xa, _step(k, 0, 1));
    y = 0.08 * f.s * math.sin(math.pi * k);
  }
  final swing = math.sin(2 * math.pi * u);
  // (the front knee gives most as the foot goes back)
  final dip = 0.05 * math.sin(math.pi * math.min(1, u / _pushDown));
  // (Bound in, the front foot stays at its binding's angle: the hips
  // turn less towards the nose.)
  final bound = f.c.bound;
  return (
    body: {
      ..._legKeys,
      'hips': (0, bound ? 34 : 62, 0),
      'spine': (14, 0, 0),
      'chest': (4, bound ? 6 : -8, 0),
      'neck': (0, 0, 0),
      'head': (-4, 12, 0),
      'upperArmL': (-14 + 22 * swing, 0, 12),
      'upperArmR': (14 - 22 * swing, 0, -12),
      'lowerArmL': (-24, 0, 0),
      'lowerArmR': (-24, 0, 0),
    },
    extL: 0.88 - dip,
    extR: 0.985,
    hx: p.hx,
    hz: 0.05 * f.s,
    l: _onDeck(f.w / 2, bound ? 15 : 72),
    r: (x: x, y: y, z: p.z, yaw: bound ? 60 : 78, deck: false),
    lift: 0,
    pitch: 0,
  );
}

// The ollie (once): crouch with the back foot to the tail, pop, jump
// (the deck rising level under the feet), land, soak and stand.
const _ollieD = 1.4;
const _olliePop = 0.30, _ollieTipped = 0.36, _ollieLevel = 0.55;
const _ollieApex = 0.58, _ollieLand = 0.82;

/// The ollie's moments a game times sounds and the deck by (seconds).
const ollieTimes = {'pop': _olliePop, 'apex': _ollieApex, 'land': _ollieLand};

/// How high the deck goes in an ollie (base figure, metres).
const _ollieHeight = 0.3;

/// The deck's lift and tip at [t] in the ollie (metres, degrees nose
/// up), for a figure [s] times the base figure.
(double, double) ollieBoard(double t, double s, RideStance c) {
  final up = _step(t, _ollieTipped - 0.02, _ollieApex);
  final down = _step(t, _ollieApex, _ollieLand);
  final lift = _ollieHeight * s * (up - down);
  final tip = c.popDegrees * 0.97;
  final pitch = t < _ollieTipped
      ? tip * _step(t, _olliePop, _ollieTipped)
      : tip * (1 - _step(t, _ollieTipped, _ollieLevel));
  return (lift, pitch);
}

_RideKey _ollieAt(double t, _RideFig f) {
  final (lift, pitch) = ollieBoard(t, f.s, f.c);
  // The back foot to the tail and back again.
  // (as far as the legs reach: a small rider standing inside the bolts of
  // a long deck pops from short of its tail, the kick that much lower)
  // (Bound in, it stays in its binding.)
  final full = f.c.bound ? 0.0 : (f.c.widest - f.w) / 2 + f.c.tailBack;
  final shift = math.min(full, 0.17 * f.l);
  final tailX = -f.w / 2 - shift;
  final tailRise = full > 0 ? f.c.tailRise * shift / full : 0.0;
  final toTail = _step(t, 0.05, 0.25), back = _step(t, 0.62, 0.80);
  final k = toTail * (1 - back);
  final hop = f.c.bound
      ? 0.0
      : 0.025 * f.s * (math.sin(math.pi * _step(t, 0.05, 0.25)) * (1 - back)) +
            0.02 * f.s * math.sin(math.pi * back);
  final ext = switch (t) {
    < _olliePop => _to(0.89, 0.70, _step(t, 0, _olliePop)),
    < _ollieTipped + 0.02 => _to(0.70, 0.975, _step(t, _olliePop, 0.38)),
    < _ollieApex => _to(0.975, 0.74, _step(t, 0.38, _ollieApex)),
    < _ollieLand => _to(0.74, 0.8, _step(t, _ollieApex, _ollieLand)),
    < 0.95 => _to(0.8, 0.66, _step(t, _ollieLand, 0.95)),
    _ => _to(0.66, 0.89, _step(t, 0.95, _ollieD)),
  };
  final crouch = switch (t) {
    < _olliePop => _step(t, 0, _olliePop),
    < 0.42 => 1 - _step(t, _olliePop, 0.4) * 0.7,
    < _ollieApex => 0.3 + 0.5 * _step(t, 0.42, _ollieApex),
    < _ollieLand => 0.8 - 0.3 * _step(t, _ollieApex, _ollieLand),
    < 0.95 => 0.5 + 0.5 * _step(t, _ollieLand, 0.95),
    _ => 1 - _step(t, 0.95, _ollieD),
  };
  final up = _step(t, _olliePop, 0.4) * (1 - _step(t, 0.9, _ollieD));
  final out = _step(t, 0.36, _ollieApex) * (1 - _step(t, 0.95, _ollieD));
  final frontYaw = f.c.bound
      ? 15.0
      : 15 + 20 * _step(t, _olliePop, 0.4) * (1 - back);
  return (
    body: {
      ..._legKeys,
      'hips': (0, 16, 0),
      'spine': (6 + 20 * crouch, 0, 0),
      'chest': (2 + 6 * crouch, 14, 0),
      'neck': (2 - 6 * crouch, 14, 0),
      'head': (8 - 12 * crouch, 32, 0),
      'upperArmL': (
        12 * crouch * (1 - up) - 30 * up + 18 * out,
        0,
        17 + 10 * crouch + 30 * out,
      ),
      'upperArmR': (
        12 * crouch * (1 - up) - 30 * up + 18 * out,
        0,
        -17 - 10 * crouch - 30 * out,
      ),
      'lowerArmL': (-14 - 16 * up, 0, 0),
      'lowerArmR': (-14 - 16 * up, 0, 0),
    },
    extL: ext,
    extR: ext,
    hx: -0.025 * f.s * crouch * (1 - out),
    hz: (-0.01 - 0.02 * crouch) * f.s,
    l: _onDeck(f.w / 2, frontYaw),
    r: _onDeck(
      _to(-f.w / 2, tailX, k),
      f.c.bound ? 5 : 5 + 10 * k,
      y: tailRise * k + hop,
    ),
    lift: lift,
    pitch: pitch,
  );
}

typedef _RideMoveDef = ({
  String label,
  double d,
  bool loop,
  _RideKey Function(double t, _RideFig f) at,
});

final _rideDefs = <String, _RideMoveDef>{
  'rideStand': (
    label: 'Stand on a board (loop)',
    d: _standD,
    loop: true,
    at: _standAt,
  ),
  'ridePush': (
    label: 'Push a board along (loop; the ride rolls on)',
    d: _pushD,
    loop: true,
    at: _pushAt,
  ),
  'rideCruise': (
    label: 'Cruise on a board (loop)',
    d: _cruiseD,
    loop: true,
    at: _cruiseAt,
  ),
  'rideOllie': (
    label: 'Ollie on a board (once; the deck jumps too)',
    d: _ollieD,
    loop: false,
    at: _ollieAt,
  ),
};

/// The kind and stance class of riding move [id] (null: not one).
(String, RideStance)? rideMoveOf(String id) {
  final at = id.lastIndexOf(rideStanceSep);
  final kind = at < 0 ? id : id.substring(0, at);
  if (!_rideDefs.containsKey(kind)) return null;
  final c = stanceById(at < 0 ? rideBaseStance : id.substring(at + 1));
  return c == null ? null : (kind, c);
}

/// The base figure on the base deck (what the body's keys are read from:
/// the legs are put on each figure).
_RideFig _baseFig(RideStance c) =>
    (w: c.stanceFor(0.45), s: 1.0, l: 0.72, c: c);

final rideMoves = <Move>[
  for (final id in rideIds)
    () {
      final (kind, c) = rideMoveOf(id)!;
      final def = _rideDefs[kind]!;
      final label = c.id == rideBaseStance
          ? def.label
          : c.bound
          ? '${def.label}, snowboard ${c.boardLength!.toStringAsFixed(2)} m'
          : '${def.label}, ${c.shapes.join('/')} decks';
      return _bake(
        id,
        label,
        def.d,
        (t) => def.at(t, _baseFig(c)).body,
        loop: def.loop,
        fps: _rideFps,
        grounded: false,
      );
    }(),
];

/// Keys a second the riding moves are written at (the export's: the
/// soles are put on the deck at every key).
const _rideFps = 30;

// ------------------------------------------------- put on each figure

/// What a riding clip stands on, on the figure it was built for (metres,
/// the clip's axes: the ride along X, its nose at +X, its deck's top at
/// [rideDeckY], the middle of its bolts under the root): the stance
/// class, the figure's stance width, its size, where each sole goes at a
/// time ([soles]: the point, and whether it is on the deck) and where
/// the sole's middle is in its foot's own axes ([contact]).
class RideFit {
  RideFit(
    this.kind,
    this.stance,
    this.width,
    this.scale,
    this.leg,
    this.contact,
    this.soles, [
    this.foot,
  ]);
  final String kind;
  final RideStance stance;
  final double width, scale, leg;
  final Map<String, Vector3> contact;
  final Map<String, (Vector3, bool)> Function(double t) soles;

  /// On a snowboard: the figure's shoe, as its bindings are fitted to it
  /// (ride_kit's `rideFootOf`; null when the rig's character is unknown).
  final RideFoot? foot;

  /// Where the soles' middles are standing on the deck (the start of
  /// every riding clip): a game lines the ride's foot points up with
  /// them.
  Vector3 get front => Vector3(width / 2, stance.deckY, 0);
  Vector3 get back => Vector3(-width / 2, stance.deckY, 0);

  /// The deck's lift and tip at [t] (ollie; others: none).
  (double, double) board(double t) =>
      kind == 'rideOllie' ? ollieBoard(t, scale, stance) : (0.0, 0.0);
}

final _rideFits = Expando<RideFit>();

/// The character a rig is of (set by whoever makes the rig from a
/// character: the stage, a .glb export), so a riding move on a snowboard
/// can give the shoe its bindings are fitted to ([RideFit.foot]).
final rigSpecs = Expando<FacetSpec>();

/// The ride [fitRide] put [clip] on, if it is a riding move's.
RideFit? rideFitOf(AnimationClip clip) => _rideFits[clip];

/// A point on the deck (the clip's axes) moved with the deck lifted
/// [lift] and tipped [pitch] degrees nose up about its back wheels (a
/// snowboard: about its tail's end, `pivotBack` behind the back foot).
Vector3 rideDeckPoint(Vector3 p, double lift, double pitch, RideStance c) {
  if (pitch == 0) return p + Vector3(0, lift, 0);
  final a = pitch * math.pi / 180;
  final px = -c.widest / 2 - c.pivotBack, py = 0.0;
  final dx = p.x - px, dy = p.y - py;
  return Vector3(
    px + dx * math.cos(a) - dy * math.sin(a),
    py + dx * math.sin(a) + dy * math.cos(a) + lift,
    p.z,
  );
}

/// Puts the legs of riding move [id]'s [clip] on figure [c]: the soles
/// flat on the deck (or the ground) where the move puts them, at the
/// figure's own stance, the hips as high as the legs reach. Other moves:
/// nothing.
void fitRide(String id, Character c, AnimationClip clip) {
  final which = rideMoveOf(id);
  if (which == null) return;
  final (kind, stance) = which;
  final def = _rideDefs[kind]!;
  final j = c.joints;
  if (_chains.values.any((ch) => j[ch.$2] == null || j[ch.$4] == null)) {
    return;
  }
  Channel? rot(String name) {
    for (final ch in clip.channels) {
      if (ch.target == j[name] && ch.path == AnimPath.rotation) return ch;
    }
    return null;
  }

  final hips = j['hips']!;
  Channel? travel;
  for (final ch in clip.channels) {
    if (ch.target == hips && ch.path == AnimPath.translation) travel = ch;
  }
  if (travel == null) return;
  final was = {for (final e in j.entries) e.key: e.value.rotation.clone()};
  final at = hips.position.clone();

  // The figure: its legs, its own stance, the sole under each foot.
  restPose(c);
  final rest = _climbWorlds(c.root);
  Vector3 p(String n) => rest[n]!.getTranslation();
  double len(String a, String b) => (p(b) - p(a)).length;
  final legs = {
    'footL': len('upperLegL', 'lowerLegL') + len('lowerLegL', 'footL'),
    'footR': len('upperLegR', 'lowerLegR') + len('lowerLegR', 'footR'),
  };
  final leg = (legs['footL']! + legs['footR']!) / 2;
  final s = c.hipsY / _hipsUp;
  final fig = (w: stance.stanceFor(0.62 * leg), s: s, l: leg, c: stance);
  final contact = <String, Vector3>{};
  final restTurn = <String, Quaternion>{};
  for (final foot in ['footL', 'footR']) {
    final m = rest[foot]!;
    final ankle = m.getTranslation();
    final k = ankle.y / _ankleUp;
    final sole = Vector3(ankle.x, 0, ankle.z + 0.08 * k);
    contact[foot] = Matrix4.inverted(m).transformed3(sole);
    restTurn[foot] = _rotOf(m);
  }

  Map<String, (Vector3, bool)> soles(double t) {
    final key = def.at(t, fig);
    Vector3 place(_RideSole o) => o.deck
        ? rideDeckPoint(
            Vector3(o.x, stance.deckY + o.y, o.z),
            key.lift,
            key.pitch,
            stance,
          )
        : Vector3(o.x, o.y, o.z);
    return {
      'footL': (place(key.l), key.l.deck),
      'footR': (place(key.r), key.r.deck),
    };
  }

  final spec = rigSpecs[c];
  _rideFits[clip] = RideFit(
    kind,
    stance,
    fig.w,
    s,
    leg,
    contact,
    soles,
    stance.bound && spec != null ? rideFootOf(spec) : null,
  );

  final chans = {
    for (final foot in ['footL', 'footR'])
      foot: (
        rot(_chains[foot]!.$2),
        rot(_chains[foot]!.$3),
        rot(_chains[foot]!.$4),
      ),
  };
  final times = travel.times;
  final n = times.length;
  for (var i = 0; i < n; i++) {
    if (clip.loop && i == n - 1) {
      for (final (a, b, e) in chans.values) {
        for (final ch in [a, b, e]) {
          ch?.values.setAll(i * 4, ch.values.sublist(0, 4));
        }
      }
      travel.values.setAll(i * 3, travel.values.sublist(0, 3));
      continue;
    }
    final t = times[i];
    final key = def.at(t, fig);
    final pitch = key.pitch * math.pi / 180;
    final sole = soles(t);
    // How each foot turns: flat on the deck (tipped with it), its toes
    // turned towards the nose.
    final turn = <String, Quaternion>{};
    final ankle = <String, Vector3>{};
    for (final foot in ['footL', 'footR']) {
      final o = foot == 'footL' ? key.l : key.r;
      final q =
          (o.deck
                    ? Quaternion.axisAngle(Vector3(0, 0, 1), pitch)
                    : Quaternion.identity()) *
                Quaternion.axisAngle(Vector3(0, 1, 0), o.yaw * math.pi / 180) *
                restTurn[foot]!
            ..normalize();
      turn[foot] = q;
      ankle[foot] = sole[foot]!.$1 - _turnBy(q, contact[foot]!);
    }
    // The hips over the feet, as high as the legs reach.
    restPose(c);
    hips.position = Vector3.zero();
    clip.apply(t);
    hips.position = Vector3.zero();
    final w0 = _climbWorlds(c.root);
    final hx = key.hx, hz = key.hz;
    var hy = double.infinity;
    for (final foot in ['footL', 'footR']) {
      final o = w0[_chains[foot]!.$2]!.getTranslation();
      final a = ankle[foot]!;
      final reach = (foot == 'footL' ? key.extL : key.extR) * legs[foot]!;
      final dx = hx + o.x - a.x, dz = hz + o.z - a.z;
      final up = math.sqrt(math.max(0, reach * reach - dx * dx - dz * dz));
      hy = math.min(hy, a.y - o.y + up);
    }
    travel.values.setAll(i * 3, [hx, hy, hz]);
    // Each leg bent to put its ankle there (sent again by what it missed:
    // the bones do not lie quite in one plane).
    final aim = <String, Vector3>{};
    for (var pass = 0; pass < 5; pass++) {
      restPose(c);
      clip.apply(t);
      final w = _climbWorlds(c.root);
      for (final foot in ['footL', 'footR']) {
        final ch = _chains[foot]!;
        final (cu, cl, ce) = chans[foot]!;
        if (cu == null || cl == null || ce == null) continue;
        final end = ankle[foot]!;
        final got = w[ch.$4]!.getTranslation();
        if (pass > 0 && (end - got).length < 0.0003) continue;
        final to = pass == 0 ? end : aim[foot]! + (end - got);
        aim[foot] = to;
        final solved = _bend(w, ch, to);
        if (solved == null) continue;
        final (up, low, lowWorld) = solved;
        _putQ(cu, i, up, 1);
        _putQ(cl, i, low, 1);
        _putQ(ce, i, (lowWorld.conjugated() * turn[foot]!)..normalize(), 1);
      }
    }
  }
  for (final e in was.entries) {
    j[e.key]!.rotation = e.value;
  }
  hips.position = at;
}

/// A riding clip's numbers for a game (EXPORTS.md, "Riding"): the
/// stance class, where the soles stand on the deck (`rideFeet`), how the
/// ride goes under the figure, the speed a push rolls it at and, for an
/// ollie, the deck's lift and tip at each frame and its moments.
Map<String, Object>? rideExtras(AnimationClip clip, List<double> times) {
  final f = _rideFits[clip];
  if (f == null) return null;
  double r(double v) => (v * 10000).round() / 10000;
  List<double> v3(Vector3 v) => [r(v.x), r(v.y), r(v.z)];
  final out = <String, Object>{
    'rideStance': f.stance.id,
    'rideShapes': f.stance.shapes,
    'rideFeet': {'front': v3(f.front), 'back': v3(f.back)},
    'rideDeckY': f.stance.deckY,
    'rideTurnDegrees': 90,
    // (A snowboard's: the feet strapped in at its bindings.)
    if (f.stance.bound) 'rideBound': true,
    // (The shoe its bindings are fitted to: ride_kit's RideFoot.)
    if (f.foot case final foot?) 'rideFoot': foot.toJson(),
  };
  if (f.kind == 'ridePush') {
    final p = _pushPath((w: f.width, s: f.scale, l: f.leg, c: f.stance));
    out['rideSpeed'] = r((p.xa - p.xb) / (_pushD * _pushDown));
  }
  if (f.kind == 'rideOllie') {
    out['rideBoard'] = {
      'pivot': f.stance.bound ? 'tail' : 'backWheels',
      if (f.stance.bound) 'pivotBack': r(f.stance.pivotBack),
      'lift': [for (final t in times) r(f.board(t).$1)],
      'pitch': [for (final t in times) r(f.board(t).$2)],
    };
    out['rideEvents'] = ollieTimes;
  }
  return out;
}
