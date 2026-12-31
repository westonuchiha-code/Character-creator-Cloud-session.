/// A fight as it is played: your four moves to pick from, then the turn
/// shown, until it is over.
library;

import 'dart:math' as math;

import '../battle/battle.dart';
import '../scene/battle_view.dart';
import '../world/world.dart' show Wish;

class BattlePlay {
  BattlePlay(
    this.view,
    Battle battle, {
    required List<String> opening,
    this.closing,
  }) {
    view.begin(battle);
    for (final l in opening) {
      view.tell(l, 1.6);
    }
  }

  final BattleView view;

  /// What is said when it is over.
  final List<String> Function(bool won)? closing;
  bool _closed = false;
  Battle get battle => view.battle;

  /// How black the picture still is: it comes up out of the dark.
  double black = 1;

  /// The move the hand is on.
  int chosen = 0;

  bool get choosing => !view.busy && !battle.over;

  /// All of it seen, to the last word.
  bool get done => !view.busy && battle.over && _closed;

  void advance(double dt, Wish w, {int sideways = 0}) {
    black = math.max(0, black - dt / 0.4);
    if (choosing) {
      final n = battle.monster(Side.mine).moveIds.length;
      if (w.up || w.down) chosen = _to(chosen ^ 2, n);
      if (sideways != 0) chosen = _to(chosen ^ 1, n);
      if (w.use) _go();
    }
    view.advance(dt);
    if (battle.over && !view.busy && !_closed) {
      _closed = true;
      for (final l in closing?.call(battle.won == Side.mine) ?? const []) {
        view.tell(l, 2);
      }
    }
  }

  int _to(int i, int n) => i < n ? i : chosen;

  void _go() {
    final can = battle.usable(Side.mine);
    if (can.isEmpty) return view.show(battle.turn(null));
    if (!can.contains(chosen)) return view.tell('It has nothing left of that!');
    view.show(battle.turn(chosen));
  }
}
