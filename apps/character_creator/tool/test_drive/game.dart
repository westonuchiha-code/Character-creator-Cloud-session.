// The "game" half of the export test drive: reads a game pack's files
// (nothing of the creators, only engine3d and what EXPORTS.md says) and
// stages them: rooms with floors and walls to walk on, characters with
// clips, faces, hands and gear, monsters, effects as billboards.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:engine3d/engine3d.dart';
import 'package:engine3d/gpu.dart';

typedef Json = Map<String, Object?>;

Json asJson(Object? o) =>
    o is Map ? o.cast<String, Object?>() : <String, Object?>{};
double num_(Object? o, [double or = 0]) => (o as num?)?.toDouble() ?? or;
Vector3 vec(Object? o) {
  final l = o! as List;
  return Vector3(num_(l[0]), num_(l[1]), num_(l[2]));
}

/// One .glb, read twice: engine3d's nodes and clips, and the JSON (whose
/// extras engine3d's nodes do not keep).
class Glb {
  Glb(this.path, this.json, this.bytes, this.model);
  final String path;
  final Json json;
  final Uint8List bytes;
  final GltfModel model;

  static final _raw = <String, Uint8List>{};
  static Future<Glb> load(String path) async {
    final b = _raw[path] ??= File(path).readAsBytesSync();
    final n = ByteData.sublistView(b).getUint32(12, Endian.little);
    final j = asJson(jsonDecode(utf8.decode(b.sublist(20, 20 + n))));
    return Glb(path, j, b, await loadGltfModel(b));
  }

  Node get node => model.node;
  Json get extras => asJson(json['extras']);
  late final List<Json> nodes = [
    for (final n in json['nodes']! as List) asJson(n),
  ];
  late final Map<String, Json> nodeExtras = {
    for (final n in nodes)
      if (n['name'] is String) n['name']! as String: asJson(n['extras']),
  };
  late final Map<String, Node> byName = node.byName();
  Json clipExtras(String c) => asJson(asJson(extras['clips'])[c]);

  Future<ui.Image> picture(int texture) async {
    final t = asJson((json['textures']! as List)[texture]);
    final i = asJson((json['images']! as List)[(t['source']! as num).toInt()]);
    final v = asJson(
      (json['bufferViews']! as List)[(i['bufferView']! as num).toInt()],
    );
    final jn = ByteData.sublistView(bytes).getUint32(12, Endian.little);
    final at = 28 + jn + num_(v['byteOffset']).toInt();
    return imageFromBytes(
      Uint8List.fromList(bytes.sublist(at, at + num_(v['byteLength']).toInt())),
    );
  }
}

/// The world place of every node under [root] (shown or not).
Map<Node, Matrix4> worldsOf(Node root) {
  final out = <Node, Matrix4>{};
  void go(Node n, Matrix4 p) {
    final w = p * n.local as Matrix4;
    out[n] = w;
    for (final c in n.children) {
      go(c, w);
    }
  }

  go(root, Matrix4.identity());
  return out;
}

/// The box round every drawn triangle under [root].
({Vector3 min, Vector3 max}) boxOf(Node root) {
  updateSkins(root);
  final lo = Vector3.all(1e9), hi = Vector3.all(-1e9);
  root.visit(Matrix4.identity(), (n, w) {
    final m = n.mesh;
    if (m == null) return;
    for (final i in m.indices) {
      final p = w.transform3(
        Vector3(
          m.positions[i * 3],
          m.positions[i * 3 + 1],
          m.positions[i * 3 + 2],
        ),
      );
      Vector3.min(lo, p, lo);
      Vector3.max(hi, p, hi);
    }
  });
  return (min: lo, max: hi);
}

/// The folder export_pack_test.dart last wrote its pack to, under [out].
String packDir(String out) =>
    File('$out/pack_at.txt').readAsStringSync().trim();

/// [v] turned by [degrees] about y, as a node turned so carries it.
/// (Not Quaternion.rotated: vector_math turns that the other way.)
Vector3 turned(Vector3 v, double degrees) =>
    Matrix4.rotationY(degrees * math.pi / 180).transform3(v.clone());

Quaternion yawOf(double degrees) =>
    Quaternion.axisAngle(Vector3(0, 1, 0), degrees * math.pi / 180);

/// A room, area or dungeon room from its .glb.
class Place {
  Place(this.glb) {
    // What people walk on: the terrain and what lies flat on it, decks.
    glb.node.visit(Matrix4.identity(), (n, w) {
      final m = n.mesh;
      if (m == null) return;
      // (A track's raised stretches are solid nodes: `trackPart` says.)
      final track = glb.nodeExtras[n.name]?['trackPart'] == 'surface';
      if (n.layer >= 0 && !track && !_walk.hasMatch(n.name)) return;
      if (n.name.contains('backdrop') || n.name.startsWith('sky')) return;
      for (var t = 0; t + 2 < m.indices.length; t += 3) {
        final p = [
          for (var k = 0; k < 3; k++)
            w.transform3(
              Vector3(
                m.positions[m.indices[t + k] * 3],
                m.positions[m.indices[t + k] * 3 + 1],
                m.positions[m.indices[t + k] * 3 + 2],
              ),
            ),
        ];
        _ground.add(p);
      }
    });
    // What stops them: things' footprints, buildings, shut doors.
    final cell = num_(glb.extras['cellSize'], 0.5);
    final worlds = worldsOf(glb.node);
    for (final e in glb.nodeExtras.entries) {
      final x = e.value;
      if (x['object'] != null && x['footprint'] is List) {
        if (x['standsOn'] != null) continue;
        final n = glb.byName[e.key]!;
        final f = x['footprint']! as List, p = worlds[n]!.getTranslation();
        final hw = num_(f[0]) * cell / 2, hd = num_(f[1]) * cell / 2;
        blocks.add((
          name: e.key,
          box: Box(p.x - hw, p.z - hd, p.x + hw, p.z + hd),
        ));
      }
      if (x['building'] != null && x['rect'] is List) {
        final r = x['rect']! as List;
        blocks.add((
          name: e.key,
          box: Box(num_(r[0]), num_(r[1]), num_(r[2]), num_(r[3])),
        ));
      }
    }
    outline = [
      for (final loop in (glb.extras['outline'] as List?) ?? const [])
        [for (final p in loop as List) (num_((p as List)[0]), num_(p[1]))],
    ];
  }

  static final _walk = RegExp('^(deck_|floor|terrain|street_)');
  final Glb glb;
  final _ground = <List<Vector3>>[];
  final blocks = <({String name, Box box})>[];
  late final List<List<(double, double)>> outline;

  /// The floor's height under (x, z), the highest not above [under].
  double? ground(double x, double z, {double under = 1e9}) {
    double? best;
    for (final t in _ground) {
      final a = t[0], b = t[1], c = t[2];
      final d = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z);
      if (d.abs() < 1e-12) continue;
      final u = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d;
      final v = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d;
      if (u < -1e-6 || v < -1e-6 || u + v > 1 + 1e-6) continue;
      final y = u * a.y + v * b.y + (1 - u - v) * c.y;
      if (y <= under && (best == null || y > best)) best = y;
    }
    return best;
  }

  bool inside(double x, double z) {
    var odd = false;
    for (final loop in outline) {
      for (var i = 0; i < loop.length; i++) {
        final (x0, z0) = loop[i];
        final (x1, z1) = loop[(i + 1) % loop.length];
        if ((z0 > z) != (z1 > z) && x < (x1 - x0) * (z - z0) / (z1 - z0) + x0) {
          odd = !odd;
        }
      }
    }
    return odd;
  }

  /// What a capsule of [r] at (x, z) runs into (null: nothing).
  String? hits(double x, double z, double r) {
    for (final b in blocks) {
      if (x > b.box.minX - r &&
          x < b.box.maxX + r &&
          z > b.box.minZ - r &&
          z < b.box.maxZ + r) {
        return b.name;
      }
    }
    for (final (dx, dz) in [(r, 0.0), (-r, 0.0), (0.0, r), (0.0, -r)]) {
      if (!inside(x + dx, z + dz)) return 'the edge';
    }
    return null;
  }

  /// A marked spot's place and the way it faces (degrees about +Y).
  (Vector3, double) mark(String name) {
    final n = glb.byName['mark_$name'] ?? glb.byName[name]!;
    final w = worldsOf(glb.node)[n]!;
    final f = w.getRotation().transform(Vector3(0, 0, 1));
    return (w.getTranslation(), math.atan2(f.x, f.z) * 180 / math.pi);
  }
}

/// A character or a monster on the stage.
class Actor {
  Actor(this.name, this.glb) {
    root.add(glb.node);
  }
  final String name;
  final Glb glb;
  final root = Node(name: 'actor');
  double yaw = 0;
  String? clip;
  double time = 0;
  String loadout = 'unarmed';
  final gear = <Node>[];

  /// Worn pieces' own clips (hanging cloth).
  final wornClips = <String, Map<String, AnimationClip>>{};
  final _faces = <String, ui.Image>{};

  bool has(String c) => glb.model.animations.containsKey(c);
  double get duration => glb.model.animations[clip]!.duration;
  Json get clipInfo => glb.clipExtras(clip!);

  /// The clip for [move]: the loadout's variant, else the plain one.
  String clipFor(String move) =>
      has('$move@$loadout') ? '$move@$loadout' : move;

  void place(Vector3 p, double degrees) {
    root.position = p.clone();
    yaw = degrees;
    root.rotation = yawOf(degrees);
  }

  Vector3 get at => root.position;
  Vector3 get ahead =>
      Vector3(math.sin(yaw * math.pi / 180), 0, math.cos(yaw * math.pi / 180));

  void pose(String move, double t) {
    clip = clipFor(move);
    final a = glb.model.animations[clip];
    if (a == null) throw StateError('$name has no clip "$move"');
    time = t;
    // (A looping clip's end meets its start.)
    a.loop = clipInfo['loop'] == true;
    a.apply(t);
    for (final w in wornClips.values) {
      w[clip]
        ?..loop = a.loop
        ..apply(t);
    }
    final held = clipInfo['gear'] != 'stowed';
    for (final g in gear) {
      g.visible = held;
    }
    final hands = asJson(clipInfo['hands']);
    for (final side in ['L', 'R']) {
      if (hands[side] is String) hand(side, hands[side]! as String);
    }
  }

  /// Shows one hand shape (EXPORTS.md, Hands).
  void hand(String side, String shape) {
    final h = asJson(glb.extras['hands']);
    if (h.isEmpty) return;
    final shapes = asJson(h[side]);
    Skin? own;
    Node meshOf(Object? name) => glb.byName[name! as String]!.children.first;
    final def = asJson(h['default'])[side]! as String;
    own = (_ownSkins[side] ??= meshOf(shapes[def]).skin!);
    for (final e in shapes.entries) {
      final node = glb.byName[e.value! as String]!, mesh = meshOf(e.value);
      node.visible = e.key == shape;
      if (e.key == shape && mesh.skin!.joints != own.joints) {
        mesh.skin = Skin(
          joints: own.joints,
          inverseBind: own.inverseBind,
          jointIndices: mesh.skin!.jointIndices,
          weights: mesh.skin!.weights,
          mesh: mesh.mesh!,
        );
      }
    }
  }

  final _ownSkins = <String, Skin>{};

  /// Puts a face picture on the `face` material.
  Future<void> face(String picture) async {
    final f = asJson(glb.extras['faces']);
    final i = asJson(f['textures'])[picture];
    if (i == null) throw StateError('$name has no face "$picture"');
    final img = _faces[picture] ??= await glb.picture((i as num).toInt());
    void go(Node n) {
      if (n.material?.name == f['material']) n.material!.texture = img;
      for (final p in n.parts ?? const <(int, int, Surface)>[]) {
        if (p.$3.name == f['material']) p.$3.texture = img;
      }
      n.children.forEach(go);
    }

    go(glb.node);
  }

  /// Puts a weapon's or shield's .glb in the hand.
  Future<Node> hold(String file, {String? node}) async {
    final g = await Glb.load(file);
    final at =
        node ??
        (g.extras['attach'] as String?) ??
        asJson(g.nodeExtras[g.extras['holdNode']])['attach'] as String?;
    final to = glb.byName[at]!;
    final s = num_(glb.nodeExtras[at]!['gearScale'], 1);
    final n = Node(name: 'gear', scale: Vector3.all(s), children: [g.node]);
    to.add(n);
    gear.add(n);
    return n;
  }

  Vector3 joint(String n) => worldsOf(root)[glb.byName[n]!]!.getTranslation();
}

/// An effect's flipbook on a billboard.
class Flipbook {
  Flipbook(this.info, this.sheet);
  final Json info;
  final ui.Image sheet;
  static Future<Flipbook> load(String png) async => Flipbook(
    asJson(
      jsonDecode(File(png.replaceAll('.png', '.vfx.json')).readAsStringSync()),
    ),
    await imageFromBytes(File(png).readAsBytesSync()),
  );

  int get frames => (info['frameCount']! as num).toInt();
  double get fps => num_(info['fps'], 12);
  double get seconds => frames / fps;

  /// The card at [t], its pivot on [at], facing [cam]. [aim]: the way an
  /// aimed effect goes, in the world.
  Node? card(double t, Vector3 at, Camera cam, {Vector3? aim}) {
    var f = (t * fps).floor();
    if (info['loop'] == true) f %= frames;
    if (f < 0 || f >= frames) return null;
    final m = num_(info['billboardMetres']);
    final p = info['pivot']! as List;
    final px = num_(p[0]), py = num_(p[1]);
    final right = Vector3(math.cos(cam.yaw), 0, -math.sin(cam.yaw));
    final up = right.cross(cam.forward)..normalize();
    var turn = 0.0;
    if (aim != null) {
      final want = math.atan2(aim.dot(up), aim.dot(right));
      turn = want - num_(info['aimDegrees']) * math.pi / 180;
    }
    final c = math.cos(turn), s = math.sin(turn);
    final pos = <double>[], uv = <double>[];
    for (final (u, v) in [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]) {
      final x = (u - px) * m, y = (py - v) * m;
      final q = at + right * (x * c - y * s) + up * (x * s + y * c);
      pos.addAll([q.x, q.y, q.z]);
      uv.addAll([(f + u) / frames, v]);
    }
    return Node(
      name: 'fx',
      mesh: Mesh(
        positions: Float32List.fromList(pos),
        normals: Float32List.fromList([
          for (var i = 0; i < 4; i++) ...[0, 1, 0],
        ]),
        uvs: Float32List.fromList(uv),
        indices: Uint32List.fromList([0, 2, 1, 0, 3, 2]),
      ),
      material: Surface(
        texture: sheet,
        lit: false,
        doubleSided: true,
        fogged: false,
        crisp: true,
        clear: info['blend'] == 'additive'
            ? const Clear(tint: 0, cover: 1, edge: 0, shine: 0, glow: true)
            : null,
      ),
    );
  }
}

/// A camera at [from] looking at [to].
Camera lookAt(Vector3 from, Vector3 to, {double fov = 45}) {
  final d = (to - from)..normalize();
  return Camera(
    position: from,
    yaw: math.atan2(-d.x, -d.z),
    pitch: math.asin(d.y),
    fov: fov,
    near: 0.05,
  );
}

/// The stage: a place, who is in it, the effects playing.
/// What shines by itself (a lit lamp, a glow, a halo): no light changes it.
bool shines(Surface s) =>
    s.name.endsWith(' lit') || s.name.contains('glow') || s.name == 'halo';

class Stage {
  Stage(this.out);
  final String out;
  static const _far = 260.0;
  Place? place;
  final actors = <Actor>[];
  final extra = <Node>[];

  /// Lamps lighting the place and all in it (a car's beams).
  final lights = <PointLight>[];
  int _n = 0;

  Future<File> shot(
    String name,
    Camera cam, {
    List<Node?> fx = const [],
    bool ps1 = true,
    int w = 800,
    int h = 600,
    void Function(ui.Canvas)? over,
  }) async {
    final e = place?.glb.extras ?? const <String, Object?>{};
    int colour(Object? c, int or) => c is String
        ? 0xFF000000 | int.parse(c.substring(c.length - 6), radix: 16)
        : or;
    final outdoor = e['outdoor'] == true;
    final sky = colour(e['sky'], outdoor ? 0xFF7FB2D8 : 0xFF14141C);
    final scene = Scene(sky: sky, fogColor: sky, fogNear: 200, fogFar: 400);
    if (place != null) scene.root.add(place!.glb.node);
    // The sky stays round the camera, inside what it can see
    // (EXPORTS.md, The sky).
    if (place?.glb.byName['area_sky'] case final dome?) {
      dome
        ..position = cam.position.clone()
        ..scale = Vector3.all(
          _far * 0.74 / num_(asJson(e['skyThings'])['radius'], 1),
        );
    }
    for (final a in actors) {
      scene.root.add(a.root);
    }
    extra.forEach(scene.root.add);
    // (Everything is exported with its light in its colours: lit fully by
    // the scene's ambient it stays as it is, and the lamps add to that. A
    // night place's colours are dark, so a lamp is as much stronger as the
    // night is darker: a lit road is its day's colour.)
    final was = <(Node, Surface?, List<(int, int, Surface)>?)>[];
    if (lights.isNotEmpty) {
      Surface lit(Surface s) =>
          s.lit || s.clear != null || shines(s) || !s.fogged
          ? s
          : Surface(
              name: s.name,
              color: s.color,
              texture: s.texture,
              doubleSided: s.doubleSided,
              crisp: s.crisp,
            );
      scene.root.visit(Matrix4.identity(), (n, _) {
        was.add((n, n.material, n.parts));
        if (n.material case final m?) n.material = lit(m);
        if (n.parts case final p?) {
          n.parts = [for (final (a, b, s) in p) (a, b, lit(s))];
        }
      });
      final night = num_(asJson(asJson(e['light'])['onThings'])['strength'], 1);
      scene
        ..ambient = 0xFFFFFFFF
        ..sunColor = 0xFF000000;
      for (final l in lights) {
        scene.lights.add(l..intensity = l.intensity / night);
      }
    }
    fx.whereType<Node>().forEach(scene.root.add);
    final o = RenderOptions(
      fog: false,
      drawDistance: _far,
      lowRes: ps1 ? 240 : 0,
      wobble: false,
      // (A road's triangles are long: a beam on it is lit by the pixel.)
      pixelLighting: lights.isNotEmpty,
    );
    final img = await GpuRenderer().renderImage(
      scene,
      cam,
      o,
      width: w,
      height: h,
    );
    for (final (n, m, p) in was) {
      n
        ..material = m
        ..parts = p;
    }
    var pic = img;
    if (over != null) {
      final rec = ui.PictureRecorder();
      final c = ui.Canvas(rec)..drawImage(img, ui.Offset.zero, ui.Paint());
      over(c);
      pic = await rec.endRecording().toImage(w, h);
    }
    final b = await pic.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$out/${'${_n++}'.padLeft(2, '0')}_$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(b!.buffer.asUint8List());
    return f;
  }
}
