/// A fight as it is played: what to do is picked, then the turn is shown,
/// until it is over.
library;

import 'dart:math' as math;

import '../battle/battle.dart';
import '../battle/monsters.dart';
import '../battle/team.dart';
import '../scene/battle_view.dart';
import '../world/world.dart' show Wish;

/// What is being picked from.
enum Picking { what, move, monster, item }

class BattlePlay {
  BattlePlay(
    this.view,
    Battle battle, {
    required List<String> opening,
    this.closing,
    this.team,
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
  double black = 1;

  static const whats = ['Fight', 'Team', 'Bag', 'Run'];
  Picking get _first => team == null ? Picking.move : Picking.what;
  late Picking picking;

  /// What the hand is on, and where it was in each.
  int get chosen => _on[picking] ?? 0;
  set chosen(int i) => _on[picking] = i;
  final _on = <Picking, int>{};

  bool get choosing => !view.busy && !battle.over;

  /// All of it seen, to the last word.
  bool get done => !view.busy && battle.over && _closed;

  /// The things in your bag.
  List<String> get bag => [...?team?.bag.keys];

  /// How many there are to pick from.
  int get count => switch (picking) {
    Picking.what => whats.length,
    Picking.move => battle.monster(Side.mine).moveIds.length,
    Picking.monster => team!.mine.length,
    Picking.item => bag.length,
  };

  void advance(double dt, Wish w, {int sideways = 0}) {
    black = math.max(0, black - dt / 0.4);
    if (choosing) {
      if (battle.mustSend) picking = Picking.monster;
      final n = count;
      if (picking == Picking.monster || picking == Picking.item) {
        if (w.up || w.down) chosen = (chosen + (w.down ? 1 : -1)) % n;
      } else {
        if (w.up || w.down) chosen = _to(chosen ^ 2, n);
        if (sideways != 0) chosen = _to(chosen ^ 1, n);
      }
      if (w.use) {
        _go();
      } else if (w.back && !battle.mustSend) {
        picking = _first;
      }
    }
    view.advance(dt);
    if (battle.over && !view.busy && !_closed) {
      _closed = true;
      for (final l in closing?.call(battle) ?? const <String>[]) {
        view.tell(l, 2);
      }
    }
  }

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
          return view.tell('It has nothing left of that!');
        }
        _show(battle.turn(chosen));
      case Picking.monster:
        final Monster m = team!.mine[chosen];
        if (!m.up) return view.tell('${m.name} cannot fight now!');
        if (identical(m, mine)) return view.tell('${m.name} is out already!');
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
        if (mine.hp == mine.maxHp) {
          return view.tell('${mine.name} has all its health.');
        }
        team!.take(id);
        _show(battle.give(item, mine));
    }
  }
}
