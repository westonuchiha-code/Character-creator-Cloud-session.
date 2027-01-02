/// A fight as it is seen: the two monsters face to face, each thing that
/// happened played out one after the other, the camera on them.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../battle/battle.dart';
import '../battle/monsters.dart' as monster;
import '../battle/monsters.dart' show Monster;
import '../battle/moves.dart';
import '../battle/telling.dart';
import '../battle/types.dart' show Element;
import '../exports/glb.dart';
import '../world/place.dart';
import '../world/solids.dart';
import 'battle_camera.dart';
import 'effects_view.dart';
import 'form_change_view.dart';
import 'model.dart';
import 'moments_view.dart';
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
  'Bite': MoveLook(['bite', 'attack'], 'bite_light', 1),
  'Crunch': MoveLook(['bite', 'attack'], 'bite_light', 1.2),
  'Rake': MoveLook(['attack'], 'claw_light', 1),
  'Slasher': MoveLook(['attack'], 'claw_light', 1.2),
  'Iron Claw': MoveLook(['clawSwipe', 'attack'], 'claw_light', 1.1),
  'Root Down': MoveLook(['quake', 'guard']),
  'Sick Dust': MoveLook(
    ['sleepSpores', 'castMagic'],
    'spore_cloud_green',
    1.1,
    true,
  ),
};

MoveLook _plain(Move m) {
  if (m.power == 0) return const MoveLook(['castMagic']);
  final own = m.element.special || m.element == Element.ghost;
  // (By its type, on the one it is done to.)
  final (effect, wide, low) = switch (m.element) {
    Element.fire || Element.dragon => ('vape_fire', 1.3, false),
    Element.water => ('vape_water', 1.3, false),
    Element.electric => ('vape_lightning', 1.3, false),
    Element.ice => ('vape_ice', 1.3, false),
    Element.grass => ('spore_cloud_green', 1.1, true),
    Element.ground || Element.rock => ('vape_earth', 1.2, false),
    Element.flying => ('vape_wind', 1.2, false),
    Element.psychic => ('vape_holy', 1.2, false),
    Element.ghost || Element.dark => ('vape_dark', 1.2, false),
    Element.bug => ('bite_light', 0.9, false),
    Element.poison => ('poison_hit', 1.0, false),
    _ => ('blunt_heavy', 0.7, false),
  };
  return MoveLook([if (own) 'castMagic' else 'attack'], effect, wide, low);
}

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
    this._effects,
    this._own,
  ) {
    _field.root.add(_effects.root);
    at(_own);
  }

  /// How a fight ends and the small rewards (null: their file is not there).
  MomentsView? moments;
  String _element(Side s) =>
      monster.kinds[there[s]!.kindId]!.elements.first.name;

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
    final room = await readModel(await file('$place.glb'), _groundOf(place));
    final v = BattleView._(
      file,
      blots,
      looks,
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
    v.forms = await FormChangeView.load(file);
    await v.fetch(const {});
    try {
      final m = await MomentsView.load(file);
      v._field.root.add(m.root);
      v.moments = m;
    } on Object {
      v.moments = null;
    }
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
  final EffectsView _effects;

  /// Changing form as a screen of its own (null: its scenes are not there).
  FormChangeView? forms;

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
    grown = null;
    _leaveBare();
    battle = b;
    for (final s in Side.values) {
      _of[s] = _monsters[(s, b.monster(s).kindId)]!;
    }
    _place();
    for (final s in Side.values) {
      final m = _of[s]!;
      _field.root.add(m.root);
      _home(s);
      m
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
    moments?.clear();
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
    m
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
      switch (h) {
        case Used():
          // What it did straight away belongs to the same stretch.
          final next = i + 1 < turn.length ? turn[i + 1] : null;
          final own = next is Hurt && next.hit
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
              shots.take(Shot.falls, about: h.side);
              _status[h.side] = null;
              m.play('ko');
              moments?.play(
                'falling',
                on: m,
                element: _element(h.side),
                after: ko.lasts * 0.75,
              );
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
              moments?.play('levelUp', on: m, element: _element(h.side));
              _on(
                h.side,
                'level_up',
                math.max(1.6, m.size[1] * 2),
                at: Vector3(m.x, m.y + 0.02, m.z),
              );
            },
          );
          _wait(0, start: () => grown = null);
        case Knows():
          if (identical(h.monster, battle.monster(h.side))) {
            _wait(
              0,
              start: () => moments?.play(
                'moveLearned',
                on: _of[h.side],
                element: _element(h.side),
              ),
            );
          }
          told(battle, h).forEach(tell);
        case Missed() || NoUse() || Held() || Given() || Learnt() || Notes():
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

    if (forms case final f?) {
      // Its own scene, for as long as that takes (less, if it is hurried).
      late final _Beat scene;
      scene = _Beat(
        600,
        start: () {
          _changing = true;
          f.begin(m.kindId, old, next, _bareScene);
        },
        during: (k) {
          if (_kept) f.keep();
          f.advance(k * 600, camera);
          _changing = f.holds;
          _kept = f.held;
          if (f.over) scene.lasts = 0;
        },
      );
      _beats.add(scene);
      _wait(
        0.3,
        start: () {
          _changing = false;
          _kept = f.held;
          f.end();
          final v = _of[Side.mine] = _kept ? old : next;
          shows(v);
          v.cling(_effects);
        },
      );
      return;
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
    for (final v in [old, next]) {
      v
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
    forms?.end();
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
      _beats.add(
        _Beat(0.42, start: () => m.play('run', fade: 0.08), during: at),
      );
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
          // (As big as what it lands on.)
          final on = math.min(other.size[0], other.size[1]) * 1.15;
          _on(s.other, e, math.max(look.wide, on), low: look.low);
        }
        if (own is Hurt) {
          other.play('hit', fade: 0.04);
          _shake = 0.2 + 0.25 * math.min(1, own.by / 8);
          if (own.hpNow <= 0) {
            moments?.play('lastHit', on: other, element: _element(s.other));
          }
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
    dt = moments?.tick(dt) ?? dt;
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
      m.advance(dt, pace: m.doing == 'run' ? 1 + _pace : 1);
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
    if (alone && (forms?.look(camera, _aspect, _boxes) ?? false)) return;
    if (alone) return _lookAt(_shown!);
    final p = shots.pose;
    final j = math.sin(_time * 70) * _shake * 0.06;
    camera
      ..position = p.eye + Vector3(0, j, 0)
      ..yaw = p.yaw
      ..pitch = p.pitch
      ..fov = p.fov;
    moments?.look(camera, _aspect);
    _ground?.look?.call(camera);
  }
}
