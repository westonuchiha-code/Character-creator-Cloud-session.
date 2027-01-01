/// Scene recipes: short silent skits. A shot list (lengths in seconds,
/// who is in each and how it is framed, hard cuts), people with timed
/// actions on one timeline that runs on under the cuts, named spots on
/// the set and props. See README.md ("Scene recipe") for the format.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';
import 'package:character_kit/facet.dart' show glbDesign;
import 'package:path/path.dart' as p;
import 'package:puppet_stage/clip_api.dart';
import 'package:room_kit/room_kit.dart'
    show
        OpeningKind,
        RoomDesign,
        RoomView,
        buildRoomModel,
        instantiateRoom,
        lookIndex,
        objectPlacement,
        outdoorLight,
        roomObjectType,
        roomSeats;

import 'export_figure.dart';
import 'thing_figure.dart';
import 'locker.dart';
import 'recipe.dart';
import 'render.dart';

/// Where on the set: x, z and (if given) the way to face, in degrees (0
/// faces the camera side of the set, +Z).
typedef Spot = ({double x, double z, double? facing});

/// One shot: [length] seconds of [subject] ("group", a person's name, or
/// several names), framed [framing]: wide, full, medium, close, face
/// (tight on the face) or ots (over the shoulder of [from], onto the
/// subject).
class SceneShot {
  const SceneShot({
    required this.length,
    this.subject = const [],
    this.framing = 'medium',
    this.from,
    this.push = 0,
    this.angle,
    this.focus = 0.5,
    this.up = 0,
    this.low = 0,
    this.hold = false,
    this.eye,
    this.look,
    this.to,
    this.fov = 50,
    this.caption,
  });

  /// Words over the picture while the shot lasts (a clip's caption).
  final Caption? caption;

  /// A camera of its own (free camera): where it stands, [x, y, z]
  /// (null: framed from the subject).
  final List<double>? eye;

  /// What it looks at: a person (their head), a spot, a room object, or
  /// [x, z] / [x, y, z].
  final Object? look;

  /// Where it moves to over the shot: `{"from": [x, y, z], "look": ...}`
  /// (either may be left out: it keeps the start's).
  final Map? to;

  /// The free camera's field of view (degrees).
  final double fov;

  /// A reaction hold: the camera holds dead still (no push), by default
  /// tight on the subject's face, so a gag lands before the cut.
  final bool hold;

  /// How much lower the camera stands (metres): looking up at someone.
  final double low;

  final double length;

  /// Wide and full shots: this much more room over the heads (metres), to
  /// get a sign or a clock in.
  final double up;

  /// The people filmed (empty: everyone).
  final List<String> subject;
  final String framing;

  /// Over the shoulder: whose shoulder.
  final String? from;

  /// A slow push in, as a part of the distance (0: still).
  final double push;

  /// Where the camera stands round the subject (degrees; 0: in front, on
  /// the street side). Null: picked from the way they face.
  final double? angle;

  /// When in the shot the framing is measured (0..1 of it).
  final double focus;

  static const framings = {'wide', 'full', 'medium', 'close', 'face', 'ots'};

  factory SceneShot.fromJson(Object? j) {
    if (j is! Map) throw const FormatException('shots: each is an object');
    final length = (j['length'] as num?)?.toDouble();
    if (length == null || length <= 0) {
      throw FormatException('shots: a length in seconds ($j)');
    }
    final s = j['subject'];
    final hold = j['hold'] == true;
    final framing = (j['framing'] as String?) ?? (hold ? 'face' : 'medium');
    final f = framing == 'over-the-shoulder' ? 'ots' : framing;
    if (!framings.contains(f)) {
      throw FormatException(
        'shots: framing "$framing" is not one of ${framings.join(', ')}',
      );
    }
    final eye = _xyz(j['from']);
    if (j['from'] != null && j['from'] is! String && eye == null) {
      throw FormatException('shots: "from" is a name or [x, y, z] ($j)');
    }
    if (eye == null && j['look'] != null) {
      throw FormatException('shots: "look" goes with "from": [x, y, z] ($j)');
    }
    final to = j['to'];
    if (to != null &&
        (to is! Map || (to['from'] != null && _xyz(to['from']) == null))) {
      throw FormatException(
        'shots: "to" is {"from": [x, y, z], "look": ...} ($j)',
      );
    }
    if (f == 'ots' && j['from'] is! String) {
      throw FormatException('shots: over the shoulder needs "from" ($j)');
    }
    return SceneShot(
      length: length,
      subject: s is String
          ? (s == 'group' ? const [] : [s])
          : s is List
          ? [for (final n in s) '$n']
          : const [],
      framing: f,
      from: j['from'] is String ? j['from'] as String : null,
      eye: eye,
      look: j['look'],
      to: to as Map?,
      fov: ((j['fov'] as num?) ?? 50).toDouble().clamp(15.0, 100.0),
      push: hold ? 0 : ((j['push'] as num?) ?? 0).toDouble().clamp(0.0, 0.6),
      hold: hold,
      angle: (j['angle'] as num?)?.toDouble(),
      focus: ((j['focus'] as num?) ?? 0.5).toDouble().clamp(0.0, 1.0),
      up: ((j['up'] as num?) ?? 0).toDouble().clamp(0.0, 5.0),
      low: ((j['low'] as num?) ?? 0).toDouble().clamp(-2.0, 2.0),
      caption: Caption.fromJson(j['caption']),
    );
  }
}

/// A thing on the set: a [Prop] by name, at a spot; a door starts shut
/// unless `"door": "open"` ([open]).
class SceneProp {
  const SceneProp(this.prop, this.at, {this.name, this.facing, this.open});
  final Prop prop;
  final Object? at, facing;
  final String? name;
  final bool? open;

  factory SceneProp.fromJson(Object? j) {
    if (j is! Map) throw const FormatException('props: each is an object');
    final prop = Prop.values.where((x) => x.name == j['prop']).firstOrNull;
    if (prop == null) {
      throw FormatException(
        'props: "${j['prop']}" is not one of '
        '${Prop.values.map((x) => x.name).join(', ')}',
      );
    }
    return SceneProp(
      prop,
      j['at'],
      name: j['name'] as String?,
      facing: j['facing'],
      open: j['door'] == null ? null : j['door'] == 'open',
    );
  }
}

/// How long each door action takes if not given (seconds).
const _doorSeconds = {'open': 0.7, 'close': 0.6, 'rattle': 1.0, 'bump': 0.6};

String? _doorAction(Object? v) => switch (v) {
  'open' || 'opening' => 'open',
  'close' || 'closed' || 'closing' || 'shut' => 'close',
  'rattle' => 'rattle',
  'bump' => 'bump',
  _ => null,
};

/// A person in a scene: who (as a clip recipe's cast entry), their name,
/// where they start, which way they face, what they hold, and what they
/// do.
class ScenePerson {
  const ScenePerson(
    this.entry,
    this.name, {
    this.at,
    this.facing,
    this.holds,
    this.actions = const [],
  });
  final CastEntry entry;
  final String name;
  final Object? at, facing;
  final Prop? holds;
  final List<Map> actions;
}

class SceneRecipe {
  SceneRecipe({
    required this.path,
    required this.people,
    required this.shots,
    this.props = const [],
    this.propActions = const {},
    this.spots = const {},
    this.set = 'street',
    this.look = 'ps1',
    this.film,
    required this.out,
    this.fps = 30,
    this.width = 1080,
    this.height = 1920,
    this.renderScale = 1,
    this.locker,
    this.room,
  });

  /// A room as the set (`"set": {"room": "<file>.room.json"}`): a path
  /// (beside the recipe) or a name in the Asset Locker's Presets.
  final String? room;

  final String path;
  final List<ScenePerson> people;
  final List<SceneShot> shots;
  final List<SceneProp> props;

  /// Door actions by the prop's name (`{"door": "open", "seconds": 0.6}`,
  /// with an optional `at`).
  final Map<String, List<Map>> propActions;
  final Map<String, Spot> spots;
  final String set, look, out;
  final String? film, locker;
  final int fps, width, height, renderScale;

  bool get clean => look == 'clean';

  /// The scene's length: its shots end to end.
  double get length => shots.fold(0.0, (t, s) => t + s.length);

  String resolve(String f) =>
      p.isAbsolute(f) ? f : p.normalize(p.join(p.dirname(p.absolute(path)), f));

  /// Whether [j] is a scene recipe (a shot list) rather than a dance clip.
  static bool isScene(Object? j) =>
      j is Map && (j['kind'] == 'scene' || j['shots'] is List);

  /// Whether the file at [file] holds a scene recipe.
  static bool isSceneFile(String file) {
    try {
      return isScene(jsonDecode(File(file).readAsStringSync()));
    } catch (_) {
      return false;
    }
  }

  static SceneRecipe load(String file) =>
      SceneRecipe.fromJson(jsonDecode(File(file).readAsStringSync()), file);

  factory SceneRecipe.fromJson(Object? j, String path) {
    if (j is! Map) throw const FormatException('A scene is a JSON object');
    final cast = j['cast'];
    if (cast is! List || cast.isEmpty) {
      throw const FormatException('cast: a list of one or more people');
    }
    final shots = j['shots'];
    if (shots is! List || shots.isEmpty) {
      throw const FormatException('shots: a list of one or more shots');
    }
    final look = (j['look'] as String?) ?? 'ps1';
    if (look != 'ps1' && look != 'clean') {
      throw const FormatException('look: ps1 or clean');
    }
    final spots = <String, Spot>{};
    final rawSpots = j['spots'];
    if (rawSpots is Map) {
      for (final e in rawSpots.entries) {
        final s = _spot(e.value);
        if (s == null) {
          throw FormatException(
            'spots: "${e.key}" is [x, z] or [x, z, facing]',
          );
        }
        spots['${e.key}'] = s;
      }
    }
    final actions = j['actions'] is Map ? j['actions'] as Map : const {};
    final people = <ScenePerson>[];
    for (final c in cast) {
      final entry = CastEntry.fromJson(c);
      final m = c is Map ? c : const {};
      final name = entry.name ?? entry.label;
      final holds = m['holds'];
      final prop = holds == null
          ? null
          : Prop.values.where((x) => x.name == holds).firstOrNull;
      if (holds != null && prop == null) {
        throw FormatException('$name holds "$holds": not a prop');
      }
      final own = actions[name] ?? m['actions'];
      people.add(
        ScenePerson(
          entry,
          name,
          at: m['at'],
          facing: m['facing'],
          holds: prop,
          actions: [
            for (final a in (own as List?) ?? const [])
              if (a is Map) a else throw FormatException('$name: $a'),
          ],
        ),
      );
    }
    final names = {for (final x in people) x.name};
    final props = [
      for (final x in (j['props'] as List?) ?? const []) SceneProp.fromJson(x),
    ];
    final propNames = {
      for (final (i, x) in props.indexed) x.name ?? '${x.prop.name}$i',
    };
    final propActions = <String, List<Map>>{};
    for (final e in actions.entries) {
      final n = '${e.key}';
      if (names.contains(n)) continue;
      // (A room's doors are named by their ids: checked once it is built.)
      if (!propNames.contains(n) && j['set'] is! Map) {
        throw FormatException('actions: no one and nothing is "$n"');
      }
      propActions[n] = [
        for (final a in (e.value as List?) ?? const [])
          if (a is Map && _doorAction(a['door']) != null)
            a
          else
            throw FormatException(
              '$n: a door action is {"door": open, close, rattle or bump} '
              '($a)',
            ),
      ];
    }
    final size = j['size'];
    return SceneRecipe(
      path: path,
      people: people,
      shots: [for (final s in shots) SceneShot.fromJson(s)],
      props: props,
      propActions: propActions,
      spots: spots,
      set: j['set'] is Map ? 'room' : (j['set'] as String?) ?? 'street',
      room: j['set'] is Map ? _roomFile(j['set'] as Map) : null,
      look: look,
      film: j['film'] as String?,
      out: (j['out'] as String?) ?? '${p.basenameWithoutExtension(path)}.mp4',
      fps: ((j['fps'] as num?) ?? 30).toInt().clamp(10, 60),
      width: size is List ? (size[0] as num).toInt() : 1080,
      height: size is List ? (size[1] as num).toInt() : 1920,
      renderScale: ((j['renderScale'] as num?) ?? 1).toInt().clamp(1, 4),
      locker: j['locker'] as String?,
    );
  }
}

Spot? _spot(Object? v) {
  if (v is List && v.length >= 2 && v[0] is num && v[1] is num) {
    return (
      x: (v[0] as num).toDouble(),
      z: (v[1] as num).toDouble(),
      facing: v.length > 2 && v[2] is num ? (v[2] as num).toDouble() : null,
    );
  }
  if (v is Map && v['x'] is num && v['z'] is num) {
    return (
      x: (v['x'] as num).toDouble(),
      z: (v['z'] as num).toDouble(),
      facing: (v['facing'] as num?)?.toDouble(),
    );
  }
  return null;
}

String _roomFile(Map m) {
  final r = m['room'];
  if (r is! String || r.isEmpty) {
    throw const FormatException('set: {"room": "<file or name>.room.json"}');
  }
  return r;
}

List<double>? _xyz(Object? v) =>
    v is List && v.length == 3 && v.every((x) => x is num)
    ? [for (final x in v) (x as num).toDouble()]
    : null;

double _ease(double u) {
  final c = u.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

/// Degrees in -180 .. 180.
double _wrap(double d) => (d + 540) % 360 - 180;

/// The way to face from (x, z) to (tx, tz), in degrees.
double _toward(double x, double z, double tx, double tz) =>
    math.atan2(tx - x, tz - z) * 180 / math.pi;

/// A scene, staged and ready to film.
class SceneJob {
  SceneJob._(this.recipe, this.place, this.renderW, this.renderH);

  final SceneRecipe recipe;
  final BuiltPlace place;
  final int renderW, renderH;

  /// Everyone and everything on the set, by name.
  final actors = <String, Actor>{};
  final figures = <Actor, Figure>{};
  final heights = <Actor, double>{};

  /// The people (not the props), in cast order.
  final people = <Actor>[];

  /// When each shot starts, and its camera ([x, y, z, yaw, pitch, fov] at
  /// the start, and where a push in ends).
  final starts = <double>[];
  final cameras = <(List<double>, List<double>?)>[];

  /// Things in the recipe that did not fit (an action asked to start
  /// before the one before it ended...).
  final warnings = <String>[];

  final _renderer = GpuRenderer();
  final _cam = Camera();

  /// Free-camera shots that keep a person in view (shot index: name).
  final _follow = <int, String>{};

  /// The room, when the set is one.
  RoomView? room;
  RoomDesign? get roomDesign => room?.model.design;

  /// When people sit on a seat: the step's span and the seat's height.
  final _seatSteps = <Action, double>{};
  final _seated = <Actor, List<(double, double, double, bool)>>{};

  /// Room doors: what each does when ([_roomDoorK]), and lights switched.
  final _roomDoorCues =
      <String, List<({double t, String what, double seconds})>>{};
  final _lightCues = <String, List<(double, bool)>>{};

  /// Room objects' states and looks switched ([_objectCue]): when, and
  /// the state (opening its part, lighting its glow) or the look.
  final _stateCues = <String, List<(double, String)>>{};
  final _lookCues = <String, List<(double, int)>>{};
  final _steps = <Actor, List<Step>>{};

  /// Doors that start open.
  final _startOpen = <Actor>{};

  /// Door actions in people's lists: when, where they stood, which door
  /// (null: the nearest), what and how long.
  final _personCues =
      <
        ({
          double t,
          double x,
          double z,
          String? which,
          String what,
          double seconds,
          int level,
          String who,
        })
      >[];

  double get seconds => recipe.length;
  int get frameCount => (seconds * recipe.fps).round();

  void dispose() {
    for (final f in figures.values) {
      if (f is FacetFigure) f.dispose();
      if (f is ExportFigure) f.dispose();
    }
    room?.dispose();
  }

  /// The ground under (x, z): the street's sidewalks and curbs stand
  /// 0.12 above the road (and so does a lobby floor through a door).
  double ground(double x, double z) {
    if (recipe.set == 'street' && z.abs() >= 3.9) {
      return 0.12;
    }
    if (room != null) return 0;
    return place.ground(x, z);
  }

  Spot _where(Object? v, String what, [double t = 0]) {
    final s = _spot(v);
    if (s != null) return s;
    if (v is String) {
      final named = recipe.spots[v];
      if (named != null) return named;
      final a = actors[v];
      if (a != null) {
        final st = stateAt(a, t, _steps[a]);
        return (x: st.x, z: st.z, facing: null);
      }
      final r = _roomSpot(v);
      if (r != null) return r;
    }
    if (v is Map && v['cell'] is List && roomDesign != null) {
      final c = v['cell'] as List;
      final (x, z) = roomDesign!.cellCentre(c[0] as num, c[1] as num);
      return (x: x, z: z, facing: (v['facing'] as num?)?.toDouble());
    }
    throw FormatException(
      '$what: "$v" is not a spot, a person, [x, z]'
      '${room == null ? '' : ', {"cell": [x, z]}, a room object or door'}',
    );
  }

  /// A room object (in front of it, facing it), a door (just inside it,
  /// facing in) or a door's outside (`"<door>:outside"`, facing in).
  Spot? _roomSpot(String v) {
    final d = roomDesign;
    if (d == null) return null;
    final o = d.object(v);
    if (o != null) {
      final t = roomObjectType(o.type);
      final (x, _, z, a) = objectPlacement(d, o);
      final (_, dd) = t?.footprint(0) ?? (1, 1);
      final reach = dd * RoomDesign.cell / 2 + 0.45;
      final fx = math.sin(a), fz = math.cos(a);
      return (
        x: x + fx * reach,
        z: z + fz * reach,
        facing: _wrap(a * 180 / math.pi + 180),
      );
    }
    final outside = v.endsWith(':outside');
    final at = room!.openingAt(outside ? v.substring(0, v.length - 8) : v);
    if (at == null) return null;
    final (p, (ix, iz)) = at;
    final k = outside ? -0.9 : 0.9;
    return (
      x: p.x + ix * k,
      z: p.z + iz * k,
      facing: math.atan2(ix, iz) * 180 / math.pi,
    );
  }

  /// Builds the set, the people and the props, lays out everyone's
  /// actions and frames the shots.
  static Future<SceneJob> prepare(
    SceneRecipe r, {
    void Function(String) log = _quiet,
    CreatorFactory? factory,
  }) async {
    RoomView? room;
    final BuiltPlace place;
    if (r.room != null) {
      // (Every object with all its looks, as its .glb has them: an
      // object's look can be switched in a recipe.)
      room = await instantiateRoom(
        buildRoomModel(_loadRoom(r), allLooks: true),
      );
      final scene = _roomScene();
      // (Indoors: as bright as the room is of itself.)
      if (room.model.design case final d when !d.outdoor) {
        final (ambient, sun) = outdoorLight(d);
        scene
          ..ambient = ambient
          ..sunColor = sun;
      }
      place = BuiltPlace(scene..root.add(room.root));
      room.light(place.scene);
    } else {
      final set = StageSet.values.where((s) => s.name == r.set).firstOrNull;
      if (set == null) {
        throw FormatException(
          'set: "${r.set}" is not one of '
          '${StageSet.values.map((s) => s.name).join(', ')}, '
          'or {"room": "<file>.room.json"}',
        );
      }
      place = await buildPlace(Place(set: set));
    }
    final job = SceneJob._(
      r,
      place,
      r.width ~/ r.renderScale,
      r.height ~/ r.renderScale,
    )..room = room;
    factory ??= CreatorFactory(inline: true);
    final locker = Locker(r.locker == null ? null : r.resolve(r.locker!));
    for (final who in r.people) {
      final at = job._where(who.at ?? [0, 0], '${who.name}: at');
      final (actor, fig, height) = await castMember(
        who.entry,
        r.resolve,
        locker,
        factory,
        at.x,
        at.z,
        clean: r.clean,
      );
      actor.name = who.name;
      actor.facing = at.facing ?? 0;
      actor.holds = who.holds;
      fig.hold(who.holds);
      place.scene.root.add(fig.root);
      job.actors[who.name] = actor;
      job.figures[actor] = fig;
      job.heights[actor] = height;
      job.people.add(actor);
      log('  ${who.name}: ${height.toStringAsFixed(2)} m');
    }
    // People sat in a cast car (from their files: car_kit's seating).
    for (final who in r.people) {
      final s = who.entry.seat;
      if (s == null) continue;
      final car = job.figures[job.actors[s.car]];
      final fig = job.figures[job.actors[who.name]];
      if (car is! ThingFigure || car.kind != 'car') {
        throw FormatException('${who.name}: "${s.car}" is not a car');
      }
      if (fig is! ExportFigure) {
        throw FormatException('${who.name}: only a character export sits');
      }
      car.seat(fig, s.seat);
    }
    // People standing on a cast ride (from their files' riding clips).
    for (final who in r.people) {
      final on = who.entry.ride;
      if (on == null) continue;
      final ride = job.figures[job.actors[on]];
      final fig = job.figures[job.actors[who.name]];
      if (ride is! ThingFigure || ride.kind != 'ride') {
        throw FormatException('${who.name}: "$on" is not a ride');
      }
      if (fig is! ExportFigure) {
        throw FormatException('${who.name}: only a character export rides');
      }
      ride.carry(fig);
    }
    for (final (i, pr) in r.props.indexed) {
      final at = job._where(pr.at ?? [0, 0], 'props: at');
      final a = Actor(
        kind: Kind.man,
        name: pr.name ?? '${pr.prop.name}$i',
        prop: pr.prop,
        x: at.x,
        z: at.z,
        facing: pr.facing is num
            ? (pr.facing as num).toDouble()
            : at.facing ?? 0,
      );
      final fig = builtFigure(a);
      place.scene.root.add(fig.root);
      job.actors[a.name] = a;
      job.figures[a] = fig;
      if (pr.open ?? false) job._startOpen.add(a);
    }
    // Who faces whom at the start.
    for (final who in r.people) {
      final f = who.facing;
      if (f == null || f is num) {
        if (f is num) job.actors[who.name]!.facing = f.toDouble();
        continue;
      }
      final a = job.actors[who.name]!;
      final t = job._where(f, '${who.name}: facing');
      a.facing = _toward(a.x, a.z, t.x, t.z);
    }
    // Twice: turning to face someone needs to know where they will be.
    for (var pass = 0; pass < 2; pass++) {
      if (pass == 1) job.warnings.clear();
      job._personCues.clear();
      for (final who in r.people) {
        job._compile(who);
      }
      for (final a in job.people) {
        job._steps[a] = plan(a);
      }
    }
    job._doors();
    job._roomDoors();
    job._seats();
    for (final e in job.figures.entries) {
      job._steps[e.key] = plan(e.key);
      final f = e.value;
      if (f is FacetFigure) await f.prepare(facesOf(e.key));
    }
    var t = 0.0;
    for (final s in r.shots) {
      job.starts.add(t);
      job.cameras.add(job._frame(s, t));
      t += s.length;
    }
    for (final w in job.warnings) {
      log('  note: $w');
    }
    log(
      '${p.basename(r.path)}: ${r.length.toStringAsFixed(1)} s, '
      '${r.shots.length} shots, ${job.people.length} people',
    );
    return job;
  }

  /// [who]'s actions, laid out from the recipe.
  void _compile(ScenePerson who) {
    final a = actors[who.name]!;
    a.actions.clear();
    double end() => plan(a).fold(0.0, (m, s) => math.max(m, s.end));
    double facing() {
      final s = plan(a);
      return s.isEmpty ? a.facing : s.last.f1;
    }

    (double, double) spot() {
      final s = plan(a);
      return s.isEmpty ? (a.x, a.z) : (s.last.x1, s.last.z1);
    }

    for (final (i, m) in who.actions.indexed) {
      final what = '${who.name}, action ${i + 1}';
      final at = (m['at'] as num?)?.toDouble();
      if (at != null) {
        final now = end();
        if (at > now + 1e-3) {
          // (Waiting, the face stays as it was.)
          final last = a.actions.lastOrNull;
          // (Someone seated stays seated while they wait.)
          final seat = last == null ? null : _seatSteps[last];
          final wait = seat != null
              ? Action(
                  ActionType.move,
                  move: 'seated',
                  seconds: at - now,
                  mood: last?.mood,
                  moodAmount: last?.moodAmount ?? 1,
                )
              : Action(
                  ActionType.wait,
                  seconds: at - now,
                  mood: last?.mood,
                  moodAmount: last?.moodAmount ?? 1,
                );
          if (seat != null) _seatSteps[wait] = seat;
          a.actions.add(wait);
        } else if (at < now - 0.05) {
          warnings.add(
            '$what starts at ${now.toStringAsFixed(2)} s, not $at s '
            '(the one before runs until then)',
          );
        }
      }
      // (Running into a door hurts; sitting after it, dizzy.)
      final mood =
          m['mood'] as String? ??
          switch (m['move']) {
            'bounceOff' => 'pain',
            'sitDazed' => 'dizzy',
            _ => null,
          };
      final amount = ((m['amount'] as num?) ?? 1).toDouble();
      final talk = m['talk'] is bool ? m['talk'] as bool : null;
      Action act(ActionType type, {String move = 'idle', double seconds = 2}) =>
          Action(
            type,
            move: move,
            seconds: seconds,
            mood: mood,
            moodAmount: amount,
            talk: talk,
            rate: ((m['rate'] as num?) ?? 1).toDouble(),
          );
      // A number: by that many degrees ([by]), or to face that way.
      void turnTo(Object? target, {bool by = false}) {
        final (x, z) = spot();
        double want;
        if (target is num) {
          want = by ? facing() + target.toDouble() : target.toDouble();
        } else {
          // (A room object: its middle, not the spot in front of it.)
          final o = target is String && !recipe.spots.containsKey(target)
              ? roomDesign?.object(target)
              : null;
          final t = o != null
              ? () {
                  final (ox, _, oz, _) = objectPlacement(roomDesign!, o);
                  return (x: ox, z: oz, facing: null);
                }()
              : _where(target, '$what: face', end());
          want = _toward(x, z, t.x, t.z);
        }
        final d = _wrap(want - facing());
        if (d.abs() < 2) return;
        a.actions.add(act(ActionType.turn)..angle = d);
      }

      if (m['move'] is String) {
        var id = m['move'] as String;
        // Trying a door: "level" 1 to 3, ever harder.
        final level = (m['level'] as num?)?.toInt();
        if (level != null && (id == 'tryDoor' || id == 'tryDoorHard')) {
          id = const [
            'tryDoor',
            'tryDoorHard',
            'tryDoorFrantic',
          ][level.clamp(1, 3) - 1];
        }
        // (A character export's own clips are moves too: by name, or
        // own:<clip>, at their own length.)
        final fig = figures[a];
        final own = fig is ExportFigure ? fig.clipFor(id) : null;
        final length = own != null
            ? (fig as ExportFigure).clipLength(own)!.$1
            : id.startsWith(ownPrefix)
            ? null
            : moveById(id)?.duration;
        if (length == null) {
          throw FormatException(
            '$what: no move "$id"'
            '${fig is ExportFigure ? ' (nor a clip in ${who.name}\'s file)' : ''}',
          );
        }
        a.actions.add(
          act(
            ActionType.move,
            move: id,
            seconds: ((m['seconds'] as num?) ?? length).toDouble(),
          ),
        );
      } else if (m['walk'] != null || m['run'] != null) {
        final run = m['run'] != null;
        final to = _where(m['walk'] ?? m['run'], what, end());
        a.actions.add(
          act(run ? ActionType.run : ActionType.walk)
            ..x = to.x
            ..z = to.z,
        );
        final face = m['face'] ?? to.facing;
        if (face != null) turnTo(face);
      } else if (m['turn'] != null || m['face'] != null) {
        turnTo(m['turn'] ?? m['face'], by: m['turn'] is num);
      } else if (m['door'] != null) {
        // The nearest door (or "which") does this now; it takes them no
        // time.
        final does = _doorAction(m['door']);
        if (does == null) {
          throw FormatException('$what: "door" is open, close, rattle or bump');
        }
        final (x, z) = spot();
        _personCues.add((
          t: end(),
          x: x,
          z: z,
          which: m['which'] as String?,
          what: does,
          seconds: ((m['seconds'] as num?) ?? _doorSeconds[does]!).toDouble(),
          level: ((m['level'] as num?) ?? 1).toInt().clamp(1, 3),
          who: who.name,
        ));
      } else if (m['sit'] != null) {
        _sit(a, m, what, act, end, turnTo);
      } else if (m['light'] != null) {
        // A lamp switched on or off now; it takes them no time.
        final id = '${m['light']}';
        if (room == null || !room!.model.lights.any((l) => l.objectId == id)) {
          throw FormatException('$what: "$id" is not a light in the room');
        }
        (_lightCues[id] ??= []).add((end(), m['on'] != false));
      } else if (m['object'] != null) {
        _objectCue(m, what, end());
      } else if (m['wait'] is num) {
        a.actions.add(
          act(ActionType.wait, seconds: (m['wait'] as num).toDouble()),
        );
      } else if (at == null) {
        throw FormatException(
          '$what: move, walk, run, turn, wait, door, sit, light or '
          'object ($m)',
        );
      }
    }
  }

  /// A room object switched at [t]: `{"object": id, "state": v}` (one
  /// of its states: a lamp `on`, a cabinet `broken`, a chest `open`),
  /// `{"object": id, "look": n}` (its number or its name) or
  /// `{"object": id, "alt": true}`. What it can do is read from its
  /// `switch` extras, as its .glb has them.
  void _objectCue(Map m, String what, double t) {
    final id = '${m['object']}';
    final part = room?.model.objectPart(id);
    if (part == null) {
      throw FormatException('$what: "$id" is not an object in the room');
    }
    final x = part.extras;
    final sw = (x['switch'] as Map?) ?? const {};
    if (m['state'] case final Object v) {
      final states = [for (final s in (x['states'] as List?) ?? const []) '$s'];
      if (!states.contains('$v')) {
        throw FormatException(
          '$what: "$id" has no state "$v" '
          '(${states.isEmpty ? 'it has none' : states.join(', ')})',
        );
      }
      final glowIn = (sw['glowIn'] as List?)?.cast<String>();
      // (A light's state: as a light cue, so the two keep their order.)
      if (glowIn != null && room!.model.lights.any((l) => l.objectId == id)) {
        (_lightCues[id] ??= []).add((t, glowIn.contains('$v')));
      }
      (_stateCues[id] ??= []).add((t, '$v'));
    }
    final look = m['alt'] is bool ? (m['alt'] == true ? 1 : 0) : m['look'];
    if (look != null) {
      final looks = ((sw['looks'] as List?) ?? const []).cast<Map>();
      final i = looks.indexWhere((l) => l['look'] == look || l['name'] == look);
      if (i < 0) {
        throw FormatException(
          '$what: "$id" has no look "$look" '
          '(${looks.isEmpty ? 'it has one look' : looks.map((l) => '${l['look']} ${l['name']}').join(', ')})',
        );
      }
      (_lookCues[id] ??= []).add((t, i));
    }
  }

  /// The door actions in people's lists that are for the room's doors:
  /// those naming one, and any when the set has no prop doors.
  Iterable<
    ({
      double t,
      double x,
      double z,
      String? which,
      String what,
      double seconds,
      int level,
      String who,
    })
  >
  get _roomCues {
    final d = roomDesign;
    if (d == null) return const [];
    final propDoors = figures.keys.any((a) => a.prop == Prop.officeFront);
    return _personCues.where(
      (c) => c.which != null ? d.opening(c.which!) != null : !propDoors,
    );
  }

  /// Each door's timeline: it rattles while someone tries it (tryDoor,
  /// tryDoorHard, tryDoorFrantic), swings open with a push (pushDoor),
  /// shudders when run into (bounceOff), and does what door actions say
  /// (its own, by its name, and `door` in people's lists).
  void _doors() {
    final doors = [
      for (final a in figures.keys)
        if (a.prop == Prop.officeFront) a,
    ];
    if (doors.isEmpty) {
      if (_personCues.isNotEmpty && room == null) {
        warnings.add('door actions, but no door');
      }
      return;
    }
    Actor? near(double x, double z, double reach) {
      Actor? best;
      var bestD = reach;
      for (final d in doors) {
        final dist = math.sqrt(math.pow(d.x - x, 2) + math.pow(d.z - z, 2));
        if (dist < bestD) {
          bestD = dist;
          best = d;
        }
      }
      return best;
    }

    final cues =
        <Actor, List<({double t, String what, double seconds, int level})>>{};
    void cue(Actor d, double t, String what, double seconds, int level) =>
        (cues[d] ??= []).add((
          t: t,
          what: what,
          seconds: seconds,
          level: level,
        ));
    for (final a in people) {
      for (final s in plan(a)) {
        if (s.action.type != ActionType.move) continue;
        final b = doorBeats[s.action.move];
        if (b == null) continue;
        // (Where they stand when it starts: a bounce lands further back.)
        final d = near(s.x0, s.z0, b.reach);
        if (d == null) {
          warnings.add(
            '${a.name}: ${s.action.move}, but no door is within ${b.reach} m',
          );
          continue;
        }
        final r = s.action.rate;
        final (what, level) = switch (b.door) {
          'doorOpening' => ('open', 1),
          'doorBump' => ('bump', 1),
          'rattle2' => ('rattle', 2),
          'rattle3' => ('rattle', 3),
          _ => ('rattle', 1),
        };
        cue(d, s.start + b.from / r, what, (b.to - b.from) / r, level);
      }
    }
    for (final c in _personCues) {
      if (_roomCues.contains(c)) continue;
      final named = c.which == null ? null : actors[c.which];
      final d = named != null && doors.contains(named)
          ? named
          : near(c.x, c.z, 6);
      if (d == null) {
        warnings.add('${c.who}: a door action, but no door is near');
        continue;
      }
      cue(d, c.t, c.what, c.seconds, c.level);
    }
    for (final e in recipe.propActions.entries) {
      final d = actors[e.key];
      if (d == null || !doors.contains(d)) {
        warnings.add('${e.key} is not a door');
        continue;
      }
      var t = 0.0;
      for (final m in e.value) {
        t = (m['at'] as num?)?.toDouble() ?? t;
        final what = _doorAction(m['door'])!;
        final s = ((m['seconds'] as num?) ?? _doorSeconds[what]!).toDouble();
        cue(d, t, what, s, ((m['level'] as num?) ?? 1).toInt().clamp(1, 3));
        t += s;
      }
    }
    for (final d in doors) {
      final list = (cues[d] ?? [])..sort((x, y) => x.t.compareTo(y.t));
      var open = _startOpen.contains(d);
      d.actions.clear();
      if (list.isEmpty && !open) continue;
      var t = 0.0;
      // Stays as it is (shut or open) until [until].
      void hold(double until) {
        if (until <= t + 1e-3) return;
        d.actions.add(
          open
              ? Action(ActionType.move, move: 'doorOpen', seconds: until - t)
              : Action(ActionType.wait, seconds: until - t),
        );
        t = until;
      }

      for (final c in list) {
        hold(c.t);
        final end = c.t + c.seconds;
        switch (c.what) {
          case 'open' || 'close':
            final opening = c.what == 'open';
            if (open == opening) {
              warnings.add(
                '${d.name} is already ${open ? 'open' : 'shut'} at '
                '${c.t.toStringAsFixed(2)} s',
              );
              continue;
            }
            open = opening;
            if (c.seconds < 0.05) continue; // (at once)
            final s = math.max(0.1, end - t);
            d.actions.add(
              Action(
                ActionType.move,
                move: opening ? 'doorOpening' : 'doorClosing',
                seconds: s,
                rate: 1 / s,
              ),
            );
            t += s;
          default:
            if (open) {
              warnings.add(
                '${d.name} is open at ${c.t.toStringAsFixed(2)} s: '
                'nothing to ${c.what == 'bump' ? 'run into' : 'rattle'}',
              );
              continue;
            }
            if (end <= t + 1e-3) continue;
            d.actions.add(
              Action(
                ActionType.move,
                move: c.what == 'bump'
                    ? 'doorBump'
                    : c.level == 1
                    ? 'rattle'
                    : 'rattle${c.level}',
                seconds: end - t,
              ),
            );
            t = end;
        }
      }
      hold(t + 0.1);
    }
  }

  /// Poses everyone at [t].
  void pose(double t) {
    for (final e in figures.entries) {
      final a = e.key;
      final st = stateAt(a, t, _steps[a] ??= plan(a));
      e.value.show(st, groundY: ground(st.x, st.z) + _seatLift(a, t), now: t);
    }
    final r = room;
    if (r == null) return;
    for (final o in r.model.design.openings) {
      if (o.kind == OpeningKind.door) r.setDoor(o.id, _roomDoorK(o.id, t));
    }
    for (final l in r.model.lights) {
      var on = l.on;
      for (final (at, v)
          in _lightCues[l.objectId] ?? const <(double, bool)>[]) {
        if (at <= t) on = v;
      }
      r.setLight(l.objectId, on);
    }
    // Objects' states and looks, as the recipe switched them.
    for (final e in _stateCues.entries) {
      final o = r.model.design.object(e.key)!;
      var v = o.value;
      for (final (at, s) in e.value) {
        if (at <= t) v = s;
      }
      final sw = (r.model.objectPart(e.key)!.extras['switch'] as Map?) ?? {};
      if (sw['glowIn'] case final List glowIn
          when !r.model.lights.any((l) => l.objectId == e.key)) {
        r.setLight(e.key, glowIn.contains(v));
      }
      if (sw['openIn'] case final List openIn) {
        r.setOpen(e.key, openIn.contains(v) ? 1 : 0);
      }
      // (Parts of some states only: a broken cabinet's cracked screen.)
      if (sw['stateParts'] != null) r.setState(e.key, v);
    }
    for (final e in _lookCues.entries) {
      var l = lookIndex(r.model.design.object(e.key)!.state);
      for (final (at, i) in e.value) {
        if (at <= t) l = i;
      }
      r.setLook(e.key, l);
    }
  }

  /// How much higher than the floor [a] sits at [t] (on a seat: the
  /// seat's height against where the sit pose puts the hips; easing in
  /// while they sit down).
  double _seatLift(Actor a, double t) {
    for (final (t0, t1, y, down)
        in _seated[a] ?? const <(double, double, double, bool)>[]) {
      if (t < t0 || t > t1) continue;
      final h = heights[a] ?? 1.6;
      // (Where the sit pose leaves the seat of the trousers.)
      final lift = (y - (0.27 * h - 0.07)).clamp(-0.05, 0.2);
      return down ? lift * _ease((t - t0) / (t1 - t0)) : lift;
    }
    return 0;
  }

  /// Sits [a] on seat `"sit"` (a room object's id; `"seat"`: which of its
  /// spots, else the nearest): a walk to just in front of it, a turn to
  /// its facing, the step back down onto it (`sitSeat`), then seated for
  /// `"seconds"` (3 if not given).
  void _sit(
    Actor a,
    Map m,
    String what,
    Action Function(ActionType, {String move, double seconds}) act,
    double Function() end,
    void Function(Object?, {bool by}) turnTo,
  ) {
    final d = roomDesign;
    final id = '${m['sit']}';
    final seats = d == null
        ? const <(String, Vector3, double)>[]
        : [
            for (final s in roomSeats(d))
              if (s.$1 == id) s,
          ];
    if (seats.isEmpty) {
      throw FormatException('$what: "$id" is not a seat in the room');
    }
    final s0 = plan(a);
    final (x, z) = s0.isEmpty ? (a.x, a.z) : (s0.last.x1, s0.last.z1);
    var pick = seats.first;
    final which = (m['seat'] as num?)?.toInt();
    if (which != null) {
      pick = seats[which.clamp(0, seats.length - 1)];
    } else {
      double dist((String, Vector3, double) s) =>
          (s.$2.x - x) * (s.$2.x - x) + (s.$2.z - z) * (s.$2.z - z);
      for (final s in seats) {
        if (dist(s) < dist(pick)) pick = s;
      }
    }
    final (_, at, facing) = pick;
    // (The step back is 0.45 m: they stand that far out from the spot.)
    final fx = math.sin(facing), fz = math.cos(facing);
    a.actions.add(
      act(ActionType.walk)
        ..x = at.x + fx * 0.45
        ..z = at.z + fz * 0.45,
    );
    turnTo(facing * 180 / math.pi);
    final down = act(ActionType.move, move: 'sitSeat', seconds: 1.3);
    final stay = act(
      ActionType.move,
      move: 'seated',
      seconds: ((m['seconds'] as num?) ?? 3).toDouble(),
    );
    _seatSteps[down] = at.y;
    _seatSteps[stay] = at.y;
    a.actions
      ..add(down)
      ..add(stay);
  }

  /// When each person is on a seat (from their laid-out steps).
  void _seats() {
    _seated.clear();
    for (final a in people) {
      for (final s in _steps[a] ?? plan(a)) {
        final y = _seatSteps[s.action];
        if (y == null) continue;
        (_seated[a] ??= []).add((
          s.start,
          s.end,
          y,
          s.action.move == 'sitSeat',
        ));
      }
    }
  }

  /// The room's doors: `door` actions in people's lists that name one
  /// (`"which": "<door id>"`) or stand nearest one, `pushDoor` near one,
  /// and actions under a door's id.
  void _roomDoors() {
    final r = room;
    if (r == null) return;
    final ids = [
      for (final o in r.model.design.openings)
        if (o.kind == OpeningKind.door) o.id,
    ];
    String? near(double x, double z, double reach) {
      String? best;
      var bestD = reach;
      for (final id in ids) {
        final (p, _) = r.openingAt(id)!;
        final d = math.sqrt(math.pow(p.x - x, 2) + math.pow(p.z - z, 2));
        if (d < bestD) {
          bestD = d;
          best = id;
        }
      }
      return best;
    }

    void cue(String id, double t, String what, double seconds) =>
        (_roomDoorCues[id] ??= []).add((t: t, what: what, seconds: seconds));
    for (final c in _roomCues) {
      final id = c.which != null && ids.contains(c.which)
          ? c.which
          : near(c.x, c.z, 6);
      if (id == null) {
        warnings.add('${c.who}: a door action, but no room door is near');
        continue;
      }
      cue(id, c.t, c.what, c.seconds);
    }
    for (final a in people) {
      for (final s in plan(a)) {
        if (s.action.type != ActionType.move) continue;
        final b = doorBeats[s.action.move];
        if (b == null || b.door != 'doorOpening') continue;
        final id = near(s.x0, s.z0, b.reach);
        if (id == null) continue;
        final rate = s.action.rate;
        cue(id, s.start + b.from / rate, 'open', (b.to - b.from) / rate);
      }
    }
    for (final e in recipe.propActions.entries) {
      if (actors.containsKey(e.key)) continue;
      if (!ids.contains(e.key)) {
        warnings.add('actions: "${e.key}" is no one, no prop and no door');
        continue;
      }
      var t = 0.0;
      for (final m in e.value) {
        t = (m['at'] as num?)?.toDouble() ?? t;
        final what = _doorAction(m['door'])!;
        final s = ((m['seconds'] as num?) ?? _doorSeconds[what]!).toDouble();
        cue(e.key, t, what, s);
        t += s;
      }
    }
    for (final l in _roomDoorCues.values) {
      l.sort((x, y) => x.t.compareTo(y.t));
    }
  }

  /// How far room door [id] is open at [t] (0 shut, 1 open; a rattle
  /// wobbles it).
  double _roomDoorK(String id, double t) {
    var k = (roomDesign?.opening(id)?.open ?? false) ? 1.0 : 0.0;
    for (final c in _roomDoorCues[id] ?? const []) {
      if (c.t > t) break;
      final u = c.seconds < 0.05 ? 1.0 : (t - c.t) / c.seconds;
      switch (c.what) {
        case 'open':
          k = math.max(k, _ease(u));
        case 'close':
          k = math.min(k, 1 - _ease(u));
        default:
          if (u < 1 && k < 0.05) {
            k = 0.025 * math.sin(u * math.pi * 12).abs() * (1 - u);
          }
      }
    }
    return k;
  }

  /// The set's solid triangles in the world (not the people, not
  /// see-through glass, not the ground), as posed at [_trisAt], with what
  /// each belongs to (the top node under the scene's root: a figure's).
  List<Vector3> _tris = const [];
  List<Node> _owners = const [];
  double? _trisAt;

  List<Vector3> _solidTriangles(double t) {
    if (_trisAt == t) return _tris;
    final out = <Vector3>[];
    final owners = <Node>[];
    for (final top in place.scene.root.children) {
      top.visit(Matrix4.identity(), (n, w) {
        final m = n.mesh;
        // (Skinned meshes are people: their heads are kept clear apart.)
        if (m == null || n.skin != null || n.layer < 0) return;
        final parts = n.parts;
        final pos = m.positions, idx = m.indices;
        for (var tri = 0; tri < m.triangleCount; tri++) {
          var surface = n.material;
          if (parts != null) {
            for (final (start, count, mat) in parts) {
              if (tri >= start && tri < start + count) surface = mat;
            }
          }
          if (surface?.clear != null) continue;
          for (var k = 0; k < 3; k++) {
            final v = idx[tri * 3 + k] * 3;
            out.add(w.transformed3(Vector3(pos[v], pos[v + 1], pos[v + 2])));
          }
          owners.add(top);
        }
      });
    }
    _trisAt = t;
    _owners = owners;
    return _tris = out;
  }

  /// Whether a camera at [eye] sees [target] (a face) at [t] past the
  /// set's solid triangles (a car's pillars, roof and doors, a room's
  /// walls), leaving out those of [skip] (figures' roots): the face/cabin
  /// shot helper.
  bool sightClear(
    Vector3 eye,
    Vector3 target,
    double t, {
    Set<Node> skip = const {},
  }) {
    final tris = _solidTriangles(t);
    final d = target - eye;
    for (var i = 0; i + 2 < tris.length; i += 3) {
      if (skip.isNotEmpty && skip.contains(_owners[i ~/ 3])) continue;
      final hit = _rayHit(eye, d, tris[i], tris[i + 1], tris[i + 2]);
      // (Up to a few cm short of the face: its own hair and hat aside.)
      if (hit != null && hit > 1e-3 && hit < 0.96) return false;
    }
    return true;
  }

  /// Where along [d] from [o] the ray meets triangle [a] [b] [c] (as a
  /// part of [d]), or null (Moller-Trumbore).
  static double? _rayHit(
    Vector3 o,
    Vector3 d,
    Vector3 a,
    Vector3 b,
    Vector3 c,
  ) {
    final e1 = b - a, e2 = c - a;
    final p = d.cross(e2);
    final det = e1.dot(p);
    if (det.abs() < 1e-12) return null;
    final inv = 1 / det;
    final s = o - a;
    final u = s.dot(p) * inv;
    if (u < 0 || u > 1) return null;
    final q = s.cross(e1);
    final v = d.dot(q) * inv;
    if (v < 0 || u + v > 1) return null;
    return e2.dot(q) * inv;
  }

  /// The middle of [name]'s face at [t] (as a face shot aims at it).
  Vector3 faceAt(String name, double t) {
    pose(t);
    final a = actors[name]!;
    return _joint(a, 'head')..y += 0.09 * (heights[a] ?? 1.6);
  }

  /// Where [a]'s [joint] is in the world now (as last posed).
  Vector3 _joint(Actor a, String joint) {
    final fig = figures[a]!;
    // (Someone sat in a car rides in the car's node.)
    final seated = fig is ExportFigure && fig.seated != null;
    final node = seated ? fig.loaded.node.find(joint) : fig.root.find(joint);
    if (node == null) {
      return Vector3(a.x, ground(a.x, a.z) + (heights[a] ?? 1.6) * 0.9, a.z);
    }
    Vector3? at;
    (seated ? place.scene.root : fig.root).visit(Matrix4.identity(), (n, w) {
      if (identical(n, node)) at = w.getTranslation();
    });
    return at ?? Vector3.zero();
  }

  /// The camera of shot [s], starting at [t0]: the start and, for a push
  /// in, the end ([x, y, z, yaw, pitch(, fov)]).
  (List<double>, List<double>?) _frame(SceneShot s, double t0) {
    final tf = t0 + s.length * s.focus.clamp(0.0, 0.98);
    pose(tf);
    final who = s.subject.isEmpty
        ? people
        : [
            for (final n in s.subject)
              actors[n] ?? (throw FormatException('shots: no one is "$n"')),
          ];
    List<double> aim(
      double x,
      double y,
      double z,
      double tx,
      double ty,
      double tz,
      double fov,
    ) {
      final dx = tx - x, dy = ty - y, dz = tz - z;
      final len = math.sqrt(dx * dx + dy * dy + dz * dz);
      return [
        x,
        y,
        z,
        math.atan2(-dx, -dz),
        math.asin((dy / len).clamp(-1.0, 1.0)),
        fov,
      ];
    }

    List<double>? pushed(List<double> c, double tx, double ty, double tz) {
      if (s.push <= 0) return null;
      final k = s.push;
      final x = c[0] + (tx - c[0]) * k,
          y = c[1] + (ty - c[1]) * k,
          z = c[2] + (tz - c[2]) * k;
      return aim(x, y, z, tx, ty, tz, c[5]).sublist(0, 5);
    }

    // The middle of a head (the joint is at its base).
    Vector3 headOf(Actor a) =>
        _joint(a, 'head')..y += 0.09 * (heights[a] ?? 1.6);
    // Whether a camera at (x, y, z) sees (tx, ty, tz) past everyone else
    // (and stays out in front of the buildings).
    final others = [
      for (final a in people)
        // (A car or a monster has no head to keep clear: the line of
        // sight to the faces checks its shape.)
        if (!who.contains(a) && a.name != s.from && figures[a] is! ThingFigure)
          headOf(a),
    ];
    bool clear(double x, double z, double tx, double tz) {
      if (recipe.set == 'street' && z < -6.6) return false;
      // (In a room the camera stays inside its walls.)
      if (_outsideRoom(x, z)) return false;
      for (final o in others) {
        for (var k = 0; k <= 10; k++) {
          final u = k / 10;
          final px = x + (tx - x) * u, pz = z + (tz - z) * u;
          final d2 = (px - o.x) * (px - o.x) + (pz - o.z) * (pz - o.z);
          if (d2 < 0.36 * 0.36) return false;
        }
      }
      return true;
    }

    if (s.eye != null) return _free(s, t0, aim);
    if (s.framing == 'ots') {
      final from =
          actors[s.from] ?? (throw FormatException('shots: no "${s.from}"'));
      final b = who.first;
      final ha = headOf(from), hb = headOf(b);
      var ux = ha.x - hb.x, uz = ha.z - hb.z;
      final ul = math.max(1e-6, math.sqrt(ux * ux + uz * uz));
      ux /= ul;
      uz /= ul;
      // The camera stays on the street side of the shoulder.
      var px = uz, pz = -ux;
      if (pz < 0 || (s.angle != null && s.angle! < 0)) {
        px = -px;
        pz = -pz;
      }
      final x = ha.x + ux * 0.6 + px * 0.36, z = ha.z + uz * 0.6 + pz * 0.36;
      final c = aim(x, ha.y, z, hb.x, hb.y - 0.06, hb.z, 38);
      return (c, pushed(c, hb.x, hb.y - 0.06, hb.z));
    }
    final h = who.map((a) => heights[a] ?? 1.6).reduce(math.max);
    final heads = [for (final a in who) headOf(a)];
    final floor = who
        .map((a) {
          final st = stateAt(a, tf, _steps[a]);
          return ground(st.x, st.z);
        })
        .reduce(math.min);
    // Which side the camera films from.
    double ang;
    if (s.angle != null) {
      ang = s.angle!;
    } else if (who.length == 1 && s.framing == 'face') {
      // Square on to the face (it moves round if the shops are behind).
      ang = _wrap(stateAt(who.first, tf, _steps[who.first]).facing);
    } else if (who.length == 1) {
      final f = _wrap(stateAt(who.first, tf, _steps[who.first]).facing);
      ang = f.abs() <= 110 ? (f * 0.6).clamp(-60.0, 60.0) : 45.0 * f.sign;
    } else {
      ang = 0;
    }
    double tx, ty, tz, fill, fov, cy;
    final hx = heads.map((v) => v.x).reduce((a, b) => a + b) / heads.length;
    final hz = heads.map((v) => v.z).reduce((a, b) => a + b) / heads.length;
    final top = heads.map((v) => v.y).reduce(math.max);
    switch (s.framing) {
      case 'face':
        (tx, tz, ty, fill, fov) = (hx, hz, top - 0.02 * h, 0.34 * h, 30);
        cy = top;
      case 'close':
        (tx, tz, ty, fill, fov) = (hx, hz, top - 0.06 * h, 0.42 * h, 32);
        cy = top - 0.03 * h;
      case 'medium':
        (tx, tz, ty, fill, fov) = (hx, hz, top - 0.22 * h, 0.92 * h, 36);
        cy = top - 0.08 * h;
      default:
        final roots = [for (final a in who) stateAt(a, tf, _steps[a])];
        tx =
            (roots.map((st) => st.x).reduce((a, b) => a + b) / roots.length +
                hx) /
            2;
        tz =
            (roots.map((st) => st.z).reduce((a, b) => a + b) / roots.length +
                hz) /
            2;
        final up = top + 0.1 * h + s.up;
        ty = (up + floor) / 2;
        fill = (up - floor) * (s.framing == 'wide' ? 1.25 : 1.12);
        fov = s.framing == 'wide' ? 40 : 38;
        cy = ty + 0.3;
    }
    cy -= s.low;
    final tanV = math.tan(fov * math.pi / 360);
    final aspect = renderW / renderH;
    // The nearest angle to the one wanted that nobody stands in the way
    // of. A shot on faces (face, close, medium) also looks for a clear
    // line to each face past the set (a car's pillars and roof, a room's
    // walls and things): round and a little higher until it is clear.
    final onFaces = const {'face', 'close', 'medium'}.contains(s.framing);
    final turns = [
      0, 15, -15, 30, -30, 45, -45, 60, -60, 90, -90, //
      if (onFaces) ...[75, -75, 105, -105, 120, -120, 135, -135, 160, -160],
    ];
    final lifts = onFaces ? const [0.0, 0.12, 0.24, -0.1] : const [0.0];
    List<double>? best;
    search:
    for (final turn in turns) {
      final ar = (ang + turn) * math.pi / 180;
      final dx = math.sin(ar), dz = math.cos(ar);
      var dist = fill / 2 / tanV;
      if (who.length > 1 || s.framing == 'wide' || s.framing == 'full') {
        // Everyone side to side, seen from this side, with room for arms.
        final side = [for (final v in heads) v.x * dz - v.z * dx];
        // (A car or a ride: its own length, as its file says.)
        final room = who
            .map((a) {
              final f = figures[a];
              return f is ThingFigure ? math.max(f.size[0], f.size[2]) : 0.9;
            })
            .reduce(math.max);
        final span = side.reduce(math.max) - side.reduce(math.min) + room;
        dist = math.max(dist, span / 2 / (tanV * aspect));
      }
      final x = tx + dx * dist, z = tz + dz * dist;
      for (final lift in lifts) {
        final c = aim(x, cy + lift, z, tx, ty, tz, fov);
        best ??= c;
        final eye = Vector3(x, cy + lift, z);
        if (clear(x, z, tx, tz) &&
            (onFaces
                ? heads.every((hd) => sightClear(eye, hd, tf))
                // (Wider shots: nothing but the subjects in front of
                // what they frame, a car's own body aside.)
                : sightClear(
                    eye,
                    Vector3(tx, ty, tz),
                    tf,
                    skip: {for (final a in who) figures[a]!.root},
                  ))) {
          best = c;
          break search;
        }
      }
    }
    var c = best!;
    final d = roomDesign;
    if (d != null && _outsideRoom(c[0], c[2])) {
      // (No angle fits inside: the camera backs up against the wall.)
      final hw = d.widthM / 2 - 0.25, hd = d.depthM / 2 - 0.25;
      c = aim(
        c[0].clamp(-hw, hw),
        math.min(c[1], d.height - 0.2),
        c[2].clamp(-hd, hd),
        tx,
        ty,
        tz,
        c[5],
      );
    }
    return (c, pushed(c, tx, ty, tz));
  }

  /// A free camera: from [SceneShot.eye] looking at [SceneShot.look],
  /// moving over the shot to [SceneShot.to] (or panning after a person it
  /// looks at).
  (List<double>, List<double>?) _free(
    SceneShot s,
    double t0,
    List<double> Function(
      double,
      double,
      double,
      double,
      double,
      double,
      double,
    )
    aim,
  ) {
    final t1 = t0 + s.length;
    Vector3 target(Object? v, double t) {
      final xyz = _xyz(v);
      if (xyz != null) return Vector3(xyz[0], xyz[1], xyz[2]);
      if (v is String && actors[v] != null && people.contains(actors[v])) {
        pose(t);
        final a = actors[v]!;
        return _joint(a, 'head')..y += 0.04 * (heights[a] ?? 1.6);
      }
      if (v == null) {
        final c = roomDesign;
        return Vector3(0, c == null ? 1.0 : c.height * 0.35, 0);
      }
      final p = _where(v, 'shots: look', t);
      return Vector3(p.x, 0.9, p.z);
    }

    final e0 = s.eye!;
    final l0 = target(s.look, t0);
    final c = aim(e0[0], e0[1], e0[2], l0.x, l0.y, l0.z, s.fov);
    final to = s.to;
    final follows =
        s.look is String &&
        people.contains(actors[s.look]) &&
        (to == null || to['look'] == null);
    if (follows) _follow[starts.length - 1] = s.look as String;
    if (to == null && !follows) return (c, null);
    final e1 = _xyz(to?['from']) ?? e0;
    final l1 = target(to?['look'] ?? s.look, t1);
    final end = aim(e1[0], e1[1], e1[2], l1.x, l1.y, l1.z, s.fov).sublist(0, 5);
    // (The short way round.)
    while (end[3] - c[3] > math.pi) {
      end[3] -= 2 * math.pi;
    }
    while (end[3] - c[3] < -math.pi) {
      end[3] += 2 * math.pi;
    }
    return (c, end);
  }

  /// Whether (x, z) is outside the room's walls (false: no room).
  bool _outsideRoom(double x, double z) {
    final d = roomDesign;
    if (d == null) return false;
    return x.abs() > d.widthM / 2 - 0.25 || z.abs() > d.depthM / 2 - 0.25;
  }

  /// The camera at [t]: the shot's, still or easing through its push in.
  void _cameraAt(double t) {
    var k = 0;
    while (k + 1 < starts.length && starts[k + 1] <= t + 1e-6) {
      k++;
    }
    final (c, end) = cameras[k];
    var v = c;
    if (end != null) {
      final u = ((t - starts[k]) / recipe.shots[k].length).clamp(0.0, 1.0);
      final e = u * u * (3 - 2 * u);
      v = [for (var i = 0; i < 5; i++) c[i] + (end[i] - c[i]) * e];
    }
    _cam
      ..position = Vector3(v[0], v[1], v[2])
      ..yaw = v[3]
      ..pitch = v[4]
      ..fov = c[5];
    // (Following someone: aimed at their head as they are now.)
    final who = actors[_follow[k]];
    if (who != null) {
      final h = _joint(who, 'head')..y += 0.04 * (heights[who] ?? 1.6);
      final d = h - _cam.position;
      _cam
        ..yaw = math.atan2(-d.x, -d.z)
        ..pitch = math.asin((d.y / d.length).clamp(-1.0, 1.0));
    }
  }

  /// The picture at frame [i] as RGBA bytes ([renderW] x [renderH]).
  Future<Uint8List> frame(int i) async {
    final t = i / recipe.fps;
    pose(t);
    _cameraAt(t);
    room?.cutawayAt(_cam.position);
    // (Running rides turn and their bulbs chase, as in the Room Creator.)
    room?.animateRides(t);
    final out = await paintFrame(
      _renderer,
      place,
      _cam,
      renderW,
      renderH,
      clean: recipe.clean,
      film: recipe.film,
      frame: i,
    );
    final k = math.max(0, starts.lastIndexWhere((s) => s <= t + 1e-6));
    if (recipe.shots[k].caption case final c?) {
      final o = _words[k] ??= await captionOverlay(
        c,
        renderW,
        renderH,
        recipe.width / renderW,
      );
      blendOverlay(out, o);
    }
    return out;
  }

  /// Each shot's caption, drawn once.
  final _words = <int, Uint8List>{};

  /// Renders the scene to its silent MP4.
  Future<File?> render({
    void Function(String) log = _quiet,
    void Function(double)? progress,
    bool Function()? cancelled,
  }) => encodeVideo(
    out: recipe.resolve(recipe.out),
    count: frameCount,
    frame: frame,
    width: renderW,
    height: renderH,
    outWidth: recipe.width,
    outHeight: recipe.height,
    fps: recipe.fps,
    clean: recipe.clean,
    log: log,
    progress: progress,
    cancelled: cancelled,
  );

  /// A contact sheet of every shot (one frame from each, at its focus) as
  /// a PNG at [file].
  Future<File> contactSheet(String file, {int columns = 4}) async {
    const cw = 270;
    final ch = cw * renderH ~/ renderW;
    final n = recipe.shots.length;
    final cols = math.min(columns, n);
    final rec = ui.PictureRecorder();
    final canvas = ui.Canvas(rec);
    for (var k = 0; k < n; k++) {
      final s = recipe.shots[k];
      final t = starts[k] + s.length * s.focus.clamp(0.0, 0.98);
      final img = await _image(
        await frame((t * recipe.fps).floor()),
        renderW,
        renderH,
      );
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, renderW * 1.0, renderH * 1.0),
        ui.Rect.fromLTWH(
          (k % cols) * cw * 1.0,
          (k ~/ cols) * ch * 1.0,
          cw - 4.0,
          ch - 4.0,
        ),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      img.dispose();
    }
    final rows = (n / cols).ceil();
    final sheet = await rec.endRecording().toImage(cw * cols, ch * rows);
    final png = await sheet.toByteData(format: ui.ImageByteFormat.png);
    Directory(p.dirname(file)).createSync(recursive: true);
    return File(file)..writeAsBytesSync(png!.buffer.asUint8List());
  }
}

/// The room a recipe names: a `.room.json` or a room `.glb` the Room
/// Creator exported (beside the recipe, or anywhere), or a name in the
/// Asset Locker's Presets or Models. A .glb is rebuilt from the design
/// its extras carry (`design`, EXPORTS.md Room .glb).
RoomDesign _loadRoom(SceneRecipe r) {
  final name = r.room!;
  var file = r.resolve(name);
  if (!File(file).existsSync()) {
    final locker = Locker(r.locker == null ? null : r.resolve(r.locker!));
    file =
        locker.preset(name.replaceAll(RegExp(r'\.room\.json$'), '')) ??
        locker.model(name.replaceAll(RegExp(r'\.glb$'), '')) ??
        '';
  }
  if (file.isEmpty || !File(file).existsSync()) {
    throw FormatException('set: no room "$name" (a file or a Locker preset)');
  }
  final bytes = File(file).readAsBytesSync();
  final Object? json = file.toLowerCase().endsWith('.glb')
      ? glbDesign(bytes)
      : jsonDecode(utf8.decode(bytes));
  final d = json == null ? null : RoomDesign.fromJson(json);
  if (d == null) throw FormatException('set: "$name" is not a room');
  return d;
}

/// A room set's scene: soft daylight indoors, a dark floor round the room
/// (so a doorway shows ground, not sky).
Scene _roomScene() {
  final s = Scene(
    sky: 0xFF1C1E26,
    ambient: 0xFF6A6C74,
    sunDirection: Vector3(-0.3, -1, -0.5),
    sunColor: 0xFFE8E2D6,
    fogColor: 0xFF1C1E26,
    fogNear: 60,
    fogFar: 90,
  );
  s.root.add(
    Node(
      name: 'outside',
      mesh: planeMesh(60, 60, split: 30),
      material: Surface(color: 0xFF3A3C42),
      position: Vector3(0, -0.005, 0),
      layer: -3,
    ),
  );
  return s;
}

Future<ui.Image> _image(Uint8List rgba, int w, int h) async {
  final buf = await ui.ImmutableBuffer.fromUint8List(rgba);
  final desc = ui.ImageDescriptor.raw(
    buf,
    width: w,
    height: h,
    pixelFormat: ui.PixelFormat.rgba8888,
  );
  final codec = await desc.instantiateCodec();
  return (await codec.getNextFrame()).image;
}

void _quiet(String _) {}
