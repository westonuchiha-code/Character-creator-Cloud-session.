/// The battle field in 3D: the ground, the sky, the six fighters in
/// their places (Juno, Kei and Bo with their gear and their battle
/// moves from the Character Creator; a crowd grunt, a spider and a bat
/// from the Monster Creator), soft shadows under them, and the lights a
/// spell throws on the ground.
library;

// The battle moves live in the Character Creator (package-private files
// there): read only, the way its own tools play them.
// ignore_for_file: implementation_imports

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:app_shell/app_shell.dart' show runInBackground;
import 'package:character_creator/src/catalog.dart' show Shuffle, shuffle;
import 'package:character_creator/src/moves/gear_moves.dart';
import 'package:character_creator/src/moves/moves.dart';
import 'package:character_creator/src/moves/potion_prop.dart';
import 'package:character_creator/src/moves/rig.dart';
import 'package:character_kit/facet.dart';
import 'package:engine3d/engine3d.dart';
import 'package:monster_kit/monster_kit.dart';
import 'package:room_kit/room_kit.dart';

import 'director.dart';

/// What a fighter does, as a clip: each actor has its own for each.
enum Act {
  enter,
  idle,
  low,
  dashIn,
  dashOut,
  attack,
  skill,
  chant,
  hit,
  hitHeavy,
  guard,
  item,
  ko,
  down,
  victory,
}

/// A fighter on the field: a root that moves and turns, clips to play,
/// and its size for the camera.
abstract class Actor {
  Actor(this.id, this.root, this.home, this.homeYaw)
    : pos = home.clone(),
      yaw = homeYaw;

  final String id;
  final Node root;

  /// Its place in the line, and the way it faces there.
  final Vector3 home;
  final double homeYaw;
  Vector3 pos;
  double yaw;

  /// Height, middle (for the camera) and how far its body reaches round
  /// its root (for striking distance).
  double get height;
  double get middle;
  double get reach;

  /// How long [act]'s clip lasts.
  double duration(Act act);

  /// How far forward (metres) the clip of [act] carries the body by its
  /// end (a step forward), the root following after.
  double travel(Act act) => 0;

  /// Plays the clip of [act], fading over [fade] seconds.
  void play(Act act, {double fade = 0.2});

  /// The clip playing now.
  Act? get playing => _playing;
  Act? _playing;

  // A glide of the root: from, to, over seconds.
  Vector3? _from, _to;
  double _glide = 0, _glideLength = 0;
  double? _yawFrom, _yawTo;

  /// Glides the root to [to] over [seconds] (eased), turning to [yawTo].
  void glide(Vector3 to, double seconds, {double? yawTo}) {
    _from = pos.clone();
    _to = to.clone();
    _glide = 0;
    _glideLength = math.max(1e-3, seconds);
    _yawFrom = yaw;
    _yawTo = yawTo;
  }

  /// Puts the root straight at [p] (ending any glide).
  void place(Vector3 p, [double? facing]) {
    pos = p.clone();
    if (facing != null) yaw = facing;
    _from = _to = null;
    _sync();
  }

  /// The yaw that faces [p] from here.
  double yawTo(Vector3 p) => math.atan2(p.x - pos.x, p.z - pos.z);

  void update(double dt, double time) {
    final to = _to;
    if (to != null) {
      _glide += dt;
      final u = (_glide / _glideLength).clamp(0.0, 1.0);
      final e = u * u * (3 - 2 * u);
      pos = _from! + (to - _from!) * e;
      final y1 = _yawTo;
      if (y1 != null) {
        var d = y1 - _yawFrom!;
        while (d > math.pi) {
          d -= 2 * math.pi;
        }
        while (d < -math.pi) {
          d += 2 * math.pi;
        }
        yaw = _yawFrom! + d * math.min(1, u * 2.5);
      }
      if (u >= 1) _from = _to = null;
    }
    _sync();
    animate(dt, time);
  }

  void _sync() {
    root
      ..position = pos
      ..rotation = Quaternion.axisAngle(Vector3(0, 1, 0), yaw);
  }

  void animate(double dt, double time);

  /// A face to show (people only).
  void setFace(FacetFace? face) {}

  void dispose();
}

/// Juno, Kei, Bo or the grunt: a Character Creator person playing the
/// creator's own battle moves for what it carries.
class PersonActor extends Actor {
  PersonActor._(
    String id,
    this.c,
    this.weapons,
    this.loadout,
    this._clips,
    this._moves,
    this._travel,
    Vector3 home,
    double homeYaw,
  ) : super(id, c.root, home, homeYaw) {
    _anim = Animator(_clips);
  }

  final FacetCharacter c;
  final List<Weapon> weapons;
  final Loadout loadout;
  final Map<String, AnimationClip> _clips;
  final Map<Act, String> _moves;
  final Map<Act, double> _travel;
  late final Animator _anim;
  final Node _potion = potionBottle();
  FacetFace? _face;

  /// The moves each act plays, for what is carried.
  static Map<Act, String> movesFor(Loadout l) => {
    Act.enter: 'battleEnter',
    Act.idle: 'battleIdle',
    Act.low: 'lowHealth',
    Act.dashIn: l == Loadout.unarmed ? 'run' : 'stepForward',
    Act.dashOut: l == Loadout.unarmed ? 'jumpBack' : 'stepBack',
    Act.attack: switch (l) {
      Loadout.vape => 'vapeCast',
      Loadout.unarmed => 'punch',
      _ => 'attack',
    },
    Act.skill: switch (l) {
      Loadout.vape => 'vapeHeal',
      Loadout.unarmed => 'kick',
      _ => 'special',
    },
    Act.chant: 'castChant',
    Act.hit: 'hit',
    Act.hitHeavy: 'hitHeavy',
    Act.guard: 'guard',
    Act.item: 'useItem',
    Act.ko: 'ko',
    Act.down: 'koLying',
    Act.victory: 'victory',
  };

  /// Kei's skill is a spell (cast), not a strike.
  static Map<Act, String> spellMoves(Loadout l) => {
    ...movesFor(l),
    Act.skill: 'castMagic',
  };

  static Future<PersonActor> build(
    String id,
    CharacterDesign d,
    FacetModel model,
    Vector3 home,
    double yaw, {
    bool spell = false,
  }) async {
    final c = await instantiateFacet(model);
    final carried = <Weapon>[];
    for (final w in [d.rightHand, d.leftArm]) {
      if (w == null) continue;
      final m = buildWeaponModel(w);
      if (m != null) carried.add(await instantiateWeapon(m));
    }
    for (final w in carried) {
      attachWeapon(c, w);
    }
    final loadout = designLoadout(d);
    double big(WeaponDesign? w) {
      final m = w == null ? null : buildWeaponModel(w);
      return m == null ? 0 : gearBigness(m);
    }

    final rig = Character(
      'human',
      c.root,
      c.joints,
      c.rest,
      c.hipsY,
      liftRef: FacetCharacter.liftRef,
    );
    final moves = spell ? spellMoves(loadout) : movesFor(loadout);
    final clips = <String, AnimationClip>{};
    final travel = <Act, double>{};
    for (final e in moves.entries) {
      final base = moveById(e.value);
      if (base == null) continue;
      final m = gearMove(
        base,
        sword: d.rightHand != null && loadout != Loadout.vape,
        shield: d.leftArm != null,
        loadout: loadout,
        bigRight: big(d.rightHand),
        bigLeft: big(d.leftArm),
      );
      final clip = buildClip(m, rig);
      clips[e.value] = clip;
      if (e.key == Act.dashIn || e.key == Act.dashOut) {
        // How far the step carries the hips by its end.
        restPose(rig);
        final hips = c.joints['hips']!;
        final z0 = hips.position.z;
        clip.apply(clip.duration);
        travel[e.key] = hips.position.z - z0;
      }
    }
    restPose(rig);
    return PersonActor._(
      id,
      c,
      carried,
      loadout,
      clips,
      moves,
      travel,
      home,
      yaw,
    );
  }

  @override
  double get height => c.model.bindJoints['head']!.y + 0.22;

  @override
  double get middle => c.model.bindJoints['chest']!.y;

  @override
  double get reach => 0.35;

  @override
  double duration(Act act) => _clips[_moves[act]]?.duration ?? 1;

  @override
  double travel(Act act) => _travel[act] ?? 0;

  @override
  void play(Act act, {double fade = 0.2}) {
    final id = _moves[act];
    if (id == null) return;
    _playing = act;
    _anim.play(id, fade: fade);
    if (act == Act.item) {
      holdPotion(c, _potion, left: true);
    } else {
      dropPotion(c, _potion);
    }
  }

  @override
  void setFace(FacetFace? face) => _face = face;

  @override
  void animate(double dt, double time) {
    _anim.update(dt);
    c.animate(time);
    final want = c.faceAt(time, base: _face ?? FacetFace.determined);
    if (want != c.face) c.setFace(want);
  }

  @override
  void dispose() {
    for (final w in weapons) {
      w.dispose();
    }
    c.dispose();
  }
}

/// The spider or the bat: a Monster Creator monster and its own moves.
class MonsterActor extends Actor {
  MonsterActor._(String id, this.m, Vector3 home, double homeYaw, this.size)
    : super(id, m.root, home, homeYaw) {
    m.root.scale = Vector3.all(size);
    final (lo, hi) = m.model.bounds;
    _height = hi.y * size;
    _middle = (lo.y + hi.y) / 2 * size;
    _reach =
        math.max(math.max(-lo.x, hi.x), math.max(-lo.z, hi.z)) * 0.75 * size;
  }

  final Monster m;

  /// How much bigger than designed it is drawn (a boss-sized spider).
  final double size;
  late final double _height, _middle, _reach;

  static Future<MonsterActor> build(
    String id,
    MonsterModel model,
    Vector3 home,
    double yaw, {
    double size = 1,
  }) async {
    final m = await instantiateMonster(model);
    return MonsterActor._(id, m, home, yaw, size);
  }

  bool get flies => m.model.facts['rig'] == 'bat';

  String _clip(Act act) => switch (act) {
    Act.enter || Act.idle || Act.low => 'battleIdle',
    Act.dashIn => flies ? 'fly' : 'run',
    Act.dashOut => flies ? 'fly' : 'run',
    Act.attack => 'attack',
    Act.skill || Act.chant => 'castMagic',
    Act.hit || Act.hitHeavy => 'hit',
    Act.guard => 'guard',
    Act.item => 'battleIdle',
    Act.ko || Act.down => 'ko',
    Act.victory => 'victory',
  };

  @override
  double get height => _height;

  @override
  double get middle => _middle;

  @override
  double get reach => _reach;

  @override
  double duration(Act act) => m.clips[_clip(act)]?.duration ?? 1;

  @override
  void play(Act act, {double fade = 0.2}) {
    _playing = act;
    if (act == Act.down && m.animator.playing == 'ko') return;
    m.play(_clip(act), fade: fade);
  }

  @override
  void animate(double dt, double time) => m.update(dt);

  @override
  void dispose() => m.dispose();
}

/// A model to build off the UI thread: the design (as JSON) and the look.
typedef PersonJob = (Map<String, Object?>, int);

/// Builds a person's model (the slow part) for its design: a fist round
/// a sword, a cupped hand round a vape wand.
FacetModel buildPersonJob(PersonJob job) {
  final d = CharacterDesign.fromJson(job.$1);
  final r = d.rightHand;
  return FacetModel.holding(
    d.toSpec(),
    FacetLook.values[job.$2],
    right: r != null,
    left: d.leftHand != null,
    rightHand: r == null
        ? HandShape.open
        : r.weaponTypeOf?.kind == WeaponKind.vape
        ? HandShape.claw
        : HandShape.fist,
  );
}

/// Builds a monster's model (plain data) for its design.
MonsterModel buildMonsterJob((MonsterDesign, int) job) =>
    buildMonsterModel(job.$1, FacetLook.values[job.$2]);

CharacterDesign _base(String name) =>
    facetBaseDesigns.firstWhere((d) => d.name.toLowerCase() == name);

/// The party as the battle party export carries them: Juno with a sword
/// and a shield, Kei with a sword, Bo with a vape wand.
List<CharacterDesign> partyDesigns() => [
  _base('juno')
      .withWeapon(WeaponCarry.rightHand, const WeaponDesign('shortSword'))
      .withWeapon(WeaponCarry.leftForearm, const WeaponDesign('roundShield')),
  _base('kei')
      .withWeapon(WeaponCarry.rightHand, const WeaponDesign('shortSword'))
      .withWeapon(WeaponCarry.leftForearm, null),
  _base('bo')
      .withWeapon(WeaponCarry.rightHand, const WeaponDesign('steelPen'))
      .withWeapon(WeaponCarry.leftForearm, null),
];

/// A crowd enemy (the battle party export's shuffle, unarmed, without
/// its outer layer and extras).
CharacterDesign gruntDesign([int seed = 1000]) {
  final base = facetBaseDesigns.first;
  var s = seed;
  while (true) {
    final d = shuffle(base, Shuffle.all, ++s);
    if (d.validate().isNotEmpty) continue;
    final j = d.toJson()
      ..remove('outer')
      ..remove('accessories')
      ..remove('necklaces');
    final light = CharacterDesign.fromJson(j);
    if (light.validate().isNotEmpty) continue;
    return light
        .copyWith(name: 'Grunt')
        .withWeapon(WeaponCarry.rightHand, null)
        .withWeapon(WeaponCarry.leftForearm, null);
  }
}

MonsterDesign spiderDesign() =>
    spiderPresets.firstWhere((d) => d.name == 'Neon Brute');

MonsterDesign batDesign() =>
    batPresets.firstWhere((d) => d.name == 'Flying Fox');

/// The places in the line: the party at +Z facing the enemies at -Z.
final homes = <String, Vector3>{
  'juno': Vector3(-2.1, 0, 2.7),
  'kei': Vector3(0.0, 0, 3.2),
  'bo': Vector3(2.1, 0, 2.8),
  'grunt': Vector3(-4.4, 0, -1.6),
  'spider': Vector3(0.3, 0, -4.3),
  'bat': Vector3(4.4, 0, -1.6),
};

/// The battle scene and its fighters.
class BattleField implements FieldView {
  BattleField._(this.scene, this.actors, this._flash, this._shadows);

  final Scene scene;
  final Map<String, Actor> actors;
  final PointLight _flash;
  final Map<String, Node> _shadows;
  double _flashLeft = 0, _flashLength = 1, _flashPower = 0;

  /// Who is standing (set by the fight).
  final down = <String>{};

  static const partyIds = ['juno', 'kei', 'bo'];
  static const enemyIds = ['grunt', 'spider', 'bat'];

  /// Builds everything ([inline]: on this thread, for tests).
  static Future<BattleField> build({
    bool inline = false,
    FacetLook look = FacetLook.clean,
  }) async {
    final scene = Scene(
      sky: 0xFF4F7FB8,
      skyHorizon: 0xFFD8D4C4,
      ambient: 0xFF7A7C84,
      sunDirection: Vector3(-0.5, -1, 0.35),
      sunColor: 0xFFF0E4C8,
      fogColor: 0xFFD2D2C6,
      fogNear: 26,
      fogFar: 70,
    );
    final flash = PointLight(
      position: Vector3(0, 1, 0),
      color: 0xFFFFF2C0,
      range: 7,
      intensity: 0,
    );
    scene.lights.add(flash);
    await _ground(scene);

    Future<R> work<A, R>(R Function(A) f, A a) async =>
        inline ? f(a) : await runInBackground(f, a);

    final party = partyDesigns();
    final designs = {
      'juno': party[0],
      'kei': party[1],
      'bo': party[2],
      'grunt': gruntDesign(),
    };
    final people = await Future.wait([
      for (final d in designs.values)
        work(buildPersonJob, (d.toJson(), look.index)),
    ]);
    final monsters = await Future.wait([
      work(buildMonsterJob, (spiderDesign(), look.index)),
      work(buildMonsterJob, (batDesign(), look.index)),
    ]);
    final actors = <String, Actor>{};
    for (final (i, e) in designs.entries.indexed) {
      final enemy = e.key == 'grunt';
      actors[e.key] = await PersonActor.build(
        e.key,
        e.value,
        people[i],
        homes[e.key]!,
        enemy ? 0 : math.pi,
        spell: e.key == 'kei',
      );
    }
    actors['spider'] = await MonsterActor.build(
      'spider',
      monsters[0],
      homes['spider']!,
      0,
      size: 1.7,
    );
    actors['bat'] = await MonsterActor.build(
      'bat',
      monsters[1],
      homes['bat']!,
      0,
      size: 1.25,
    );
    final shadow = Surface(
      texture: await imageFromArgb(_shadowPixels(), 32, 32),
      lit: false,
      fogged: false,
    );
    final shadows = <String, Node>{};
    for (final a in actors.values) {
      scene.root.add(a.root);
      a.place(a.home, a.homeYaw);
      final r = math.max(0.45, a.reach * 1.1);
      shadows[a.id] = scene.root.add(
        Node(
          name: 'shadow',
          mesh: planeMesh(r * 2, r * 2, split: 1, tile: r * 2),
          material: shadow,
          layer: -1,
        ),
      );
      a.play(Act.idle, fade: 0);
    }
    return BattleField._(scene, actors, flash, shadows)..update(0);
  }

  static Future<void> _ground(Scene scene) async {
    final f = roomFinish('phMeadow', FinishUse.floor);
    final grass = Surface(
      texture: await imageFromArgb(f.pixels(), f.size, f.size),
    );
    // Fine squares round the fight (a camera close to the ground cuts
    // big ones badly), coarse ones out to the fog.
    void piece(double w, double d, double x, double z, int split) {
      scene.root.add(
        Node(
          name: 'ground',
          mesh: planeMesh(w, d, split: split, tile: 3.0),
          material: grass,
          layer: -2,
          position: Vector3(x, 0, z),
        ),
      );
    }

    piece(48, 48, 0, 0, 48);
    piece(144, 48, 0, -48, 12);
    piece(144, 48, 0, 48, 12);
    piece(48, 48, -48, 0, 4);
    piece(48, 48, 48, 0, 4);
  }

  Actor operator [](String id) => actors[id]!;

  @override
  Vector3 positionOf(String id) => actors[id]!.pos;

  @override
  double heightOf(String id) => actors[id]!.height;

  @override
  double middleOf(String id) => actors[id]!.middle;

  @override
  double reachOf(String id) => actors[id]!.reach;

  @override
  List<String> get party => [
    for (final id in partyIds)
      if (!down.contains(id)) id,
  ];

  @override
  List<String> get enemies => [
    for (final id in enemyIds)
      if (!down.contains(id)) id,
  ];

  /// A burst of light on the ground at [at] ([power] 0..2) fading over
  /// [seconds].
  void flash(
    Vector3 at, {
    double power = 1.5,
    double seconds = 0.6,
    int? color,
  }) {
    _flash
      ..position = at + Vector3(0, 0.8, 0)
      ..color = color ?? 0xFFFFF2C0;
    _flashLeft = _flashLength = seconds;
    _flashPower = power;
  }

  double _time = 0;

  void update(double dt) {
    _time += dt;
    _flashLeft = math.max(0, _flashLeft - dt);
    final u = _flashLength <= 0 ? 0.0 : _flashLeft / _flashLength;
    _flash.intensity = _flashPower * u * u;
    for (final a in actors.values) {
      a.update(dt, _time);
      _shadows[a.id]!.position = Vector3(a.pos.x, 0.01, a.pos.z);
    }
  }

  void dispose() {
    for (final a in actors.values) {
      a.dispose();
    }
  }
}

/// A dark round blot, see-through at its edge.
Uint32List _shadowPixels() {
  const n = 32;
  final px = Uint32List(n * n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final dx = (x + 0.5) / n * 2 - 1, dy = (y + 0.5) / n * 2 - 1;
      final r = math.sqrt(dx * dx + dy * dy);
      final a = (1 - r).clamp(0.0, 1.0);
      final alpha = (math.pow(a, 0.8) * 120).round();
      // Premultiplied: a dark blue-green black.
      final c = (alpha * 0.08).round();
      px[y * n + x] = (alpha << 24) | (c << 16) | (c << 8) | c;
    }
  }
  return px;
}
