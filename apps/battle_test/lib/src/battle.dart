/// The rules of the fight, with no pictures: the fighters and their
/// numbers, the turn order, the commands and what they do, the enemies'
/// turns and the end. The same seed always plays the same fight.
library;

import 'dart:math' as math;

enum Side { party, enemy }

enum Command { attack, skill, defend, item }

/// What a skill does: hurts one enemy, or heals one friend.
enum SkillKind { damage, heal }

class Skill {
  const Skill(this.name, this.cost, this.kind, this.power, {this.magic = true});
  final String name;

  /// MP it takes.
  final int cost;
  final SkillKind kind;

  /// Times the user's attack (a strike) or magic (a spell or a heal).
  final double power;

  /// Uses magic (a spell, a heal) rather than strength (a strike).
  final bool magic;
}

/// One fighter's numbers. [id] says who it is to the rest of the app
/// ('juno', 'spider'...).
class Fighter {
  Fighter({
    required this.id,
    required this.name,
    required this.side,
    required this.maxHp,
    required this.maxMp,
    required this.attack,
    required this.magic,
    required this.defense,
    required this.speed,
    required this.skill,
  }) : hp = maxHp,
       mp = maxMp;

  final String id, name;
  final Side side;
  final int maxHp, maxMp, attack, magic, defense, speed;
  final Skill skill;
  int hp, mp;

  /// Guarding: hurt half as much until its next turn.
  bool defending = false;

  bool get alive => hp > 0;
  bool get canUseSkill => mp >= skill.cost;
  bool get low => alive && hp <= maxHp / 4;

  @override
  String toString() => '$name $hp/$maxHp';
}

/// What one turn did.
class Outcome {
  Outcome({
    required this.actor,
    required this.command,
    this.target,
    this.amount = 0,
    this.critical = false,
    this.heal = false,
    this.knockedOut = false,
    this.blocked = false,
  });
  final Fighter actor;
  final Command command;
  final Fighter? target;

  /// HP taken (or given back, [heal]).
  final int amount;
  final bool critical, heal, knockedOut;

  /// The target was defending (hurt half as much).
  final bool blocked;

  /// The name shown while it happens.
  String get label => switch (command) {
    Command.attack => 'Attack',
    Command.skill => actor.skill.name,
    Command.defend => 'Defend',
    Command.item => 'Potion',
  };

  @override
  String toString() =>
      '${actor.name} $label${target == null ? '' : ' -> ${target!.name}'}'
      ' $amount${critical ? '!' : ''}${heal ? ' heal' : ''}'
      '${knockedOut ? ' KO' : ''}';
}

enum BattleEnd { won, lost }

class Battle {
  Battle(this.party, this.enemies, {int seed = 1, this.potions = 3})
    : _rng = math.Random(seed) {
    _startRound();
  }

  /// The party (Juno, Kei, Bo) and the enemies, in their places.
  final List<Fighter> party, enemies;
  final math.Random _rng;

  /// Potions left (shared by the party).
  int potions;

  /// HP a potion gives back.
  static const potionHeal = 120;

  int round = 0;
  List<Fighter> _order = const [];
  int _turn = 0;

  List<Fighter> get all => [...party, ...enemies];

  /// The fighter whose turn it is (null once the fight is over).
  Fighter? get current => end == null ? _order[_turn] : null;

  /// This round's order, the fighters still to act first (the one acting
  /// now at the front), then the next round's as far as it is known.
  List<Fighter> upcoming([int count = 8]) {
    final out = <Fighter>[
      for (var i = _turn; i < _order.length; i++)
        if (_order[i].alive) _order[i],
    ];
    final next = _ordered(all.where((f) => f.alive), jitter: false);
    while (out.length < count && next.isNotEmpty) {
      out.addAll(next);
    }
    return out.take(count).toList();
  }

  BattleEnd? get end {
    if (enemies.every((f) => !f.alive)) return BattleEnd.won;
    if (party.every((f) => !f.alive)) return BattleEnd.lost;
    return null;
  }

  /// Fastest first; a little luck each round, so equal speeds trade.
  List<Fighter> _ordered(Iterable<Fighter> fs, {bool jitter = true}) {
    final rolls = {
      for (final f in fs) f: f.speed + (jitter ? _rng.nextInt(4) : 0),
    };
    final list = rolls.keys.toList()
      ..sort((a, b) {
        final d = rolls[b]!.compareTo(rolls[a]!);
        return d != 0 ? d : all.indexOf(a).compareTo(all.indexOf(b));
      });
    return list;
  }

  void _startRound() {
    round++;
    _order = _ordered(all.where((f) => f.alive));
    _turn = 0;
    _readyCurrent();
  }

  /// Skips the knocked out; a fighter's guard ends when its turn comes.
  void _readyCurrent() {
    while (_turn < _order.length && !_order[_turn].alive) {
      _turn++;
    }
    if (_turn >= _order.length) {
      if (end == null) _startRound();
      return;
    }
    _order[_turn].defending = false;
  }

  void _next() {
    _turn++;
    if (end != null) return;
    _readyCurrent();
  }

  /// Who [actor]'s [command] may be aimed at.
  List<Fighter> targetsFor(Fighter actor, Command command) {
    final foes = actor.side == Side.party ? enemies : party;
    final friends = actor.side == Side.party ? party : enemies;
    return switch (command) {
      Command.attack => foes.where((f) => f.alive).toList(),
      Command.skill =>
        (actor.skill.kind == SkillKind.heal ? friends : foes)
            .where((f) => f.alive)
            .toList(),
      Command.item => friends.where((f) => f.alive).toList(),
      Command.defend => [actor],
    };
  }

  /// Whether the fighter acting now may use [command].
  bool allowed(Command command) {
    final a = current;
    if (a == null) return false;
    return switch (command) {
      Command.skill => a.canUseSkill,
      Command.item => potions > 0,
      _ => true,
    };
  }

  /// The fighter acting now does [command] to [target].
  Outcome act(Command command, [Fighter? target]) {
    final actor = current;
    if (actor == null) throw StateError('the fight is over');
    if (!allowed(command)) throw StateError('${command.name} not allowed');
    final aims = targetsFor(actor, command);
    final t = target != null && aims.contains(target) ? target : aims.first;
    final out = switch (command) {
      Command.attack => _hurt(actor, t, actor.attack * 2.0),
      Command.skill => _skill(actor, t),
      Command.defend => _defend(actor),
      Command.item => _potion(actor, t),
    };
    _next();
    return out;
  }

  Outcome _defend(Fighter a) {
    a.defending = true;
    return Outcome(actor: a, command: Command.defend, target: a);
  }

  Outcome _potion(Fighter a, Fighter t) {
    potions--;
    final healed = math.min(potionHeal, t.maxHp - t.hp);
    t.hp += healed;
    return Outcome(
      actor: a,
      command: Command.item,
      target: t,
      amount: healed,
      heal: true,
    );
  }

  Outcome _skill(Fighter a, Fighter t) {
    final s = a.skill;
    a.mp -= s.cost;
    if (s.kind == SkillKind.heal) {
      final want = (a.magic * s.power * _spread()).round();
      final healed = math.min(want, t.maxHp - t.hp);
      t.hp += healed;
      return Outcome(
        actor: a,
        command: Command.skill,
        target: t,
        amount: healed,
        heal: true,
      );
    }
    final base = (s.magic ? a.magic : a.attack) * 2.0 * s.power;
    return _hurt(a, t, base, command: Command.skill, magic: s.magic);
  }

  /// Hurts [t] by [base] less its defence (half against magic), a little
  /// either way, now and then a critical hit, halved when it defends.
  Outcome _hurt(
    Fighter a,
    Fighter t,
    double base, {
    Command command = Command.attack,
    bool magic = false,
  }) {
    var v = (base - t.defense * (magic ? 0.5 : 1.0)) * _spread();
    final critical = !magic && _rng.nextDouble() < 1 / 10;
    if (critical) v *= 1.5;
    if (t.defending) v /= 2;
    final dealt = math.max(1, v.round());
    final was = t.alive;
    t.hp = math.max(0, t.hp - dealt);
    return Outcome(
      actor: a,
      command: command,
      target: t,
      amount: dealt,
      critical: critical,
      blocked: t.defending,
      knockedOut: was && !t.alive,
    );
  }

  double _spread() => 0.9 + _rng.nextDouble() * 0.2;

  /// The enemy acting now picks what to do: its skill now and then (when
  /// it has the MP), else an attack, most often on the weakest friend
  /// still standing.
  (Command, Fighter) enemyChoice() {
    final a = current!;
    final foes = targetsFor(a, Command.attack);
    Fighter pick() {
      if (_rng.nextDouble() < 0.4) {
        return foes.reduce((x, y) => x.hp <= y.hp ? x : y);
      }
      return foes[_rng.nextInt(foes.length)];
    }

    if (a.canUseSkill && _rng.nextDouble() < 0.3) {
      return (Command.skill, pick());
    }
    return (Command.attack, pick());
  }

  /// The enemy acting now takes its turn.
  Outcome enemyTurn() {
    final (c, t) = enemyChoice();
    return act(c, t);
  }
}

/// The demo's fight: Juno, Kei and Bo against a crowd grunt, a big
/// spider and a flying fox bat.
Battle demoBattle({int seed = 1}) => Battle(
  [
    Fighter(
      id: 'juno',
      name: 'Juno',
      side: Side.party,
      maxHp: 320,
      maxMp: 40,
      attack: 28,
      magic: 10,
      defense: 14,
      speed: 12,
      skill: const Skill(
        'Power Strike',
        8,
        SkillKind.damage,
        1.6,
        magic: false,
      ),
    ),
    Fighter(
      id: 'kei',
      name: 'Kei',
      side: Side.party,
      maxHp: 260,
      maxMp: 60,
      attack: 22,
      magic: 26,
      defense: 10,
      speed: 16,
      skill: const Skill('Thunder', 10, SkillKind.damage, 1.5),
    ),
    Fighter(
      id: 'bo',
      name: 'Bo',
      side: Side.party,
      maxHp: 240,
      maxMp: 70,
      attack: 17,
      magic: 24,
      defense: 9,
      speed: 14,
      skill: const Skill('Heal', 8, SkillKind.heal, 4),
    ),
  ],
  [
    Fighter(
      id: 'grunt',
      name: 'Grunt',
      side: Side.enemy,
      maxHp: 150,
      maxMp: 0,
      attack: 21,
      magic: 0,
      defense: 8,
      speed: 13,
      skill: const Skill('Kick', 0, SkillKind.damage, 1.3, magic: false),
    ),
    Fighter(
      id: 'spider',
      name: 'Spider',
      side: Side.enemy,
      maxHp: 380,
      maxMp: 30,
      attack: 29,
      magic: 22,
      defense: 13,
      speed: 9,
      skill: const Skill('Venom', 10, SkillKind.damage, 1.4),
    ),
    Fighter(
      id: 'bat',
      name: 'Bat',
      side: Side.enemy,
      maxHp: 170,
      maxMp: 24,
      attack: 22,
      magic: 18,
      defense: 7,
      speed: 18,
      skill: const Skill('Screech', 8, SkillKind.damage, 1.3),
    ),
  ],
  seed: seed,
);
