/// Where the wreck and racing effects sit on a car, and the pieces that
/// come off it in a wreck (its .glb's `extras.racing`, EXPORTS.md, Cars:
/// Racing seats and Cars: Parts that come off): named seats in vfx_kit's
/// racing-rig seat space (racing_rig.dart), each read from the finished
/// file itself (its nodes' points and its extras), as the fire seats are
/// (fire_seats.dart), so a game lays a racing rig on a car without
/// working out where its exhaust, tyres or low edges are.
///
/// A seat: its middle (`origin`) and its axes (`x` along it, `y` up, `z`
/// forward along a panel, out of a pipe, or the way things are thrown),
/// all in the file's axes (nose +Z, right side -X, metres), and its size
/// (`width` along x) to build the rig at.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart' show Vector3;
import 'package:vfx_kit/vfx_kit.dart' show racingRigs;

import 'fire_seats.dart' show FireSeatTree;

final _up = Vector3(0, 1, 0);

// (To a tenth of a millimetre: the file stays small.)
double _r(double v) => (v * 1e4).round() / 1e4;
List<double> _v(Vector3 v) => [_r(v.x), _r(v.y), _r(v.z)];

Vector3 _v3(Object? l) {
  final n = (l as List).cast<num>();
  return Vector3(n[0].toDouble(), n[1].toDouble(), n[2].toDouble());
}

Map<String, Object?> _seat(
  Vector3 origin,
  Vector3 x,
  Vector3 y,
  Vector3 z, {
  double? width,
  double? length,
  Map<String, Object?> more = const {},
}) => {
  'origin': _v(origin),
  'x': _v(x),
  'y': _v(y),
  'z': _v(z),
  'width': ?(width == null ? null : _r(width)),
  'length': ?(length == null ? null : _r(length)),
  for (final e in more.entries)
    e.key: e.value is double ? _r(e.value as double) : e.value,
};

/// A seat on the road at [at], things thrown back (the file's -Z), its x
/// to the car's [side] (1: its left, +X).
Map<String, Object?> _road(
  Vector3 at, {
  double side = 1,
  double? width,
  Map<String, Object?> more = const {},
}) => _seat(
  at,
  Vector3(side, 0, 0),
  _up,
  Vector3(0, 0, -1),
  width: width,
  more: more,
);

/// The middle of [pts].
Vector3 _mean(Iterable<Vector3> pts) {
  var m = Vector3.zero();
  var n = 0;
  for (final p in pts) {
    m += p;
    n++;
  }
  return n == 0 ? m : m / n.toDouble();
}

/// How each kind of tip points out: the rear tips back, a side exit out
/// of its side, a high stack up.
Vector3 _tipWay(String kind, List<Vector3> pts) => switch (kind) {
  'sideExit' => Vector3(_mean(pts).x < 0 ? -1 : 1, 0, 0),
  'highExit' => Vector3(0, 1, 0),
  _ => Vector3(0, 0, -1),
};

/// The exhaust's tips (the node `exhaust`): each one's mouth (the middle
/// of its end), the way the gas leaves it, and its size.
Map<String, Object?> _pipe(FireSeatTree tree, String kind) {
  if (kind == 'none') {
    return {'tips': <Object?>[], 'none': 'electric'};
  }
  final pts = tree.points(['exhaust']);
  if (pts.isEmpty) {
    // (A body with nowhere for a tip: no pipe is modelled.)
    return {'tips': <Object?>[], 'none': 'notModelled', 'kind': kind};
  }
  final e = _tipWay(kind, pts);
  final far = pts.map((p) => p.dot(e)).reduce(math.max);
  // (Its end: what lies within 4 cm of the farthest point out.)
  final end = [
    for (final p in pts)
      if (p.dot(e) > far - 0.04) p,
  ];
  // Twin tips: the end split either side of its middle.
  final groups = <List<Vector3>>[];
  if (kind == 'twin') {
    final mx = _mean(end).x;
    groups
      ..add([
        for (final p in end)
          if (p.x < mx) p,
      ])
      ..add([
        for (final p in end)
          if (p.x >= mx) p,
      ]);
  } else {
    groups.add(end);
  }
  return {
    'kind': kind,
    'tips': [
      for (final g in groups)
        if (g.isNotEmpty)
          () {
            final at = _mean(g);
            // (Across the tip: x level, to the right of its way out; a
            // stack's x runs across the car.)
            final x = e.y.abs() > 0.9
                ? Vector3(-1, 0, 0)
                : _up.cross(e).normalized();
            final y = e.cross(x).normalized();
            final r = g.map((p) => (p - at).length).reduce(math.max);
            return _seat(at, x, y, e, width: 2 * r, more: {'dir': _v(e)});
          }(),
    ],
  };
}

/// A low edge that drags on the road when the car is slammed or
/// bottoms out: the road under the middle of the lowest band of the
/// nodes called [of], sparks thrown back (z); x along a bumper's edge,
/// or out of the side for a sill ([along], [side] -1: the right, -X);
/// its `clearance`, how high the edge is off the road (as built, on its
/// wheels), `width` how wide the band is across the car, and a sill's
/// `length` along it.
Map<String, Object?>? _edge(
  FireSeatTree tree,
  List<String> of, {
  required bool along,
  double side = 1,
}) {
  final pts = tree.points(of);
  if (pts.isEmpty) return null;
  final low = pts.map((p) => p.y).reduce(math.min);
  final band = [
    for (final p in pts)
      if (p.y < low + 0.03) p,
  ];
  final mid = _mean(band);
  final xs = band.map((p) => p.x);
  final across = xs.reduce(math.max) - xs.reduce(math.min);
  if (along) {
    // (A sill or a skirt: its strip along the car; x out of its side,
    // `length` how far along the car it drags.)
    final zs = band.map((p) => p.z);
    return _road(
      Vector3(mid.x, 0, mid.z),
      side: side,
      // (At least a hand's width: a sill's lowest band can be a line.)
      width: math.max(across, 0.1),
      more: {
        'length': zs.reduce(math.max) - zs.reduce(math.min),
        'clearance': low,
      },
    );
  }
  return _road(
    Vector3(mid.x, 0, mid.z),
    width: across,
    more: {'clearance': low},
  );
}

/// What a piece coming off is made of: which debris flies where it
/// tears off (vfx_kit's `debrisRig(kind)`).
String _debrisOf(String part) => switch (part.split('.').first) {
  'bumper' => 'plastic',
  'headlight' || 'taillight' => 'glass',
  'mirror' => 'glass',
  _ => 'metal',
};

/// The order pieces come off in, first to go first: mirrors, lamps,
/// bumpers and weapons, the bonnet and the boot, the doors, the wheels.
int _orderOf(String part) => switch (part.split('.').first) {
  'mirror' => 1,
  'headlight' || 'taillight' => 2,
  'bumper' || 'exhaust' || 'weapon' => 3,
  'bonnet' || 'boot' => 4,
  'door' => 5,
  _ => 6,
};

/// An estimate of what [part] weighs (kg) from its size [s] (its bounds:
/// across, up, along), or, for a wheel, its tyre's [radius].
double _massOf(String part, Vector3 s, {double radius = 0}) {
  final k = part.split('.').first;
  double r1(double v) => (v * 10).round() / 10;
  return r1(switch (k) {
    'bumper' => 3 + 2.5 * s.x,
    'bonnet' || 'boot' => 9 * math.max(s.x * s.z, s.x * s.y),
    'door' => 14 * s.z * s.y,
    'headlight' || 'taillight' => 0.8 + 3 * s.x * s.y,
    'mirror' => 0.8,
    // (A gun and its mount: mostly air in its bounds. What is higher is
    // the thin stand that carries it over what is on a roof.)
    'weapon' =>
      18 + 160 * s.x * math.min(s.y, 0.6) * s.z + 12 * math.max(0.0, s.y - 0.6),
    // (A wheel: its rim and tyre, by size.)
    _ => 120 * radius * radius * (0.6 + 2.5 * s.x),
  });
}

/// The pieces that come off in a wreck: each part's nodes at the stage
/// it comes off (the damage part's `wrecked` nodes; a mirror's own nodes
/// out of its door's; a wheel's every tyre state), its estimated mass,
/// middle, size, the way it flies, its order and its debris.
Map<String, Object?> _breakOff(
  FireSeatTree tree,
  Map<String, Object?> extras,
  Vector3 middle,
) {
  final pieces = <Map<String, Object?>>[];
  void add(
    String id,
    List<String> nodes, {
    String? part,
    String? stage,
    String? looseOf,
    double? mass,
    double radius = 0,
  }) {
    final b = tree.box(nodes);
    if (b == null) return;
    final (lo, hi) = b;
    final at = (lo + hi) * 0.5, size = hi - lo;
    // (Out from the car's middle, and up: what tears off is thrown up
    // and away.)
    var flat = Vector3(at.x - middle.x, 0, at.z - middle.z);
    if (flat.length < 1e-6) flat = Vector3(0, 0, 1);
    flat.normalize();
    final out = (flat + Vector3(0, 0.6, 0)).normalized();
    final x = _up.cross(flat).normalized();
    pieces.add({
      'id': id,
      'part': ?part,
      'looseOf': ?looseOf,
      'stage': ?stage,
      'nodes': nodes,
      'order': _orderOf(id),
      'massKg': mass ?? _massOf(id, size, radius: radius),
      'centre': _v(at),
      'size': _v(size),
      'out': _v(out),
      'debris': _debrisOf(id),
      // Where it tears off: a vfx_kit `impact` seat (debrisRig).
      'impact': _seat(at, x, _up, flat),
    });
  }

  final damage = extras['damage'] as Map?;
  final parts = ((damage?['parts'] as Map?) ?? const {}).cast<String, Map>();
  final mirrors = <String, List<String>>{};
  for (final e in parts.entries) {
    final k = e.key.split('.').first;
    final wrecked = [
      ...?(((e.value['nodes'] as Map?)?['wrecked']) as List?)?.cast<String>(),
    ];
    // (An exhaust's broken-off pipes: the hidden loose nodes, each a
    // body of its own; the stub stays on the car.)
    if (e.value['loose'] case {'pieces': final List loose}) {
      for (final l in loose.cast<Map>()) {
        final node = l['node'] as String;
        add(
          node.replaceFirst('.loose', ''),
          [node],
          looseOf: e.key,
          stage: 'wrecked',
          mass: math.max(0.5, (l['massKg'] as num).toDouble()),
        );
      }
    }
    // (A door's mirror comes off on its own, before the door.)
    for (final n in wrecked) {
      if (n.startsWith('mirror.')) {
        final side = n.split('.')[1];
        (mirrors['mirror.$side'] ??= []).add(n);
      }
    }
    if (!const {
      'weapon',
      'bumper',
      'bonnet',
      'boot',
      'door',
      'headlight',
      'taillight',
    }.contains(k)) {
      continue;
    }
    final own = [
      for (final n in wrecked)
        if (!n.startsWith('mirror.')) n,
    ];
    if (own.isNotEmpty) add(e.key, own, part: e.key, stage: 'wrecked');
  }
  for (final e in mirrors.entries) {
    add(e.key, e.value, stage: 'wrecked');
  }
  final wheels = (((extras['tyres'] as Map?)?['wheels'] as Map?) ?? const {})
      .cast<String, Map>();
  for (final e in wheels.entries) {
    final names = [
      for (final l in ((e.value['nodes'] as Map?) ?? const {}).values)
        ...(l as List).cast<String>(),
    ];
    final r = (((e.value['radius'] as Map?)?['good']) as num?)?.toDouble();
    add('wheel.${e.key}', names, radius: r ?? 0.27);
  }
  pieces.sort((a, b) {
    final o = (a['order'] as int).compareTo(b['order'] as int);
    return o != 0 ? o : (a['id'] as String).compareTo(b['id'] as String);
  });
  return {
    'how':
        'take each piece\'s nodes off (keeping their place) and throw them '
        'as one body: massKg about centre along out, in order (1 first); '
        'show its part at stage first. A wheel: every tyre state node. '
        'looseOf (an exhaust\'s pipes): set that part to stage, then show '
        'these hidden nodes and throw them. '
        'debrisRig(debris) at impact (EXPORTS.md, Cars: Parts that come '
        'off)',
    'pieces': pieces,
  };
}

/// The racing seats of a car file: [tree] its nodes, [extras] its
/// extras (`bounds`, `fire`, `tyres`, `gameData`, `damage`), as written.
Map<String, Object?> carRacingSeats(
  FireSeatTree tree,
  Map<String, Object?> extras,
) {
  final bounds = extras['bounds'] as Map;
  final lo = _v3(bounds['min']), hi = _v3(bounds['max']);
  final fire = (extras['fire'] as Map)['seats'] as Map;
  final engine = fire['engine'] as Map;

  // ---- the panel smoke rises off: the bonnet (the fire's engine seat);
  // an engine shut in under the roof breathes out of its grille.
  Map<String, Object?> panel() {
    if (engine['underRoof'] != true) {
      return {
        for (final k in ['origin', 'x', 'y', 'z', 'width', 'length'])
          k: engine[k],
        'from': 'fire.seats.engine',
      };
    }
    final g = tree.box(['grille']);
    final front = fire['front'] as Map;
    final o = _v3(front['origin']);
    final w = (front['width'] as num).toDouble();
    return _seat(
      // (Up the face of the grille, where the steam comes through it.)
      g == null
          ? o + Vector3(0, 0.12, 0)
          : Vector3(o.x, o.y + math.min(0.12, (g.$2.y - g.$1.y) / 2), o.z),
      _v3(front['x']),
      _v3(front['y']),
      _v3(front['z']),
      width: w + 0.2,
      length: 0.16,
      more: {'from': 'grille', 'vent': true},
    );
  }

  // ---- the road under the engine: its sump, or the middle of its seat.
  final sump = tree.box(['chassis.sump']);
  final ez = _v3(engine['origin']).z;
  final under = _seat(
    Vector3(0, 0, sump == null ? ez : (sump.$1.z + sump.$2.z) / 2),
    Vector3(1, 0, 0),
    _up,
    Vector3(0, 0, 1),
    width: hi.x - lo.x,
    more: {if (sump != null) 'height': sump.$1.y},
  );

  // ---- each tyre's patch on the road.
  final wheels = ((extras['tyres'] as Map)['wheels'] as Map)
      .cast<String, Map>();
  final tyres = <String, Object?>{};
  for (final e in wheels.entries) {
    final hub = _v3(e.value['hub']);
    final rolling = ((e.value['rolling'] as Map?)?['good']) as String?;
    final b = rolling == null ? null : tree.box([rolling]);
    tyres[e.key] = _road(
      Vector3(hub.x, 0, hub.z),
      side: hub.x < 0 ? -1 : 1,
      width: b == null ? null : b.$2.x - b.$1.x,
      more: {'radius': ((e.value['radius'] as Map)['good'] as num).toDouble()},
    );
  }

  // ---- the low edges that drag.
  final scrape = <String, Object?>{
    // (A chin under the bumper is the lip that drags.)
    'frontLip': ?_edge(tree, [
      'bumper.front',
      'bumper.front.nose',
      'chin',
    ], along: false),
    'rearValance': ?_edge(tree, [
      'bumper.rear',
      'bumper.rear.tail',
    ], along: false),
    'sill.right': ?_edge(
      tree,
      ['sill.right', 'skirt.right'],
      along: true,
      side: -1,
    ),
    'sill.left': ?_edge(tree, ['sill.left', 'skirt.left'], along: true),
    'skidPlate': ?_edge(tree, ['chassis.skid'], along: false),
  };

  // ---- the ground under the car's middle, z to its nose.
  final middle = Vector3(0, 0, (lo.z + hi.z) / 2);
  final wreck = _seat(
    middle,
    Vector3(1, 0, 0),
    _up,
    Vector3(0, 0, 1),
    width: hi.x - lo.x,
    length: hi.z - lo.z,
    more: {'height': hi.y - lo.y},
  );

  final kind =
      (((extras['gameData'] as Map?)?['engine'] as Map?)?['exhaust']
          as String?) ??
      'stock';

  // The standard rigs for each seat (vfx_kit's racing rigs, written as
  // `<name>.racingrig.json` by the Effects export and the game pack):
  // every rig laid out for a seat is named `racing_rig_<seat>_...`, so
  // the file names the prefix, not the list (the same on every car).
  final rigs = {for (final r in racingRigs) r.seat: 'racing_rig_${r.seat}_'};
  assert(racingRigs.every((r) => r.name.startsWith(rigs[r.seat]!)));

  return {
    'space':
        'each seat: origin, and axes x (along it), y (up) and z (forward '
        'along a panel, out of a pipe, or the way things are thrown: back '
        'along the road), in the file\'s axes; a vfx_kit racing rig\'s '
        'card at (a, b, c) stands at origin + x*a + y*b + z*c',
    'seats': {
      'panel': panel(),
      'pipe': _pipe(tree, kind),
      'under': under,
      'tyre': tyres,
      'scrape': scrape,
      'wreck': wreck,
    },
    'breakOff': _breakOff(tree, extras, middle),
    'rigs': rigs,
    'rigFiles':
        'each seat\'s rigs: every <rigs[seat]>*.racingrig.json (format '
        'vfx-racing-rig/1), from the Effects export or a game pack\'s '
        'effects/ folder',
  };
}
