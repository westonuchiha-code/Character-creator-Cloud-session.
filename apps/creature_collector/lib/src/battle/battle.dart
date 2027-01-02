/// The rules of a fight between two monsters, turn by turn, nothing
/// drawn: what happened comes out as a list of [Happening]s, in order.
/// The same seed plays the same fight. Pure Dart.
library;

import 'dart:math';

import 'monsters.dart';
import 'moves.dart';
import 'team.dart';
import 'types.dart';

enum Side {
  mine,
  theirs;

  Side get other => this == mine ? theirs : mine;
}

/// Something that happened to [side]'s monster, or that it did.
sealed class Happening {
  const Happening(this.side);
  final Side side;
}

class Used extends Happening {
  const Used(super.side, this.move);
  final Move move;
}

class Missed extends Happening {
  const Missed(super.side);
}

/// It did nothing at all: the wrong type, or no lower to go.
class NoUse extends Happening {
  const NoUse(super.side, {this.wrongType = false});
  final bool wrongType;
}

/// [side] was hurt; [strength] as the types have it.
class Hurt extends Happening {
  const Hurt(
    super.side,
    this.by,
    this.hpNow, {
    this.strength = 1,
    this.critical = false,
    this.from,
    this.recoil = false,
    this.cause,
  });
  final int by, hpNow;
  final double strength;
  final bool critical, recoil;

  /// Hurt by its own status, not by a move.
  final Status? from;

  /// Hurt by something else that is not a move's own hit.
  final Cause? cause;

  /// A move hit it.
  bool get hit => from == null && !recoil && cause == null;
}

enum Cause { confusion, seeds, bound, sand, thorns, crash, given }

/// What else is to be told.
enum Note {
  confused,
  stillConfused,
  clear,
  seeded,
  bound,
  letGo,
  startled,
  readies,
  rests,
  guards,
  guarded,
  walls,
  veils,
  wallGone,
  veilGone,
  sun,
  rain,
  sand,
  sunGoesOn,
  rainGoesOn,
  sandGoesOn,
  weatherGone,
  aims,
  clears,
  again,
  againOver,
  forbidden,
  allowed,
  charmed,
  charmHolds,
  double,
  doubleTook,
  doubleGone,
  thorns,
  pinned,
  cures,
  allIn,
  sleeps,
  hits,
  clings,
  hurries,
  ate,
  mends,
  badly,
  noEscape,
}

class Notes extends Happening {
  const Notes(super.side, this.what, {this.move, this.item, this.n = 0});
  final Note what;
  final Move? move;
  final Item? item;
  final int n;
}

class Healed extends Happening {
  const Healed(super.side, this.by, this.hpNow);
  final int by, hpNow;
}

class Shifted extends Happening {
  const Shifted(super.side, this.stat, this.by);
  final Stat stat;
  final int by;
}

class Caught extends Happening {
  const Caught(super.side, this.status);
  final Status status;
}

/// Its status kept it from doing anything.
class Held extends Happening {
  const Held(super.side, this.status);
  final Status status;
}

/// Awake, or thawed.
class Freed extends Happening {
  const Freed(super.side, this.status);
  final Status status;
}

class Fainted extends Happening {
  const Fainted(super.side);
}

/// Tried to get away.
class Fled extends Happening {
  const Fled(super.side, {required this.away});
  final bool away;
}

/// A ball thrown at [side]'s monster: how often it shook, and whether that
/// one is yours now.
class Thrown extends Happening {
  const Thrown(super.side, this.item, this.shakes, {required this.kept});
  final Item item;
  final int shakes;
  final bool kept;
}

/// Something out of the bag for [side]'s monster.
class Given extends Happening {
  const Given(super.side, this.item);
  final Item item;
}

/// What that did for [monster].
class Treated extends Happening {
  const Treated(
    super.side,
    this.monster,
    this.by,
    this.hpNow,
    this.rid,
    this.said,
  );
  final Monster monster;
  final String said;
  final int by, hpNow;
  final Status? rid;
}

/// Another of [side]'s in its place.
class Sent extends Happening {
  const Sent(super.side, this.back, this.out, {this.dragged = false});
  final Monster back, out;

  /// It did not come of its own will.
  final bool dragged;
}

/// [monster] learnt from the fight.
class Learnt extends Happening {
  const Learnt(super.side, this.monster, this.by);
  final Monster monster;
  final int by;
}

/// [monster] came to [level]: its numbers and how much more they are.
class Rose extends Happening {
  const Rose(super.side, this.monster, this.level, this.numbers);
  final Monster monster;
  final int level;
  final List<(String, int, int)> numbers;
}

/// [monster] knows [move] now, in place of [instead] (null: it had room).
class Knows extends Happening {
  const Knows(super.side, this.monster, this.move, [this.instead]);
  final Monster monster;
  final Move move;
  final Move? instead;
}

class _Fighter {
  _Fighter(this.monster);
  final Monster monster;
  final steps = {for (final s in Stat.values) s: 0};

  /// How many more goes each of these lasts.
  int confused = 0, bound = 0, againFor = 0, forbidFor = 0, goesOn = 0;
  Move? boundBy;
  int? againWith, forbids;

  /// The move it goes on with, will it or not.
  int? locked;
  bool charging = false, hidden = false, resting = false, startled = false;
  bool seeded = false, charmed = false, pinned = false, aims = false;
  bool guarding = false, acted = false;
  int guards = 0;

  /// How often in a row its growing move hit, and how bad the poison is.
  int grown = 0, bad = 0;

  /// The health its double has left.
  int double_ = 0;

  /// The last of its moves it used.
  int? last;

  int plain(Stat s) => switch (s) {
    Stat.attack => monster.attack,
    Stat.defence => monster.defence,
    Stat.speed => monster.speed,
    Stat.specialAttack => monster.specialAttack,
    _ => monster.specialDefence,
  };

  /// A number with its steps and its status.
  int now(Stat s) {
    var v = plain(s) * stepped(steps[s]!);
    if (s == Stat.attack && monster.status == Status.burned) v /= 2;
    if (s == Stat.speed && monster.status == Status.paralysed) v /= 4;
    return v.floor().clamp(1, 999);
  }

  /// A step up is half as much again, a step down two thirds, and so on.
  static double stepped(int by, [int of = 2]) =>
      by >= 0 ? (of + by) / of : of / (of - by);

  Holds? get holds => items[monster.held]?.holds;
  bool has(Hold h) => holds?.what == h;
}

class Battle {
  Battle(
    Monster mine,
    Monster theirs, {
    int? seed,
    this.wild = false,
    this.keen = true,
    this.team = const [],
    this.against = '',
    this.others = const [],
  }) : _r = Random(seed),
       _all = [theirs, ...others],
       _f = {Side.mine: _Fighter(mine), Side.theirs: _Fighter(theirs)} {
    _faced.add(mine);
    met.add(theirs.kindId);
  }

  /// The kinds of theirs that have come out.
  final met = <String>{};

  /// Whoever of yours has faced the one they have out.
  final _faced = <Monster>{};

  /// Moves that would be a fifth: which to forget is yours to say. Whoever
  /// asks takes them off.
  final wants = <(Monster, String)>[];

  /// Those of yours that came up a level.
  final rose = <Monster>{};

  final Random _r;
  final Map<Side, _Fighter> _f;
  int turns = 0;

  /// What hangs over the fight, and for how much longer.
  Weather? weather;
  int _weatherFor = 0;
  final _wall = {for (final s in Side.values) s: 0};
  final _veil = {for (final s in Side.values) s: 0};
  final _thorns = <Side>{};

  /// No Warden's: it can be caught, and you can run from it.
  final bool wild;

  /// The other Warden knows what they are doing. (If not: half the time
  /// something that hurts, half the time one of the rest, whatever good it
  /// does.)
  final bool keen;

  /// All you have with you.
  final List<Monster> team;

  /// Another Warden's name, and what they have after the first one.
  final String against;
  final List<Monster> others;
  final List<Monster> _all;

  /// Theirs is down and they have another: [sendNext], before anything else
  /// (but for one of yours, if that is down too).
  bool get nextComes => !over && !monster(Side.theirs).up;
  Monster? get next => _all
      .where((m) => m.up && !identical(m, monster(Side.theirs)))
      .firstOrNull;

  /// Another in [s]'s place: what hung on the last one is gone, and so is
  /// what it had done to the other.
  void _replace(
    Side s,
    Monster m,
    List<Happening> out, {
    bool dragged = false,
  }) {
    out.add(Sent(s, monster(s), m, dragged: dragged));
    _f[s] = _Fighter(m);
    _f[s.other]!
      ..bound = 0
      ..charmed = false
      ..pinned = false;
    if (s == Side.theirs) {
      met.add(m.kindId);
      _faced
        ..clear()
        ..add(monster(Side.mine));
    } else {
      _faced.add(m);
    }
    if (_thorns.contains(s) && !m.kind.elements.contains(Element.flying)) {
      _hurt(s, max(1, m.maxHp ~/ 8), out, cause: Cause.thorns);
    }
  }

  /// Theirs in place of the last; first [yours] in place of yours, if you
  /// will. It takes nobody's go.
  List<Happening> sendNext([Monster? yours]) {
    assert(nextComes && !mustSend && (yours?.up ?? true));
    final out = <Happening>[], theirs = next!;
    if (yours != null) _replace(Side.mine, yours, out);
    _replace(Side.theirs, theirs, out);
    return out;
  }

  /// One is down: the turn ends there.
  bool get _cut => over || mustSend || nextComes;

  /// Yours is down and you have another: [send] it, before anything else.
  bool get mustSend => !over && !monster(Side.mine).up;

  /// Got away; caught.
  bool fled = false, caught = false;
  int _runs = 0;

  /// Nothing holds [s]'s there.
  bool canLeave(Side s) => _f[s]!.bound == 0 && !_f[s]!.pinned;

  /// It has no say in what it does next: [turn] goes on by itself.
  bool goesOn(Side s) => _f[s]!.resting || _f[s]!.locked != null;

  /// Runs for it: sure if yours is the faster, else likelier each time.
  List<Happening> flee() {
    assert(wild && !over && !mustSend);
    final me = _f[Side.mine]!;
    if (me.has(Hold.escapes)) {
      fled = true;
    } else if (!canLeave(Side.mine)) {
      return _theirGo([const Notes(Side.mine, Note.noEscape)]);
    } else {
      final a = me.now(Stat.speed);
      final b = max(1, _f[Side.theirs]!.now(Stat.speed) ~/ 4);
      fled = a >= b * 4 || _r.nextInt(256) < a * 32 ~/ b + 30 * _runs++;
    }
    return _theirGo([Fled(Side.mine, away: fled)]);
  }

  /// A ball at the wild one.
  List<Happening> throwBall(Item item) {
    assert(wild && !over && !mustSend);
    final m = monster(Side.theirs);
    final rate = min(255, m.kind.catchable * item.ball!.halves ~/ 2);
    final eases = switch (m.status) {
      null => 0,
      Status.asleep || Status.frozen => 10,
      _ => 5,
    };
    final full = m.maxHp * 3;
    final n = min(255, max(1, (full - m.hp * 2) * rate ~/ full) + eases);
    caught = _r.nextInt(256) <= n;
    var shakes = 0;
    final each = pow(n / 255, 0.25);
    while (shakes < 3 && (caught || _r.nextDouble() < each)) {
      shakes++;
    }
    return _theirGo([Thrown(Side.theirs, item, shakes, kept: caught)]);
  }

  /// A medicine for [m], whether it is out or not.
  /// ([move]: which of its moves, if it is for one.)
  List<Happening> give(Item item, Monster m, [int? move]) {
    assert(!over && !mustSend);
    if (item.raises case final stat?) {
      final out = <Happening>[Given(Side.mine, item)];
      _shift(Shift(stat, 1, own: true), Side.mine, out, alone: true);
      return _theirGo(out);
    }
    final (:by, :rid, :said) = item.treat(m, move);
    return _theirGo([
      Given(Side.mine, item),
      Treated(Side.mine, m, by, m.hp, rid, said),
    ]);
  }

  /// [m] in place of yours. It takes your go, but not if yours is down.
  List<Happening> send(Monster m) {
    assert(!over && m.up && !identical(m, monster(Side.mine)));
    assert(mustSend || canLeave(Side.mine));
    final down = mustSend, out = <Happening>[];
    _replace(Side.mine, m, out);
    return down ? out : _theirGo(out);
  }

  /// You have had yours: theirs acts.
  List<Happening> _theirGo(List<Happening> out) {
    turns++;
    if (_cut) return out;
    _begin();
    _act(Side.theirs, goesOn(Side.theirs) ? null : theirChoice(), out);
    if (!_cut) _suffer(Side.theirs, out);
    if (!_cut) _suffer(Side.mine, out);
    _endOfTurn(out);
    return out;
  }

  Monster monster(Side s) => _f[s]!.monster;
  int step(Side s, Stat stat) => _f[s]!.steps[stat]!;

  /// Who won (null: it goes on). Both down in one go: the one that fell
  /// second.
  Side? won;
  bool get over => won != null || fled || caught;

  bool _out(int chance) => chance >= 100 || _r.nextInt(100) < chance;

  /// Which of its moves [side] can still use.
  List<int> usable(Side side) {
    final f = _f[side]!, m = f.monster;
    final can = [
      for (var i = 0; i < m.moveIds.length; i++)
        if (m.left[i] > 0 && !(f.forbidFor > 0 && f.forbids == i)) i,
    ];
    return f.againFor > 0 && can.contains(f.againWith) ? [f.againWith!] : can;
  }

  /// What the other Warden has its monster do: nothing that would be wasted,
  /// most often something that hurts, and the more it would hurt the likelier.
  /// A wild one does any of them.
  int? theirChoice() {
    final u = usable(Side.theirs);
    if (u.isEmpty) return null;
    if (wild) return u[_r.nextInt(u.length)];
    if (!keen) {
      final m = monster(Side.theirs);
      bool hurts(int i) => moves[m.moveIds[i]]!.strikes;
      final some = u.where(hurts).toList(), rest = u.where((i) => !hurts(i));
      final from = some.isEmpty || rest.isNotEmpty && _r.nextBool()
          ? rest.toList()
          : some;
      return from[_r.nextInt(from.length)];
    }
    return sensible(Side.theirs);
  }

  /// A good idea for [side], the better the likelier (null: it has none left).
  int? sensible(Side side) {
    final u = usable(side), m = monster(side);
    if (u.isEmpty) return null;
    final worth = {for (final i in u) i: _worth(moves[m.moveIds[i]]!, side)};
    final all = worth.values.fold(0.0, (a, b) => a + b);
    if (all <= 0) return u[_r.nextInt(u.length)];
    var n = _r.nextDouble() * all;
    for (final MapEntry(key: i, value: w) in worth.entries) {
      if ((n -= w) < 0) return i;
    }
    return worth.entries.lastWhere((e) => e.value > 0).key;
  }

  /// How good an idea [v] is for [side] just now.
  double _worth(Move v, Side side) {
    final other = side.other;
    final me = _f[side]!, you = _f[other]!;
    final m = me.monster, o = you.monster;
    final types = strength(v.element, o.kind.elements);
    if (v.strikes) {
      if (types == 0) return 0;
      if (v.halves) return o.hp / o.maxHp * 0.5;
      final by = v.raw != null || v.byLevel
          ? (v.raw ?? m.level).toDouble()
          : _hit(me, you, v, critical: false, roll: 236) *
                _average(v.hits) *
                (v.accuracy ?? 100) /
                100;
      final part = min(1.0, by / max(1, o.hp));
      return 0.05 + part * (part >= 1 ? 2 : 1) * (v.rests ? 0.6 : 1);
    }
    // (Early on, the rest is worth it; with little left, hardly.)
    final early = m.hp / m.maxHp;
    if (v.leaves case final l?) {
      if (o.status != null || cannotCatch(o, l.status) || you.double_ > 0) {
        return 0;
      }
      return 0.35 * (v.accuracy ?? 100) / 100;
    }
    final odd = switch (v.odd) {
      null => null,
      Odd.confuses => you.confused > 0 || you.double_ > 0 ? 0.0 : 0.25,
      Odd.seeds =>
        you.seeded || o.kind.elements.contains(Element.grass) ? 0.0 : 0.35,
      Odd.heals || Odd.healsBySun =>
        m.hp * 2 > m.maxHp ? 0.0 : (m.hp == m.maxHp ? 0.0 : 0.6),
      Odd.sleepsItOff => m.hp * 3 > m.maxHp ? 0.0 : 0.4,
      Odd.guards => me.guards > 0 ? 0.0 : 0.12,
      Odd.wall => _wall[side]! > 0 ? 0.0 : 0.25,
      Odd.veil => _veil[side]! > 0 ? 0.0 : 0.25,
      Odd.sun => weather == Weather.sun ? 0.0 : 0.2,
      Odd.rain => weather == Weather.rain ? 0.0 : 0.2,
      Odd.sand => weather == Weather.sand ? 0.0 : 0.2,
      Odd.aims => me.aims ? 0.0 : 0.15,
      Odd.clears =>
        you.steps.values.any((n) => n > 1) || me.steps.values.any((n) => n < -1)
            ? 0.4
            : 0.0,
      Odd.sendsOff => team.any((t) => t.up && !identical(t, o)) ? 0.1 : 0.0,
      Odd.again => you.againFor > 0 || you.last == null ? 0.0 : 0.15,
      Odd.forbids => you.forbidFor > 0 || you.last == null ? 0.0 : 0.15,
      Odd.charms => you.charmed || !_mayCharm(m, o) ? 0.0 : 0.3,
      Odd.double => me.double_ > 0 || m.hp * 3 < m.maxHp ? 0.0 : 0.2,
      Odd.thorns => _thorns.contains(other) || team.length < 2 ? 0.0 : 0.2,
      Odd.pins => 0.03,
      Odd.cures => _all.any((t) => t.up && t.status != null) ? 0.4 : 0.0,
      Odd.allIn =>
        m.hp * 4 < m.maxHp * 3 || me.steps[Stat.attack]! > 2 ? 0.0 : 0.25,
    };
    if (odd != null) return odd * (0.4 + 0.6 * early);
    final x = v.shift!, now = (x.own ? me : you).steps[x.stat]!;
    if ((now + x.by).abs() > 3) return 0;
    return 0.3 * early / (1 + now.abs());
  }

  static double _average((int, int)? h) =>
      h == null ? 1 : (h == (2, 5) ? 3 : (h.$1 + h.$2) / 2);

  Move _moveOf(Side s, int? i) =>
      i == null ? flail : moves[monster(s).moveIds[i]]!;

  static int _place(Move m) =>
      m.odd == Odd.guards ? 2 : (m.first ? 1 : (m.last ? -1 : 0));

  void _begin() {
    for (final f in _f.values) {
      f
        ..startled = false
        ..guarding = false
        ..acted = false;
    }
  }

  /// One turn: [mine] is the move picked (null: none is left to use, or it
  /// has no say).
  List<Happening> turn(int? mine, {int? theirs}) {
    assert(!_cut);
    turns++;
    _begin();
    final out = <Happening>[];
    final picks = {
      Side.mine: _f[Side.mine]!.locked ?? mine,
      Side.theirs: goesOn(Side.theirs)
          ? _f[Side.theirs]!.locked
          : theirs ?? theirChoice(),
    };
    final a = _place(_moveOf(Side.mine, picks[Side.mine]));
    final b = _place(_moveOf(Side.theirs, picks[Side.theirs]));
    final sa = _f[Side.mine]!.now(Stat.speed);
    final sb = _f[Side.theirs]!.now(Stat.speed);
    var first = a != b
        ? (a > b ? Side.mine : Side.theirs)
        : sa != sb
        ? (sa > sb ? Side.mine : Side.theirs)
        : (_r.nextBool() ? Side.mine : Side.theirs);
    if (a == b) {
      for (final s in [first, first.other]) {
        final f = _f[s]!;
        if (f.has(Hold.hurries) && _r.nextInt(256) < f.holds!.by) {
          if (s != first) {
            out.add(Notes(s, Note.hurries, item: items[f.monster.held]));
          }
          first = s;
          break;
        }
      }
    }
    for (final s in [first, first.other]) {
      if (_cut) break;
      _act(s, picks[s], out);
      if (!_cut) _suffer(s, out);
    }
    _endOfTurn(out);
    return out;
  }

  /// Poison, burns and seeds take their part after each one's go.
  void _suffer(Side s, List<Happening> out) {
    final f = _f[s]!, m = f.monster;
    final st = m.status;
    if (st == Status.poisoned || st == Status.burned) {
      final by = f.bad > 0 ? m.maxHp * f.bad++ ~/ 16 : m.maxHp ~/ 8;
      _hurt(s, max(1, by), out, from: st);
    }
    if (f.seeded && m.up) {
      final by = min(m.hp, max(1, m.maxHp ~/ 8));
      _hurt(s, by, out, cause: Cause.seeds);
      if (monster(s.other).up) _heal(s.other, by, out);
    }
  }

  /// Once everyone has had a go.
  void _endOfTurn(List<Happening> out) {
    if (weather != null && --_weatherFor == 0) {
      weather = null;
      if (!_cut) out.add(const Notes(Side.mine, Note.weatherGone));
    } else if (weather != null && !_cut) {
      out.add(
        Notes(Side.mine, switch (weather!) {
          Weather.sun => Note.sunGoesOn,
          Weather.rain => Note.rainGoesOn,
          Weather.sand => Note.sandGoesOn,
        }),
      );
    }
    for (final s in Side.values) {
      if (_cut) return;
      final f = _f[s]!, m = f.monster;
      const hardy = {Element.rock, Element.ground, Element.steel};
      if (weather == Weather.sand &&
          !f.hidden &&
          !m.kind.elements.any(hardy.contains)) {
        _hurt(s, max(1, m.maxHp ~/ 8), out, cause: Cause.sand);
        if (_cut) return;
      }
      if (f.bound > 0) {
        if (--f.bound == 0) {
          out.add(Notes(s, Note.letGo, move: f.boundBy));
        } else {
          _hurt(s, max(1, m.maxHp ~/ 16), out, cause: Cause.bound);
          if (_cut) return;
        }
      }
      if (f.has(Hold.mends) && m.hp < m.maxHp) {
        out.add(Notes(s, Note.mends, item: items[m.held]));
        _heal(s, max(1, m.maxHp ~/ 16), out);
      }
      if (m.status == Status.frozen && _r.nextInt(256) < 25) {
        m.status = null;
        out.add(Freed(s, Status.frozen));
      }
      if (_wall[s]! > 0 && (_wall[s] = _wall[s]! - 1) == 0) {
        out.add(Notes(s, Note.wallGone));
      }
      if (_veil[s]! > 0 && (_veil[s] = _veil[s]! - 1) == 0) {
        out.add(Notes(s, Note.veilGone));
      }
      if (f.againFor > 0 && --f.againFor == 0) {
        out.add(Notes(s, Note.againOver));
      }
      if (f.forbidFor > 0 && --f.forbidFor == 0) {
        out.add(Notes(s, Note.allowed));
      }
      if (!f.guarding) f.guards = 0;
    }
  }

  void _heal(Side s, int by, List<Happening> out) {
    final m = monster(s);
    by = min(by, m.maxHp - m.hp);
    if (by <= 0) return;
    m.hp += by;
    out.add(Healed(s, by, m.hp));
  }

  void _hurt(
    Side s,
    int by,
    List<Happening> out, {
    double strength = 1,
    bool critical = false,
    Status? from,
    bool recoil = false,
    Cause? cause,
  }) {
    final m = monster(s);
    by = min(by, m.hp);
    m.hp -= by;
    out.add(
      Hurt(
        s,
        by,
        m.hp,
        strength: strength,
        critical: critical,
        from: from,
        recoil: recoil,
        cause: cause,
      ),
    );
    if (!m.up) {
      m
        ..status = null
        ..sleeps = 0;
      out.add(Fainted(s));
      if (s == Side.mine) m.fond--;
      final left = s == Side.theirs ? _all : team;
      if (!left.any((m) => m.up)) won ??= s.other;
      if (s == Side.theirs) _learn(out);
    } else if (_f[s]!.has(Hold.feeds) && m.hp * 2 <= m.maxHp) {
      final item = items[m.held]!;
      m.held = null;
      out.add(Notes(s, Note.ate, item: item));
      _heal(s, item.holds!.by, out);
    }
  }

  /// What it has with it may be good for what ails it now.
  void _eats(Side s, List<Happening> out) {
    final f = _f[s]!, m = f.monster, item = items[m.held];
    if (item == null || item.holds?.what != Hold.cures) return;
    final ill = m.status != null && item.cures.contains(m.status);
    final dizzy = f.confused > 0 && item.holds!.confusion;
    if (!ill && !dizzy) return;
    m.held = null;
    out.add(Notes(s, Note.ate, item: item));
    if (ill) {
      out.add(Freed(s, m.status!));
      m
        ..status = null
        ..sleeps = 0;
      f.bad = 0;
    }
    if (dizzy) {
      f.confused = 0;
      out.add(Notes(s, Note.clear));
    }
  }

  /// Theirs is down: whoever of yours faced it and still stands shares what
  /// there is to learn. (Half as much again from a Warden's; half of it for
  /// those that learn by what they have with them.)
  void _learn(List<Happening> out) {
    final t = monster(Side.theirs);
    final who = _faced.where((m) => m.up).toList();
    final also = [
      for (final m in team)
        if (m.up && items[m.held]?.holds?.what == Hold.shares) m,
    ];
    final worth = also.isEmpty ? t.kind.worth : t.kind.worth ~/ 2;
    final shares = <(Monster, int)>[
      for (final m in who) (m, who.length),
      for (final m in also) (m, also.length),
    ];
    for (final m in {...who, ...also}) {
      if (m.level == Monster.levelMost) continue;
      var by = 0;
      for (final (w, among) in shares) {
        if (identical(w, m)) by += worth ~/ among * t.level ~/ 7;
      }
      if (!wild) by = by * 3 ~/ 2;
      if (items[m.held]?.holds?.what == Hold.teaches) by = by * 3 ~/ 2;
      by = max(1, by);
      m.learn(by, t.kind, among: max(1, who.length));
      out.add(Learnt(Side.mine, m, by));
      for (var was = m.numbers; m.rise(); was = m.numbers) {
        rose.add(m);
        out.add(
          Rose(Side.mine, m, m.level, [
            for (final (i, n) in m.numbers.indexed)
              (numberNames[i], n, n - was[i]),
          ]),
        );
        out.addAll(comesToKnow(m));
      }
    }
  }

  /// What [m] learns at its level: at once if it has room, else it is one
  /// of the [wants].
  List<Happening> comesToKnow(Monster m) => [
    for (final id in m.news)
      if (m.moveIds.length < Monster.movesMost)
        () {
          m.take(id);
          return Knows(Side.mine, m, moves[id]!);
        }()
      else
        ...() {
          wants.add((m, id));
          return const <Happening>[];
        }(),
  ];

  /// Whatever it was in the middle of is over.
  void _stop(_Fighter f) {
    f
      ..locked = null
      ..charging = false
      ..hidden = false
      ..goesOn = 0
      ..grown = 0;
  }

  /// Whether it gets to do anything.
  bool _kept(Side s, List<Happening> out) {
    final f = _f[s]!, m = f.monster;
    if (f.resting) {
      f.resting = false;
      out.add(Notes(s, Note.rests));
      return true;
    }
    if (m.status == Status.asleep) {
      if (m.sleeps > 0) {
        m.sleeps--;
        out.add(Held(s, Status.asleep));
        return true;
      }
      m.status = null;
      out.add(Freed(s, Status.asleep));
    }
    if (m.status == Status.frozen) {
      out.add(Held(s, Status.frozen));
      return true;
    }
    if (f.startled) {
      out.add(Notes(s, Note.startled));
      return true;
    }
    if (f.confused > 0) {
      if (--f.confused == 0) {
        out.add(Notes(s, Note.clear));
      } else {
        out.add(Notes(s, Note.stillConfused));
        if (_r.nextBool()) {
          final by =
              (2 * m.level ~/ 5 + 2) *
                  40 *
                  f.now(Stat.attack) ~/
                  f.now(Stat.defence) ~/
                  50 +
              2;
          _hurt(s, by, out, cause: Cause.confusion);
          return true;
        }
      }
    }
    if (f.charmed) {
      out.add(Notes(s, Note.charmed));
      if (_r.nextBool()) {
        out.add(Notes(s, Note.charmHolds));
        return true;
      }
    }
    if (m.status == Status.paralysed && _out(25)) {
      out.add(Held(s, Status.paralysed));
      return true;
    }
    return false;
  }

  void _act(Side s, int? pick, List<Happening> out) {
    final me = _f[s]!, m = me.monster;
    pick = me.locked ?? pick;
    if (_kept(s, out)) {
      _stop(me);
      me.acted = true;
      return;
    }
    me.acted = true;
    // (It may have been kept from that one only this turn.)
    if (pick != null && me.locked == null && me.forbidFor > 0) {
      if (me.forbids == pick) {
        out.add(Notes(s, Note.forbidden, move: _moveOf(s, pick)));
        return;
      }
    }
    if (pick != null && me.locked == null && me.againFor > 0) {
      if (me.againWith != pick && m.left[me.againWith!] > 0)
        pick = me.againWith;
    }
    final move = _moveOf(s, pick);
    if (pick != null && me.locked == null) m.left[pick]--;
    if (pick != me.last) me.grown = 0;
    me.last = pick;

    if (move.charges != null && !me.charging) {
      if (!(move.element == Element.grass && weather == Weather.sun)) {
        me
          ..charging = true
          ..hidden = move.hides
          ..locked = pick;
        out.add(Notes(s, Note.readies, move: move));
        return;
      }
    }
    if (me.charging) {
      me
        ..charging = false
        ..hidden = false
        ..locked = null;
    }
    if (move.rages && me.goesOn == 0) {
      me
        ..goesOn = 2 + _r.nextInt(2)
        ..locked = pick;
    }
    out.add(Used(s, move));
    _does(s, move, out);
    if (me.goesOn > 0 && --me.goesOn == 0) {
      me.locked = null;
      if (m.up && me.confused == 0 && move.rages) _confuse(s, out);
    }
    if (move.rests && m.up && out.last is! Missed) me.resting = true;
  }

  static const _atOther = {
    Odd.confuses, Odd.seeds, Odd.again, Odd.forbids, Odd.charms, Odd.pins, //
    Odd.sendsOff,
  };

  void _does(Side s, Move move, List<Happening> out) {
    final me = _f[s]!, m = me.monster, o = s.other, you = _f[o]!;
    final onOther =
        move.strikes ||
        move.leaves != null ||
        (move.shift != null && !move.shift!.own) ||
        _atOther.contains(move.odd);
    if (onOther) {
      if (you.guarding) {
        _stop(me);
        out.add(Notes(o, Note.guarded));
        return;
      }
      if (_misses(me, you, move)) {
        _stop(me);
        out.add(Missed(s));
        if (move.crashes) {
          final by = _hit(me, you, move, critical: false, roll: 236) ~/ 8;
          _hurt(s, max(1, by), out, cause: Cause.crash);
        }
        return;
      }
    }
    if (move.strikes && !_strikes(s, move, out)) return;
    if (!m.up) return;
    // What is done to the other does not get past its double.
    final behind = you.double_ > 0;
    for (final x in [?move.shift, ?move.also]) {
      if (!_out(x.chance)) continue;
      if (!x.own && (behind || !you.monster.up)) {
        if (!move.strikes) out.add(NoUse(o));
        continue;
      }
      _shift(x, x.own ? s : o, out, alone: !move.strikes);
    }
    if (move.leaves case final Leaves l when _out(l.chance)) {
      final v = you.monster;
      if (v.up) {
        final no =
            behind ||
            v.status != null ||
            strength(move.element, v.kind.elements) == 0 ||
            cannotCatch(v, l.status);
        if (!no) {
          v.status = l.status;
          if (l.status == Status.asleep) v.sleeps = 1 + _r.nextInt(6);
          you.bad = move.badly ? 1 : 0;
          out.add(Caught(o, l.status));
          if (move.badly) out.add(Notes(o, Note.badly));
          _eats(o, out);
        } else if (!move.strikes) {
          out.add(NoUse(o));
        }
      }
    }
    if (you.monster.up && !behind) {
      if (move.confuses > 0 && you.confused == 0 && _out(move.confuses)) {
        _confuse(o, out);
      }
      if (!you.acted) {
        if (move.startles > 0 && _out(move.startles) ||
            move.strikes &&
                me.has(Hold.startles) &&
                _r.nextInt(256) < me.holds!.by) {
          you.startled = true;
        }
      }
      if (move.binds && you.bound == 0) {
        you
          ..bound = 3 + _r.nextInt(4)
          ..boundBy = move;
        out.add(Notes(o, Note.bound, move: move));
      }
    }
    if (move.odd case final odd?) {
      if (behind && _atOther.contains(odd) && odd != Odd.sendsOff ||
          !_odd(odd, s, out)) {
        out.add(NoUse(o));
      }
    }
  }

  bool _misses(_Fighter me, _Fighter you, Move move) {
    if (you.hidden) return true;
    final storm = move.element == Element.electric && move.accuracy == 70;
    if (move.accuracy == null || storm && weather == Weather.rain) return false;
    final base = storm && weather == Weather.sun ? 50 : move.accuracy!;
    var chance =
        base *
        _Fighter.stepped(me.steps[Stat.accuracy]!, 3) /
        _Fighter.stepped(you.steps[Stat.dodging]!, 3);
    if (you.has(Hold.blurs)) chance -= you.holds!.by * 100 / 256;
    return _r.nextDouble() * 100 >= chance;
  }

  /// The hurt itself. False: nothing came of it.
  bool _strikes(Side s, Move move, List<Happening> out) {
    final me = _f[s]!, m = me.monster, o = s.other, you = _f[o]!;
    final v = you.monster;
    final k = identical(move, flail)
        ? 1.0
        : strength(move.element, v.kind.elements);
    if (k == 0) {
      _stop(me);
      out.add(NoUse(o, wrongType: true));
      return false;
    }
    final (least, most) = move.hits ?? (1, 1);
    // (Two or three hits are three times as likely as four or five.)
    final times = least == most
        ? least
        : const [2, 2, 2, 3, 3, 3, 4, 5][_r.nextInt(8)].clamp(least, most);
    var done = 0, all = 0;
    while (done < times && v.up && m.up) {
      done++;
      final plain = move.raw != null || move.byLevel || move.halves;
      final stage =
          (move.sharp ? 2 : 0) +
          (me.aims ? 1 : 0) +
          (me.has(Hold.sharpens) ? 1 : 0);
      final critical =
          !plain &&
          _r.nextInt(256) < const [17, 32, 64, 85, 128][min(4, stage)];
      var by = plain
          ? move.raw ?? (move.byLevel ? m.level : max(1, v.hp ~/ 2))
          : _hit(
              me,
              you,
              move,
              critical: critical,
              roll: 217 + _r.nextInt(39),
              wall: _walled(o, move),
            );
      if (you.double_ > 0) {
        you.double_ = max(0, you.double_ - by);
        out.add(Notes(o, you.double_ > 0 ? Note.doubleTook : Note.doubleGone));
        continue;
      }
      var clings = false;
      if (by >= v.hp) {
        if (move.spares) by = v.hp - 1;
        if (by >= v.hp &&
            you.has(Hold.clings) &&
            _r.nextInt(256) < you.holds!.by) {
          by = v.hp - 1;
          clings = true;
        }
      }
      all += min(by, v.hp);
      _hurt(o, by, out, strength: plain ? 1 : k, critical: critical);
      if (clings) out.add(Notes(o, Note.clings, item: items[v.held]));
    }
    if (times > 1 && done > 1) out.add(Notes(o, Note.hits, n: done));
    if (move.grows) {
      me.grown = min(4, me.grown + 1);
      if (move.element == Element.rock) {
        if (me.locked == null) {
          me
            ..locked = me.last
            ..goesOn = 5;
        }
        if (me.goesOn == 1) me.grown = 0;
      }
    }
    if (all > 0) {
      if (move.drains > 0) {
        _heal(s, max(1, (all * move.drains).floor()), out);
      }
      if (move.recoil > 0) {
        _hurt(s, max(1, (all * move.recoil).floor()), out, recoil: true);
      }
      // Fire thaws.
      if (move.element == Element.fire && v.up && v.status == Status.frozen) {
        v.status = null;
        out.add(Freed(o, Status.frozen));
      }
    }
    return true;
  }

  bool _walled(Side s, Move move) =>
      (move.element.special ? _veil : _wall)[s]! > 0;

  int _hit(
    _Fighter me,
    _Fighter you,
    Move move, {
    required bool critical,
    required int roll,
    bool wall = false,
  }) {
    final special = move.element.special;
    final a = special ? Stat.specialAttack : Stat.attack;
    final d = special ? Stat.specialDefence : Stat.defence;
    // A critical hit goes by the plain numbers, unless the steps are on its
    // side.
    final plain = critical && me.steps[a]! <= you.steps[d]!;
    final power =
        (move.byFriendship ? max(1, me.monster.fond * 2 ~/ 5) : move.power) *
        (move.grows ? 1 << me.grown : 1);
    final h = me.holds;
    return damage(
      me.monster,
      you.monster,
      move,
      power: power,
      attack: plain ? me.plain(a) : me.now(a),
      defence: (plain ? you.plain(d) : you.now(d)) * (wall && !plain ? 2 : 1),
      critical: critical,
      roll: roll,
      held: h?.what == Hold.boosts && h!.element == move.element,
      weather: weather,
    );
  }

  /// [alone]: it is all the move does, so that it is told if it cannot.
  void _shift(Shift x, Side to, List<Happening> out, {required bool alone}) {
    final f = _f[to]!;
    if (!f.monster.up) return;
    final was = f.steps[x.stat]!, now = (was + x.by).clamp(-6, 6);
    f.steps[x.stat] = now;
    if (now != was) {
      out.add(Shifted(to, x.stat, now - was));
    } else if (alone) {
      out.add(NoUse(to));
    }
  }

  void _confuse(Side s, List<Happening> out) {
    _f[s]!.confused = 2 + _r.nextInt(4);
    out.add(Notes(s, Note.confused));
    _eats(s, out);
  }

  static bool _mayCharm(Monster a, Monster b) =>
      a.girl != null && b.girl != null && a.girl != b.girl;

  /// False: nothing came of it.
  bool _odd(Odd odd, Side s, List<Happening> out) {
    final me = _f[s]!, m = me.monster, o = s.other, you = _f[o]!;
    bool note(Side on, Note n, {Move? move}) {
      out.add(Notes(on, n, move: move));
      return true;
    }

    bool comes(Weather w, Note n) {
      if (weather == w) return false;
      weather = w;
      _weatherFor = 5;
      return note(s, n);
    }

    bool heals(int by) {
      if (m.hp == m.maxHp) return false;
      _heal(s, max(1, by), out);
      return true;
    }

    switch (odd) {
      case Odd.confuses:
        if (you.confused > 0) return false;
        _confuse(o, out);
        return true;
      case Odd.seeds:
        if (you.seeded || you.monster.kind.elements.contains(Element.grass)) {
          return false;
        }
        you.seeded = true;
        return note(o, Note.seeded);
      case Odd.heals:
        return heals(m.maxHp ~/ 2);
      case Odd.healsBySun:
        return heals(switch (weather) {
          null => m.maxHp ~/ 2,
          Weather.sun => m.maxHp,
          _ => m.maxHp ~/ 4,
        });
      case Odd.sleepsItOff:
        if (m.hp == m.maxHp) return false;
        m
          ..status = Status.asleep
          ..sleeps = 2;
        me.bad = 0;
        note(s, Note.sleeps);
        out.add(Caught(s, Status.asleep));
        _heal(s, m.maxHp, out);
        _eats(s, out);
        return true;
      case Odd.guards:
        if (you.acted || _r.nextInt(256) >= 256 >> me.guards) {
          me.guards = 0;
          return false;
        }
        me
          ..guards = me.guards + 1
          ..guarding = true;
        return note(s, Note.guards);
      case Odd.wall:
        if (_wall[s]! > 0) return false;
        _wall[s] = 5;
        return note(s, Note.walls);
      case Odd.veil:
        if (_veil[s]! > 0) return false;
        _veil[s] = 5;
        return note(s, Note.veils);
      case Odd.sun:
        return comes(Weather.sun, Note.sun);
      case Odd.rain:
        return comes(Weather.rain, Note.rain);
      case Odd.sand:
        return comes(Weather.sand, Note.sand);
      case Odd.aims:
        if (me.aims) return false;
        me.aims = true;
        return note(s, Note.aims);
      case Odd.clears:
        for (final f in _f.values) {
          f.steps.updateAll((_, _) => 0);
        }
        return note(s, Note.clears);
      case Odd.sendsOff:
        if (wild) {
          if (m.level < you.monster.level && _r.nextBool()) return false;
          fled = true;
          out.add(Fled(o, away: true));
          return true;
        }
        final rest = [
          for (final x in o == Side.theirs ? _all : team)
            if (x.up && !identical(x, you.monster)) x,
        ];
        if (rest.isEmpty) return false;
        _replace(o, rest[_r.nextInt(rest.length)], out, dragged: true);
        // (Whoever comes has had its go.)
        _f[o]!.acted = true;
        _f[o]!.startled = true;
        return true;
      case Odd.again:
        final i = you.last;
        if (you.againFor > 0 || i == null || you.monster.left[i] == 0) {
          return false;
        }
        you
          ..againWith = i
          ..againFor = 3 + _r.nextInt(4);
        return note(o, Note.again, move: _moveOf(o, i));
      case Odd.forbids:
        final i = you.last;
        if (you.forbidFor > 0 || i == null || you.monster.left[i] == 0) {
          return false;
        }
        you
          ..forbids = i
          ..forbidFor = 2 + _r.nextInt(6);
        return note(o, Note.forbidden, move: _moveOf(o, i));
      case Odd.charms:
        if (you.charmed || !_mayCharm(m, you.monster)) return false;
        you.charmed = true;
        return note(o, Note.charmed);
      case Odd.double:
        final price = m.maxHp ~/ 4;
        if (me.double_ > 0 || price == 0 || m.hp <= price) return false;
        _hurt(s, price, out, cause: Cause.given);
        me.double_ = price + 1;
        return note(s, Note.double);
      case Odd.thorns:
        return _thorns.add(o) && note(o, Note.thorns);
      case Odd.pins:
        if (you.pinned) return false;
        you.pinned = true;
        return note(o, Note.pinned);
      case Odd.cures:
        for (final x in {m, ...(s == Side.theirs ? _all : team)}) {
          if (!x.up) continue;
          if (identical(x, m) && x.status != null) {
            out.add(Freed(s, x.status!));
          }
          x
            ..status = null
            ..sleeps = 0;
        }
        me.bad = 0;
        return note(s, Note.cures);
      case Odd.allIn:
        final price = m.maxHp ~/ 2;
        if (m.hp <= price || me.steps[Stat.attack] == 6) return false;
        _hurt(s, price, out, cause: Cause.given);
        me.steps[Stat.attack] = 6;
        return note(s, Note.allIn);
    }
  }

  /// Its own kind of thing does not take: poison on poison or steel, a burn
  /// on fire, ice on ice.
  static bool cannotCatch(Monster m, Status s) => switch (s) {
    Status.poisoned =>
      m.kind.elements.contains(Element.poison) ||
          m.kind.elements.contains(Element.steel),
    Status.burned => m.kind.elements.contains(Element.fire),
    Status.frozen => m.kind.elements.contains(Element.ice),
    _ => false,
  };
}

/// What the six numbers are called, in the order of [Monster.numbers].
const numberNames = [
  'Health', 'Attack', 'Defense', 'Speed', 'Sp. Attack', 'Sp. Defense', //
];

/// How much [move] hurts: [roll] is 217 to 255, the last bit of luck.
/// ([held]: what it has with it helps that type.)
int damage(
  Monster by,
  Monster on,
  Move move, {
  required int attack,
  required int defence,
  int? power,
  bool critical = false,
  int roll = 255,
  bool held = false,
  Weather? weather,
}) {
  var v =
      (2 * by.level ~/ 5 + 2) * (power ?? move.power) * attack ~/ defence ~/ 50;
  if (held) v = v * 11 ~/ 10;
  if (critical) v *= 2;
  v = min(997, v) + 2;
  final e = move.element;
  if (weather == Weather.sun || weather == Weather.rain) {
    final good = weather == Weather.sun ? Element.fire : Element.water;
    final bad = weather == Weather.sun ? Element.water : Element.fire;
    if (e == good) v = v * 3 ~/ 2;
    if (e == bad) v = v ~/ 2;
  }
  // (To flail is of no type.)
  if (!identical(move, flail)) {
    if (by.kind.elements.contains(e)) v += v ~/ 2;
    v = (v * strength(e, on.kind.elements)).floor();
  }
  return max(1, v * roll ~/ 255);
}
