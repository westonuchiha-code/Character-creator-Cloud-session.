/// Plays the fight on the field: each turn's outcome becomes a little
/// scene (who moves where, which moves, the effects, the numbers and the
/// camera's shots), timed like the PS1-era fights.
library;

import 'dart:math' as math;

import 'package:character_kit/facet.dart' show FacetFace;
import 'package:engine3d/engine3d.dart';

import 'battle.dart';
import 'director.dart';
import 'effects.dart';
import 'field.dart';

/// A number (or a word) rising over a fighter.
class Popup {
  Popup(this.text, this.kind, this.at, {this.delay = 0});
  final String text;
  final PopupKind kind;
  final Vector3 Function() at;
  double delay;
  double t = 0;
  static const life = 1.6;
  bool get done => t >= life;
}

enum PopupKind { damage, critical, heal, word }

class _Cue {
  _Cue(this.at, this.run);
  final double at;
  final void Function() run;
}

class Show {
  Show(this.battle, this.field, this.director, this.fx) {
    for (final f in battle.all) {
      _aim[f.id] = f.hp;
      _shown[f.id] = f.hp.toDouble();
      _trail[f.id] = f.hp.toDouble();
    }
  }

  final Battle battle;
  final BattleField field;
  final Director director;
  final Map<String, Flipbook> fx;

  final effects = <EffectPlay>[];
  final popups = <Popup>[];

  /// The name of what is being done, shown at the top while it plays.
  String? label;
  Side labelSide = Side.party;

  /// A white flash over the whole screen (a critical hit), 0..1.
  double whiteout = 0;

  // The HP shown: it runs down (or up) to the number once the hit lands,
  // a pale trail following it down a moment later.
  final _aim = <String, int>{};
  final _shown = <String, double>{};
  final _trail = <String, double>{};

  /// HP shown now for [f], and where its trail is.
  double hpOf(Fighter f) => _shown[f.id] ?? f.hp.toDouble();
  double trailOf(Fighter f) => _trail[f.id] ?? f.hp.toDouble();

  final _cues = <_Cue>[];
  double _t = 0, _end = 0;

  bool get busy => _t < _end;

  void _at(double t, void Function() run) {
    _cues.add(_Cue(t, run));
    _end = math.max(_end, t);
  }

  void _start() {
    _cues.clear();
    _t = 0;
    _end = 0;
  }

  /// Plays [dt] seconds on (the camera too, unless a view runs it).
  void update(double dt, {bool camera = true}) {
    if (_cues.isNotEmpty || _t < _end) {
      _t += dt;
      _cues.sort((a, b) => a.at.compareTo(b.at));
      while (_cues.isNotEmpty && _cues.first.at <= _t) {
        _cues.removeAt(0).run();
      }
    }
    for (final e in effects) {
      e.update(dt);
    }
    effects.removeWhere((e) => e.done);
    for (final p in popups) {
      if (p.delay > 0) {
        p.delay -= dt;
      } else {
        p.t += dt;
      }
    }
    popups.removeWhere((p) => p.done);
    whiteout = math.max(0, whiteout - dt * 3);
    for (final e in _aim.entries) {
      final aim = e.value.toDouble();
      final now = _shown[e.key]!;
      final step = math.max(40.0, (aim - now).abs() * 3) * dt;
      _shown[e.key] = (aim - now).abs() <= step
          ? aim
          : now + step * (aim - now).sign;
      final tr = _trail[e.key]!;
      _trail[e.key] = tr <= _shown[e.key]!
          ? _shown[e.key]!
          : math.max(_shown[e.key]!, tr - 90 * dt);
    }
    field.update(dt);
    if (camera) director.update(dt);
  }

  /// The idle each fighter stands in: worn out when low, guarding while
  /// it defends.
  Act idleOf(Fighter f) => f.defending
      ? Act.guard
      : f.low
      ? Act.low
      : Act.idle;

  /// The opening: the camera sweeps round the field and comes down
  /// behind the party, who step into their stances.
  void intro() {
    _start();
    director.show(Shot(ShotKind.establish, angle: 2.6, duration: 4.6));
    for (final (i, id) in BattleField.partyIds.indexed) {
      _at(1.6 + i * 0.35, () {
        field[id].play(Act.enter);
        field[id].setFace(FacetFace.determined);
      });
      _at(1.6 + i * 0.35 + field[id].duration(Act.enter), () {
        field[id].play(Act.idle, fade: 0.3);
      });
    }
    _at(4.4, () {});
  }

  /// The camera for a friend choosing: over its shoulder at [target]
  /// (or at the enemies).
  void menu(Fighter f, {Fighter? target, bool blend = true}) {
    final s = director.shot;
    // (A new target swings the same shoulder round to it.)
    director.show(
      Shot(
        ShotKind.command,
        actor: f.id,
        target: target?.id,
        side: s?.kind == ShotKind.command && s?.actor == f.id ? s!.side : -1,
        duration: 2.4,
      ),
      blend: blend ? 0.55 : 0,
    );
  }

  /// Plays [o] (the fight has already counted it).
  void perform(Outcome o) {
    _start();
    final a = o.actor, t = o.target;
    label = o.command == Command.attack ? null : o.label;
    labelSide = a.side;
    final actor = field[a.id];
    actor.setFace(FacetFace.determined);
    final melee =
        (o.command == Command.attack && a.id != 'bo') ||
        (o.command == Command.skill && (a.id == 'juno' || a.id == 'grunt'));
    if (o.command == Command.defend) {
      _defend(o);
    } else if (o.command == Command.item) {
      _item(o);
    } else if (o.heal) {
      _heal(o);
    } else if (melee) {
      _melee(o);
    } else {
      _spell(o);
    }
    // Back to the idle each stands in, and the label cleared.
    _at(_end + 0.1, () {
      label = null;
      actor.setFace(null);
      for (final f in battle.all) {
        if (!f.alive) continue;
        final x = field[f.id];
        if (x.playing != idleOf(f)) x.play(idleOf(f), fade: 0.3);
      }
      if (t != null) field[t.id].setFace(null);
    });
  }

  /// The opening shot of an action.
  void _open(Fighter a, Fighter? t, double duration) {
    director.direct(
      a.side == Side.party ? Beat.start : Beat.enemyStart,
      actor: a.id,
      target: t?.id,
      duration: duration,
    );
  }

  /// Run (or step, or fly) in, strike, and back.
  void _melee(Outcome o) {
    final a = o.actor, t = o.target!;
    final actor = field[a.id], target = field[t.id];
    final skill = o.command == Command.skill;
    final strike = skill ? Act.skill : Act.attack;
    final face = actor.yawTo(target.pos);
    final dir = (target.pos - actor.home)..y = 0;
    final dist = dir.length;
    dir.normalize();
    final gap = target.reach + actor.reach + 0.55;
    final spot = actor.home + dir * math.max(0.0, dist - gap);
    // How far the dash's own clip carries the body.
    final inTravel = actor.travel(Act.dashIn);
    final outTravel = actor.travel(Act.dashOut);
    final dashIn = math.max(0.6, math.min(actor.duration(Act.dashIn), 0.9));
    final dashOut = math.max(0.6, math.min(actor.duration(Act.dashOut), 1.0));

    var time = 0.0;
    _open(a, t, 1.3);
    time = 0.55;
    _at(time, () {
      actor.play(Act.dashIn, fade: 0.12);
      actor.glide(spot - dir * inTravel, dashIn, yawTo: face);
    });
    _at(time + 0.05, () {
      director.direct(
        Beat.travel,
        actor: a.id,
        target: t.id,
        duration: dashIn + 0.5,
      );
    });
    time += dashIn;
    _at(time, () {
      actor.place(spot, face);
      actor.play(strike, fade: 0.0);
    });
    final swing = actor.duration(strike);
    final hitAt = time + swing * (skill ? 0.5 : 0.42);
    _at(hitAt - 0.22, () {
      director.direct(Beat.impact, actor: a.id, target: t.id, duration: 1.5);
    });
    _at(hitAt, () => _land(o, _strikeFx(a, skill)));
    time += swing;
    _at(time, () {
      actor.play(Act.dashOut, fade: 0.1);
      actor.glide(actor.home - dir * outTravel, dashOut, yawTo: face);
      director.direct(Beat.after, actor: a.id, target: t.id, duration: 2.2);
    });
    time += dashOut;
    _at(time, () {
      actor.place(actor.home);
      actor.play(idleOf(a), fade: 0.0);
      actor.glide(actor.home, 0.35, yawTo: actor.homeYaw);
    });
    _at(time + 0.55, () {});
  }

  String _strikeFx(Fighter a, bool skill) => switch (a.id) {
    'juno' => skill ? 'heavy' : 'slash',
    'kei' => 'slash',
    'grunt' => skill ? 'kick' : 'punch',
    _ => 'bite',
  };

  /// A spell (or a puff from Bo's wand) from where the caster stands.
  void _spell(Outcome o) {
    final a = o.actor, t = o.target!;
    final actor = field[a.id];
    final skill = o.command == Command.skill;
    var time = 0.0;
    if (skill && a.id == 'kei') {
      // The charge: the circle under the feet, the camera close.
      director.direct(Beat.cast, actor: a.id, duration: 2.2);
      actor.play(Act.chant, fade: 0.2);
      _effect('cast', () => actor.pos + Vector3(0, 0.05, 0), scale: 0.9);
      time = 1.5;
    } else {
      _open(a, t, 1.6);
      time = 0.35;
    }
    final act = skill ? Act.skill : Act.attack;
    _at(time, () {
      actor.glide(actor.pos, 0.3, yawTo: actor.yawTo(field[t.id].pos));
      actor.play(act, fade: 0.15);
    });
    final release = time + actor.duration(act) * 0.5;
    _at(release - 0.15, () {
      director.direct(Beat.impact, actor: a.id, target: t.id, duration: 1.8);
    });
    final kind = switch (a.id) {
      'kei' when skill => 'thunder',
      'spider' when skill => 'venom',
      'spider' => 'bite',
      _ => 'screech',
    };
    _at(release, () => _land(o, kind));
    time += actor.duration(act);
    _at(time, () {
      actor.glide(actor.pos, 0.4, yawTo: actor.homeYaw);
      actor.play(idleOf(a), fade: 0.3);
      director.direct(Beat.after, actor: a.id, target: t.id, duration: 2.2);
    });
    _at(time + 0.8, () {});
  }

  /// Bo's heal on a friend.
  void _heal(Outcome o) {
    final a = o.actor, t = o.target!;
    final actor = field[a.id];
    director.direct(Beat.cast, actor: a.id, duration: 2.0);
    actor.play(Act.skill, fade: 0.2);
    final release = actor.duration(Act.skill) * 0.55;
    _at(release - 0.1, () {
      director.show(
        Shot(
          ShotKind.actorClose,
          actor: t.id,
          side: director.rng.nextBool() ? 1 : -1,
          duration: 2.0,
        ),
      );
    });
    _at(release, () {
      _effect('heal', () => field[t.id].pos, scale: 1.1);
      field.flash(field[t.id].pos, power: 1.2, color: 0xFFC8FFD0);
      _number(t, o);
      field[t.id].setFace(FacetFace.smile);
    });
    _at(actor.duration(Act.skill) + 0.4, () {
      director.direct(Beat.after, actor: a.id, duration: 2);
    });
    _at(actor.duration(Act.skill) + 0.9, () {});
  }

  /// A potion, drunk by (or handed to) a friend.
  void _item(Outcome o) {
    final a = o.actor, t = o.target!;
    final actor = field[a.id];
    director.show(
      Shot(ShotKind.actorClose, actor: a.id, side: -1, duration: 2.0),
    );
    actor.play(Act.item, fade: 0.2);
    final use = actor.duration(Act.item) * 0.62;
    _at(use - 0.1, () {
      if (t != a) {
        director.show(
          Shot(ShotKind.actorClose, actor: t.id, side: 1, duration: 1.8),
        );
      }
    });
    _at(use, () {
      _effect('potion', () => field[t.id].pos, scale: 1.0);
      _number(t, o);
      field[t.id].setFace(FacetFace.smile);
    });
    _at(actor.duration(Act.item) + 0.2, () {
      actor.play(Act.idle, fade: 0.3);
      director.direct(Beat.after, actor: a.id, duration: 2);
    });
    _at(actor.duration(Act.item) + 0.7, () {});
  }

  void _defend(Outcome o) {
    final a = o.actor;
    final actor = field[a.id];
    director.show(
      Shot(
        ShotKind.actorClose,
        actor: a.id,
        side: director.rng.nextBool() ? 1 : -1,
        duration: 1.6,
      ),
    );
    actor.play(Act.guard, fade: 0.2);
    _at(0.35, () {
      _effect(
        'guard',
        () => actor.pos + Vector3(0, actor.middle, 0),
        scale: 0.9,
      );
      popups.add(Popup('Guard', PopupKind.word, () => _over(a)));
    });
    _at(1.5, () {});
  }

  /// The hit lands on the target: its effect, its number, the target's
  /// reaction (a flinch, its guard, or going down).
  void _land(Outcome o, String effect) {
    final t = o.target!;
    final target = field[t.id];
    // (Bigger on a bigger target.)
    final size = math.max(1.0, target.height / 1.5);
    if (effect == 'thunder') {
      // Two strikes, the screen flashing with them.
      for (final (i, x) in [0.0, 0.5].indexed) {
        _effect(
          effect,
          () => target.pos + Vector3(x * (i == 0 ? 1 : -1), 0, 0),
          scale: 1.6 * size,
          delay: i * 0.18,
        );
      }
      whiteout = 0.35;
    } else {
      _effect(
        effect,
        () => target.pos + Vector3(0, target.middle, 0),
        scale: size,
      );
    }
    if (o.critical) {
      _effect('critical', () => target.pos + Vector3(0, target.middle, 0));
      whiteout = 0.55;
    }
    final heavy = o.critical || o.command == Command.skill;
    director.shake(heavy ? 0.09 : 0.035);
    field.flash(
      target.pos,
      power: effect == 'thunder' ? 3.0 : (heavy ? 1.4 : 0.8),
      color: switch (effect) {
        'thunder' => 0xFFE8F0FF,
        'venom' => 0xFFB8FF70,
        _ => 0xFFFFE8C0,
      },
    );
    _number(t, o);
    if (o.knockedOut) {
      target.play(Act.ko, fade: 0.1);
      target.setFace(FacetFace.sleepy);
      final ko = target.duration(Act.ko);
      _at(_t + ko, () {
        target.play(Act.down, fade: 0.25);
        field.down.add(t.id);
      });
      _at(_t + ko + 0.2, () {});
    } else if (t.defending) {
      target.play(Act.guard, fade: 0.05);
      _effect(
        'guard',
        () => target.pos + Vector3(0, target.middle, 0),
        scale: 0.8,
      );
    } else {
      target.play(heavy ? Act.hitHeavy : Act.hit, fade: 0.05);
      target.setFace(FacetFace.scared);
      final back = target.duration(heavy ? Act.hitHeavy : Act.hit);
      _at(_t + back, () {
        if (t.alive) target.play(idleOf(t), fade: 0.25);
      });
    }
  }

  Vector3 _over(Fighter f) {
    final x = field[f.id];
    return x.pos + Vector3(0, x.height + 0.15, 0);
  }

  void _number(Fighter t, Outcome o) {
    _aim[t.id] = t.hp;
    popups.add(
      Popup(
        '${o.amount}',
        o.heal
            ? PopupKind.heal
            : o.critical
            ? PopupKind.critical
            : PopupKind.damage,
        () => _over(t),
      ),
    );
    if (o.critical) {
      popups.add(
        Popup('Critical', PopupKind.word, () => _over(t) + Vector3(0, 0.45, 0)),
      );
    }
    if (o.blocked && !o.heal) {
      popups.add(
        Popup('Guard', PopupKind.word, () => _over(t) + Vector3(0, 0.45, 0)),
      );
    }
  }

  void _effect(
    String name,
    Vector3 Function() at, {
    double scale = 1,
    double delay = 0,
  }) {
    final b = fx[name];
    if (b != null) {
      effects.add(EffectPlay(b, at, scale: scale, delay: delay));
    }
  }

  /// The win: the party's victory moves, the camera circling them.
  void victory() {
    _start();
    label = null;
    director.show(Shot(ShotKind.victory, angle: 0, duration: 5));
    for (final (i, f) in battle.party.indexed) {
      if (!f.alive) continue;
      _at(0.3 + i * 0.25, () {
        field[f.id].glide(field[f.id].home, 0.4, yawTo: field[f.id].homeYaw);
        field[f.id].play(Act.victory, fade: 0.3);
        field[f.id].setFace(FacetFace.laughing);
      });
    }
    _at(2.0, () {});
  }

  /// The loss: the camera rises away from the fallen party.
  void defeat() {
    _start();
    label = null;
    director.show(Shot(ShotKind.defeat, duration: 5));
    for (final f in battle.enemies) {
      if (f.alive) _at(0.6, () => field[f.id].play(Act.victory, fade: 0.3));
    }
    _at(2.0, () {});
  }
}
