/// The levels: what each one asks for (set by hand), and the shuffler
/// that lays one out. Pure Dart: nothing here is drawn.
library;

import 'dart:math';

enum Cell { floor, hard, soft }

enum PowerUp { bomb, blast, speed }

/// What a level asks for before its exit opens.
enum Goal { enemies, cores, both }

typedef Spot = ({int x, int z});

class LevelRules {
  const LevelRules({
    required this.name,
    required this.goal,
    required this.width,
    required this.depth,
    required this.crates,
    this.enemies = const {},
    this.cores = 0,
    this.extraHard = 0,
    this.powerUps = const {},
  }) : assert(width % 2 == 1 && depth % 2 == 1, 'the blocks need odd sizes');

  final String name;
  final Goal goal;

  /// Squares inside the edge.
  final int width, depth;

  /// How much of the free floor is crates (0 to 1).
  final double crates;

  /// How many of each kind of enemy.
  final Map<String, int> enemies;
  final int cores;

  /// Hard blocks beyond the usual pattern, in mirrored pairs.
  final int extraHard;
  final Map<PowerUp, int> powerUps;
}

/// The five levels, in order.
const levels = [
  LevelRules(
    name: 'Level 1',
    goal: Goal.enemies,
    width: 11,
    depth: 9,
    crates: 0.35,
    enemies: {'slow': 3},
    powerUps: {PowerUp.bomb: 1, PowerUp.blast: 1},
  ),
  LevelRules(
    name: 'Level 2',
    goal: Goal.enemies,
    width: 13,
    depth: 9,
    crates: 0.42,
    enemies: {'slow': 3, 'quick': 1},
    powerUps: {PowerUp.bomb: 1, PowerUp.blast: 1, PowerUp.speed: 1},
  ),
  LevelRules(
    name: 'Level 3',
    goal: Goal.enemies,
    width: 13,
    depth: 11,
    crates: 0.45,
    enemies: {'slow': 2, 'quick': 3},
    extraHard: 2,
    powerUps: {PowerUp.bomb: 2, PowerUp.blast: 1, PowerUp.speed: 1},
  ),
  LevelRules(
    name: 'Level 4',
    goal: Goal.cores,
    width: 13,
    depth: 11,
    crates: 0.5,
    enemies: {'quick': 2},
    cores: 4,
    extraHard: 2,
    powerUps: {PowerUp.bomb: 1, PowerUp.blast: 2, PowerUp.speed: 1},
  ),
  LevelRules(
    name: 'Level 5',
    goal: Goal.both,
    width: 13,
    depth: 11,
    crates: 0.5,
    enemies: {'slow': 1, 'quick': 2, 'hunter': 2},
    cores: 3,
    extraHard: 4,
    powerUps: {PowerUp.bomb: 2, PowerUp.blast: 2, PowerUp.speed: 1},
  ),
];

class Level {
  Level._(this.rules, this.seed)
    : cells = List.filled(rules.width * rules.depth, Cell.floor);

  /// Lays out [rules]; the same [seed] gives the same level.
  factory Level.shuffled(LevelRules rules, int seed) {
    final rng = Random(seed);
    for (var go = 0; go < 200; go++) {
      final level = Level._(rules, seed);
      if (level._layOut(rng)) return level;
    }
    throw StateError('${rules.name}: no layout fits its rules');
  }

  final LevelRules rules;
  final int seed;
  final List<Cell> cells;

  /// What lies under crates, each under a different one.
  final Map<Spot, PowerUp> hidden = {};
  late final Spot exit;
  final List<Spot> cores = [];
  final List<({String kind, Spot at})> enemies = [];

  static const Spot start = (x: 0, z: 0);

  /// The corner that is always clear: room to step out of one's own blast.
  static const List<Spot> clear = [
    start,
    (x: 1, z: 0),
    (x: 2, z: 0),
    (x: 0, z: 1),
    (x: 0, z: 2),
  ];

  int get width => rules.width;
  int get depth => rules.depth;

  bool inside(Spot s) => s.x >= 0 && s.z >= 0 && s.x < width && s.z < depth;
  Cell at(Spot s) => inside(s) ? cells[s.z * width + s.x] : Cell.hard;
  void _set(Spot s, Cell c) => cells[s.z * width + s.x] = c;

  static Iterable<Spot> around(Spot s) => [
    (x: s.x + 1, z: s.z),
    (x: s.x - 1, z: s.z),
    (x: s.x, z: s.z + 1),
    (x: s.x, z: s.z - 1),
  ];

  /// Steps from [from] to every square that can be got to, crates in the
  /// way or not ([throughCrates]). Cores stand in the way of both.
  Map<Spot, int> steps(Spot from, {bool throughCrates = true}) {
    final out = {from: 0};
    final queue = [from];
    for (var i = 0; i < queue.length; i++) {
      for (final n in around(queue[i])) {
        final c = at(n);
        if (c == Cell.hard || out.containsKey(n) || cores.contains(n)) continue;
        if (c == Cell.soft && !throughCrates) continue;
        out[n] = out[queue[i]]! + 1;
        queue.add(n);
      }
    }
    return out;
  }

  bool _layOut(Random rng) {
    final all = [
      for (var z = 0; z < depth; z++)
        for (var x = 0; x < width; x++) (x: x, z: z),
    ];
    for (final s in all) {
      if (s.x.isOdd && s.z.isOdd) _set(s, Cell.hard);
    }
    Spot mirrored(Spot s) => (x: width - 1 - s.x, z: depth - 1 - s.z);
    // Never at the edge, so that there is always a way round.
    final between = [
      for (final s in all)
        if (s.x.isOdd != s.z.isOdd &&
            s.x > 1 &&
            s.z > 1 &&
            s.x < width - 2 &&
            s.z < depth - 2)
          s,
    ]..shuffle(rng);
    var extra = 0;
    for (final s in between) {
      if (extra >= rules.extraHard) break;
      if (at(s) != Cell.floor) continue;
      _set(s, Cell.hard);
      _set(mirrored(s), Cell.hard);
      extra += 2;
    }
    List<Spot> free() => [
      for (final s in all)
        if (at(s) == Cell.floor && !clear.contains(s) && !cores.contains(s)) s,
    ];
    // The cores, well apart from each other and the start.
    int far(Spot a, Spot b) => (a.x - b.x).abs() + (a.z - b.z).abs();
    for (final s in free()..shuffle(rng)) {
      if (cores.length == rules.cores) break;
      if (far(s, start) < 6 || cores.any((c) => far(c, s) < 6)) continue;
      cores.add(s);
    }
    if (cores.length < rules.cores) return false;
    final floor = free()..shuffle(rng);
    for (final s in floor.take((floor.length * rules.crates).round())) {
      _set(s, Cell.soft);
    }
    // Everything can be got to, once the crates are gone.
    final reach = steps(start);
    for (final s in all) {
      final open = at(s) != Cell.hard && !cores.contains(s);
      if (open && !reach.containsKey(s)) return false;
    }
    if (cores.any((c) => !around(c).any(reach.containsKey))) return false;
    final under = [
      for (final s in all)
        if (at(s) == Cell.soft) s,
    ]..shuffle(rng);
    final exits = under.where((s) => reach[s]! >= (width + depth) ~/ 2);
    if (exits.isEmpty) return false;
    exit = exits.first;
    under.remove(exit);
    for (final MapEntry(key: what, value: n) in rules.powerUps.entries) {
      for (var i = 0; i < n; i++) {
        if (under.isEmpty) return false;
        hidden[under.removeLast()] = what;
      }
    }
    // Enemies far off, with a square beside them to walk to, and none that
    // can walk to the start before a crate is blown up.
    final open = steps(start, throughCrates: false);
    final places = [
      for (final s in free()..shuffle(rng))
        if (reach[s]! >= 6 &&
            !open.containsKey(s) &&
            around(s).any((n) => at(n) == Cell.floor && !cores.contains(n)))
          s,
    ];
    for (final MapEntry(key: kind, value: n) in rules.enemies.entries) {
      for (var i = 0; i < n; i++) {
        if (places.isEmpty) return false;
        enemies.add((kind: kind, at: places.removeLast()));
      }
    }
    return true;
  }
}
