/// The world as it is drawn: the place you are in, you in it, the camera
/// over it all and the light of the hour.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';

import '../battle/monsters.dart' show ownKinds, partners;
import '../exports/glb.dart';
import '../world/boxes.dart';
import '../world/people.dart' show Follower, Rester, Someone;
import '../world/place.dart';
import '../world/things.dart' show isClock, partnerSpot;
import '../world/walker.dart';
import '../world/ways.dart';
import '../world/world.dart';
import 'effects_view.dart';
import 'battle_view.dart' show Ground;
import 'held_view.dart';
import 'model.dart';
import 'monster_view.dart';
import 'walk_camera.dart';
import 'person_view.dart';
import 'spotted_mark_view.dart';
import 'phone_view.dart';
import 'shadow.dart';

typedef ReadFile = Future<Uint8List> Function(String path);

/// The places the game has now, by their files.
const placeFiles = [
  'home_bedroom', 'home_downstairs', 'town', 'road_1', 'lab_inside', //
  'rival_house', 'rival_bedroom', //
  'gamer_house', 'neighbour_house', 'couple_house', 'couple_bedroom',
  'town_2', 'heal_inside', 'store_inside', //
  'ochre_house', 'plum_house', 'plum_bedroom',
];

class WorldView {
  WorldView._(
    this.world,
    this._file,
    this._blots,
    this.you,
    this._monsters,
    this._effects,
    this._marked,
    this._held,
  ) {
    scene.root
      ..add(you.root)
      ..add(_effects.root);
  }

  /// What is always there: you, the monsters, and of every place only its
  /// marks. All else is read as you come to it ([_tend]).
  static Future<WorldView> open(
    ReadFile file, {
    List<String> of = placeFiles,
    List<(End, End)> joined = ways,
  }) async {
    final marked = {
      for (final id in of)
        id: Place.marked(
          id,
          jsonDecode(utf8.decode(await file('$id.marks.json'))) as Json,
        ),
    };
    final blots = await imageFromBytes(await file(shadowFile));
    final you = await _person(file, blots, 'you', 'idle');
    final v = WorldView._(
      World({...marked}, walks: you.walks, runs: you.runs, ways: joined),
      file,
      blots,
      you,
      {},
      await EffectsView.load(const [
        'emote_exclaim',
        'coat_embers',
        'coat_drips',
        'mouth_froth',
        'mouth_drool',
        'coat_spores', //
      ], file),
      marked,
      {
        for (final id in const ['potion', 'parcel'])
          id: await HeldView.load(await file('item_$id.glb')),
      },
    );
    v.world.ready = v.ready;
    v.scene.root.add(v.spottedMarks.root);
    await v.spottedMarks.load(file);
    return v;
  }

  /// With every place there is, for as long as it is used: what is gone into
  /// at once, with no black between (films, tests).
  /// ([monsters]: those of them that may walk with you.)
  static Future<WorldView> load(
    ReadFile file, {
    List<String> of = placeFiles,
    List<(End, End)> joined = ways,
    List<String> monsters = ownKinds,
  }) async {
    final v = await open(file, of: of, joined: joined);
    for (final id in of) {
      await v.fetch(id);
    }
    for (final k in monsters) {
      await v._monster(k);
    }
    v
      .._all = true
      ..world.ready = null
      ..advance(0);
    return v;
  }

  static Future<PersonView> _person(
    ReadFile file,
    ui.Image blots,
    String id,
    String rest,
  ) async {
    final p = await PersonView.load(await file('$id.glb'), rest: rest);
    p.root.add(shadowUnder(blots, 0.95, 0.8));
    return p;
  }

  final ReadFile _file;
  final ui.Image _blots;

  /// What is known of the places that are not read.
  final Map<String, Place> _marked;

  /// What somebody can hold out to you.
  final Map<String, HeldView> _held;

  /// Every place is read, and stays.
  bool _all = false;

  /// Gets ready for the screen what the surfaces are painted with, before
  /// they are seen ([afresh]: and lets go of all it had). Null: nothing to
  /// wait for.
  Future<void> Function(List<Surface>, {required bool afresh})? settles;
  bool _settled = true, _stale = false;

  /// What is being read now, and the faults there were (when to try again).
  final _reading = <String, Future<void>>{};
  final _again = <String, DateTime>{};

  /// Who comes to a place without being there from the start.
  static const _comes = {
    'town': ['professor'],
    'lab_inside': ['professor', 'rival'],
  };

  Set<String> _folk(String place) => {
    ...?_comes[place],
    for (final p in world.people)
      if (p.place == place) p.looks,
  };

  bool _has(String place) =>
      _rooms.containsKey(place) &&
      _folk(place).every(_others.containsKey) &&
      (place != _lab || partners.every(_monsters.containsKey));
  static const _lab = 'lab_inside';

  /// Reads one of the monsters, if it is not there yet.
  final _coming = <String, Future<void>>{};
  Future<void> _monster(String kind) => _monsters.containsKey(kind)
      ? Future.value()
      : _coming[kind] ??=
            () async {
              final m = await MonsterView.load(await _file('$kind.glb'));
              m.root.add(shadowUnder(_blots, m.size[0] * 1.5, m.size[2] * 1.2));
              _monsters[kind] = m;
            }().whenComplete(() {
              _coming.remove(kind);
            });

  /// Whoever walks with you or your rival is read as it comes; those that
  /// nobody has with them any more are let go.
  void _tendMonsters() {
    final now = DateTime.now();
    final want = {?world.follower?.kind, ?world.rivalsOwn?.kind};
    for (final k in want) {
      if (_monsters.containsKey(k) || _coming.containsKey(k)) continue;
      if (_again[k]?.isAfter(now) ?? false) continue;
      _monster(k).catchError((Object e, StackTrace s) {
        _again[k] = DateTime.now().add(const Duration(seconds: 2));
        Error.throwWithStackTrace(e, s);
      });
    }
    if (_all || _reading.isNotEmpty || _coming.isNotEmpty) return;
    final lab = _wanted(1.5).contains(_lab) || _shown?.id == _lab;
    for (final k in [..._monsters.keys]) {
      if (want.contains(k) || lab && partners.contains(k)) continue;
      final m = _monsters.remove(k)!;
      _shows(m.root, false);
      m.drop();
    }
  }

  /// Whether [place] can be gone into; the one you are in, be seen.
  bool ready(String place) => _has(place) && (place != _shown?.id || _settled);

  /// The places read now.
  Iterable<String> get read => _rooms.keys;

  /// Whether something is being read, or is about to be.
  bool get busy => !_settled || _reading.isNotEmpty || !_wanted().every(_has);

  /// Whether [who] is in the picture's scene.
  bool shows(String who) =>
      _others.containsKey(who) &&
      scene.root.children.contains(_others[who]!.root);

  /// Reads [place], and everyone in it.
  Future<void> fetch(String place) =>
      _reading[place] ??= _fetch(place).whenComplete(() {
        _reading.remove(place);
      });

  Future<void> _fetch(String id) async {
    if (!_rooms.containsKey(id)) {
      final m = await readModel(await _file('$id.glb'), _roomOf(id));
      final (place, pieces) = m.also;
      _rooms[id] = m.node;
      _models[id] = m;
      if (place.outdoor) _pieces[id] = pieces;
      if (id == 'home_downstairs') {
        final phone = _phone = await PhoneView.load(
          await _file('you_phoneHandset.glb'),
          m.node.find('obj_phone')!,
          you,
        );
        world.phoneMoves = phone.moves;
      }
      world.take(place);
    }
    if (id == _lab) {
      for (final k in partners) {
        await _monster(k);
      }
    }
    for (final who in _folk(id)) {
      if (_others.containsKey(who)) continue;
      final v = await _person(_file, _blots, who, _otherFiles[who]!);
      _others[who] = v;
      for (final p in world.people) {
        if (p is Rester && p.looks == who) p.before = v.before;
      }
      if (who == 'road_walker') {
        final gives = v.clip('giveItem');
        double long(String move) =>
            (v.clip(move)['duration']! as num).toDouble();
        world.giving = (
          hands: (gives['handoffAt']! as num).toDouble(),
          over: long('giveItem'),
          up: long('benchUp'),
          down: long('benchSit'),
        );
      }
    }
  }

  // (On another core: it holds only the name.)
  static (Place, List<_Piece>) Function(GlbFile, Node) _roomOf(String id) =>
      (glb, room) {
        final place = Place.of(id, glb);
        if (!place.outdoor) return (place, const []);
        _open(room);
        return (place, _piecesIn(room));
      };

  /// So near a door, or the end of a road, what is beyond it is read,
  /// metres; the road's from [roadAhead] on if you are going that way. (What
  /// has been read stays until you are half as far again: two areas at once
  /// only about where they meet.)
  static const doorNear = 14.0, roadNear = 20.0, roadAhead = 60.0;

  /// What may be wanted soon, the soonest first.
  List<String> _wanted([double far = 1]) {
    final w = world, here = w.places[w.place.id]!, at = w.you;
    final near = <(double, String)>[];
    void add(Spot? s, String? to, double within, [double ahead = 0]) {
      if (s == null || to == null) return;
      final dx = s.x - at.x, dz = s.z - at.z, d = math.sqrt(dx * dx + dz * dz);
      final on = math.sin(at.facing) * dx + math.cos(at.facing) * dz > 0;
      if (d < (on ? math.max(within, ahead) : within) * far) near.add((d, to));
    }

    for (final s in here.spots) {
      add(s, _named[s.to], doorNear);
    }
    for (final (a, b) in w.ways) {
      for (final (from, to) in [(a, b), (b, a)]) {
        if (from.place != here.id || !_marked.containsKey(to.place)) continue;
        add(here.spot(from.spot), to.place, roadNear, roadAhead);
      }
    }
    near.sort((a, b) => a.$1.compareTo(b.$1));
    return {
      ?w.leads,
      here.id,
      for (final (_, id) in near) id,
      ?_streetOf(here.id),
    }.toList();
  }

  /// The places by the names their doors have for them.
  late final _named = <String?, String>{
    for (final p in _marked.values) p.called: p.id,
  };

  /// The area out of doors a house stands in (itself, out of doors).
  final _streets = <String, String?>{};
  String? _streetOf(String place) => _streets[place] ??= () {
    final seen = {place}, next = [place];
    while (next.isNotEmpty) {
      final p = _marked[next.removeAt(0)]!;
      if (p.outdoor) return p.id;
      for (final s in p.spots) {
        final to = _named[s.to];
        if (to != null && seen.add(to)) next.add(to);
      }
      // (A door out of doors knows its house; not every house its street.)
      for (final q in _marked.values) {
        if (q.spots.any((s) => s.to == p.called) && seen.add(q.id)) {
          next.add(q.id);
        }
      }
    }
    return null;
  }();

  /// Reads what may be wanted soon, one place after another, and lets go of
  /// what you have left behind.
  void _tend() {
    if (_all) return;
    final now = DateTime.now();
    for (final id in _wanted()) {
      if (_has(id) || _reading.containsKey(id)) continue;
      // (What is waited for waits for nothing else.)
      final waited = id == world.leads || id == world.place.id;
      if (_reading.isNotEmpty && !waited) break;
      if (_again[id]?.isAfter(now) ?? false) continue;
      _again.remove(id);
      fetch(id).catchError((Object e, StackTrace s) {
        // (Not over and over at once; and known of.)
        _again[id] = DateTime.now().add(const Duration(seconds: 2));
        Error.throwWithStackTrace(e, s);
      });
      break;
    }
    if (world.leads != null || _reading.isNotEmpty) return;
    final keep = {..._wanted(1.5), ?_shown?.id};
    for (final id in [..._rooms.keys]) {
      if (!keep.contains(id)) _drop(id);
    }
    final folk = {for (final id in keep) ..._folk(id)};
    for (final id in [..._others.keys]) {
      if (folk.contains(id)) continue;
      final v = _others.remove(id)!;
      _shows(v.root, false);
      v.letGo();
    }
  }

  void _drop(String id) {
    world.take(_marked[id]!);
    _rooms.remove(id);
    _models.remove(id)!.letGo();
    _pieces.remove(id);
    _clocks.remove(id);
    _lit.remove(id);
    _hands.removeWhere((k, _) => k.$1 == id);
    _needles.removeWhere((k, _) => k.$1 == id);
    _made.clear();
    if (id == 'home_downstairs') _phone = null;
    if (_marked[id]!.outdoor) _stale = true;
  }

  /// Where it is so dim that by day too what is lit in the file is lit.
  static const _dim = {'town_2'};
  final _made = <Node, bool>{};

  /// Lamps and windows, in each area: whether they are lit.
  final _lit = <String, bool>{};
  void _lights() {
    if (!_shown!.outdoor) return;
    final lit = world.clock.daylight < 0.6;
    if (lit == _lit[_shown!.id]) return;
    _lit[_shown!.id] = lit;
    void walk(Node n) {
      final on = n.name.endsWith('_glow') || n.name.endsWith('_panes_lit');
      if (on || n.name.endsWith('_glow_off') || n.name.endsWith('_panes')) {
        final made = _made[n] ??= n.visible;
        n.visible = !lit && _dim.contains(_shown!.id) ? made : lit == on;
      }
      n.children.forEach(walk);
    }

    walk(_rooms[_shown!.id]!);
  }

  /// The bedroom clock: stopped where it was made until it is set, then the
  /// game's time.
  void _clockHands() {
    if (!world.story.clockSet) return;
    final t = world.clock.time;
    final s = t.hour % 12 * 3600 + t.minute * 60 + t.second;
    // (Every room's clock keeps the same time.)
    final place = _shown!, room = _rooms[place.id]!;
    final clocks = _clocks[place.id] ??= [
      for (final t in place.things)
        if (isClock(t.name)) t.name,
    ];
    for (final clock in clocks) {
      for (final (hand, turn) in const [
        ('hourHand', 43200), ('minuteHand', 3600), ('secondHand', 60), //
      ]) {
        final h = _hands.putIfAbsent((
          place.id,
          '${clock}_$hand',
        ), () => room.find('${clock}_$hand'));
        h?.rotation = Quaternion.axisAngle(
          Vector3(0, 0, -1),
          2 * math.pi * (s % turn) / turn,
        );
      }
    }
  }

  final _hands = <(String, String), Node?>{};
  final _clocks = <String, List<String>>{};

  /// Who else there is, and what they do while nothing is asked of them.
  static const _otherFiles = {
    'professor': 'idle',
    'rival': 'idle',
    'rival_sister': 'tableListen',
    'lab_bench': 'think',
    'lab_tubes': 'standHandsBack',
    'town_fence': 'standHandsHips',
    'town_lower': 'idle',
    'road_walker': 'benchIdle',
    'road_jumper': 'idle',
    'road_warden_1': 'lookAround',
    'road_warden_2': 'idle',
    'road_warden_3': 'think',
    'road_warden_4': 'standHandsHips',
    'road_warden_5': 'standHandsBack',
    'town2_sleeper': 'sleep',
    'town2_kin': 'idle',
    'town2_hall': 'idle',
    'town2_pond': 'idle',
    'town2_far_side': 'idle',
    'town2_healer': 'idle',
    'heal_keeper': 'standEasy',
    'heal_friends': 'standHandsBack',
    'heal_bench': 'benchIdle',
    'heal_visitor': 'idle',
    'shop_clerk': 'standEasy',
    'shop_customer': 'think',
    'ochre_sitter': 'tableListen',
    'ochre_keeper': 'standHandsHips',
    'plum_sewer': 'tableListen',
    'plum_sitter': 'tableListen',
  };

  /// What some do while they speak.
  static const _speaks = {
    'rival_sister': 'tableTalk',
    'lab_bench': 'talkCalm',
    'lab_tubes': 'talkCalm',
    'town_fence': 'talkExplain',
    'town_lower': 'talkExplain',
    'road_walker': 'benchTalk',
    'road_jumper': 'talkExplain',
    'road_warden_1': 'talkExcited',
    'road_warden_2': 'talkExcited',
    'road_warden_3': 'talkExplain',
    'road_warden_4': 'talkCalm',
    'road_warden_5': 'talkArgue',
    'town2_kin': 'talkExplain',
    'town2_hall': 'talkArgue',
    'town2_pond': 'talkCalm',
    'town2_far_side': 'talkWhisper',
    'town2_healer': 'talkCalm',
    'heal_keeper': 'talkCalm',
    'heal_friends': 'talkExplain',
    'heal_bench': 'benchTalk',
    'heal_visitor': 'talkExcited',
    'shop_clerk': 'talkCalm',
    'shop_customer': 'talkCalm',
    'ochre_sitter': 'tableTalk',
    'ochre_keeper': 'talkExplain',
    'plum_sewer': 'tableTalk',
    'plum_sitter': 'tableTalk',
  };

  /// Every gate that can stands open.
  static void _open(Node n) {
    final open = n.children.where((c) => c.name.endsWith('_state_open'));
    if (open.isNotEmpty) {
      for (final c in n.children) {
        if (c.name.contains('_state_')) c.visible = identical(c, open.first);
      }
    }
    n.children.forEach(_open);
  }

  final World world;
  final PersonView you;

  // What has been read.
  final _rooms = <String, Node>{};
  final _models = <String, Model<Object?>>{};
  final _others = <String, PersonView>{};
  PhoneView? _phone;
  final Map<String, MonsterView> _monsters;
  final EffectsView _effects;
  /// The mark over whoever sees you: which one is its to say (`use`).
  final spottedMarks = SpottedMarkView();

  final scene = Scene(sky: 0xFF07080A, fogNear: 200, fogFar: 400);
  final camera = Camera(fov: 55, near: 0.08);
  late final walking = WalkCamera(camera);
  Place? _shown;

  double aspect = 1.15;

  // How the player turns the camera now.
  double _lookX = 0, _lookY = 0, _dragX = 0, _dragY = 0;
  void looks(double x, double y, double dragX, double dragY) {
    _lookX = x;
    _lookY = y;
    _dragX += dragX;
    _dragY += dragY;
  }

  void advance(double dt) {
    _tend();
    // (Not read yet: all is black.)
    if (!world.place.whole) return;
    final w = world, p = w.you;
    if (!identical(w.place, _shown)) {
      _show(w.place);
    } else if (!identical(w.you, _seenYou)) {
      _behindYou();
    }
    you
      ..stand(p.x, p.y, p.z, p.facing)
      ..advance(
        dt,
        speed: p.speed,
        move: switch (w.phoning) {
          Phoning.pickUp => 'phonePickUp',
          Phoning.listen => 'phoneListen',
          Phoning.hangUp => 'phoneHangUp',
          null => w.leap == null ? 'idle' : 'jumpBigForward',
        },
        pace: w.leap?.pace ?? 1,
      );
    _phone?.show(up: w.handsetUp);
    _people(dt);
    _partners(dt);
    _ring();
    _startle();
    _follow(dt);
    _branches(dt);
    _lights();
    _clockHands();
    _seen(camera);
    _effects.advance(dt, camera);
    spottedMarks.advance(dt, camera);
  }

  /// The trees that are without their branches now, and for how long nothing
  /// of those has been in the way.
  final _bare = <int, double>{};
  Iterable<int> get bare => _bare.keys;
  final _needles = <(String, int), List<Node>>{};

  /// Where you stand under a tree yourself there is no place for the camera
  /// without branches right before it, or before you: that tree is without
  /// them for as long.
  void _branches(double dt) {
    final p = _shown!;
    if (p.trees.isEmpty) return;
    final from = camera.position, far = walking.distance - 0.3;
    final up = math.tan(camera.fov * math.pi / 360);
    final right = Vector3(math.cos(camera.yaw), 0, -math.sin(camera.yaw));
    final on = Vector3(
      -math.sin(camera.yaw) * math.cos(camera.pitch),
      math.sin(camera.pitch),
      -math.cos(camera.yaw) * math.cos(camera.pitch),
    );
    final top = right.cross(on);
    final hits = <int, int>{}, one = <int>{};
    void look(Vector3 to, int counts) {
      one.clear();
      p.leaves.clear(from.x, from.y, from.z, to.x, to.y, to.z, one);
      for (final t in one) {
        hits[t] = (hits[t] ?? 0) + counts;
      }
    }

    for (final x in const [-0.9, -0.45, 0.0, 0.45, 0.9]) {
      for (final y in const [-0.7, 0.0, 0.7]) {
        look(from + (on + right * (x * up * aspect) + top * (y * up)) * far, 1);
      }
    }
    final you = world.you;
    for (final high in const [1.5, 0.9]) {
      look(Vector3(you.x, you.y + high, you.z), 3);
    }
    for (final MapEntry(key: t, value: n) in hits.entries) {
      if (n >= 3 || _bare.containsKey(t)) _bare[t] = 0;
    }
    for (final t in [..._bare.keys]) {
      final gone = _bare[t] = _bare[t]! + dt;
      if (gone > 0.6) _bare.remove(t);
      _branched(p.id, t, gone > 0.6);
    }
  }

  void _branched(String place, int tree, bool has) {
    final all = _needles[(place, tree)] ??= () {
      final found = <Node>[];
      void walk(Node n) {
        if (!n.visible && !n.name.startsWith('obj_')) return;
        if (n.name.endsWith('needle')) found.add(n);
        n.children.forEach(walk);
      }

      walk(_rooms[place]!.find(world.places[place]!.trees[tree])!);
      return found;
    }();
    for (final n in all) {
      n.visible = has;
    }
  }

  void _allBranches() {
    for (final t in _bare.keys) {
      _branched(_shown!.id, t, true);
    }
    _bare.clear();
  }

  void _shows(Node n, bool shown) {
    final all = scene.root.children;
    if (shown == all.contains(n)) return;
    shown ? all.add(n) : all.remove(n);
  }

  void _people(double dt) {
    // (Whose words are in the box: their mouth goes.)
    final said = switch (world.box) {
      final Saying b when !b.whole => b.page.split(':').first,
      _ => '',
    };
    (String, PersonView)? giving;
    for (final p in world.people) {
      final v = _others[p.looks], here = p.place == _shown!.id;
      if (v == null) continue;
      _shows(v.root, here);
      if (!here) continue;
      v
        ..stand(p.x, p.y, p.z, p.facing, seat: p.seat)
        ..advance(
          dt,
          speed: p.speed,
          move:
              p.doing ??
              (identical(p, _speaker) ? _speaks[p.id] : null) ??
              v.rest,
          talking: said.isNotEmpty && said == world.nameOf(p),
        );
      if (p.gives case final what?) giving = (what, v);
    }
    for (final MapEntry(key: what, value: held) in _held.entries) {
      held.show(what == giving?.$1 ? giving?.$2 : null);
    }
  }

  /// How tall one of [kind] is, metres.
  double sizeOf(String kind) => _monsters[kind]!.size[1].toDouble();

  /// Taller than this it waits outside, metres.
  static const _tooTall = 1.5;

  void _partners(double dt) {
    _tendMonsters();
    for (final k in _monsters.keys) {
      final i = partners.indexOf(k);
      final m = _monsters[k]!, his = world.rivalsOwn;
      final f = world.follower?.kind == k
          ? world.follower
          : (his?.kind == k ? his : null);
      final inLab = _shown!.id == 'lab_inside';
      // (The one your rival left with is gone.)
      final here = f == null
          ? inLab && i >= 0 && world.partnerOn('$partnerSpot${i + 1}') == k
          : (f == his
                ? inLab
                : !f.hidden && (_shown!.outdoor || m.size[1] < _tooTall));
      // (Known before it is seen: it is set down where it has room.)
      f
        ?..sized = k
        ..behind = math.max(Follower.near, 0.5 + 1.25 * m.ahead)
        ..ahead = m.ahead
        ..eye = (camera.position.x, camera.position.z)
        ..wide = m.size[0].toDouble()
        ..long = m.size[2].toDouble();
      if (here != scene.root.children.contains(m.root)) {
        _shows(m.root, here);
        here ? m.cling(_effects) : m.letGo();
      }
      if (!here) continue;
      if (f == null) {
        final t = _shown!.thing('$partnerSpot${i + 1}')!;
        m
          ..x = t.x
          ..y = t.top
          ..z = t.z
          ..facing = 0
          ..play('idle')
          ..advance(dt);
        continue;
      }
      // At the gait that suits its hurry.
      var gait = 'idle';
      if (f.speed > 0.05) {
        for (final g in const ['fly', 'walk', 'trot', 'run']) {
          final c = m.clips[g];
          if (c == null || c.pace <= 0) continue;
          gait = g;
          if (c.pace * 1.6 >= f.speed) break;
        }
      }
      final pace = gait == 'idle'
          ? 1.0
          : (f.speed / m.clips[gait]!.pace).clamp(0.6, 2.4);
      m
        ..x = f.x
        ..y = f.y
        ..z = f.z
        ..facing = f.facing
        ..play(gait, fade: 0.16)
        ..advance(dt, pace: pace);
    }
  }

  Someone? _startled;

  /// The mark over whoever has just seen you.
  void _startle() {
    final p = world.startled;
    if (identical(p, _startled)) return;
    _startled = p;
    if (p == null) return;
    final v = _others[p.looks]!;
    if (spottedMarks.play(v.root, v.height)) return;
    _effects.play(
      'emote_exclaim',
      Vector3(p.x, p.y + _others[p.looks]!.height + 0.3, p.z),
      size: 1.6,
      held: 0.5,
    );
  }

  /// One ring and the quiet after it, seconds.
  static const _ringFor = 1.1, _ringEvery = 2.2;
  int _rung = -1;

  /// The phone jumps on its table as it rings, a mark over it each time.
  void _ring() {
    final t = world.ringing;
    final node = _rooms[_shown!.id]!.find('obj_phone');
    if (node == null) return;
    _still ??= node.position;
    _lies ??= node.rotation;
    final on = t != null && t % _ringEvery < _ringFor;
    node
      ..rotation =
          Quaternion.axisAngle(
            Vector3(0, 1, 0),
            on ? math.sin(t * 60) * 0.16 : 0,
          ) *
          _lies!
      ..position =
          _still! + Vector3(0, on ? math.sin(t * 47).abs() * 0.025 : 0, 0);
    if (t == null || t ~/ _ringEvery == _rung) return;
    _rung = t ~/ _ringEvery;
    // (Well out towards the camera: it leans back, and the wall is near.)
    final over = _still! + Vector3(0, 0.25, 0);
    _effects.play(
      'emote_exclaim',
      over + (camera.position - over).normalized() * 1.2,
      size: 2.1,
    );
  }

  Vector3? _still;
  Quaternion? _lies;

  /// The town's own light: mist over it, thinning towards nobody knows what.
  void _air(Place p) {
    if (!p.outdoor) {
      scene
        ..sky = 0xFF07080A
        ..skyHorizon = null
        ..fogNear = 200
        ..fogFar = 400;
      return;
    }
    scene
      ..sky = 0xFF8E9698
      ..skyHorizon = 0xFFA2A9A8
      ..fogColor = 0xFFA2A9A8
      ..ambient = 0xFF6E767C
      ..sunColor = 0xFF45463F
      ..fogNear = 9
      ..fogFar = 85;
  }

  /// Every piece of an outdoor place with the middle of what it takes up
  /// and how far it reaches from there.
  final _pieces = <String, List<_Piece>>{};

  static List<_Piece> _piecesIn(Node room) => [
    for (final top in room.children)
      for (final n in top.children)
        if (n.visible)
          if (n.name.startsWith('area_'))
            // (In this mist neither hills nor clouds are seen.)
            _Piece(n..visible = false, Vector3.zero(), Vector3.zero())
          else
            _reach(n, top.local),
  ];

  static _Piece _reach(Node n, Matrix4 parent) {
    final low = Vector3.all(double.infinity);
    final high = Vector3.all(double.negativeInfinity);
    n.visit(parent, (n, world) {
      final b = n.mesh?.bounds;
      if (b == null || b.isEmpty) return;
      for (var i = 0; i < 8; i++) {
        final p = world.transformed3(
          Vector3(
            b[i & 1 == 0 ? 0 : 3],
            b[i & 2 == 0 ? 1 : 4],
            b[i & 4 == 0 ? 2 : 5],
          ),
        );
        Vector3.min(low, p, low);
        Vector3.max(high, p, high);
      }
    });
    return _Piece(n, low, high);
  }

  /// Out of doors only what the camera can see is drawn.
  /// (In a fight. [round]: what nothing may stand before. [clear]: where no
  /// tall grass is, nor between there and the camera.)
  void _seen(
    Camera camera, {
    List<Vector3> round = const [],
    (double, double)? clear,
  }) {
    if (!_shown!.outdoor) return;
    final up = math.tan(camera.fov * math.pi / 360), across = up * aspect;
    final cy = math.cos(camera.yaw), sy = math.sin(camera.yaw);
    final cp = math.cos(camera.pitch), sp = math.sin(camera.pitch);
    for (final piece in _pieces[_shown!.id]!) {
      final reach = piece.reach;
      if (reach == 0) continue;
      final d = piece.middle - camera.position;
      final x = d.x * cy - d.z * sy, back = d.x * sy + d.z * cy;
      final y = d.y * cp + back * sp, far = d.y * sp - back * cp;
      piece.node.visible =
          far > -reach &&
          far < scene.fogFar + reach &&
          x.abs() < far * across + reach * math.sqrt(1 + across * across) &&
          y.abs() < far * up + reach * math.sqrt(1 + up * up) &&
          // Nor grass right before the camera.
          !(piece.grass && piece.away(camera.position) < 0.5) &&
          // Nor, in a fight, what stands between it and them.
          !(clear != null && piece.grass && piece.by(clear) < _clearing) &&
          !((piece.stands || clear != null && piece.grass) &&
              round.any((to) => piece.crosses(camera.position, to)));
    }
  }

  /// How far round a fight the grass is trodden down.
  static const _clearing = 4.6;

  /// Where you are, as the ground for a fight.
  Ground ground() {
    final p = world.you, place = _shown!;
    final (x, z) = place.roomBy(p.x, p.y, p.z);
    final y = place.solids.floorBelow(x, z, p.y + 1)?.y ?? p.y;
    return Ground(
      _rooms[place.id]!,
      place.solids,
      (x, z),
      high: y,
      air: scene,
      look: (camera) {
        _allBranches();
        _seen(
          camera,
          round: [
            for (final (dx, dz) in const [(0.0, 0.0), (0.9, 0.7), (-0.9, -0.7)])
              Vector3(x + dx, y + 0.3, z + dz),
          ],
          clear: (x, z),
        );
      },
    );
  }

  /// Triangles drawn just now.
  int get drawn {
    var n = 0;
    scene.root.visit(Matrix4.identity(), (m, _) {
      n += m.mesh?.triangleCount ?? 0;
    });
    return n;
  }

  void _show(Place p) {
    if (_shown case final old?) {
      _allBranches();
      scene.root.children.remove(_rooms[old.id]);
    }
    final node = _rooms[p.id]!;
    scene.root.add(node);
    _shown = p;
    _air(p);
    _behindYou();
    _settle(p);
  }

  void _settle(Place p) {
    final settles = this.settles;
    if (settles == null) return;
    // (Houses are small: what they leave behind goes with the next area's.)
    final afresh = _stale && p.outdoor;
    if (afresh) _stale = false;
    _settled = false;
    settles([
      ..._models[p.id]!.surfaces,
      for (final who in _folk(p.id)) ...?_others[who]?.surfaces,
      ...you.surfaces,
    ], afresh: afresh).whenComplete(() {
      if (identical(p, _shown)) _settled = true;
    });
  }

  Walker? _seenYou;

  /// The camera to where you were just put.
  void _behindYou() {
    final you = _seenYou = world.you, p = _shown!;
    walking.begin(
      p.solids,
      p.outdoor
          ? null
          : ((p.extras['width']! as num) / 2, (p.extras['depth']! as num) / 2),
      Vector3(you.x, you.y, you.z),
      you.facing,
      big: _big,
      leaves: p.outdoor ? p.leaves : null,
      // Out of a door: from the street, the house behind you.
      before:
          p.outdoor &&
          p.spots.any(
            (s) =>
                s.name.endsWith('_out') &&
                (s.x - you.x).abs() + (s.z - you.z).abs() < 0.5,
          ),
    );
  }

  /// The camera is to come round behind you.
  bool comeRound = false;

  /// How much the picture goes over to a big one at your side.
  Vector3? get _lean {
    final f = world.follower;
    if (f == null || f.hidden || !f.beside || !_shown!.outdoor) return null;
    // (Half way to it when it swings wide.)
    final by =
        0.4 * ((f.wide - 0.4) / 0.8).clamp(0.0, 1.0) +
        0.12 * f.out.clamp(0.0, 1.0);
    return Vector3((f.x - world.you.x) * by, 0, (f.z - world.you.z) * by);
  }

  /// Which way from you the one that follows is, if it is big enough to
  /// hide you.
  double? get _beast {
    final f = world.follower;
    if (f == null || f.hidden || math.max(f.wide, f.long) < 1.5) return null;
    return math.atan2(f.x - world.you.x, f.z - world.you.z);
  }

  /// Whether you are right below a bank and the camera is up behind it.
  bool get _underBank {
    final you = world.you, c = walking.camera.position;
    return _shown!.banks.any((b) {
      final far = b.before(you.x, you.y, you.z);
      if (far == null || far > 3) return false;
      return (c.x - you.x) * b.back.$1 + (c.z - you.z) * b.back.$2 > far;
    });
  }

  /// How much further off the camera is for the one that follows you.
  double get _big {
    final f = world.follower;
    if (f == null || _monsters[f.kind] == null) return 0;
    // (So that it is in the picture, whole, behind you.)
    if (!_shown!.outdoor) return f.hidden ? 0 : 0.5;
    // (As far as the picture is narrow, but not so far that you are small.)
    final wide = (f.apart + f.wide / 2) / (0.52 * aspect) + f.back - 3.4;
    return math
        .max(f.back + f.long / 2 - 0.6, wide)
        .clamp(0.6, 3.4 + 0.5 * f.out);
  }

  /// Close up on the one you are asked about, above the words.
  void _regard(MonsterView m) {
    const yaw = 0.42, down = -0.2;
    final half = math.tan(camera.fov * math.pi / 360);
    final [w, h, long] = [for (final v in m.size) v.toDouble()];
    final wide = math.max(w, long * 0.8);
    final high = math.max(h / 0.44, wide / (aspect * 0.6));
    final far = high / 2 / half + long / 2;
    camera
      ..yaw = yaw
      ..pitch = down
      ..position = Vector3(
        m.x + math.sin(yaw) * math.cos(down) * far,
        m.y + h / 2 - high * 0.14 - math.sin(down) * far,
        m.z + math.cos(yaw) * math.cos(down) * far,
      );
  }

  void _follow(double dt) {
    final you = world.you, other = world.watched ?? _speaker;
    final thing = other == null ? world.lookedAt : null;
    walking.follow(
      dt,
      Vector3(you.x, you.y, you.z),
      you.facing,
      speed: you.speed,
      lookX: _lookX,
      lookY: _lookY,
      dragX: _dragX,
      dragY: _dragY,
      big: _big,
      round: comeRound,
      face: world.phoning != null,
      lean: _lean,
      beast: _beast,
      under: _underBank,
      wide: aspect,
      speaks: other != null,
      near: [
        if (other != null)
          for (final p in world.people)
            if (p.place == _shown!.id && !identical(p, other))
              Vector3(p.x, p.y, p.z),
      ],
      other: other != null
          ? Vector3(other.x, other.y + WalkCamera.aim, other.z)
          : thing != null
          ? Vector3(
              thing.x,
              ((thing.foot + thing.top) / 2).clamp(you.y + 0.7, you.y + 1.9),
              thing.z,
            )
          : null,
    );
    _dragX = _dragY = 0;
    final asked = world.regarding;
    // (Right at your back there is nothing to see but your back.)
    _shows(this.you.root, asked == null && walking.distance > 0.6);
    if (asked != null) _regard(_monsters[asked]!);
  }

  /// Whose words are in the box, if they stand here.
  Someone? get _speaker {
    final said = switch (world.box) {
      Saying(:final page) => page,
      Choosing(:final question) => question,
      _ => '',
    };
    final name = said.split(':').first;
    for (final p in world.people) {
      if (p.place != _shown!.id) continue;
      if (name == world.nameOf(p)) {
        return p;
      }
    }
    return null;
  }

  /// How the hour colours the picture: red, green and blue times this.
  (double, double, double) get tint {
    final d = world.clock.daylight;
    double mix(double night, double day) => night + (day - night) * d;
    return (mix(0.42, 1), mix(0.5, 1), mix(0.78, 1));
  }
}

/// A piece of an outdoor place and the box it fills.
class _Piece {
  _Piece(this.node, this.low, this.high)
    : middle = (low + high) * 0.5,
      reach = (high - low).length / 2,
      // (You wade in the lower grass; only what is over your head goes.)
      stands = node.name.startsWith(
        RegExp('building|obj_(?!ntdGrass(Knee|Deep))|lining'),
      ),
      grass = node.name.startsWith('obj_ntdGrass');

  /// How far it is from there, on the ground.
  double by((double, double) at) {
    final dx = middle.x - at.$1, dz = middle.z - at.$2;
    return math.sqrt(dx * dx + dz * dz);
  }

  final Node node;
  final Vector3 low, high, middle;
  final bool grass;
  final double reach;

  /// How far [p] is from its box.
  double away(Vector3 p) {
    var sum = 0.0;
    for (var k = 0; k < 3; k++) {
      final d = math.max(0.0, math.max(low[k] - p[k], p[k] - high[k]));
      sum += d * d;
    }
    return math.sqrt(sum);
  }

  /// It stands on the ground (and is not the ground).
  final bool stands;

  /// Whether the way from [a] to [b] goes through its box.
  bool crosses(Vector3 a, Vector3 b) {
    var from = 0.0, to = 1.0;
    for (var k = 0; k < 3; k++) {
      final d = b[k] - a[k];
      if (d.abs() < 1e-9) {
        if (a[k] < low[k] || a[k] > high[k]) return false;
        continue;
      }
      final t = (low[k] - a[k]) / d, u = (high[k] - a[k]) / d;
      from = math.max(from, math.min(t, u));
      to = math.min(to, math.max(t, u));
    }
    return from < to;
  }
}
