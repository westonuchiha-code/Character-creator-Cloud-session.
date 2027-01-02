/// A fight as it is played: what to do is picked, then the turn is shown,
/// until it is over.
library;

import 'dart:math' as math;

import '../battle/battle.dart';
import '../battle/monsters.dart';
import '../battle/team.dart';
import '../scene/battle_view.dart';
import '../battle/moves.dart';
import '../world/bag.dart';
import '../world/boxes.dart';
import '../world/words.dart';

/// What is being picked from.
/// ([patient]: the one a medicine is for.)
enum Picking { what, move, monster, item, patient }

class BattlePlay with Asks {
  BattlePlay(
    this.view,
    Battle battle, {
    required List<String> opening,
    this.closing,
    this.team,
    this.night = false,
  }) {
    picking = _first;
    view.begin(battle);
    for (final l in opening) {
      view.tell(l, 1.6);
    }
  }

  final BattleView view;

  /// What you have with you: then there is more to do than fight (null: only
  /// your moves).
  final Team? team;

  /// What is said when it is over.
  final List<String> Function(Battle b)? closing;
  bool _closed = false;
  Battle get battle => view.battle;

  /// How black the picture still is: it comes up out of the dark.
  double get black => math.max(_dark, view.shade);
  double _dark = 1;

  static const whats = ['Fight', 'Team', 'Bag', 'Run'];
  Picking get _first => team == null ? Picking.move : Picking.what;
  late Picking picking;

  /// What the hand is on, and where it was in each.
  int get chosen => _on[picking] ?? 0;
  set chosen(int i) => _on[picking] = i;
  final _on = <Picking, int>{};

  bool get choosing =>
      !view.busy &&
      box == null &&
      _then == null &&
      battle.wants.isEmpty &&
      !battle.over &&
      (battle.mustSend || !battle.goesOn(Side.mine)) &&
      (!battle.nextComes || battle.mustSend || _swaps);

  /// Between two of theirs: you were asked whether to change yours; you do.
  bool _asked = false, _swaps = false;

  /// All of it seen, to the last word.
  bool get done =>
      !view.busy &&
      box == null &&
      _then == null &&
      battle.wants.isEmpty &&
      battle.over &&
      _closed &&
      _due == null;

  /// What follows once what is shown now has been seen.
  void Function()? _then;

  /// The caught one has its name, or none.
  bool _named = false;

  /// It is night out there: some change only then.
  final bool night;
  String? _into(Monster m) => m.nextAt(night: night);

  /// Those that were to change, and did or were kept from it.
  final _changed = <Monster>{};
  Monster? get _due => battle.rose
      .where((m) => m.up && _into(m) != null && !_changed.contains(m))
      .firstOrNull;

  /// The things in your bag.
  List<String> get bag => [
    for (final k in team?.bag.keys ?? const <String>[])
      if (items[k] case final i?
          when i.ball != null || i.medicine || i.raises != null)
        k,
  ];

  /// What the medicine is that is being given.
  late String _medicine;

  bool get lists =>
      picking == Picking.monster ||
      picking == Picking.item ||
      picking == Picking.patient;

  /// The things in the list, for their pictures.
  List<String?> get things => picking == Picking.item ? bag : const [];

  /// The list to pick from, and what is told of the one the hand is on.
  List<Entry> get rows =>
      picking == Picking.item ? bagRows(team!) : monsterRows(team!.mine);
  String get tells => switch (picking) {
    Picking.item => items[bag[chosen]]!.about,
    Picking.patient => onWhich(team!.mine[chosen]),
    _ => 'Send out which one?',
  };

  /// How many there are to pick from.
  int get count => switch (picking) {
    Picking.what => whats.length,
    Picking.move => battle.monster(Side.mine).moveIds.length,
    Picking.monster || Picking.patient => team!.mine.length,
    Picking.item => bag.length,
  };

  void advance(double dt, Wish w, {int sideways = 0}) {
    _dark = math.max(0, _dark - dt / 0.4);
    if (w.back) view.keepAsItIs();
    if (w.use) view.forms?.hurry();
    if (box case final b?) {
      answer(b, dt, w);
    } else if (choosing) {
      if (battle.mustSend) picking = Picking.monster;
      final n = count;
      if (lists) {
        if (w.up || w.down) chosen = (chosen + (w.down ? 1 : -1)) % n;
      } else {
        if (w.up || w.down) chosen = _to(chosen ^ 2, n);
        if (sideways != 0) chosen = _to(chosen ^ 1, n);
      }
      if (w.use) {
        _go();
      } else if (w.back && !battle.mustSend) {
        picking = picking == Picking.patient ? Picking.item : _first;
        if (_swaps) _nextOut();
      }
    }
    view.advance(dt);
    if (!view.busy && box == null) _follows();
  }

  /// Whatever comes next by itself.
  void _follows() {
    if (_then case final t?) {
      _then = null;
      return t();
    }
    if (battle.wants.isNotEmpty) {
      final (m, id) = battle.wants.removeAt(0);
      view
        ..tell('${m.name} wants to learn ${moves[id]!.name}.', 1.8)
        ..tell('But it knows four moves already.', 1.6);
      _then = () => _askToForget(m, id);
      return;
    }
    if (battle.nextComes) return _nextOne();
    if (!battle.over) {
      // (It goes on by itself: nothing to pick.)
      if (!battle.mustSend && !_swaps && battle.goesOn(Side.mine)) {
        _show(battle.turn(null));
      }
      return;
    }
    if (battle.caught && !_named) {
      _named = true;
      return _askName(battle.monster(Side.theirs));
    }
    if (!_closed) {
      _closed = true;
      for (final l in closing?.call(battle) ?? const <String>[]) {
        view.tell(l, 2);
      }
      return;
    }
    if (_due case final m?) {
      // (Until what it becomes has been read, it waits.)
      if (view.wants({
        (Side.mine, m.kindId),
        (Side.mine, _into(m)!),
      }, also: true))
        _change(m);
    }
  }

  /// Another Warden has one more: you may change yours first.
  void _nextOne() {
    if (_swaps) return;
    if (battle.mustSend) {
      // (Both down: you send yours, and theirs comes out.)
      _asked = true;
      return;
    }
    final mine = battle.monster(Side.mine);
    if (_asked || !(team?.mine.any((m) => m.up && m != mine) ?? false)) {
      return _nextOut();
    }
    _asked = true;
    view.tell(
      '${battle.against} is about to send out ${battle.next!.name}.',
      1.6,
    );
    _then = () =>
        box = Choosing('Change your monster?', const ['Yes', 'No'], (i) {
          if (i == 1) return _nextOut();
          _swaps = true;
          picking = Picking.monster;
        }, back: _nextOut);
  }

  void _nextOut([Monster? mine]) {
    _asked = _swaps = false;
    _show(battle.sendNext(mine));
  }

  void _askName(Monster m) => box = Choosing(
    askName.replaceAll('{it}', m.name),
    const ['Yes', 'No'],
    (i) {
      if (i == 1) return;
      box = Spelling(whatName, (n) => m.called = n);
    },
    back: () {},
  );

  /// A fifth move: which of the four goes for it, or none.
  void _askToForget(Monster m, String id) {
    final name = moves[id]!.name;
    void giveUp() =>
        box = Choosing('Stop learning $name?', const ['Yes', 'No'], (i) {
          if (i == 1) return _askToForget(m, id);
          view.tell('${m.name} did not learn $name.', 1.6);
        }, back: () => _askToForget(m, id));
    box = Choosing(
      'Forget a move to make room for $name?',
      const [
        'Yes', 'No', //
      ],
      (i) {
        if (i == 1) return giveUp();
        box = Choosing(
          'Which one should it forget?',
          [for (final k in m.moveIds) moves[k]!.name],
          (i) {
            final old = moves[m.moveIds[i]]!;
            m.take(id, i);
            view.show([Knows(Side.mine, m, moves[id]!, old)]);
          },
          back: giveUp,
        );
      },
      back: giveUp,
    );
  }

  void _change(Monster m) {
    _changed.add(m);
    final was = m.kind.name, name = m.name;
    final to = _into(m)!;
    view.change(m, to);
    _then = () {
      if (view.kept) return view.tell('$name stopped changing.', 1.8);
      m.change(to);
      view.tell('$name changed into ${_a(m.kind.name)}!', 2.6);
      assert(m.kind.name != was);
      view.show(battle.comesToKnow(m));
    };
  }

  static String _a(String what) =>
      '${'AEIOU'.contains(what[0]) ? 'an' : 'a'} $what';

  int _to(int i, int n) => i < n ? i : chosen;

  void _show(List<Happening> turn) {
    picking = _first;
    view.show(turn);
  }

  void _go() {
    final mine = battle.monster(Side.mine);
    switch (picking) {
      case Picking.what:
        switch (chosen) {
          case 0:
            picking = Picking.move;
          case 1:
            picking = Picking.monster;
          case 2 when bag.isEmpty:
            view.tell('The bag is empty.');
          case 2:
            picking = Picking.item;
            if (chosen >= bag.length) chosen = 0;
          default:
            if (!battle.wild) {
              view.tell("You can't run from another Warden!");
            } else {
              _show(battle.flee());
            }
        }
      case Picking.move:
        final can = battle.usable(Side.mine);
        if (can.isEmpty) return _show(battle.turn(null));
        if (!can.contains(chosen)) {
          return view.tell(
            mine.left[chosen] > 0
                ? "It can't use that now!"
                : 'It has nothing left of that!',
          );
        }
        _show(battle.turn(chosen));
      case Picking.monster:
        final Monster m = team!.mine[chosen];
        if (!m.up) return view.tell('${m.name} cannot fight now!');
        if (identical(m, mine)) return view.tell('${m.name} is out already!');
        if (_swaps) return _nextOut(m);
        if (!battle.mustSend && !battle.canLeave(Side.mine)) {
          return view.tell("${mine.name} can't leave now!");
        }
        _show(battle.send(m));
      case Picking.item:
        final id = bag[chosen], item = items[id]!;
        if (item.ball != null) {
          if (!battle.wild) {
            return view.tell("You can't catch another Warden's monster!");
          }
          team!.take(id);
          return _show(battle.throwBall(item));
        }
        if (item.raises != null) {
          team!.take(id);
          return _show(battle.give(item, mine));
        }
        _medicine = id;
        picking = Picking.patient;
        // (The one that is out first.)
        chosen = team!.mine.indexOf(mine);
      case Picking.patient:
        final item = items[_medicine]!, m = team!.mine[chosen];
        if (!item.helps(m)) return view.tell(noEffect.single);
        void give([int? move]) {
          if (!item.helps(m, move)) return view.tell(noEffect.single);
          team!.take(_medicine);
          _show(battle.give(item, m, move));
        }
        if (!item.asksMove) return give();
        box = whichMove(item, m, give, () {});
    }
  }
}
