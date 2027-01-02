/// The objects a room can hold: blocky furniture built in code (after
/// Puppet Stage's props), each with its footprint on the grid and its
/// logic tags (what it is and what it does).
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import 'apartment_objects.dart';
import 'arcade_objects.dart';
import 'audio_objects.dart';
import 'money_objects.dart';
import 'cookie_objects.dart';
import 'cheese_objects.dart';
import 'food_objects.dart';
import 'candy_objects.dart';
import 'catch_things.dart' show catchObjects;
import 'vape_pack_objects.dart';
import 'bakery_objects.dart';
import 'adventure_props.dart';
import 'bunker_props.dart';
import 'range_props.dart';
import 'real_home.dart';
import 'real_lab.dart';
import 'real_store.dart';
import 'grave_props.dart';
import 'hall_props.dart';
import 'lab_props.dart';
import 'rail_props.dart';
import 'road_signs.dart';
import 'shore_props.dart';
import 'school_props.dart' show schoolObjects;
import 'inn_props.dart';
import 'tavern_props.dart';
import 'town_square_props.dart';
import 'workshop_props.dart';
import 'nature_objects.dart';
import 'village_props.dart';
import 'wasteland_props.dart';
import 'wasteland_camp.dart';
import 'dungeon_objects.dart';
import 'dungeon_workings.dart';
import 'tobacco_objects.dart';
import 'soda_objects.dart';
import 'tape_objects.dart';
import 'lighter_objects.dart';
import 'ashtray_objects.dart';
import 'storage_objects.dart';
import 'vinyl_objects.dart';
import 'cleartech_objects.dart';
import 'vintage_objects.dart';
import 'home_objects.dart';
import 'office_objects.dart';
import 'town_objects.dart';
import 'street_objects.dart';
import 'decal_objects.dart';
import 'design.dart' show PlacedObject, RoomLamps;
import 'garage_objects.dart';
import 'handheld_objects.dart';
import 'kitchen_objects.dart';
import 'logic_objects.dart';
import 'ob_boombox_object.dart';
import 'pond_objects.dart';
import 'platforms.dart' show isPlatformType, platformObjectType;
import 'room_cars.dart' show carObjectType, isCarType;
import 'room_items.dart' show isItemType, itemObjectType;
import 'ride_objects.dart';
import 'skater_objects.dart';

/// A place to sit: where the hips go ([x], [y], [z], in the object's own
/// space, metres) and the way the sitter faces ([facing]: radians about
/// +y, 0 is +z, the object's front).
class SeatSpot {
  const SeatSpot(this.x, this.y, this.z, {this.facing = 0, this.part});
  final double x, y, z, facing;

  /// The moving part it rides on (a ride's: a horse, a plane; null: the
  /// body). [x], [y], [z] are in the object's space with every part at
  /// rest.
  final String? part;

  Map<String, Object?> toJson() => {
    'at': [x, y, z],
    'facing': facing,
    'part': ?part,
  };
}

/// A ride's own data, for games (exported as the `ride` tag): its
/// [kind] (`bumper`: a free car on a rink; `track`: a car that follows
/// track pieces; `spin`: a ride turning round its middle; `piece`: a
/// piece of track or lane), its [speed] (metres a second along its path
/// while running) and wheels' [wheelRadius], its swept [sweep] radius
/// (metres from its middle a game keeps clear), a bumper's [collide]
/// radius, where a track car's [guides] are (front and back, [x, z]:
/// sample the path there to turn it), and a piece's centreline [path]
/// (object space, [x, y, z] metres, from one end to the other; `y` the
/// rail or lane top) with its [gauge] (metres between rails or lane
/// walls) and the kind of track ([track]: `rail` or `lane`). The moving
/// parts and how they move (turns a minute, bob height) are exported
/// with it from the shape's [Movable]s.
class RideTag {
  const RideTag(
    this.kind, {
    this.speed,
    this.wheelRadius,
    this.sweep,
    this.collide,
    this.guides = const [],
    this.path = const [],
    this.gauge,
    this.track,
    this.lights,
  });
  final String kind;

  /// Its strings of bulbs that play patterns while it runs.
  final RideLights? lights;
  final double? speed, wheelRadius, sweep, collide, gauge;
  final List<(double, double)> guides;
  final List<(double, double, double)> path;
  final String? track;

  Map<String, Object?> toJson() => {
    'kind': kind,
    'speed': ?speed,
    'wheelRadius': ?wheelRadius,
    'sweep': ?sweep,
    'collide': ?collide,
    'track': ?track,
    'gauge': ?gauge,
    if (guides.isNotEmpty)
      'guides': [
        for (final (x, z) in guides) [x, z],
      ],
    if (path.isNotEmpty)
      'path': [
        for (final (x, y, z) in path) [_r4(x), _r4(y), _r4(z)],
      ],
    if (lights != null) 'lights': lights!.toJson(),
  };
}

/// One of a ride's bulb patterns: a step every [step] seconds, and
/// whether a bulb is lit at step `n` ([lit]: `n`, its string, its bulb,
/// the lights).
class LightPattern {
  const LightPattern(this.step, this.lit);
  final double step;
  final bool Function(int n, int string, int bulb, RideLights l) lit;
}

/// A ride's marquee bulbs, old incandescent ones: [strings] strings of
/// [bulbs] (bulb 0 nearest the middle), each bulb a part
/// `bulb<string>_<bulb>` whose extras carry `string` and `bulb`, wired
/// in [circuits] interleaved circuits (bulb b on circuit b mod
/// [circuits]). Running, they play [patterns] in turn, [cycle] seconds
/// each, the last [gap] seconds of each dark; off, all dim. [wear]
/// picks from [seed] the bulbs on their last legs.
class RideLights {
  const RideLights({
    required this.strings,
    required this.bulbs,
    this.circuits = 4,
    this.cycle = 8,
    this.gap = 0.3,
    this.offset = 1,
    this.patterns = const [
      'chaseOut',
      'chaseIn',
      'alternate',
      'fill',
      'flash',
      'twinkle',
      'armChase',
    ],
    this.seed = 1,
  });
  final int strings, bulbs, circuits, offset, seed;
  final double cycle, gap;
  final List<String> patterns;

  /// The patterns by name (a new one is one more entry). With
  /// m = n - string · offset (each string [offset] steps behind the one
  /// before): `chaseOut` (0.12 s) lights one circuit, running hub to
  /// tip (b - m mod circuits = 0); `chaseIn` the same tip to hub
  /// (b + m mod circuits = 0); `alternate` (0.4 s) odd and even bulbs
  /// in turn (b + m mod 2 = 0); `fill` (0.09 s) lights them one by one
  /// out to the tip, then all dark three steps (k = m mod (bulbs + 3):
  /// lit while k < bulbs and b <= k); `flash` (0.5 s) all on and off
  /// together (n mod 2 = 0); `twinkle` (0.1 s) each bulb on or off at
  /// random every 1-3 steps of its own; `armChase` (0.3 s) one whole
  /// string at a time round the ride (n mod strings = string).
  static final Map<String, LightPattern> patternRules = {
    'chaseOut': LightPattern(
      0.12,
      (n, s, b, l) => (b - (n - s * l.offset)) % l.circuits == 0,
    ),
    'chaseIn': LightPattern(
      0.12,
      (n, s, b, l) => (b + n - s * l.offset) % l.circuits == 0,
    ),
    'alternate': LightPattern(
      0.4,
      (n, s, b, l) => (b + n - s * l.offset) % 2 == 0,
    ),
    'fill': LightPattern(0.09, (n, s, b, l) {
      final k = (n - s * l.offset) % (l.bulbs + 3);
      return k < l.bulbs && b <= k;
    }),
    'flash': LightPattern(0.5, (n, s, b, l) => n % 2 == 0),
    'twinkle': LightPattern(0.1, (n, s, b, l) {
      final id = s * l.bulbs + b;
      return l.roll(id, n ~/ (1 + l.roll(id, 0, 7) % 3), 8) < 50;
    }),
    'armChase': LightPattern(0.3, (n, s, b, l) => n % l.strings == s),
  };

  static final _wears = <(int, int, int), RideWear>{};

  /// Its worn bulbs, the same for every [seed] (ids: string · [bulbs] +
  /// bulb), none in two sets: about 4% dead (never light), one in twelve
  /// tired (flicker in bursts), one in ten dim (about 60%, warmer), one
  /// stuck on (lit all the while it runs, whatever the pattern).
  RideWear get wear => _wears[(seed, strings, bulbs)] ??= () {
    final n = strings * bulbs;
    var x = seed;
    int next(int m) {
      x = (x * 1103515245 + 12345) & 0x7fffffff;
      return (x >> 8) % m;
    }

    final order = [for (var i = 0; i < n; i++) i];
    for (var i = n - 1; i > 0; i--) {
      final k = next(i + 1);
      final o = order[i];
      order[i] = order[k];
      order[k] = o;
    }
    var at = 0;
    Set<int> take(int c) => order.sublist(at, at += c).toSet();
    return RideWear(
      dead: take(math.max(1, (n * 0.04).round())),
      tired: take(math.max(1, n ~/ 12)),
      dim: take(math.max(1, n ~/ 10)),
      stuck: take(1),
    );
  }();

  /// A hash of [a], [b], [c] and the seed, 0-99.
  int roll(int a, int b, int c) {
    var h = seed * 73856093 ^ a * 19349663 ^ b * 83492791 ^ c * 2654435761;
    h = (h ^ (h >> 13)) * 1274126177;
    return ((h ^ (h >> 16)) & 0x7fffffff) % 100;
  }

  /// Whether bulb [bulb] of string [string] is lit [t] seconds into
  /// running: pattern floor(t / cycle) mod its count, at step
  /// n = floor((t mod cycle) / its step), dark in the cycle's last [gap]
  /// seconds. A dead bulb never lights, the stuck one always does. A
  /// tired one, in each 4 s, has a burst starting 0-2 s in and lasting
  /// 1-3 s: in it, off in about half its 0.05 s slices (uneven dips of
  /// 50-150 ms); out of it, on a step in three it catches late (dark
  /// for the first third of the step).
  bool on(int string, int bulb, double t) {
    final id = string * bulbs + bulb;
    final w = wear;
    if (w.dead.contains(id)) return false;
    if (w.stuck.contains(id)) return true;
    final into = t % cycle;
    if (into >= cycle - gap) return false;
    final p = patternRules[patterns[(t / cycle).floor() % patterns.length]];
    if (p == null) return true;
    final f = into / p.step, n = f.floor();
    if (!p.lit(n, string, bulb, this)) return false;
    if (!w.tired.contains(id)) return true;
    final k = (t / 4).floor();
    final start = k * 4 + roll(id, k, 3) / 50;
    if (t >= start && t < start + 1 + roll(id, k, 4) / 50) {
      return roll(id, (t / 0.05).floor(), 5) >= 50;
    }
    return !(roll(id, n + (t / cycle).floor() * 997, 2) < 33 && f - n < 0.34);
  }

  String _name(int id) => 'bulb${id ~/ bulbs}_${id % bulbs}';

  List<String> _names(Set<int> ids) => [
    for (final i in ids.toList()..sort()) _name(i),
  ];

  Map<String, Object?> toJson() => {
    'strings': strings,
    'bulbs': bulbs,
    'circuits': circuits,
    'cycle': cycle,
    'gap': gap,
    'offset': offset,
    'patterns': [
      for (final p in patterns) {'name': p, 'step': patternRules[p]?.step},
    ],
    'seed': seed,
    'dead': _names(wear.dead),
    'tired': _names(wear.tired),
    'dim': _names(wear.dim),
    'stuck': _names(wear.stuck),
  };
}

/// A ride's worn bulbs by id (string · bulbs + bulb): [RideLights.wear].
class RideWear {
  const RideWear({
    required this.dead,
    required this.tired,
    required this.dim,
    required this.stuck,
  });
  final Set<int> dead, tired, dim, stuck;
}

double _r4(double v) => (v * 1e4).roundToDouble() / 1e4;

/// A light: where it glows from (object space), its colour and reach,
/// how strong it is ([power] times a lamp's: a floodlight high on a
/// mast, whose pool still shows on the ground under it), and its beam
/// ([beam] degrees from straight down to its edge; 0: it shines all
/// round, as a lamp does). A beamed light throws its light down in a
/// cone: [beamGain] times as strong inside it, fading to its spill
/// ([beamSpill]) over the few degrees round its edge, so its pool on
/// the ground has a shape and an edge.
class LightTag {
  const LightTag(
    this.x,
    this.y,
    this.z, {
    this.colour = 0xFFFFE8B0,
    this.range = 4,
    this.power = 1,
    this.beam = 0,
  });
  final double x, y, z, range, power, beam;
  final int colour;

  /// It in a room whose lamps are [lamps].
  LightTag inRoom(RoomLamps lamps) => lamps.brightness == 1 && lamps.reach == 1
      ? this
      : LightTag(
          x,
          y,
          z,
          colour: colour,
          range: range * lamps.reach,
          power: power * lamps.brightness,
          beam: beam,
        );

  /// How much stronger a beamed light is inside its beam than the same
  /// light shining all round.
  static const beamGain = 2.3;

  /// What a beamed light still throws outside its beam (the walls
  /// beside it, the ground far off): this much of the same light
  /// shining all round.
  static const beamSpill = 0.5;

  /// How strongly it lights a point [down] below it (the cosine of the
  /// angle from straight down to the point: 1 right under it): 1 all
  /// round with no beam; with one, [beamGain] inside it, fading to
  /// [beamSpill] from 8 degrees inside its edge to 4 degrees past it.
  double beamAt(double down) {
    if (beam <= 0) return 1;
    final inner = math.cos((beam - 8) * math.pi / 180);
    final outer = math.cos((beam + 4) * math.pi / 180);
    final t = ((down - outer) / (inner - outer)).clamp(0.0, 1.0);
    return beamSpill + (beamGain - beamSpill) * t * t * (3 - 2 * t);
  }

  Map<String, Object?> toJson() => {
    'glow': [x, y, z],
    'colour':
        '#${(colour & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
    'range': range,
    if (power != 1) 'power': power,
    if (beam > 0) 'beam': beam,
  };
}

/// What an object is and does. The tag names (as saved and exported):
/// `light` (on/off, glows when on), `seat` (sit spots), `surface` (things
/// can stand on it, its top at [surfaceTop]), `container` (opens: the
/// moving part [container]; holds contents), `swap` (a second look),
/// `sound` (plays its sound [sound] when used: an arcade's blips),
/// `trigger` (a switch, button, lever or key: used, it acts on what it
/// links to), `readable` (it has text: a sign, a book, a poster, a note),
/// `storage` (holds contents, nothing opens on it: a fridge), `afloat`
/// (over a lake or a river it stands on the water, its y = 0 [afloat]
/// metres under the surface: a boat, a jetty whose piles reach down into
/// the water; on land it stands on the ground as anything does). Doors
/// are the openings' (`door`).
///
/// Its [states] are the values its state can take (a lamp off, on or
/// broken; a chest closed, open, locked or empty).
class RoomTags {
  const RoomTags({
    this.light,
    this.seats = const [],
    this.surfaceTop,
    this.container,
    this.swap,
    this.swapAlike = false,
    this.looks,
    this.sound,
    this.stateList,
    this.trigger,
    this.readable,
    this.storage = false,
    this.ride,
    this.water,
    this.afloat,
    this.breaks,
    this.sign,
    this.ladder,
    this.effects = const [],
  });

  /// How it is climbed (a ladder: [LadderTag]).
  final LadderTag? ladder;

  /// The effects that play on it while it is on ([EffectTag]).
  final List<EffectTag> effects;

  /// The road signs it can show, one a look ([RoadSignTag]).
  final RoadSignTag? sign;

  /// What happens when something runs into it hard (a car, a blast):
  /// it is knocked over, smashes or explodes ([BreakTag]; null: it
  /// stands). The game does the knocking and the blast.
  final BreakTag? breaks;

  /// Water data (a pond's surface, an island's outline: [WaterTag]).
  final WaterTag? water;

  /// How far under a lake's or a river's surface its y = 0 sits when it
  /// is put on the water (a boat's draft; null: it stands on the bed
  /// like anything else). See [RoomTags].
  final double? afloat;
  final LightTag? light;

  /// A ride's data (a ride's states are `off` and `running`; a piece of
  /// track has none).
  final RideTag? ride;
  final List<SeatSpot> seats;
  final double? surfaceTop;
  final String? container;

  /// A look that can be swapped (its name: "patchwork pillow"): state
  /// `alt` picks each part's [ShapePart.altTex].
  final String? swap;

  /// The swapped look is drawn as the first (a fern has no leaf, bark or
  /// stone for the photo grain to go on): the page says so instead of
  /// offering it, and the file marks it `alike`.
  final bool swapAlike;

  /// More looks after the swap (their names): state `look` (1, 2...)
  /// picks each part's [ShapePart.lookTex]; 0 or none: `alt` as above.
  final List<String>? looks;

  /// The sound it plays when used (a name for the app's sound player:
  /// "arcade"), exported as `sound` for whatever plays the room.
  final String? sound;

  /// Its own states, in order (null: [states] come from its tags).
  final List<String>? stateList;

  /// A trigger's kind: `switch`, `button`, `lever` or `key`.
  final String? trigger;

  /// What kind of thing is read: `sign`, `book`, `poster`, `note`.
  final String? readable;

  /// Whether it holds contents with nothing that opens.
  final bool storage;

  /// Whether it can hold contents.
  bool get holds => container != null || storage;

  /// The values its state can take (none: it has no state).
  List<String> get states =>
      stateList ??
      [
        if (ride != null && ride!.kind != 'piece') ...const [
          'off',
          'running',
        ] else if (light != null) ...const [
          'off',
          'on',
          'broken',
        ] else if (holds) ...const [
          'closed',
          'open',
          'locked',
          'empty',
        ] else if (trigger == 'button') ...const [
          'up',
          'down',
        ] else if (trigger == 'switch' || trigger == 'lever') ...const [
          'off',
          'on',
        ],
      ];

  /// The state a new one starts in (a light on, the rest the first).
  String? get startValue {
    final s = states;
    if (s.isEmpty) return null;
    return light != null && s.contains('on') ? 'on' : s.first;
  }

  /// The state that [flags] (a version 1 file's state) mean.
  String? valueFor(Map<String, Object?> flags) {
    final s = states;
    if (s.isEmpty) return null;
    final on = flags['on'], open = flags['open'], run = flags['running'];
    if (run is bool && s.contains('running')) return run ? 'running' : 'off';
    if (on is bool && s.contains('on') && s.contains('off')) {
      return on ? 'on' : 'off';
    }
    if (open is bool && s.contains('open') && s.contains('closed')) {
      return open ? 'open' : 'closed';
    }
    return startValue;
  }

  List<String> get names => [
    if (light != null) 'light',
    if (seats.isNotEmpty) 'seat',
    if (surfaceTop != null) 'surface',
    if (container != null) 'container',
    if (swap != null) 'swap',
    if (sound != null) 'sound',
    if (trigger != null) 'trigger',
    if (readable != null) 'readable',
    if (storage) 'storage',
    if (ride != null) 'ride',
    if (water != null) 'water',
    if (afloat != null) 'afloat',
    if (breaks != null) 'breaks',
    if (sign != null) 'sign',
    if (ladder != null) 'ladder',
    if (effects.isNotEmpty) 'effects',
  ];

  /// The flags it is drawn by and what a new one starts with: `on`
  /// (it glows: a light, a switch's lamp), `open` (its part opens),
  /// `alt` (the swapped look).
  Map<String, Object?> get startState => {
    if (light != null || states.contains('on'))
      'on': PlacedObject.glows(startValue),
    if (container != null) 'open': false,
    if (swap != null) 'alt': false,
    if (states.contains('running')) 'running': false,
  };

  /// The tags in full, for glTF extras (object space, metres).
  Map<String, Object?> toJson() => {
    if (light != null) 'light': light!.toJson(),
    if (seats.isNotEmpty)
      'seat': {
        'spots': [for (final s in seats) s.toJson()],
      },
    if (surfaceTop != null) 'surface': {'top': surfaceTop},
    if (container != null) 'container': {'part': container},
    if (swap != null)
      'swap': {'alt': swap, if (swapAlike) 'alike': true, 'looks': ?looks},
    if (sound != null) 'sound': {'clip': sound, 'when': 'use'},
    if (trigger != null) 'trigger': {'kind': trigger, 'when': 'use'},
    if (readable != null) 'readable': {'kind': readable},
    if (storage) 'storage': <String, Object?>{},
    if (ride != null) 'ride': ride!.toJson(),
    if (water != null) 'water': water!.toJson(),
    if (afloat != null) 'afloat': {'draft': afloat},
    if (breaks != null) 'breaks': breaks!.toJson(),
    if (sign != null) 'sign': sign!.toJson(),
    if (ladder != null) 'ladder': ladder!.toJson(),
    if (effects.isNotEmpty) 'effects': [for (final e in effects) e.toJson()],
  };
}

/// The road signs an object can show: whose they are ([region]), their
/// [kind] and each look's sign ([signs], in the looks' order: its name,
/// what it says, its size and its number, if it has one). What a sign
/// makes a driver do is the game's.
class RoadSignTag {
  const RoadSignTag(this.region, this.kind, this.signs);
  final String region, kind;
  final List<Map<String, Object?>> signs;

  Map<String, Object?> toJson() => {
    'region': region,
    'kind': kind,
    'signs': signs,
  };
}

/// A ladder to climb (object space, metres): where its rails stand
/// ([foot]) and end ([top]), the [first] rung's height, the [step] from
/// one to the next and how many [rungs]; [rolls]: the axis it rolls along
/// on its wheels (null: it stands still). Who climbs it, how fast and how
/// far it rolls are the game's.
class LadderTag {
  const LadderTag({
    required this.foot,
    required this.top,
    required this.first,
    required this.step,
    required this.rungs,
    this.rolls,
  });
  final (double, double, double) foot, top;
  final double first, step;
  final int rungs;
  final String? rolls;

  Map<String, Object?> toJson() => {
    'foot': [foot.$1, foot.$2, foot.$3],
    'top': [top.$1, top.$2, top.$3],
    'first': first,
    'step': step,
    'rungs': rungs,
    'rolls': ?rolls,
  };
}

/// An effect of the Effects screen's ([effect]) that plays on a thing
/// while it is on, for a game to start when it is turned on and stop when
/// it is turned off: it loops at each of [spots] (object space, metres),
/// each from its own frame, [scale] times its own size, in [tint] if one
/// is given; in the looks [inLooks] only (null: in all).
class EffectTag {
  const EffectTag(
    this.effect,
    this.spots, {
    this.scale = 1,
    this.tint,
    this.inLooks,
  });

  /// The sparks round a ring [across] metres wide: `cast_circle_rise`, a
  /// few rising over half a metre of it, all the way round.
  factory EffectTag.ring(double across) {
    final r = across / 2 - 0.05;
    final n = math.max(6, (2 * math.pi * r / 0.55).round());
    return EffectTag('cast_circle_rise', [
      for (var i = 0; i < n; i++)
        (
          (
            _r4(r * math.sin(i / n * 2 * math.pi)),
            0.01,
            _r4(r * math.cos(i / n * 2 * math.pi)),
          ),
          i * 5 % 12,
        ),
    ]);
  }

  final String effect;
  final List<((double, double, double), int)> spots;
  final double scale;
  final int? tint;
  final Set<int>? inLooks;

  Map<String, Object?> toJson() => {
    'effect': effect,
    'while': 'on',
    'loop': true,
    if (scale != 1) 'scale': scale,
    if (tint case final t?)
      'tint': '#${t.toRadixString(16).padLeft(8, '0').toUpperCase()}',
    if (inLooks case final l?) 'looks': [...l],
    'spots': [
      for (final ((x, y, z), frame) in spots)
        {
          'at': [x, y, z],
          'frame': frame,
        },
    ],
  };
}

/// How a thing gives way when run into: [kind] (`knocks`: knocked over
/// or sent flying whole, a cone; `smashes`: breaks into pieces, a crate;
/// `explodes`: blows up, a barrel), how hard a hit it takes (a car's
/// speed in metres a second, [speed]) and, if it explodes, how far the
/// blast reaches ([blast], metres).
///
/// A thing that breaks by stages (a fence: dented, broken through,
/// smashed flat) also has its [stages] (each damage state, the speed of
/// hit that takes it there and the states it can come from: its own
/// state's parts show it, [ShapePart.inStates]), the loose [pieces] that
/// fly off (each a catalogue object of its own, where it sits and the
/// states it is gone in) and its [mass] (kg, what moves when it is hit).
/// The game does the hitting, the flying and the order.
class BreakTag {
  const BreakTag(
    this.kind, {
    this.speed = 3,
    this.blast,
    this.stages = const [],
    this.pieces = const [],
    this.mass,
  });
  final String kind;
  final double speed;
  final double? blast;
  final List<BreakStage> stages;
  final List<BreakPiece> pieces;
  final double? mass;

  static const kinds = ['knocks', 'smashes', 'explodes'];

  Map<String, Object?> toJson() => {
    'kind': kind,
    'speed': speed,
    'blast': ?blast,
    if (stages.isNotEmpty) 'stages': [for (final s in stages) s.toJson()],
    if (pieces.isNotEmpty) 'pieces': [for (final p in pieces) p.toJson()],
    'mass': ?mass,
  };
}

/// One damage state of a thing that breaks by stages ([BreakTag.stages]):
/// the [state], the speed of hit (m/s) that takes it there and the states
/// it can come from.
class BreakStage {
  const BreakStage(this.state, this.speed, this.from);
  final String state;
  final double speed;
  final List<String> from;

  Map<String, Object?> toJson() => {
    'state': state,
    'speed': speed,
    'from': from,
  };
}

/// A loose piece of a thing that breaks ([BreakTag.pieces]): the
/// catalogue [object] it is (built on its own, in the thing's
/// colourway), where its own origin (its foot's middle) sits in the
/// thing's space ([at], metres) turned [yaw] degrees about +Y, its
/// [mass] (kg), the states it is gone in (flown off: the game throws it
/// when the thing goes into one of them), and [part]: `post` for a post
/// that stands in every state (in the thing's always-shown parts).
class BreakPiece {
  const BreakPiece(
    this.object,
    this.at,
    this.mass, {
    this.yaw = 0,
    this.goneIn = const [],
    this.part,
    this.centre,
    this.node,
    this.what,
  });
  final String object;

  /// The node of its own model in the file, where it has one of its own
  /// (a building wall's chunk: `<wall>_chunk_<n>`, placed where it sits);
  /// null: the hidden model of [object] (a fence's pieces).
  final String? node;

  /// What it is (`board`, `stave`, `lid`, `shard`...), for a thing cut up
  /// into pieces of its own (break_pieces.dart).
  final String? what;

  /// Where the piece sits on its panel (its own origin), and where its
  /// middle is (its centre of mass; null: not worked out).
  final (double, double, double) at;
  final (double, double, double)? centre;

  /// This piece with its [centre].
  BreakPiece withCentre((double, double, double) c) => BreakPiece(
    object,
    at,
    mass,
    yaw: yaw,
    goneIn: goneIn,
    part: part,
    centre: c,
    node: node,
    what: what,
  );
  final double mass, yaw;
  final List<String> goneIn;
  final String? part;

  Map<String, Object?> toJson() {
    double r(double v) => (v * 1000).round() / 1000;
    return {
      'object': object,
      'what': ?what,
      'at': [r(at.$1), r(at.$2), r(at.$3)],
      if (centre case final c?) 'centre': [r(c.$1), r(c.$2), r(c.$3)],
      'yaw': r(yaw),
      'mass': r(mass),
      'goneIn': goneIn,
      'part': ?part,
      'node': ?node,
    };
  }
}

/// One block of an object's shape: a mesh, its colour, where it sits
/// (object space) and the group it belongs to: 'body', 'glow' (lit up
/// while a light is on), or a moving part's name.
class ShapePart {
  ShapePart(
    this.group,
    this.mesh,
    this.colour,
    this.transform, {
    this.half,
    this.tex,
    this.altTex,
    this.lookTex,
    this.map,
    this.lit = false,
    this.inLooks,
    this.inStates,
    this.lying = false,
    this.clear = false,
  });
  final String group;

  /// Clear plastic on a moving part ([Movable.clears]): the `clear`
  /// group's look on a part that moves.
  final bool clear;

  /// The states it is shown in (an arcade cabinet's cracked screen:
  /// `broken`); null: every one. Built in a node of its own,
  /// `<id>_state_<states joined by +>`, hidden in the other states
  /// ([RoomView.setState]; exported with `shownIn`).
  final Set<String>? inStates;

  /// The looks it is in (0 the original, 1 the swap, 2... the more
  /// looks: [lookIndex]); null: every one. A topping, a pan's contents:
  /// what a look adds or takes away, not only its pictures.
  final Set<int>? inLooks;

  /// Lit up while the object glows, on a moving part (a ride's bulbs):
  /// the `glow` group's look on a part that moves.
  final bool lit;

  /// A sheet lying on the ground that the rest of the object stands on
  /// (the lawn under tall grass): with no depth buffer, drawn before all
  /// that stands. The same shape either way, and nothing in the file.
  final bool lying;
  final Mesh mesh;
  final int colour;
  final Matrix4 transform;

  /// A box's half sizes (null: not a box).
  final Vector3? half;

  /// Its texture (an id of [roomTextures]; its colour tints it), the one
  /// for the swapped look ([RoomTags.swap]), and how it lies on the part
  /// (null: plain colour).
  final String? tex, altTex;

  /// Its texture in each of the type's more looks ([RoomTags.looks]).
  final List<String>? lookTex;
  final TexMap? map;
}

/// The look an object's [state] shows: 0 the original, 1 the swap
/// (`alt`), 2... the more looks (`look` 1...).
int lookIndex(Map<String, Object?> state) {
  final look = (state['look'] as num?)?.toInt() ?? 0;
  if (look > 0) return look + 1;
  return state['alt'] == true ? 1 : 0;
}

/// How a texture lies on a part: projected flat along the part's own
/// axes (each face by the axis it faces most), [metresU] × [metresV] a
/// repeat, starting at ([u0], [v0]) (u along x, or across a side face;
/// v down from [v0] on upright faces, along +z on flat ones). With [mesh]
/// the mesh's own coordinates are used instead.
class TexMap {
  const TexMap(
    this.metresU,
    this.metresV, {
    this.u0 = 0,
    this.v0 = 0,
    this.mesh = false,
  });
  const TexMap.mesh() : this(1, 1, mesh: true);
  final double metresU, metresV, u0, v0;
  final bool mesh;
}

/// A part that moves when the object opens: turned [angle] radians about
/// [axis] through [pivot], or slid by [slide].
///
/// A ride's moving part ([RideTag]): it hangs on its [parent] part (null:
/// the object), turns [rpm] times a minute about [axis] through [pivot]
/// while the ride runs, bobs up and down [bob] metres either way and
/// rocks [rock] radians either way about [axis] (a plane's arm), [rate]
/// times a second, starting [phase] radians in (at rest too: a carousel's
/// horses stand at alternate heights). [pivot] is in the object's space
/// with every part at rest.
///
/// A part a game sets by turning it (a clock's hand) is modelled at its
/// zero (twelve o'clock) and stands turned [rest] radians about [axis].
class Movable {
  const Movable(
    this.pivot, {
    this.axis,
    this.angle = 0,
    this.rest = 0,
    this.slide,
    this.parent,
    this.rpm = 0,
    this.bob = 0,
    this.rock = 0,
    this.rate = 0,
    this.phase = 0,
    this.info = const {},
    this.lies,
    this.clears = false,
  });
  final Vector3 pivot;
  final Vector3? axis;
  final double angle, rest;
  final Vector3? slide;
  final String? parent;
  final double rpm, bob, rock, rate, phase;

  /// What a game may want to know about the part (written into its
  /// extras as they are): a biplane's `body`, `look` and `seats`.
  final Map<String, Object?> info;

  /// How its node is turned as it lies (null: not at all): a part a game
  /// takes away (a phone's handset) has its own axes, not the object's.
  final Quaternion? lies;

  /// Whether its blocks go clear with a clear colourway, as the body's do
  /// (a node of their own in it, `<id>_<part>_clear`).
  final bool clears;

  /// Whether it is a ride's part.
  bool get rides => rpm != 0 || bob != 0 || rock != 0 || parent != null;

  /// Its turn about [axis] and its lift [t] seconds into a ride (at rest:
  /// [t] 0).
  (Quaternion, double) poseAt(double t) {
    final w = 2 * math.pi * rate * t + phase;
    final a = rpm * 2 * math.pi / 60 * t + rock * math.sin(w);
    return (
      axis == null || a == 0
          ? Quaternion.identity()
          : Quaternion.axisAngle(axis!, a),
      bob * math.sin(w),
    );
  }

  /// How it moves, for glTF extras.
  Map<String, Object?> rideJson(String name) => {
    'part': name,
    'parent': ?parent,
    'pivot': [_r4(pivot.x), _r4(pivot.y), _r4(pivot.z)],
    if (axis != null) 'axis': [_r4(axis!.x), _r4(axis!.y), _r4(axis!.z)],
    if (rpm != 0) 'rpm': _r4(rpm),
    if (bob != 0) 'bob': _r4(bob),
    if (rock != 0) 'rock': _r4(rock),
    if (rate != 0) 'rate': _r4(rate),
    ...info,
    if (phase != 0) 'phase': _r4(phase),
    // (A part a game turns, on a parent: how far either way.)
    if (angle != 0) 'range': _r4(angle),
  };
}

/// Collects an object's blocks.
///
/// A model that can be made in clear plastic (a colourway with
/// [RoomColourway.clear] slots) may add what only shows then: [inside]
/// (reels, a disc, a board, the shell's bottom) and [solidOnly] (a
/// printed window of reels the clear shell shows for real). Neither
/// changes its own look or any other colourway's.
class ShapeKit {
  final parts = <ShapePart>[];
  final moving = <String, Movable>{};

  /// Parts built only in a clear colourway (not in [parts]).
  final inside = <ShapePart>[];

  /// Parts of [parts] left out in a clear colourway.
  final solidOnly = Set<ShapePart>.identity();

  void _put(ShapePart p, bool inside, bool solid) {
    (inside ? this.inside : parts).add(p);
    if (solid) solidOnly.add(p);
  }

  /// A box [w]×[h]×[d] whose middle is at ([x], [y], [z]).
  void box(
    double w,
    double h,
    double d,
    int c,
    double x,
    double y,
    double z, {
    String group = 'body',
    double turnY = 0,
    double turnX = 0,
    double turnZ = 0,
    String? tex,
    String? alt,
    TexMap? map,
    bool lit = false,
    bool inside = false,
    bool solid = false,
  }) => _put(
    ShapePart(
      group,
      // (Big faces in smaller cells sort better.)
      boxMesh(w, h, d, split: math.max(w, math.max(h, d)) > 0.7 ? 2 : 1),
      c,
      Matrix4.compose(
        Vector3(x, y, z),
        Quaternion.axisAngle(Vector3(0, 1, 0), turnY) *
            Quaternion.axisAngle(Vector3(1, 0, 0), turnX) *
            Quaternion.axisAngle(Vector3(0, 0, 1), turnZ),
        Vector3.all(1),
      ),
      half: Vector3(w / 2, h / 2, d / 2),
      tex: tex,
      altTex: alt,
      map: tex == null ? null : map ?? const TexMap(0.5, 0.5),
      lit: lit,
    ),
    inside,
    solid,
  );

  /// A mesh of its own ([m], object space unless placed by [at] and
  /// turned [turnY]), coloured [c], maybe textured; [inside]: only in a
  /// clear colourway, [solid]: never in one ([ShapeKit.inside],
  /// [ShapeKit.solidOnly]; [box] takes them too).
  void mesh(
    Mesh m,
    int c, {
    String group = 'body',
    Vector3? at,
    double turnY = 0,
    String? tex,
    String? alt,
    List<String>? looks,
    TexMap? map,
    bool lit = false,
    bool inside = false,
    bool solid = false,
    bool lying = false,
    Set<int>? inLooks,
  }) => _put(
    ShapePart(
      group,
      m,
      c,
      Matrix4.compose(
        at ?? Vector3.zero(),
        Quaternion.axisAngle(Vector3(0, 1, 0), turnY),
        Vector3.all(1),
      ),
      tex: tex,
      altTex: alt,
      lookTex: looks,
      map: tex == null ? null : map ?? const TexMap(0.5, 0.5),
      lit: lit,
      inLooks: inLooks,
      lying: lying,
    ),
    inside,
    solid,
  );

  /// A flat band [band] wide round a [w]×[d] rectangle, [h] thick, lying
  /// on y = 0 (a rug's border: the pieces never overlap).
  void frame(double w, double d, double band, double h, int c) {
    box(w, h, band, c, 0, h / 2, (d - band) / 2);
    box(w, h, band, c, 0, h / 2, -(d - band) / 2);
    box(band, h, d - band * 2, c, (w - band) / 2, h / 2, 0);
    box(band, h, d - band * 2, c, -(w - band) / 2, h / 2, 0);
  }

  /// A cylinder of radius [r] standing on ([x], [y], [z]), [h] tall.
  void cyl(
    double r,
    double h,
    int c,
    double x,
    double y,
    double z, {
    String group = 'body',
    int segments = 8,
  }) => parts.add(
    ShapePart(
      group,
      cylinderMesh(r, h, segments: segments),
      c,
      Matrix4.translation(Vector3(x, y, z)),
    ),
  );

  void movable(String name, Movable m) => moving[name] = m;
}

/// The style an object is made in, so that a person or a game can tell
/// which belong together. One more style is one more line here: the Room
/// Creator, the catalogue and the files take it from this list.
///
/// Not the look a room is shown in ([RoomStyle]): that changes what
/// everything in it is made of, this is how the thing itself was made.
enum ObjectStyle {
  /// For the anime characters: simple shapes, bright colours.
  cartoon('Cartoon'),

  /// For the non-anime characters: real proportions, muted colours, wear,
  /// as a console game of the early 2000s had them.
  realistic('Realistic');

  const ObjectStyle(this.label);
  final String label;
}

/// An object of the catalogue: its id and name, its group in the picture
/// grid, its footprint in cells ([w] across, [d] deep, unturned), its
/// height, whether it can stand on a surface ([small]) or lies under
/// everything ([cover], a rug), its tags, and its shape.
class RoomObjectType {
  const RoomObjectType(
    this.id,
    this.label,
    this.group,
    this.w,
    this.d,
    this.height,
    this._shape, {
    this.small = false,
    this.cover = false,
    this.mount = RoomMount.floor,
    this.tags = const RoomTags(),
    this.crown,
    this.style = ObjectStyle.cartoon,
    this.versionOf,
  });
  final String id, label, group;

  /// The style it is made in.
  final ObjectStyle style;

  /// The object of another style that this is a version of (the id of the
  /// cartoon stove a realistic one stands beside; null: none).
  final String? versionOf;

  bool get isRealistic => style == ObjectStyle.realistic;
  final int w, d;

  /// A tree's crown, reaching over more ground than its trunk's
  /// footprint (null: none).
  final RoomCrown? crown;
  final double height;
  final bool small, cover;

  /// Where it goes: on the floor (or a surface), on a wall (its back on
  /// the wall the footprint's back row touches: shapes are built with the
  /// wall's face at z = 0, things 1 cm or more off it, heights from the
  /// floor) or on the ceiling (shapes hang from y = 0 down).
  final RoomMount mount;
  final RoomTags tags;
  final void Function(ShapeKit k) _shape;

  /// Its blocks (object space: standing on y = 0, footprint centred on
  /// the origin, facing +z).
  ShapeKit shape() {
    final k = ShapeKit();
    _shape(k);
    return k;
  }

  /// The footprint in cells after [turn] quarter turns.
  (int, int) footprint(int turn) => turn.isOdd ? (d, w) : (w, d);
}

/// The objects that are the same thing as [t] in another style, by
/// style (a stove's cartoon one and its realistic one).
Map<ObjectStyle, List<RoomObjectType>> otherStylesOf(RoomObjectType t) =>
    _otherStyles[t.id] ??= () {
      final first = t.versionOf ?? t.id;
      final out = <ObjectStyle, List<RoomObjectType>>{};
      for (final o in roomObjects) {
        if (o.style == t.style || (o.versionOf ?? o.id) != first) continue;
        (out[o.style] ??= []).add(o);
      }
      return out;
    }();
final _otherStyles = <String, Map<ObjectStyle, List<RoomObjectType>>>{};

/// [t]'s style for a file: `style`, and `otherStyles` (style to object
/// ids) where the same thing is there in another. (Nothing for an Item
/// Creator item, a car or a moving platform: they are not of a style.)
Map<String, Object?> objectStyleJson(RoomObjectType t) {
  if (isItemType(t.id) || isCarType(t.id) || isPlatformType(t.id)) {
    return const {};
  }
  final others = otherStylesOf(t);
  return {
    'style': t.style.name,
    if (others.isNotEmpty)
      'otherStyles': {
        for (final e in others.entries)
          e.key.name: [for (final o in e.value) o.id],
      },
  };
}

/// The ground a tree's crown reaches over ([x0]..[x1] by [z0]..[z1],
/// metres in its own space, unturned) from [from] metres up: nothing
/// taller than that stands under it, and no wall, deck, door or other
/// crown cuts into it (rules.dart's crownCells).
class RoomCrown {
  const RoomCrown(this.x0, this.z0, this.x1, this.z1, this.from);
  final double x0, z0, x1, z1, from;
}

const _wood = 0xFF9A6A40, _woodDark = 0xFF6A4428, _woodMid = 0xFF7A5232;
const _black = 0xFF2A2A2E, _metal = 0xFFB8BCC4, _cream = 0xFFE8E0D0;
const _leaf = 0xFF4E9A44, _leafDark = 0xFF3E8034, _pot = 0xFFB85A3A;

/// Every object, in the order of the picture grid.
/// Where an object goes (see [RoomObjectType.mount]).
enum RoomMount { floor, wall, ceiling }

final roomObjects = <RoomObjectType>[
  RoomObjectType('table', 'Table', 'Furniture', 3, 2, 0.76, (k) {
    k.box(1.4, 0.06, 0.9, _wood, 0, 0.73, 0);
    for (final (x, z) in [
      (0.62, 0.37),
      (-0.62, 0.37),
      (0.62, -0.37),
      (-0.62, -0.37),
    ]) {
      k.box(0.07, 0.7, 0.07, _woodMid, x, 0.35, z);
    }
  }, tags: const RoomTags(surfaceTop: 0.76)),
  RoomObjectType('desk', 'Desk', 'Furniture', 3, 2, 0.76, (k) {
    k.box(1.4, 0.06, 0.8, _cream, 0, 0.73, 0);
    k.box(0.06, 0.7, 0.76, _black, -0.66, 0.35, 0);
    k.box(0.45, 0.7, 0.76, _black, 0.45, 0.35, 0);
    k.box(1.3, 0.5, 0.03, _black, 0, 0.45, -0.37);
    k.movable(
      'drawer',
      Movable(Vector3(0.45, 0.56, 0.38), slide: Vector3(0, 0, 0.32)),
    );
    k.box(0.42, 0.18, 0.7, 0xFF3A3A40, 0.45, 0.56, 0.02, group: 'drawer');
    k.box(0.16, 0.03, 0.03, _metal, 0.45, 0.58, 0.39, group: 'drawer');
  }, tags: const RoomTags(surfaceTop: 0.76, container: 'drawer')),
  RoomObjectType('chair', 'Chair', 'Seats', 1, 1, 0.95, (k) {
    k.box(0.44, 0.05, 0.42, _wood, 0, 0.45, 0.01);
    k.box(0.38, 0.04, 0.36, 0xFFC0485A, 0, 0.49, 0.02);
    for (final (x, z) in [
      (0.19, 0.18),
      (-0.19, 0.18),
      (0.19, -0.18),
      (-0.19, -0.18),
    ]) {
      k.box(0.04, 0.45, 0.04, _woodMid, x, 0.225, z);
    }
    k.box(0.44, 0.48, 0.04, _wood, 0, 0.71, -0.19);
  }, tags: const RoomTags(seats: [SeatSpot(0, 0.47, 0.03)])),
  RoomObjectType('armchair', 'Armchair', 'Seats', 2, 2, 0.9, (k) {
    k.box(0.9, 0.4, 0.85, 0xFF8A4A5A, 0, 0.2, 0);
    k.box(0.66, 0.12, 0.66, 0xFF9E5A6A, 0, 0.46, 0.06);
    k.box(0.9, 0.48, 0.2, 0xFF8A4A5A, 0, 0.64, -0.33);
    for (final x in [-0.38, 0.38]) {
      k.box(0.14, 0.62, 0.85, 0xFF7A3E4E, x, 0.31, 0);
    }
  }, tags: const RoomTags(seats: [SeatSpot(0, 0.5, 0.08)])),
  RoomObjectType(
    'sofa',
    'Sofa',
    'Seats',
    4,
    2,
    0.85,
    (k) {
      k.box(1.9, 0.4, 0.85, 0xFF4A6A9A, 0, 0.2, 0);
      k.box(1.64, 0.12, 0.66, 0xFF3A5480, 0, 0.46, 0.06);
      k.box(1.9, 0.45, 0.2, 0xFF4A6A9A, 0, 0.62, -0.33);
      for (final x in [-0.88, 0.88]) {
        k.box(0.14, 0.62, 0.85, 0xFF4A6A9A, x, 0.31, 0);
      }
      k.box(0.35, 0.3, 0.1, 0xFFE0B040, -0.5, 0.6, -0.2);
    },
    tags: const RoomTags(
      seats: [
        SeatSpot(-0.52, 0.5, 0.08),
        SeatSpot(0, 0.5, 0.08),
        SeatSpot(0.52, 0.5, 0.08),
      ],
    ),
  ),
  RoomObjectType(
    'bench',
    'Bench',
    'Seats',
    3,
    1,
    0.45,
    (k) {
      k.box(1.4, 0.06, 0.4, _wood, 0, 0.43, 0);
      for (final x in [-0.6, 0.6]) {
        k.box(0.08, 0.4, 0.36, _woodDark, x, 0.2, 0);
      }
    },
    tags: const RoomTags(
      seats: [SeatSpot(-0.35, 0.46, 0), SeatSpot(0.35, 0.46, 0)],
    ),
  ),
  RoomObjectType('bed', 'Bed', 'Furniture', 3, 4, 0.9, (k) {
    k.box(1.4, 0.3, 1.96, _woodMid, 0, 0.15, 0);
    k.box(1.4, 0.16, 1.96, 0xFFF4F0EA, 0, 0.38, 0);
    // (The blanket lines up with the mattress's halves: it sorts cleanly.)
    k.box(1.36, 0.05, 0.97, 0xFF3E6AB0, 0, 0.47, 0.485);
    k.box(0.9, 0.12, 0.35, 0xFFE8E4DC, 0, 0.52, -0.7);
    k.box(1.4, 0.85, 0.08, _woodMid, 0, 0.42, -0.98);
  }, tags: const RoomTags(seats: [SeatSpot(0, 0.5, 0.82)])),
  RoomObjectType('floorLamp', 'Floor lamp', 'Lights', 1, 1, 1.6, (k) {
    k.cyl(0.16, 0.03, _black, 0, 0, 0);
    // (The pole from the base's top to the shade's bottom: in neither.)
    k.box(0.03, 1.27, 0.03, _black, 0, 0.665, 0);
    k.cyl(0.2, 0.28, 0xFFFFF0C8, 0, 1.3, 0, group: 'glow');
  }, tags: const RoomTags(light: LightTag(0, 1.44, 0))),
  RoomObjectType(
    'tableLamp',
    'Table lamp',
    'Lights',
    1,
    1,
    0.45,
    (k) {
      k.cyl(0.09, 0.03, _black, 0, 0, 0);
      k.box(0.025, 0.23, 0.025, _metal, 0, 0.145, 0);
      k.cyl(0.13, 0.17, 0xFFFFE0A8, 0, 0.26, 0, group: 'glow');
    },
    small: true,
    tags: const RoomTags(light: LightTag(0, 0.34, 0, range: 3)),
  ),
  RoomObjectType('plant', 'Potted plant', 'Plants', 1, 1, 1.1, (k) {
    k.cyl(0.18, 0.32, _pot, 0, 0, 0);
    k.cyl(0.16, 0.02, 0xFF5A3E2A, 0, 0.3, 0);
    // (Each leaf leans out from a ring wide enough that no two cut
    // through each other at the root: no draw order shows that right.)
    for (var i = 0; i < 7; i++) {
      final a = i * math.pi * 2 / 7, tilt = 0.35 + (i % 3) * 0.12;
      final r = 0.12 + math.sin(tilt) * 0.275;
      k.box(
        0.1,
        0.55,
        0.03,
        i.isEven ? _leaf : _leafDark,
        math.sin(a) * r,
        // (Its root on the soil, not in it.)
        math.max(
          0.58 + (i % 3) * 0.06,
          0.325 + math.cos(tilt) * 0.275 + 0.015 * math.sin(tilt),
        ),
        math.cos(a) * r,
        turnY: a,
        turnX: tilt,
      );
    }
  }),
  RoomObjectType('smallPlant', 'Small plant', 'Plants', 1, 1, 0.35, (k) {
    k.cyl(0.08, 0.12, 0xFFE8E4DC, 0, 0, 0);
    for (var i = 0; i < 5; i++) {
      final a = i * math.pi * 2 / 5;
      final r = 0.056 + math.sin(0.4) * 0.1;
      k.box(
        0.06,
        0.2,
        0.02,
        i.isEven ? _leaf : _leafDark,
        math.sin(a) * r,
        // (Its root on the pot's rim, not in it.)
        0.124 + math.cos(0.4) * 0.1 + 0.01 * math.sin(0.4),
        math.cos(a) * r,
        turnY: a,
        turnX: 0.4,
      );
    }
  }, small: true),
  RoomObjectType('shelf', 'Bookshelf', 'Storage', 2, 1, 1.8, (k) {
    for (final x in [-0.46, 0.46]) {
      k.box(0.04, 1.8, 0.4, _woodDark, x, 0.9, 0);
    }
    k.box(0.96, 1.8, 0.02, _woodMid, 0, 0.9, -0.19);
    const books = [0xFFC0383A, 0xFF3E6AB0, 0xFFE0B040, 0xFF4E8A3A, 0xFF8A4A9A];
    for (var s = 0; s < 4; s++) {
      final y = 0.02 + s * 0.45;
      k.box(0.92, 0.03, 0.38, _wood, 0, y, 0);
      if (s < 3) {
        for (var b = 0; b < 6; b++) {
          final h = 0.26 + (b * 7 + s * 3) % 5 * 0.025;
          k.box(
            0.1,
            h,
            0.28,
            books[(b + s) % books.length],
            -0.36 + b * 0.13 + (s.isOdd ? 0.04 : 0),
            y + 0.015 + h / 2,
            0.02,
          );
        }
      }
    }
    k.box(0.96, 0.03, 0.4, _wood, 0, 1.785, 0);
  }, tags: const RoomTags(surfaceTop: 1.8)),
  RoomObjectType('rug', 'Rug', 'Floor', 4, 3, 0.02, (k) {
    k.frame(1.9, 1.4, 0.15, 0.02, 0xFFB84A4A);
    k.frame(1.6, 1.1, 0.12, 0.02, 0xFFE0B060);
    k.box(1.36, 0.02, 0.86, 0xFF8A3A3A, 0, 0.01, 0);
  }, cover: true),
  RoomObjectType('tvStand', 'TV stand', 'Storage', 3, 1, 0.5, (k) {
    k.box(1.4, 0.05, 0.45, _woodDark, 0, 0.475, 0);
    k.box(1.4, 0.45, 0.42, _woodMid, 0, 0.225, -0.01);
    k.movable(
      'doors',
      Movable(Vector3(-0.68, 0.24, 0.215), axis: Vector3(0, 1, 0), angle: -1.7),
    );
    k.box(0.66, 0.36, 0.03, _wood, -0.34, 0.24, 0.215, group: 'doors');
    k.box(0.03, 0.12, 0.03, _metal, -0.06, 0.26, 0.235, group: 'doors');
  }, tags: const RoomTags(surfaceTop: 0.5, container: 'doors')),
  RoomObjectType(
    'tv',
    'TV',
    'Electronics',
    2,
    1,
    0.62,
    (k) {
      k.box(0.3, 0.03, 0.2, _black, 0, 0.015, 0);
      k.box(0.06, 0.12, 0.04, _black, 0, 0.08, -0.02);
      // (A frame round the screen, not a block behind it: nothing overlaps.)
      k.box(0.92, 0.52, 0.04, 0xFF1A1A1E, 0, 0.38, -0.01);
      for (final y in [0.14, 0.62]) {
        k.box(0.92, 0.04, 0.03, 0xFF1A1A1E, 0, y, 0.025);
      }
      for (final x in [-0.44, 0.44]) {
        k.box(0.04, 0.44, 0.03, 0xFF1A1A1E, x, 0.38, 0.025);
      }
      k.box(0.84, 0.44, 0.01, 0xFF6AB8E8, 0, 0.38, 0.025, group: 'glow');
    },
    small: true,
    tags: const RoomTags(
      light: LightTag(0, 0.38, 0.1, colour: 0xFF9AD0F0, range: 2.5),
      stateList: ['off', 'on', 'static'],
    ),
  ),
  RoomObjectType(
    'crate',
    'Crate',
    'Storage',
    1,
    1,
    0.48,
    (k) {
      k.box(0.46, 0.42, 0.46, 0xFFC8A070, 0, 0.21, 0);
      for (final x in [-0.21, 0.21]) {
        k.box(0.05, 0.43, 0.47, 0xFF8A6A40, x, 0.21, 0);
      }
      k.movable(
        'lid',
        Movable(Vector3(0, 0.42, -0.23), axis: Vector3(1, 0, 0), angle: -1.9),
      );
      k.box(0.48, 0.06, 0.48, 0xFFB08A5A, 0, 0.45, 0, group: 'lid');
    },
    tags: const RoomTags(
      surfaceTop: 0.48,
      container: 'lid',
      breaks: BreakTag('smashes', speed: 2),
    ),
  ),
  RoomObjectType('wardrobe', 'Wardrobe', 'Storage', 2, 1, 1.9, (k) {
    k.box(0.96, 1.9, 0.44, _woodMid, 0, 0.95, -0.02);
    k.box(1.0, 0.05, 0.5, _woodDark, 0, 1.925, 0);
    k.box(0.86, 0.03, 0.03, _metal, 0, 1.7, 0);
    k.movable(
      'doors',
      Movable(Vector3(-0.47, 0.95, 0.23), axis: Vector3(0, 1, 0), angle: -1.8),
    );
    k.box(0.92, 1.76, 0.04, _wood, 0, 0.95, 0.225, group: 'doors');
    k.box(0.03, 0.2, 0.03, _metal, 0.38, 1.0, 0.26, group: 'doors');
  }, tags: const RoomTags(container: 'doors')),
  RoomObjectType('counter', 'Front desk', 'Furniture', 4, 2, 1.05, (k) {
    // (Stacked blocks that never overlap: a band of colour across it.)
    k.box(1.9, 0.79, 0.5, 0xFF6E7C8C, 0, 0.395, 0.2);
    k.box(1.9, 0.12, 0.5, 0xFFE8B030, 0, 0.85, 0.2);
    k.box(1.9, 0.09, 0.5, 0xFF6E7C8C, 0, 0.955, 0.2);
    k.box(1.96, 0.05, 0.62, _cream, 0, 1.025, 0.18);
    k.box(1.9, 0.04, 0.45, _woodDark, 0, 0.74, -0.25);
  }, tags: const RoomTags(surfaceTop: 1.05)),
  RoomObjectType(
    'books',
    'Books',
    'Small things',
    1,
    1,
    0.16,
    (k) {
      k.box(0.3, 0.05, 0.22, 0xFFC0383A, 0, 0.025, 0);
      k.box(0.28, 0.05, 0.2, 0xFF3E6AB0, 0.01, 0.075, 0, turnY: 0.2);
      k.box(0.26, 0.05, 0.2, 0xFFE0B040, -0.01, 0.125, 0, turnY: -0.15);
    },
    small: true,
    tags: const RoomTags(readable: 'book'),
  ),
  RoomObjectType('mug', 'Mug', 'Small things', 1, 1, 0.11, (k) {
    k.cyl(0.05, 0.11, 0xFFF0ECE4, 0, 0, 0);
    // (The mug is solid: its coffee lies on its top, not inside it, where
    // only a wrong draw order ever showed it.)
    k.cyl(0.042, 0.003, 0xFF6A3E28, 0, 0.11, 0);
    k.box(0.015, 0.06, 0.04, 0xFFF0ECE4, 0.06, 0.055, 0);
  }, small: true),
  // The skater bedroom (the owner's concept pack).
  ...skaterObjects,
  // The kitchen and the garage hangout (the owner's second pack).
  ...kitchenObjects,
  ...garageObjects,
  ...obObjects,
  ...handheldObjects,
  ...catchObjects,
  ...audioObjects,
  ...moneyObjects,
  ...cookieObjects,
  ...cheeseObjects,
  ...candyObjects,
  ...vapePackObjects,
  ...bakeryObjects,
  ...foodObjects,
  ...tobaccoObjects,
  ...sodaObjects,
  ...tapeObjects,
  ...lighterObjects,
  ...ashtrayObjects,
  ...storageObjects,
  ...vinylObjects,
  ...cleartechObjects,
  ...vintageObjects,
  ...homeObjects,
  ...officeObjects,
  // Town interiors: the shop's, the mall's and the arcade's.
  ...townObjects,
  // Triggers and things to read (the room logic's).
  ...logicObjects,
  // Decals (the kitchen / garage pack's, drawn by us).
  ...decalObjects,
  // The fun park's rides (the owner's mall rides pack, drawn by us).
  ...rideObjects,
  // The mall arcade's cabinets and the boat pond (drawn by us).
  ...arcadeObjects,
  ...pondObjects,
  // The apartment building's (laundry, office, bathroom, kitchenette).
  ...apartmentObjects,
  // The outdoors' trees, bushes, rocks, grass and flowers.
  ...natureObjects,
  // Dry country (mounds, a butte, stones, scrub, ruins).
  ...wastelandObjects,
  // Camp and yard dressing (drums, sacks, sandbags, tyres, a tent).
  ...campObjects,
  // Village and market pieces (barrel, signs, a stall, an arch, graves).
  ...villageObjects,
  // Adventure dressing (a chest, fires, a well, hay, a cart, a banner).
  ...adventureObjects,
  ...tavernObjects,
  ...hallObjects,
  ...shoreObjects,
  ...graveObjects,
  ...railObjects,
  ...labObjects,
  ...innObjects,
  // A school's and a library's (blackboards, desks, bookcases, spell rings).
  ...schoolObjects,
  ...workshopObjects,
  // A shooting range's.
  ...rangeObjects,
  ...townSquareObjects,
  ...bunkerObjects,
  ...dungeonObjects,
  ...dungeonWorkings,
  // Along the streets: lamps, signs, bins, the bus stop and the rest.
  ...streetObjects,
  // North America's, Europe's and Japan's road signs (road_signs.dart).
  ...roadSignObjects,
  ...trackObjects,
  // An arena's: ring walls, a gate's arch, a floodlight tower, a ramp.
  ...arenaObjects,
  // Fences that break (picket, farm, steel bars and a gate) and the
  // pieces that fly off them.
  ...fenceObjects,
  // Ramps to jump off and what closes a road off (whole, and the chunks
  // that fly off it).
  ...stuntObjects,
  // The garage set: tool chests, a pegboard, a bench and vise, hand
  // tools, jacks, a lift and the shop's machines (garage_tools.dart).
  ...garageToolObjects,
  ...beachObjects,
  // The snowy mountain town's snowmen, drifts, wood, skis and lights.
  ...winterObjects,
  // The forest's cedars, logs, rope fence and shrine; the industrial
  // district's tanks, pipes, containers, lights, crane and dock.
  ...forestObjects,
  ...forestMassObjects,
  ...darkWoodsObjects,
  ...industrialObjects,
  // The scrapyard's heaps, made of the Car Creator's parts.
  ...scrapObjects,
  // The realistic style's own ([ObjectStyle.realistic]): a house's, a
  // laboratory's, a store's.
  ...realHomeObjects,
  ...realLabObjects,
  ...realStoreObjects,
];

/// The object type with [id] (null: none); an Item Creator item's
/// ([itemObjectType]) too.
RoomObjectType? roomObjectType(String id) {
  if (isItemType(id)) return itemObjectType(id);
  if (isCarType(id)) return carObjectType(id);
  if (isPlatformType(id)) return platformObjectType(id);
  for (final t in roomObjects) {
    if (t.id == id) return t;
  }
  return null;
}
