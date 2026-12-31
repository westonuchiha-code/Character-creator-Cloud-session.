/// A fight as it is seen: the two monsters face to face, each thing that
/// happened played out one after the other, the camera on them.
library;

import 'dart:math' as math;

import 'package:engine3d/engine3d.dart';

import '../battle/battle.dart';
import '../battle/moves.dart';
import '../battle/telling.dart';
import '../battle/types.dart' show Element;
import '../world/place.dart';
import '../world/solids.dart';
import 'battle_camera.dart';
import 'effects_view.dart';
import 'monster_view.dart';
import 'shadow.dart';
import 'world_view.dart' show ReadFile;

/// How a move looks: which of its clips the monster does (the first it
/// has), and the effect on the one it is done to.
class MoveLook {
  const MoveLook(this.clips, [this.effect, this.wide = 0.9, this.low = false])
    : blown = false;

  /// Blown out of the mouth at the other one.
  const MoveLook.blown(this.clips, this.effect)
    : wide = 0,
      low = false,
      blown = true;
  final List<String> clips;
  final String? effect;
  final double wide;

  /// From the ground up, not in its middle.
  final bool low;
  final bool blown;
}

/// By the move's name. One not named here is told by [_plain].
const moveLooks = <String, MoveLook>{
  'Claw': MoveLook(['attack'], 'claw_light'),
  'Pinch': MoveLook(['clawSwipe', 'attack'], 'claw_light', 0.8),
  'Thump': MoveLook(['attack'], 'blunt_heavy', 0.8),
  'Hiss': MoveLook(['threat']),
  'Stare': MoveLook(['threat', 'clackCall', 'stampCall']),
  'Bristle': MoveLook(['irritated', 'threat']),
  'Shell Up': MoveLook(['guard']),
  'Kick Silt': MoveLook(['whirl', 'attack'], 'dive_dust', 0.9, true),
  'Reek': MoveLook.blown(['castMagic'], 'poison_breath'),
  'Root Down': MoveLook(['quake', 'guard']),
  'Bad Spores': MoveLook(
    ['sleepSpores', 'castMagic'],
    'spore_cloud_green',
    1.1,
    true,
  ),
};

MoveLook _plain(Move m) =>
    m.power > 0 && !m.element.special && m.element != Element.ghost
    ? const MoveLook(['attack'], 'blunt_heavy', 0.7)
    : const MoveLook(['castMagic']);

/// A stretch of the show.
class _Beat {
  _Beat(this.lasts, {this.start, this.during});
  final double lasts;
  final void Function()? start;

  /// How much of it has gone, 0 to 1.
  final void Function(double k)? during;
  double _gone = 0;
}

/// A place for a fight: what is seen, what is solid, the middle of it.
class Ground {
  Ground(this.room, this.solids, this.middle, {this.air, this.look});
  final Node room;
  final Solids solids;
  final (double, double) middle;

  /// The scene whose sky and mist it has (null: a dark room).
  final Scene? air;

  /// Called for each picture: leaves out what the camera cannot see.
  final void Function(Camera camera)? look;
}

class BattleView {
  BattleView._(this._monsters, this._effects, this._own) {
    scene.root.add(_effects.root);
    at(_own);
  }

  /// Where the fight is: its own room, unless told otherwise.
  final Ground _own;
  Ground? _ground;
  void at(Ground? ground) {
    final g = ground ?? _own;
    if (identical(g, _ground)) return;
    if (_ground case final was?) scene.root.children.remove(was.room);
    scene.root.add(g.room);
    _ground = g;
    _mid = g.middle;
    _solids = g.solids;
    shots = BattleCamera(_solids);
    final air = g.air;
    scene
      ..sky = air?.sky ?? _dark
      ..skyHorizon = air?.skyHorizon
      ..fogColor = air?.fogColor ?? _dark
      ..ambient = air?.ambient ?? _usual.ambient
      ..sunColor = air?.sunColor ?? _usual.sunColor
      ..fogNear = air?.fogNear ?? 200
      ..fogFar = air?.fogFar ?? 400;
  }

  static const _dark = 0xFF07080A;
  static final _usual = Scene();

  static const _effectNames = [
    'coat_embers', 'coat_drips', 'mouth_froth', 'coat_spores', //
    'claw_light',
    'blunt_heavy',
    'spore_cloud_green',
    'poison_breath',
    'dive_dust',
    'buff_up', 'debuff_down', 'poison_hit',
  ];

  static Future<BattleView> load(
    ReadFile file,
    List<String> kinds, {
    String place = 'lab_inside',
    (double, double) spot = (0, 1.6),
  }) async {
    final blots = await imageFromBytes(await file(shadowFile));
    final monsters = <(Side, String), MonsterView>{};
    for (final k in kinds) {
      // (One for each side: two of a kind can meet.)
      final bytes = await file('$k.glb');
      for (final s in Side.values) {
        final m = monsters[(s, k)] = await MonsterView.load(bytes);
        m.root.add(shadowUnder(blots, m.size[0] * 1.6, m.size[2] * 1.3));
      }
    }
    final bytes = await file('$place.glb');
    return BattleView._(
      monsters,
      await EffectsView.load(_effectNames, file),
      Ground(
        await loadGltf(bytes, name: place),
        Place.read(place, bytes).solids,
        spot,
      ),
    );
  }

  final Map<(Side, String), MonsterView> _monsters;
  final EffectsView _effects;
  final scene = Scene(sky: _dark, fogNear: 200, fogFar: 400);
  final camera = Camera(near: 0.05);

  /// The middle of the fight in the place, and what is solid there.
  late (double, double) _mid;
  late Solids _solids;
  late BattleCamera shots;

  /// The picture's shape and the boxes that stand on it.
  void frame(double aspect, List<Part> boxes) => shots.frame(aspect, boxes);

  late Battle battle;
  final _of = <Side, MonsterView>{};

  /// The health as the bars show it.
  final hp = <Side, double>{Side.mine: 0, Side.theirs: 0};
  final _status = <Side, Status?>{};
  Status? statusOf(Side s) => _status[s];

  /// What the text box says now.
  String line = '';
  double _saidFor = 0;

  final _beats = <_Beat>[];
  bool get busy => _beats.isNotEmpty;

  /// Where they stand: mine near, theirs beyond, as far apart as they are
  /// big.
  final _spots = <Side, (double, double)>{};
  static const _pace = 0.5;

  void begin(Battle b) {
    for (final m in _of.values) {
      m.letGo();
      scene.root.children.remove(m.root);
    }
    _beats.clear();
    battle = b;
    for (final s in Side.values) {
      _of[s] = _monsters[(s, b.monster(s).kindId)]!;
    }
    _place();
    for (final s in Side.values) {
      final m = _of[s]!;
      scene.root.add(m.root);
      _home(s);
      m
        ..play('battleIdle', fade: 0)
        ..advance(0)
        ..cling(_effects);
      hp[s] = b.monster(s).hp.toDouble();
      _status[s] = b.monster(s).status;
    }
    shots.begin(_body(Side.mine), _body(Side.theirs));
    _look();
  }

  /// Whoever is in the fight now for [s] comes in place of the last.
  void _send(Side s) {
    final was = _of[s]!..letGo();
    scene.root.children.remove(was.root);
    final m = _of[s] = _monsters[(s, battle.monster(s).kindId)]!;
    _place();
    scene.root.add(m.root);
    Side.values.forEach(_home);
    m
      ..play('battleIdle', fade: 0)
      ..advance(0)
      ..cling(_effects);
    hp[s] = battle.monster(s).hp.toDouble();
    _status[s] = battle.monster(s).status;
    shots.begin(_body(Side.mine), _body(Side.theirs));
  }

  void _place() {
    double reach(Side s) => math.max(_of[s]!.size[0], _of[s]!.size[2]) / 2;
    final far = math.max(1.6, reach(Side.mine) + reach(Side.theirs) + 0.95);
    for (final (s, k) in [(Side.mine, 0.5), (Side.theirs, -0.5)]) {
      // (Across the place, a little towards you.)
      _spots[s] = (_mid.$1 - far * 0.78 * k, _mid.$2 + far * 0.62 * k);
    }
  }

  Body _body(Side s) {
    final m = _of[s]!;
    final (x, z) = _spots[s]!;
    return Body(
      Vector3(x, m.y, z),
      m.size[0].toDouble(),
      m.size[1].toDouble(),
      m.size[2].toDouble(),
    );
  }

  void _home(Side s) {
    final (x, z) = _spots[s]!;
    final (ox, oz) = _spots[s.other]!;
    _of[s]!
      ..x = x
      ..y = _solids.floorBelow(x, z, 1)?.y ?? 0
      ..z = z
      ..facing = math.atan2(ox - x, oz - z);
  }

  /// Letters of [line] to show.
  int get shown => (_saidFor * 60).floor().clamp(0, line.length);

  void _say(String l) {
    line = l;
    _saidFor = 0;
  }

  void _wait(double t, {void Function()? start}) =>
      _beats.add(_Beat(t, start: start));

  /// Says it and leaves it to be read.
  void tell(String l, [double t = 1.15]) => _wait(t, start: () => _say(l));

  /// Plays out what a turn brought.
  void show(List<Happening> turn) {
    for (var i = 0; i < turn.length; i++) {
      final h = turn[i];
      switch (h) {
        case Used():
          // What it did straight away belongs to the same stretch.
          final next = i + 1 < turn.length ? turn[i + 1] : null;
          final own = next is Hurt && next.from == null && !next.recoil
              ? next
              : next is Missed
              ? next
              : null;
          _use(h, own);
          if (own != null) i++;
        case Hurt():
          _bars(h);
          told(battle, h).forEach(tell);
        case Healed():
          _bars(h);
          told(battle, h).forEach(tell);
        case Shifted():
          _wait(
            0.35,
            start: () {
              shots.take(Shot.happens, about: h.side);
              _arrows(h.side, h.by > 0);
            },
          );
          told(battle, h).forEach(tell);
        case Caught():
          _wait(
            0.3,
            start: () {
              shots.take(Shot.happens, about: h.side);
              _status[h.side] = h.status;
              if (h.status == Status.poisoned) _on(h.side, 'poison_hit', 0.6);
            },
          );
          told(battle, h).forEach(tell);
        case Freed():
          _wait(0, start: () => _status[h.side] = null);
          told(battle, h).forEach(tell);
        case Fainted():
          final m = _of[h.side]!;
          final ko = m.clips['ko']!;
          _wait(
            ko.lasts,
            start: () {
              shots.take(Shot.falls, about: h.side);
              m.play('ko');
            },
          );
          told(battle, h).forEach(tell);
        case Fled():
          if (h.away) {
            _wait(0.25, start: () => _of[h.side]!.play('run', fade: 0.08));
          }
          told(battle, h).forEach(tell);
        case Thrown():
          // (How the throw looks is still to be settled.)
          _wait(0.4 + 0.45 * h.shakes, start: () => _say('...'));
          if (h.kept) {
            _wait(
              0,
              start: () {
                final m = _of[h.side]!..letGo();
                scene.root.children.remove(m.root);
              },
            );
          }
          told(battle, h).forEach(tell);
        case Sent():
          final lines = told(battle, h);
          if (lines.length > 1) tell(lines.first);
          _wait(0, start: () => _send(h.side));
          tell(lines.last);
        case Missed() || NoUse() || Held() || Given():
          told(battle, h).forEach(tell);
      }
    }
    if (!battle.over) _wait(0, start: shots.wait);
  }

  /// Arrows up from its feet, or down from its head.
  void _arrows(Side s, bool up) {
    final m = _of[s]!;
    _on(
      s,
      up ? 'buff_up' : 'debuff_down',
      0.8,
      at: up ? Vector3(m.x, m.y + 0.02, m.z) : m.where('head_top'),
    );
  }

  void _on(
    Side s,
    String effect,
    double wide, {
    bool low = false,
    Vector3? at,
  }) {
    final m = _of[s]!;
    at ??= low ? Vector3(m.x, m.y + 0.01, m.z) : m.middle;
    // (Towards the camera, out of its body, and as big as it would be in
    // the middle of it.)
    final way = camera.position - at;
    final out = m.size[2] * 0.4;
    _effects.play(
      effect,
      at + way.normalized() * out,
      wide: wide * (1 - out / way.length),
    );
  }

  void _use(Used u, Happening? own) {
    final s = u.side, m = _of[s]!, other = _of[s.other]!;
    final look = moveLooks[u.move.name] ?? _plain(u.move);
    final name = m.can(look.clips);
    final clip = m.clips[name]!;
    _wait(0, start: () => shots.take(Shot.start, about: s));
    tell(told(battle, u).single, 0.7);
    final contact = u.move.power > 0 && clip.reach > 0;
    final (hx, hz) = _spots[s]!;
    final (ox, oz) = _spots[s.other]!;
    final far = math.sqrt((ox - hx) * (ox - hx) + (oz - hz) * (oz - hz));
    // Near enough for its own reach.
    final k = contact
        ? 1 - (clip.reach * 0.8 + other.size[2] * 0.25) / far
        : 0.0;
    void at(double t) => m
      ..x = hx + (ox - hx) * k * t
      ..z = hz + (oz - hz) * k * t;
    if (contact) {
      final run = m.clips['run']!;
      _beats.add(
        _Beat(0.42, start: () => m.play('run', fade: 0.08), during: at),
      );
      assert(run.loops);
    }
    // (What it does to itself is seen on itself.)
    final to = u.move.shift?.own ?? false ? s : s.other;
    final lasts = clip.loops ? 1.1 : clip.lasts;
    final lands = math.min(clip.lands ?? lasts * 0.5, lasts);
    _wait(
      lands,
      start: () {
        m.play(name, fade: 0.08);
        // (From the side as they meet, or from in front of whoever it is
        // done to.)
        shots.take(
          contact ? Shot.lands : Shot.happens,
          about: contact ? s : to,
        );
      },
    );
    _wait(
      lasts - lands,
      start: () {
        if (own is Missed) {
          other.play('dodge');
          return;
        }
        if (look.effect case final e? when look.blown) {
          // (Its picture reaches a little past the other one.)
          final from = m.where('mouth'), way = other.middle - from;
          _effects.play(
            e,
            from,
            wide: way.length * 1.35,
            way: way.normalized(),
          );
        } else if (look.effect case final e?) {
          _on(s.other, e, look.wide, low: look.low);
        }
        if (own is Hurt) {
          other.play('hit', fade: 0.04);
          _shake = 0.2 + 0.25 * math.min(1, own.by / 8);
        }
      },
    );
    if (contact) {
      _beats.add(
        _Beat(0.3, start: () => m.play('battleIdle'), during: (t) => at(1 - t)),
      );
    }
    _wait(0, start: () => m.play('battleIdle'));
    if (own is Hurt) _bars(own);
    if (own != null) told(battle, own).forEach(tell);
  }

  void _bars(Happening h) {
    final now = switch (h) {
      Hurt() => h.hpNow,
      Healed() => h.hpNow,
      _ => throw ArgumentError(),
    };
    var from = 0.0;
    _beats.add(
      _Beat(
        0.55,
        start: () {
          from = hp[h.side]!;
          if (h is Hurt && h.from != null) {
            _of[h.side]!.play('hit');
            if (h.from == Status.poisoned) _on(h.side, 'poison_hit', 0.6);
          }
        },
        during: (t) => hp[h.side] = from + (now - from) * t,
      ),
    );
  }

  double _shake = 0, _time = 0;

  void advance(double dt) {
    _time += dt;
    _saidFor += dt;
    var left = dt;
    while (_beats.isNotEmpty) {
      final b = _beats.first;
      if (b._gone == 0) b.start?.call();
      b._gone += left + 1e-9;
      if (b._gone < b.lasts) {
        b.during?.call(b._gone / b.lasts);
        break;
      }
      left = b._gone - b.lasts;
      b.during?.call(1);
      _beats.removeAt(0);
    }
    for (final s in Side.values) {
      final m = _of[s]!;
      // Done with being hit or getting out of the way.
      final c = m.clips[m.doing]!;
      if (!c.loops && m.doing != 'ko') {
        _over[s] = (_over[s] ?? 0) + dt;
        if (_over[s]! > c.lasts) m.play('battleIdle');
      }
      if (c.loops) _over[s] = 0;
      m.advance(dt, pace: m.doing == 'run' ? 1 + _pace : 1);
    }
    _shake = math.max(0, _shake - dt);
    _effects.advance(dt, camera);
    shots.advance(dt, waiting: !busy);
    _look();
  }

  final _over = <Side, double>{};

  void _look() {
    final p = shots.pose;
    final j = math.sin(_time * 70) * _shake * 0.06;
    camera
      ..position = p.eye + Vector3(0, j, 0)
      ..yaw = p.yaw
      ..pitch = p.pitch
      ..fov = p.fov;
    _ground?.look?.call(camera);
  }
}
