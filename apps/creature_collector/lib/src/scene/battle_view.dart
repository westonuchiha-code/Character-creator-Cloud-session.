/// A fight as it is seen: the two monsters face to face, each thing that
/// happened played out one after the other, the camera on them.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../battle/battle.dart';
import '../battle/move_looks.dart';
import '../battle/monsters.dart' as monster;
import '../battle/monsters.dart' show Monster;
import '../battle/moves.dart';
import '../battle/telling.dart';
import '../exports/glb.dart';
import '../world/place.dart';
import '../world/solids.dart';
import 'attack_look_player.dart';
import 'battle_camera.dart';
import 'effects_view.dart';
import 'model.dart';
import 'monster_view.dart';
import 'shadow.dart';
import 'world_view.dart' show ReadFile;

/// A stretch of the show.
class _Beat {
  _Beat(this.lasts, {this.start, this.during});

  /// One that only knows how long it is once it [begins].
  _Beat.long(double Function() begins, {this.during}) : lasts = 0 {
    start = () => lasts = begins();
  }
  double lasts;
  void Function()? start;

  /// How much of it has gone, 0 to 1.
  final void Function(double k)? during;
  double _gone = 0;
}

/// A place for a fight: what is seen, what is solid, the middle of it.
class Ground {
  Ground(
    this.room,
    this.solids,
    this.middle, {
    this.high = 0,
    this.air,
    this.look,
  });
  final Node room;
  final Solids solids;
  final (double, double) middle;

  /// How high the ground is there.
  final double high;

  /// The scene whose sky and mist it has (null: a dark room).
  final Scene? air;

  /// Called for each picture: leaves out what the camera cannot see.
  final void Function(Camera camera)? look;
}

class BattleView {
  BattleView._(
    this._file,
    this._blots,
    this._catchLooks,
    this._attackLooks,
    this._effects,
    this._own,
  ) {
    _field.root.add(_effects.root);
    at(_own);
  }

  /// Where the fight is: its own room, unless told otherwise.
  final Ground _own;
  Ground? _ground;
  void at(Ground? ground) {
    final g = ground ?? _own;
    if (identical(g, _ground)) return;
    if (_ground case final was?) _field.root.children.remove(was.room);
    _field.root.add(g.room);
    _ground = g;
    _mid = g.middle;
    _solids = g.solids;
    _high = g.high;
    shots = BattleCamera(_solids);
    final air = g.air;
    _field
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
    'coat_embers', 'coat_drips', 'mouth_froth', 'mouth_drool', 'coat_spores', //
    'claw_light',
    'bite_light',
    'blunt_heavy',
    'vape_fire', 'vape_water', 'vape_lightning', 'vape_ice', 'vape_earth', //
    'vape_wind', 'vape_dark', 'vape_holy',
    'spore_cloud_green',
    'poison_breath',
    'dive_dust',
    'buff_up', 'debuff_down', 'poison_hit', 'level_up', 'level_up_column',
  ];

  /// ([kinds]: those that are there from the start, and stay. All else is
  /// read by [fetch].)
  static Future<BattleView> load(
    ReadFile file,
    List<String> kinds, {
    String place = 'lab_inside',
    (double, double) spot = (0, 1.6),
  }) async {
    final blots = await imageFromBytes(await file(shadowFile));
    final looks = jsonDecode(utf8.decode(await file(catchLooksPath))) as Json;
    final attacks =
        jsonDecode(utf8.decode(await file(attackLooksPath))) as Json;
    final room = await readModel(await file('$place.glb'), _groundOf(place));
    final v = BattleView._(
      file,
      blots,
      looks,
      attacks['looks']! as Json,
      await EffectsView.load([
        ..._effectNames,
        ...(looks['effects']! as List).cast<String>(),
      ], file),
      Ground(room.node, room.also, spot),
    );
    // (What they become: only yours change.)
    v._stay.addAll([
      for (final k in kinds) ...[
        (Side.mine, k),
        (Side.theirs, k),
        if (monster.kinds[k]!.becomes case (_, final to)) (Side.mine, to),
      ],
    ]);
    await v.fetch(const {});
    return v;
  }

  final ReadFile _file;
  final ui.Image _blots;
  final _stay = <(Side, String)>{};

  /// Those the fight or the page that is on needs.
  var _need = <(Side, String)>{};
  Future<void>? _fetching;
  DateTime? _again;

  /// Whether all of [these] can be shown.
  bool has(Iterable<(Side, String)> these) =>
      these.every(_monsters.containsKey);

  /// Has [these] ready, and lets go of the rest. ([has] says when.)
  Future<void> fetch(Set<(Side, String)> these) {
    _need = {...these};
    return _start(these);
  }

  Future<void> _start(Set<(Side, String)> these) =>
      _fetching ??= _fetch(these).whenComplete(() => _fetching = null);
  Future<void> _fetch(Set<(Side, String)> these) async {
    final want = {..._stay, ...these};
    // (One for each side: two of a kind can meet.)
    for (final one in want) {
      if (_monsters.containsKey(one)) continue;
      final m = await MonsterView.load(await _file('${one.$2}.glb'));
      m.root.add(shadowUnder(_blots, m.size[0] * 1.6, m.size[2] * 1.3));
      _monsters[one] = m;
    }
    for (final one in [..._monsters.keys]) {
      final m = _monsters[one]!;
      // (What is needed may be more by now than when this began.)
      if (want.contains(one) ||
          _need.contains(one) ||
          _shown == m ||
          _of.containsValue(m))
        continue;
      _monsters.remove(one);
      m.drop();
    }
  }

  /// [has], and if not, they are on their way. ([also]: with those already
  /// needed, and not in their place.)
  bool wants(Set<(Side, String)> these, {bool also = false}) {
    _need = {if (also) ..._need, ...these};
    if (has(these)) return true;
    if (_fetching != null || (_again?.isAfter(DateTime.now()) ?? false)) {
      return false;
    }
    _start({..._need}).catchError((Object e, StackTrace s) {
      _again = DateTime.now().add(const Duration(seconds: 2));
      Error.throwWithStackTrace(e, s);
    });
    return false;
  }

  static Solids Function(GlbFile, Node) _groundOf(String place) =>
      (glb, _) => Place.of(place, glb).solids;

  final _monsters = <(Side, String), MonsterView>{};
  final Json _catchLooks;

  /// The attack looks by name (the creators' own file).
  final Json _attackLooks;
  final EffectsView _effects;

  /// The look [m] is shown by.
  Json _lookOf(Move m) =>
      (_attackLooks[moveLooks[m.name]] ?? _attackLooks[flailLook])! as Json;

  /// How often each move has been shown: one with other ways of being
  /// shown (its look's `alternates`) takes turns, its own look first.
  final lookTurn = <String, int>{};

  /// The look [m] is shown by this time.
  Json _nextLookOf(Move m) {
    final look = _lookOf(m);
    final others = ((look['alternates'] as List?) ?? const []).cast<Json>();
    if (others.isEmpty) return look;
    final n = lookTurn.update(m.name, (n) => n + 1, ifAbsent: () => 0);
    return [look, ...others][n % (others.length + 1)];
  }

  /// The effects of every attack those who are out can make are read.
  Future<void> effectsReady = Future.value();
  void _wantEffects() {
    final names = <String>{};
    void of(Json? look) {
      for (final s in ((look?['steps'] as List?) ?? const []).cast<Json>()) {
        names.add(s['effect']! as String);
      }
      ((look?['alternates'] as List?) ?? const []).cast<Json>().forEach(of);
    }

    of(_attackLooks[flailLook] as Json?);
    for (final s in Side.values) {
      for (final id in battle.monster(s).moveIds) {
        final m = moves[id]!;
        of(_lookOf(m));
        of(_attackLooks[readyLooks[m.name]] as Json?);
      }
    }
    effectsReady = _effects.want(names);
  }

  /// Who cannot be seen: dug in, or flown up, until its next move.
  final _away = <Side, bool>{};

  /// [s]'s is seen again, with what clings to it.
  void _seen(Side s) {
    if (_away[s] != true) return;
    _away[s] = false;
    _of[s]!
      ..root.scale = Vector3.all(1)
      ..cling(_effects);
  }

  /// The attack that is being shown.
  (Side, AttackLookPlayer)? _acting;

  /// Where the health bars are on their way to.
  final _hpTo = <Side, double>{};

  /// How many effects are to be seen (what clings to the two among them).
  int get effects => _effects.playing;
  final _field = Scene(sky: _dark, fogNear: 200, fogFar: 400);
  Scene get scene => alone ? _bareScene : _field;
  final camera = Camera(near: 0.05);

  /// The middle of the fight in the place, and what is solid there.
  late (double, double) _mid;
  late Solids _solids;
  double _high = 0;
  late BattleCamera shots;

  /// The picture's shape and the boxes that stand on it.
  void frame(double aspect, List<Part> boxes) {
    _aspect = aspect;
    _boxes = boxes;
    shots.frame(aspect, boxes);
  }

  double _aspect = 1;
  List<Part> _boxes = const [];

  late Battle battle;
  final _of = <Side, MonsterView>{};

  /// The health as the bars show it.
  final hp = <Side, double>{Side.mine: 0, Side.theirs: 0};
  final _status = <Side, Status?>{};
  Status? statusOf(Side s) => _status[s];

  /// The level and the whole health as they are shown (they are known
  /// before they are told).
  final level = <Side, int>{}, whole = <Side, int>{};

  /// Who stands there, as it is seen: a change is made before it is shown.
  final there = <Side, Monster>{};

  void _numbers(Side s) {
    final m = there[s] = battle.monster(s);
    hp[s] = m.hp.toDouble();
    whole[s] = m.maxHp;
    level[s] = m.level;
    _status[s] = m.status;
  }

  /// The numbers of the one that came up a level, while that is told.
  Rose? grown;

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
    _whole();
    for (final m in _of.values) {
      m.letGo();
      _field.root.children.remove(m.root);
    }
    _beats.clear();
    _acting?.$2.end();
    _acting = null;
    _away.clear();
    _hpTo.clear();
    grown = null;
    _leaveBare();
    battle = b;
    for (final s in Side.values) {
      _of[s] = _monsters[(s, b.monster(s).kindId)]!;
    }
    _wantEffects();
    _place();
    for (final s in Side.values) {
      final m = _of[s]!;
      _field.root.add(m.root);
      _home(s);
      m
        ..root.scale = Vector3.all(1)
        ..play('battleIdle', fade: 0)
        ..advance(0)
        ..cling(_effects);
      _numbers(s);
    }
    shots.begin(_body(Side.mine), _body(Side.theirs));
    _look();
  }

  /// Who is on the way into what it is kept in, or out of it.
  (Side, CatchLookPlayer, double)? _passing;

  void _whole() {
    _passing?.$2.restore();
    _passing = null;
    _effects.show(const [], camera);
  }

  /// [s]'s monster goes in, or comes [out] again, the way its type does.
  void _pass(Side s, {required bool out}) {
    _beats.add(
      _Beat.long(
        () {
          _whole();
          final m = _of[s]!..letGo();
          if (!out) m.play('battleIdle');
          m.advance(0);
          final (x, z) = _spots[s]!;
          final (ox, oz) = _spots[s.other]!;
          shots.take(Shot.happens, about: s);
          // (Its own side of the place: yours by where you would stand, a wild
          // one's a step before it.)
          final k = s == Side.mine ? -0.45 : 0.45;
          final p = CatchLookPlayer(
            _catchLooks,
            (_catchLooks['elements']! as Json)[monster
                    .kinds[there[s]!.kindId]!
                    .elements
                    .first
                    .name]!
                as String,
            m.root,
            point: Vector3(x + (ox - x) * k, m.y + 0.12, z + (oz - z) * k),
            out: out,
            groundY: m.y,
            shadows: m.shadows,
          );
          _passing = (s, p, 0);
          return p.seconds;
        },
        during: (t) {
          final (s, p, _) = _passing!;
          _passing = (s, p, t * p.seconds);
          if (out && t >= 1) {
            _whole();
            _of[s]!.cling(_effects);
          }
        },
      ),
    );
  }

  /// Whoever is in the fight now for [s] comes in place of the last.
  void _send(Side s) {
    _whole();
    final was = _of[s]!..letGo();
    _field.root.children.remove(was.root);
    final m = _of[s] = _monsters[(s, battle.monster(s).kindId)]!;
    _place();
    _field.root.add(m.root);
    Side.values.forEach(_home);
    _away[s] = false;
    _wantEffects();
    m
      ..root.scale = Vector3.all(1)
      ..play('battleIdle', fade: 0)
      ..advance(0)
      ..cling(_effects);
    _numbers(s);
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
      ..y = _solids.floorBelow(x, z, _high + 1)?.y ?? _high
      ..z = z
      ..facing = math.atan2(ox - x, oz - z);
  }

  /// Letters of [line] to show.
  int get shown => (_saidFor * 60).floor().clamp(0, line.length);

  void _say(String l) {
    line = l;
    _saidFor = 0;
  }

  void _wait(
    double t, {
    void Function()? start,
    void Function(double)? during,
  }) => _beats.add(_Beat(t, start: start, during: during));

  /// Says it and leaves it to be read.
  void tell(String l, [double t = 1.15]) => _wait(t, start: () => _say(l));

  /// Plays out what a turn brought.
  void show(List<Happening> turn) {
    for (var i = 0; i < turn.length; i++) {
      final h = turn[i];
      // (Whoever is dug in or flown up is there to be caught or called.)
      if (h is Thrown || h is Sent) _wait(0, start: () => _seen(h.side));
      switch (h) {
        case Used():
          // What it did straight away belongs to the same stretch: that it
          // missed or did nothing, or every hit of it.
          final own = <Happening>[];
          if (i + 1 < turn.length) {
            final next = turn[i + 1];
            if (next is Missed || next is NoUse) own.add(next);
          }
          while (own.every((o) => o is Hurt) &&
              i + 1 + own.length < turn.length) {
            final next = turn[i + 1 + own.length];
            if (next is! Hurt || !next.hit || next.side != h.side.other) break;
            own.add(next);
          }
          _use(h, own);
          i += own.length;
        case Notes(what: Note.readies, :final move?)
            when _attackLooks[readyLooks[move.name]] != null:
          // It gets ready: dug in, flown up, taking in the light.
          final lines = told(battle, h);
          _wait(0, start: () => shots.take(Shot.start, about: h.side));
          tell(lines.first, 0.7);
          _act(h.side, _attackLooks[readyLooks[move.name]]! as Json);
          lines.skip(1).forEach(tell);
        case Hurt():
          _bars(h);
          told(battle, h).forEach(tell);
        case Healed():
          _bars(h);
          told(battle, h).forEach(tell);
        case Treated():
          if (identical(h.monster, battle.monster(h.side))) {
            if (h.by > 0) _bars(Healed(h.side, h.by, h.hpNow));
            if (h.rid != null) _wait(0, start: () => _status[h.side] = null);
          }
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
              _seen(h.side);
              shots.take(Shot.falls, about: h.side);
              _status[h.side] = null;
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
          // (What it goes into is still to be settled: a spot on the ground.)
          _wait(0, start: () => _say('...'));
          _pass(h.side, out: false);
          _wait(0.4 + 0.45 * h.shakes, start: () => _say('...'));
          if (!h.kept) _pass(h.side, out: true);
          if (h.kept) {
            _wait(
              0,
              start: () {
                final m = _of[h.side]!..letGo();
                _field.root.children.remove(m.root);
                _whole();
              },
            );
          }
          told(battle, h).forEach(tell);
        case Sent():
          final lines = told(battle, h);
          if (lines.length > 1) tell(lines.first);
          // (One that is down is not called back: it is gone already.)
          if (h.back.up) _pass(h.side, out: false);
          _wait(0, start: () => _send(h.side));
          _wait(0, start: () => _say(lines.last));
          _pass(h.side, out: true);
          _wait(0.4);
        case Rose():
          // (Those that are not out are only told of.)
          final out = identical(h.monster, battle.monster(h.side));
          tell(told(battle, h).single, 0.9);
          _wait(
            2.2,
            start: () {
              grown = h;
              if (!out) return;
              level[h.side] = h.level;
              whole[h.side] = h.numbers.first.$2;
              hp[h.side] = hp[h.side]! + h.numbers.first.$3;
              final m = _of[h.side]!..play('victory');
              shots.take(Shot.happens, about: h.side);
              _on(
                h.side,
                'level_up',
                math.max(1.6, m.size[1] * 2),
                at: Vector3(m.x, m.y + 0.02, m.z),
              );
            },
          );
          _wait(0, start: () => grown = null);
        case Missed() ||
            NoUse() ||
            Held() ||
            Given() ||
            Learnt() ||
            Knows() ||
            Notes():
          told(battle, h).forEach(tell);
      }
    }
    if (!battle.over) _wait(0, start: shots.wait);
  }

  /// [m] becomes what it is to become, before your eyes: now the one, now
  /// the other, faster and faster. [keepAsItIs] stops it; [kept] says
  /// whether it was.
  void change(Monster m, String to) {
    _kept = false;
    final old = _monsters[(Side.mine, m.kindId)]!;
    final next = _monsters[(Side.mine, to)]!;
    _beats.add(_Beat(0.35, during: (k) => shade = k));
    _wait(0, start: () => _bare(old, next));
    _beats.add(_Beat(0.4, during: (k) => shade = 1 - k));
    tell('What? ${m.name} is changing!', 1.6);
    void shows(MonsterView v) {
      if (_shown == v) return;
      _bareScene.root.children.remove(_shown?.root);
      _bareScene.root.add(v.root);
      _shown = v;
    }

    var turns = 0.0;
    _beats.add(
      _Beat(
        4,
        start: () => _changing = true,
        during: (k) {
          if (_kept) return shows(old);
          // (From twice a second to ten times.)
          turns = 4 * (2 * k + 4 * k * k);
          shows(turns.floor().isOdd ? next : old);
        },
      ),
    );
    var lit = 0;
    _wait(
      1.4,
      start: () {
        _changing = false;
        final v = _of[Side.mine] = _kept ? old : next;
        shows(v);
        v.cling(_effects);
        if (!_kept) v.play('victory', fade: 0);
      },
      during: (k) {
        if (_kept) return;
        // Light rises all over it, one place after the other.
        final v = next, on = v.size.reduce(math.max).toDouble();
        final m = v.middle, across = math.max(v.size[0], v.size[2]);
        // (From side to side of it, as it is seen.)
        final side = Vector3(math.cos(camera.yaw), 0, -math.sin(camera.yaw));
        const spots = [0.0, 0.8, -0.8, 0.4, -0.4];
        while (lit < spots.length && k >= lit * 0.13) {
          final k = spots[lit++];
          _on(
            Side.mine,
            'level_up_column',
            on * 0.9,
            // (Its light starts a little under its spot.)
            at:
                m +
                side * (across * 0.35 * k) +
                Vector3(0, v.size[1] * 0.2 * k.abs(), 0),
          );
        }
      },
    );
  }

  /// The screen for changing: nothing there but the one that does.
  final _bareScene = Scene(
    sky: 0xFF141B4A,
    skyHorizon: 0xFF5870B4,
    ambient: 0xFF8088A0,
    fogNear: 200,
    fogFar: 400,
  );
  MonsterView? _shown;
  MonsterView? get pictured => _shown;
  double _roundFor = 0;

  /// How black the picture is on the way there.
  double shade = 0;

  /// One [kind] by itself, for the journal, in what [boxes] leave free.
  void portrait(String kind) {
    final v = _monsters[(Side.mine, kind)]!;
    _bare(v, v);
    v.cling(_effects);
    _lookAt(v);
  }

  void endPortrait() {
    _shown?.letGo();
    _of.clear();
    _leaveBare();
  }

  void advancePortrait(double dt) {
    _roundFor += dt;
    _shown!.advance(dt);
    _effects.advance(dt, camera);
    _lookAt(_shown!);
  }

  void _bare(MonsterView old, MonsterView next) {
    for (final v in _of.values) {
      v.letGo();
      _field.root.children.remove(v.root);
    }
    _field.root.children.remove(_effects.root);
    _bareScene.root.children.clear();
    _bareScene.root.add(_effects.root);
    _away.clear();
    for (final v in [old, next]) {
      v
        ..root.scale = Vector3.all(1)
        ..x = 0
        ..y = 0
        ..z = 0
        ..facing = 0
        ..play('battleIdle', fade: 0)
        ..advance(0);
    }
    _of[Side.mine] = _shown = old;
    _tall = [
      for (final v in [old, next])
        math.max(v.size[1].toDouble(), v.where('head_top').y),
    ].reduce(math.max);
    _bareScene.root.add(old.root);
    _say('');
    _roundFor = 0;
    alone = true;
  }

  /// Back to where the fight is.
  void _leaveBare() {
    _bareScene.root.children.clear();
    if (!_field.root.children.contains(_effects.root)) {
      _field.root.add(_effects.root);
    }
    _shown = null;
    shade = 0;
    alone = _changing = _kept = false;
  }

  /// The one that is shown fills what the text box leaves of the picture,
  /// big or small.
  /// How high it reaches: what floats, further than it is tall.
  double _tall = 1;

  void _lookAt(MonsterView v) {
    final wide = v.size[0] * 1.2, long = v.size[2] * 1.2, high = _tall * 1.2;
    final turn = 0.75 + math.min(0.6, _roundFor * 0.05);
    final across = (long * math.sin(turn) + wide * math.cos(turn)) / 2;
    final deep = (long * math.cos(turn) + wide * math.sin(turn)) / 2;
    const fov = 40.0, tilt = 0.14;
    final t = math.tan(fov * math.pi / 360);
    // (What the boxes leave free of the height.)
    var top = 0.0, bottom = 1.0;
    // (The ones as wide as the words' own: not a plate or a button.)
    final widest = _boxes.fold(0.0, (w, b) => math.max(w, b.right - b.left));
    for (final b in _boxes) {
      if (b.right - b.left < widest * 0.9) continue;
      if (b.bottom > 0.9) bottom = math.min(bottom, b.top);
      if (b.top < 0.1) top = math.max(top, b.bottom);
    }
    final free = bottom - top;
    final far =
        deep * 0.6 +
        math.max(
          across / (t * _aspect * 0.98),
          (high / 2 + deep * tilt) / (t * free * 0.95),
        );
    final m = v.middle;
    final at = Vector3(m.x, v.y + high / 2 / 1.2, m.z);
    final level = math.sqrt(1 - tilt * tilt);
    camera
      ..position =
          at +
          Vector3(
            math.sin(turn) * far * level,
            far * tilt,
            math.cos(turn) * far * level,
          )
      ..yaw = turn
      // (Its middle in the middle of the free part.)
      ..pitch = -math.asin(tilt) - math.atan(t * (1 - top - bottom))
      ..fov = fov;
  }

  bool _changing = false, _kept = false;
  bool get kept => _kept;
  void keepAsItIs() {
    if (_changing) _kept = true;
  }

  /// One of them changing, and nobody else there: no names over it.
  bool alone = false;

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
    // (The shot may just have been changed.)
    _look();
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

  void _use(Used u, List<Happening> own) {
    final s = u.side;
    final hurts = own.whereType<Hurt>().toList();
    final failed = own.isNotEmpty && own.first is! Hurt;
    _wait(0, start: () => shots.take(Shot.start, about: s));
    tell(told(battle, u).single, 0.7);
    _act(
      s,
      _nextLookOf(u.move),
      hurts: hurts,
      lands: !failed,
      missed: failed && own.first is Missed,
    );
    // (The bars have gone down as it hit: what is left of that.)
    if (hurts.isNotEmpty) _wait(0.3);
    for (final o in own) {
      told(battle, o).forEach(tell);
    }
  }

  /// [s]'s monster does what [look] shows, to the other or to itself.
  void _act(
    Side s,
    Json look, {
    List<Hurt> hurts = const [],
    bool lands = true,
    bool missed = false,
  }) {
    late AttackLookPlayer p;
    _beats.add(
      _Beat.long(
        () {
          final m = _of[s]!, other = _of[s.other]!;
          _seen(s);
          p = AttackLookPlayer(
            look,
            attacker: m,
            target: other,
            effects: _effects,
            camera: camera,
            hits: math.max(1, hurts.length),
            lands: lands,
            shake: (by) => _shake = math.max(_shake, 0.12 + 0.38 * by),
            hit: (k) {
              if (missed) {
                if (k == 0) other.play('dodge');
              } else if (k < hurts.length) {
                other.play('hit', fade: 0.04);
                _hpTo[s.other] = hurts[k].hpNow.toDouble();
                _shake = math.max(
                  _shake,
                  0.2 + 0.25 * math.min(1, hurts[k].by / 8),
                );
              } else if (lands && k == 0) {
                final c = other.can(p.targetClips);
                if (c != 'idle') other.play(c);
              }
            },
          );
          _acting = (s, p);
          // (From the side as something goes between them, or from in
          // front of whoever it is done to.)
          switch (p.view) {
            case 'side':
              shots.take(Shot.lands, about: s);
            case 'target':
              shots.take(Shot.happens, about: s.other);
            default:
              shots.take(Shot.happens, about: s);
          }
          return p.seconds;
        },
        during: (k) {
          p.at(k * p.seconds);
          if (k < 1) return;
          p.end();
          _acting = null;
          _away[s] = p.staysGone;
          _home(s);
          final m = _of[s]!, other = _of[s.other]!;
          if (m.doing != 'ko') m.play('battleIdle');
          // (What the other did at it, if that goes round and round.)
          if (other.clips[other.doing]!.loops) other.play('battleIdle');
        },
      ),
    );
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
          from = _hpTo.remove(h.side) ?? hp[h.side]!;
          if (h is Hurt && !h.hit) {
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
    _roundFor += dt;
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
      final acts = _acting != null && _acting!.$1 == s ? _acting!.$2 : null;
      m.advance(
        dt,
        pace: m.doing == 'run'
            ? 1 + _pace
            : acts != null && m.doing == acts.clip
            ? acts.pace
            : 1,
      );
    }
    for (final s in [..._hpTo.keys]) {
      final to = _hpTo[s]!, by = whole[s]! * dt / 0.4;
      if ((to - hp[s]!).abs() <= by) {
        hp[s] = to;
        _hpTo.remove(s);
      } else {
        hp[s] = hp[s]! + by * (to - hp[s]!).sign;
      }
    }
    _shake = math.max(0, _shake - dt);
    _effects.advance(dt, camera);
    shots.advance(dt, waiting: !busy);
    _look();
    if (_passing case (_, final p, final t)) {
      p.apply(t);
      _effects.show(p.cues(t), camera);
    }
  }

  final _over = <Side, double>{};

  void _look() {
    if (alone) return _lookAt(_shown!);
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
