/// A character as a game gets it: a Character Creator `.glb` read from
/// the file alone (apps/character_creator/EXPORTS.md). Its own baked
/// clips play by name, its faces are swapped from the pictures in the
/// file (blink, lip sync, moods and mood talking), its swaying chains
/// swing with the spring settings the file gives, and its gear and props
/// (their own .glb files) ride on its attach nodes scaled by `gearScale`.
/// Nothing here rebuilds the character: what shows is what the export
/// carries, so a gap in the export shows here too and is fixed there.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:character_kit/facet.dart' as ck;
import 'package:engine3d/engine3d.dart';
import 'package:puppet_stage/clip_api.dart';

/// One gear or prop file to put on a character: its .glb bytes and the
/// attach node it goes on (null: the one the file names, `grip_R` for a
/// sword or wand, `shield_L` for a shield, a prop's `attach`).
typedef GearFile = ({Uint8List glb, String? on});

/// The JSON and binary chunks of a .glb.
(Map<String, Object?>, Uint8List?) glbChunks(Uint8List bytes) {
  final bd = ByteData.sublistView(bytes);
  if (bytes.length < 20 || bd.getUint32(0, Endian.little) != 0x46546C67) {
    throw const FormatException('Not a .glb file');
  }
  Map<String, Object?>? json;
  Uint8List? bin;
  var o = 12;
  while (o + 8 <= bytes.length) {
    final len = bd.getUint32(o, Endian.little),
        type = bd.getUint32(o + 4, Endian.little);
    final chunk = Uint8List.sublistView(bytes, o + 8, o + 8 + len);
    if (type == 0x4E4F534A) {
      json = (jsonDecode(utf8.decode(chunk)) as Map).cast<String, Object?>();
    } else if (type == 0x004E4942) {
      bin = chunk;
    }
    o += 8 + len;
  }
  if (json == null) throw const FormatException('No JSON in this .glb');
  return (json, bin);
}

/// Whether [bytes] is a Character Creator character export.
bool isCharacterGlb(Uint8List bytes) {
  try {
    final e = glbChunks(bytes).$1['extras'];
    return e is Map && e['kind'] == 'character';
  } on Object {
    return false;
  }
}

/// The face a character export shows: from its `extras.faces` (the names
/// of its pictures and `timing`: EXPORTS.md, Faces) for a mood (null:
/// none) at [amount] and talking, at [now] seconds ([offset] staggers
/// blinks between people; null: the file's `blinkPhase`). Null: the
/// neutral face.
///
/// - A mood shows the picture of the strength nearest [amount] that the
///   file has (`moodStrengths`: `mood_<name>`, `mood_<name>@50`...;
///   nearer none, the neutral face). Older files have each mood in full
///   only: under [weak] it stays neutral.
/// - In a mood it blinks through its own frames (`moodBlink`, evenly over
///   `moodBlinkLength`), and talking runs `moodTalkCycle` through the
///   mood's own mouths (`moodLipSync`); a file without them flips between
///   the mood and its talking picture (`moodTalk`) and does not blink.
/// - No mood: open eyes blink with `blink` for `blinkLength`; talking runs
///   the lip-sync mouths.
/// - A blink frame wins over a talking one.
String? exportFaceAt(
  Map faces,
  String? mood,
  double amount,
  double now, {
  bool talking = false,
  double? offset,
  double weak = 0.35,
}) {
  final timing = faces['timing'] is Map ? faces['timing'] as Map : const {};
  double time(String key, double or) =>
      timing[key] is num ? (timing[key] as num).toDouble() : or;
  final every = time('blinkEvery', blinkEvery);
  final into = (now + (offset ?? time('blinkPhase', 0))) % every;
  final rate = time('talkRate', talkRate);
  final m = _moodPicture(faces, mood, amount, weak);
  if (m != null) {
    final frames = (faces['moodBlink'] as Map?)?[m];
    final length = time('moodBlinkLength', ck.blinkTime);
    if (frames is List && frames.isNotEmpty && into < length) {
      final k = (into / length * frames.length).floor();
      return '${frames[k.clamp(0, frames.length - 1)]}';
    }
    if (!talking) return m;
    final lip = (faces['moodLipSync'] as Map?)?[m];
    final cycle = timing['moodTalkCycle'];
    if (lip is Map && cycle is List && cycle.isNotEmpty) {
      final f = lip[cycle[(now * rate).floor() % cycle.length]];
      return f is String ? f : m;
    }
    final viseme = talkCycle[(now * rate).floor() % talkCycle.length];
    if (viseme == ck.Viseme.m) return m;
    final talk = (faces['moodTalk'] as Map?)?[m];
    return talk is String ? talk : m;
  }
  final blink = faces['blink'];
  if (blink is String && into < time('blinkLength', 0.12)) return blink;
  if (talking) {
    final viseme = talkCycle[(now * rate).floor() % talkCycle.length];
    final lip = <String>[
      for (final e in (faces['lipSync'] as List?) ?? const [])
        if (e is Map && e['face'] is String) e['face'] as String,
    ];
    String? has(String n) => lip.contains(n) ? n : null;
    return switch (viseme) {
          ck.Viseme.m => has('face_mouthClosed'),
          ck.Viseme.e || ck.Viseme.i => has('face_mouthE'),
          ck.Viseme.o => has('face_mouthO'),
          ck.Viseme.a => has('face_mouthA'),
          _ => null,
        } ??
        has('face_talk');
  }
  return null;
}

/// The picture of [mood] at the strength nearest [amount] the file has
/// (null: none, or the neutral face is nearer).
String? _moodPicture(Map faces, String? mood, double amount, double weak) {
  if (mood == null) return null;
  final name = 'mood_$mood';
  final moods = (faces['moods'] as List?)?.cast<String>() ?? const [];
  if (!moods.contains(name)) return null;
  final at = (faces['moodStrengths'] as Map?)?[name];
  if (at is! Map || at.isEmpty) return amount < weak ? null : name;
  String? best;
  var gap = amount.abs();
  for (final e in at.entries) {
    final pct = int.tryParse('${e.key}');
    if (pct == null || e.value is! String) continue;
    final d = (pct / 100 - amount).abs();
    if (d < gap) {
      gap = d;
      best = e.value as String;
    }
  }
  return best;
}

/// One swaying chain of the file (`extras.swayChains`), swung by a
/// damped spring on its tip.
class _Sway {
  _Sway(this.joints, this.binds, this.stiffness, this.damping);
  final List<Node> joints;
  final List<Quaternion> binds;
  final double stiffness, damping;
  Vector3? tip, velocity;
}

/// A character export on the stage.
class ExportFigure extends Figure {
  ExportFigure._(
    this._inner,
    this.glb,
    this.json,
    this.extras,
    this.rig,
    this.name,
  );

  final ModelFigure _inner;

  /// The file it was read from.
  final Uint8List glb;

  /// The model as engine3d's loader read it, with its clips.
  GltfModel get loaded => GltfModel(_loadedNode, _inner.own);
  late final Node _loadedNode = _inner.model.children.first.children.first;

  /// Its seat in a car (the file's `carSeats` entry) once it is sat in
  /// one: it rides in the car's node from then on, held in the seated
  /// clip.
  Map<String, Object?>? get seated => _seated;
  Map<String, Object?>? _seated;
  set seated(Map<String, Object?>? e) {
    _seated = e;
    if (e != null) _inner.model.children.first.children.remove(_loadedNode);
  }

  // ---- on a ride (a skateboard export): EXPORTS.md, "Riding"

  /// The ride it stands on (its model, carried under the feet), the
  /// ride file's extras, and its wheels (to roll as it goes).
  Node? _rideHolder;
  Map? _rideExtras;
  final _rideWheels = <(Node, Quaternion)>[];
  double _rideRolled = 0;
  Vector3? _rideLast;

  /// The ride's stance class (its file's `stance`), once on a ride.
  String? get rideStance => _rideExtras?['stance'] as String?;

  /// Stands on ride [model] (the ride .glb's node, as loaded; [extras]:
  /// its file extras): from now on the ride goes under the feet, as the
  /// riding clips (`ride*_<stance>`) say, and walking and running ride
  /// it (cruising and pushing).
  void standOn(Node model, Map extras) {
    final stance = extras['stance'];
    if (stance is! String) {
      throw const FormatException('this ride has no stance (not stood on)');
    }
    if (clipFor('rideStand') == null) {
      throw FormatException('$name: no riding clips in their file');
    }
    final turn = Node(
      name: 'rideTurn',
      // (The file's nose is +Z: turned to the rider's left, +X.)
      rotation: Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2),
    )..add(model);
    final holder = Node(name: 'ride')..add(turn);
    _inner.model.children.first.add(holder);
    _rideHolder = holder;
    _rideExtras = extras;
    model.visit(Matrix4.identity(), (n, _) {
      if (n.name.contains('Wheel')) _rideWheels.add((n, n.rotation.clone()));
    });
  }

  /// The ride's foot points and its back wheels, in the rider's axes.
  Vector3 _rideAt(String key) {
    final v = (_rideExtras![key] as List).cast<num>();
    // (file (x, y, z) turned a quarter about +Y: (z, y, -x))
    return Vector3(v[2].toDouble(), v[1].toDouble(), -v[0].toDouble());
  }

  /// Puts the ride under the feet for [st] (the clip's `rideFeet`, and
  /// in an ollie its `rideBoard` lift and tip about the back wheels).
  void _placeRide(ActorState st) {
    final holder = _rideHolder;
    if (holder == null) return;
    final clip = clipFor(st.move);
    final info = clip == null ? null : clipInfo[clip];
    final feet = (info?['rideFeet'] as Map?) ?? _standFeet;
    if (feet == null) return;
    Vector3 v(Object? l) {
      final a = (l as List).cast<num>();
      return Vector3(a[0].toDouble(), a[1].toDouble(), a[2].toDouble());
    }

    var lift = 0.0, pitch = 0.0;
    final board = info?['rideBoard'];
    if (board is Map && clip != null) {
      final (len, loop) = clipLength(clip)!;
      final t = loop && len > 0
          ? st.moveTime % len
          : st.moveTime.clamp(0.0, len);
      final fps = (info!['fps'] as num?)?.toDouble() ?? 30;
      final l = (board['lift'] as List).cast<num>();
      final p = (board['pitch'] as List).cast<num>();
      final k = (t * fps).round().clamp(0, l.length - 1);
      lift = l[k].toDouble();
      pitch = p[k].toDouble();
    }
    final front = _rideAt('frontFoot'), back = _rideAt('backFoot');
    final offset =
        (v(feet['front']) + v(feet['back'])) * 0.5 - (front + back) * 0.5;
    final turn = Quaternion.axisAngle(Vector3(0, 0, 1), pitch * math.pi / 180);
    final pivot = Vector3(back.x, 0, 0) + offset;
    holder
      ..rotation = turn
      ..position =
          pivot +
          Vector3(0, lift, 0) +
          turn.asRotationMatrix().transform(offset - pivot);
    // The wheels roll as far as the rider goes.
    final at = root.position.clone()..y = 0;
    final last = _rideLast;
    _rideLast = at;
    if (last != null && (at - last).length < 1) {
      _rideRolled += (at - last).length;
    }
    final r = (_rideExtras!['wheelRadius'] as num?)?.toDouble() ?? 0.03;
    for (final (w, bind) in _rideWheels) {
      w.rotation =
          bind * Quaternion.axisAngle(Vector3(1, 0, 0), _rideRolled / r);
    }
  }

  late final Map? _standFeet = () {
    final c = clipFor('rideStand');
    return c == null ? null : clipInfo[c]?['rideFeet'] as Map?;
  }();

  /// The file's glTF JSON and its extras.
  final Map<String, Object?> json;
  final Map<String, Object?> extras;
  final String name;

  @override
  final Character rig;

  @override
  Node get root => _inner.root;

  /// The clips the file holds, by name.
  Map<String, AnimationClip> get clips => _inner.own;

  /// What each clip is (its `extras.clips` entry: loop, duration...).
  Map<String, Map> get clipInfo => {
    for (final e in ((extras['clips'] as Map?) ?? const {}).entries)
      if (e.value is Map) '${e.key}': e.value as Map,
  };

  /// The loadout the clips were baked carrying (`clipSet.carried`).
  String? get carried => (extras['clipSet'] as Map?)?['carried'] as String?;

  /// The face pictures by name (decoded from the file).
  final faces = <String, ui.Image>{};
  ui.Image? _neutral;
  final _faceSurfaces = <Surface>[];
  String? shownFace;

  final _sways = <_Sway>[];
  double? _lastNow;

  /// Props on show only in the clips that hold them: the node and its
  /// `clips` (`{clip, show: [tIn, tOut]}`).
  final _props = <(Node, List<Map>)>[];

  /// The carried gear's holders: shown while the clip's extras `gear` is
  /// `held`, hidden for `stowed` (the stage puts the gear away for the
  /// moves the loadout does not play) and while sat in a car.
  final _gear = <Node>[];

  /// Whether the gear is put away while [move] plays: the clip's own
  /// word (`gear: "stowed"`), or sitting in a car.
  bool gearStowedFor(String move) {
    if (_seated != null) return true;
    final c = clipFor(move);
    return c != null && clipInfo[c]?['gear'] == 'stowed';
  }

  /// The clip move [move] plays in this file (null: the file has none):
  /// `own:<clip>` names one; otherwise the variant for the loadout it
  /// carries (`<move>@<loadout>`), then the move's own name.
  String? clipFor(String move) {
    if (move.startsWith(ownPrefix)) {
      final n = move.substring(ownPrefix.length);
      return clips.containsKey(n) ? n : null;
    }
    // (On a ride: walking cruises, running pushes; a riding move plays
    // its clip for the ride's stance class.)
    final s = rideStance;
    if (s != null) {
      final m = switch (move) {
        'walk' => 'rideCruise',
        'run' => 'ridePush',
        'idle' => 'rideStand',
        _ => move,
      };
      if (clips.containsKey('${m}_$s')) return '${m}_$s';
      if (m.startsWith('ride') && clips.containsKey(m)) return m;
    }
    final c = carried;
    if (c != null && clips.containsKey('$move@$c')) return '$move@$c';
    return clips.containsKey(move) ? move : null;
  }

  /// How long clip [name] lasts (seconds), and whether it loops.
  (double, bool)? clipLength(String name) {
    final c = clips[name];
    if (c == null) return null;
    final i = clipInfo[name];
    return (
      (i?['duration'] as num?)?.toDouble() ?? c.duration,
      (i?['loop'] as bool?) ?? c.loop,
    );
  }

  @override
  List<({String id, String label})> get moves => [
    for (final n in clips.keys) (id: n, label: '${clipInfo[n]?['label'] ?? n}'),
  ];

  String _mapped(String move) {
    final c = clipFor(move);
    return c == null ? move : '$ownPrefix$c';
  }

  @override
  void apply(ActorState st) => _inner.apply(
    st.withMove(
      _mapped(st.move),
      st.previous == null ? null : _mapped(st.previous!),
    ),
  );

  @override
  void show(ActorState st, {double groundY = 0, double now = 0}) {
    // (The sway joints start each frame at rest: no clip keys them.)
    for (final s in _sways) {
      for (var k = 0; k < s.joints.length; k++) {
        s.joints[k].rotation = s.binds[k].clone();
      }
    }
    // (Sat in a car: the car carries it, held in its seated clip.)
    if (_seated == null) super.show(st, groundY: groundY, now: now);
    _placeRide(st);
    final f = extras['faces'];
    if (f is Map && _faceSurfaces.isNotEmpty) {
      final want = exportFaceAt(
        f,
        st.mood,
        st.moodBlend < 0.5 ? 0 : st.moodAmount,
        now,
        talking: st.talking,
      );
      if (want != shownFace) {
        final img = want == null ? _neutral : faces[want] ?? _neutral;
        for (final s in _faceSurfaces) {
          s.texture = img;
        }
        shownFace = want;
      }
    }
    _showProps(st);
    final away = gearStowedFor(st.move);
    for (final g in _gear) {
      g.visible = !away;
    }
    _swing(now);
  }

  void _showProps(ActorState st) {
    if (_props.isEmpty) return;
    final clip = clipFor(st.move);
    for (final (node, list) in _props) {
      var on = false;
      for (final c in list) {
        if (c['clip'] != clip) continue;
        final s = (c['show'] as List?)?.cast<num>() ?? const [0, 1e9];
        final (len, loop) = clipLength(clip!) ?? (1.0, false);
        final t = loop && len > 0 ? st.moveTime % len : st.moveTime;
        on = t >= s[0] - 1e-3 && t <= s[1] + 1e-3;
      }
      node.visible = on;
    }
  }

  /// The chains swing after the body: each tip is a damped spring round
  /// where the pose puts it, and the chain turns toward it, a third at
  /// each joint.
  void _swing(double now) {
    if (_sways.isEmpty) return;
    final last = _lastNow;
    _lastNow = now;
    final dt = last == null ? 0.0 : now - last;
    final jump = last == null || dt <= 0 || dt > 0.2;
    final worlds = <Node, Matrix4>{};
    (_seated == null ? root : _loadedNode).visit(
      Matrix4.identity(),
      (n, w) => worlds[n] = w.clone(),
    );
    for (final s in _sways) {
      final top = worlds[s.joints.first], end = worlds[s.joints.last];
      if (top == null || end == null) continue;
      final base = top.getTranslation();
      // (The tip: a third of a link past the last joint.)
      final lastLink =
          end.getTranslation() -
          (worlds[s.joints[s.joints.length - 2]]?.getTranslation() ?? base);
      final rest = end.getTranslation() + lastLink * 0.5;
      if (jump || s.tip == null) {
        s.tip = rest.clone();
        s.velocity = Vector3.zero();
        continue;
      }
      // (VRM-style settings: stiffness pulls back, damping drags.)
      final w = 7.0 + 6.0 * s.stiffness;
      final zeta = 0.25 + 0.6 * s.damping;
      final steps = math.max(1, (dt / (1 / 120)).ceil());
      final h = dt / steps;
      for (var k = 0; k < steps; k++) {
        final acc = (rest - s.tip!) * (w * w) - s.velocity! * (2 * zeta * w);
        s.velocity!.add(acc * h);
        s.tip!.add(s.velocity! * h);
      }
      final from = (rest - base), to = (s.tip! - base);
      if (from.length2 < 1e-8 || to.length2 < 1e-8) continue;
      // (Never more than 50 degrees off the pose.)
      final a = from.normalized(), b = to.normalized();
      final axis = a.cross(b);
      if (axis.length2 < 1e-10) continue;
      final angle = math.acos(a.dot(b).clamp(-1.0, 1.0));
      // (Never more than 50 degrees off the pose; a share at each joint.)
      final share = Matrix4.identity()
        ..rotate(axis.normalized(), math.min(angle, 0.87) / s.joints.length);
      for (final j in s.joints) {
        // A world turn [share] about the joint, as a turn of its own:
        // L' = P^-1 S P L, P its parent's turn (its world turn over L).
        final local = _turn(j.rotation);
        final w = worlds[j]!;
        final parent = Matrix4.identity()
          ..setRotation(w.getRotation())
          ..multiply(Matrix4.inverted(local));
        final m = Matrix4.inverted(parent)
          ..multiply(share)
          ..multiply(parent)
          ..multiply(local);
        j.rotation = Quaternion.fromRotation(m.getRotation())..normalize();
      }
    }
  }

  static Matrix4 _turn(Quaternion q) =>
      Matrix4.compose(Vector3.zero(), q, Vector3.all(1));

  /// Loads character export [glb] ([name]: what to call it), with its
  /// [gear] and [props] files.
  static Future<ExportFigure> load(
    Uint8List glb, {
    String name = 'character',
    List<GearFile> gear = const [],
    List<GearFile> props = const [],
  }) async {
    final (json, bin) = glbChunks(glb);
    final extras = ((json['extras'] as Map?) ?? const {})
        .cast<String, Object?>();
    if (extras['kind'] != 'character') {
      throw FormatException('$name: not a Character Creator character .glb');
    }
    final height = (extras['height'] as num?)?.toDouble() ?? 1.7;
    final inner = await loadModelFigure(
      glb,
      'glb',
      height: height,
      ownWalk: false,
      name: name,
    );
    final nodes = <String, Node>{};
    inner.root.visit(
      Matrix4.identity(),
      (n, _) => nodes.putIfAbsent(n.name, () => n),
    );
    final rig = Character(
      'human',
      inner.root,
      {
        for (final j
            in (extras['joints'] as List?)?.cast<String>() ?? const <String>[])
          if (nodes[j] != null) j: nodes[j]!,
      },
      const {},
      (extras['hipsY'] as num?)?.toDouble() ?? height * 0.54,
    );
    final fig = ExportFigure._(inner, glb, json, extras, rig, name);
    // Each clip loops as the file says.
    fig.clipInfo.forEach((n, i) {
      final c = inner.own[n];
      if (c != null && i['loop'] is bool) c.loop = i['loop'] as bool;
    });
    await fig._loadFaces(bin, nodes);
    fig._findSways(nodes);
    final attach = _attachExtras(json);
    for (final g in gear) {
      await fig._attach(g, nodes, attach, prop: false);
    }
    for (final g in props) {
      await fig._attach(g, nodes, attach, prop: true);
    }
    return fig;
  }

  /// Each attach node's extras by its name (`gearScale`).
  static Map<String, Map> _attachExtras(Map<String, Object?> json) => {
    for (final n in (json['nodes'] as List?) ?? const [])
      if (n is Map &&
          n['extras'] is Map &&
          (n['extras'] as Map)['attach'] != null)
        '${n['name']}': n['extras'] as Map,
  };

  Future<void> _loadFaces(Uint8List? bin, Map<String, Node> nodes) async {
    final f = extras['faces'];
    if (f is! Map || bin == null) return;
    final material = '${f['material'] ?? 'face'}';
    root.visit(Matrix4.identity(), (n, _) {
      final ss = [?n.material, for (final p in n.parts ?? const []) p.$3];
      for (final s in ss) {
        if (s.name == material && !_faceSurfaces.contains(s)) {
          _faceSurfaces.add(s);
        }
      }
    });
    _neutral = _faceSurfaces.firstOrNull?.texture;
    final textures = (json['textures'] as List?) ?? const [];
    final images = (json['images'] as List?) ?? const [];
    final views = (json['bufferViews'] as List?) ?? const [];
    final byIndex = <int, ui.Image>{};
    for (final e in ((f['textures'] as Map?) ?? const {}).entries) {
      final ti = (e.value as num).toInt();
      if (ti >= textures.length) continue;
      final src = ((textures[ti] as Map)['source'] as num?)?.toInt();
      if (src == null || src >= images.length) continue;
      final have = byIndex[src];
      if (have != null) {
        faces['${e.key}'] = have;
        continue;
      }
      final v =
          views[((images[src] as Map)['bufferView'] as num).toInt()] as Map;
      final off = ((v['byteOffset'] as num?) ?? 0).toInt();
      final len = (v['byteLength'] as num).toInt();
      final img = await imageFromBytes(
        Uint8List.fromList(Uint8List.sublistView(bin, off, off + len)),
      );
      faces['${e.key}'] = byIndex[src] = img;
    }
  }

  void _findSways(Map<String, Node> nodes) {
    for (final c in (extras['swayChains'] as List?) ?? const []) {
      if (c is! Map) continue;
      final js = [
        for (final n in (c['joints'] as List?) ?? const [])
          if (nodes['$n'] != null) nodes['$n']!,
      ];
      if (js.length < 2) continue;
      _sways.add(
        _Sway(
          js,
          [for (final j in js) j.rotation.clone()],
          ((c['stiffness'] as num?) ?? 1).toDouble(),
          ((c['damping'] as num?) ?? 0.4).toDouble(),
        ),
      );
    }
  }

  Future<void> _attach(
    GearFile g,
    Map<String, Node> nodes,
    Map<String, Map> attach, {
    required bool prop,
  }) async {
    final gx = (glbChunks(g.glb).$1['extras'] as Map?) ?? const {};
    // (A prop may go on several nodes: the two monitors of a stack.)
    final own = gx['attach'];
    final all = g.on != null
        ? [g.on!]
        : own is List
        ? own.cast<String>()
        : [
            own as String? ??
                switch (gx['carry']) {
                  'leftForearm' => 'shield_L',
                  'leftHand' => 'grip_L',
                  _ => 'grip_R',
                },
          ];
    for (final on in all) {
      final node = nodes[on];
      if (node == null) {
        throw FormatException('$name has no attach node "$on"');
      }
      final model = await loadGltfModel(g.glb, name: '${gx['gear'] ?? on}');
      final k = (attach[on]?['gearScale'] as num?)?.toDouble() ?? 1;
      final holder = Node(
        name: '${prop ? 'prop' : 'gear'}:$on',
        scale: Vector3.all(k),
      )..add(model.node);
      // (Held things sit on the hand: a little bias, as the stage's.)
      holder.visit(Matrix4.identity(), (n, _) {
        n.depthBias = math.max(n.depthBias, 0.02);
      });
      node.add(holder);
      if (!prop) _gear.add(holder);
      if (prop) {
        _props.add((
          holder,
          [
            for (final c in (gx['clips'] as List?) ?? const [])
              if (c is Map) c,
          ],
        ));
        holder.visible = false;
      }
    }
  }

  void dispose() {
    final seen = <ui.Image>{};
    for (final i in faces.values) {
      if (identical(i, _neutral) || !seen.add(i)) continue;
      releaseImage(i);
    }
    faces.clear();
  }
}
