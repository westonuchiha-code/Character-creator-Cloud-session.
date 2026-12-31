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
  });
  final int by, hpNow;
  final double strength;
  final bool critical, recoil;

  /// Hurt by its own status, not by a move.
  final Status? from;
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
  const Sent(super.side, this.back, this.out);
  final Monster back, out;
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
  int sleeps = 0;

  /// A number with its steps and its status.
  int now(Stat s) {
    final m = monster;
    final plain = switch (s) {
      Stat.attack => m.attack,
      Stat.defence => m.defence,
      Stat.speed => m.speed,
      _ => m.special,
    };
    var v = plain * stepped(steps[s]!);
    if (s == Stat.attack && m.status == Status.burned) v /= 2;
    if (s == Stat.speed && m.status == Status.paralysed) v /= 4;
    return max(1, v.floor());
  }

  /// A step up is half as much again, a step down two thirds, and so on.
  static double stepped(int by) => by >= 0 ? (2 + by) / 2 : 2 / (2 - by);
}

class Battle {
  Battle(
    Monster mine,
    Monster theirs, {
    int? seed,
    this.wild = false,
    this.team = const [],
    this.against = '',
    this.others = const [],
  }) : _r = Random(seed),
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

  /// No Warden's: it can be caught, and you can run from it.
  final bool wild;

  /// All you have with you.
  final List<Monster> team;

  /// Another Warden's name, and what they have after the first one.
  final String against;
  final List<Monster> others;

  /// Theirs is down and they have another: [sendNext], before anything else
  /// (but for one of yours, if that is down too).
  bool get nextComes => !over && !monster(Side.theirs).up;
  Monster? get next => others.where((m) => m.up).firstOrNull;

  /// Theirs in place of the last; first [yours] in place of yours, if you
  /// will. It takes nobody's go.
  List<Happening> sendNext([Monster? yours]) {
    assert(nextComes && !mustSend && (yours?.up ?? true));
    final out = <Happening>[];
    if (yours != null) {
      out.add(Sent(Side.mine, monster(Side.mine), yours));
      _f[Side.mine] = _Fighter(yours);
    }
    out.add(Sent(Side.theirs, monster(Side.theirs), next!));
    _f[Side.theirs] = _Fighter(next!);
    met.add(monster(Side.theirs).kindId);
    _faced
      ..clear()
      ..add(monster(Side.mine));
    return out;
  }

  /// One is down: the turn ends there.
  bool get _cut => over || mustSend || nextComes;

  /// Yours is down and you have another: [send] it, before anything else.
  bool get mustSend => !over && !monster(Side.mine).up;

  /// Got away; caught.
  bool fled = false, caught = false;
  int _runs = 0;

  /// Runs for it: sure if yours is the faster, else likelier each time.
  List<Happening> flee() {
    assert(wild && !over && !mustSend);
    final a = _f[Side.mine]!.now(Stat.speed);
    final b = max(1, _f[Side.theirs]!.now(Stat.speed) ~/ 4);
    fled = a >= b * 4 || _r.nextInt(256) < a * 32 ~/ b + 30 * _runs++;
    return _theirGo([Fled(Side.mine, away: fled)]);
  }

  /// A ball at the wild one.
  List<Happening> throwBall(Item item) {
    assert(wild && !over && !mustSend);
    final ball = item.ball!, m = monster(Side.theirs);
    final held = m.status == Status.asleep || m.status == Status.frozen;
    final eases = m.status == null ? 0 : (held ? 25 : 12);
    final full = min(255, m.maxHp * 255 ~/ ball.hold ~/ max(1, m.hp ~/ 4));
    final n = _r.nextInt(ball.most + 1) - eases;
    caught = n < 0 || n <= m.kind.catchable && _r.nextInt(256) <= full;
    final near =
        m.kind.catchable * 100 ~/ ball.most * full ~/ 255 +
        (m.status == null ? 0 : (held ? 10 : 5));
    return _theirGo([
      Thrown(
        Side.theirs,
        item,
        caught || near >= 70 ? 3 : (near < 10 ? 0 : (near < 30 ? 1 : 2)),
        kept: caught,
      ),
    ]);
  }

  /// A medicine for [m], whether it is out or not.
  /// ([move]: which of its moves, if it is for one.)
  List<Happening> give(Item item, Monster m, [int? move]) {
    assert(!over && !mustSend);
    final (:by, :rid, :said) = item.treat(m, move);
    return _theirGo([
      Given(Side.mine, item),
      Treated(Side.mine, m, by, m.hp, rid, said),
    ]);
  }

  /// [m] in place of yours. It takes your go, but not if yours is down.
  List<Happening> send(Monster m) {
    assert(!over && m.up && !identical(m, monster(Side.mine)));
    final down = mustSend, back = monster(Side.mine);
    _f[Side.mine] = _Fighter(m);
    _faced.add(m);
    final out = <Happening>[Sent(Side.mine, back, m)];
    return down ? out : _theirGo(out);
  }

  /// You have had yours: theirs acts.
  List<Happening> _theirGo(List<Happening> out) {
    turns++;
    if (over) return out;
    _act(Side.theirs, theirChoice(), out);
    if (!_cut) _suffer(Side.theirs, out);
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
    final m = monster(side);
    return [
      for (var i = 0; i < m.moveIds.length; i++)
        if (m.left[i] > 0) i,
    ];
  }

  /// What the other Warden has its monster do: half the time something
  /// that hurts, half the time one of the rest (as the old game's, whose
  /// two first moves were one of each). A wild one does any of them.
  int? theirChoice() {
    final u = usable(Side.theirs);
    if (u.isEmpty) return null;
    if (wild) return u[_r.nextInt(u.length)];
    final m = monster(Side.theirs);
    final hurts = [
      for (final i in u)
        if (moves[m.moveIds[i]]!.power > 0) i,
    ];
    final rest = [
      for (final i in u)
        if (!hurts.contains(i)) i,
    ];
    final from = hurts.isEmpty || (rest.isNotEmpty && _r.nextBool())
        ? rest
        : hurts;
    return from[_r.nextInt(from.length)];
  }

  Move _moveOf(Side s, int? i) =>
      i == null ? flail : moves[monster(s).moveIds[i]]!;

  /// One turn: [mine] is the move picked (null: none is left to use).
  List<Happening> turn(int? mine, {int? theirs}) {
    assert(!_cut);
    turns++;
    final out = <Happening>[];
    final picks = {Side.mine: mine, Side.theirs: theirs ?? theirChoice()};
    final a = _moveOf(Side.mine, mine);
    final b = _moveOf(Side.theirs, picks[Side.theirs]);
    final sa = _f[Side.mine]!.now(Stat.speed);
    final sb = _f[Side.theirs]!.now(Stat.speed);
    final first = a.first != b.first
        ? (a.first ? Side.mine : Side.theirs)
        : sa != sb
        ? (sa > sb ? Side.mine : Side.theirs)
        : (_r.nextBool() ? Side.mine : Side.theirs);
    for (final s in [first, first.other]) {
      if (_cut) break;
      _act(s, picks[s], out);
      if (!_cut) _suffer(s, out);
    }
    return out;
  }

  /// Poison and burns take their part after each one's go.
  void _suffer(Side s, List<Happening> out) {
    final m = monster(s);
    final st = m.status;
    if (st != Status.poisoned && st != Status.burned) return;
    _hurt(s, max(1, m.maxHp ~/ 16), out, from: st);
  }

  void _hurt(
    Side s,
    int by,
    List<Happening> out, {
    double strength = 1,
    bool critical = false,
    Status? from,
    bool recoil = false,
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
      ),
    );
    if (!m.up) {
      out.add(Fainted(s));
      final left = s == Side.theirs ? others : team;
      if (!left.any((m) => m.up)) won ??= s.other;
      if (s == Side.theirs) _learn(out);
    }
  }

  /// Theirs is down: whoever of yours faced it and still stands shares what
  /// there is to learn. (Half as much again from a Warden's.)
  void _learn(List<Happening> out) {
    final t = monster(Side.theirs);
    final who = _faced.where((m) => m.up).toList();
    for (final m in who) {
      if (m.level == Monster.levelMost) continue;
      final share = t.kind.worth ~/ who.length * t.level ~/ 7;
      final by = max(1, wild ? share : share * 3 ~/ 2);
      m.learn(by, t.kind, among: who.length);
      out.add(Learnt(Side.mine, m, by));
      List<int> numbers() => [m.maxHp, m.attack, m.defence, m.speed, m.special];
      for (var was = numbers(); m.rise(); was = numbers()) {
        rose.add(m);
        out.add(
          Rose(Side.mine, m, m.level, [
            for (final (i, n) in numbers().indexed)
              (
                const ['Health', 'Attack', 'Defense', 'Speed', 'Special'][i],
                n,
                n - was[i],
              ),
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

  void _act(Side s, int? pick, List<Happening> out) {
    final me = _f[s]!, m = me.monster;
    switch (m.status) {
      case Status.asleep:
        if (me.sleeps > 0) {
          me.sleeps--;
          out.add(Held(s, Status.asleep));
          return;
        }
        m.status = null;
        out.add(Freed(s, Status.asleep));
        // (Waking takes its go.)
        return;
      case Status.frozen:
        out.add(Held(s, Status.frozen));
        return;
      case Status.paralysed when _out(25):
        out.add(Held(s, Status.paralysed));
        return;
      default:
    }
    final move = _moveOf(s, pick);
    if (pick != null) m.left[pick]--;
    out.add(Used(s, move));
    final o = s.other, you = _f[o]!;
    final onOther =
        move.power > 0 ||
        move.leaves != null ||
        (move.shift != null && !move.shift!.own);
    if (onOther && move.accuracy != null) {
      final chance =
          move.accuracy! *
          _Fighter.stepped(me.steps[Stat.accuracy]!) /
          _Fighter.stepped(you.steps[Stat.dodging]!);
      if (_r.nextDouble() * 100 >= chance) {
        out.add(Missed(s));
        return;
      }
    }
    if (move.power > 0) {
      final k = strength(move.element, you.monster.kind.elements);
      if (k == 0) {
        out.add(NoUse(o, wrongType: true));
        return;
      }
      final critical =
          _r.nextInt(512) < min(511, m.kind.speed * (move.sharp ? 8 : 1));
      final by = damage(
        m,
        you.monster,
        move,
        // (A critical hit goes by the plain numbers.)
        attack: _with(me, move, true, critical),
        defence: _with(you, move, false, critical),
        critical: critical,
        roll: 217 + _r.nextInt(39),
      );
      _hurt(o, by, out, strength: k, critical: critical);
      if (move.drains > 0 && m.hp < m.maxHp) {
        final back = min(m.maxHp - m.hp, max(1, (by * move.drains).floor()));
        m.hp += back;
        out.add(Healed(s, back, m.hp));
      }
      if (move.recoil > 0) {
        _hurt(s, max(1, (by * move.recoil).floor()), out, recoil: true);
      }
      // Fire thaws.
      if (move.element == Element.fire &&
          you.monster.up &&
          you.monster.status == Status.frozen) {
        you.monster.status = null;
        out.add(Freed(o, Status.frozen));
      }
    }
    if (move.shift case final Shift x when _out(x.chance)) {
      final to = x.own ? s : o;
      final f = _f[to]!;
      if (f.monster.up) {
        final was = f.steps[x.stat]!, now = (was + x.by).clamp(-6, 6);
        f.steps[x.stat] = now;
        if (now != was) {
          out.add(Shifted(to, x.stat, now - was));
        } else if (move.power == 0) {
          out.add(NoUse(to));
        }
      }
    }
    if (move.leaves case final Leaves l when _out(l.chance)) {
      final v = you.monster;
      if (!v.up) return;
      if (v.status != null || _cannotCatch(v, l.status)) {
        if (move.power == 0) out.add(NoUse(o));
        return;
      }
      v.status = l.status;
      if (l.status == Status.asleep) you.sleeps = 1 + _r.nextInt(6);
      out.add(Caught(o, l.status));
    }
  }

  /// Its own kind of thing does not take: poison on poison, a burn on fire,
  /// ice on ice.
  bool _cannotCatch(Monster m, Status s) => switch (s) {
    Status.poisoned => m.kind.elements.contains(Element.poison),
    Status.burned => m.kind.elements.contains(Element.fire),
    Status.frozen => m.kind.elements.contains(Element.ice),
    _ => false,
  };

  int _with(_Fighter f, Move move, bool attacking, bool plain) {
    if (move.element.special) {
      return plain ? f.monster.special : f.now(Stat.special);
    }
    return attacking
        ? (plain ? f.monster.attack : f.now(Stat.attack))
        : (plain ? f.monster.defence : f.now(Stat.defence));
  }
}

/// How much [move] hurts: [roll] is 217 to 255, the last bit of luck.
int damage(
  Monster by,
  Monster on,
  Move move, {
  required int attack,
  required int defence,
  bool critical = false,
  int roll = 255,
}) {
  final level = by.level * (critical ? 2 : 1);
  var v = (2 * level ~/ 5 + 2) * move.power * attack ~/ defence ~/ 50 + 2;
  if (by.kind.elements.contains(move.element)) v += v ~/ 2;
  v = (v * strength(move.element, on.kind.elements)).floor();
  return max(1, v * roll ~/ 255);
}
